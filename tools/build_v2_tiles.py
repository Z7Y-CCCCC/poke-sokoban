#!/usr/bin/env python3
"""Generate v2.0 32x32 RGBA pixel-art tiles, 5 new chapter biomes, and update pokemon_roster.json.

Produces:
  1. 17 crisp 32x32 RGBA v2.0 chemistry/mechanic tiles in assets/tiles/:
     - wood_crate.png, wood_crate_goal.png, wood_crate_ignited.png, wood_bridge.png
     - frozen_boulder_goal.png
     - prism_crate.png, prism_crate_goal.png
     - wind_up.png, wind_down.png, wind_left.png, wind_right.png
     - brazier_off.png, brazier_on.png
     - fire_gate_closed.png, fire_gate_open.png
     - warp_c.png, warp_d.png
  2. 5 additional GBA-styled chapter biomes derived cleanly from Kenney CC0 sheets
     in assets/third_party/kenney/ (leaving the original 5 biomes untouched):
     - vermilion_ember (Ch 3)
     - violet_wind (Ch 5)
     - goldenrod_prism (Ch 6)
     - fuchsia_fortress (Ch 8)
     - blackthorn_dragon (Ch 9)
     Each biome receives floor, floor_alt, wall, boulder, and boulder_goal (32x32 RGBA).
  3. Updates data/pokemon_roster.json with v2.0 skill metadata while preserving all
     animations, portraits, and sprite fields intact.
"""

from __future__ import annotations

import colorsys
import json
import math
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

PROJECT_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_ROOT / "assets"
KENNEY_DIR = ASSETS_DIR / "third_party" / "kenney"
TILES_DIR = ASSETS_DIR / "tiles"
DATA_DIR = PROJECT_ROOT / "data"
ROSTER_JSON_PATH = DATA_DIR / "pokemon_roster.json"

EXISTING_FIVE_BIOMES = [
    "viridian_forest",
    "mt_moon",
    "seafoam_ice",
    "saffron_psychic",
    "victory_road",
]

NEW_FIVE_BIOMES = [
    "vermilion_ember",
    "violet_wind",
    "goldenrod_prism",
    "fuchsia_fortress",
    "blackthorn_dragon",
]

V2_SKILL_METADATA: dict[str, dict[str, str]] = {
    "0025": {
        "skill_name_zh": "十万伏特",
        "skill_short_zh": "水/金属/棱镜导电",
        "skill_desc_zh": "直线放电，沿水洼与金属箱链式传导，命中棱镜四向分光，点亮雷电线圈开启电磁闸门！",
    },
    "0004": {
        "skill_name_zh": "喷射火焰",
        "skill_short_zh": "燃草·燃木炬·融冰·点圣火",
        "skill_desc_zh": "连锁烧荆棘、点燃木箱成移动火炬、点亮圣火台、融冰块成导电水洼、融冰面刹车，命中棱镜四向喷火！",
    },
    "0001": {
        "skill_name_zh": "藤鞭牵引",
        "skill_short_zh": "3格跨水/逆风拉箱",
        "skill_desc_zh": "伸出3格藤鞭拉回木箱/冰块/棱镜，可隔水或逆风救回贴墙死角箱子！",
    },
    "0007": {
        "skill_name_zh": "冲浪水枪",
        "skill_short_zh": "涉水·喷水造洼·灭熔岩",
        "skill_desc_zh": "唯一可涉水行走！水枪冷却熔岩、在空地制造最多3格导电水洼，命中棱镜四向洒水！",
    },
    "0133": {
        "skill_name_zh": "电光一闪",
        "skill_short_zh": "闪跃翻越箱/水/岩浆",
        "skill_desc_zh": "高速闪跃直接翻过面前1格任意箱子、窄水沟或单格熔岩，无视风阻轻松绕后！",
    },
    "0066": {
        "skill_name_zh": "怪力重推",
        "skill_short_zh": "抗风推钢箱·双箱齐推",
        "skill_desc_zh": "唯一可推动抗风金属重箱！按 Space 可双箱齐推1格，或单箱蓄力击飞2格！",
    },
}


# ---------------------------------------------------------------------------
# Pixel-Art Helper Primitives
# ---------------------------------------------------------------------------


def clamp8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def crop_kenney_tile(sheet: Image.Image, col: int, row: int, size: int = 16, scale: int = 2) -> Image.Image:
    """Crop a 16x16 Kenney tile and nearest-neighbor upscale to 32x32."""
    tile = sheet.crop((col * size, row * size, (col + 1) * size, (row + 1) * size)).convert("RGBA")
    if scale != 1:
        tile = tile.resize((size * scale, size * scale), Image.Resampling.NEAREST)
    return tile


def remap_palette_hsv(
    img: Image.Image,
    *,
    target_hue: float | None = None,
    hue_shift: float = 0.0,
    sat_scale: float = 1.0,
    sat_add: float = 0.0,
    val_scale: float = 1.0,
    val_add: float = 0.0,
    tint_rgb: tuple[int, int, int] | None = None,
    tint_strength: float = 0.0,
) -> Image.Image:
    """Crisp pixel-by-pixel HSV/tint grading preserving pixel-art edges."""
    out = img.convert("RGBA").copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            hh, ss, vv = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if target_hue is not None:
                hh = target_hue % 1.0
            else:
                hh = (hh + hue_shift) % 1.0
            ss = max(0.0, min(1.0, ss * sat_scale + sat_add))
            vv = max(0.0, min(1.0, vv * val_scale + val_add))
            nr, ng, nb = colorsys.hsv_to_rgb(hh, ss, vv)
            rr, gg, bb = nr * 255.0, ng * 255.0, nb * 255.0
            if tint_rgb is not None and tint_strength > 0.0:
                rr = rr * (1.0 - tint_strength) + tint_rgb[0] * tint_strength
                gg = gg * (1.0 - tint_strength) + tint_rgb[1] * tint_strength
                bb = bb * (1.0 - tint_strength) + tint_rgb[2] * tint_strength
            px[x, y] = (clamp8(rr), clamp8(gg), clamp8(bb), a)
    return out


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
    """Give a 32x32 wall tile crisp 2.5D top-down GBA Pokémon-style wall depth."""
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
    """Draw a crisp 6x6 glowing Poké Ball crest onto a 16x16 logical pixel grid."""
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
    """Build a crisp 32x32 Pokémon Strength boulder (16x16 logical grid upscaled 2x nearest)."""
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


# ---------------------------------------------------------------------------
# Section 1: 17 v2.0 32x32 RGBA Pixel-Art Tiles
# ---------------------------------------------------------------------------


