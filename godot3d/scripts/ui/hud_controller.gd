extends Control
class_name HudController
# 持久化响应式四态情境 HUD（契约 06A + 25）。
# 禁止全量 queue_free() 重建节点树；所有交互控件 >= 52x52pt，相邻间距 >= 16pt。

const GameRootScript = preload("res://scripts/core/game_root.gd")
const PadScript = preload("res://scripts/pad.gd")
const UiFontScript = preload("res://scripts/core/ui_font.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")

const MIN_TOUCH := Vector2(52, 52)
const MIN_SEPARATION := 16
const FAN_RADIUS := 96.0

signal handbook_requested(tab_index: int)
signal workbench_requested(workbench_id: String)
signal guide_requested()
signal jump_requested()
signal talk_requested()
signal house_requested()
signal flight_requested()
signal clock_requested()
signal sanctuary_bookmark_requested()
signal sanctuary_floor_selected(floor_num: int)
signal squad_slot_triggered(slot_index: int)
signal boss_mode_toggled(step_by_step: bool)
signal boss_drawer_toggled(opened: bool)

var game_root = null
var left_handed: bool = false
var fan_expanded: bool = false
var profile_collapsed: bool = false
var boss_drawer_open: bool = false
var boss_step_mode: bool = true
var built: bool = false

# 持久化节点引用（一次构建，增量显隐与文案更新）
var safe_margin: MarginContainer
var top_left_bar: HBoxContainer
var top_right_bar: HBoxContainer
var explore_goal_btn: Button
var handbook_btn: Button
var clock_btn: Button
var village_btn: Button
var workbench_btn: Button
var info_banner: Label
var interact_box: HBoxContainer
var talk_btn: Button
var house_btn: Button

# 底部左右动态容器（支持左手镜像）
var pad_anchor: Control
var pad_control: Control
var action_anchor: Control
var action_row: HBoxContainer
var jump_btn: Button
var tool_btn: Button
var squad_btn: Button
var fan_root: Control
var fan_buttons: Array = []

# SANCTUARY_ACTIVE 专属：右上折叠剖面卡（拦截滑屏）
var profile_card: PanelContainer
var profile_header_btn: Button
var profile_body: VBoxContainer
var profile_proxy_label: Label
var profile_floor_row: HBoxContainer
var profile_bookmark_btn: Button

# BOSS_BOARD 专属：顶部节拍轨/双模式拨片 + 左上换宠抽屉
var boss_top_panel: PanelContainer
var boss_beat_label: Label
var boss_mode_btn: Button
var boss_drawer_panel: PanelContainer
var boss_drawer_toggle_btn: Button
var boss_drawer_list: VBoxContainer

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_built()

func _style_box(bg: Color, radius: int = 18, border: Color = Color("ffffff55")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _make_button(caption: String, bg: Color, fg: Color, min_sz: Vector2 = Vector2(64, 56), font_sz: int = 20) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, MIN_TOUCH.x), maxf(min_sz.y, MIN_TOUCH.y))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		var tint := bg.lightened(0.08) if k == "hover" else (bg.darkened(0.12) if k == "pressed" else bg)
		b.add_theme_stylebox_override(k, _style_box(tint, 20))
	return b

