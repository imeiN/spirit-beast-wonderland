class_name CompendiumModal
extends Control
## Calm Picture-Book Spirit & Knowledge Compendium (Warm Ivory, Soft Sage, Zero Clutter)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.12, 0.11, 0.35)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			AudioSynth.play_ui_click()
			queue_free()
	)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 0.10
	panel.anchor_bottom = 0.90
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 28, 2, 14))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "灵兽与知识图鉴  ·  伙伴 %d 只  ·  印记 %d 枚" % [
		GameState.captured_spirits.size(),
		GameState.unlocked_cards.size()
	]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_label(title, 21, UITheme.SAGE_DARK)
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "合上图鉴"
	UITheme.style_quiet_button(close_btn, 15)
	close_btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		queue_free()
	)
	top.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	var sp_row := HFlowContainer.new()
	sp_row.add_theme_constant_override("h_separation", 14)
	sp_row.add_theme_constant_override("v_separation", 14)
	content.add_child(sp_row)

	for sid in ["firefly", "sprout", "cloud", "sunbird", "mechcoon"]:
		var meta: Dictionary = GameState.SPIRIT_CATALOG[sid]
		var unlocked := GameState.captured_spirits.has(sid)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(265, 118)
		if unlocked:
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var sp_lore := "%s。%s" % [String(meta["name"]), String(meta["lore"])]
			card.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					AudioSynth.play_chime(2)
					AudioSynth.speak(sp_lore)
			)
		card.add_theme_stylebox_override(
			"panel",
			UITheme.make_panel_style(
				UITheme.CREAM_CARD if unlocked else Color("#EFECE6"),
				UITheme.SAND_BORDER,
				20,
				2 if unlocked else 1,
				2
			)
		)
		sp_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var nm := Label.new()
		nm.text = String(meta["name"]) if unlocked else "未遇见的小灵兽"
		UITheme.style_label(nm, 18, UITheme.INK_DARK if unlocked else UITheme.INK_MUTED)
		cv.add_child(nm)

		var lr := Label.new()
		lr.text = String(meta["lore"]) if unlocked else "继续在森林里探险就能遇见它。"
		lr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(lr, 14, UITheme.INK_MUTED, false)
		cv.add_child(lr)

	# Mastery overview: every knowledge point with a 0-3 star rating, so children
	# can see which topics need more practice (the review loop's visual anchor).
	var m_hdr := Label.new()
	m_hdr.text = "学习成长 · 点亮三颗星表示已经掌握"
	UITheme.style_label(m_hdr, 17, UITheme.SAGE_DARK)
	content.add_child(m_hdr)

	var mastery_box := VBoxContainer.new()
	mastery_box.add_theme_constant_override("separation", 6)
	content.add_child(mastery_box)
	for topic in GameState.MASTERY_TOPICS.keys():
		var stars := GameState.get_mastery_stars(String(topic))
		var row := HBoxContainer.new()
		var t_lbl := Label.new()
		t_lbl.text = String(GameState.MASTERY_TOPICS[topic])
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_label(t_lbl, 14, UITheme.INK_DARK, false)
		row.add_child(t_lbl)
		var star_lbl := Label.new()
		star_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
		UITheme.style_label(star_lbl, 15, UITheme.INK_MUTED, false)
		row.add_child(star_lbl)
		mastery_box.add_child(row)

	for c_entry in GameState.unlocked_cards:
		var kc := PanelContainer.new()
		kc.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#EEF5F0"), Color("#C5D9CC"), 18, 1, 0))
		content.add_child(kc)

		var kh := HBoxContainer.new()
		kh.add_theme_constant_override("separation", 14)
		kc.add_child(kh)

		var kv := VBoxContainer.new()
		kv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kh.add_child(kv)

		var kt := Label.new()
		kt.text = String(c_entry.get("title", ""))
		UITheme.style_label(kt, 17, UITheme.SAGE_DARK)
		kv.add_child(kt)

		var ks := Label.new()
		ks.text = String(c_entry.get("summary", ""))
		ks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(ks, 15, UITheme.INK_DARK, false)
		kv.add_child(ks)

		var spk := Button.new()
		spk.text = "朗读"
		UITheme.style_quiet_button(spk, 14)
		var read_txt := String(c_entry.get("summary", ""))
		spk.pressed.connect(func(): AudioSynth.speak(read_txt))
		kh.add_child(spk)
