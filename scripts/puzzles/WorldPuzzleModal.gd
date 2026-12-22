class_name WorldPuzzleModal
extends Control
## Zero-Noise, Single-Focus Storybook Puzzle Workbenches!
## Rules:
##   - ONE clean tactile interaction per screen (never cram 2 unrelated puzzles side by side!)
##   - Short, calm 10-character guidance (no red warning banners, no emoji clutter!)
##   - Instant auto-celebration the moment pieces snap into the right spots (zero "find the submit button" friction!)

signal puzzle_solved(puzzle_id: String)
signal puzzle_closed

var puzzle_id: String = "altar_oracle"
var _stage_canvas: Control
var _hint_lbl: Label
var _t: float = 0.0
var _solved: bool = false

# 1) Altar Oracle: 3 calm stone bowls (日 · 山 · 水) + 4 hand-drawn ancient oracle stones
var _totems: Array = []
var _braziers: Array = []
var _drag_totem_idx: int = -1
var _selected_totem_idx: int = -1

# 2) Wooden Bridge: 2 missing bridge planks (一条小河 · 一座木桥) + 4 oak planks
var _tenon_blocks: Array = []
var _tenon_slots: Array = []
var _drag_tenon_idx: int = -1
var _selected_tenon_idx: int = -1
var _press_origin: Vector2 = Vector2.ZERO

# 3) Musical Hill Track: 3rd-tone V-curve (马 mǎ) — click or drag middle pearl into the valley!
var _pitch_posts: Array = [4, 4, 4]
var _drag_post_idx: int = -1
var _cart_anim: float = -1.0

func setup_puzzle(pid: String) -> void:
	puzzle_id = pid

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_init_puzzle_state()
	_build_shell_ui()

func _process(delta: float) -> void:
	_t += delta
	if _cart_anim >= 0.0 and _cart_anim < 1.0:
		_cart_anim = minf(1.0, _cart_anim + delta * 1.1)
	if _stage_canvas:
		_stage_canvas.queue_redraw()

func _init_puzzle_state() -> void:
	_solved = false
	_cart_anim = -1.0
	_selected_totem_idx = -1
	_selected_tenon_idx = -1
	if puzzle_id == "altar_oracle":
		_braziers = [
			{"char": "日", "pinyin": "rì", "pos": Vector2(220, 150), "filled": ""},
			{"char": "山", "pinyin": "shān", "pos": Vector2(450, 150), "filled": ""},
			{"char": "水", "pinyin": "shuǐ", "pos": Vector2(680, 150), "filled": ""}
		]
		var defs := [
			{"id": "山", "home": Vector2(210, 325)},
			{"id": "月", "home": Vector2(370, 325)},
			{"id": "日", "home": Vector2(530, 325)},
			{"id": "水", "home": Vector2(690, 325)}
		]
		_totems.clear()
		for d in defs:
			_totems.append({"id": d["id"], "home": d["home"], "pos": d["home"], "locked_brazier": -1})
	elif puzzle_id == "bridge_balance":
		_tenon_slots = [
			{"phrase_l": "一", "phrase_r": "弯弯的小河", "ans": "条", "pos": Vector2(275, 150), "filled_idx": -1},
			{"phrase_l": "一", "phrase_r": "结实的木桥", "ans": "座", "pos": Vector2(625, 150), "filled_idx": -1}
		]
		var words := ["颗", "条", "张", "座"]
		_tenon_blocks.clear()
		for i in range(words.size()):
			var hp := Vector2(210 + i * 160, 320)
			_tenon_blocks.append({"word": words[i], "home": hp, "pos": hp, "slot": -1})
	else:
		_pitch_posts = [4, 4, 4]

func _get_spec() -> Dictionary:
	if puzzle_id == "altar_oracle":
		return {
			"title": "点亮日月山川石坛",
			"goal": "点击或拖动下方的古画石，放进对应的汉字石碗里",
			"voice": "看一看古人画的太阳、大山和溪水，点选或拖进日、山、水三个石碗里吧。"
		}
	elif puzzle_id == "bridge_balance":
		return {
			"title": "帮河狸修好木桥",
			"goal": "点击或拖动合适的量词木块，放进桥面的两个空位里",
			"voice": "点击或拖动下面合适的量词木块放进空位，修好木桥吧。"
		}
	return {
		"title": "调好音律滑梯",
		"goal": "直接点击中间音柱下方谷底（或拖动圆珠），摆出「马 mǎ」的第三声拐弯轨道",
		"voice": "第三声先降后升，点击中间音柱下方的谷底位置就能调好音律滑梯啦。"
	}

