class_name ActionShowcase
extends Control

## Interactive V3.0 Pokédex Showcase ("宝可梦全能图鉴检视台 · 10搭档 × 16动作 × 16表情")
## Displays a 2.5x zoomed Hero Pedestal, compact active-emotion portrait + V3 elemental skill bar,
## 8-direction compass, 4x4 16-animation selector, 260px 10-Pokemon ScrollContainer roster,
## and a tabbed Right Column switching between the 2x4 8-Direction Live Sync Matrix
## and the 4x4 16-Emotion Authentic PMDCollab Portrait Gallery.

signal closed
signal pokemon_selected(pokemon_id: String)

const DIR8_DEFAULT_NAMES_ZH: Array[String] = [
	"正面 (南)",
	"右前 (东南)",
	"右侧 (东)",
	"右后 (东北)",
	"背面 (北)",
	"左后 (西北)",
	"左侧 (西)",
	"左前 (西南)",
]

const DIR8_SHORT_LABELS: Array[String] = [
	"↓ 南",
	"↘ 东南",
	"→ 东",
	"↗ 东北",
	"↑ 北",
	"↖ 西北",
	"← 西",
	"↙ 西南",
]

## Maps compass 3x3 layout indices to Dir8 values (-1 = center hub button)
## Row 0: NW(5), N(4), NE(3)
## Row 1: W(6), CENTER(-1), E(2)
## Row 2: SW(7), S(0), SE(1)
const COMPASS_GRID_DIRS: Array[int] = [
	5, 4, 3,
	6, -1, 2,
	7, 0, 1,
]

## 16 Authentic PMDCollab Animations (4x4 compact action grid; keys 1-8 map to indices 0-7)
const ACTION_DEFS: Array[Dictionary] = [
	{"id": "idle", "sheet": "Idle", "btn_label": "待机 Idle", "name_zh": "待机"},
	{"id": "walk", "sheet": "Walk", "btn_label": "行走 Walk", "name_zh": "行走"},
	{"id": "push", "sheet": "Attack", "btn_label": "推箱 Attack", "name_zh": "推箱发力"},
	{"id": "charge", "sheet": "Charge", "btn_label": "蓄力 Charge", "name_zh": "怪力蓄力"},
	{"id": "bump", "sheet": "Hurt", "btn_label": "受挫 Hurt", "name_zh": "撞墙受挫"},
	{"id": "victory", "sheet": "Hop", "btn_label": "欢呼 Hop", "name_zh": "胜利欢呼"},
	{"id": "rotate", "sheet": "Rotate", "btn_label": "旋转 Rotate", "name_zh": "360°旋转"},
	{"id": "skill", "sheet": "Skill", "btn_label": "技能 Skill", "name_zh": "专属技能"},
	{"id": "sleep", "sheet": "Sleep", "btn_label": "打盹 Sleep", "name_zh": "打盹小憩"},
	{"id": "wake", "sheet": "Wake", "btn_label": "惊醒 Wake", "name_zh": "精神惊醒"},
	{"id": "eat", "sheet": "Eat", "btn_label": "吃果 Eat", "name_zh": "啃树果"},
	{"id": "pose", "sheet": "Pose", "btn_label": "摆姿 Pose", "name_zh": "帅气摆姿"},
	{"id": "leap", "sheet": "LeapForth", "btn_label": "飞跃 Leap", "name_zh": "奋力飞跃"},
	{"id": "swing", "sheet": "Swing", "btn_label": "旋身 Swing", "name_zh": "旋身横扫"},
	{"id": "double", "sheet": "Double", "btn_label": "连击 Double", "name_zh": "二段连击"},
	{"id": "pull", "sheet": "Pull", "btn_label": "牵引 Pull", "name_zh": "用力牵引"},
]

## 16 Authentic PMDCollab Community Portrait Emotions (4x4 gallery)
const EMOTION_DEFS: Array[Dictionary] = [
	{"id": "Normal", "name_zh": "正常", "line": "状态平稳，随时准备出发推箱！"},
	{"id": "Happy", "name_zh": "开心", "line": "推箱步数创新低，心情美滋滋！"},
	{"id": "Joyous", "name_zh": "欢喜", "line": "全目标点亮！太棒啦，击掌庆祝！"},
	{"id": "Inspired", "name_zh": "振奋", "line": "灵光一闪！我想到绝妙的解法了！"},
	{"id": "Determined", "name_zh": "坚定", "line": "眼神锁定目标，这一推绝不失手！"},
	{"id": "Worried", "name_zh": "担忧", "line": "咦…这个箱子推进死角不会卡住吧？"},
	{"id": "Surprised", "name_zh": "惊讶", "line": "哇！机关居然还能这样连锁触发！"},
	{"id": "Stunned", "name_zh": "呆住", "line": "等等…刚刚发生了什么，大脑宕机中…"},
	{"id": "Dizzy", "name_zh": "晕眩", "line": "在传送阵里转得晕头转向啦…"},
	{"id": "Sigh", "name_zh": "叹气", "line": "呼…深呼吸一下，按 Z 悔棋重新来过。"},
	{"id": "Angry", "name_zh": "生气", "line": "可恶的逆风机关！看我用技能冲过去！"},
	{"id": "Pain", "name_zh": "吃痛", "line": "哎哟！一头撞在硬邦邦的石墙上了！"},
	{"id": "Sad", "name_zh": "难过", "line": "呜…差一步就能三星通关了…"},
	{"id": "Crying", "name_zh": "哭泣", "line": "哇啊啊！不小心把关键木箱推偏啦！"},
	{"id": "Shouting", "name_zh": "呐喊", "line": "全力释放专属技能——就是现在！"},
	{"id": "Teary-Eyed", "name_zh": "含泪", "line": "眼眶湿润…这关终于解开太感动了！"},
]

const ACTION_DEFAULT_EMOTION: Dictionary = {
	"idle": "Normal",
	"walk": "Happy",
	"push": "Determined",
	"charge": "Inspired",
	"bump": "Pain",
	"victory": "Joyous",
	"rotate": "Dizzy",
	"skill": "Shouting",
	"sleep": "Sigh",
	"wake": "Surprised",
	"eat": "Happy",
	"pose": "Inspired",
	"leap": "Determined",
	"swing": "Angry",
	"double": "Shouting",
	"pull": "Worried",
}

const AUTO_TOUR_INTERVAL := 0.8

# Authentic Red & White Pokédex Light Palette
const COL_DIM_OVERLAY := Color(0.08, 0.14, 0.24, 0.45)
const COL_POKEDEX_RED := Color(0.86, 0.16, 0.16, 1.0)
const COL_POKEDEX_RED_DARK := Color(0.72, 0.11, 0.11, 1.0)
const COL_POKEDEX_RED_SOFT := Color(0.996, 0.949, 0.949, 1.0)
const COL_SURFACE_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const COL_SURFACE_ALABASTER := Color(0.955, 0.968, 0.986, 1.0)
const COL_SURFACE_TRAY := Color(0.965, 0.976, 0.990, 1.0)
const COL_SURFACE_SKY_IVORY := Color(0.945, 0.965, 0.988, 1.0)
const COL_SURFACE_HOVER := Color(0.933, 0.961, 0.996, 1.0)
const COL_BORDER_HAIRLINE := Color(0.796, 0.835, 0.882, 1.0)
const COL_BORDER_SUBTLE := Color(0.886, 0.910, 0.941, 1.0)
const COL_INK_PRIMARY := Color(0.114, 0.114, 0.122, 1.0)
const COL_INK_SECONDARY := Color(0.278, 0.333, 0.412, 1.0)
const COL_INK_MUTED := Color(0.392, 0.455, 0.545, 1.0)
const COL_TRAINER_BLUE := Color(0.145, 0.388, 0.922, 1.0)
const COL_TRAINER_BLUE_HOVER := Color(0.114, 0.306, 0.847, 1.0)
const COL_BLUE_TINT_BG := Color(0.937, 0.965, 1.0, 1.0)
const COL_BLUE_TINT_BORDER := Color(0.576, 0.773, 0.992, 1.0)
const COL_PIKA_CREAM := Color(1.0, 0.984, 0.922, 1.0)
const COL_PIKA_CREAM_HOVER := Color(0.996, 0.953, 0.780, 1.0)
const COL_AMBER_BORDER := Color(0.961, 0.620, 0.043, 1.0)
const COL_AMBER_INK := Color(0.706, 0.325, 0.035, 1.0)
const COL_GRASS_GREEN := Color(0.086, 0.639, 0.290, 1.0)
const COL_GRASS_GREEN_HOVER := Color(0.082, 0.502, 0.239, 1.0)
const COL_LOCKED_BG := Color(0.976, 0.937, 0.941, 1.0)
const COL_LOCKED_BORDER := Color(0.863, 0.690, 0.706, 1.0)
const COL_LOCKED_INK := Color(0.608, 0.267, 0.306, 1.0)

var _ui_built: bool = false
var _roster: Array = []
var _current_pokemon_id: String = "0025"
var _current_action: String = "idle"
var _current_dir8: int = 0
var _current_emotion: String = "Normal"
var _right_tab: int = 0 # 0 = 8-Direction Matrix, 1 = 16-Emotion Gallery
var _emotion_zoom_open: bool = false
var _allowed_party: Array[String] = []
var _select_feedback_seq: int = 0
var _auto_tour: bool = false
var _auto_tour_timer: float = 0.0
var _audio_manager: AudioManager = null

var _main_frame: PanelContainer = null
var _select_btn: Button = null
var _close_btn: Button = null
var _roster_scroll: ScrollContainer = null
var _poke_cards: Dictionary = {} # id -> PanelContainer
var _poke_locked_badges: Dictionary = {} # id -> PanelContainer

var _hero_stage: PedestalStage = null
var _hero_actor: PokemonActor = null
var _hero_dex_label: Label = null
var _hero_status_label: Label = null
var _readout_label: Label = null

var _skill_info_panel: PanelContainer = null
var _center_emotion_frame: PanelContainer = null
var _center_emotion_rect: TextureRect = null
var _center_emotion_label: Label = null
var _skill_title_label: Label = null
var _skill_short_badge: PanelContainer = null
var _skill_short_label: Label = null
var _skill_desc_label: Label = null

var _compass_buttons: Dictionary = {} # dir8 -> Button
var _compass_center_btn: Button = null
var _auto_tour_btn: Button = null
var _action_buttons: Dictionary = {} # action_id -> Button

# Right Column: Tab Toggle + Matrix View + 16-Emotion Gallery View
var _tab_matrix_btn: Button = null
var _tab_emotion_btn: Button = null
var _matrix_view: VBoxContainer = null
var _matrix_sub_label: Label = null
var _grid_cells: Array[PanelContainer] = []
var _grid_slots: Array[Control] = []
var _grid_actors: Array[PokemonActor] = []
var _grid_labels: Array[Label] = []