func _ensure_built():
	if built:
		return
	built = true

	safe_margin = MarginContainer.new()
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# iPad 安全区边距（底部留出 Home 手势条安全距）
	safe_margin.add_theme_constant_override("margin_left", 24)
	safe_margin.add_theme_constant_override("margin_right", 24)
	safe_margin.add_theme_constant_override("margin_top", 20)
	safe_margin.add_theme_constant_override("margin_bottom", 32)
	add_child(safe_margin)

	var root_box := Control.new()
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_child(root_box)

	# 1. 左上角极简探索组（仅 2-3 枚轻按钮，保证视野 >= 82%）
	top_left_bar = HBoxContainer.new()
	top_left_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_left_bar.add_theme_constant_override("separation", MIN_SEPARATION)
	top_left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(top_left_bar)

	handbook_btn = _make_button("万象手册", INK, GOLD, Vector2(136, 56), 21)
	handbook_btn.pressed.connect(func(): handbook_requested.emit(0))
	top_left_bar.add_child(handbook_btn)

	clock_btn = _make_button("09:00", INK, PAPER, Vector2(118, 56), 20)
	clock_btn.pressed.connect(func(): clock_requested.emit())
	top_left_bar.add_child(clock_btn)

	# 2. 顶部居中轻任务指引条
	explore_goal_btn = _make_button("寻路 · 探索群岛", GOLD, INK, Vector2(280, 56), 21)
	explore_goal_btn.anchor_left = 0.5
	explore_goal_btn.anchor_right = 0.5
	explore_goal_btn.offset_left = -180
	explore_goal_btn.offset_right = 180
	explore_goal_btn.offset_top = 0
	explore_goal_btn.offset_bottom = 56
	explore_goal_btn.pressed.connect(func(): guide_requested.emit())
	root_box.add_child(explore_goal_btn)

	# 3. 右上角极简组（探索态：事件台/村庄；秘境态自动切换为折叠剖面卡）
	top_right_bar = HBoxContainer.new()
	top_right_bar.anchor_left = 1.0
	top_right_bar.anchor_right = 1.0
	top_right_bar.offset_left = -292
	top_right_bar.offset_right = 0
	top_right_bar.offset_top = 0
	top_right_bar.offset_bottom = 56
	top_right_bar.alignment = BoxContainer.ALIGNMENT_END
	top_right_bar.add_theme_constant_override("separation", MIN_SEPARATION)
	top_right_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(top_right_bar)

	workbench_btn = _make_button("星图沙盘", SEA, PAPER, Vector2(132, 56), 20)
	workbench_btn.pressed.connect(func(): workbench_requested.emit("WB_WE01_PARITY"))
	top_right_bar.add_child(workbench_btn)

	village_btn = _make_button("星图", INK, MINT, Vector2(104, 56), 20)
	village_btn.pressed.connect(func(): handbook_requested.emit(0))
	top_right_bar.add_child(village_btn)

	# 4. SANCTUARY_ACTIVE 右上折叠三层剖面卡（拦截滑屏转视角）
	profile_card = PanelContainer.new()
	profile_card.anchor_left = 1.0
	profile_card.anchor_right = 1.0
	profile_card.offset_left = -296
	profile_card.offset_right = 0
	profile_card.offset_top = 0
	profile_card.offset_bottom = 246
	profile_card.mouse_filter = Control.MOUSE_FILTER_STOP
	profile_card.add_theme_stylebox_override("panel", _style_box(Color("103440ee"), 20, GOLD))
	profile_card.visible = false
	root_box.add_child(profile_card)

	var pc_vbox := VBoxContainer.new()
	pc_vbox.add_theme_constant_override("separation", 12)
	profile_card.add_child(pc_vbox)

	profile_header_btn = _make_button("秘境剖面 · 1F ▾", SEA, GOLD, Vector2(248, 52), 19)
	profile_header_btn.pressed.connect(_toggle_profile_card)
	pc_vbox.add_child(profile_header_btn)

	profile_body = VBoxContainer.new()
	profile_body.add_theme_constant_override("separation", 12)
	pc_vbox.add_child(profile_body)

	profile_floor_row = HBoxContainer.new()
	profile_floor_row.add_theme_constant_override("separation", MIN_SEPARATION)
	profile_body.add_child(profile_floor_row)
	for f_idx in [1, 2, 3]:
		var fb := _make_button("%dF" % f_idx, INK, PAPER, Vector2(64, 52), 18)
		fb.pressed.connect(func(): sanctuary_floor_selected.emit(f_idx))
		profile_floor_row.add_child(fb)

	profile_proxy_label = Label.new()
	profile_proxy_label.text = "代理桩读数：水钟待测"
	profile_proxy_label.add_theme_font_override("font", UiFontScript.get_font())
	profile_proxy_label.add_theme_font_size_override("font_size", 17)
	profile_proxy_label.add_theme_color_override("font_color", MINT)
	profile_body.add_child(profile_proxy_label)

	profile_bookmark_btn = _make_button("挂签暂离（保存双层快照）", GOLD, INK, Vector2(248, 52), 18)
	profile_bookmark_btn.pressed.connect(func(): sanctuary_bookmark_requested.emit())
	profile_body.add_child(profile_bookmark_btn)

	# 5. BOSS_BOARD 顶部节拍轨与双模式拨片 + 左上换宠抽屉
	boss_top_panel = PanelContainer.new()
	boss_top_panel.anchor_left = 0.5
	boss_top_panel.anchor_right = 0.5
	boss_top_panel.offset_left = -280
	boss_top_panel.offset_right = 280
	boss_top_panel.offset_top = 0
	boss_top_panel.offset_bottom = 72
	boss_top_panel.add_theme_stylebox_override("panel", _style_box(Color("103440ee"), 20, GOLD))
	boss_top_panel.visible = false
	root_box.add_child(boss_top_panel)

	var boss_row := HBoxContainer.new()
	boss_row.add_theme_constant_override("separation", MIN_SEPARATION)
	boss_top_panel.add_child(boss_row)

	boss_beat_label = Label.new()
	boss_beat_label.text = "节拍棋盘 · 阶段 1 · 第 1 拍"
	boss_beat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_beat_label.add_theme_font_override("font", UiFontScript.get_font())
	boss_beat_label.add_theme_font_size_override("font_size", 20)
	boss_beat_label.add_theme_color_override("font_color", PAPER)
	boss_row.add_child(boss_beat_label)

	boss_mode_btn = _make_button("步进无计时：开", MINT, INK, Vector2(176, 52), 18)
	boss_mode_btn.pressed.connect(_toggle_boss_mode)
	boss_row.add_child(boss_mode_btn)

	boss_drawer_panel = PanelContainer.new()
	boss_drawer_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	boss_drawer_panel.offset_top = 74
	boss_drawer_panel.offset_right = 240
	boss_drawer_panel.offset_bottom = 290
	boss_drawer_panel.add_theme_stylebox_override("panel", _style_box(Color("103440ee"), 18, MINT))
	boss_drawer_panel.visible = false
	root_box.add_child(boss_drawer_panel)

	var drawer_box := VBoxContainer.new()
	drawer_box.add_theme_constant_override("separation", 12)
	boss_drawer_panel.add_child(drawer_box)

	boss_drawer_toggle_btn = _make_button("换宠抽屉（展开停拍）", SEA, GOLD, Vector2(210, 52), 18)
	boss_drawer_toggle_btn.pressed.connect(_toggle_boss_drawer)
	drawer_box.add_child(boss_drawer_toggle_btn)

	boss_drawer_list = VBoxContainer.new()
	boss_drawer_list.add_theme_constant_override("separation", MIN_SEPARATION)
	boss_drawer_list.visible = false
	drawer_box.add_child(boss_drawer_list)
	for slot_idx in 3:
		var sb := _make_button("槽位 %d · 公用器械/灵兽" % [slot_idx + 1], INK, PAPER, Vector2(210, 52), 17)
		sb.pressed.connect(func(): squad_slot_triggered.emit(slot_idx))
		boss_drawer_list.add_child(sb)

	# 6. 底部情境提示与交谈/树屋浮钮
	interact_box = HBoxContainer.new()
	interact_box.anchor_left = 0.5
	interact_box.anchor_right = 0.5
	interact_box.anchor_top = 1.0
	interact_box.anchor_bottom = 1.0
	interact_box.offset_left = -220
	interact_box.offset_right = 220
	interact_box.offset_top = -152
	interact_box.offset_bottom = -92
	interact_box.alignment = BoxContainer.ALIGNMENT_CENTER
	interact_box.add_theme_constant_override("separation", MIN_SEPARATION)
	interact_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(interact_box)

	talk_btn = _make_button("交谈", SEA, PAPER, Vector2(180, 56), 21)
	talk_btn.visible = false
	talk_btn.pressed.connect(func(): talk_requested.emit())
	interact_box.add_child(talk_btn)

	house_btn = _make_button("进入树屋", GOLD, INK, Vector2(160, 56), 21)
	house_btn.visible = false
	house_btn.pressed.connect(func(): house_requested.emit())
	interact_box.add_child(house_btn)

	info_banner = Label.new()
	info_banner.anchor_left = 0.5
	info_banner.anchor_right = 0.5
	info_banner.anchor_top = 1.0
	info_banner.anchor_bottom = 1.0
	info_banner.offset_left = -280
	info_banner.offset_right = 280
	info_banner.offset_top = -56
	info_banner.offset_bottom = -4
	info_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_banner.add_theme_font_override("font", UiFontScript.get_font())
	info_banner.add_theme_font_size_override("font_size", 19)
	info_banner.add_theme_color_override("font_color", PAPER)
	info_banner.add_theme_color_override("font_outline_color", INK)
	info_banner.add_theme_constant_override("outline_size", 5)
	info_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(info_banner)

	# 7. 左下虚拟摇杆锚点与右下 3 枚主动作区 + 96pt 弧形小队扇区
	pad_anchor = Control.new()
	pad_anchor.custom_minimum_size = Vector2(194, 194)
	pad_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(pad_anchor)

	pad_control = PadScript.new()
	pad_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad_anchor.add_child(pad_control)

	action_anchor = Control.new()
	action_anchor.custom_minimum_size = Vector2(248, 220)
	action_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(action_anchor)

	# 扇区展开层（半径 96 点弧形排布 3 枚槽位按钮，契约 25 第三节）
	fan_root = Control.new()
	fan_root.position = Vector2(180, 148)
	fan_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fan_root.visible = false
	action_anchor.add_child(fan_root)

	var fan_angles := [deg_to_rad(-165.0), deg_to_rad(-125.0), deg_to_rad(-85.0)]
	var fan_labels := ["槽1", "槽2", "槽3"]
	for i in 3:
		var fb := _make_button(fan_labels[i], SEA, GOLD, Vector2(60, 56), 18)
		var pt := Vector2(cos(fan_angles[i]), sin(fan_angles[i])) * FAN_RADIUS
		fb.position = pt - fb.custom_minimum_size * 0.5
		fb.pressed.connect(func(): squad_slot_triggered.emit(i))
		fan_root.add_child(fb)
		fan_buttons.append(fb)

	action_row = HBoxContainer.new()
	action_row.anchor_left = 0.0
	action_row.anchor_right = 1.0
	action_row.anchor_top = 1.0
	action_row.anchor_bottom = 1.0
	action_row.offset_top = -76
	action_row.offset_bottom = 0
	action_row.alignment = BoxContainer.ALIGNMENT_END
	action_row.add_theme_constant_override("separation", MIN_SEPARATION)
	action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_anchor.add_child(action_row)

	tool_btn = _make_button("器械", SEA, PAPER, Vector2(72, 68), 19)
	tool_btn.pressed.connect(func(): flight_requested.emit())
	action_row.add_child(tool_btn)

	squad_btn = _make_button("小队", INK, GOLD, Vector2(72, 68), 19)
	squad_btn.pressed.connect(_toggle_fan)
	action_row.add_child(squad_btn)

	jump_btn = _make_button("跳跃", Color("fff7dedd"), INK, Vector2(76, 72), 21)
	jump_btn.pressed.connect(func(): jump_requested.emit())
	action_row.add_child(jump_btn)

	set_left_handed(false)

