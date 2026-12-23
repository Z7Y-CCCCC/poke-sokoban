class_name GameMain
extends Control

## Main Game Orchestrator & GBA/NDS Pokemon-Style UI Controller (V3.0)
## Pokemon Tactical Chemistry & Squad Co-op Adventure: 12 Chapters / 40 Levels,
## 10 Playable Partners with Active Elemental & Tactical Skills, 16-Emotion
## Expressive PMDCollab Dialog, 34-Reaction Codex, Squad Co-op & PP HUD,
## Multi-Solution Victory Showcase, and Full QA Automation Hooks.

enum Screen {
	TITLE,
	STAGE_SELECT,
	GAMEPLAY,
}

const LEVELS_PATH: String = "res://data/levels.json"
const HOLD_INITIAL_DELAY: float = 0.18
const TURN_TO_WALK_DELAY: float = 0.16
const HOLD_REPEAT_INTERVAL: float = 0.13

# Authentic Sunlit Pokemon Light UI Color System
const UI_SURFACE_WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const UI_SURFACE_IVORY: Color = Color(0.955, 0.968, 0.986, 1.0)
const UI_SURFACE_PILL: Color = Color(0.925, 0.948, 0.978, 1.0)
const UI_POKE_RED: Color = Color(0.86, 0.16, 0.16, 1.0)
const UI_POKE_RED_HOVER: Color = Color(0.78, 0.12, 0.12, 1.0)
const UI_POKE_RED_BORDER: Color = Color(0.68, 0.10, 0.10, 1.0)
const UI_TRAINER_BLUE: Color = Color(0.14, 0.45, 0.89, 1.0)
const UI_TRAINER_BLUE_HOVER: Color = Color(0.10, 0.37, 0.78, 1.0)
const UI_TRAINER_BLUE_BORDER: Color = Color(0.08, 0.30, 0.66, 1.0)
const UI_CENTER_GREEN: Color = Color(0.11, 0.65, 0.34, 1.0)
const UI_CENTER_GREEN_HOVER: Color = Color(0.08, 0.56, 0.28, 1.0)
const UI_CENTER_GREEN_BORDER: Color = Color(0.07, 0.46, 0.22, 1.0)
const UI_PIKA_GOLD_BG: Color = Color(1.0, 0.98, 0.90, 1.0)
const UI_PIKA_GOLD_BORDER: Color = Color(0.93, 0.65, 0.06, 1.0)
const UI_INK_PRIMARY: Color = Color(0.11, 0.14, 0.21, 1.0)
const UI_INK_SECONDARY: Color = Color(0.32, 0.37, 0.46, 1.0)
const UI_INK_MUTED: Color = Color(0.45, 0.50, 0.58, 1.0)
const UI_BORDER_CRISP: Color = Color(0.79, 0.84, 0.90, 1.0)
const UI_BORDER_DIALOG: Color = Color(0.20, 0.31, 0.48, 1.0)
const UI_SHADOW_SOFT: Color = Color(0.10, 0.18, 0.32, 0.12)

const TYPE_BADGE_COLORS: Dictionary = {
	"电": Color(0.84, 0.58, 0.03, 1.0),
	"火": Color(0.88, 0.34, 0.14, 1.0),
	"草": Color(0.18, 0.62, 0.28, 1.0),
	"水": Color(0.14, 0.48, 0.88, 1.0),
	"一般": Color(0.52, 0.50, 0.43, 1.0),
	"格斗": Color(0.76, 0.22, 0.18, 1.0),
	"幽灵": Color(0.44, 0.28, 0.68, 1.0),
	"钢": Color(0.34, 0.46, 0.58, 1.0),
	"超能": Color(0.82, 0.26, 0.52, 1.0),
	"冰": Color(0.10, 0.58, 0.76, 1.0),
}

const BIOME_META: Dictionary = {
	"viridian_forest": {
		"chapter": 1,
		"name_zh": "常磐森林",
		"tag_zh": "藤鞭牵引 · 浮木渡溪",
		"tip_zh": "机制提示：妙蛙种子藤鞭可隔空拉回死角箱子，木箱入水化作浮木桥！",
		"top": Color(0.895, 0.968, 0.918, 1.0),
		"bottom": Color(0.815, 0.935, 0.858, 1.0),
		"accent": Color(0.13, 0.58, 0.30, 1.0),
		"badge": Color(0.14, 0.56, 0.30, 1.0),
		"icon": "assets/items/oran-berry.png",
	},
	"mt_moon": {
		"chapter": 2,
		"name_zh": "华蓝水洞",
		"tag_zh": "水路导电 · 水枪造洼",
		"tip_zh": "机制提示：十万伏特沿连通水面链式导电，水枪可造最多3格导电水洼！",
		"top": Color(0.895, 0.956, 0.996, 1.0),
		"bottom": Color(0.808, 0.908, 0.982, 1.0),
		"accent": Color(0.12, 0.46, 0.85, 1.0),
		"badge": Color(0.14, 0.48, 0.86, 1.0),
		"icon": "assets/items/great-ball.png",
	},
	"vermilion_ember": {
		"chapter": 3,
		"name_zh": "枯叶火窟",
		"tag_zh": "荆棘链燃 · 移动火炬",
		"tip_zh": "机制提示：火焰可连锁烧荆棘、点圣火、燃木箱成火炬，水枪可熄熔岩！",
		"top": Color(0.992, 0.945, 0.908, 1.0),
		"bottom": Color(0.975, 0.890, 0.830, 1.0),
		"accent": Color(0.84, 0.33, 0.14, 1.0),
		"badge": Color(0.85, 0.34, 0.15, 1.0),
		"icon": "assets/items/sitrus-berry.png",
	},
	"seafoam_ice": {
		"chapter": 4,
		"name_zh": "双子冰窟",
		"tag_zh": "熔冰刹车 · 冰桥冷岩",
		"tip_zh": "机制提示：火焰可融1格冰面制动，冰块入水成桥、入熔岩化平地！",
		"top": Color(0.898, 0.976, 0.992, 1.0),
		"bottom": Color(0.810, 0.938, 0.975, 1.0),
		"accent": Color(0.08, 0.54, 0.72, 1.0),
		"badge": Color(0.09, 0.55, 0.74, 1.0),
		"icon": "assets/items/ice-stone.png",
	},
	"violet_wind": {
		"chapter": 5,
		"name_zh": "桔梗风塔",
		"tag_zh": "四向风场 · 重铁挡风",
		"tip_zh": "机制提示：腕力专属金属重箱抗风挡道，还能充当十万伏特金属导线！",
		"top": Color(0.898, 0.974, 0.964, 1.0),
		"bottom": Color(0.812, 0.940, 0.925, 1.0),
		"accent": Color(0.10, 0.56, 0.52, 1.0),
		"badge": Color(0.11, 0.56, 0.52, 1.0),
		"icon": "assets/items/hard-stone.png",
	},
	"goldenrod_prism": {
		"chapter": 6,
		"name_zh": "满金棱镜馆",
		"tag_zh": "元素棱镜 · 四向分光",
		"tip_zh": "机制提示：雷电、火焰、水枪命中元素棱镜将向四向分光远程触发机关！",
		"top": Color(0.995, 0.974, 0.898, 1.0),
		"bottom": Color(0.974, 0.934, 0.812, 1.0),
		"accent": Color(0.78, 0.52, 0.05, 1.0),
		"badge": Color(0.80, 0.54, 0.06, 1.0),
		"icon": "assets/items/star-piece.png",
	},
	"saffron_psychic": {
		"chapter": 7,
		"name_zh": "金黄格斗馆",
		"tag_zh": "怪力双推 · 双传送阵",
		"tip_zh": "机制提示：腕力按Space可双箱齐推或单箱击飞2格，双传送阵互通！",
		"top": Color(0.956, 0.920, 0.992, 1.0),
		"bottom": Color(0.908, 0.855, 0.974, 1.0),
		"accent": Color(0.56, 0.24, 0.78, 1.0),
		"badge": Color(0.56, 0.25, 0.76, 1.0),
		"icon": "assets/items/master-ball.png",
	},
	"fuchsia_fortress": {
		"chapter": 8,
		"name_zh": "浅红机关城",
		"tag_zh": "三色闸门 · 多解破局",
		"tip_zh": "机制提示：压感门、电磁门、火焰门三重交织，巧用元素连携破局！",
		"top": Color(0.992, 0.925, 0.958, 1.0),
		"bottom": Color(0.970, 0.862, 0.915, 1.0),
		"accent": Color(0.78, 0.20, 0.48, 1.0),
		"badge": Color(0.78, 0.22, 0.50, 1.0),
		"icon": "assets/items/premier-ball.png",
	},
	"blackthorn_dragon": {
		"chapter": 9,
		"name_zh": "烟墨龙穴",
		"tag_zh": "冰火炼金 · 御风棱镜",
		"tip_zh": "机制提示：融冰导电、铁盾挡风、棱镜分光与多材质搭桥全面融合！",
		"top": Color(0.918, 0.932, 0.994, 1.0),
		"bottom": Color(0.852, 0.875, 0.975, 1.0),
		"accent": Color(0.28, 0.34, 0.76, 1.0),
		"badge": Color(0.30, 0.36, 0.76, 1.0),
		"icon": "assets/items/poke-ball.png",
	},
	"victory_road": {
		"chapter": 10,
		"name_zh": "冠军之路",
		"tag_zh": "全员集结 · 终极炼金",
		"tip_zh": "机制提示：6位搭档全员出战！自由切换技能与化学反应征服冠军殿堂！",
		"top": Color(0.995, 0.955, 0.908, 1.0),
		"bottom": Color(0.978, 0.900, 0.818, 1.0),
		"accent": Color(0.84, 0.20, 0.16, 1.0),
		"badge": Color(0.84, 0.18, 0.16, 1.0),
		"icon": "assets/items/ultra-ball.png",
	},
	"twinleaf_coop": {
		"chapter": 11,
		"name_zh": "双子协战塔",
		"tag_zh": "实景协战 · 新精灵战术",
		"tip_zh": "机制提示：多只宝可梦同场实景协战！切换控制权时队友留守原地，可踩压板、挡滑箱、互相拉扯翻越！",
		"top": Color(0.908, 0.960, 0.996, 1.0),
		"bottom": Color(0.830, 0.916, 0.982, 1.0),
		"accent": Color(0.14, 0.45, 0.86, 1.0),
		"badge": Color(0.14, 0.46, 0.86, 1.0),
		"icon": "assets/items/premier-ball.png",
	},
	"mt_silver_master": {
		"chapter": 12,
		"name_zh": "白银大师秘境",
		"tag_zh": "PP精算 · 薄冰跳坎 · 相位门",
		"tip_zh": "机制提示：有限PP需吃橙橙果补给！薄冰离开即塌成水、单向跳坎不可回头、每步翻转奇偶相位门！",
		"top": Color(0.942, 0.960, 0.984, 1.0),
		"bottom": Color(0.880, 0.912, 0.954, 1.0),
		"accent": Color(0.24, 0.34, 0.52, 1.0),
		"badge": Color(0.25, 0.35, 0.54, 1.0),
		"icon": "assets/items/master-ball.png",
	},
}

const EMOTION_FRAME_COLORS: Dictionary = {
	"Normal": Color(0.56, 0.80, 0.98, 1.0),
	"Happy": Color(0.42, 0.94, 0.62, 1.0),
	"Joyous": Color(1.0, 0.88, 0.28, 1.0),
	"Inspired": Color(0.46, 0.96, 0.92, 1.0),
	"Determined": Color(1.0, 0.68, 0.26, 1.0),
	"Worried": Color(0.96, 0.56, 0.34, 1.0),
	"Surprised": Color(0.98, 0.84, 0.36, 1.0),
	"Stunned": Color(0.94, 0.48, 0.78, 1.0),
	"Dizzy": Color(0.76, 0.58, 0.98, 1.0),
	"Sigh": Color(0.56, 0.68, 0.84, 1.0),
	"Angry": Color(0.98, 0.32, 0.28, 1.0),
	"Pain": Color(0.96, 0.36, 0.36, 1.0),
	"Sad": Color(0.46, 0.64, 0.94, 1.0),
	"Crying": Color(0.36, 0.58, 0.98, 1.0),
	"Shouting": Color(1.0, 0.50, 0.20, 1.0),
	"Teary-Eyed": Color(0.62, 0.72, 0.96, 1.0),
}

const DIR_NAMES_ZH: Dictionary = {
	Vector2i(0, -1): "上 (↑)",
	Vector2i(0, 1): "下 (↓)",
	Vector2i(-1, 0): "左 (←)",
	Vector2i(1, 0): "右 (→)",
}

const REACTION_COLORS: Dictionary = {
	"electric_water_circuit": Color(0.98, 0.84, 0.24, 1.0),
	"electric_metal_circuit": Color(0.96, 0.78, 0.36, 1.0),
	"electric_direct": Color(1.0, 0.88, 0.28, 1.0),
	"prism_refraction": Color(0.86, 0.56, 1.0, 1.0),
	"wood_bridge": Color(0.76, 0.58, 0.34, 1.0),
	"ice_bridge": Color(0.46, 0.88, 1.0, 1.0),
	"ice_melts_to_water": Color(0.44, 0.80, 0.98, 1.0),
	"ice_cools_lava": Color(0.54, 0.84, 0.96, 1.0),
	"fire_brake_ice": Color(0.98, 0.56, 0.30, 1.0),
	"ignited_torch": Color(1.0, 0.48, 0.22, 1.0),
	"thorn_chain_burn": Color(0.98, 0.42, 0.24, 1.0),
	"brazier_lit": Color(1.0, 0.62, 0.22, 1.0),
	"wind_metal_shield": Color(0.56, 0.88, 0.84, 1.0),
	"vine_pull": Color(0.44, 0.88, 0.54, 1.0),
	"eevee_vault": Color(0.94, 0.72, 0.42, 1.0),
	"machop_double_shove": Color(0.76, 0.82, 0.92, 1.0),
	"machop_power_launch": Color(0.84, 0.88, 0.98, 1.0),
	"machop_heavy_push": Color(0.68, 0.78, 0.88, 1.0),
	"squirtle_puddle": Color(0.36, 0.76, 1.0, 1.0),
	"squirtle_cool_lava": Color(0.42, 0.82, 0.98, 1.0),
	"squirtle_surf": Color(0.34, 0.74, 0.98, 1.0),
	"squirtle_extinguish": Color(0.48, 0.84, 1.0, 1.0),
	"gengar_shadow_phase": Color(0.64, 0.44, 0.98, 1.0),
	"lucario_aura_push": Color(0.32, 0.64, 1.0, 1.0),
	"mew_telekinetic_swap": Color(0.98, 0.52, 0.78, 1.0),
	"glaceon_ice_beam": Color(0.36, 0.88, 1.0, 1.0),
	"teammate_plate": Color(0.44, 0.92, 0.66, 1.0),
	"teammate_bumper": Color(0.98, 0.82, 0.36, 1.0),
	"vine_pull_teammate": Color(0.40, 0.90, 0.56, 1.0),
	"eevee_vault_teammate": Color(0.96, 0.76, 0.44, 1.0),
	"thin_ice_crack": Color(0.54, 0.84, 0.98, 1.0),
	"ledge_hop": Color(0.74, 0.88, 0.54, 1.0),
	"phase_gate_sync": Color(0.88, 0.54, 0.98, 1.0),
	"berry_pp_refill": Color(0.46, 0.94, 0.74, 1.0),
}

const REACTION_FLAVOR_ZH: Dictionary = {
	"electric_water_circuit": "水路导电成功！十万伏特沿水面一路传向远处线圈！",
	"electric_metal_circuit": "金属导电成功！电流借重铁箱精准击活雷电线圈！",
	"electric_direct": "直击雷柱！十万伏特一发贯通雷电线圈！",
	"prism_refraction": "棱镜分光触发！元素能量向四面八方折射扩散！",
	"wood_bridge": "浮木造桥！木箱稳稳落水铺成了通行木桥！",
	"ice_bridge": "寒冰冻水！冰块瞬间将深水冻结成滑冰桥面！",
	"ice_melts_to_water": "融冰生水！火焰把冰块融化成可导电的水洼啦！",
	"ice_cools_lava": "冰镇熔岩！滚烫岩浆遇冰瞬间凝固为安全平地！",
	"fire_brake_ice": "熔冰制动！火焰融出 1 格防滑落脚点，完美刹车！",
	"ignited_torch": "移动火炬点亮！燃烧木箱现在能一路引燃周围机关！",
	"thorn_chain_burn": "荆棘链燃！熊熊火焰沿干枯荆棘瞬间连锁清空！",
	"brazier_lit": "圣火点亮！烈焰台熊熊燃烧，唤醒了火焰机关！",
	"wind_metal_shield": "铁盾挡风！沉重金属箱纹丝不动，牢牢拦住强风！",
	"vine_pull": "藤鞭牵引成功！轻巧地把远处箱子拉了回来！",
	"eevee_vault": "电光闪跃！伊布凌空翻越障碍稳稳落地！",
	"machop_double_shove": "怪力双推！腕力一气呵成同时推进了两只箱子！",
	"machop_power_launch": "劲力击飞！腕力蓄力爆发将箱子精准推飞两格！",
	"machop_heavy_push": "重铁推力！唯有腕力的怪力能撼动沉重金属箱！",
	"squirtle_puddle": "水枪造洼！空地上溅起一汪可导电的新水洼！",
	"squirtle_cool_lava": "水枪熄岩！滋啦一声，熔岩被彻底冷却为平地！",
	"squirtle_surf": "冲浪涉水！杰尼龟在深水区轻松自如地游行！",
	"squirtle_extinguish": "水枪灭火！燃烧中的火炬木箱被安全扑灭了！",
	"gengar_shadow_phase": "暗影穿行！耿鬼潜入影中瞬间穿透障碍绕至对面！",
	"lucario_aura_push": "波导冲击！路卡利欧隔空发射波导弹精准推箱！",
	"mew_telekinetic_swap": "念力互换！梦幻展开超能空间，瞬间交换彼此站位！",
	"glaceon_ice_beam": "急冻光线！冰伊布的寒冰射线冻结并重塑了前方地形！",
	"teammate_plate": "队友压板协战！留守队友稳稳踩住压感开关，大门洞开！",
	"teammate_bumper": "队友肉盾急停！留守队友精准挡停了滑行中的目标！",
	"vine_pull_teammate": "藤鞭拉队友！妙蛙种子隔空将队友稳稳拉回身前！",
	"eevee_vault_teammate": "闪跃队友！伊布借队友身位凌空跃过，绝妙协战配合！",
	"thin_ice_crack": "薄冰崩塌！咔嚓一声，身后的脆裂薄冰塌陷成了深水！",
	"ledge_hop": "跳坎跃下！轻巧跃过单向土坎，注意无法原路折返哦！",
	"phase_gate_sync": "相位同步！精准踩准奇偶步数节拍穿过相位闸门！",
	"berry_pp_refill": "享用橙橙果！技能 PP +1，活力满满再出发！",
}

const FAIL_REASON_ZH: Dictionary = {
	"heavy_metal_requires_machop": "金属重箱太沉了！切换【腕力】上场或用【路卡利欧】波导弹才能推动它！",
	"water_requires_squirtle": "前方是深水区！切换【杰尼龟】冲浪涉水，或推木箱/冰块/急冻光线造桥！",
	"heavy_metal_cannot_pull": "金属重箱太重，藤鞭拉不动！试试派【腕力】或【路卡利欧】去推动它吧！",
	"no_coil_energized": "十万伏特未命中未通电的雷电线圈，调整朝向或借水面/重铁导电！",
	"no_fire_target": "喷射火焰射程内没有荆棘、木箱、冰块、薄冰、冰面、火盆或棱镜！",
	"no_water_target": "水枪方向没有熔岩、火炬、棱镜或可造水洼的空地！",
	"front_occupied": "面前紧贴着箱子或队友，腾开 1 格距离再用藤鞭牵引吧！",
	"front_blocked": "藤鞭拉回落点被障碍物挡住了，换个站位试试！",
	"line_blocked": "藤鞭路径被障碍挡住了，调整站位再出手！",
	"no_pull_target": "前方 2~3 格内没有可用藤鞭拉回的轻型箱子或队友！",
	"gate_closed": "闸门尚未开启，藤鞭无法穿过紧闭的机关门！",
	"nothing_to_vault": "电光一闪需要面前有箱子、队友、水面或熔岩才能借力翻越！",
	"landing_blocked": "翻越或穿行后的落脚点被挡住了，换个方向再试试！",
	"no_crate_ahead": "面前没有紧贴的箱子，贴近箱子再按 Space 使出怪力重推！",
	"double_shove_blocked": "两只箱子前方被挡住了，无法同时推进！",
	"launch_path_blocked": "击飞路径上有障碍，无法蓄力推飞 2 格！",
	"launch_landing_blocked": "前方第 2 格落点被挡住了，无法劲力击飞！",
	"cannot_switch_on_water": "杰尼龟正在水面冲浪，需先回到岸边才能切换搭档！",
	"not_in_party": "本关未编入该搭档，请使用右侧高亮出战的搭档！",
	"no_pp": "技能 PP 已耗尽！快去吃一颗橙橙果补给 PP，或切换其他队友吧！",
	"ledge_wrong_dir": "这是单向土坎，只能顺着箭头方向跃下，不能逆向爬上去！",
	"ledge_landing_blocked": "单向跳坎的落脚点被挡住了，先清理前方障碍吧！",
	"cannot_phase_void": "前方是虚空边界，暗影穿行无法穿出场地之外！",
	"nothing_to_phase": "暗影穿行需要面前有墙壁、紧闭闸门、箱子或队友才能穿透！",
	"no_crate_in_range": "波导弹射程（1~4格）内没有可隔空推动的箱子！",
	"no_swap_target": "念力互换射程（1~4格）内没有箱子或小队队友！",
	"swap_blocked": "彼此站位地形不兼容，无法完成念力互换！",
	"no_ice_target": "急冻光线射程内没有水面、薄冰、熔岩、燃烧火炬或元素棱镜！",
	"crate_blocked": "箱子前方被障碍物挡住了，换个方向推或施放技能试试！",
	"out_of_bounds": "已经到达场地边界啦，换个方向吧！",
}

# Core systems
var _save_manager: SaveManager = null
var _audio_manager: AudioManager = null
var _rules: LevelRules = null
var _board_renderer: BoardRenderer = null
var _showcase: ActionShowcase = null

# Data
var _biomes_data: Array = []
var _levels_data: Array = []
var _levels_by_id: Dictionary = {}
var _reaction_meta: Dictionary = {}
var _reaction_order: Array[String] = []
var _roster: Array = []

# Runtime state
var _current_screen: Screen = Screen.TITLE
var _current_pokemon_id: String = "0025"
var _current_level_id: int = 1
var _facing_dir: Vector2i = Vector2i.DOWN
var _victory_triggered: bool = false
var _pending_victory: bool = false
var _victory_seq: int = 0
var _victory_modal_open: bool = false
var _codex_open: bool = false
var _last_muted_bgm_state: bool = true
var _last_muted_sfx_state: bool = true
var _current_dialog_emotion: String = "Normal"

# Input buffer + hold-to-move auto-repeat
var _buffered_action: Dictionary = {} # {"kind": "move"|"skill", "dir": Vector2i}
var _held_dir: Vector2i = Vector2i.ZERO
var _hold_timer: float = 0.0
var _hold_repeating: bool = false

# Cached item icons
var _tex_star: Texture2D = null
var _tex_pokeball: Texture2D = null

# Screen containers
var _title_screen: Control = null
var _stage_select_screen: Control = null
var _gameplay_screen: Control = null
var _victory_overlay: Control = null
var _codex_overlay: Control = null

