extends Control
class_name BossBoardController
# BG01 潮汐古螺兽 · 3×4 可视化三阶段节拍/步进棋盘交互层（契约 23 + 25 + 05I）。
# 支持：点击相邻格走位、本拍红警/下拍黄预警、步进无计时/实时节拍切换、
# 换宠抽屉冻结节拍、零灵兽公用器械格等价触发、阶段三无缝拉起反证台。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const BoardBattleScript = preload("res://scripts/core/board_battle_engine.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const DANGER = Color("e05d4e")
const WARN = Color("f6c25b")
const SAFE = Color("245963")
# Okabe-Ito 色觉友好高对比配色（开启 colorblind_patterns 时启用，叠加几何图形双通道）
const CB_SAFE = Color("004d7a")
const CB_PLAYER = Color("56b4e9")
const CB_INST = Color("e69f00")
const CB_DANGER = Color("d55e00")
const CB_WARN = Color("009e73")

signal closed(won: bool, summary: Dictionary)
signal workbench_requested(workbench_id: String)
signal hud_update_requested(snapshot: Dictionary)

var engine: BoardBattleScript = null
var book_ref = null
var built: bool = false
var elapsed_active: bool = false
var colorblind_patterns: bool = false

func bind_book(book):
	book_ref = book

func set_colorblind_patterns(on: bool):
	colorblind_patterns = on
	if visible and engine != null:
		_refresh()

var header_label: Label
var sub_label: Label
var feedback_label: Label
var grid_container: GridContainer
var cell_buttons: Array = []
var combo_btn: Button
var guard_btn: Button
var step_mode_btn: Button
var drawer_btn: Button
var drawer_box: HBoxContainer

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_ensure_built()

func _style_box(bg: Color, radius: int = 16, border: Color = Color("ffffff55")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(3)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(96, 56), font_sz: int = 18) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, 52.0), maxf(min_sz.y, 52.0))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 16))
	b.pressed.connect(on_press)
	return b

func _lbl(txt: String, col: Color = INK, sz: int = 19) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiFontScript.get_font())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _ensure_built():
	if built:
		return
	built = true

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("0a2334bf")
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, GOLD))
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	sheet.add_child(vbox)

	# 顶部信息条 + 双模式拨片 + 换宠抽屉 + 离开
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	vbox.add_child(top_bar)

	header_label = _lbl("BG01 潮汐古螺兽 · 3×4 节拍棋盘", INK, 23)
	header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(header_label)

	step_mode_btn = _btn("步进无计时：开", MINT, INK, _on_toggle_step_mode, Vector2(168, 52), 18)
	top_bar.add_child(step_mode_btn)

	drawer_btn = _btn("换宠抽屉（停拍）", SEA, GOLD, _on_toggle_drawer, Vector2(174, 52), 18)
	top_bar.add_child(drawer_btn)

	top_bar.add_child(_btn("暂离棋盘", INK, PAPER, _on_exit_pressed, Vector2(120, 52), 18))

	sub_label = _lbl("", SEA, 18)
	vbox.add_child(sub_label)

	# 换宠抽屉行（展开时自动冻结节拍计时）
	drawer_box = HBoxContainer.new()
	drawer_box.add_theme_constant_override("separation", 16)
	drawer_box.visible = false
	vbox.add_child(drawer_box)
	drawer_box.add_child(_lbl("已暂停节拍！选择已缔约伙伴出战或零灵兽公用器械模式：", INK, 17))
	drawer_box.add_child(_btn("装备已缔约连携伙伴", GOLD, INK, _equip_stage_combo_squad, Vector2(210, 52), 17))
	drawer_box.add_child(_btn("零灵兽（公用器械模式）", PAPER, INK, func(): _set_squad([]), Vector2(210, 52), 17))

	# 3×4 可视交互棋盘网格
	grid_container = GridContainer.new()
	grid_container.columns = 4
	grid_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_container.add_theme_constant_override("h_separation", 16)
	grid_container.add_theme_constant_override("v_separation", 16)
	vbox.add_child(grid_container)

	# 底部动作与提示条
	var bottom_bar := HBoxContainer.new()
	bottom_bar.add_theme_constant_override("separation", 16)
	vbox.add_child(bottom_bar)

	combo_btn = _btn("释放连携 / 敲响公用回声钟", GOLD, INK, trigger_active_combo, Vector2(260, 58), 19)
	bottom_bar.add_child(combo_btn)

	guard_btn = _btn("举板防一拍", MINT, INK, _on_guard_beat, Vector2(144, 58), 18)
	bottom_bar.add_child(guard_btn)

	bottom_bar.add_child(_btn("原地等待一拍", SEA, PAPER, _on_wait_beat, Vector2(148, 58), 18))

	feedback_label = _lbl("点任意相邻格子移动，避开红框潮波；站上金色「回声钟」格或凑齐小队即可破盾！", SEA, 18)
	feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_bar.add_child(feedback_label)