def make_wood_crate(goal_locked: bool = False, ignited: bool = False) -> Image.Image:
    """Warm oak Poké-Berry wooden crate (normal / golden goal-locked / ignited Mobile Torch)."""
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()

    # Subtle ground shadow underneath crate
    for y in range(14, 16):
        for x in range(1, 15):
            px[x, y] = (18, 12, 8, 118)

    if ignited:
        # Warm fiery aura behind crate
        for y in range(16):
            for x in range(16):
                dist = math.hypot(x - 7.5, y - 6.8)
                if dist <= 7.6:
                    alpha = int(max(0, (1.0 - dist / 7.6) * 115))
                    px[x, y] = (255, 138, 28, alpha)

    if goal_locked:
        outline = (122, 74, 12, 255)
    elif ignited:
        outline = (92, 24, 12, 255)
    else:
        outline = (60, 32, 16, 255)

    oak_hi = (255, 178, 86, 255) if ignited else (242, 190, 114, 255)
    oak_lt = (222, 118, 48, 255) if ignited else (218, 154, 80, 255)
    oak_md = (168, 72, 30, 255) if ignited else (184, 118, 56, 255)
    oak_dk = (112, 42, 20, 255) if ignited else (138, 82, 36, 255)
    plank_seam = (74, 24, 14, 255) if ignited else (92, 50, 22, 255)
    bracket_dk = (66, 54, 48, 255)
    bracket_md = (118, 100, 86, 255)
    bracket_hi = (206, 186, 154, 255)

    # Crate body spans x=1..14, y=2..14 (ignited sits slightly lower at y=2..14 so top flames dance cleanly!)
    y_top = 2 if ignited else 1
    for y in range(y_top, 15):
        for x in range(1, 15):
            if x in (1, 14) or y in (y_top, 14):
                px[x, y] = outline
                continue

            is_frame = x in (2, 13) or y in (y_top + 1, 13)
            if is_frame:
                if goal_locked:
                    px[x, y] = (255, 228, 96, 255) if (x + y) % 2 == 0 else (242, 178, 42, 255)
                elif ignited and y == y_top + 1:
                    px[x, y] = (255, 192, 62, 255) if (x % 2 == 0) else (248, 114, 28, 255)
                elif y == y_top + 1 or x == 2:
                    px[x, y] = oak_hi if (x + y) < 14 else oak_lt
                else:
                    px[x, y] = oak_dk
                continue

            if y in (6, 9) or (ignited and y == 10):
                px[x, y] = plank_seam if not (ignited and y == 6) else (255, 142, 34, 255)
            elif y in (3, 7, 10):
                px[x, y] = oak_hi if ((x + y * 3) % 4 != 0) else oak_lt
            elif y in (5, 8, 12):
                px[x, y] = oak_dk if ((x * 2 + y) % 5 == 0) else oak_md
            else:
                px[x, y] = oak_lt if ((x + y) % 3 != 0) else oak_md

    # Subtle inner shading
    for y in range(y_top + 2, 13):
        if y not in (6, 9):
            px[12, y] = oak_dk

    if ignited:
        # Glowing charred iron corner brackets on lower corners
        for cx, cy in ((2, 13), (13, 13)):
            px[cx, cy] = (255, 196, 82, 255)
        for cx, cy in ((3, 13), (12, 13), (2, 12), (13, 12)):
            px[cx, cy] = (128, 56, 26, 255)

        # Glowing ember cracks across front planks
        for ex, ey, col in (
            (5, 8, (255, 184, 48, 255)),
            (6, 8, (255, 238, 128, 255)),
            (7, 9, (255, 148, 32, 255)),
            (9, 8, (255, 196, 56, 255)),
            (10, 9, (255, 132, 24, 255)),
            (8, 11, (255, 172, 42, 255)),
        ):
            px[ex, ey] = col

        # Vivid dancing orange-yellow-white flames wreathing the top & sides (Mobile Torch!)
        f_red = (218, 42, 18, 255)
        f_org = (252, 108, 20, 255)
        f_gld = (255, 198, 38, 255)
        f_wht = (255, 252, 192, 255)

        # Three tall dancing top flame tongues + side licks
        flames = [
            # (cx, base_y, height, half_w, lean_dir)
            (3.4, 7, 6, 2.3, -1),
            (7.5, 8, 8, 3.3, 1),
            (11.8, 7, 6, 2.3, 1),
            (1.6, 11, 5, 1.5, -1),
            (13.6, 11, 5, 1.5, 1),
        ]
        for cx, by, fh, hw, ldir in flames:
            for dy in range(fh):
                y = by - dy
                if y < 0 or y > 13:
                    continue
                t = dy / max(1, fh - 1)
                w = hw * (1.0 - t * 0.78)
                lean = 0.55 * math.sin(t * math.pi) * ldir
                for x in range(16):
                    dist = abs(x - (cx + lean))
                    if dist <= w:
                        if dist <= w * 0.34 and t < 0.62:
                            px[x, y] = f_wht
                        elif dist <= w * 0.68 and t < 0.80:
                            px[x, y] = f_gld
                        elif t < 0.90:
                            px[x, y] = f_org
                        else:
                            px[x, y] = f_red

        # Crisp dark-crimson flame tips & floating ember sparks
        for ex, ey, col in (
            (3, 0, f_gld),
            (7, 0, f_wht),
            (8, 0, f_gld),
            (12, 0, f_org),
            (0, 5, f_gld),
            (15, 6, f_gld),
            (1, 2, f_org),
            (14, 2, f_wht),
        ):
            px[ex, ey] = col

    elif not goal_locked:
        # 4 crisp corner metal/bronze brackets (L-shaped reinforcement)
        corner_brackets = [
            (2, 2, 3, 2, 2, 3),
            (13, 2, 12, 2, 13, 3),
            (2, 13, 3, 13, 2, 12),
            (13, 13, 12, 13, 13, 12),
        ]
        for cx, cy, a1x, a1y, a2x, a2y in corner_brackets:
            px[a1x, a1y] = bracket_md
            px[a2x, a2y] = bracket_dk
            px[cx, cy] = bracket_hi

        # Poké-Berry leaf emblem centered on crate face
        leaf_dk = (40, 102, 42, 255)
        leaf_md = (72, 174, 66, 255)
        leaf_hi = (142, 224, 96, 255)
        for lx, ly, lcol in [
            (8, 5, leaf_dk),
            (9, 5, leaf_md),
            (7, 6, leaf_md),
            (8, 6, leaf_hi),
            (9, 6, leaf_md),
            (6, 7, leaf_md),
            (7, 7, leaf_hi),
            (8, 7, leaf_md),
            (9, 7, leaf_dk),
            (6, 8, leaf_dk),
            (7, 8, leaf_md),
            (8, 8, leaf_dk),
            (6, 9, leaf_dk),
            (5, 10, (76, 52, 26, 255)),
        ]:
            px[lx, ly] = lcol
    else:
        # Warm golden goal-locked crate with Poké Ball crest
        for y in range(3, 13):
            for x in range(3, 13):
                r, gg, b, a = px[x, y]
                px[x, y] = (
                    clamp8(r * 0.68 + 255 * 0.32),
                    clamp8(gg * 0.68 + 214 * 0.32),
                    clamp8(b * 0.56 + 72 * 0.44),
                    a,
                )
        for rx, ry in ((2, 2), (13, 2), (2, 13), (13, 13)):
            px[rx, ry] = (255, 250, 204, 255)
        draw_pokeball_crest_16(px)
        for sx, sy in ((0, 1), (15, 1), (0, 14), (15, 14)):
            px[sx, sy] = (255, 246, 164, 235)

    return g.resize((32, 32), Image.Resampling.NEAREST)


def make_wood_bridge() -> Image.Image:
    """Sturdy floating wooden plank bridge sitting over cerulean water corners."""
    g = Image.new("RGBA", (16, 16), (38, 136, 222, 255))
    px = g.load()

    w_deep = (24, 96, 182, 255)
    w_mid = (38, 136, 222, 255)
    w_light = (62, 168, 240, 255)
    w_crest = (118, 218, 255, 255)
    w_foam = (224, 250, 255, 255)

    for y in range(16):
        for x in range(16):
            wave = math.sin(x * 0.785 + y * 0.5)
            if (y % 4 == 0) and wave > -0.15:
                px[x, y] = w_light
            elif (y % 4 == 3) and wave < 0.0:
                px[x, y] = w_deep
            else:
                px[x, y] = w_mid

    # Water foam ripples in corners & edges around bridge
    for fx, fy, col in (
        (2, 0, w_crest), (3, 0, w_foam), (4, 0, w_crest),
        (10, 0, w_crest), (11, 0, w_foam), (12, 0, w_crest),
        (1, 1, w_foam), (6, 1, w_crest), (14, 1, w_foam),
        (0, 5, w_crest), (0, 10, w_foam),
        (15, 4, w_foam), (15, 11, w_crest),
        (3, 15, w_crest), (4, 15, w_foam),
        (11, 15, w_crest), (12, 15, w_foam),
    ):
        px[fx, fy] = col

    for x in range(1, 15):
        px[x, 14] = w_deep
    px[2, 14] = (18, 74, 150, 255)
    px[13, 14] = (18, 74, 150, 255)

    outline = (64, 38, 18, 255)
    plank_hi = (238, 186, 114, 255)
    plank_lt = (212, 150, 78, 255)
    plank_md = (178, 116, 54, 255)
    plank_dk = (134, 80, 36, 255)
    gap_col = (74, 48, 28, 255)
    batten_dk = (108, 64, 30, 255)
    batten_md = (156, 98, 46, 255)
    rope_hi = (246, 222, 154, 255)
    rope_md = (206, 168, 96, 255)

    for y in range(2, 14):
        for x in range(1, 15):
            if y in (2, 13) or x in (1, 14):
                if y in (5, 8, 11) and x in (1, 14):
                    px[x, y] = w_crest if x == 1 else w_deep
                else:
                    px[x, y] = outline
                continue
            if y in (5, 8, 11):
                px[x, y] = gap_col
            elif y in (3, 6, 9, 12):
                px[x, y] = plank_hi if ((x + y) % 4 != 0) else plank_lt
            else:
                px[x, y] = plank_md if ((x * 3 + y) % 5 != 0) else plank_dk

    for bx in (4, 11):
        for y in range(3, 13):
            if y in (5, 8, 11):
                px[bx, y] = batten_dk
            elif y in (3, 6, 9, 12):
                px[bx, y] = rope_hi
            else:
                px[bx, y] = rope_md if y in (4, 10) else batten_md
            if bx + 1 < 14 and y not in (5, 8, 11):
                px[bx + 1, y] = plank_dk

    out = g.resize((32, 32), Image.Resampling.NEAREST)
    return add_subtle_seam(out, highlight_alpha=14, shadow_alpha=22, corner_dot_alpha=8)


