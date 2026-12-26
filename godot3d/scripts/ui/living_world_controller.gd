extends Control
class_name LivingWorldController
# 第三阶段 · 活态群岛长期日常统一面板（契约 25：单层平铺 5 页签，零二级弹窗，全控件 >= 52x52pt）。
# 0 纸船邮局 (05A) | 1 四季岛历与散步 (02C/01G) | 2 借风夜市与街道 (04C) | 3 三班花圃 (04E) | 4 代班与防重委托 (04D/05D)

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const PostScript = preload("res://scripts/core/post_office_engine.gd")
const CalScript = preload("res://scripts/core/calendar_engine.gd")
const MarketScript = preload("res://scripts/core/night_market_engine.gd")
const DelScript = preload("res://scripts/core/delegation_commission_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")

const TAB_TITLES := ["纸船邮局", "四季岛历", "借风夜市", "三班花圃", "代班委托"]

signal closed()

var book = null
var built: bool = false
var active_tab: int = 0
var selected_post_id: String = "P01"
var selected_garden_id: String = "HD01"
var selected_station_id: String = "starlake"
var selected_comm_id: String = ""
var market_mode: String = "emergency_bag"
var garden_plans: Array = [[2, 1], [1, 1], [2, 0]]
var garden_use_clip: bool = true
var garden_mid_low_water: bool = false
var garden_care_mode: String = "window_quiet"
var p04_choice_idx: int = 0
var p05_missing_pick: String = "乙"
var p07_clock_pick: int = 605
var p12_rules: Dictionary = {
	"read_seal_and_route": true,
	"dedup_echo": false,
	"hold_unlabeled": false,
	"retry_offline": false,
	"wait_signature": false
}
var status_text: String = "活态群岛长期日常 · 所有工程离线可玩，零强制签到与零金币消费。"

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

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(116, 52), font_sz: int = 17) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, 52.0), maxf(min_sz.y, 52.0))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 14))
	b.pressed.connect(on_press)
	return b

func _lbl(txt: String, col: Color = INK, sz: int = 18) -> Label:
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
	dim.color = Color("092b40cc")
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 32)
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

	tab_buttons.clear()
	for i in TAB_TITLES.size():
		var idx: int = i
		var tb := _btn(TAB_TITLES[idx], SEA, PAPER, func(): switch_tab(idx), Vector2(138, 54), 19)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(tb)
		tab_buttons.append(tb)

	top_bar.add_child(_btn("返回探索", INK, GOLD, close_panel, Vector2(120, 54), 19))

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	outer.add_child(split)

	var l_scroll := ScrollContainer.new()
	l_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_scroll.size_flags_stretch_ratio = 0.42
	split.add_child(l_scroll)

	left_box = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 16)
	l_scroll.add_child(left_box)

	var r_panel := PanelContainer.new()
	r_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_panel.size_flags_stretch_ratio = 0.58
	r_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(r_panel)

	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_panel.add_child(r_scroll)

	right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 16)
	r_scroll.add_child(right_box)

	status_lbl = _lbl(status_text, SEA, 17)
	outer.add_child(status_lbl)

func open_living_world(book_ref, tab_idx: int = 0):
	_ensure_built()
	book = book_ref
	visible = true
	switch_tab(clampi(tab_idx, 0, 4))

func close_panel():
	visible = false
	closed.emit()

func switch_tab(tab_idx: int):
	active_tab = clampi(tab_idx, 0, 4)
	SfxScript.play("click")
	for i in tab_buttons.size():
		var on: bool = (i == active_tab)
		var b: Button = tab_buttons[i]
		var tab_bg: Color = GOLD if on else SEA
		var tab_fg: Color = INK if on else PAPER
		for sk in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(sk, _style_box(tab_bg.lightened(0.06) if sk == "hover" else tab_bg, 14))
		for ck in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(ck, tab_fg)
	_refresh()

func _clear(box: Container):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func _set_status(txt: String):
	status_text = txt
	if status_lbl != null:
		status_lbl.text = txt

func _refresh():
	_clear(left_box)
	_clear(right_box)
	if book == null:
		return
	status_lbl.text = status_text
	match active_tab:
		0: _build_tab_post_office()
		1: _build_tab_calendar()
		2: _build_tab_night_market()
		3: _build_tab_garden()
		4: _build_tab_delegation()