func _build_shell_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.13, 0.12, 0.38)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.11
	frame.anchor_right = 0.89
	frame.anchor_top = 0.09
	frame.anchor_bottom = 0.91
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 30, 2, 14))
	add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	frame.add_child(vbox)

	var spec := _get_spec()

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	vbox.add_child(top)

	var title_lbl := Label.new()
	title_lbl.text = String(spec["title"])
	UITheme.style_label(title_lbl, 22, UITheme.SAGE_DARK)
	top.add_child(title_lbl)

	var goal_lbl := Label.new()
	goal_lbl.text = "·  " + String(spec["goal"])
	goal_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_label(goal_lbl, 18, UITheme.INK_DARK, false)
	top.add_child(goal_lbl)

	var voice_btn := Button.new()
	voice_btn.text = "听提示"
	UITheme.style_quiet_button(voice_btn, 15)
	voice_btn.pressed.connect(func(): AudioSynth.speak(String(spec["voice"])))
	top.add_child(voice_btn)

	var exit_btn := Button.new()
	exit_btn.text = "返回"
	UITheme.style_quiet_button(exit_btn, 15)
	exit_btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		puzzle_closed.emit()
		queue_free()
	)
	top.add_child(exit_btn)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#F5EFE4"), UITheme.SAND_BORDER, 24, 1, 0))
	vbox.add_child(canvas_frame)

	_stage_canvas = Control.new()
	_stage_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_canvas.custom_minimum_size = Vector2(900, 410)
	_stage_canvas.draw.connect(_draw_workbench)
	_stage_canvas.gui_input.connect(_on_workbench_input)
	canvas_frame.add_child(_stage_canvas)

	_hint_lbl = Label.new()
	_hint_lbl.text = String(spec["goal"])
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_hint_lbl, 17, UITheme.INK_MUTED, false)
	vbox.add_child(_hint_lbl)

	AudioSynth.speak(String(spec["voice"]))

func _to_virtual(local_pt: Vector2) -> Vector2:
	var sx := _stage_canvas.size.x / 900.0
	var sy := _stage_canvas.size.y / 410.0
	return Vector2(local_pt.x / maxf(0.1, sx), local_pt.y / maxf(0.1, sy))

func _draw_workbench() -> void:
	var sx := _stage_canvas.size.x / 900.0
	var sy := _stage_canvas.size.y / 410.0
	_stage_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

	var font := UITheme.bold_font
	if puzzle_id == "altar_oracle":
		_draw_altar_oracle(font)
	elif puzzle_id == "bridge_balance":
		_draw_bridge_planks(font)
	else:
		_draw_sonic_curve(font)

	_stage_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_altar_oracle(font: Font) -> void:
	for b in _braziers:
		var bp: Vector2 = b["pos"]
		var matched := String(b["filled"]) == String(b["char"])
		var waiting_click := (_selected_totem_idx >= 0 and not matched)
		var fill_col := Color("#EBF5EE") if matched else (Color("#F3F8F4") if waiting_click else Color("#FBF8F2"))
		var bd_col := UITheme.SAGE_GREEN if (matched or waiting_click) else Color("#CBBBA2")
		ArtDraw.draw_rounded_box(_stage_canvas, Rect2(bp - Vector2(88, 86), Vector2(176, 172)), fill_col, bd_col, 26, 2)
		_stage_canvas.draw_string(font, bp + Vector2(-70, -44), "%s  %s" % [b["char"], b["pinyin"]], HORIZONTAL_ALIGNMENT_CENTER, 140, 24, UITheme.INK_DARK)
		var ring_col := UITheme.SAGE_GREEN if waiting_click else Color("#D6C7B0")
		_stage_canvas.draw_arc(bp + Vector2(0, 26), 40.0 + (sin(_t * 5.5) * 2.5 if waiting_click else 0.0), 0, TAU, 32, ring_col, 2.2)

	for i in range(_totems.size()):
		var t: Dictionary = _totems[i]
		var is_sel := (i == _selected_totem_idx)
		var tp: Vector2 = t["pos"] + (Vector2(0, -8) if is_sel else Vector2.ZERO)
		var card_bd := UITheme.SAGE_GREEN if is_sel else Color("#BFA98B")
		ArtDraw.draw_rounded_box(_stage_canvas, Rect2(tp - Vector2(54, 46), Vector2(108, 92)), Color("#FFFDF9"), card_bd, 22, 3 if is_sel else 2)
		_draw_oracle_glyph(tp, String(t["id"]))

