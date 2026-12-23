#!/usr/bin/env python3
"""
Download & update the expanded 10-Pokémon V3.0 Roster from PMDCollab / SpriteCollab (CC BY-NC 4.0).
- 100% authentic community pixel-art sprite sheets & 16-emotion portraits (ZERO hand-drawn sprites!).
- 10 Playable Pokémon:
    0025 Pikachu    (电系 · 十万伏特)
    0004 Charmander (火系 · 喷射火焰)
    0001 Bulbasaur  (草系 · 藤鞭牵引)
    0007 Squirtle   (水系 · 冲浪水枪)
    0133 Eevee      (一般系 · 电光一闪)
    0066 Machop     (格斗系 · 怪力重推)
    0094 Gengar     (幽灵系 · 暗影穿行)  [NEW V3]
    0448 Lucario    (格斗/钢 · 波导弹)    [NEW V3]
    0151 Mew        (超能系 · 念力互换)  [NEW V3]
    0471 Glaceon    (冰系 · 急冻光线)    [NEW V3]
- 14 Native PMDCollab Animations per Pokémon:
    Walk, Idle, Attack, Charge, Hurt, Hop, Rotate, Skill (Shoot/Strike),
    Sleep, Wake, Eat, Pose, LeapForth, Swing (plus Pull for Bulbasaur/all)
- 16 Native PMDCollab Portrait Emotions per Pokémon:
    Normal, Happy, Joyous, Inspired, Determined, Worried, Surprised, Stunned,
    Dizzy, Sigh, Angry, Pain, Sad, Crying, Shouting, Teary-Eyed
"""

from __future__ import annotations

import concurrent.futures
import json
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from PIL import Image

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
ASSETS_POKE_DIR = PROJECT_ROOT / "assets" / "pokemon"
ROSTER_PATH = PROJECT_ROOT / "data" / "pokemon_roster.json"
CREDITS_PATH = PROJECT_ROOT / "CREDITS.md"

SPRITE_BASE = "https://raw.githubusercontent.com/PMDCollab/SpriteCollab/master/sprite/{pid}/{fname}"
PORTRAIT_BASE = "https://raw.githubusercontent.com/PMDCollab/SpriteCollab/master/portrait/{pid}/{fname}"

# 14 rich animations (canonical sheet names in PMDCollab AnimData.xml)
CORE_ANIMS: List[str] = [
    "Walk",
    "Idle",
    "Attack",
    "Charge",
    "Hurt",
    "Hop",
    "Rotate",
    "Sleep",
    "Wake",
    "Eat",
    "Pose",
    "LeapForth",
    "Swing",
    "Double",
    "Pull",
]

# 16 rich portrait emotions
PORTRAIT_EMOTIONS: List[str] = [
    "Normal",
    "Happy",
    "Joyous",
    "Inspired",
    "Determined",
    "Worried",
    "Surprised",
    "Stunned",
    "Dizzy",
    "Sigh",
    "Angry",
    "Pain",
    "Sad",
    "Crying",
    "Shouting",
    "Teary-Eyed",
]