# Title Screen widgets
var _title_sub_lbl: Label = null
var _title_progress_lbl: Label = null
var _title_parade_stage: Control = null
var _title_parade_actors: Array[PokemonActor] = []
var _title_parade_meta: Array[Dictionary] = []
var _title_partner_hdr_lbl: Label = null
var _title_partner_cards: Dictionary = {}
var _title_partner_portraits: Dictionary = {}
var _title_start_btn: Button = null
var _title_stage_btn: Button = null
var _title_master_btn: Button = null
var _title_codex_btn: Button = null
var _title_bgm_btn: Button = null
var _title_sfx_btn: Button = null

# Stage Select widgets
var _stage_title_lbl: Label = null
var _stage_progress_lbl: Label = null
var _stage_progress_bar: ProgressBar = null
var _stage_master_btn: Button = null
var _stage_codex_btn: Button = null
var _stage_scroll: ScrollContainer = null
var _stage_scroll_tween: Tween = null
var _stage_biomes_vbox: VBoxContainer = null
var _chapter_bands: Dictionary = {} # chapter_num: int -> PanelContainer

# Gameplay widgets
var _game_backdrop: BiomeBackdrop = null
var _hud_biome_panel: PanelContainer = null
var _hud_biome_icon: TextureRect = null
var _hud_biome_lbl: Label = null
var _hud_level_title_lbl: Label = null
var _hud_steps_lbl: Label = null
var _hud_pushes_lbl: Label = null
var _hud_skills_lbl: Label = null
var _hud_par_lbl: Label = null
var _hud_goals_lbl: Label = null
var _hud_mech_pill: PanelContainer = null
var _hud_mech_lbl: Label = null
var _hud_phase_pill: PanelContainer = null
var _hud_phase_lbl: Label = null
var _hud_squad_pill: PanelContainer = null
var _hud_squad_lbl: Label = null
var _hud_skill_btn: Button = null
var _hud_mute_btn: Button = null
var _board_viewport: Control = null
var _board_frame: PanelContainer = null
var _party_header_lbl: Label = null
var _party_list_vbox: VBoxContainer = null
var _party_buttons: Dictionary = {} # pid -> widget refs dict

# Floating reaction toast
var _reaction_toast_panel: PanelContainer = null
var _reaction_toast_lbl: Label = null
var _toast_tween: Tween = null

# Bottom GBA Dialog widgets
var _dialog_portrait_frame: PanelContainer = null
var _dialog_portrait_rect: TextureRect = null
var _dialog_name_lbl: Label = null
var _dialog_type_panel: PanelContainer = null
var _dialog_type_lbl: Label = null
var _dialog_skill_panel: PanelContainer = null
var _dialog_skill_lbl: Label = null
var _dialog_text_lbl: Label = null

# Victory Modal widgets
var _victory_card: PanelContainer = null
var _victory_new_rec_badge: PanelContainer = null
var _victory_portrait_rect: TextureRect = null
var _victory_title_lbl: Label = null
var _victory_quote_lbl: Label = null
var _victory_star_rects: Array[TextureRect] = []
var _victory_stats_lbl: Label = null
var _victory_reactions_box: HBoxContainer = null
var _victory_multi_panel: PanelContainer = null
var _victory_multi_lbl: Label = null
var _victory_next_btn: Button = null
var _victory_tween: Tween = null

# Chemistry Codex widgets
var _codex_progress_lbl: Label = null
var _codex_progress_bar: ProgressBar = null
var _codex_grid: GridContainer = null
var _codex_tween: Tween = null


## Sunlit animated GBA/HGSS Pokemon sky + Kanto hills + meadow + Route 1 backdrop for Title Screen
class TitleBackdrop extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 10.0 or h <= 10.0:
			return

		# Bright sunny morning sky gradient
		var bands := 18
		var sky_h := h * 0.60
		var c_top := Color(0.26, 0.68, 0.96, 1.0)
		var c_mid := Color(0.56, 0.85, 0.99, 1.0)
		var c_hor := Color(0.88, 0.97, 0.99, 1.0)
		for i in range(bands):
			var f0 := float(i) / float(bands)
			var f1 := float(i + 1) / float(bands)
			var col := c_top.lerp(c_mid, f0 * 2.0) if f0 < 0.5 else c_mid.lerp(c_hor, (f0 - 0.5) * 2.0)
			draw_rect(Rect2(0.0, sky_h * f0, w, sky_h * (f1 - f0) + 1.0), col, true)

		# Subtle giant translucent white Poke Ball arc watermark in the morning sky
		var wm_center := Vector2(w * 0.16, h * 0.24)
		var wm_r := minf(w, h) * 0.24
		var wm_col := Color(1.0, 1.0, 1.0, 0.14)
		draw_arc(wm_center, wm_r, 0.0, TAU, 64, wm_col, 14.0, true)
		draw_arc(wm_center, wm_r * 0.30, 0.0, TAU, 36, wm_col, 12.0, true)
		draw_line(wm_center + Vector2(-wm_r, 0.0), wm_center + Vector2(-wm_r * 0.30, 0.0), wm_col, 12.0)
		draw_line(wm_center + Vector2(wm_r * 0.30, 0.0), wm_center + Vector2(wm_r, 0.0), wm_col, 12.0)

		# Glowing warm morning sun
		var sun_pos := Vector2(w * 0.84, h * 0.14)
		draw_circle(sun_pos, 82.0, Color(1.0, 0.97, 0.78, 0.18))
		draw_circle(sun_pos, 52.0, Color(1.0, 0.97, 0.80, 0.36))
		draw_circle(sun_pos, 29.0, Color(1.0, 0.99, 0.88, 0.92))

		# Fluffy pure-white drifting clouds
		for ci in range(6):
			var speed := 9.0 + float(ci % 3) * 5.0
			var cx := fmod(float(ci) * 255.0 + _t * speed, w + 240.0) - 120.0
			var cy := h * (0.07 + float(ci % 3) * 0.075)
			var cw := 96.0 + float(ci % 2) * 38.0
			draw_rect(Rect2(cx + 4.0, cy + 14.0, cw, 16.0), Color(0.86, 0.95, 0.99, 0.72), true)
			draw_rect(Rect2(cx, cy + 9.0, cw, 17.0), Color(1.0, 1.0, 1.0, 0.92), true)
			draw_rect(Rect2(cx + 16.0, cy, cw * 0.64, 16.0), Color(1.0, 1.0, 1.0, 0.96), true)
			draw_rect(Rect2(cx + 30.0, cy - 6.0, cw * 0.34, 12.0), Color(1.0, 1.0, 1.0, 0.96), true)

		# Distant sunlit sage-green Kanto hills
		var far_hills := PackedVector2Array([
			Vector2(0.0, h * 0.56),
			Vector2(w * 0.10, h * 0.43),
			Vector2(w * 0.24, h * 0.50),
			Vector2(w * 0.41, h * 0.39),
			Vector2(w * 0.58, h * 0.49),
			Vector2(w * 0.75, h * 0.40),
			Vector2(w * 0.90, h * 0.48),
			Vector2(w, h * 0.44),
			Vector2(w, h * 0.66),
			Vector2(0.0, h * 0.66),
		])
		draw_colored_polygon(far_hills, Color(0.49, 0.81, 0.58, 0.92))

		# Closer sunlit emerald rolling hills
		var near_hills := PackedVector2Array([
			Vector2(0.0, h * 0.56),
			Vector2(w * 0.16, h * 0.49),
			Vector2(w * 0.34, h * 0.54),
			Vector2(w * 0.54, h * 0.47),
			Vector2(w * 0.72, h * 0.53),
			Vector2(w * 0.88, h * 0.48),
			Vector2(w, h * 0.52),
			Vector2(w, h * 0.68),
			Vector2(0.0, h * 0.68),
		])
		draw_colored_polygon(near_hills, Color(0.35, 0.75, 0.42, 1.0))

		# Lush bright emerald meadow grass (all the way to bottom — zero dark strip!)
		draw_rect(Rect2(0.0, h * 0.54, w, h * 0.46), Color(0.30, 0.72, 0.37, 1.0), true)
		draw_rect(Rect2(0.0, h * 0.62, w, h * 0.38), Color(0.35, 0.77, 0.41, 1.0), true)
		draw_rect(Rect2(0.0, h * 0.76, w, h * 0.24), Color(0.39, 0.80, 0.44, 1.0), true)

		# Warm sandy cobblestone Route 1 road
		var road_y := h * 0.50
		var road_h := 72.0
		draw_rect(Rect2(0.0, road_y - 5.0, w, 5.0), Color(0.22, 0.58, 0.29, 1.0), true)
		draw_rect(Rect2(0.0, road_y, w, road_h), Color(0.93, 0.86, 0.67, 1.0), true)
		draw_rect(Rect2(0.0, road_y + 4.0, w, road_h - 8.0), Color(0.97, 0.92, 0.76, 1.0), true)
		draw_rect(Rect2(0.0, road_y + road_h, w, 6.0), Color(0.24, 0.60, 0.31, 1.0), true)

		var tile_w := 52.0
		var tx := 0.0
		while tx < w:
			draw_line(Vector2(tx, road_y + 5.0), Vector2(tx, road_y + road_h - 5.0), Color(0.84, 0.76, 0.56, 0.46), 1.0)
			tx += tile_w

		# Cheerful meadow flowers & sunlit grass accents
		for fi in range(20):
			var fx := fmod(float(fi) * 73.0 + 28.0, w - 24.0)
			var fy := h * 0.63 + fmod(float(fi) * 29.0, h * 0.11)
			var flower_col := Color(1.0, 0.98, 0.72, 0.92) if (fi % 2 == 0) else Color(1.0, 1.0, 1.0, 0.90)
			draw_rect(Rect2(fx, fy, 4.0, 4.0), flower_col, true)
			draw_rect(Rect2(fx + 1.0, fy + 1.0, 2.0, 2.0), Color(0.98, 0.78, 0.18, 0.95), true)

		# Gentle sunlit breeze sparkles in the morning sky
		for si in range(12):
			var phase := _t * 1.2 + float(si) * 1.17
			var sx := fmod(float(si) * 107.0 + sin(phase * 0.7) * 22.0, w)
			var sy := h * 0.10 + fmod(float(si) * 53.0 - _t * 8.0 + h, h * 0.38)
			var alpha := 0.25 + 0.35 * (0.5 + 0.5 * sin(phase * 2.0))
			draw_rect(Rect2(sx, sy, 3.0, 3.0), Color(1.0, 0.99, 0.85, alpha), true)


## Daylight pastel biome-themed gradient + Poke Ball watermark backdrop for Gameplay & Stage Select
class BiomeBackdrop extends Control:
	var top_color: Color = Color(0.94, 0.965, 0.992, 1.0)
	var bottom_color: Color = Color(0.90, 0.945, 0.988, 1.0)
	var accent_color: Color = Color(0.14, 0.45, 0.89, 1.0)

	func set_colors(top_c: Color, bot_c: Color, acc_c: Color) -> void:
		top_color = top_c
		bottom_color = bot_c
		accent_color = acc_c
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		var steps := 14
		for i in range(steps):
			var f0 := float(i) / float(steps)
			var f1 := float(i + 1) / float(steps)
			var col := top_color.lerp(bottom_color, f0)
			draw_rect(Rect2(0.0, h * f0, w, h * (f1 - f0) + 1.0), col, true)

		var grid_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.058)
		var spacing := 44.0
		var x := 0.0
		while x < w:
			draw_line(Vector2(x, 0.0), Vector2(x, h), grid_col, 1.0)
			x += spacing
		var y := 0.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), grid_col, 1.0)
			y += spacing

		# Giant ultra-subtle Poke Ball ring watermark in bottom-right corner
		var r_big := minf(w, h) * 0.34
		var c_big := Vector2(w - r_big * 0.42, h - r_big * 0.34)
		var wm_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.06)
		draw_arc(c_big, r_big, 0.0, TAU, 72, wm_col, 18.0, true)
		draw_arc(c_big, r_big * 0.30, 0.0, TAU, 36, wm_col, 14.0, true)
		draw_line(c_big + Vector2(-r_big, 0.0), c_big + Vector2(-r_big * 0.30, 0.0), wm_col, 14.0)
		draw_line(c_big + Vector2(r_big * 0.30, 0.0), c_big + Vector2(r_big, 0.0), wm_col, 14.0)


# =============================================================================
# LIFECYCLE
# =============================================================================

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_global_theme()

	_save_manager = SaveManager.new()
	_save_manager.load_save()

	_audio_manager = AudioManager.new()
	_audio_manager.name = "AudioManager"
	add_child(_audio_manager)
	_audio_manager.set_bgm_enabled(_save_manager.bgm_enabled)
	_audio_manager.set_sfx_enabled(_save_manager.sfx_enabled)

	_rules = LevelRules.new()
	_roster = PokemonActor.load_roster()
	_load_levels_json()

	_current_pokemon_id = _save_manager.selected_pokemon_id
	if PokemonActor.get_pokemon_info(_current_pokemon_id).is_empty() and _roster.size() > 0:
		_current_pokemon_id = str((_roster[0] as Dictionary).get("id", "0025"))

	_tex_star = _load_item_texture("assets/items/star-piece.png")
	_tex_pokeball = _load_item_texture("assets/items/poke-ball.png")

	# Build screens + Victory + Chemistry Codex + ActionShowcase
	_build_title_screen()
	_build_stage_select_screen()
	_build_gameplay_screen()
	_build_victory_overlay()
	_build_codex_overlay()

	_showcase = ActionShowcase.new()
	_showcase.name = "ActionShowcase"
	_showcase.visible = false
	_showcase.z_index = 200
	_showcase.z_as_relative = false
	_showcase.set_audio_manager(_audio_manager)
	_showcase.closed.connect(_on_showcase_closed)
	_showcase.pokemon_selected.connect(_on_showcase_pokemon_selected)
	add_child(_showcase)

	show_title()
	_audio_manager.play_bgm()


func _exit_tree() -> void:
	if _audio_manager != null:
		_audio_manager.stop_bgm()


func _apply_global_theme() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray([
		"Microsoft YaHei UI",
		"SimHei",
		"PingFang SC",
		"Noto Sans CJK SC",
		"Segoe UI",
		"Segoe UI Symbol",
		"sans-serif",
	])
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var ui_theme := Theme.new()
	ui_theme.default_font = font
	ui_theme.default_font_size = 15
	theme = ui_theme


func _load_levels_json() -> void:
	_biomes_data.clear()
	_levels_data.clear()
	_levels_by_id.clear()
	_reaction_meta.clear()
	_reaction_order.clear()

	var text: String = ""
	if FileAccess.file_exists(LEVELS_PATH):
		var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
		if f != null:
			text = f.get_as_text()
			f.close()
	else:
		var abs_path := ProjectSettings.globalize_path(LEVELS_PATH)
		if FileAccess.file_exists(abs_path):
			var f2 := FileAccess.open(abs_path, FileAccess.READ)
			if f2 != null:
				text = f2.get_as_text()
				f2.close()

	if text.is_empty():
		push_warning("GameMain: failed to load %s" % LEVELS_PATH)
		return

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return

	var root_dict: Dictionary = parsed as Dictionary
	var raw_biomes: Variant = root_dict.get("biomes", [])
	if raw_biomes is Array:
		_biomes_data = raw_biomes as Array
	var raw_levels: Variant = root_dict.get("levels", [])
	if raw_levels is Array:
		_levels_data = raw_levels as Array
		for lv_var in _levels_data:
			if lv_var is Dictionary:
				var lv: Dictionary = lv_var as Dictionary
				var lid: int = int(lv.get("id", 0))
				if lid > 0:
					_levels_by_id[lid] = lv

	var raw_rmeta: Variant = root_dict.get("reaction_meta", {})
	if raw_rmeta is Dictionary:
		_reaction_meta = raw_rmeta as Dictionary
		for rk_var in _reaction_meta.keys():
			_reaction_order.append(str(rk_var))
	var raw_covered: Variant = root_dict.get("all_reactions_covered", [])
	if raw_covered is Array and _reaction_order.is_empty():
		for rk_var in (raw_covered as Array):
			_reaction_order.append(str(rk_var))


# =============================================================================
# STYLEBOX & UI HELPERS
# =============================================================================

func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 8, pad_h: int = 10, pad_v: int = 6, with_shadow: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if with_shadow:
		sb.shadow_color = UI_SHADOW_SOFT
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
	return sb


func _make_top_band_box(bg: Color, border: Color, bw: int = 0, radius: int = 14, pad_h: int = 16, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _make_accent_card_box(bg: Color, accent: Color, radius: int = 10, pad_h: int = 8, pad_v: int = 5, with_shadow: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if with_shadow:
		sb.shadow_color = UI_SHADOW_SOFT
		sb.shadow_size = 5
		sb.shadow_offset = Vector2(0, 2)
	return sb


func _style_btn(btn: Button, bg: Color, hover_bg: Color, border: Color, font_col: Color = Color.WHITE, bw: int = 2, radius: int = 8, pad_h: int = 12, pad_v: int = 6) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var is_dark_text: bool = font_col.get_luminance() < 0.5
	var lip_col: Color = border.darkened(0.10)
	var top_border: Color = bg.lightened(0.24) if not is_dark_text else border
	var hover_border: Color = border.darkened(0.14) if is_dark_text else border.darkened(0.08)
	var pressed_bg: Color = bg.darkened(0.08) if is_dark_text else bg.darkened(0.14)
	var disabled_bg: Color = UI_SURFACE_PILL if is_dark_text else bg.lerp(Color(0.55, 0.58, 0.64), 0.55)
	var disabled_border: Color = UI_BORDER_CRISP

	var normal_sb := _make_box(bg, border, bw, radius, pad_h, pad_v, true)
	normal_sb.border_width_bottom = maxi(bw + 2, 4)
	normal_sb.border_color = lip_col
	normal_sb.border_width_top = 1 if bw <= 1 else bw

	var hover_sb := _make_box(hover_bg, hover_border, bw, radius, pad_h, pad_v, true)
	hover_sb.border_width_bottom = maxi(bw + 2, 4)
	hover_sb.border_color = top_border if not is_dark_text else hover_border

	var pressed_sb := _make_box(pressed_bg, lip_col, bw, radius, pad_h, pad_v, false)
	pressed_sb.border_width_bottom = maxi(1, bw)
	pressed_sb.content_margin_top = pad_v + 2
	pressed_sb.content_margin_bottom = maxi(1, pad_v - 1)

	var disabled_sb := _make_box(disabled_bg, disabled_border, 1, radius, pad_h, pad_v, false)
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col if is_dark_text else Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", font_col if is_dark_text else Color(1.0, 0.98, 0.90))
	btn.add_theme_color_override("font_disabled_color", UI_INK_MUTED if is_dark_text else Color(0.94, 0.96, 0.99, 0.88))


func _load_item_texture(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	var tex: Texture2D = PokemonActor.load_tex(rel_path)
	if tex != null:
		return tex
	var abs_path := ProjectSettings.globalize_path("res://" + rel_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _make_pixel_icon(tex: Texture2D, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = sz
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _get_reaction_name_zh(r_key: String) -> String:
	if _reaction_meta.has(r_key):
		var entry: Dictionary = _reaction_meta[r_key] as Dictionary
		return str(entry.get("name_zh", r_key))
	return r_key


func _get_reaction_color(r_key: String) -> Color:
	return REACTION_COLORS.get(r_key, Color(0.14, 0.45, 0.89, 1.0)) as Color


func _badge_color_for_white_text(col: Color) -> Color:
	var lum := col.get_luminance()
	if lum > 0.52:
		return col.darkened(clampf((lum - 0.36) * 0.95, 0.22, 0.48))
	return col


func _get_total_reaction_count() -> int:
	if not _reaction_order.is_empty():
		return _reaction_order.size()
	return SaveManager.TOTAL_REACTION_COUNT


func _get_type_color(type_zh: String) -> Color:
	return TYPE_BADGE_COLORS.get(type_zh, UI_TRAINER_BLUE) as Color


func _make_type_pill(type_zh: String, font_sz: int = 10) -> PanelContainer:
	var col := _get_type_color(type_zh)
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _make_box(col, col.darkened(0.15), 1, 5, 5, 1))
	var lbl := Label.new()
	lbl.text = (type_zh + "系") if not type_zh.is_empty() else "伙伴"
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	return pill


func _get_pokemon_roster_slot(pid: String) -> int:
	for i in range(_roster.size()):
		if str((_roster[i] as Dictionary).get("id", "")) == pid:
			return i + 1
	return 1


# =============================================================================
# SCREEN A: TITLE SCREEN (10-POKEMON STAGGERED PARADE & V3 TACTICAL ROSTER)
# =============================================================================

func _build_title_screen() -> void:
	_title_screen = Control.new()
	_title_screen.name = "TitleScreen"
	_title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title_screen)

	var backdrop := TitleBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_screen.add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_title_screen.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 9)
	margin.add_child(root_vbox)

	# --- TOP TITLE BANNER (Iconic Poke Ball Red + Pure White Split-Card Plaque) ---
	var banner_center := CenterContainer.new()
	banner_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(banner_center)

	var banner_outer := PanelContainer.new()
	var b_out_style := _make_box(UI_SURFACE_WHITE, UI_POKE_RED, 3, 16, 0, 0)
	b_out_style.shadow_color = Color(0.10, 0.18, 0.32, 0.18)
	b_out_style.shadow_size = 12
	b_out_style.shadow_offset = Vector2(0, 4)
	banner_outer.add_theme_stylebox_override("panel", b_out_style)
	banner_center.add_child(banner_outer)

	var banner_vbox := VBoxContainer.new()
	banner_vbox.add_theme_constant_override("separation", 0)
	banner_outer.add_child(banner_vbox)

	# Top Poke-Ball Red header strip with subtle white center line
	var red_strip := PanelContainer.new()
	red_strip.custom_minimum_size = Vector2(0, 14)
	red_strip.add_theme_stylebox_override("panel", _make_top_band_box(UI_POKE_RED, UI_POKE_RED, 0, 13, 0, 0))
	banner_vbox.add_child(red_strip)

	var equator_line := ColorRect.new()
	equator_line.custom_minimum_size = Vector2(0, 3)
	equator_line.color = Color(0.95, 0.72, 0.14, 0.92)
	banner_vbox.add_child(equator_line)

	var banner_body := PanelContainer.new()
	var body_sb := StyleBoxFlat.new()
	body_sb.bg_color = UI_SURFACE_WHITE
	body_sb.corner_radius_bottom_left = 13
	body_sb.corner_radius_bottom_right = 13
	body_sb.content_margin_left = 26
	body_sb.content_margin_right = 26
	body_sb.content_margin_top = 8
	body_sb.content_margin_bottom = 10
	banner_body.add_theme_stylebox_override("panel", body_sb)
	banner_vbox.add_child(banner_body)

	var banner_hbox := HBoxContainer.new()
	banner_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_hbox.add_theme_constant_override("separation", 16)
	banner_body.add_child(banner_hbox)

	if _tex_pokeball != null:
		banner_hbox.add_child(_make_pixel_icon(_tex_pokeball, Vector2(40, 40)))

	var title_stack := VBoxContainer.new()
	title_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	title_stack.add_theme_constant_override("separation", 3)
	banner_hbox.add_child(title_stack)

	var title_lbl := Label.new()
	title_lbl.text = "宝可梦：元素化学协战大冒险"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	title_stack.add_child(title_lbl)

	_title_sub_lbl = Label.new()
	_title_sub_lbl.text = "%d大区域 · %d关 · %d位搭档实景协战" % [
		maxi(1, _biomes_data.size()),
		maxi(1, _levels_data.size()),
		maxi(1, _roster.size()),
	]
	_title_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_sub_lbl.add_theme_font_size_override("font_size", 13)
	_title_sub_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
	title_stack.add_child(_title_sub_lbl)

	var stats_pill_wrap := CenterContainer.new()
	title_stack.add_child(stats_pill_wrap)

	var stats_pill := PanelContainer.new()
	stats_pill.add_theme_stylebox_override("panel", _make_box(Color(0.925, 0.958, 0.995), Color(0.74, 0.84, 0.95), 1, 9, 14, 3))
	stats_pill_wrap.add_child(stats_pill)

	_title_progress_lbl = Label.new()
	_title_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_progress_lbl.add_theme_font_size_override("font_size", 12)
	_title_progress_lbl.add_theme_color_override("font_color", UI_TRAINER_BLUE)
	stats_pill.add_child(_title_progress_lbl)

	if _tex_pokeball != null:
		banner_hbox.add_child(_make_pixel_icon(_tex_pokeball, Vector2(40, 40)))

	# --- LIVE 10-POKEMON STAGGERED PARADE STAGE ---
	_title_parade_stage = Control.new()
	_title_parade_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_parade_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_title_parade_stage.custom_minimum_size = Vector2(0, 160)
	_title_parade_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(_title_parade_stage)
	_title_parade_stage.resized.connect(_layout_title_parade)
	_setup_title_parade_actors()

	# --- QUICK PARTNER SELECTOR GRID (2 ROWS x 5 COLS FOR 10 POKEMON) ---
	var partner_panel := PanelContainer.new()
	partner_panel.add_theme_stylebox_override("panel", _make_box(Color(1.0, 1.0, 1.0, 0.95), UI_BORDER_CRISP, 2, 13, 12, 8, true))
	root_vbox.add_child(partner_panel)

	var p_vbox := VBoxContainer.new()
	p_vbox.add_theme_constant_override("separation", 6)
	partner_panel.add_child(p_vbox)

	_title_partner_hdr_lbl = Label.new()
	_title_partner_hdr_lbl.text = "%d大元素搭档一览 · 按 Space 施放专属技能 · 关卡中按 1-9/0 或 Tab 切换出战搭档" % maxi(1, _roster.size())
	_title_partner_hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_partner_hdr_lbl.add_theme_font_size_override("font_size", 12)
	_title_partner_hdr_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
	p_vbox.add_child(_title_partner_hdr_lbl)

	var p_grid := GridContainer.new()
	p_grid.columns = 5
	p_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_grid.add_theme_constant_override("h_separation", 8)
	p_grid.add_theme_constant_override("v_separation", 6)
	p_vbox.add_child(p_grid)

	_title_partner_cards.clear()
	_title_partner_portraits.clear()
	for info_var in _roster:
		var info: Dictionary = info_var
		var pid: String = str(info.get("id", "0025"))
		var card := _create_title_partner_card(info)
		_title_partner_cards[pid] = card
		p_grid.add_child(card)

	# --- MAIN CTA BUTTONS (7 CRISP TACTILE POKEMON PILL BUTTONS) ---
	var cta_hbox := HBoxContainer.new()
	cta_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_hbox.add_theme_constant_override("separation", 8)
	root_vbox.add_child(cta_hbox)

	_title_start_btn = Button.new()
	_title_start_btn.text = "开始冒险 (第 1 关)"
	_title_start_btn.custom_minimum_size = Vector2(186, 44)
	_title_start_btn.add_theme_font_size_override("font_size", 15)
	_style_btn(_title_start_btn, UI_CENTER_GREEN, UI_CENTER_GREEN_HOVER, UI_CENTER_GREEN_BORDER, Color.WHITE, 2, 11, 14, 6)
	_title_start_btn.pressed.connect(_on_title_start_pressed)
	cta_hbox.add_child(_title_start_btn)

	_title_stage_btn = Button.new()
	_title_stage_btn.text = "选择关卡 (%d关)" % _levels_data.size()
	_title_stage_btn.custom_minimum_size = Vector2(150, 44)
	_title_stage_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(_title_stage_btn, UI_TRAINER_BLUE, UI_TRAINER_BLUE_HOVER, UI_TRAINER_BLUE_BORDER, Color.WHITE, 2, 11, 12, 6)
	_title_stage_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_confirm", 0.02)
		show_stage_select()
	)
	cta_hbox.add_child(_title_stage_btn)

	_title_master_btn = Button.new()
	_title_master_btn.text = "V3 协战大师篇"
	_title_master_btn.custom_minimum_size = Vector2(146, 44)
	_title_master_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(_title_master_btn, UI_POKE_RED, UI_POKE_RED_HOVER, UI_POKE_RED_BORDER, Color.WHITE, 2, 11, 12, 6)
	_title_master_btn.pressed.connect(_on_title_master_pressed)
	cta_hbox.add_child(_title_master_btn)

	var showcase_btn := Button.new()
	showcase_btn.text = "动作与16表情台"
	showcase_btn.custom_minimum_size = Vector2(148, 44)
	showcase_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(showcase_btn, Color(0.24, 0.36, 0.78), Color(0.19, 0.29, 0.68), Color(0.15, 0.23, 0.56), Color.WHITE, 2, 11, 12, 6)
	showcase_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_confirm", 0.04)
		open_showcase(_current_pokemon_id)
	)
	cta_hbox.add_child(showcase_btn)

	_title_codex_btn = Button.new()
	_title_codex_btn.text = "化学图鉴 (0/%d)" % _get_total_reaction_count()
	_title_codex_btn.custom_minimum_size = Vector2(154, 44)
	_title_codex_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(_title_codex_btn, Color(0.07, 0.54, 0.56), Color(0.05, 0.45, 0.48), Color(0.04, 0.36, 0.38), Color.WHITE, 2, 11, 12, 6)
	_title_codex_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_confirm", 0.03)
		open_codex()
	)
	cta_hbox.add_child(_title_codex_btn)

	_title_bgm_btn = Button.new()
	_title_bgm_btn.custom_minimum_size = Vector2(102, 44)
	_title_bgm_btn.add_theme_font_size_override("font_size", 13)
	_title_bgm_btn.pressed.connect(_toggle_bgm)
	cta_hbox.add_child(_title_bgm_btn)

	_title_sfx_btn = Button.new()
	_title_sfx_btn.custom_minimum_size = Vector2(102, 44)
	_title_sfx_btn.add_theme_font_size_override("font_size", 13)
	_title_sfx_btn.pressed.connect(_toggle_sfx)
	cta_hbox.add_child(_title_sfx_btn)


