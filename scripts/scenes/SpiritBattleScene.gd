class_name SpiritBattleScene
extends Control
## Calm, Cozy Picture-Book Magical Duel (Zero Harsh Colors, Auto-Cast When Runes Snap In!)

signal battle_finished(won: bool)

## Each skill now has a distinct role, tied to the knowledge topic it teaches.
## Damage = base × mastery multiplier; shield modifies it further. This makes
## card choice meaningful without ever making the duel unwinnable.
const SKILL_DEFS := {
	"fire_couplet": {
		"topic": "couplet", "base_dmg": 40, "heal": 0, "break_shield": true,
		"role": "破雾盾 · 对韵克制",
		"nudge": "对子要找同类：天上的对天上的，地上的对地上的。"
	},
	"water_huiyi": {
		"topic": "compound_char", "base_dmg": 58, "heal": 0, "break_shield": false,
		"role": "高伤单体 · 合字",
		"nudge": "把两个部件的意思合起来想一想，它们各代表什么？"
	},
	"thunder_math": {
		"topic": "math20", "base_dmg": 28, "heal": 18, "break_shield": false,
		"role": "回体力 · 星数",
		"nudge": "先看清是加还是减，再想想凑成目标还差多少。"
	}
}

var _hero_hp: int = 100
var _boss_hp: int = 120
const BOSS_MAX_HP := 120
var _boss_shield: bool = false

var _t: float = 0.0
var _boss_hurt_flash: float = 0.0
var _cast_anim_timer: float = 0.0
var _beam_prog: float = -1.0
var _beam_col: Color = Color("#E5A94E")
var _particles: Array = []
var _capture_anim: float = -1.0
var _spirit_hatched: bool = false

var _arena_canvas: Control
var _battle_log: Label
var _skill_bar: HBoxContainer
var _cast_panel: PanelContainer
var _cast_canvas: Control
var _cast_goal_lbl: Label
var _victory_panel: PanelContainer

var _active_skill: String = ""
var _spell_prompt: String = ""
var _spell_hint: String = ""
var _spell_slots: Array = []
var _spell_runes: Array = []
var _drag_rune_idx: int = -1
var _selected_rune_idx: int = -1
var _press_cast_pt: Vector2 = Vector2.ZERO
var _round_counter: int = 0
var _casting_busy: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	AudioSynth.speak("小云兽睡迷糊了，选一张魔法卡唤醒它吧。")

func _process(delta: float) -> void:
	_t += delta
	if _cast_anim_timer > 0.0:
		_cast_anim_timer = maxf(0.0, _cast_anim_timer - delta)
	if _boss_hurt_flash > 0.0:
		_boss_hurt_flash = maxf(0.0, _boss_hurt_flash - delta * 2.5)
	if _beam_prog >= 0.0:
		_beam_prog += delta * 2.0
		if _beam_prog >= 1.0:
			_beam_prog = -1.0
			_boss_hurt_flash = 1.0
			_spawn_hit_burst(Vector2(920, 245), _beam_col)
	if _capture_anim >= 0.0 and _capture_anim < 1.0:
		_capture_anim = minf(1.0, _capture_anim + delta * 0.85)
		if _capture_anim >= 1.0 and not _spirit_hatched:
			_spirit_hatched = true
			_spawn_hit_burst(Vector2(920, 245), Color("#F6D57A"))
			AudioSynth.play_capture_fanfare()

	for i in range(_particles.size() - 1, -1, -1):
		_particles[i]["pos"] += _particles[i]["vel"] * delta
		_particles[i]["life"] -= delta
		if float(_particles[i]["life"]) <= 0.0:
			_particles.remove_at(i)

	if _arena_canvas:
		_arena_canvas.queue_redraw()
	if _cast_canvas and _cast_panel.visible:
		_cast_canvas.queue_redraw()

func _spawn_hit_burst(origin: Vector2, col: Color) -> void:
	for i in range(20):
		var ang := TAU * float(i) / 20.0 + randf() * 0.2
		var spd := 75.0 + randf() * 145.0
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"col": col,
			"life": 0.6 + randf() * 0.3
		})

