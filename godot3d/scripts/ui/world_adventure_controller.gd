extends Control
class_name WorldAdventureController
# 第三阶段方向 C：3D 大世界融合交互台（零嵌套 4 页签）：
# 0 05F 风推花车滑道 | 1 03C 野外灵兽寻踪 | 2 02D 世界偶遇签袋 | 3 01B 八次长大与体态

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const CartScript = preload("res://scripts/core/flower_cart_engine.gd")
const WildScript = preload("res://scripts/core/wild_tracking_engine.gd")
const WorldScript = preload("res://scripts/core/world_encounter_growth_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")
const SLATE = Color("d8e3dc")

const TAB_TITLES := ["风推花车滑道", "野外灵兽寻踪", "世界偶遇后果", "主角八次长大"]

signal closed()
signal hero_scale_changed(body_stage: String)

var book = null
var active_tab: int = 0
var built: bool = false

# Tab 0: 05F 风推花车状态
var fc_board_id: String = "LC01"
var fc_blocks: Array = []
var fc_pos: Vector2i = CartScript.START_CELL
var fc_mask: int = 0
var fc_blows: int = 0
var fc_steps: int = 0
var fc_dirs: Array = []
var fc_trail: Array = []
var fc_history: Array = [] # undo stack
var fc_edit_mode: bool = false
var fc_is_custom_edited: bool = false
var fc_feedback: String = "挥动四向风吹推花车（亦可用键盘方向键）：必须在丙2低窗与丁4小铃停住盖印，再停入甲5苗圃！"

# Tab 1: 03C 野外灵兽寻踪状态
var wt_selected_id: String = "I01"
var wt_invite_agreement: String = "visit"
var wt_feedback: String = "放轻脚步靠近或点「我在这里等」，查看两条线索再布邀请。"

# Tab 2: 02D 世界偶遇状态
var enc_selected_id: String = "Q05"
var enc_facility: String = "balancer"
var enc_feedback: String = "点击「抵达抽签」按 3/2/1 精确签袋与三连未中保底抽取今日偶遇。"

# Tab 3: 01B 成长状态
var gr_selected_stage: String = "G01"
var gr_feedback: String = "水位蓝线与身高小木叶分开记录；三种体态由孩子自由切换，立即同步到 3D 主角！"

var tab_buttons: Array = []
var left_box: VBoxContainer
var right_box: VBoxContainer
var status_lbl: Label

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_load_cart_board("LC01")
	_ensure_built()

func _unhandled_input(event):
	if not visible or active_tab != 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var dk: String = ""
		match event.keycode:
			KEY_UP, KEY_W: dk = "N"
			KEY_DOWN, KEY_S: dk = "S"
			KEY_LEFT, KEY_A: dk = "W"
			KEY_RIGHT, KEY_D: dk = "E"
		if dk != "":
			_blow_cart(dk)
			get_viewport().set_input_as_handled()

func _style_box(bg: Color, radius: int = 16, border: Color = Color("ffffff55")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(116, 52), font_sz: int = 16) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, 52.0), maxf(min_sz.y, 52.0))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		var border_col: Color = Color("c4d8ce") if bg == PAPER else Color("ffffff55")
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 14, border_col))
	b.pressed.connect(on_press)
	return b

func _lbl(txt: String, col: Color = INK, sz: int = 16) -> Label:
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
	dim.color = Color("092b40d0")
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, GOLD))
	margin.add_child(sheet)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	sheet.add_child(outer)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	outer.add_child(top_bar)

	for i in TAB_TITLES.size():
		var idx: int = i
		var tb := _btn(TAB_TITLES[idx], SEA, PAPER, func(): switch_tab(idx), Vector2(150, 52), 18)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(tb)
		tab_buttons.append(tb)

	top_bar.add_child(_btn("返回群岛", INK, GOLD, close_panel, Vector2(118, 52), 18))

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	outer.add_child(split)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_stretch_ratio = 0.46
	split.add_child(left_scroll)

	left_box = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 16)
	left_scroll.add_child(left_box)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.54
	right_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(right_scroll)

	right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 16)
	right_scroll.add_child(right_box)

	status_lbl = _lbl("3D 大世界融合冒险 · 秘境门/野生灵兽/花车木槽已实装于群岛地形", SEA, 16)
	outer.add_child(status_lbl)