def make_frozen_boulder_goal(rock_16: Image.Image) -> Image.Image:
    """Translucent ice crystal block glowing golden with Poké Ball emblem on goal."""
    base_boulder_32 = build_boulder_tile(
        rock_16,
        {
            "outline": (54, 62, 68),
            "dark": (74, 96, 114),
            "mid": (108, 136, 156),
            "light": (152, 182, 202),
            "highlight": (204, 228, 242),
            "rim": (68, 86, 102),
        },
        goal_locked=False,
    )
    g = base_boulder_32.resize((16, 16), Image.Resampling.NEAREST)

    ice_ov = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    ipx = ice_ov.load()

    ice_mask = [[False] * 16 for _ in range(16)]
    for y in range(1, 15):
        for x in range(1, 15):
            if (x, y) in {(1, 1), (14, 14)}:
                continue
            ice_mask[y][x] = True
    ice_mask[0][4] = True
    ice_mask[0][11] = True
    ice_mask[3][0] = True
    ice_mask[11][15] = True

    ice_border = (138, 92, 18, 255)
    ice_body_lt = (158, 242, 255, 135)
    ice_body_md = (94, 212, 252, 145)
    ice_body_dk = (52, 166, 228, 155)

    for y in range(16):
        for x in range(16):
            if not ice_mask[y][x]:
                continue
            is_edge = any(
                nx < 0 or nx >= 16 or ny < 0 or ny >= 16 or not ice_mask[ny][nx]
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
            )
            if is_edge:
                ipx[x, y] = ice_border
            elif x in (2, 13) or y in (2, 13):
                ipx[x, y] = (255, 228, 104, 245) if (x + y) % 2 == 0 else (244, 186, 52, 235)
            elif (x + y) < 13:
                ipx[x, y] = ice_body_lt
            elif (x + y) < 20:
                ipx[x, y] = ice_body_md
            else:
                ipx[x, y] = ice_body_dk

    for sx, sy in ((3, 6), (4, 5), (5, 4), (6, 3), (9, 12), (10, 11), (11, 10), (12, 9)):
        ipx[sx, sy] = (244, 253, 255, 225)
    for sx, sy in ((4, 0), (11, 0), (3, 3), (12, 3), (13, 12)):
        ipx[sx, sy] = (255, 252, 206, 250)

    comp = Image.alpha_composite(g, ice_ov)
    cpx = comp.load()
    for gx, gy in ((5, 5), (10, 5), (5, 10), (10, 10)):
        cpx[gx, gy] = (255, 224, 96, 255)
    draw_pokeball_crest_16(cpx)
    for sx, sy in ((1, 1), (14, 1), (1, 14), (14, 14)):
        cpx[sx, sy] = (255, 244, 148, 240)

    return comp.resize((32, 32), Image.Resampling.NEAREST)


def make_prism_crate(goal_locked: bool = False) -> Image.Image:
    """Faceted luminous violet-cyan crystal Element Prism cube with 4-way star core!"""
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()

    # Soft luminous ground aura + shadow
    for y in range(13, 16):
        for x in range(2, 14):
            px[x, y] = (32, 16, 56, 118)

    # Octagonal chamfered crystal cube mask (x=1..14, y=1..14, cut 2px corners -> unmistakable prism!)
    mask = [[False] * 16 for _ in range(16)]
    for y in range(1, 15):
        for x in range(1, 15):
            if abs(x - 7.5) + abs(y - 7.5) <= 11.2:
                mask[y][x] = True

    outline = (132, 76, 16, 255) if goal_locked else (36, 18, 68, 255)

    # 4 directional facet palettes (top-left cyan sheen, top-right lavender, bottom-left violet, bottom-right deep indigo/magenta)
    if not goal_locked:
        f_tl = (136, 244, 255, 255)
        f_tl_hi = (224, 255, 255, 255)
        f_tr = (184, 142, 255, 255)
        f_bl = (128, 86, 232, 255)
        f_br = (84, 46, 168, 255)
        f_mid = (156, 114, 248, 255)
        rim_col_a = (212, 248, 255, 255)
        rim_col_b = (216, 132, 255, 255)
    else:
        # Glowing golden-magenta goal-locked prism!
        f_tl = (255, 224, 132, 255)
        f_tl_hi = (255, 250, 214, 255)
        f_tr = (248, 124, 224, 255)
        f_bl = (216, 84, 198, 255)
        f_br = (146, 46, 148, 255)
        f_mid = (238, 146, 212, 255)
        rim_col_a = (255, 236, 112, 255)
        rim_col_b = (246, 182, 48, 255)

    for y in range(16):
        for x in range(16):
            if not mask[y][x]:
                continue
            is_edge = any(
                nx < 0 or nx >= 16 or ny < 0 or ny >= 16 or not mask[ny][nx]
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
            )
            if is_edge:
                px[x, y] = outline
                continue

            dx = x - 7.5
            dy = y - 7.5
            dist_manh = abs(dx) + abs(dy)
            is_rim = (x in (2, 13)) or (y in (2, 13)) or dist_manh >= 9.6

            if is_rim:
                if goal_locked:
                    px[x, y] = rim_col_a if (x + y) % 2 == 0 else rim_col_b
                else:
                    px[x, y] = rim_col_a if (dx + dy) < 0 else rim_col_b
                continue

            # Diagonal X-cut prism facets
            if dy < 0 and dx < 0:
                px[x, y] = f_tl_hi if (x + y) <= 8 else f_tl
            elif dy < 0 and dx >= 0:
                px[x, y] = f_tr
            elif dy >= 0 and dx < 0:
                px[x, y] = f_bl
            else:
                px[x, y] = f_br

            # Crisp inner diagonal facet ridge lines
            if abs(abs(dx) - abs(dy)) < 0.65 and dist_manh > 3.5:
                px[x, y] = f_tl_hi if (dx + dy) < 0 else f_mid

    # 4 cardinal beam-refraction emitter notches (N, S, E, W) -> instantly reads as 4-way elemental splitter!
    notch_hi = (255, 252, 198, 255) if goal_locked else (182, 255, 255, 255)
    notch_glow = (255, 168, 242, 255) if goal_locked else (106, 224, 255, 255)
    for nx, ny in ((7, 1), (8, 1), (7, 14), (8, 14), (1, 7), (1, 8), (14, 7), (14, 8)):
        px[nx, ny] = notch_hi
    for nx, ny in ((7, 2), (8, 2), (7, 13), (8, 13), (2, 7), (2, 8), (13, 7), (13, 8)):
        px[nx, ny] = notch_glow

    if not goal_locked:
        # Brilliant 4-pointed luminous star core centered at (7..8, 7..8)
        star_core = (255, 255, 255, 255)
        star_ray_c = (152, 250, 255, 255)
        star_ray_m = (255, 152, 252, 255)
        # Cardinal star rays reaching outward toward all 4 emitters
        for i in range(4, 12):
            px[i, 7] = star_ray_c
            px[i, 8] = star_ray_m
            px[7, i] = star_ray_c
            px[8, i] = star_ray_m
        # Bright center diamond core
        for cx, cy in ((7, 6), (8, 6), (6, 7), (9, 7), (6, 8), (9, 8), (7, 9), (8, 9)):
            px[cx, cy] = (232, 252, 255, 255)
        for cx, cy in ((7, 7), (8, 7), (7, 8), (8, 8)):
            px[cx, cy] = star_core
        # Outer prism sparkle glints
        for sx, sy in ((2, 2), (13, 2), (13, 13), (2, 13)):
            px[sx, sy] = (224, 252, 255, 220)
    else:
        # Golden-magenta star rays + centered Poké Ball crest on goal!
        for i in range(3, 13):
            px[i, 7] = (255, 236, 128, 255)
            px[i, 8] = (255, 162, 238, 255)
            px[7, i] = (255, 236, 128, 255)
            px[8, i] = (255, 162, 238, 255)
        draw_pokeball_crest_16(px)
        for sx, sy in ((1, 1), (14, 1), (1, 14), (14, 14)):
            px[sx, sy] = (255, 248, 168, 245)

    return g.resize((32, 32), Image.Resampling.NEAREST)


