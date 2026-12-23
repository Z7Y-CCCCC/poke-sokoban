#!/usr/bin/env python3
"""
Generate authentic, warm, crisp GBA/Pokemon-inspired chiptune WAV audio assets
for Poke-Sokoban using only the Python standard library (math, wave, struct, os).

Outputs 16-bit signed mono 44100 Hz WAV files to:
    ../assets/audio/
"""

import math
import os
import struct
import wave

SAMPLE_RATE = 44100
TWO_PI = 2.0 * math.pi


# ---------------------------------------------------------------------------
# Note frequency helpers
# ---------------------------------------------------------------------------

NOTE_SEMITONES = {
    "C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3,
    "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8,
    "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11,
}


def note_freq(name: str) -> float:
    """Convert scientific pitch notation (e.g., 'C5', 'F#4') to frequency in Hz."""
    if len(name) >= 2 and name[1] in ("#", "b"):
        pitch, octave = name[:2], int(name[2:])
    else:
        pitch, octave = name[0], int(name[1:])
    midi = 12 * (octave + 1) + NOTE_SEMITONES[pitch]
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


# ---------------------------------------------------------------------------
# Oscillators & DSP building blocks (pure Python stdlib)
# ---------------------------------------------------------------------------

class LFSRNoise:
    """Deterministic Game Boy / GBA-style LFSR noise generator."""

    def __init__(self, seed: int = 0x7FFF, short_mode: bool = False):
        self.reg = seed & 0x7FFF
        if self.reg == 0:
            self.reg = 0x7FFF
        self.short_mode = short_mode
        self.acc = 0.0
        self.value = 1.0

    def next_sample(self, rate_hz: float) -> float:
        self.acc += rate_hz / SAMPLE_RATE
        while self.acc >= 1.0:
            self.acc -= 1.0
            bit = (self.reg ^ (self.reg >> 1)) & 1
            self.reg = (self.reg >> 1) | (bit << 14)
            if self.short_mode:
                self.reg = (self.reg & ~(1 << 6)) | (bit << 6)
            self.value = 1.0 if (self.reg & 1) == 0 else -1.0
        return self.value


def adsr_value(t: float, dur: float, attack: float, decay: float,
               sustain: float, release: float) -> float:
    """Compute smooth ADSR envelope amplitude in [0, 1] over [0, dur + release]."""
    if t < 0.0:
        return 0.0
    if t < dur:
        if attack > 0.0 and t < attack:
            # Smooth raised-cosine attack to eliminate clicks
            return 0.5 * (1.0 - math.cos(math.pi * (t / attack)))
        t_dec = t - attack
        if decay > 0.0 and t_dec < decay:
            frac = t_dec / decay
            return 1.0 - (1.0 - sustain) * (1.0 - (1.0 - frac) ** 2)
        return sustain
    t_rel = t - dur
    if release > 0.0 and t_rel < release:
        # Compute level at note-off so short notes don't jump
        if attack > 0.0 and dur < attack:
            off_lvl = 0.5 * (1.0 - math.cos(math.pi * (dur / attack)))
        elif decay > 0.0 and (dur - attack) < decay:
            frac = max(0.0, (dur - attack) / decay)
            off_lvl = 1.0 - (1.0 - sustain) * (1.0 - (1.0 - frac) ** 2)
        else:
            off_lvl = sustain
        return off_lvl * 0.5 * (1.0 + math.cos(math.pi * (t_rel / release)))
    return 0.0


def lowpass_1pole(buf, cutoff_hz: float, loop_seamless: bool = False):
    """Apply a warm 1-pole low-pass filter (GBA DAC/speaker character)."""
    n = len(buf)
    if n == 0 or cutoff_hz >= SAMPLE_RATE * 0.48:
        return buf
    rc = 1.0 / (TWO_PI * cutoff_hz)
    dt = 1.0 / SAMPLE_RATE
    alpha = dt / (rc + dt)
    y = 0.0
    if loop_seamless:
        warmup = min(n, 4096)
        start = n - warmup
        for i in range(start, n):
            y += alpha * (buf[i] - y)
    out = [0.0] * n
    for i in range(n):
        y += alpha * (buf[i] - y)
        out[i] = y
    return out


def highpass_1pole(buf, cutoff_hz: float):
    """Apply a gentle 1-pole high-pass filter (removes DC / tightens air)."""
    n = len(buf)
    if n == 0:
        return buf
    rc = 1.0 / (TWO_PI * cutoff_hz)
    dt = 1.0 / SAMPLE_RATE
    alpha = rc / (rc + dt)
    out = [0.0] * n
    prev_x = buf[0]
    prev_y = 0.0
    for i in range(n):
        x = buf[i]
        y = alpha * (prev_y + x - prev_x)
        out[i] = y
        prev_x = x
        prev_y = y
    return out


