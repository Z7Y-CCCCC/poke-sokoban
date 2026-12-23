#!/usr/bin/env python3
"""
Pokémon Strength Sokoban V2.0 — 10-Chapter, 30-Level Chemistry Campaign Builder & Verifier.

Uses `chemistry_engine.py` (exact 0-1 BFS + weighted A* fallback, independent replay
verifier, and Zelda-style multi-solution analyzer) to verify every level, assert 100%
coverage across all 22 elemental chemistry reactions, and export `data/levels.json`.

Usage:
    python tools/build_v2_levels.py
    python tools/build_v2_levels.py --verify
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Set

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
DATA_DIR = PROJECT_ROOT / "data"
DEFAULT_OUTPUT = DATA_DIR / "levels.json"

if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from chemistry_engine import (  # noqa: E402
    ALL_REACTION_TAGS,
    ChemistryModel,
    compute_par_steps,
    find_multiple_approaches,
    replay_and_verify,
    solve_level,
)

# ---------------------------------------------------------------------------
# 10 Chapters (Biomes) — exact match with assets/tiles/ & build_v2_tiles.py
# ---------------------------------------------------------------------------

BIOME_META: List[Dict[str, Any]] = [
    {
        "id": "viridian_forest",
        "chapter": 1,
        "name_zh": "常磐森林",
        "subtitle_zh": "藤鞭牵引 · 浮木渡溪 · 初识电闸",
        "mechanic_zh": "妙蛙种子藤鞭可隔空拉回死角箱子；木箱推入水面化作浮木桥；杰尼龟可冲浪涉水。",
        "levels": [1, 2, 3],
    },
    {
        "id": "mt_moon",
        "chapter": 2,
        "name_zh": "华蓝水洞",
        "subtitle_zh": "水路导电 · 水枪造洼 · 多解初探",
        "mechanic_zh": "皮卡丘十万伏特沿连通水面链式导电激活雷电线圈；杰尼龟水枪可在空地造出最多3格导电水洼。",
        "levels": [4, 5, 6],
    },
    {
        "id": "vermilion_ember",
        "chapter": 3,
        "name_zh": "枯叶火窟",
        "subtitle_zh": "荆棘链燃 · 移动火炬 · 熔岩熄火",
        "mechanic_zh": "小火龙火焰可连锁焚烧荆棘、点亮圣火台开火焰门、点燃木箱成移动火炬；杰尼龟水枪可冷却熔岩或扑火。",
        "levels": [7, 8, 9],
    },
    {
        "id": "seafoam_ice",
        "chapter": 4,
        "name_zh": "双子冰窟",
        "subtitle_zh": "熔冰刹车 · 冰桥冷岩 · 融冰通电",
        "mechanic_zh": "滑冰地板令行进持续滑行，火焰可融化1格冰面作刹车点；冰块入水成冰桥、入熔岩化平地、被火融化成导电水洼。",
        "levels": [10, 11, 12],
    },
    {
        "id": "violet_wind",
        "chapter": 5,
        "name_zh": "桔梗风塔",
        "subtitle_zh": "四向风场 · 重铁挡风 · 逆风牵引",
        "mechanic_zh": "四向风场会吹走普通箱子与角色；腕力专属金属重箱100%抗风，可作挡风盾亦可传导电流。",
        "levels": [13, 14, 15],
    },
    {
        "id": "goldenrod_prism",
        "chapter": 6,
        "name_zh": "满金棱镜馆",
        "subtitle_zh": "元素棱镜 · 四向分光 · 隔墙联动",
        "mechanic_zh": "雷电、火焰与水枪命中元素棱镜后将向四面折射分光，远程穿透障碍同时触发多处机关！",
        "levels": [16, 17, 18],
    },
    {
        "id": "saffron_psychic",
        "chapter": 7,
        "name_zh": "金黄格斗馆",
        "subtitle_zh": "怪力双推 · 劲力击飞 · 双传送阵",
        "mechanic_zh": "腕力可一举双箱齐推或蓄力单箱击飞2格；双组超能传送阵（1↔2、3↔4）支持角色与箱子瞬移。",
        "levels": [19, 20, 21],
    },
    {
        "id": "fuchsia_fortress",
        "chapter": 8,
        "name_zh": "浅红机关城",
        "subtitle_zh": "三色闸门 · 忍火潜行 · 五道多解",
        "mechanic_zh": "压感门、电磁门、火焰门三重交织，善用全队化学连携即可走出截然不同的创意破局路线。",
        "levels": [22, 23, 24],
    },
    {
        "id": "blackthorn_dragon",
        "chapter": 9,
        "name_zh": "烟墨龙穴",
        "subtitle_zh": "冰火炼金 · 御风棱镜 · 龙潭百渡",
        "mechanic_zh": "冰火电风棱镜全面交汇，将融冰导电、铁盾挡风、棱镜分光与多材质搭桥融会贯通。",
        "levels": [25, 26, 27],
    },
    {
        "id": "victory_road",
        "chapter": 10,
        "name_zh": "冠军之路",
        "subtitle_zh": "全员集结 · 终极炼金 · 冠军殿堂",
        "mechanic_zh": "6位宝可梦搭档全员出战！自由切换技能与化学反应，用属于你的思路征服冠军殿堂。",
        "levels": [28, 29, 30],
    },
    {
        "id": "twinleaf_coop",
        "chapter": 11,
        "name_zh": "双子协战塔",
        "subtitle_zh": "实景协战 · 耿鬼/路卡利欧/梦幻/冰伊布",
        "mechanic_zh": "多只宝可梦同场实体留守！可分身踩压板、站冰面当活体挡板、藤鞭拉队友、闪跃跨队友，并解锁4位全新战术搭档！",
        "levels": [31, 32, 33, 34, 35],
    },
    {
        "id": "mt_silver_master",
        "chapter": 12,
        "name_zh": "白银大师秘境",
        "subtitle_zh": "PP精算 · 脆冰跳坎 · 奇偶相位门",
        "mechanic_zh": "有限技能PP需吃橙橙果补给！薄冰离开即塌成导电水、单向跳坎不可回头、每步翻转奇偶相位门，迎接终极大师烧脑考验！",
        "levels": [36, 37, 38, 39, 40],
    },
]

BIOME_BY_ID: Dict[str, Dict[str, Any]] = {b["id"]: b for b in BIOME_META}

# Reaction display labels (zh) for UI & Chemistry Codex (34 Total)
REACTION_META: Dict[str, Dict[str, str]] = {
    "electric_water_circuit": {"name_zh": "水路导电", "category": "电×水", "desc_zh": "十万伏特沿连通水面链式传导激活线圈"},
    "electric_metal_circuit": {"name_zh": "金属导电", "category": "电×钢", "desc_zh": "十万伏特借重铁箱传导激活远处线圈"},
    "electric_direct": {"name_zh": "直击雷柱", "category": "电", "desc_zh": "十万伏特直线命中雷电线圈开启电磁门"},
    "prism_refraction": {"name_zh": "棱镜分光", "category": "元素×棱镜", "desc_zh": "雷/火/水/冰命中元素棱镜向四向折射"},
    "wood_bridge": {"name_zh": "浮木造桥", "category": "木×水", "desc_zh": "木箱推入水面铺成稳固浮木桥"},
    "ice_bridge": {"name_zh": "寒冰冻水", "category": "冰×水", "desc_zh": "冰块推入水面冻结成滑冰桥面"},
    "ice_melts_to_water": {"name_zh": "融冰生水", "category": "火×冰", "desc_zh": "火焰融化冰块生成可导电水洼"},
    "ice_cools_lava": {"name_zh": "冰镇熔岩", "category": "冰×火", "desc_zh": "冰块推入熔岩瞬间凝固为平地"},
    "fire_brake_ice": {"name_zh": "熔冰制动", "category": "火×冰面", "desc_zh": "火焰融化1格冰面形成防滑刹车点"},
    "ignited_torch": {"name_zh": "移动火炬", "category": "火×木", "desc_zh": "点燃木箱成为可推动的移动火源"},
    "thorn_chain_burn": {"name_zh": "荆棘链燃", "category": "火×草", "desc_zh": "火焰沿相连干枯荆棘瞬间连锁燃尽"},
    "brazier_lit": {"name_zh": "圣火点亮", "category": "火×机关", "desc_zh": "点亮圣火台永久开启烈焰闸门"},
    "wind_metal_shield": {"name_zh": "铁盾挡风", "category": "钢×风", "desc_zh": "抗风金属重箱截停强风中的箱子"},
    "vine_pull": {"name_zh": "藤鞭牵引", "category": "草", "desc_zh": "妙蛙种子隔空拉回死角或水岸箱子"},
    "eevee_vault": {"name_zh": "电光闪跃", "category": "一般", "desc_zh": "伊布高速翻越1格箱子、水面或熔岩"},
    "machop_double_shove": {"name_zh": "怪力双推", "category": "格斗", "desc_zh": "腕力发力同时推动相邻两只箱子"},
    "machop_power_launch": {"name_zh": "劲力击飞", "category": "格斗", "desc_zh": "腕力蓄力将单只箱子凌空推飞2格"},
    "machop_heavy_push": {"name_zh": "重铁推力", "category": "格斗×钢", "desc_zh": "腕力凭借怪力推动沉重金属箱"},
    "squirtle_puddle": {"name_zh": "水枪造洼", "category": "水", "desc_zh": "杰尼龟喷水制造可导电临时水洼"},
    "squirtle_cool_lava": {"name_zh": "水枪熄岩", "category": "水×火", "desc_zh": "杰尼龟水枪直接冷却熔岩化为平地"},
    "squirtle_surf": {"name_zh": "冲浪涉水", "category": "水", "desc_zh": "杰尼龟在深水区自由冲浪穿行"},
    "squirtle_extinguish": {"name_zh": "水枪灭火", "category": "水×火", "desc_zh": "杰尼龟水枪扑灭燃烧中的移动火炬"},
    # --- V3.0 Squad Co-op & Tactical Master Reactions (12 New) ---
    "teammate_plate": {"name_zh": "协战踩板", "category": "协战", "desc_zh": "留守队友踩住压感踏板，掩护另一位队友穿过闸门"},
    "teammate_bumper": {"name_zh": "肉身挡箱", "category": "协战", "desc_zh": "留守队友站位拦截冰面或风道中滑行的箱子"},
    "vine_pull_teammate": {"name_zh": "藤鞭拉队友", "category": "草×协战", "desc_zh": "妙蛙种子隔空用藤鞭将小队队友拉到身前"},
    "eevee_vault_teammate": {"name_zh": "闪跃跨队友", "category": "一般×协战", "desc_zh": "伊布踩着默契节奏直接飞跃留守队友头顶"},
    "thin_ice_crack": {"name_zh": "薄冰坍塌", "category": "地形×水", "desc_zh": "离开脆裂薄冰或用火融化，使其塌陷成导电水面"},
    "berry_pp_refill": {"name_zh": "橙橙果充能", "category": "道具×PP", "desc_zh": "拾取地图上的橙橙果，立即回复 +1 点技能 PP"},
    "ledge_hop": {"name_zh": "单向跳坎", "category": "地形", "desc_zh": "沿单向草坡一跃而下，落崖后无法原路返回"},
    "phase_gate_sync": {"name_zh": "奇偶相位", "category": "步数博弈", "desc_zh": "借每步翻转与零步切人精准穿过交替开关的相位门"},
    "gengar_shadow_phase": {"name_zh": "暗影穿行", "category": "幽灵", "desc_zh": "耿鬼潜入影子直接穿透墙壁、闸门或箱子绕后"},
    "lucario_aura_push": {"name_zh": "波导隔推", "category": "钢×格斗", "desc_zh": "路卡利欧发波导弹隔空跨水推动远处任意箱子"},
    "mew_telekinetic_swap": {"name_zh": "念力互换", "category": "超能", "desc_zh": "梦幻用超能力与2~4格外的箱子或队友瞬间换位"},
    "glaceon_ice_beam": {"name_zh": "急冻光线", "category": "冰", "desc_zh": "冰伊布冻水成滑冰、加固薄冰、冷却熔岩并支持棱镜分光"},
}

# ---------------------------------------------------------------------------
# All 30 Handcrafted V2.0 Chemistry Levels
# ---------------------------------------------------------------------------

RAW_LEVELS: List[Dict[str, Any]] = [
    # ==================== Chapter 1: 常磐森林 ====================
    {
        "id": 1,
        "chapter": 1,
        "biome": "viridian_forest",
        "title_zh": "藤鞭破死角",
        "subtitle_zh": "妙蛙种子的牵引初试",
        "hint_text_zh": "被墙角卡死的木箱推不动？退开两格按空格用妙蛙种子的藤鞭把它拉出来！",
        "party": ["0001"],
        "featured_reactions": ["vine_pull"],
        "grid": [
            "#########",
            "#B....G.#",
            "#..##...#",
            "#@.B..G.#",
            "#..##...#",
            "#########",
        ],
    },
    {
        "id": 2,
        "chapter": 1,
        "biome": "viridian_forest",
        "title_zh": "浮木渡林溪",
        "subtitle_zh": "推箱搭桥与藤鞭联动",
        "hint_text_zh": "将一只木箱推入溪水即可架起浮木桥，再用藤鞭把墙角木箱拉上岸！",
        "party": ["0001", "0025"],
        "featured_reactions": ["wood_bridge", "vine_pull"],
        "grid": [
            "##########",
            "#B...W...#",
            "#..#.W.#.#",
            "#@.B.W.G.#",
            "#....W.#.#",
            "##########",
        ],
    },
    {
        "id": 3,
        "chapter": 1,
        "biome": "viridian_forest",
        "title_zh": "踏浪点雷柱",
        "subtitle_zh": "杰尼龟冲浪与十万伏特",
        "hint_text_zh": "先派杰尼龟冲浪渡过林间水塘登上高台，再切皮卡丘直射电柱开启电闸！",
        "party": ["0025", "0007"],
        "featured_reactions": ["squirtle_surf", "electric_direct"],
        "grid": [
            "#########",
            "#@W##E###",
            "#WW##=###",
            "##W...###",
            "##.B.C.G#",
            "#########",
        ],
    },
    # ==================== Chapter 2: 华蓝水洞 ====================
    {
        "id": 4,
        "chapter": 2,
        "biome": "mt_moon",
        "title_zh": "暗河导雷路",
        "subtitle_zh": "水路导电绕墙启闸",
        "hint_text_zh": "皮卡丘的十万伏特能顺着暗河水流绕过石壁接通电柱，随后派杰尼龟冲浪入洞推箱。",
        "party": ["0025", "0007"],
        "featured_reactions": ["electric_water_circuit", "squirtle_surf"],
        "grid": [
            "##########",
            "#@.WWWW#E#",
            "##.W##WWW#",
            "##.W.#..##",
            "##.W.BC..#",
            "######.G.#",
            "##########",
        ],
    },
    {
        "id": 5,
        "chapter": 2,
        "biome": "mt_moon",
        "title_zh": "水枪连双雷",
        "subtitle_zh": "造水洼接通断路电网",
        "hint_text_zh": "用杰尼龟水枪向干地喷出水洼，把上下两段水路连成一体，一发电击即可同时点亮双电柱！",
        "party": ["0007", "0025"],
        "featured_reactions": ["squirtle_puddle", "electric_water_circuit"],
        "grid": [
            "##########",
            "###WWWW#E#",
            "#@W.##WWW#",
            "#.#WWE####",
            "#.########",
            "#.B..C..G#",
            "##########",
        ],
    },
    {
        "id": 6,
        "chapter": 2,
        "biome": "mt_moon",
        "title_zh": "华蓝水洞总控",
        "subtitle_zh": "水电藤桥多解试炼",
        "hint_text_zh": "通往终点不止一条路：既可水路通电开闸、冲浪隔水拉箱，也能推木箱入水搭桥强渡！",
        "party": ["0007", "0025", "0001"],
        "featured_reactions": ["electric_water_circuit", "squirtle_surf", "vine_pull", "wood_bridge"],
        "grid": [
            "##########",
            "##==WWW#E#",
            "#=B=W#WWW#",
            "#=#=C=G###",
            "#@B=W==###",
            "##WWW==###",
            "##########",
        ],
    },
    # ==================== Chapter 3: 枯叶火窟 ====================
    {
        "id": 7,
        "chapter": 3,
        "biome": "vermilion_ember",
        "title_zh": "棘火连燃",
        "subtitle_zh": "枯叶火窟入口 · 荆棘链燃与火盆",
        "hint_text_zh": "用小火龙的喷射火焰点燃干枯荆棘即可连锁清空整片荆棘，再点亮圣火台开启烈焰门。",
        "party": ["0004"],
        "featured_reactions": ["thorn_chain_burn", "brazier_lit"],
        "grid": [
            "#########",
            "#...#a###",
            "#.@TTT.##",
            "####T####",
            "##..TBRG#",
            "##..B.RG#",
            "#########",
        ],
    },
    {
        "id": 8,
        "chapter": 3,
        "biome": "vermilion_ember",
        "title_zh": "火炬棱镜",
        "subtitle_zh": "熔岩矿道 · 移动火炬与水枪折射",
        "hint_text_zh": "先点燃木箱推近火盆开启烈焰门，再让杰尼龟朝棱镜喷水，一击同时冷却熔岩并熄灭燃烧木箱。",
        "party": ["0004", "0007"],
        "featured_reactions": [
            "ignited_torch",
            "brazier_lit",
            "prism_refraction",
            "squirtle_cool_lava",
            "squirtle_extinguish",
        ],
        "grid": [
            " ######## ",
            "##@B..a###",
            "####RPL.G#",
            "#####L####",
            "#####.BG##",
            " ######## ",
        ],
    },
    {
        "id": 9,
        "chapter": 3,
        "biome": "vermilion_ember",
        "title_zh": "裂焰双途",
        "subtitle_zh": "火窟深处 · 飞跃熔岩与熄岩多解",
        "hint_text_zh": "跨越熔岩裂谷既可用伊布电光一闪直接跃过，也可用杰尼龟水枪冷却成路，再烧荆棘点火盆破门。",
        "party": ["0004", "0007", "0133"],
        "featured_reactions": ["eevee_vault", "squirtle_cool_lava", "thorn_chain_burn", "brazier_lit"],
        "grid": [
            "#########",
            "#==##=a##",
            "#@=L=TT##",
            "#B=#==T##",
            "#R=L=BRG#",
            "#G####==#",
            "#########",
        ],
    },
    # ==================== Chapter 4: 双子冰窟 ====================
    {
        "id": 10,
        "chapter": 4,
        "biome": "seafoam_ice",
        "title_zh": "熔冰定点",
        "subtitle_zh": "双子冰窟入口 · 冰面制动与藤鞭",
        "hint_text_zh": "先用小火龙融化关键一格冰面制造落脚制动点，拦住滑行的木箱，再用妙蛙种子拉出角落木箱。",
        "party": ["0004", "0001"],
        "featured_reactions": ["fire_brake_ice", "vine_pull"],
        "grid": [
            "########",
            "#....GB#",
            "#.##@###",
            "#.BIIII#",
            "####G###",
            "########",
        ],
    },
    {
        "id": 11,
        "chapter": 4,
        "biome": "seafoam_ice",
        "title_zh": "冰火双桥",
        "subtitle_zh": "寒潭岩隙 · 冰块造桥与冷岩",
        "hint_text_zh": "先让皮卡丘借水面导通电网开门，再把冰块分别推入水面冻成冰桥、推入熔岩化为平地。",
        "party": ["0001", "0025"],
        "featured_reactions": ["electric_water_circuit", "ice_bridge", "ice_cools_lava", "vine_pull"],
        "grid": [
            "##########",
            "####E#####",
            "####W#####",
            "#@F.W.FLC#",
            "########.#",
            "####F..G.#",
            "####..####",
            "##########",
        ],
    },
    {
        "id": 12,
        "chapter": 4,
        "biome": "seafoam_ice",
        "title_zh": "融冰通电",
        "subtitle_zh": "双子冰窟核心 · 融冰导电多解局",
        "hint_text_zh": "小火龙融化冰块化成导电水潭供皮卡丘通电，或改用杰尼龟喷水铺路，下层熔岩也有水枪与冰块双解法。",
        "party": ["0004", "0025", "0007"],
        "featured_reactions": [
            "ice_melts_to_water",
            "electric_water_circuit",
            "squirtle_puddle",
            "squirtle_cool_lava",
            "ice_cools_lava",
        ],
        "grid": [
            "##########",
            "###.E#####",
            "#=@=F#####",
            "#C########",
            "#=B=FLG###",
            "#=====####",
            "##########",
        ],
    },
    # ==================== Chapter 5: 桔梗风塔 ====================
    {
        "id": 13,
        "chapter": 5,
        "biome": "violet_wind",
        "title_zh": "迎风铁盾",
        "subtitle_zh": "以重铁镇狂风",
        "hint_text_zh": "重铁箱完全免疫强风，先让腕力将它推入风道截停木箱，再用皮卡丘激活电门。",
        "party": ["0066", "0025"],
        "featured_reactions": ["machop_heavy_push", "wind_metal_shield", "electric_direct"],
        "grid": [
            "#########",
            "#...#E..#",
            "#.....M@#",
            "#.B>>>>##",
            "#####C###",
            "#####G###",
            "#########",
        ],
    },
    {
        "id": 14,
        "chapter": 5,
        "biome": "violet_wind",
        "title_zh": "逆风藤索",
        "subtitle_zh": "铁盾截风，飞跃牵引",
        "hint_text_zh": "先推重铁箱入风道停稳木箱，再让伊布跃过水道，由妙蛙种子隔水用藤鞭拉箱归位。",
        "party": ["0066", "0001", "0133"],
        "featured_reactions": ["wind_metal_shield", "eevee_vault", "vine_pull", "machop_heavy_push"],
        "grid": [
            "##########",
            "#..W.#####",
            "#..#G#####",
            "#..#W#####",
            "#@B>>>>###",
            "#...#M####",
            "#.....####",
            "##########",
        ],
    },
    {
        "id": 15,
        "chapter": 5,
        "biome": "violet_wind",
        "title_zh": "风雷铁桥",
        "subtitle_zh": "挡风导电，一石二鸟",
        "hint_text_zh": "将重铁箱推至风道中紧邻线圈的位置，它既能挡住强风截停木箱，又能为十万伏特导电开门。",
        "party": ["0066", "0025", "0133"],
        "featured_reactions": ["wind_metal_shield", "electric_metal_circuit", "machop_heavy_push", "eevee_vault"],
        "grid": [
            "###########",
            "#......####",
            "#..W.M.####",
            "#@B>>>>>>v#",
            "######CE#W#",
            "######G####",
            "###########",
        ],
    },
    # ==================== Chapter 6: 满金棱镜馆 ====================
    {
        "id": 16,
        "chapter": 6,
        "biome": "goldenrod_prism",
        "title_zh": "四向雷棱",
        "subtitle_zh": "妙蛙拉棱，雷光四射",
        "hint_text_zh": "先用妙蛙种子拉出元素棱镜并推至双门交叉点，再踩住压板隔水放电折射点亮双线圈。",
        "party": ["0025", "0001"],
        "featured_reactions": ["prism_refraction", "electric_direct", "vine_pull"],
        "grid": [
            "##########",
            "######E###",
            "#....#D###",
            "#pW@...CG#",
            "###..#D###",
            "###.P#E###",
            "##########",
        ],
    },
    {
        "id": 17,
        "chapter": 6,
        "biome": "goldenrod_prism",
        "title_zh": "烈焰分光",
        "subtitle_zh": "三格折火，焚棘燃盆",
        "hint_text_zh": "喷射火焰经棱镜折射可延伸至三格，把棱镜拉出并摆正中轴，一发同时点亮火盆并烧毁荆棘。",
        "party": ["0004", "0001"],
        "featured_reactions": ["prism_refraction", "brazier_lit", "thorn_chain_burn", "vine_pull"],
        "grid": [
            "##########",
            "####a#####",
            "####W#####",
            "#...W#####",
            "#.....RTG#",
            "##..W##T##",
            "##P@W##T##",
            "####TTTT##",
            "##########",
        ],
    },
    {
        "id": 18,
        "chapter": 6,
        "biome": "goldenrod_prism",
        "title_zh": "三元棱镜殿",
        "subtitle_zh": "水火雷折射，双门任行",
        "hint_text_zh": "将棱镜推至中枢，杰尼龟水枪折射既能冷却熔岩又能溅出水洼，再任选火门或电门破关。",
        "party": ["0007", "0004", "0025"],
        "featured_reactions": [
            "prism_refraction",
            "squirtle_cool_lava",
            "squirtle_puddle",
            "electric_water_circuit",
            "brazier_lit",
        ],
        "grid": [
            "##########",
            "###a######",
            "###W.R.###",
            "#@P.L#.BG#",
            "###..C.###",
            "###E######",
            "##########",
        ],
    },
    # ==================== Chapter 7: 金黄格斗馆 ====================
    {
        "id": 19,
        "chapter": 7,
        "biome": "saffron_psychic",
        "title_zh": "怪力双推道场",
        "subtitle_zh": "铁箱叠阵·一推破廊",
        "hint_text_zh": "狭长道场里木箱与重铁箱紧贴成列，用腕力的怪力双推一并推出窄廊，再分别推入目标机关。",
        "party": ["0066"],
        "featured_reactions": ["machop_double_shove", "machop_heavy_push"],
        "grid": [
            "###########",
            "#####..#G.#",
            "#@.BM.....#",
            "#####..#..#",
            "#####.G...#",
            "###########",
        ],
    },
    {
        "id": 20,
        "chapter": 7,
        "biome": "saffron_psychic",
        "title_zh": "超能跃迁擂台",
        "subtitle_zh": "劲力投箱·双阵瞬移",
        "hint_text_zh": "强风会吹偏普通推箱，用腕力的劲力击飞让木箱越风跃入传送阵，再切换伊布闪身跨水进入另一组传送门。",
        "party": ["0066", "0133"],
        "featured_reactions": ["machop_power_launch", "eevee_vault"],
        "grid": [
            "###########",
            "#####..4..#",
            "#@Bv1#.2..#",
            "#.#.##.G#.#",
            "#..###..B.#",
            "#W####....#",
            "#3####.G..#",
            "###########",
        ],
    },
    {
        "id": 21,
        "chapter": 7,
        "biome": "saffron_psychic",
        "title_zh": "金黄双阵总馆",
        "subtitle_zh": "铁箱导电·破风多解",
        "hint_text_zh": "重铁箱既能顶住强风又能导电激活隐藏线圈打开电闸，你可以劲力投箱配合伊布跃水，也能巧借铁箱挡风另辟蹊径。",
        "party": ["0066", "0025", "0133"],
        "featured_reactions": ["electric_metal_circuit", "machop_power_launch", "eevee_vault", "wind_metal_shield"],
        "grid": [
            "############",
            "###E##.....#",
            "#@M<##..24.#",
            "#..#####C###",
            "#.Bv1#.....#",
            "#W...#...G.#",
            "#3...#.....#",
            "############",
        ],
    },
    # ==================== Chapter 8: 浅红机关城 ====================
    {
        "id": 22,
        "chapter": 8,
        "biome": "fuchsia_fortress",
        "title_zh": "浅红三重机关",
        "subtitle_zh": "压板通电·引火牵箱",
        "hint_text_zh": "先用压板开启橙门让皮卡丘借水流导电开电闸，再点亮火盆开启红门，最后由妙蛙种子隔墙藤鞭拉出深处木箱。",
        "party": ["0025", "0004", "0001"],
        "featured_reactions": ["electric_water_circuit", "brazier_lit", "vine_pull"],
        "grid": [
            "##########",
            "#####a####",
            "#..@C.RB##",
            "#.B.######",
            "#.p.DWWWE#",
            "#...DG.###",
            "##########",
        ],
    },
    {
        "id": 23,
        "chapter": 8,
        "biome": "fuchsia_fortress",
        "title_zh": "忍火潜行密道",
        "subtitle_zh": "移动火炬·跃箱冷岩",
        "hint_text_zh": "用杰尼龟冷却密道岩浆、小火龙点燃木箱当移动火炬照亮深处火盆，并善用伊布电光一闪越过障碍从后方推箱。",
        "party": ["0004", "0007", "0133"],
        "featured_reactions": ["ignited_torch", "brazier_lit", "eevee_vault", "squirtle_cool_lava"],
        "grid": [
            "###########",
            "######a####",
            "#.B.L.G####",
            "#.##W######",
            "#@..W.RGB.#",
            "###########",
        ],
    },
    {
        "id": 24,
        "chapter": 8,
        "biome": "fuchsia_fortress",
        "title_zh": "五道试炼神殿",
        "subtitle_zh": "百变化学·多解破殿",
        "hint_text_zh": "水渠、荆棘与电闸交错成开放试炼殿，无论搭木桥冰桥、伊布跃水接藤鞭、烧棘绕行还是通电开闸，任选你的解法过关。",
        "party": ["0025", "0004", "0001", "0007", "0133"],
        "featured_reactions": ["eevee_vault", "vine_pull", "wood_bridge", "ice_bridge", "electric_water_circuit"],
        "grid": [
            "###########",
            "####==T==##",
            "#===B=W==##",
            "#=#==FWG==#",
            "#@#===E===#",
            "####==C==##",
            "###########",
        ],
    },
    # ==================== Chapter 9: 烟墨龙穴 ====================
    {
        "id": 25,
        "chapter": 9,
        "biome": "blackthorn_dragon",
        "title_zh": "冰火龙泉阵",
        "subtitle_zh": "融冰导电，以寒息熄熔岩",
        "hint_text_zh": "先让小火龙隔水融化冰块接通导电水路开启电门，再用藤鞭拉出第二块冰浇灭熔岩并点燃火盆。",
        "party": ["0004", "0025", "0001"],
        "featured_reactions": ["ice_melts_to_water", "electric_water_circuit", "ice_cools_lava", "brazier_lit", "vine_pull"],
        "grid": [
            "##########",
            "###E######",
            "#@WF#.F#a#",
            "#..##..L.#",
            "#..BC..#.#",
            "#...#..RG#",
            "##########",
        ],
    },
    {
        "id": 26,
        "chapter": 9,
        "biome": "blackthorn_dragon",
        "title_zh": "御风棱镜殿",
        "subtitle_zh": "重铁镇风，折射雷火双印",
        "hint_text_zh": "用腕力推铁箱卡住风口下方当作挡风墙，把元素棱镜经传送阵送入水潭秘室，再隔水用雷火折射双开闸门。",
        "party": ["0066", "0025", "0004", "0001"],
        "featured_reactions": ["machop_heavy_push", "wind_metal_shield", "prism_refraction", "brazier_lit"],
        "grid": [
            "############",
            "########E###",
            "#@.##..W2a##",
            "#.Pv...#####",
            "#.M.#..1CRG#",
            "######B#####",
            "############",
        ],
    },
    {
        "id": 27,
        "chapter": 9,
        "biome": "blackthorn_dragon",
        "title_zh": "龙潭百渡口",
        "subtitle_zh": "浮木冰桥闪步冲浪任你选",
        "hint_text_zh": "渡过龙潭与荆棘熔岩关有多种妙法：既可推木造桥、推冰冻水，也能让伊布飞跃或杰尼龟冲浪配合藤鞭过河。",
        "party": ["0004", "0007", "0133", "0001"],
        "featured_reactions": [
            "wood_bridge",
            "ice_bridge",
            "eevee_vault",
            "squirtle_surf",
            "squirtle_cool_lava",
            "thorn_chain_burn",
            "vine_pull",
        ],
        "grid": [
            "#########",
            "##.#.####",
            "#.FW.T..#",
            "#@BW.L.G#",
            "###W.#..#",
            "#########",
        ],
    },
    # ==================== Chapter 10: 冠军之路 ====================
    {
        "id": 28,
        "chapter": 10,
        "biome": "victory_road",
        "title_zh": "冠军前哨站",
        "subtitle_zh": "六小队协同，水电火链破防",
        "hint_text_zh": "先烧毁干荆棘并推铁箱归位导通水电回路开启电门，再越过或冷却熔岩点燃火盆，用藤鞭与协作送木箱归位。",
        "party": ["0025", "0004", "0001", "0007", "0133", "0066"],
        "featured_reactions": [
            "thorn_chain_burn",
            "machop_heavy_push",
            "electric_metal_circuit",
            "electric_water_circuit",
            "brazier_lit",
            "eevee_vault",
            "vine_pull",
        ],
        "grid": [
            "##########",
            "#####E####",
            "#@TMGW##a#",
            "###.####.#",
            "###.C.L..#",
            "####.B.RG#",
            "##########",
        ],
    },
    {
        "id": 29,
        "chapter": 10,
        "biome": "victory_road",
        "title_zh": "风暴传送迷宫",
        "subtitle_zh": "双推御风，双阵折射通电门",
        "hint_text_zh": "开局让腕力怪力双推将棱镜送入风道并经一号传送阵抵达水潭秘室，再隔水折射双线圈开启电门通往二号传送阵。",
        "party": ["0025", "0004", "0001", "0007", "0133", "0066"],
        "featured_reactions": ["machop_double_shove", "prism_refraction", "eevee_vault"],
        "grid": [
            "#############",
            "#########E###",
            "#@MPv#.WW2###",
            "####v..##E..#",
            "####1.C3##4B#",
            "##########.G#",
            "#############",
        ],
    },
    {
        "id": 30,
        "chapter": 10,
        "biome": "victory_road",
        "title_zh": "冠军炼金圣殿",
        "subtitle_zh": "三门四箱全员集结终极试炼",
        "hint_text_zh": "电门、压板门与火门齐聚圣殿，棱镜、铁箱、冰块与木箱各藏妙用，发挥全员化学连携自由开辟你的冠军之路！",
        "party": ["0025", "0004", "0001", "0007", "0133", "0066"],
        "featured_reactions": [
            "prism_refraction",
            "brazier_lit",
            "machop_heavy_push",
            "machop_power_launch",
            "ice_melts_to_water",
            "ignited_torch",
            "squirtle_surf",
            "eevee_vault",
            "vine_pull",
        ],
        "grid": [
            "###########",
            "###E#######",
            "#.WPC...###",
            "#@M.D.W..G#",
            "#.FpRL..###",
            "##Ba#######",
            "###########",
        ],
    },
    # ==================== Chapter 11: 双子协战塔 (V3.0 实景协战 & 新精灵) ====================
    {
        "id": 31,
        "chapter": 11,
        "biome": "twinleaf_coop",
        "title_zh": "双影踏板冰盾",
        "subtitle_zh": "分身踩板开门 · 肉身挡冰制动",
        "hint_text_zh": "先让皮卡丘站上橙色压感板开启闸门，腕力推重铁箱入室并放好左室木箱后，再让皮卡丘站到冰道尽头充当活体挡板，令重铁箱精准停在目标上方！",
        "party": ["0066", "0025"],
        "spawns": {"0025": [1, 8], "0066": [1, 1]},
        "skill_pp": {},
        "featured_reactions": ["teammate_plate", "teammate_bumper", "machop_heavy_push"],
        "grid": [
            "##########",
            "#...#..p.#",
            "#.M.D.II.#",
            "#.B.###G##",
            "#G..######",
            "##########",
        ],
    },
    {
        "id": 32,
        "chapter": 11,
        "biome": "twinleaf_coop",
        "title_zh": "藤跃双子接力",
        "subtitle_zh": "隔风藤鞭救驾 · 踏背闪跃闯关",
        "hint_text_zh": "伊布无法迎风越过狂风深沟，先让妙蛙种子用藤鞭把伊布隔风拉回中厅；接着妙蛙种子踩住狭道压感板，伊布借电光一闪跃过队友头顶直落闸门！",
        "party": ["0001", "0133"],
        "spawns": {"0001": [1, 5], "0133": [1, 1]},
        "skill_pp": {},
        "featured_reactions": ["vine_pull_teammate", "eevee_vault_teammate", "teammate_plate", "eevee_vault"],
        "grid": [
            "###########",
            "#..#...####",
            "#..v...####",
            "###v##p#..#",
            "#..<##D.B.#",
            "######.B.G#",
            "######..G.#",
            "###########",
        ],
    },
    {
        "id": 33,
        "chapter": 11,
        "biome": "twinleaf_coop",
        "title_zh": "暗影波导协奏",
        "subtitle_zh": "穿墙暗影踏板 · 隔水波导推铁",
        "hint_text_zh": "耿鬼施展暗影穿行潜入密室踩住压感板，为路卡利欧开启大门；路卡利欧绕至水渠两侧连续施放波导弹，隔水推动重铁箱落位！",
        "party": ["0094", "0448"],
        "spawns": {"0448": [6, 1], "0094": [5, 2]},
        "skill_pp": {},
        "featured_reactions": ["gengar_shadow_phase", "lucario_aura_push", "teammate_plate"],
        "grid": [
            "###########",
            "#p..#.....#",
            "#.B.#.WWWW#",
            "#..G#.WM.W#",
            "#####.W..W#",
            "#...D.W.GW#",
            "#...#.....#",
            "###########",
        ],
    },
    {
        "id": 34,
        "chapter": 11,
        "biome": "twinleaf_coop",
        "title_zh": "念力霜镜协战",
        "subtitle_zh": "隔坡急冻分光 · 念力瞬移重铁",
        "hint_text_zh": "先用梦幻站上右侧目标点，隔空念力互换把重铁箱直接送入目标；再把棱镜推到与冰伊布平齐处，让冰伊布越过单向坡射出急冻光线借棱镜分光冷却熔岩，最后把棱镜推入上方目标！",
        "party": ["0151", "0471"],
        "spawns": {"0471": [3, 1], "0151": [4, 7]},
        "skill_pp": {},
        "featured_reactions": ["mew_telekinetic_swap", "glaceon_ice_beam", "prism_refraction"],
        "grid": [
            "##########",
            "#####G####",
            "#####L####",
            "#..l..L.G#",
            "####.P...#",
            "####...#M#",
            "##########",
        ],
    },
    {
        "id": 35,
        "chapter": 11,
        "biome": "twinleaf_coop",
        "title_zh": "双子塔巅三杰",
        "subtitle_zh": "影穿波导念换 · 多解协战首领",
        "hint_text_zh": "双子协战塔巅峰多解首领战！既可让耿鬼穿墙推箱、梦幻隔水念力两连换、路卡利欧隔水波导推铁三线齐发，也能用压感门或梦幻单骑走出截然不同的破局路线！",
        "party": ["0094", "0448", "0151"],
        "spawns": {"0094": [5, 1], "0151": [1, 8], "0448": [2, 1]},
        "skill_pp": {},
        "featured_reactions": ["gengar_shadow_phase", "lucario_aura_push", "mew_telekinetic_swap", "teammate_plate"],
        "grid": [
            "##########",
            "######p..#",
            "#.WM.G..##",
            "#.#.##W###",
            "#.#.B...##",
            "#.D.##G.##",
            "##########",
        ],
    },
    # ==================== Chapter 12: 白银大师秘境 (V3.0 PP/薄冰/跳坎/相位门) ====================
    {
        "id": 36,
        "chapter": 12,
        "biome": "mt_silver_master",
        "title_zh": "裂冰蓄能",
        "subtitle_zh": "精准PP管理 · 碎冰导电 · 树果充能",
        "hint_text_zh": "先将木箱推过裂冰再踩碎它化为导电水面；小火龙仅有的1点PP留给荆棘，再切皮卡丘吃橙橙果蓄电开闸！",
        "party": ["0025", "0004"],
        "spawns": {},
        "skill_pp": {"0025": 0, "0004": 1},
        "featured_reactions": ["thin_ice_crack", "berry_pp_refill", "electric_water_circuit", "thorn_chain_burn"],
        "grid": [
            "##########",
            "#@..######",
            "#..B######",
            "##W~WWE###",
            "#....#####",
            "#....ToCG#",
            "##########",
        ],
    },
    {
        "id": 37,
        "chapter": 12,
        "biome": "mt_silver_master",
        "title_zh": "断崖孤岛",
        "subtitle_zh": "单向跳崖 · 隔瀑波导 · 藤鞭营救",
        "hint_text_zh": "路卡利欧跳下悬崖前务必先压住机关并隔着瀑布用波导弹推落铁箱，落地孤岛后再由妙蛙种子藤鞭隔水拉回！",
        "party": ["0448", "0001"],
        "spawns": {"0448": [1, 1], "0001": [5, 4]},
        "skill_pp": {},
        "featured_reactions": ["ledge_hop", "lucario_aura_push", "vine_pull_teammate", "vine_pull"],
        "grid": [
            "##########",
            "#.B...p..#",
            "#........#",
            "#d###W####",
            "#.W..M#..#",
            "#WW...D.G#",
            "#..#.B#G.#",
            "##########",
        ],
    },
    {
        "id": 38,
        "chapter": 12,
        "biome": "mt_silver_master",
        "title_zh": "奇偶协奏",
        "subtitle_zh": "奇偶相位门 · 零步切换 · 双室合拍",
        "hint_text_zh": "偶步门「(」与奇步门「)」每步交替开关；切换队友不耗步数，用路卡利欧与耿鬼交替行动精准校准相位！",
        "party": ["0094", "0448"],
        "spawns": {"0094": [1, 1], "0448": [5, 1]},
        "skill_pp": {},
        "featured_reactions": ["phase_gate_sync", "gengar_shadow_phase", "lucario_aura_push", "teammate_plate"],
        "grid": [
            "###########",
            "#.#....p..#",
            "#.#.B.(.G.#",
            "###########",
            "#..#####..#",
            "#..M.).D.G#",
            "###########",
        ],
    },
    {
        "id": 39,
        "chapter": 12,
        "biome": "mt_silver_master",
        "title_zh": "冰棱波导",
        "subtitle_zh": "急冻加固 · 树果续能 · 一发入魂",
        "hint_text_zh": "路卡利欧仅有1发波导弹！冰伊布须先加固裂冰再吃橙橙果冻水铺就全滑冰道，让重铁箱一击直滑入位！",
        "party": ["0471", "0448"],
        "spawns": {"0448": [1, 6], "0471": [1, 1]},
        "skill_pp": {"0471": 1, "0448": 1},
        "featured_reactions": ["glaceon_ice_beam", "lucario_aura_push", "berry_pp_refill", "ledge_hop", "thin_ice_crack"],
        "grid": [
            "###########",
            "#..~o#.B.p#",
            "###..#....#",
            "###uu###d##",
            "#.M~WG##.##",
            "#.######.##",
            "#....D...##",
            "###########",
        ],
    },
    {
        "id": 40,
        "chapter": 12,
        "biome": "mt_silver_master",
        "title_zh": "白银之巅",
        "subtitle_zh": "终极三将 · 奇偶断崖 · 五解大师殿堂",
        "hint_text_zh": "唯一橙橙果决定战术流派：耿鬼跳崖食果穿墙推箱、或梦幻食果隔门念力换位，与路卡利欧合演白银巅峰多解！",
        "party": ["0094", "0448", "0151"],
        "spawns": {"0094": [1, 1], "0448": [5, 1], "0151": [4, 2]},
        "skill_pp": {"0448": 4, "0094": 0, "0151": 0},
        "featured_reactions": [
            "phase_gate_sync",
            "berry_pp_refill",
            "gengar_shadow_phase",
            "lucario_aura_push",
            "ledge_hop",
            "thin_ice_crack",
            "mew_telekinetic_swap",
        ],
        "grid": [
            "#########",
            "#.###G###",
            "#~B.(.###",
            "###d#.###",
            "##.o#.###",
            "#.M.).G##",
            "#########",
        ],
    },
]


def build_and_verify_campaign(output_path: Path, verify_only: bool = False) -> Dict[str, Any]:
    t0 = time.perf_counter()
    built_levels: List[Dict[str, Any]] = []
    all_baseline_reactions: Set[str] = set()
    all_discovered_reactions: Set[str] = set()
    multi_solution_ids: List[int] = []

    print(f"=== Building & Verifying V3.0 Squad Co-op & Chemistry Campaign ({len(RAW_LEVELS)} levels / {len(BIOME_META)} chapters) ===")

    for raw in RAW_LEVELS:
        lvl_id = int(raw["id"])
        grid = list(raw["grid"])
        party = list(raw["party"])
        spawns_raw = dict(raw.get("spawns") or {})
        skill_pp_raw = dict(raw.get("skill_pp") or {})
        spawns_arg = {str(k): (int(v[0]), int(v[1])) for k, v in spawns_raw.items()} if spawns_raw else None
        skill_pp_arg = {str(k): int(v) for k, v in skill_pp_raw.items()} if skill_pp_raw else None
        biome_id = str(raw["biome"])
        biome_info = BIOME_BY_ID[biome_id]

        # Grid shape sanity
        h = len(grid)
        w = len(grid[0]) if h > 0 else 0
        for row_idx, row in enumerate(grid):
            if len(row) != w:
                raise ValueError(f"Level {lvl_id} row {row_idx} width mismatch: {len(row)} != {w}")

        tl = time.perf_counter()
        multi = find_multiple_approaches(
            grid,
            party,
            max_states=150_000,
            alt_max_states=50_000,
            spawns=spawns_arg,
            skill_pp=skill_pp_arg,
        )
        elapsed = time.perf_counter() - tl

        if not multi["solved"]:
            raise RuntimeError(f"Level {lvl_id} ({raw['title_zh']}) is UNSOLVABLE!")

        base = multi["baseline"]
        solution: List[str] = list(base["solution"])
        rep = replay_and_verify(grid, party, solution, spawns=spawns_arg, skill_pp=skill_pp_arg)
        if not rep["solved"]:
            raise RuntimeError(f"Level {lvl_id} replay verification failed!")
        if rep["steps"] != base["steps"]:
            raise RuntimeError(f"Level {lvl_id} step mismatch: solver={base['steps']} replay={rep['steps']}")

        model = ChemistryModel(grid, party, spawns=spawns_arg, skill_pp=skill_pp_arg)
        crates_count = len(model.start_state[2])
        goals_count = len(model.goals)
        par_steps = compute_par_steps(int(rep["steps"]))

        # Compact, UI-ready approach summaries
        approaches_clean: List[Dict[str, Any]] = []
        for ap in multi["approaches"]:
            ap_reactions = sorted(set(ap.get("reactions_triggered", [])))
            all_discovered_reactions.update(ap_reactions)
            approaches_clean.append({
                "label": str(ap["label"]),
                "steps": int(ap["steps"]),
                "pushes": int(ap["pushes"]),
                "skill_casts": int(ap["skill_casts"]),
                "pokemon_used": list(ap["pokemon_used"]),
                "reactions_triggered": ap_reactions,
            })

        baseline_reactions = sorted(set(rep["reactions_triggered"]))
        all_baseline_reactions.update(baseline_reactions)
        all_discovered_reactions.update(baseline_reactions)
        approach_count = len(approaches_clean)
        if approach_count >= 2:
            multi_solution_ids.append(lvl_id)

        lvl_entry: Dict[str, Any] = {
            "id": lvl_id,
            "chapter": int(raw["chapter"]),
            "biome": biome_id,
            "biome_name_zh": str(biome_info["name_zh"]),
            "title_zh": str(raw["title_zh"]),
            "subtitle_zh": str(raw["subtitle_zh"]),
            "hint_text_zh": str(raw["hint_text_zh"]),
            "party": party,
            "spawns": {str(k): [int(v[0]), int(v[1])] for k, v in spawns_raw.items()},
            "skill_pp": {str(k): int(v) for k, v in skill_pp_raw.items()},
            "squad_mode": bool(spawns_raw),
            "pp_mode": bool(skill_pp_raw),
            "featured_reactions": list(raw["featured_reactions"]),
            "width": w,
            "height": h,
            "boulders": crates_count,
            "crates_count": crates_count,
            "goals_count": goals_count,
            "grid": grid,
            "optimal_steps": int(rep["steps"]),
            "optimal_pushes": int(rep["pushes"]),
            "optimal_skills": int(rep["skill_casts"]),
            "par_steps": par_steps,
            "solution": solution,
            "reactions_triggered": baseline_reactions,
            "pokemon_used": list(rep["pokemon_used"]),
            "approach_count": approach_count,
            "multi_solution": approach_count >= 2,
            "approaches": approaches_clean,
        }
        built_levels.append(lvl_entry)

        tags = []
        if spawns_raw:
            tags.append("CO-OP")
        if skill_pp_raw:
            tags.append("PP")
        if approach_count >= 2:
            tags.append(f"MULTI x{approach_count}")
        tag_str = f" [{' | '.join(tags)}]" if tags else ""
        print(
            f"  [PASS] L{lvl_id:02d} Ch{raw['chapter']:02d} {raw['title_zh']:<8s} "
            f"| {w}x{h} | opt={rep['steps']:2d} par={par_steps:2d} push={rep['pushes']:2d} skill={rep['skill_casts']:2d} "
            f"| {elapsed:.2f}s{tag_str} | rx={baseline_reactions}"
        )

    missing_baseline = sorted(set(ALL_REACTION_TAGS) - all_baseline_reactions)
    missing_all = sorted(set(ALL_REACTION_TAGS) - all_discovered_reactions)
    print("-" * 78)
    print(f"Total levels verified : {len(built_levels)} / {len(RAW_LEVELS)} in {time.perf_counter() - t0:.2f}s")
    print(f"Multi-solution levels : {len(multi_solution_ids)} -> {multi_solution_ids}")
    print(f"Baseline reactions    : {len(all_baseline_reactions)} / {len(ALL_REACTION_TAGS)} (missing: {missing_baseline})")
    print(f"All approach reactions: {len(all_discovered_reactions)} / {len(ALL_REACTION_TAGS)} (missing: {missing_all})")

    if missing_baseline:
        raise RuntimeError(f"Missing reactions in baseline optimal solutions: {missing_baseline}")
    if missing_all:
        raise RuntimeError(f"Missing reactions across all approaches: {missing_all}")

    payload: Dict[str, Any] = {
        "version": 3,
        "engine": "pokemon_tactical_chemistry_v3",
        "total_levels": len(built_levels),
        "total_chapters": len(BIOME_META),
        "multi_solution_count": len(multi_solution_ids),
        "all_reactions_covered": sorted(all_discovered_reactions),
        "reaction_meta": REACTION_META,
        "biomes": BIOME_META,
        "levels": built_levels,
    }

    if verify_only:
        if output_path.exists():
            existing = json.loads(output_path.read_text(encoding="utf-8"))
            if existing.get("version") != 3 or existing.get("total_levels") != len(built_levels):
                raise RuntimeError(f"{output_path} is out of date (version={existing.get('version')}, total={existing.get('total_levels')})")
        print(f"[VERIFY ONLY] All {len(built_levels)} levels & {len(ALL_REACTION_TAGS)} chemistry/tactical reactions verified 100%!")
    else:
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"[EXPORTED] Wrote V3.0 campaign -> {output_path} ({output_path.stat().st_size:,} bytes)")

    return payload


def main() -> int:
    parser = argparse.ArgumentParser(description="Build & verify Pokemon Chemistry Sokoban V2.0 30-level campaign")
    parser.add_argument("--verify", action="store_true", help="Verify levels without writing output")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT, help="Output levels.json path")
    args = parser.parse_args()
    build_and_verify_campaign(args.output, verify_only=args.verify)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