func _draw_oracle_glyph(c: Vector2, glyph_id: String) -> void:
	var ink := Color("#5C4938")
	if glyph_id == "日":
		_stage_canvas.draw_arc(c, 23, 0, TAU, 28, ink, 4.0)
		_stage_canvas.draw_circle(c, 5.0, Color("#D98236"))
	elif glyph_id == "山":
		var pts := PackedVector2Array([
			c + Vector2(-28, 20), c + Vector2(-17, -6), c + Vector2(-7, 14),
			c + Vector2(0, -22), c + Vector2(9, 14), c + Vector2(19, -5), c + Vector2(28, 20)
		])
		_stage_canvas.draw_polyline(pts, ink, 4.0)
	elif glyph_id == "水":
		for dx in [-13.0, 0.0, 13.0]:
			var wave := PackedVector2Array([
				c + Vector2(dx - 4, -20), c + Vector2(dx + 4, -6),
				c + Vector2(dx - 4, 7), c + Vector2(dx + 4, 21)
			])
			_stage_canvas.draw_polyline(wave, Color("#5B9BD5") if dx == 0.0 else ink, 3.6)
	else:
		_stage_canvas.draw_arc(c + Vector2(6, 0), 22, PI * 0.65, PI * 1.35, 18, ink, 4.5)

func _draw_bridge_planks(font: Font) -> void:
	# Calm pastel river strip behind wooden bridge beam
	ArtDraw.draw_rounded_box(_stage_canvas, Rect2(Vector2(380, 35), Vector2(140, 225)), Color(0.62, 0.82, 0.92, 0.45), Color.TRANSPARENT, 24)
	ArtDraw.draw_rounded_box(_stage_canvas, Rect2(Vector2(75, 95), Vector2(750, 110)), Color("#DFC39D"), Color("#B8976C"), 24, 2)

	for s in _tenon_slots:
		var sp: Vector2 = s["pos"]
		var waiting_slot := (_selected_tenon_idx >= 0 and int(s["filled_idx"]) == -1)
		ArtDraw.draw_rounded_box(_stage_canvas, Rect2(sp - Vector2(155, 42), Vector2(310, 84)), Color("#FBF8F2"), Color("#CBB89D"), 20, 2)
		_stage_canvas.draw_string(font, sp + Vector2(-132, 8), String(s["phrase_l"]), HORIZONTAL_ALIGNMENT_LEFT, 40, 22, UITheme.INK_DARK)
		var slot_bd := UITheme.SAGE_GREEN if waiting_slot else Color("#BFA98B")
		var slot_bg := Color("#EAF4ED") if waiting_slot else Color("#F2EAE0")
		ArtDraw.draw_rounded_box(_stage_canvas, Rect2(sp + Vector2(-88, -28), Vector2(72, 56)), slot_bg, slot_bd, 14, 2)
		_stage_canvas.draw_string(font, sp + Vector2(-4, 8), String(s["phrase_r"]), HORIZONTAL_ALIGNMENT_LEFT, 150, 22, UITheme.INK_DARK)

	for i in range(_tenon_blocks.size()):
		var b: Dictionary = _tenon_blocks[i]
		var is_sel := (i == _selected_tenon_idx)
		var blk_pos: Vector2 = b["pos"] + (Vector2(0, -8) if is_sel else Vector2.ZERO)
		var fill_c := UITheme.SAGE_GREEN if is_sel else Color("#C98A4B")
		var bd_c := UITheme.SAGE_DARK if is_sel else Color("#9E6832")
		ArtDraw.draw_rounded_box(_stage_canvas, Rect2(blk_pos - Vector2(36, 28), Vector2(72, 56)), fill_c, bd_c, 14, 3 if is_sel else 2)
		_stage_canvas.draw_string(font, blk_pos + Vector2(-28, 9), String(b["word"]), HORIZONTAL_ALIGNMENT_CENTER, 56, 24, Color.WHITE)