func open_world_adventure(book_ref, tab_idx: int = 0, focus_id: String = ""):
	_ensure_built()
	book = book_ref
	if tab_idx == 0 and focus_id != "":
		_load_cart_board(focus_id)
	elif tab_idx == 1 and focus_id != "":
		wt_selected_id = focus_id
	elif tab_idx == 2 and focus_id != "":
		enc_selected_id = focus_id
	visible = true
	switch_tab(clampi(tab_idx, 0, TAB_TITLES.size() - 1))

func close_panel():
	visible = false
	SfxScript.play("click")
	closed.emit()

func switch_tab(tab_idx: int):
	active_tab = clampi(tab_idx, 0, TAB_TITLES.size() - 1)
	SfxScript.play("click")
	for i in tab_buttons.size():
		var on: bool = i == active_tab
		var tb: Button = tab_buttons[i]
		var tab_bg: Color = GOLD if on else SEA
		var tab_fg: Color = INK if on else PAPER
		for sk in ["normal", "hover", "pressed"]:
			tb.add_theme_stylebox_override(sk, _style_box(tab_bg.lightened(0.06) if sk == "hover" else tab_bg, 14))
		for ck in ["font_color", "font_hover_color", "font_pressed_color"]:
			tb.add_theme_color_override(ck, tab_fg)
	_refresh()

func _clear(box: Container):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func _set_status(txt: String):
	if status_lbl != null:
		status_lbl.text = txt

func _refresh():
	if book == null:
		return
	_clear(left_box)
	_clear(right_box)
	match active_tab:
		0: _build_tab_flower_cart()
		1: _build_tab_wild_tracking()
		2: _build_tab_encounters()
		3: _build_tab_growth()

# ========== Tab 0: 05F 风推花车与自造滑道 ==========
func _load_cart_board(board_id: String):
	fc_board_id = board_id
	fc_is_custom_edited = false
	fc_blocks = []
	for b in CartScript.BOARDS:
		if str(b.id) == board_id:
			fc_blocks = b.blocks.duplicate()
			fc_feedback = "%s %s：%s" % [str(b.id), str(b.name), str(b.focus)]
			break
	_reset_cart_run()

func _reset_cart_run():
	fc_pos = CartScript.START_CELL
	fc_mask = 0
	fc_blows = 0
	fc_steps = 0
	fc_dirs.clear()
	fc_trail.clear()
	fc_history.clear()

func _blow_cart(dir_key: String):
	var bmask: int = CartScript._block_bitmask(fc_blocks)
	var sl: Dictionary = CartScript.slide_once(bmask, fc_pos, dir_key)
	if not bool(sl.moved):
		fc_feedback = "向%s没有移动，不计一吹（已顶到挡木或盘边）。" % str(CartScript.DIR_LABELS[dir_key])
		SfxScript.play("chime_hint")
		_refresh()
		return
	fc_history.append({
		"pos": fc_pos, "mask": fc_mask, "blows": fc_blows, "steps": fc_steps,
		"dirs": fc_dirs.duplicate(), "trail": fc_trail.duplicate()
	})
	fc_pos = sl.to
	fc_mask = CartScript.apply_stop_stamp(fc_pos, fc_mask)
	fc_blows += 1
	fc_steps += int(sl.steps)
	fc_dirs.append(dir_key)
	for step_rc in sl.path:
		if not (step_rc in fc_trail):
			fc_trail.append(step_rc)
	var ev: Dictionary = CartScript.evaluate_session(fc_blocks, fc_pos, fc_mask, fc_blows, fc_steps)
	fc_feedback = str(ev.message)
	if str(ev.status) in ["solved_optimal", "solved_non_optimal"] and book != null:
		if fc_is_custom_edited:
			# 05F 契约：改动过挡木的自造滑道收入 custom_boards，绝不代认官方 LC01–LC06 验收！
			CartScript.save_custom_board(book, "自造滑道（源自 %s）" % fc_board_id, fc_blocks, fc_blows, fc_steps)
			fc_feedback += "（已收入自造滑道夹；未改原盘时通关才计入 %s 官方验收。）" % fc_board_id
		else:
			CartScript.record_board_verified(book, fc_board_id, fc_blows, fc_steps, fc_dirs)
		book.save()
		SfxScript.play("beacon_ignite")
	else:
		SfxScript.play("valve")
	_set_status(fc_feedback)
	_refresh()