func _create_title_partner_card(info: Dictionary) -> PanelContainer:
	var pid: String = str(info.get("id", "0025"))
	var name_zh: String = str(info.get("name_zh", pid))
	var type_zh: String = str(info.get("type", ""))
	var skill_name_zh: String = str(info.get("skill_name_zh", "专属技能"))
	var skill_short_zh: String = str(info.get("skill_short_zh", type_zh + "系搭档"))
	var skill_desc_zh: String = str(info.get("skill_desc_zh", skill_short_zh))
	var type_col := _get_type_color(type_zh)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 64)
	card.tooltip_text = "%s (%s系) · %s：%s" % [name_zh, type_zh, skill_name_zh, skill_desc_zh]
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.set_meta("type_col", type_col)
	card.add_theme_stylebox_override("panel", _make_accent_card_box(UI_SURFACE_WHITE, type_col, 9, 7, 4))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 7)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hbox)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(44, 44)
	port_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_IVORY, type_col.lerp(UI_BORDER_CRISP, 0.35), 2, 7, 2, 2))
	hbox.add_child(port_frame)

	var port_rect := _make_pixel_icon(PokemonActor.get_portrait_texture(pid, "Normal"), Vector2(38, 38))
	port_frame.add_child(port_rect)
	_title_partner_portraits[pid] = port_rect

	var txt_vbox := VBoxContainer.new()
	txt_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	txt_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_vbox.add_theme_constant_override("separation", 1)
	txt_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(txt_vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 5)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_vbox.add_child(top_row)

	var n_lbl := Label.new()
	n_lbl.text = name_zh
	n_lbl.add_theme_font_size_override("font_size", 13)
	n_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(n_lbl)

	top_row.add_child(_make_type_pill(type_zh, 9))

	var sk_lbl := Label.new()
	sk_lbl.text = skill_name_zh
	sk_lbl.add_theme_font_size_override("font_size", 11)
	sk_lbl.add_theme_color_override("font_color", type_col.darkened(0.18))
	sk_lbl.clip_text = true
	sk_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_vbox.add_child(sk_lbl)

	var sh_lbl := Label.new()
	sh_lbl.text = skill_short_zh
	sh_lbl.add_theme_font_size_override("font_size", 10)
	sh_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
	sh_lbl.clip_text = true
	sh_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sh_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_vbox.add_child(sh_lbl)

	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			switch_pokemon(pid)
			_celebrate_parade_pokemon(pid)
	)
	return card


func _setup_title_parade_actors() -> void:
	_title_parade_actors.clear()
	_title_parade_meta.clear()

	var initial_dirs: Array[int] = [1, 2, 0, 7, 6, 3, 1, 0, 7, 2]
	var total_cnt: int = _roster.size()
	var back_count: int = int(ceil(float(total_cnt) / 2.0)) if total_cnt > 6 else total_cnt
	for i in range(total_cnt):
		var info: Dictionary = _roster[i]
		var pid: String = str(info.get("id", "0025"))
		var is_front_row: bool = total_cnt > 6 and i >= back_count
		var actor := PokemonActor.new()
		actor.z_index = 2 if is_front_row else 1
		_title_parade_stage.add_child(actor)
		var sprite_scale: float = (2.35 if is_front_row else 2.08) if total_cnt > 6 else 2.60
		actor.setup(pid, sprite_scale)
		var d8: int = initial_dirs[i % initial_dirs.size()]
		actor.set_facing_dir8(d8, false)
		actor.play_action("walk", 1, 1.0)
		_title_parade_actors.append(actor)
		_title_parade_meta.append({
			"id": pid,
			"slot_idx": i,
			"row_idx": 1 if is_front_row else 0,
			"phase": float(i) * 0.92,
			"dir_timer": 1.1 + float(i % 5) * 0.42,
			"hop_timer": 2.4 + float(i % 5) * 0.78,
			"dir8": d8,
			"hopping": false,
		})
	call_deferred("_layout_title_parade")


func _get_parade_base_pos(i: int, count: int, w: float, h: float) -> Vector2:
	if count <= 6:
		var pad_x := maxf(80.0, w * 0.08)
		var span := maxf(10.0, w - pad_x * 2.0)
		var frac := float(i) / float(maxi(1, count - 1))
		var base_x := pad_x + span * frac
		var base_y := h * (0.64 if (i % 2 == 0) else 0.74)
		return Vector2(base_x, base_y)

	var row0_cnt: int = int(ceil(float(count) / 2.0))
	var row1_cnt: int = count - row0_cnt
	if i < row0_cnt:
		var pad_x0 := maxf(90.0, w * 0.085)
		var span0 := maxf(10.0, w - pad_x0 * 2.0)
		var frac0 := float(i) / float(maxi(1, row0_cnt - 1))
		return Vector2(pad_x0 + span0 * frac0, h * 0.72)
	else:
		var col1: int = i - row0_cnt
		var pad_x1 := maxf(140.0, w * 0.135)
		var span1 := maxf(10.0, w - pad_x1 * 2.0)
		var frac1 := float(col1) / float(maxi(1, row1_cnt - 1))
		return Vector2(pad_x1 + span1 * frac1, h * 0.92)


func _layout_title_parade() -> void:
	if _title_parade_stage == null or _title_parade_actors.is_empty():
		return
	var w := _title_parade_stage.size.x
	var h := _title_parade_stage.size.y
	if w <= 20.0 or h <= 20.0:
		return
	var count := _title_parade_actors.size()
	for i in range(count):
		_title_parade_actors[i].position = _get_parade_base_pos(i, count, w, h)


func _update_title_parade(delta: float) -> void:
	if _title_screen == null or not _title_screen.visible:
		return
	if _title_parade_stage == null or _title_parade_actors.is_empty():
		return
	var w := _title_parade_stage.size.x
	var h := _title_parade_stage.size.y
	if w <= 20.0 or h <= 20.0:
		return

	var count := _title_parade_actors.size()
	var sway_amp_x: float = 16.0 if count > 6 else 24.0
	for i in range(count):
		var actor: PokemonActor = _title_parade_actors[i]
		var meta: Dictionary = _title_parade_meta[i]
		meta["phase"] = float(meta["phase"]) + delta
		var ph: float = float(meta["phase"])

		var base_pos := _get_parade_base_pos(i, count, w, h)
		var sway_x := sin(ph * 1.12) * sway_amp_x
		var sway_y := cos(ph * 2.05) * 4.0
		actor.position = Vector2(base_pos.x + sway_x, base_pos.y + sway_y)

		meta["dir_timer"] = float(meta["dir_timer"]) - delta
		if float(meta["dir_timer"]) <= 0.0:
			meta["dir_timer"] = 1.45 + float(i % 3) * 0.35
			var next_d8: int = posmod(int(meta["dir8"]) + 1, 8)
			meta["dir8"] = next_d8
			actor.set_facing_dir8(next_d8, true)

		meta["hop_timer"] = float(meta["hop_timer"]) - delta
		if float(meta["hop_timer"]) <= 0.0:
			if bool(meta["hopping"]):
				meta["hopping"] = false
				meta["hop_timer"] = 3.2 + float(i % 3) * 0.8
				actor.play_action("walk", 1, 1.0)
			else:
				meta["hopping"] = true
				meta["hop_timer"] = 0.85
				actor.play_action("victory", 1, 1.0)
				if str(meta["id"]) == _current_pokemon_id:
					actor.show_emote("note")


func _celebrate_parade_pokemon(pid: String) -> void:
	for i in range(_title_parade_meta.size()):
		var meta: Dictionary = _title_parade_meta[i]
		if str(meta["id"]) == pid:
			var actor: PokemonActor = _title_parade_actors[i]
			meta["hopping"] = true
			meta["hop_timer"] = 1.1
			meta["dir8"] = 0
			actor.set_facing_dir8(0, true)
			actor.play_action("victory", 1, 1.0)
			actor.show_emote("sparkle")
			break


func _refresh_title_screen() -> void:
	var total_stars := _save_manager.get_total_stars()
	var cleared_cnt := _save_manager.get_cleared_count()
	var total_lvls := _levels_data.size()
	var max_stars := total_lvls * 3
	var disc_cnt := _save_manager.get_discovered_reaction_count()
	var total_react := _get_total_reaction_count()

	if _title_sub_lbl != null:
		_title_sub_lbl.text = "%d大区域 · %d关 · %d位搭档实景协战" % [
			maxi(1, _biomes_data.size()),
			total_lvls,
			maxi(1, _roster.size()),
		]
	if _title_progress_lbl != null:
		_title_progress_lbl.text = "总星级 %d/%d  |  已通关 %d/%d  |  化学图鉴 %d/%d" % [
			total_stars,
			max_stars,
			cleared_cnt,
			total_lvls,
			disc_cnt,
			total_react,
		]
	if _title_partner_hdr_lbl != null:
		_title_partner_hdr_lbl.text = "%d大元素搭档一览 · 按 Space 施放专属技能 · 关卡中按 1-9/0 或 Tab 切换出战搭档" % maxi(1, _roster.size())
	if _title_stage_btn != null:
		_title_stage_btn.text = "选择关卡 (%d关)" % total_lvls
	if _title_codex_btn != null:
		_title_codex_btn.text = "化学图鉴 (%d/%d)" % [disc_cnt, total_react]

	if _title_start_btn != null:
		var next_id := _get_next_recommended_level_id()
		if cleared_cnt == 0:
			_title_start_btn.text = "开始冒险 (第 1 关)"
		elif cleared_cnt >= total_lvls:
			_title_start_btn.text = "再战大师秘境 (第 %d 关)" % total_lvls
		else:
			_title_start_btn.text = "继续冒险 (第 %d 关)" % next_id

	for pid_var in _title_partner_cards.keys():
		var pid: String = str(pid_var)
		var card: PanelContainer = _title_partner_cards[pid]
		var is_sel: bool = (pid == _current_pokemon_id)
		var type_col: Color = card.get_meta("type_col", UI_TRAINER_BLUE) as Color
		if is_sel:
			card.add_theme_stylebox_override("panel", _make_box(UI_PIKA_GOLD_BG, UI_PIKA_GOLD_BORDER, 3, 9, 7, 4, true))
		else:
			card.add_theme_stylebox_override("panel", _make_accent_card_box(UI_SURFACE_WHITE, type_col, 9, 7, 4))
		if _title_partner_portraits.has(pid):
			var p_rect: TextureRect = _title_partner_portraits[pid]
			p_rect.texture = PokemonActor.get_portrait_texture(pid, "Happy" if is_sel else "Normal")

	_refresh_audio_buttons()


func _on_title_start_pressed() -> void:
	_audio_manager.play_sfx("ui_confirm", 0.0)
	start_level(_get_next_recommended_level_id())


func _on_title_master_pressed() -> void:
	_audio_manager.play_sfx("ui_confirm", 0.04)
	if _levels_by_id.has(31):
		start_level(31)
		return
	if not _biomes_data.is_empty():
		var last_biome: Dictionary = _biomes_data[_biomes_data.size() - 1] as Dictionary
		var last_lvls: Array = last_biome.get("levels", []) as Array
		if not last_lvls.is_empty():
			start_level(int(last_lvls[0]))
			return
	start_level(maxi(1, _levels_data.size()))


func _get_next_recommended_level_id() -> int:
	for lv_var in _levels_data:
		var lv: Dictionary = lv_var
		var lid: int = int(lv.get("id", 1))
		var rec: Dictionary = _save_manager.get_level_record(lid)
		if rec.is_empty():
			return lid
	return maxi(1, _levels_data.size())


# =============================================================================
# SCREEN B: STAGE SELECT SCREEN (12 CHAPTERS / 40 LEVELS, 3-COL GRID BANDS)
# =============================================================================

func _build_stage_select_screen() -> void:
	_stage_select_screen = Control.new()
	_stage_select_screen.name = "StageSelectScreen"
	_stage_select_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_select_screen.visible = false
	add_child(_stage_select_screen)

	var bg := BiomeBackdrop.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.set_colors(Color(0.94, 0.965, 0.992, 1.0), Color(0.90, 0.945, 0.988, 1.0), UI_TRAINER_BLUE)
	_stage_select_screen.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_stage_select_screen.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# --- TOP POKE BALL RED POKEDEX HEADER BAR (Tactile Hardware Buttons, Zero Stark White Slabs) ---
	var header_panel := PanelContainer.new()
	header_panel.custom_minimum_size = Vector2(0, 58)
	var hdr_sb := _make_box(UI_POKE_RED, UI_POKE_RED_BORDER, 2, 12, 12, 7, true)
	hdr_sb.border_width_bottom = 4
	header_panel.add_theme_stylebox_override("panel", hdr_sb)
	root_vbox.add_child(header_panel)

	var hdr_hbox := HBoxContainer.new()
	hdr_hbox.add_theme_constant_override("separation", 10)
	header_panel.add_child(hdr_hbox)

	var back_btn := Button.new()
	back_btn.text = "返回标题"
	back_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(back_btn, Color(0.66, 0.11, 0.13), Color(0.56, 0.08, 0.10), Color(0.45, 0.06, 0.08), Color.WHITE, 2, 9, 13, 5)
	back_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_move", 0.0)
		show_title()
	)
	hdr_hbox.add_child(back_btn)

	if _tex_pokeball != null:
		var ball_badge := PanelContainer.new()
		ball_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ball_badge.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.98, 0.94), Color(0.60, 0.09, 0.11), 2, 14, 3, 3))
		ball_badge.add_child(_make_pixel_icon(_tex_pokeball, Vector2(22, 22)))
		hdr_hbox.add_child(ball_badge)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.text = "区域地图 · %d关战术协战大冒险" % maxi(1, _levels_data.size())
	_stage_title_lbl.add_theme_font_size_override("font_size", 17)
	_stage_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr_hbox.add_child(_stage_title_lbl)

	# Progress bar block inside subtle recessed ruby capsule
	var prog_wrap := PanelContainer.new()
	prog_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog_wrap.add_theme_stylebox_override("panel", _make_box(Color(0.68, 0.11, 0.13, 0.72), Color(0.98, 0.78, 0.72, 0.35), 1, 9, 10, 4))
	hdr_hbox.add_child(prog_wrap)

	var prog_hbox := HBoxContainer.new()
	prog_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_hbox.add_theme_constant_override("separation", 8)
	prog_wrap.add_child(prog_hbox)

	if _tex_star != null:
		prog_hbox.add_child(_make_pixel_icon(_tex_star, Vector2(20, 20)))

	_stage_progress_lbl = Label.new()
	_stage_progress_lbl.text = "总星级 0 / %d  |  已通关 0 / %d" % [_levels_data.size() * 3, _levels_data.size()]
	_stage_progress_lbl.add_theme_font_size_override("font_size", 12)
	_stage_progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	prog_hbox.add_child(_stage_progress_lbl)

	_stage_progress_bar = ProgressBar.new()
	_stage_progress_bar.custom_minimum_size = Vector2(120, 14)
	_stage_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stage_progress_bar.max_value = float(maxi(1, _levels_data.size() * 3))
	_stage_progress_bar.show_percentage = false
	_stage_progress_bar.add_theme_stylebox_override("background", _make_box(Color(0.46, 0.06, 0.08), Color(1.0, 0.88, 0.76, 0.55), 1, 7, 0, 0))
	_stage_progress_bar.add_theme_stylebox_override("fill", _make_box(Color(0.98, 0.80, 0.14), Color(1.0, 0.95, 0.62), 1, 6, 0, 0))
	prog_hbox.add_child(_stage_progress_bar)

	_stage_master_btn = Button.new()
	_stage_master_btn.text = "直达 V3 大师篇"
	_stage_master_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(_stage_master_btn, Color(0.98, 0.80, 0.16), Color(1.0, 0.86, 0.30), Color(0.74, 0.46, 0.04), Color(0.24, 0.13, 0.02), 2, 9, 12, 5)
	_stage_master_btn.pressed.connect(_scroll_to_master_chapter)
	hdr_hbox.add_child(_stage_master_btn)

	_stage_codex_btn = Button.new()
	_stage_codex_btn.text = "图鉴 (0/%d)" % _get_total_reaction_count()
	_stage_codex_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(_stage_codex_btn, Color(0.06, 0.54, 0.56), Color(0.08, 0.62, 0.64), Color(0.03, 0.36, 0.38), Color.WHITE, 2, 9, 12, 5)
	_stage_codex_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_confirm", 0.03)
		open_codex()
	)
	hdr_hbox.add_child(_stage_codex_btn)

	var showcase_btn := Button.new()
	showcase_btn.text = "动作表情台"
	showcase_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(showcase_btn, Color(0.16, 0.40, 0.84), Color(0.20, 0.48, 0.92), Color(0.10, 0.26, 0.60), Color.WHITE, 2, 9, 12, 5)
	showcase_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_confirm", 0.03)
		open_showcase(_current_pokemon_id)
	)
	hdr_hbox.add_child(showcase_btn)

	# --- CHAPTER BANDS SCROLLABLE CONTAINER ---
	_stage_scroll = ScrollContainer.new()
	_stage_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(_stage_scroll)

	_stage_biomes_vbox = VBoxContainer.new()
	_stage_biomes_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_biomes_vbox.add_theme_constant_override("separation", 11)
	_stage_scroll.add_child(_stage_biomes_vbox)