func _draw_sonic_curve(font: Font) -> void:
	_stage_canvas.draw_string(font, Vector2(340, 56), "马  mǎ （第三声 · 先降后升）", HORIZONTAL_ALIGNMENT_CENTER, 220, 24, UITheme.INK_DARK)

	for lv in range(1, 6):
		var gy := 330.0 - float(lv - 1) * 52.0
		_stage_canvas.draw_line(Vector2(170, gy), Vector2(730, gy), Color(0.75, 0.68, 0.58, 0.35), 1.5)
		# Clickable target ring hint at bottom valley of middle column!
		if lv == 1 and not _solved:
			_stage_canvas.draw_arc(Vector2(450.0, gy), 16.0 + sin(_t * 5.0) * 2.0, 0, TAU, 24, Color(0.31, 0.55, 0.43, 0.48), 2.0)

	var post_xs := [220.0, 450.0, 680.0]
	var pts := PackedVector2Array()
	for i in range(3):
		var py := 330.0 - float(int(_pitch_posts[i]) - 1) * 52.0
		pts.append(Vector2(post_xs[i], py))
		_stage_canvas.draw_line(Vector2(post_xs[i], py), Vector2(post_xs[i], 348), Color("#C2B097"), 4.0)

	# Smooth Bezier-like sampled curve across the 3 pegs
	var curve_pts := PackedVector2Array()
	for step in range(25):
		var u := float(step) / 24.0
		var p_a := pts[0].lerp(pts[1], u)
		var p_b := pts[1].lerp(pts[2], u)
		curve_pts.append(p_a.lerp(p_b, u))
	_stage_canvas.draw_polyline(curve_pts, UITheme.SAGE_GREEN if _solved else Color("#D98A3C"), 7.0)

	for i in range(3):
		var highlight := (i == 1 and not _solved)
		if highlight:
			_stage_canvas.draw_circle(pts[i], 26.0 + sin(_t * 4.5) * 3.0, Color(0.31, 0.55, 0.43, 0.22))
		_stage_canvas.draw_circle(pts[i], 19.0, UITheme.SAGE_GREEN if i == 1 else Color("#C98A4B"))
		_stage_canvas.draw_circle(pts[i], 7.0, Color("#FFFDF8"))

	if _cart_anim >= 0.0:
		var u := _cart_anim
		var cp := pts[0].lerp(pts[1], u).lerp(pts[1].lerp(pts[2], u), u)
		ArtDraw.draw_rounded_box(_stage_canvas, Rect2(cp - Vector2(24, 28), Vector2(48, 28)), UITheme.SAGE_GREEN, Color("#FFFDF8"), 10, 2)

func _on_workbench_input(event: InputEvent) -> void:
	if _solved:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		var p := _to_virtual(mb.position)
		if mb.pressed:
			_press_origin = p
			_begin_drag(p)
		else:
			_end_drag(p)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var vp := _to_virtual(mm.position)
		_move_drag(vp)
		_update_workbench_cursor(vp)

func _update_workbench_cursor(p: Vector2) -> void:
	var clickable := false
	if puzzle_id == "altar_oracle":
		for t in _totems:
			if p.distance_to(t["pos"]) < 58.0:
				clickable = true
		if _selected_totem_idx >= 0:
			for b in _braziers:
				if p.distance_to(b["pos"] + Vector2(0, 26)) < 84.0:
					clickable = true
	elif puzzle_id == "bridge_balance":
		for tb in _tenon_blocks:
			if p.distance_to(tb["pos"]) < 48.0:
				clickable = true
		if _selected_tenon_idx >= 0:
			for sl in _tenon_slots:
				if p.distance_to(sl["pos"] + Vector2(-52, 0)) < 88.0:
					clickable = true
	else:
		if p.x >= 155.0 and p.x <= 745.0 and p.y >= 90.0 and p.y <= 360.0:
			clickable = true
	_stage_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW

