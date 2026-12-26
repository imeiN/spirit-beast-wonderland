extends Control
class_name HomesteadWellController
# 第四阶段 A：旧风井吞风匣 (05C) + 家园 6×5 屋子与四本账 (04A) + 五伙伴双线成长与分歧短戏 (03D/03E)。
# 严守契约 25：全部按钮与布局容器 separation >= 16pt、即时落盘、零泄题高亮、完整 HO01-HO05 与外形/来客槽切换。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const WellScript = preload("res://scripts/core/wind_well_engine.gd")
const HomeScript = preload("res://scripts/core/homestead_ledger_engine.gd")
const CompScript = preload("res://scripts/core/companion_growth_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")
const SLATE = Color("d8e3dc")

const TAB_TITLES := ["旧风井吞风匣", "家园与四本账", "伙伴双线成长", "伙伴分歧短戏"]
const SWITCH_RULE_PRESETS := ["天气变逆风时先切驻点核对", "盲测或陌生场合先关自动摆工具", "两人意见不同时先借公用器械"]

signal closed()

var book = null
var active_tab: int = 0
var built: bool = false

# Tab 0 (05C) 状态
var well_feedback: String = "从 Z01 南井口出发，亲自试过机关、点亮东西双风印后再进北门 Z08 吞风匣！"

# Tab 1 (04A) 状态
var room_crates: Array = [Vector2i(3, 1), Vector2i(3, 0), Vector2i(1, 0)]
var active_slot: String = "normal" # normal | guest
var home_feedback: String = "点按 6×5 地板空格可增减箱子：试着只挪开甲4 恢复门口到甲3 的通路！"

# Tab 2 (03D) 状态
var sel_comp: String = "firefly"
var comp_feedback: String = "五只常驻伙伴各有「前探」与「驻点」两条路线，可随时免费切换外形与工作方式！"

# Tab 3 (03E) 状态
var sel_wish: String = "LY01"
var wish_feedback: String = "先看懂伙伴在护着什么，再让伙伴亲眼看见别人为什么需要帮忙（零忠诚分）。"

var tab_buttons: Array = []
var left_box: VBoxContainer
var right_box: VBoxContainer
var status_lbl: Label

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
		s.set_border_width_all(2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(116, 52), font_sz: int = 15) -> Button:
	var b := Button.new()
	b.text = caption
	b.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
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
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.add_theme_font_override("font", UiFontScript.get_font())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _hbox() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	return h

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

	var top_bar := _hbox()
	outer.add_child(top_bar)

	for i in TAB_TITLES.size():
		var idx: int = i
		var tb := _btn(TAB_TITLES[idx], SEA, PAPER, func(): switch_tab(idx), Vector2(150, 52), 18)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(tb)
		tab_buttons.append(tb)

	top_bar.add_child(_btn("返回群岛", INK, GOLD, close_panel, Vector2(118, 52), 18))

	var split := _hbox()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(split)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lscroll.size_flags_stretch_ratio = 0.46
	split.add_child(lscroll)

	left_box = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 16)
	lscroll.add_child(left_box)

	var rpanel := PanelContainer.new()
	rpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rpanel.size_flags_stretch_ratio = 0.54
	rpanel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(rpanel)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rpanel.add_child(rscroll)

	right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 16)
	rscroll.add_child(right_box)

	status_lbl = _lbl("第四阶段深度玩法 · 05C 旧风井 / 04A 家园四本账 / 03D-E 伙伴深度羁绊", SEA, 16)
	outer.add_child(status_lbl)

func open_panel(book_ref, tab_idx: int = 0):
	_ensure_built()
	book = book_ref
	visible = true
	switch_tab(clampi(tab_idx, 0, TAB_TITLES.size() - 1))

func close_panel():
	visible = false
	SfxScript.play("click")
	closed.emit()

