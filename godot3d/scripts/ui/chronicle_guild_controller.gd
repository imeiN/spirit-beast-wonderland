extends Control
class_name ChronicleGuildController
# 第四阶段 B：长篇深度支线剧场 (07A–07H) + 八职廿四项带徒委托 (04B O01–O24)
# + 四季跨年接力 (02E SE01–SE12 & 草稿合并/放弃 & 第二年) + 草野发现与随机远足 (02F CY01–CY12)。
# 严守契约 25：全容器 separation >= 16pt、即时落盘、02F 真等可能抽签、复看不增有效外出次数。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const ReadAloudScript = preload("res://scripts/core/read_aloud_bridge.gd")
const SidelinesScript = preload("res://scripts/core/story_sidelines_engine.gd")
const ApprenticeScript = preload("res://scripts/core/apprentice_commissions_engine.gd")
const ExcursionScript = preload("res://scripts/core/seasonal_excursion_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const SLATE = Color("d8e3dc")

const TAB_TITLES := ["长篇支线剧场", "廿四带徒委托", "四季跨年接力", "草野随机远足"]

signal closed()

var book = null
var active_tab: int = 0
var built: bool = false

# Tab 0 (07A–07H) 状态
var sel_chap: String = "07A"
var bench_pos_s1: int = 2
var bench_pos_s2: int = 4
var hh03_block_col: int = 4
var hat_choice_07a: String = "hang_both"
var side_feedback: String = "八篇独立可玩的长篇支线：每篇均可真实试错、留存实物记录，绝不强迫顺序！"

# Tab 1 (04B O01–O24) 状态
var sel_prof: String = "PR01"
var mentor_demo_mode: bool = false
var project_ref_mode: bool = false
var apprentice_feedback: String = "八大职业各含跟做/独立/带徒三阶，首次验收 +25 经验（封顶 600），绝不替代学科盲测！"

# Tab 2 (02E SE01–SE12 + Year-2) 状态
var sel_season: String = "spring"
var season_feedback: String = "一块在四季岛民间流转的借用台板：可补演、可跳季，跨季草稿须接手人复试后合并或放弃！"

# Tab 3 (02F CY01–CY12 + 3/2/1 签袋) 状态
var sel_zone_filter: String = ""
var excursion_feedback: String = "蹲下来看草野里的十二处线索：支持自己走、等可能 3/2/1 签袋邀请与三次落选保底！"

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

func _save_now():
	if book != null and book.has_method("save"):
		book.save()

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
		var tb := _btn(TAB_TITLES[i], SEA, PAPER, func(): switch_tab(i), Vector2(146, 52), 18)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(tb)
		tab_buttons.append(tb)

	top_bar.add_child(_btn("朗读摘要", MINT, INK, _on_read_aloud, Vector2(108, 52), 16))
	top_bar.add_child(_btn("返回群岛", INK, GOLD, close_panel, Vector2(114, 52), 18))

	var split := _hbox()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	r_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 18, Color("c4d8ce")))
	split.add_child(r_panel)

	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_panel.add_child(r_scroll)

	right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 16)
	r_scroll.add_child(right_box)

	status_lbl = _lbl("第四阶段 B · 长篇支线剧场 · 廿四带徒委托 · 四季接力与草野远足", SEA, 16)
	outer.add_child(status_lbl)

func open_panel(book_ref, tab_idx: int = 0):
	_ensure_built()
	book = book_ref
	visible = true
	switch_tab(clampi(tab_idx, 0, 3))

func close_panel():
	ReadAloudScript.stop()
	visible = false
	closed.emit()

func _on_read_aloud():
	SfxScript.play("click")
	if book == null:
		return
	var txt := status_lbl.text if status_lbl != null else ""
	ReadAloudScript.sync_from_book(book)
	ReadAloudScript.speak(txt)

func _clear_boxes():
	for c in left_box.get_children():
		left_box.remove_child(c)
		c.queue_free()
	for c in right_box.get_children():
		right_box.remove_child(c)
		c.queue_free()

func switch_tab(tab_idx: int):
	active_tab = clampi(tab_idx, 0, 3)
	SfxScript.play("click")
	for i in tab_buttons.size():
		var on := i == active_tab
		var tb: Button = tab_buttons[i]
		var tab_bg: Color = GOLD if on else SEA
		var tab_fg: Color = INK if on else PAPER
		for sk in ["normal", "hover", "pressed"]:
			tb.add_theme_stylebox_override(sk, _style_box(tab_bg.lightened(0.06) if sk == "hover" else tab_bg, 14))
		for ck in ["font_color", "font_hover_color", "font_pressed_color"]:
			tb.add_theme_color_override(ck, tab_fg)
	_clear_boxes()
	if book == null:
		return
	match active_tab:
		0:
			status_lbl.text = side_feedback
			_build_tab_sidelines()
		1:
			status_lbl.text = apprentice_feedback
			_build_tab_apprentice()
		2:
			status_lbl.text = season_feedback
			_build_tab_seasons()
		3:
			status_lbl.text = excursion_feedback
			_build_tab_excursions()