func _scroll_to_master_chapter() -> void:
	_audio_manager.play_sfx("ui_confirm", 0.03)
	if _stage_scroll == null or _chapter_bands.is_empty():
		return
	var target_band: Control = null
	if _chapter_bands.has(11):
		target_band = _chapter_bands[11] as Control
	else:
		var max_chap: int = -1
		for k_var in _chapter_bands.keys():
			var cnum: int = int(k_var)
			if cnum > max_chap:
				max_chap = cnum
				target_band = _chapter_bands[cnum] as Control
	if target_band == null or not is_instance_valid(target_band):
		return
	var target_y: int = maxi(0, int(target_band.position.y) - 6)
	if _stage_scroll_tween != null and _stage_scroll_tween.is_valid():
		_stage_scroll_tween.kill()
	_stage_scroll_tween = create_tween()
	_stage_scroll_tween.tween_property(_stage_scroll, "scroll_vertical", target_y, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _rebuild_stage_select_cards() -> void:
	if _stage_biomes_vbox == null:
		return
	for ch in _stage_biomes_vbox.get_children():
		ch.queue_free()
	_chapter_bands.clear()

	var total_stars := _save_manager.get_total_stars()
	var cleared_cnt := _save_manager.get_cleared_count()
	var total_lvls := _levels_data.size()
	var max_stars := total_lvls * 3
	var disc_cnt := _save_manager.get_discovered_reaction_count()
	var total_react := _get_total_reaction_count()

	if _stage_title_lbl != null:
		_stage_title_lbl.text = "区域地图 · %d关战术协战大冒险" % total_lvls
	if _stage_progress_lbl != null:
		_stage_progress_lbl.text = "总星级 %d / %d  |  已通关 %d / %d" % [total_stars, max_stars, cleared_cnt, total_lvls]
	if _stage_progress_bar != null:
		_stage_progress_bar.max_value = float(maxi(1, max_stars))
		_stage_progress_bar.value = float(total_stars)
	if _stage_codex_btn != null:
		_stage_codex_btn.text = "图鉴 (%d/%d)" % [disc_cnt, total_react]

	for b_idx in range(_biomes_data.size()):
		var b_dict: Dictionary = _biomes_data[b_idx] as Dictionary
		var bid: String = str(b_dict.get("id", "viridian_forest"))
		var chap_num: int = int(b_dict.get("chapter", b_idx + 1))
		var bname: String = str(b_dict.get("name_zh", bid))
		var b_sub: String = str(b_dict.get("subtitle_zh", ""))
		var b_mech: String = str(b_dict.get("mechanic_zh", ""))
		var b_levels: Array = b_dict.get("levels", [])
		var meta: Dictionary = BIOME_META.get(bid, BIOME_META["viridian_forest"])
		var accent: Color = meta["accent"]
		var badge_col: Color = meta["badge"]

		var ch_stars: Vector2i = _save_manager.get_chapter_stars(b_levels)

		var band := PanelContainer.new()
		band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		band.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, UI_BORDER_CRISP, 1, 12, 10, 9, true))
		_stage_biomes_vbox.add_child(band)
		_chapter_bands[chap_num] = band

		var row_hbox := HBoxContainer.new()
		row_hbox.add_theme_constant_override("separation", 10)
		band.add_child(row_hbox)

		# Left Chapter Header Card (vibrant saturated Poke-biome banner + crisp white text)
		var b_badge := PanelContainer.new()
		b_badge.custom_minimum_size = Vector2(232, 114)
		b_badge.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b_badge.add_theme_stylebox_override("panel", _make_box(badge_col, badge_col.darkened(0.16), 2, 10, 11, 9))
		row_hbox.add_child(b_badge)

		var b_vbox := VBoxContainer.new()
		b_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		b_vbox.add_theme_constant_override("separation", 5)
		b_badge.add_child(b_vbox)

		var b_top := HBoxContainer.new()
		b_top.add_theme_constant_override("separation", 6)
		b_vbox.add_child(b_top)

		var b_icon := _load_item_texture(str(meta.get("icon", "")))
		if b_icon != null:
			b_top.add_child(_make_pixel_icon(b_icon, Vector2(22, 22)))

		var b_name_lbl := Label.new()
		b_name_lbl.text = "Ch.%02d %s" % [chap_num, bname]
		b_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_name_lbl.add_theme_font_size_override("font_size", 15)
		b_name_lbl.add_theme_color_override("font_color", Color.WHITE)
		b_top.add_child(b_name_lbl)

		var b_star_row := HBoxContainer.new()
		b_star_row.add_theme_constant_override("separation", 3)
		b_top.add_child(b_star_row)

		if _tex_star != null:
			b_star_row.add_child(_make_pixel_icon(_tex_star, Vector2(15, 15)))

		var b_star_lbl := Label.new()
		b_star_lbl.text = "%d/%d" % [ch_stars.x, ch_stars.y]
		b_star_lbl.add_theme_font_size_override("font_size", 12)
		b_star_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
		b_star_row.add_child(b_star_lbl)

		var b_tag_lbl := Label.new()
		b_tag_lbl.text = b_sub if not b_sub.is_empty() else str(meta.get("tag_zh", ""))
		b_tag_lbl.add_theme_font_size_override("font_size", 11)
		b_tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.88, 0.96))
		b_tag_lbl.clip_text = true
		b_tag_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b_vbox.add_child(b_tag_lbl)

		var b_mech_lbl := Label.new()
		b_mech_lbl.text = b_mech if not b_mech.is_empty() else str(meta.get("tip_zh", ""))
		b_mech_lbl.add_theme_font_size_override("font_size", 10)
		b_mech_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.90))
		b_mech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_mech_lbl.max_lines_visible = 3 if b_levels.size() > 3 else 2
		b_mech_lbl.clip_text = true
		b_mech_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b_vbox.add_child(b_mech_lbl)

		# Right Level Cards Grid (3 columns -> 1x3 for 3-level chapters, 3+2 for 5-level chapters!)
		var cards_grid := GridContainer.new()
		cards_grid.columns = 3
		cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards_grid.add_theme_constant_override("h_separation", 8)
		cards_grid.add_theme_constant_override("v_separation", 8)
		row_hbox.add_child(cards_grid)

		for lv_id_var in b_levels:
			var lid: int = int(lv_id_var)
			if not _levels_by_id.has(lid):
				continue
			var lv_data: Dictionary = _levels_by_id[lid] as Dictionary
			cards_grid.add_child(_create_level_card(lv_data, accent))


func _create_level_card(lv_data: Dictionary, accent: Color) -> PanelContainer:
	var lid: int = int(lv_data.get("id", 1))
	var title_zh: String = str(lv_data.get("title_zh", "关卡"))
	var subtitle_zh: String = str(lv_data.get("subtitle_zh", ""))
	var par_steps: int = int(lv_data.get("par_steps", 20))
	var is_multi: bool = bool(lv_data.get("multi_solution", false))
	var approach_total: int = int(lv_data.get("approach_count", 1))
	var party_arr: Array = lv_data.get("party", []) as Array
	var raw_spawns: Variant = lv_data.get("spawns", {})
	var is_squad: bool = (raw_spawns is Dictionary) and not (raw_spawns as Dictionary).is_empty()
	var raw_pp: Variant = lv_data.get("skill_pp", {})
	var has_pp: bool = (raw_pp is Dictionary) and not (raw_pp as Dictionary).is_empty()

	var rec: Dictionary = _save_manager.get_level_record(lid)
	var stars: int = int(rec.get("stars", 0))
	var best_steps: int = int(rec.get("best_steps", rec.get("steps", 0)))
	var is_cleared: bool = stars > 0 or best_steps > 0
	var found_approaches: int = _save_manager.get_level_approaches_count(lid)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 114)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_border := UI_PIKA_GOLD_BORDER if stars == 3 else (accent.lerp(UI_BORDER_CRISP, 0.25) if is_cleared else UI_BORDER_CRISP)
	var normal_bg := UI_PIKA_GOLD_BG if stars == 3 else Color(0.968, 0.980, 0.996, 1.0)
	var normal_sb := _make_box(normal_bg, normal_border, 2 if stars == 3 else 1, 10, 10, 8)
	var hover_sb := _make_box(UI_SURFACE_WHITE, UI_TRAINER_BLUE, 2, 10, 10, 8, true)
	card.add_theme_stylebox_override("panel", normal_sb)

	card.mouse_entered.connect(func() -> void:
		card.add_theme_stylebox_override("panel", hover_sb)
	)
	card.mouse_exited.connect(func() -> void:
		card.add_theme_stylebox_override("panel", normal_sb)
	)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	# Row 1: Level # + Title + Clean V3 Feature Badges (协战 / PP限次 / 多解 xN)
	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 5)
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_hbox)

	var num_pill := PanelContainer.new()
	num_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_pill.add_theme_stylebox_override("panel", _make_box(accent, accent.darkened(0.14), 1, 5, 5, 1))
	top_hbox.add_child(num_pill)

	var num_lbl := Label.new()
	num_lbl.text = "%02d" % lid
	num_lbl.add_theme_font_size_override("font_size", 11)
	num_lbl.add_theme_color_override("font_color", Color.WHITE)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_pill.add_child(num_lbl)

	var title_lbl := Label.new()
	title_lbl.text = title_zh
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(title_lbl)

	if is_squad:
		var sq_pill := PanelContainer.new()
		sq_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sq_pill.add_theme_stylebox_override("panel", _make_box(Color(0.89, 0.95, 1.0), Color(0.22, 0.56, 0.90), 1, 5, 5, 1))
		top_hbox.add_child(sq_pill)

		var sq_lbl := Label.new()
		sq_lbl.text = "协战"
		sq_lbl.add_theme_font_size_override("font_size", 9)
		sq_lbl.add_theme_color_override("font_color", Color(0.08, 0.34, 0.68))
		sq_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sq_pill.add_child(sq_lbl)

	if has_pp:
		var pp_pill := PanelContainer.new()
		pp_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pp_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.95, 0.84), Color(0.88, 0.58, 0.10), 1, 5, 5, 1))
		top_hbox.add_child(pp_pill)

		var pp_lbl := Label.new()
		pp_lbl.text = "PP限次"
		pp_lbl.add_theme_font_size_override("font_size", 9)
		pp_lbl.add_theme_color_override("font_color", Color(0.58, 0.32, 0.02))
		pp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pp_pill.add_child(pp_lbl)

	if is_multi and approach_total > 1:
		var multi_pill := PanelContainer.new()
		multi_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		multi_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.97, 0.91), Color(0.16, 0.62, 0.34), 1, 5, 5, 1))
		top_hbox.add_child(multi_pill)

		var multi_lbl := Label.new()
		multi_lbl.text = "多解 x%d" % approach_total
		multi_lbl.add_theme_font_size_override("font_size", 9)
		multi_lbl.add_theme_color_override("font_color", Color(0.07, 0.42, 0.20))
		multi_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		multi_pill.add_child(multi_lbl)

	# Row 2: Subtitle + Party Mini-Portraits
	var mid_hbox := HBoxContainer.new()
	mid_hbox.add_theme_constant_override("separation", 6)
	mid_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(mid_hbox)

	var sub_lbl := Label.new()
	sub_lbl.text = subtitle_zh
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
	sub_lbl.clip_text = true
	sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_hbox.add_child(sub_lbl)

	var party_row := HBoxContainer.new()
	party_row.add_theme_constant_override("separation", 2 if party_arr.size() > 5 else 3)
	party_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_hbox.add_child(party_row)

	var frame_sz: float = 19.0 if party_arr.size() > 5 else 22.0
	var icon_sz: float = 15.0 if party_arr.size() > 5 else 18.0
	for pid_var in party_arr:
		var pid: String = str(pid_var)
		var pinfo := PokemonActor.get_pokemon_info(pid)
		var p_type_col := _get_type_color(str(pinfo.get("type", "")))
		var mini_frame := PanelContainer.new()
		mini_frame.custom_minimum_size = Vector2(frame_sz, frame_sz)
		mini_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mini_frame.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, p_type_col.lerp(UI_BORDER_CRISP, 0.35), 1, 4, 1, 1))
		party_row.add_child(mini_frame)
		mini_frame.add_child(_make_pixel_icon(PokemonActor.get_portrait_texture(pid, "Normal"), Vector2(icon_sz, icon_sz)))

	# Row 3: 3 Stars + Best/Par + Multi-approach progress
	var bot_hbox := HBoxContainer.new()
	bot_hbox.add_theme_constant_override("separation", 6)
	bot_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(bot_hbox)

	var star_row := HBoxContainer.new()
	star_row.add_theme_constant_override("separation", 2)
	star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_hbox.add_child(star_row)

	for s_i in range(3):
		var earned := s_i < stars
		if _tex_star != null:
			var s_rect := _make_pixel_icon(_tex_star, Vector2(20, 20))
			s_rect.modulate = Color(1.0, 0.96, 0.56, 1.0) if earned else Color(0.55, 0.62, 0.72, 0.32)
			star_row.add_child(s_rect)
		else:
			var s_lbl := Label.new()
			s_lbl.text = "%d星" % (s_i + 1) if earned else "-"
			s_lbl.add_theme_font_size_override("font_size", 10)
			s_lbl.add_theme_color_override("font_color", UI_PIKA_GOLD_BORDER if earned else UI_INK_MUTED)
			star_row.add_child(s_lbl)

	var stat_lbl := Label.new()
	stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stat_lbl.add_theme_font_size_override("font_size", 11)
	if is_cleared:
		var extra := (" · 已解%d/%d" % [found_approaches, approach_total]) if (is_multi and found_approaches > 0) else ""
		stat_lbl.text = "最佳 %d 步 / 三星 <=%d%s" % [best_steps, par_steps, extra]
		stat_lbl.add_theme_color_override("font_color", Color(0.66, 0.40, 0.03))
	else:
		stat_lbl.text = "三星目标 <=%d 步" % par_steps
		stat_lbl.add_theme_color_override("font_color", UI_INK_MUTED)
	stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_hbox.add_child(stat_lbl)

	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_audio_manager.play_sfx("ui_confirm", 0.02)
			start_level(lid)
	)
	return card


# =============================================================================
# SCREEN C: GAMEPLAY SCREEN (V3 SUNLIT POKEMON HUD, PARTY & CLASSIC DIALOG)
# =============================================================================

func _build_gameplay_screen() -> void:
	_gameplay_screen = Control.new()
	_gameplay_screen.name = "GameplayScreen"
	_gameplay_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameplay_screen.visible = false
	add_child(_gameplay_screen)

	_game_backdrop = BiomeBackdrop.new()
	_game_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameplay_screen.add_child(_game_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_gameplay_screen.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 7)
	margin.add_child(root_vbox)

	# === 1. TOP HUD BAR (54px) ===
	root_vbox.add_child(_build_gameplay_top_hud())

	# === 2. MIDDLE PLAY AREA (Board Viewport + Right Partner Switcher) ===
	var mid_hbox := HBoxContainer.new()
	mid_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override("separation", 8)
	root_vbox.add_child(mid_hbox)

	_board_frame = PanelContainer.new()
	_board_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_frame.add_theme_stylebox_override("panel", _make_box(Color(1.0, 1.0, 1.0, 0.72), UI_BORDER_CRISP, 2, 12, 6, 6, true))
	mid_hbox.add_child(_board_frame)

	_board_viewport = Control.new()
	_board_viewport.name = "BoardViewport"
	_board_viewport.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_viewport.clip_contents = true
	_board_frame.add_child(_board_viewport)

	_board_renderer = BoardRenderer.new()
	_board_renderer.name = "BoardRenderer"
	_board_viewport.add_child(_board_renderer)
	_board_renderer.animation_finished.connect(_on_board_animation_finished)
	_board_viewport.resized.connect(_fit_board_to_viewport)

	# Floating Chemistry Reaction Toast Banner (top-center of board viewport, non-blocking)
	_build_reaction_toast(_board_viewport)

	# Right Partner Switcher Strip (178px wide)
	mid_hbox.add_child(_build_partner_switcher_panel())

	# === 3. BOTTOM CLASSIC GBA/NDS POKEMON RPG DIALOG BAR ===
	root_vbox.add_child(_build_gba_dialog_bar())


func _build_reaction_toast(parent_viewport: Control) -> void:
	var anchor := HBoxContainer.new()
	anchor.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	anchor.offset_top = 10.0
	anchor.offset_bottom = 52.0
	anchor.alignment = BoxContainer.ALIGNMENT_CENTER
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.z_index = 40
	parent_viewport.add_child(anchor)

	_reaction_toast_panel = PanelContainer.new()
	_reaction_toast_panel.visible = false
	_reaction_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t_sb := _make_box(Color(1.0, 0.992, 0.956, 0.98), UI_PIKA_GOLD_BORDER, 2, 11, 16, 6, true)
	t_sb.shadow_size = 9
	_reaction_toast_panel.add_theme_stylebox_override("panel", t_sb)
	anchor.add_child(_reaction_toast_panel)

	_reaction_toast_lbl = Label.new()
	_reaction_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reaction_toast_lbl.add_theme_font_size_override("font_size", 14)
	_reaction_toast_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	_reaction_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reaction_toast_panel.add_child(_reaction_toast_lbl)


func _build_gameplay_top_hud() -> PanelContainer:
	# Authentic Pokemon Trainer Top Ribbon: warm Poké-Ivory plaque with Poké-Red top edge,
	# 1 unified Scoreboard capsule, and tactile colored game buttons (ZERO white pill soup!)
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 56)
	var bar_sb := _make_box(Color(0.995, 0.992, 0.976), Color(0.76, 0.82, 0.89), 1, 12, 10, 6, true)
	bar_sb.border_width_top = 3
	bar_sb.border_width_bottom = 3
	bar_sb.border_color = UI_POKE_RED
	bar.add_theme_stylebox_override("panel", bar_sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	bar.add_child(hbox)

	# 1. Back button (tactile Trainer-Slate game button, NOT blank white)
	var back_btn := Button.new()
	back_btn.text = "选关"
	back_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(back_btn, Color(0.28, 0.36, 0.49), Color(0.22, 0.29, 0.41), Color(0.16, 0.22, 0.32), Color.WHITE, 2, 8, 11, 5)
	back_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_move", 0.0)
		show_stage_select()
	)
	hbox.add_child(back_btn)

	# 2. Biome Location Sign + Level Title
	_hud_biome_panel = PanelContainer.new()
	_hud_biome_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bio_sb := _make_box(UI_CENTER_GREEN, UI_CENTER_GREEN_BORDER, 2, 8, 8, 4)
	bio_sb.border_width_bottom = 3
	_hud_biome_panel.add_theme_stylebox_override("panel", bio_sb)
	hbox.add_child(_hud_biome_panel)

	var bio_hbox := HBoxContainer.new()
	bio_hbox.add_theme_constant_override("separation", 5)
	_hud_biome_panel.add_child(bio_hbox)

	_hud_biome_icon = _make_pixel_icon(_tex_pokeball, Vector2(18, 18))
	bio_hbox.add_child(_hud_biome_icon)

	_hud_biome_lbl = Label.new()
	_hud_biome_lbl.text = "常磐森林"
	_hud_biome_lbl.add_theme_font_size_override("font_size", 12)
	_hud_biome_lbl.add_theme_color_override("font_color", Color.WHITE)
	bio_hbox.add_child(_hud_biome_lbl)

	_hud_level_title_lbl = Label.new()
	_hud_level_title_lbl.text = "第1关 · 藤鞭破死角"
	_hud_level_title_lbl.add_theme_font_size_override("font_size", 15)
	_hud_level_title_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	_hud_level_title_lbl.clip_text = true
	_hud_level_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hud_level_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_hud_level_title_lbl)

	# 3. ONE Unified Recessed Pokemon Scoreboard Capsule (replaces 5 fragmented boxes!)
	var score_capsule := PanelContainer.new()
	score_capsule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_capsule.add_theme_stylebox_override("panel", _make_box(Color(0.935, 0.955, 0.980), Color(0.75, 0.82, 0.90), 1, 9, 11, 5))
	hbox.add_child(score_capsule)

	var sc_hbox := HBoxContainer.new()
	sc_hbox.add_theme_constant_override("separation", 9)
	score_capsule.add_child(sc_hbox)

	_hud_steps_lbl = _add_scoreboard_stat(sc_hbox, "步 0", UI_INK_PRIMARY)
	_add_scoreboard_sep(sc_hbox)
	_hud_pushes_lbl = _add_scoreboard_stat(sc_hbox, "推 0", Color(0.54, 0.33, 0.05))
	_add_scoreboard_sep(sc_hbox)
	_hud_skills_lbl = _add_scoreboard_stat(sc_hbox, "技 0", UI_TRAINER_BLUE)
	_add_scoreboard_sep(sc_hbox)
	_hud_goals_lbl = _add_scoreboard_stat(sc_hbox, "目标 0/2", Color(0.08, 0.50, 0.25))
	_add_scoreboard_sep(sc_hbox)
	_hud_par_lbl = _add_scoreboard_stat(sc_hbox, "三星 <=15", Color(0.68, 0.42, 0.02))

	# 4. Compact Contextual Mechanism / Phase Gate / Squad Status Chips (solid vivid game chips)
	_hud_mech_pill = PanelContainer.new()
	_hud_mech_pill.visible = false
	_hud_mech_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_mech_pill.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.44, 0.78), Color(0.09, 0.30, 0.58), 1, 8, 8, 4))
	hbox.add_child(_hud_mech_pill)

	_hud_mech_lbl = Label.new()
	_hud_mech_lbl.text = ""
	_hud_mech_lbl.add_theme_font_size_override("font_size", 11)
	_hud_mech_lbl.add_theme_color_override("font_color", Color.WHITE)
	_hud_mech_pill.add_child(_hud_mech_lbl)

	_hud_phase_pill = PanelContainer.new()
	_hud_phase_pill.visible = false
	_hud_phase_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_phase_pill.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.56, 0.72), Color(0.04, 0.40, 0.54), 1, 8, 8, 4))
	hbox.add_child(_hud_phase_pill)

	_hud_phase_lbl = Label.new()
	_hud_phase_lbl.text = "偶门开"
	_hud_phase_lbl.add_theme_font_size_override("font_size", 11)
	_hud_phase_lbl.add_theme_color_override("font_color", Color.WHITE)
	_hud_phase_pill.add_child(_hud_phase_lbl)

	_hud_squad_pill = PanelContainer.new()
	_hud_squad_pill.visible = false
	_hud_squad_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_squad_pill.add_theme_stylebox_override("panel", _make_box(Color(0.96, 0.76, 0.14), Color(0.74, 0.46, 0.04), 1, 8, 8, 4))
	hbox.add_child(_hud_squad_pill)

	_hud_squad_lbl = Label.new()
	_hud_squad_lbl.text = "协战"
	_hud_squad_lbl.add_theme_font_size_override("font_size", 11)
	_hud_squad_lbl.add_theme_color_override("font_color", Color(0.24, 0.13, 0.02))
	_hud_squad_pill.add_child(_hud_squad_lbl)

	# 5. Cohesive Tactile Nintendo/Pokemon Colored Utility Buttons (ZERO white boxes!)
	var undo_btn := Button.new()
	undo_btn.text = "撤回 Z"
	undo_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(undo_btn, Color(0.20, 0.50, 0.88), Color(0.16, 0.43, 0.78), Color(0.12, 0.34, 0.64), Color.WHITE, 2, 8, 9, 4)
	undo_btn.pressed.connect(_do_undo)
	hbox.add_child(undo_btn)

	var restart_btn := Button.new()
	restart_btn.text = "重开 R"
	restart_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(restart_btn, Color(0.84, 0.24, 0.24), Color(0.75, 0.18, 0.18), Color(0.60, 0.12, 0.12), Color.WHITE, 2, 8, 9, 4)
	restart_btn.pressed.connect(_do_restart)
	hbox.add_child(restart_btn)

	var hint_btn := Button.new()
	hint_btn.text = "提示 H"
	hint_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(hint_btn, Color(0.98, 0.80, 0.16), Color(1.0, 0.86, 0.30), Color(0.74, 0.46, 0.04), Color(0.24, 0.13, 0.02), 2, 8, 9, 4)
	hint_btn.pressed.connect(_do_hint)
	hbox.add_child(hint_btn)

	var codex_btn := Button.new()
	codex_btn.text = "图鉴 C"
	codex_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(codex_btn, Color(0.06, 0.56, 0.58), Color(0.08, 0.64, 0.66), Color(0.04, 0.38, 0.40), Color.WHITE, 2, 8, 9, 4)
	codex_btn.pressed.connect(func() -> void:
		if not _victory_modal_open:
			_audio_manager.play_sfx("ui_confirm", 0.03)
			open_codex()
	)
	hbox.add_child(codex_btn)

	var view_btn := Button.new()
	view_btn.text = "检视 V"
	view_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(view_btn, Color(0.32, 0.38, 0.82), Color(0.26, 0.32, 0.72), Color(0.20, 0.24, 0.56), Color.WHITE, 2, 8, 9, 4)
	view_btn.pressed.connect(func() -> void:
		if not _victory_triggered and not _victory_modal_open:
			_audio_manager.play_sfx("ui_confirm", 0.03)
			open_showcase(_current_pokemon_id)
	)
	hbox.add_child(view_btn)

	_hud_mute_btn = Button.new()
	_hud_mute_btn.text = "静音 M"
	_hud_mute_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(_hud_mute_btn, Color(0.36, 0.44, 0.55), Color(0.29, 0.36, 0.46), Color(0.21, 0.27, 0.36), Color.WHITE, 2, 8, 9, 4)
	_hud_mute_btn.pressed.connect(_toggle_mute)
	hbox.add_child(_hud_mute_btn)

	return bar