func open_battle(battle_engine: BoardBattleScript):
	_ensure_built()
	engine = battle_engine
	elapsed_active = true
	visible = true
	drawer_box.visible = false
	_rebuild_grid()
	_refresh()

func _rebuild_grid():
	for c in grid_container.get_children():
		grid_container.remove_child(c)
		c.queue_free()
	cell_buttons.clear()
	if engine == null:
		return
	grid_container.columns = engine.cols
	for r in engine.rows:
		for c in engine.cols:
			var cell := Vector2i(r, c)
			var b := _btn("(%d,%d)" % [r + 1, c + 1], SAFE, PAPER, func(): on_cell_pressed(cell), Vector2(110, 88), 18)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			grid_container.add_child(b)
			cell_buttons.append({"cell": cell, "btn": b})

func _process(dt: float):
	if not visible or engine == null or not elapsed_active:
		return
	if engine.tick(dt):
		_recover_if_lost()
		_refresh()

func _recover_if_lost() -> bool:
	if engine != null and engine.status == "lost":
		feedback_label.text = "爱心耗尽，退回本阶段起点重试，不扣任何成长进度！"
		engine.hearts = int(engine.config.get("max_hearts", 5))
		engine.status = "active"
		engine.stage_hits = 0
		engine.guard_cooldown = 0
		SfxScript.play("chime_hint")
		return true
	return false

func on_cell_pressed(target_cell: Vector2i):
	if engine == null or engine.status != "active" or engine.paused:
		return
	var delta := target_cell - engine.player_cell
	var step := Vector2i(clampi(delta.x, -1, 1), clampi(delta.y, -1, 1))
	if step == Vector2i.ZERO:
		engine.advance_beat()
	else:
		# 允许正交一步走位（斜向优先沿更远轴一步移动）
		if step.x != 0 and step.y != 0:
			if absi(delta.x) >= absi(delta.y):
				step.y = 0
			else:
				step.x = 0
		engine.move_player(step)
	if not _recover_if_lost():
		SfxScript.play("beat_step")
	_refresh()

func _on_guard_beat():
	if engine == null or engine.status != "active" or engine.paused:
		return
	var r := engine.guard_beat()
	if bool(r.get("ok", false)):
		feedback_label.text = "举板稳住本拍！下一拍护板翻面冷却，请错位移动。"
		SfxScript.play("chime_ok")
	else:
		feedback_label.text = "护板正在翻面冷却中（1 拍后恢复），先挪一步躲开波纹！"
		SfxScript.play("chime_hint")
	_recover_if_lost()
	_refresh()

func _on_wait_beat():
	if engine == null or engine.status != "active" or engine.paused:
		return
	engine.advance_beat()
	if not _recover_if_lost():
		SfxScript.play("beat_step")
	_refresh()

func trigger_active_combo() -> Dictionary:
	if engine == null or engine.status != "active" or engine.paused:
		return {"ok": false}
	var st := engine.current_stage()
	var trigs: Array = st.get("combo_triggers", [])
	if trigs.is_empty():
		return {"ok": false}
	var cid := str(trigs[0].id)
	var res := engine.trigger_combo(cid)
	if res.ok:
		var via_txt := "三槽灵兽连携" if str(res.get("via", "")) == "squad_combo" else "公用回声钟（零灵兽兜底）"
		feedback_label.text = "命中！通过【%s】击破古螺潮盾！" % via_txt
		SfxScript.play("boss_break")
		if res.has("open_workbench"):
			_refresh()
			workbench_requested.emit(str(res.open_workbench))
			return res
		if engine.status == "won":
			_finish_victory()
			return res
	else:
		var inst: Vector2i = res.get("instrument_cell", Vector2i(-1, -1))
		feedback_label.text = "尚未凑齐连携小队，请先走到金色【公用回声钟】格 (%d,%d) 敲钟破盾！" % [inst.x + 1, inst.y + 1]
		SfxScript.play("chime_hint")
	_refresh()
	return res

func on_workbench_completed(passed: bool):
	if engine == null:
		return
	var res := engine.complete_core_workbench(passed)
	if res.ok and engine.status == "won":
		_finish_victory()
	else:
		feedback_label.text = "核心反制台尚未通过，可再次触发阶段三反制台。"
		_refresh()

func _finish_victory():
	elapsed_active = false
	visible = false
	SfxScript.play("beacon_ignite")
	closed.emit(true, {
		"battle_id": str(engine.config.get("battle_id", "BG01")),
		"beats": engine.beat,
		"hearts_left": engine.hearts
	})

func _on_toggle_step_mode():
	if engine == null:
		return
	engine.set_step_by_step(not engine.step_by_step)
	_refresh()

func _on_toggle_drawer():
	if engine == null:
		return
	var next_open := not drawer_box.visible
	drawer_box.visible = next_open
	engine.set_paused(next_open)
	_refresh()