func _build_ui() -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	add_child(vbox)

	_arena_canvas = Control.new()
	_arena_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena_canvas.custom_minimum_size = Vector2(1200, 460)
	_arena_canvas.draw.connect(_draw_arena)
	vbox.add_child(_arena_canvas)

	var flee_btn := Button.new()
	flee_btn.text = "返回森林"
	flee_btn.anchor_left = 1.0
	flee_btn.anchor_right = 1.0
	flee_btn.offset_left = -140
	flee_btn.offset_right = -24
	flee_btn.offset_top = 18
	flee_btn.offset_bottom = 58
	UITheme.style_quiet_button(flee_btn, 15)
	flee_btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		battle_finished.emit(false)
	)
	_arena_canvas.add_child(flee_btn)

	var deck := PanelContainer.new()
	deck.custom_minimum_size = Vector2(0, 240)
	deck.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 0, 2, 0))
	vbox.add_child(deck)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 14)
	deck.add_child(dv)

	_battle_log = Label.new()
	_battle_log.text = "选一张魔法卡，拼好符文就能唤醒小云兽"
	_battle_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_battle_log, 19, UITheme.INK_DARK, false)
	dv.add_child(_battle_log)

	_skill_bar = HBoxContainer.new()
	_skill_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_bar.add_theme_constant_override("separation", 22)
	_skill_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_skill_bar)

	var skills := [
		{"id": "fire_couplet", "title": "对韵之风", "sub": "配对词语 · 破云兽雾盾", "bg": Color("#5B8E73"), "bd": Color("#46725B")},
		{"id": "water_huiyi", "title": "合字晨光", "sub": "合成汉字 · 伤害最高", "bg": Color("#5B89A6"), "bd": Color("#456D87")},
		{"id": "thunder_math", "title": "星数甘露", "sub": "算准数字 · 回复体力", "bg": Color("#9A7B5C"), "bd": Color("#7B6045")}
	]

	for sk in skills:
		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(310, 136)
		card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_btn.text = "%s\n%s" % [String(sk["title"]), String(sk["sub"])]
		UITheme.style_button(card_btn, sk["bg"], sk["bd"], Color.WHITE, 19, 22)
		var sid := String(sk["id"])
		card_btn.pressed.connect(func(): _open_spell_charge(sid))
		_skill_bar.add_child(card_btn)

	# Clean Auto-Snap Spell Circle Overlay
	_cast_panel = PanelContainer.new()
	_cast_panel.visible = false
	_cast_panel.anchor_left = 0.17
	_cast_panel.anchor_right = 0.83
	_cast_panel.anchor_top = 0.15
	_cast_panel.anchor_bottom = 0.85
	_cast_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 28, 2, 14))
	add_child(_cast_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	_cast_panel.add_child(cv)

	var top_cast := HBoxContainer.new()
	cv.add_child(top_cast)

	_cast_goal_lbl = Label.new()
	_cast_goal_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_label(_cast_goal_lbl, 20, UITheme.INK_DARK)
	top_cast.add_child(_cast_goal_lbl)

	var cancel_btn := Button.new()
	cancel_btn.text = "换一张卡"
	UITheme.style_quiet_button(cancel_btn, 15)
	cancel_btn.pressed.connect(func():
		AudioSynth.play_ui_click()
		_cast_panel.visible = false
	)
	top_cast.add_child(cancel_btn)

	_cast_canvas = Control.new()
	_cast_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cast_canvas.custom_minimum_size = Vector2(780, 310)
	_cast_canvas.draw.connect(_draw_spell_circle)
	_cast_canvas.gui_input.connect(_on_spell_input)
	cv.add_child(_cast_canvas)

	# Calm Victory Card
	_victory_panel = PanelContainer.new()
	_victory_panel.visible = false
	_victory_panel.anchor_left = 0.24
	_victory_panel.anchor_right = 0.76
	_victory_panel.anchor_top = 0.20
	_victory_panel.anchor_bottom = 0.80
	_victory_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 30, 2, 16))
	add_child(_victory_panel)

	var vv := VBoxContainer.new()
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	vv.add_theme_constant_override("separation", 14)
	_victory_panel.add_child(vv)

	var v_title := Label.new()
	v_title.text = "小云兽醒来啦，日曜小金乌加入了你的队伍"
	v_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(v_title, 24, UITheme.SAGE_DARK)
	vv.add_child(v_title)

	var pet_show := HeroPreviewWidget.new()
	pet_show.hero_id = GameState.hero_id
	pet_show.spirit_id = "sunbird"
	pet_show.hat_id = GameState.equipped_hat
	pet_show.anim_state = "happy"
	pet_show.custom_minimum_size = Vector2(220, 180)
	vv.add_child(pet_show)

	var v_desc := Label.new()
	v_desc.text = "获得星光橡果 +50，现在可以回树屋添置新家具啦"
	v_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(v_desc, 17, UITheme.INK_MUTED, false)
	vv.add_child(v_desc)

	var back_btn := Button.new()
	back_btn.text = "带着小金乌回森林"
	back_btn.custom_minimum_size = Vector2(240, 50)
	UITheme.style_button(back_btn, UITheme.SAGE_GREEN, UITheme.SAGE_DARK, Color.WHITE, 19, 18)
	back_btn.pressed.connect(func():
		AudioSynth.play_world_unlock()
		battle_finished.emit(true)
	)
	vv.add_child(back_btn)