# ---------- TAB 0: 05A 纸船邮局 ----------
func _build_tab_post_office():
	var st: Dictionary = PostScript.get_state(book)
	var done: Dictionary = st.get("completed_orders", {})
	left_box.add_child(_lbl("05A 纸船邮局（12 件可乱序委托 · 经验 %d/%d 封顶）" % [int(st.get("xp_awarded", 0)), PostScript.MAX_POST_XP], INK, 19))
	for oid in PostScript.ORDER_IDS:
		var spec: Dictionary = PostScript.ORDERS[oid]
		var is_done: bool = done.has(oid)
		var unl: bool = PostScript.is_unlocked(book, oid)
		var ico: String = "✓ " if is_done else ("▶ " if unl else "◇ ")
		var bg: Color = GOLD if oid == selected_post_id else (MINT if is_done else (SEA if unl else Color("d3ded8")))
		var fg: Color = INK if (oid == selected_post_id or is_done or not unl) else PAPER
		var b := _btn(ico + str(spec.title), bg, fg, func():
			selected_post_id = oid
			SfxScript.play("click")
			_refresh()
		, Vector2(240, 52), 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		left_box.add_child(b)

	var cur: Dictionary = PostScript.ORDERS.get(selected_post_id, PostScript.ORDERS["P01"])
	var unlocked: bool = PostScript.is_unlocked(book, selected_post_id)
	right_box.add_child(_lbl("%s · [%s]" % [str(cur.title), str(cur.stage)], INK, 22))
	right_box.add_child(_lbl(str(cur.summary), SEA, 18))

	# 实时交互式数学核验（05A：P04/P05/P07/P12 必须通过对应核验器方可交付）
	var can_deliver: bool = unlocked
	var verify_fail_hint: String = ""
	var p12_exc_ready: bool = false
	if selected_post_id == "P03":
		var ev3: Dictionary = PostScript.evaluate_p03_beats(2, true)
		right_box.add_child(_lbl("试水槽暗号枚举（禁全空）：%d 组 → %s" % [int(ev3.usable_count), str(ev3.codes)], INK, 17))
	elif selected_post_id == "P04":
		var splits := [[[4, 2], [3, 1]], [[4, 1], [3, 2]], [[4, 3], [2, 1]]]
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 16)
		for si in splits.size():
			var s_idx: int = si
			var sp: Array = splits[s_idx]
			srow.add_child(_btn("一班%s / 二班%s" % [str(sp[0]), str(sp[1])], GOLD if p04_choice_idx == s_idx else PAPER, INK, func():
				p04_choice_idx = s_idx
				SfxScript.play("click")
				_refresh()
			, Vector2(160, 52), 15))
		right_box.add_child(srow)
		var sel_sp: Array = splits[p04_choice_idx]
		var ev4: Dictionary = PostScript.evaluate_p04_cargo(sel_sp[0], sel_sp[1], 5, 4, 2)
		can_deliver = unlocked and bool(ev4.valid) and bool(ev4.full_both)
		verify_fail_hint = "当前装船一班 %d 格 / 二班 %d 格，未同时满足上限 5 格与二班载 2 格件！" % [int(ev4.shift1_load), int(ev4.shift2_load)]
		right_box.add_child(_lbl("核验：一班 %d/5 · 二班 %d/5 · %s" % [int(ev4.shift1_load), int(ev4.shift2_load), "已双满载可交付" if can_deliver else "当前分船尚需调整"], SEA if can_deliver else INK, 16))
	elif selected_post_id == "P05":
		var ev5: Dictionary = PostScript.evaluate_p05_dedup(["甲", "乙", "丙", "丁"], ["甲", "乙", "乙", "丁"])
		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 16)
		for seal_c in ["甲", "乙", "丙", "丁"]:
			var sc: String = seal_c
			mrow.add_child(_btn("漏了：%s" % sc, GOLD if p05_missing_pick == sc else PAPER, INK, func():
				p05_missing_pick = sc
				SfxScript.play("click")
				_refresh()
			, Vector2(106, 52), 16))
		right_box.add_child(mrow)
		can_deliver = unlocked and (p05_missing_pick in ev5.missing_seals)
		verify_fail_hint = "报文「甲、乙、乙、丁」去重后共 %d 封，请找出真正漏掉的信印！" % int(ev5.unique_letters)
		right_box.add_child(_lbl("收到 4 声叮咚，去重后独立来信 %d 封（重复回声 %d 次）" % [int(ev5.unique_letters), int(ev5.duplicate_echoes)], SEA, 16))
	elif selected_post_id == "P07":
		var ev7: Dictionary = PostScript.evaluate_p07_clocks([{"house_min": 480, "station_min": 485}, {"house_min": 540, "station_min": 547}], 600)
		var crow := HBoxContainer.new()
		crow.add_theme_constant_override("separation", 16)
		for pair in [[605, "10:05（固定+5）"], [607, "10:07（固定+7）"], [609, "10:09（每时+2漂移）"]]:
			var mval: int = int(pair[0])
			crow.add_child(_btn(str(pair[1]), GOLD if p07_clock_pick == mval else PAPER, INK, func():
				p07_clock_pick = mval
				SfxScript.play("click")
				_refresh()
			, Vector2(162, 52), 15))
		right_box.add_child(crow)
		can_deliver = unlocked and (p07_clock_pick == int(ev7.predicted_station_min))
		verify_fail_hint = "偏差在 8:00(+5) 与 9:00(+7) 间匀速增加，请按漂移率推算 10:00 对应站钟！"
		right_box.add_child(_lbl("校时观测：8:00→8:05，9:00→9:07，请选择屋钟 10:00 对应的站钟时刻。", SEA, 16))
	elif selected_post_id == "P08":
		var ev8: Dictionary = PostScript.evaluate_p08_boats(31, 3, 5, 7)
		right_box.add_child(_lbl("31 格两型满载全解：%s · 限 ≤7 艘唯一保留：%s" % [str(ev8.all_solutions), str(ev8.filtered_solutions)], INK, 17))
	elif selected_post_id == "P11":
		var ev11: Dictionary = PostScript.evaluate_p11_reach([1, 2, 3, 4], [2], [3, 4])
		right_box.add_child(_lbl("空船/满船双态无遮挡交集格：%s（留低台由收件人独立按！）" % str(ev11.always_reachable), INK, 17))
	elif selected_post_id == "P12":
		var rgrid := GridContainer.new()
		rgrid.columns = 2
		rgrid.add_theme_constant_override("h_separation", 16)
		rgrid.add_theme_constant_override("v_separation", 16)
		for rpair in [
			["dedup_echo", "异常① 重复回声去重"],
			["hold_unlabeled", "异常② 无标签件暂存"],
			["retry_offline", "异常③ 失联站点重试"],
			["wait_signature", "异常④ 未签收不报齐"]
		]:
			var rk: String = str(rpair[0])
			var ron: bool = bool(p12_rules.get(rk, false))
			rgrid.add_child(_btn("%s %s" % ["✓" if ron else "□", str(rpair[1])], MINT if ron else PAPER, INK, func():
				p12_rules[rk] = not ron
				SfxScript.play("click")
				_refresh()
			, Vector2(210, 52), 15))
		right_box.add_child(rgrid)
		var ev12: Dictionary = PostScript.simulate_p12_handover(p12_rules)
		p12_exc_ready = bool(ev12.all_exceptions_ok)
		can_deliver = unlocked and bool(ev12.normal_ok)
		right_box.add_child(_lbl("交接复跑：%s" % ("✓ 常规 + 四类异常全部通过！" if p12_exc_ready else ("常规可行；未补异常条款：" + "、".join(PackedStringArray(ev12.missing_rules)))), SEA if p12_exc_ready else INK, 16))

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 16)
	right_box.add_child(act_row)
	var ship_btn := _btn("试航并实寄交付" if unlocked else "请先完成前置委托", GOLD if can_deliver else Color("b6c4be"), INK, func():
		if not can_deliver:
			SfxScript.play("chime_hint")
			_set_status(verify_fail_hint if verify_fail_hint != "" else "请先完成前置核验后再交付。")
			return
		var res: Dictionary = PostScript.complete_order(book, selected_post_id, ["我试过", "朋友能用", "我讲得清"], selected_post_id == "P12" and p12_exc_ready)
		if bool(res.get("ok", false)):
			CalScript.record_outing(book, "post_" + selected_post_id)
			book.save()
			SfxScript.play("beacon_ignite" if selected_post_id == "P12" else "chime_ok")
			_set_status("✓ %s 已验证交付并收到回信！邮局累计经验 %d/%d。" % [selected_post_id, int(res.total_post_xp), PostScript.MAX_POST_XP])
		else:
			SfxScript.play("chime_hint")
			_set_status("尚未解锁 %s，请先完成前置委托（P01 起步）。" % selected_post_id)
		_refresh()
	, Vector2(220, 54), 18)
	ship_btn.disabled = not unlocked
	act_row.add_child(ship_btn)

	right_box.add_child(_lbl("孩子自创题试水槽（05A：找出为何总和够却装不下！）", INK, 20))
	var cp_row := HBoxContainer.new()
	cp_row.add_theme_constant_override("separation", 16)
	right_box.add_child(cp_row)
	cp_row.add_child(_btn("试测 [5,5] 装不可拆 [4,4,2]", CORAL, PAPER, func():
		var rec: Dictionary = PostScript.save_custom_puzzle(book, "不可拆冲突 [4,4,2]", [5, 5], [4, 4, 2])
		book.save()
		SfxScript.play("chime_hint")
		_set_status("穷举证实：总容量 10 = 总货量 10，但不可拆 [4,4,2] 无法放入 [5,5]（solvable=%s）！" % str(rec.solvable))
		_refresh()
	, Vector2(260, 52), 16))
	cp_row.add_child(_btn("拆 2→[1,1] 验 [4,4,1,1]", MINT, INK, func():
		var rec: Dictionary = PostScript.save_custom_puzzle(book, "拆小包可行 [4,4,1,1]", [5, 5], [4, 4, 1, 1])
		book.save()
		SfxScript.play("chime_ok")
		_set_status("✓ 最小修改生效：[4,1] 与 [4,1] 满载两船（solvable=%s）！已收进自创作品抽屉。" % str(rec.solvable))
		_refresh()
	, Vector2(240, 52), 16))
	right_box.add_child(_lbl("已存自创题作品：%d 件 · 零日租/零燃料/零偷信" % st.get("custom_puzzles", []).size(), SEA, 17))