func _add_scoreboard_stat(parent: HBoxContainer, initial_text: String, font_col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = initial_text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", font_col)
	parent.add_child(lbl)
	return lbl


func _add_scoreboard_sep(parent: HBoxContainer) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1, 14)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.76, 0.82, 0.90, 0.85)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(sep)


func _build_partner_switcher_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(182, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, UI_BORDER_CRISP, 1, 12, 8, 8, true))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	panel.add_child(vbox)

	# Authentic Poke-Red Party Header Pill
	var hdr_pill := PanelContainer.new()
	var hp_sb := _make_box(UI_POKE_RED, UI_POKE_RED_BORDER, 1, 8, 8, 4)
	hp_sb.border_width_bottom = 3
	hdr_pill.add_theme_stylebox_override("panel", hp_sb)
	vbox.add_child(hdr_pill)

	_party_header_lbl = Label.new()
	_party_header_lbl.text = "出战搭档 (1-9/Tab)"
	_party_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_party_header_lbl.add_theme_font_size_override("font_size", 12)
	_party_header_lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr_pill.add_child(_party_header_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_party_list_vbox = VBoxContainer.new()
	_party_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_party_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_party_list_vbox)

	# Authentic Pokemon Battle Move CTA Button pinned at bottom of Party Panel!
	_hud_skill_btn = Button.new()
	_hud_skill_btn.text = "十万伏特 [Space]"
	_hud_skill_btn.custom_minimum_size = Vector2(0, 44)
	_hud_skill_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(_hud_skill_btn, UI_TRAINER_BLUE, UI_TRAINER_BLUE_HOVER, UI_TRAINER_BLUE_BORDER, Color.WHITE, 2, 10, 8, 6)
	_hud_skill_btn.pressed.connect(_on_skill_button_pressed)
	vbox.add_child(_hud_skill_btn)

	_party_buttons.clear()
	return panel


func _rebuild_party_panel() -> void:
	if _party_list_vbox == null or _rules == null:
		return
	for ch in _party_list_vbox.get_children():
		ch.queue_free()
	_party_buttons.clear()

	var party_cnt: int = _rules.party.size()
	if _party_header_lbl != null:
		if _rules.is_squad_mode:
			if party_cnt <= 1:
				_party_header_lbl.text = "实景协战小队"
			elif party_cnt >= 10:
				_party_header_lbl.text = "实景协战 (1-9,0/Tab)"
			else:
				_party_header_lbl.text = "实景协战 (1-%d/Tab)" % party_cnt
		else:
			if party_cnt <= 1:
				_party_header_lbl.text = "单搭档挑战"
			elif party_cnt >= 10:
				_party_header_lbl.text = "出战搭档 (1-9,0/Tab)"
			else:
				_party_header_lbl.text = "出战搭档 (1-%d/Tab)" % party_cnt

	var show_meta_row: bool = _rules.is_squad_mode or _rules.has_pp_limit
	var card_min_h: float = 84.0 if show_meta_row else 68.0
	if party_cnt >= 6:
		card_min_h = 76.0 if show_meta_row else 60.0

	for i in range(party_cnt):
		var pid: String = _rules.party[i]
		var info: Dictionary = PokemonActor.get_pokemon_info(pid)
		var name_zh: String = str(info.get("name_zh", pid))
		var type_zh: String = str(info.get("type", ""))
		var skill_name_zh: String = str(info.get("skill_name_zh", "专属技能"))
		var skill_desc_zh: String = str(info.get("skill_desc_zh", ""))
		var type_col := _get_type_color(type_zh)
		var key_str: String = "0" if i == 9 else str(i + 1)

		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, card_min_h)
		slot.tooltip_text = "[%s] %s (%s系) · %s：%s" % [key_str, name_zh, type_zh, skill_name_zh, skill_desc_zh]
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.add_theme_stylebox_override("panel", _make_box(Color(0.972, 0.980, 0.992), UI_BORDER_CRISP, 1, 9, 6, 5))

		var card_vbox := VBoxContainer.new()
		card_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		card_vbox.add_theme_constant_override("separation", 4)
		card_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(card_vbox)

		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 5)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vbox.add_child(sh)

		var key_pill := PanelContainer.new()
		key_pill.custom_minimum_size = Vector2(18, 22)
		key_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		key_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_pill.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_PILL, UI_BORDER_CRISP, 1, 5, 2, 1))
		sh.add_child(key_pill)

		var num_lbl := Label.new()
		num_lbl.text = key_str
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.add_theme_font_size_override("font_size", 11)
		num_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_pill.add_child(num_lbl)

		var p_frame := PanelContainer.new()
		p_frame.custom_minimum_size = Vector2(44, 44)
		p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_frame.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, type_col.lerp(UI_BORDER_CRISP, 0.35), 2, 7, 2, 2))
		sh.add_child(p_frame)

		var p_rect := _make_pixel_icon(PokemonActor.get_portrait_texture(pid, "Normal"), Vector2(38, 38))
		p_frame.add_child(p_rect)

		var txt_col := VBoxContainer.new()
		txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_col.add_theme_constant_override("separation", 2)
		txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(txt_col)

		var n_lbl := Label.new()
		n_lbl.text = name_zh
		n_lbl.add_theme_font_size_override("font_size", 13)
		n_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
		n_lbl.clip_text = true
		n_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_col.add_child(n_lbl)

		var sk_lbl := Label.new()
		sk_lbl.text = skill_name_zh
		sk_lbl.add_theme_font_size_override("font_size", 10)
		sk_lbl.add_theme_color_override("font_color", type_col.darkened(0.14))
		sk_lbl.clip_text = true
		sk_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_col.add_child(sk_lbl)

		# V3 Status + PP Bottom Row (shown when squad mode or PP limit active)
		var meta_row := HBoxContainer.new()
		meta_row.visible = show_meta_row
		meta_row.add_theme_constant_override("separation", 4)
		meta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vbox.add_child(meta_row)

		var squad_pill := PanelContainer.new()
		squad_pill.visible = _rules.is_squad_mode
		squad_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		squad_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		squad_pill.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_PILL, UI_BORDER_CRISP, 1, 5, 4, 1))
		meta_row.add_child(squad_pill)

		var squad_lbl := Label.new()
		squad_lbl.text = "待命中"
		squad_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		squad_lbl.add_theme_font_size_override("font_size", 10)
		squad_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
		squad_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		squad_pill.add_child(squad_lbl)

		var pp_pill := PanelContainer.new()
		pp_pill.visible = _rules.has_pp_limit
		if not _rules.is_squad_mode:
			pp_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pp_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pp_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.97, 0.94), Color(0.14, 0.62, 0.48), 1, 5, 5, 1))
		meta_row.add_child(pp_pill)

		var pp_lbl := Label.new()
		pp_lbl.text = "PP --"
		pp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pp_lbl.add_theme_font_size_override("font_size", 10)
		pp_lbl.add_theme_color_override("font_color", Color(0.06, 0.40, 0.32))
		pp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pp_pill.add_child(pp_lbl)

		var captured_pid := pid
		slot.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				switch_pokemon(captured_pid)
		)

		_party_list_vbox.add_child(slot)
		_party_buttons[pid] = {
			"slot": slot,
			"name_lbl": n_lbl,
			"skill_lbl": sk_lbl,
			"key_pill": key_pill,
			"key_lbl": num_lbl,
			"portrait_frame": p_frame,
			"portrait_rect": p_rect,
			"squad_pill": squad_pill,
			"squad_lbl": squad_lbl,
			"pp_pill": pp_pill,
			"pp_lbl": pp_lbl,
			"skill_name": skill_name_zh,
			"type_col": type_col,
		}


func _build_gba_dialog_bar() -> PanelContainer:
	# Authentic GBA/DS Pure-White Double-Bordered Pokemon Speech Box
	var outer := PanelContainer.new()
	outer.custom_minimum_size = Vector2(0, 96)
	var out_sb := _make_box(UI_SURFACE_WHITE, UI_BORDER_DIALOG, 3, 13, 4, 4, true)
	outer.add_theme_stylebox_override("panel", out_sb)

	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, Color(0.75, 0.83, 0.92), 2, 9, 12, 6))
	outer.add_child(inner)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	inner.add_child(hbox)

	# Left: Framed 74x74 Live Expression Portrait on Pure White Mount
	_dialog_portrait_frame = PanelContainer.new()
	_dialog_portrait_frame.custom_minimum_size = Vector2(74, 74)
	_dialog_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dialog_portrait_frame.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, UI_PIKA_GOLD_BORDER, 2, 8, 3, 3))
	hbox.add_child(_dialog_portrait_frame)

	_dialog_portrait_rect = _make_pixel_icon(PokemonActor.get_portrait_texture(_current_pokemon_id, "Normal"), Vector2(68, 68))
	_dialog_portrait_frame.add_child(_dialog_portrait_rect)

	# Center: Name + Solid Type Pill + Light Skill Pill + Crisp Charcoal Dialogue
	var mid_vbox := VBoxContainer.new()
	mid_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_vbox.add_theme_constant_override("separation", 5)
	hbox.add_child(mid_vbox)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 7)
	mid_vbox.add_child(name_row)

	_dialog_name_lbl = Label.new()
	_dialog_name_lbl.text = "皮卡丘"
	_dialog_name_lbl.add_theme_font_size_override("font_size", 16)
	_dialog_name_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	name_row.add_child(_dialog_name_lbl)

	_dialog_type_panel = PanelContainer.new()
	_dialog_type_panel.add_theme_stylebox_override("panel", _make_box(_get_type_color("电"), _get_type_color("电").darkened(0.16), 1, 6, 7, 1))
	name_row.add_child(_dialog_type_panel)

	_dialog_type_lbl = Label.new()
	_dialog_type_lbl.text = "电系"
	_dialog_type_lbl.add_theme_font_size_override("font_size", 11)
	_dialog_type_lbl.add_theme_color_override("font_color", Color.WHITE)
	_dialog_type_panel.add_child(_dialog_type_lbl)

	_dialog_skill_panel = PanelContainer.new()
	_dialog_skill_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialog_skill_panel.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_IVORY, UI_BORDER_CRISP, 1, 6, 9, 2))
	name_row.add_child(_dialog_skill_panel)

	_dialog_skill_lbl = Label.new()
	_dialog_skill_lbl.text = "[Space] 十万伏特：水/金属/棱镜导电"
	_dialog_skill_lbl.add_theme_font_size_override("font_size", 11)
	_dialog_skill_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	_dialog_skill_lbl.clip_text = true
	_dialog_skill_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dialog_skill_panel.add_child(_dialog_skill_lbl)

	_dialog_text_lbl = Label.new()
	_dialog_text_lbl.text = "皮卡皮卡！电力全开！善用元素技能破解机关吧！"
	_dialog_text_lbl.add_theme_font_size_override("font_size", 14)
	_dialog_text_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	_dialog_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text_lbl.max_lines_visible = 2
	mid_vbox.add_child(_dialog_text_lbl)

	# Right: Clean Light-Slate Controls Legend Card
	var key_panel := PanelContainer.new()
	key_panel.custom_minimum_size = Vector2(292, 0)
	key_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_panel.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_IVORY, UI_BORDER_CRISP, 1, 8, 10, 6))
	hbox.add_child(key_panel)

	var key_lbl := Label.new()
	key_lbl.text = "轻点转头 · 同向/长按走 · Q/E旋转 · Space技能\n1-9/Tab切人 · Z撤回 · R重开 · H提示 · C图鉴"
	key_lbl.add_theme_font_size_override("font_size", 11)
	key_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
	key_panel.add_child(key_lbl)

	return outer


# =============================================================================
# SCREEN D: VICTORY MODAL OVERLAY (PURE WHITE POKEMON CERTIFICATE + RED HEADER)
# =============================================================================

func _build_victory_overlay() -> void:
	_victory_overlay = Control.new()
	_victory_overlay.name = "VictoryOverlay"
	_victory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.visible = false
	_victory_overlay.z_index = 100
	_victory_overlay.z_as_relative = false
	_victory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_victory_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.14, 0.24, 0.45)
	_victory_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(center)

	_victory_card = PanelContainer.new()
	_victory_card.custom_minimum_size = Vector2(596, 0)
	var v_sb := _make_box(UI_SURFACE_WHITE, UI_POKE_RED, 3, 16, 0, 0)
	v_sb.shadow_color = Color(0.08, 0.14, 0.26, 0.24)
	v_sb.shadow_size = 20
	v_sb.shadow_offset = Vector2(0, 8)
	_victory_card.add_theme_stylebox_override("panel", v_sb)
	center.add_child(_victory_card)

	var card_root := VBoxContainer.new()
	card_root.add_theme_constant_override("separation", 0)
	_victory_card.add_child(card_root)

	# Iconic Poke Ball Red Header Band
	var hdr_band := PanelContainer.new()
	hdr_band.add_theme_stylebox_override("panel", _make_top_band_box(UI_POKE_RED, UI_POKE_RED, 0, 13, 20, 12))
	card_root.add_child(hdr_band)

	var top_hbox := HBoxContainer.new()
	top_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hbox.add_theme_constant_override("separation", 10)
	hdr_band.add_child(top_hbox)

	if _tex_pokeball != null:
		top_hbox.add_child(_make_pixel_icon(_tex_pokeball, Vector2(26, 26)))

	_victory_title_lbl = Label.new()
	_victory_title_lbl.text = "关卡通关"
	_victory_title_lbl.add_theme_font_size_override("font_size", 23)
	_victory_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	top_hbox.add_child(_victory_title_lbl)

	_victory_new_rec_badge = PanelContainer.new()
	_victory_new_rec_badge.add_theme_stylebox_override("panel", _make_box(UI_PIKA_GOLD_BG, UI_PIKA_GOLD_BORDER, 2, 8, 9, 2))
	top_hbox.add_child(_victory_new_rec_badge)

	var nr_lbl := Label.new()
	nr_lbl.text = "新纪录"
	nr_lbl.add_theme_font_size_override("font_size", 12)
	nr_lbl.add_theme_color_override("font_color", Color(0.68, 0.14, 0.08))
	_victory_new_rec_badge.add_child(nr_lbl)

	# Golden trim accent line under Poke-Red header
	var gold_line := ColorRect.new()
	gold_line.custom_minimum_size = Vector2(0, 3)
	gold_line.color = UI_PIKA_GOLD_BORDER
	card_root.add_child(gold_line)

	# Pure-white certificate body
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 22)
	body_pad.add_theme_constant_override("margin_right", 22)
	body_pad.add_theme_constant_override("margin_top", 16)
	body_pad.add_theme_constant_override("margin_bottom", 18)
	card_root.add_child(body_pad)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 11)
	body_pad.add_child(vbox)

	# Joyous Portrait + Stars + Quote
	var hero_hbox := HBoxContainer.new()
	hero_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_hbox.add_theme_constant_override("separation", 18)
	vbox.add_child(hero_hbox)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(88, 88)
	p_frame.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_IVORY, UI_PIKA_GOLD_BORDER, 3, 12, 4, 4, true))
	hero_hbox.add_child(p_frame)

	_victory_portrait_rect = _make_pixel_icon(PokemonActor.get_portrait_texture(_current_pokemon_id, "Joyous"), Vector2(80, 80))
	p_frame.add_child(_victory_portrait_rect)

	var star_and_quote := VBoxContainer.new()
	star_and_quote.alignment = BoxContainer.ALIGNMENT_CENTER
	star_and_quote.add_theme_constant_override("separation", 7)
	hero_hbox.add_child(star_and_quote)

	var stars_hbox := HBoxContainer.new()
	stars_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_hbox.add_theme_constant_override("separation", 12)
	star_and_quote.add_child(stars_hbox)

	_victory_star_rects.clear()
	for _i in range(3):
		var sr := _make_pixel_icon(_tex_star, Vector2(44, 44))
		stars_hbox.add_child(sr)
		_victory_star_rects.append(sr)

	_victory_quote_lbl = Label.new()
	_victory_quote_lbl.text = "太棒了！全部机关完美归位！"
	_victory_quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_quote_lbl.add_theme_font_size_override("font_size", 14)
	_victory_quote_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
	star_and_quote.add_child(_victory_quote_lbl)

	# Clean Light-Blue Stats Bar
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", _make_box(Color(0.935, 0.962, 0.996), Color(0.76, 0.86, 0.96), 1, 10, 14, 8))
	vbox.add_child(stats_panel)

	_victory_stats_lbl = Label.new()
	_victory_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats_lbl.add_theme_font_size_override("font_size", 14)
	_victory_stats_lbl.add_theme_color_override("font_color", UI_TRAINER_BLUE)
	stats_panel.add_child(_victory_stats_lbl)

	# Triggered Chemistry Reaction Pills Row
	_victory_reactions_box = HBoxContainer.new()
	_victory_reactions_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_victory_reactions_box.add_theme_constant_override("separation", 6)
	_victory_reactions_box.visible = false
	vbox.add_child(_victory_reactions_box)

	# Emerald-Tinted Multi-Solution Sanctuary Banner
	_victory_multi_panel = PanelContainer.new()
	_victory_multi_panel.visible = false
	_victory_multi_panel.add_theme_stylebox_override("panel", _make_box(Color(0.895, 0.978, 0.925), Color(0.14, 0.62, 0.34), 2, 10, 14, 7))
	vbox.add_child(_victory_multi_panel)

	_victory_multi_lbl = Label.new()
	_victory_multi_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_multi_lbl.add_theme_font_size_override("font_size", 13)
	_victory_multi_lbl.add_theme_color_override("font_color", Color(0.06, 0.38, 0.18))
	_victory_multi_panel.add_child(_victory_multi_lbl)

	# Action buttons
	var btn_hbox := HBoxContainer.new()
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_hbox)

	_victory_next_btn = Button.new()
	_victory_next_btn.text = "下一关 (Enter)"
	_victory_next_btn.custom_minimum_size = Vector2(182, 42)
	_victory_next_btn.add_theme_font_size_override("font_size", 15)
	_style_btn(_victory_next_btn, UI_CENTER_GREEN, UI_CENTER_GREEN_HOVER, UI_CENTER_GREEN_BORDER, Color.WHITE, 2, 10, 14, 6)
	_victory_next_btn.pressed.connect(_on_victory_next_pressed)
	btn_hbox.add_child(_victory_next_btn)

	var replay_btn := Button.new()
	replay_btn.text = "挑战三星/新解法"
	replay_btn.custom_minimum_size = Vector2(154, 42)
	replay_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(replay_btn, Color(0.90, 0.56, 0.06), Color(0.80, 0.48, 0.04), Color(0.72, 0.42, 0.02), Color.WHITE, 2, 10, 12, 6)
	replay_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_confirm", 0.0)
		start_level(_current_level_id)
	)
	btn_hbox.add_child(replay_btn)

	var select_btn := Button.new()
	select_btn.text = "返回选关"
	select_btn.custom_minimum_size = Vector2(124, 42)
	select_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(select_btn, Color(0.24, 0.36, 0.56), Color(0.19, 0.29, 0.48), Color(0.14, 0.22, 0.38), Color.WHITE, 2, 10, 12, 6)
	select_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_move", 0.0)
		show_stage_select()
	)
	btn_hbox.add_child(select_btn)


# =============================================================================
# SCREEN E: CHEMISTRY CODEX MODAL OVERLAY (RED & WHITE POKEDEX, z_index=150)
# =============================================================================

func _build_codex_overlay() -> void:
	_codex_overlay = Control.new()
	_codex_overlay.name = "ChemistryCodexOverlay"
	_codex_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_codex_overlay.visible = false
	_codex_overlay.z_index = 150
	_codex_overlay.z_as_relative = false
	_codex_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_codex_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.14, 0.24, 0.48)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_codex_overlay.add_child(dim)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 42)
	outer_margin.add_theme_constant_override("margin_right", 42)
	outer_margin.add_theme_constant_override("margin_top", 26)
	outer_margin.add_theme_constant_override("margin_bottom", 26)
	_codex_overlay.add_child(outer_margin)

	var frame := PanelContainer.new()
	var f_sb := _make_box(UI_SURFACE_WHITE, UI_POKE_RED, 3, 16, 0, 0)
	f_sb.shadow_color = Color(0.08, 0.14, 0.26, 0.24)
	f_sb.shadow_size = 20
	f_sb.shadow_offset = Vector2(0, 6)
	frame.add_theme_stylebox_override("panel", f_sb)
	outer_margin.add_child(frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	frame.add_child(root_vbox)

	# Authentic Poke Ball Red Pokedex Header Bar
	var hdr_bar := PanelContainer.new()
	hdr_bar.custom_minimum_size = Vector2(0, 56)
	hdr_bar.add_theme_stylebox_override("panel", _make_top_band_box(UI_POKE_RED, UI_POKE_RED, 0, 13, 16, 9))
	root_vbox.add_child(hdr_bar)

	var hdr_hbox := HBoxContainer.new()
	hdr_hbox.add_theme_constant_override("separation", 12)
	hdr_bar.add_child(hdr_hbox)

	if _tex_pokeball != null:
		hdr_hbox.add_child(_make_pixel_icon(_tex_pokeball, Vector2(28, 28)))

	_codex_progress_lbl = Label.new()
	_codex_progress_lbl.text = "元素化学与协战图鉴 · 已发现 0 / %d" % _get_total_reaction_count()
	_codex_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_progress_lbl.add_theme_font_size_override("font_size", 19)
	_codex_progress_lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr_hbox.add_child(_codex_progress_lbl)

	_codex_progress_bar = ProgressBar.new()
	_codex_progress_bar.custom_minimum_size = Vector2(180, 16)
	_codex_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_codex_progress_bar.max_value = float(_get_total_reaction_count())
	_codex_progress_bar.show_percentage = false
	_codex_progress_bar.add_theme_stylebox_override("background", _make_box(Color(0.60, 0.10, 0.10), Color(1.0, 0.90, 0.86, 0.72), 1, 7, 0, 0))
	_codex_progress_bar.add_theme_stylebox_override("fill", _make_box(Color(1.0, 0.86, 0.22), Color(1.0, 0.96, 0.72), 1, 6, 0, 0))
	hdr_hbox.add_child(_codex_progress_bar)

	var close_btn := Button.new()
	close_btn.text = "关闭 (Esc/C)"
	close_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(close_btn, Color(0.64, 0.10, 0.12), Color(0.54, 0.08, 0.10), Color(0.42, 0.06, 0.08), Color.WHITE, 2, 9, 14, 5)
	close_btn.pressed.connect(func() -> void:
		_audio_manager.play_sfx("ui_move", 0.0)
		close_codex()
	)
	hdr_hbox.add_child(close_btn)

	# Pure White Modal Body with 2-Column Scrollable Grid
	var body_margin := MarginContainer.new()
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 16)
	body_margin.add_theme_constant_override("margin_right", 16)
	body_margin.add_theme_constant_override("margin_top", 12)
	body_margin.add_theme_constant_override("margin_bottom", 14)
	root_vbox.add_child(body_margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_margin.add_child(scroll)

	_codex_grid = GridContainer.new()
	_codex_grid.columns = 2
	_codex_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_grid.add_theme_constant_override("h_separation", 10)
	_codex_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_codex_grid)