func switch_tab(tab_idx: int):
	active_tab = clampi(tab_idx, 0, TAB_TITLES.size() - 1)
	SfxScript.play("click")
	var tab_notes := [
		"05C 旧风井与吞风匣 · 9 室检修层图论推演（10步/12步）与三段风量首领",
		"04A 家园建设与四本账 · 6×5 屋子通路校验（平时/来客）、集市退货与 12 筹公共工程",
		"03D 五只伙伴双线成长 · 前探与驻点、原外形自由切换与换办法短条",
		"03E 伙伴想先做的事 · LY01–LY05 分歧协商与全部 5 组隔工位实物交接"
	]
	_set_status(tab_notes[active_tab])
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
		0: _build_tab_wind_well()
		1: _build_tab_homestead()
		2: _build_tab_companion_routes()
		3: _build_tab_companion_wishes()

# ========== Tab 0: 05C 旧风井与吞风匣 ==========
func _build_tab_wind_well():
	var st: Dictionary = WellScript.ensure_well_state(book)
	var cur: String = str(st.current_room)
	var tools: Array = st.tools
	var w_seal: bool = "west_seal" in tools
	var e_seal: bool = "east_seal" in tools
	var ladder: bool = bool(st.south_ladder_down)
	var slides: bool = bool(st.slides_open)
	var nbs: Array = WellScript.get_neighbors(cur, ladder, w_seal, e_seal, slides)

	left_box.add_child(_lbl("05C 九室检修层地图（北排无横向门 · 当前 %s · %d 步）" % [cur, int(st.steps)], INK, 18))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	left_box.add_child(grid)

	for rid in WellScript.GRID_ORDER:
		var r_key: String = rid
		var rmeta: Dictionary = WellScript.ROOMS[r_key]
		var is_cur: bool = r_key == cur
		var can_go: bool = r_key in nbs
		var done: bool = str(rmeta.tool) in tools
		var tag: String = "★所在" if is_cur else ("✓已过" if done else ("→可走" if can_go else "○"))
		var bg: Color = CORAL if is_cur else (MINT if can_go else (GOLD if done else PAPER))
		var fg: Color = PAPER if is_cur else INK
		var rb := _btn("%s %s\n%s" % [r_key, str(rmeta.name), tag], bg, fg, func():
			if r_key == cur:
				return
			var mv: Dictionary = WellScript.move_to_room(book, r_key)
			book.save()
			well_feedback = str(mv.message)
			SfxScript.play("valve" if bool(mv.ok) else "chime_hint")
			_set_status(well_feedback)
			_refresh()
		, Vector2(104, 64), 14)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(rb)

	left_box.add_child(_lbl("状态：南梯 %s · 西印 %s · 东印 %s · 滑道 %s" % [
		"已放" if ladder else "未放", "✓" if w_seal else "○", "✓" if e_seal else "○", "开(10步)" if slides else "闭(12步)"
	], SEA, 15))

	var mrow := _hbox()
	var b_r1 := _btn("重置:常规(10步)", PAPER, INK, func():
		WellScript.reset_run(book, true)
		book.save()
		well_feedback = "已重置到 Z01（滑道开放模式，理论最短 10 步）。"
		_refresh()
	, Vector2(120, 52), 14)
	b_r1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(b_r1)
	var b_r2 := _btn("重置:闭滑道(12步)", PAPER, INK, func():
		WellScript.reset_run(book, false)
		book.save()
		well_feedback = "已开启返场挑战：两条滑道全关闭（理论最短 12 步）。"
		_refresh()
	, Vector2(120, 52), 14)
	b_r2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(b_r2)
	left_box.add_child(mrow)

	left_box.add_child(_btn("BFS 验证理论最短步数（滑道开=10 / 全闭=12）", MINT, INK, func():
		var s_open: Dictionary = WellScript.solve_min_steps(true)
		var s_closed: Dictionary = WellScript.solve_min_steps(false)
		well_feedback = "精确 BFS 证明：滑道开放最少 %d 步；滑道全闭最少 %d 步！" % [int(s_open.min_steps), int(s_closed.min_steps)]
		SfxScript.play("chime_ok")
		_set_status(well_feedback)
		_refresh()
	, Vector2(280, 52), 15))

	# 右侧：当前房间机关（零泄题配色：全部选项统一 PAPER，仅通关后标 MINT）
	var cmeta: Dictionary = WellScript.ROOMS[cur]
	var room_done: bool = str(cmeta.tool) in tools
	right_box.add_child(_lbl("当前室：%s %s" % [cur, str(cmeta.name)], INK, 19))
	if cur != "Z08":
		right_box.add_child(_lbl(str(cmeta.prompt), INK, 16))
		var opts: Array = cmeta.options
		for i in opts.size():
			var oi: int = i
			var opt_bg := MINT if (room_done and oi == int(cmeta.correct)) else PAPER
			right_box.add_child(_btn(str(opts[oi]), opt_bg, INK, func():
				var r: Dictionary = WellScript.attempt_room_action(book, cur, oi)
				book.save()
				well_feedback = str(r.message)
				SfxScript.play("chime_ok" if bool(r.ok) else "chime_hint")
				_set_status(well_feedback)
				_refresh()
			, Vector2(300, 52), 15))

	# Z08 吞风匣：桌面只读剖面演练与实井双风印门控分离
	var seals_ready: bool = w_seal and e_seal
	var boss_cleared: bool = int(st.get("boss_stage", 1)) >= 4
	right_box.add_child(_lbl("Z08 吞风匣三段推演（%s）" % ("双风印已齐 · 可实井定案" if seals_ready else "先点亮西/东双风印再实井定案"), SEA, 17))
	right_box.add_child(_btn("桌面模拟 ①：反卷两拍（先走圆再挡）", PAPER, INK, func():
		var r1: Dictionary = WellScript.check_boss_stage1("circle_then_guard")
		well_feedback = str(r1.message)
		SfxScript.play("chime_ok")
		_refresh()
	, Vector2(300, 52), 15))
	right_box.add_child(_btn("桌面模拟 ②：风量账 5,2,4 / 3,4,3 → 存 [2,0,0]", PAPER, INK, func():
		var r2: Dictionary = WellScript.verify_wind_bag_schedule([5, 2, 4], [3, 4, 3], [2, 0, 0])
		well_feedback = str(r2.message)
		SfxScript.play("chime_ok" if bool(r2.ok) else "chime_hint")
		_refresh()
	, Vector2(300, 52), 15))
	right_box.add_child(_btn("桌面模拟 ③：4,2,5 对 3,4,3 前两拍缺风反证", PAPER, INK, func():
		var r3: Dictionary = WellScript.verify_wind_bag_schedule([4, 2, 5], [3, 4, 3], [1, 0, 0])
		well_feedback = str(r3.message)
		SfxScript.play("chime_hint")
		_refresh()
	, Vector2(300, 52), 15))

	var s3row := _hbox()
	var b_s3 := _btn("实井定案：征得同意改 3,3,4", GOLD if seals_ready else SLATE, INK, func():
		var r3b: Dictionary = WellScript.check_stage3_resolution(book, "defer_station2", true)
		book.save()
		well_feedback = str(r3b.message)
		SfxScript.play("beacon_ignite" if bool(r3b.ok) else "chime_hint")
		_refresh()
	, Vector2(150, 52), 14)
	b_s3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s3row.add_child(b_s3)
	var b_dev := _btn("选装：匀风轮 / 应急袋", SEA if boss_cleared else SLATE, PAPER if boss_cleared else INK, func():
		var cur_d: String = str(st.get("chosen_device", ""))
		var nxt_d: String = "emergency_bag" if cur_d == "balancer" else "balancer"
		var rd: Dictionary = WellScript.choose_windmill_device(book, nxt_d)
		book.save()
		well_feedback = str(rd.message)
		SfxScript.play("click" if bool(rd.ok) else "chime_hint")
		_refresh()
	, Vector2(150, 52), 14)
	b_dev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s3row.add_child(b_dev)
	right_box.add_child(s3row)
	right_box.add_child(_lbl("井下记录：" + well_feedback, INK, 15))