var _emotion_view: VBoxContainer = null
var _emotion_grid_wrapper: VBoxContainer = null
var _emotion_grid_hint_label: Label = null
var _emotion_cells: Dictionary = {} # emotion_id -> PanelContainer
var _emotion_rects: Dictionary = {} # emotion_id -> TextureRect
var _emotion_zh_labels: Dictionary = {} # emotion_id -> Label
var _emotion_en_labels: Dictionary = {} # emotion_id -> Label
var _spotlight_panel: PanelContainer = null
var _spotlight_frame: PanelContainer = null
var _spotlight_rect: TextureRect = null
var _spotlight_title_label: Label = null
var _spotlight_line_label: Label = null

var _emotion_zoom_panel: PanelContainer = null
var _zoom_frame: PanelContainer = null
var _zoom_rect: TextureRect = null
var _zoom_title_label: Label = null
var _zoom_sub_label: Label = null
var _zoom_line_label: Label = null

var _open_tween: Tween = null
var _emotion_tween: Tween = null


## Custom Control that renders the Bright Daylight Pokémon Gym Arena Pedestal
class PedestalStage extends Control:
	var active_dir8: int = 0
	var accent_color: Color = Color(0.96, 0.77, 0.16, 1.0)
	var skill_aura_active: bool = false
	var skill_aura_strength: float = 0.0
	var pulse_time: float = 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		pulse_time += delta
		var target_aura: float = 1.0 if skill_aura_active else 0.0
		skill_aura_strength = move_toward(skill_aura_strength, target_aura, delta * 5.0)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 10.0 or h <= 10.0:
			return

		var cx := w * 0.5
		var pedestal_y := h * 0.67
		var pulse := 0.5 + 0.5 * sin(pulse_time * 3.0)
		var skill_pulse := 0.5 + 0.5 * sin(pulse_time * 6.5)
		var aura := skill_aura_strength

		# Soft airy sky-white gradient (#EBF4FF -> #F8FBFF)
		var top_sky := Color(0.922, 0.957, 1.0, 1.0)
		var bot_sky := Color(0.973, 0.984, 1.0, 1.0)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([top_sky, top_sky, bot_sky, bot_sky])
		)

		# Subtle sky-blue tactical grid (rgba(37, 99, 235, 0.08))
		var grid_col := Color(0.145, 0.388, 0.922, 0.08)
		var step := 28.0
		var gx := fmod(cx, step)
		while gx < w:
			draw_line(Vector2(gx, 0.0), Vector2(gx, h), grid_col, 1.0)
			gx += step
		var gy := fmod(pedestal_y, step)
		while gy < h:
			draw_line(Vector2(0.0, gy), Vector2(w, gy), grid_col, 1.0)
			gy += step

		# Gentle warm golden-sunlight overhead beam (blends subtly toward accent during Skill)
		var cone_top_w := w * (0.20 + 0.04 * aura)
		var cone_bot_w := minf(w * (0.44 + 0.05 * aura), 185.0)
		var cone_pts := PackedVector2Array([
			Vector2(cx - cone_top_w, 0.0),
			Vector2(cx + cone_top_w, 0.0),
			Vector2(cx + cone_bot_w, pedestal_y + 16.0),
			Vector2(cx - cone_bot_w, pedestal_y + 16.0),
		])
		var sun_col := Color(1.0, 0.87, 0.42, 1.0)
		var beam_tint := sun_col.lerp(accent_color, aura * 0.55)
		var cone_alpha := 0.10 + 0.025 * pulse + aura * (0.08 + 0.04 * skill_pulse)
		draw_colored_polygon(cone_pts, Color(beam_tint.r, beam_tint.g, beam_tint.b, cone_alpha))

		# Soft floor drop shadow & subtle aura glow beneath pedestal
		var rx := minf(w * 0.37, 146.0)
		var ry_scale := 0.36
		draw_set_transform(Vector2(cx, pedestal_y + 11.0), 0.0, Vector2(1.0, ry_scale))
		if aura > 0.01:
			draw_circle(Vector2.ZERO, rx * (1.14 + 0.12 * aura), Color(accent_color.r, accent_color.g, accent_color.b, (0.14 + 0.06 * skill_pulse) * aura))
		draw_circle(Vector2.ZERO, rx * 1.05, Color(0.14, 0.24, 0.40, 0.13))

		# 3D White Marble Pedestal Base (clean bevel thickness)
		draw_set_transform(Vector2(cx, pedestal_y + 7.0), 0.0, Vector2(1.0, ry_scale))
		draw_circle(Vector2.ZERO, rx, Color(0.835, 0.878, 0.933, 1.0))
		draw_arc(Vector2.ZERO, rx, 0.0, TAU, 56, Color(0.580, 0.651, 0.745, 0.85), 2.2, true)

		# Pedestal Top Disc — crisp white marble surface
		draw_set_transform(Vector2(cx, pedestal_y), 0.0, Vector2(1.0, ry_scale))
		draw_circle(Vector2.ZERO, rx * 0.97, Color(0.996, 0.998, 1.0, 1.0))
		draw_circle(Vector2.ZERO, rx * 0.80, Color(0.953, 0.973, 0.996, 1.0))

		# Classic Poké Ball center court emblem (bright clean Poké-Red & Poké-Blue)
		var emblem_r := rx * 0.46
		var top_half := PackedVector2Array()
		var segs := 24
		for i in range(segs + 1):
			var a := PI + float(i) * (PI / float(segs))
			top_half.append(Vector2(cos(a) * emblem_r, sin(a) * emblem_r))
		draw_colored_polygon(top_half, Color(0.86, 0.16, 0.16, 0.20))

		var bot_half := PackedVector2Array()
		for i in range(segs + 1):
			var a := float(i) * (PI / float(segs))
			bot_half.append(Vector2(cos(a) * emblem_r, sin(a) * emblem_r))
		draw_colored_polygon(bot_half, Color(1.0, 1.0, 1.0, 0.88))

		draw_arc(Vector2.ZERO, emblem_r, 0.0, TAU, 40, Color(0.145, 0.388, 0.922, 0.42), 2.4, true)
		draw_line(Vector2(-emblem_r, 0.0), Vector2(emblem_r, 0.0), Color(0.24, 0.31, 0.42, 0.36), 2.4)
		draw_circle(Vector2.ZERO, emblem_r * 0.28, Color(1.0, 1.0, 1.0, 1.0))
		draw_arc(Vector2.ZERO, emblem_r * 0.28, 0.0, TAU, 24, Color(0.86, 0.16, 0.16, 0.65), 2.4, true)
		draw_circle(Vector2.ZERO, emblem_r * 0.12, Color(0.961, 0.620, 0.043, 0.72))

		# Outer Poké-Blue & Golden court trim rings
		draw_arc(Vector2.ZERO, rx * 0.97, 0.0, TAU, 56, Color(0.145, 0.388, 0.922, 0.72), 2.6, true)
		draw_arc(Vector2.ZERO, rx * 0.80, 0.0, TAU, 48, Color(0.86, 0.16, 0.16, 0.35), 1.6, true)

		# Skill Action Accent Glow / Expanding Elemental Aura Rings on Pedestal
		if aura > 0.01:
			var vivid_accent := accent_color.darkened(0.12)
			draw_circle(Vector2.ZERO, rx * 0.88, Color(accent_color.r, accent_color.g, accent_color.b, (0.14 + 0.07 * skill_pulse) * aura))
			draw_arc(Vector2.ZERO, rx * 0.98, 0.0, TAU, 56, Color(vivid_accent.r, vivid_accent.g, vivid_accent.b, (0.72 + 0.22 * skill_pulse) * aura), 3.4, true)
			for ring_i in range(2):
				var wave := fmod(pulse_time * 1.15 + float(ring_i) * 0.5, 1.0)
				var wave_r := rx * (0.58 + wave * 0.62)
				var wave_alpha := (1.0 - wave) * 0.65 * aura
				draw_arc(Vector2.ZERO, wave_r, 0.0, TAU, 48, Color(vivid_accent.r, vivid_accent.g, vivid_accent.b, wave_alpha), 2.4, true)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Rising elemental sparks around Hero when Skill action is active
		if aura > 0.01:
			var spark_vivid := accent_color.darkened(0.10)
			for k in range(8):
				var phase := fmod(pulse_time * 0.95 + float(k) * 0.125, 1.0)
				var theta := float(k) * (TAU / 8.0) + pulse_time * 1.35
				var orbit_r := rx * (0.48 + 0.26 * sin(float(k) * 1.9 + pulse_time * 2.2))
				var sx := cx + cos(theta) * orbit_r
				var sy := pedestal_y + sin(theta) * orbit_r * ry_scale - phase * (h * 0.48)
				var s_alpha := sin(phase * PI) * 0.88 * aura
				var sz := (2.6 + (1.0 - phase) * 2.2)
				var s_col := Color(spark_vivid.r, spark_vivid.g, spark_vivid.b, s_alpha)
				var diamond := PackedVector2Array([
					Vector2(sx, sy - sz),
					Vector2(sx + sz * 0.78, sy),
					Vector2(sx, sy + sz),
					Vector2(sx - sz * 0.78, sy),
				])
				draw_colored_polygon(diamond, s_col)

		# 8 radial compass ticks around pedestal rim (active in vivid Poké-Red / Gold)
		# Dir8 mapping: 0=South (+Y), 1=SE, 2=E (+X), 3=NE, 4=N (-Y), 5=NW, 6=W (-X), 7=SW
		for d in range(8):
			var ang := PI * 0.5 - float(d) * (PI * 0.25)
			var dir_v := Vector2(cos(ang), sin(ang))
			var p_in := Vector2(cx + dir_v.x * rx * 0.84, pedestal_y + dir_v.y * rx * ry_scale * 0.84)
			var p_out := Vector2(cx + dir_v.x * rx * 1.07, pedestal_y + dir_v.y * rx * ry_scale * 1.07)
			if d == active_dir8:
				draw_line(p_in, p_out, Color(0.86, 0.16, 0.16, 1.0), 3.6, true)
				draw_circle(p_out, 5.5, Color(0.86, 0.16, 0.16, 1.0))
				draw_circle(p_out, 3.0, Color(0.98, 0.78, 0.18, 1.0))
			else:
				draw_line(p_in, p_out, Color(0.39, 0.52, 0.70, 0.48), 1.8, true)
				draw_circle(p_out, 2.6, Color(0.45, 0.58, 0.76, 0.62))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_built()


func _ensure_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	_roster = PokemonActor.load_roster()
	if _roster.size() > 0:
		var first_info: Dictionary = _roster[0]
		_current_pokemon_id = str(first_info.get("id", "0025"))
	_apply_showcase_theme()
	_build_ui()
	_sync_all_previews(false)
	_apply_right_tab_visibility()