# ==============================================================================
# Tab 0: 长篇支线剧场 (07A–07H)
# ==============================================================================
func _build_tab_sidelines():
	left_box.add_child(_lbl("长篇深度支线剧场（07A–07H）", INK, 20))
	left_box.add_child(_lbl("每篇均可随时离开并保留物证，不占用主线道具，零强迫与零学科替代。", SEA, 15))
	for cid in SidelinesScript.CHAPTER_IDS:
		var meta: Dictionary = SidelinesScript.CHAPTERS[cid]
		var prog := SidelinesScript.get_chapter_progress(book, cid)
		var tag := " [已完成]" if prog.done else ""
		var bg := GOLD if cid == sel_chap else (MINT if prog.done else PAPER)
		left_box.add_child(_btn(
			"%s%s" % [str(meta.title), tag],
			bg, INK,
			func():
				sel_chap = cid
				switch_tab(0)
		, Vector2(240, 52), 16))

	var cur: Dictionary = SidelinesScript.CHAPTERS[sel_chap]
	var prog := SidelinesScript.get_chapter_progress(book, sel_chap)
	var rec: Dictionary = prog.record
	right_box.add_child(_lbl(str(cur.title), INK, 22))
	right_box.add_child(_lbl("%s · %s" % [str(cur.subtitle), str(cur.hook)], SEA, 15))
	right_box.add_child(_lbl(str(cur.summary), INK, 16))
	right_box.add_child(_lbl("反馈：%s" % side_feedback, SEA, 15))

	match sel_chap:
		"07A":
			var hat_labels := {"hang_both": "挂起两顶交班帽", "give_partner": "给伙伴戴小帽", "wear_self": "自己戴小帽"}
			var hat_key := str(rec.get("hat_display", "hang_both"))
			right_box.add_child(_lbl("已通过幕次：%d / 3 · 当前帽子陈设：%s" % [rec.get("completed_acts", []).size(), str(hat_labels.get(hat_key, hat_key))], INK, 16))
			var row_a1 := _hbox()
			for rp in [["deer", "第一场:小鹿试船"], ["beaver", "第一场:河狸试船"], ["pocket", "放进口袋先不试"]]:
				var rk: String = rp[0]
				var ba := _btn(rp[1], MINT if str(rec.get("recipient", "")) == rk else PAPER, INK, func():
					var r := SidelinesScript.record_07a_act1(book, rk)
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 14)
				ba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_a1.add_child(ba)
			right_box.add_child(row_a1)
			var row_a2 := _hbox()
			for fp in [["both_sides", "第二场:双面盖印"], ["mast_top", "第二场:移至桅杆顶"], ["same_bank", "第二场:移至同岸"]]:
				var fk: String = fp[0]
				var bf := _btn(fp[1], MINT if str(rec.get("perspective_fix", "")) == fk else PAPER, INK, func():
					var r := SidelinesScript.record_07a_act2(book, fk)
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 14)
				bf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_a2.add_child(bf)
			right_box.add_child(row_a2)
			var row_hat := _hbox()
			for hp in [["hang_both", "挂两顶交班帽"], ["give_partner", "伙伴戴小帽"], ["wear_self", "自己戴小帽"]]:
				var hk: String = hp[0]
				var bh_c := _btn(hp[1], GOLD if hat_choice_07a == hk else PAPER, INK, func():
					hat_choice_07a = hk
					switch_tab(0)
				, Vector2(96, 52), 14)
				bh_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_hat.add_child(bh_c)
			right_box.add_child(row_hat)
			right_box.add_child(_btn("第三场 · 交接五类规则并按所选方式放帽子", GOLD, INK, func():
				var r := SidelinesScript.record_07a_act3_handoff(book, ["normal_letter", "double_receipt", "no_label", "temp_lost", "unconfirmed_arrival"], hat_choice_07a, true)
				_save_now()
				side_feedback = "%s 回信：%s" % [str(r.message), str(r.letter)]
				switch_tab(0)
			, Vector2(260, 52), 15))

		"07B":
			right_box.add_child(_lbl("已核查 H01 证据：%d / 3 · 工程经验：%d / 70（H03:20 / H05:30 / H06:20）" % [rec.get("h01_checked", []).size(), int(rec.get("project_xp_awarded", 0))], INK, 16))
			var row_h1 := _hbox()
			for cid_h in [["footprints", "查泥鞋印"], ["bell", "敲双响铃"], ["signboard", "摸签到板"]]:
				var key_h: String = cid_h[0]
				var bh := _btn(cid_h[1], PAPER, INK, func():
					var r := SidelinesScript.check_07b_h01_evidence(book, key_h)
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 15)
				bh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_h1.add_child(bh)
			right_box.add_child(row_h1)
			right_box.add_child(_btn("H03 可行布局交付（+20 设计经验）", MINT if bool(rec.get("h03_done", false)) else PAPER, INK, func():
				var r := SidelinesScript.complete_07b_h03(book)
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(260, 52), 15))
			right_box.add_child(_btn("H04 两班运货验算：常规 15:49/15:59 与逆风 +2 分协商", PAPER, INK, func():
				var r_ok := SidelinesScript.verify_h04_schedule(["table_legs", "bell"], ["paper", "work_box"], 0, 0, false)
				var r_w := SidelinesScript.verify_h04_schedule(["table_legs", "bell"], ["paper", "work_box"], 2, 2, false)
				side_feedback = "常规：%s | 逆风提前2分：%s" % [str(r_ok.message), str(r_w.message)]
				switch_tab(0)
			, Vector2(260, 52), 15))
			var row_h5 := _hbox()
			for sp5 in [["two_sessions", "H05:分两场开"], ["wall_hang", "H05:墙上挂展"], ["outdoor_table", "H05:搬到屋外"]]:
				var s5k: String = sp5[0]
				var b5 := _btn(sp5[1], MINT if str(rec.get("h05_choice", "")) == s5k else PAPER, INK, func():
					var r := SidelinesScript.complete_07b_h05(book, s5k)
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 14)
				b5.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_h5.add_child(b5)
			right_box.add_child(row_h5)
			right_box.add_child(_btn("H06 签到板分栏：百灵记「来过 2 回 / 1 位来客」（+20 复盘）", GOLD, INK, func():
				var r := SidelinesScript.complete_07b_h06(book, 2, 1)
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(260, 52), 15))

		"07C":
			right_box.add_child(_lbl("14 张纸来自 13 站（12 站有读数） · 星湖畔=已回/2格 · 星砂灯洲=已回/未测", INK, 16))
			right_box.add_child(_btn("J04 双窗板：区分「未测」与「0」（不填 0）", MINT, INK, func():
				var r := SidelinesScript.verify_07c_j04_board(book, 2, "unmeasured", true)
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(280, 52), 15))
			var row_j5 := _hbox()
			for jp in [["split_booklet", "J05:分册图"], ["dual_stamp", "J05:双印图"], ["custom_nameplate", "J05:自制名牌"]]:
				var jk: String = jp[0]
				var bj := _btn(jp[1], MINT if str(rec.get("j05_mode", "")) == jk else PAPER, INK, func():
					var r := SidelinesScript.verify_07c_j05_catalog(book, jk, true)
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 14)
				bj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_j5.add_child(bj)
			right_box.add_child(row_j5)
			right_box.add_child(_btn("口袋折痕追问：用 5 格偶校验码还原湿糊列（01?10）", GOLD, INK, func():
				var r := SidelinesScript.verify_07c_erasure_code(book)
				var rec_row := SidelinesScript.recover_07c_erased_row("01?10")
				_save_now()
				side_feedback = "%s 试补 01?10 → %s（%s）" % [str(r.message), str(rec_row.recovered_bits), str(rec_row.island)]
				switch_tab(0)
			, Vector2(280, 52), 15))

		"07D":
			var ev1 := SidelinesScript.evaluate_bench(bench_pos_s1, [0, 2, 2, 2, 8])
			var ev2 := SidelinesScript.evaluate_bench(bench_pos_s2, [0, 8, 8, 8, 8])
			right_box.add_child(_lbl("第一班 [0,2,2,2,8] 选桩 %d → 五人合计 %d 格 / 最远 %d 格" % [bench_pos_s1, int(ev1.total_steps), int(ev1.max_steps)], INK, 16))
			var row_d1 := _hbox()
			for p_val in [2, 3, 4]:
				var pv: int = p_val
				var bd1 := _btn("班1放%d号" % pv, GOLD if bench_pos_s1 == pv else PAPER, INK, func():
					bench_pos_s1 = pv
					var t := SidelinesScript.evaluate_bench(pv, [0, 2, 2, 2, 8])
					side_feedback = "第一班放 %d 号桩：五人合计 %d 格，最远 %d 格（合计最少=2，限5格=3，最远最少=4）。" % [pv, int(t.total_steps), int(t.max_steps)]
					switch_tab(0)
				, Vector2(96, 52), 15)
				bd1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_d1.add_child(bd1)
			right_box.add_child(row_d1)
			right_box.add_child(_lbl("第二班 [0,8,8,8,8] 选桩 %d → 五人合计 %d 格 / 最远 %d 格" % [bench_pos_s2, int(ev2.total_steps), int(ev2.max_steps)], SEA, 16))
			var row_d2 := _hbox()
			for p2 in [4, 5, 8]:
				var pv2: int = p2
				var bd2 := _btn("班2放%d号" % pv2, MINT if bench_pos_s2 == pv2 else PAPER, INK, func():
					bench_pos_s2 = pv2
					var t2 := SidelinesScript.evaluate_bench(pv2, [0, 8, 8, 8, 8])
					side_feedback = "第二班放 %d 号桩：合计 %d 格，最远 %d 格（4号桩堆货时最远最小退至 [3, 5]）。" % [pv2, int(t2.total_steps), int(t2.max_steps)]
					switch_tab(0)
				, Vector2(96, 52), 15)
				bd2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_d2.add_child(bd2)
			right_box.add_child(row_d2)
			var row_dsign := _hbox()
			for sg in [["fixed_sign", "钉定点牌"], ["dual_shift_sign", "挂双面班牌"], ["five_clip_rope", "挂五夹绳"]]:
				var sgk: String = sg[0]
				var bsg := _btn(sg[1], GOLD if str(rec.get("ending_sign", "")) == sgk else PAPER, INK, func():
					var r := SidelinesScript.record_07d_decision(book, "constrained_5", bench_pos_s1, bench_pos_s2, sgk)
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 14)
				bsg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_dsign.add_child(bsg)
			right_box.add_child(row_dsign)

		"07E":
			right_box.add_child(_lbl("已演红绳场次：%d / 6 · 借风同意核查：%s" % [rec.get("scenes_done", []).size(), "已完成" if bool(rec.get("borrowed_wind_checked", false)) else "待核查"], INK, 16))
			var row_e := _hbox()
			for sc in [["A08", "A08制动"], ["A14_15", "A14叠图"], ["B11_14", "B11折单"]]:
				var sid: String = sc[0]
				var be1 := _btn(sc[1], MINT if sid in rec.get("scenes_done", []) else PAPER, INK, func():
					var r := SidelinesScript.record_07e_scene(book, sid, "verify")
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 15)
				be1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_e.add_child(be1)
			right_box.add_child(row_e)
			var row_e2 := _hbox()
			for sc2 in [["B21", "B21末排"], ["C10", "C10补录"], ["C21_22", "C21低绳"]]:
				var sid2: String = sc2[0]
				var be2 := _btn(sc2[1], MINT if sid2 in rec.get("scenes_done", []) else PAPER, INK, func():
					var r := SidelinesScript.record_07e_scene(book, sid2, "verify")
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 15)
				be2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_e2.add_child(be2)
			right_box.add_child(row_e2)
			right_box.add_child(_btn("B22 借风夜市：明确旧同意条只管当时那一格并重议", GOLD, INK, func():
				var r := SidelinesScript.verify_07e_borrowed_wind(book, true, false, "reserve_wind_slot")
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(280, 52), 15))

		"07F":
			var s_orig := SidelinesScript.solve_fl05_tides([3, 3, 2], 1).size()
			var s_shroud := SidelinesScript.solve_fl05_tides([3, 3, 2], 0).size()
			var s_plank := SidelinesScript.solve_fl05_tides([2, 3, 3], 1).size()
			right_box.add_child(_lbl("三潮精确求解：原 [3,3,2] 首潮亮=%d 解 | 加罩=%d 唯一解 | 借板 [2,3,3]=%d 解" % [s_orig, s_shroud, s_plank], INK, 16))
			right_box.add_child(_btn("FL02 单变量对照：选甲与乙隔离水面直射", MINT if bool(rec.get("fl02_verified", false)) else PAPER, INK, func():
				var r := SidelinesScript.verify_07f_fl02_control(book, "A", "B")
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(280, 52), 15))
			var row_f5 := _hbox()
			for f5p in [["shroud", "FL05:灯罩挡水"], ["move_lamp", "FL05:移灯次潮"], ["borrow_plank", "FL05:借板2-3-3"]]:
				var f5k: String = f5p[0]
				var bf5 := _btn(f5p[1], MINT if str(rec.get("fl05_choice", "")) == f5k else PAPER, INK, func():
					var r := SidelinesScript.record_07f_fl05_choice(book, f5k)
					_save_now()
					side_feedback = "已选定 FL05 方案（可行排法 %d 组），请继续处理次日 FL07 简报！" % int(r.solution_count)
					switch_tab(0)
				, Vector2(96, 52), 14)
				bf5.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_f5.add_child(bf5)
			right_box.add_child(row_f5)
			var row_f7 := _hbox()
			var bf7a := _btn("FL07 简报甲 [3,2,3] 避直射", MINT if str(rec.get("fl07_brief", "")) == "brief_a" else PAPER, INK, func():
				var r := SidelinesScript.complete_07f_fl07(book, "brief_a", "no_glare_t1")
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(120, 52), 14)
			bf7a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_f7.add_child(bf7a)
			var bf7b := _btn("FL07 简报乙 [3,2,2] 证无解暂不开闸", MINT if str(rec.get("fl07_brief", "")) == "brief_b" else PAPER, INK, func():
				var r := SidelinesScript.complete_07f_fl07(book, "brief_b", "hold_or_4th_tide")
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(120, 52), 14)
			bf7b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_f7.add_child(bf7b)
			right_box.add_child(row_f7)
			right_box.add_child(_btn("幕后三封信挑战：穷举 12 分格证唯一 [2,3,3]", GOLD, INK, func():
				var r := SidelinesScript.solve_07f_backstage_envelopes(book)
				_save_now()
				side_feedback = str(r.message)
				switch_tab(0)
			, Vector2(280, 52), 15))

		"07G":
			right_box.add_child(_lbl("BZ02 甲1/丁4 双圆点 0 解 · BZ04 直立框背面镜像甲1→甲4 · BZ05 6:6 四窗仍孤立甲1", INK, 16))
			var row_g := _hbox()
			for gp in [["lead_line", "BZ03:引线复本"], ["hinged_flap", "BZ03:整张翻盖"], ["keep_original", "BZ03:暂留原样"]]:
				var gk: String = gp[0]
				var bg := _btn(gp[1], GOLD if str(rec.get("bz03_choice", "")) == gk else PAPER, INK, func():
					var r := SidelinesScript.verify_07g_puzzles(book, gk, "try_only")
					_save_now()
					side_feedback = str(r.message)
					switch_tab(0)
				, Vector2(96, 52), 14)
				bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_g.add_child(bg)
			right_box.add_child(row_g)

		"07H":
			var st_sim := SidelinesScript.simulate_hh03_stopper(hh03_block_col)
			right_box.add_child(_lbl("HH03 五格直槽挡木试摆：%s" % str(st_sim.message), INK, 16))
			var row_h3 := _hbox()
			for bc in [[0, "拔走挡木"], [3, "插第3格"], [4, "插第4格"]]:
				var bv: int = bc[0]
				var bh3 := _btn(bc[1], GOLD if hh03_block_col == bv else PAPER, INK, func():
					hh03_block_col = bv
					side_feedback = str(SidelinesScript.simulate_hh03_stopper(bv).message)
					switch_tab(0)
				, Vector2(96, 52), 15)
				bh3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_h3.add_child(bh3)
			right_box.add_child(row_h3)
			var row_h8 := _hbox()
			for ep8 in [["window_mat", "HH08:低窗草垫"], ["bell_soft_cover", "HH08:铃铛软套"], ["flip_stop_sign", "HH08:两面停靠牌"]]:
				var e8k: String = ep8[0]
				var b8 := _btn(ep8[1], GOLD if str(rec.get("hh08_ending", "")) == e8k else PAPER, INK, func():
					var r := SidelinesScript.record_07h_progress(book, hh03_block_col, e8k)
					_save_now()
					side_feedback = str(r.message) if r.ok else "请先把挡木插在第 4 格稳停小铃，再交付 HH08 结尾！"
					switch_tab(0)
				, Vector2(96, 52), 14)
				b8.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_h8.add_child(b8)
			right_box.add_child(row_h8)