def make_wind_tile(direction: str) -> Image.Image:
    """Crisp translucent sky-teal airflow floor vent with clear white pixel chevrons (U/D/L/R)."""
    # Author canonical UP-pointing wind vent on 16x16 logical grid, then rotate cleanly!
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()

    # Translucent sky-teal airflow bed (lets biome floor show through!)
    bg_soft = (46, 178, 198, 122)
    bg_mid = (72, 206, 222, 152)
    bg_hi = (128, 236, 244, 176)
    rim_dk = (22, 92, 114, 215)
    rim_lt = (168, 246, 252, 210)
    streak = (196, 250, 255, 200)
    chev_outline = (18, 86, 108, 245)
    chev_white = (250, 255, 255, 255)
    chev_tint = (192, 248, 255, 255)

    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                # Subtle dashed vent frame corners so wind zone grid boundaries are super readable
                if (x in (0, 15) and y in (0, 1, 2, 13, 14, 15)) or (y in (0, 15) and x in (0, 1, 2, 13, 14, 15)):
                    px[x, y] = rim_dk
                else:
                    px[x, y] = (36, 142, 164, 135)
            elif x in (1, 14) or y in (1, 14):
                px[x, y] = rim_lt if (y == 1 or x == 1) else bg_soft
            else:
                # Vertical laminar airflow stripes (upward motion feel)
                if x in (3, 12):
                    px[x, y] = bg_hi if ((y % 4) in (0, 1)) else bg_mid
                elif x in (7, 8):
                    px[x, y] = bg_hi
                else:
                    px[x, y] = bg_mid if ((x + y) % 3 != 0) else bg_soft

    # Crisp wind speed streaks on left & right lanes
    for sx, sy in ((2, 3), (2, 4), (2, 10), (2, 11), (13, 5), (13, 6), (13, 11), (13, 12)):
        px[sx, sy] = streak

    # Two bold stacked UP-pointing pixel chevrons (`^`) for instant clarity
    def draw_up_chevron(tip_y: int) -> None:
        # 2px-thick bold white chevron spanning x=3..12
        chev_pts: list[tuple[int, int]] = []
        for dx in range(0, 5):
            cy = tip_y + dx
            lx = 7 - dx
            rx = 8 + dx
            for px_x in (lx, rx):
                chev_pts.append((px_x, cy))
                chev_pts.append((px_x, cy + 1))
        # Dark teal crisp outline underneath/around chevron for high contrast on bright floors
        for cx, cy in chev_pts:
            for ox, oy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                nx, ny = cx + ox, cy + oy
                if 1 <= nx <= 14 and 1 <= ny <= 14 and (nx, ny) not in chev_pts:
                    px[nx, ny] = chev_outline
        # Fill crisp white chevron body (top pixel pure white, bottom pixel icy mint)
        for dx in range(0, 5):
            cy = tip_y + dx
            lx = 7 - dx
            rx = 8 + dx
            for px_x in (lx, rx):
                if 1 <= cy <= 14:
                    px[px_x, cy] = chev_white
                if 1 <= cy + 1 <= 14:
                    px[px_x, cy + 1] = chev_tint

    draw_up_chevron(2)
    draw_up_chevron(8)

    if direction == "up":
        rotated = g
    elif direction == "right":
        rotated = g.transpose(Image.Transpose.ROTATE_270)
    elif direction == "down":
        rotated = g.transpose(Image.Transpose.ROTATE_180)
    elif direction == "left":
        rotated = g.transpose(Image.Transpose.ROTATE_90)
    else:
        raise ValueError(f"Unknown wind direction: {direction}")

    return rotated.resize((32, 32), Image.Resampling.NEAREST)


def make_brazier(lit: bool) -> Image.Image:
    """Ancient bronze/stone temple fire brazier bowl (unlit charcoal vs blazing golden-orange)."""
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()

    # Ground contact shadow
    for y in range(13, 16):
        for x in range(2, 14):
            px[x, y] = (14, 12, 18, 120)

    # Radiant warm golden fire halo behind lit brazier
    if lit:
        for y in range(16):
            for x in range(16):
                dist = math.hypot(x - 7.5, y - 5.2)
                if dist <= 6.8:
                    alpha = int(max(0, (1.0 - dist / 6.8) * 140))
                    px[x, y] = (255, 168, 38, alpha)

    outline = (34, 24, 20, 255)
    stone_dk = (58, 54, 62, 255)
    stone_md = (92, 86, 98, 255)
    stone_lt = (132, 126, 140, 255)

    bronze_dk = (118, 66, 26, 255) if lit else (76, 52, 34, 255)
    bronze_md = (178, 108, 42, 255) if lit else (122, 86, 54, 255)
    bronze_lt = (242, 174, 74, 255) if lit else (168, 126, 82, 255)
    bronze_hi = (255, 224, 134, 255) if lit else (206, 168, 118, 255)

    # Stepped ancient temple stone pedestal base (y=12..14, x=3..12)
    for y in range(12, 15):
        for x in range(3, 13):
            if y in (12, 14) or x in (3, 12):
                px[x, y] = outline
            elif x <= 6:
                px[x, y] = stone_lt
            elif x <= 9:
                px[x, y] = stone_md
            else:
                px[x, y] = stone_dk

    # Narrow carved bronze stem (y=11, x=5..10)
    px[4, 11] = outline
    px[11, 11] = outline
    for x in range(5, 11):
        px[x, 11] = bronze_lt if x <= 7 else bronze_dk

    # Wide temple bronze bowl body (y=7..11, tapering from x=2..13 down to x=4..11)
    bowl_spans = [
        (7, 2, 13),
        (8, 2, 13),
        (9, 3, 12),
        (10, 4, 11),
    ]
    for y, x0, x1 in bowl_spans:
        for x in range(x0, x1 + 1):
            if x in (x0, x1) or y == 10:
                px[x, y] = outline
            elif y == 7:
                # Ornate upper bowl rim
                px[x, y] = bronze_hi if x <= 7 else bronze_lt
            elif y == 8:
                # Decorative riveted temple band
                if x in (5, 7, 8, 10):
                    px[x, y] = bronze_hi if lit else bronze_lt
                else:
                    px[x, y] = bronze_md if x <= 9 else bronze_dk
            else:
                px[x, y] = bronze_md if x <= 7 else bronze_dk

    # Bowl interior charcoal bed (y=6..7, x=3..12)
    if not lit:
        coal_dk = (28, 26, 32, 255)
        coal_md = (50, 46, 56, 255)
        coal_ash = (84, 78, 90, 255)
        coal_dim = (116, 48, 34, 255)
        for x in range(3, 13):
            px[x, 6] = outline if x in (3, 12) else (coal_md if x % 2 == 0 else coal_dk)
            if 4 <= x <= 11:
                px[x, 7] = coal_dk if x % 2 == 0 else coal_md
        # Stacked unlit charcoal mound at y=5
        for x in range(5, 11):
            px[x, 5] = coal_ash if x in (6, 9) else coal_md
        px[7, 4] = coal_dk
        px[8, 4] = coal_ash
        # Faint unlit crimson-brown dead ember hint
        px[6, 6] = coal_dim
        px[9, 6] = coal_dim
    else:
        # Glowing bed of white-hot & orange coals
        for x in range(3, 13):
            px[x, 7] = (255, 178, 42, 255) if 4 <= x <= 11 else bronze_hi
            px[x, 6] = (255, 226, 92, 255) if 5 <= x <= 10 else (246, 102, 22, 255)

        # Tall blazing sacred temple flame tongues!
        f_red = (214, 38, 16, 255)
        f_org = (252, 106, 20, 255)
        f_gld = (255, 202, 42, 255)
        f_wht = (255, 254, 212, 255)

        flames = [
            (5.0, 6, 5, 2.0, -1),
            (7.5, 6, 7, 3.2, 1),
            (10.2, 6, 5, 2.0, 1),
        ]
        for cx, by, fh, hw, ldir in flames:
            for dy in range(fh):
                y = by - dy
                if y < 0 or y > 6:
                    continue
                t = dy / max(1, fh - 1)
                w = hw * (1.0 - t * 0.80)
                lean = 0.5 * math.sin(t * math.pi) * ldir
                for x in range(2, 14):
                    dist = abs(x - (cx + lean))
                    if dist <= w:
                        if dist <= w * 0.36 and t < 0.62:
                            px[x, y] = f_wht
                        elif dist <= w * 0.70 and t < 0.82:
                            px[x, y] = f_gld
                        elif t < 0.92:
                            px[x, y] = f_org
                        else:
                            px[x, y] = f_red

        # Floating temple flame sparks
        for sx, sy, col in (
            (3, 2, f_gld),
            (7, 0, f_wht),
            (12, 2, f_org),
            (11, 1, f_gld),
            (4, 1, f_org),
        ):
            px[sx, sy] = col

    return g.resize((32, 32), Image.Resampling.NEAREST)