func _apply_showcase_theme() -> void:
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
	ui_theme.default_font_size = 14
	theme = ui_theme


func _accent_ink(accent: Color) -> Color:
	var lum := accent.get_luminance()
	if lum > 0.62:
		return accent.darkened(0.42)
	if lum > 0.45:
		return accent.darkened(0.30)
	return accent.darkened(0.16)


func _accent_solid(accent: Color) -> Color:
	var lum := accent.get_luminance()
	if lum > 0.62:
		return accent.darkened(0.28)
	if lum > 0.48:
		return accent.darkened(0.16)
	return accent.darkened(0.05)


func _accent_soft_bg(accent: Color, weight: float = 0.11) -> Color:
	return COL_SURFACE_WHITE.lerp(accent, weight)


func _make_box(bg: Color, border: Color, bw: int = 1, radius: int = 8, pad_h: int = 10, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_button(btn: Button, bg: Color, hover_bg: Color, border: Color, font_col: Color = COL_INK_PRIMARY, bw: int = 1, radius: int = 7, pad_h: int = 10, pad_v: int = 5, hover_font_col: Color = Color(-1, -1, -1, 1)) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var effective_hover_font := font_col if hover_font_col.r < 0.0 else hover_font_col
	var hover_border := border.darkened(0.10) if border.get_luminance() > 0.55 else border.lightened(0.12)
	var pressed_bg := hover_bg.darkened(0.08)
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", _make_box(hover_bg, hover_border, bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", _make_box(pressed_bg, COL_TRAINER_BLUE, bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.945, 0.961, 0.976, 1.0), COL_BORDER_HAIRLINE, bw, radius, pad_h, pad_v))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", effective_hover_font)
	btn.add_theme_color_override("font_pressed_color", effective_hover_font)
	btn.add_theme_color_override("font_disabled_color", COL_INK_MUTED)


func _build_ui() -> void:
	# Soft cool translucent modal overlay
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = COL_DIM_OVERLAY
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	# Centered responsive margin container (1280x720 -> 1244x700 inner)
	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 18)
	outer_margin.add_theme_constant_override("margin_right", 18)
	outer_margin.add_theme_constant_override("margin_top", 10)
	outer_margin.add_theme_constant_override("margin_bottom", 10)
	add_child(outer_margin)

	# Main Authentic Red & White Pokédex Frame
	_main_frame = PanelContainer.new()
	var frame_style := _make_box(COL_SURFACE_WHITE, COL_POKEDEX_RED, 3, 14, 10, 8)
	frame_style.shadow_color = Color(0.06, 0.12, 0.24, 0.28)
	frame_style.shadow_size = 20
	frame_style.shadow_offset = Vector2(0, 8)
	_main_frame.add_theme_stylebox_override("panel", frame_style)
	outer_margin.add_child(_main_frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 7)
	_main_frame.add_child(root_vbox)

	# === TOP POKÉDEX HEADER BAR ===
	root_vbox.add_child(_build_top_bar())

	# === SOFT SUNLIT COOL-ALABASTER BODY SURFACE ===
	var body_surface := PanelContainer.new()
	body_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_surface.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_ALABASTER, COL_BORDER_SUBTLE, 1, 10, 8, 8))
	root_vbox.add_child(body_surface)

	# === 3-COLUMN MAIN CONTENT ===
	var body_hbox := HBoxContainer.new()
	body_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 8)
	body_surface.add_child(body_hbox)

	# Column 1: Left 10-Pokemon ScrollContainer Roster (260px)
	body_hbox.add_child(_build_left_pokemon_column())

	# Column 2: Center Hero Pedestal + Emotion & V3 Skill Bar + Compass + 4x4 16-Action Grid
	body_hbox.add_child(_build_center_hero_column())

	# Column 3: Right Tabbed Panel ([8角度同步矩阵] / [16种表情图鉴])
	body_hbox.add_child(_build_right_column())


func _build_top_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 50)
	bar.add_theme_stylebox_override("panel", _make_box(COL_POKEDEX_RED, COL_POKEDEX_RED_DARK, 1, 10, 12, 5))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	bar.add_child(hbox)

	# Authentic pixel Poké Ball icon inside crisp white Pokédex medallion
	var ball_tex := _load_item_texture("assets/items/poke-ball.png")
	if ball_tex != null:
		var ball_medallion := PanelContainer.new()
		ball_medallion.custom_minimum_size = Vector2(32, 32)
		ball_medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ball_medallion.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, Color(1.0, 0.85, 0.85, 0.9), 2, 16, 3, 3))
		hbox.add_child(ball_medallion)

		var ball_rect := TextureRect.new()
		ball_rect.texture = ball_tex
		ball_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ball_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ball_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ball_medallion.add_child(ball_rect)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_vbox.add_theme_constant_override("separation", 0)
	hbox.add_child(title_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "宝可梦图鉴动作检视台 · %d搭档 × 16动作 × 16表情" % _roster.size()
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", COL_SURFACE_WHITE)
	title_vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "100% PMDCollab 社区原生逐帧动画与16种表情图鉴"
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.90, 0.96))
	title_vbox.add_child(sub_lbl)

	_select_btn = Button.new()
	_select_btn.text = "选用当前宝可梦"
	_select_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_select_btn.add_theme_font_size_override("font_size", 13)
	_style_button(_select_btn, COL_GRASS_GREEN, COL_GRASS_GREEN_HOVER, Color(0.733, 0.969, 0.816, 1.0), COL_SURFACE_WHITE, 2, 8, 14, 5, COL_SURFACE_WHITE)
	_select_btn.pressed.connect(_on_select_pokemon_pressed)
	hbox.add_child(_select_btn)

	_close_btn = Button.new()
	_close_btn.text = "关闭 (Esc)"
	_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_close_btn.add_theme_font_size_override("font_size", 13)
	_style_button(_close_btn, Color(0.64, 0.10, 0.12, 1.0), Color(0.54, 0.08, 0.10, 1.0), Color(0.42, 0.06, 0.08, 1.0), COL_SURFACE_WHITE, 2, 8, 13, 5, COL_SURFACE_WHITE)
	_close_btn.pressed.connect(_on_close_pressed)
	hbox.add_child(_close_btn)

	return bar


func _build_left_pokemon_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(260, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 10, 8, 7))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	var header := Label.new()
	header.text = "搭档图鉴 (%d只 · 滚动选择)" % _roster.size()
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", COL_INK_PRIMARY)
	vbox.add_child(header)

	_roster_scroll = ScrollContainer.new()
	_roster_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(_roster_scroll)

	var list_vbox := VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 5)
	_roster_scroll.add_child(list_vbox)

	for info_var in _roster:
		var info: Dictionary = info_var
		var pid: String = str(info.get("id", "0025"))
		var card := _create_pokemon_card(info)
		_poke_cards[pid] = card
		list_vbox.add_child(card)

	return panel


func _create_pokemon_card(info: Dictionary) -> PanelContainer:
	var pid: String = str(info.get("id", "0025"))
	var name_zh: String = str(info.get("name_zh", pid))
	var type_zh: String = str(info.get("type", ""))
	var quote: String = str(info.get("quote", ""))
	var skill_name_zh: String = str(info.get("skill_name_zh", ""))
	var skill_short_zh: String = str(info.get("skill_short_zh", ""))
	var accent := Color.from_string(str(info.get("accent", "#F5C428")), Color.GOLD)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 68)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 8, 6, 4))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 7)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hbox)

	# Normal Portrait frame (pure white with crisp Pokémon accent trim)
	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(44, 44)
	port_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, accent, 2, 6, 2, 2))
	hbox.add_child(port_frame)

	var port_rect := TextureRect.new()
	port_rect.texture = PokemonActor.get_portrait_texture(pid, "Normal")
	port_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	port_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_child(port_rect)

	# Text info
	var info_vbox := VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_vbox.add_theme_constant_override("separation", 1)
	info_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(info_vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 4)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_child(top_row)

	var name_lbl := Label.new()
	name_lbl.text = name_zh
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(name_lbl)

	var pill_col := _accent_solid(accent)
	var badge_panel := PanelContainer.new()
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_panel.add_theme_stylebox_override("panel", _make_box(pill_col, pill_col, 1, 5, 5, 1))
	top_row.add_child(badge_panel)

	var badge_lbl := Label.new()
	badge_lbl.text = type_zh + "系"
	badge_lbl.add_theme_font_size_override("font_size", 10)
	badge_lbl.add_theme_color_override("font_color", COL_SURFACE_WHITE)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_panel.add_child(badge_lbl)

	# Optional non-party tag (visible only when allowed_party is non-empty and pid not in it)
	var locked_panel := PanelContainer.new()
	locked_panel.visible = false
	locked_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locked_panel.add_theme_stylebox_override("panel", _make_box(COL_LOCKED_BG, COL_LOCKED_BORDER, 1, 5, 4, 1))
	top_row.add_child(locked_panel)

	var locked_lbl := Label.new()
	locked_lbl.text = "本关未出战"
	locked_lbl.add_theme_font_size_override("font_size", 9)
	locked_lbl.add_theme_color_override("font_color", COL_LOCKED_INK)
	locked_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locked_panel.add_child(locked_lbl)
	_poke_locked_badges[pid] = locked_panel

	# Compact V3 skill tag (clean light-mode accent ink, zero decorative symbols)
	var skill_tag_lbl := Label.new()
	if not skill_name_zh.is_empty():
		if not skill_short_zh.is_empty():
			skill_tag_lbl.text = "%s · %s" % [skill_name_zh, skill_short_zh]
		else:
			skill_tag_lbl.text = skill_name_zh
	else:
		skill_tag_lbl.text = ""
	skill_tag_lbl.add_theme_font_size_override("font_size", 11)
	skill_tag_lbl.add_theme_color_override("font_color", _accent_ink(accent))
	skill_tag_lbl.clip_text = true
	skill_tag_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	skill_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_child(skill_tag_lbl)

	var quote_lbl := Label.new()
	quote_lbl.text = quote
	quote_lbl.add_theme_font_size_override("font_size", 10)
	quote_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	quote_lbl.clip_text = true
	quote_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	quote_lbl.max_lines_visible = 1
	quote_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_vbox.add_child(quote_lbl)

	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_pokemon_card_clicked(pid)
	)
	return card