POKEMON_SPECS: List[Dict[str, Any]] = [
    {
        "id": "0025",
        "name_en": "Pikachu",
        "name_zh": "皮卡丘",
        "type": "电",
        "accent": "#F5C428",
        "quote": "皮卡皮卡！电力全开！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "十万伏特",
        "skill_short_zh": "水/金属/棱镜导电",
        "skill_desc_zh": "直线放电，沿水洼与金属箱链式传导，命中棱镜四向分光，点亮雷电线圈开启电磁闸门！",
    },
    {
        "id": "0004",
        "name_en": "Charmander",
        "name_zh": "小火龙",
        "type": "火",
        "accent": "#F06430",
        "quote": "火焰尾燃起来了，推吧！",
        "skill_sheet": "Strike",
        "skill_name_zh": "喷射火焰",
        "skill_short_zh": "燃草·燃木炬·融冰·点圣火",
        "skill_desc_zh": "连锁烧荆棘、点燃木箱成移动火炬、点亮圣火台、融冰块/薄冰成导电水洼、融冰面刹车，命中棱镜四向喷火！",
    },
    {
        "id": "0001",
        "name_en": "Bulbasaur",
        "name_zh": "妙蛙种子",
        "type": "草",
        "accent": "#48B868",
        "quote": "稳扎稳打，藤鞭蓄力！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "藤鞭牵引",
        "skill_short_zh": "3格拉箱/隔岸拉队友",
        "skill_desc_zh": "伸出3格藤鞭拉回木箱、冰块、棱镜或小队队友，可隔水或逆风救回死角目标！",
    },
    {
        "id": "0007",
        "name_en": "Squirtle",
        "name_zh": "杰尼龟",
        "type": "水",
        "accent": "#42A5F5",
        "quote": "杰尼杰尼！冲浪出发！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "冲浪水枪",
        "skill_short_zh": "涉水·喷水造洼·灭熔岩",
        "skill_desc_zh": "唯一可涉水冲浪！水枪冷却熔岩、扑灭燃烧木箱、在空地造最多3格导电水洼，命中棱镜四向洒水！",
    },
    {
        "id": "0133",
        "name_en": "Eevee",
        "name_zh": "伊布",
        "type": "一般",
        "accent": "#C68642",
        "quote": "轻巧灵活，换个角度试试！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "电光一闪",
        "skill_short_zh": "闪跃翻越箱/水/岩浆/队友",
        "skill_desc_zh": "高速闪跃直接翻过面前1格任意箱子、队友、窄水沟或单格熔岩，无视风阻轻松绕后！",
    },
    {
        "id": "0066",
        "name_en": "Machop",
        "name_zh": "腕力",
        "type": "格斗",
        "accent": "#78909C",
        "quote": "秘传技·怪力，交给我！",
        "skill_sheet": "Strike",
        "skill_name_zh": "怪力重推",
        "skill_short_zh": "抗风推钢箱·双箱齐推",
        "skill_desc_zh": "唯一可推动抗风金属重箱！按 Space 可双箱齐推1格，或单箱蓄力击飞2格！",
    },
    {
        "id": "0094",
        "name_en": "Gengar",
        "name_zh": "耿鬼",
        "type": "幽灵",
        "accent": "#8E63DF",
        "quote": "桀桀桀！墙壁可拦不住我！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "暗影穿行",
        "skill_short_zh": "穿墙/穿门/穿箱瞬移绕后",
        "skill_desc_zh": "潜入影子直线穿透面前1格实体墙、关闭的闸门、箱子或队友，直接现身对面绕后破局！",
    },
    {
        "id": "0448",
        "name_en": "Lucario",
        "name_zh": "路卡利欧",
        "type": "钢",
        "accent": "#3B82F6",
        "quote": "波导之力，隔空破阵！",
        "skill_sheet": "Strike",
        "skill_name_zh": "波导弹",
        "skill_short_zh": "4格隔空推箱(含重铁箱)",
        "skill_desc_zh": "发射穿透水面与岩浆的波导冲击波，隔空将2~4格外的任意箱子（含金属重箱！）朝前推动1格！",
    },
    {
        "id": "0151",
        "name_en": "Mew",
        "name_zh": "梦幻",
        "type": "超能",
        "accent": "#F472B6",
        "quote": "喵呜~ 空间交换一下吧！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "念力互换",
        "skill_short_zh": "2~4格与箱子或队友换位",
        "skill_desc_zh": "释放超能念力锁定面前2~4格内的首个箱子或小队队友，瞬间互换彼此站位！",
    },
    {
        "id": "0471",
        "name_en": "Glaceon",
        "name_zh": "冰伊布",
        "type": "冰",
        "accent": "#38BDF8",
        "quote": "让寒霜铺出通往终点的路！",
        "skill_sheet": "Shoot",
        "skill_name_zh": "急冻光线",
        "skill_short_zh": "冻水成冰·冷熔岩·棱镜分光",
        "skill_desc_zh": "发射直线寒冰射线（可经棱镜四向分光）：将水面冻结成滑冰桥、冷却熔岩、扑灭火焰，或将干地凝结为脆裂薄冰！",
    },
]


def fetch_bytes(url: str, timeout: int = 18, retries: int = 3) -> Optional[bytes]:
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "poke-sokoban-v3-asset-downloader"})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                if resp.status == 200:
                    return resp.read()
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            if attempt < retries - 1:
                time.sleep(0.6 * (attempt + 1))
        except Exception:
            if attempt < retries - 1:
                time.sleep(0.8 * (attempt + 1))
    return None


def download_if_needed(url: str, dest: Path) -> bool:
    if dest.exists() and dest.stat().st_size > 0:
        return True
    data = fetch_bytes(url)
    if data is None or len(data) == 0:
        return False
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)
    return True