func _rebuild_codex_entries() -> void:
	if _codex_grid == null:
		return
	for ch in _codex_grid.get_children():
		ch.queue_free()

	var disc_list: Array[String] = _save_manager.get_discovered_reactions()
	var disc_set: Dictionary = {}
	for r_tag: String in disc_list:
		disc_set[r_tag] = true

	var total_cnt: int = _get_total_reaction_count()
	var disc_cnt: int = disc_list.size()

	if _codex_progress_lbl != null:
		_codex_progress_lbl.text = "元素化学与协战图鉴 · 已发现 %d / %d" % [disc_cnt, total_cnt]
	if _codex_progress_bar != null:
		_codex_progress_bar.max_value = float(maxi(1, total_cnt))
		_codex_progress_bar.value = float(disc_cnt)

	for r_key: String in _reaction_order:
		var meta: Dictionary = _reaction_meta.get(r_key, {}) as Dictionary
		var name_zh: String = str(meta.get("name_zh", r_key))
		var category: String = str(meta.get("category", "元素"))
		var desc_zh: String = str(meta.get("desc_zh", ""))
		var col: Color = _get_reaction_color(r_key)
		var badge_col: Color = _badge_color_for_white_text(col)
		var found: bool = disc_set.has(r_key)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 76)
		if found:
			card.add_theme_stylebox_override("panel", _make_accent_card_box(Color(0.975, 0.984, 0.996), badge_col, 10, 12, 8))
		else:
			card.add_theme_stylebox_override("panel", _make_box(Color(0.948, 0.956, 0.972), Color(0.84, 0.87, 0.92), 1, 10, 12, 8))

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		vbox.add_child(top_row)

		var cat_pill := PanelContainer.new()
		if found:
			cat_pill.add_theme_stylebox_override("panel", _make_box(badge_col, badge_col.darkened(0.14), 1, 5, 7, 1))
		else:
			cat_pill.add_theme_stylebox_override("panel", _make_box(Color(0.86, 0.89, 0.94), Color(0.76, 0.80, 0.86), 1, 5, 7, 1))
		top_row.add_child(cat_pill)

		var cat_lbl := Label.new()
		cat_lbl.text = category
		cat_lbl.add_theme_font_size_override("font_size", 11)
		cat_lbl.add_theme_color_override("font_color", Color.WHITE if found else UI_INK_MUTED)
		cat_pill.add_child(cat_lbl)

		var title_lbl := Label.new()
		title_lbl.text = name_zh if found else "？？？"
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 15)
		title_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY if found else UI_INK_MUTED)
		top_row.add_child(title_lbl)

		var status_pill := PanelContainer.new()
		if found:
			status_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.97, 0.91), Color(0.16, 0.62, 0.34), 1, 5, 7, 1))
		else:
			status_pill.add_theme_stylebox_override("panel", _make_box(Color(0.91, 0.93, 0.96), Color(0.80, 0.84, 0.90), 1, 5, 7, 1))
		top_row.add_child(status_pill)

		var status_lbl := Label.new()
		status_lbl.text = "已发现" if found else "未发现"
		status_lbl.add_theme_color_override("font_color", Color(0.07, 0.44, 0.22) if found else UI_INK_MUTED)
		status_lbl.add_theme_font_size_override("font_size", 11)
		status_pill.add_child(status_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = desc_zh if found else "未发现 · 在关卡中探索触发"
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY if found else UI_INK_MUTED)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.max_lines_visible = 2
		vbox.add_child(desc_lbl)

		_codex_grid.add_child(card)


# =============================================================================
# PUBLIC NAVIGATION & AUTOMATION / QA TEST API
# =============================================================================

func show_title() -> void:
	_current_screen = Screen.TITLE
	_victory_triggered = false
	_pending_victory = false
	_victory_seq += 1
	_victory_modal_open = false
	_codex_open = false
	_buffered_action.clear()
	_held_dir = Vector2i.ZERO
	if _board_renderer != null and _board_renderer.has_method("cancel_active_animations"):
		_board_renderer.call("cancel_active_animations")
	if _showcase != null:
		_showcase.visible = false
	if _codex_overlay != null:
		_codex_overlay.visible = false
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _title_screen != null:
		_title_screen.visible = true
	if _stage_select_screen != null:
		_stage_select_screen.visible = false
	if _gameplay_screen != null:
		_gameplay_screen.visible = false
	_refresh_title_screen()
	call_deferred("_layout_title_parade")


func show_stage_select() -> void:
	_current_screen = Screen.STAGE_SELECT
	_victory_triggered = false
	_pending_victory = false
	_victory_seq += 1
	_victory_modal_open = false
	_codex_open = false
	_buffered_action.clear()
	_held_dir = Vector2i.ZERO
	if _board_renderer != null and _board_renderer.has_method("cancel_active_animations"):
		_board_renderer.call("cancel_active_animations")
	if _showcase != null:
		_showcase.visible = false
	if _codex_overlay != null:
		_codex_overlay.visible = false
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _title_screen != null:
		_title_screen.visible = false
	if _stage_select_screen != null:
		_stage_select_screen.visible = true
	if _gameplay_screen != null:
		_gameplay_screen.visible = false
	_rebuild_stage_select_cards()


func start_level(level_id: int) -> void:
	var target_id: int = level_id
	if not _levels_by_id.has(target_id) and _levels_data.size() > 0:
		target_id = int((_levels_data[0] as Dictionary).get("id", 1))
	if not _levels_by_id.has(target_id):
		return

	_current_level_id = target_id
	_current_screen = Screen.GAMEPLAY
	_facing_dir = Vector2i.DOWN
	_victory_triggered = false
	_pending_victory = false
	_victory_seq += 1
	_victory_modal_open = false
	_codex_open = false
	_buffered_action.clear()
	_held_dir = Vector2i.ZERO

	if _showcase != null:
		_showcase.visible = false
	if _codex_overlay != null:
		_codex_overlay.visible = false
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _reaction_toast_panel != null:
		_reaction_toast_panel.visible = false
	if _title_screen != null:
		_title_screen.visible = false
	if _stage_select_screen != null:
		_stage_select_screen.visible = false
	if _gameplay_screen != null:
		_gameplay_screen.visible = true

	var lv_data: Dictionary = _levels_by_id[_current_level_id] as Dictionary
	_rules.load_level(lv_data)
	_current_pokemon_id = _rules.active_pokemon

	_board_renderer.load_board(_rules, _current_pokemon_id)
	_board_renderer.face_direction(_facing_dir, false)
	_board_renderer.clear_hint_arrow()
	_apply_gameplay_biome_style(str(lv_data.get("biome", "viridian_forest")))
	_fit_board_to_viewport()
	call_deferred("_fit_board_to_viewport")

	_rebuild_party_panel()
	_refresh_gameplay_hud()
	_refresh_audio_buttons()

	var info := PokemonActor.get_pokemon_info(_current_pokemon_id)
	var hint_sub: String = str(lv_data.get("hint_text_zh", lv_data.get("subtitle_zh", "")))
	var start_line := "%s  %s" % [str(info.get("quote", "")), hint_sub]
	_set_dialog_state("Determined", start_line)
	_refresh_party_highlights()


func open_showcase(pokemon_id: String = "") -> void:
	if _showcase == null:
		return
	var target_pid: String = pokemon_id if not pokemon_id.is_empty() else _current_pokemon_id
	_buffered_action.clear()
	_held_dir = Vector2i.ZERO
	if _current_screen == Screen.GAMEPLAY and _rules != null and not _rules.party.is_empty():
		_showcase.open_with_pokemon(target_pid, _rules.party)
	else:
		_showcase.open_with_pokemon(target_pid)


func close_showcase() -> void:
	if _showcase != null and _showcase.visible:
		_showcase.visible = false


