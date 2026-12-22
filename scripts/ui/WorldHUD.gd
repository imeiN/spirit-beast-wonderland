extends CanvasLayer
## Overworld heads-up display: slim top bar, contextual interaction pill and
## soft toast. Purely presentational - it emits intent signals and never touches
## GameState or the player position directly.

signal treehouse_requested
signal compendium_requested
signal switch_hero_requested
signal interact_requested
signal ground_input(event: InputEvent)

var _status_lbl: Label
var _quest_lbl: Label
var _interact_btn: Button
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _root: Control

func _ready() -> void:
	_build()

func _build() -> void:
	var root := Control.new()
	_root = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	root.gui_input.connect(func(e: InputEvent): ground_input.emit(e))
	add_child(root)


	# Minimalist Top Row: [Left: Hero & Acorns] [Center: Gentle Guide] [Right: Treehouse & Book]
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.02
	top_bar.anchor_right = 0.98
	top_bar.offset_top = 16
	top_bar.offset_bottom = 64
	top_bar.add_theme_constant_override("separation", 14)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_bar)

	var left_pill := PanelContainer.new()
	left_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 22, 2, 6))
	top_bar.add_child(left_pill)
	_status_lbl = Label.new()
	UITheme.style_label(_status_lbl, 17, UITheme.INK_DARK)
	left_pill.add_child(_status_lbl)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer_l)

	var center_pill := PanelContainer.new()
	center_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.99, 0.98, 0.95, 0.90), UITheme.SAND_BORDER, 22, 1, 4))
	top_bar.add_child(center_pill)
	_quest_lbl = Label.new()
	UITheme.style_label(_quest_lbl, 16, UITheme.SAGE_DARK, false)
	center_pill.add_child(_quest_lbl)

	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer_r)

	var right_btns := HBoxContainer.new()
	right_btns.add_theme_constant_override("separation", 10)
	top_bar.add_child(right_btns)
	right_btns.add_child(_make_button("树屋", 82, 16, treehouse_requested))
	right_btns.add_child(_make_button("图鉴", 82, 16, compendium_requested))
	right_btns.add_child(_make_button("换伙伴", 88, 15, switch_hero_requested))

	# Single soft action pill when standing near an NPC or landmark
	_interact_btn = Button.new()
	_interact_btn.anchor_left = 0.5
	_interact_btn.anchor_right = 0.5
	_interact_btn.anchor_top = 1.0
	_interact_btn.anchor_bottom = 1.0
	_interact_btn.offset_left = -125
	_interact_btn.offset_right = 125
	_interact_btn.offset_top = -76
	_interact_btn.offset_bottom = -24
	_interact_btn.visible = false
	UITheme.style_button(_interact_btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 18, 24)
	_interact_btn.pressed.connect(func(): interact_requested.emit())
	root.add_child(_interact_btn)

	# Quiet soft toast pill
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.28
	_toast_panel.anchor_right = 0.72
	_toast_panel.offset_top = 78
	_toast_panel.offset_bottom = 126
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAGE_GREEN, 22, 2, 8))
	root.add_child(_toast_panel)
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_toast_lbl, 16, UITheme.SAGE_DARK)
	_toast_panel.add_child(_toast_lbl)

func _make_button(text: String, width: int, font_size: int, sig: Signal) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(width, 44)
	UITheme.style_quiet_button(btn, font_size)
	btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		sig.emit()
	)
	return btn

func refresh(status_text: String, quest_text: String) -> void:
	if not _status_lbl:
		return
	_status_lbl.text = status_text
	_quest_lbl.text = quest_text

func set_cursor(shape: Control.CursorShape) -> void:
	if _root:
		_root.mouse_default_cursor_shape = shape

func set_interaction_prompt(text: String, visible: bool) -> void:
	if not _interact_btn:
		return
	_interact_btn.visible = visible
	if visible:
		_interact_btn.text = text

func show_toast(msg: String) -> void:
	if not _toast_lbl:
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(_toast_panel):
		_toast_panel.visible = false
