#!/usr/bin/env python3
"""Open-source asset pipeline for Poke-Sokoban.

Downloads, verifies, and composes:
  1. PMDCollab/SpriteCollab 8-directional sprites & portraits for 6 Pokemon.
  2. PokeAPI/sprites item icons.
  3. Kenney CC0 16x16 packs from OpenGameArt -> crisp 32x32 biome & interactive tiles.
  4. CREDITS.md with full license & per-Pokemon artist attributions.
  5. Visual contact sheet at tools/preview_assets.png.
"""

from __future__ import annotations

import colorsys
import json
import math
import os
import shutil
import sys
import tempfile
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

PROJECT_ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = PROJECT_ROOT / "assets"
POKEMON_DIR = ASSETS_DIR / "pokemon"
ITEMS_DIR = ASSETS_DIR / "items"
KENNEY_DIR = ASSETS_DIR / "third_party" / "kenney"
TILES_DIR = ASSETS_DIR / "tiles"
DATA_DIR = PROJECT_ROOT / "data"
TOOLS_DIR = PROJECT_ROOT / "tools"

ROSTER_JSON_PATH = DATA_DIR / "pokemon_roster.json"
CREDITS_MD_PATH = PROJECT_ROOT / "CREDITS.md"
PREVIEW_PNG_PATH = TOOLS_DIR / "preview_assets.png"

PMD_BASE = "https://raw.githubusercontent.com/PMDCollab/SpriteCollab/master"
POKEAPI_ITEMS_BASE = "https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/items"

POKEMON_SPECS: list[dict[str, Any]] = [
    {
        "id": "0025",
        "name_en": "Pikachu",
        "name_zh": "皮卡丘",
        "type": "电",
        "accent": "#F5C428",
        "quote": "皮卡皮卡！电力全开！",
        "extra_anims": ["Shoot"],
        "skill_anim": "Shoot",
        "skill_name_zh": "十万伏特",
        "skill_short_zh": "水+金属链式导电",
        "skill_desc_zh": "发射雷电光束，沿相连的水洼与金属箱链式传导，点亮沿途雷电线圈开启电磁闸门！",
    },
    {
        "id": "0004",
        "name_en": "Charmander",
        "name_zh": "小火龙",
        "type": "火",
        "accent": "#F06430",
        "quote": "火焰尾燃起来了，推吧！",
        "extra_anims": ["Strike"],
        "skill_anim": "Charge",
        "skill_name_zh": "喷射火焰",
        "skill_short_zh": "燃草·融冰成水·破冰刹车",
        "skill_desc_zh": "喷火连锁烧毁整片荆棘，或将冰块融化成导电水洼，还能融化冰面制造防滑刹车格！",
    },
    {
        "id": "0001",
        "name_en": "Bulbasaur",
        "name_zh": "妙蛙种子",
        "type": "草",
        "accent": "#48B868",
        "quote": "稳扎稳打，藤鞭蓄力！",
        "extra_anims": ["Shoot"],
        "skill_anim": "Shoot",
        "skill_name_zh": "藤鞭牵引",
        "skill_short_zh": "3格拉箱·跨水救援",
        "skill_desc_zh": "伸出3格藤鞭将木箱或冰块直接拉回身前，可跨过水沟拉物，也能救出贴墙死角的箱子！",
    },
    {
        "id": "0007",
        "name_en": "Squirtle",
        "name_zh": "杰尼龟",
        "type": "水",
        "accent": "#42A5F5",
        "quote": "杰尼杰尼！看我的怪力！",
        "extra_anims": ["Shoot"],
        "skill_anim": "Shoot",
        "skill_name_zh": "冲浪水枪",
        "skill_short_zh": "涉水·喷水造洼·灭熔岩",
        "skill_desc_zh": "唯一可在水面自由行走！水枪可冷却熔岩，还能在空地喷出导电水洼（最多3格）自建电路！",
    },
    {
        "id": "0133",
        "name_en": "Eevee",
        "name_zh": "伊布",
        "type": "一般",
        "accent": "#C68642",
        "quote": "轻巧灵活，换个角度试试！",
        "extra_anims": ["Shoot"],
        "skill_anim": "Shoot",
        "skill_name_zh": "电光一闪",
        "skill_short_zh": "闪跃翻越箱子/窄水",
        "skill_desc_zh": "高速闪跃直接翻过面前1格的任意箱子或窄水沟，轻松绕到箱子背面破局！",
    },
    {
        "id": "0066",
        "name_en": "Machop",
        "name_zh": "腕力",
        "type": "格斗",
        "accent": "#78909C",
        "quote": "秘传技·怪力，交给我！",
        "extra_anims": ["Strike"],
        "skill_anim": "Strike",
        "skill_name_zh": "怪力重推",
        "skill_short_zh": "推金属重箱·双箱齐推",
        "skill_desc_zh": "唯一能推动金属导电重箱！按 Space 可将双箱同时前推1格，或把单箱蓄力击飞2格！",
    },
]

POKEMON_ANIMATIONS = ["Walk", "Idle", "Attack", "Charge", "Hurt", "Hop", "Rotate"]
POKEMON_PORTRAITS = ["Normal", "Happy", "Joyous", "Determined", "Worried"]

POKEAPI_ITEMS = [
    "poke-ball.png",
    "great-ball.png",
    "ultra-ball.png",
    "master-ball.png",
    "premier-ball.png",
    "oran-berry.png",
    "sitrus-berry.png",
    "hard-stone.png",
    "ice-stone.png",
    "star-piece.png",
]

KENNEY_PACKS: list[dict[str, Any]] = [
    {
        "name": "Tiny Town",
        "slug": "tiny_town",
        "url": "https://opengameart.org/sites/default/files/kenney_tiny-town.zip",
        "extract": [
            ("Tilemap/tilemap_packed.png", "tiny_town_tilemap.png"),
        ],
    },
    {
        "name": "Tiny Dungeon",
        "slug": "tiny_dungeon",
        "url": "https://opengameart.org/sites/default/files/kenney_tinydungeon.zip",
        "extract": [
            ("Tilemap/tilemap_packed.png", "tiny_dungeon_tilemap.png"),
        ],
    },
    {
        "name": "Tiny Ski",
        "slug": "tiny_ski",
        "url": "https://opengameart.org/sites/default/files/kenney_tiny-ski.zip",
        "extract": [
            ("Tilemap/tilemap_packed.png", "tiny_ski_tilemap.png"),
        ],
    },
    {
        "name": "UI Pack: Pixel Adventure",
        "slug": "ui_pixel_adventure",
        "url": "https://opengameart.org/sites/default/files/kenney_ui-pack-pixel-adventure.zip",
        "extract": [
            (
                "Tilesheets/Large tiles/Thick outline/tilemap_packed.png",
                "ui_pixel_adventure_large_tilemap.png",
            ),
            (
                "Tilesheets/Small tiles/Thick outline/tilemap_packed.png",
                "ui_pixel_adventure_small_tilemap.png",
            ),
        ],
    },
]

BIOMES = [
    "viridian_forest",
    "mt_moon",
    "seafoam_ice",
    "saffron_psychic",
    "victory_road",
]

SHARED_TILES = [
    "goal_pad.png",
    "goal_pad_active.png",
    "ice_tile.png",
    "warp_a.png",
    "warp_b.png",
    "plate_off.png",
    "plate_on.png",
    "gate_closed.png",
    "gate_open.png",
    "shadow_small.png",
]

ELEMENTAL_TILES = [
    "water_tile.png",
    "water_tile_alt.png",
    "thorns_tile.png",
    "lava_tile.png",
    "coil_off.png",
    "coil_on.png",
    "elec_gate_closed.png",
    "elec_gate_open.png",
    "heavy_boulder.png",
    "heavy_boulder_goal.png",
    "frozen_boulder.png",
    "frozen_boulder_goal.png",
    "wood_crate.png",
    "wood_crate_goal.png",
    "wood_bridge.png",
]

USER_AGENT = "PokeSokobanAssetPipeline/1.0 (+https://github.com/PMDCollab/SpriteCollab)"


# ---------------------------------------------------------------------------
# Network & File Helpers
# ---------------------------------------------------------------------------