func _draw_arena() -> void:
	var font := UITheme.bold_font
	var sx := _arena_canvas.size.x / 1280.0
	var sy := _arena_canvas.size.y / 520.0
	_arena_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

	var bg_tex := ArtDraw.get_tex("bg_battle")
	if bg_tex:
		_arena_canvas.draw_texture_rect(bg_tex, Rect2(0, 0, 1280, 520), false)
	else:
		_arena_canvas.draw_rect(Rect2(0, 0, 1280, 520), Color("#2B3D34"))
		ArtDraw.draw_ellipse_filled(_arena_canvas, Vector2(640, 500), 780, 190, Color("#4D7C5D"))

	# Hero & Companion on Left Platform with Live Chanting / Casting / Victory Animations!
	var hero_st := "idle"
	var hero_draw_pos := Vector2(335, 345)
	if _boss_hp <= 0:
		hero_st = "happy"
	elif _cast_anim_timer > 0.0:
		hero_st = "cast"
		hero_draw_pos += Vector2(28.0 * sin(clampf(_cast_anim_timer / 1.05, 0.0, 1.0) * PI), 0.0)
	elif _cast_panel and _cast_panel.visible:
		hero_st = "talk"
	var pet_exc := (hero_st == "cast" or hero_st == "happy")
	# Pop-up storybook platforms: thick watercolor discs the actors rise from.
	ArtDraw.draw_popup_base(_arena_canvas, Vector2(335, 452), 150, 34, 22.0)
	ArtDraw.draw_popup_base(_arena_canvas, Vector2(920, 372), 138, 32, 20.0)

	ArtDraw.draw_hero(_arena_canvas, hero_draw_pos, GameState.hero_id, _t, 1.85, false, 1.0, GameState.equipped_hat, hero_st, 16.0, 0.32, true)
	ArtDraw.draw_spirit_pet(_arena_canvas, Vector2(220, 310), GameState.active_pet_id, _t, 1.3, 1.0, pet_exc, 0.0, 0.24, true)

	ArtDraw.draw_rounded_box(_arena_canvas, Rect2(110, 38, 250, 62), UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 18, 2)
	_arena_canvas.draw_string(font, Vector2(128, 63), "%s" % GameState.hero_custom_name, HORIZONTAL_ALIGNMENT_LEFT, 210, 17, UITheme.INK_DARK)
	ArtDraw.draw_rounded_box(_arena_canvas, Rect2(128, 74, 214, 12), Color("#E6DFD2"), Color.TRANSPARENT, 6)
	ArtDraw.draw_rounded_box(_arena_canvas, Rect2(128, 74, 214.0 * float(_hero_hp) / 100.0, 12), UITheme.SAGE_GREEN, Color.TRANSPARENT, 6)

	# Cloud Spirit Boss on Right Platform with Sleepy / Talking / Hurt / Awakened Happy Poses!
	if _boss_hp > 0:
		var boss_st := "hurt" if _boss_hurt_flash > 0.05 else ("talk" if (_cast_panel and _cast_panel.visible) else "sleepy")
		ArtDraw.draw_fog_boss(_arena_canvas, Vector2(920, 265), _t, 1.75, _boss_hurt_flash, boss_st, 20.0, 0.28, true)
		if _boss_shield:
			var pulse := 5.0 * sin(_t * 3.0)
			_arena_canvas.draw_arc(Vector2(920, 262), 92.0 + pulse, 0, TAU, 40, Color(0.55, 0.72, 0.86, 0.55), 5.0)
			_arena_canvas.draw_arc(Vector2(920, 262), 82.0 + pulse, 0, TAU, 40, Color(0.82, 0.90, 0.96, 0.45), 2.0)
			_arena_canvas.draw_string(font, Vector2(846, 148), "雾盾展开 · 对韵之风可破", HORIZONTAL_ALIGNMENT_LEFT, 200, 15, Color("#4A6B84"))
	elif _spirit_hatched:
		ArtDraw.draw_spirit_pet(_arena_canvas, Vector2(920, 255), "sunbird", _t, 2.1, -1.0, true, 0.0, 0.26, true)

	ArtDraw.draw_rounded_box(_arena_canvas, Rect2(780, 38, 270, 62), UITheme.CREAM_PANEL, UITheme.SAND_BORDER, 18, 2)
	_arena_canvas.draw_string(font, Vector2(798, 63), "迷糊云兽", HORIZONTAL_ALIGNMENT_LEFT, 230, 17, UITheme.INK_DARK)
	ArtDraw.draw_rounded_box(_arena_canvas, Rect2(798, 74, 234, 12), Color("#E6DFD2"), Color.TRANSPARENT, 6)
	var boss_ratio := clampf(float(_boss_hp) / float(BOSS_MAX_HP), 0.0, 1.0)
	if boss_ratio > 0.0:
		ArtDraw.draw_rounded_box(_arena_canvas, Rect2(798, 74, 234.0 * boss_ratio, 12), Color("#9282B8"), Color.TRANSPARENT, 6)

	if _beam_prog >= 0.0:
		var bp := Vector2(380, 315).lerp(Vector2(920, 255), _beam_prog)
		_arena_canvas.draw_line(Vector2(380, 315), bp, _beam_col, 10.0)
		_arena_canvas.draw_circle(bp, 20.0, Color("#FFF4C2"))

	if _capture_anim >= 0.0 and not _spirit_hatched:
		var orb_p := Vector2(370, 315).lerp(Vector2(920, 255), _capture_anim) + Vector2(0, -sin(_capture_anim * PI) * 120.0)
		_arena_canvas.draw_circle(orb_p, 18.0, Color("#E59A4C"))
		_arena_canvas.draw_circle(orb_p, 8.0, Color("#FFF9DB"))

	for pt in _particles:
		_arena_canvas.draw_circle(pt["pos"], 5.5, pt["col"])

	_arena_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _open_spell_charge(skill_id: String) -> void:
	if _casting_busy:
		return
	AudioSynth.play_chime(2)
	_active_skill = skill_id
	_drag_rune_idx = -1
	_selected_rune_idx = -1
	_spell_slots.clear()
	_spell_runes.clear()

	var idx := _round_counter % 3
	if skill_id == "fire_couplet":
		_beam_col = Color("#639B7D")
		var bank := [
			{"q": "对对子：云对【  】，花对【  】", "a1": "雨", "a2": "树", "pool": ["风", "雨", "虫", "树"], "hint": "云对雨，花对树"},
			{"q": "对对子：山清对【  】，柳绿对【  】", "a1": "水秀", "a2": "桃红", "pool": ["桃红", "天蓝", "水秀", "草青"], "hint": "山清对水秀，柳绿对桃红"},
			{"q": "对对子：严寒对【  】，春暖对【  】", "a1": "酷暑", "a2": "秋凉", "pool": ["秋凉", "冬雪", "酷暑", "夏雨"], "hint": "严寒对酷暑，春暖对秋凉"}
		]
		var p: Dictionary = bank[idx]
		_spell_prompt = p["q"]
		_spell_hint = p["hint"]
		_spell_slots = [
			{"ans": p["a1"], "pos": Vector2(280, 105), "rune_idx": -1},
			{"ans": p["a2"], "pos": Vector2(500, 105), "rune_idx": -1}
		]
		var pool: Array = p["pool"]
		for i in range(pool.size()):
			var hp := Vector2(165 + i * 150, 235)
			_spell_runes.append({"text": pool[i], "home": hp, "pos": hp, "slot": -1})
	elif skill_id == "water_huiyi":
		_beam_col = Color("#6698B8")
		var bank := [
			{"q": "拼出「明 míng」（太阳和月亮一起发光）", "a1": "日", "a2": "月", "pool": ["目", "日", "木", "月"], "hint": "日加月就是光明的明"},
			{"q": "拼出「休 xiū」（人靠在大树旁休息）", "a1": "亻", "a2": "木", "pool": ["木", "田", "亻", "火"], "hint": "人靠在木旁就是休息的休"},
			{"q": "拼出「尖 jiān」（上面小、下面大）", "a1": "小", "a2": "大", "pool": ["土", "大", "力", "小"], "hint": "上小下大就是笔尖的尖"}
		]
		var p: Dictionary = bank[idx]
		_spell_prompt = p["q"]
		_spell_hint = p["hint"]
		_spell_slots = [
			{"ans": p["a1"], "pos": Vector2(300, 105), "rune_idx": -1},
			{"ans": p["a2"], "pos": Vector2(480, 105), "rune_idx": -1}
		]
		var pool: Array = p["pool"]
		for i in range(pool.size()):
			var hp := Vector2(165 + i * 150, 235)
			_spell_runes.append({"text": pool[i], "home": hp, "pos": hp, "slot": -1})
	else:
		_beam_col = Color("#C4945A")
		var bank := [
			{"q": "点选或拖入正确的数字：7 ＋ 【  】 ＝ 12", "ans": "5", "pool": ["4", "5", "6", "7"], "hint": "7 加 5 等于 12"},
			{"q": "点选或拖入正确的数字：14 － 【  】 ＝ 8", "ans": "6", "pool": ["5", "6", "7", "8"], "hint": "14 减 6 等于 8"},
			{"q": "点选或拖入正确的数字：6 ＋ 【  】 ＝ 15", "ans": "9", "pool": ["7", "8", "9", "6"], "hint": "6 加 9 等于 15"}
		]
		var p: Dictionary = bank[idx]
		_spell_prompt = p["q"]
		_spell_hint = p["hint"]
		_spell_slots = [
			{"ans": p["ans"], "pos": Vector2(390, 105), "rune_idx": -1}
		]
		var pool: Array = p["pool"]
		for i in range(pool.size()):
			var hp := Vector2(165 + i * 150, 235)
			_spell_runes.append({"text": pool[i], "home": hp, "pos": hp, "slot": -1})

	_cast_goal_lbl.text = _spell_prompt
	_cast_panel.visible = true
	AudioSynth.speak(_spell_prompt)