func _build_center_hero_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 10, 9, 7))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	# === DAYLIGHT POKÉMON GYM ARENA PEDESTAL ===
	var stage_frame := PanelContainer.new()
	stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_frame.custom_minimum_size = Vector2(320, 152)
	stage_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BLUE_TINT_BORDER, 1, 10, 2, 2))
	vbox.add_child(stage_frame)

	_hero_stage = PedestalStage.new()
	_hero_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_stage.clip_contents = true
	stage_frame.add_child(_hero_stage)

	_hero_actor = PokemonActor.new()
	_hero_stage.add_child(_hero_actor)
	_hero_stage.resized.connect(_reposition_hero_actor)

	# Corner overlay badges inside pedestal stage (crisp charcoal ink on subtle white pills)
	var badge_margin := MarginContainer.new()
	badge_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_margin.add_theme_constant_override("margin_left", 8)
	badge_margin.add_theme_constant_override("margin_right", 8)
	badge_margin.add_theme_constant_override("margin_top", 6)
	badge_margin.add_theme_constant_override("margin_bottom", 6)
	_hero_stage.add_child(badge_margin)

	var badge_top := HBoxContainer.new()
	badge_top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge_top.add_theme_constant_override("separation", 6)
	badge_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_margin.add_child(badge_top)

	var dex_pill := PanelContainer.new()
	dex_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dex_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dex_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 1.0, 1.0, 0.92), COL_BORDER_HAIRLINE, 1, 6, 8, 2))
	badge_top.add_child(dex_pill)

	_hero_dex_label = Label.new()
	_hero_dex_label.text = "#0025 皮卡丘 · 电系"
	_hero_dex_label.add_theme_font_size_override("font_size", 13)
	_hero_dex_label.add_theme_color_override("font_color", COL_INK_PRIMARY)
	_hero_dex_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dex_pill.add_child(_hero_dex_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_top.add_child(spacer)

	var status_pill := PanelContainer.new()
	status_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_pill.add_theme_stylebox_override("panel", _make_box(Color(1.0, 1.0, 1.0, 0.92), COL_BORDER_HAIRLINE, 1, 6, 8, 2))
	badge_top.add_child(status_pill)

	_hero_status_label = Label.new()
	_hero_status_label.text = "2.5x 主展台 · 实时逐帧"
	_hero_status_label.add_theme_font_size_override("font_size", 11)
	_hero_status_label.add_theme_color_override("font_color", COL_TRAINER_BLUE)
	_hero_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_pill.add_child(_hero_status_label)

	# === LIVE READOUT BANNER (crisp light-blue pill) ===
	var readout_panel := PanelContainer.new()
	readout_panel.add_theme_stylebox_override("panel", _make_box(COL_BLUE_TINT_BG, COL_BLUE_TINT_BORDER, 1, 7, 8, 3))
	vbox.add_child(readout_panel)

	_readout_label = Label.new()
	_readout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout_label.add_theme_font_size_override("font_size", 12)
	_readout_label.add_theme_color_override("font_color", COL_INK_PRIMARY)
	_readout_label.clip_text = true
	_readout_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	readout_panel.add_child(_readout_label)

	# === ACTIVE-EMOTION PORTRAIT PREVIEW + V3 SKILL INFO BAR ===
	_skill_info_panel = PanelContainer.new()
	_skill_info_panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 8, 8, 4))
	vbox.add_child(_skill_info_panel)

	var skill_row := HBoxContainer.new()
	skill_row.add_theme_constant_override("separation", 8)
	_skill_info_panel.add_child(skill_row)

	# Compact active-emotion portrait preview (clickable to open 16-Emotion Gallery)
	var emote_col := VBoxContainer.new()
	emote_col.custom_minimum_size = Vector2(52, 0)
	emote_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	emote_col.add_theme_constant_override("separation", 1)
	emote_col.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skill_row.add_child(emote_col)

	_center_emotion_frame = PanelContainer.new()
	_center_emotion_frame.custom_minimum_size = Vector2(46, 46)
	_center_emotion_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_center_emotion_frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_center_emotion_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 2, 6, 2, 2))
	emote_col.add_child(_center_emotion_frame)

	_center_emotion_rect = TextureRect.new()
	_center_emotion_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_center_emotion_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_center_emotion_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_center_emotion_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_emotion_frame.add_child(_center_emotion_rect)

	_center_emotion_label = Label.new()
	_center_emotion_label.text = "正常"
	_center_emotion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_emotion_label.add_theme_font_size_override("font_size", 10)
	_center_emotion_label.add_theme_color_override("font_color", COL_INK_SECONDARY)
	_center_emotion_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emote_col.add_child(_center_emotion_label)

	_center_emotion_frame.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			set_right_tab(1)
			_play_sfx("ui_confirm", 0.03)
	)

	var skill_vbox := VBoxContainer.new()
	skill_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skill_vbox.add_theme_constant_override("separation", 2)
	skill_row.add_child(skill_vbox)

	var skill_hdr := HBoxContainer.new()
	skill_hdr.add_theme_constant_override("separation", 6)
	skill_vbox.add_child(skill_hdr)

	_skill_title_label = Label.new()
	_skill_title_label.text = "专属技能：十万伏特"
	_skill_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_title_label.add_theme_font_size_override("font_size", 12)
	_skill_title_label.add_theme_color_override("font_color", COL_INK_PRIMARY)
	_skill_title_label.clip_text = true
	_skill_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	skill_hdr.add_child(_skill_title_label)

	_skill_short_badge = PanelContainer.new()
	_skill_short_badge.add_theme_stylebox_override("panel", _make_box(COL_BLUE_TINT_BG, COL_BLUE_TINT_BORDER, 1, 5, 6, 1))
	skill_hdr.add_child(_skill_short_badge)

	_skill_short_label = Label.new()
	_skill_short_label.text = "水/金属/棱镜导电"
	_skill_short_label.add_theme_font_size_override("font_size", 10)
	_skill_short_label.add_theme_color_override("font_color", COL_TRAINER_BLUE)
	_skill_short_badge.add_child(_skill_short_label)

	_skill_desc_label = Label.new()
	_skill_desc_label.text = ""
	_skill_desc_label.custom_minimum_size = Vector2(0, 30)
	_skill_desc_label.add_theme_font_size_override("font_size", 11)
	_skill_desc_label.add_theme_color_override("font_color", COL_INK_SECONDARY)
	_skill_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_desc_label.clip_text = true
	_skill_desc_label.max_lines_visible = 2
	skill_vbox.add_child(_skill_desc_label)

	# === 8-DIRECTION COMPASS + ROTATION / AUTO TOUR ===
	var dir_section := PanelContainer.new()
	dir_section.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_TRAY, COL_BORDER_SUBTLE, 1, 8, 8, 5))
	vbox.add_child(dir_section)

	var dir_vbox := VBoxContainer.new()
	dir_vbox.add_theme_constant_override("separation", 4)
	dir_section.add_child(dir_vbox)

	var compass_grid := GridContainer.new()
	compass_grid.columns = 3
	compass_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compass_grid.add_theme_constant_override("h_separation", 5)
	compass_grid.add_theme_constant_override("v_separation", 3)
	dir_vbox.add_child(compass_grid)

	for dir_val in COMPASS_GRID_DIRS:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 24)
		btn.add_theme_font_size_override("font_size", 11)
		if dir_val == -1:
			btn.text = "正面复位"
			_style_button(btn, COL_PIKA_CREAM, COL_PIKA_CREAM_HOVER, COL_AMBER_BORDER, COL_AMBER_INK, 1, 6, 5, 2)
			btn.pressed.connect(func() -> void:
				_set_auto_tour(false)
				set_angle(0)
				_play_sfx("ui_move", 0.03)
			)
			_compass_center_btn = btn
		else:
			btn.text = "%s [%d]" % [DIR8_SHORT_LABELS[dir_val], dir_val]
			_style_button(btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 5, 2)
			var captured_dir: int = dir_val
			btn.pressed.connect(func() -> void:
				_set_auto_tour(false)
				set_angle(captured_dir)
				_play_sfx("ui_move", 0.03)
			)
			_compass_buttons[dir_val] = btn
		compass_grid.add_child(btn)

	# Rotation + Auto-tour control strip
	var spin_hbox := HBoxContainer.new()
	spin_hbox.add_theme_constant_override("separation", 5)
	dir_vbox.add_child(spin_hbox)

	var ccw_btn := Button.new()
	ccw_btn.text = "逆时针"
	ccw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ccw_btn.custom_minimum_size = Vector2(0, 25)
	ccw_btn.add_theme_font_size_override("font_size", 11)
	_style_button(ccw_btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 6, 2)
	ccw_btn.pressed.connect(func() -> void:
		_set_auto_tour(false)
		set_angle((_current_dir8 + 1) % 8)
		_play_sfx("ui_move", 0.03)
	)
	spin_hbox.add_child(ccw_btn)

	var cw_btn := Button.new()
	cw_btn.text = "顺时针"
	cw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cw_btn.custom_minimum_size = Vector2(0, 25)
	cw_btn.add_theme_font_size_override("font_size", 11)
	_style_button(cw_btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 6, 2)
	cw_btn.pressed.connect(func() -> void:
		_set_auto_tour(false)
		set_angle((_current_dir8 + 7) % 8)
		_play_sfx("ui_move", 0.03)
	)
	spin_hbox.add_child(cw_btn)

	_auto_tour_btn = Button.new()
	_auto_tour_btn.text = "自动8方向巡展"
	_auto_tour_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_tour_btn.size_flags_stretch_ratio = 1.45
	_auto_tour_btn.custom_minimum_size = Vector2(0, 25)
	_auto_tour_btn.add_theme_font_size_override("font_size", 11)
	_auto_tour_btn.pressed.connect(func() -> void:
		_set_auto_tour(not _auto_tour)
		_play_sfx("ui_confirm", 0.02)
	)
	spin_hbox.add_child(_auto_tour_btn)

	# === 16 ACTION SELECTOR BUTTONS (COMPACT 4x4 GRID) ===
	var act_section := PanelContainer.new()
	act_section.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_TRAY, COL_BORDER_SUBTLE, 1, 8, 8, 5))
	vbox.add_child(act_section)

	var act_vbox := VBoxContainer.new()
	act_vbox.add_theme_constant_override("separation", 3)
	act_section.add_child(act_vbox)

	var act_hdr := Label.new()
	act_hdr.text = "动作库切换 (16组原生动画 · 键 1-8 快捷切换前8组)"
	act_hdr.add_theme_font_size_override("font_size", 11)
	act_hdr.add_theme_color_override("font_color", COL_INK_SECONDARY)
	act_vbox.add_child(act_hdr)

	var act_grid := GridContainer.new()
	act_grid.columns = 4
	act_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_grid.add_theme_constant_override("h_separation", 5)
	act_grid.add_theme_constant_override("v_separation", 4)
	act_vbox.add_child(act_grid)

	for adef in ACTION_DEFS:
		var aid: String = str(adef["id"])
		var btn := Button.new()
		btn.text = str(adef["btn_label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 25)
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 11)
		var captured_aid: String = aid
		btn.pressed.connect(func() -> void:
			set_action(captured_aid)
			_play_sfx("ui_confirm", 0.04)
		)
		_action_buttons[aid] = btn
		act_grid.add_child(btn)

	return panel


func _build_right_column() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(368, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 10, 8, 7))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	# === TOP APPLE/POKÉDEX SEGMENTED TAB TOGGLE BAR ===
	var tab_tray := PanelContainer.new()
	tab_tray.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_ALABASTER, COL_BORDER_HAIRLINE, 1, 8, 3, 3))
	vbox.add_child(tab_tray)

	var tab_hbox := HBoxContainer.new()
	tab_hbox.add_theme_constant_override("separation", 4)
	tab_tray.add_child(tab_hbox)

	_tab_matrix_btn = Button.new()
	_tab_matrix_btn.text = "8角度同步矩阵"
	_tab_matrix_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_matrix_btn.custom_minimum_size = Vector2(0, 28)
	_tab_matrix_btn.add_theme_font_size_override("font_size", 12)
	_tab_matrix_btn.pressed.connect(func() -> void:
		set_right_tab(0)
		_play_sfx("ui_move", 0.03)
	)
	tab_hbox.add_child(_tab_matrix_btn)

	_tab_emotion_btn = Button.new()
	_tab_emotion_btn.text = "16种表情图鉴"
	_tab_emotion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_emotion_btn.custom_minimum_size = Vector2(0, 28)
	_tab_emotion_btn.add_theme_font_size_override("font_size", 12)
	_tab_emotion_btn.pressed.connect(func() -> void:
		set_right_tab(1)
		_play_sfx("ui_move", 0.03)
	)
	tab_hbox.add_child(_tab_emotion_btn)

	# === MODE 1: 2x4 8-DIRECTION LIVE SYNC MATRIX ===
	_matrix_view = _build_matrix_view()
	vbox.add_child(_matrix_view)

	# === MODE 2: 4x4 16-EMOTION PORTRAIT GALLERY ===
	_emotion_view = _build_emotion_gallery_view()
	_emotion_view.visible = false
	vbox.add_child(_emotion_view)

	return panel