# ---------- TAB 1: 02C 四季岛历 + 01G 无任务出门日 ----------
func _build_tab_calendar():
	var st: Dictionary = CalScript.get_state(book)
	var cur_m: int = clampi(int(st.get("month", 1)), 1, 12)
	var cur_y: int = maxi(1, int(st.get("year", 1)))
	var done_m: Dictionary = st.get("completed_months", {})
	left_box.add_child(_lbl("02C 岛历 · 第 %d 年 %d 月（外出 %d/2 次可翻页）" % [cur_y, cur_m, int(st.get("outing_count", 0))], INK, 19))
	for m_spec in CalScript.MONTHS:
		var m_num: int = int(m_spec.month)
		var mid: String = str(m_spec.id)
		var is_cur: bool = (m_num == cur_m)
		var is_done: bool = done_m.has(mid)
		var b := _btn("%s %s [%s]" % ["✓" if is_done else ("▶" if is_cur else "○"), str(m_spec.title), str(m_spec.season)], GOLD if is_cur else (MINT if is_done else SEA), INK if (is_cur or is_done) else PAPER, func():
			CalScript.advance_month(book, m_num, true)
			book.save()
			SfxScript.play("click")
			_set_status("已翻至 %s（跳月绝不改变 7 天/30 天真实学习复测间隔）。" % str(m_spec.title))
			_refresh()
		, Vector2(240, 52), 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		left_box.add_child(b)

	var spec: Dictionary = CalScript.current_month_spec(book)
	right_box.add_child(_lbl("%s · 发起人：%s（%s）" % [str(spec.title), str(spec.npc), str(spec.place)], INK, 21))
	right_box.add_child(_lbl(str(spec.prompt), SEA, 18))

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 16)
	right_box.add_child(row1)
	row1.add_child(_btn("完成本月邀请（记 1 次外出）", GOLD, INK, func():
		CalScript.complete_month_event(book, str(spec.id))
		book.save()
		SfxScript.play("chime_ok")
		_set_status("✓ 已记录 %s 活动留页！当月外出 %d/2。" % [str(spec.title), int(CalScript.get_state(book).outing_count)])
		_refresh()
	, Vector2(256, 54), 17))
	row1.add_child(_btn("自然翻下一月（需满2次外出）", MINT, INK, func():
		var res: Dictionary = CalScript.advance_month(book, -1, false)
		book.save()
		if bool(res.ok):
			SfxScript.play("paper_boat")
			_set_status("翻页成功 → 第 %d 年 %d 月！" % [int(res.year), int(res.month)])
		else:
			SfxScript.play("chime_hint")
			_set_status("还需完成 %d 次不同外出才能自然翻页，也可直接点左侧任意月份自由浏览。" % [2 - int(res.outing_count)])
		_refresh()
	, Vector2(256, 54), 17))

	# 跨年风图因果链 + Y04/Y10 数学工具
	right_box.add_child(_lbl("跨年风图后果（Y02 → Y12 → 来年 Y05）与缺测核对", INK, 19))
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 16)
	right_box.add_child(row2)
	row2.add_child(_btn("寄出带河岸地标风图", SEA, PAPER, func():
		CalScript.record_wind_map(book, true, true)
		book.save()
		SfxScript.play("bookmark")
		_set_status("已将带固定河岸地标的风图寄给小羊（Y02+Y12 已记）！")
		_refresh()
	, Vector2(204, 52), 16))
	row2.add_child(_btn("在 Y05 检验小羊对岸读图", GOLD, INK, func():
		var ev: Dictionary = CalScript.evaluate_y05_cross_year_consequence(book)
		book.save()
		SfxScript.play("chime_ok" if bool(ev.sheep_first_try_ok) else "chime_hint")
		_set_status(str(ev.feedback))
		_refresh()
	, Vector2(226, 52), 16))

	var y10_miss: Dictionary = CalScript.evaluate_y10_tide_mean([2, null, 4])
	var y10_zero: Dictionary = CalScript.evaluate_y10_tide_mean([2, 0, 4])
	var y04_ev: Dictionary = CalScript.evaluate_y04_tiles([4, 4, 4], 1, 12)
	right_box.add_child(_lbl("• Y04 压叠校验：3片×4格盖 %d 格；盖 12 格需第 4 片最短 %d 格\n• Y10 缺测校验：[2,空,4] 实测 %d 次均值 %.1f ≠ [2,0,4] 均值 %.1f" % [
		int(y04_ev.covered), int(y04_ev.min_additional_tile),
		int(y10_miss.observed_count), float(y10_miss.observed_mean), float(y10_zero.observed_mean)
	], SEA, 16))

	# 01G 没有任务的出门日
	var stroll_on: bool = bool(st.get("stroll_mode", false))
	right_box.add_child(_lbl("01G 没有任务的出门日（随时收起推荐，只去草甸散步拓印）", INK, 19))
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 16)
	right_box.add_child(row3)
	row3.add_child(_btn("自由散步模式：%s" % ["开（已静音推荐）" if stroll_on else "关"], MINT if stroll_on else SEA, INK if stroll_on else PAPER, func():
		CalScript.set_stroll_mode(book, not stroll_on)
		book.save()
		SfxScript.play("click")
		_set_status("已%s「没有任务的出门日」散步模式！" % ("开启" if not stroll_on else "关闭"))
		_refresh()
	, Vector2(220, 52), 16))
	for rub in CalScript.MEADOW_RUBBINGS:
		var rid: String = str(rub.id)
		var got: bool = rid in st.get("rubbings", [])
		row3.add_child(_btn(("%s %s" % ["✓" if got else "+", str(rub.title).left(6)]), GOLD if got else PAPER, INK, func():
			CalScript.collect_rubbing(book, rid)
			book.save()
			SfxScript.play("bookmark")
			_set_status("拓印留念：%s — %s" % [str(rub.title), str(rub.desc)])
			_refresh()
		, Vector2(120, 52), 15))