# ========== Tab 1: 04A 家园 6×5 屋子通路与四本账 ==========
func _build_tab_homestead():
	var chk: Dictionary = HomeScript.check_room_reachability(room_crates)
	var vmap: Dictionary = chk.visited_map
	left_box.add_child(_lbl("04A 6×5 屋子通路试摆（丙5/丁5 门必留空 · %s）" % ("✓全畅通" if bool(chk.all_reachable) else "当前有隔断"), INK, 17))

	var grid := GridContainer.new()
	grid.columns = HomeScript.COLS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	left_box.add_child(grid)

	for r in HomeScript.ROWS:
		for c in HomeScript.COLS:
			var rc := Vector2i(r, c)
			var cname: String = HomeScript.cell_label(rc)
			var txt := "%s\n%s" % [cname, "·" if vmap.has(rc) else "隔"]
			var bg: Color = Color("e3efe6") if vmap.has(rc) else PAPER
			var fg: Color = INK
			if rc in HomeScript.DOORS:
				txt = "%s\n门" % cname
				bg = SEA
				fg = PAPER
			elif rc in HomeScript.PRESET_TABLE_CELLS:
				txt = "%s\n桌" % cname
				bg = INK
				fg = GOLD
			elif rc in HomeScript.PRESET_SHELF_CELLS:
				txt = "%s\n架" % cname
				bg = INK
				fg = MINT
			elif rc in room_crates:
				txt = "%s\n■箱" % cname
				bg = CORAL
				fg = PAPER
			elif rc == HomeScript.PRESET_USE_CELLS.table_west or rc == HomeScript.PRESET_USE_CELLS.table_east or rc == HomeScript.PRESET_USE_CELLS.shelf_access:
				txt = "%s\n%s用" % [cname, "✓" if vmap.has(rc) else "!"]
				bg = MINT if vmap.has(rc) else GOLD
			var cb := _btn(txt, bg, fg, func():
				if rc in HomeScript.DOORS or rc in HomeScript.PRESET_TABLE_CELLS or rc in HomeScript.PRESET_SHELF_CELLS:
					return
				if rc in room_crates:
					room_crates.erase(rc)
				else:
					room_crates.append(rc)
				var nchk: Dictionary = HomeScript.check_room_reachability(room_crates)
				home_feedback = str(nchk.message)
				SfxScript.play("chime_ok" if bool(nchk.all_reachable) else "chime_hint")
				_set_status(home_feedback)
				_refresh()
			, Vector2(54, 52), 13)
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(cb)

	var slot_row := _hbox()
	for sp in [["normal", "切至「平时」槽"], ["guest", "切至「来客」槽"]]:
		var sk: String = sp[0]
		var bs := _btn(sp[1], GOLD if active_slot == sk else PAPER, INK, func():
			active_slot = sk
			home_feedback = "当前编辑布局槽：「%s」（平时与来客两套布局独立保存）。" % ("平时" if sk == "normal" else "来客")
			_refresh()
		, Vector2(120, 52), 14)
		bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_row.add_child(bs)
	left_box.add_child(slot_row)

	var lrow := _hbox()
	var b_s1 := _btn("启用为「%s」布局" % ("平时" if active_slot == "normal" else "来客"), GOLD, INK, func():
		var sr: Dictionary = HomeScript.save_layout(book, active_slot, room_crates, false)
		book.save()
		home_feedback = "已启用为「%s」布局！" % ("平时" if active_slot == "normal" else "来客") if bool(sr.ok) else str(sr.check.message)
		SfxScript.play("chime_ok" if bool(sr.ok) else "chime_hint")
		_refresh()
	, Vector2(140, 52), 14)
	b_s1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lrow.add_child(b_s1)
	var b_s2 := _btn("仅存为「只作模型」", SLATE, INK, func():
		HomeScript.save_layout(book, active_slot, room_crates, true)
		book.save()
		home_feedback = "已存为「只作模型」，绝不替换当前可用房间。"
		SfxScript.play("bookmark")
		_refresh()
	, Vector2(140, 52), 14)
	b_s2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lrow.add_child(b_s2)
	left_box.add_child(lrow)

	# 右侧：四本独立账本 + 第一场集市（含损坏退货） + 12 筹公共灯具
	var led: Dictionary = HomeScript.summarize_four_ledgers(book)
	right_box.add_child(_lbl("四本独立账本（零房产评分 · 绝不跨账互转）", INK, 18))
	right_box.add_child(_lbl("① 个人橡果：%d（首章主线 318 - 家具全套 240 = 余 78）｜ ② 个人星尘：%d（5 枚换 1 纹样）" % [
		int(led.personal_acorns), int(led.personal_stardust)
	], SEA, 15))
	right_box.add_child(_lbl("③ 工程借物清单（%d 项，无真实债务）：归还 / 仍占用 / 临时替代分列记录。" % led.engineering_loans.size(), INK, 15))

	right_box.add_child(_lbl("④ 当场试算 A：第一场集市（为何钱箱看起来有 36？）", INK, 17))
	var mkt_row := _hbox()
	var bm1 := _btn("售4盒(利8/退押32)", MINT, INK, func():
		home_feedback = str(HomeScript.simulate_first_market(0, false).message)
		SfxScript.play("chime_ok")
		_refresh()
	, Vector2(120, 52), 13)
	bm1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mkt_row.add_child(bm1)
	var bm2 := _btn("完好退1盒(现27/利6)", PAPER, INK, func():
		home_feedback = str(HomeScript.simulate_first_market(1, false).message)
		SfxScript.play("click")
		_refresh()
	, Vector2(120, 52), 13)
	bm2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mkt_row.add_child(bm2)
	var bm3 := _btn("损坏退1盒(须给新条件)", CORAL, PAPER, func():
		home_feedback = str(HomeScript.simulate_first_market(1, true).message)
		SfxScript.play("chime_hint")
		_refresh()
	, Vector2(120, 52), 13)
	bm3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mkt_row.add_child(bm3)
	right_box.add_child(mkt_row)

	right_box.add_child(_lbl("④ 当场试算 B：12 筹公共灯具（普通 3 / 宽灯 5 / 移动 2）", INK, 17))
	var pub_row := _hbox()
	var bp1 := _btn("方案甲(2普1宽=11)", PAPER, INK, func():
		home_feedback = str(HomeScript.evaluate_public_lighting(2, 1, 0).message)
		SfxScript.play("chime_ok")
		_refresh()
	, Vector2(104, 52), 13)
	bp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pub_row.add_child(bp1)
	var bp2 := _btn("方案乙(3普1移=11)", PAPER, INK, func():
		home_feedback = str(HomeScript.evaluate_public_lighting(3, 0, 1).message)
		SfxScript.play("chime_ok")
		_refresh()
	, Vector2(104, 52), 13)
	bp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pub_row.add_child(bp2)
	var bp3 := _btn("全要(13>12无解)", CORAL, PAPER, func():
		home_feedback = str(HomeScript.evaluate_public_lighting(2, 1, 1).message)
		SfxScript.play("chime_hint")
		_refresh()
	, Vector2(104, 52), 13)
	bp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pub_row.add_child(bp3)
	right_box.add_child(pub_row)
	right_box.add_child(_lbl("账本核对：" + home_feedback, SEA, 15))