def download_bytes(url: str, retries: int = 4, timeout: int = 30) -> bytes:
    """Download URL bytes with retry & backoff."""
    last_err: Exception | None = None
    for attempt in range(1, retries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                if resp.status != 200:
                    raise urllib.error.HTTPError(
                        url, resp.status, f"HTTP {resp.status}", resp.headers, None
                    )
                return resp.read()
        except Exception as exc:  # noqa: BLE001
            last_err = exc
            if attempt < retries:
                wait_s = 1.2 * attempt
                print(f"  [retry {attempt}/{retries}] {url} ({exc}); waiting {wait_s:.1f}s")
                time.sleep(wait_s)
    raise RuntimeError(f"Failed to download {url} after {retries} attempts: {last_err}")


def download_file(url: str, dest: Path, force: bool = False) -> Path:
    """Download URL to dest if missing or forced."""
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 0 and not force:
        return dest
    data = download_bytes(url)
    dest.write_bytes(data)
    return dest


def verify_png(path: Path) -> tuple[int, int]:
    """Verify PNG integrity with Pillow and return (width, height)."""
    with Image.open(path) as img:
        img.verify()
    with Image.open(path) as img:
        img.load()
        return img.size


def safe_extract_zip(zip_path: Path, extract_dir: Path) -> None:
    """Safely extract zip into a fresh empty directory, rejecting path traversal."""
    root_resolved = extract_dir.resolve()
    with zipfile.ZipFile(zip_path, "r") as zf:
        for info in zf.infolist():
            member_path = (extract_dir / info.filename).resolve()
            if root_resolved != member_path and root_resolved not in member_path.parents:
                raise RuntimeError(f"Unsafe zip member path detected: {info.filename}")
        zf.extractall(extract_dir)


# ---------------------------------------------------------------------------
# Step 1: PMDCollab/SpriteCollab Pokemon Sprites & Portraits
# ---------------------------------------------------------------------------


def fetch_credit_name_map() -> dict[str, tuple[str, str]]:
    """Fetch PMDCollab credit_names.txt mapping Discord IDs -> (Name, Contact)."""
    mapping: dict[str, tuple[str, str]] = {"CHUNSOFT": ("CHUNSOFT (Spike Chunsoft)", "https://www.spike-chunsoft.com/")}
    try:
        raw = download_bytes(f"{PMD_BASE}/credit_names.txt").decode("utf-8", errors="replace")
        for line in raw.splitlines()[1:]:
            parts = line.split("\t")
            if len(parts) >= 2:
                name = parts[0].strip()
                discord_id = parts[1].strip()
                contact = parts[2].strip() if len(parts) >= 3 else ""
                if discord_id:
                    mapping[discord_id] = (name, contact)
    except Exception as exc:  # noqa: BLE001
        print(f"  [warn] Could not fetch credit_names.txt: {exc}")
    return mapping


def parse_credits_txt(path: Path, name_map: dict[str, tuple[str, str]]) -> list[dict[str, str]]:
    """Parse a PMDCollab credits.txt file into resolved artist attributions."""
    entries: list[dict[str, str]] = []
    seen: set[tuple[str, str]] = set()
    if not path.exists():
        return entries
    for raw_line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw_line.strip()
        if not line:
            continue
        parts = line.split("\t")
        if len(parts) < 2:
            continue
        artist_key = parts[1].strip()
        status = parts[2].strip() if len(parts) >= 3 else ""
        license_code = parts[3].strip() if len(parts) >= 4 else ""
        assets_list = parts[4].strip() if len(parts) >= 5 else ""
        name, contact = name_map.get(artist_key, (artist_key, ""))
        dedup_key = (name, assets_list)
        if dedup_key in seen:
            continue
        seen.add(dedup_key)
        entries.append(
            {
                "artist": name,
                "raw_id": artist_key,
                "contact": contact,
                "status": status,
                "license": license_code,
                "assets": assets_list,
            }
        )
    return entries


def parse_anim_data_xml(xml_path: Path) -> tuple[int, dict[str, dict[str, Any]]]:
    """Parse PMDCollab AnimData.xml and resolve CopyOf aliases if present."""
    tree = ET.parse(xml_path)
    root = tree.getroot()
    shadow_size_text = root.findtext("ShadowSize")
    shadow_size = int(shadow_size_text) if shadow_size_text is not None else 1

    anims_node = root.find("Anims")
    if anims_node is None:
        raise RuntimeError(f"No <Anims> element in {xml_path}")

    raw_anims: dict[str, dict[str, Any]] = {}
    for anim_el in anims_node.findall("Anim"):
        name = anim_el.findtext("Name")
        if not name:
            continue
        copy_of = anim_el.findtext("CopyOf")
        if copy_of:
            raw_anims[name] = {"copy_of": copy_of}
            continue
        fw_txt = anim_el.findtext("FrameWidth")
        fh_txt = anim_el.findtext("FrameHeight")
        if fw_txt is None or fh_txt is None:
            continue
        durations = [int(d.text) for d in anim_el.findall("Durations/Duration") if d.text is not None]
        hit_txt = anim_el.findtext("HitFrame")
        rush_txt = anim_el.findtext("RushFrame")
        ret_txt = anim_el.findtext("ReturnFrame")
        raw_anims[name] = {
            "FrameWidth": int(fw_txt),
            "FrameHeight": int(fh_txt),
            "Durations": durations,
            "HitFrame": int(hit_txt) if hit_txt is not None else None,
            "RushFrame": int(rush_txt) if rush_txt is not None else None,
            "ReturnFrame": int(ret_txt) if ret_txt is not None else None,
            "ShadowSize": shadow_size,
        }

    # Resolve CopyOf references
    resolved: dict[str, dict[str, Any]] = {}
    for name, data in raw_anims.items():
        if "copy_of" in data:
            target = data["copy_of"]
            if target in raw_anims and "copy_of" not in raw_anims[target]:
                resolved[name] = dict(raw_anims[target])
        else:
            resolved[name] = dict(data)
    return shadow_size, resolved


def sync_pokemon_assets(name_map: dict[str, tuple[str, str]]) -> tuple[list[dict[str, Any]], dict[str, dict[str, list[dict[str, str]]]]]:
    """Download, parse, and verify all 6 Pokemon sprite & portrait assets."""
    print("\n=== Step 1: Downloading PMDCollab/SpriteCollab Pokemon Assets ===")
    roster: list[dict[str, Any]] = []
    credits_by_pokemon: dict[str, dict[str, list[dict[str, str]]]] = {}

    for spec in POKEMON_SPECS:
        pid = spec["id"]
        pdir = POKEMON_DIR / pid
        port_dir = pdir / "portrait"
        pdir.mkdir(parents=True, exist_ok=True)
        port_dir.mkdir(parents=True, exist_ok=True)

        print(f"  [{pid}] {spec['name_en']} ({spec['name_zh']})...")

        xml_path = download_file(f"{PMD_BASE}/sprite/{pid}/AnimData.xml", pdir / "AnimData.xml")
        sprite_cred_path = download_file(f"{PMD_BASE}/sprite/{pid}/credits.txt", pdir / "credits.txt")
        portrait_cred_path = download_file(f"{PMD_BASE}/portrait/{pid}/credits.txt", port_dir / "credits.txt")

        shadow_size, xml_anims = parse_anim_data_xml(xml_path)
        animations_meta: dict[str, dict[str, Any]] = {}

        all_anims_for_pokemon: list[str] = list(POKEMON_ANIMATIONS)
        for extra_anim in spec.get("extra_anims", []):
            if extra_anim not in all_anims_for_pokemon:
                all_anims_for_pokemon.append(extra_anim)

        for anim_name in all_anims_for_pokemon:
            filename = f"{anim_name}-Anim.png"
            img_path = download_file(f"{PMD_BASE}/sprite/{pid}/{filename}", pdir / filename)
            width, height = verify_png(img_path)

            if anim_name not in xml_anims:
                raise RuntimeError(f"{pid} AnimData.xml missing definition for {anim_name}")

            meta = xml_anims[anim_name]
            fw = meta["FrameWidth"]
            fh = meta["FrameHeight"]
            if width % fw != 0 or height % fh != 0:
                raise AssertionError(
                    f"{pid}/{filename} dimensions ({width}x{height}) not divisible by FrameWidth={fw}, FrameHeight={fh}"
                )
            cols = width // fw
            rows = height // fh
            assert rows == 8, f"{pid}/{filename} expected rows == 8, got {rows} (height={height}, FrameHeight={fh})"
            if len(meta["Durations"]) != cols:
                raise AssertionError(
                    f"{pid}/{filename} cols ({cols}) != len(Durations) ({len(meta['Durations'])})"
                )

            animations_meta[anim_name] = {
                "file": f"assets/pokemon/{pid}/{filename}",
                "FrameWidth": fw,
                "FrameHeight": fh,
                "Durations": meta["Durations"],
                "HitFrame": meta["HitFrame"],
                "RushFrame": meta["RushFrame"],
                "ReturnFrame": meta["ReturnFrame"],
                "ShadowSize": shadow_size,
                "cols": cols,
                "rows": rows,
                "sheetWidth": width,
                "sheetHeight": height,
            }

        # Map canonical "Skill" animation to the verified 8-row sheet for this Pokemon
        skill_anim_key = spec["skill_anim"]
        if skill_anim_key not in animations_meta:
            raise RuntimeError(f"{pid} missing skill_anim source '{skill_anim_key}'")
        assert animations_meta[skill_anim_key]["rows"] == 8, (
            f"{pid} Skill source {skill_anim_key} must have rows == 8"
        )
        animations_meta["Skill"] = dict(animations_meta[skill_anim_key])

        portraits_meta: dict[str, dict[str, Any]] = {}
        for emotion in POKEMON_PORTRAITS:
            pfile = f"{emotion}.png"
            ppath = download_file(f"{PMD_BASE}/portrait/{pid}/{pfile}", port_dir / pfile)
            pw, ph = verify_png(ppath)
            portraits_meta[emotion] = {
                "file": f"assets/pokemon/{pid}/portrait/{pfile}",
                "width": pw,
                "height": ph,
            }

        sprite_credits = parse_credits_txt(sprite_cred_path, name_map)
        portrait_credits = parse_credits_txt(portrait_cred_path, name_map)
        credits_by_pokemon[pid] = {
            "sprite": sprite_credits,
            "portrait": portrait_credits,
        }

        roster.append(
            {
                "id": pid,
                "name_en": spec["name_en"],
                "name_zh": spec["name_zh"],
                "type": spec["type"],
                "accent": spec["accent"],
                "quote": spec["quote"],
                "skill_name_zh": spec["skill_name_zh"],
                "skill_short_zh": spec["skill_short_zh"],
                "skill_desc_zh": spec["skill_desc_zh"],
                "ShadowSize": shadow_size,
                "directions": [
                    "down",
                    "down_right",
                    "right",
                    "up_right",
                    "up",
                    "up_left",
                    "left",
                    "down_left",
                ],
                "animations": animations_meta,
                "portraits": portraits_meta,
            }
        )
        skill_meta = animations_meta["Skill"]
        print(
            f"    verified {len(all_anims_for_pokemon)} anim sheets + Skill -> {skill_anim_key} "
            f"({skill_meta['FrameWidth']}x{skill_meta['FrameHeight']}, {skill_meta['cols']}f x {skill_meta['rows']}d) "
            f"+ 5 portraits | ShadowSize={shadow_size}"
        )

    DATA_DIR.mkdir(parents=True, exist_ok=True)
    roster_doc = {
        "version": 1,
        "source": "PMDCollab/SpriteCollab",
        "license": "CC BY-NC 4.0",
        "direction_rows": {
            "down": 0,
            "down_right": 1,
            "right": 2,
            "up_right": 3,
            "up": 4,
            "up_left": 5,
            "left": 6,
            "down_left": 7,
        },
        "pokemon": roster,
    }
    ROSTER_JSON_PATH.write_text(json.dumps(roster_doc, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"  Saved roster metadata -> {ROSTER_JSON_PATH}")
    return roster, credits_by_pokemon


# ---------------------------------------------------------------------------
# Step 2: PokeAPI Item Sprites
# ---------------------------------------------------------------------------


def sync_item_sprites() -> dict[str, tuple[int, int]]:
    """Download and verify all 10 PokeAPI item sprites."""
    print("\n=== Step 2: Downloading PokeAPI Item Sprites ===")
    ITEMS_DIR.mkdir(parents=True, exist_ok=True)
    verified: dict[str, tuple[int, int]] = {}
    for fname in POKEAPI_ITEMS:
        dest = download_file(f"{POKEAPI_ITEMS_BASE}/{fname}", ITEMS_DIR / fname)
        size = verify_png(dest)
        verified[fname] = size
        print(f"  verified {fname} ({size[0]}x{size[1]})")
    return verified


# ---------------------------------------------------------------------------
# Step 3: Kenney CC0 Packs + 32x32 Crisp Pixel-Art Tile Pipeline
# ---------------------------------------------------------------------------


def sync_kenney_packs(force: bool = False) -> dict[str, Path]:
    """Download Kenney CC0 ZIPs into a fresh temp dir, extract only needed tilesheets, clean up."""
    print("\n=== Step 3a: Downloading Kenney CC0 Packs ===")
    KENNEY_DIR.mkdir(parents=True, exist_ok=True)
    extracted_paths: dict[str, Path] = {}

    packs_to_fetch: list[dict[str, Any]] = []
    for pack in KENNEY_PACKS:
        all_cached = True
        for _, out_name in pack["extract"]:
            dst = KENNEY_DIR / out_name
            if not force and dst.exists() and dst.stat().st_size > 0:
                try:
                    w, h = verify_png(dst)
                    extracted_paths[out_name] = dst
                    print(f"  cached {out_name} ({w}x{h})")
                except Exception:  # noqa: BLE001
                    all_cached = False
                    break
            else:
                all_cached = False
                break
        if not all_cached:
            packs_to_fetch.append(pack)

    if not packs_to_fetch:
        return extracted_paths

    tmp_root = Path(tempfile.mkdtemp(prefix="poke_sokoban_kenney_"))
    try:
        for pack in packs_to_fetch:
            slug = pack["slug"]
            url = pack["url"]
            print(f"  Fetching {pack['name']} ({url})...")
            zip_bytes = download_bytes(url)
            pack_tmp = tmp_root / slug
            pack_tmp.mkdir(parents=True, exist_ok=True)
            zip_file = pack_tmp / f"{slug}.zip"
            zip_file.write_bytes(zip_bytes)

            unpack_dir = pack_tmp / "unpacked"
            unpack_dir.mkdir(parents=True, exist_ok=True)
            safe_extract_zip(zip_file, unpack_dir)

            for member_rel, out_name in pack["extract"]:
                src = unpack_dir / Path(member_rel)
                if not src.exists():
                    raise FileNotFoundError(f"Expected {member_rel} in {pack['name']} zip")
                dst = KENNEY_DIR / out_name
                shutil.copy2(src, dst)
                w, h = verify_png(dst)
                extracted_paths[out_name] = dst
                print(f"    saved {out_name} ({w}x{h})")
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)
        print("  Cleaned up temporary ZIP extraction directory.")

    return extracted_paths


# --- Pixel-Art Image Synthesis Helpers ---


def crop_kenney_tile(sheet: Image.Image, col: int, row: int, size: int = 16, scale: int = 2) -> Image.Image:
    """Crop a 16x16 Kenney tile and nearest-neighbor upscale to 32x32."""
    tile = sheet.crop((col * size, row * size, (col + 1) * size, (row + 1) * size)).convert("RGBA")
    if scale != 1:
        tile = tile.resize((size * scale, size * scale), Image.Resampling.NEAREST)
    return tile


def clamp8(v: float) -> int:
    return max(0, min(255, int(round(v))))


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
    """Crisp pixel-by-pixel HSV/tint color grading preserving pixel-art edges."""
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
    shadow_alpha: int = 34,
    corner_dot_alpha: int = 18,
) -> Image.Image:
    """Add a clean subtle 1px bevel seam so 32x32 Sokoban grid cells are pleasantly readable."""
    base = img.convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    w, h = base.size
    # Soft top & left edge highlight
    d.line([(0, 0), (w - 2, 0)], fill=(255, 255, 255, highlight_alpha))
    d.line([(0, 1), (0, h - 2)], fill=(255, 255, 255, highlight_alpha // 2))
    # Soft bottom & right seam shadow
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
    """Give a 32x32 wall tile crisp 2.5D top-down Pokémon-style wall depth."""
    base = img.convert("RGBA")
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    d.rectangle([0, 0, 31, 1], fill=top_highlight)
    d.rectangle([0, 28, 31, 31], fill=bottom_shadow)
    d.rectangle([0, 0, 31, 31], outline=border_dark)
    return Image.alpha_composite(base, overlay)


def draw_pixel_ellipse(
    canvas: Image.Image,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    fill: tuple[int, int, int, int],
    step: int = 2,
) -> None:
    """Draw a crisp 2x2-pixel-grid-aligned filled ellipse."""
    px = canvas.load()
    w, h = canvas.size
    for y in range(0, h, step):
        for x in range(0, w, step):
            nx = (x + step * 0.5 - cx) / rx
            ny = (y + step * 0.5 - cy) / ry
            if nx * nx + ny * ny <= 1.0:
                for dy in range(step):
                    for dx in range(step):
                        if 0 <= x + dx < w and 0 <= y + dy < h:
                            px[x + dx, y + dy] = fill


def build_boulder_tile(
    rock_mask_16: Image.Image,
    palette: dict[str, tuple[int, int, int]],
    accent_dots: list[tuple[int, int, tuple[int, int, int]]] | None = None,
    goal_locked: bool = False,
) -> Image.Image:
    """Build a crisp 32x32 Pokémon Strength boulder derived from Kenney rock silhouette + item stone palette.

    Uses a 16x16 pixel grid upscaled 2x nearest-neighbor for 100% authentic pixel-art cohesion!
    """
    g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = g.load()

    outline = palette["outline"]
    dark = palette["dark"]
    mid = palette["mid"]
    light = palette["light"]
    hi = palette["highlight"]
    rim = palette.get("rim", light)

    # Combine Kenney rock silhouette influence with a sturdy rounded octagonal Strength boulder form
    rock_px = rock_mask_16.convert("RGBA").load()

    # Ground shadow directly beneath the boulder
    for y in range(12, 16):
        for x in range(2, 14):
            dx = (x - 7.5) / 5.8
            dy = (y - 13.6) / 1.9
            if dx * dx + dy * dy <= 1.0:
                px[x, y] = (14, 16, 26, 110)

    # Core rounded-octagonal Strength boulder mask (16x16 logical pixels)
    def in_boulder(x: int, y: int) -> bool:
        dx = (x - 7.5) / 5.7
        dy = (y - 7.8) / 5.5
        # Subtle faceted rockiness inspired by Kenney tiny_ski rock (9,6)
        r_dist = (abs(dx) ** 2.35 + abs(dy) ** 2.35) ** (1.0 / 2.35)
        k_alpha = rock_px[min(15, max(0, x)), min(15, max(0, y))][3]
        bonus = 0.04 if k_alpha > 128 else -0.02
        return r_dist <= (1.0 + bonus)

    mask = [[in_boulder(x, y) for x in range(16)] for y in range(16)]

    # Shade interior pixels with directional top-left lighting & stone facets
    for y in range(16):
        for x in range(16):
            if not mask[y][x]:
                continue
            # Check if border pixel
            is_edge = False
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + ox, y + oy
                if nx < 0 or nx >= 16 or ny < 0 or ny >= 16 or not mask[ny][nx]:
                    is_edge = True
                    break

            if is_edge:
                if goal_locked:
                    px[x, y] = (120, 74, 12, 255)
                else:
                    px[x, y] = (*outline, 255)
                continue

            # Inner rim right inside outline
            is_inner_rim = False
            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + ox, y + oy
                # Check if neighbor is an edge pixel
                if 0 <= nx < 16 and 0 <= ny < 16 and mask[ny][nx]:
                    for ox2, oy2 in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx2, ny2 = nx + ox2, ny + oy2
                        if nx2 < 0 or nx2 >= 16 or ny2 < 0 or ny2 >= 16 or not mask[ny2][nx2]:
                            is_inner_rim = True
                            break
                if is_inner_rim:
                    break

            # Lighting vector from top-left (-0.65, -0.75)
            nx = (x - 7.5) / 5.5
            ny = (y - 7.5) / 5.5
            light_val = -0.58 * nx - 0.72 * ny
            # Subtle pixel rock grain from Kenney rock luminance
            kr, kg, kb, ka = rock_px[x, y]
            grain = (((kr + kg + kb) / 765.0) - 0.5) * 0.25 if ka > 0 else 0.0
            score = light_val + grain

            if goal_locked and is_inner_rim:
                # Radiant golden locked rim!
                px[x, y] = (255, 224, 96, 255) if (x + y) % 2 == 0 else (245, 184, 46, 255)
            elif score > 0.42:
                px[x, y] = (*hi, 255)
            elif score > 0.05:
                px[x, y] = (*light, 255)
            elif score > -0.35:
                px[x, y] = (*mid, 255)
            else:
                px[x, y] = (*dark, 255)

            # Subtle top rim catch-light
            if not goal_locked and y == 3 and 5 <= x <= 10 and mask[y][x]:
                px[x, y] = (*hi, 255)
            if not goal_locked and is_inner_rim and ny > 0.45:
                px[x, y] = (*rim, 255)

    # Crisp rock crack / facet lines for authentic Strength boulder character
    if not goal_locked:
        px[5, 8] = (*dark, 255)
        px[6, 9] = (*dark, 255)
        px[7, 9] = (*dark, 255)
        px[10, 6] = (*dark, 255)
        px[11, 7] = (*dark, 255)
        # Specular top-left pixel glints
        px[5, 4] = (*hi, 255)
        px[6, 4] = (*hi, 255)
        px[4, 5] = (*hi, 255)

        if accent_dots:
            for ax, ay, col in accent_dots:
                if 0 <= ax < 16 and 0 <= ay < 16 and mask[ay][ax]:
                    px[ax, ay] = (*col, 255)
    else:
        # Warm golden-infused stone body + glowing Poké Ball crest in center!
        for y in range(16):
            for x in range(16):
                if not mask[y][x]:
                    continue
                r, gg, b, a = px[x, y]
                if (r, gg, b) not in {(120, 74, 12), (255, 224, 96), (245, 184, 46)}:
                    # Warm golden shift
                    px[x, y] = (
                        clamp8(r * 0.70 + 255 * 0.30),
                        clamp8(gg * 0.72 + 210 * 0.28),
                        clamp8(b * 0.55 + 70 * 0.45),
                        a,
                    )

        # Draw crisp glowing Poké Ball crest (6x6 centered at x=5..10, y=5..10)
        # Top half crimson/gold glow, equatorial band dark, bottom ivory, bright center button
        crest_pixels = [
            # Top half (bright ruby-coral)
            (6, 5, (242, 74, 68)),
            (7, 5, (255, 118, 96)),
            (8, 5, (255, 118, 96)),
            (9, 5, (220, 56, 56)),
            (5, 6, (235, 66, 62)),
            (6, 6, (255, 134, 112)),
            (7, 6, (255, 150, 128)),
            (8, 6, (242, 74, 68)),
            (9, 6, (220, 56, 56)),
            (10, 6, (196, 44, 48)),
            # Center band + white button
            (5, 7, (72, 42, 18)),
            (6, 7, (72, 42, 18)),
            (7, 7, (255, 252, 220)),
            (8, 7, (255, 252, 220)),
            (9, 7, (72, 42, 18)),
            (10, 7, (72, 42, 18)),
            # Lower center + ivory bottom half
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
            px[cx, cy] = (*col, 255)

        # Outer sparkle glints around locked boulder
        for sx, sy in ((2, 3), (13, 3), (13, 11), (2, 11)):
            px[sx, sy] = (255, 246, 168, 230)

    return g.resize((32, 32), Image.Resampling.NEAREST)


def build_biome_tiles(
    town: Image.Image,
    dungeon: Image.Image,
    ski: Image.Image,
) -> list[Path]:
    """Compose all 25 biome tiles (5 biomes x 5 tiles) at crisp 32x32 resolution."""
    saved: list[Path] = []
    rock_16 = ski.crop((9 * 16, 6 * 16, 10 * 16, 7 * 16)).convert("RGBA")

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        p = TILES_DIR / name
        img.convert("RGBA").save(p)
        saved.append(p)

    # -----------------------------------------------------------------------
    # 1. VIRIDIAN FOREST (lush emerald grass, dense forest tree wall, mossy boulder)
    # -----------------------------------------------------------------------
    vf_floor_raw = crop_kenney_tile(town, 0, 0)
    vf_floor = add_subtle_seam(
        remap_palette_hsv(vf_floor_raw, sat_scale=1.08, val_scale=1.00),
        highlight_alpha=22,
        shadow_alpha=32,
    )
    vf_floor_alt_raw = crop_kenney_tile(town, 1, 0)
    vf_floor_alt = add_subtle_seam(
        remap_palette_hsv(vf_floor_alt_raw, sat_scale=1.06, val_scale=0.97),
        highlight_alpha=20,
        shadow_alpha=32,
    )

    # Forest wall: grass base + dense canopy tile (7,1) + vibrant centered tree (4,1)
    vf_wall_bg = remap_palette_hsv(crop_kenney_tile(town, 0, 0), sat_scale=1.10, val_scale=0.68)
    canopy_fill = remap_palette_hsv(crop_kenney_tile(town, 7, 1), sat_scale=1.12, val_scale=0.88)
    tree_main = remap_palette_hsv(crop_kenney_tile(town, 4, 1), sat_scale=1.15, val_scale=1.02)
    vf_wall = Image.alpha_composite(vf_wall_bg, canopy_fill)
    vf_wall = Image.alpha_composite(vf_wall, tree_main)
    vf_wall = add_wall_bevel(
        vf_wall,
        top_highlight=(148, 224, 118, 70),
        bottom_shadow=(18, 42, 24, 110),
        border_dark=(22, 48, 28, 120),
    )

    vf_boulder_pal = {
        "outline": (42, 46, 38),
        "dark": (92, 98, 86),
        "mid": (136, 144, 128),
        "light": (176, 184, 168),
        "highlight": (218, 224, 208),
        "rim": (78, 92, 72),
    }
    vf_moss = [(5, 3, (88, 168, 72)), (6, 3, (116, 196, 86)), (10, 4, (84, 160, 68))]
    vf_boulder = build_boulder_tile(rock_16, vf_boulder_pal, accent_dots=vf_moss, goal_locked=False)
    vf_boulder_goal = build_boulder_tile(rock_16, vf_boulder_pal, goal_locked=True)

    save_tile("viridian_forest_floor.png", vf_floor)
    save_tile("viridian_forest_floor_alt.png", vf_floor_alt)
    save_tile("viridian_forest_wall.png", vf_wall)
    save_tile("viridian_forest_boulder.png", vf_boulder)
    save_tile("viridian_forest_boulder_goal.png", vf_boulder_goal)

    # -----------------------------------------------------------------------
    # 2. MT. MOON (earthy slate-ochre cave floor, deep indigo-slate cave rock wall)
    # -----------------------------------------------------------------------
    mm_floor_raw = crop_kenney_tile(dungeon, 0, 4)
    mm_floor = add_subtle_seam(
        remap_palette_hsv(
            mm_floor_raw,
            target_hue=0.095,
            sat_scale=0.55,
            val_scale=0.76,
            tint_rgb=(132, 114, 96),
            tint_strength=0.35,
        ),
        highlight_alpha=18,
        shadow_alpha=38,
    )
    mm_floor_alt_raw = crop_kenney_tile(dungeon, 1, 4)
    mm_floor_alt = add_subtle_seam(
        remap_palette_hsv(
            mm_floor_alt_raw,
            target_hue=0.095,
            sat_scale=0.55,
            val_scale=0.73,
            tint_rgb=(126, 108, 92),
            tint_strength=0.35,
        ),
        highlight_alpha=18,
        shadow_alpha=38,
    )

    mm_wall_raw = crop_kenney_tile(dungeon, 4, 3)
    mm_wall = remap_by_luminance(
        mm_wall_raw,
        [
            (32, 30, 48),
            (58, 54, 78),
            (86, 80, 108),
            (118, 110, 142),
            (154, 144, 178),
        ],
        min_lum=0.14,
        max_lum=0.82,
    )
    # Add tiny moon-stone crystal glints on Mt. Moon rock wall
    d = ImageDraw.Draw(mm_wall)
    d.rectangle([6, 8, 7, 9], fill=(182, 224, 255, 255))
    d.rectangle([22, 18, 23, 19], fill=(214, 186, 255, 255))
    mm_wall = add_wall_bevel(
        mm_wall,
        top_highlight=(186, 178, 214, 75),
        bottom_shadow=(20, 18, 34, 130),
        border_dark=(24, 22, 38, 150),
    )

    mm_boulder_pal = {
        "outline": (48, 38, 34),
        "dark": (106, 88, 76),
        "mid": (150, 126, 108),
        "light": (190, 166, 142),
        "highlight": (228, 208, 184),
        "rim": (92, 74, 64),
    }
    mm_specks = [(10, 5, (186, 218, 248)), (6, 10, (176, 148, 124))]
    mm_boulder = build_boulder_tile(rock_16, mm_boulder_pal, accent_dots=mm_specks, goal_locked=False)
    mm_boulder_goal = build_boulder_tile(rock_16, mm_boulder_pal, goal_locked=True)

    save_tile("mt_moon_floor.png", mm_floor)
    save_tile("mt_moon_floor_alt.png", mm_floor_alt)
    save_tile("mt_moon_wall.png", mm_wall)
    save_tile("mt_moon_boulder.png", mm_boulder)
    save_tile("mt_moon_boulder_goal.png", mm_boulder_goal)

    # -----------------------------------------------------------------------
    # 3. SEAFOAM ICE (crisp snow floor, sapphire glacier wall, frosted ice-stone boulder)
    # -----------------------------------------------------------------------
    sf_floor_raw = crop_kenney_tile(ski, 0, 0)
    sf_floor = add_subtle_seam(
        remap_palette_hsv(sf_floor_raw, sat_scale=0.85, val_scale=0.96, tint_rgb=(218, 234, 248), tint_strength=0.18),
        highlight_alpha=36,
        shadow_alpha=34,
    )
    sf_floor_alt_raw = crop_kenney_tile(ski, 5, 0)
    sf_floor_alt = add_subtle_seam(
        remap_palette_hsv(sf_floor_alt_raw, sat_scale=0.95, val_scale=0.94, tint_rgb=(208, 228, 246), tint_strength=0.22),
        highlight_alpha=34,
        shadow_alpha=34,
    )

    sf_wall_raw = crop_kenney_tile(dungeon, 4, 3)
    sf_wall = remap_by_luminance(
        sf_wall_raw,
        [
            (22, 56, 98),
            (40, 96, 152),
            (72, 148, 206),
            (132, 204, 242),
            (218, 244, 255),
        ],
        min_lum=0.16,
        max_lum=0.82,
    )
    # Add diagonal frost sheen streaks on ice wall
    d = ImageDraw.Draw(sf_wall)
    d.line([(4, 12), (12, 4)], fill=(235, 250, 255, 190), width=2)
    d.line([(18, 24), (26, 16)], fill=(215, 242, 255, 140), width=2)
    sf_wall = add_wall_bevel(
        sf_wall,
        top_highlight=(235, 250, 255, 130),
        bottom_shadow=(16, 42, 82, 135),
        border_dark=(18, 50, 92, 155),
    )

    sf_boulder_pal = {
        "outline": (28, 58, 92),
        "dark": (72, 124, 168),
        "mid": (118, 176, 218),
        "light": (176, 222, 248),
        "highlight": (236, 250, 255),
        "rim": (56, 102, 148),
    }
    sf_frost = [(6, 4, (245, 252, 255)), (10, 5, (148, 232, 255)), (5, 9, (124, 214, 248))]
    sf_boulder = build_boulder_tile(rock_16, sf_boulder_pal, accent_dots=sf_frost, goal_locked=False)
    sf_boulder_goal = build_boulder_tile(rock_16, sf_boulder_pal, goal_locked=True)

    save_tile("seafoam_ice_floor.png", sf_floor)
    save_tile("seafoam_ice_floor_alt.png", sf_floor_alt)
    save_tile("seafoam_ice_wall.png", sf_wall)
    save_tile("seafoam_ice_boulder.png", sf_boulder)
    save_tile("seafoam_ice_boulder_goal.png", sf_boulder_goal)

    # -----------------------------------------------------------------------
    # 4. SAFFRON PSYCHIC (royal lavender tile floor, imperial violet pillar wall, mystic orb boulder)
    # -----------------------------------------------------------------------
    sp_floor_base = crop_kenney_tile(town, 1, 9)
    sp_floor = remap_by_luminance(
        sp_floor_base,
        [
            (72, 54, 108),
            (108, 86, 150),
            (138, 114, 182),
            (164, 142, 206),
        ],
        min_lum=0.20,
        max_lum=0.90,
    )
    # Subtle geometric psychic inset border
    d = ImageDraw.Draw(sp_floor)
    d.rectangle([2, 2, 29, 29], outline=(182, 158, 224, 90))
    sp_floor = add_subtle_seam(sp_floor, highlight_alpha=28, shadow_alpha=44)

    sp_floor_alt = remap_by_luminance(
        sp_floor_base,
        [
            (64, 48, 98),
            (98, 76, 138),
            (126, 102, 168),
            (152, 128, 194),
        ],
        min_lum=0.20,
        max_lum=0.90,
    )
    d = ImageDraw.Draw(sp_floor_alt)
    d.rectangle([2, 2, 29, 29], outline=(176, 150, 224, 90))
    # Subtle soft lavender psychic center diamond motif
    d.polygon([(16, 11), (21, 16), (16, 21), (11, 16)], fill=(154, 126, 206, 95), outline=(212, 184, 248, 130))
    sp_floor_alt = add_subtle_seam(sp_floor_alt, highlight_alpha=24, shadow_alpha=44)

    sp_wall_raw = crop_kenney_tile(dungeon, 2, 1)
    sp_wall = remap_by_luminance(
        sp_wall_raw,
        [
            (32, 18, 56),
            (58, 34, 96),
            (88, 52, 138),
            (126, 82, 186),
            (178, 124, 232),
        ],
        min_lum=0.14,
        max_lum=0.82,
    )
    # Neon-magenta psychic gym trim bar
    d = ImageDraw.Draw(sp_wall)
    d.rectangle([4, 14, 27, 17], fill=(224, 98, 218, 210))
    d.rectangle([6, 15, 25, 16], fill=(255, 176, 248, 235))
    sp_wall = add_wall_bevel(
        sp_wall,
        top_highlight=(216, 164, 255, 95),
        bottom_shadow=(24, 12, 44, 145),
        border_dark=(28, 14, 52, 165),
    )

    sp_boulder_pal = {
        "outline": (44, 22, 68),
        "dark": (92, 54, 136),
        "mid": (136, 86, 184),
        "light": (184, 136, 226),
        "highlight": (236, 206, 255),
        "rim": (78, 42, 118),
    }
    sp_runes = [(6, 6, (255, 126, 238)), (9, 8, (148, 224, 255)), (7, 10, (255, 126, 238))]
    sp_boulder = build_boulder_tile(rock_16, sp_boulder_pal, accent_dots=sp_runes, goal_locked=False)
    sp_boulder_goal = build_boulder_tile(rock_16, sp_boulder_pal, goal_locked=True)

    save_tile("saffron_psychic_floor.png", sp_floor)
    save_tile("saffron_psychic_floor_alt.png", sp_floor_alt)
    save_tile("saffron_psychic_wall.png", sp_wall)
    save_tile("saffron_psychic_boulder.png", sp_boulder)
    save_tile("saffron_psychic_boulder_goal.png", sp_boulder_goal)

    # -----------------------------------------------------------------------
    # 5. VICTORY ROAD (warm sandstone/antique-gold floor, volcanic ruin-brick wall, champion granite boulder)
    # -----------------------------------------------------------------------
    vr_floor_raw = crop_kenney_tile(dungeon, 0, 4)
    vr_floor = add_subtle_seam(
        remap_palette_hsv(
            vr_floor_raw,
            target_hue=0.078,
            sat_scale=0.68,
            val_scale=0.86,
            tint_rgb=(196, 152, 104),
            tint_strength=0.30,
        ),
        highlight_alpha=24,
        shadow_alpha=38,
    )
    vr_floor_alt_raw = crop_kenney_tile(dungeon, 6, 3)
    vr_floor_alt = add_subtle_seam(
        remap_palette_hsv(
            vr_floor_alt_raw,
            target_hue=0.075,
            sat_scale=0.62,
            val_scale=0.84,
            tint_rgb=(188, 144, 98),
            tint_strength=0.35,
        ),
        highlight_alpha=22,
        shadow_alpha=38,
    )

    vr_wall_raw = crop_kenney_tile(dungeon, 4, 3)
    vr_wall = remap_by_luminance(
        vr_wall_raw,
        [
            (46, 24, 24),
            (84, 40, 36),
            (122, 62, 48),
            (162, 92, 62),
            (214, 152, 92),
        ],
        min_lum=0.14,
        max_lum=0.82,
    )
    # Subtle championship gold trim on ruin-brick wall
    d = ImageDraw.Draw(vr_wall)
    d.rectangle([2, 4, 29, 5], fill=(238, 192, 92, 165))
    d.rectangle([2, 26, 29, 27], fill=(196, 142, 62, 130))
    vr_wall = add_wall_bevel(
        vr_wall,
        top_highlight=(246, 206, 126, 95),
        bottom_shadow=(34, 16, 16, 145),
        border_dark=(38, 18, 18, 165),
    )

    vr_boulder_pal = {
        "outline": (54, 36, 24),
        "dark": (118, 82, 54),
        "mid": (162, 118, 76),
        "light": (204, 162, 108),
        "highlight": (244, 214, 156),
        "rim": (98, 66, 42),
    }
    vr_gold_vein = [(5, 5, (255, 224, 118)), (10, 8, (255, 214, 96))]
    vr_boulder = build_boulder_tile(rock_16, vr_boulder_pal, accent_dots=vr_gold_vein, goal_locked=False)
    vr_boulder_goal = build_boulder_tile(rock_16, vr_boulder_pal, goal_locked=True)

    save_tile("victory_road_floor.png", vr_floor)
    save_tile("victory_road_floor_alt.png", vr_floor_alt)
    save_tile("victory_road_wall.png", vr_wall)
    save_tile("victory_road_boulder.png", vr_boulder)
    save_tile("victory_road_boulder_goal.png", vr_boulder_goal)

    return saved


def build_shared_interactive_tiles(
    dungeon: Image.Image,
    ski: Image.Image,
    pokeball_img: Image.Image,
) -> list[Path]:
    """Compose all 10 shared interactive tiles at crisp 32x32 pixel-art resolution."""
    saved: list[Path] = []

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        p = TILES_DIR / name
        img.convert("RGBA").save(p)
        saved.append(p)

    # Prepare scaled Poké Ball emblem (crop transparent margins -> crisp 14x14)
    pb_rgba = pokeball_img.convert("RGBA")
    bbox = pb_rgba.getbbox()
    pb_cropped = pb_rgba.crop(bbox) if bbox else pb_rgba
    pb_emblem = pb_cropped.resize((14, 14), Image.Resampling.NEAREST)

    # -----------------------------------------------------------------------
    # 1. goal_pad.png & 2. goal_pad_active.png
    # -----------------------------------------------------------------------
    def make_goal_pad(active: bool) -> Image.Image:
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)

        if active:
            outer_glow = (255, 214, 72, 130)
            frame_dark = (122, 74, 14, 255)
            frame_mid = (232, 172, 42, 255)
            frame_hi = (255, 236, 138, 255)
            inner_bg = (255, 224, 108, 240)
            bracket = (255, 248, 188, 255)
        else:
            outer_glow = (255, 210, 96, 65)
            frame_dark = (42, 48, 66, 255)
            frame_mid = (102, 114, 142, 255)
            frame_hi = (176, 192, 222, 255)
            inner_bg = (54, 62, 84, 225)
            bracket = (248, 204, 82, 245)

        # Subtle outer halo
        d.rounded_rectangle([1, 1, 30, 30], radius=6, fill=outer_glow)
        # Metallic octagonal/rounded socket frame
        d.rounded_rectangle([3, 3, 28, 28], radius=5, fill=frame_dark)
        d.rounded_rectangle([4, 4, 27, 27], radius=4, fill=frame_mid)
        d.rounded_rectangle([5, 5, 26, 26], radius=4, outline=frame_hi)
        # Inner socket recess
        d.rounded_rectangle([6, 6, 25, 25], radius=3, fill=inner_bg)

        # Corner target brackets (makes goal pad super readable even before boulders arrive)
        for bx, by, dx, dy in (
            (5, 5, 4, 4),
            (26, 5, -4, 4),
            (5, 26, 4, -4),
            (26, 26, -4, -4),
        ):
            d.line([(bx, by), (bx + dx, by)], fill=bracket, width=2)
            d.line([(bx, by), (bx, by + dy)], fill=bracket, width=2)

        # Subtle Poké Ball emblem centered in the socket
        emblem = pb_emblem.copy()
        epx = emblem.load()
        for y in range(emblem.height):
            for x in range(emblem.width):
                r, g, b, a = epx[x, y]
                if a == 0:
                    continue
                if active:
                    # Vibrant sunlit emblem keeping crisp Poké Ball contrast
                    epx[x, y] = (
                        clamp8(r * 0.82 + 255 * 0.18),
                        clamp8(g * 0.80 + 230 * 0.20),
                        clamp8(b * 0.68 + 80 * 0.32),
                        245,
                    )
                else:
                    # Crisp recessed emblem with subtle transparency
                    epx[x, y] = (r, g, b, 210)

        if active:
            d.ellipse([7, 7, 24, 24], fill=(255, 244, 178, 140), outline=(255, 250, 208, 220))
        img.alpha_composite(emblem, (9, 9))
        return img

    save_tile("goal_pad.png", make_goal_pad(active=False))
    save_tile("goal_pad_active.png", make_goal_pad(active=True))

    # -----------------------------------------------------------------------
    # 3. ice_tile.png (glossy translucent cyan ice from Kenney Tiny Ski)
    # -----------------------------------------------------------------------
    ski_ice_base = crop_kenney_tile(ski, 2, 0)
    ice = remap_by_luminance(
        ski_ice_base,
        [
            (74, 186, 232),
            (116, 218, 248),
            (158, 236, 255),
            (212, 248, 255),
        ],
        min_lum=0.65,
        max_lum=0.98,
    )
    # Make ice gently translucent so it feels glossy and crystalline
    ipx = ice.load()
    for y in range(32):
        for x in range(32):
            r, g, b, _ = ipx[x, y]
            ipx[x, y] = (r, g, b, 224)

    sheen = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    # Crisp diagonal specular highlights (2px pixel-art style)
    sd.line([(4, 14), (14, 4)], fill=(255, 255, 255, 215), width=2)
    sd.line([(10, 14), (16, 8)], fill=(235, 252, 255, 165), width=2)
    sd.line([(16, 26), (26, 16)], fill=(255, 255, 255, 195), width=2)
    sd.line([(20, 28), (28, 20)], fill=(224, 248, 255, 140), width=1)
    # Glassy crystalline border
    sd.rectangle([0, 0, 31, 31], outline=(56, 152, 208, 210))
    sd.rectangle([1, 1, 30, 30], outline=(228, 252, 255, 170))
    ice = Image.alpha_composite(ice, sheen)
    save_tile("ice_tile.png", ice)

    # -----------------------------------------------------------------------
    # 4. warp_a.png (magenta/violet) & 5. warp_b.png (cyan/violet)
    # -----------------------------------------------------------------------
    def make_warp_tile(
        outer_ring: tuple[int, int, int],
        mid_swirl: tuple[int, int, int],
        bright_swirl: tuple[int, int, int],
        core: tuple[int, int, int],
    ) -> Image.Image:
        # Build on 16x16 logical pixel grid -> crisp 2x nearest-neighbor 32x32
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
                    # Dark metallic teleporter housing rim
                    px[x, y] = (34, 26, 54, 255)
                elif dist > 5.7:
                    # Metallic highlight bezel
                    px[x, y] = (118, 108, 152, 255) if (dx + dy) < 0 else (62, 52, 92, 255)
                elif dist < 1.55:
                    px[x, y] = (*core, 255)
                else:
                    angle = math.atan2(dy, dx)
                    swirl = math.sin(angle * 2.0 + dist * 1.45)
                    if swirl > 0.35:
                        px[x, y] = (*bright_swirl, 255)
                    elif swirl > -0.25:
                        px[x, y] = (*mid_swirl, 255)
                    else:
                        px[x, y] = (*outer_ring, 255)
        # 4 glowing corner anchor studs on housing
        for sx, sy in ((2, 2), (13, 2), (2, 13), (13, 13)):
            px[sx, sy] = (*bright_swirl, 255)
        return g.resize((32, 32), Image.Resampling.NEAREST)

    save_tile(
        "warp_a.png",
        make_warp_tile(
            outer_ring=(88, 22, 128),
            mid_swirl=(194, 48, 212),
            bright_swirl=(255, 118, 242),
            core=(255, 236, 255),
        ),
    )
    save_tile(
        "warp_b.png",
        make_warp_tile(
            outer_ring=(48, 34, 124),
            mid_swirl=(42, 168, 226),
            bright_swirl=(108, 244, 255),
            core=(234, 255, 255),
        ),
    )

    # -----------------------------------------------------------------------
    # 6. plate_off.png (raised red/amber pressure switch from Kenney Tiny Dungeon)
    # 7. plate_on.png (pressed green glowing pressure switch)
    # -----------------------------------------------------------------------
    plate_base_16 = dungeon.crop((5 * 16, 8 * 16, 6 * 16, 9 * 16)).convert("RGBA")

    def make_plate_tile(pressed: bool) -> Image.Image:
        # Derive crisp metallic bezel from Kenney Tiny Dungeon (5,8)
        bezel = remap_by_luminance(
            plate_base_16,
            [
                (34, 38, 52),
                (76, 84, 104),
                (132, 144, 168),
                (192, 204, 224),
            ],
            min_lum=0.15,
            max_lum=0.88,
        ).resize((32, 32), Image.Resampling.NEAREST)

        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        # Outer dark frame for sturdy floor housing
        d.rounded_rectangle([3, 3, 28, 28], radius=4, fill=(32, 36, 48, 245))
        d.rounded_rectangle([4, 4, 27, 27], radius=3, fill=(88, 96, 118, 255))
        d.rounded_rectangle([5, 5, 26, 26], radius=3, outline=(168, 178, 202, 255))
        # Blend subtle Kenney plate texture into center
        img.alpha_composite(bezel, (0, 0))

        if not pressed:
            # Raised 3D red/amber pressure cap
            d.rectangle([7, 10, 24, 24], fill=(128, 28, 24, 255))  # 3D side base
            d.rectangle([7, 7, 24, 21], fill=(224, 72, 46, 255))   # top face
            d.rectangle([8, 8, 23, 10], fill=(255, 168, 84, 255))  # bright amber top edge
            d.rectangle([11, 12, 20, 17], fill=(248, 118, 54, 255))
            d.rectangle([13, 14, 18, 15], fill=(255, 214, 132, 255))
            # Corner red indicator LEDs
            for lx, ly in ((5, 5), (25, 5), (5, 25), (25, 25)):
                d.rectangle([lx, ly, lx + 1, ly + 1], fill=(255, 92, 64, 255))
        else:
            # Pressed/recessed glowing emerald switch
            d.rectangle([6, 6, 25, 25], fill=(18, 64, 44, 255))    # recessed shadow well
            d.rectangle([8, 9, 23, 23], fill=(44, 198, 112, 255))  # depressed glowing pad
            d.rectangle([10, 11, 21, 21], fill=(104, 246, 158, 255))
            d.rectangle([13, 14, 18, 18], fill=(214, 255, 224, 255))
            # Corner emerald active LEDs
            for lx, ly in ((5, 5), (25, 5), (5, 25), (25, 25)):
                d.rectangle([lx, ly, lx + 1, ly + 1], fill=(112, 255, 164, 255))

        return img

    save_tile("plate_off.png", make_plate_tile(pressed=False))
    save_tile("plate_on.png", make_plate_tile(pressed=True))

    # -----------------------------------------------------------------------
    # 8. gate_closed.png (red/orange energy barrier gate with metallic posts)
    # 9. gate_open.png (retracted floor socket rails, 100% clearly passable)
    # -----------------------------------------------------------------------
    def make_gate_closed() -> Image.Image:
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)

        # Subtle red energy field glow behind bars
        d.rectangle([6, 5, 25, 26], fill=(255, 64, 32, 58))

        # Horizontal pulsing red/orange laser/energy barrier bars (3 crisp beams)
        for by in (7, 14, 21):
            d.rectangle([5, by - 1, 26, by + 4], fill=(232, 48, 28, 130))
            d.rectangle([5, by, 26, by + 3], fill=(255, 94, 42, 255))
            d.rectangle([6, by + 1, 25, by + 2], fill=(255, 218, 128, 255))

        # Vertical metallic center strut with hazard chevrons
        d.rectangle([14, 4, 17, 27], fill=(42, 46, 60, 255))
        d.rectangle([15, 5, 16, 26], fill=(122, 132, 156, 255))
        for hy in (8, 15, 22):
            d.rectangle([14, hy, 17, hy + 1], fill=(255, 198, 56, 255))

        # Left & Right heavy metallic emitter posts
        for px0 in (0, 25):
            d.rectangle([px0, 2, px0 + 6, 29], fill=(32, 36, 48, 255))
            d.rectangle([px0 + 1, 3, px0 + 5, 28], fill=(96, 106, 128, 255))
            d.rectangle([px0 + 1, 3, px0 + 3, 27], fill=(154, 166, 192, 255))
            # Emitter nozzles glowing red
            for ny in (7, 14, 21):
                nx = px0 + 5 if px0 == 0 else px0 + 1
                d.rectangle([nx, ny, nx, ny + 3], fill=(255, 86, 48, 255))
            # Top warning beacon light
            d.rectangle([px0 + 2, 4, px0 + 4, 6], fill=(255, 76, 52, 255))
            d.point((px0 + 3, 5), fill=(255, 232, 168, 255))

        return img

    def make_gate_open() -> Image.Image:
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)

        # Clean recessed floor socket rail tracks (thin, semi-transparent so floor shines through!)
        for ry in (8, 22):
            d.rectangle([4, ry, 27, ry + 1], fill=(34, 40, 54, 135))
            d.line([(4, ry + 2), (27, ry + 2)], fill=(176, 192, 214, 85))

        # Retracted low-profile side emitter posts flush to left & right edges
        for px0 in (0, 28):
            d.rectangle([px0, 4, px0 + 3, 27], fill=(34, 38, 52, 235))
            d.rectangle([px0 + 1, 5, px0 + 2, 26], fill=(116, 128, 152, 240))
            # Green unlocked indicator pips
            d.rectangle([px0 + 1, 6, px0 + 2, 7], fill=(86, 244, 148, 255))
            d.rectangle([px0 + 1, 24, px0 + 2, 25], fill=(86, 244, 148, 255))

        return img

    save_tile("gate_closed.png", make_gate_closed())
    save_tile("gate_open.png", make_gate_open())

    # -----------------------------------------------------------------------
    # 10. shadow_small.png (clean elliptical semi-transparent pixel shadow)
    # -----------------------------------------------------------------------
    shadow = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    draw_pixel_ellipse(shadow, cx=16.0, cy=22.0, rx=10.5, ry=4.8, fill=(10, 14, 24, 72), step=2)
    draw_pixel_ellipse(shadow, cx=16.0, cy=22.0, rx=7.5, ry=3.2, fill=(10, 14, 24, 118), step=2)
    save_tile("shadow_small.png", shadow)

    return saved