# ==============================================================================
# Tab 1: 廿四带徒委托 (04B O01–O24)
# ==============================================================================
func _build_tab_apprentice():
	var sm := ApprenticeScript.get_summary(book)
	left_box.add_child(_lbl("04B 八职廿四项带徒委托（%d / %d）" % [int(sm.completed_count), int(sm.total_count)], INK, 20))
	left_box.add_child(_lbl("首次验收经验：%d / %d（零重复首奖 · 不抵学科盲测）" % [int(sm.total_xp_awarded), int(sm.xp_cap)], SEA, 15))
	left_box.add_child(_btn(
		"带徒操作权：导师直接接手（只留演示记录）" if mentor_demo_mode else "带徒操作权：交由学徒独立复现",
		GOLD if mentor_demo_mode else MINT, INK,
		func():
			mentor_demo_mode = not mentor_demo_mode
			switch_tab(1)
	, Vector2(240, 52), 14))
	left_box.add_child(_btn(
		"奖励归属：已有社区工程奖励（仅参考不叠 25）" if project_ref_mode else "奖励归属：独立职业新作品（首次 +25）",
		PAPER if project_ref_mode else MINT, INK,
		func():
			project_ref_mode = not project_ref_mode
			switch_tab(1)
	, Vector2(240, 52), 14))
	for pid in ApprenticeScript.PROF_ORDER:
		var sp: Dictionary = ApprenticeScript.PROF_SPECIALTIES[pid]
		var dn: int = int(sm.by_prof.get(pid, 0))
		var bg := GOLD if pid == sel_prof else (MINT if dn >= 3 else PAPER)
		left_box.add_child(_btn(
			"%s %s · %d / 3" % [pid, str(sp.name), dn],
			bg, INK,
			func():
				sel_prof = pid
				switch_tab(1)
		, Vector2(240, 52), 16))

	var sp_cur: Dictionary = ApprenticeScript.PROF_SPECIALTIES[sel_prof]
	var st := ApprenticeScript.get_state(book)
	right_box.add_child(_lbl("%s %s · 三阶专精与带徒验收" % [sel_prof, str(sp_cur.name)], INK, 22))
	right_box.add_child(_lbl("独立工具：%s | 带徒回报：%s | 玩家决策：%s" % [
		str(sp_cur.independent_tool), str(sp_cur.apprentice_report), str(sp_cur.player_decision)
	], SEA, 15))
	if sel_prof == "PR04":
		var c50 := ApprenticeScript.compare_o11_discounts(50)
		var c40 := ApprenticeScript.compare_o11_discounts(40)
		var l12 := ApprenticeScript.audit_o12_ledger()
		right_box.add_child(_lbl("商人实时核验：50筹(八折%d vs 满减%d) | 40筹反转(八折%d vs 满减%d) | O12 现款%d/退押%d/利润%d" % [
			int(c50.shop_a), int(c50.shop_b), int(c40.shop_a), int(c40.shop_b),
			int(l12.cash_after_sale_and_deposit), int(l12.cash_after_refund), int(l12.sales_profit)
		], INK, 15))
	right_box.add_child(_lbl("验收记录：%s" % apprentice_feedback, SEA, 15))

	for wid in sp_cur.works:
		var meta: Dictionary = ApprenticeScript.COMMISSIONS[wid]
		var done: bool = st.completed.has(wid)
		var gate := ApprenticeScript.can_attempt(book, wid)
		right_box.add_child(_lbl("• %s（%s）%s %s" % [
			wid, str(meta.stage_label), str(meta.title), "[已验收]" if done else ("[需先完成前阶]" if not gate.ok else "[可验收]")
		], INK, 17))
		right_box.add_child(_lbl("条件：%s 实测：%s" % [str(meta.condition), str(meta.user_action)], SEA, 15))
		for ch in meta.choices:
			var ch_id: String = str(ch.id)
			var w_key: String = wid
			right_box.add_child(_btn(
				str(ch.label),
				MINT if (done and bool(ch.correct)) else PAPER,
				INK,
				func():
					var r := ApprenticeScript.submit_commission(book, w_key, ch_id, mentor_demo_mode, project_ref_mode)
					_save_now()
					apprentice_feedback = str(r.message)
					switch_tab(1)
			, Vector2(220, 52), 15))