# ========== Tab 2: 03D 五只伙伴双线成长 ==========
func _build_tab_companion_routes():
	left_box.add_child(_lbl("03D 五只常驻伙伴双工作路线（前探 / 驻点，免费切换）", INK, 18))
	for c in CompScript.COMPANIONS:
		var cid: String = str(c.id)
		var rec: Dictionary = CompScript.ensure_route_rec(book, cid)
		var lrn: Array = rec.get("learned", [])
		var badge: String = "双线齐" if lrn.size() >= 2 else ("已学 %d/2" % lrn.size())
		left_box.add_child(_btn(
			"%s · %s [%s]" % [str(c.name), str(c.bond_look), badge],
			GOLD if cid == sel_comp else (MINT if not lrn.is_empty() else PAPER),
			INK,
			func():
				sel_comp = cid
				SfxScript.play("click")
				_refresh()
		, Vector2(260, 52), 16))

	var meta: Dictionary = CompScript.get_companion(sel_comp)
	var rec: Dictionary = CompScript.ensure_route_rec(book, sel_comp)
	var lrn: Array = rec.get("learned", [])
	var cur_app: String = str(rec.get("appearance", "base"))
	var cur_rule: String = str(rec.get("switch_rule", ""))
	right_box.add_child(_lbl("%s · 当前外形「%s」" % [str(meta.name), "原外形" if cur_app == "base" else str(meta.bond_look)], INK, 19))
	right_box.add_child(_lbl("它在意的事：%s｜无伙伴公用器械：%s" % [str(meta.cares_about), str(meta.public_tool)], SEA, 15))
	right_box.add_child(_lbl("两条路线共同反例警示：%s" % str(meta.counterexample), CORAL, 15))
	right_box.add_child(_lbl("03C 野生访客协作：%s" % str(meta.visitor_pair), INK, 15))

	right_box.add_child(_lbl("前探路线：%s" % str(meta.scout), INK, 15))
	right_box.add_child(_btn("★ 排练「跟着主角前探」路线", MINT if "scout" in lrn else GOLD, INK, func():
		var r: Dictionary = CompScript.complete_work_route(book, sel_comp, "scout", sel_comp + "_TRIAL_SCOUT")
		book.save()
		comp_feedback = str(r.message)
		SfxScript.play("chime_ok" if bool(r.ok) else "click")
		_set_status(comp_feedback)
		_refresh()
	, Vector2(280, 52), 16))

	right_box.add_child(_lbl("驻点路线：%s" % str(meta.station), INK, 15))
	right_box.add_child(_btn("★ 排练「留在工位驻点」路线", MINT if "station" in lrn else PAPER, INK, func():
		var r: Dictionary = CompScript.complete_work_route(book, sel_comp, "station", sel_comp + "_TRIAL_STATION")
		book.save()
		comp_feedback = str(r.message)
		SfxScript.play("chime_ok" if bool(r.ok) else "click")
		_set_status(comp_feedback)
		_refresh()
	, Vector2(280, 52), 16))

	var pref_row := _hbox()
	var b_app := _btn("切换外形：%s ↔ %s" % ["原外形", str(meta.bond_look)], PAPER, INK, func():
		CompScript.unlock_bond_appearance(book, sel_comp)
		var nxt_app := "base" if cur_app == "bond" else "bond"
		CompScript.set_switch_rule_and_prefs(book, sel_comp, str(rec.active_route), nxt_app, bool(rec.get("auto_prepare_tools", false)), cur_rule)
		book.save()
		comp_feedback = "已随时免费切换为「%s」（随时可换回原外形）。" % ("原外形" if nxt_app == "base" else str(meta.bond_look))
		_refresh()
	, Vector2(140, 52), 14)
	b_app.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pref_row.add_child(b_app)

	var auto_p: bool = bool(rec.get("auto_prepare_tools", false))
	var b_auto := _btn("自动摆工具：%s" % ["开" if auto_p else "关"], SEA, PAPER, func():
		CompScript.set_switch_rule_and_prefs(book, sel_comp, str(rec.active_route), cur_app, not auto_p, cur_rule)
		book.save()
		SfxScript.play("click")
		_refresh()
	, Vector2(140, 52), 14)
	b_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pref_row.add_child(b_auto)
	right_box.add_child(pref_row)

	var rule_idx: int = SWITCH_RULE_PRESETS.find(cur_rule)
	var next_rule: String = SWITCH_RULE_PRESETS[(rule_idx + 1) % SWITCH_RULE_PRESETS.size()]
	right_box.add_child(_btn("「什么时候换办法」短条：%s（点此切换）" % (cur_rule if cur_rule != "" else "尚未填写"), PAPER, INK, func():
		CompScript.set_switch_rule_and_prefs(book, sel_comp, str(rec.active_route), cur_app, auto_p, next_rule)
		book.save()
		comp_feedback = "已保存换办法短条：「%s」。" % next_rule
		_refresh()
	, Vector2(280, 52), 14))
	right_box.add_child(_lbl("成长记录：" + comp_feedback, INK, 15))