def parse_anim_xml(xml_path: Path) -> Tuple[int, Dict[str, Dict[str, Any]]]:
    root = ET.fromstring(xml_path.read_text(encoding="utf-8"))
    shadow_size = int(root.findtext("ShadowSize") or "1")
    raw_map: Dict[str, Dict[str, Any]] = {}
    copies: Dict[str, str] = {}

    for elem in root.findall(".//Anim"):
        name = elem.findtext("Name")
        if not name:
            continue
        copy_of = elem.findtext("CopyOf")
        if copy_of:
            copies[name] = copy_of
            continue
        fw = int(elem.findtext("FrameWidth") or "32")
        fh = int(elem.findtext("FrameHeight") or "32")
        durs = [int(d.text or "10") for d in elem.findall("./Durations/Duration")]
        if not durs:
            durs = [10]
        entry: Dict[str, Any] = {
            "FrameWidth": fw,
            "FrameHeight": fh,
            "Durations": durs,
        }
        for key in ("HitFrame", "RushFrame", "ReturnFrame"):
            val = elem.findtext(key)
            if val is not None and val.strip() != "":
                entry[key] = int(val)
        raw_map[name] = entry

    # Resolve CopyOf aliases cleanly to underlying native sheet name
    resolved: Dict[str, Dict[str, Any]] = {}
    for k, v in raw_map.items():
        d = dict(v)
        d["_sheet"] = k
        resolved[k] = d
    for alias, target in copies.items():
        if target in resolved:
            d = dict(resolved[target])
            d["_sheet"] = target
            resolved[alias] = d
    return shadow_size, resolved