func _build_matrix_view() -> VBoxContainer:
	var view := VBoxContainer.new()
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.add_theme_constant_override("separation", 6)

	var hdr_hbox := HBoxContainer.new()
	view.add_child(hdr_hbox)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "2×4 全景实时同频"
	hdr_lbl.add_theme_font_size_override("font_size", 12)
	hdr_lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hbox.add_child(hdr_lbl)

	_matrix_sub_label = Label.new()
	_matrix_sub_label.text = "点击任意角度聚焦主台"
	_matrix_sub_label.add_theme_font_size_override("font_size", 11)
	_matrix_sub_label.add_theme_color_override("font_color", COL_INK_MUTED)
	hdr_hbox.add_child(_matrix_sub_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 6)
	view.add_child(grid)

	_grid_cells.clear()
	_grid_slots.clear()
	_grid_actors.clear()
	_grid_labels.clear()

	for d in range(8):
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_SKY_IVORY, COL_BORDER_HAIRLINE, 1, 8, 6, 4))

		var cell_vbox := VBoxContainer.new()
		cell_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell_vbox.add_theme_constant_override("separation", 2)
		cell_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cell_vbox)

		var slot := Control.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.clip_contents = true
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_vbox.add_child(slot)

		var actor := PokemonActor.new()
		slot.add_child(actor)
		var captured_idx: int = d
		slot.resized.connect(func() -> void:
			_reposition_grid_actor(captured_idx)
		)

		var lbl := Label.new()
		lbl.text = "%s [%d]" % [DIR8_SHORT_LABELS[d], d]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_vbox.add_child(lbl)

		cell.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_set_auto_tour(false)
				set_angle(captured_idx)
				_play_sfx("ui_move", 0.03)
		)

		grid.add_child(cell)
		_grid_cells.append(cell)
		_grid_slots.append(slot)
		_grid_actors.append(actor)
		_grid_labels.append(lbl)

	return view


func _build_emotion_gallery_view() -> VBoxContainer:
	var view := VBoxContainer.new()
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.add_theme_constant_override("separation", 5)

	# === 4x4 GRID + BOTTOM ENLARGED SPOTLIGHT BAR ===
	_emotion_grid_wrapper = VBoxContainer.new()
	_emotion_grid_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_emotion_grid_wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_emotion_grid_wrapper.add_theme_constant_override("separation", 5)
	view.add_child(_emotion_grid_wrapper)

	var hdr_hbox := HBoxContainer.new()
	_emotion_grid_wrapper.add_child(hdr_hbox)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "PMDCollab 16表情图鉴"
	hdr_lbl.add_theme_font_size_override("font_size", 12)
	hdr_lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hbox.add_child(hdr_lbl)

	_emotion_grid_hint_label = Label.new()
	_emotion_grid_hint_label.text = "单击高亮 · 再点放大特写"
	_emotion_grid_hint_label.add_theme_font_size_override("font_size", 10)
	_emotion_grid_hint_label.add_theme_color_override("font_color", COL_INK_MUTED)
	hdr_hbox.add_child(_emotion_grid_hint_label)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	_emotion_grid_wrapper.add_child(grid)

	_emotion_cells.clear()
	_emotion_rects.clear()
	_emotion_zh_labels.clear()
	_emotion_en_labels.clear()

	for edef in EMOTION_DEFS:
		var eid: String = str(edef["id"])
		var zh: String = str(edef["name_zh"])

		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 7, 3, 3))

		var cell_vbox := VBoxContainer.new()
		cell_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell_vbox.add_theme_constant_override("separation", 1)
		cell_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cell_vbox)

		var rect := TextureRect.new()
		rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rect.custom_minimum_size = Vector2(40, 40)
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_vbox.add_child(rect)

		var zh_lbl := Label.new()
		zh_lbl.text = zh
		zh_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		zh_lbl.add_theme_font_size_override("font_size", 11)
		zh_lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)
		zh_lbl.clip_text = true
		zh_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_vbox.add_child(zh_lbl)

		var en_lbl := Label.new()
		en_lbl.text = eid
		en_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		en_lbl.add_theme_font_size_override("font_size", 9)
		en_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
		en_lbl.clip_text = true
		en_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		en_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell_vbox.add_child(en_lbl)

		var captured_eid: String = eid
		cell.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_on_emotion_cell_clicked(captured_eid)
		)

		grid.add_child(cell)
		_emotion_cells[eid] = cell
		_emotion_rects[eid] = rect
		_emotion_zh_labels[eid] = zh_lbl
		_emotion_en_labels[eid] = en_lbl

	# Compact Enlarged Spotlight Footer Bar beneath the 4x4 grid (crisp pure white)
	_spotlight_panel = PanelContainer.new()
	_spotlight_panel.custom_minimum_size = Vector2(0, 76)
	_spotlight_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_spotlight_panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 2, 8, 7, 5))
	_emotion_grid_wrapper.add_child(_spotlight_panel)

	var spot_hbox := HBoxContainer.new()
	spot_hbox.add_theme_constant_override("separation", 8)
	spot_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_panel.add_child(spot_hbox)

	_spotlight_frame = PanelContainer.new()
	_spotlight_frame.custom_minimum_size = Vector2(58, 58)
	_spotlight_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_spotlight_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 2, 7, 2, 2))
	spot_hbox.add_child(_spotlight_frame)

	_spotlight_rect = TextureRect.new()
	_spotlight_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spotlight_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_spotlight_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_spotlight_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight_frame.add_child(_spotlight_rect)

	var spot_vbox := VBoxContainer.new()
	spot_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spot_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spot_vbox.add_theme_constant_override("separation", 2)
	spot_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot_hbox.add_child(spot_vbox)

	var spot_hdr := HBoxContainer.new()
	spot_hdr.add_theme_constant_override("separation", 4)
	spot_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot_vbox.add_child(spot_hdr)

	_spotlight_title_label = Label.new()
	_spotlight_title_label.text = "正常 · Normal"
	_spotlight_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spotlight_title_label.add_theme_font_size_override("font_size", 12)
	_spotlight_title_label.add_theme_color_override("font_color", COL_INK_PRIMARY)
	_spotlight_title_label.clip_text = true
	_spotlight_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot_hdr.add_child(_spotlight_title_label)

	var zoom_hint := Label.new()
	zoom_hint.text = "[放大特写]"
	zoom_hint.add_theme_font_size_override("font_size", 10)
	zoom_hint.add_theme_color_override("font_color", COL_TRAINER_BLUE)
	zoom_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot_hdr.add_child(zoom_hint)

	_spotlight_line_label = Label.new()
	_spotlight_line_label.text = ""
	_spotlight_line_label.custom_minimum_size = Vector2(0, 34)
	_spotlight_line_label.add_theme_font_size_override("font_size", 11)
	_spotlight_line_label.add_theme_color_override("font_color", COL_INK_SECONDARY)
	_spotlight_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spotlight_line_label.clip_text = true
	_spotlight_line_label.max_lines_visible = 2
	_spotlight_line_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot_vbox.add_child(_spotlight_line_label)

	_spotlight_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_set_emotion_zoom(true)
			_play_sfx("ui_confirm", 0.04)
	)

	# === FULL-GALLERY ENLARGED 4x CLOSE-UP OVERLAY (CRISP PURE WHITE) ===
	_emotion_zoom_panel = PanelContainer.new()
	_emotion_zoom_panel.visible = false
	_emotion_zoom_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_emotion_zoom_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_emotion_zoom_panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 2, 10, 12, 12))
	view.add_child(_emotion_zoom_panel)

	var zoom_vbox := VBoxContainer.new()
	zoom_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zoom_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	zoom_vbox.add_theme_constant_override("separation", 10)
	_emotion_zoom_panel.add_child(zoom_vbox)

	var zoom_top_tag := Label.new()
	zoom_top_tag.text = "表情高清特写检视 · 点击立绘返回图鉴"
	zoom_top_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_top_tag.add_theme_font_size_override("font_size", 11)
	zoom_top_tag.add_theme_color_override("font_color", COL_INK_MUTED)
	zoom_vbox.add_child(zoom_top_tag)

	_zoom_frame = PanelContainer.new()
	_zoom_frame.custom_minimum_size = Vector2(168, 168)
	_zoom_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_zoom_frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_zoom_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 3, 12, 6, 6))
	zoom_vbox.add_child(_zoom_frame)

	_zoom_rect = TextureRect.new()
	_zoom_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_zoom_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zoom_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_zoom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_frame.add_child(_zoom_rect)

	_zoom_frame.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_set_emotion_zoom(false)
			_play_sfx("ui_move", 0.03)
	)

	_zoom_title_label = Label.new()
	_zoom_title_label.text = "开心 · Happy"
	_zoom_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_title_label.add_theme_font_size_override("font_size", 18)
	_zoom_title_label.add_theme_color_override("font_color", COL_INK_PRIMARY)
	zoom_vbox.add_child(_zoom_title_label)

	_zoom_sub_label = Label.new()
	_zoom_sub_label.text = "#0025 皮卡丘 · PMDCollab 原生社区立绘 (4×)"
	_zoom_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_sub_label.add_theme_font_size_override("font_size", 11)
	_zoom_sub_label.add_theme_color_override("font_color", COL_INK_MUTED)
	zoom_vbox.add_child(_zoom_sub_label)

	var bubble := PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_SKY_IVORY, COL_BORDER_HAIRLINE, 1, 8, 10, 8))
	zoom_vbox.add_child(bubble)

	_zoom_line_label = Label.new()
	_zoom_line_label.text = ""
	_zoom_line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_line_label.add_theme_font_size_override("font_size", 13)
	_zoom_line_label.add_theme_color_override("font_color", COL_INK_PRIMARY)
	_zoom_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.add_child(_zoom_line_label)

	var nav_hbox := HBoxContainer.new()
	nav_hbox.add_theme_constant_override("separation", 6)
	zoom_vbox.add_child(nav_hbox)

	var prev_btn := Button.new()
	prev_btn.text = "上一个"
	prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_btn.custom_minimum_size = Vector2(0, 30)
	prev_btn.add_theme_font_size_override("font_size", 12)
	_style_button(prev_btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 7, 6, 3)
	prev_btn.pressed.connect(func() -> void:
		_step_emotion(-1)
		_play_sfx("ui_move", 0.03)
	)
	nav_hbox.add_child(prev_btn)

	var back_btn := Button.new()
	back_btn.text = "返回16表情网格"
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.size_flags_stretch_ratio = 1.4
	back_btn.custom_minimum_size = Vector2(0, 30)
	back_btn.add_theme_font_size_override("font_size", 12)
	_style_button(back_btn, COL_TRAINER_BLUE, COL_TRAINER_BLUE_HOVER, COL_TRAINER_BLUE_HOVER, COL_SURFACE_WHITE, 1, 7, 8, 3, COL_SURFACE_WHITE)
	back_btn.pressed.connect(func() -> void:
		_set_emotion_zoom(false)
		_play_sfx("ui_move", 0.03)
	)
	nav_hbox.add_child(back_btn)

	var next_btn := Button.new()
	next_btn.text = "下一个"
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.custom_minimum_size = Vector2(0, 30)
	next_btn.add_theme_font_size_override("font_size", 12)
	_style_button(next_btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 7, 6, 3)
	next_btn.pressed.connect(func() -> void:
		_step_emotion(1)
		_play_sfx("ui_move", 0.03)
	)
	nav_hbox.add_child(next_btn)

	return view