def make_fire_gate_closed() -> Image.Image:
    """Blazing crimson-amber fire rune barrier posts — linked to 'a' braziers."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Translucent crimson-amber flame heat shimmer field
    d.rectangle([6, 4, 25, 27], fill=(242, 62, 18, 72))

    # 3 roaring jagged flame barrier beams (crimson aura -> blazing orange -> golden-white core)
    beam_rows = [8, 15, 22]
    for idx, by in enumerate(beam_rows):
        d.rectangle([5, by - 2, 26, by + 4], fill=(214, 38, 16, 155))
        d.rectangle([5, by - 1, 26, by + 3], fill=(252, 108, 22, 255))
        d.rectangle([6, by, 25, by + 2], fill=(255, 206, 56, 255))
        # Flickering flame crests along each beam
        for fx in range(8 + (idx % 2) * 2, 24, 4):
            d.rectangle([fx, by - 3, fx + 1, by - 1], fill=(255, 168, 38, 235))
            d.rectangle([fx, by, fx + 1, by + 1], fill=(255, 252, 204, 255))

    # Central ancient obsidian-gold fire rune seal diamond
    d.polygon([(16, 10), (21, 16), (16, 22), (11, 16)], fill=(72, 22, 16, 255), outline=(255, 198, 62, 255))
    d.polygon([(16, 12), (19, 16), (16, 20), (13, 16)], fill=(255, 114, 24, 255))
    d.rectangle([15, 15, 16, 16], fill=(255, 252, 206, 255))

    # Floating ember sparks
    for sx, sy in ((9, 5), (22, 5), (10, 26), (21, 26)):
        d.rectangle([sx, sy, sx + 1, sy + 1], fill=(255, 218, 92, 235))

    # Left & right carved obsidian-bronze fire rune emitter posts
    for px0 in (0, 25):
        d.rectangle([px0, 2, px0 + 6, 29], fill=(38, 18, 18, 255))
        d.rectangle([px0 + 1, 3, px0 + 5, 28], fill=(108, 48, 30, 255))
        d.rectangle([px0 + 1, 3, px0 + 3, 27], fill=(166, 86, 44, 255))
        # Gold rune bands on posts
        for hy in (11, 19):
            d.rectangle([px0 + 1, hy, px0 + 5, hy + 1], fill=(255, 196, 58, 255))
        # Blazing crimson-amber fire nozzles
        for ny in (7, 14, 21):
            nx = px0 + 5 if px0 == 0 else px0 + 1
            d.rectangle([nx, ny, nx, ny + 3], fill=(255, 134, 34, 255))
        # Top fire rune crystal gem
        d.rectangle([px0 + 2, 4, px0 + 4, 6], fill=(255, 78, 28, 255))
        d.point((px0 + 3, 5), fill=(255, 242, 168, 255))

    return img


def make_fire_gate_open() -> Image.Image:
    """Retracted ember socket floor rails — 100% clearly passable!"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Recessed obsidian-ember floor socket rails (thin, semi-transparent)
    for ry in (8, 22):
        d.rectangle([4, ry, 27, ry + 1], fill=(58, 26, 20, 148))
        d.line([(4, ry + 2), (27, ry + 2)], fill=(255, 164, 68, 110))
    # Subtle ember ash guide dots in center
    for gx in (9, 15, 21):
        d.rectangle([gx, 15, gx + 1, 16], fill=(255, 158, 62, 92))

    # Retracted low-profile bronze side rune posts flush to left & right edges
    for px0 in (0, 28):
        d.rectangle([px0, 4, px0 + 3, 27], fill=(42, 20, 18, 240))
        d.rectangle([px0 + 1, 5, px0 + 2, 26], fill=(138, 76, 40, 245))
        # Warm golden unlocked rune pips
        d.rectangle([px0 + 1, 6, px0 + 2, 7], fill=(255, 224, 96, 255))
        d.rectangle([px0 + 1, 24, px0 + 2, 25], fill=(255, 224, 96, 255))

    return img


def make_warp_tile(
    outer_ring: tuple[int, int, int],
    mid_swirl: tuple[int, int, int],
    bright_swirl: tuple[int, int, int],
    core: tuple[int, int, int],
    housing_dark: tuple[int, int, int],
    housing_hi: tuple[int, int, int],
    housing_lo: tuple[int, int, int],
    stud_col: tuple[int, int, int],
) -> Image.Image:
    """Swirling pixel-art teleporter pad (16x16 logical grid upscaled 2x nearest -> 32x32)."""
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()
    cx, cy = 7.5, 7.5
    for y in range(16):
        for x in range(16):
            dx = x - cx
            dy = y - cy
            dist = math.hypot(dx, dy)
            if dist > 7.4:
                continue
            if dist > 6.5:
                px[x, y] = (*housing_dark, 255)
            elif dist > 5.7:
                px[x, y] = (*housing_hi, 255) if (dx + dy) < 0 else (*housing_lo, 255)
            elif dist < 1.65:
                px[x, y] = (*core, 255)
            else:
                angle = math.atan2(dy, dx)
                swirl = math.sin(angle * 3.0 - dist * 1.4)
                if swirl > 0.35:
                    px[x, y] = (*bright_swirl, 255)
                elif swirl > -0.25:
                    px[x, y] = (*mid_swirl, 255)
                else:
                    px[x, y] = (*outer_ring, 255)
    # 4 ornate corner anchor studs + cardinal twin pips to visually signify Warp Pair 2 (3/4)
    for sx, sy in ((2, 2), (13, 2), (2, 13), (13, 13)):
        px[sx, sy] = (*stud_col, 255)
    for sx, sy in ((7, 1), (8, 1), (7, 14), (8, 14)):
        px[sx, sy] = (*bright_swirl, 255)
    return g.resize((32, 32), Image.Resampling.NEAREST)