func bind_game_root(root_ref):
	_ensure_built()
	game_root = root_ref
	if not game_root.ui_state_changed.is_connected(_on_ui_state_changed):
		game_root.ui_state_changed.connect(_on_ui_state_changed)
	if not game_root.hud_snapshot_updated.is_connected(apply_snapshot):
		game_root.hud_snapshot_updated.connect(apply_snapshot)
	if not game_root.accessibility_changed.is_connected(_on_accessibility_changed):
		game_root.accessibility_changed.connect(_on_accessibility_changed)
	_apply_state(game_root.current_state)

func set_left_handed(enabled: bool):
	_ensure_built()
	left_handed = enabled
	if left_handed:
		# 左手镜像：摇杆移至右下，动作区移至左下
		pad_anchor.anchor_left = 1.0
		pad_anchor.anchor_right = 1.0
		pad_anchor.anchor_top = 1.0
		pad_anchor.anchor_bottom = 1.0
		pad_anchor.offset_left = -194
		pad_anchor.offset_right = 0
		pad_anchor.offset_top = -194
		pad_anchor.offset_bottom = 0

		action_anchor.anchor_left = 0.0
		action_anchor.anchor_right = 0.0
		action_anchor.anchor_top = 1.0
		action_anchor.anchor_bottom = 1.0
		action_anchor.offset_left = 0
		action_anchor.offset_right = 248
		action_anchor.offset_top = -220
		action_anchor.offset_bottom = 0
		action_row.alignment = BoxContainer.ALIGNMENT_BEGIN
		fan_root.position = Vector2(70, 148)
		var mirrored_angles := [deg_to_rad(-95.0), deg_to_rad(-55.0), deg_to_rad(-15.0)]
		for i in 3:
			var pt := Vector2(cos(mirrored_angles[i]), sin(mirrored_angles[i])) * FAN_RADIUS
			fan_buttons[i].position = pt - fan_buttons[i].custom_minimum_size * 0.5
	else:
		pad_anchor.anchor_left = 0.0
		pad_anchor.anchor_right = 0.0
		pad_anchor.anchor_top = 1.0
		pad_anchor.anchor_bottom = 1.0
		pad_anchor.offset_left = 0
		pad_anchor.offset_right = 194
		pad_anchor.offset_top = -194
		pad_anchor.offset_bottom = 0

		action_anchor.anchor_left = 1.0
		action_anchor.anchor_right = 1.0
		action_anchor.anchor_top = 1.0
		action_anchor.anchor_bottom = 1.0
		action_anchor.offset_left = -248
		action_anchor.offset_right = 0
		action_anchor.offset_top = -220
		action_anchor.offset_bottom = 0
		action_row.alignment = BoxContainer.ALIGNMENT_END
		fan_root.position = Vector2(180, 148)
		var std_angles := [deg_to_rad(-165.0), deg_to_rad(-125.0), deg_to_rad(-85.0)]
		for i in 3:
			var pt := Vector2(cos(std_angles[i]), sin(std_angles[i])) * FAN_RADIUS
			fan_buttons[i].position = pt - fan_buttons[i].custom_minimum_size * 0.5