# ---------- TAB 2: 04C 借风夜市与镇子扩建 ----------
func _build_tab_night_market():
	left_box.add_child(_lbl("04C 借风夜市 · 三班试算筹码逐行核账（开局 30 筹）", INK, 19))
	var modes := [
		["emergency_bag", "应急袋线（不加单 · 期末 54 / 利润 24）"],
		["balancer", "匀风轮线（一班+1果 · 期末 56 / 利润 26）"],
		["defer_s2", "逆风延交线（二班延1果 · 期末 56 + 寄存条）"]
	]
	for pair in modes:
		var mk: String = str(pair[0])
		left_box.add_child(_btn(str(pair[1]), GOLD if mk == market_mode else SEA, INK if mk == market_mode else PAPER, func():
			market_mode = mk
			SfxScript.play("click")
			_refresh()
		, Vector2(260, 52), 16))

	var sim: Dictionary = MarketScript.simulate_night_market(
		"balancer" if market_mode == "balancer" else "emergency_bag",
		market_mode != "emergency_bag",
		market_mode == "defer_s2"
	)
	if bool(sim.get("ok", false)):
		left_box.add_child(_lbl("期末现金 %d 筹 · 净利 %d（按件复算 %d · 账平=%s）%s" % [
			int(sim.end_cash), int(sim.final_profit), int(sim.reconciled_profit),
			"已平" if bool(sim.balanced) else "待核对",
			" · 留寄存条" if bool(sim.pickup_slip) else ""
		], SEA, 17))
		for row in sim.ledger:
			left_box.add_child(_lbl("• %s：现%d / 押%d / 库%d / 利%d" % [
				str(row.step), int(row.cash), int(row.refundable), int(row.inv_cost), int(row.profit)
			], INK, 15))

	var opt_free: Dictionary = MarketScript.optimize_single_shift(6, 4, 2, 0)
	var opt_2l: Dictionary = MarketScript.optimize_single_shift(6, 4, 2, 2)
	right_box.add_child(_lbl("X06 公共街道 6 站点（0..5）10 筹设施覆盖沙盘", INK, 21))
	right_box.add_child(_lbl("单班 6 格风最优对比：无约束 (%d果,%d灯)=利%d vs 必供2巷灯 (%d果,%d灯)=利%d\n规则：固定柜 4 筹/雨棚柜 6 筹（各覆盖半径 1 格）、移动摊 2 筹（不可顶替平日固定柜）。" % [
		int(opt_free.best_fruit), int(opt_free.best_lantern), int(opt_free.best_profit),
		int(opt_2l.best_fruit), int(opt_2l.best_lantern), int(opt_2l.best_profit)
	], SEA, 16))

	var presets := [
		["两普通柜(1,4)+移动摊 = 10筹（全覆盖+检修代班）", [{"type": "fixed_locker", "pos": 1}, {"type": "fixed_locker", "pos": 4}, {"type": "mobile_cart", "pos": 2}]],
		["左雨棚(1)+右普通柜(4) = 10筹（全覆盖+防雨窗）", [{"type": "rain_locker", "pos": 1}, {"type": "fixed_locker", "pos": 4}]],
		["双雨棚(1,4) = 12筹（提报缺口 2 筹合规议事报告）", [{"type": "rain_locker", "pos": 1}, {"type": "rain_locker", "pos": 4}]],
		["试错：摆在 (0,2)（检验是否漏覆 4,5 站！）", [{"type": "fixed_locker", "pos": 0}, {"type": "fixed_locker", "pos": 2}, {"type": "mobile_cart", "pos": 4}]]
	]
	for pr in presets:
		var pname: String = str(pr[0])
		var facs: Array = pr[1]
		right_box.add_child(_btn(pname, GOLD if "移动摊" in pname else (MINT if "雨棚(1)+右" in pname else SEA), INK if ("移动摊" in pname or "雨棚(1)+右" in pname) else PAPER, func():
			var ev: Dictionary = MarketScript.commit_street_layout(book, pname, facs)
			book.save()
			if bool(ev.valid_plan):
				SfxScript.play("beacon_ignite")
				_set_status("✓ X06 街道设施已竣工验收！覆盖 %d/6 站，消耗 %d/10 筹，小镇钟市正式更新。" % [int(ev.covered_count), int(ev.total_cost)])
			elif bool(ev.valid_gap_report):
				SfxScript.play("chime_ok")
				_set_status("✓ 合规议事报告已备案：双雨棚需 12 筹，明确提出预算缺口 2 筹（绝不拿个人橡果填公共账）。")
			else:
				SfxScript.play("chime_hint")
				_set_status("覆盖未全！当前固定柜仅覆盖 %d/6 站（移动摊不能替代平日固定柜），请试 (1,4) 布局。" % int(ev.covered_count))
			_refresh()
		, Vector2(360, 54), 16))
	var saved_fac: Array = MarketScript.get_market_state(book).get("installed_facilities", [])
	right_box.add_child(_lbl("当前钟市已装设施：%s" % ("尚未开业（仅布棚与空绳）" if saved_fac.is_empty() else str(saved_fac)), INK, 17))