def build_v2_mechanic_tiles(ski: Image.Image) -> list[str]:
    """Generate all 17 v2.0 32x32 RGBA mechanic tiles in assets/tiles/."""
    rock_16 = ski.crop((9 * 16, 6 * 16, 10 * 16, 7 * 16)).convert("RGBA")
    created: list[str] = []

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        rgba = img.convert("RGBA")
        out_path = TILES_DIR / name
        rgba.save(out_path)
        created.append(name)

    save_tile("wood_crate.png", make_wood_crate(goal_locked=False, ignited=False))
    save_tile("wood_crate_goal.png", make_wood_crate(goal_locked=True, ignited=False))
    save_tile("wood_crate_ignited.png", make_wood_crate(goal_locked=False, ignited=True))
    save_tile("wood_bridge.png", make_wood_bridge())
    save_tile("frozen_boulder_goal.png", make_frozen_boulder_goal(rock_16))
    save_tile("prism_crate.png", make_prism_crate(goal_locked=False))
    save_tile("prism_crate_goal.png", make_prism_crate(goal_locked=True))

    save_tile("wind_up.png", make_wind_tile("up"))
    save_tile("wind_down.png", make_wind_tile("down"))
    save_tile("wind_left.png", make_wind_tile("left"))
    save_tile("wind_right.png", make_wind_tile("right"))

    save_tile("brazier_off.png", make_brazier(lit=False))
    save_tile("brazier_on.png", make_brazier(lit=True))
    save_tile("fire_gate_closed.png", make_fire_gate_closed())
    save_tile("fire_gate_open.png", make_fire_gate_open())

    # warp_c: emerald-gold swirling second warp pad ('3')
    save_tile(
        "warp_c.png",
        make_warp_tile(
            outer_ring=(14, 92, 62),
            mid_swirl=(34, 198, 122),
            bright_swirl=(244, 224, 92),
            core=(255, 254, 218),
            housing_dark=(24, 48, 36),
            housing_hi=(196, 174, 88),
            housing_lo=(74, 98, 72),
            stud_col=(255, 234, 114),
        ),
    )
    # warp_d: amber-emerald twin second warp pad ('4')
    save_tile(
        "warp_d.png",
        make_warp_tile(
            outer_ring=(124, 62, 16),
            mid_swirl=(242, 158, 38),
            bright_swirl=(118, 242, 146),
            core=(255, 252, 214),
            housing_dark=(48, 32, 18),
            housing_hi=(116, 206, 134),
            housing_lo=(104, 72, 38),
            stud_col=(128, 250, 158),
        ),
    )

    return created


# ---------------------------------------------------------------------------
# Section 2: 5 New GBA-Styled Chapter Biomes (from Kenney CC0 Sheets)
# ---------------------------------------------------------------------------