def apply_fade(buf, fade_in_ms: float = 2.0, fade_out_ms: float = 6.0):
    """Apply smooth raised-cosine fade-in and fade-out to prevent edge clicks."""
    n = len(buf)
    fi = min(n // 2, int(SAMPLE_RATE * fade_in_ms / 1000.0))
    fo = min(n // 2, int(SAMPLE_RATE * fade_out_ms / 1000.0))
    if fi > 0:
        for i in range(fi):
            g = 0.5 * (1.0 - math.cos(math.pi * (i / fi)))
            buf[i] *= g
    if fo > 0:
        for i in range(fo):
            g = 0.5 * (1.0 - math.cos(math.pi * (i / fo)))
            buf[n - 1 - i] *= g
    return buf


def soft_limit(buf, drive: float = 1.0):
    """Gentle tanh soft-clipper so peaks never harshly clip."""
    if drive == 1.0:
        return [math.tanh(x) for x in buf]
    inv = 1.0 / math.tanh(drive)
    return [math.tanh(x * drive) * inv for x in buf]


def normalize_peak(buf, target_db: float = -3.0):
    """Normalize buffer so peak reaches target_db (dBFS)."""
    peak = max((abs(x) for x in buf), default=0.0)
    if peak < 1e-9:
        return buf
    target_lin = 10.0 ** (target_db / 20.0)
    scale = target_lin / peak
    return [x * scale for x in buf]


def normalize_rms(buf, target_rms_db: float = -12.5, max_peak_db: float = -3.0):
    """Normalize buffer to target RMS dBFS while respecting a peak ceiling."""
    n = len(buf)
    if n == 0:
        return buf
    rms = math.sqrt(sum(x * x for x in buf) / n)
    if rms < 1e-9:
        return buf
    target_rms = 10.0 ** (target_rms_db / 20.0)
    scale = target_rms / rms
    peak = max(abs(x) for x in buf)
    max_peak = 10.0 ** (max_peak_db / 20.0)
    if peak * scale > max_peak:
        scale = max_peak / peak
    return [x * scale for x in buf]


def write_wav(path: str, samples):
    """Write floating-point samples in [-1.0, 1.0] as 16-bit mono 44100 Hz WAV."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    clamped = []
    for x in samples:
        if x > 0.9999:
            x = 0.9999
        elif x < -0.9999:
            x = -0.9999
        clamped.append(int(round(x * 32767.0)))
    raw = struct.pack("<" + "h" * len(clamped), *clamped)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(raw)


# ---------------------------------------------------------------------------
# Voice rendering primitives (with optional circular wrap for seamless loops)
# ---------------------------------------------------------------------------

def render_pulse_note(
    buf,
    start_s: float,
    dur_s: float,
    freq: float,
    amp: float,
    duty: float = 0.25,
    attack: float = 0.005,
    decay: float = 0.06,
    sustain: float = 0.65,
    release: float = 0.025,
    vib_delay: float = 0.20,
    vib_rate: float = 5.8,
    vib_depth_cents: float = 10.0,
    wrap: bool = False,
):
    """Render a warm GBA-style pulse note into buf."""
    n_buf = len(buf)
    total_s = dur_s + release
    start_idx = int(round(start_s * SAMPLE_RATE))
    n_samp = int(round(total_s * SAMPLE_RATE))
    if n_samp <= 0:
        return

    inv_sr = 1.0 / SAMPLE_RATE
    phase = 0.0
    # DC-offset compensation for non-50% duty cycle:
    # avg of +1 (duty) and -1 (1-duty) is (2*duty - 1)
    dc_comp = 2.0 * duty - 1.0
    vib_ratio = (2.0 ** (vib_depth_cents / 1200.0)) - 1.0
    two_pi_vib = TWO_PI * vib_rate

    for i in range(n_samp):
        t = i * inv_sr
        env = adsr_value(t, dur_s, attack, decay, sustain, release)
        if env <= 1e-6:
            continue
        f = freq
        if vib_depth_cents > 0.0 and t > vib_delay:
            ramp = min(1.0, (t - vib_delay) / 0.12)
            f = freq * (1.0 + vib_ratio * ramp * math.sin(two_pi_vib * (t - vib_delay)))
        phase += f * inv_sr
        if phase >= 1.0:
            phase -= int(phase)
        val = (1.0 if phase < duty else -1.0) - dc_comp
        idx = start_idx + i
        if wrap:
            buf[idx % n_buf] += val * env * amp
        elif 0 <= idx < n_buf:
            buf[idx] += val * env * amp


def render_triangle_note(
    buf,
    start_s: float,
    dur_s: float,
    freq: float,
    amp: float,
    attack: float = 0.004,
    decay: float = 0.05,
    sustain: float = 0.80,
    release: float = 0.020,
    warmth: float = 0.20,
    wrap: bool = False,
):
    """Render a warm Game Boy / GBA triangle + subtle sine body bass/pad note."""
    n_buf = len(buf)
    total_s = dur_s + release
    start_idx = int(round(start_s * SAMPLE_RATE))
    n_samp = int(round(total_s * SAMPLE_RATE))
    if n_samp <= 0:
        return

    inv_sr = 1.0 / SAMPLE_RATE
    phase = 0.0
    inv_warm = 1.0 - warmth

    for i in range(n_samp):
        t = i * inv_sr
        env = adsr_value(t, dur_s, attack, decay, sustain, release)
        if env <= 1e-6:
            continue
        phase += freq * inv_sr
        if phase >= 1.0:
            phase -= int(phase)
        # Pure triangle in [-1, 1]
        tri = 4.0 * abs(phase - 0.5) - 1.0
        # Blend slight sine fundamental for rich GBA Wave-channel warmth
        if warmth > 0.0:
            val = inv_warm * tri + warmth * math.sin(TWO_PI * phase)
        else:
            val = tri
        idx = start_idx + i
        if wrap:
            buf[idx % n_buf] += val * env * amp
        elif 0 <= idx < n_buf:
            buf[idx] += val * env * amp


def render_hihat(buf, start_s: float, amp: float, dur_s: float = 0.032,
                 open_hat: bool = False, seed: int = 0x5A3D, wrap: bool = False):
    """Render a subtle crisp GBA LFSR noise hi-hat."""
    n_buf = len(buf)
    d = dur_s * (2.6 if open_hat else 1.0)
    start_idx = int(round(start_s * SAMPLE_RATE))
    n_samp = int(round(d * SAMPLE_RATE))
    if n_samp <= 0:
        return
    noise = LFSRNoise(seed=seed, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE
    tau = d * (0.42 if open_hat else 0.28)
    prev = 0.0
    for i in range(n_samp):
        t = i * inv_sr
        att = min(1.0, t / 0.0015)
        env = att * math.exp(-t / tau)
        raw = noise.next_sample(17500.0)
        # Simple 1st-order highpass for airy crispness
        hp = raw - 0.72 * prev
        prev = raw
        idx = start_idx + i
        if wrap:
            buf[idx % n_buf] += hp * env * amp
        elif 0 <= idx < n_buf:
            buf[idx] += hp * env * amp


def render_soft_kick(buf, start_s: float, amp: float, wrap: bool = False):
    """Render a gentle punchy GBA triangle kick."""
    n_buf = len(buf)
    dur_s = 0.085
    start_idx = int(round(start_s * SAMPLE_RATE))
    n_samp = int(round(dur_s * SAMPLE_RATE))
    inv_sr = 1.0 / SAMPLE_RATE
    phase = 0.0
    for i in range(n_samp):
        t = i * inv_sr
        att = min(1.0, t / 0.002)
        env = att * math.exp(-t / 0.026)
        freq = 52.0 + 115.0 * math.exp(-t / 0.014)
        phase += freq * inv_sr
        val = math.sin(TWO_PI * phase)
        idx = start_idx + i
        if wrap:
            buf[idx % n_buf] += val * env * amp
        elif 0 <= idx < n_buf:
            buf[idx] += val * env * amp


def render_soft_snare(buf, start_s: float, amp: float, seed: int = 0x3C71, wrap: bool = False):
    """Render a gentle retro snare brush (short body + filtered LFSR noise)."""
    n_buf = len(buf)
    dur_s = 0.075
    start_idx = int(round(start_s * SAMPLE_RATE))
    n_samp = int(round(dur_s * SAMPLE_RATE))
    inv_sr = 1.0 / SAMPLE_RATE
    noise = LFSRNoise(seed=seed, short_mode=False)
    phase = 0.0
    lp = 0.0
    for i in range(n_samp):
        t = i * inv_sr
        att = min(1.0, t / 0.0015)
        n_env = att * math.exp(-t / 0.022)
        b_env = att * math.exp(-t / 0.015)
        phase += (175.0 + 90.0 * math.exp(-t / 0.010)) * inv_sr
        body = math.sin(TWO_PI * phase) * b_env * 0.45
        raw = noise.next_sample(12000.0)
        lp += 0.35 * (raw - lp)
        val = body + lp * n_env * 0.75
        idx = start_idx + i
        if wrap:
            buf[idx % n_buf] += val * amp
        elif 0 <= idx < n_buf:
            buf[idx] += val * amp


# ---------------------------------------------------------------------------
# 1. BGM: bgm_overworld.wav (exact seamless loop at 128 BPM, 8 bars = 15.0s)
# ---------------------------------------------------------------------------

def generate_bgm_overworld() -> list:
    """
    Upbeat Pokemon Route/Dungeon-inspired major-key loop (G Major) at 128 BPM.
    8 bars (32 beats) = 15.000 seconds = 661,500 samples (exact integer!).
    Four warm GBA channels:
      - 25% pulse lead with delayed vibrato
      - Triangle/wave bouncy bassline
      - Soft 12.5% pulse chord arpeggio harmony
      - Subtle LFSR hi-hat & light rhythm section
    """
    bpm = 128.0
    beat_s = 60.0 / bpm          # 0.46875 s
    step_s = beat_s / 4.0        # 16th note = 0.1171875 s
    total_steps = 128            # 8 bars * 16 steps
    total_s = total_steps * step_s  # 15.000 s exact
    n_samples = int(round(total_s * SAMPLE_RATE))  # 661500 exact

    lead_buf = [0.0] * n_samples
    bass_buf = [0.0] * n_samples
    arp_buf = [0.0] * n_samples
    perc_buf = [0.0] * n_samples

    # 8-bar upbeat Pokemon Route melody in G Major: (step, note, length_in_steps)
    melody = [
        # Bar 1: G major — bright sunny motif
        (0, "B4", 2), (2, "D5", 2), (4, "G5", 3), (7, "F#5", 1),
        (8, "G5", 2), (10, "E5", 2), (12, "D5", 3.5),
        # Bar 2: D/F# — uplifting answer
        (16, "A4", 2), (18, "D5", 2), (20, "F#5", 3), (23, "E5", 1),
        (24, "F#5", 2), (26, "G5", 2), (28, "A5", 3.5),
        # Bar 3: Em7 — warm adventurous lift
        (32, "B5", 3), (35, "A5", 1), (36, "G5", 2), (38, "E5", 2),
        (40, "G5", 3), (43, "F#5", 1), (44, "E5", 2), (46, "D5", 2),
        # Bar 4: Bm7 — gentle floating bridge
        (48, "F#5", 3.5), (52, "D5", 2), (54, "B4", 2),
        (56, "D5", 3.5), (60, "B4", 2), (62, "D5", 2),
        # Bar 5: C major — joyful expansion
        (64, "E5", 3), (67, "D5", 1), (68, "C5", 2), (70, "E5", 2),
        (72, "G5", 3), (75, "F#5", 1), (76, "E5", 2), (78, "C5", 2),
        # Bar 6: G/B — cheerful bounce
        (80, "D5", 3), (83, "C5", 1), (84, "B4", 2), (86, "D5", 2),
        (88, "G5", 3.5), (92, "D5", 2), (94, "B4", 2),
        # Bar 7: Am7 — playful climbing run
        (96, "C5", 2), (98, "E5", 2), (100, "A5", 3), (103, "G5", 1),
        (104, "F#5", 2), (106, "E5", 2), (108, "D5", 2), (110, "C5", 2),
        # Bar 8: D7 — crisp turnaround right back to B4 on Bar 1!
        (112, "D5", 3), (115, "E5", 1), (116, "F#5", 2), (118, "G5", 2),
        (120, "A5", 2), (122, "G5", 2), (124, "F#5", 2), (126, "D5", 2),
    ]

    for step, note, length in melody:
        dur = max(0.04, length * step_s - 0.018)
        render_pulse_note(
            lead_buf,
            start_s=step * step_s,
            dur_s=dur,
            freq=note_freq(note),
            amp=0.34,
            duty=0.25,
            attack=0.006,
            decay=0.07,
            sustain=0.68,
            release=0.028,
            vib_delay=0.18,
            vib_rate=5.8,
            vib_depth_cents=11.0,
            wrap=True,
        )

    # 8-bar chord definitions: (root_bass, fifth_bass, oct_bass, walk_bass, arp_notes)
    bars = [
        ("G2",  "D3",  "G3",  "F#3", ["G3", "B3", "D4", "G4"]),   # Bar 1: G
        ("F#2", "D3",  "F#3", "E3",  ["F#3", "A3", "D4", "F#4"]), # Bar 2: D/F#
        ("E2",  "B2",  "E3",  "D3",  ["E3", "G3", "B3", "D4"]),   # Bar 3: Em7
        ("B2",  "F#3", "B3",  "A3",  ["B3", "D4", "F#4", "A4"]),  # Bar 4: Bm7
        ("C3",  "G3",  "C4",  "B3",  ["C4", "E4", "G4", "B4"]),   # Bar 5: Cmaj7
        ("B2",  "G3",  "B3",  "A3",  ["B3", "D4", "G4", "B4"]),   # Bar 6: G/B
        ("A2",  "E3",  "A3",  "G3",  ["A3", "C4", "E4", "G4"]),   # Bar 7: Am7
        ("D3",  "A3",  "D4",  "F#3", ["A3", "C4", "D4", "F#4"]),  # Bar 8: D7
    ]

    for bar_idx, (root, fifth, octv, walk, arp_chord) in enumerate(bars):
        base_step = bar_idx * 16

        # Bouncy Pokemon Route triangle bassline
        bass_pattern = [
            (0, root, 2.4),
            (3, root, 1.0),
            (4, fifth, 1.8),
            (6, octv, 1.8),
            (8, root, 2.0),
            (10, fifth, 1.8),
            (12, octv, 1.8),
            (14, walk, 1.8),
        ]
        for off, b_note, b_len in bass_pattern:
            render_triangle_note(
                bass_buf,
                start_s=(base_step + off) * step_s,
                dur_s=b_len * step_s - 0.012,
                freq=note_freq(b_note),
                amp=0.40,
                attack=0.004,
                decay=0.04,
                sustain=0.82,
                release=0.022,
                warmth=0.25,
                wrap=True,
            )

        # Soft shimmering 8th-note arpeggio harmony (12.5% pulse, gentle & airy)
        arp_seq = [0, 1, 2, 3, 2, 1, 2, 3]
        for idx8, chord_i in enumerate(arp_seq):
            s_pos = base_step + idx8 * 2
            render_pulse_note(
                arp_buf,
                start_s=s_pos * step_s,
                dur_s=1.45 * step_s,
                freq=note_freq(arp_chord[chord_i]),
                amp=0.12,
                duty=0.125,
                attack=0.008,
                decay=0.08,
                sustain=0.42,
                release=0.030,
                vib_depth_cents=0.0,
                wrap=True,
            )

        # Subtle percussion: bouncy Route groove
        # Kick on beat 1 (0), beat 3 (8), and syncopated "and of 3" (10) on even bars
        render_soft_kick(perc_buf, (base_step + 0) * step_s, amp=0.22, wrap=True)
        render_soft_kick(perc_buf, (base_step + 8) * step_s, amp=0.19, wrap=True)
        if bar_idx % 2 == 1:
            render_soft_kick(perc_buf, (base_step + 10) * step_s, amp=0.15, wrap=True)

        # Light snare brush on beats 2 (4) and 4 (12)
        render_soft_snare(perc_buf, (base_step + 4) * step_s, amp=0.12,
                          seed=0x2101 + bar_idx * 17, wrap=True)
        render_soft_snare(perc_buf, (base_step + 12) * step_s, amp=0.13,
                          seed=0x4103 + bar_idx * 19, wrap=True)

        # Subtle hi-hat ticks on 8th notes (slightly accented on offbeats)
        for idx8 in range(8):
            s_pos = base_step + idx8 * 2
            is_offbeat = (idx8 % 2 == 1)
            is_turn_open = (bar_idx == 7 and idx8 == 7)
            render_hihat(
                perc_buf,
                start_s=s_pos * step_s,
                amp=0.075 if is_offbeat else 0.042,
                dur_s=0.026,
                open_hat=is_turn_open,
                seed=0x5A00 + bar_idx * 31 + idx8 * 7,
                wrap=True,
            )

    # Apply authentic warm GBA low-pass filtering per channel with seamless loop warm-up
    lead_buf = lowpass_1pole(lead_buf, cutoff_hz=4400.0, loop_seamless=True)
    bass_buf = lowpass_1pole(bass_buf, cutoff_hz=1800.0, loop_seamless=True)
    arp_buf = lowpass_1pole(arp_buf, cutoff_hz=3200.0, loop_seamless=True)
    perc_buf = lowpass_1pole(perc_buf, cutoff_hz=6800.0, loop_seamless=True)

    # Mix channels cleanly
    mix = [
        lead_buf[i] + bass_buf[i] + arp_buf[i] + perc_buf[i]
        for i in range(n_samples)
    ]
    # Remove any sub-DC drift seamlessly by subtracting exact mean
    mean = sum(mix) / n_samples
    mix = [x - mean for x in mix]
    mix = soft_limit(mix, drive=1.35)
    # Pleasant non-fatiguing volume around -12 dBFS RMS
    mix = normalize_rms(mix, target_rms_db=-12.5, max_peak_db=-3.5)
    return mix


# ---------------------------------------------------------------------------
# 2. SFX: sfx_step.wav (~65ms soft crisp pixel footstep tap)
# ---------------------------------------------------------------------------

def generate_sfx_step() -> list:
    dur_s = 0.065
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise = LFSRNoise(seed=0x4B29, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE
    phase = 0.0
    lp = 0.0

    for i in range(n):
        t = i * inv_sr
        # Crisp downward low-mid tap
        freq = 92.0 + 145.0 * math.exp(-t / 0.011)
        phase += freq * inv_sr
        tri = 4.0 * abs((phase % 1.0) - 0.5) - 1.0
        tap_env = math.exp(-t / 0.015)

        # Tiny tactile brush
        raw_n = noise.next_sample(9500.0)
        lp += 0.28 * (raw_n - lp)
        n_env = math.exp(-t / 0.010)

        buf[i] = tri * tap_env * 0.65 + lp * n_env * 0.35

    buf = lowpass_1pole(buf, cutoff_hz=3400.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=8.0)
    return normalize_peak(buf, target_db=-7.5)


# ---------------------------------------------------------------------------
# 3. SFX: sfx_push.wav (~180ms weighty Strength boulder rumble + slide scrape)
# ---------------------------------------------------------------------------

def generate_sfx_push() -> list:
    dur_s = 0.180
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_grit = LFSRNoise(seed=0x6D1F, short_mode=True)
    noise_scrape = LFSRNoise(seed=0x2A93, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    p_low = 0.0
    p_sub = 0.0
    lp_scrape = 0.0
    lp_grit = 0.0

    for i in range(n):
        t = i * inv_sr
        # Weighty initial boulder impact + low rumble
        f_low = 64.0 + 95.0 * math.exp(-t / 0.028)
        p_low += f_low * inv_sr
        p_sub += (f_low * 0.5) * inv_sr
        # Slight rugged rumble modulation
        rumble_mod = 0.85 + 0.15 * math.sin(TWO_PI * 38.0 * t)
        tri = 4.0 * abs((p_low % 1.0) - 0.5) - 1.0
        sub = math.sin(TWO_PI * p_sub)
        body_env = math.exp(-t / 0.068) * rumble_mod

        # Stone slide scrape: rises over first 35ms, then trails off
        scrape_env = (1.0 - math.exp(-t / 0.022)) * math.exp(-max(0.0, t - 0.035) / 0.062)
        raw_s = noise_scrape.next_sample(6500.0 - 2200.0 * (t / dur_s))
        lp_scrape += 0.22 * (raw_s - lp_scrape)

        # Low crunchy gravel texture
        raw_g = noise_grit.next_sample(1400.0 - 500.0 * (t / dur_s))
        lp_grit += 0.16 * (raw_g - lp_grit)

        buf[i] = (
            (tri * 0.50 + sub * 0.35) * body_env
            + lp_scrape * scrape_env * 0.52
            + lp_grit * scrape_env * 0.28
        )

    buf = lowpass_1pole(buf, cutoff_hz=2600.0)
    buf = soft_limit(buf, drive=1.15)
    apply_fade(buf, fade_in_ms=2.0, fade_out_ms=14.0)
    return normalize_peak(buf, target_db=-3.0)


# ---------------------------------------------------------------------------
# 4. SFX: sfx_goal_lock.wav (~320ms sparkling ascending chime C5-E5-G5-C6)
# ---------------------------------------------------------------------------

def generate_sfx_goal_lock() -> list:
    dur_s = 0.320
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n

    notes = [
        (0.000, "C5", 0.055, 0.34),
        (0.052, "E5", 0.055, 0.36),
        (0.104, "G5", 0.060, 0.38),
        (0.156, "C6", 0.120, 0.44),
    ]
    for st, nt, d, a in notes:
        f = note_freq(nt)
        render_pulse_note(
            buf, start_s=st, dur_s=d, freq=f, amp=a,
            duty=0.25, attack=0.003, decay=0.04, sustain=0.55, release=0.038,
            vib_depth_cents=0.0,
        )
        # Sparkling bell harmonic an octave up
        render_triangle_note(
            buf, start_s=st, dur_s=d * 0.85, freq=f * 2.0, amp=a * 0.24,
            attack=0.002, decay=0.03, sustain=0.25, release=0.035, warmth=0.65,
        )

    # Extra high crystal twinkle on final C6
    render_triangle_note(
        buf, start_s=0.165, dur_s=0.095, freq=note_freq("C7"), amp=0.14,
        attack=0.004, decay=0.05, sustain=0.20, release=0.050, warmth=0.85,
    )

    buf = lowpass_1pole(buf, cutoff_hz=6200.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=16.0)
    return normalize_peak(buf, target_db=-3.2)


# ---------------------------------------------------------------------------
# 5. SFX: sfx_ice_slide.wav (~240ms crystalline frosty whoosh glide)
# ---------------------------------------------------------------------------

def generate_sfx_ice_slide() -> list:
    dur_s = 0.240
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise = LFSRNoise(seed=0x71E5, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    p1 = 0.0
    p2 = 0.0
    prev_n = 0.0
    lp_n = 0.0

    for i in range(n):
        t = i * inv_sr
        u = t / dur_s

        # Airy frosty whoosh envelope (smooth bell shape)
        whoosh_env = math.sin(math.pi * (u ** 0.75)) ** 1.4
        raw = noise.next_sample(16000.0 - 5000.0 * u)
        # Band-pass effect: high-pass then low-pass
        hp = raw - 0.78 * prev_n
        prev_n = raw
        lp_n += (0.45 - 0.20 * u) * (hp - lp_n)

        # Crystalline gliding shimmer harmonic
        f1 = 1650.0 + 820.0 * math.sin(math.pi * u) + 55.0 * math.sin(TWO_PI * 26.0 * t)
        f2 = f1 * 1.498  # shimmering fifth
        p1 += f1 * inv_sr
        p2 += f2 * inv_sr

        shimmer_env = math.exp(-t / 0.11) * (1.0 - math.exp(-t / 0.015))
        cryst = (math.sin(TWO_PI * p1) * 0.55 + math.sin(TWO_PI * p2) * 0.28) * shimmer_env

        buf[i] = lp_n * whoosh_env * 0.55 + cryst * 0.36

    # Delicate ice-crystal sparkle ticks along the slide
    for st, nt, amp in [(0.025, "E6", 0.18), (0.075, "B6", 0.14), (0.125, "G#6", 0.11)]:
        render_triangle_note(
            buf, start_s=st, dur_s=0.040, freq=note_freq(nt), amp=amp,
            attack=0.003, decay=0.025, sustain=0.15, release=0.035, warmth=0.80,
        )

    buf = lowpass_1pole(buf, cutoff_hz=7400.0)
    apply_fade(buf, fade_in_ms=3.0, fade_out_ms=18.0)
    return normalize_peak(buf, target_db=-4.2)


# ---------------------------------------------------------------------------
# 6. SFX: sfx_warp.wav (~340ms classic Saffron Gym psychic teleport shimmer)
# ---------------------------------------------------------------------------

def generate_sfx_warp() -> list:
    dur_s = 0.340
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    inv_sr = 1.0 / SAMPLE_RATE

    p1 = 0.0
    p2 = 0.0
    dc_comp = 2.0 * 0.25 - 1.0

    for i in range(n):
        t = i * inv_sr
        u = t / dur_s

        # Classic psychic rising sweep with fast warble vibrato
        base_f = 280.0 * (2.0 ** (2.55 * u))  # ~280 Hz -> ~1640 Hz
        warble = 1.0 + 0.16 * math.sin(TWO_PI * (28.0 + 18.0 * u) * t)
        f1 = base_f * warble
        f2 = base_f * 1.5 * (1.0 - 0.12 * math.sin(TWO_PI * 34.0 * t))

        p1 += f1 * inv_sr
        p2 += f2 * inv_sr
        if p1 >= 1.0:
            p1 -= int(p1)
        if p2 >= 1.0:
            p2 -= int(p2)

        pulse = (1.0 if p1 < 0.25 else -1.0) - dc_comp
        shimmer = math.sin(TWO_PI * p2)

        # Pulsing tremolo envelope for teleport beam shimmer
        trem = 0.78 + 0.22 * math.sin(TWO_PI * 22.0 * t)
        env = math.sin(math.pi * (u ** 0.80)) * trem

        buf[i] = (pulse * 0.45 + shimmer * 0.38) * env

    buf = lowpass_1pole(buf, cutoff_hz=5600.0)
    apply_fade(buf, fade_in_ms=4.0, fade_out_ms=24.0)
    return normalize_peak(buf, target_db=-3.5)


# ---------------------------------------------------------------------------
# 7. SFX: sfx_gate_open.wav (~220ms mechanical/energy barrier toggle chime)
# ---------------------------------------------------------------------------

def generate_sfx_gate_open() -> list:
    dur_s = 0.220
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise = LFSRNoise(seed=0x1F4B, short_mode=True)
    inv_sr = 1.0 / SAMPLE_RATE

    # Crisp mechanical relay latch in first 25ms
    p_mech = 0.0
    for i in range(min(n, int(0.032 * SAMPLE_RATE))):
        t = i * inv_sr
        env = math.exp(-t / 0.008)
        p_mech += (190.0 + 260.0 * math.exp(-t / 0.006)) * inv_sr
        buf[i] += (math.sin(TWO_PI * p_mech) * 0.45 + noise.next_sample(7200.0) * 0.28) * env

    # Energy barrier ascending toggle chime (G4 -> D5 -> G5)
    chime_notes = [
        (0.016, "G4", 0.045, 0.36),
        (0.062, "D5", 0.050, 0.38),
        (0.110, "G5", 0.075, 0.42),
    ]
    for st, nt, d, a in chime_notes:
        f = note_freq(nt)
        render_pulse_note(
            buf, start_s=st, dur_s=d, freq=f, amp=a,
            duty=0.50, attack=0.003, decay=0.035, sustain=0.55, release=0.030,
            vib_depth_cents=0.0,
        )
        render_triangle_note(
            buf, start_s=st, dur_s=d, freq=f * 1.5, amp=a * 0.22,
            attack=0.002, decay=0.03, sustain=0.30, release=0.025, warmth=0.60,
        )

    buf = lowpass_1pole(buf, cutoff_hz=5400.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=14.0)
    return normalize_peak(buf, target_db=-3.5)


# ---------------------------------------------------------------------------
# 8. SFX: sfx_bump.wav (~120ms classic Pokemon wall-bump thud!)
# ---------------------------------------------------------------------------

def generate_sfx_bump() -> list:
    dur_s = 0.120
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise = LFSRNoise(seed=0x5C33, short_mode=True)
    inv_sr = 1.0 / SAMPLE_RATE

    p_sq = 0.0
    p_tri = 0.0
    lp_n = 0.0

    for i in range(n):
        t = i * inv_sr
        # Classic two-stage warm wall-bump thud (quick pitch drop)
        f_sq = 66.0 + 82.0 * math.exp(-t / 0.018)
        f_tri = 56.0 + 68.0 * math.exp(-t / 0.020)
        p_sq += f_sq * inv_sr
        p_tri += f_tri * inv_sr
        if p_sq >= 1.0:
            p_sq -= int(p_sq)
        if p_tri >= 1.0:
            p_tri -= int(p_tri)

        sq = 1.0 if p_sq < 0.5 else -1.0
        tri = 4.0 * abs(p_tri - 0.5) - 1.0
        env = math.exp(-t / 0.036)

        raw_n = noise.next_sample(2200.0)
        lp_n += 0.15 * (raw_n - lp_n)
        n_env = math.exp(-t / 0.014)

        buf[i] = (sq * 0.38 + tri * 0.52) * env + lp_n * n_env * 0.22

    buf = lowpass_1pole(buf, cutoff_hz=1200.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=12.0)
    return normalize_peak(buf, target_db=-3.8)


# ---------------------------------------------------------------------------
# 9. SFX: sfx_undo.wav (~140ms quick descending rewind blip)
# ---------------------------------------------------------------------------

def generate_sfx_undo() -> list:
    dur_s = 0.140
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    inv_sr = 1.0 / SAMPLE_RATE

    # Crisp 2-step descending retro rewind glide (G5 -> D5 -> B4)
    p = 0.0
    dc_comp = 2.0 * 0.25 - 1.0
    for i in range(n):
        t = i * inv_sr
        if t < 0.048:
            f = 783.99 - 140.0 * (t / 0.048)
        else:
            u = (t - 0.048) / (dur_s - 0.048)
            f = 587.33 * (2.0 ** (-0.42 * u))
        p += f * inv_sr
        if p >= 1.0:
            p -= int(p)
        pulse = (1.0 if p < 0.25 else -1.0) - dc_comp
        tri = 4.0 * abs(p - 0.5) - 1.0
        env = math.exp(-t / 0.068)
        buf[i] = (pulse * 0.45 + tri * 0.35) * env

    buf = lowpass_1pole(buf, cutoff_hz=4600.0)
    apply_fade(buf, fade_in_ms=2.0, fade_out_ms=12.0)
    return normalize_peak(buf, target_db=-4.0)


# ---------------------------------------------------------------------------
# 10. SFX: sfx_victory.wav (~1.8s joyful Pokemon Stage Clear fanfare!)
# ---------------------------------------------------------------------------

def generate_sfx_victory() -> list:
    dur_s = 1.800
    n = int(round(dur_s * SAMPLE_RATE))
    lead = [0.0] * n
    harm = [0.0] * n
    bass = [0.0] * n
    perc = [0.0] * n

    # Triumphant G-Major Pokemon Stage Clear fanfare!
    # Energetic ascending pickup -> playful syncopation -> glorious sustained G major chord
    lead_notes = [
        (0.000, "D5", 0.090, 0.40),
        (0.100, "G5", 0.090, 0.42),
        (0.200, "B5", 0.090, 0.44),
        (0.300, "D6", 0.200, 0.48),
        (0.520, "C6", 0.110, 0.44),
        (0.640, "B5", 0.100, 0.44),
        (0.750, "A5", 0.120, 0.45),
        # Glorious triumphant final tonic G5 -> B5 -> G6 shimmer
        (0.890, "G5", 0.780, 0.46),
    ]
    for st, nt, d, a in lead_notes:
        render_pulse_note(
            lead, start_s=st, dur_s=d, freq=note_freq(nt), amp=a,
            duty=0.25, attack=0.005, decay=0.08, sustain=0.72, release=0.090,
            vib_delay=0.16, vib_rate=6.2, vib_depth_cents=14.0,
        )

    # Warm harmony voice (parallel 3rds/6ths + lush final chord voices)
    harm_notes = [
        (0.000, "B4", 0.090, 0.24),
        (0.100, "D5", 0.090, 0.25),
        (0.200, "G5", 0.090, 0.26),
        (0.300, "B5", 0.200, 0.28),
        (0.520, "A5", 0.110, 0.25),
        (0.640, "G5", 0.100, 0.25),
        (0.750, "F#5", 0.120, 0.26),
        # Final rich arpeggiated G major 9 chord bloom!
        (0.890, "B4", 0.760, 0.22),
        (0.910, "D5", 0.740, 0.22),
        (0.930, "B5", 0.720, 0.24),
        (0.955, "D6", 0.680, 0.18),
    ]
    for st, nt, d, a in harm_notes:
        render_pulse_note(
            harm, start_s=st, dur_s=d, freq=note_freq(nt), amp=a,
            duty=0.50, attack=0.006, decay=0.10, sustain=0.62, release=0.100,
            vib_delay=0.22, vib_rate=5.8, vib_depth_cents=9.0,
        )

    # Sparkling high bell twinkle over final chord
    for st, nt, amp in [
        (0.920, "G6", 0.15),
        (1.020, "B6", 0.12),
        (1.120, "D7", 0.10),
    ]:
        render_triangle_note(
            harm, start_s=st, dur_s=0.180, freq=note_freq(nt), amp=amp,
            attack=0.004, decay=0.09, sustain=0.25, release=0.140, warmth=0.80,
        )

    # Triumphant triangle bassline
    bass_notes = [
        (0.000, "G2", 0.180, 0.42),
        (0.200, "B2", 0.090, 0.40),
        (0.300, "D3", 0.200, 0.44),
        (0.520, "C3", 0.110, 0.42),
        (0.640, "B2", 0.100, 0.42),
        (0.750, "D3", 0.120, 0.44),
        (0.890, "G2", 0.760, 0.48),
        (0.890, "G3", 0.720, 0.22),
    ]
    for st, nt, d, a in bass_notes:
        render_triangle_note(
            bass, start_s=st, dur_s=d, freq=note_freq(nt), amp=a,
            attack=0.005, decay=0.06, sustain=0.80, release=0.110, warmth=0.30,
        )

    # Celebratory snare pickup & final crash shimmer
    render_soft_kick(perc, 0.000, amp=0.24)
    render_soft_snare(perc, 0.200, amp=0.14, seed=0x1337)
    render_soft_kick(perc, 0.300, amp=0.26)
    render_soft_snare(perc, 0.750, amp=0.16, seed=0x2337)
    render_soft_snare(perc, 0.820, amp=0.18, seed=0x3337)
    render_soft_kick(perc, 0.890, amp=0.30)
    render_hihat(perc, 0.890, amp=0.15, dur_s=0.120, open_hat=True, seed=0x7711)

    lead = lowpass_1pole(lead, cutoff_hz=5200.0)
    harm = lowpass_1pole(harm, cutoff_hz=4600.0)
    bass = lowpass_1pole(bass, cutoff_hz=1900.0)
    perc = lowpass_1pole(perc, cutoff_hz=7200.0)

    mix = [lead[i] + harm[i] + bass[i] + perc[i] for i in range(n)]
    mix = soft_limit(mix, drive=1.10)
    apply_fade(mix, fade_in_ms=2.0, fade_out_ms=45.0)
    return normalize_peak(mix, target_db=-2.5)


# ---------------------------------------------------------------------------
# 11. SFX: sfx_ui_move.wav (~45ms crisp Pokemon menu cursor tick)
# ---------------------------------------------------------------------------

def generate_sfx_ui_move() -> list:
    dur_s = 0.045
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    inv_sr = 1.0 / SAMPLE_RATE
    p = 0.0
    dc_comp = 2.0 * 0.25 - 1.0

    for i in range(n):
        t = i * inv_sr
        # Crisp upward menu tick (880 Hz -> 1140 Hz)
        f = 880.0 if t < 0.010 else 1140.0
        p += f * inv_sr
        if p >= 1.0:
            p -= int(p)
        pulse = (1.0 if p < 0.25 else -1.0) - dc_comp
        env = math.exp(-t / 0.014)
        buf[i] = pulse * env

    buf = lowpass_1pole(buf, cutoff_hz=5800.0)
    apply_fade(buf, fade_in_ms=1.0, fade_out_ms=6.0)
    return normalize_peak(buf, target_db=-6.5)


# ---------------------------------------------------------------------------
# 12. SFX: sfx_ui_confirm.wav (~110ms crisp Pokemon "ding!" select confirm)
# ---------------------------------------------------------------------------

def generate_sfx_ui_confirm() -> list:
    dur_s = 0.110
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n

    # Classic crisp 2-tone Pokemon "ding!" (A5 -> E6)
    render_pulse_note(
        buf, start_s=0.000, dur_s=0.030, freq=note_freq("A5"), amp=0.40,
        duty=0.25, attack=0.002, decay=0.020, sustain=0.60, release=0.012,
        vib_depth_cents=0.0,
    )
    render_pulse_note(
        buf, start_s=0.028, dur_s=0.052, freq=note_freq("E6"), amp=0.44,
        duty=0.25, attack=0.002, decay=0.035, sustain=0.45, release=0.028,
        vib_depth_cents=0.0,
    )
    render_triangle_note(
        buf, start_s=0.028, dur_s=0.055, freq=note_freq("E7"), amp=0.14,
        attack=0.002, decay=0.030, sustain=0.20, release=0.025, warmth=0.80,
    )

    buf = lowpass_1pole(buf, cutoff_hz=6400.0)
    apply_fade(buf, fade_in_ms=1.0, fade_out_ms=10.0)
    return normalize_peak(buf, target_db=-4.0)


# ---------------------------------------------------------------------------
# 13. SFX: sfx_switch_poke.wav (~260ms Poke Ball release sparkle chime)
# ---------------------------------------------------------------------------

def generate_sfx_switch_poke() -> list:
    dur_s = 0.260
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise = LFSRNoise(seed=0x6A2F, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    # 1) Bouncy Poke Ball "pop" in first 45ms
    p_pop = 0.0
    for i in range(min(n, int(0.050 * SAMPLE_RATE))):
        t = i * inv_sr
        f = 240.0 + 620.0 * (1.0 - math.exp(-t / 0.014))
        p_pop += f * inv_sr
        env = math.exp(-t / 0.014)
        n_puff = noise.next_sample(14000.0) * math.exp(-t / 0.009) * 0.20
        buf[i] += (math.sin(TWO_PI * p_pop) * 0.50 + n_puff) * env

    # 2) Sparkling Poke Ball release chime cascade (E5 -> G#5 -> B5 -> E6 -> G#6)
    sparkles = [
        (0.032, "E5",  0.042, 0.30),
        (0.064, "G#5", 0.042, 0.32),
        (0.096, "B5",  0.045, 0.35),
        (0.128, "E6",  0.060, 0.38),
        (0.162, "G#6", 0.068, 0.34),
    ]
    for st, nt, d, a in sparkles:
        f = note_freq(nt)
        render_pulse_note(
            buf, start_s=st, dur_s=d, freq=f, amp=a,
            duty=0.25, attack=0.003, decay=0.030, sustain=0.45, release=0.032,
            vib_depth_cents=0.0,
        )
        render_triangle_note(
            buf, start_s=st, dur_s=d, freq=f * 2.0, amp=a * 0.24,
            attack=0.002, decay=0.025, sustain=0.20, release=0.030, warmth=0.75,
        )

    # 3) Subtle airy sparkle tail
    prev_n = 0.0
    for i in range(int(0.040 * SAMPLE_RATE), n):
        t = (i * inv_sr) - 0.040
        env = math.sin(math.pi * min(1.0, t / (dur_s - 0.040))) * math.exp(-t / 0.090)
        raw = noise.next_sample(18000.0)
        hp = raw - 0.82 * prev_n
        prev_n = raw
        buf[i] += hp * env * 0.09

    buf = lowpass_1pole(buf, cutoff_hz=6800.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=16.0)
    return normalize_peak(buf, target_db=-3.5)


# ---------------------------------------------------------------------------
# 14. SFX: sfx_thunder.wav (~320ms electric Thunderbolt crackle + bright zap)
# ---------------------------------------------------------------------------

def generate_sfx_thunder() -> list:
    dur_s = 0.320
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_buzz = LFSRNoise(seed=0x6E3B, short_mode=True)
    noise_crackle = LFSRNoise(seed=0x3D91, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    p_arc = 0.0
    p_sub = 0.0
    dc_125 = 2.0 * 0.125 - 1.0
    prev_c = 0.0

    # Electric crackle burst timestamps (seconds)
    bursts = [0.000, 0.048, 0.098, 0.155, 0.222]

    for i in range(n):
        t = i * inv_sr
        # Bright rising zap -> fierce descending bolt -> snappy rising rebound spark
        if t < 0.075:
            u = t / 0.075
            base_f = 920.0 + 1580.0 * (u ** 0.85)
        elif t < 0.220:
            u = (t - 0.075) / 0.145
            base_f = 2500.0 * (2.0 ** (-2.35 * u))
        else:
            u = (t - 0.220) / (dur_s - 0.220)
            base_f = 620.0 + 1180.0 * u

        # Frantic GBA electric voltage buzz modulation
        buzz_mod = 1.0 + 0.14 * (1.0 if math.sin(TWO_PI * 58.0 * t) >= 0.0 else -1.0)
        f_arc = base_f * buzz_mod
        p_arc += f_arc * inv_sr
        p_sub += (base_f * 0.5) * inv_sr
        if p_arc >= 1.0:
            p_arc -= int(p_arc)
        if p_sub >= 1.0:
            p_sub -= int(p_sub)

        pulse = (1.0 if p_arc < 0.125 else -1.0) - dc_125
        tri = 4.0 * abs(p_sub - 0.5) - 1.0
        arc_env = (1.0 - math.exp(-t / 0.004)) * math.exp(-t / 0.175)

        # Sharp electric crackle bursts
        burst_env = 0.0
        for bt in bursts:
            if t >= bt:
                burst_env += math.exp(-(t - bt) / 0.016)
        burst_env = min(1.35, burst_env)

        raw_b = noise_buzz.next_sample(6400.0 + 4200.0 * (1.0 - t / dur_s))
        raw_c = noise_crackle.next_sample(19000.0)
        hp_c = raw_c - 0.80 * prev_c
        prev_c = raw_c

        buf[i] = (
            (pulse * 0.48 + tri * 0.22) * arc_env
            + raw_b * burst_env * 0.24
            + hp_c * burst_env * 0.34
        )

    # Crisp high-voltage spark accents
    for st, nt, amp in [(0.055, "E6", 0.24), (0.088, "B6", 0.22), (0.232, "G#6", 0.18)]:
        render_pulse_note(
            buf, start_s=st, dur_s=0.028, freq=note_freq(nt), amp=amp,
            duty=0.125, attack=0.002, decay=0.018, sustain=0.35, release=0.018,
            vib_depth_cents=0.0,
        )

    buf = lowpass_1pole(buf, cutoff_hz=7200.0)
    buf = soft_limit(buf, drive=1.18)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=18.0)
    return normalize_peak(buf, target_db=-3.0)


# ---------------------------------------------------------------------------
# 15. SFX: sfx_flame.wav (~340ms Flamethrower whoosh + warm crackling embers)
# ---------------------------------------------------------------------------

def generate_sfx_flame() -> list:
    dur_s = 0.340
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_roar = LFSRNoise(seed=0x5F17, short_mode=False)
    noise_ember = LFSRNoise(seed=0x2B8D, short_mode=True)
    inv_sr = 1.0 / SAMPLE_RATE

    p_body = 0.0
    lp1 = 0.0
    lp2 = 0.0
    prev_e = 0.0

    # Deterministic ember crackle pop times
    embers = [0.058, 0.104, 0.146, 0.192, 0.238, 0.274]

    for i in range(n):
        t = i * inv_sr
        u = t / dur_s

        # Roaring Flamethrower whoosh swell & warm fade
        whoosh_env = (1.0 - math.exp(-t / 0.028)) * math.exp(-max(0.0, t - 0.075) / 0.115)
        flutter = 0.84 + 0.16 * math.sin(TWO_PI * 26.0 * t + 0.7 * math.sin(TWO_PI * 9.0 * t))

        # Dynamic swept low-pass over broadband LFSR noise
        raw_r = noise_roar.next_sample(14500.0 - 4500.0 * u)
        alpha = 0.12 + 0.28 * math.sin(math.pi * (u ** 0.72))
        lp1 += alpha * (raw_r - lp1)
        lp2 += (alpha * 0.85) * (lp1 - lp2)

        # Warm fiery low-mid body rumble
        f_body = 138.0 - 42.0 * u + 16.0 * math.sin(TWO_PI * 34.0 * t)
        p_body += f_body * inv_sr
        if p_body >= 1.0:
            p_body -= int(p_body)
        tri = 4.0 * abs(p_body - 0.5) - 1.0
        saw = 2.0 * p_body - 1.0
        body = (tri * 0.65 + saw * 0.35) * whoosh_env * 0.30

        # Crackling ember bursts
        ember_env = 0.0
        for et in embers:
            if t >= et:
                ember_env += math.exp(-(t - et) / 0.0085)
        raw_e = noise_ember.next_sample(15500.0)
        hp_e = raw_e - 0.76 * prev_e
        prev_e = raw_e

        buf[i] = lp2 * whoosh_env * flutter * 0.92 + body + hp_e * ember_env * 0.32

    # Bright tiny spark-ember pings
    for st, nt, amp in [(0.062, "D6", 0.13), (0.148, "A6", 0.12), (0.240, "F#6", 0.10)]:
        render_triangle_note(
            buf, start_s=st, dur_s=0.016, freq=note_freq(nt), amp=amp,
            attack=0.001, decay=0.012, sustain=0.15, release=0.014, warmth=0.70,
        )

    buf = lowpass_1pole(buf, cutoff_hz=4800.0)
    buf = soft_limit(buf, drive=1.20)
    apply_fade(buf, fade_in_ms=3.0, fade_out_ms=24.0)
    return normalize_peak(buf, target_db=-3.0)


# ---------------------------------------------------------------------------
# 16. SFX: sfx_vine.wav (~280ms Vine Whip snappy lash + sturdy boulder yank)
# ---------------------------------------------------------------------------

def generate_sfx_vine() -> list:
    dur_s = 0.280
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_whip = LFSRNoise(seed=0x4C73, short_mode=False)
    noise_grit = LFSRNoise(seed=0x1E65, short_mode=True)
    inv_sr = 1.0 / SAMPLE_RATE

    p_whip = 0.0
    p_thump = 0.0
    dc_25 = 2.0 * 0.25 - 1.0
    prev_w = 0.0
    lp_g = 0.0

    for i in range(n):
        t = i * inv_sr
        sample = 0.0

        # Part 1 (0..120ms): Snappy Vine Whip lash + crisp crack
        if t < 0.125:
            u = t / 0.125
            # Rapid upward whip sweep peaking at 48ms, then snapping down
            if t < 0.052:
                f_w = 340.0 + 1620.0 * ((t / 0.052) ** 1.3)
            else:
                f_w = 1960.0 * (2.0 ** (-2.1 * ((t - 0.052) / 0.073)))
            p_whip += f_w * inv_sr
            if p_whip >= 1.0:
                p_whip -= int(p_whip)
            pulse = (1.0 if p_whip < 0.25 else -1.0) - dc_25
            whip_env = math.sin(math.pi * (u ** 0.75)) * math.exp(-t / 0.070)

            # Sharp crack transient at ~48ms
            crack_env = math.exp(-((t - 0.048) / 0.009) ** 2)
            raw_w = noise_whip.next_sample(17500.0)
            hp_w = raw_w - 0.78 * prev_w
            prev_w = raw_w
            sample += pulse * whip_env * 0.44 + hp_w * (crack_env * 0.58 + whip_env * 0.18)

        # Part 2 (120..280ms): Sturdy boulder yank thump + taut pull scrape
        if t >= 0.115:
            ty = t - 0.115
            # Quick taut vine tug (115..145ms) leading into heavy boulder thump (138ms+)
            if ty < 0.032:
                f_t = 175.0 + 135.0 * (ty / 0.032)
                t_env = math.sin(math.pi * (ty / 0.032)) * 0.38
            else:
                tt = ty - 0.032
                f_t = 58.0 + 125.0 * math.exp(-tt / 0.022)
                t_env = (1.0 - math.exp(-tt / 0.003)) * math.exp(-tt / 0.052) * 0.85

            p_thump += f_t * inv_sr
            if p_thump >= 1.0:
                p_thump -= int(p_thump)
            tri = 4.0 * abs(p_thump - 0.5) - 1.0
            sub = math.sin(TWO_PI * p_thump)

            raw_g = noise_grit.next_sample(3400.0)
            lp_g += 0.20 * (raw_g - lp_g)
            g_env = (1.0 - math.exp(-max(0.0, ty - 0.028) / 0.012)) * math.exp(-max(0.0, ty - 0.035) / 0.055)
            sample += (tri * 0.52 + sub * 0.48) * t_env + lp_g * g_env * 0.36

        buf[i] = sample

    buf = lowpass_1pole(buf, cutoff_hz=5400.0)
    buf = soft_limit(buf, drive=1.15)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=16.0)
    return normalize_peak(buf, target_db=-3.0)


# ---------------------------------------------------------------------------
# 17. SFX: sfx_water.wav (~300ms Water Gun splash + steam extinguish hiss)
# ---------------------------------------------------------------------------

def generate_sfx_water() -> list:
    dur_s = 0.300
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_jet = LFSRNoise(seed=0x7A41, short_mode=False)
    noise_steam = LFSRNoise(seed=0x39E7, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    lp_jet = 0.0
    prev_jet = 0.0
    prev_steam = 0.0
    lp_steam = 0.0

    # Three bubbly Water Gun droplet bloops
    bubbles = [
        (0.012, 0.042, 360.0, 960.0, 0.34),
        (0.048, 0.044, 460.0, 1220.0, 0.36),
        (0.088, 0.046, 540.0, 1380.0, 0.32),
    ]
    b_phases = [0.0] * len(bubbles)

    for i in range(n):
        t = i * inv_sr
        u = t / dur_s

        # 1) Pressurized Water Gun splash jet (0..160ms)
        jet_env = (1.0 - math.exp(-t / 0.012)) * math.exp(-max(0.0, t - 0.045) / 0.058)
        raw_j = noise_jet.next_sample(14000.0 - 4000.0 * u)
        hp_j = raw_j - 0.62 * prev_jet
        prev_jet = raw_j
        lp_jet += (0.38 - 0.14 * u) * (hp_j - lp_jet)

        # 2) Bubbly water bloops
        bloop_sum = 0.0
        for idx, (st, bd, f0, f1, ba) in enumerate(bubbles):
            if st <= t < st + bd:
                bu = (t - st) / bd
                bf = f0 + (f1 - f0) * (bu ** 0.70)
                b_phases[idx] += bf * inv_sr
                b_env = math.sin(math.pi * bu) ** 0.85
                bloop_sum += math.sin(TWO_PI * b_phases[idx]) * b_env * ba

        # 3) Steam extinguish hiss blooming from 85ms..300ms
        steam_val = 0.0
        if t >= 0.080:
            ts = t - 0.080
            steam_env = (1.0 - math.exp(-ts / 0.025)) * math.exp(-ts / 0.105)
            raw_s = noise_steam.next_sample(18500.0)
            hp_s = raw_s - 0.84 * prev_steam
            prev_steam = raw_s
            lp_steam += 0.55 * (hp_s - lp_steam)
            steam_val = lp_steam * steam_env * 0.56

        buf[i] = lp_jet * jet_env * 0.62 + bloop_sum + steam_val

    buf = lowpass_1pole(buf, cutoff_hz=6800.0)
    buf = soft_limit(buf, drive=1.10)
    apply_fade(buf, fade_in_ms=2.0, fade_out_ms=24.0)
    return normalize_peak(buf, target_db=-3.2)


# ---------------------------------------------------------------------------
# 18. SFX: sfx_vault.wav (~220ms Quick Attack crisp dash zip + light landing)
# ---------------------------------------------------------------------------

def generate_sfx_vault() -> list:
    dur_s = 0.220
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_air = LFSRNoise(seed=0x5D83, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    p_zip = 0.0
    p_hop = 0.0
    dc_25 = 2.0 * 0.25 - 1.0
    prev_a = 0.0

    for i in range(n):
        t = i * inv_sr
        sample = 0.0

        # Part 1 (0..135ms): Crisp Quick Attack high-speed dash zip
        if t < 0.135:
            u = t / 0.135
            # Fast arched frequency zip (540 Hz -> 2300 Hz -> 1420 Hz)
            f_z = 540.0 + 1760.0 * math.sin(math.pi * (u ** 0.65))
            p_zip += f_z * inv_sr
            if p_zip >= 1.0:
                p_zip -= int(p_zip)
            pulse = (1.0 if p_zip < 0.25 else -1.0) - dc_25
            tri = 4.0 * abs(p_zip - 0.5) - 1.0
            zip_env = (1.0 - math.exp(-t / 0.004)) * math.exp(-t / 0.058)

            # High-speed wind slice swoosh
            raw_a = noise_air.next_sample(18000.0)
            hp_a = raw_a - 0.80 * prev_a
            prev_a = raw_a
            air_env = math.sin(math.pi * u) ** 1.3
            sample += (pulse * 0.42 + tri * 0.22) * zip_env + hp_a * air_env * 0.26

        # Part 2 (132..220ms): Light nimble landing hop tap
        if t >= 0.132:
            tl = t - 0.132
            f_h = 135.0 + 215.0 * math.exp(-tl / 0.016)
            p_hop += f_h * inv_sr
            if p_hop >= 1.0:
                p_hop -= int(p_hop)
            tri_h = 4.0 * abs(p_hop - 0.5) - 1.0
            hop_env = (1.0 - math.exp(-tl / 0.002)) * math.exp(-tl / 0.022)
            raw_l = noise_air.next_sample(11000.0)
            sample += tri_h * hop_env * 0.56 + raw_l * math.exp(-tl / 0.010) * 0.18

        buf[i] = sample

    # Crisp landing sparkle accent
    render_pulse_note(
        buf, start_s=0.136, dur_s=0.032, freq=note_freq("E6"), amp=0.18,
        duty=0.25, attack=0.002, decay=0.020, sustain=0.30, release=0.022,
        vib_depth_cents=0.0,
    )

    buf = lowpass_1pole(buf, cutoff_hz=6200.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=14.0)
    return normalize_peak(buf, target_db=-3.4)


# ---------------------------------------------------------------------------
# 19. SFX: sfx_mega_push.wav (~260ms Machop Strength heavy double-boulder quake)
# ---------------------------------------------------------------------------

def generate_sfx_mega_push() -> list:
    dur_s = 0.260
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise_grit = LFSRNoise(seed=0x6F3D, short_mode=True)
    noise_scrape = LFSRNoise(seed=0x2C5B, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    p_low = 0.0
    p_sub = 0.0
    p_steel1 = 0.0
    p_steel2 = 0.0
    lp_scrape = 0.0
    lp_grit = 0.0

    for i in range(n):
        t = i * inv_sr
        u = t / dur_s

        # Double seismic boulder impact: primary slam at 0ms + secondary heavy slam at 82ms
        imp1 = math.exp(-t / 0.060)
        imp2 = math.exp(-(t - 0.082) / 0.068) if t >= 0.082 else 0.0
        quake_env = min(1.30, imp1 * 0.90 + imp2 * 0.85)
        quake_mod = 0.82 + 0.18 * math.sin(TWO_PI * 32.0 * t)

        f_low = 44.0 + 92.0 * math.exp(-t / 0.028)
        if t >= 0.082:
            f_low += 74.0 * math.exp(-(t - 0.082) / 0.024)
        p_low += f_low * inv_sr
        p_sub += (f_low * 0.5) * inv_sr

        tri = 4.0 * abs((p_low % 1.0) - 0.5) - 1.0
        sub = math.sin(TWO_PI * p_sub)

        # Heavy steel clang overtones on both impacts
        p_steel1 += 286.0 * inv_sr
        p_steel2 += 431.0 * inv_sr
        clang_env = math.exp(-t / 0.026) * 0.34
        if t >= 0.082:
            clang_env += math.exp(-(t - 0.082) / 0.030) * 0.28
        steel = (math.sin(TWO_PI * p_steel1) + 0.65 * math.sin(TWO_PI * p_steel2)) * clang_env

        # Massive stone & steel grinding scrape
        scrape_env = (1.0 - math.exp(-t / 0.018)) * math.exp(-max(0.0, t - 0.090) / 0.078)
        raw_s = noise_scrape.next_sample(5800.0 - 2400.0 * u)
        lp_scrape += 0.20 * (raw_s - lp_scrape)

        raw_g = noise_grit.next_sample(1650.0 - 650.0 * u)
        lp_grit += 0.18 * (raw_g - lp_grit)

        buf[i] = (
            (tri * 0.52 + sub * 0.44) * quake_env * quake_mod
            + steel
            + lp_scrape * scrape_env * 0.50
            + lp_grit * scrape_env * 0.34
        )

    buf = lowpass_1pole(buf, cutoff_hz=2900.0)
    buf = soft_limit(buf, drive=1.25)
    apply_fade(buf, fade_in_ms=2.0, fade_out_ms=18.0)
    return normalize_peak(buf, target_db=-2.6)


# ---------------------------------------------------------------------------
# 20. SFX: sfx_splash.wav (~90ms Squirtle gentle water wade splash step)
# ---------------------------------------------------------------------------

def generate_sfx_splash() -> list:
    dur_s = 0.090
    n = int(round(dur_s * SAMPLE_RATE))
    buf = [0.0] * n
    noise = LFSRNoise(seed=0x4E9B, short_mode=False)
    inv_sr = 1.0 / SAMPLE_RATE

    p_drop = 0.0
    prev_n = 0.0
    lp_n = 0.0

    for i in range(n):
        t = i * inv_sr
        u = t / dur_s

        # Gentle water wade droplet chirp (340 Hz -> 820 Hz)
        f_d = 340.0 + 480.0 * (u ** 0.72)
        p_drop += f_d * inv_sr
        drop_env = math.sin(math.pi * min(1.0, t / 0.055)) * math.exp(-t / 0.028) if t < 0.055 else 0.0
        drop = math.sin(TWO_PI * p_drop) * drop_env * 0.52

        # Soft band-passed water surface swish
        raw = noise.next_sample(13500.0 - 3500.0 * u)
        hp = raw - 0.70 * prev_n
        prev_n = raw
        lp_n += 0.36 * (hp - lp_n)
        swish_env = (1.0 - math.exp(-t / 0.008)) * math.exp(-t / 0.028)

        buf[i] = drop + lp_n * swish_env * 0.58

    buf = lowpass_1pole(buf, cutoff_hz=5200.0)
    apply_fade(buf, fade_in_ms=1.5, fade_out_ms=12.0)
    return normalize_peak(buf, target_db=-6.5)


# ---------------------------------------------------------------------------
# Main generator & verification
# ---------------------------------------------------------------------------

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    out_dir = os.path.normpath(os.path.join(script_dir, "..", "assets", "audio"))
    os.makedirs(out_dir, exist_ok=True)

    generators = [
        ("bgm_overworld.wav", generate_bgm_overworld),
        ("sfx_step.wav", generate_sfx_step),
        ("sfx_push.wav", generate_sfx_push),
        ("sfx_goal_lock.wav", generate_sfx_goal_lock),
        ("sfx_ice_slide.wav", generate_sfx_ice_slide),
        ("sfx_warp.wav", generate_sfx_warp),
        ("sfx_gate_open.wav", generate_sfx_gate_open),
        ("sfx_bump.wav", generate_sfx_bump),
        ("sfx_undo.wav", generate_sfx_undo),
        ("sfx_victory.wav", generate_sfx_victory),
        ("sfx_ui_move.wav", generate_sfx_ui_move),
        ("sfx_ui_confirm.wav", generate_sfx_ui_confirm),
        ("sfx_switch_poke.wav", generate_sfx_switch_poke),
        ("sfx_thunder.wav", generate_sfx_thunder),
        ("sfx_flame.wav", generate_sfx_flame),
        ("sfx_vine.wav", generate_sfx_vine),
        ("sfx_water.wav", generate_sfx_water),
        ("sfx_vault.wav", generate_sfx_vault),
        ("sfx_mega_push.wav", generate_sfx_mega_push),
        ("sfx_splash.wav", generate_sfx_splash),
    ]

    print(f"Generating {len(generators)} GBA/Pokemon chiptune WAV files in: {out_dir}")
    for filename, fn in generators:
        samples = fn()
        out_path = os.path.join(out_dir, filename)
        write_wav(out_path, samples)
        peak = max((abs(x) for x in samples), default=0.0)
        rms = math.sqrt(sum(x * x for x in samples) / max(1, len(samples)))
        peak_db = 20.0 * math.log10(max(peak, 1e-9))
        rms_db = 20.0 * math.log10(max(rms, 1e-9))
        dur_ms = (len(samples) / SAMPLE_RATE) * 1000.0
        size_bytes = os.path.getsize(out_path)
        print(
            f"  [OK] {filename:<20s} | {dur_ms:7.1f} ms | "
            f"peak {peak_db:5.1f} dB | rms {rms_db:5.1f} dB | {size_bytes:,} bytes"
        )


if __name__ == "__main__":
    main()