func _process(delta: float) -> void:
	if not visible:
		return
	if _auto_tour:
		_auto_tour_timer += delta
		if _auto_tour_timer >= AUTO_TOUR_INTERVAL:
			_auto_tour_timer -= AUTO_TOUR_INTERVAL
			set_angle((_current_dir8 + 1) % 8)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event
	if not key_ev.pressed or key_ev.echo:
		return

	match key_ev.keycode:
		KEY_ESCAPE, KEY_V:
			get_viewport().set_input_as_handled()
			if _right_tab == 1 and _emotion_zoom_open:
				_set_emotion_zoom(false)
				_play_sfx("ui_move", 0.02)
			else:
				_on_close_pressed()
		KEY_TAB:
			get_viewport().set_input_as_handled()
			set_right_tab(1 if _right_tab == 0 else 0)
			_play_sfx("ui_move", 0.03)
		KEY_LEFT, KEY_A:
			get_viewport().set_input_as_handled()
			_set_auto_tour(false)
			set_angle((_current_dir8 + 7) % 8)
			_play_sfx("ui_move", 0.03)
		KEY_RIGHT, KEY_D:
			get_viewport().set_input_as_handled()
			_set_auto_tour(false)
			set_angle((_current_dir8 + 1) % 8)
			_play_sfx("ui_move", 0.03)
		KEY_SPACE:
			get_viewport().set_input_as_handled()
			_set_auto_tour(not _auto_tour)
			_play_sfx("ui_confirm", 0.02)
		KEY_1:
			get_viewport().set_input_as_handled()
			set_action("idle")
		KEY_2:
			get_viewport().set_input_as_handled()
			set_action("walk")
		KEY_3:
			get_viewport().set_input_as_handled()
			set_action("push")
		KEY_4:
			get_viewport().set_input_as_handled()
			set_action("charge")
		KEY_5:
			get_viewport().set_input_as_handled()
			set_action("bump")
		KEY_6:
			get_viewport().set_input_as_handled()
			set_action("victory")
		KEY_7:
			get_viewport().set_input_as_handled()
			set_action("rotate")
		KEY_8:
			get_viewport().set_input_as_handled()
			set_action("skill")


# =============================================================================
# PUBLIC API
# =============================================================================

func set_audio_manager(am: AudioManager) -> void:
	_audio_manager = am


func open_with_pokemon(pokemon_id: String, allowed_party: Array = []) -> void:
	_ensure_built()
	_allowed_party.clear()
	for entry in allowed_party:
		var pid_str: String = str(entry).strip_edges()
		if not pid_str.is_empty():
			_allowed_party.append(pid_str)
	if pokemon_id != "":
		_current_pokemon_id = pokemon_id
	_emotion_zoom_open = false
	_select_feedback_seq += 1
	_auto_tour_timer = 0.0
	visible = true
	_sync_all_previews(false)
	_apply_right_tab_visibility()
	call_deferred("_reposition_all_actors")
	call_deferred("_scroll_to_selected_pokemon")

	# Subtle crisp entrance animation
	if _main_frame != null:
		if _open_tween != null and _open_tween.is_valid():
			_open_tween.kill()
		modulate.a = 0.0
		_open_tween = create_tween()
		_open_tween.tween_property(self, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_action(action_name: String) -> void:
	_ensure_built()
	_current_action = _normalize_action_name(action_name)
	if not _emotion_zoom_open:
		_current_emotion = str(ACTION_DEFAULT_EMOTION.get(_current_action, "Normal"))
	if _hero_actor != null:
		_play_actor_action(_hero_actor, _current_action, true, 1.0)
	for i in range(_grid_actors.size()):
		_play_actor_action(_grid_actors[i], _current_action, true, 1.0)
	_refresh_emotion_ui()
	_refresh_ui_highlights()


func set_angle(dir8: int) -> void:
	_ensure_built()
	_current_dir8 = posmod(dir8, 8)
	if _hero_actor != null:
		_hero_actor.set_facing_dir8(_current_dir8, true)
	if _hero_stage != null:
		_hero_stage.active_dir8 = _current_dir8
		_hero_stage.queue_redraw()
	_refresh_ui_highlights()


func set_right_tab(tab_idx: int) -> void:
	_ensure_built()
	_right_tab = clampi(tab_idx, 0, 1)
	_emotion_zoom_open = false
	_apply_right_tab_visibility()
	_refresh_emotion_ui()
	_refresh_ui_highlights()
	if _right_tab == 0:
		call_deferred("_reposition_all_actors")


func get_right_tab() -> int:
	return _right_tab


func set_emotion(emotion_id: String) -> void:
	_ensure_built()
	_current_emotion = _normalize_emotion_id(emotion_id)
	_refresh_emotion_ui()
	_refresh_ui_highlights()


func get_current_emotion() -> String:
	return _current_emotion


func get_current_pokemon_id() -> String:
	return _current_pokemon_id


func get_current_action() -> String:
	return _current_action


func get_current_dir8() -> int:
	return _current_dir8


# =============================================================================
# INTERNAL SYNC & HELPERS
# =============================================================================

func _apply_right_tab_visibility() -> void:
	if _matrix_view != null:
		_matrix_view.visible = (_right_tab == 0)
	if _emotion_view != null:
		_emotion_view.visible = (_right_tab == 1)
	if _emotion_grid_wrapper != null:
		_emotion_grid_wrapper.visible = not _emotion_zoom_open
	if _emotion_zoom_panel != null:
		_emotion_zoom_panel.visible = _emotion_zoom_open


func _sync_all_previews(smooth_hero_turn: bool) -> void:
	var info: Dictionary = PokemonActor.get_pokemon_info(_current_pokemon_id)
	var accent := Color.from_string(str(info.get("accent", "#F5C428")), Color.GOLD)

	if _hero_actor != null:
		_hero_actor.setup(_current_pokemon_id, 2.5)
		_hero_actor.set_facing_dir8(_current_dir8, smooth_hero_turn)
		_play_actor_action(_hero_actor, _current_action, true, 1.0)

	if _hero_stage != null:
		_hero_stage.accent_color = accent
		_hero_stage.active_dir8 = _current_dir8
		_hero_stage.skill_aura_active = (_current_action == "skill")
		_hero_stage.queue_redraw()

	if _hero_dex_label != null:
		_hero_dex_label.text = "#%s %s (%s) · %s系" % [
			_current_pokemon_id,
			str(info.get("name_zh", "")),
			str(info.get("name_en", "")),
			str(info.get("type", "")),
		]

	for d in range(_grid_actors.size()):
		var actor: PokemonActor = _grid_actors[d]
		actor.setup(_current_pokemon_id, 1.35)
		actor.set_facing_dir8(d, false)
		_play_actor_action(actor, _current_action, true, 1.0)

	_refresh_emotion_textures()
	_refresh_emotion_ui()
	_reposition_all_actors()
	_refresh_ui_highlights()


func _refresh_emotion_textures() -> void:
	for edef in EMOTION_DEFS:
		var eid: String = str(edef["id"])
		if _emotion_rects.has(eid):
			var rect: TextureRect = _emotion_rects[eid]
			rect.texture = PokemonActor.get_portrait_texture(_current_pokemon_id, eid)


func _refresh_emotion_ui() -> void:
	var info: Dictionary = PokemonActor.get_pokemon_info(_current_pokemon_id)
	var accent := Color.from_string(str(info.get("accent", "#F5C428")), Color.GOLD)
	var poke_name_zh: String = str(info.get("name_zh", _current_pokemon_id))
	var edef: Dictionary = _get_emotion_def(_current_emotion)
	var eid: String = str(edef["id"])
	var e_zh: String = str(edef["name_zh"])
	var e_line: String = str(edef["line"])
	var active_tex: Texture2D = PokemonActor.get_portrait_texture(_current_pokemon_id, eid)

	# Center compact active-emotion portrait preview
	if _center_emotion_rect != null:
		_center_emotion_rect.texture = active_tex
	if _center_emotion_label != null:
		_center_emotion_label.text = e_zh
		_center_emotion_label.add_theme_color_override("font_color", _accent_ink(accent))
	if _center_emotion_frame != null:
		_center_emotion_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, accent, 2, 6, 2, 2))

	# Spotlight strip inside 16-emotion gallery
	if _spotlight_rect != null:
		_spotlight_rect.texture = active_tex
	if _spotlight_frame != null:
		_spotlight_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 2, 7, 2, 2))
	if _spotlight_panel != null:
		_spotlight_panel.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_AMBER_BORDER, 2, 8, 7, 5))
	if _spotlight_title_label != null:
		_spotlight_title_label.text = "%s · %s" % [e_zh, eid]
	if _spotlight_line_label != null:
		_spotlight_line_label.text = "%s：「%s」" % [poke_name_zh, e_line]

	# Full enlarged close-up panel
	if _zoom_rect != null:
		_zoom_rect.texture = active_tex
	if _zoom_frame != null:
		_zoom_frame.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, accent, 3, 12, 6, 6))
	if _zoom_title_label != null:
		_zoom_title_label.text = "%s · %s" % [e_zh, eid]
	if _zoom_sub_label != null:
		_zoom_sub_label.text = "#%s %s · PMDCollab 原生社区立绘 (4×)" % [_current_pokemon_id, poke_name_zh]
	if _zoom_line_label != null:
		_zoom_line_label.text = "%s：「%s」" % [poke_name_zh, e_line]

	# Highlight active cell in 4x4 grid
	for def_item in EMOTION_DEFS:
		var item_id: String = str(def_item["id"])
		if not _emotion_cells.has(item_id):
			continue
		var cell: PanelContainer = _emotion_cells[item_id]
		var zh_lbl: Label = _emotion_zh_labels[item_id]
		var en_lbl: Label = _emotion_en_labels[item_id]
		if item_id == eid:
			cell.add_theme_stylebox_override("panel", _make_box(COL_PIKA_CREAM, COL_AMBER_BORDER, 2, 7, 3, 3))
			zh_lbl.add_theme_color_override("font_color", COL_AMBER_INK)
			en_lbl.add_theme_color_override("font_color", COL_INK_SECONDARY)
		else:
			cell.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 7, 3, 3))
			zh_lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)
			en_lbl.add_theme_color_override("font_color", COL_INK_MUTED)