def build_extra_five_biomes(
    town: Image.Image,
    dungeon: Image.Image,
    ski: Image.Image,
) -> list[str]:
    """Generate 5 extra chapter biomes (floor, floor_alt, wall, boulder, boulder_goal) cleanly."""
    created: list[str] = []
    rock_16 = ski.crop((9 * 16, 6 * 16, 10 * 16, 7 * 16)).convert("RGBA")

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        rgba = img.convert("RGBA")
        rgba.save(TILES_DIR / name)
        created.append(name)

    # -----------------------------------------------------------------------
    # 1. vermilion_ember (Ch 3 枯叶火窟: warm volcanic slate floor & crimson-brick walls)
    # -----------------------------------------------------------------------
    ve_floor_raw = crop_kenney_tile(dungeon, 0, 4)
    ve_floor = remap_by_luminance(
        ve_floor_raw,
        [
            (62, 48, 52),
            (88, 70, 72),
            (114, 92, 92),
            (142, 116, 112),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    ve_floor = add_subtle_seam(ve_floor, highlight_alpha=20, shadow_alpha=44)

    ve_floor_alt_raw = crop_kenney_tile(dungeon, 6, 3)
    ve_floor_alt = remap_by_luminance(
        ve_floor_alt_raw,
        [
            (58, 44, 48),
            (84, 66, 68),
            (108, 86, 86),
            (136, 110, 106),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    # Tiny warm cinder speck on alt slate floor
    ve_floor_alt = composite_overlay(
        ve_floor_alt, lambda d: d.rectangle([22, 10, 23, 11], fill=(224, 112, 58, 125))
    )
    ve_floor_alt = add_subtle_seam(ve_floor_alt, highlight_alpha=18, shadow_alpha=44)

    ve_wall_raw = crop_kenney_tile(town, 6, 10)
    ve_wall = remap_by_luminance(
        ve_wall_raw,
        [
            (48, 16, 20),
            (98, 28, 30),
            (148, 44, 38),
            (194, 74, 52),
            (236, 128, 78),
        ],
        min_lum=0.14,
        max_lum=0.84,
    )
    # Glowing ember mortar hairline & kiln trim
    ve_wall = composite_overlay(
        ve_wall, lambda d: d.rectangle([2, 15, 29, 16], fill=(246, 142, 54, 145))
    )
    ve_wall = add_wall_bevel(
        ve_wall,
        top_highlight=(255, 164, 104, 95),
        bottom_shadow=(32, 10, 12, 150),
        border_dark=(38, 12, 14, 170),
    )

    ve_boulder_pal = {
        "outline": (44, 22, 22),
        "dark": (96, 48, 44),
        "mid": (138, 74, 62),
        "light": (182, 112, 88),
        "highlight": (232, 168, 128),
        "rim": (82, 38, 34),
    }
    ve_boulder = build_boulder_tile(
        rock_16, ve_boulder_pal, accent_dots=[(5, 5, (255, 142, 56)), (10, 8, (255, 194, 84))], goal_locked=False
    )
    ve_boulder_goal = build_boulder_tile(rock_16, ve_boulder_pal, goal_locked=True)

    save_tile("vermilion_ember_floor.png", ve_floor)
    save_tile("vermilion_ember_floor_alt.png", ve_floor_alt)
    save_tile("vermilion_ember_wall.png", ve_wall)
    save_tile("vermilion_ember_boulder.png", ve_boulder)
    save_tile("vermilion_ember_boulder_goal.png", ve_boulder_goal)

    # -----------------------------------------------------------------------
    # 2. violet_wind (Ch 5 桔梗风塔: sunlit bamboo/sky-wood floor & teal-pagoda walls)
    # -----------------------------------------------------------------------
    vw_floor_raw = crop_kenney_tile(dungeon, 1, 3)
    vw_floor = remap_by_luminance(
        vw_floor_raw,
        [
            (156, 124, 72),
            (194, 162, 102),
            (224, 198, 134),
            (244, 226, 168),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    # Crisp bamboo/wood plank join vertical pegs
    def _draw_vw_floor(d: ImageDraw.ImageDraw) -> None:
        d.line([(15, 0), (15, 15)], fill=(142, 108, 60, 125))
        d.line([(16, 16), (16, 31)], fill=(142, 108, 60, 125))

    vw_floor = add_subtle_seam(composite_overlay(vw_floor, _draw_vw_floor), highlight_alpha=30, shadow_alpha=34)

    vw_floor_alt = remap_by_luminance(
        vw_floor_raw,
        [
            (148, 118, 68),
            (184, 154, 96),
            (214, 190, 126),
            (236, 218, 158),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    def _draw_vw_floor_alt(d: ImageDraw.ImageDraw) -> None:
        d.line([(7, 0), (7, 15)], fill=(138, 104, 56, 120))
        d.line([(23, 16), (23, 31)], fill=(138, 104, 56, 120))
        d.rectangle([12, 14, 19, 15], fill=(252, 246, 212, 130))

    vw_floor_alt = add_subtle_seam(composite_overlay(vw_floor_alt, _draw_vw_floor_alt), highlight_alpha=28, shadow_alpha=34)

    vw_wall_raw = crop_kenney_tile(town, 1, 4)
    vw_wall = remap_by_luminance(
        vw_wall_raw,
        [
            (16, 52, 62),
            (28, 92, 104),
            (48, 138, 148),
            (88, 184, 188),
            (156, 228, 224),
        ],
        min_lum=0.16,
        max_lum=0.84,
    )
    # Warm pagoda golden eaves trim along bottom & top ridge
    def _draw_vw_wall(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([1, 24, 30, 26], fill=(232, 190, 94, 225))
        d.rectangle([1, 26, 30, 27], fill=(158, 114, 44, 225))
        d.rectangle([2, 3, 29, 4], fill=(182, 242, 236, 160))

    vw_wall = composite_overlay(vw_wall, _draw_vw_wall)
    vw_wall = add_wall_bevel(
        vw_wall,
        top_highlight=(186, 248, 240, 110),
        bottom_shadow=(12, 36, 44, 140),
        border_dark=(16, 44, 52, 160),
    )

    vw_boulder_pal = {
        "outline": (24, 56, 62),
        "dark": (64, 116, 122),
        "mid": (104, 162, 164),
        "light": (154, 206, 204),
        "highlight": (214, 246, 240),
        "rim": (52, 96, 102),
    }
    vw_boulder = build_boulder_tile(
        rock_16, vw_boulder_pal, accent_dots=[(5, 4, (238, 214, 118)), (10, 6, (172, 246, 242))], goal_locked=False
    )
    vw_boulder_goal = build_boulder_tile(rock_16, vw_boulder_pal, goal_locked=True)

    save_tile("violet_wind_floor.png", vw_floor)
    save_tile("violet_wind_floor_alt.png", vw_floor_alt)
    save_tile("violet_wind_wall.png", vw_wall)
    save_tile("violet_wind_boulder.png", vw_boulder)
    save_tile("violet_wind_boulder_goal.png", vw_boulder_goal)

    # -----------------------------------------------------------------------
    # 3. goldenrod_prism (Ch 6 满金棱镜馆: polished golden-cream marble floor & royal indigo-gold trim walls)
    # -----------------------------------------------------------------------
    gp_floor_raw = crop_kenney_tile(town, 1, 9)
    gp_floor = remap_by_luminance(
        gp_floor_raw,
        [
            (182, 164, 126),
            (214, 198, 158),
            (236, 224, 188),
            (250, 244, 218),
        ],
        min_lum=0.22,
        max_lum=0.92,
    )
    def _draw_gp_floor(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 2, 29, 29], outline=(206, 170, 96, 130))
        d.line([(6, 11), (11, 6)], fill=(255, 254, 242, 180), width=1)
        d.line([(20, 25), (25, 20)], fill=(255, 254, 242, 130), width=1)

    gp_floor = add_subtle_seam(composite_overlay(gp_floor, _draw_gp_floor), highlight_alpha=36, shadow_alpha=34)

    gp_floor_alt = remap_by_luminance(
        gp_floor_raw,
        [
            (174, 156, 120),
            (206, 190, 150),
            (228, 214, 176),
            (244, 234, 204),
        ],
        min_lum=0.22,
        max_lum=0.92,
    )
    def _draw_gp_floor_alt(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 2, 29, 29], outline=(204, 168, 92, 140))
        d.polygon([(16, 10), (22, 16), (16, 22), (10, 16)], fill=(238, 204, 122, 145), outline=(196, 150, 62, 185))
        d.rectangle([15, 15, 16, 16], fill=(255, 246, 204, 210))

    gp_floor_alt = add_subtle_seam(composite_overlay(gp_floor_alt, _draw_gp_floor_alt), highlight_alpha=32, shadow_alpha=36)

    gp_wall_raw = crop_kenney_tile(dungeon, 2, 1)
    gp_wall = remap_by_luminance(
        gp_wall_raw,
        [
            (20, 24, 66),
            (38, 46, 112),
            (62, 74, 158),
            (96, 112, 198),
            (148, 166, 234),
        ],
        min_lum=0.14,
        max_lum=0.84,
    )
    def _draw_gp_wall(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 4, 29, 6], fill=(242, 198, 76, 235))
        d.rectangle([2, 24, 29, 26], fill=(214, 166, 54, 225))
        d.polygon([(16, 10), (20, 15), (16, 20), (12, 15)], fill=(255, 224, 108, 240), outline=(146, 102, 24, 245))
        d.rectangle([15, 14, 16, 15], fill=(255, 252, 224, 255))

    gp_wall = composite_overlay(gp_wall, _draw_gp_wall)
    gp_wall = add_wall_bevel(
        gp_wall,
        top_highlight=(255, 232, 144, 120),
        bottom_shadow=(14, 16, 48, 150),
        border_dark=(18, 20, 56, 170),
    )

    gp_boulder_pal = {
        "outline": (42, 36, 68),
        "dark": (94, 86, 134),
        "mid": (146, 138, 182),
        "light": (204, 194, 222),
        "highlight": (248, 242, 236),
        "rim": (82, 72, 116),
    }
    gp_boulder = build_boulder_tile(
        rock_16, gp_boulder_pal, accent_dots=[(5, 5, (255, 218, 96)), (10, 7, (148, 224, 255))], goal_locked=False
    )
    gp_boulder_goal = build_boulder_tile(rock_16, gp_boulder_pal, goal_locked=True)

    save_tile("goldenrod_prism_floor.png", gp_floor)
    save_tile("goldenrod_prism_floor_alt.png", gp_floor_alt)
    save_tile("goldenrod_prism_wall.png", gp_wall)
    save_tile("goldenrod_prism_boulder.png", gp_boulder)
    save_tile("goldenrod_prism_boulder_goal.png", gp_boulder_goal)

    # -----------------------------------------------------------------------
    # 4. fuchsia_fortress (Ch 8 浅红机关城: ninja tatami/stone courtyard floor & deep plum-wood walls)
    # -----------------------------------------------------------------------
    ff_floor_raw = crop_kenney_tile(town, 1, 9)
    ff_floor = remap_by_luminance(
        ff_floor_raw,
        [
            (102, 114, 80),
            (136, 150, 104),
            (166, 178, 126),
            (190, 202, 150),
        ],
        min_lum=0.20,
        max_lum=0.90,
    )
    # Authentic woven tatami border hem (deep plum-indigo cloth trim) & fine reed lines
    def _draw_ff_floor(d: ImageDraw.ImageDraw) -> None:
        for ty in range(4, 28, 3):
            d.line([(3, ty), (28, ty)], fill=(108, 122, 82, 95))
        d.rectangle([1, 1, 30, 30], outline=(76, 46, 84, 210))
        d.rectangle([2, 2, 29, 29], outline=(108, 70, 114, 130))

    ff_floor = add_subtle_seam(composite_overlay(ff_floor, _draw_ff_floor), highlight_alpha=22, shadow_alpha=40)

    ff_floor_alt_raw = crop_kenney_tile(dungeon, 6, 3)
    ff_floor_alt = remap_by_luminance(
        ff_floor_alt_raw,
        [
            (74, 76, 90),
            (102, 104, 120),
            (128, 130, 148),
            (156, 158, 176),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    ff_floor_alt = add_subtle_seam(
        composite_overlay(ff_floor_alt, lambda d: d.rectangle([2, 2, 29, 29], outline=(84, 58, 92, 125))),
        highlight_alpha=20,
        shadow_alpha=42,
    )

    ff_wall_raw = crop_kenney_tile(town, 1, 6)
    ff_wall = remap_by_luminance(
        ff_wall_raw,
        [
            (36, 16, 38),
            (66, 28, 66),
            (98, 44, 94),
            (136, 68, 122),
            (182, 108, 156),
        ],
        min_lum=0.14,
        max_lum=0.84,
    )
    def _draw_ff_wall(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([1, 13, 30, 17], fill=(52, 22, 54, 240))
        d.rectangle([1, 14, 30, 15], fill=(122, 58, 112, 235))
        for rx in (5, 15, 25):
            d.rectangle([rx, 14, rx + 1, 15], fill=(236, 198, 104, 255))

    ff_wall = composite_overlay(ff_wall, _draw_ff_wall)
    ff_wall = add_wall_bevel(
        ff_wall,
        top_highlight=(208, 146, 188, 95),
        bottom_shadow=(24, 10, 26, 150),
        border_dark=(30, 12, 32, 170),
    )

    ff_boulder_pal = {
        "outline": (42, 22, 46),
        "dark": (84, 52, 92),
        "mid": (124, 84, 132),
        "light": (168, 126, 174),
        "highlight": (216, 182, 220),
        "rim": (70, 42, 78),
    }
    ff_boulder = build_boulder_tile(
        rock_16, ff_boulder_pal, accent_dots=[(5, 5, (238, 192, 98)), (10, 8, (186, 124, 212))], goal_locked=False
    )
    ff_boulder_goal = build_boulder_tile(rock_16, ff_boulder_pal, goal_locked=True)

    save_tile("fuchsia_fortress_floor.png", ff_floor)
    save_tile("fuchsia_fortress_floor_alt.png", ff_floor_alt)
    save_tile("fuchsia_fortress_wall.png", ff_wall)
    save_tile("fuchsia_fortress_boulder.png", ff_boulder)
    save_tile("fuchsia_fortress_boulder_goal.png", ff_boulder_goal)

    # -----------------------------------------------------------------------
    # 5. blackthorn_dragon (Ch 9 烟墨龙穴: ancient jade-obsidian temple floor & carved dragon-pillar walls)
    # -----------------------------------------------------------------------
    bd_floor_raw = crop_kenney_tile(dungeon, 0, 4)
    bd_floor = remap_by_luminance(
        bd_floor_raw,
        [
            (28, 42, 46),
            (44, 68, 72),
            (64, 96, 98),
            (88, 128, 126),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    bd_floor = add_subtle_seam(
        composite_overlay(bd_floor, lambda d: d.rectangle([2, 2, 29, 29], outline=(78, 162, 142, 110))),
        highlight_alpha=24,
        shadow_alpha=48,
    )

    bd_floor_alt_raw = crop_kenney_tile(dungeon, 6, 3)
    bd_floor_alt = remap_by_luminance(
        bd_floor_alt_raw,
        [
            (24, 38, 42),
            (40, 62, 66),
            (58, 90, 92),
            (82, 120, 118),
        ],
        min_lum=0.18,
        max_lum=0.88,
    )
    def _draw_bd_floor_alt(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([2, 2, 29, 29], outline=(78, 168, 144, 115))
        d.polygon([(16, 11), (21, 16), (16, 21), (11, 16)], fill=(52, 126, 108, 145), outline=(114, 224, 184, 170))
        d.rectangle([15, 15, 16, 16], fill=(156, 246, 212, 190))

    bd_floor_alt = add_subtle_seam(composite_overlay(bd_floor_alt, _draw_bd_floor_alt), highlight_alpha=22, shadow_alpha=48)

    bd_wall_raw = crop_kenney_tile(dungeon, 4, 3)
    bd_wall = remap_by_luminance(
        bd_wall_raw,
        [
            (16, 24, 30),
            (28, 48, 56),
            (44, 82, 86),
            (72, 126, 122),
            (118, 186, 168),
        ],
        min_lum=0.14,
        max_lum=0.84,
    )
    def _draw_bd_wall(d: ImageDraw.ImageDraw) -> None:
        d.rectangle([4, 3, 7, 28], fill=(32, 64, 68, 230))
        d.rectangle([5, 4, 6, 27], fill=(104, 214, 176, 215))
        d.rectangle([24, 3, 27, 28], fill=(32, 64, 68, 230))
        d.rectangle([25, 4, 26, 27], fill=(104, 214, 176, 215))
        d.rectangle([9, 13, 22, 18], fill=(26, 44, 48, 245))
        d.rectangle([10, 14, 21, 17], fill=(224, 182, 74, 240))
        d.rectangle([14, 15, 17, 16], fill=(138, 248, 208, 255))

    bd_wall = composite_overlay(bd_wall, _draw_bd_wall)
    bd_wall = add_wall_bevel(
        bd_wall,
        top_highlight=(148, 232, 204, 110),
        bottom_shadow=(10, 16, 20, 160),
        border_dark=(12, 20, 24, 175),
    )

    bd_boulder_pal = {
        "outline": (18, 32, 36),
        "dark": (44, 76, 80),
        "mid": (74, 122, 120),
        "light": (118, 174, 164),
        "highlight": (182, 234, 218),
        "rim": (36, 62, 66),
    }
    bd_boulder = build_boulder_tile(
        rock_16, bd_boulder_pal, accent_dots=[(5, 5, (118, 246, 198)), (10, 8, (242, 202, 88))], goal_locked=False
    )
    bd_boulder_goal = build_boulder_tile(rock_16, bd_boulder_pal, goal_locked=True)

    save_tile("blackthorn_dragon_floor.png", bd_floor)
    save_tile("blackthorn_dragon_floor_alt.png", bd_floor_alt)
    save_tile("blackthorn_dragon_wall.png", bd_wall)
    save_tile("blackthorn_dragon_boulder.png", bd_boulder)
    save_tile("blackthorn_dragon_boulder_goal.png", bd_boulder_goal)

    return created


# ---------------------------------------------------------------------------
# Section 3: Update pokemon_roster.json (preserving all animations & sprites)
# ---------------------------------------------------------------------------


def update_pokemon_roster() -> bool:
    """Update v2.0 skill metadata in data/pokemon_roster.json while preserving everything else."""
    data = json.loads(ROSTER_JSON_PATH.read_text(encoding="utf-8"))
    pokemon_list = data.get("pokemon", [])
    updated_ids: set[str] = set()

    for entry in pokemon_list:
        pid = entry.get("id")
        if pid in V2_SKILL_METADATA:
            meta = V2_SKILL_METADATA[pid]
            entry["skill_name_zh"] = meta["skill_name_zh"]
            entry["skill_short_zh"] = meta["skill_short_zh"]
            entry["skill_desc_zh"] = meta["skill_desc_zh"]
            updated_ids.add(pid)

    missing = set(V2_SKILL_METADATA.keys()) - updated_ids
    if missing:
        raise RuntimeError(f"Missing Pokemon IDs in pokemon_roster.json: {sorted(missing)}")

    ROSTER_JSON_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return True


# ---------------------------------------------------------------------------
# Verification & Entrypoint
# ---------------------------------------------------------------------------


def verify_png(path: Path) -> tuple[tuple[int, int], str]:
    """Verify a PNG opens cleanly with Pillow, returning ((w, h), mode)."""
    with Image.open(path) as img:
        img.verify()
    with Image.open(path) as img:
        img.load()
        return img.size, img.mode


def main() -> int:
    TILES_DIR.mkdir(parents=True, exist_ok=True)

    town = Image.open(KENNEY_DIR / "tiny_town_tilemap.png").convert("RGBA")
    dungeon = Image.open(KENNEY_DIR / "tiny_dungeon_tilemap.png").convert("RGBA")
    ski = Image.open(KENNEY_DIR / "tiny_ski_tilemap.png").convert("RGBA")

    v2_tiles = build_v2_mechanic_tiles(ski)
    biome_tiles = build_extra_five_biomes(town, dungeon, ski)
    all_generated = v2_tiles + biome_tiles

    # Verify every generated PNG with Pillow
    for fname in all_generated:
        fp = TILES_DIR / fname
        size, mode = verify_png(fp)
        assert size == (32, 32), f"{fname} expected 32x32, got {size}"
        assert mode == "RGBA", f"{fname} expected RGBA, got {mode}"

    # Verify all 10 biomes have floor, floor_alt, and wall intact
    all_10_biomes = EXISTING_FIVE_BIOMES + NEW_FIVE_BIOMES
    biomes_ready = 0
    for biome in all_10_biomes:
        ok = True
        for suffix in ("floor", "floor_alt", "wall"):
            fp = TILES_DIR / f"{biome}_{suffix}.png"
            if not fp.exists():
                ok = False
                break
            size, _ = verify_png(fp)
            if size != (32, 32):
                ok = False
                break
        if ok:
            biomes_ready += 1

    roster_ok = update_pokemon_roster()

    print(f"Generated & verified {len(v2_tiles)} v2.0 mechanic tiles + {len(biome_tiles)} biome tiles ({len(all_generated)} total, all 32x32 RGBA).")
    print(f"Biomes ready: {biomes_ready}/10")
    print(f"Roster updated: {roster_ok} -> {ROSTER_JSON_PATH}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