func _toggle_block_at(rc: Vector2i):
	if not fc_edit_mode:
		return
	if CartScript.is_protected_cell(rc):
		fc_feedback = "%s 是关键点（树屋/低窗/小铃/苗圃），不能放挡木。" % CartScript.cell_label(rc)
		SfxScript.play("chime_hint")
		_refresh()
		return
	if rc in fc_blocks:
		fc_blocks.erase(rc)
		fc_feedback = "已拔除 %s 挡木，花车自动推回树屋起点（当前为自造滑道，不计入原盘验收）。" % CartScript.cell_label(rc)
	else:
		fc_blocks.append(rc)
		fc_feedback = "已在 %s 安放挡木，花车自动推回树屋起点（当前为自造滑道，不计入原盘验收）。" % CartScript.cell_label(rc)
	fc_is_custom_edited = true
	_reset_cart_run()
	SfxScript.play("click")
	_refresh()

func _build_tab_flower_cart():
	left_box.add_child(_lbl("05F 5×5 草甸木槽（▲ 叶柄指北 · 吹 %d 次 / 走 %d 格）" % [fc_blows, fc_steps], INK, 18))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	left_box.add_child(grid)

	for r in CartScript.GRID_N:
		for c in CartScript.GRID_N:
			var rc := Vector2i(r, c)
			var cname: String = CartScript.cell_label(rc)
			var is_blk: bool = rc in fc_blocks
			var is_cart: bool = rc == fc_pos
			var txt: String = "%s\n□" % cname
			var bg: Color = PAPER
			var fg: Color = INK
			if is_cart:
				txt = "%s\n★车" % cname
				bg = CORAL
				fg = PAPER
			elif is_blk:
				txt = "%s\n■木" % cname
				bg = INK
				fg = GOLD
			elif rc == CartScript.LOW_WINDOW:
				txt = "%s\n%s窗" % [cname, "✓" if (fc_mask & 1) != 0 else "◎"]
				bg = MINT if (fc_mask & 1) != 0 else GOLD
			elif rc == CartScript.LITTLE_BELL:
				txt = "%s\n%s铃" % [cname, "✓" if (fc_mask & 2) != 0 else "◆"]
				bg = MINT if (fc_mask & 2) != 0 else GOLD
			elif rc == CartScript.NURSERY_GOAL:
				txt = "%s\n▲圃" % cname
				bg = SEA
				fg = PAPER
			elif rc == CartScript.START_CELL:
				txt = "%s\n⌂屋" % cname
				bg = SLATE
			elif rc in fc_trail:
				txt = "%s\n·印" % cname
				bg = Color("e3efe6")
			var cb := _btn(txt, bg, fg, func(): _toggle_block_at(rc), Vector2(64, 54), 14)
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(cb)

	# 四向大按钮（零划动控力，触屏友好）
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 16)
	for pair in [["N", "↑北"], ["W", "←西"], ["S", "↓南"], ["E", "→东"]]:
		var dk: String = pair[0]
		var db := _btn(pair[1], GOLD, INK, func(): _blow_cart(dk), Vector2(78, 52), 17)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		drow.add_child(db)
	left_box.add_child(drow)

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 16)
	trow.add_child(_btn("退一步", SLATE, INK, func():
		if not fc_history.is_empty():
			var prev: Dictionary = fc_history.pop_back()
			fc_pos = prev.pos
			fc_mask = int(prev.mask)
			fc_blows = int(prev.blows)
			fc_steps = int(prev.steps)
			fc_dirs = prev.dirs
			fc_trail = prev.trail
			fc_feedback = "已退回上一次落点。"
			SfxScript.play("click")
			_refresh()
	, Vector2(92, 52), 15))
	trow.add_child(_btn("回起点", SLATE, INK, func():
		_reset_cart_run()
		fc_feedback = "花车已推回树屋起点。"
		SfxScript.play("click")
		_refresh()
	, Vector2(92, 52), 15))
	trow.add_child(_btn("拆装挡木:%s" % ["开" if fc_edit_mode else "关"], CORAL if fc_edit_mode else SEA, PAPER, func():
		fc_edit_mode = not fc_edit_mode
		fc_feedback = "已开启挡木编辑：点击空格可安放或拔除挡木。" if fc_edit_mode else "已回到挥扇推车模式。"
		SfxScript.play("click")
		_refresh()
	, Vector2(138, 52), 15))
	left_box.add_child(trow)

	# 右侧：六张实地试盘 + 双目标核对器 + 直接端花盘兜底
	right_box.add_child(_lbl("六张实地试盘（LC01–LC06，标准交付不强求最短）", INK, 18))
	var cart_st: Dictionary = CartScript.ensure_cart_state(book)
	for b in CartScript.BOARDS:
		var bid: String = str(b.id)
		var verified: bool = cart_st.verified_boards.has(bid)
		right_box.add_child(_btn(
			"%s %s（最少%d吹）%s" % [bid, str(b.name), int(b.expected_min_blows), " ✓已验" if verified else ""],
			GOLD if bid == fc_board_id else (MINT if verified else PAPER),
			INK,
			func():
				fc_edit_mode = false
				_load_cart_board(bid)
				SfxScript.play("click")
				_refresh()
		, Vector2(360, 52), 15))

	right_box.add_child(_btn("核对最少吹数与最短路长（双目标精确求解）", MINT, INK, func():
		var res: Dictionary = CartScript.analyze_board(fc_blocks, CartScript.START_CELL, 0)
		if not bool(res.solvable):
			fc_feedback = "整张盘目前无解！检查是否拿掉了让花车停在低窗/小铃的关键挡木。"
			SfxScript.play("chime_hint")
		else:
			fc_feedback = "可通！最少吹数 = %d 吹（共 %d 条，路长 %s 格）；最短总路长 = %d 格（需 %d 吹）。" % [
				int(res.min_blows), res.min_blow_routes.size(), str(res.min_blow_lengths),
				int(res.min_steps), int(res.min_steps_blows)
			]
			SfxScript.play("chime_ok")
		_set_status(fc_feedback)
		_refresh()
	, Vector2(360, 52), 15))

	if fc_is_custom_edited:
		right_box.add_child(_btn("保存当前自造滑道（共 %d 张已存）" % cart_st.get("custom_boards", []).size(), GOLD, INK, func():
			var rec_c: Dictionary = CartScript.save_custom_board(book, "自造滑道（源自 %s）" % fc_board_id, fc_blocks, fc_blows, fc_steps)
			book.save()
			fc_feedback = "已保存自造滑道 %s（%s）。" % [str(rec_c.id), ("可通，最少 %d 吹" % int(rec_c.min_blows)) if bool(rec_c.solvable) else "目前无解，可作找错题"]
			SfxScript.play("bookmark")
			_set_status(fc_feedback)
			_refresh()
		, Vector2(360, 52), 15))

	right_box.add_child(_btn("直接端花盘送花（不玩滑道也推进故事）", PAPER, INK, func():
		var fb: Dictionary = CartScript.deliver_by_hand_fallback(book, fc_board_id)
		book.save()
		fc_feedback = str(fb.message)
		SfxScript.play("click")
		_set_status(fc_feedback)
		_refresh()
	, Vector2(360, 52), 15))

	right_box.add_child(_lbl("现场回音：" + fc_feedback, SEA, 16))