func _to_cast_virtual(pt: Vector2) -> Vector2:
	var sx := _cast_canvas.size.x / 780.0
	var sy := _cast_canvas.size.y / 310.0
	return Vector2(pt.x / maxf(0.1, sx), pt.y / maxf(0.1, sy))

func _draw_spell_circle() -> void:
	var font := UITheme.bold_font
	var sx := _cast_canvas.size.x / 780.0
	var sy := _cast_canvas.size.y / 310.0
	_cast_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

	ArtDraw.draw_rounded_box(_cast_canvas, Rect2(12, 8, 756, 294), Color("#F5EFE4"), UITheme.SAND_BORDER, 22, 1)

	for sl in _spell_slots:
		var sp: Vector2 = sl["pos"]
		var waiting := (_selected_rune_idx >= 0 and int(sl["rune_idx"]) == -1)
		var slot_bg := Color("#EEF6F0") if waiting else Color("#FBF8F2")
		ArtDraw.draw_rounded_box(_cast_canvas, Rect2(sp - Vector2(62, 42), Vector2(124, 84)), slot_bg, _beam_col, 18, 3 if waiting else 2)

	for i in range(_spell_runes.size()):
		var r: Dictionary = _spell_runes[i]
		var is_sel := (i == _selected_rune_idx)
		var rp: Vector2 = r["pos"] + (Vector2(0, -8) if is_sel else Vector2.ZERO)
		var bd_col := UITheme.INK_DARK if is_sel else Color("#FFFDF8")
		ArtDraw.draw_rounded_box(_cast_canvas, Rect2(rp - Vector2(54, 34), Vector2(108, 68)), _beam_col, bd_col, 18, 3 if is_sel else 2)
		_cast_canvas.draw_string(font, rp + Vector2(-48, 9), String(r["text"]), HORIZONTAL_ALIGNMENT_CENTER, 96, 24, Color.WHITE)

	_cast_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _try_place_rune_in_slot(r_idx: int, si: int) -> bool:
	var r: Dictionary = _spell_runes[r_idx]
	var sp: Vector2 = _spell_slots[si]["pos"]
	if int(_spell_slots[si]["rune_idx"]) != -1:
		return false
	if String(r["text"]) == String(_spell_slots[si]["ans"]):
		r["pos"] = sp
		r["slot"] = si
		_spell_slots[si]["rune_idx"] = r_idx
		_selected_rune_idx = -1
		AudioSynth.play_chime(si + 2)
		var topic := String(SKILL_DEFS.get(_active_skill, {}).get("topic", ""))
		GameState.record_mastery(topic, true)
		_check_auto_fire()
		return true
	AudioSynth.play_error_gentle()
	var def: Dictionary = SKILL_DEFS.get(_active_skill, {})
	GameState.record_mastery(String(def.get("topic", "")), false)
	# Direction, never the answer itself: keep the retrieval effort with the child.
	_cast_goal_lbl.text = "再想想 · " + String(def.get("nudge", _spell_hint))
	r["pos"] = r["home"]
	_selected_rune_idx = -1
	return false