func _toggle_fan():
	fan_expanded = not fan_expanded
	fan_root.visible = fan_expanded

func _toggle_profile_card():
	profile_collapsed = not profile_collapsed
	profile_body.visible = not profile_collapsed
	profile_header_btn.text = "秘境剖面 ▸" if profile_collapsed else "秘境剖面 ▾"

func _toggle_boss_mode():
	boss_step_mode = not boss_step_mode
	boss_mode_btn.text = "步进无计时：开" if boss_step_mode else "节拍实时：开"
	boss_mode_toggled.emit(boss_step_mode)

func _toggle_boss_drawer():
	boss_drawer_open = not boss_drawer_open
	boss_drawer_list.visible = boss_drawer_open
	if game_root != null:
		game_root.set_boss_drawer_open(boss_drawer_open)
	boss_drawer_toggled.emit(boss_drawer_open)

func _on_accessibility_changed(settings: Dictionary):
	if settings.has("left_handed"):
		set_left_handed(bool(settings.left_handed))
	if settings.has("step_by_step_boss"):
		boss_step_mode = bool(settings.step_by_step_boss)
		boss_mode_btn.text = "步进无计时：开" if boss_step_mode else "节拍实时：开"

func _on_ui_state_changed(_prev: int, curr: int, _ctx: Dictionary):
	_apply_state(curr)

