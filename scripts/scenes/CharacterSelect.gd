class_name CharacterSelectScene
extends Control
## Serene Children's Picture-Book Hero Selection Stage (Soft Pastel Watercolor, Calm Spacing, Zero Noise)

signal adventure_started

var _selected_id: String = "fox"
var _name_input: LineEdit
var _cards: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_selection()
	AudioSynth.speak("欢迎来到万象森友岛，选一只喜欢的小动物伙伴出发吧。")

func _draw() -> void:
	var bg_tex := ArtDraw.get_tex("bg_battle")
	if bg_tex:
		draw_texture_rect(bg_tex, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.88))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.97, 0.95, 0.90, 0.55))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#EDE7DA"))

func _build_ui() -> void:
	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 48)
	root_margin.add_theme_constant_override("margin_right", 48)
	root_margin.add_theme_constant_override("margin_top", 32)
	root_margin.add_theme_constant_override("margin_bottom", 32)
	add_child(root_margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root_margin.add_child(vbox)

	var title := Label.new()
	title.text = "灵兽奇境 · 万象森友岛"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 34, UITheme.INK_DARK)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "选一位小动物伙伴，去森林里点亮灯塔、修好小桥吧"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(sub, 18, UITheme.INK_MUTED, false)
	vbox.add_child(sub)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 26)
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cards_row)

	for hid in ["fox", "panda", "bunny"]:
		var meta: Dictionary = GameState.HERO_CATALOG[hid]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(320, 380)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card_hid: String = String(hid)
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				var mb := ev as InputEventMouseButton
				AudioSynth.play_chime(2)
				_selected_id = card_hid
				if _name_input:
					_name_input.text = String(meta["name"])
				_refresh_selection()
				if mb.double_click:
					AudioSynth.play_world_unlock()
					GameState.create_new_hero(_selected_id, _name_input.text)
					adventure_started.emit()
		)
		cards_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_child(cv)

		var preview := HeroPreviewWidget.new()
		preview.hero_id = hid
		preview.spirit_id = String(meta["starter_pet"])
		preview.preview_scale = 1.65
		preview.custom_minimum_size = Vector2(200, 185)
		preview.mouse_filter = Control.MOUSE_FILTER_PASS
		cv.add_child(preview)

		var h_title := Label.new()
		h_title.text = "%s · %s" % [String(meta["species"]), String(meta["name"])]
		h_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(h_title, 22, UITheme.INK_DARK)
		cv.add_child(h_title)

		var desc := Label.new()
		desc.text = String(meta["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(desc, 15, UITheme.INK_MUTED, false)
		cv.add_child(desc)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(0, 44)
		pick_btn.pressed.connect(func():
			AudioSynth.play_chime(2)
			_selected_id = hid
			if _name_input:
				_name_input.text = String(meta["name"])
			_refresh_selection()
		)
		cv.add_child(pick_btn)
		_cards[hid] = {"panel": card, "btn": pick_btn, "meta": meta, "preview": preview}

	var bottom_bar := PanelContainer.new()
	bottom_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 24, 2, 8))
	vbox.add_child(bottom_bar)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 18)
	bottom_bar.add_child(bh)

	var name_prompt := Label.new()
	name_prompt.text = "伙伴名字"
	UITheme.style_label(name_prompt, 17, UITheme.INK_MUTED)
	bh.add_child(name_prompt)

	_name_input = LineEdit.new()
	_name_input.text = "阿墨"
	_name_input.max_length = 8
	_name_input.custom_minimum_size = Vector2(160, 44)
	_name_input.add_theme_font_size_override("font_size", 18)
	_name_input.add_theme_color_override("font_color", UITheme.INK_DARK)
	_name_input.add_theme_stylebox_override("normal", UITheme.make_panel_style(Color("#F4EFE4"), UITheme.SAND_BORDER, 14, 1, 0))
	bh.add_child(_name_input)

	if GameState.hero_created:
		var cont_btn := Button.new()
		cont_btn.text = "继续上次旅程（%s）" % GameState.hero_custom_name
		cont_btn.custom_minimum_size = Vector2(210, 48)
		UITheme.style_quiet_button(cont_btn, 16)
		cont_btn.pressed.connect(func():
			AudioSynth.play_world_unlock()
			adventure_started.emit()
		)
		bh.add_child(cont_btn)

	var start_btn := Button.new()
	start_btn.text = "出发登岛"
	start_btn.custom_minimum_size = Vector2(200, 48)
	UITheme.style_button(start_btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 19, 18)
	start_btn.pressed.connect(func():
		AudioSynth.play_world_unlock()
		GameState.create_new_hero(_selected_id, _name_input.text)
		adventure_started.emit()
	)
	bh.add_child(start_btn)

func _refresh_selection() -> void:
	for hid in _cards.keys():
		var item: Dictionary = _cards[hid]
		var panel: PanelContainer = item["panel"]
		var btn: Button = item["btn"]
		var meta: Dictionary = item["meta"]
		var preview: HeroPreviewWidget = item["preview"]
		var active: bool = (String(hid) == _selected_id)
		if active:
			panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#FFFDF9"), UITheme.SAGE_GREEN, 26, 2, 10))
			btn.text = "已选择"
			UITheme.style_button(btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 16, 16)
			preview.anim_state = "showcase"
			preview.trigger_cheer(1.25)
		else:
			panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.98, 0.96, 0.93, 0.86), UITheme.SAND_BORDER, 24, 1, 4))
			btn.text = "选择%s" % String(meta["name"])
			UITheme.style_quiet_button(btn, 16)
			preview.anim_state = "idle"