func _count_empty_spell_slots() -> int:
	var cnt := 0
	for sl in _spell_slots:
		if int(sl["rune_idx"]) == -1:
			cnt += 1
	return cnt

func _first_empty_spell_slot() -> int:
	for i in range(_spell_slots.size()):
		if int(_spell_slots[i]["rune_idx"]) == -1:
			return i
	return -1

func _on_spell_input(event: InputEvent) -> void:
	if _casting_busy:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		var p := _to_cast_virtual(mb.position)
		if mb.pressed:
			_press_cast_pt = p
			# Point-and-Click: if a rune is selected and user clicks an empty slot, place it!
			if _selected_rune_idx >= 0:
				for si in range(_spell_slots.size()):
					var sp: Vector2 = _spell_slots[si]["pos"]
					if p.distance_to(sp) < 82.0 and int(_spell_slots[si]["rune_idx"]) == -1:
						_try_place_rune_in_slot(_selected_rune_idx, si)
						return
			for i in range(_spell_runes.size() - 1, -1, -1):
				if p.distance_to(_spell_runes[i]["pos"]) < 58.0:
					_drag_rune_idx = i
					var old_s := int(_spell_runes[i]["slot"])
					if old_s >= 0:
						_spell_slots[old_s]["rune_idx"] = -1
						_spell_runes[i]["slot"] = -1
					AudioSynth.play_ui_click()
					return
			_selected_rune_idx = -1
		else:
			if _drag_rune_idx >= 0:
				var r_idx := _drag_rune_idx
				var r: Dictionary = _spell_runes[r_idx]
				_drag_rune_idx = -1
				if p.distance_to(_press_cast_pt) <= 8.0:
					# Short click! If only 1 empty slot remains, snap directly into it in 1 click!
					r["pos"] = r["home"]
					if _count_empty_spell_slots() == 1:
						var target_si := _first_empty_spell_slot()
						if target_si >= 0:
							_try_place_rune_in_slot(r_idx, target_si)
							return
					_selected_rune_idx = -1 if (_selected_rune_idx == r_idx) else r_idx
					return
				for si in range(_spell_slots.size()):
					var sp: Vector2 = _spell_slots[si]["pos"]
					if p.distance_to(sp) < 78.0 and int(_spell_slots[si]["rune_idx"]) == -1:
						if _try_place_rune_in_slot(r_idx, si):
							return
				r["pos"] = r["home"]
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var vp := _to_cast_virtual(mm.position)
		if _drag_rune_idx >= 0 and vp.distance_to(_press_cast_pt) > 6.0:
			_spell_runes[_drag_rune_idx]["pos"] = vp
		var over := false
		for r in _spell_runes:
			if vp.distance_to(r["pos"]) < 58.0:
				over = true
		if _selected_rune_idx >= 0:
			for sl in _spell_slots:
				if vp.distance_to(sl["pos"]) < 80.0:
					over = true
		_cast_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if over else Control.CURSOR_ARROW

