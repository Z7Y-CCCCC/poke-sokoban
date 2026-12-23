#!/usr/bin/env python3
"""Generate v3.0 32x32 RGBA GBA pixel-art mechanic tiles & 2 master chapter biomes.

Produces 20 crisp 32x32 RGBA PNGs in assets/tiles/ without overwriting any V1/V2 tiles
or modifying pokemon_roster.json:

  1. 10 New V3 Mechanic Tiles:
     - thin_ice.png
     - berry_tile.png
     - ledge_down.png, ledge_up.png, ledge_left.png, ledge_right.png
     - phase_even_open.png, phase_even_closed.png
     - phase_odd_open.png, phase_odd_closed.png

  2. 2 New V3 Master Chapter Biomes (5 tiles each: floor, floor_alt, wall, boulder, boulder_goal):
     - twinleaf_coop (Ch 11 双子协战塔)
     - mt_silver_master (Ch 12 白银大师秘境)
"""

from __future__ import annotations

import math
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

PROJECT_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_ROOT / "assets"
KENNEY_DIR = ASSETS_DIR / "third_party" / "kenney"
ITEMS_DIR = ASSETS_DIR / "items"
TILES_DIR = ASSETS_DIR / "tiles"

EXPECTED_V3_TILES: list[str] = [
    # 10 V3 Mechanic Tiles
    "thin_ice.png",
    "berry_tile.png",
    "ledge_down.png",
    "ledge_up.png",
    "ledge_left.png",
    "ledge_right.png",
    "phase_even_open.png",
    "phase_even_closed.png",
    "phase_odd_open.png",
    "phase_odd_closed.png",
    # Ch 11 twinleaf_coop
    "twinleaf_coop_floor.png",
    "twinleaf_coop_floor_alt.png",
    "twinleaf_coop_wall.png",
    "twinleaf_coop_boulder.png",
    "twinleaf_coop_boulder_goal.png",
    # Ch 12 mt_silver_master
    "mt_silver_master_floor.png",
    "mt_silver_master_floor_alt.png",
    "mt_silver_master_wall.png",
    "mt_silver_master_boulder.png",
    "mt_silver_master_boulder_goal.png",
]


# ---------------------------------------------------------------------------
# Pixel-Art Helper Primitives (matching build_v2_tiles.py craftsmanship)
# ---------------------------------------------------------------------------


def clamp8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def crop_kenney_tile(sheet: Image.Image, col: int, row: int, size: int = 16, scale: int = 2) -> Image.Image:
    """Crop a 16x16 Kenney tile and nearest-neighbor upscale to 32x32."""
    tile = sheet.crop((col * size, row * size, (col + 1) * size, (row + 1) * size)).convert("RGBA")
    if scale != 1:
        tile = tile.resize((size * scale, size * scale), Image.Resampling.NEAREST)
    return tile


def remap_by_luminance(
    img: Image.Image,
    palette: list[tuple[int, int, int]],
    min_lum: float = 0.15,
    max_lum: float = 0.90,
) -> Image.Image:
    """Map grayscale luminance of a Kenney tile cleanly onto an ordered crisp pixel palette."""
    out = img.convert("RGBA").copy()
    px = out.load()
    w, h = out.size
    n = len(palette) - 1
    span = max(0.01, max_lum - min_lum)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            t = max(0.0, min(1.0, (lum - min_lum) / span))
            pos = t * n
            idx = min(n - 1, int(pos))
            frac = pos - idx
            c0 = palette[idx]
            c1 = palette[idx + 1]
            px[x, y] = (
                clamp8(c0[0] + (c1[0] - c0[0]) * frac),
                clamp8(c0[1] + (c1[1] - c0[1]) * frac),
                clamp8(c0[2] + (c1[2] - c0[2]) * frac),
                a,
            )
    return out