def process_pokemon(spec: Dict[str, Any]) -> Dict[str, Any]:
    pid = spec["id"]
    pdir = ASSETS_POKE_DIR / pid
    port_dir = pdir / "portrait"
    pdir.mkdir(parents=True, exist_ok=True)
    port_dir.mkdir(parents=True, exist_ok=True)

    # 1. AnimData.xml + credits.txt
    xml_path = pdir / "AnimData.xml"
    if not download_if_needed(SPRITE_BASE.format(pid=pid, fname="AnimData.xml"), xml_path):
        raise RuntimeError(f"Failed to fetch AnimData.xml for {pid}")
    download_if_needed(SPRITE_BASE.format(pid=pid, fname="credits.txt"), pdir / "credits.txt")
    download_if_needed(PORTRAIT_BASE.format(pid=pid, fname="credits.txt"), port_dir / "credits.txt")

    shadow_size, anim_meta = parse_anim_xml(xml_path)

    # 2. Download all requested animation sheets concurrently
    wanted_names = list(CORE_ANIMS)
    skill_sheet_pref = str(spec.get("skill_sheet", "Shoot"))
    if skill_sheet_pref not in wanted_names:
        wanted_names.append(skill_sheet_pref)

    # Collect unique underlying PNG sheet names
    sheets_to_fetch: Dict[str, str] = {}
    for name in wanted_names:
        if name in anim_meta:
            sheet = str(anim_meta[name]["_sheet"])
            sheets_to_fetch[name] = sheet

    unique_sheets = sorted(set(sheets_to_fetch.values()))

    def _dl_sheet(sname: str) -> Tuple[str, bool]:
        fname = f"{sname}-Anim.png"
        ok = download_if_needed(SPRITE_BASE.format(pid=pid, fname=fname), pdir / fname)
        return sname, ok

    def _dl_port(emo: str) -> Tuple[str, bool]:
        fname = f"{emo}.png"
        ok = download_if_needed(PORTRAIT_BASE.format(pid=pid, fname=fname), port_dir / fname)
        return emo, ok

    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as ex:
        sheet_results = dict(ex.map(_dl_sheet, unique_sheets))
        port_results = dict(ex.map(_dl_port, PORTRAIT_EMOTIONS))

    # Build roster animations dict with verified dimensions
    animations_out: Dict[str, Dict[str, Any]] = {}
    for name, sname in sheets_to_fetch.items():
        if not sheet_results.get(sname, False):
            continue
        png_path = pdir / f"{sname}-Anim.png"
        with Image.open(png_path) as im:
            sw, sh = im.size
        meta = anim_meta[name]
        fw = int(meta["FrameWidth"])
        fh = int(meta["FrameHeight"])
        cols = max(1, sw // fw)
        rows = max(1, sh // fh)
        rel_file = f"assets/pokemon/{pid}/{sname}-Anim.png"
        entry: Dict[str, Any] = {
            "file": rel_file,
            "FrameWidth": fw,
            "FrameHeight": fh,
            "Durations": list(meta["Durations"]),
            "cols": cols,
            "rows": rows,
            "sheetWidth": sw,
            "sheetHeight": sh,
        }
        for key in ("HitFrame", "RushFrame", "ReturnFrame"):
            if key in meta:
                entry[key] = int(meta[key])
        animations_out[name] = entry

    # Canonical Skill alias
    if skill_sheet_pref in animations_out:
        animations_out["Skill"] = dict(animations_out[skill_sheet_pref])
    elif "Charge" in animations_out:
        animations_out["Skill"] = dict(animations_out["Charge"])
    elif "Attack" in animations_out:
        animations_out["Skill"] = dict(animations_out["Attack"])

    # Portraits dict
    portraits_out: Dict[str, Dict[str, Any]] = {}
    for emo in PORTRAIT_EMOTIONS:
        if not port_results.get(emo, False):
            continue
        ppath = port_dir / f"{emo}.png"
        with Image.open(ppath) as im:
            pw, ph = im.size
        portraits_out[emo] = {
            "file": f"assets/pokemon/{pid}/portrait/{emo}.png",
            "width": pw,
            "height": ph,
        }

    print(
        f"  [OK] #{pid} {spec['name_zh']:<5s} ({spec['name_en']:<10s}) "
        f"| anims={len(animations_out):2d} | portraits={len(portraits_out):2d}"
    )

    return {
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
        "directions": 8,
        "animations": animations_out,
        "portraits": portraits_out,
    }


def main() -> int:
    print(f"=== Downloading 10-Pokémon V3.0 PMDCollab/SpriteCollab Assets (100% Authentic Open-Source Pixel Art) ===")
    t0 = time.perf_counter()
    roster_entries: List[Dict[str, Any]] = []
    for spec in POKEMON_SPECS:
        roster_entries.append(process_pokemon(spec))

    payload: Dict[str, Any] = {
        "version": 3,
        "source": "PMDCollab/SpriteCollab",
        "license": "CC BY-NC 4.0",
        "direction_order": [
            "down",
            "down_right",
            "right",
            "up_right",
            "up",
            "up_left",
            "left",
            "down_left",
        ],
        "portrait_emotions": PORTRAIT_EMOTIONS,
        "pokemon": roster_entries,
    }

    ROSTER_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # Update CREDITS.md to list all 10 Pokémon attribution paths
    credit_lines = [
        "# Open-Source Asset Credits & Attribution",
        "",
        "## Pokémon 8-Direction Sprites & 16-Emotion Portraits",
        "- **Source**: [PMDCollab / SpriteCollab](https://github.com/PMDCollab/SpriteCollab)",
        "- **License**: CC BY-NC 4.0 (Non-Commercial Attribution)",
        "- Per-Pokémon artist credits are preserved verbatim in each folder:",
    ]
    for e in roster_entries:
        pid = e["id"]
        credit_lines.append(
            f"  - `#{pid}` **{e['name_zh']} ({e['name_en']})**: "
            f"`assets/pokemon/{pid}/credits.txt` & `assets/pokemon/{pid}/portrait/credits.txt`"
        )
    credit_lines += [
        "",
        "## Item Icons",
        "- **Source**: [PokeAPI / sprites](https://github.com/PokeAPI/sprites) (Oran Berry, Poké Balls, Star Piece, etc.)",
        "",
        "## Base Tile Reference Packs",
        "- **Source**: [Kenney.nl](https://kenney.nl/) (Tiny Town, Tiny Dungeon, Tiny Ski, UI Pack: Pixel Adventure — CC0 1.0 Public Domain)",
        "",
        "## Audio",
        "- Procedurally synthesized 16-bit 44100 Hz GBA chiptune WAV audio (`tools/generate_audio.py`), zero external audio dependencies.",
        "",
        "## Disclaimer",
        "- Pokémon and all related characters are trademarks of Nintendo / Creatures Inc. / GAME FREAK inc. This project is strictly a non-commercial fan & educational demo.",
        "",
    ]
    CREDITS_PATH.write_text("\n".join(credit_lines), encoding="utf-8")

    elapsed = time.perf_counter() - t0
    total_anims = sum(len(e["animations"]) for e in roster_entries)
    total_ports = sum(len(e["portraits"]) for e in roster_entries)
    print("-" * 72)
    print(f"Downloaded & verified 10 Pokémon in {elapsed:.1f}s: {total_anims} anim entries, {total_ports} portraits!")
    print(f"Updated: {ROSTER_PATH}")
    print(f"Updated: {CREDITS_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