func _try_place_totem_in_brazier(t_idx: int, bi: int) -> bool:
	var t: Dictionary = _totems[t_idx]
	var b_center: Vector2 = _braziers[bi]["pos"] + Vector2(0, 26)
	if not String(_braziers[bi]["filled"]).is_empty():
		return false
	if String(t["id"]) == String(_braziers[bi]["char"]):
		t["pos"] = b_center
		t["locked_brazier"] = bi
		_braziers[bi]["filled"] = t["id"]
		_selected_totem_idx = -1
		AudioSynth.play_chime(bi + 2)
		GameState.record_mastery("oracle_shape", true)
		_check_auto_complete()
		return true
	AudioSynth.play_error_gentle()
	GameState.record_mastery("oracle_shape", false)
	_hint_lbl.text = "再仔细看看这块古画石像什么呢？"
	t["pos"] = t["home"]
	_selected_totem_idx = -1
	return false

func _try_place_tenon_in_slot(t_idx: int, si: int) -> bool:
	var tb: Dictionary = _tenon_blocks[t_idx]
	var sc: Vector2 = _tenon_slots[si]["pos"] + Vector2(-52, 0)
	if int(_tenon_slots[si]["filled_idx"]) != -1:
		return false
	if String(tb["word"]) == String(_tenon_slots[si]["ans"]):
		tb["pos"] = sc
		tb["slot"] = si
		_tenon_slots[si]["filled_idx"] = t_idx
		_selected_tenon_idx = -1
		AudioSynth.play_chime(si + 2)
		GameState.record_mastery("measure_word", true)
		_check_auto_complete()
		return true
	AudioSynth.play_error_gentle()
	GameState.record_mastery("measure_word", false)
	# Direction only — let the child recall the right measure word themselves.
	_hint_lbl.text = "想想看：细长的河水、稳稳的石桥，各该用哪个量词？"
	tb["pos"] = tb["home"]
	_selected_tenon_idx = -1
	return false

func _begin_drag(p: Vector2) -> void:
	_press_origin = p
	if puzzle_id == "altar_oracle":
		# Point-and-Click Mode: if a stone is already selected and user clicks a stone bowl, snap right in!
		if _selected_totem_idx >= 0:
			for bi in range(_braziers.size()):
				var b_center: Vector2 = _braziers[bi]["pos"] + Vector2(0, 26)
				if p.distance_to(b_center) < 88.0 and String(_braziers[bi]["filled"]).is_empty():
					_try_place_totem_in_brazier(_selected_totem_idx, bi)
					return
		for i in range(_totems.size() - 1, -1, -1):
			if p.distance_to(_totems[i]["pos"]) < 58.0:
				_drag_totem_idx = i
				var old_b := int(_totems[i]["locked_brazier"])
				if old_b >= 0:
					_braziers[old_b]["filled"] = ""
					_totems[i]["locked_brazier"] = -1
				AudioSynth.play_ui_click()
				return
		_selected_totem_idx = -1
	elif puzzle_id == "bridge_balance":
		# Point-and-Click Mode: if a plank is selected and user clicks a bridge gap, snap right in!
		if _selected_tenon_idx >= 0:
			for si in range(_tenon_slots.size()):
				var sc: Vector2 = _tenon_slots[si]["pos"] + Vector2(-52, 0)
				if p.distance_to(sc) < 92.0 and int(_tenon_slots[si]["filled_idx"]) == -1:
					_try_place_tenon_in_slot(_selected_tenon_idx, si)
					return
		for i in range(_tenon_blocks.size() - 1, -1, -1):
			if p.distance_to(_tenon_blocks[i]["pos"]) < 48.0:
				_drag_tenon_idx = i
				var old_s := int(_tenon_blocks[i]["slot"])
				if old_s >= 0:
					_tenon_slots[old_s]["filled_idx"] = -1
					_tenon_blocks[i]["slot"] = -1
				AudioSynth.play_ui_click()
				return
		_selected_tenon_idx = -1
	else:
		# Direct Click anywhere along any of the 3 pitch columns immediately sets its pitch height!
		var post_xs := [220.0, 450.0, 680.0]
		for i in range(3):
			if absf(p.x - post_xs[i]) < 82.0 and p.y >= 85.0 and p.y <= 365.0:
				_drag_post_idx = i
				var lv := clampi(int(round(1.0 + (330.0 - p.y) / 52.0)), 1, 5)
				_pitch_posts[i] = lv
				AudioSynth.play_chime(lv)
				return