def add_subtle_seam(
    img: Image.Image,
    highlight_alpha: int = 24,
    shadow_alpha: int = 36,
    corner_dot_alpha: int = 18,
) -> Image.Image:
    """Add a clean subtle 1px bevel seam so 32x32 Sokoban grid cells are pleasantly readable."""
    base = img.convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    w, h = base.size
    d.line([(0, 0), (w - 2, 0)], fill=(255, 255, 255, highlight_alpha))
    d.line([(0, 1), (0, h - 2)], fill=(255, 255, 255, highlight_alpha // 2))
    d.line([(0, h - 1), (w - 1, h - 1)], fill=(12, 16, 28, shadow_alpha))
    d.line([(w - 1, 0), (w - 1, h - 2)], fill=(12, 16, 28, shadow_alpha))
    if corner_dot_alpha > 0:
        d.point((w - 1, h - 1), fill=(12, 16, 28, min(255, shadow_alpha + corner_dot_alpha)))
    return Image.alpha_composite(base, overlay)


def add_wall_bevel(
    img: Image.Image,
    top_highlight: tuple[int, int, int, int],
    bottom_shadow: tuple[int, int, int, int],
    border_dark: tuple[int, int, int, int],
) -> Image.Image:
    """Give a 32x32 wall tile crisp 2.5D top-down GBA Pokemon-style wall depth."""
    base = img.convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    d.rectangle([0, 0, 31, 1], fill=top_highlight)
    d.rectangle([0, 28, 31, 31], fill=bottom_shadow)
    d.rectangle([0, 0, 31, 31], outline=border_dark)
    return Image.alpha_composite(base, overlay)


def composite_overlay(img: Image.Image, draw_fn: Any) -> Image.Image:
    """Draw semi-transparent accents onto a transparent layer and alpha-composite cleanly."""
    base = img.convert("RGBA")
    ov = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(ov))
    return Image.alpha_composite(base, ov)


def draw_pokeball_crest_16(px: Any, ox: int = 0, oy: int = 0) -> None:
    """Draw a crisp 6x6 glowing Poke Ball crest onto a 16x16 logical pixel grid."""
    crest_pixels = [
        (6, 5, (242, 74, 68)),
        (7, 5, (255, 118, 96)),
        (8, 5, (255, 118, 96)),
        (9, 5, (220, 56, 56)),
        (5, 6, (235, 66, 62)),
        (6, 6, (255, 134, 112)),
        (7, 6, (255, 154, 128)),
        (8, 6, (242, 74, 68)),
        (9, 6, (220, 56, 56)),
        (10, 6, (196, 44, 48)),
        (5, 7, (68, 40, 16)),
        (6, 7, (68, 40, 16)),
        (7, 7, (255, 252, 220)),
        (8, 7, (255, 252, 220)),
        (9, 7, (68, 40, 16)),
        (10, 7, (68, 40, 16)),
        (5, 8, (236, 232, 212)),
        (6, 8, (255, 250, 232)),
        (7, 8, (255, 252, 220)),
        (8, 8, (255, 252, 220)),
        (9, 8, (242, 236, 214)),
        (10, 8, (216, 206, 178)),
        (6, 9, (245, 240, 220)),
        (7, 9, (255, 252, 236)),
        (8, 9, (245, 240, 220)),
        (9, 9, (216, 206, 178)),
        (7, 10, (228, 218, 188)),
        (8, 10, (210, 196, 162)),
    ]
    for cx, cy, col in crest_pixels:
        px[cx + ox, cy + oy] = (*col, 255)


def build_boulder_tile(
    rock_mask_16: Image.Image,
    palette: dict[str, tuple[int, int, int]],
    accent_dots: list[tuple[int, int, tuple[int, int, int]]] | None = None,
    goal_locked: bool = False,
) -> Image.Image:
    """Build a crisp 32x32 Pokemon Strength boulder (16x16 logical grid upscaled 2x nearest)."""
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()

    outline = palette["outline"]
    dark = palette["dark"]
    mid = palette["mid"]
    light = palette["light"]
    hi = palette["highlight"]
    rim = palette.get("rim", light)
    rock_px = rock_mask_16.convert("RGBA").load()

    for y in range(12, 16):
        for x in range(2, 14):
            dx = (x - 7.5) / 5.8
            dy = (y - 13.6) / 1.9
            if dx * dx + dy * dy <= 1.0:
                px[x, y] = (14, 16, 26, 110)

    def in_boulder(x: int, y: int) -> bool:
        dx = (x - 7.5) / 5.7
        dy = (y - 7.8) / 5.5
        r_dist = (abs(dx) ** 2.35 + abs(dy) ** 2.35) ** (1.0 / 2.35)
        k_alpha = rock_px[min(15, max(0, x)), min(15, max(0, y))][3]
        bonus = 0.04 if k_alpha > 128 else -0.02
        return r_dist <= (1.0 + bonus)

    mask = [[in_boulder(x, y) for x in range(16)] for y in range(16)]

    for y in range(16):
        for x in range(16):
            if not mask[y][x]:
                continue
            is_edge = any(
                nx < 0 or nx >= 16 or ny < 0 or ny >= 16 or not mask[ny][nx]
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
            )
            if is_edge:
                px[x, y] = (120, 74, 12, 255) if goal_locked else (*outline, 255)
                continue

            is_inner_rim = False
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + ox, y + oy
                if 0 <= nx < 16 and 0 <= ny < 16 and mask[ny][nx]:
                    for ox2, oy2 in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx2, ny2 = nx + ox2, ny + oy2
                        if nx2 < 0 or nx2 >= 16 or ny2 < 0 or ny2 >= 16 or not mask[ny2][nx2]:
                            is_inner_rim = True
                            break
                if is_inner_rim:
                    break

            nx = (x - 7.5) / 5.5
            ny = (y - 7.5) / 5.5
            light_val = -0.58 * nx - 0.72 * ny
            kr, kg, kb, ka = rock_px[x, y]
            grain = (((kr + kg + kb) / 765.0) - 0.5) * 0.25 if ka > 0 else 0.0
            score = light_val + grain

            if goal_locked and is_inner_rim:
                px[x, y] = (255, 224, 96, 255) if (x + y) % 2 == 0 else (245, 184, 46, 255)
            elif score > 0.42:
                px[x, y] = (*hi, 255)
            elif score > 0.05:
                px[x, y] = (*light, 255)
            elif score > -0.35:
                px[x, y] = (*mid, 255)
            else:
                px[x, y] = (*dark, 255)

            if not goal_locked and y == 3 and 5 <= x <= 10 and mask[y][x]:
                px[x, y] = (*hi, 255)
            if not goal_locked and is_inner_rim and ny > 0.45:
                px[x, y] = (*rim, 255)

    if not goal_locked:
        px[5, 8] = (*dark, 255)
        px[6, 9] = (*dark, 255)
        px[7, 9] = (*dark, 255)
        px[10, 6] = (*dark, 255)
        px[11, 7] = (*dark, 255)
        px[5, 4] = (*hi, 255)
        px[6, 4] = (*hi, 255)
        px[4, 5] = (*hi, 255)
        if accent_dots:
            for ax, ay, col in accent_dots:
                if 0 <= ax < 16 and 0 <= ay < 16 and mask[ay][ax]:
                    px[ax, ay] = (*col, 255)
    else:
        for y in range(16):
            for x in range(16):
                if not mask[y][x]:
                    continue
                r, gg, b, a = px[x, y]
                if (r, gg, b) not in {(120, 74, 12), (255, 224, 96), (245, 184, 46)}:
                    px[x, y] = (
                        clamp8(r * 0.70 + 255 * 0.30),
                        clamp8(gg * 0.72 + 210 * 0.28),
                        clamp8(b * 0.55 + 70 * 0.45),
                        a,
                    )
        draw_pokeball_crest_16(px)
        for sx, sy in ((2, 3), (13, 3), (13, 11), (2, 11)):
            px[sx, sy] = (255, 246, 168, 230)

    return g.resize((32, 32), Image.Resampling.NEAREST)


def draw_pixel_path(
    px: Any,
    points: list[tuple[int, int]],
    color: tuple[int, int, int, int],
    w: int = 32,
    h: int = 32,
) -> list[tuple[int, int]]:
    """Draw a crisp 1px Bresenham polyline through waypoints and return all plotted pixels."""
    plotted: list[tuple[int, int]] = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        dx = abs(x1 - x0)
        dy = -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        cx, cy = x0, y0
        while True:
            if 0 <= cx < w and 0 <= cy < h:
                px[cx, cy] = color
                plotted.append((cx, cy))
            if cx == x1 and cy == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                cx += sx
            if e2 <= dx:
                err += dx
                cy += sy
    return plotted


# ---------------------------------------------------------------------------
# Section 1: 10 New V3 Mechanic Tiles (32x32 RGBA)
# ---------------------------------------------------------------------------


def make_thin_ice() -> Image.Image:
    """Translucent pale-cyan fragile thin ice with jagged cracks & dark water peeking beneath."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()

    # Underlying deep sapphire water (peeking darkly through chipped corners & crack lines)
    water_deep = (18, 72, 148, 255)
    water_mid = (28, 102, 186, 255)
    water_ripple = (52, 144, 218, 255)

    # Translucent pale-cyan thin ice palette (distinctly thinner & more fragile than solid ice_tile)
    ice_base = (158, 224, 248, 232)
    ice_pale = (186, 238, 255, 236)
    ice_frost = (218, 248, 255, 244)
    ice_edge_dk = (48, 128, 192, 245)
    ice_edge_hi = (232, 252, 255, 248)

    # 1. Fill deep water base with subtle ripples
    for y in range(32):
        for x in range(32):
            wave = math.sin(x * 0.42 + y * 0.25)
            if (y % 6 == 2) and wave > 0.25:
                px[x, y] = water_ripple
            elif (y % 6 in (4, 5)) and wave < -0.1:
                px[x, y] = water_deep
            else:
                px[x, y] = water_mid

    # 2. Thin translucent ice crust mask (chipped/eroded corners show dark water right beneath!)
    chipped_corners = {
        (0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (0, 2),
        (31, 0), (30, 0), (31, 1), (30, 1),
        (0, 31), (1, 31), (0, 30),
        (31, 31), (30, 31), (29, 31), (31, 30), (30, 30), (31, 29),
        # Tiny water-eroded edge nicks
        (12, 0), (13, 0), (31, 16), (31, 17), (0, 19), (18, 31), (19, 31),
    }

    ice_layer = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    ipx = ice_layer.load()

    for y in range(32):
        for x in range(32):
            if (x, y) in chipped_corners:
                continue
            # Distance from center subtly thins the ice toward the fractured center
            dist = math.hypot(x - 15.5, y - 15.5)
            is_border = (
                x in (0, 31)
                or y in (0, 31)
                or any((x + ox, y + oy) in chipped_corners for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)))
            )
            if is_border:
                ipx[x, y] = ice_edge_dk
            elif x == 1 or y == 1 or (x == 2 and y < 28) or (y == 2 and x < 28):
                ipx[x, y] = ice_edge_hi if (x + y) % 3 != 0 else ice_frost
            elif dist < 6.2:
                # Slightly darker translucent center showing water depth underneath stress point
                ipx[x, y] = (128, 204, 240, 206)
            elif (x + y) % 7 == 0 and dist > 7.0:
                ipx[x, y] = ice_frost
            elif (x * 3 + y * 5) % 11 < 4:
                ipx[x, y] = ice_pale
            else:
                ipx[x, y] = ice_base

    # Subtle frosty surface glints (much smaller & sharper than solid ice_tile's wide glare bars)
    for gx, gy in (
        (5, 6), (6, 5), (7, 5),
        (23, 7), (24, 6),
        (6, 25), (7, 24),
        (24, 23), (25, 22),
    ):
        ipx[gx, gy] = (244, 254, 255, 245)

    comp = Image.alpha_composite(img, ice_layer)
    cpx = comp.load()

    # 3. Crisp jagged fracture spiderweb radiating from stress center (15, 16)
    crack_paths: list[list[tuple[int, int]]] = [
        # Main fractures from center to edges
        [(15, 16), (12, 13), (11, 10), (7, 8), (5, 4), (2, 2)],
        [(15, 16), (18, 14), (21, 12), (24, 11), (27, 7), (30, 4)],
        [(15, 16), (13, 19), (10, 21), (8, 25), (4, 27), (2, 29)],
        [(15, 16), (19, 18), (22, 20), (25, 24), (28, 27)],
        [(15, 16), (15, 11), (14, 7), (13, 1)],
        [(15, 16), (16, 21), (17, 26), (18, 30)],
        # Secondary branching hairline cracks
        [(11, 10), (8, 12), (4, 13), (1, 15)],
        [(21, 12), (23, 15), (27, 16), (30, 17)],
        [(10, 21), (6, 20), (3, 21)],
        [(22, 20), (25, 19), (29, 20)],
    ]

    crack_water_core = (16, 58, 128, 255)
    crack_water_mid = (30, 96, 178, 255)
    crack_bevel_hi = (246, 255, 255, 255)

    all_crack_px: set[tuple[int, int]] = set()
    for path in crack_paths:
        pts = draw_pixel_path(cpx, path, crack_water_mid)
        all_crack_px.update(pts)

    # Widen the central stress impact shatter pocket so dark water visibly peeks through!
    shatter_dark = [
        (14, 15), (15, 15), (16, 15),
        (14, 16), (15, 16), (16, 16), (17, 16),
        (15, 17), (16, 17),
        (12, 13), (13, 14), (18, 14), (19, 17), (13, 18), (15, 12),
    ]
    for sx, sy in shatter_dark:
        cpx[sx, sy] = crack_water_core
        all_crack_px.add((sx, sy))

    # Crisp 1px bright white frosted edge bevel along one side of every crack
    for cx, cy in sorted(all_crack_px):
        # Put icy white highlight to the bottom-right / top-right where not another crack
        hx, hy = cx + 1, cy
        if 1 <= hx <= 30 and 1 <= hy <= 30 and (hx, hy) not in all_crack_px and (hx, hy) not in chipped_corners:
            cpx[hx, hy] = crack_bevel_hi
        elif 1 <= cx <= 30 and 1 <= cy - 1 <= 30 and (cx, cy - 1) not in all_crack_px and (cx, cy - 1) not in chipped_corners:
            cpx[cx, cy - 1] = (232, 252, 255, 235)

    # Re-stamp deepest water-gap pixels at the central fracture core so it stays ultra-crisp
    for sx, sy in ((15, 15), (15, 16), (16, 16), (14, 16), (15, 17)):
        cpx[sx, sy] = (12, 48, 114, 255)

    # Subtle water highlight glint inside the central fracture water hole
    cpx[16, 15] = (68, 162, 232, 255)

    return comp


def make_berry_tile() -> Image.Image:
    """Sunlit moss/meadow pedestal ring holding the native pixel-art blue Oran Berry + PP sparkles."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()

    # 1. Soft ground shadow beneath sunlit moss pedestal ring
    for y in range(18, 31):
        for x in range(3, 29):
            dx = (x - 15.5) / 12.6
            dy = (y - 24.4) / 5.4
            if dx * dx + dy * dy <= 1.0:
                px[x, y] = (14, 28, 18, 108)

    # 2. Sunlit moss / meadow pedestal ring (oval cradle at y=13..28, x=3..28)
    outline_dk = (28, 66, 30, 255)
    moss_dk = (48, 122, 46, 255)
    moss_md = (84, 176, 62, 255)
    moss_lt = (138, 218, 82, 255)
    moss_hi = (196, 244, 122, 255)
    inner_cream = (224, 246, 182, 255)
    inner_glow = (176, 232, 248, 220)

    ring_mask = [[False] * 32 for _ in range(32)]
    for y in range(12, 29):
        for x in range(3, 29):
            dx = (x - 15.5) / 12.2
            dy = (y - 20.6) / 6.9
            if dx * dx + dy * dy <= 1.0:
                ring_mask[y][x] = True

    for y in range(12, 29):
        for x in range(3, 29):
            if not ring_mask[y][x]:
                continue
            is_edge = any(
                nx < 0 or nx >= 32 or ny < 0 or ny >= 32 or not ring_mask[ny][nx]
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
            )
            if is_edge:
                px[x, y] = outline_dk
                continue

            dx = (x - 15.5) / 12.2
            dy = (y - 20.6) / 6.9
            r = math.hypot(dx, dy)

            if r < 0.56:
                # Sunlit inner pedestal basin with subtle azure PP reflection under berry
                px[x, y] = inner_glow if r < 0.34 else inner_cream
            elif r < 0.72:
                # Bright sunlit moss inner bevel lip
                px[x, y] = moss_hi if dy < 0.1 else moss_lt
            else:
                # Outer lush moss rim with top-left sunlight shading
                if dy < -0.15:
                    px[x, y] = moss_lt if (x + y) % 3 != 0 else moss_hi
                elif dy < 0.45:
                    px[x, y] = moss_md if (x + y) % 4 != 0 else moss_lt
                else:
                    px[x, y] = moss_dk

    # Little sunlit meadow clover leaves & tiny golden flower buds around the moss ring
    leaf_accents = [
        # Left leaf tuft
        (4, 18, moss_hi), (5, 17, moss_hi), (5, 18, moss_lt), (3, 19, outline_dk),
        # Right leaf tuft
        (26, 17, moss_lt), (27, 18, moss_md), (28, 19, outline_dk),
        # Bottom-left tiny meadow blossom (golden-white)
        (8, 25, (255, 240, 128, 255)), (9, 25, (255, 252, 214, 255)), (8, 26, (238, 184, 54, 255)),
        # Bottom-right tiny meadow blossom
        (22, 24, (255, 252, 214, 255)), (23, 24, (255, 224, 96, 255)), (23, 25, (238, 184, 54, 255)),
    ]
    for lx, ly, lcol in leaf_accents:
        px[lx, ly] = lcol

    # Soft shadow cast by berry onto the pedestal center
    for y in range(19, 24):
        for x in range(10, 22):
            dx = (x - 15.5) / 5.8
            dy = (y - 21.4) / 2.2
            if dx * dx + dy * dy <= 1.0:
                r0, g0, b0, a0 = px[x, y]
                px[x, y] = (clamp8(r0 * 0.62), clamp8(g0 * 0.66), clamp8(b0 * 0.72), a0)

    # 3. Composite the crisp native Oran Berry sprite from assets/items/oran-berry.png!
    berry_path = ITEMS_DIR / "oran-berry.png"
    berry_raw = Image.open(berry_path).convert("RGBA")
    bbox = berry_raw.getbbox()
    assert bbox is not None, "oran-berry.png appears completely empty!"
    berry_crop = berry_raw.crop(bbox)  # 19x18 native crisp GBA pixel sprite

    # Center cleanly on the moss pedestal (elevated nicely so it pops as a pickup!)
    bx = (32 - berry_crop.width) // 2  # 6
    by = 4  # sits at y=4..22 right inside the sunlit moss ring
    berry_layer = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    berry_layer.paste(berry_crop, (bx, by))
    comp = Image.alpha_composite(img, berry_layer)
    cpx = comp.load()

    # 4. Crisp pixel "+1 PP" cyan-gold sparkle stars around the Oran Berry!
    def draw_sparkle(cx: int, cy: int, core: tuple[int, int, int, int], ray: tuple[int, int, int, int]) -> None:
        cpx[cx, cy] = core
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            if 0 <= cx + ox < 32 and 0 <= cy + oy < 32:
                cpx[cx + ox, cy + oy] = ray

    # Prominent top-left cyan-white star sparkle
    draw_sparkle(5, 6, (255, 255, 255, 255), (122, 242, 255, 245))
    # Bright top-right golden-white star sparkle
    draw_sparkle(26, 7, (255, 255, 232, 255), (255, 224, 96, 245))
    # Subtle lower-right cyan glint dot
    draw_sparkle(27, 14, (240, 254, 255, 255), (96, 218, 255, 210))
    # Tiny crisp floating pixel glints
    cpx[11, 2] = (174, 246, 255, 235)
    cpx[21, 3] = (255, 244, 168, 235)

    return comp


def make_ledge_tile(direction: str) -> Image.Image:
    """Authentic GBA Pokemon FireRed/Emerald one-way grassy cliff ledge with drop shadow & carved chevron."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()

    # Classic GBA FireRed/Emerald grassy ridge & terracotta-earth cliff palette
    grass_outline = (26, 70, 32, 255)
    grass_dk = (48, 126, 52, 255)
    grass_md = (86, 178, 68, 255)
    grass_lt = (138, 218, 86, 255)
    grass_hi = (192, 244, 118, 255)

    cliff_outline = (52, 30, 16, 255)
    cliff_dk = (92, 56, 30, 255)
    cliff_md = (138, 88, 48, 255)
    cliff_lt = (176, 122, 72, 255)
    cliff_hi = (206, 154, 98, 255)

    chev_outline = (42, 24, 12, 255)
    chev_main = (248, 238, 184, 255)
    chev_bright = (255, 252, 224, 255)

    if direction == "down":
        # Full-width horizontal ledge: grassy top lip (y=6..13), earthen cliff face (y=14..23),
        # crisp drop shadow on bottom landing side (y=24..28)
        for x in range(32):
            # Subtle organic grass-tuft height wobble at top and overhanging lip
            top_y = 6 if (x % 4 in (1, 2)) else 7
            lip_y = 14 if (x % 6 in (1, 2, 4)) else 13
            base_y = 23

            # Top grass outline
            px[x, top_y] = grass_outline
            # Lush grassy raised ridge top
            for y in range(top_y + 1, lip_y):
                if y == top_y + 1:
                    px[x, y] = grass_hi if (x % 3 != 0) else grass_lt
                elif y <= top_y + 3:
                    px[x, y] = grass_lt if ((x + y) % 4 != 0) else grass_md
                else:
                    px[x, y] = grass_md if ((x * 2 + y) % 5 != 0) else grass_dk

            # Grass overhang edge & shadow line on cliff top
            px[x, lip_y] = grass_dk
            px[x, lip_y + 1] = grass_outline

            # Terracotta earthen cliff face with subtle vertical strata
            for y in range(lip_y + 2, base_y):
                is_rib = (x % 8 in (2, 3))
                if y == lip_y + 2:
                    px[x, y] = cliff_dk  # shadow tucked right beneath grass overhang
                elif y <= lip_y + 4:
                    px[x, y] = cliff_lt if is_rib else cliff_md
                elif y == base_y - 1:
                    px[x, y] = cliff_dk
                else:
                    px[x, y] = cliff_hi if (is_rib and y == lip_y + 5) else (cliff_md if (x + y) % 3 != 0 else cliff_dk)

            # Dark cliff base outline
            px[x, base_y] = cliff_outline

            # Crisp 2.5D drop shadow on landing side (bottom)
            px[x, 24] = (16, 22, 30, 150)
            px[x, 25] = (16, 22, 30, 118)
            px[x, 26] = (16, 22, 30, 82)
            px[x, 27] = (16, 22, 30, 44)
            if x % 2 == 0:
                px[x, 28] = (16, 22, 30, 22)

        # Carved downward chevron (`v`) centered on the cliff lip (x=11..20, y=15..21)
        chev_pts: set[tuple[int, int]] = set()
        for dx in range(0, 5):
            cy = 20 - dx
            for cx in (15 - dx, 16 + dx):
                chev_pts.add((cx, cy))
                chev_pts.add((cx, cy - 1))
        for cx, cy in chev_pts:
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if (cx + ox, cy + oy) not in chev_pts:
                    px[cx + ox, cy + oy] = chev_outline
        for dx in range(0, 5):
            cy = 20 - dx
            for cx in (15 - dx, 16 + dx):
                px[cx, cy - 1] = chev_bright
                px[cx, cy] = chev_main

    elif direction == "up":
        # Full-width horizontal ledge for jumping UP:
        # Drop shadow on TOP landing side (y=3..7), crisp north cliff edge (y=8..14),
        # lush grassy raised ridge face (y=15..24) with upward chevron (`^`)!
        for x in range(32):
            top_cliff = 8
            ridge_top = 14 if (x % 6 in (1, 2, 4)) else 15
            bot_y = 25 if (x % 4 in (1, 2)) else 24

            # Drop shadow cast onto the TOP landing side
            if x % 2 == 0:
                px[x, 3] = (16, 22, 30, 24)
            px[x, 4] = (16, 22, 30, 48)
            px[x, 5] = (16, 22, 30, 86)
            px[x, 6] = (16, 22, 30, 126)
            px[x, 7] = (16, 22, 30, 158)

            # Dark cliff drop edge facing UP
            px[x, top_cliff] = cliff_outline
            for y in range(top_cliff + 1, ridge_top):
                is_rib = (x % 8 in (2, 3))
                if y == top_cliff + 1:
                    px[x, y] = cliff_hi if is_rib else cliff_lt
                elif y == ridge_top - 1:
                    px[x, y] = cliff_dk
                else:
                    px[x, y] = cliff_lt if is_rib else cliff_md

            # Lush grassy raised ridge lip behind the north drop
            px[x, ridge_top] = grass_outline
            for y in range(ridge_top + 1, bot_y):
                if y <= ridge_top + 2:
                    px[x, y] = grass_hi if (x % 3 != 0) else grass_lt
                elif y <= ridge_top + 5:
                    px[x, y] = grass_lt if ((x + y) % 4 != 0) else grass_md
                else:
                    px[x, y] = grass_md if ((x + y) % 3 != 0) else grass_dk
            px[x, bot_y] = grass_outline

        # Carved upward chevron (`^`) centered on the grassy/cliff lip (x=11..20, y=10..17)
        chev_pts = set()
        for dx in range(0, 5):
            cy = 11 + dx
            for cx in (15 - dx, 16 + dx):
                chev_pts.add((cx, cy))
                chev_pts.add((cx, cy + 1))
        for cx, cy in chev_pts:
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if (cx + ox, cy + oy) not in chev_pts:
                    px[cx + ox, cy + oy] = chev_outline
        for dx in range(0, 5):
            cy = 11 + dx
            for cx in (15 - dx, 16 + dx):
                px[cx, cy] = chev_bright
                px[cx, cy + 1] = chev_main

    elif direction == "right":
        # Full-height vertical ledge for jumping RIGHT:
        # Raised grassy ridge on left (x=6..14), earthen cliff face (x=15..23),
        # crisp drop shadow on RIGHT landing side (x=24..28)
        for y in range(32):
            left_x = 6 if (y % 4 in (1, 2)) else 7
            lip_x = 14 if (y % 6 in (1, 2, 4)) else 13
            base_x = 23

            px[left_x, y] = grass_outline
            for x in range(left_x + 1, lip_x):
                if x <= left_x + 2:
                    px[x, y] = grass_hi if (y % 3 != 0) else grass_lt
                elif x <= left_x + 4:
                    px[x, y] = grass_lt if ((x + y) % 4 != 0) else grass_md
                else:
                    px[x, y] = grass_md if ((x + y * 2) % 5 != 0) else grass_dk

            px[lip_x, y] = grass_dk
            px[lip_x + 1, y] = grass_outline

            for x in range(lip_x + 2, base_x):
                is_rib = (y % 8 in (2, 3))
                if x == lip_x + 2:
                    px[x, y] = cliff_dk
                elif x <= lip_x + 4:
                    px[x, y] = cliff_lt if is_rib else cliff_md
                elif x == base_x - 1:
                    px[x, y] = cliff_dk
                else:
                    px[x, y] = cliff_hi if (is_rib and x == lip_x + 5) else (cliff_md if (x + y) % 3 != 0 else cliff_dk)

            px[base_x, y] = cliff_outline

            # Drop shadow cast onto RIGHT landing side
            px[24, y] = (16, 22, 30, 150)
            px[25, y] = (16, 22, 30, 118)
            px[26, y] = (16, 22, 30, 82)
            px[27, y] = (16, 22, 30, 44)
            if y % 2 == 0:
                px[28, y] = (16, 22, 30, 22)

        # Carved right-pointing chevron (`>`) centered on cliff lip (x=15..20, y=11..20)
        chev_pts = set()
        for dy in range(0, 5):
            cx = 20 - dy
            for cy in (15 - dy, 16 + dy):
                chev_pts.add((cx, cy))
                chev_pts.add((cx - 1, cy))
        for cx, cy in chev_pts:
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if (cx + ox, cy + oy) not in chev_pts:
                    px[cx + ox, cy + oy] = chev_outline
        for dy in range(0, 5):
            cx = 20 - dy
            for cy in (15 - dy, 16 + dy):
                px[cx - 1, cy] = chev_bright
                px[cx, cy] = chev_main

    elif direction == "left":
        # Full-height vertical ledge for jumping LEFT:
        # Drop shadow on LEFT landing side (x=3..7), earthen cliff face (x=8..16),
        # raised grassy ridge on right (x=17..25)
        for y in range(32):
            base_x = 8
            lip_x = 17 if (y % 6 in (1, 2, 4)) else 18
            right_x = 25 if (y % 4 in (1, 2)) else 24

            # Drop shadow cast onto LEFT landing side
            if y % 2 == 0:
                px[3, y] = (16, 22, 30, 22)
            px[4, y] = (16, 22, 30, 44)
            px[5, y] = (16, 22, 30, 82)
            px[6, y] = (16, 22, 30, 118)
            px[7, y] = (16, 22, 30, 150)

            px[base_x, y] = cliff_outline
            for x in range(base_x + 1, lip_x - 1):
                is_rib = (y % 8 in (2, 3))
                if x == base_x + 1:
                    px[x, y] = cliff_dk
                elif x >= lip_x - 3:
                    px[x, y] = cliff_dk
                elif x <= base_x + 3:
                    px[x, y] = cliff_hi if is_rib else cliff_lt
                else:
                    px[x, y] = cliff_lt if is_rib else cliff_md

            px[lip_x - 1, y] = grass_outline
            px[lip_x, y] = grass_dk
            for x in range(lip_x + 1, right_x):
                if x <= lip_x + 2:
                    px[x, y] = grass_hi if (y % 3 != 0) else grass_lt
                elif x <= lip_x + 4:
                    px[x, y] = grass_lt if ((x + y) % 4 != 0) else grass_md
                else:
                    px[x, y] = grass_md if ((x + y * 2) % 5 != 0) else grass_dk
            px[right_x, y] = grass_outline

        # Carved left-pointing chevron (`<`) centered on cliff lip (x=11..16, y=11..20)
        chev_pts = set()
        for dy in range(0, 5):
            cx = 11 + dy
            for cy in (15 - dy, 16 + dy):
                chev_pts.add((cx, cy))
                chev_pts.add((cx + 1, cy))
        for cx, cy in chev_pts:
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if (cx + ox, cy + oy) not in chev_pts:
                    px[cx + ox, cy + oy] = chev_outline
        for dy in range(0, 5):
            cx = 11 + dy
            for cy in (15 - dy, 16 + dy):
                px[cx, cy] = chev_bright
                px[cx + 1, cy] = chev_main
    else:
        raise ValueError(f"Unknown ledge direction: {direction}")

    return img


def make_phase_even_closed() -> Image.Image:
    """Cyan-sapphire alternating Phase Gate '(' closed: shimmering holographic barrier + diamond crest."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    px = img.load()

    # Translucent cyan-sapphire holographic energy field
    d.rectangle([6, 4, 25, 27], fill=(18, 152, 224, 108))

    # Crisp holographic scanlines & shimmering sapphire lattice
    for y in range(5, 27):
        if y % 4 == 1:
            d.line([(6, y), (25, y)], fill=(122, 246, 255, 210))
        elif y % 4 == 2:
            d.line([(6, y), (25, y)], fill=(38, 198, 246, 175))
        elif y % 4 == 3:
            d.line([(6, y), (25, y)], fill=(18, 96, 178, 138))

    # Subtle diagonal holographic energy shimmer lines
    for i in range(-18, 22, 6):
        for t in range(4, 28):
            sx = 6 + (t + i)
            if 6 <= sx <= 25:
                r0, g0, b0, a0 = px[sx, t]
                px[sx, t] = (min(255, r0 + 48), min(255, g0 + 52), 255, min(255, a0 + 42))

    # Top & bottom glowing holographic containment rails
    d.rectangle([6, 4, 25, 5], fill=(168, 252, 255, 235))
    d.rectangle([6, 26, 25, 27], fill=(168, 252, 255, 235))

    # Bold central Cyan-White Diamond Crest (◆) — pixel-symmetric Even-Phase signature!
    for y in range(7, 25):
        for x in range(7, 25):
            md = abs(x - 15.5) + abs(y - 15.5)
            if md <= 2.2:
                px[x, y] = (246, 255, 255, 255)
            elif md <= 4.2:
                px[x, y] = (142, 248, 255, 255)
            elif md <= 6.2:
                px[x, y] = (36, 186, 248, 255)
            elif md <= 7.2:
                px[x, y] = (12, 42, 94, 255)

    # 4 delicate cardinal phase sparkles around diamond
    for sx, sy in ((15, 6), (16, 6), (15, 25), (16, 25), (7, 15), (7, 16), (24, 15), (24, 16)):
        px[sx, sy] = (232, 254, 255, 245)

    # Left & right sleek chamfered sapphire-silver emitter pillars
    for px0 in (0, 26):
        # Outer dark sapphire bevel body
        d.rectangle([px0, 2, px0 + 5, 29], fill=(12, 28, 62, 255))
        d.rectangle([px0 + 1, 3, px0 + 4, 28], fill=(42, 92, 162, 255))
        d.rectangle([px0 + 1, 3, px0 + 2, 27], fill=(96, 166, 232, 255))
        # Silver-cyan holographic projector slits facing inward
        nx = px0 + 4 if px0 == 0 else px0 + 1
        for sy in (6, 11, 16, 21):
            d.rectangle([nx, sy, nx, sy + 2], fill=(144, 252, 255, 255))
        # Top & bottom glowing cyan crystal caps
        d.rectangle([px0 + 1, 3, px0 + 4, 5], fill=(82, 226, 255, 255))
        d.rectangle([px0 + 2, 4, px0 + 3, 4], fill=(240, 255, 255, 255))
        d.rectangle([px0 + 1, 26, px0 + 4, 28], fill=(56, 188, 236, 255))
        d.rectangle([px0 + 2, 27, px0 + 3, 27], fill=(214, 252, 255, 255))

    return img


def make_phase_even_open() -> Image.Image:
    """Cyan-sapphire Phase Gate '(' open: recessed glowing cyan floor tracks & subtle diamond emblem."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Recessed glowing cyan floor tracks (top & bottom channels — clearly passable!)
    for ry in (7, 23):
        d.rectangle([4, ry, 27, ry + 1], fill=(14, 48, 86, 152))
        d.line([(4, ry + 2), (27, ry + 2)], fill=(104, 236, 255, 138))

    # Subtle translucent hollow pixel-symmetric diamond emblem etched into floor center
    px = img.load()
    for y in range(10, 22):
        for x in range(10, 22):
            md = abs(x - 15.5) + abs(y - 15.5)
            if md <= 1.2:
                px[x, y] = (214, 252, 255, 165)
            elif md <= 3.6:
                px[x, y] = (36, 182, 240, 58)
            elif md <= 4.7:
                px[x, y] = (122, 242, 255, 174)

    # Retracted low-profile sapphire side emitter nubs flush to edges
    for px0 in (0, 28):
        d.rectangle([px0, 5, px0 + 3, 26], fill=(14, 32, 68, 238))
        d.rectangle([px0 + 1, 6, px0 + 2, 25], fill=(54, 114, 186, 242))
        # Standby cyan crystal indicator pips
        d.rectangle([px0 + 1, 7, px0 + 2, 8], fill=(128, 246, 255, 255))
        d.rectangle([px0 + 1, 23, px0 + 2, 24], fill=(128, 246, 255, 255))

    return img


def make_phase_odd_closed() -> Image.Image:
    """Warm magenta-amber alternating Phase Gate ')' closed: holographic barrier + crescent crest."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    px = img.load()

    # Translucent magenta-violet holographic energy field (clearly distinct from fire/elec/orange gates)
    d.rectangle([6, 4, 25, 27], fill=(198, 38, 152, 114))

    # Crisp magenta-pink & warm amber-gold alternating holographic scanlines
    for y in range(5, 27):
        if y % 4 == 1:
            d.line([(6, y), (25, y)], fill=(255, 132, 224, 214))
        elif y % 4 == 2:
            d.line([(6, y), (25, y)], fill=(238, 72, 182, 178))
        elif y % 4 == 3:
            d.line([(6, y), (25, y)], fill=(138, 26, 112, 140))

    # Diagonal golden-rose holographic weave
    for i in range(-18, 22, 6):
        for t in range(4, 28):
            sx = 25 - (t + i)
            if 6 <= sx <= 25:
                r0, g0, b0, a0 = px[sx, t]
                px[sx, t] = (255, min(255, g0 + 62), min(255, b0 + 36), min(255, a0 + 44))

    # Top & bottom warm amber-magenta holographic rails
    d.rectangle([6, 4, 25, 5], fill=(255, 206, 108, 236))
    d.rectangle([6, 26, 25, 27], fill=(255, 206, 108, 236))

    # Bold central Golden-White Crescent Moon Crest (☾) — Odd-Phase unmistakable counterpart to ◆!
    # Draw on pixel level for ultra-sharp GBA symmetry & contrast
    crescent_mask = [[False] * 32 for _ in range(32)]
    for y in range(8, 24):
        for x in range(8, 24):
            d_outer = math.hypot(x - 15.8, y - 15.5)
            d_inner = math.hypot(x - 18.6, y - 14.6)
            if d_outer <= 6.2 and d_inner >= 4.4:
                crescent_mask[y][x] = True

    # Dark plum outline around crescent
    for y in range(7, 25):
        for x in range(7, 25):
            if crescent_mask[y][x]:
                continue
            if any(
                0 <= x + ox < 32 and 0 <= y + oy < 32 and crescent_mask[y + oy][x + ox]
                for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1))
            ):
                px[x, y] = (62, 14, 68, 255)

    # Luminous amber-gold -> pale cream-white crescent fill
    for y in range(8, 24):
        for x in range(8, 24):
            if not crescent_mask[y][x]:
                continue
            d_outer = math.hypot(x - 15.8, y - 15.5)
            if d_outer < 4.9 and y < 18:
                px[x, y] = (255, 252, 224, 255)
            elif d_outer < 5.6:
                px[x, y] = (255, 214, 96, 255)
            else:
                px[x, y] = (255, 146, 216, 255)

    # Small crisp amber-white star companion nested inside the crescent's hollow!
    star_cx, star_cy = 19, 15
    for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        px[star_cx + ox, star_cy + oy] = (255, 212, 92, 255)
    px[star_cx, star_cy] = (255, 254, 232, 255)

    # Left & right sleek chamfered plum-violet & warm-gold emitter pillars
    for px0 in (0, 26):
        d.rectangle([px0, 2, px0 + 5, 29], fill=(46, 14, 54, 255))
        d.rectangle([px0 + 1, 3, px0 + 4, 28], fill=(122, 38, 128, 255))
        d.rectangle([px0 + 1, 3, px0 + 2, 27], fill=(182, 72, 178, 255))
        # Warm golden-magenta projector slits facing inward
        nx = px0 + 4 if px0 == 0 else px0 + 1
        for sy in (6, 11, 16, 21):
            d.rectangle([nx, sy, nx, sy + 2], fill=(255, 206, 98, 255))
        # Top & bottom glowing magenta-gold crystal caps
        d.rectangle([px0 + 1, 3, px0 + 4, 5], fill=(255, 114, 212, 255))
        d.rectangle([px0 + 2, 4, px0 + 3, 4], fill=(255, 248, 216, 255))
        d.rectangle([px0 + 1, 26, px0 + 4, 28], fill=(238, 176, 64, 255))
        d.rectangle([px0 + 2, 27, px0 + 3, 27], fill=(255, 246, 204, 255))

    return img