func _reposition_all_actors() -> void:
	_reposition_hero_actor()
	for i in range(_grid_slots.size()):
		_reposition_grid_actor(i)


func _reposition_hero_actor() -> void:
	if _hero_stage == null or _hero_actor == null:
		return
	var s := _hero_stage.size
	if s.x > 4.0 and s.y > 4.0:
		_hero_actor.position = Vector2(s.x * 0.5, s.y * 0.66)


func _reposition_grid_actor(idx: int) -> void:
	if idx < 0 or idx >= _grid_slots.size() or idx >= _grid_actors.size():
		return
	var slot := _grid_slots[idx]
	var actor := _grid_actors[idx]
	if slot.size.x > 4.0 and slot.size.y > 4.0:
		actor.position = Vector2(slot.size.x * 0.5, slot.size.y * 0.62)


func _scroll_to_selected_pokemon() -> void:
	if _roster_scroll == null or not _poke_cards.has(_current_pokemon_id):
		return
	var card: PanelContainer = _poke_cards[_current_pokemon_id]
	if is_instance_valid(card):
		_roster_scroll.ensure_control_visible(card)


func _refresh_ui_highlights() -> void:
	var info: Dictionary = PokemonActor.get_pokemon_info(_current_pokemon_id)
	var accent := Color.from_string(str(info.get("accent", "#F5C428")), Color.GOLD)
	var accent_ink := _accent_ink(accent)
	var accent_solid := _accent_solid(accent)
	var skill_name_zh: String = str(info.get("skill_name_zh", "专属技能"))
	var skill_short_zh: String = str(info.get("skill_short_zh", ""))
	var skill_desc_zh: String = str(info.get("skill_desc_zh", str(info.get("quote", ""))))
	var is_skill_active: bool = (_current_action == "skill")
	var act_def := _get_action_def(_current_action)
	var is_single_row := _is_action_single_row(_current_pokemon_id, str(act_def.get("sheet", "Idle")))

	# Update hero stage accent & skill aura
	if _hero_stage != null:
		_hero_stage.accent_color = accent
		_hero_stage.skill_aura_active = is_skill_active
		_hero_stage.queue_redraw()

	# Update live readout banner
	if _readout_label != null:
		var dir_zh := _get_dir8_name_zh(_current_dir8)
		if is_skill_active and not skill_name_zh.is_empty():
			_readout_label.text = "当前朝向：%s [%d/8] · 专属技能：%s (%s)" % [
				dir_zh,
				_current_dir8 + 1,
				skill_name_zh,
				str(act_def.get("sheet", "Skill")),
			]
		elif is_single_row:
			_readout_label.text = "当前朝向：%s [%d/8] · 动作：%s (%s · 经典特写)" % [
				dir_zh,
				_current_dir8 + 1,
				str(act_def.get("name_zh", _current_action)),
				str(act_def.get("sheet", _current_action)),
			]
		else:
			_readout_label.text = "当前朝向：%s [%d/8] · 动作：%s (%s)" % [
				dir_zh,
				_current_dir8 + 1,
				str(act_def.get("name_zh", _current_action)),
				str(act_def.get("sheet", _current_action)),
			]

	if _matrix_sub_label != null:
		if is_single_row:
			_matrix_sub_label.text = "单朝向特写 · 点击聚焦主台"
		else:
			_matrix_sub_label.text = "点击任意角度聚焦主台"

	if _hero_status_label != null:
		if _auto_tour:
			_hero_status_label.text = "自动8方向巡展中"
			_hero_status_label.add_theme_color_override("font_color", COL_AMBER_INK)
		elif is_skill_active:
			_hero_status_label.text = "技能光环 · %s" % skill_name_zh
			_hero_status_label.add_theme_color_override("font_color", accent_ink)
		else:
			_hero_status_label.text = "2.5x 主展台 · 实时逐帧"
			_hero_status_label.add_theme_color_override("font_color", COL_TRAINER_BLUE)

	# Update V3 Skill Info bar (pure white card with subtle Pokémon-accent left/outer border)
	if _skill_title_label != null:
		_skill_title_label.text = "专属技能：%s" % skill_name_zh
		_skill_title_label.add_theme_color_override("font_color", accent_ink if is_skill_active else COL_INK_PRIMARY)
	if _skill_short_badge != null and _skill_short_label != null:
		_skill_short_badge.visible = not skill_short_zh.is_empty()
		_skill_short_label.text = skill_short_zh
		_skill_short_label.add_theme_color_override("font_color", accent_ink)
		_skill_short_badge.add_theme_stylebox_override(
			"panel",
			_make_box(
				_accent_soft_bg(accent, 0.16 if is_skill_active else 0.11),
				accent.lerp(COL_SURFACE_WHITE, 0.32),
				1, 5, 6, 1
			)
		)
	if _skill_desc_label != null:
		_skill_desc_label.text = skill_desc_zh
	if _skill_info_panel != null:
		var skill_sb := _make_box(
			_accent_soft_bg(accent, 0.10) if is_skill_active else COL_SURFACE_WHITE,
			accent if is_skill_active else accent.lerp(COL_BORDER_HAIRLINE, 0.35),
			2 if is_skill_active else 1,
			8, 8, 4
		)
		skill_sb.border_width_left = 4
		_skill_info_panel.add_theme_stylebox_override("panel", skill_sb)

	# Update top select button based on optional party restriction
	_refresh_select_button()

	# Update Right Column Tab Buttons (Poké Ball Red active, crisp white inactive)
	if _tab_matrix_btn != null and _tab_emotion_btn != null:
		if _right_tab == 0:
			_style_button(_tab_matrix_btn, COL_POKEDEX_RED, COL_POKEDEX_RED_DARK, COL_POKEDEX_RED_DARK, COL_SURFACE_WHITE, 1, 6, 6, 3, COL_SURFACE_WHITE)
			_style_button(_tab_emotion_btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 6, 3, COL_INK_PRIMARY)
		else:
			_style_button(_tab_matrix_btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 6, 3, COL_INK_PRIMARY)
			_style_button(_tab_emotion_btn, COL_POKEDEX_RED, COL_POKEDEX_RED_DARK, COL_POKEDEX_RED_DARK, COL_SURFACE_WHITE, 1, 6, 6, 3, COL_SURFACE_WHITE)

	# Update Pokemon cards + optional "本关未出战" tags
	for pid_var in _poke_cards.keys():
		var pid: String = str(pid_var)
		var card: PanelContainer = _poke_cards[pid]
		var allowed: bool = _is_pokemon_allowed(pid)
		if _poke_locked_badges.has(pid):
			var locked_badge: PanelContainer = _poke_locked_badges[pid]
			locked_badge.visible = not allowed
		if pid == _current_pokemon_id:
			var sel_border: Color = COL_AMBER_BORDER if allowed else COL_LOCKED_BORDER
			var sel_bg: Color = COL_PIKA_CREAM if allowed else COL_LOCKED_BG
			card.add_theme_stylebox_override("panel", _make_box(sel_bg, sel_border, 2, 8, 6, 4))
			card.modulate = Color.WHITE
		elif allowed:
			card.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_WHITE, COL_BORDER_HAIRLINE, 1, 8, 6, 4))
			card.modulate = Color.WHITE
		else:
			card.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_TRAY, COL_BORDER_SUBTLE, 1, 8, 6, 4))
			card.modulate = Color(0.92, 0.93, 0.96, 1.0)

	# Update compass buttons (crisp white default, Trainer Blue active)
	for d_var in _compass_buttons.keys():
		var d: int = int(d_var)
		var btn: Button = _compass_buttons[d]
		if d == _current_dir8:
			_style_button(btn, COL_TRAINER_BLUE, COL_TRAINER_BLUE_HOVER, COL_TRAINER_BLUE_HOVER, COL_SURFACE_WHITE, 1, 6, 5, 2, COL_SURFACE_WHITE)
		else:
			_style_button(btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 5, 2, COL_INK_PRIMARY)

	# Update auto-tour button
	if _auto_tour_btn != null:
		if _auto_tour:
			_auto_tour_btn.text = "停止8方向巡展"
			_style_button(_auto_tour_btn, COL_AMBER_BORDER, Color(0.851, 0.467, 0.024, 1.0), COL_AMBER_INK, COL_SURFACE_WHITE, 1, 6, 6, 2, COL_SURFACE_WHITE)
		else:
			_auto_tour_btn.text = "自动8方向巡展"
			_style_button(_auto_tour_btn, COL_BLUE_TINT_BG, Color(0.859, 0.918, 0.996, 1.0), COL_BLUE_TINT_BORDER, COL_TRAINER_BLUE, 1, 6, 6, 2, COL_TRAINER_BLUE_HOVER)

	# Update 16 action buttons (crisp white default, vivid accent active with white text)
	for aid_var in _action_buttons.keys():
		var aid: String = str(aid_var)
		var btn: Button = _action_buttons[aid]
		if aid == _current_action:
			_style_button(btn, accent_solid, accent_solid.darkened(0.10), accent_ink, COL_SURFACE_WHITE, 1, 6, 4, 2, COL_SURFACE_WHITE)
		elif aid == "skill":
			_style_button(btn, _accent_soft_bg(accent, 0.14), _accent_soft_bg(accent, 0.22), accent, accent_ink, 1, 6, 4, 2, accent_ink)
		else:
			_style_button(btn, COL_SURFACE_WHITE, COL_SURFACE_HOVER, COL_BORDER_HAIRLINE, COL_INK_PRIMARY, 1, 6, 4, 2, COL_INK_PRIMARY)

	# Update 8-angle grid cell borders (sunlit sky-ivory default, golden Pikachu cream active)
	for d in range(_grid_cells.size()):
		var cell := _grid_cells[d]
		var lbl := _grid_labels[d]
		if d == _current_dir8:
			cell.add_theme_stylebox_override("panel", _make_box(COL_PIKA_CREAM, COL_AMBER_BORDER, 2, 8, 6, 4))
			lbl.add_theme_color_override("font_color", COL_AMBER_INK)
		else:
			cell.add_theme_stylebox_override("panel", _make_box(COL_SURFACE_SKY_IVORY, COL_BORDER_HAIRLINE, 1, 8, 6, 4))
			lbl.add_theme_color_override("font_color", COL_INK_PRIMARY)