# ========== Tab 1: 03C 野外灵兽寻踪与协同冒险 ==========
func _build_tab_wild_tracking():
	var st: Dictionary = WildScript.ensure_tracking_state(book)
	var waiting: bool = bool(st.get("wait_calmly_mode", false))

	left_box.add_child(_lbl("03C 六只命名野外访客（零抽卡 · 零关笼）", INK, 18))
	left_box.add_child(_btn("潜行姿态：%s（点切换）" % ["我在这里等（访客主动靠近）" if waiting else "普通行走（快跑会惊退到第二落点）"], MINT if waiting else PAPER, INK, func():
		st["wait_calmly_mode"] = not waiting
		var ap: Dictionary = WildScript.evaluate_approach(book, wt_selected_id, 1.5, bool(st.wait_calmly_mode))
		book.save()
		wt_feedback = str(ap.message)
		SfxScript.play("click")
		_refresh()
	, Vector2(280, 52), 15))

	for v in WildScript.WILD_VISITORS:
		var vid: String = str(v.id)
		var vrec: Dictionary = WildScript.ensure_visitor_record(book, vid)
		var tag: String = "已进化·" + str(v.evolved_form) if bool(vrec.evolved) else ("已相识" if bool(vrec.acquainted) else "待寻踪")
		left_box.add_child(_btn(
			"%s %s·%s [%s]" % [vid, str(v.species), str(v.name), tag],
			GOLD if vid == wt_selected_id else (MINT if bool(vrec.acquainted) else PAPER),
			INK,
			func():
				wt_selected_id = vid
				wt_feedback = "来到%s：%s" % [str(v.location_name), str(v.clue)]
				SfxScript.play("click")
				_refresh()
		, Vector2(280, 52), 16))

	var meta: Dictionary = WildScript.get_visitor(wt_selected_id)
	var rec: Dictionary = WildScript.ensure_visitor_record(book, wt_selected_id)
	right_box.add_child(_lbl("%s %s · %s（对应第二部 %s）" % [str(meta.id), str(meta.species), str(meta.name), str(meta.part2_ec_id)], INK, 19))
	right_box.add_child(_lbl("现场线索（%s）：%s" % [str(meta.location_name), str(meta.clue)], INK, 16))
	right_box.add_child(_lbl("无灵兽公用器械兜底：%s" % str(meta.public_tool), SEA, 15))

	if not bool(rec.acquainted):
		right_box.add_child(_lbl("相识后约定方式（可随时更改，拒绝零惩罚）：", SEA, 15))
		var ag_row := HBoxContainer.new()
		ag_row.add_theme_constant_override("separation", 16)
		for apair in [["visit", "约定来访"], ["later", "改日再约"], ["decline", "仅留足迹"]]:
			var ak: String = str(apair[0])
			ag_row.add_child(_btn(str(apair[1]), GOLD if wt_invite_agreement == ak else PAPER, INK, func():
				wt_invite_agreement = ak
				SfxScript.play("click")
				_refresh()
			, Vector2(108, 52), 15))
		right_box.add_child(ag_row)
		right_box.add_child(_lbl("布置邀请：%s" % str(meta.prompt), SEA, 16))
		var opts: Array = meta.options
		for i in opts.size():
			var oi: int = i
			right_box.add_child(_btn(str(opts[oi]), PAPER, INK, func():
				var res: Dictionary = WildScript.attempt_invitation(book, wt_selected_id, oi, wt_invite_agreement)
				book.save()
				wt_feedback = str(res.message)
				SfxScript.play("chime_ok" if bool(res.passed) else "chime_hint")
				_set_status(wt_feedback)
				_refresh()
			, Vector2(360, 52), 15))
	else:
		right_box.add_child(_lbl("三页演进：第一页足迹✓ · 第二页实质合作 %d/2 · 第三页居民试用 %s" % [
			rec.collab_tags.size(), "✓" if bool(rec.page3_resident_trial) else "待验收"
		], SEA, 16))
		right_box.add_child(_btn("第二页合作 ①：%s" % str(meta.collab_1), MINT if "c1" in rec.collab_tags else PAPER, INK, func():
			var r: Dictionary = WildScript.record_collaboration(book, wt_selected_id, "c1")
			book.save()
			wt_feedback = str(r.message)
			SfxScript.play("chime_ok" if bool(r.ok) else "click")
			_refresh()
		, Vector2(360, 52), 15))
		right_box.add_child(_btn("第二页合作 ②：%s" % str(meta.collab_2), MINT if "c2" in rec.collab_tags else PAPER, INK, func():
			var r: Dictionary = WildScript.record_collaboration(book, wt_selected_id, "c2")
			book.save()
			wt_feedback = str(r.message)
			SfxScript.play("chime_ok" if bool(r.ok) else "click")
			_refresh()
		, Vector2(360, 52), 15))
		right_box.add_child(_btn("第三页独立居民试用：%s" % str(meta.resident_tester), GOLD if bool(rec.evolved) else PAPER, INK, func():
			var r: Dictionary = WildScript.record_resident_trial(book, wt_selected_id)
			book.save()
			wt_feedback = str(r.message)
			SfxScript.play("beacon_ignite" if bool(r.ok) else "chime_hint")
			_refresh()
		, Vector2(360, 52), 15))
		if bool(rec.evolved):
			var next_app: String = "base" if str(rec.appearance) == "evolved" else "evolved"
			right_box.add_child(_btn("切换外形（当前:%s · 模式:%s）" % [str(rec.appearance), str(rec.work_mode)], SEA, PAPER, func():
				var modes: Array = meta.work_modes
				var nxt_m: int = (modes.find(str(rec.work_mode)) + 1) % maxi(1, modes.size())
				WildScript.toggle_appearance_and_mode(book, wt_selected_id, next_app, nxt_m)
				book.save()
				SfxScript.play("click")
				_refresh()
			, Vector2(340, 52), 15))
		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 16)
		act_row.add_child(_btn("升格并入第二部 %s" % str(meta.part2_ec_id), GOLD, INK, func():
			var pr: Dictionary = WildScript.promote_to_part2_squad(book, wt_selected_id)
			book.save()
			wt_feedback = str(pr.message)
			SfxScript.play("chime_ok" if bool(pr.ok) else "chime_hint")
			_refresh()
		, Vector2(180, 52), 15))
		act_row.add_child(_btn("解除约定（留图鉴）", SLATE, INK, func():
			var rl: Dictionary = WildScript.release_agreement(book, wt_selected_id)
			book.save()
			wt_feedback = str(rl.message)
			SfxScript.play("click")
			_refresh()
		, Vector2(160, 52), 15))
		right_box.add_child(act_row)

	right_box.add_child(_lbl("寻踪笔记：" + wt_feedback, INK, 15))