func _check_auto_fire() -> void:
	for sl in _spell_slots:
		if int(sl["rune_idx"]) < 0:
			return
	_fire_charged_spell()

## Pure damage calculation (no await) so it can be unit-tested directly.
## Returns damage, optional heal and a human-readable note about the shield.
func compute_spell_damage(skill_id: String, shield_active: bool) -> Dictionary:
	var def: Dictionary = SKILL_DEFS.get(skill_id, {})
	var topic := String(def.get("topic", ""))
	var base_dmg := int(def.get("base_dmg", 40))
	var dmg := int(round(float(base_dmg) * GameState.mastery_damage_mult(topic)))
	var note := ""
	var breaks := false
	if shield_active:
		if bool(def.get("break_shield", false)):
			dmg = int(round(float(dmg) * 2.0))
			note = " 破盾！"
			breaks = true
		else:
			dmg = maxi(1, int(round(float(dmg) * 0.45)))
			note = "（雾盾减伤，换对韵之风可破盾）"
	return {
		"dmg": dmg,
		"heal": int(def.get("heal", 0)),
		"note": note,
		"breaks_shield": breaks,
		"role": String(def.get("role", "魔法"))
	}

func _fire_charged_spell() -> void:
	_casting_busy = true
	await get_tree().create_timer(0.3).timeout
	_cast_panel.visible = false
	_round_counter += 1

	AudioSynth.play_magic_cast()
	_cast_anim_timer = 1.05
	_beam_prog = 0.0

	var result := compute_spell_damage(_active_skill, _boss_shield)
	var dmg := int(result["dmg"])
	var note := String(result["note"])
	if bool(result["breaks_shield"]):
		_boss_shield = false
	var heal := int(result["heal"])
	if heal > 0:
		_hero_hp = mini(100, _hero_hp + heal)

	await get_tree().create_timer(0.48).timeout
	_boss_hp = maxi(0, _boss_hp - dmg)
	_casting_busy = false
	if _boss_hp <= 0:
		_trigger_victory_capture()
	else:
		_battle_log.text = "%s · 造成 %d 点伤害%s" % [String(result["role"]), dmg, note]
		# Every 2nd round the cloud spirit raises its mist shield again.
		if _round_counter > 0 and _round_counter % 2 == 0:
			_boss_shield = true
			_battle_log.text += "  · 云兽又张开雾盾啦"
		_hero_hp = maxi(30, _hero_hp - 5)

func _trigger_victory_capture() -> void:
	_skill_bar.visible = false
	_battle_log.text = "迷雾散去，日曜小金乌飞出来啦"
	_capture_anim = 0.0
	var first := not bool(GameState.world_flags.get("boss_defeated", false))
	GameState.set_world_flag("boss_defeated", true)
	GameState.capture_spirit("sunbird")
	GameState.add_rewards(50 if first else 20, 80, {
		"id": "card_boss_sunbird",
		"title": "对韵歌与会意字印记",
		"summary": "云对雨、山清对水秀；日加月是明、人靠木是休。"
	})
	await get_tree().create_timer(1.4).timeout
	_victory_panel.visible = true
	AudioSynth.speak("小云兽醒来啦，日曜小金乌成为你的伙伴了。")