def make_phase_odd_open() -> Image.Image:
    """Warm magenta-amber Phase Gate ')' open: recessed glowing magenta-gold tracks & crescent mark."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    px = img.load()

    # Recessed glowing magenta-gold floor tracks (top & bottom channels — clearly passable!)
    for ry in (7, 23):
        d.rectangle([4, ry, 27, ry + 1], fill=(64, 18, 70, 152))
        d.line([(4, ry + 2), (27, ry + 2)], fill=(255, 162, 224, 138))
        # Tiny warm gold rail ticks
        for gx in (8, 15, 22):
            d.rectangle([gx, ry + 1, gx + 1, ry + 1], fill=(255, 208, 102, 150))

    # Subtle translucent crescent emblem etched into floor center
    for y in range(11, 21):
        for x in range(11, 21):
            d_outer = math.hypot(x - 15.8, y - 15.5)
            d_inner = math.hypot(x - 17.9, y - 14.9)
            if 2.8 <= d_outer <= 4.4 and d_inner >= 3.0:
                px[x, y] = (255, 186, 128, 156) if d_outer < 3.6 else (246, 112, 208, 142)
    px[18, 15] = (255, 232, 154, 168)

    # Retracted low-profile plum-gold side emitter nubs flush to edges
    for px0 in (0, 28):
        d.rectangle([px0, 5, px0 + 3, 26], fill=(50, 16, 58, 238))
        d.rectangle([px0 + 1, 6, px0 + 2, 25], fill=(136, 46, 142, 242))
        # Standby magenta-gold crystal indicator pips
        d.rectangle([px0 + 1, 7, px0 + 2, 8], fill=(255, 210, 98, 255))
        d.rectangle([px0 + 1, 23, px0 + 2, 24], fill=(255, 128, 218, 255))

    return img


def build_v3_mechanic_tiles() -> list[str]:
    """Generate all 10 V3.0 32x32 RGBA mechanic tiles in assets/tiles/."""
    created: list[str] = []

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        rgba = img.convert("RGBA")
        rgba.save(TILES_DIR / name)
        created.append(name)

    save_tile("thin_ice.png", make_thin_ice())
    save_tile("berry_tile.png", make_berry_tile())

    save_tile("ledge_down.png", make_ledge_tile("down"))
    save_tile("ledge_up.png", make_ledge_tile("up"))
    save_tile("ledge_left.png", make_ledge_tile("left"))
    save_tile("ledge_right.png", make_ledge_tile("right"))

    save_tile("phase_even_open.png", make_phase_even_open())
    save_tile("phase_even_closed.png", make_phase_even_closed())
    save_tile("phase_odd_open.png", make_phase_odd_open())
    save_tile("phase_odd_closed.png", make_phase_odd_closed())

    return created


# ---------------------------------------------------------------------------
# Section 2: 2 New V3 Master Chapter Biomes (10 tiles: 5 per biome)
# ---------------------------------------------------------------------------


def build_v3_master_biomes(
    town: Image.Image,
    dungeon: Image.Image,
    ski: Image.Image,
) -> list[str]:
    """Generate Ch 11 twinleaf_coop and Ch 12 mt_silver_master (5 tiles each, 32x32 RGBA)."""
    created: list[str] = []
    rock_16 = ski.crop((9 * 16, 6 * 16, 10 * 16, 7 * 16)).convert("RGBA")

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        rgba = img.convert("RGBA")
        rgba.save(TILES_DIR / name)
        created.append(name)

    # -----------------------------------------------------------------------
    # Ch 11: twinleaf_coop (双子协战塔)
    # Serene dawn-sky twin-crystal sanctuary: polished pale-azure & ivory temple
    # flagstones, ornate teal-and-gold twin-pillar walls, matching boulders.
    # -----------------------------------------------------------------------
    tc_floor_raw = crop_kenney_tile(town, 1, 9)
    tc_floor = remap_by_luminance(
        tc_floor_raw,
        [
            (158, 190, 212),
            (190, 218, 234),
            (220, 238, 245),
            (244, 249, 250),
        ],
        min_lum=0.22,
        max_lum=0.92,
    )

    def _draw_tc_floor(d: ImageDraw.ImageDraw) -> None:
        # Polished sanctuary flagstone inlay & subtle dawn-sky marble gleam
        d.rectangle([2, 2, 29, 29], outline=(126, 174, 198, 128))
        d.line([(6, 10), (10, 6)], fill=(255, 255, 252, 185))
        d.line([(21, 25), (25, 21)], fill=(255, 252, 236, 145))
        # Delicate gold corner pin accents
        for cx, cy in ((3, 3), (28, 3), (3, 28), (28, 28)):
            d.point((cx, cy), fill=(224, 190, 96, 180))

    tc_floor = add_subtle_seam(composite_overlay(tc_floor, _draw_tc_floor), highlight_alpha=36, shadow_alpha=32)

    tc_floor_alt = remap_by_luminance(
        tc_floor_raw,
        [
            (150, 182, 206),
            (182, 212, 228),
            (212, 232, 242),
            (238, 245, 248),
        ],
        min_lum=0.22,
        max_lum=0.92,
    )

    def _draw_tc_floor_alt(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 2, 29, 29], outline=(118, 168, 194, 138))
        # Pixel-symmetric twin linked crystal sanctuary emblem (azure + dawn-gold) signifying Twinleaf Co-op!
        for cx, fill_col, out_col, core_col in (
            (11.5, (124, 212, 238, 155), (66, 144, 176, 190), (242, 254, 255, 225)),
            (19.5, (246, 214, 116, 155), (188, 144, 54, 190), (255, 252, 222, 225)),
        ):
            for y in range(11, 21):
                for x in range(7, 25):
                    md = abs(x - cx) + abs(y - 15.5)
                    if md <= 1.2:
                        d.point((x, y), fill=core_col)
                    elif md <= 3.2:
                        d.point((x, y), fill=fill_col)
                    elif md <= 4.2:
                        d.point((x, y), fill=out_col)

    tc_floor_alt = add_subtle_seam(
        composite_overlay(tc_floor_alt, _draw_tc_floor_alt), highlight_alpha=34, shadow_alpha=34
    )

    tc_wall_raw = crop_kenney_tile(dungeon, 4, 3)
    tc_wall = remap_by_luminance(
        tc_wall_raw,
        [
            (16, 56, 70),
            (28, 96, 114),
            (48, 142, 156),
            (92, 188, 196),
            (172, 232, 234),
        ],
        min_lum=0.14,
        max_lum=0.84,
    )

    def _draw_tc_wall(d: ImageDraw.ImageDraw) -> None:
        # Gilded sanctuary cornice & base plinth
        d.rectangle([2, 3, 29, 5], fill=(244, 206, 94, 240))
        d.rectangle([2, 5, 29, 5], fill=(176, 132, 42, 230))
        d.rectangle([2, 25, 29, 27], fill=(224, 182, 74, 235))
        # Ornate fluted twin ivory-and-gold pillars (left x=4..8, right x=23..27)
        for px0 in (4, 23):
            d.rectangle([px0, 5, px0 + 4, 25], fill=(22, 64, 78, 245))
            d.rectangle([px0 + 1, 6, px0 + 3, 24], fill=(212, 236, 242, 245))
            d.line([(px0 + 1, 6), (px0 + 1, 24)], fill=(248, 252, 254, 255))
            d.line([(px0 + 3, 6), (px0 + 3, 24)], fill=(134, 186, 202, 245))
            # Gold pillar capital & collar bands
            d.rectangle([px0, 6, px0 + 4, 7], fill=(248, 214, 102, 255))
            d.rectangle([px0, 23, px0 + 4, 24], fill=(228, 184, 76, 255))
        # Central dawn-sky twin crystal medallion inset
        d.polygon([(16, 9), (20, 15), (16, 21), (12, 15)], fill=(20, 68, 86, 255), outline=(244, 206, 94, 255))
        d.polygon([(16, 11), (19, 15), (16, 19), (13, 15)], fill=(116, 236, 252, 255))
        d.rectangle([15, 14, 16, 15], fill=(252, 255, 255, 255))

    tc_wall = composite_overlay(tc_wall, _draw_tc_wall)
    tc_wall = add_wall_bevel(
        tc_wall,
        top_highlight=(228, 252, 254, 120),
        bottom_shadow=(10, 34, 46, 152),
        border_dark=(14, 42, 56, 175),
    )

    tc_boulder_pal = {
        "outline": (24, 58, 74),
        "dark": (66, 118, 138),
        "mid": (114, 168, 188),
        "light": (176, 218, 230),
        "highlight": (238, 250, 252),
        "rim": (52, 98, 116),
    }
    tc_boulder = build_boulder_tile(
        rock_16,
        tc_boulder_pal,
        accent_dots=[(5, 5, (118, 242, 255)), (10, 7, (250, 216, 104))],
        goal_locked=False,
    )
    tc_boulder_goal = build_boulder_tile(rock_16, tc_boulder_pal, goal_locked=True)

    save_tile("twinleaf_coop_floor.png", tc_floor)
    save_tile("twinleaf_coop_floor_alt.png", tc_floor_alt)
    save_tile("twinleaf_coop_wall.png", tc_wall)
    save_tile("twinleaf_coop_boulder.png", tc_boulder)
    save_tile("twinleaf_coop_boulder_goal.png", tc_boulder_goal)

    # -----------------------------------------------------------------------
    # Ch 12: mt_silver_master (白银大师秘境)
    # Legendary Mt. Silver summit temple: frosted dark-obsidian & slate flagstones
    # with subtle snow-dust, majestic silver-trimmed snow-capped basalt walls.
    # -----------------------------------------------------------------------
    ms_floor_raw = crop_kenney_tile(dungeon, 0, 4)
    ms_floor = remap_by_luminance(
        ms_floor_raw,
        [
            (32, 38, 52),
            (50, 58, 76),
            (74, 84, 108),
            (108, 120, 146),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )

    def _draw_ms_floor(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 2, 29, 29], outline=(138, 156, 186, 86))
        # Subtle windblown snow-dust flecks settled in stone crevices
        for sx, sy, alpha in (
            (4, 5, 165), (5, 5, 120), (4, 6, 110),
            (25, 24, 150), (26, 24, 180), (26, 25, 130),
            (19, 8, 125), (10, 23, 115),
        ):
            d.point((sx, sy), fill=(232, 244, 255, alpha))

    ms_floor = add_subtle_seam(composite_overlay(ms_floor, _draw_ms_floor), highlight_alpha=24, shadow_alpha=52)

    ms_floor_alt_raw = crop_kenney_tile(dungeon, 6, 3)
    ms_floor_alt = remap_by_luminance(
        ms_floor_alt_raw,
        [
            (28, 34, 48),
            (46, 54, 72),
            (68, 78, 102),
            (100, 112, 138),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )

    def _draw_ms_floor_alt(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 2, 29, 29], outline=(146, 166, 198, 96))
        # Pixel-symmetric frosted silver summit diamond etching + gentle snow-dust drift
        for y in range(10, 22):
            for x in range(10, 22):
                md = abs(x - 15.5) + abs(y - 15.5)
                if md <= 1.2:
                    d.point((x, y), fill=(228, 242, 255, 190))
                elif md <= 3.7:
                    d.point((x, y), fill=(64, 78, 104, 115))
                elif md <= 4.7:
                    d.point((x, y), fill=(178, 202, 232, 160))
        for sx, sy, alpha in (
            (3, 3, 175), (4, 3, 155), (5, 3, 115), (3, 4, 145), (4, 4, 105),
            (27, 27, 165), (26, 27, 135), (27, 26, 125),
        ):
            d.point((sx, sy), fill=(236, 246, 255, alpha))

    ms_floor_alt = add_subtle_seam(
        composite_overlay(ms_floor_alt, _draw_ms_floor_alt), highlight_alpha=22, shadow_alpha=52
    )

    ms_wall_raw = crop_kenney_tile(dungeon, 2, 1)
    ms_wall = remap_by_luminance(
        ms_wall_raw,
        [
            (18, 22, 32),
            (34, 40, 56),
            (56, 66, 88),
            (88, 100, 128),
            (142, 158, 188),
        ],
        min_lum=0.14,
        max_lum=0.84,
    )

    def _draw_ms_wall(d: ImageDraw.ImageDraw) -> None:
        # Gleaming polished silver vertical & horizontal trim frame on basalt temple masonry
        d.rectangle([2, 8, 4, 27], fill=(168, 184, 210, 235))
        d.line([(3, 8), (3, 27)], fill=(236, 244, 255, 240))
        d.rectangle([27, 8, 29, 27], fill=(168, 184, 210, 235))
        d.line([(28, 8), (28, 27)], fill=(236, 244, 255, 240))
        d.rectangle([2, 25, 29, 27], fill=(154, 172, 198, 238))
        d.line([(3, 25), (28, 25)], fill=(234, 244, 255, 230))

        # Majestic engraved silver summit crest in center basalt panel
        d.polygon([(16, 11), (21, 17), (16, 23), (11, 17)], fill=(30, 38, 56, 255), outline=(214, 228, 246, 255))
        d.polygon([(16, 13), (19, 17), (16, 21), (13, 17)], fill=(146, 178, 218, 255))
        d.rectangle([15, 16, 16, 17], fill=(246, 252, 255, 255))

        # Crisp snow-capped summit crown along the top edge (organic scalloped drifts)
        drift_depths = [
            5, 6, 6, 7, 7, 6, 5, 5, 6, 7, 8, 7, 6, 5, 5, 6,
            6, 5, 5, 6, 7, 8, 7, 6, 5, 6, 7, 7, 6, 6, 5, 5,
        ]
        for x, depth in enumerate(drift_depths):
            # Subtle dark frost shadow right below snow overhang
            d.point((x, depth + 1), fill=(24, 34, 52, 185))
            for y in range(1, depth + 1):
                if y == depth:
                    d.point((x, y), fill=(164, 198, 232, 255))
                elif y == depth - 1:
                    d.point((x, y), fill=(214, 234, 252, 255))
                else:
                    d.point((x, y), fill=(244, 250, 255, 255))

    ms_wall = composite_overlay(ms_wall, _draw_ms_wall)
    ms_wall = add_wall_bevel(
        ms_wall,
        top_highlight=(255, 255, 255, 130),
        bottom_shadow=(10, 12, 20, 165),
        border_dark=(16, 20, 32, 180),
    )

    ms_boulder_pal = {
        "outline": (18, 22, 34),
        "dark": (48, 56, 74),
        "mid": (82, 94, 118),
        "light": (132, 146, 172),
        "highlight": (218, 230, 248),
        "rim": (38, 46, 64),
    }
    ms_boulder = build_boulder_tile(
        rock_16,
        ms_boulder_pal,
        accent_dots=[(5, 4, (242, 250, 255)), (6, 4, (192, 222, 248)), (10, 8, (186, 212, 242))],
        goal_locked=False,
    )
    ms_boulder_goal = build_boulder_tile(rock_16, ms_boulder_pal, goal_locked=True)

    save_tile("mt_silver_master_floor.png", ms_floor)
    save_tile("mt_silver_master_floor_alt.png", ms_floor_alt)
    save_tile("mt_silver_master_wall.png", ms_wall)
    save_tile("mt_silver_master_boulder.png", ms_boulder)
    save_tile("mt_silver_master_boulder_goal.png", ms_boulder_goal)

    return created


# ---------------------------------------------------------------------------
# Verification & Entrypoint
# ---------------------------------------------------------------------------


def verify_png(path: Path) -> tuple[tuple[int, int], str, int]:
    """Verify a PNG opens cleanly with Pillow, returning ((w, h), mode, byte_size)."""
    byte_size = path.stat().st_size
    assert byte_size > 0, f"{path.name} has 0 bytes"
    with Image.open(path) as img:
        img.verify()
    with Image.open(path) as img:
        img.load()
        return img.size, img.mode, byte_size


def main() -> int:
    TILES_DIR.mkdir(parents=True, exist_ok=True)

    town = Image.open(KENNEY_DIR / "tiny_town_tilemap.png").convert("RGBA")
    dungeon = Image.open(KENNEY_DIR / "tiny_dungeon_tilemap.png").convert("RGBA")
    ski = Image.open(KENNEY_DIR / "tiny_ski_tilemap.png").convert("RGBA")

    mechanic_tiles = build_v3_mechanic_tiles()
    biome_tiles = build_v3_master_biomes(town, dungeon, ski)
    all_generated = mechanic_tiles + biome_tiles

    assert set(all_generated) == set(EXPECTED_V3_TILES), (
        f"Tile mismatch! expected={sorted(EXPECTED_V3_TILES)}, got={sorted(all_generated)}"
    )

    # Verify every generated PNG exists, is valid 32x32 RGBA, and has non-zero size
    for fname in EXPECTED_V3_TILES:
        fp = TILES_DIR / fname
        assert fp.exists(), f"Missing generated tile: {fp}"
        size, mode, byte_size = verify_png(fp)
        assert size == (32, 32), f"{fname} expected 32x32, got {size}"
        assert mode == "RGBA", f"{fname} expected RGBA, got {mode}"
        assert byte_size > 0, f"{fname} is empty"

    print(
        f"Generated & verified {len(mechanic_tiles)} v3.0 mechanic tiles + "
        f"{len(biome_tiles)} master biome tiles ({len(all_generated)} total, all 32x32 RGBA)."
    )
    for fname in EXPECTED_V3_TILES:
        fp = TILES_DIR / fname
        size, mode, byte_size = verify_png(fp)
        print(f"  OK  {fname:<34s} {size[0]}x{size[1]} {mode} ({byte_size} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