func _equip_stage_combo_squad():
	if engine == null:
		return
	var st: Dictionary = engine.current_stage()
	var trigs: Array = st.get("combo_triggers", [])
	var req: Array = []
	if not trigs.is_empty():
		req = trigs[0].get("squad_req", [])
	# 03G/05I：仅允许编入存档中真正已缔约的灵兽伙伴，绝不无中生有刷出未缔约连携队！
	var pacted: Dictionary = book_ref.profile().ecology.get("pacts", {}) if book_ref != null else {}
	var eligible: Array = []
	for m in req:
		var mid: String = str(m)
		if pacted.has(mid):
			eligible.append(mid)
	if eligible.size() == req.size() and not req.is_empty():
		_set_squad(eligible)
	else:
		drawer_box.visible = false
		engine.set_paused(false)
		feedback_label.text = "尚未缔约本战全部连携伙伴 %s，请先使用金色【公用回声钟】零灵兽兜底格破盾！" % str(req)
		SfxScript.play("chime_hint")
		_refresh()

func _set_squad(squad_ids: Array):
	if engine == null:
		return
	engine.active_squad = squad_ids.duplicate()
	drawer_box.visible = false
	engine.set_paused(false)
	feedback_label.text = "已切换为%s，节拍恢复！" % ("三槽灵兽连携小队" if not squad_ids.is_empty() else "零灵兽公用器械模式")
	_refresh()

func _on_exit_pressed():
	elapsed_active = false
	visible = false
	closed.emit(false, {"battle_id": str(engine.config.get("battle_id", "BG01")) if engine else "BG01"})

func _refresh():
	if engine == null:
		return
	var st := engine.current_stage()
	var danger := engine.current_danger_cells()
	var warn := engine.next_danger_cells()
	var warn2 := engine.next_two_danger_cells()
	var inst_cell := Vector2i(-1, -1)
	var trigs: Array = st.get("combo_triggers", [])
	if not trigs.is_empty():
		inst_cell = trigs[0].get("public_instrument_cell", Vector2i(-1, -1))
	if guard_btn != null:
		guard_btn.disabled = engine.guard_cooldown > 0
		guard_btn.text = "护板冷却(1拍)" if engine.guard_cooldown > 0 else "举板防一拍"

	header_label.text = "%s · 阶段 %d/%d · 第 %d 拍" % [
		str(engine.config.get("title", "BG01")),
		mini(engine.stage_index + 1, engine.config.get("stages", []).size()),
		engine.config.get("stages", []).size(),
		engine.beat
	]
	sub_label.text = "%s · 爱心 %d · 本阶破盾 %d/%d · 队伍：%s%s" % [
		str(st.get("name", "阶段进行中")),
		engine.hearts,
		engine.stage_hits,
		int(st.get("goal_hits", 1)),
		"公用器械兜底" if engine.active_squad.is_empty() else str(engine.active_squad),
		"（已停拍）" if engine.paused else ""
	]
	step_mode_btn.text = "步进无计时：开" if engine.step_by_step else "实时节拍：开"

	for item in cell_buttons:
		var cell: Vector2i = item.cell
		var b: Button = item.btn
		var is_player := cell == engine.player_cell
		var is_danger := cell in danger
		var is_warn := cell in warn
		var is_warn2 := cell in warn2
		var is_inst := cell == inst_cell

		var bg := CB_SAFE if colorblind_patterns else SAFE
		var border := Color("88c8e8") if colorblind_patterns else Color("88b7b0")
		var fg := PAPER
		var tags := []
		if is_player:
			tags.append("[★主角]" if colorblind_patterns else "★主角")
			bg = CB_PLAYER if colorblind_patterns else MINT
			fg = INK
			border = Color.WHITE
		if is_inst:
			tags.append("[◆回声钟]" if colorblind_patterns else "◆回声钟")
			if not is_player:
				bg = CB_INST if colorblind_patterns else GOLD
				fg = INK
			border = CB_INST if colorblind_patterns else GOLD
		if is_danger:
			tags.append("[✖潮波]" if colorblind_patterns else "✖潮波")
			bg = CB_DANGER if colorblind_patterns else DANGER
			fg = PAPER
			border = Color.WHITE if colorblind_patterns else Color("ffebe6")
		elif is_warn:
			tags.append("[▲下拍]" if colorblind_patterns else "▲下拍")
			if not is_player and not is_inst:
				bg = CB_WARN if colorblind_patterns else Color("4f6448")
				if colorblind_patterns:
					fg = PAPER
			border = Color("fff2a6") if colorblind_patterns else WARN
		elif is_warn2:
			tags.append("[△后拍]" if colorblind_patterns else "△后拍")
			border = Color("b6dcd0")

		b.text = "(%d,%d)\n%s" % [cell.x + 1, cell.y + 1, " ".join(tags) if not tags.is_empty() else ("○安全格" if not colorblind_patterns else "[○安全]")]
		b.add_theme_color_override("font_color", fg)
		b.add_theme_stylebox_override("normal", _style_box(bg, 16, border))

	var bid_short: String = str(engine.config.get("battle_id", "BG01")).split("_")[0]
	hud_update_requested.emit({
		"boss_beat_text": "%s · 阶段 %d · 第 %d 拍" % [bid_short, engine.stage_index + 1, engine.beat]
	})