func _is_pokemon_allowed(pid: String) -> bool:
	if _allowed_party.is_empty():
		return true
	return _allowed_party.has(pid)


func _refresh_select_button() -> void:
	if _select_btn == null:
		return
	if _is_pokemon_allowed(_current_pokemon_id):
		_select_btn.disabled = false
		_select_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_select_btn.text = "选用当前宝可梦"
	else:
		_select_btn.disabled = true
		_select_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		_select_btn.text = "本关未编入此搭档"


func _set_auto_tour(enabled: bool) -> void:
	_auto_tour = enabled
	_auto_tour_timer = 0.0
	_refresh_ui_highlights()


func _on_pokemon_card_clicked(pid: String) -> void:
	if pid == _current_pokemon_id:
		return
	_select_feedback_seq += 1
	_current_pokemon_id = pid
	_sync_all_previews(false)
	_play_sfx("ui_confirm", 0.04)


func _on_emotion_cell_clicked(emotion_id: String) -> void:
	var norm_id := _normalize_emotion_id(emotion_id)
	if norm_id == _current_emotion and not _emotion_zoom_open:
		_set_emotion_zoom(true)
		_play_sfx("ui_confirm", 0.04)
		return
	_current_emotion = norm_id
	_refresh_emotion_ui()
	_pulse_spotlight_preview()
	_play_sfx("ui_move", 0.04)


func _set_emotion_zoom(open_zoom: bool) -> void:
	_emotion_zoom_open = open_zoom
	_apply_right_tab_visibility()
	_refresh_emotion_ui()
	var target: Control = _emotion_zoom_panel if open_zoom else _emotion_grid_wrapper
	if target != null and is_inside_tree():
		if _emotion_tween != null and _emotion_tween.is_valid():
			_emotion_tween.kill()
		target.modulate.a = 0.0
		_emotion_tween = create_tween()
		_emotion_tween.tween_property(target, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _pulse_spotlight_preview() -> void:
	if _spotlight_panel == null or not is_inside_tree():
		return
	if _emotion_tween != null and _emotion_tween.is_valid():
		_emotion_tween.kill()
	_spotlight_panel.modulate = Color(1.0, 0.96, 0.84, 1.0)
	_emotion_tween = create_tween()
	_emotion_tween.tween_property(_spotlight_panel, "modulate", Color.WHITE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _step_emotion(delta_idx: int) -> void:
	var cur_idx: int = 0
	for i in range(EMOTION_DEFS.size()):
		if str(EMOTION_DEFS[i]["id"]) == _current_emotion:
			cur_idx = i
			break
	var next_idx: int = posmod(cur_idx + delta_idx, EMOTION_DEFS.size())
	_current_emotion = str(EMOTION_DEFS[next_idx]["id"])
	_refresh_emotion_ui()


func _on_select_pokemon_pressed() -> void:
	if not _is_pokemon_allowed(_current_pokemon_id):
		return
	_play_sfx("switch_poke", 0.0)
	if _hero_actor != null:
		_hero_actor.show_emote("sparkle")
	pokemon_selected.emit(_current_pokemon_id)
	if _select_btn != null:
		_select_feedback_seq += 1
		var captured_seq: int = _select_feedback_seq
		var info := PokemonActor.get_pokemon_info(_current_pokemon_id)
		_select_btn.text = "已选用 %s" % str(info.get("name_zh", ""))
		var reset_t := get_tree().create_timer(1.2)
		reset_t.timeout.connect(func() -> void:
			if captured_seq == _select_feedback_seq and is_instance_valid(_select_btn):
				_refresh_select_button()
		)


func _on_close_pressed() -> void:
	_auto_tour = false
	_emotion_zoom_open = false
	visible = false
	_play_sfx("ui_move", 0.0)
	closed.emit()


func _normalize_action_name(action_name: String) -> String:
	var low := action_name.strip_edges().to_lower()
	match low:
		"idle":
			return "idle"
		"walk":
			return "walk"
		"push", "attack":
			return "push"
		"charge":
			return "charge"
		"bump", "hurt":
			return "bump"
		"victory", "hop":
			return "victory"
		"rotate":
			return "rotate"
		"skill", "shoot", "strike", "cast":
			return "skill"
		"sleep":
			return "sleep"
		"wake":
			return "wake"
		"eat":
			return "eat"
		"pose":
			return "pose"
		"leap", "leapforth", "leap_forth":
			return "leap"
		"swing":
			return "swing"
		"double":
			return "double"
		"pull":
			return "pull"
		_:
			return "idle"


func _normalize_emotion_id(emotion_id: String) -> String:
	var cleaned := emotion_id.strip_edges().to_lower()
	for edef in EMOTION_DEFS:
		if str(edef["id"]).to_lower() == cleaned:
			return str(edef["id"])
	return "Normal"


func _get_action_def(action_id: String) -> Dictionary:
	for adef in ACTION_DEFS:
		if str(adef["id"]) == action_id:
			return adef
	return ACTION_DEFS[0]


func _get_emotion_def(emotion_id: String) -> Dictionary:
	for edef in EMOTION_DEFS:
		if str(edef["id"]) == emotion_id:
			return edef
	return EMOTION_DEFS[0]


func _is_action_single_row(pokemon_id: String, sheet_name: String) -> bool:
	var info: Dictionary = PokemonActor.get_pokemon_info(pokemon_id)
	var anims_var: Variant = info.get("animations", {})
	if anims_var is Dictionary:
		var anims: Dictionary = anims_var
		if anims.has(sheet_name) and anims[sheet_name] is Dictionary:
			var anim_data: Dictionary = anims[sheet_name]
			return int(anim_data.get("rows", 8)) <= 1
	return false


func _get_dir8_name_zh(dir8: int) -> String:
	var idx := posmod(dir8, 8)
	var names = PokemonActor.DIR8_NAMES_ZH
	if names is Array and idx < names.size():
		return str(names[idx])
	if names is Dictionary and names.has(idx):
		return str(names[idx])
	return DIR8_DEFAULT_NAMES_ZH[idx]


func _play_actor_action(actor: PokemonActor, action_name: String, force_loop: bool, speed_scale: float = 1.0) -> void:
	if actor == null:
		return
	var norm: String = _normalize_action_name(action_name)
	if PokemonActor.ACTION_ALIASES.has(norm):
		actor.play_action(norm, 1 if force_loop else 0, speed_scale)
		return
	# Authentic PMDCollab sheet fallback when PokemonActor has not yet registered V3 extra actions
	actor.play_action("idle", 1 if force_loop else 0, speed_scale)
	_apply_v3_sheet_fallback(actor, norm, force_loop, speed_scale)


func _apply_v3_sheet_fallback(actor: PokemonActor, action_id: String, force_loop: bool, speed_scale: float) -> void:
	var act_def := _get_action_def(action_id)
	var sheet_name: String = str(act_def.get("sheet", "Idle"))
	var pid: String = actor.get_pokemon_id()
	var info: Dictionary = PokemonActor.get_pokemon_info(pid)
	var anims_var: Variant = info.get("animations", {})
	if not (anims_var is Dictionary):
		return
	var anims: Dictionary = anims_var
	if not anims.has(sheet_name) or not (anims[sheet_name] is Dictionary):
		return
	var anim_data: Dictionary = anims[sheet_name]
	var file_path: String = str(anim_data.get("file", "assets/pokemon/%s/%s-Anim.png" % [pid, sheet_name]))
	var tex: Texture2D = PokemonActor.load_tex(file_path)
	if tex == null:
		return

	actor._current_action = action_id
	actor._active_sheet_name = sheet_name
	actor._active_anim_data = anim_data
	actor._active_sheet_tex = tex
	actor._frame_width = maxi(1, int(anim_data.get("FrameWidth", 32)))
	actor._frame_height = maxi(1, int(anim_data.get("FrameHeight", 40)))
	actor._frame_cols = maxi(1, int(anim_data.get("cols", 1)))
	actor._frame_rows = maxi(1, int(anim_data.get("rows", 8)))
	var hit_var: Variant = anim_data.get("HitFrame", null)
	actor._hit_frame = int(hit_var) if hit_var != null else -1

	actor._durations.clear()
	var raw_durs: Variant = anim_data.get("Durations", [])
	if raw_durs is Array:
		for d_val in (raw_durs as Array):
			actor._durations.append(maxi(1, int(d_val)))
	if actor._durations.is_empty():
		for _i in range(actor._frame_cols):
			actor._durations.append(8)

	actor._frame_index = 0
	actor._frame_elapsed = 0.0
	actor._action_elapsed = 0.0
	actor._looping = force_loop
	actor._speed_scale = maxf(0.1, speed_scale)
	if actor._atlas_tex != null:
		actor._atlas_tex.atlas = tex
	actor._update_atlas_region()


func _load_item_texture(rel_path: String) -> Texture2D:
	var tex: Texture2D = PokemonActor.load_tex(rel_path)
	if tex != null:
		return tex
	tex = PokemonActor.load_tex("res://" + rel_path)
	if tex != null:
		return tex
	var abs_path := ProjectSettings.globalize_path("res://" + rel_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _play_sfx(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if _audio_manager != null:
		_audio_manager.play_sfx(sfx_name, pitch_jitter)
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(sfx_name, pitch_jitter)
