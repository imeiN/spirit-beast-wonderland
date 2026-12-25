extends Control
class_name AllAgeAcademyController
# 第五阶段：全龄学坊（6–15 岁全覆盖 · 严格满足契约 25 触控间距 >= 16pt 与即时落盘）
# 唯一四页签零嵌套：
# 0 自适应与12C/E | 1 画室十二实物(13E) | 2 初中30衔接(14E) | 3 分层与四域回访(08A-11A)

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const ReadAloudScript = preload("res://scripts/core/read_aloud_bridge.gd")
const LearningScript = preload("res://scripts/core/learning_engine.gd")
const PortfolioScript = preload("res://scripts/core/portfolio_review_engine.gd")
const AdaptiveScript = preload("res://scripts/core/adaptive_selector_engine.gd")
const StudioScript = preload("res://scripts/core/studio_artifacts_engine.gd")
const TieredScript = preload("res://scripts/core/tiered_voyage_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const SLATE = Color("d8e3dc")

const TAB_TITLES := ["自适应与12C/E", "画室十二实物", "初中30衔接", "分层与四域回访"]
const CLUSTER_PICKS := [
	["MATH_PART_WHOLE", "数学·等分"],
	["MATH_OPT_LP", "数学·优化"],
	["CN_MULTI_SOURCE", "语文·核证"],
	["EN_SHORT_READ", "英语·短读"],
	["LOG_COUNTEREXAMPLE", "逻辑·反例"]
]

signal closed()
signal blind_launch_requested(cluster_id: String, target_level: String, target_behavior: String)

var book = null
var active_tab: int = 0
var built: bool = false

# Tab 0 状态（含 12E L08 交互式条件开关）
var sel_cluster: String = "MATH_PART_WHOLE"
var sel_case_idx: int = 0
var l08_two_fams: bool = true
var l08_two_ctx: bool = true
var l08_day14_demo: bool = true
var l08_day21_unseen: bool = true
var adapt_feedback: String = "12C 五维度正交支持：切换点按、朗读或安静走绝不扣减学科评价，下一步只改一件事！"

# Tab 1 状态
var sel_lx: String = "LX01"
var studio_feedback: String = "13E 画室十二件实物：可任选演出来/自己做/找漏，先从正面亲手试再翻背面核对。"

# Tab 2 状态
var sel_group: String = "G1"
var junior_feedback: String = "14E 初中数学 30 衔接单元（U01–U30）：按先备逐项公开校准，正式掌握直连未见隔离盲测！"

# Tab 3 状态
var sel_tier_ch: String = "ch1"
var sel_realm: String = "D"
var g06_ruler: String = "copy_both"
var g06_route: String = "roam"
var voyage_feedback: String = "08A–10A 第一部三档免费切换零重复奖；11A 四域支持试验后暂存退出与 G06 四结局。"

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

func _hbox(sep: int = 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", maxi(sep, 16))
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

	var top_bar := _hbox(16)
	outer.add_child(top_bar)

	for i in TAB_TITLES.size():
		var tb := _btn(TAB_TITLES[i], SEA, PAPER, func(): switch_tab(i), Vector2(146, 52), 17)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(tb)
		tab_buttons.append(tb)

	top_bar.add_child(_btn("朗读摘要", MINT, INK, _on_read_aloud, Vector2(108, 52), 16))
	top_bar.add_child(_btn("返回群岛", INK, GOLD, close_panel, Vector2(114, 52), 17))

	var split := _hbox(16)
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

	status_lbl = _lbl("全龄学坊（6–15岁） · 480 份隔离盲测 · 12C/E 自适应 · 13E 画室实物 · 14E 初中衔接", SEA, 16)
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
	ReadAloudScript.sync_from_book(book)
	ReadAloudScript.speak(status_lbl.text if status_lbl != null else "")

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
			status_lbl.text = adapt_feedback
			_build_tab_adaptive()
		1:
			status_lbl.text = studio_feedback
			_build_tab_studio()
		2:
			status_lbl.text = junior_feedback
			_build_tab_junior()
		3:
			status_lbl.text = voyage_feedback
			_build_tab_voyage()

# ==============================================================================
# Tab 0: 12C 自适应选题与 12E 作品里的下一步
# ==============================================================================
func _add_pref_cycle_btn(dim: String, title_cn: String, keys: Array, labels: Dictionary, cur_val: String, bg: Color = PAPER):
	var next_val: String = str(keys[(keys.find(cur_val) + 1) % keys.size()])
	left_box.add_child(_btn("%s：%s（点此切换）" % [title_cn, str(labels.get(cur_val, cur_val))], bg, INK, func():
		var r := AdaptiveScript.set_preference(book, dim, next_val)
		_save_now()
		adapt_feedback = str(r.message)
		switch_tab(0)
	, Vector2(240, 52), 15))

func _build_tab_adaptive():
	var st := AdaptiveScript.get_state(book)
	left_box.add_child(_lbl("12C 五维度正交支持偏好（切换零惩罚）", INK, 19))
	_add_pref_cycle_btn("representation", "表示方式", ["footprints", "table", "text", "variable"], AdaptiveScript.REPRESENTATION_MODES, str(st.get("representation", "footprints")))
	_add_pref_cycle_btn("reading_channel", "阅读通道", ["read_aloud", "short_text", "self_read"], AdaptiveScript.READING_CHANNELS, str(st.get("reading_channel", "read_aloud")))
	_add_pref_cycle_btn("input_mode", "操作方式", ["tap_twice", "drag", "slow_freeze"], AdaptiveScript.INPUT_MODES, str(st.get("input_mode", "tap_twice")))
	var wl_cur := str(st.get("willingness", "try_self"))
	_add_pref_cycle_btn("willingness", "当前意愿", ["try_self", "demo_first", "quiet_walk"], AdaptiveScript.WILLINGNESS_MODES, wl_cur, GOLD if wl_cur == "quiet_walk" else MINT)

	left_box.add_child(_lbl("12E 三名孩子作品案例", SEA, 17))
	for i in AdaptiveScript.CASE_ARCHETYPES.size():
		var c_item: Dictionary = AdaptiveScript.CASE_ARCHETYPES[i]
		var ci: int = i
		left_box.add_child(_btn(str(c_item.name), GOLD if sel_case_idx == ci else PAPER, INK, func():
			sel_case_idx = ci
			adapt_feedback = "12E 下次启动提示语：「%s」" % str(c_item.resume_prompt)
			switch_tab(0)
		, Vector2(240, 52), 15))

	var rec := AdaptiveScript.recommend_next_step(book, sel_cluster)
	var cur_lvl := AdaptiveScript.get_cluster_level(book, sel_cluster)
	right_box.add_child(_lbl("12C 单簇实时自适应选题（LV1–LV6 盲测直连）", INK, 20))
	var row_cl1 := _hbox(16)
	for pair in CLUSTER_PICKS.slice(0, 3):
		var cid_k: String = pair[0]
		var bc := _btn(pair[1], GOLD if sel_cluster == cid_k else PAPER, INK, func():
			sel_cluster = cid_k
			switch_tab(0)
		, Vector2(96, 52), 15)
		bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_cl1.add_child(bc)
	right_box.add_child(row_cl1)

	var row_cl2 := _hbox(16)
	for pair2 in CLUSTER_PICKS.slice(3, 5):
		var cid_k2: String = pair2[0]
		var bc2 := _btn(pair2[1], GOLD if sel_cluster == cid_k2 else PAPER, INK, func():
			sel_cluster = cid_k2
			switch_tab(0)
		, Vector2(96, 52), 15)
		bc2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_cl2.add_child(bc2)
	right_box.add_child(row_cl2)

	var cl_label := str(LearningScript.CORE_CLUSTERS.get(sel_cluster, {}).get("label", sel_cluster))
	right_box.add_child(_lbl("当前能力簇：%s · 当前档：%s · 下一步建议档：%s" % [cl_label, cur_lvl, str(rec.target_level)], INK, 16))
	right_box.add_child(_lbl("给孩子的话：%s\n给家长的依据：%s" % [str(rec.child_note), str(rec.parent_reason)], SEA, 15))

	for lv_row_items in [[["LV1", "启蒙LV1"], ["LV2", "低段LV2"], ["LV3", "中段LV3"]], [["LV4", "高段LV4"], ["LV5", "初中LV5"], ["LV6", "拔高LV6"]]]:
		var row_lv := _hbox(16)
		for lv_btn in lv_row_items:
			var lvk: String = lv_btn[0]
			var bl := _btn(lv_btn[1], MINT if cur_lvl == lvk else PAPER, INK, func():
				var r := AdaptiveScript.apply_level_decision(book, sel_cluster, lvk, false)
				_save_now()
				adapt_feedback = str(r.message)
				switch_tab(0)
			, Vector2(88, 52), 14)
			bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_lv.add_child(bl)
		right_box.add_child(row_lv)

	var row_act := _hbox(16)
	var b_slip := _btn("刚才手滑（豁免失误）", PAPER, INK, func():
		var r := AdaptiveScript.revert_last_motor_slip(book, sel_cluster)
		if book != null and book.profile().has("learning_ledger"):
			PortfolioScript.recalculate_cluster(book.profile().learning_ledger, sel_cluster)
		_save_now()
		adapt_feedback = str(r.message)
		switch_tab(0)
	, Vector2(140, 52), 14)
	b_slip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_act.add_child(b_slip)
	var b_dec := _btn("暂不升档（原线照走）", PAPER, INK, func():
		var r := AdaptiveScript.apply_level_decision(book, sel_cluster, cur_lvl, true)
		_save_now()
		adapt_feedback = str(r.message)
		switch_tab(0)
	, Vector2(140, 52), 14)
	b_dec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_act.add_child(b_dec)
	right_box.add_child(row_act)

	right_box.add_child(_btn("▶ 按推荐档 (%s) 立即开启本簇隔离盲测" % str(rec.target_level), GOLD, INK, func():
		var target_lv := str(rec.target_level)
		close_panel()
		blind_launch_requested.emit(sel_cluster, target_lv, "")
	, Vector2(280, 54), 16))

	var arch: Dictionary = AdaptiveScript.CASE_ARCHETYPES[sel_case_idx]
	right_box.add_child(_lbl("12E 试排剖析 · %s" % str(arch.name), INK, 18))
	right_box.add_child(_lbl("原始行为：%s\n下一步只改一件事：%s\n保护红线：%s" % [str(arch.behavior), str(arch.next_single_change), str(arch.guardrail)], SEA, 15))

	# 12E L08 证据时间线实时条件切换器（覆盖 12E 文末四个反例条件！）
	var fams_in := [
		{"fam": "A", "ok": true}, {"fam": "A", "ok": false},
		{"fam": "B" if l08_two_fams else "A", "ok": true},
		{"fam": "A", "ok": true},
		{"fam": "B" if l08_two_fams else "A", "ok": true}
	]
	var ctx_in := ["ctx1", "ctx2" if l08_two_ctx else "ctx1"]
	var d14_ev := "l08_full_demo" if l08_day14_demo else "unrelated_lx05_english"
	var d21_ev := "unseen_formal_pass" if l08_day21_unseen else "teach_on_original"
	var tl := AdaptiveScript.audit_12e_l08_timeline(fams_in, ctx_in, d14_ev, d21_ev, 11)
	right_box.add_child(_lbl("12E L08 证据试演：独立=%s · 迁移=%s · 最早复测第%d日 · 第21日稳定=%s" % [
		"是" if tl.independent_met else "否",
		"是" if tl.transfer_met else "否",
		int(tl.earliest_retest_day),
		"是" if tl.day21_certified else "否"
	], INK, 15))
	var row_l08a := _hbox(16)
	var b_f := _btn("五题窗口：跨两族" if l08_two_fams else "五题窗口：仅单族", MINT if l08_two_fams else PAPER, INK, func():
		l08_two_fams = not l08_two_fams
		switch_tab(0)
	, Vector2(140, 52), 14)
	b_f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_l08a.add_child(b_f)
	var b_c := _btn("迁移：双情境" if l08_two_ctx else "迁移：同情境", MINT if l08_two_ctx else PAPER, INK, func():
		l08_two_ctx = not l08_two_ctx
		switch_tab(0)
	, Vector2(140, 52), 14)
	b_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_l08a.add_child(b_c)
	right_box.add_child(row_l08a)

	var row_l08b := _hbox(16)
	var b_d14 := _btn("第14日：看L08示范" if l08_day14_demo else "第14日：仅听英语LX05", GOLD if l08_day14_demo else PAPER, INK, func():
		l08_day14_demo = not l08_day14_demo
		switch_tab(0)
	, Vector2(140, 52), 14)
	b_d14.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_l08b.add_child(b_d14)
	var b_d21 := _btn("第21日：未见正式题" if l08_day21_unseen else "第21日：原图教人", MINT if l08_day21_unseen else PAPER, INK, func():
		l08_day21_unseen = not l08_day21_unseen
		switch_tab(0)
	, Vector2(140, 52), 14)
	b_d21.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_l08b.add_child(b_d21)
	right_box.add_child(row_l08b)

# ==============================================================================
# Tab 1: 13E 画室寄回的十二件实物 (LX01–LX12)
# ==============================================================================
func _build_tab_studio():
	var sm := StudioScript.get_summary(book)
	var st := StudioScript.get_state(book)
	var cur_mode := str(st.get("play_mode", "do_self"))
	var pub_copy := bool(st.get("use_public_copy", true))
	left_box.add_child(_lbl("13E 画室十二件实物（已核 %d / %d）" % [int(sm.passed), int(sm.total)], INK, 19))
	var row_m := _hbox(16)
	for mk in ["act_out", "do_self", "spot_bug"]:
		var m_id: String = mk
		var bm := _btn(str(StudioScript.PLAY_MODES[m_id]), GOLD if cur_mode == m_id else PAPER, INK, func():
			var r := StudioScript.set_play_mode(book, m_id)
			_save_now()
			studio_feedback = str(r.message)
			switch_tab(1)
		, Vector2(88, 52), 14)
		bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_m.add_child(bm)
	left_box.add_child(row_m)

	left_box.add_child(_btn(
		"来源：公共实物副本（点此切换）" if pub_copy else "来源：经允许的作者副本（点此切换）",
		MINT if pub_copy else PAPER, INK,
		func():
			var r := StudioScript.toggle_public_copy(book)
			_save_now()
			studio_feedback = str(r.message)
			switch_tab(1)
	, Vector2(240, 52), 14))

	for lx_id in StudioScript.ARTIFACT_IDS:
		var meta: Dictionary = StudioScript.ARTIFACTS[lx_id]
		var rec: Dictionary = st.tried.get(lx_id, {})
		var tag := " [已核]" if bool(rec.get("passed", false)) else (" [已翻背]" if bool(rec.get("back_unlocked", false)) else "")
		var bg := GOLD if lx_id == sel_lx else (MINT if bool(rec.get("passed", false)) else PAPER)
		var lid: String = lx_id
		left_box.add_child(_btn(
			"%s · %s%s" % [str(meta.subject_label), str(meta.title), tag],
			bg, INK,
			func():
				sel_lx = lid
				switch_tab(1)
		, Vector2(240, 52), 15))

	var cur: Dictionary = StudioScript.ARTIFACTS[sel_lx]
	var cur_rec: Dictionary = st.tried.get(sel_lx, {})
	right_box.add_child(_lbl("%s（%s · %s）" % [str(cur.title), str(cur.subject_label), str(cur.code)], INK, 21))
	right_box.add_child(_lbl("正面材料：%s" % str(cur.front), INK, 16))
	right_box.add_child(_lbl("核对记录：%s" % studio_feedback, SEA, 15))

	for ch in cur.choices:
		var cid_c: String = str(ch.id)
		var lid_c: String = sel_lx
		var rev_k := "trans_pair_01_05" if (sel_lx == "LX01" or sel_lx == "LX05") else ""
		right_box.add_child(_btn(
			str(ch.label),
			MINT if (bool(cur_rec.get("passed", false)) and bool(ch.correct)) else PAPER,
			INK,
			func():
				var r := StudioScript.attempt_artifact(book, lid_c, cid_c, rev_k)
				_save_now()
				studio_feedback = str(r.message)
				switch_tab(1)
		, Vector2(240, 52), 15))

	if bool(cur_rec.get("back_unlocked", false)):
		right_box.add_child(_lbl("背面核对（公开教学）：%s" % str(cur.back_verify), SEA, 15))
		right_box.add_child(_lbl("还想继续时改变一件事：%s" % str(cur.perturb), INK, 15))
		var p_done: bool = bool(cur_rec.get("perturb_checked", false))
		var lid_p: String = sel_lx
		right_box.add_child(_btn(
			"已完成「改变一件事」变式追问 ✓" if p_done else "记录完成「改变一件事」变式追问",
			MINT if p_done else GOLD, INK,
			func():
				var r := StudioScript.mark_perturb_checked(book, lid_p)
				_save_now()
				studio_feedback = str(r.message)
				switch_tab(1)
		, Vector2(240, 52), 15))
	else:
		right_box.add_child(_lbl("背面核对卡当前合着：先选上方一项亲手试一次即自动翻开！", SEA, 15))

	if sel_lx == "LX08":
		var b1 := StudioScript.compute_lx08_curtain_bounds(20, 4, 1)
		var b2 := StudioScript.compute_lx08_curtain_bounds(20, 5, 3)
		right_box.add_child(_lbl("实时上下界验算：外排 4/5 褪 → [%d, %d]；三排补样(1褪2未褪) → [%d, %d]" % [
			int(b1.min_faded), int(b1.max_faded), int(b2.min_faded), int(b2.max_faded)
		], INK, 15))
	elif sel_lx == "LX10":
		var s10 := StudioScript.simulate_lx10_scroll(1, 2, 6, 6)
		right_box.add_child(_lbl("卷轴落点实测：%s · 踩到6=%s · 越界=%s" % [str(s10.visited), "是" if s10.hit_stop else "否", "是" if s10.overshot else "否"], INK, 15))
	elif sel_lx == "LX11":
		var sync_r := StudioScript.simulate_lx11_windows(true, false, true)
		var bug_r := StudioScript.simulate_lx11_windows(true, false, false)
		right_box.add_child(_lbl("同步快照：左=%s 右=%s | 顺序覆写错例：左=%s 右=%s" % [
			"开" if sync_r.left else "关", "开" if sync_r.right else "关",
			"开" if bug_r.left else "关", "开" if bug_r.right else "关"
		], INK, 15))

# ==============================================================================
# Tab 2: 14E 初中数学三十个衔接单元 (U01–U30)
# ==============================================================================
func _build_tab_junior():
	var st := AdaptiveScript.get_state(book)
	var v_cnt: int = st.junior_verified.size()
	left_box.add_child(_lbl("14E 初中数学 30 衔接单元（%d / 30）" % v_cnt, INK, 19))
	left_box.add_child(_lbl("按表中直接先备逐项公开校准；正式评估使用完全未见的 60 题独立盲测库。", SEA, 14))
	for grp in AdaptiveScript.JUNIOR_GROUPS:
		var gid: String = str(grp.id)
		var g_done := 0
		for uid in grp.units:
			if bool(st.junior_verified.get(uid, false)):
				g_done += 1
		left_box.add_child(_btn(
			"%s (%d/10)" % [str(grp.name), g_done],
			GOLD if sel_group == gid else (MINT if g_done >= 10 else PAPER),
			INK,
			func():
				sel_group = gid
				switch_tab(2)
		, Vector2(240, 54), 15))

	left_box.add_child(_lbl("跨组专题路线（按兴趣探索，先备逐项核）", SEA, 16))
	for pk in AdaptiveScript.JUNIOR_PATHS:
		var pm: Dictionary = AdaptiveScript.JUNIOR_PATHS[pk]
		left_box.add_child(_lbl("• %s：%s" % [str(pm.name), " → ".join(pm.stops)], INK, 14))

	var cur_grp: Dictionary = AdaptiveScript.JUNIOR_GROUPS[0]
	for grp in AdaptiveScript.JUNIOR_GROUPS:
		if str(grp.id) == sel_group:
			cur_grp = grp
			break
	right_box.add_child(_lbl(str(cur_grp.name), INK, 20))
	right_box.add_child(_lbl("核验反馈：%s" % junior_feedback, SEA, 15))

	for uid in cur_grp.units:
		var u: Dictionary = AdaptiveScript.JUNIOR_UNITS[uid]
		var done_u: bool = bool(st.junior_verified.get(uid, false))
		var miss_u := AdaptiveScript.check_14e_prereqs(book, uid)
		var badge := " [已校准]" if done_u else (" [待先备:%s]" % ",".join(miss_u) if not miss_u.is_empty() else "")
		right_box.add_child(_lbl("• %s %s（先备：%s）%s — %s" % [
			uid, str(u.title), "、".join(u.prereqs), badge, str(u.task)
		], INK, 15))
		var row_u := _hbox(16)
		var uk: String = uid
		var uc: String = str(u.cluster)
		var b_ver := _btn("公开校准 %s" % uk, MINT if done_u else (SLATE if not miss_u.is_empty() else PAPER), INK, func():
			var r := AdaptiveScript.verify_14e_unit(book, uk, true)
			_save_now()
			junior_feedback = str(r.message)
			switch_tab(2)
		, Vector2(120, 52), 14)
		b_ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_u.add_child(b_ver)
		var b_tst := _btn("做 %s 未见盲测" % uk, GOLD, INK, func():
			close_panel()
			blind_launch_requested.emit(uc, "LV5", uk)
		, Vector2(120, 52), 14)
		b_tst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_u.add_child(b_tst)
		right_box.add_child(row_u)

# ==============================================================================
# Tab 3: 08A–10A 第一部三档分层玩法 + 11A 远航四域回访 (D01–G06)
# ==============================================================================
func _build_tab_voyage():
	var st := TieredScript.get_state(book)
	var cur_tier: String = TieredScript.get_part1_tier(book)
	left_box.add_child(_lbl("08A–10A 第一部三章分层档位", INK, 19))
	for tk in ["starter", "standard", "challenge"]:
		var tk_k: String = tk
		left_box.add_child(_btn(
			str(TieredScript.TIER_LABELS[tk_k]),
			GOLD if cur_tier == tk_k else PAPER,
			INK,
			func():
				var r := TieredScript.set_part1_tier(book, tk_k)
				_save_now()
				voyage_feedback = str(r.message)
				switch_tab(3)
		, Vector2(240, 52), 15))

	left_box.add_child(_lbl("11A 远航四域 24 场回访（D/E → F → G）", SEA, 17))
	for rid in TieredScript.REALM_ORDER:
		var rm: Dictionary = TieredScript.REALMS[rid]
		var unlocked := TieredScript.is_realm_unlocked(book, rid)
		var dn := TieredScript.realm_completed_count(book, rid)
		var rk: String = rid
		left_box.add_child(_btn(
			"%s (%d/6)%s" % [str(rm.name), dn, "" if unlocked else " [待前置]"],
			GOLD if sel_realm == rk else (MINT if dn >= 6 else (PAPER if unlocked else SLATE)),
			INK,
			func():
				sel_realm = rk
				switch_tab(3)
		, Vector2(240, 52), 15))

	right_box.add_child(_lbl("分层与四域反馈：%s" % voyage_feedback, SEA, 15))
	right_box.add_child(_lbl("08A–10A 三章分层代表点（已核 %d / 9 · 零重复奖励）" % st.get("tiered_verified", []).size(), INK, 18))
	var row_ch := _hbox(16)
	for ck_pair in [["ch1", "08A晨曦"], ["ch2", "09A四时"], ["ch3", "10A镜海"]]:
		var ck: String = ck_pair[0]
		var bch := _btn(ck_pair[1], GOLD if sel_tier_ch == ck else PAPER, INK, func():
			sel_tier_ch = ck
			switch_tab(3)
		, Vector2(96, 52), 14)
		bch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_ch.add_child(bch)
	right_box.add_child(row_ch)

	var spot_ch: Dictionary = TieredScript.TIERED_SPOTLIGHTS[sel_tier_ch]
	for node_item in spot_ch.nodes:
		var nid: String = str(node_item.id)
		var v_done: bool = nid in st.get("tiered_verified", [])
		right_box.add_child(_lbl("• %s 起步：%s | 进阶：%s" % [nid, str(node_item.starter), str(node_item.challenge)], INK, 14))
		right_box.add_child(_btn(
			"%s 分层算理已核验 ✓" % nid if v_done else "核验 %s 分层对照（零重复奖）" % nid,
			MINT if v_done else PAPER, INK,
			func():
				var r := TieredScript.mark_tiered_spotlight(book, nid)
				_save_now()
				voyage_feedback = "已完成 %s 分层对照核验（%d / 9，零重复发奖）。" % [nid, int(r.count)]
				switch_tab(3)
		, Vector2(220, 52), 14))

	var rm_cur: Dictionary = TieredScript.REALMS[sel_realm]
	var unlocked_cur := TieredScript.is_realm_unlocked(book, sel_realm)
	var trials_map: Dictionary = st.get("realms_trials", {})
	right_box.add_child(_lbl("11A %s（%s）" % [str(rm_cur.name), str(rm_cur.gate)], INK, 20))
	if sel_realm == "D":
		var d05_all := TieredScript.solve_11a_d05_cars(70, 999)
		var d05_cap := TieredScript.solve_11a_d05_cars(70, 4)
		right_box.add_child(_lbl("D05 双型装 70 实时解：%d 组（限大车 ≤ 4 时仅剩 %d 组：14小2大）" % [d05_all.size(), d05_cap.size()], SEA, 15))
	elif sel_realm == "F":
		var f02_ok := TieredScript.evaluate_11a_f02_budget(2, 1, 0, 12)
		var f02_over := TieredScript.evaluate_11a_f02_budget(1, 2, 0, 12)
		var f05_p := TieredScript.evaluate_11a_f05_schedule(2)
		var f05_s := TieredScript.evaluate_11a_f05_schedule(1)
		right_box.add_child(_lbl("F02 12筹：两普一宽=%d筹(余%d) / 两宽一普=%d筹超支 | F05：双机并行%d日 vs 单机串行%d日" % [
			int(f02_ok.cost), int(f02_ok.remaining), int(f02_over.cost), int(f05_p.days), int(f05_s.days)
		], SEA, 15))

	for ep in rm_cur.episodes:
		var eid: String = str(ep.id)
		var done_ep: bool = bool(st.realms_done.get(eid, false))
		var staged_ep: bool = bool(trials_map.get(eid, false))
		var st_tag := " [已交付]" if done_ep else (" [已试验暂存]" if staged_ep else "")
		right_box.add_child(_lbl("• %s%s — %s" % [str(ep.title), st_tag, str(ep.summary)], INK, 15))
		var ek: String = eid
		if ek == "G06":
			var row_g1 := _hbox(16)
			for rp in [["give_original", "交出原尺（留常用尺）"], ["copy_both", "与小满共同复制新尺"]]:
				var rk_g: String = rp[0]
				var bg1 := _btn(rp[1], GOLD if g06_ruler == rk_g else PAPER, INK, func():
					g06_ruler = rk_g
					switch_tab(3)
				, Vector2(130, 52), 14)
				bg1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_g1.add_child(bg1)
			right_box.add_child(row_g1)
			var row_g2 := _hbox(16)
			for rtp in [["roam", "选择巡游远航"], ["academy", "选择留校带徒"]]:
				var rtk: String = rtp[0]
				var bg2 := _btn(rtp[1], MINT if g06_route == rtk else PAPER, INK, func():
					g06_route = rtk
					switch_tab(3)
				, Vector2(130, 52), 14)
				bg2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row_g2.add_child(bg2)
			right_box.add_child(row_g2)
			right_box.add_child(_btn(
				"G06 返乡投船已礼成 ✓" if done_ep else "确认 G06 尺与路线结局（零清档）",
				MINT if done_ep else (GOLD if unlocked_cur else SLATE), INK,
				func():
					var r := TieredScript.record_g06_finale(book, g06_ruler, g06_route)
					_save_now()
					voyage_feedback = str(r.message)
					switch_tab(3)
			, Vector2(240, 52), 15))
		else:
			var row_ep := _hbox(16)
			var b_try := _btn("已试验暂存 ✓" if staged_ep else "先做试验（可退出）", MINT if staged_ep else (PAPER if unlocked_cur else SLATE), INK, func():
				var r := TieredScript.stage_realm_trial(book, ek)
				_save_now()
				voyage_feedback = str(r.message)
				switch_tab(3)
			, Vector2(130, 52), 14)
			b_try.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_ep.add_child(b_try)
			var b_fin := _btn("正式交付 ✓" if done_ep else "交付 %s" % ek, MINT if done_ep else (GOLD if unlocked_cur else SLATE), INK, func():
				var r := TieredScript.complete_realm_episode(book, ek)
				_save_now()
				voyage_feedback = str(r.message)
				switch_tab(3)
			, Vector2(120, 52), 14)
			b_fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_ep.add_child(b_fin)
			right_box.add_child(row_ep)