func open_codex() -> void:
	if _codex_overlay == null:
		return
	_buffered_action.clear()
	_held_dir = Vector2i.ZERO
	_rebuild_codex_entries()
	_codex_open = true
	_codex_overlay.visible = true
	if _codex_tween != null and _codex_tween.is_valid():
		_codex_tween.kill()
	_codex_overlay.modulate.a = 0.0
	_codex_tween = create_tween()
	_codex_tween.tween_property(_codex_overlay, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func close_codex() -> void:
	if _codex_overlay == null:
		return
	_codex_open = false
	_codex_overlay.visible = false


func switch_pokemon(pokemon_id: String) -> void:
	var info := PokemonActor.get_pokemon_info(pokemon_id)
	if info.is_empty():
		return
	var target_pid: String = str(info.get("id", pokemon_id))

	if _current_screen == Screen.GAMEPLAY:
		if _rules == null or _victory_triggered:
			return
		var sw: Dictionary = _rules.switch_pokemon(target_pid)
		if not bool(sw.get("switched", false)):
			var reason: String = str(sw.get("reason", ""))
			if reason == "already_active":
				return
			_audio_manager.play_sfx("bump", 0.03)
			var msg: String = str(FAIL_REASON_ZH.get(reason, "当前无法切换搭档！"))
			_set_dialog_state("Stunned", msg)
			return

		_current_pokemon_id = _rules.active_pokemon
		_audio_manager.play_sfx("switch_poke", 0.0)
		if _board_renderer != null:
			var on_water: bool = _rules.get_tile(_rules.player_pos) == "W"
			_board_renderer.change_pokemon(_current_pokemon_id, on_water, true)
			_board_renderer.face_direction(_facing_dir, false)
			if _board_renderer.player_actor != null:
				_board_renderer.player_actor.show_emote("sparkle")
		_refresh_gameplay_hud()
		var sk_name: String = str(info.get("skill_name_zh", ""))
		var p_name: String = str(info.get("name_zh", ""))
		if _rules.is_squad_mode:
			_set_dialog_state("Inspired", "切换操控【%s】！队友留守原地待命，按 Space 施放【%s】！" % [p_name, sk_name])
		else:
			_set_dialog_state("Happy", "%s 闪亮登场！按 Space 施放【%s】！" % [p_name, sk_name])
		_refresh_party_highlights()
		return

	# Title / non-gameplay display preference
	_current_pokemon_id = target_pid
	_save_manager.selected_pokemon_id = _current_pokemon_id
	_save_manager.save()
	_audio_manager.play_sfx("switch_poke", 0.0)
	if _current_screen == Screen.TITLE:
		_refresh_title_screen()


func execute_move_immediate(dir_vec: Vector2i) -> Dictionary:
	if _rules == null or _board_renderer == null:
		return {}
	_board_renderer.clear_hint_arrow()
	if dir_vec != Vector2i.ZERO:
		_facing_dir = dir_vec
	var res: Dictionary = _rules.try_move(dir_vec)
	_current_pokemon_id = _rules.active_pokemon
	_board_renderer.sync_instant(_rules, false)
	if dir_vec != Vector2i.ZERO:
		_board_renderer.face_direction(dir_vec, false)
	_refresh_gameplay_hud()
	_refresh_party_highlights()
	_apply_action_feedback(res, true)
	if (bool(res.get("solved", false)) or _rules.is_solved()) and not _victory_triggered:
		_trigger_victory(true)
	return res


func execute_skill_immediate(dir_vec: Vector2i) -> Dictionary:
	if _rules == null or _board_renderer == null:
		return {}
	_board_renderer.clear_hint_arrow()
	if dir_vec != Vector2i.ZERO:
		_facing_dir = dir_vec
	var res: Dictionary = _rules.try_skill(dir_vec)
	_current_pokemon_id = _rules.active_pokemon
	_board_renderer.sync_instant(_rules, false)
	if dir_vec != Vector2i.ZERO:
		_board_renderer.face_direction(dir_vec, false)
	_refresh_gameplay_hud()
	_refresh_party_highlights()
	_apply_action_feedback(res, true)
	if (bool(res.get("solved", false)) or _rules.is_solved()) and not _victory_triggered:
		_trigger_victory(true)
	return res


func execute_token_immediate(token: String) -> Dictionary:
	if _rules == null or _board_renderer == null:
		return {}
	var clean_tok: String = token.strip_edges()
	if clean_tok.begins_with("P:"):
		var target_pid: String = clean_tok.substr(2)
		var sw: Dictionary = _rules.switch_pokemon(target_pid)
		sw["ok"] = bool(sw.get("switched", false))
		sw["action_kind"] = "switch"
		if bool(sw["ok"]):
			_current_pokemon_id = _rules.active_pokemon
			_board_renderer.change_pokemon(_current_pokemon_id, _rules.get_tile(_rules.player_pos) == "W", false)
			_board_renderer.sync_instant(_rules, false)
			_board_renderer.face_direction(_facing_dir, false)
			_refresh_gameplay_hud()
			_refresh_party_highlights()
		return sw
	if clean_tok.length() == 2 and clean_tok.begins_with("S"):
		var s_vec: Vector2i = _token_char_to_dir(clean_tok.substr(1, 1))
		if s_vec != Vector2i.ZERO:
			return execute_skill_immediate(s_vec)
		return {}
	var m_vec: Vector2i = _token_char_to_dir(clean_tok)
	if m_vec != Vector2i.ZERO:
		return execute_move_immediate(m_vec)
	return {}


func _token_char_to_dir(ch: String) -> Vector2i:
	match ch:
		"U":
			return Vector2i(0, -1)
		"D":
			return Vector2i(0, 1)
		"L":
			return Vector2i(-1, 0)
		"R":
			return Vector2i(1, 0)
		_:
			return Vector2i.ZERO


func set_save_enabled(enabled: bool) -> void:
	if _save_manager != null:
		_save_manager.set("persistence_enabled", enabled)


func get_rules() -> LevelRules:
	return _rules


func get_board_renderer() -> BoardRenderer:
	return _board_renderer


func get_showcase() -> ActionShowcase:
	return _showcase


# =============================================================================
# GAMEPLAY FLOW, INPUT BUFFER, SHIFT-AIM & HOLD-TO-MOVE AUTO-REPEAT
# =============================================================================

func _process(delta: float) -> void:
	if _current_screen == Screen.TITLE:
		_update_title_parade(delta)
		return

	if _current_screen != Screen.GAMEPLAY:
		return
	if (_showcase != null and _showcase.visible) or _codex_open:
		return
	if _victory_triggered or _victory_modal_open:
		return

	# Drain 1-action buffer once board finishes animating
	if _board_renderer != null and not _board_renderer.is_animating and not _buffered_action.is_empty():
		var next_act: Dictionary = _buffered_action.duplicate()
		_buffered_action.clear()
		var kind: String = str(next_act.get("kind", "move"))
		var d_vec: Vector2i = next_act.get("dir", Vector2i.ZERO)
		if kind == "skill":
			_try_player_skill(d_vec)
		elif kind == "turn_or_move" and d_vec != Vector2i.ZERO:
			if d_vec != _facing_dir:
				_turn_player_in_place(d_vec)
			else:
				_try_player_move(d_vec)
		elif d_vec != Vector2i.ZERO:
			_try_player_move(d_vec)
		return

	# Do not hold-walk while Shift (turn-in-place) is held
	if Input.is_physical_key_pressed(KEY_SHIFT):
		_held_dir = Vector2i.ZERO
		_hold_timer = 0.0
		_hold_repeating = false
		return

	var poll_dir := _poll_held_direction()
	if poll_dir == Vector2i.ZERO:
		_held_dir = Vector2i.ZERO
		_hold_timer = 0.0
		_hold_repeating = false
		return

	if poll_dir != _held_dir:
		_held_dir = poll_dir
		_hold_timer = HOLD_INITIAL_DELAY
		_hold_repeating = false
		return

	_hold_timer -= delta
	if _hold_timer <= 0.0:
		if _board_renderer != null and not _board_renderer.is_animating:
			_hold_repeating = true
			_hold_timer = HOLD_REPEAT_INTERVAL
			_try_player_move(_held_dir)
		else:
			_hold_timer = 0.02


func _poll_held_direction() -> Vector2i:
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		return Vector2i(0, -1)
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		return Vector2i(0, 1)
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		return Vector2i(-1, 0)
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		return Vector2i(1, 0)
	return Vector2i.ZERO


func _input(event: InputEvent) -> void:
	if _showcase != null and _showcase.visible:
		return

	# Right-click on the gameplay board turns the Pokemon in place toward the clicked direction
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if (
			mb.pressed
			and mb.button_index == MOUSE_BUTTON_RIGHT
			and _current_screen == Screen.GAMEPLAY
			and not _victory_triggered
			and not _victory_modal_open
			and not _codex_open
			and _board_renderer != null
		):
			var click_dir: Vector2i = _board_renderer.get_cardinal_dir_from_global(mb.global_position)
			if click_dir != Vector2i.ZERO:
				get_viewport().set_input_as_handled()
				_turn_player_in_place(click_dir)
		return

	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event
	if not key_ev.pressed or key_ev.echo:
		return

	# Chemistry Codex Modal shortcuts
	if _codex_open:
		if key_ev.keycode == KEY_ESCAPE or key_ev.keycode == KEY_C:
			get_viewport().set_input_as_handled()
			_audio_manager.play_sfx("ui_move", 0.0)
			close_codex()
		return

	# Global Mute hotkey
	if key_ev.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_toggle_mute()
		return

	# Global Showcase hotkey
	if key_ev.keycode == KEY_V:
		get_viewport().set_input_as_handled()
		if not _victory_triggered and not _victory_modal_open:
			_audio_manager.play_sfx("ui_confirm", 0.03)
			open_showcase(_current_pokemon_id)
		return

	# Global Chemistry Codex hotkey
	if key_ev.keycode == KEY_C:
		get_viewport().set_input_as_handled()
		if not _victory_modal_open:
			_audio_manager.play_sfx("ui_confirm", 0.03)
			open_codex()
		return

	# Victory Modal shortcuts
	if _victory_modal_open:
		if key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_KP_ENTER or key_ev.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_on_victory_next_pressed()
		elif key_ev.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			start_level(_current_level_id)
		elif key_ev.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			show_stage_select()
		return

	# Escape navigation across screens
	if key_ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _current_screen == Screen.GAMEPLAY:
			_audio_manager.play_sfx("ui_move", 0.0)
			show_stage_select()
		elif _current_screen == Screen.STAGE_SELECT:
			_audio_manager.play_sfx("ui_move", 0.0)
			show_title()
		return

	if _current_screen != Screen.GAMEPLAY or _victory_triggered:
		return

	# Gameplay directional input:
	# - Shift + dir: always turn in place (never walk)
	# - Tap a direction different from current _facing_dir: turn in place (0 steps!);
	#   keep holding >= TURN_TO_WALK_DELAY to seamlessly start walking.
	# - Press same direction as _facing_dir: move/push immediately!
	var move_dir := Vector2i.ZERO
	match key_ev.keycode:
		KEY_W, KEY_UP:
			move_dir = Vector2i(0, -1)
		KEY_S, KEY_DOWN:
			move_dir = Vector2i(0, 1)
		KEY_A, KEY_LEFT:
			move_dir = Vector2i(-1, 0)
		KEY_D, KEY_RIGHT:
			move_dir = Vector2i(1, 0)

	if move_dir != Vector2i.ZERO:
		get_viewport().set_input_as_handled()
		if key_ev.shift_pressed:
			_turn_player_in_place(move_dir)
			return
		if _board_renderer != null and _board_renderer.is_animating:
			_held_dir = move_dir
			_hold_timer = TURN_TO_WALK_DELAY if move_dir != _facing_dir else HOLD_INITIAL_DELAY
			_hold_repeating = false
			_buffered_action = {"kind": "turn_or_move", "dir": move_dir}
			return
		if move_dir != _facing_dir:
			_turn_player_in_place(move_dir)
			_held_dir = move_dir
			_hold_timer = TURN_TO_WALK_DELAY
			_hold_repeating = false
			return
		_held_dir = move_dir
		_hold_timer = HOLD_INITIAL_DELAY
		_hold_repeating = false
		_try_player_move(move_dir)
		return

	# Dedicated in-place 90-degree turn keys: Q (CCW) / E (CW)
	if key_ev.keycode == KEY_Q:
		get_viewport().set_input_as_handled()
		_turn_player_in_place(Vector2i(_facing_dir.y, -_facing_dir.x))
		return
	if key_ev.keycode == KEY_E:
		get_viewport().set_input_as_handled()
		_turn_player_in_place(Vector2i(-_facing_dir.y, _facing_dir.x))
		return

	# Active Skill Input: Space / J
	if key_ev.keycode == KEY_SPACE or key_ev.keycode == KEY_J:
		get_viewport().set_input_as_handled()
		_on_skill_button_pressed()
		return

	# Gameplay discrete controls
	match key_ev.keycode:
		KEY_Z, KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			_do_undo()
		KEY_R:
			get_viewport().set_input_as_handled()
			_do_restart()
		KEY_H:
			get_viewport().set_input_as_handled()
			_do_hint()
		KEY_TAB:
			get_viewport().set_input_as_handled()
			_cycle_next_pokemon()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
			get_viewport().set_input_as_handled()
			var idx: int = 9 if key_ev.keycode == KEY_0 else (key_ev.keycode - KEY_1)
			if _rules != null and idx >= 0 and idx < _rules.party.size():
				switch_pokemon(_rules.party[idx])


func _turn_player_in_place(dir_vec: Vector2i) -> void:
	if dir_vec == Vector2i.ZERO:
		return
	_facing_dir = dir_vec
	_held_dir = Vector2i.ZERO
	_buffered_action.clear()
	if _board_renderer != null:
		_board_renderer.face_direction(dir_vec, true)
	if _audio_manager != null:
		_audio_manager.play_sfx("ui_move", 0.05)


func _on_skill_button_pressed() -> void:
	if _current_screen != Screen.GAMEPLAY or _victory_triggered or _victory_modal_open or _codex_open:
		return
	if _board_renderer != null and _board_renderer.is_animating:
		_buffered_action = {"kind": "skill", "dir": _facing_dir}
	else:
		_try_player_skill(_facing_dir)


func _try_player_move(dir_vec: Vector2i) -> void:
	if _rules == null or _board_renderer == null or _victory_triggered:
		return
	_board_renderer.clear_hint_arrow()
	_facing_dir = dir_vec
	var res: Dictionary = _rules.try_move(dir_vec)
	if not bool(res.get("moved", false)):
		_board_renderer.face_direction(dir_vec, true)
	var is_solved: bool = bool(res.get("solved", false)) or _rules.is_solved()
	if is_solved:
		_victory_triggered = true
		_pending_victory = true
		_buffered_action.clear()
		_held_dir = Vector2i.ZERO
	_refresh_gameplay_hud()
	_apply_action_feedback(res, false)
	_refresh_party_highlights()
	_board_renderer.animate_move_result(res, _rules)


func _try_player_skill(dir_vec: Vector2i) -> void:
	if _rules == null or _board_renderer == null or _victory_triggered:
		return
	_board_renderer.clear_hint_arrow()
	_facing_dir = dir_vec
	_board_renderer.face_direction(dir_vec, true)
	if _rules.has_pp_limit and not _rules.can_cast_skill(_current_pokemon_id):
		var no_pp_info := PokemonActor.get_pokemon_info(_current_pokemon_id)
		var no_pp_sk: String = str(no_pp_info.get("skill_name_zh", "专属技能"))
		if _audio_manager != null:
			_audio_manager.play_sfx("bump", 0.04)
		_set_dialog_state("Sad", "%s PP 已耗尽！快去吃一颗橙橙果补给 PP，或切换其他队友吧！" % no_pp_sk)
		_refresh_gameplay_hud()
		_refresh_party_highlights()
		if _board_renderer.player_actor != null:
			_board_renderer.player_actor.play_action("bump", 1, 1.0)
			_board_renderer.player_actor.show_emote("sweat")
		return
	var res: Dictionary = _rules.try_skill(dir_vec)
	var is_solved: bool = bool(res.get("solved", false)) or _rules.is_solved()
	if is_solved:
		_victory_triggered = true
		_pending_victory = true
		_buffered_action.clear()
		_held_dir = Vector2i.ZERO
	_refresh_gameplay_hud()
	_apply_action_feedback(res, false)
	_refresh_party_highlights()
	_board_renderer.animate_skill_result(res, _rules)


func _apply_action_feedback(res: Dictionary, immediate: bool) -> void:
	var ok: bool = bool(res.get("ok", false))
	var moved: bool = bool(res.get("moved", false))
	var pushed: bool = bool(res.get("pushed", false))
	var skill_used: bool = bool(res.get("skill_used", false))
	var fail_reason: String = str(res.get("fail_reason", ""))
	var reactions_raw: Variant = res.get("reactions", [])
	var reactions: Array = reactions_raw as Array if reactions_raw is Array else []
	var new_in_level_raw: Variant = res.get("new_reactions", [])
	var new_in_level: Array = new_in_level_raw as Array if new_in_level_raw is Array else []

	var gate_changed: bool = bool(res.get("gate_changed", false))
	var gate_open_now: bool = bool(res.get("gate_open_now", false))
	var elec_changed: bool = bool(res.get("elec_gate_changed", false))
	var elec_open_now: bool = bool(res.get("elec_gate_open_now", false))
	var fire_changed: bool = bool(res.get("fire_gate_changed", false))
	var fire_open_now: bool = bool(res.get("fire_gate_open_now", false))
	var any_gate_opened: bool = (gate_changed and gate_open_now) or (elec_changed and elec_open_now) or (fire_changed and fire_open_now)

	var crate_moves_raw: Variant = res.get("crate_moves", [])
	var crate_moves: Array = crate_moves_raw as Array if crate_moves_raw is Array else []
	var goal_locked: bool = false
	var crate_warped: bool = false
	var crate_slid_ice: bool = false
	for cm_var in crate_moves:
		if cm_var is Dictionary:
			var cm: Dictionary = cm_var as Dictionary
			if bool(cm.get("locked_goal", false)):
				goal_locked = true
			if bool(cm.get("warped", false)):
				crate_warped = true
			if bool(cm.get("slid_ice", false)):
				crate_slid_ice = true

	var warped: bool = bool(res.get("player_warped", false)) or crate_warped
	var slid_ice: bool = bool(res.get("player_slid_ice", false)) or crate_slid_ice
	var deadlocked: bool = bool(res.get("deadlocked", false)) or _rules.has_deadlock()
	var solved: bool = bool(res.get("solved", false)) or _rules.is_solved()

	# Record discovered chemistry reactions immediately in SaveManager
	var newly_discovered: Array[String] = []
	if ok and not reactions.is_empty():
		newly_discovered = _save_manager.record_reactions(reactions)
		if not immediate:
			var only_repeat_surf: bool = (
				reactions.size() == 1
				and str(reactions[0]) == "squirtle_surf"
				and newly_discovered.is_empty()
				and not new_in_level.has("squirtle_surf")
			)
			if not only_repeat_surf:
				_show_reaction_toast(reactions, newly_discovered)

	# Sound effects & subtle screen shake
	if not immediate and _audio_manager != null:
		if not ok:
			_audio_manager.play_sfx("bump", 0.04)
		else:
			if not reactions.is_empty():
				_audio_manager.play_reaction_sfx(reactions)
			elif not skill_used:
				if pushed:
					_audio_manager.play_sfx("push", 0.05)
				elif moved:
					_audio_manager.play_sfx("step", 0.06)

			if slid_ice:
				_audio_manager.play_sfx("ice_slide", 0.04)
			if warped and not reactions.has("prism_refraction"):
				_audio_manager.play_sfx("warp", 0.03)
			if any_gate_opened:
				_audio_manager.play_sfx("gate_open", 0.02)
			if goal_locked:
				_audio_manager.play_sfx("goal_lock", 0.02)

			if _board_renderer != null and _has_impact_reaction(reactions):
				_board_renderer.trigger_screen_shake(4.5, 0.14)

	# Dynamic 16-Emotion PMDCollab Portrait + RPG Dialog Bar reaction
	var ate_berry: bool = bool(res.get("ate_berry", false)) or reactions.has("berry_pp_refill")
	var phased: bool = bool(res.get("player_phased", false)) or reactions.has("gengar_shadow_phase")
	var swapped: bool = bool(res.get("player_swapped", false)) or reactions.has("mew_telekinetic_swap")
	var ledge_hopped: bool = bool(res.get("player_ledge_hopped", false)) or reactions.has("ledge_hop")
	var thin_ice_cracked: bool = reactions.has("thin_ice_crack")

	if solved:
		_set_dialog_state("Joyous", "太棒了！全部箱子都稳稳压住了精灵球目标！")
	elif deadlocked:
		var dl_emotion: String = "Teary-Eyed" if _rules.step_count >= 8 else "Worried"
		_set_dialog_state(dl_emotion, "哎呀！箱子好像卡入死角了，按 Z 撤回或按 R 重开试试！")
	elif not ok:
		if fail_reason == "no_pp":
			var pinfo_pp := PokemonActor.get_pokemon_info(_current_pokemon_id)
			var sk_nm_pp: String = str(pinfo_pp.get("skill_name_zh", "专属技能"))
			_set_dialog_state("Sad", "%s PP 已耗尽！快去吃一颗橙橙果补给 PP，或切换其他队友吧！" % sk_nm_pp)
		else:
			var f_msg: String = str(FAIL_REASON_ZH.get(fail_reason, "前面被挡住了，调整站位、切换搭档或按 Space 施放技能试试！"))
			var f_emotion: String = _pick_fail_emotion(fail_reason)
			_set_dialog_state(f_emotion, f_msg)
	elif ate_berry:
		var berry_flavor: String = str(REACTION_FLAVOR_ZH.get("berry_pp_refill", "享用橙橙果！技能 PP +1！"))
		if _rules.has_pp_limit:
			var b_pid: String = str(res.get("berry_pid", _current_pokemon_id))
			if b_pid.is_empty():
				b_pid = _current_pokemon_id
			var b_pinfo := PokemonActor.get_pokemon_info(b_pid)
			berry_flavor = "%s 吃下橙橙果！技能 PP +1（当前 PP:%d）！" % [
				str(b_pinfo.get("name_zh", "搭档")),
				_rules.get_pokemon_pp(b_pid),
			]
		_set_dialog_state("Joyous", berry_flavor)
	elif not reactions.is_empty():
		var primary_r: String = _pick_primary_reaction(reactions)
		var flavor: String = str(REACTION_FLAVOR_ZH.get(primary_r, "触发化学反应：%s！" % _get_reaction_name_zh(primary_r)))
		if elec_changed and elec_open_now:
			flavor += "（电磁闸门已全部开启！）"
		elif fire_changed and fire_open_now:
			flavor += "（烈焰闸门已开启！）"
		elif gate_changed and gate_open_now:
			flavor += "（压力闸门已开启！）"
		var r_emotion: String = _pick_reaction_emotion(primary_r, reactions, phased, swapped, ledge_hopped, thin_ice_cracked)
		_set_dialog_state(r_emotion, flavor)
	elif goal_locked:
		var filled := _rules.get_goals_filled_count()
		var total := _rules.goals.size()
		_set_dialog_state("Happy", "干得漂亮！箱子精准归位！（目标进度 %d / %d）" % [filled, total])
	elif any_gate_opened:
		_set_dialog_state("Inspired", "咔哒！机关启动，能量闸门开启啦！")
	elif warped:
		_set_dialog_state("Surprised", "咻——！超能传送阵折跃成功！")
	elif pushed:
		_set_dialog_state("Determined", "嘿咻！使出怪力稳稳推向前方！")
	elif slid_ice:
		_set_dialog_state("Surprised", "好滑的冰面！一口气滑到前方落脚点！")
	else:
		var info := PokemonActor.get_pokemon_info(_current_pokemon_id)
		_set_dialog_state("Normal", str(info.get("quote", "继续前进，观察元素连携路线吧！")))


func _pick_fail_emotion(fail_reason: String) -> String:
	match fail_reason:
		"no_pp":
			return "Sad"
		"water_requires_squirtle", "heavy_metal_requires_machop", "ledge_wrong_dir", "cannot_switch_on_water", "not_in_party":
			return "Stunned"
		"no_coil_energized", "no_fire_target", "no_water_target", "no_ice_target", "no_pull_target", "no_crate_in_range", "no_swap_target", "nothing_to_vault", "nothing_to_phase", "no_crate_ahead":
			return "Dizzy"
		"blocked", "crate_blocked", "out_of_bounds", "double_shove_blocked", "launch_path_blocked", "launch_landing_blocked", "landing_blocked", "ledge_landing_blocked", "front_blocked", "swap_blocked":
			return "Pain"
		_:
			return "Stunned"


func _pick_reaction_emotion(
	primary_r: String,
	reactions: Array,
	phased: bool,
	swapped: bool,
	ledge_hopped: bool,
	thin_ice_cracked: bool
) -> String:
	if primary_r == "berry_pp_refill":
		return "Joyous"
	if primary_r in ["machop_heavy_push", "machop_double_shove", "machop_power_launch", "lucario_aura_push"]:
		return "Shouting"
	if thin_ice_cracked and primary_r == "thin_ice_crack":
		return "Surprised"
	if swapped or ledge_hopped:
		return "Surprised"
	if phased:
		return "Inspired"
	if reactions.size() >= 2 or primary_r in [
		"prism_refraction",
		"electric_water_circuit",
		"electric_metal_circuit",
		"glaceon_ice_beam",
		"teammate_plate",
		"teammate_bumper",
		"vine_pull_teammate",
		"eevee_vault_teammate",
		"phase_gate_sync",
	]:
		return "Inspired"
	return "Happy"


func _has_impact_reaction(reactions: Array) -> bool:
	for r_var in reactions:
		var r: String = str(r_var)
		if (
			r.begins_with("electric_")
			or r == "thorn_chain_burn"
			or r == "prism_refraction"
			or r == "machop_double_shove"
			or r == "machop_power_launch"
			or r == "lucario_aura_push"
			or r == "glaceon_ice_beam"
			or r == "gengar_shadow_phase"
			or r == "mew_telekinetic_swap"
		):
			return true
	return false


func _pick_primary_reaction(reactions: Array) -> String:
	var priority_order: Array[String] = [
		"berry_pp_refill",
		"prism_refraction",
		"electric_water_circuit",
		"electric_metal_circuit",
		"electric_direct",
		"mew_telekinetic_swap",
		"gengar_shadow_phase",
		"lucario_aura_push",
		"glaceon_ice_beam",
		"vine_pull_teammate",
		"eevee_vault_teammate",
		"teammate_plate",
		"teammate_bumper",
		"phase_gate_sync",
		"thorn_chain_burn",
		"brazier_lit",
		"ignited_torch",
		"ice_melts_to_water",
		"fire_brake_ice",
		"ice_cools_lava",
		"ice_bridge",
		"wood_bridge",
		"squirtle_cool_lava",
		"squirtle_extinguish",
		"squirtle_puddle",
		"machop_double_shove",
		"machop_power_launch",
		"vine_pull",
		"eevee_vault",
		"ledge_hop",
		"thin_ice_crack",
		"wind_metal_shield",
		"machop_heavy_push",
		"squirtle_surf",
	]
	for p_tag: String in priority_order:
		if reactions.has(p_tag):
			return p_tag
	return str(reactions[0])


func _show_reaction_toast(reactions: Array, newly_discovered: Array[String]) -> void:
	if _reaction_toast_panel == null or _reaction_toast_lbl == null or reactions.is_empty():
		return

	var primary_r: String = _pick_primary_reaction(reactions)
	var accent: Color = _get_reaction_color(primary_r)
	var names: Array[String] = []
	for r_var in reactions:
		var r_key: String = str(r_var)
		var nm: String = _get_reaction_name_zh(r_key)
		if not names.has(nm):
			names.append(nm)

	var disc_cnt: int = _save_manager.get_discovered_reaction_count()
	var total_cnt: int = _get_total_reaction_count()
	if not newly_discovered.is_empty():
		var new_nm: String = _get_reaction_name_zh(newly_discovered[0])
		_reaction_toast_lbl.text = "新发现反应：%s (%d/%d)" % [new_nm, disc_cnt, total_cnt]
		_reaction_toast_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
		var new_sb := _make_box(Color(1.0, 0.992, 0.956, 0.98), UI_PIKA_GOLD_BORDER, 2, 11, 16, 6, true)
		new_sb.shadow_size = 9
		_reaction_toast_panel.add_theme_stylebox_override("panel", new_sb)
	else:
		_reaction_toast_lbl.text = "化学反应：%s" % " · ".join(names.slice(0, 3))
		_reaction_toast_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
		var reg_sb := _make_box(Color(1.0, 0.996, 0.976, 0.98), _badge_color_for_white_text(accent), 2, 11, 16, 6, true)
		reg_sb.shadow_size = 8
		_reaction_toast_panel.add_theme_stylebox_override("panel", reg_sb)

	_reaction_toast_panel.visible = true
	_reaction_toast_panel.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_reaction_toast_panel, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.45)
	_toast_tween.tween_property(_reaction_toast_panel, "modulate:a", 0.0, 0.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(func() -> void:
		if is_instance_valid(_reaction_toast_panel):
			_reaction_toast_panel.visible = false
	)


func _on_board_animation_finished() -> void:
	if _current_screen != Screen.GAMEPLAY:
		return
	if _pending_victory:
		_pending_victory = false
		_trigger_victory(false)
		return
	if _victory_triggered or _victory_modal_open or _codex_open:
		return
	if _showcase != null and _showcase.visible:
		return
	if not _buffered_action.is_empty():
		var next_act: Dictionary = _buffered_action.duplicate()
		_buffered_action.clear()
		var kind: String = str(next_act.get("kind", "move"))
		var d_vec: Vector2i = next_act.get("dir", Vector2i.ZERO)
		if kind == "skill":
			_try_player_skill(d_vec)
		elif kind == "turn_or_move" and d_vec != Vector2i.ZERO:
			if d_vec != _facing_dir:
				_turn_player_in_place(d_vec)
			else:
				_try_player_move(d_vec)
		elif d_vec != Vector2i.ZERO:
			_try_player_move(d_vec)


func _do_undo() -> void:
	if _rules == null or _board_renderer == null or _victory_triggered:
		return
	_buffered_action.clear()
	_hold_timer = HOLD_INITIAL_DELAY
	_hold_repeating = false
	_board_renderer.clear_hint_arrow()
	var res: Dictionary = _rules.undo()
	if bool(res.get("undone", false)):
		var prev_poke: String = _current_pokemon_id
		_current_pokemon_id = _rules.active_pokemon
		if _current_pokemon_id != prev_poke:
			_board_renderer.change_pokemon(_current_pokemon_id, _rules.get_tile(_rules.player_pos) == "W", false)
		_board_renderer.sync_instant(_rules, true)
		_audio_manager.play_sfx("undo", 0.03)
		_refresh_gameplay_hud()
		if _rules.has_deadlock():
			_set_dialog_state("Worried", "箱子还在死角里呢，再按 Z 多撤回几步试试！")
		else:
			_set_dialog_state("Sigh", "呼——已撤回上一步！重新规划元素与协战路线吧。")
		_refresh_party_highlights()
	else:
		_audio_manager.play_sfx("bump", 0.02)
		_set_dialog_state("Sigh", "已经回到本关起点啦！")


func _do_restart() -> void:
	if _rules == null or _board_renderer == null:
		return
	_victory_triggered = false
	_pending_victory = false
	_victory_seq += 1
	_victory_modal_open = false
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _reaction_toast_panel != null:
		_reaction_toast_panel.visible = false
	_buffered_action.clear()
	_hold_timer = HOLD_INITIAL_DELAY
	_hold_repeating = false
	_facing_dir = Vector2i.DOWN
	_rules.reset()
	_current_pokemon_id = _rules.active_pokemon
	_board_renderer.clear_hint_arrow()
	_board_renderer.change_pokemon(_current_pokemon_id, _rules.get_tile(_rules.player_pos) == "W", false)
	_board_renderer.sync_instant(_rules, false)
	_board_renderer.face_direction(_facing_dir, false)
	if _board_renderer.player_actor != null:
		_board_renderer.player_actor.play_action("idle", 1, 1.0)
	_audio_manager.play_sfx("undo", -0.04)
	_refresh_gameplay_hud()
	_refresh_party_highlights()
	_set_dialog_state("Determined", "重新开始挑战！这次一定拿下三星纪录！")


func _do_hint() -> void:
	if _rules == null or _board_renderer == null or _victory_triggered:
		return
	var hint: Dictionary = _rules.get_hint_action()
	var lv_data: Dictionary = _levels_by_id.get(_current_level_id, {}) as Dictionary
	var level_tip: String = str(lv_data.get("hint_text_zh", ""))

	if bool(hint.get("has_hint", false)):
		var kind: String = str(hint.get("kind", "move"))
		var rem: int = int(hint.get("remaining_steps", 0))
		_board_renderer.show_hint_action(hint, _rules)
		_audio_manager.play_sfx("ui_confirm", 0.05)

		if kind == "switch":
			var target_pid: String = str(hint.get("target_pokemon", ""))
			var pinfo := PokemonActor.get_pokemon_info(target_pid)
			var pname: String = str(pinfo.get("name_zh", target_pid))
			var party_idx: int = _rules.party.find(target_pid)
			var key_hint: String = ("0" if party_idx == 9 else str(party_idx + 1)) if party_idx >= 0 else str(_get_pokemon_roster_slot(target_pid))
			_set_dialog_state("Inspired", "建议切换搭档为【%s】(按 %s 或 Tab)！(预计剩余 %d 步)" % [pname, key_hint, rem])
			return
		elif kind == "skill":
			var s_dir: Vector2i = hint.get("dir_vec", Vector2i.ZERO)
			var dir_zh: String = str(DIR_NAMES_ZH.get(s_dir, ""))
			var cur_info := PokemonActor.get_pokemon_info(_current_pokemon_id)
			var sk_name: String = str(cur_info.get("skill_name_zh", "专属技能"))
			_set_dialog_state("Inspired", "建议朝【%s】按 Space 释放【%s】！(预计剩余 %d 步)" % [dir_zh, sk_name, rem])
			return
		else:
			var m_dir: Vector2i = hint.get("dir_vec", Vector2i.ZERO)
			var dir_zh: String = str(DIR_NAMES_ZH.get(m_dir, ""))
			_set_dialog_state("Happy", "建议朝【%s】移动！(预计剩余 %d 步) · %s" % [dir_zh, rem, level_tip])
			return

	_board_renderer.clear_hint_arrow()
	_audio_manager.play_sfx("bump", 0.0)
	if str(hint.get("kind", "")) == "undo" or _rules.has_deadlock():
		_set_dialog_state("Teary-Eyed", "当前局势似乎走入死路，建议按 Z 撤回或按 R 重开！提示：%s" % level_tip)
	else:
		_set_dialog_state("Normal", "攻略提示：%s" % level_tip)


func _cycle_next_pokemon() -> void:
	if _rules == null or _rules.party.is_empty():
		return
	if _rules.party.size() == 1:
		_audio_manager.play_sfx("bump", 0.02)
		_set_dialog_state("Normal", "本关为单搭档挑战，发挥【%s】的专属技能吧！" % str(PokemonActor.get_pokemon_info(_current_pokemon_id).get("name_zh", "")))
		return
	var cur_idx: int = _rules.party.find(_current_pokemon_id)
	if cur_idx < 0:
		cur_idx = 0
	var next_idx: int = (cur_idx + 1) % _rules.party.size()
	switch_pokemon(_rules.party[next_idx])


# =============================================================================
# VICTORY CELEBRATION, APPROACH SIGNATURE & MULTI-SOLUTION MODAL
# =============================================================================

func _compute_approach_signature() -> String:
	var cur_p: String = _rules.party[0] if not _rules.party.is_empty() else _rules.active_pokemon
	var used_set: Dictionary = {}
	for tok: String in _rules.action_history:
		if tok.begins_with("P:"):
			cur_p = tok.substr(2)
		else:
			used_set[cur_p] = true
	if used_set.is_empty():
		used_set[_rules.active_pokemon] = true

	var used_list: Array[String] = []
	for k_var in used_set.keys():
		used_list.append(str(k_var))
	used_list.sort()

	var react_list: Array[String] = []
	for r_tag: String in _rules.reactions_triggered:
		react_list.append(r_tag)
	react_list.sort()

	return "R:" + ",".join(react_list) + "|P:" + ",".join(used_list)


func _trigger_victory(immediate: bool) -> void:
	if _victory_modal_open:
		return
	_victory_triggered = true
	_pending_victory = false
	_victory_seq += 1
	var seq: int = _victory_seq
	_buffered_action.clear()
	_held_dir = Vector2i.ZERO

	var lv_data: Dictionary = _levels_by_id.get(_current_level_id, {}) as Dictionary
	var par_steps: int = int(lv_data.get("par_steps", 20))
	var approach_sig: String = _compute_approach_signature()

	var summary: Dictionary = _save_manager.record_clear_detailed(
		_current_level_id,
		_rules.step_count,
		_rules.push_count,
		par_steps,
		_rules.skill_count,
		_rules.reactions_triggered,
		approach_sig
	)

	if not immediate:
		_audio_manager.play_sfx("victory", 0.0)
		if _board_renderer != null:
			_board_renderer.play_victory_celebration()

	_populate_victory_modal(summary, par_steps)

	if immediate:
		_show_victory_modal(false)
	else:
		var delay_timer := get_tree().create_timer(0.60)
		delay_timer.timeout.connect(func() -> void:
			if seq != _victory_seq or _current_screen != Screen.GAMEPLAY:
				return
			_show_victory_modal(true)
		)


func _populate_victory_modal(summary: Dictionary, par_steps: int) -> void:
	var lv_data: Dictionary = _levels_by_id.get(_current_level_id, {}) as Dictionary
	var info := PokemonActor.get_pokemon_info(_current_pokemon_id)
	var title_zh: String = str(lv_data.get("title_zh", ""))
	var earned_stars: int = int(summary.get("stars", 1))
	var is_new_record: bool = bool(summary.get("is_new_record", false))
	var new_reactions: Array = summary.get("new_reactions", []) as Array
	var is_final_level: bool = not _levels_by_id.has(_current_level_id + 1)

	if _victory_title_lbl != null:
		if is_final_level:
			_victory_title_lbl.text = "荣耀通关 · %d关全制霸" % _levels_data.size()
		else:
			_victory_title_lbl.text = "第 %d 关 · %s 通关" % [_current_level_id, title_zh]
	if _victory_new_rec_badge != null:
		_victory_new_rec_badge.visible = is_new_record
	var victory_emotion: String = "Joyous" if earned_stars >= 3 else ("Happy" if earned_stars == 2 else "Inspired")
	if _victory_portrait_rect != null:
		_victory_portrait_rect.texture = PokemonActor.get_portrait_texture(_current_pokemon_id, victory_emotion)
	_set_dialog_state(
		victory_emotion,
		"完美三星大师表现！全部机关精准归位！" if earned_stars >= 3 else (
			"二星精彩通关！再优化几步就能拿下三星！" if earned_stars == 2 else "顺利通关！挑战更少步数冲刺三星吧！"
		)
	)

	for i in range(_victory_star_rects.size()):
		var sr := _victory_star_rects[i]
		var earned := i < earned_stars
		sr.modulate = Color(1.0, 0.96, 0.52, 1.0) if earned else Color(0.55, 0.62, 0.72, 0.30)

	if _victory_quote_lbl != null:
		var star_msg := "完美三星大师表现！" if earned_stars == 3 else ("二星精彩通关！再优化几步就能三星！" if earned_stars == 2 else "顺利通关！挑战更少步数冲刺三星吧！")
		if is_final_level:
			star_msg = "冠军殿堂征服成功！" + star_msg
		_victory_quote_lbl.text = "%s：%s" % [str(info.get("name_zh", "搭档")), star_msg]

	if _victory_stats_lbl != null:
		_victory_stats_lbl.text = "步数 %d 步  |  推箱 %d 次  |  技能 %d 次  |  三星线 <=%d 步" % [
			_rules.step_count,
			_rules.push_count,
			_rules.skill_count,
			par_steps,
		]

	# Triggered chemistry reaction pills (up to 6, light-tinted with crisp dark text)
	if _victory_reactions_box != null:
		for ch in _victory_reactions_box.get_children():
			ch.queue_free()
		var run_reacts: Array[String] = _rules.reactions_triggered
		_victory_reactions_box.visible = not run_reacts.is_empty()
		var max_show: int = mini(6, run_reacts.size())
		for ri in range(max_show):
			var r_key: String = run_reacts[ri]
			var r_col: Color = _badge_color_for_white_text(_get_reaction_color(r_key))
			var is_new_r: bool = new_reactions.has(r_key)
			var pill := PanelContainer.new()
			var pill_bg := UI_PIKA_GOLD_BG if is_new_r else r_col.lerp(UI_SURFACE_WHITE, 0.85)
			var pill_border := UI_PIKA_GOLD_BORDER if is_new_r else r_col.lerp(UI_BORDER_CRISP, 0.30)
			pill.add_theme_stylebox_override("panel", _make_box(pill_bg, pill_border, 2 if is_new_r else 1, 7, 9, 3))
			var lbl := Label.new()
			lbl.text = ("新 · " if is_new_r else "") + _get_reaction_name_zh(r_key)
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", Color(0.58, 0.32, 0.02) if is_new_r else UI_INK_PRIMARY)
			pill.add_child(lbl)
			_victory_reactions_box.add_child(pill)

	# Multi-solution sanctuary showcase banner
	var is_multi: bool = bool(lv_data.get("multi_solution", false))
	var total_approaches: int = int(lv_data.get("approach_count", 1))
	if _victory_multi_panel != null and _victory_multi_lbl != null:
		_victory_multi_panel.visible = is_multi and total_approaches > 1
		if _victory_multi_panel.visible:
			var found_cnt: int = maxi(1, int(summary.get("approaches_found_count", _save_manager.get_level_approaches_count(_current_level_id))))
			var new_tag: String = "  |  新解法达成" if bool(summary.get("is_new_approach", false)) else ""
			_victory_multi_lbl.text = "多解法圣殿：本关共有 %d 种思路 · 你已发现 %d 种%s" % [total_approaches, found_cnt, new_tag]

	if _victory_next_btn != null:
		if not is_final_level:
			_victory_next_btn.text = "下一关 (Enter)"
		else:
			_victory_next_btn.text = "荣耀凯旋 · 返回选关"


func _show_victory_modal(animate: bool) -> void:
	if _victory_overlay == null:
		return
	_victory_modal_open = true
	_victory_overlay.visible = true
	if animate:
		if _victory_tween != null and _victory_tween.is_valid():
			_victory_tween.kill()
		_victory_overlay.modulate.a = 0.0
		_victory_tween = create_tween()
		_victory_tween.tween_property(_victory_overlay, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_victory_overlay.modulate.a = 1.0


func _on_victory_next_pressed() -> void:
	_audio_manager.play_sfx("ui_confirm", 0.02)
	if _levels_by_id.has(_current_level_id + 1):
		start_level(_current_level_id + 1)
	else:
		show_stage_select()


# =============================================================================
# HUD, DIALOG, BIOME & AUDIO SYNC HELPERS
# =============================================================================

func _apply_gameplay_biome_style(biome_id: String) -> void:
	var meta: Dictionary = BIOME_META.get(biome_id, BIOME_META["viridian_forest"])
	var top_col: Color = meta["top"]
	var bot_col: Color = meta["bottom"]
	var accent: Color = meta["accent"]
	var badge_col: Color = meta["badge"]

	if _game_backdrop != null:
		_game_backdrop.set_colors(top_col, bot_col, accent)
	if _board_frame != null:
		_board_frame.add_theme_stylebox_override("panel", _make_box(Color(1.0, 1.0, 1.0, 0.72), accent.lerp(UI_BORDER_CRISP, 0.45), 2, 12, 6, 6, true))
	if _hud_biome_panel != null:
		_hud_biome_panel.add_theme_stylebox_override("panel", _make_box(badge_col, badge_col.darkened(0.16), 1, 8, 7, 3))
	if _hud_biome_lbl != null:
		_hud_biome_lbl.text = str(meta.get("name_zh", biome_id))
	if _hud_biome_icon != null:
		var icon_tex := _load_item_texture(str(meta.get("icon", "")))
		_hud_biome_icon.texture = icon_tex if icon_tex != null else _tex_pokeball


func _refresh_gameplay_hud() -> void:
	if _rules == null:
		return
	var lv_data: Dictionary = _levels_by_id.get(_current_level_id, {}) as Dictionary
	var par_steps: int = int(lv_data.get("par_steps", 20))
	var filled: int = _rules.get_goals_filled_count()
	var total_goals: int = _rules.goals.size()

	if _hud_level_title_lbl != null:
		_hud_level_title_lbl.text = "第%d关 · %s" % [_current_level_id, str(lv_data.get("title_zh", ""))]
	if _hud_steps_lbl != null:
		_hud_steps_lbl.text = "步 %d" % _rules.step_count
		_hud_steps_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY if _rules.step_count <= par_steps else Color(0.76, 0.20, 0.12))
	if _hud_pushes_lbl != null:
		_hud_pushes_lbl.text = "推 %d" % _rules.push_count
	if _hud_skills_lbl != null:
		_hud_skills_lbl.text = "技 %d" % _rules.skill_count
	if _hud_par_lbl != null:
		_hud_par_lbl.text = "三星 <=%d" % par_steps
	if _hud_goals_lbl != null:
		_hud_goals_lbl.text = "目标 %d/%d" % [filled, total_goals]
		_hud_goals_lbl.add_theme_color_override("font_color", Color(0.68, 0.42, 0.02) if (total_goals > 0 and filled == total_goals) else Color(0.08, 0.48, 0.24))

	# Dynamic contextual V3 mechanism pills (coils / braziers / squirtle puddles / phase parity / squad)
	if _hud_mech_pill != null and _hud_mech_lbl != null:
		var parts: Array[String] = []
		var coil_cnt: Vector2i = _rules.get_coil_counts()
		if coil_cnt.y > 0:
			parts.append("线圈 %d/%d" % [coil_cnt.x, coil_cnt.y])
		var brazier_cnt: Vector2i = _rules.get_brazier_counts()
		if brazier_cnt.y > 0:
			parts.append("圣火 %d/%d" % [brazier_cnt.x, brazier_cnt.y])
		var puddle_cnt: int = _rules.get_puddle_count()
		if puddle_cnt > 0 or (_rules.party.has(LevelRules.POKE_SQUIRTLE) and parts.is_empty()):
			parts.append("水洼 %d/%d" % [puddle_cnt, LevelRules.MAX_SQUIRTLE_PUDDLES])

		_hud_mech_pill.visible = not parts.is_empty()
		if _hud_mech_pill.visible:
			_hud_mech_lbl.text = " | ".join(parts)

	if _hud_phase_pill != null and _hud_phase_lbl != null:
		_hud_phase_pill.visible = _rules.has_phase_gates
		if _hud_phase_pill.visible:
			if _rules.is_phase_even_open():
				_hud_phase_lbl.text = "偶门开"
				_hud_phase_lbl.add_theme_color_override("font_color", Color.WHITE)
				_hud_phase_pill.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.56, 0.74), Color(0.04, 0.40, 0.54), 1, 8, 8, 4))
			else:
				_hud_phase_lbl.text = "奇门开"
				_hud_phase_lbl.add_theme_color_override("font_color", Color.WHITE)
				_hud_phase_pill.add_theme_stylebox_override("panel", _make_box(Color(0.76, 0.22, 0.64), Color(0.56, 0.14, 0.48), 1, 8, 8, 4))

	if _hud_squad_pill != null:
		_hud_squad_pill.visible = _rules.is_squad_mode

	# Active Skill Move Button in Party Panel tinted with active Pokemon's type color + V3 PP indicator
	if _hud_skill_btn != null:
		var pinfo := PokemonActor.get_pokemon_info(_current_pokemon_id)
		var type_zh: String = str(pinfo.get("type", ""))
		var type_col := _get_type_color(type_zh)
		var sk_name: String = str(pinfo.get("skill_name_zh", "技能"))
		if _rules.has_pp_limit:
			var cur_pp: int = _rules.get_pokemon_pp(_current_pokemon_id)
			var init_pp: int = int(_rules.initial_skill_pp.get(_current_pokemon_id, cur_pp))
			_hud_skill_btn.text = "%s [Space]\nPP %d / %d" % [sk_name, cur_pp, init_pp]
			if cur_pp <= 0:
				_style_btn(_hud_skill_btn, Color(0.58, 0.26, 0.28), Color(0.52, 0.22, 0.24), Color(0.42, 0.16, 0.18), Color(1.0, 0.90, 0.90), 2, 10, 8, 4)
			else:
				_style_btn(_hud_skill_btn, type_col, type_col.darkened(0.10), type_col.darkened(0.24), Color.WHITE, 2, 10, 8, 4)
		else:
			_hud_skill_btn.text = "%s\n[Space] 释放技能" % sk_name
			_style_btn(_hud_skill_btn, type_col, type_col.darkened(0.10), type_col.darkened(0.24), Color.WHITE, 2, 10, 8, 4)