func _move_drag(p: Vector2) -> void:
	if _drag_totem_idx >= 0 and p.distance_to(_press_origin) > 6.0:
		_totems[_drag_totem_idx]["pos"] = p
	elif _drag_tenon_idx >= 0 and p.distance_to(_press_origin) > 6.0:
		_tenon_blocks[_drag_tenon_idx]["pos"] = p
	elif _drag_post_idx >= 0:
		var lv := clampi(int(round(1.0 + (330.0 - p.y) / 52.0)), 1, 5)
		if lv != int(_pitch_posts[_drag_post_idx]):
			_pitch_posts[_drag_post_idx] = lv
			AudioSynth.play_chime(lv)

func _end_drag(p: Vector2) -> void:
	if _drag_totem_idx >= 0:
		var t_idx := _drag_totem_idx
		var t: Dictionary = _totems[t_idx]
		_drag_totem_idx = -1
		if p.distance_to(_press_origin) <= 8.0:
			# Short click -> select stone so child can simply click the target bowl!
			t["pos"] = t["home"]
			_selected_totem_idx = -1 if (_selected_totem_idx == t_idx) else t_idx
			if _selected_totem_idx >= 0:
				_hint_lbl.text = "已选中这块古画石，点一下上方对应的石碗即可放入"
			return
		for bi in range(_braziers.size()):
			var b_center: Vector2 = _braziers[bi]["pos"] + Vector2(0, 26)
			if p.distance_to(b_center) < 78.0 and String(_braziers[bi]["filled"]).is_empty():
				if _try_place_totem_in_brazier(t_idx, bi):
					return
		t["pos"] = t["home"]
	elif _drag_tenon_idx >= 0:
		var t_idx := _drag_tenon_idx
		var tb: Dictionary = _tenon_blocks[t_idx]
		_drag_tenon_idx = -1
		if p.distance_to(_press_origin) <= 8.0:
			# Short click -> select wood block so child can simply click the target bridge gap!
			tb["pos"] = tb["home"]
			_selected_tenon_idx = -1 if (_selected_tenon_idx == t_idx) else t_idx
			if _selected_tenon_idx >= 0:
				_hint_lbl.text = "已选中「%s」，点一下上方桥面空位即可放入" % String(tb["word"])
			return
		for si in range(_tenon_slots.size()):
			var sc: Vector2 = _tenon_slots[si]["pos"] + Vector2(-52, 0)
			if p.distance_to(sc) < 84.0 and int(_tenon_slots[si]["filled_idx"]) == -1:
				if _try_place_tenon_in_slot(t_idx, si):
					return
		tb["pos"] = tb["home"]
	elif _drag_post_idx >= 0:
		_drag_post_idx = -1
		_check_auto_complete()

func _check_auto_complete() -> void:
	if _solved:
		return
	if puzzle_id == "altar_oracle":
		for b in _braziers:
			if String(b["filled"]) != String(b["char"]):
				return
		_complete_success("太阳石亮起来了，森林天亮啦")
	elif puzzle_id == "bridge_balance":
		for sl in _tenon_slots:
			if int(sl["filled_idx"]) < 0:
				return
		_complete_success("木桥修好啦，可以过河去探险了")
	else:
		var v_shape := int(_pitch_posts[1]) <= 2 and int(_pitch_posts[0]) >= 3 and int(_pitch_posts[2]) >= 3
		if v_shape:
			_cart_anim = 0.0
			GameState.record_mastery("tone_3", true)
			_complete_success("三声滑梯调好啦，前方的路打开了")

func _complete_success(msg: String) -> void:
	_solved = true
	AudioSynth.play_world_unlock()
	_hint_lbl.text = msg
	AudioSynth.speak(msg)
	await get_tree().create_timer(1.15).timeout
	puzzle_solved.emit(puzzle_id)
	queue_free()