def build_elemental_tiles(ski: Image.Image) -> list[Path]:
    """Compose all 15 crisp 32x32 pixel-art RGBA elemental & chemistry mechanic tiles."""
    saved: list[Path] = []
    rock_16 = ski.crop((9 * 16, 6 * 16, 10 * 16, 7 * 16)).convert("RGBA")

    def save_tile(name: str, img: Image.Image) -> None:
        assert img.size == (32, 32), f"{name} must be 32x32, got {img.size}"
        p = TILES_DIR / name
        img.convert("RGBA").save(p)
        saved.append(p)

    # -----------------------------------------------------------------------
    # 1. water_tile.png & 2. water_tile_alt.png
    # Rich GBA cerulean water with bright cyan pixel wave highlights
    # -----------------------------------------------------------------------
    def make_water_tile(alt: bool) -> Image.Image:
        g = Image.new("RGBA", (16, 16), (34, 128, 214, 255))
        px = g.load()

        # Subtle depth banding (GBA cerulean water tone)
        deep = (26, 104, 192, 255)
        mid = (38, 136, 222, 255)
        light = (58, 164, 238, 255)
        crest = (108, 212, 255, 255)
        foam = (214, 248, 255, 255)

        for y in range(16):
            for x in range(16):
                # Soft horizontal current ripple pattern
                wave = math.sin((x + (4 if alt else 0)) * 0.785 + y * 0.45)
                if (y % 4 == 0) and wave > -0.1:
                    px[x, y] = light
                elif (y % 4 == 3) and wave < 0.0:
                    px[x, y] = deep
                else:
                    px[x, y] = mid

        # Crisp pixel wave crests (staggered GBA water arcs)
        if not alt:
            wave_rows = [
                (2, 3, 7),
                (10, 4, 14),
                (5, 9, 10),
                (1, 13, 5),
                (11, 12, 15),
            ]
            glints = [(4, 3), (12, 4), (7, 9), (3, 13)]
        else:
            wave_rows = [
                (6, 2, 11),
                (1, 6, 5),
                (10, 7, 15),
                (4, 11, 9),
                (11, 14, 14),
            ]
            glints = [(8, 2), (3, 6), (12, 7), (6, 11), (13, 14)]

        for x0, wy, x1 in wave_rows:
            for x in range(x0, x1):
                if 0 <= x < 16:
                    # Undershadow of wave
                    if wy + 1 < 16:
                        px[x, wy + 1] = deep
                    # Subtle bowed wave curve (center 1px higher on wide waves)
                    cy = wy - 1 if (x1 - x0 >= 4 and x0 < x < x1 - 1) else wy
                    if 0 <= cy < 16:
                        px[x, cy] = crest
        for gx, gy in glints:
            cy = gy - 1 if gy > 0 else gy
            px[gx, cy] = foam
            if gx + 1 < 16:
                px[gx + 1, cy] = crest

        out = g.resize((32, 32), Image.Resampling.NEAREST)
        return add_subtle_seam(out, highlight_alpha=18, shadow_alpha=24, corner_dot_alpha=10)

    save_tile("water_tile.png", make_water_tile(alt=False))
    save_tile("water_tile_alt.png", make_water_tile(alt=True))

    # -----------------------------------------------------------------------
    # 3. thorns_tile.png
    # Dense dark-green & purple-thorned bramble bush — unmistakably burnable!
    # -----------------------------------------------------------------------
    def make_thorns_tile() -> Image.Image:
        g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        px = g.load()

        outline = (18, 36, 20, 255)
        leaf_dk = (32, 78, 38, 255)
        leaf_md = (54, 122, 52, 255)
        leaf_lt = (94, 168, 66, 255)
        leaf_hi = (138, 204, 84, 255)
        vine_dk = (66, 30, 68, 255)
        vine_md = (116, 48, 118, 255)
        thorn_pk = (204, 86, 186, 255)
        thorn_tip = (250, 204, 242, 255)

        # Ground contact shadow
        for y in range(12, 16):
            for x in range(2, 14):
                px[x, y] = (14, 22, 16, 110)

        # Organic clustered bramble foliage lobes
        lobes = [
            (7.5, 8.0, 5.6, 5.2),
            (4.5, 6.2, 3.4, 3.2),
            (11.0, 6.0, 3.4, 3.2),
            (4.6, 10.6, 3.3, 2.8),
            (11.0, 10.6, 3.3, 2.8),
            (7.5, 4.5, 3.5, 2.8),
        ]
        mask = [[False] * 16 for _ in range(16)]
        for y in range(1, 15):
            for x in range(1, 15):
                for cx, cy, rx, ry in lobes:
                    if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                        mask[y][x] = True
                        break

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
                # Clustered leafy shading
                h_bias = -(y - 7.5) * 0.14 - (x - 7.5) * 0.08
                tex = ((x * 7 + y * 13) % 5) * 0.12 - 0.24
                sc = h_bias + tex
                if sc > 0.42:
                    px[x, y] = leaf_hi
                elif sc > 0.12:
                    px[x, y] = leaf_lt
                elif sc > -0.25:
                    px[x, y] = leaf_md
                else:
                    px[x, y] = leaf_dk

        # Crisscrossing dark-purple bramble vines wrapped around the bush
        vine_paths = [
            [(2, 10), (3, 9), (4, 8), (5, 7), (6, 7), (7, 6), (8, 5), (9, 5), (10, 4), (11, 4), (12, 3)],
            [(3, 4), (4, 5), (5, 6), (6, 8), (7, 9), (8, 10), (9, 10), (10, 11), (11, 12), (12, 12)],
            [(3, 12), (4, 12), (5, 11), (6, 11), (7, 10), (8, 9), (9, 8), (10, 8), (11, 7), (12, 6), (13, 6)],
        ]
        for path in vine_paths:
            for vx, vy in path:
                if 0 <= vx < 16 and 0 <= vy < 16:
                    px[vx, vy] = vine_md
                    if vy + 1 < 16 and mask[vy + 1][vx]:
                        px[vx, vy + 1] = vine_dk

        # Sharp protruding purple/lavender thorns (both interior and poking past silhouette!)
        thorns = [
            # (base_x, base_y, tip_x, tip_y)
            (2, 4, 1, 3),
            (7, 2, 7, 1),
            (13, 4, 14, 3),
            (14, 8, 15, 8),
            (1, 8, 0, 8),
            (13, 12, 14, 13),
            (2, 12, 1, 13),
            (6, 6, 5, 5),
            (10, 6, 11, 5),
            (5, 10, 4, 11),
            (10, 10, 11, 11),
            (8, 8, 8, 7),
        ]
        for bx, by, tx, ty in thorns:
            px[bx, by] = thorn_pk
            px[tx, ty] = thorn_tip

        return g.resize((32, 32), Image.Resampling.NEAREST)

    save_tile("thorns_tile.png", make_thorns_tile())

    # -----------------------------------------------------------------------
    # 4. lava_tile.png
    # Vivid blazing orange/red magma/fire barrier — unmistakably extinguishable!
    # -----------------------------------------------------------------------
    def make_lava_tile() -> Image.Image:
        g = Image.new("RGBA", (16, 16), (52, 20, 22, 255))
        px = g.load()

        crust_dk = (44, 18, 22, 255)
        crust_md = (82, 28, 26, 255)
        crimson = (182, 34, 22, 255)
        orange = (246, 98, 22, 255)
        gold = (255, 184, 34, 255)
        core = (255, 246, 164, 255)

        # Volcanic magma basin base
        for y in range(16):
            for x in range(16):
                edge_dist = min(x, 15 - x, y, 15 - y)
                swirl = math.sin(x * 0.72 + y * 0.48) + math.cos(x * 0.42 - y * 0.82)
                if edge_dist == 0:
                    px[x, y] = crust_dk
                elif edge_dist == 1 and swirl < 0.25:
                    px[x, y] = crust_md
                elif swirl > 0.75:
                    px[x, y] = gold
                elif swirl > -0.15:
                    px[x, y] = orange
                else:
                    px[x, y] = crimson

        # Three unmistakable rising blazing pixel flame tongues (fire barrier motif!)
        flames = [
            # (cx, base_y, height, half_w)
            (4, 13, 8, 2.6),
            (8, 13, 10, 3.2),
            (12, 13, 8, 2.5),
        ]
        for cx, by, fh, hw in flames:
            for dy in range(fh):
                y = by - dy
                if y < 1 or y > 14:
                    continue
                t = dy / max(1, fh - 1)
                w = hw * (1.0 - t * 0.85)
                lean = 0.6 * math.sin(t * math.pi) * (1 if cx >= 8 else -1)
                for x in range(1, 15):
                    dist = abs(x - (cx + lean))
                    if dist <= w:
                        if dist <= w * 0.36 and t < 0.58:
                            px[x, y] = core
                        elif dist <= w * 0.70 and t < 0.80:
                            px[x, y] = gold
                        else:
                            px[x, y] = orange

        # Hot ember sparks floating near top
        for ex, ey, col in (
            (3, 2, gold),
            (7, 1, core),
            (11, 2, gold),
            (13, 4, core),
            (2, 5, orange),
        ):
            px[ex, ey] = col

        out = g.resize((32, 32), Image.Resampling.NEAREST)
        return add_subtle_seam(out, highlight_alpha=18, shadow_alpha=42, corner_dot_alpha=16)

    save_tile("lava_tile.png", make_lava_tile())

    # -----------------------------------------------------------------------
    # 5. coil_off.png & 6. coil_on.png
    # Tesla lightning pylon (unlit cyan glass bulb vs brightly energized gold-electric)
    # -----------------------------------------------------------------------
    def make_coil_tile(energized: bool) -> Image.Image:
        g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        px = g.load()

        # Soft ground shadow
        for y in range(13, 16):
            for x in range(3, 13):
                px[x, y] = (14, 18, 28, 110)

        # Energized golden-electric radial aura behind pylon
        if energized:
            for y in range(16):
                for x in range(16):
                    d_orb = math.hypot(x - 7.5, y - 4.2)
                    if d_orb <= 5.8:
                        alpha = int(max(0, (1.0 - d_orb / 5.8) * 145))
                        px[x, y] = (255, 224, 68, alpha)

        outline = (24, 28, 40, 255)
        steel_dk = (52, 62, 82, 255)
        steel_md = (92, 106, 132, 255)
        steel_lt = (148, 164, 192, 255)

        ring_dk = (196, 128, 22, 255) if energized else (62, 74, 96, 255)
        ring_lt = (255, 226, 84, 255) if energized else (126, 144, 174, 255)

        # Pedestal base (y=11..14, x=3..12)
        for y in range(11, 15):
            for x in range(3, 13):
                if y == 11 or y == 14 or x == 3 or x == 12:
                    px[x, y] = outline
                elif y == 12:
                    px[x, y] = steel_lt if x < 9 else steel_md
                else:
                    px[x, y] = steel_md if x < 8 else steel_dk
        # Base status LEDs
        led_col = (255, 236, 92, 255) if energized else (56, 142, 168, 255)
        px[5, 13] = led_col
        px[10, 13] = led_col
        px[7, 13] = (108, 255, 164, 255) if energized else (36, 78, 98, 255)
        px[8, 13] = (108, 255, 164, 255) if energized else (36, 78, 98, 255)

        # Central pylon column (y=6..11, x=6..9)
        for y in range(6, 12):
            px[5, y] = outline
            px[10, y] = outline
            px[6, y] = steel_lt
            px[7, y] = steel_md
            px[8, y] = steel_md
            px[9, y] = steel_dk

        # Dual Tesla coil rings at y=7 and y=9
        for ry in (7, 9):
            px[4, ry] = outline
            px[11, ry] = outline
            for rx in range(5, 11):
                px[rx, ry] = ring_lt if rx <= 8 else ring_dk

        # Top glass Tesla sphere bulb (centered around x=7.5, y=3.8, r~2.6)
        bulb_outline = (162, 102, 16, 255) if energized else (28, 56, 76, 255)
        for y in range(1, 7):
            for x in range(5, 11):
                dist = math.hypot(x - 7.5, y - 3.5)
                if dist > 2.75:
                    continue
                if dist > 2.0:
                    px[x, y] = bulb_outline
                elif energized:
                    px[x, y] = (255, 254, 214, 255) if dist < 1.3 else (255, 214, 52, 255)
                else:
                    # Unlit cyan glass bulb
                    px[x, y] = (104, 186, 212, 255) if (x <= 7 and y <= 3) else (54, 124, 152, 255)

        # Specular glass catch-light
        px[6, 2] = (255, 255, 245, 255) if energized else (204, 244, 255, 255)

        # Crackling lightning arcs & sparkles when energized!
        if energized:
            bolt_y = (255, 242, 92, 255)
            bolt_w = (255, 255, 232, 255)
            bolt_c = (118, 242, 255, 255)
            for bx, by, col in (
                # Left lightning arc
                (4, 3, bolt_w),
                (3, 2, bolt_y),
                (2, 3, bolt_c),
                (2, 5, bolt_y),
                (3, 6, bolt_w),
                # Right lightning arc
                (11, 3, bolt_w),
                (12, 2, bolt_y),
                (13, 3, bolt_c),
                (13, 5, bolt_y),
                (12, 6, bolt_w),
                # Top crown spark
                (7, 0, bolt_y),
                (8, 0, bolt_w),
                # Lower ring sparks
                (2, 8, bolt_c),
                (13, 9, bolt_c),
            ):
                px[bx, by] = col

        return g.resize((32, 32), Image.Resampling.NEAREST)

    save_tile("coil_off.png", make_coil_tile(energized=False))
    save_tile("coil_on.png", make_coil_tile(energized=True))

    # -----------------------------------------------------------------------
    # 7. elec_gate_closed.png & 8. elec_gate_open.png
    # Electric blue/yellow crackling plasma barrier posts vs retracted blue rails
    # -----------------------------------------------------------------------
    def make_elec_gate_closed() -> Image.Image:
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)

        # Translucent electric cyan plasma field behind bolts
        d.rectangle([6, 4, 25, 27], fill=(42, 176, 255, 68))

        # 3 crackling jagged plasma beams (cyan outer glow + electric yellow/white zig-zag core)
        beam_specs = [
            [(6, 8), (10, 6), (14, 9), (18, 6), (22, 9), (25, 7)],
            [(6, 15), (10, 17), (14, 14), (18, 17), (22, 14), (25, 16)],
            [(6, 23), (10, 21), (14, 24), (18, 21), (22, 24), (25, 22)],
        ]
        for pts in beam_specs:
            # Cyan plasma aura
            d.line(pts, fill=(48, 194, 255, 165), width=4)
            # Vivid yellow electric bolt
            d.line(pts, fill=(255, 232, 68, 255), width=2)
            # White-hot plasma core highlights
            for px_i, py_i in pts[1:-1]:
                d.rectangle([px_i, py_i, px_i + 1, py_i + 1], fill=(248, 255, 255, 255))

        # Crackling spark flecks
        for sx, sy in ((9, 11), (21, 11), (12, 19), (20, 19), (15, 5), (16, 26)):
            d.rectangle([sx, sy, sx + 1, sy + 1], fill=(168, 244, 255, 235))

        # Left & right dark navy-steel high-voltage emitter posts
        for px0 in (0, 25):
            d.rectangle([px0, 2, px0 + 6, 29], fill=(20, 30, 52, 255))
            d.rectangle([px0 + 1, 3, px0 + 5, 28], fill=(56, 82, 128, 255))
            d.rectangle([px0 + 1, 3, px0 + 3, 27], fill=(104, 146, 204, 255))
            # Yellow high-voltage insulator rings
            for hy in (11, 19):
                d.rectangle([px0 + 1, hy, px0 + 5, hy + 1], fill=(255, 214, 52, 255))
            # Cyan emitter nodes
            for ny in (7, 15, 22):
                nx = px0 + 5 if px0 == 0 else px0 + 1
                d.rectangle([nx, ny, nx, ny + 2], fill=(122, 240, 255, 255))
            # Top electric beacon
            d.rectangle([px0 + 2, 4, px0 + 4, 6], fill=(255, 224, 62, 255))
            d.point((px0 + 3, 5), fill=(255, 255, 235, 255))

        return img

    def make_elec_gate_open() -> Image.Image:
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)

        # Retracted blue floor socket rails (clearly open & passable!)
        for ry in (8, 22):
            d.rectangle([4, ry, 27, ry + 1], fill=(26, 62, 116, 150))
            d.line([(4, ry + 2), (27, ry + 2)], fill=(108, 216, 255, 115))
        # Subtle center socket guide dashes
        for gx in (9, 15, 21):
            d.rectangle([gx, 15, gx + 1, 16], fill=(92, 198, 255, 95))

        # Retracted low-profile blue steel side emitter posts flush to edges
        for px0 in (0, 28):
            d.rectangle([px0, 4, px0 + 3, 27], fill=(20, 32, 56, 240))
            d.rectangle([px0 + 1, 5, px0 + 2, 26], fill=(74, 112, 168, 245))
            # Powered-open cyan indicator LEDs
            d.rectangle([px0 + 1, 6, px0 + 2, 7], fill=(108, 244, 255, 255))
            d.rectangle([px0 + 1, 24, px0 + 2, 25], fill=(108, 244, 255, 255))

        return img

    save_tile("elec_gate_closed.png", make_elec_gate_closed())
    save_tile("elec_gate_open.png", make_elec_gate_open())

    # -----------------------------------------------------------------------
    # 9. heavy_boulder.png & 10. heavy_boulder_goal.png
    # Heavy dark-iron steel/granite boulder with metallic rivets & 'X' reinforcement
    # -----------------------------------------------------------------------
    def make_heavy_boulder(goal_locked: bool) -> Image.Image:
        g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        px = g.load()

        # Ground shadow (broader & darker than normal boulder -> feels heavier!)
        for y in range(13, 16):
            for x in range(1, 15):
                px[x, y] = (10, 12, 20, 130)

        # Heavy chamfered square monolith mask (x=1..14, y=1..14 excluding 4 outer corners)
        mask = [[False] * 16 for _ in range(16)]
        for y in range(1, 15):
            for x in range(1, 15):
                if (x in (1, 14)) and (y in (1, 14)):
                    continue
                mask[y][x] = True

        outline = (112, 68, 12, 255) if goal_locked else (20, 24, 34, 255)
        iron_dk = (44, 50, 66, 255)
        iron_md = (72, 82, 102, 255)
        iron_lt = (108, 120, 144, 255)
        iron_hi = (158, 174, 202, 255)
        band_dk = (32, 38, 52, 255)
        band_lt = (126, 138, 162, 255)
        rivet_hi = (224, 234, 250, 255)
        rivet_dk = (28, 34, 48, 255)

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

                is_rim = (x in (2, 13)) or (y in (2, 13))
                if goal_locked and is_rim:
                    # Radiant golden heavy-steel rim
                    px[x, y] = (255, 224, 92, 255) if (x + y) % 2 == 0 else (238, 178, 42, 255)
                    continue

                if is_rim:
                    # Beveled steel frame edge
                    if y == 2 or x == 2:
                        px[x, y] = iron_hi if (x + y) < 15 else iron_lt
                    else:
                        px[x, y] = iron_dk
                else:
                    # Heavy brushed dark-iron core plate
                    nx = (x - 7.5) / 5.5
                    ny = (y - 7.5) / 5.5
                    light_val = -0.55 * nx - 0.65 * ny
                    if light_val > 0.35:
                        px[x, y] = iron_lt
                    elif light_val > -0.25:
                        px[x, y] = iron_md
                    else:
                        px[x, y] = iron_dk

        if not goal_locked:
            # Bold 'X' iron reinforcement cross-straps
            for i in range(4, 12):
                # Main diagonal
                px[i, i] = band_dk
                if i + 1 < 13:
                    px[i + 1, i] = band_lt
                # Anti-diagonal
                j = 15 - i
                px[i, j] = band_dk
                if i - 1 > 2:
                    px[i - 1, j] = band_lt
            # Center steel boss plate
            for y in range(6, 10):
                for x in range(6, 10):
                    px[x, y] = band_dk if (x in (6, 9) or y in (6, 9)) else iron_lt
            px[7, 7] = iron_hi

            # 4 crisp metallic corner rivets
            for rx, ry in ((3, 3), (12, 3), (3, 12), (12, 12)):
                px[rx, ry] = rivet_hi
                if ry + 1 < 14:
                    px[rx, ry + 1] = rivet_dk
        else:
            # Warm golden-steel infusion inside heavy monolith
            for y in range(3, 13):
                for x in range(3, 13):
                    r, gg, b, a = px[x, y]
                    px[x, y] = (
                        clamp8(r * 0.66 + 245 * 0.34),
                        clamp8(gg * 0.68 + 196 * 0.32),
                        clamp8(b * 0.56 + 64 * 0.44),
                        a,
                    )
            # Keep 4 golden-lit corner rivets so heavy-steel identity stays crystal clear
            for rx, ry in ((3, 3), (12, 3), (3, 12), (12, 12)):
                px[rx, ry] = (255, 248, 196, 255)
                px[rx, ry + 1] = (128, 86, 24, 255)

            # Glowing Poké Ball crest centered at x=5..10, y=5..10
            crest_pixels = [
                (6, 5, (242, 74, 68)),
                (7, 5, (255, 118, 96)),
                (8, 5, (255, 118, 96)),
                (9, 5, (220, 56, 56)),
                (5, 6, (235, 66, 62)),
                (6, 6, (255, 134, 112)),
                (7, 6, (255, 150, 128)),
                (8, 6, (242, 74, 68)),
                (9, 6, (220, 56, 56)),
                (10, 6, (196, 44, 48)),
                (5, 7, (62, 38, 18)),
                (6, 7, (62, 38, 18)),
                (7, 7, (255, 252, 220)),
                (8, 7, (255, 252, 220)),
                (9, 7, (62, 38, 18)),
                (10, 7, (62, 38, 18)),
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
                px[cx, cy] = (*col, 255)

            # Corner sparkle glints
            for sx, sy in ((1, 1), (14, 1), (1, 14), (14, 14)):
                px[sx, sy] = (255, 246, 164, 235)

        return g.resize((32, 32), Image.Resampling.NEAREST)

    save_tile("heavy_boulder.png", make_heavy_boulder(goal_locked=False))
    save_tile("heavy_boulder_goal.png", make_heavy_boulder(goal_locked=True))

    # -----------------------------------------------------------------------
    # 11. frozen_boulder.png & 12. frozen_boulder_goal.png
    # Boulder trapped inside shimmering translucent cyan ice crystal block!
    # -----------------------------------------------------------------------
    def make_frozen_boulder(goal_locked: bool = False) -> Image.Image:
        # First create the trapped stone boulder on 16x16 logical grid
        base_boulder_32 = build_boulder_tile(
            rock_16,
            {
                "outline": (54, 62, 68) if goal_locked else (28, 42, 62),
                "dark": (74, 96, 114) if goal_locked else (58, 72, 92),
                "mid": (108, 136, 156) if goal_locked else (92, 108, 128),
                "light": (152, 182, 202) if goal_locked else (132, 150, 170),
                "highlight": (204, 228, 242) if goal_locked else (176, 194, 212),
                "rim": (68, 86, 102) if goal_locked else (48, 64, 86),
            },
            goal_locked=False,
        )
        # Shrink back to crisp 16x16 logical grid to encase inside pixel-aligned ice block
        g = base_boulder_32.resize((16, 16), Image.Resampling.NEAREST)

        # Build translucent faceted ice crystal overlay on 16x16 logical grid
        ice_ov = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        ipx = ice_ov.load()

        # Faceted crystalline ice block mask (x=1..14, y=1..14 with crystal bevels + top shard)
        ice_mask = [[False] * 16 for _ in range(16)]
        for y in range(1, 15):
            for x in range(1, 15):
                if (x, y) in {(1, 1), (14, 14)}:
                    continue
                ice_mask[y][x] = True
        # Extra crystalline frost spire points poking cleanly out
        ice_mask[0][4] = True
        ice_mask[0][11] = True
        ice_mask[3][0] = True
        ice_mask[11][15] = True

        ice_border = (138, 92, 18, 255) if goal_locked else (26, 98, 172, 250)
        ice_rim_hi = (218, 250, 255, 225)
        ice_body_lt = (158, 242, 255, 135) if goal_locked else (146, 234, 255, 102)
        ice_body_md = (94, 212, 252, 145) if goal_locked else (78, 198, 248, 114)
        ice_body_dk = (52, 166, 228, 155) if goal_locked else (42, 148, 218, 128)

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
                elif goal_locked and (x in (2, 13) or y in (2, 13)):
                    # Radiant golden-crystal locked rim around translucent cyan ice block
                    ipx[x, y] = (255, 228, 104, 245) if (x + y) % 2 == 0 else (244, 186, 52, 235)
                elif x == 2 or y == 2:
                    ipx[x, y] = ice_rim_hi
                elif (x + y) < 13:
                    ipx[x, y] = ice_body_lt
                elif (x + y) < 20:
                    ipx[x, y] = ice_body_md
                else:
                    ipx[x, y] = ice_body_dk

        # Crisp diagonal specular frost sheen across the crystal face
        for sx, sy in ((3, 6), (4, 5), (5, 4), (6, 3), (9, 12), (10, 11), (11, 10), (12, 9)):
            ipx[sx, sy] = (244, 253, 255, 225)
        # Ice crystal sparkle glints
        for sx, sy in ((4, 0), (11, 0), (3, 3), (12, 3), (13, 12)):
            ipx[sx, sy] = (255, 252, 206, 250) if goal_locked else (255, 255, 255, 245)

        comp = Image.alpha_composite(g, ice_ov)

        if goal_locked:
            cpx = comp.load()
            # Glowing golden Poké Ball emblem centered inside the translucent cyan ice crystal!
            crest_pixels = [
                # Subtle golden outer halo pixels around crest corners
                (5, 5, (255, 224, 96)),
                (10, 5, (255, 224, 96)),
                (5, 10, (255, 214, 82)),
                (10, 10, (255, 214, 82)),
                # Top half (warm golden-ruby Poké Ball dome)
                (6, 5, (242, 74, 68)),
                (7, 5, (255, 124, 96)),
                (8, 5, (255, 124, 96)),
                (9, 5, (220, 56, 56)),
                (5, 6, (235, 66, 62)),
                (6, 6, (255, 142, 112)),
                (7, 6, (255, 164, 128)),
                (8, 6, (242, 74, 68)),
                (9, 6, (220, 56, 56)),
                (10, 6, (196, 44, 48)),
                # Center dark band + bright golden-white button
                (5, 7, (72, 46, 18)),
                (6, 7, (72, 46, 18)),
                (7, 7, (255, 252, 210)),
                (8, 7, (255, 252, 210)),
                (9, 7, (72, 46, 18)),
                (10, 7, (72, 46, 18)),
                # Bottom half (glowing warm ivory-gold)
                (5, 8, (242, 236, 206)),
                (6, 8, (255, 250, 226)),
                (7, 8, (255, 252, 214)),
                (8, 8, (255, 252, 214)),
                (9, 8, (245, 238, 208)),
                (10, 8, (224, 212, 174)),
                (6, 9, (248, 242, 212)),
                (7, 9, (255, 252, 230)),
                (8, 9, (248, 242, 212)),
                (9, 9, (224, 210, 172)),
                (7, 10, (236, 222, 182)),
                (8, 10, (218, 200, 156)),
            ]
            for cx, cy, col in crest_pixels:
                cpx[cx, cy] = (*col, 255)
            # Corner golden sparkle glints
            for sx, sy in ((1, 1), (14, 1), (1, 14), (14, 14)):
                cpx[sx, sy] = (255, 244, 148, 240)

        return comp.resize((32, 32), Image.Resampling.NEAREST)

    save_tile("frozen_boulder.png", make_frozen_boulder(goal_locked=False))
    save_tile("frozen_boulder_goal.png", make_frozen_boulder(goal_locked=True))

    # -----------------------------------------------------------------------
    # 13. wood_crate.png & 14. wood_crate_goal.png
    # Warm wooden Poké-Berry crate with crisp oak planks, corner brackets,
    # and subtle Poké-leaf mark (or glowing gold + Poké Ball crest on goal!)
    # -----------------------------------------------------------------------
    def make_wood_crate(goal_locked: bool = False) -> Image.Image:
        g = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        px = g.load()

        # Subtle ground shadow underneath crate
        for y in range(14, 16):
            for x in range(1, 15):
                px[x, y] = (18, 12, 8, 118)

        outline = (122, 74, 12, 255) if goal_locked else (60, 32, 16, 255)
        oak_hi = (242, 190, 114, 255)
        oak_lt = (218, 154, 80, 255)
        oak_md = (184, 118, 56, 255)
        oak_dk = (138, 82, 36, 255)
        plank_seam = (92, 50, 22, 255)
        bracket_dk = (66, 54, 48, 255)
        bracket_md = (118, 100, 86, 255)
        bracket_hi = (206, 186, 154, 255)

        # Crate body spans x=1..14, y=1..14 (crisp square wooden crate)
        for y in range(1, 15):
            for x in range(1, 15):
                if x in (1, 14) or y in (1, 14):
                    px[x, y] = outline
                    continue

                is_frame = x in (2, 13) or y in (2, 13)
                if is_frame:
                    if goal_locked:
                        # Radiant warm golden goal-locked frame rim
                        px[x, y] = (255, 228, 96, 255) if (x + y) % 2 == 0 else (242, 178, 42, 255)
                    elif y == 2 or x == 2:
                        px[x, y] = oak_hi if (x + y) < 14 else oak_lt
                    else:
                        px[x, y] = oak_dk
                    continue

                # Inner recessed horizontal oak planks (x=3..12, y=3..12)
                if y in (6, 9):
                    # Crisp horizontal plank seam groove
                    px[x, y] = plank_seam
                elif y in (3, 7, 10):
                    # Sunlit top edge of each oak plank with subtle wood grain
                    px[x, y] = oak_hi if ((x + y * 3) % 4 != 0) else oak_lt
                elif y in (5, 8, 12):
                    # Lower shaded edge of each oak plank
                    px[x, y] = oak_dk if ((x * 2 + y) % 5 == 0) else oak_md
                else:
                    # Mid plank face with subtle grain flecks
                    px[x, y] = oak_lt if ((x + y) % 3 != 0) else oak_md

        # Subtle inner frame shadow at top & left inside x=3..12, y=3..12
        for x in range(3, 13):
            if px[x, 3] == oak_hi:
                px[x, 3] = oak_lt
        for y in range(3, 13):
            if y not in (6, 9):
                px[12, y] = oak_dk

        if not goal_locked:
            # 4 crisp corner metal/bronze brackets (L-shaped reinforcement)
            corner_brackets = [
                # (corner_x, corner_y, arm1_x, arm1_y, arm2_x, arm2_y)
                (2, 2, 3, 2, 2, 3),
                (13, 2, 12, 2, 13, 3),
                (2, 13, 3, 13, 2, 12),
                (13, 13, 12, 13, 13, 12),
            ]
            for cx, cy, a1x, a1y, a2x, a2y in corner_brackets:
                px[a1x, a1y] = bracket_md
                px[a2x, a2y] = bracket_dk
                px[cx, cy] = bracket_hi

            # Subtle Poké-Berry leaf emblem centered on crate face (x=6..9, y=5..10)
            leaf_dk = (40, 102, 42, 255)
            leaf_md = (72, 174, 66, 255)
            leaf_hi = (142, 224, 96, 255)
            leaf_pixels = [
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
                (5, 10, (76, 52, 26, 255)),  # tiny berry stem tip
            ]
            for lx, ly, lcol in leaf_pixels:
                px[lx, ly] = lcol
        else:
            # Warm sunlit golden infusion across inner oak planks (keeping plank seams readable!)
            for y in range(3, 13):
                for x in range(3, 13):
                    r, gg, b, a = px[x, y]
                    px[x, y] = (
                        clamp8(r * 0.68 + 255 * 0.32),
                        clamp8(gg * 0.68 + 214 * 0.32),
                        clamp8(b * 0.56 + 72 * 0.44),
                        a,
                    )
            # Gleaming golden corner bracket rivets
            for rx, ry in ((2, 2), (13, 2), (2, 13), (13, 13)):
                px[rx, ry] = (255, 250, 204, 255)

            # Glowing Poké Ball crest centered at x=5..10, y=5..10
            crest_pixels = [
                (6, 5, (242, 74, 68)),
                (7, 5, (255, 118, 96)),
                (8, 5, (255, 118, 96)),
                (9, 5, (220, 56, 56)),
                (5, 6, (235, 66, 62)),
                (6, 6, (255, 134, 112)),
                (7, 6, (255, 150, 128)),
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
                px[cx, cy] = (*col, 255)

            # Radiant outer corner sparkle glints
            for sx, sy in ((0, 1), (15, 1), (0, 14), (15, 14)):
                px[sx, sy] = (255, 246, 164, 235)

        return g.resize((32, 32), Image.Resampling.NEAREST)

    save_tile("wood_crate.png", make_wood_crate(goal_locked=False))
    save_tile("wood_crate_goal.png", make_wood_crate(goal_locked=True))

    # -----------------------------------------------------------------------
    # 15. wood_bridge.png
    # Floating wooden plank bridge tile resting cleanly over cerulean water edges
    # — unmistakably walkable bridge created when Wood Crate falls into Water!
    # -----------------------------------------------------------------------
    def make_wood_bridge() -> Image.Image:
        g = Image.new("RGBA", (16, 16), (38, 136, 222, 255))
        px = g.load()

        # Cerulean water base matching water_tile.png along all 4 outer edges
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

        # Water-lap foam ripples framing the floating bridge edges
        for fx, fy, col in (
            (2, 0, w_crest),
            (3, 0, w_foam),
            (4, 0, w_crest),
            (10, 0, w_crest),
            (11, 0, w_foam),
            (12, 0, w_crest),
            (1, 1, w_foam),
            (6, 1, w_crest),
            (14, 1, w_foam),
            (0, 5, w_crest),
            (0, 10, w_foam),
            (15, 4, w_foam),
            (15, 11, w_crest),
            (3, 15, w_crest),
            (4, 15, w_foam),
            (11, 15, w_crest),
            (12, 15, w_foam),
        ):
            px[fx, fy] = col

        # Deep cerulean shadow directly underneath the floating plank raft (buoyancy depth!)
        for x in range(1, 15):
            px[x, 14] = w_deep
        px[2, 14] = (18, 74, 150, 255)
        px[13, 14] = (18, 74, 150, 255)

        # Floating wooden plank bridge deck (x=1..14, y=2..13)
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

        # Outer wet-wood raft border (slightly notched ends at plank gaps for authentic raft feel)
        for y in range(2, 14):
            for x in range(1, 15):
                # Plank gap rows: y=5, y=8, y=11 -> slight 1px water peek at x=1 and x=14?
                # Keep sturdy continuous outline on x=1..14 except subtle gap indents
                if y in (2, 13) or x in (1, 14):
                    if y in (5, 8, 11) and x in (1, 14):
                        px[x, y] = w_crest if x == 1 else w_deep
                    else:
                        px[x, y] = outline
                    continue

                if y in (5, 8, 11):
                    # Recessed seam between horizontal floating oak planks
                    px[x, y] = gap_col
                elif y in (3, 6, 9, 12):
                    # Top sunlit plank face with natural grain variation
                    px[x, y] = plank_hi if ((x + y) % 4 != 0) else plank_lt
                else:
                    # Lower body of each horizontal plank (y=4, 7, 10)
                    px[x, y] = plank_md if ((x * 3 + y) % 5 != 0) else plank_dk

        # Two vertical cross-battens / lashed side rails at x=4 and x=11 holding the bridge together
        for bx in (4, 11):
            for y in range(3, 13):
                if y in (5, 8, 11):
                    px[bx, y] = batten_dk
                elif y in (3, 6, 9, 12):
                    # Crisp hemp rope lashing / wooden peg highlight binding each plank
                    px[bx, y] = rope_hi
                else:
                    px[bx, y] = rope_md if y in (4, 10) else batten_md
                # Subtle right-side shadow next to cross-batten
                if bx + 1 < 14 and y not in (5, 8, 11):
                    px[bx + 1, y] = plank_dk

        out = g.resize((32, 32), Image.Resampling.NEAREST)
        return add_subtle_seam(out, highlight_alpha=14, shadow_alpha=22, corner_dot_alpha=8)

    save_tile("wood_bridge.png", make_wood_bridge())

    return saved


def build_all_tiles() -> list[Path]:
    """Load downloaded Kenney tilemaps + PokeAPI Poké Ball and build all 50 32x32 tiles."""
    print("\n=== Step 3b: Building 32x32 Crisp Pixel-Art Tiles ===")
    TILES_DIR.mkdir(parents=True, exist_ok=True)
    town = Image.open(KENNEY_DIR / "tiny_town_tilemap.png").convert("RGBA")
    dungeon = Image.open(KENNEY_DIR / "tiny_dungeon_tilemap.png").convert("RGBA")
    ski = Image.open(KENNEY_DIR / "tiny_ski_tilemap.png").convert("RGBA")
    pokeball = Image.open(ITEMS_DIR / "poke-ball.png").convert("RGBA")

    biome_files = build_biome_tiles(town, dungeon, ski)
    shared_files = build_shared_interactive_tiles(dungeon, ski, pokeball)
    elemental_files = build_elemental_tiles(ski)
    all_files = biome_files + shared_files + elemental_files

    for fp in all_files:
        w, h = verify_png(fp)
        assert (w, h) == (32, 32), f"Expected 32x32 for {fp.name}, got {w}x{h}"

    print(
        f"  Verified {len(all_files)} tile PNGs in {TILES_DIR} "
        f"({len(biome_files)} biome + {len(shared_files)} shared + {len(elemental_files)} elemental, all 32x32 RGBA)"
    )
    return all_files


# ---------------------------------------------------------------------------
# Step 4: CREDITS.md
# ---------------------------------------------------------------------------


def write_credits_md(
    roster: list[dict[str, Any]],
    credits_by_pokemon: dict[str, dict[str, list[dict[str, str]]]],
) -> None:
    """Write CREDITS.md citing PMDCollab/SpriteCollab, Kenney, and PokeAPI/sprites."""
    print("\n=== Step 4: Writing CREDITS.md ===")
    lines: list[str] = [
        "# Credits & Open-Source Asset Attributions",
        "",
        "This project uses open-source / community game art assets under their respective licenses.",
        "",
        "## 1. Pokémon Sprites & Portraits — PMDCollab / SpriteCollab",
        "",
        "- **Source**: [PMDCollab/SpriteCollab](https://github.com/PMDCollab/SpriteCollab)",
        "- **License**: Creative Commons Attribution-NonCommercial 4.0 International (**CC BY-NC 4.0**) for community-contributed sprites & portraits; original Pokémon Mystery Dungeon sprites are credited to **CHUNSOFT (Spike Chunsoft)**.",
        "- **Animations included**: `Walk`, `Idle`, `Attack`, `Charge`, `Hurt`, `Hop`, `Rotate`, plus elemental Skill animations (`Shoot` / `Strike` mapped to `Skill`, all 8-directional) and portraits (`Normal`, `Happy`, `Joyous`, `Determined`, `Worried`).",
        "",
        "### Per-Pokémon Artist Attributions (from `credits.txt`)",
        "",
        "| Dex ID | Pokémon | Sprite Contributors | Portrait Contributors |",
        "|--------|---------|---------------------|-----------------------|",
    ]

    for p in roster:
        pid = p["id"]
        pname = f"{p['name_en']} ({p['name_zh']})"
        s_artists = sorted({e["artist"] for e in credits_by_pokemon[pid]["sprite"]})
        p_artists = sorted({e["artist"] for e in credits_by_pokemon[pid]["portrait"]})
        s_str = ", ".join(s_artists) if s_artists else "PMDCollab Contributors"
        p_str = ", ".join(p_artists) if p_artists else "PMDCollab Contributors"
        lines.append(f"| `{pid}` | {pname} | {s_str} | {p_str} |")

    lines.extend(
        [
            "",
            "## 2. Environment Tiles & Pixel UI — Kenney",
            "",
            "- **Author**: [Kenney](https://kenney.nl/) (distributed via [OpenGameArt.org](https://opengameart.org/))",
            "- **License**: Creative Commons Zero 1.0 Universal (**CC0 1.0 Public Domain**)",
            "- **Packs used** (stored as reference tilesheets in `assets/third_party/kenney/` and composed into 32×32 biome & interactive tiles in `assets/tiles/`):",
            "  - [Tiny Town](https://opengameart.org/sites/default/files/kenney_tiny-town.zip)",
            "  - [Tiny Dungeon](https://opengameart.org/sites/default/files/kenney_tinydungeon.zip)",
            "  - [Tiny Ski](https://opengameart.org/sites/default/files/kenney_tiny-ski.zip)",
            "  - [UI Pack: Pixel Adventure](https://opengameart.org/sites/default/files/kenney_ui-pack-pixel-adventure.zip)",
            "",
            "## 3. Item Icons — PokeAPI / sprites",
            "",
            "- **Source**: [PokeAPI/sprites](https://github.com/PokeAPI/sprites)",
            "- **Assets used** (`assets/items/`):",
            "  - " + ", ".join(f"`{item}`" for item in POKEAPI_ITEMS),
            "- **Note**: Pokémon and Pokémon character/item designs are trademarks of Nintendo, Game Freak, and Creatures Inc. Used strictly for non-commercial fan / educational puzzle gameplay.",
            "",
        ]
    )

    CREDITS_MD_PATH.write_text("\n".join(lines), encoding="utf-8")
    print(f"  Saved attributions -> {CREDITS_MD_PATH}")


# ---------------------------------------------------------------------------
# Step 5: Visual Contact Sheet (tools/preview_assets.png)
# ---------------------------------------------------------------------------


def load_font(size: int) -> ImageFont.ImageFont | ImageFont.FreeTypeFont:
    """Load a crisp readable font (Windows Consolas/Segoe/DejaVu fallback)."""
    candidates = [
        "C:/Windows/Fonts/consola.ttf",
        "C:/Windows/Fonts/segoeui.ttf",
        "C:/Windows/Fonts/arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    ]
    for fp in candidates:
        if os.path.exists(fp):
            try:
                return ImageFont.truetype(fp, size)
            except OSError:
                pass
    return ImageFont.load_default()


def extract_sprite_frame(
    sheet_path: Path, fw: int, fh: int, col: int, row: int, trim: bool = False
) -> Image.Image:
    """Extract a single frame from a PMDCollab sprite sheet, optionally trimming empty padding."""
    with Image.open(sheet_path) as im:
        rgba = im.convert("RGBA")
        frame = rgba.crop((col * fw, row * fh, (col + 1) * fw, (row + 1) * fh))
        if trim:
            bbox = frame.getbbox()
            if bbox:
                frame = frame.crop(bbox)
        return frame


def paste_centered(
    canvas: Image.Image, img: Image.Image, box: tuple[int, int, int, int], upscale: int = 1
) -> None:
    """Paste img centered inside (x0, y0, x1, y1), optionally nearest-upscaling first."""
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    src = img.convert("RGBA")
    if upscale > 1:
        src = src.resize((src.width * upscale, src.height * upscale), Image.Resampling.NEAREST)
    if src.width > bw or src.height > bh:
        scale = min(bw / src.width, bh / src.height)
        nw = max(1, int(src.width * scale))
        nh = max(1, int(src.height * scale))
        src = src.resize((nw, nh), Image.Resampling.NEAREST)
    px = x0 + (bw - src.width) // 2
    py = y0 + (bh - src.height) // 2
    canvas.alpha_composite(src, (px, py))


def generate_contact_sheet(roster: list[dict[str, Any]]) -> Path:
    """Render a comprehensive visual contact sheet at tools/preview_assets.png."""
    print("\n=== Step 5: Generating Visual Contact Sheet ===")
    W, H = 1380, 1440
    bg = (22, 26, 38, 255)
    card_bg = (32, 38, 54, 255)
    card_border = (64, 74, 102, 255)
    cell_bg = (42, 49, 70, 255)

    canvas = Image.new("RGBA", (W, H), bg)
    d = ImageDraw.Draw(canvas)
    f_title = load_font(22)
    f_sub = load_font(15)
    f_lbl = load_font(12)
    f_tiny = load_font(11)

    # Header
    d.text((24, 16), "POKE-SOKOBAN ASSET CONTACT SHEET", fill=(248, 232, 168, 255), font=f_title)
    d.text(
        (24, 44),
        "6 PMDCollab Pokemon (Walk + Attack + Skill 8-Dir) | 5 Biomes (32x32) | 10 Interactive Tiles | 11 Elemental Tiles | 10 PokeAPI Items",
        fill=(170, 184, 214, 255),
        font=f_lbl,
    )

    # -----------------------------------------------------------------------
    # Section A: 6 Pokemon Rows (Portrait + 4-dir Walk + 4-dir Skill)
    # -----------------------------------------------------------------------
    y_cursor = 72
    d.text((24, y_cursor), "1. POKEMON ROSTER (PMDCollab / SpriteCollab — 8-Directional Verified incl. Skill)", fill=(138, 214, 255, 255), font=f_sub)
    y_cursor += 24

    dir_rows = [("Down", 0), ("Right", 2), ("Up", 4), ("Left", 6)]
    row_h = 84

    for p in roster:
        pid = p["id"]
        accent_hex = p["accent"].lstrip("#")
        accent_rgb = tuple(int(accent_hex[i : i + 2], 16) for i in (0, 2, 4))

        d.rounded_rectangle([24, y_cursor, W - 24, y_cursor + row_h - 6], radius=8, fill=card_bg, outline=card_border)
        d.rectangle([24, y_cursor + 6, 30, y_cursor + row_h - 12], fill=(*accent_rgb, 255))

        # Portrait (40x40 -> 56x56 nearest)
        port_path = PROJECT_ROOT / p["portraits"]["Normal"]["file"]
        port_img = Image.open(port_path).convert("RGBA").resize((56, 56), Image.Resampling.NEAREST)
        d.rounded_rectangle([40, y_cursor + 10, 98, y_cursor + 68], radius=4, fill=cell_bg, outline=(*accent_rgb, 255))
        canvas.alpha_composite(port_img, (41, y_cursor + 11))

        # Name & info
        d.text((110, y_cursor + 10), f"#{pid} {p['name_en']}", fill=(245, 248, 255, 255), font=f_sub)
        walk_m = p["animations"]["Walk"]
        skill_m = p["animations"]["Skill"]
        skill_file_short = Path(skill_m["file"]).name
        d.text(
            (110, y_cursor + 30),
            f"Walk: {walk_m['FrameWidth']}x{walk_m['FrameHeight']} ({walk_m['cols']}f x 8d)",
            fill=(176, 190, 220, 255),
            font=f_tiny,
        )
        d.text(
            (110, y_cursor + 46),
            f"Skill ({skill_file_short}): {skill_m['FrameWidth']}x{skill_m['FrameHeight']} ({skill_m['cols']}f x 8d)",
            fill=(255, 214, 128, 255),
            font=f_tiny,
        )

        # 4-dir Walk frames (trimmed + 2x crisp nearest preview)
        walk_path = PROJECT_ROOT / walk_m["file"]
        x_base = 385
        d.text((x_base, y_cursor + 4), "Walk (4-Dir, 2x)", fill=(168, 224, 176, 255), font=f_tiny)
        for idx, (dlbl, drow) in enumerate(dir_rows):
            bx = x_base + idx * 74
            d.rounded_rectangle([bx, y_cursor + 19, bx + 66, y_cursor + 72], radius=4, fill=cell_bg)
            frame = extract_sprite_frame(
                walk_path, walk_m["FrameWidth"], walk_m["FrameHeight"], col=1 % walk_m["cols"], row=drow, trim=True
            )
            paste_centered(canvas, frame, (bx + 2, y_cursor + 19, bx + 64, y_cursor + 61), upscale=2)
            d.text((bx + 4, y_cursor + 60), dlbl, fill=(142, 156, 186, 255), font=f_tiny)

        # 4-dir Skill frames (use HitFrame, trimmed + 2x crisp nearest preview)
        skill_path = PROJECT_ROOT / skill_m["file"]
        hit_col = skill_m["HitFrame"] if skill_m["HitFrame"] is not None else min(2, skill_m["cols"] - 1)
        x_sk = 700
        d.text((x_sk, y_cursor + 4), f"Skill ({skill_file_short}, frame #{hit_col}, 2x)", fill=(255, 196, 132, 255), font=f_tiny)
        for idx, (dlbl, drow) in enumerate(dir_rows):
            bx = x_sk + idx * 102
            d.rounded_rectangle([bx, y_cursor + 19, bx + 94, y_cursor + 72], radius=4, fill=cell_bg)
            frame = extract_sprite_frame(
                skill_path, skill_m["FrameWidth"], skill_m["FrameHeight"], col=hit_col, row=drow, trim=True
            )
            paste_centered(canvas, frame, (bx + 2, y_cursor + 19, bx + 92, y_cursor + 61), upscale=2)
            d.text((bx + 4, y_cursor + 60), dlbl, fill=(142, 156, 186, 255), font=f_tiny)

        # Portraits mini preview on the right
        happy_path = PROJECT_ROOT / p["portraits"]["Happy"]["file"]
        happy_img = Image.open(happy_path).convert("RGBA").resize((48, 48), Image.Resampling.NEAREST)
        d.rounded_rectangle([1140, y_cursor + 14, 1192, y_cursor + 66], radius=4, fill=cell_bg)
        canvas.alpha_composite(happy_img, (1142, y_cursor + 16))
        d.text((1142, y_cursor + 2), "Happy", fill=(238, 224, 150, 255), font=f_tiny)

        det_path = PROJECT_ROOT / p["portraits"]["Determined"]["file"]
        det_img = Image.open(det_path).convert("RGBA").resize((48, 48), Image.Resampling.NEAREST)
        d.rounded_rectangle([1206, y_cursor + 14, 1258, y_cursor + 66], radius=4, fill=cell_bg)
        canvas.alpha_composite(det_img, (1208, y_cursor + 16))
        d.text((1206, y_cursor + 2), "Determined", fill=(238, 224, 150, 255), font=f_tiny)

        joy_path = PROJECT_ROOT / p["portraits"]["Joyous"]["file"]
        joy_img = Image.open(joy_path).convert("RGBA").resize((48, 48), Image.Resampling.NEAREST)
        d.rounded_rectangle([1274, y_cursor + 14, 1326, y_cursor + 66], radius=4, fill=cell_bg)
        canvas.alpha_composite(joy_img, (1276, y_cursor + 16))
        d.text((1278, y_cursor + 2), "Joyous", fill=(238, 224, 150, 255), font=f_tiny)

        y_cursor += row_h

    # -----------------------------------------------------------------------
    # Section B: 5 Biomes (Individual 32x32 tiles upscaled + Mini Diorama)
    # -----------------------------------------------------------------------
    y_cursor += 10
    d.text((24, y_cursor), "2. FIVE BIOMES (32x32 Crisp Pixel Tiles Sourced from Kenney CC0 — Shown at 2x + Live Mini Scene)", fill=(138, 214, 255, 255), font=f_sub)
    y_cursor += 26

    biome_card_w = 258
    biome_card_h = 278
    for idx, biome in enumerate(BIOMES):
        bx = 24 + idx * (biome_card_w + 10)
        d.rounded_rectangle([bx, y_cursor, bx + biome_card_w, y_cursor + biome_card_h], radius=8, fill=card_bg, outline=card_border)
        d.text((bx + 10, y_cursor + 8), biome.replace("_", " ").upper(), fill=(248, 232, 168, 255), font=f_lbl)

        fl = Image.open(TILES_DIR / f"{biome}_floor.png").convert("RGBA")
        fa = Image.open(TILES_DIR / f"{biome}_floor_alt.png").convert("RGBA")
        wl = Image.open(TILES_DIR / f"{biome}_wall.png").convert("RGBA")
        bd = Image.open(TILES_DIR / f"{biome}_boulder.png").convert("RGBA")
        bg_t = Image.open(TILES_DIR / f"{biome}_boulder_goal.png").convert("RGBA")
        gp = Image.open(TILES_DIR / "goal_pad.png").convert("RGBA")
        gpa = Image.open(TILES_DIR / "goal_pad_active.png").convert("RGBA")

        scene = Image.new("RGBA", (128, 64), (0, 0, 0, 255))
        for sy in range(2):
            for sx in range(4):
                tile_f = fl if (sx + sy) % 2 == 0 else fa
                scene.alpha_composite(tile_f, (sx * 32, sy * 32))
        scene.alpha_composite(wl, (0, 0))
        scene.alpha_composite(wl, (96, 0))
        scene.alpha_composite(gp, (32, 0))
        scene.alpha_composite(bd, (64, 0))
        scene.alpha_composite(gpa, (64, 32))
        scene.alpha_composite(bg_t, (64, 32))
        scene_big = scene.resize((224, 112), Image.Resampling.NEAREST)
        canvas.alpha_composite(scene_big, (bx + 17, y_cursor + 28))
        d.rectangle([bx + 16, y_cursor + 27, bx + 241, y_cursor + 140], outline=(90, 102, 134, 255))

        tile_specs = [
            ("floor", fl),
            ("alt", fa),
            ("wall", wl),
            ("boulder", Image.alpha_composite(fl.copy(), bd)),
            ("locked", Image.alpha_composite(fl.copy(), bg_t)),
        ]
        for tidx, (tlbl, timg) in enumerate(tile_specs):
            tx = bx + 17 + (tidx % 3) * 78
            ty = y_cursor + 150 + (tidx // 3) * 62
            preview_sq = timg.resize((44, 44), Image.Resampling.NEAREST)
            d.rectangle([tx - 1, ty - 1, tx + 44, ty + 44], outline=(82, 92, 122, 255))
            canvas.alpha_composite(preview_sq, (tx, ty))
            d.text((tx, ty + 46), tlbl, fill=(184, 198, 226, 255), font=f_tiny)

    y_cursor += biome_card_h + 16

    # -----------------------------------------------------------------------
    # Section C: 10 Shared Interactive Tiles
    # -----------------------------------------------------------------------
    d.text((24, y_cursor), "3. SHARED INTERACTIVE MECHANIC TILES (32x32, Shown at 2x over Floor)", fill=(138, 214, 255, 255), font=f_sub)
    y_cursor += 24

    d.rounded_rectangle([24, y_cursor, W - 24, y_cursor + 114], radius=8, fill=card_bg, outline=card_border)
    ref_floor = Image.open(TILES_DIR / "mt_moon_floor.png").convert("RGBA")
    vf_floor = Image.open(TILES_DIR / "viridian_forest_floor.png").convert("RGBA")
    for idx, tname in enumerate(SHARED_TILES):
        tx = 44 + idx * 130
        ty = y_cursor + 12
        timg = Image.open(TILES_DIR / tname).convert("RGBA")
        comp = Image.alpha_composite(ref_floor.copy(), timg) if tname != "ice_tile.png" else Image.alpha_composite(
            Image.open(TILES_DIR / "seafoam_ice_floor.png").convert("RGBA"), timg
        )
        big = comp.resize((64, 64), Image.Resampling.NEAREST)
        d.rectangle([tx - 1, ty - 1, tx + 64, ty + 64], outline=(92, 104, 136, 255))
        canvas.alpha_composite(big, (tx, ty))
        d.text((tx, ty + 70), tname.replace(".png", ""), fill=(214, 226, 248, 255), font=f_tiny)

    y_cursor += 128

    # -----------------------------------------------------------------------
    # Section D: 11 NEW Elemental Mechanic Tiles
    # -----------------------------------------------------------------------
    d.text((24, y_cursor), "4. ELEMENTAL MECHANIC TILES (11 New 32x32 Pixel-Art RGBA Tiles, Shown at 2x)", fill=(255, 214, 112, 255), font=f_sub)
    y_cursor += 24

    d.rounded_rectangle([24, y_cursor, W - 24, y_cursor + 118], radius=8, fill=card_bg, outline=card_border)
    for idx, tname in enumerate(ELEMENTAL_TILES):
        tx = 38 + idx * 119
        ty = y_cursor + 12
        timg = Image.open(TILES_DIR / tname).convert("RGBA")
        if tname in ("water_tile.png", "water_tile_alt.png", "lava_tile.png"):
            comp = timg
        elif tname == "thorns_tile.png":
            comp = Image.alpha_composite(vf_floor.copy(), timg)
        else:
            comp = Image.alpha_composite(ref_floor.copy(), timg)
        big = comp.resize((64, 64), Image.Resampling.NEAREST)
        d.rectangle([tx - 1, ty - 1, tx + 64, ty + 64], outline=(92, 104, 136, 255))
        canvas.alpha_composite(big, (tx, ty))
        lbl = tname.replace(".png", "").replace("elec_gate_", "egate_").replace("heavy_boulder", "heavy_b")
        d.text((tx, ty + 70), lbl, fill=(255, 228, 168, 255), font=f_tiny)

    y_cursor += 132

    # -----------------------------------------------------------------------
    # Section E: 10 PokeAPI Items
    # -----------------------------------------------------------------------
    d.text((24, y_cursor), "5. POKEAPI ITEM SPRITES (10 Items)", fill=(138, 214, 255, 255), font=f_sub)
    y_cursor += 24
    d.rounded_rectangle([24, y_cursor, W - 24, y_cursor + 104], radius=8, fill=card_bg, outline=card_border)
    for idx, iname in enumerate(POKEAPI_ITEMS):
        ix = 44 + idx * 130
        iy = y_cursor + 12
        iimg = Image.open(ITEMS_DIR / iname).convert("RGBA")
        big = iimg.resize((iimg.width * 2, iimg.height * 2), Image.Resampling.NEAREST)
        d.rounded_rectangle([ix, iy, ix + 64, iy + 64], radius=6, fill=cell_bg, outline=(82, 94, 126, 255))
        paste_centered(canvas, big, (ix + 2, iy + 2, ix + 62, iy + 62))
        d.text((ix, iy + 70), iname.replace(".png", ""), fill=(214, 226, 248, 255), font=f_tiny)

    TOOLS_DIR.mkdir(parents=True, exist_ok=True)
    canvas.save(PREVIEW_PNG_PATH)
    pw, ph = verify_png(PREVIEW_PNG_PATH)
    print(f"  Saved contact sheet -> {PREVIEW_PNG_PATH} ({pw}x{ph})")
    return PREVIEW_PNG_PATH


# ---------------------------------------------------------------------------
# Main Entrypoint
# ---------------------------------------------------------------------------


def main() -> int:
    print(f"Poke-Sokoban Asset Pipeline | Root: {PROJECT_ROOT}")
    name_map = fetch_credit_name_map()
    roster, credits_by_pokemon = sync_pokemon_assets(name_map)
    items = sync_item_sprites()
    sync_kenney_packs()
    tiles = build_all_tiles()
    write_credits_md(roster, credits_by_pokemon)
    preview = generate_contact_sheet(roster)

    print("\n=== Asset Pipeline Summary ===")
    print(f"  Pokemon verified : {len(roster)} (base + Skill 8-dir animations + 5 portraits each)")
    print(f"  Items verified   : {len(items)}")
    print(f"  Tiles generated  : {len(tiles)} (25 biome + 10 shared + 11 elemental, all 32x32 RGBA)")
    print(f"  Roster JSON      : {ROSTER_JSON_PATH}")
    print(f"  Credits MD       : {CREDITS_MD_PATH}")
    print(f"  Contact sheet    : {preview}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