# ---------- TAB 3: 04E 三班花圃 ----------
func _build_tab_garden():
	var gst: Dictionary = MarketScript.get_garden_state(book)
	var done: Dictionary = gst.get("completed_orders", {})
	left_box.add_child(_lbl("04E 三班花圃 · 3 苗床 × 3 班折铃花调度", INK, 19))
	for hid in MarketScript.GARDEN_ORDER_IDS:
		var sp: Dictionary = MarketScript.GARDEN_ORDERS[hid]
		var w_caps: Array = [4, 2, 4] if (hid == "HD04" and garden_mid_low_water) else sp.water
		var sol_cnt: int = MarketScript.enumerate_garden_solutions(sp.targets, w_caps, garden_use_clip).size()
		var is_done: bool = done.has(hid)
		var b := _btn("%s %s %s (%d解)" % ["✓" if is_done else "▶", hid, str(sp.targets), sol_cnt], GOLD if hid == selected_garden_id else (MINT if is_done else SEA), INK if (hid == selected_garden_id or is_done) else PAPER, func():
			selected_garden_id = hid
			SfxScript.play("click")
			_refresh()
		, Vector2(240, 52), 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		left_box.add_child(b)

	var cur: Dictionary = MarketScript.GARDEN_ORDERS[selected_garden_id]
	var w_use: Array = [4, 2, 4] if (selected_garden_id == "HD04" and garden_mid_low_water) else cur.water
	var sols: Array = MarketScript.enumerate_garden_solutions(cur.targets, w_use, garden_use_clip)
	right_box.add_child(_lbl("%s · 目标 %s · 供水 %s" % [str(cur.title), str(cur.targets), str(w_use)], INK, 20))
	right_box.add_child(_lbl(str(cur.hint), SEA, 16))

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 16)
	right_box.add_child(opt_row)
	opt_row.add_child(_btn("保鲜夹：%s" % ["开" if garden_use_clip else "关"], MINT if garden_use_clip else CORAL, INK if garden_use_clip else PAPER, func():
		garden_use_clip = not garden_use_clip
		SfxScript.play("click")
		_refresh()
	, Vector2(138, 52), 15))
	opt_row.add_child(_btn("中班限水2滴：%s" % ["开" if garden_mid_low_water else "关"], GOLD if garden_mid_low_water else SEA, INK if garden_mid_low_water else PAPER, func():
		garden_mid_low_water = not garden_mid_low_water
		SfxScript.play("click")
		_refresh()
	, Vector2(166, 52), 15))
	opt_row.add_child(_btn("照料：%s" % ["静窗" if garden_care_mode == "window_quiet" else "晨雾"], PAPER, INK, func():
		garden_care_mode = "morning_mist" if garden_care_mode == "window_quiet" else "window_quiet"
		SfxScript.play("click")
		_refresh()
	, Vector2(126, 52), 15))

	for si in 3:
		var s_idx: int = si
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		right_box.add_child(row)
		var e_val: int = int(garden_plans[s_idx][0])
		var l_val: int = int(garden_plans[s_idx][1])
		row.add_child(_lbl("第%d班：早%d 晚%d" % [s_idx + 1, e_val, l_val], INK, 17))
		row.add_child(_btn("早+1", GOLD, INK, func():
			garden_plans[s_idx][0] = (int(garden_plans[s_idx][0]) + 1) % 4
			SfxScript.play("click")
			_refresh()
		, Vector2(76, 52), 16))
		if s_idx < 2:
			row.add_child(_btn("晚+1", MINT, INK, func():
				garden_plans[s_idx][1] = (int(garden_plans[s_idx][1]) + 1) % 3
				SfxScript.play("click")
				_refresh()
			, Vector2(76, 52), 16))

	var run_row := HBoxContainer.new()
	run_row.add_theme_constant_override("separation", 16)
	right_box.add_child(run_row)
	var is_hd05_proof: bool = selected_garden_id == "HD05"
	run_row.add_child(_btn("提交 HD05 无解反证（0 解！）" if is_hd05_proof else "校验并提交当前排班", CORAL if is_hd05_proof else GOLD, PAPER if is_hd05_proof else INK, func():
		var res_g: Dictionary = MarketScript.complete_garden_order(book, selected_garden_id, garden_plans, garden_care_mode, garden_use_clip, w_use)
		if bool(res_g.get("ok", false)):
			book.save()
			SfxScript.play("chime_ok")
			if bool(res_g.get("proved_impossible", false)):
				_set_status("✓ 已证实 %s 在标准条件下严格无解（0 解），必须协商改期，不能拿后班花补昨日空缺！" % selected_garden_id)
			else:
				_set_status("✓ %s 三班排班 %s 试开通过！总用水 %d 滴，当前条件共 %d 种可行方案。" % [selected_garden_id, str(garden_plans), int(res_g.get("total_water", 0)), sols.size()])
		else:
			SfxScript.play("chime_hint")
			var rsn: String = str(res_g.get("reason", "invalid"))
			if rsn == "clip_required_for_order":
				_set_status("当前关闭了保鲜夹导致 %s 无法完成——这属于缺少工具，请重新打开保鲜夹再排班！" % selected_garden_id)
			else:
				_set_status("当前排班 %s 未通过校验（原因：%s），请调整早/晚花数量或点「填入参考示例」试看。" % [str(garden_plans), rsn])
		_refresh()
	, Vector2(236, 54), 16))
	if not sols.is_empty():
		run_row.add_child(_btn("填入参考示例试看", MINT, INK, func():
			garden_plans = sols[0].duplicate(true)
			SfxScript.play("click")
			_set_status("已将一种参考方案 %s 填入排班格，你可以核对每班苗床与水量后再点提交！" % str(garden_plans))
			_refresh()
		, Vector2(180, 54), 16))