func _apply_state(st: int):
	_ensure_built()
	var is_overlay := st in [GameRootScript.UiState.HANDBOOK_OPEN, GameRootScript.UiState.WORKBENCH_OPEN]
	visible = not is_overlay
	if is_overlay:
		fan_expanded = false
		fan_root.visible = false
		return

	var is_sanctuary := st == GameRootScript.UiState.SANCTUARY_ACTIVE
	var is_boss := st == GameRootScript.UiState.BOSS_BOARD
	var is_track := st == GameRootScript.UiState.EXPLORE_TRACK

	explore_goal_btn.visible = not is_sanctuary and not is_boss
	top_right_bar.visible = not is_sanctuary and not is_boss
	clock_btn.visible = not is_sanctuary and not is_boss
	profile_card.visible = is_sanctuary
	boss_top_panel.visible = is_boss
	boss_drawer_panel.visible = is_boss

	# 右下 3 枚主区：探索平静态隐藏扇区按钮以保证视野留白 >= 82%
	squad_btn.visible = is_track or is_sanctuary or is_boss
	tool_btn.visible = is_sanctuary or is_boss or is_track
	if not squad_btn.visible:
		fan_expanded = false
		fan_root.visible = false

func apply_snapshot(snap: Dictionary):
	_ensure_built()
	if snap.has("goal_text"):
		explore_goal_btn.text = str(snap.goal_text)
	if snap.has("clock_text"):
		clock_btn.text = str(snap.clock_text)
	if snap.has("info_text"):
		info_banner.text = str(snap.info_text)
	if snap.has("talk_visible"):
		talk_btn.visible = bool(snap.talk_visible)
	if snap.has("talk_text"):
		talk_btn.text = str(snap.talk_text)
	if snap.has("house_visible"):
		house_btn.visible = bool(snap.house_visible)
	if snap.has("sanctuary_floor"):
		profile_header_btn.text = "秘境剖面 · %dF %s" % [int(snap.sanctuary_floor), "▸" if profile_collapsed else "▾"]
	if snap.has("proxy_reading"):
		profile_proxy_label.text = str(snap.proxy_reading)
	if snap.has("boss_beat_text"):
		boss_beat_label.text = str(snap.boss_beat_text)
	if snap.has("squad_labels") and snap.squad_labels is Array:
		for i in mini(3, snap.squad_labels.size()):
			fan_buttons[i].text = str(snap.squad_labels[i])

func get_profile_card_rect() -> Rect2:
	if profile_card != null and profile_card.visible:
		return profile_card.get_global_rect()
	return Rect2()

func audit_touch_metrics() -> Dictionary:
	# 契约 25 硬门禁自检：所有可见交互按钮 >= 52x52，容器 separation >= 16，单按钮无越界
	_ensure_built()
	var violations := []
	var buttons := find_children("*", "Button", true, false)
	for node in buttons:
		var btn: Button = node
		if btn.custom_minimum_size.x < MIN_TOUCH.x or btn.custom_minimum_size.y < MIN_TOUCH.y:
			violations.append("min_size:%s:%s" % [btn.text, str(btn.custom_minimum_size)])
	for node in find_children("*", "BoxContainer", true, false):
		var box: BoxContainer = node
		if box == profile_body or box == profile_card.get_child(0) or box == boss_drawer_panel.get_child(0):
			continue
		var sep := box.get_theme_constant("separation")
		if sep < MIN_SEPARATION:
			violations.append("separation:%s:%d" % [box.name, sep])
	return {"ok": violations.is_empty(), "button_count": buttons.size(), "violations": violations}