# ========== Tab 2: 02D 世界偶遇与长期后果 ==========
func _build_tab_encounters():
	var wi: Dictionary = WorldScript.ensure_world_state(book)
	var enc: Dictionary = wi.encounters
	enc_facility = str(enc.get("active_facility", "balancer"))

	left_box.add_child(_lbl("02D 十二件长期后果偶遇（零离线扣款 · 零刷经验）", INK, 18))
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 16)
	for pair in [["balancer", "匀风轮"], ["emergency_bag", "应急袋"], ["mobile_stall", "移动摊"], ["rain_locker", "雨棚柜"]]:
		var fkey: String = pair[0]
		var fb := _btn(pair[1], GOLD if enc_facility == fkey else PAPER, INK, func():
			enc["active_facility"] = fkey
			book.save()
			SfxScript.play("click")
			_refresh()
		, Vector2(76, 52), 14)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frow.add_child(fb)
	left_box.add_child(frow)

	left_box.add_child(_btn("★ 模拟抵达抽一签（3/2/1 签重 + 三连未中保底）", MINT, INK, func():
		var dr: Dictionary = WorldScript.draw_encounter(book, "", [enc_facility], ["Q05", "Q07", "Q08"])
		book.save()
		if bool(dr.quiet_walk):
			enc_feedback = str(dr.message)
		else:
			enc_selected_id = str(dr.drawn.id)
			var how: String = "三连未中保底触发" if bool(dr.via_pity) else ("抽中第 %d / %d 签" % [int(dr.slot), int(dr.total_tickets)])
			enc_feedback = "%s → 遇见 %s《%s》！" % [how, enc_selected_id, str(dr.drawn.name)]
		SfxScript.play("paper_boat")
		_set_status(enc_feedback)
		_refresh()
	, Vector2(280, 52), 15))

	for q in WorldScript.ENCOUNTERS:
		var qid: String = str(q.id)
		var hrec: Dictionary = enc.history.get(qid, {})
		var st_tag: String = "已解决" if bool(hrec.get("resolved", false)) else ("暂跳过" if bool(hrec.get("skipped_quietly", false)) else "未遇")
		left_box.add_child(_btn(
			"%s %s [%s]" % [qid, str(q.name), st_tag],
			GOLD if qid == enc_selected_id else (MINT if bool(hrec.get("resolved", false)) else PAPER),
			INK,
			func():
				enc_selected_id = qid
				SfxScript.play("click")
				_refresh()
		, Vector2(280, 52), 15))

	var qm: Dictionary = WorldScript.get_encounter(enc_selected_id)
	var stall_lbl: String = "钟市端" if str(enc.get("mobile_stall_last_end", "flower_cart")) == "bell_market" else "花车端"
	right_box.add_child(_lbl("%s · %s" % [str(qm.id), str(qm.name)], INK, 19))
	right_box.add_child(_lbl("第一眼现场：%s" % str(qm.first_sight), INK, 16))
	right_box.add_child(_lbl("移动摊上次真实结束端记录：%s（下次自动换另一端先叫号）" % stall_lbl, SEA, 15))

	right_box.add_child(_btn("方案 A：%s" % str(qm.decision_a), GOLD, INK, func():
		var r: Dictionary = WorldScript.resolve_encounter(book, enc_selected_id, "A")
		book.save()
		enc_feedback = str(r.aftermath)
		SfxScript.play("chime_ok")
		_set_status(enc_feedback)
		_refresh()
	, Vector2(360, 54), 15))
	right_box.add_child(_btn("方案 B：%s" % str(qm.decision_b), MINT, INK, func():
		var r: Dictionary = WorldScript.resolve_encounter(book, enc_selected_id, "B")
		book.save()
		enc_feedback = str(r.aftermath)
		SfxScript.play("chime_ok")
		_set_status(enc_feedback)
		_refresh()
	, Vector2(360, 54), 15))
	right_box.add_child(_btn("这次不去（安静略过，绝无负面后果）", SLATE, INK, func():
		var r: Dictionary = WorldScript.resolve_encounter(book, enc_selected_id, "skip_this_time")
		book.save()
		enc_feedback = str(r.message)
		SfxScript.play("click")
		_refresh()
	, Vector2(340, 52), 15))

	right_box.add_child(_lbl("长期后果记录：" + enc_feedback, SEA, 16))