# ==============================================================================
# Tab 2: 四季跨年接力 (02E SE01–SE12 + 草稿合并/放弃 + 第二年)
# ==============================================================================
func _build_tab_seasons():
	left_box.add_child(_lbl("02E 四季接力与跨年舞台", INK, 20))
	left_box.add_child(_lbl("同一块借用台板的四季换手：可随时补演或跳季，绝不设全勤奖。", SEA, 15))
	var sums := ExcursionScript.get_season_status_summary(book)
	for s in sums:
		var sid: String = str(s.id)
		var bg := GOLD if sid == sel_season else (MINT if int(s.done) >= int(s.total) else PAPER)
		left_box.add_child(_btn(
			"%s (%d/%d)" % [str(s.name), int(s.done), int(s.total)],
			bg, INK,
			func():
				sel_season = sid
				switch_tab(2)
		, Vector2(240, 52), 16))

	var st := ExcursionScript.get_state(book)
	left_box.add_child(_btn(
		"★ 第二年 · 四项新条件挑战 (%d/4)" % st.year2_done.size(),
		GOLD if sel_season == "year2" else SEA,
		INK if sel_season == "year2" else GOLD,
		func():
			sel_season = "year2"
			switch_tab(2)
	, Vector2(240, 52), 16))
	if not st.draft_changes.is_empty():
		var first_draft: Dictionary = st.draft_changes[0]
		var d_ep := str(first_draft.get("ep_id", ""))
		left_box.add_child(_lbl("跨季保护草稿箱（%d 项）：%s 待核对合并" % [st.draft_changes.size(), d_ep], SEA, 15))
		var row_dr := _hbox()
		var b_m := _btn("接手人复试后合并", MINT, INK, func():
			var r := ExcursionScript.resolve_season_draft(book, d_ep, true, true)
			_save_now()
			season_feedback = str(r.message)
			switch_tab(2)
		, Vector2(110, 52), 14)
		b_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_dr.add_child(b_m)
		var b_d := _btn("放弃(保旧版)", PAPER, INK, func():
			var r := ExcursionScript.resolve_season_draft(book, d_ep, false, false)
			_save_now()
			season_feedback = str(r.message)
			switch_tab(2)
		, Vector2(110, 52), 14)
		b_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_dr.add_child(b_d)
		left_box.add_child(row_dr)

	right_box.add_child(_lbl("四季反馈：%s" % season_feedback, SEA, 15))
	if sel_season == "year2":
		right_box.add_child(_lbl("第二年新条件 · 只在条件真正变化时重审", INK, 21))
		for y2_id in ExcursionScript.YEAR2_CHALLENGES:
			var y2: Dictionary = ExcursionScript.YEAR2_CHALLENGES[y2_id]
			var done_y2: bool = y2_id in st.year2_done
			right_box.add_child(_lbl("• %s（去年：%s → 新变化：%s）" % [str(y2.title), str(y2.prior), str(y2.change)], INK, 16))
			right_box.add_child(_lbl("思考：%s" % str(y2.question), SEA, 15))
			var yk: String = y2_id
			right_box.add_child(_btn(
				"已核验第二年新条件 ✓" if done_y2 else "完成此项第二年复审",
				MINT if done_y2 else GOLD, INK,
				func():
					var r := ExcursionScript.complete_year2_challenge(book, yk)
					_save_now()
					season_feedback = str(r.message)
					switch_tab(2)
			, Vector2(220, 52), 15))
	else:
		var season_meta: Dictionary = ExcursionScript.SEASONS[0]
		for sm_item in ExcursionScript.SEASONS:
			if str(sm_item.id) == sel_season:
				season_meta = sm_item
				break
		right_box.add_child(_lbl("%s（岛历 %s）" % [str(season_meta.name), str(season_meta.months)], INK, 21))
		for ep_id in season_meta.episodes:
			var ep: Dictionary = ExcursionScript.SEASON_EPISODES[ep_id]
			var done_ep: bool = st.seasons_done.has(ep_id)
			var is_draft: bool = bool(st.seasons_done.get(ep_id, {}).get("is_draft_only", false))
			var badge := " [草稿待合并]" if is_draft else (" [已试用]" if done_ep else "")
			right_box.add_child(_lbl("• %s%s" % [str(ep.title), badge], INK, 17))
			right_box.add_child(_lbl("%s 保留：%s" % [str(ep.prompt), str(ep.keeps)], SEA, 15))
			var ek: String = ep_id
			right_box.add_child(_btn(
				"由当季接收人完成试用" if not done_ep else "再次回看与复演",
				MINT if done_ep else GOLD, INK,
				func():
					var r := ExcursionScript.complete_season_episode(book, ek, "", true)
					_save_now()
					season_feedback = str(r.message)
					switch_tab(2)
			, Vector2(220, 52), 15))
		if sel_season == "autumn":
			right_box.add_child(_btn("SE07 核验：加 1 段搬运 (5段>4段) 无解提醒", PAPER, INK, func():
				var r := ExcursionScript.verify_se07_slots(true, false)
				season_feedback = str(r.message)
				switch_tab(2)
			, Vector2(280, 52), 15))
		elif sel_season == "winter":
			right_box.add_child(_btn("SE10 核验：2→8 与 0→6 等长 6，无单位尺判证据不足", PAPER, INK, func():
				var r1 := ExcursionScript.verify_se10_rulers(2, 8, 0, 6, false)
				var r2 := ExcursionScript.verify_se10_rulers(0, 6, 0, 6, true)
				season_feedback = "%s | %s" % [str(r1.message), str(r2.message)]
				switch_tab(2)
			, Vector2(280, 52), 15))