# ---------- TAB 4: 04D 小镇代班 + 05D 动态去重委托 ----------
func _build_tab_delegation():
	left_box.add_child(_lbl("04D 镇民 6 工位代班（绝不擅扣物资/不刷经验）", INK, 19))
	for sid in DelScript.STATION_IDS:
		var sp: Dictionary = DelScript.STATIONS[sid]
		var pol: String = DelScript.get_station_policy(book, sid)
		var pol_short: String = str({"wait_for_me": "等我", "as_usual": "照旧", "agreed_exception": "约例"}.get(pol, "等我"))
		var b := _btn("%s [%s]" % [str(sp.name), pol_short], GOLD if sid == selected_station_id else SEA, INK if sid == selected_station_id else PAPER, func():
			selected_station_id = sid
			SfxScript.play("click")
			_refresh()
		, Vector2(240, 52), 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		left_box.add_child(b)

	var st_spec: Dictionary = DelScript.STATIONS[selected_station_id]
	var cur_pol: String = DelScript.get_station_policy(book, selected_station_id)
	right_box.add_child(_lbl("%s · 值班：%s" % [str(st_spec.name), str(st_spec.npc)], INK, 20))
	right_box.add_child(_lbl("班规底线：%s" % str(st_spec.default_rule), SEA, 16))

	var pol_row := HBoxContainer.new()
	pol_row.add_theme_constant_override("separation", 16)
	right_box.add_child(pol_row)
	for pk in ["wait_for_me", "as_usual", "agreed_exception"]:
		var p_id: String = str(pk)
		var short_lbl: String = str({"wait_for_me": "每次等我", "as_usual": "照旧办", "agreed_exception": "约好例外"}[p_id])
		pol_row.add_child(_btn(short_lbl, GOLD if p_id == cur_pol else SEA, INK if p_id == cur_pol else PAPER, func():
			DelScript.set_station_policy(book, selected_station_id, p_id)
			book.save()
			SfxScript.play("click")
			_set_status("已将 %s 班规设为：%s" % [str(st_spec.name), str(DelScript.POLICIES[p_id])])
			_refresh()
		, Vector2(132, 52), 16))

	var trial_done: bool = DelScript.has_completed_station_work(book, selected_station_id)
	var shift_row := HBoxContainer.new()
	shift_row.add_theme_constant_override("separation", 16)
	right_box.add_child(shift_row)
	if not trial_done:
		shift_row.add_child(_btn("亲手跑通首班演练", GOLD, INK, func():
			DelScript.record_station_trial(book, selected_station_id)
			book.save()
			SfxScript.play("chime_ok")
			_set_status("✓ 你已亲手跑通 %s 首班演练，现在可将日常重复班托付给居民照旧办！" % str(st_spec.name))
			_refresh()
		, Vector2(180, 52), 15))
	shift_row.add_child(_btn("推进一次常规代班", MINT, INK, func():
		var e: Dictionary = DelScript.run_single_shift(book, selected_station_id, "none")
		book.save()
		SfxScript.play("chime_ok" if bool(e.resident_handled) else "click")
		_set_status(str(e.evidence_note))
		_refresh()
	, Vector2(170, 52), 15))
	shift_row.add_child(_btn("模拟未约变化（验停机）", CORAL, PAPER, func():
		var e: Dictionary = DelScript.run_single_shift(book, selected_station_id, "slot_missing")
		book.save()
		SfxScript.play("chime_hint")
		_set_status(str(e.evidence_note))
		_refresh()
	, Vector2(184, 52), 15))

	# 05D 动态防换皮委托推荐（严格最多 1 主目标 + 2 可忽略，散步模式收起）
	var stroll_on: bool = bool(CalScript.get_state(book).get("stroll_mode", false))
	var rec_pack: Dictionary = DelScript.recommend_commissions(book, stroll_on)
	right_box.add_child(_lbl("05D 动态去重委托（至多 1 主目标 + 2 邀请 · 严禁换皮重复）", INK, 19))
	if bool(rec_pack.get("silenced_for_stroll", false)):
		right_box.add_child(_lbl("当前处于「没有任务的出门日」自由散步模式，所有委托推荐已静默收起。", SEA, 17))
	else:
		var pri: Dictionary = rec_pack.get("primary", {})
		var opt_list: Array = rec_pack.get("optional", [])
		if pri.is_empty():
			right_box.add_child(_lbl("全部 12 项非重复动态委托已完成！", SEA, 17))
		else:
			var pool_c: Array = [pri]
			pool_c.append_array(opt_list)
			var active_comm: Dictionary = pri
			for cand_c in pool_c:
				if str(cand_c.id) == selected_comm_id:
					active_comm = cand_c
					break
			selected_comm_id = str(active_comm.id)
			if not opt_list.is_empty():
				var inv_row := HBoxContainer.new()
				inv_row.add_theme_constant_override("separation", 16)
				for ci in pool_c.size():
					var cc: Dictionary = pool_c[ci]
					var ccid: String = str(cc.id)
					var tag_c: String = "主荐 " if ci == 0 else "可选 "
					inv_row.add_child(_btn(tag_c + ccid, GOLD if ccid == selected_comm_id else PAPER, INK, func():
						selected_comm_id = ccid
						SfxScript.play("click")
						_refresh()
					, Vector2(126, 52), 15))
				right_box.add_child(inv_row)
			right_box.add_child(_lbl("当前选看：%s\n对象：%s · 目标：%s · 约束：%s\n验证依据：%s" % [
				str(active_comm.title), str(active_comm.object), str(active_comm.goal), str(active_comm.constraints), str(active_comm.evidence)
			], INK, 16))
			var resp_row := HBoxContainer.new()
			resp_row.add_theme_constant_override("separation", 16)
			right_box.add_child(resp_row)
			for rpair in [["try", "我来试"], ["audit", "我来找漏"], ["teach", "我来教"]]:
				var rk: String = str(rpair[0])
				var rname: String = str(rpair[1])
				resp_row.add_child(_btn("以「%s」结案 %s" % [rname, str(active_comm.id)], GOLD if rk == "audit" else MINT, INK, func():
					DelScript.complete_commission(book, str(active_comm.id), rk)
					CalScript.record_outing(book, "comm_" + str(active_comm.id))
					selected_comm_id = ""
					book.save()
					SfxScript.play("chime_ok")
					_set_status("✓ 以「%s」结案 %s，结构指纹 %s 已登记防换皮去重！" % [rname, str(active_comm.id), str(active_comm.fingerprint)])
					_refresh()
				, Vector2(158, 52), 15))

	# DY02 现场找漏检验按钮
	var dy_row := HBoxContainer.new()
	dy_row.add_theme_constant_override("separation", 16)
	right_box.add_child(dy_row)
	dy_row.add_child(_btn("DY02 验 [4,3,1] 找漏", CORAL, PAPER, func():
		var ev: Dictionary = DelScript.evaluate_dy02_fish_tides([4, 3, 1])
		SfxScript.play("chime_hint")
		_set_status("找漏证实：[4,3,1] 虽共 8 格，但首潮限长尾3条且圆尾不可拆，最多仅容 %d 条（feasible=%s）！" % [int(ev.max_fish), str(ev.feasible)])
		_refresh()
	, Vector2(196, 52), 15))
	dy_row.add_child(_btn("DY02 验 [3,4,1] 可行", MINT, INK, func():
		var ev: Dictionary = DelScript.evaluate_dy02_fish_tides([3, 4, 1])
		SfxScript.play("chime_ok")
		_set_status("✓ 加位在第二潮 [3,4,1] 可完整放下全部 %d 条星鱼（feasible=%s）！" % [int(ev.max_fish), str(ev.feasible)])
		_refresh()
	, Vector2(196, 52), 15))