# ========== Tab 3: 01B 主角的八次长大与 3D 体态 ==========
func _build_tab_growth():
	var wi: Dictionary = WorldScript.ensure_world_state(book)
	var g: Dictionary = wi.growth_01b
	var cur_body: String = str(book.profile().get("body_stage", "child"))

	left_box.add_child(_lbl("01B 三种 3D 主角体态（由孩子自由决定，不与年龄/学力挂钩）", INK, 18))
	for bkey in ["child", "preteen", "teen"]:
		var bk: String = bkey
		var bmeta: Dictionary = WorldScript.BODY_SCALES[bk]
		left_box.add_child(_btn(
			"%s%s" % [str(bmeta.label), " ★当前" if bk == cur_body else ""],
			GOLD if bk == cur_body else PAPER, INK,
			func():
				var r: Dictionary = WorldScript.set_body_stage(book, bk)
				book.save()
				hero_scale_changed.emit(bk)
				gr_feedback = "已切换为 %s（3D 主角与草甸木尺已同步；水位蓝线恒为 %dcm，与身高木叶 %s 分列）！" % [
					str(bmeta.label), int(r.water_blue_mark_cm), str(r.height_leaf_notches)
				]
				SfxScript.play("chime_ok")
				_set_status(gr_feedback)
				_refresh()
		, Vector2(280, 52), 16))

	left_box.add_child(_lbl("今天想做什么（零性格评分，随时抽掉）", SEA, 17))
	var cur_bm: String = str(g.get("home_bookmark", "none"))
	var bm_keys := ["none", "try_alone", "hear_guide", "with_buddy", "quiet_walk"]
	var nxt_bm: String = bm_keys[(bm_keys.find(cur_bm) + 1) % bm_keys.size()]
	left_box.add_child(_btn("主页书签：%s（点切换）" % str(WorldScript.HOME_BOOKMARKS[cur_bm]), PAPER, INK, func():
		WorldScript.set_home_bookmark(book, nxt_bm)
		book.save()
		SfxScript.play("click")
		_refresh()
	, Vector2(280, 52), 15))

	left_box.add_child(_lbl("终章后双人生路线（随时在树下交接板互换，纪念物全保留）", SEA, 17))
	var cur_rt: String = str(g.get("life_route", "roam"))
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 16)
	for rk in ["roam", "academy"]:
		var rkey: String = rk
		var rbtn := _btn(str(WorldScript.LIFE_ROUTES[rkey].name), GOLD if rkey == cur_rt else PAPER, INK, func():
			var sw: Dictionary = WorldScript.switch_life_route(book, rkey)
			book.save()
			gr_feedback = "已切至%s：%s（全部纪念物 %d 件保留）" % [str(WorldScript.LIFE_ROUTES[rkey].name), str(WorldScript.LIFE_ROUTES[rkey].desc), sw.mementos.size()]
			SfxScript.play("paper_boat")
			_refresh()
		, Vector2(130, 52), 16)
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rrow.add_child(rbtn)
	left_box.add_child(rrow)

	# 右侧：八次长大门框年表 + 「木板借不借」四向分支
	right_box.add_child(_lbl("树屋门框刻痕（水位蓝线 %dcm ｜ 身高木叶 %s）" % [int(g.water_blue_mark_cm), str(g.height_leaf_notches)], INK, 18))
	var unlocked: Array = g.get("unlocked_stages", ["G01"])
	for stg in WorldScript.GROWTH_STAGES:
		var sid: String = str(stg.id)
		var done: bool = sid in unlocked
		var earned: bool = done or WorldScript.is_growth_stage_earned(book, sid)
		var st_tag: String = " ✓已刻痕" if done else (" ★可刻痕" if earned else "（预告）")
		right_box.add_child(_btn(
			"%s %s（%s）%s — %s" % [sid, str(stg.title), str(stg.milestone), st_tag, str(stg.first_deed)],
			MINT if done else (GOLD if earned else PAPER), INK,
			func():
				gr_selected_stage = sid
				var ul: Dictionary = WorldScript.unlock_growth_stage(book, sid, true)
				if bool(ul.ok):
					book.save()
					gr_feedback = "门框留痕已登记：%s" % str(stg.trace)
					SfxScript.play("bookmark")
				else:
					gr_feedback = "尚未抵达里程碑 %s（预告留痕：%s），推进冒险后再来门框刻痕！" % [str(stg.milestone), str(stg.trace)]
					SfxScript.play("click")
				_refresh()
		, Vector2(360, 52), 14))

	right_box.add_child(_lbl("河狸来借家园练习板（不碰 A03 公桥板，四选一绝不贴负面标签）", SEA, 17))
	var cur_pl: String = str(g.get("plank_choice", "undecided"))
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 16)
	for pk in ["lend", "schedule_swap", "keep_for_now", "undecided"]:
		var pkey: String = pk
		var pb := _btn(str(WorldScript.PLANK_CHOICES[pkey].label), GOLD if pkey == cur_pl else PAPER, INK, func():
			var pr: Dictionary = WorldScript.choose_plank_borrow(book, pkey)
			book.save()
			gr_feedback = str(pr.note)
			SfxScript.play("click")
			_refresh()
		, Vector2(84, 52), 14)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prow.add_child(pb)
	right_box.add_child(prow)

	right_box.add_child(_lbl("门框记录：" + gr_feedback, INK, 15))