func _refresh_party_highlights() -> void:
	if _rules == null:
		return
	for pid_var in _party_buttons.keys():
		var pid: String = str(pid_var)
		var entry: Dictionary = _party_buttons[pid] as Dictionary
		var slot: PanelContainer = entry["slot"]
		var n_lbl: Label = entry["name_lbl"]
		var sk_lbl: Label = entry["skill_lbl"]
		var key_pill: PanelContainer = entry["key_pill"]
		var key_lbl: Label = entry["key_lbl"]
		var p_frame: PanelContainer = entry["portrait_frame"]
		var p_rect: TextureRect = entry["portrait_rect"]
		var squad_pill: PanelContainer = entry["squad_pill"]
		var squad_lbl: Label = entry["squad_lbl"]
		var pp_pill: PanelContainer = entry["pp_pill"]
		var pp_lbl: Label = entry["pp_lbl"]
		var sk_name: String = str(entry["skill_name"])
		var type_col: Color = entry.get("type_col", UI_TRAINER_BLUE) as Color
		var is_active: bool = (pid == _current_pokemon_id)
		var pos: Vector2i = _rules.get_pokemon_pos(pid)
		var tile_under: String = _rules.get_tile(pos)

		if is_active:
			slot.add_theme_stylebox_override("panel", _make_box(UI_PIKA_GOLD_BG, UI_PIKA_GOLD_BORDER, 2, 9, 6, 5, true))
			slot.modulate = Color.WHITE
			n_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
			sk_lbl.text = sk_name
			sk_lbl.add_theme_color_override("font_color", type_col.darkened(0.16))
			key_pill.add_theme_stylebox_override("panel", _make_box(UI_PIKA_GOLD_BORDER, UI_PIKA_GOLD_BORDER.darkened(0.16), 1, 5, 2, 1))
			key_lbl.add_theme_color_override("font_color", Color.WHITE)
			var active_border: Color = type_col if _current_dialog_emotion == "Normal" else (EMOTION_FRAME_COLORS.get(_current_dialog_emotion, type_col) as Color)
			p_frame.add_theme_stylebox_override("panel", _make_box(active_border.lerp(UI_SURFACE_WHITE, 0.90), active_border, 2, 7, 2, 2))
			p_rect.texture = PokemonActor.get_portrait_texture(pid, _current_dialog_emotion)
		else:
			slot.add_theme_stylebox_override("panel", _make_box(Color(0.972, 0.980, 0.992), UI_BORDER_CRISP, 1, 9, 6, 5))
			slot.modulate = Color.WHITE
			n_lbl.add_theme_color_override("font_color", UI_INK_PRIMARY)
			sk_lbl.text = sk_name
			sk_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
			key_pill.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_PILL, UI_BORDER_CRISP, 1, 5, 2, 1))
			key_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
			p_frame.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_WHITE, type_col.lerp(UI_BORDER_CRISP, 0.35), 1, 7, 2, 2))
			var parked_emo: String = "Happy" if (_rules.is_squad_mode and tile_under == "p") else "Normal"
			p_rect.texture = PokemonActor.get_portrait_texture(pid, parked_emo)

		# Squad Co-op live status tag (crisp Pokemon Center pills, zero emojis)
		squad_pill.visible = _rules.is_squad_mode
		if _rules.is_squad_mode:
			if is_active:
				squad_lbl.text = "操控中"
				squad_lbl.add_theme_color_override("font_color", Color.WHITE)
				squad_pill.add_theme_stylebox_override("panel", _make_box(UI_TRAINER_BLUE, UI_TRAINER_BLUE_BORDER, 1, 5, 4, 1))
			elif tile_under == "p":
				squad_lbl.text = "踩压板"
				squad_lbl.add_theme_color_override("font_color", Color(0.06, 0.42, 0.20))
				squad_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.97, 0.91), Color(0.16, 0.62, 0.34), 1, 5, 4, 1))
			elif tile_under == "W":
				squad_lbl.text = "冲浪中"
				squad_lbl.add_theme_color_override("font_color", Color(0.08, 0.36, 0.72))
				squad_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.95, 1.0), Color(0.22, 0.56, 0.90), 1, 5, 4, 1))
			else:
				squad_lbl.text = "待命中"
				squad_lbl.add_theme_color_override("font_color", UI_INK_SECONDARY)
				squad_pill.add_theme_stylebox_override("panel", _make_box(UI_SURFACE_PILL, UI_BORDER_CRISP, 1, 5, 4, 1))

		# Skill PP live pill
		pp_pill.visible = _rules.has_pp_limit
		if _rules.has_pp_limit:
			var cur_pp: int = _rules.get_pokemon_pp(pid)
			var init_pp: int = int(_rules.initial_skill_pp.get(pid, cur_pp))
			if cur_pp <= 0:
				pp_lbl.text = "PP 0"
				pp_lbl.add_theme_color_override("font_color", Color(0.72, 0.12, 0.12))
				pp_pill.add_theme_stylebox_override("panel", _make_box(Color(0.99, 0.90, 0.90), UI_POKE_RED, 1, 5, 5, 1))
			elif cur_pp == 1:
				pp_lbl.text = "PP %d/%d" % [cur_pp, init_pp]
				pp_lbl.add_theme_color_override("font_color", Color(0.60, 0.34, 0.02))
				pp_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.95, 0.84), UI_PIKA_GOLD_BORDER, 1, 5, 5, 1))
			else:
				pp_lbl.text = "PP %d/%d" % [cur_pp, init_pp]
				pp_lbl.add_theme_color_override("font_color", Color(0.06, 0.40, 0.32))
				pp_pill.add_theme_stylebox_override("panel", _make_box(Color(0.88, 0.97, 0.94), Color(0.14, 0.62, 0.48), 1, 5, 5, 1))


func _set_dialog_state(emotion: String, message: String) -> void:
	_current_dialog_emotion = emotion
	var info := PokemonActor.get_pokemon_info(_current_pokemon_id)
	var type_zh: String = str(info.get("type", ""))
	var type_col := _get_type_color(type_zh)
	var sk_name: String = str(info.get("skill_name_zh", "专属技能"))
	var sk_short: String = str(info.get("skill_short_zh", ""))

	var border_col: Color = type_col if emotion == "Normal" else (EMOTION_FRAME_COLORS.get(emotion, type_col) as Color)
	var bg_tint: Color = border_col.lerp(UI_SURFACE_WHITE, 0.92)
	bg_tint.a = 1.0

	if _dialog_portrait_rect != null:
		_dialog_portrait_rect.texture = PokemonActor.get_portrait_texture(_current_pokemon_id, emotion)
	if _dialog_portrait_frame != null:
		_dialog_portrait_frame.add_theme_stylebox_override("panel", _make_box(bg_tint, border_col, 2, 8, 3, 3))
	if _dialog_name_lbl != null:
		_dialog_name_lbl.text = str(info.get("name_zh", "搭档"))
	if _dialog_type_panel != null:
		_dialog_type_panel.add_theme_stylebox_override("panel", _make_box(type_col, type_col.darkened(0.16), 1, 6, 7, 1))
	if _dialog_type_lbl != null:
		_dialog_type_lbl.text = type_zh + "系"
	if _dialog_skill_panel != null and _dialog_skill_lbl != null:
		_dialog_skill_panel.add_theme_stylebox_override("panel", _make_box(type_col.lerp(UI_SURFACE_WHITE, 0.90), type_col.lerp(UI_BORDER_CRISP, 0.45), 1, 6, 9, 2))
		_dialog_skill_lbl.text = "[Space] %s：%s" % [sk_name, sk_short]
		_dialog_skill_lbl.add_theme_color_override("font_color", type_col.darkened(0.28))
	if _dialog_text_lbl != null:
		_dialog_text_lbl.text = message

	# Mirror expressive emotion portrait on the active partner card in the right panel
	if _party_buttons.has(_current_pokemon_id):
		var active_entry: Dictionary = _party_buttons[_current_pokemon_id] as Dictionary
		var p_rect: TextureRect = active_entry.get("portrait_rect", null) as TextureRect
		var p_frame: PanelContainer = active_entry.get("portrait_frame", null) as PanelContainer
		if p_rect != null:
			p_rect.texture = PokemonActor.get_portrait_texture(_current_pokemon_id, emotion)
		if p_frame != null:
			p_frame.add_theme_stylebox_override("panel", _make_box(bg_tint, border_col, 2, 7, 2, 2))


func _fit_board_to_viewport() -> void:
	if _board_viewport == null or _board_renderer == null:
		return
	var sz := _board_viewport.size
	if sz.x > 16.0 and sz.y > 16.0:
		_board_renderer.fit_to_rect(Rect2(Vector2.ZERO, sz))


func _toggle_bgm() -> void:
	var next_v := not _audio_manager.bgm_enabled
	_audio_manager.set_bgm_enabled(next_v)
	_save_manager.bgm_enabled = next_v
	_save_manager.save()
	_audio_manager.play_sfx("ui_confirm", 0.0)
	_refresh_audio_buttons()


func _toggle_sfx() -> void:
	var next_v := not _audio_manager.sfx_enabled
	_audio_manager.set_sfx_enabled(next_v)
	_save_manager.sfx_enabled = next_v
	_save_manager.save()
	if next_v:
		_audio_manager.play_sfx("ui_confirm", 0.0)
	_refresh_audio_buttons()


func _toggle_mute() -> void:
	var any_on := _audio_manager.bgm_enabled or _audio_manager.sfx_enabled
	if any_on:
		_last_muted_bgm_state = _audio_manager.bgm_enabled
		_last_muted_sfx_state = _audio_manager.sfx_enabled
		_audio_manager.set_bgm_enabled(false)
		_audio_manager.set_sfx_enabled(false)
	else:
		_audio_manager.set_bgm_enabled(_last_muted_bgm_state if _last_muted_bgm_state or _last_muted_sfx_state else true)
		_audio_manager.set_sfx_enabled(_last_muted_sfx_state if _last_muted_bgm_state or _last_muted_sfx_state else true)
		_audio_manager.play_sfx("ui_confirm", 0.0)
	_save_manager.bgm_enabled = _audio_manager.bgm_enabled
	_save_manager.sfx_enabled = _audio_manager.sfx_enabled
	_save_manager.save()
	_refresh_audio_buttons()


func _refresh_audio_buttons() -> void:
	if _audio_manager == null:
		return
	if _title_bgm_btn != null:
		if _audio_manager.bgm_enabled:
			_title_bgm_btn.text = "音乐: 开"
			_style_btn(_title_bgm_btn, Color(0.96, 0.72, 0.12), Color(1.0, 0.79, 0.24), Color(0.74, 0.48, 0.04), Color(0.24, 0.13, 0.02), 2, 11, 10, 6)
		else:
			_title_bgm_btn.text = "音乐: 关"
			_style_btn(_title_bgm_btn, Color(0.42, 0.48, 0.56), Color(0.36, 0.42, 0.50), Color(0.28, 0.33, 0.40), Color.WHITE, 2, 11, 10, 6)
	if _title_sfx_btn != null:
		if _audio_manager.sfx_enabled:
			_title_sfx_btn.text = "音效: 开"
			_style_btn(_title_sfx_btn, Color(0.94, 0.50, 0.14), Color(0.98, 0.58, 0.22), Color(0.72, 0.34, 0.06), Color.WHITE, 2, 11, 10, 6)
		else:
			_title_sfx_btn.text = "音效: 关"
			_style_btn(_title_sfx_btn, Color(0.42, 0.48, 0.56), Color(0.36, 0.42, 0.50), Color(0.28, 0.33, 0.40), Color.WHITE, 2, 11, 10, 6)
	if _hud_mute_btn != null:
		var muted := (not _audio_manager.bgm_enabled) and (not _audio_manager.sfx_enabled)
		_hud_mute_btn.text = "已静 M" if muted else "静音 M"
		if muted:
			_style_btn(_hud_mute_btn, Color(0.56, 0.22, 0.24), Color(0.48, 0.18, 0.20), Color(0.38, 0.12, 0.14), Color.WHITE, 2, 8, 9, 4)
		else:
			_style_btn(_hud_mute_btn, Color(0.36, 0.44, 0.55), Color(0.29, 0.36, 0.46), Color(0.21, 0.27, 0.36), Color.WHITE, 2, 8, 9, 4)


func _on_showcase_closed() -> void:
	if _current_screen == Screen.TITLE:
		_refresh_title_screen()
	elif _current_screen == Screen.GAMEPLAY:
		_refresh_party_highlights()


func _on_showcase_pokemon_selected(pokemon_id: String) -> void:
	switch_pokemon(pokemon_id)