# ========== Tab 3: 03E 伙伴想先做的事（LY01-LY05 + 全部 5 组隔工位实物交接） ==========
func _build_tab_companion_wishes():
	var st: Dictionary = CompScript.ensure_companion_state(book)
	left_box.add_child(_lbl("03E 五段有分歧的同行短戏（零忠诚分 · 零强迫出勤）", INK, 18))
	for w in CompScript.WISH_STORIES:
		var wid: String = str(w.id)
		var rec: Dictionary = st.wishes.get(wid, {})
		var tag: String = "已协商" if bool(rec.get("confirmed", false)) else ("暂用公用架" if str(rec.get("choice", "")) == "public_rack" else "待相遇")
		left_box.add_child(_btn(
			"%s %s [%s]" % [wid, str(w.title), tag],
			GOLD if wid == sel_wish else (MINT if bool(rec.get("confirmed", false)) else PAPER),
			INK,
			func():
				sel_wish = wid
				SfxScript.play("click")
				_refresh()
		, Vector2(260, 52), 15))

	left_box.add_child(_lbl("全部五组隔工位留实物（HO01–HO05 · 单次仅 1 伙伴在场）", SEA, 16))
	for h in CompScript.CROSS_HANDOFFS:
		var hid: String = str(h.id)
		var done: bool = bool(st.handoffs.get(hid, {}).get("received", false))
		left_box.add_child(_btn(
			"%s %s %s" % [hid, str(h.item), "✓已交接" if done else "（点同意并实收）"],
			MINT if done else PAPER, INK,
			func():
				var hr: Dictionary = CompScript.complete_cross_handoff(book, hid, true, true)
				book.save()
				wish_feedback = str(hr.message)
				SfxScript.play("chime_ok")
				_refresh()
		, Vector2(260, 52), 14))

	var wm: Dictionary = CompScript.get_wish_story(sel_wish)
	right_box.add_child(_lbl("%s · %s（伙伴与%s）" % [str(wm.id), str(wm.title), str(wm.resident)], INK, 19))
	right_box.add_child(_lbl("现场分歧：%s" % str(wm.disagreement), INK, 16))

	right_box.add_child(_lbl("方案一：%s" % str(wm.opt_a), INK, 15))
	right_box.add_child(_btn("采用方案一（双方试运行）", GOLD, INK, func():
		var r: Dictionary = CompScript.resolve_wish_story(book, sel_wish, "A")
		book.save()
		wish_feedback = str(r.message)
		SfxScript.play("chime_ok")
		_set_status(wish_feedback)
		_refresh()
	, Vector2(280, 52), 16))

	right_box.add_child(_lbl("方案二：%s" % str(wm.opt_b), INK, 15))
	right_box.add_child(_btn("采用方案二（替代对照）", MINT, INK, func():
		var r: Dictionary = CompScript.resolve_wish_story(book, sel_wish, "B")
		book.save()
		wish_feedback = str(r.message)
		SfxScript.play("chime_ok")
		_set_status(wish_feedback)
		_refresh()
	, Vector2(280, 52), 16))

	var crow := _hbox()
	var bc1 := _btn("先用公用架（不强迫和好）", PAPER, INK, func():
		var r: Dictionary = CompScript.resolve_wish_story(book, sel_wish, "public_rack")
		book.save()
		wish_feedback = str(r.message)
		SfxScript.play("click")
		_refresh()
	, Vector2(140, 52), 14)
	bc1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(bc1)
	var bc2 := _btn("放下这段记忆（保留工作）", SLATE, INK, func():
		var r: Dictionary = CompScript.forget_wish_memory(book, sel_wish)
		book.save()
		wish_feedback = str(r.message)
		SfxScript.play("click")
		_refresh()
	, Vector2(140, 52), 14)
	bc2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(bc2)
	right_box.add_child(crow)
	right_box.add_child(_lbl("同行回响：" + wish_feedback, SEA, 16))