# ==============================================================================
# Tab 3: 草野发现与随机远足 (02F CY01–CY12 + 等可能 3/2/1 签袋)
# ==============================================================================
func _build_tab_excursions():
	var st := ExcursionScript.get_state(book)
	var bag := ExcursionScript.build_excursion_bag(book, sel_zone_filter)
	left_box.add_child(_lbl("02F 草野发现与随机远足", INK, 20))
	left_box.add_child(_lbl("有效外出：%d 次 · 已查线索：%d / 12 · 当前签袋：%d 签" % [
		int(st.get("valid_outings", 0)), st.discoveries_done.size(), int(bag.total_tickets)
	], SEA, 15))
	var mat_on: bool = bool(st.get("mat_placed_used", false))
	left_box.add_child(_btn(
		"草垫状态：已借出并实停 (CY04 入袋 3 签)" if mat_on else "草垫状态：未借出 (绝不伪造 CY04)",
		MINT if mat_on else PAPER, INK,
		func():
			ExcursionScript.set_grass_mat_status(book, not mat_on)
			_save_now()
			excursion_feedback = "已切换草垫真实状态为「%s」：未借出时绝不抽到 CY04！" % ("已借出并实停" if not mat_on else "未借出")
			switch_tab(3)
	, Vector2(240, 52), 15))
	left_box.add_child(_btn("让我自己走（不弹签，自由蹲下探索）", PAPER, INK, func():
		var r := ExcursionScript.draw_excursion_invite(book, sel_zone_filter, 1, true)
		excursion_feedback = str(r.message)
		switch_tab(3)
	, Vector2(240, 52), 15))
	left_box.add_child(_btn("给我一个没做过的事（等可能抽签+读档锁签）", GOLD, INK, func():
		var cur_bag := ExcursionScript.build_excursion_bag(book, sel_zone_filter)
		var rand_slot: int = randi_range(1, maxi(1, int(cur_bag.total_tickets)))
		var r := ExcursionScript.draw_excursion_invite(book, sel_zone_filter, rand_slot, false)
		_save_now()
		excursion_feedback = str(r.message)
		switch_tab(3)
	, Vector2(240, 52), 15))
	var active_id := str(st.active_outing.get("id", ""))
	if active_id != "":
		left_box.add_child(_lbl("当前锁定远足：%s（读档不换题，完成后记 1 次有效外出）" % active_id, INK, 15))
	if not st.recent_actions.is_empty():
		var act_labels := {
			"trace_align": "对齐痕迹", "sound_control": "声响对照", "stopper_slot": "挡木试停",
			"mat_compare": "草垫比对", "viewpoint_flip": "翻面视角", "beat_timeline": "节拍时间线",
			"part_swap": "换轮对照", "backtrack_range": "反推起点", "frame_check": "核查首帧",
			"unit_convert": "单位换算", "orient_control": "换向对照", "reverse_rope": "倒数绳结"
		}
		var cn_acts := []
		for a_id in st.recent_actions:
			cn_acts.append(str(act_labels.get(str(a_id), str(a_id))))
		left_box.add_child(_lbl("最近动作暂避（可手动自选）：%s" % "、".join(cn_acts), SEA, 14))

	right_box.add_child(_lbl("十二处蹲下来才能看见的事（CY01–CY12）", INK, 20))
	right_box.add_child(_lbl("反馈：%s" % excursion_feedback, SEA, 15))
	var row_q := _hbox()
	var bq1 := _btn("验 CY08 粉笔路", PAPER, INK, func():
		var r1 := ExcursionScript.verify_cy08_chalk_path(-1)
		var r2 := ExcursionScript.verify_cy08_chalk_path(2)
		excursion_feedback = "%s %s" % [str(r1.message), str(r2.message)]
		switch_tab(3)
	, Vector2(96, 52), 14)
	bq1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_q.add_child(bq1)
	var bq2 := _btn("验 CY10 单位", PAPER, INK, func():
		excursion_feedback = str(ExcursionScript.verify_cy10_units().message)
		switch_tab(3)
	, Vector2(96, 52), 14)
	bq2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_q.add_child(bq2)
	var bq3 := _btn("验 CY12 折绳", PAPER, INK, func():
		excursion_feedback = str(ExcursionScript.verify_cy12_reverse_rope().message)
		switch_tab(3)
	, Vector2(96, 52), 14)
	bq3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_q.add_child(bq3)
	right_box.add_child(row_q)

	for cid in ExcursionScript.DISCOVERY_IDS:
		var meta: Dictionary = ExcursionScript.DISCOVERIES[cid]
		var done_cy: bool = st.discoveries_done.has(cid)
		var locked_mat: bool = bool(meta.get("requires_mat_used", false)) and not mat_on
		var badge := " [已查]" if done_cy else (" [需先借出草垫]" if locked_mat else "")
		right_box.add_child(_lbl("• %s（%s）%s — %s" % [str(meta.title), str(meta.zone_name), badge, str(meta.clue)], INK, 15))
		var ck: String = cid
		var is_replay: bool = done_cy
		right_box.add_child(_btn(
			"完成 %s 现场实测" % cid if not done_cy else "复看 %s 拓片与规则（不加外出次数）" % cid,
			MINT if done_cy else (SLATE if locked_mat else PAPER),
			INK,
			func():
				# 02F 硬规则：回放/复看不计有效外出次数 (substantive_action = not is_replay)
				var r := ExcursionScript.complete_discovery(book, ck, not is_replay)
				_save_now()
				excursion_feedback = str(r.message)
				switch_tab(3)
		, Vector2(220, 52), 14))
