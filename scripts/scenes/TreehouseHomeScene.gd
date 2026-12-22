class_name TreehouseHomeScene
extends Control
## Cozy Hand-Painted Picture-Book Treehouse Room (Full-Bleed Watercolor Interior, Calm Oat & Sage Sidebar)

signal back_to_island_requested

var _room_canvas: Control
var _acorn_lbl: Label
var _status_lbl: Label
var _shop_box: VBoxContainer
var _hat_box: VBoxContainer
var _pet_box: HFlowContainer
var _dragging_item_id: String = ""
var _selected_item_id: String = ""
var _press_start_pt: Vector2 = Vector2.ZERO
var _hero_pos: Vector2 = Vector2(420, 415)
var _hero_target: Vector2 = Vector2(420, 415)
var _hero_facing: float = 1.0
var _hero_walking: bool = false
var _hero_cheer_timer: float = 0.0
var _foot_puffs: Array = []
var _puff_cd: float = 0.0
var _t: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_lists()

func _process(delta: float) -> void:
	_t += delta
	if _hero_cheer_timer > 0.0:
		_hero_cheer_timer = maxf(0.0, _hero_cheer_timer - delta)
	var diff := _hero_target - _hero_pos
	if diff.length() > 6.0:
		_hero_walking = true
		if absf(diff.x) > 2.0:
			_hero_facing = 1.0 if diff.x > 0.0 else -1.0
		_hero_pos += diff.normalized() * minf(diff.length(), 220.0 * delta)
	else:
		_hero_walking = false
	if _puff_cd > 0.0:
		_puff_cd = maxf(0.0, _puff_cd - delta)
	if _hero_walking and _puff_cd <= 0.0:
		_puff_cd = 0.17
		_foot_puffs.append({
			"pos": _hero_pos + Vector2(-12.0 * _hero_facing, 20.0),
			"vel": Vector2(-15.0 * _hero_facing, -10.0),
			"r": 6.5,
			"life": 0.42
		})
	for i in range(_foot_puffs.size() - 1, -1, -1):
		var pf: Dictionary = _foot_puffs[i]
		pf["pos"] = Vector2(pf["pos"]) + Vector2(pf["vel"]) * delta
		pf["life"] = float(pf["life"]) - delta
		if float(pf["life"]) <= 0.0:
			_foot_puffs.remove_at(i)
	if _room_canvas:
		_room_canvas.queue_redraw()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#E8E0D2")
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 22, 2, 6))
	vbox.add_child(top)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 18)
	top.add_child(th)

	var title := Label.new()
	title.text = "%s 的秘密树屋" % GameState.hero_custom_name
	UITheme.style_label(title, 21, UITheme.SAGE_DARK)
	th.add_child(title)

	_acorn_lbl = Label.new()
	UITheme.style_label(_acorn_lbl, 18, UITheme.INK_DARK)
	th.add_child(_acorn_lbl)

	_status_lbl = Label.new()
	_status_lbl.text = "点击地板可走动，点击或拖动家具可自由摆放"
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_label(_status_lbl, 15, UITheme.INK_MUTED, false)
	th.add_child(_status_lbl)

	var back_btn := Button.new()
	back_btn.text = "出门去森林"
	back_btn.custom_minimum_size = Vector2(160, 44)
	UITheme.style_button(back_btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 17, 18)
	back_btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		GameState.save_game()
		back_to_island_requested.emit()
	)
	th.add_child(back_btn)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	vbox.add_child(split)

	var room_frame := PanelContainer.new()
	room_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_frame.size_flags_stretch_ratio = 2.0
	room_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 24, 2, 8))
	split.add_child(room_frame)

	_room_canvas = Control.new()
	_room_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room_canvas.draw.connect(_draw_room)
	_room_canvas.gui_input.connect(_on_room_input)
	room_frame.add_child(_room_canvas)

	var side_panel := PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(340, 0)
	side_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 24, 2, 6))
	split.add_child(side_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_panel.add_child(scroll)

	var sv := VBoxContainer.new()
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_theme_constant_override("separation", 12)
	scroll.add_child(sv)

	var p_hdr := Label.new()
	p_hdr.text = "同行灵兽"
	UITheme.style_label(p_hdr, 17, UITheme.SAGE_DARK)
	sv.add_child(p_hdr)

	_pet_box = HFlowContainer.new()
	_pet_box.add_theme_constant_override("h_separation", 8)
	_pet_box.add_theme_constant_override("v_separation", 8)
	sv.add_child(_pet_box)

	var h_hdr := Label.new()
	h_hdr.text = "小帽子"
	UITheme.style_label(h_hdr, 17, UITheme.SAGE_DARK)
	sv.add_child(h_hdr)

	_hat_box = VBoxContainer.new()
	_hat_box.add_theme_constant_override("separation", 8)
	sv.add_child(_hat_box)

	var f_hdr := Label.new()
	f_hdr.text = "木屋家具"
	UITheme.style_label(f_hdr, 17, UITheme.SAGE_DARK)
	sv.add_child(f_hdr)

	_shop_box = VBoxContainer.new()
	_shop_box.add_theme_constant_override("separation", 8)
	sv.add_child(_shop_box)

func _refresh_lists() -> void:
	_acorn_lbl.text = "橡果 %d" % GameState.acorns

	for c in _pet_box.get_children():
		c.queue_free()
	for sp_id in GameState.captured_spirits:
		var sm: Dictionary = GameState.SPIRIT_CATALOG.get(sp_id, {})
		if sm.is_empty():
			continue
		var btn := Button.new()
		var active: bool = (GameState.active_pet_id == String(sp_id))
		btn.text = String(sm["name"])
		if active:
			UITheme.style_button(btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 14, 14)
		else:
			UITheme.style_quiet_button(btn, 14)
		var sid := String(sp_id)
		btn.pressed.connect(func():
			AudioSynth.play_chime(3)
			GameState.active_pet_id = sid
			GameState.save_game()
			_refresh_lists()
		)
		_pet_box.add_child(btn)

	for c in _hat_box.get_children():
		c.queue_free()
	for hid in ["none", "straw_hat", "scholar_cap", "wizard_hat"]:
		var hm: Dictionary = GameState.HAT_CATALOG[hid]
		var owned := GameState.owned_hats.has(hid)
		var worn: bool = (GameState.equipped_hat == String(hid))
		var btn := Button.new()
		if worn:
			btn.text = "佩戴中 · %s" % String(hm["name"])
			UITheme.style_button(btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 15, 14)
		elif owned:
			btn.text = "戴上 · %s" % String(hm["name"])
			UITheme.style_quiet_button(btn, 15)
		else:
			btn.text = "%s（%d 橡果）" % [String(hm["name"]), int(hm["cost"])]
			UITheme.style_quiet_button(btn, 15)
		btn.pressed.connect(func(): _on_hat_clicked(hid))
		_hat_box.add_child(btn)

	for c in _shop_box.get_children():
		c.queue_free()
	for fid in ["cushion", "lantern", "bookshelf", "bonsai", "telescope", "globe"]:
		var fm: Dictionary = GameState.FURNITURE_CATALOG[fid]
		var owned := GameState.owned_furniture.has(fid)
		var btn := Button.new()
		if owned:
			btn.text = "已添置 · %s" % String(fm["name"])
			UITheme.style_button(btn, Color("#DCEBE1"), Color("#B6D0BF"), UITheme.SAGE_DARK, 14, 14)
		else:
			btn.text = "%s（%d 橡果）" % [String(fm["name"]), int(fm["cost"])]
			UITheme.style_quiet_button(btn, 15)
		btn.pressed.connect(func(): _on_furniture_clicked(fid))
		_shop_box.add_child(btn)

func _on_hat_clicked(hid: String) -> void:
	var hm: Dictionary = GameState.HAT_CATALOG[hid]
	if GameState.owned_hats.has(hid):
		AudioSynth.play_chime(2)
		GameState.equipped_hat = hid
		GameState.save_game()
		_hero_cheer_timer = 1.3
		_status_lbl.text = "已换上%s" % String(hm["name"])
		_refresh_lists()
		return
	var cost := int(hm["cost"])
	if GameState.acorns < cost:
		AudioSynth.play_error_gentle()
		_status_lbl.text = "还差 %d 颗橡果，去森林里逛逛就能找到啦" % (cost - GameState.acorns)
		return
	AudioSynth.play_world_unlock()
	GameState.acorns -= cost
	GameState.owned_hats.append(hid)
	GameState.equipped_hat = hid
	GameState.save_game()
	_hero_cheer_timer = 1.5
	_status_lbl.text = "换上了新帽子：%s" % String(hm["name"])
	_refresh_lists()

func _on_furniture_clicked(fid: String) -> void:
	if GameState.owned_furniture.has(fid):
		AudioSynth.play_ui_click()
		_selected_item_id = fid
		_status_lbl.text = "已拿起%s，在左边房间点击想放的位置即可放下" % String(GameState.FURNITURE_CATALOG[fid]["name"])
		return
	var fm: Dictionary = GameState.FURNITURE_CATALOG[fid]
	var cost := int(fm["cost"])
	if GameState.acorns < cost:
		AudioSynth.play_error_gentle()
		_status_lbl.text = "还差 %d 颗橡果，去森林里帮忙就能收获橡果" % (cost - GameState.acorns)
		return
	AudioSynth.play_world_unlock()
	GameState.acorns -= cost
	GameState.owned_furniture.append(fid)
	var dp: Vector2 = fm["default_pos"]
	GameState.furniture_positions[fid] = [dp.x, dp.y]
	GameState.save_game()
	_hero_cheer_timer = 1.4
	_status_lbl.text = "添置了%s，拖到喜欢的地方吧" % String(fm["name"])
	_refresh_lists()

func _to_room_virtual(pt: Vector2) -> Vector2:
	var sx := _room_canvas.size.x / 840.0
	var sy := _room_canvas.size.y / 560.0
	return Vector2(pt.x / maxf(0.1, sx), pt.y / maxf(0.1, sy))

func _get_fpos(fid: String) -> Vector2:
	var arr = GameState.furniture_positions.get(fid, [])
	if typeof(arr) == TYPE_ARRAY and arr.size() >= 2:
		return Vector2(clampf(float(arr[0]), 90.0, 750.0), clampf(float(arr[1]), 220.0, 505.0))
	var dp: Vector2 = GameState.FURNITURE_CATALOG[fid]["default_pos"]
	return Vector2(clampf(dp.x, 90.0, 750.0), clampf(dp.y, 220.0, 505.0))

func _on_room_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		var p := _to_room_virtual(mb.position)
		if mb.pressed:
			# If an item was already picked up via click, clicking anywhere places it down!
			if not _selected_item_id.is_empty():
				GameState.furniture_positions[_selected_item_id] = [
					clampf(p.x, 90.0, 750.0),
					clampf(p.y, 220.0, 505.0)
				]
				var placed_name := String(GameState.FURNITURE_CATALOG[_selected_item_id]["name"])
				_selected_item_id = ""
				_dragging_item_id = ""
				AudioSynth.play_chime(2)
				GameState.save_game()
				_hero_cheer_timer = 1.0
				_status_lbl.text = "已放好%s" % placed_name
				return
			# Clicking directly on the animal hero inside the room triggers a playful wave & jump!
			if p.distance_to(_hero_pos + Vector2(0, -34)) < 56.0:
				_hero_target = _hero_pos
				_hero_cheer_timer = 1.35
				AudioSynth.play_chime(4)
				_status_lbl.text = "%s 开心地向你挥挥手！" % GameState.hero_custom_name
				return
			# Otherwise check if clicking a furniture piece (supports both click-pick & hold-drag!)
			for i in range(GameState.owned_furniture.size() - 1, -1, -1):
				var fid := String(GameState.owned_furniture[i])
				if p.distance_to(_get_fpos(fid)) < 54.0:
					_dragging_item_id = fid
					_press_start_pt = p
					AudioSynth.play_ui_click()
					return
			# Clicking empty floor in the treehouse walks the hero right to that spot!
			_hero_target = Vector2(clampf(p.x, 110.0, 730.0), clampf(p.y, 290.0, 500.0))
		else:
			if not _dragging_item_id.is_empty():
				if p.distance_to(_press_start_pt) <= 8.0:
					# Short click without dragging -> keep picked up so next click places it!
					_selected_item_id = _dragging_item_id
					_dragging_item_id = ""
					_status_lbl.text = "再点一下房间任意位置即可放下%s" % String(GameState.FURNITURE_CATALOG[_selected_item_id]["name"])
				else:
					_dragging_item_id = ""
					_selected_item_id = ""
					AudioSynth.play_chime(1)
					GameState.save_game()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var p := _to_room_virtual(mm.position)
		var active_id := _dragging_item_id if not _dragging_item_id.is_empty() else _selected_item_id
		if not active_id.is_empty():
			GameState.furniture_positions[active_id] = [
				clampf(p.x, 90.0, 750.0),
				clampf(p.y, 220.0, 505.0)
			]
			_room_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		else:
			var over_f := false
			for fid_v in GameState.owned_furniture:
				if p.distance_to(_get_fpos(String(fid_v))) < 54.0:
					over_f = true
					break
			_room_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over_f else Control.CURSOR_ARROW

func _draw_room() -> void:
	var sx := _room_canvas.size.x / 840.0
	var sy := _room_canvas.size.y / 560.0
	_room_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

	var room_tex := ArtDraw.get_tex("bg_treehouse")
	if room_tex:
		_room_canvas.draw_texture_rect(room_tex, Rect2(0, 0, 840, 560), false)
	else:
		_room_canvas.draw_rect(Rect2(0, 0, 840, 560), Color("#EED9B7"))

	if _hero_walking:
		_room_canvas.draw_arc(_hero_target, 13.0 + sin(_t * 6.0) * 2.0, 0, TAU, 24, Color(0.31, 0.55, 0.43, 0.65), 2.0)

	var active_f := _dragging_item_id if not _dragging_item_id.is_empty() else _selected_item_id
	for fid_var in GameState.owned_furniture:
		var fid := String(fid_var)
		ArtDraw.draw_furniture(_room_canvas, _get_fpos(fid), fid, fid == active_f)

	for pf in _foot_puffs:
		var a := clampf(float(pf["life"]) / 0.42, 0.0, 1.0)
		_room_canvas.draw_circle(pf["pos"], float(pf["r"]) * (1.2 - a * 0.4), Color(0.99, 0.96, 0.88, a * 0.55))

	var hero_st := "walk" if _hero_walking else ("happy" if _hero_cheer_timer > 0.0 else "idle")
	var pets_excited := (_hero_cheer_timer > 0.0)
	ArtDraw.draw_hero(_room_canvas, _hero_pos, GameState.hero_id, _t, 1.35, _hero_walking, _hero_facing, GameState.equipped_hat, hero_st)
	for i in range(GameState.captured_spirits.size()):
		var sid := String(GameState.captured_spirits[i])
		var angle := _t * (1.4 if pets_excited else 0.65) + float(i) * 2.1
		var sp_pos := _hero_pos + Vector2(cos(angle) * 105.0, sin(angle) * 40.0 - 10.0)
		ArtDraw.draw_spirit_pet(_room_canvas, sp_pos, sid, _t + float(i), 1.05, _hero_facing, pets_excited)

	_room_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
