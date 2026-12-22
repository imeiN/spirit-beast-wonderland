class_name StoryDialogBox
extends Control
## Calm Picture-Book Dialogue Card (Minimalist, Warm Ivory, Zero Visual Clutter)

signal dialog_finished(action_id: String)

var _npc_kind: String = "owl"
var _speaker_name: String = ""
var _lines: Array = []
var _verse_note: String = ""
var _action_label: String = "去帮忙"
var _action_id: String = ""
var _line_idx: int = 0
var _t: float = 0.0
var _speak_timer: float = 2.8

var _speaker_lbl: Label
var _body_lbl: Label
var _verse_lbl: Label
var _next_btn: Button
var _portrait_box: Control

func setup_dialog(
	npc_kind: String,
	speaker: String,
	lines: Array,
	verse_note: String,
	action_label: String,
	action_id: String
) -> void:
	_npc_kind = npc_kind
	_speaker_name = speaker
	_lines = lines
	_verse_note = verse_note
	_action_label = action_label
	_action_id = action_id
	_line_idx = 0
	if is_node_ready():
		_refresh_view()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_view()

func _process(delta: float) -> void:
	_t += delta
	if _speak_timer > 0.0:
		_speak_timer = maxf(0.0, _speak_timer - delta)
	if _portrait_box:
		_portrait_box.queue_redraw()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.12, 0.11, 0.28)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			dialog_finished.emit("")
			queue_free()
	)
	add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.16
	card.anchor_right = 0.84
	card.anchor_top = 0.60
	card.anchor_bottom = 0.92
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 28, 2, 12))
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_next_pressed()
	)
	add_child(card)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	card.add_child(hbox)

	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(136, 136)
	p_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_CARD, UITheme.SAND_BORDER, 22, 1, 0))
	hbox.add_child(p_frame)

	_portrait_box = Control.new()
	_portrait_box.custom_minimum_size = Vector2(116, 116)
	_portrait_box.draw.connect(func():
		var c := _portrait_box.size * 0.5 + Vector2(0, 14)
		var st := "talk" if _speak_timer > 0.0 else "idle"
		if _npc_kind == "boss":
			ArtDraw.draw_fog_boss(_portrait_box, c, _t, 1.08, 0.0, "talk" if st == "talk" else "happy")
		else:
			ArtDraw.draw_npc(_portrait_box, c, _npc_kind, _t, false, st, 1.0, 1.15)
	)
	p_frame.add_child(_portrait_box)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	hbox.add_child(vbox)

	var top_row := HBoxContainer.new()
	vbox.add_child(top_row)

	_speaker_lbl = Label.new()
	UITheme.style_label(_speaker_lbl, 20, UITheme.SAGE_DARK)
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_speaker_lbl)

	var speak_btn := Button.new()
	speak_btn.text = "朗读"
	UITheme.style_quiet_button(speak_btn, 14)
	speak_btn.pressed.connect(func():
		if _line_idx < _lines.size():
			_speak_timer = 2.8
			AudioSynth.speak(String(_lines[_line_idx]))
	)
	top_row.add_child(speak_btn)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_label(_body_lbl, 20, UITheme.INK_DARK, false)
	vbox.add_child(_body_lbl)

	_verse_lbl = Label.new()
	_verse_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_label(_verse_lbl, 15, UITheme.INK_MUTED, false)
	vbox.add_child(_verse_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var close_btn := Button.new()
	close_btn.text = "稍后"
	UITheme.style_quiet_button(close_btn, 16)
	close_btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		dialog_finished.emit("")
		queue_free()
	)
	btn_row.add_child(close_btn)

	_next_btn = Button.new()
	_next_btn.custom_minimum_size = Vector2(180, 46)
	UITheme.style_button(_next_btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 18, 18)
	_next_btn.pressed.connect(_on_next_pressed)
	btn_row.add_child(_next_btn)

func _refresh_view() -> void:
	if not _speaker_lbl:
		return
	_speaker_lbl.text = _speaker_name
	var txt := String(_lines[_line_idx]) if _line_idx < _lines.size() else ""
	_body_lbl.text = txt
	_verse_lbl.visible = not _verse_note.is_empty()
	_verse_lbl.text = _verse_note
	_next_btn.text = "继续" if (_line_idx + 1 < _lines.size()) else _action_label
	_speak_timer = clampf(float(txt.length()) * 0.14, 1.8, 4.2)
	AudioSynth.speak(txt)

func _on_next_pressed() -> void:
	AudioSynth.play_chime(1)
	if _line_idx + 1 < _lines.size():
		_line_idx += 1
		_refresh_view()
	else:
		var act := _action_id
		dialog_finished.emit(act)
		queue_free()
