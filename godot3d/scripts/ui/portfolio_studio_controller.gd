extends Control
class_name PortfolioStudioController
# 第三阶段方向 B：个人学习档案、30 簇能力星图、家长可读成长报告、05E 自创图样盲试与 01E 小学六年愿望册。
# 4 页签零嵌套：
# 0 能力星图与复核 (12B/12D) | 1 家长档案与争议 (12B) | 2 自创图样盲试 (05E) | 3 六年个人愿望册 (01E)

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")
const PortfolioScript = preload("res://scripts/core/portfolio_review_engine.gd")
const PatternScript = preload("res://scripts/core/pattern_blind_test_engine.gd")
const WishbookScript = preload("res://scripts/core/wishbook_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")
const SLATE = Color("d8e3dc")

const TAB_TITLES := ["能力星图与复核", "家长档案与简报", "自创图样盲试", "六年个人愿望册"]
const PIECE_BADGES := ["①", "②", "③", "④", "⑤", "⑥", "⑦", "⑧"]

signal closed()
signal blind_assessment_requested(cluster_id: String)

var book = null
var active_tab: int = 0
var built: bool = false

# Tab 0 状态
var selected_domain: String = "math"
var selected_cluster: String = "MATH_COMBINATORICS"
var why_text: String = ""

# Tab 1 状态
var clear_confirm_armed: bool = false
var last_exported_md: String = ""

# Tab 2 (05E 4×4 木框) 状态
var pat_mode: String = "tile" # "window" | "tile"
var pat_blind_mode: bool = false
var pat_windows: Array = [0, 14] # 默认载入 BAG_02 引线（6 解）
var pat_author_dominoes: Array = []
var pat_tester_dominoes: Array = []
var pat_start_cell: int = -1
var pat_intent: String = "find_one"
var pat_title: String = "引线 · 试作框"
var pat_active_pattern_id: String = ""
var pat_feedback: String = "先点一格再点相邻格缝出两格布条；点旧布可拆一片；点「定图开窗」可增减最多 6 扇窗。"

# Tab 3 (01E 愿望册) 状态
var wb_selected_entry: String = "WB_G1_MAP"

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
		var border_col: Color = Color("c4d8ce") if bg == PAPER else Color("ffffff55")
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 14, border_col))
	b.pressed.connect(on_press)
	return b

func _lbl(txt: String, col: Color = INK, sz: int = 17) -> Label:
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
	left_scroll.size_flags_stretch_ratio = 0.45
	split.add_child(left_scroll)

	left_box = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 16)
	left_scroll.add_child(left_box)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.55
	right_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(right_scroll)

	right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 16)
	right_scroll.add_child(right_box)

	status_lbl = _lbl("个人学习档案 · 零时间衰减 · 仅本机保存", SEA, 17)
	outer.add_child(status_lbl)

func open_studio(book_ref, tab_idx: int = 0):
	_ensure_built()
	book = book_ref
	clear_confirm_armed = false
	visible = true
	switch_tab(clampi(tab_idx, 0, TAB_TITLES.size() - 1))

func close_panel():
	pat_blind_mode = false
	pat_start_cell = -1
	visible = false
	SfxScript.play("click")
	closed.emit()

func switch_tab(tab_idx: int):
	active_tab = clampi(tab_idx, 0, TAB_TITLES.size() - 1)
	clear_confirm_armed = false
	pat_blind_mode = false
	pat_start_cell = -1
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
		0: _build_tab_star_map()
		1: _build_tab_parent_report()
		2: _build_tab_pattern_studio()
		3: _build_tab_wishbook()

func _state_glyph(st: String) -> String:
	match st:
		"unseen": return "○"
		"exposed", "practiced": return "◔"
		"independent": return "◑"
		"can_transfer": return "◕"
		_: return "★"

# ========== Tab 0: 30 核心能力簇星图与 12D 间隔复习队列 ==========
func _build_tab_star_map():
	var ledger: Dictionary = PortfolioScript.ensure_portfolio_fields(book.profile().learning_ledger)
	var smap: Dictionary = PortfolioScript.get_star_map_summary(ledger)
	var queue: Dictionary = PortfolioScript.build_review_queue(ledger)
	var by_dom: Dictionary = smap.by_domain

	left_box.add_child(_lbl("30 核心能力簇星图（按五大学科浏览）", INK, 20))
	for dom_key in ["math", "chinese", "english", "science", "logic"]:
		var dk: String = dom_key
		var items: Array = by_dom.get(dk, [])
		var active_cnt: int = 0
		for it in items:
			if str(it.state) != "unseen":
				active_cnt += 1
		var on: bool = dk == selected_domain
		left_box.add_child(_btn(
			"%s（已点亮 %d / %d）" % [str(PortfolioScript.DOMAIN_LABELS[dk]), active_cnt, items.size()],
			GOLD if on else SEA,
			INK if on else PAPER,
			func():
				selected_domain = dk
				if not items.is_empty():
					selected_cluster = str(items[0].cluster_id)
				why_text = ""
				SfxScript.play("click")
				_refresh()
		, Vector2(240, 52), 17))

	left_box.add_child(_lbl("12D 间隔复核柔和邀请（每次默认至多 1 件，零逾期催促）", SEA, 18))
	var primary: Dictionary = queue.get("primary_invite", {})
	if primary.is_empty():
		left_box.add_child(_lbl("今天暂无到期复测邀请，可以自在探索或从右侧星图自选挑战。", INK, 16))
	else:
		var pcid: String = str(primary.cluster_id)
		var merge_txt: String = "（已合并早期抽检）" if bool(primary.get("merged_overdue", false)) else ""
		left_box.add_child(_btn("★ 接受今日复核：%s%s" % [str(primary.label), merge_txt], MINT, INK, func():
			ledger["last_review_cluster"] = pcid
			book.save()
			close_panel()
			blind_assessment_requested.emit(pcid)
		, Vector2(260, 54), 17))
	var opt_q: Array = queue.get("optional_queue", [])
	if not opt_q.is_empty():
		left_box.add_child(_lbl("其余可选备选队列（%d 项，绝不催促）：" % opt_q.size(), SEA, 15))
		for oq in opt_q.slice(0, 2):
			var ocid: String = str(oq.cluster_id)
			left_box.add_child(_btn("○ 自选复核：%s" % str(oq.label), PAPER, INK, func():
				ledger["last_review_cluster"] = ocid
				book.save()
				close_panel()
				blind_assessment_requested.emit(ocid)
			, Vector2(260, 52), 15))

	left_box.add_child(_btn("问问：为什么今天没给我测这一项？", PAPER, INK, func():
		why_text = PortfolioScript.explain_why_not_tested(ledger, selected_cluster)
		SfxScript.play("click")
		_set_status(why_text)
		_refresh()
	, Vector2(260, 52), 17))

	# 右侧：当前学科星图清单 + 选中能力簇详情
	var dom_items: Array = by_dom.get(selected_domain, [])
	right_box.add_child(_lbl("%s · 能力簇星图（形状 + 文字双编码，离线永不降星）" % str(PortfolioScript.DOMAIN_LABELS[selected_domain]), INK, 19))
	for item in dom_items:
		var cid: String = str(item.cluster_id)
		var is_sel: bool = cid == selected_cluster
		var st_str: String = str(item.state)
		var glyph: String = _state_glyph(st_str)
		var note_tag: String = " · 附注" if not item.notes.is_empty() else ""
		var bg: Color = GOLD if is_sel else (MINT if st_str != "unseen" else PAPER)
		right_box.add_child(_btn(
			"%s %s [%s]%s" % [glyph, str(item.label), str(item.state_label), note_tag],
			bg, INK,
			func():
				selected_cluster = cid
				why_text = PortfolioScript.explain_why_not_tested(ledger, cid)
				SfxScript.play("click")
				_refresh()
		, Vector2(360, 52), 16))

	var sel_info: Dictionary = Learning.CORE_CLUSTERS.get(selected_cluster, {"label": selected_cluster})
	var sel_meta: Dictionary = PortfolioScript.ensure_cluster_meta(ledger, selected_cluster)
	var sel_c: Dictionary = ledger.clusters.get(selected_cluster, {})
	right_box.add_child(_lbl("选中项：%s（%s）" % [str(sel_info.label), selected_cluster], SEA, 18))
	right_box.add_child(_lbl("当前有效态：%s · 历史最高态：%s · 跨情境迁移：%d 次" % [
		str(PortfolioScript.STATE_LABELS.get(str(sel_c.get("state", "unseen")), "未接触")),
		str(PortfolioScript.STATE_LABELS.get(str(sel_meta.get("historical_peak_state", "unseen")), "未接触")),
		sel_c.get("transfers_passed", []).size()
	], INK, 16))
	if why_text != "":
		right_box.add_child(_lbl("系统说明：" + why_text, SEA, 16))
	right_box.add_child(_btn("▶ 打开本能力簇隔离盲测（blind_reserved）", GOLD, INK, func():
		close_panel()
		blind_assessment_requested.emit(selected_cluster)
	, Vector2(340, 54), 17))

# ========== Tab 1: 12B 家长可读成长简报、作品夹与争议复核 ==========
func _build_tab_parent_report():
	var ledger: Dictionary = PortfolioScript.ensure_portfolio_fields(book.profile().learning_ledger)
	var works: Array = PortfolioScript.collect_child_works(book)

	left_box.add_child(_lbl("孩子作品夹（孩子决定每件是否展示，零公开榜单）", INK, 19))
	if works.is_empty():
		left_box.add_child(_lbl("目前作品夹为空：去邮局、借风夜市、05E 木框或愿望册留下第一件作品吧。", SEA, 16))
	else:
		for w in works.slice(0, 6):
			var wid: String = str(w.work_id)
			var vis: String = str(w.visibility)
			var vis_lbl: String = "本档案展示" if vis == "portfolio" else ("仅自己看" if vis == "self_only" else "已收起")
			var nxt_vis: String = "self_only" if vis == "portfolio" else ("archived" if vis == "self_only" else "portfolio")
			left_box.add_child(_btn(
				"%s [%s]（点切换可见）" % [str(w.title), vis_lbl],
				MINT if vis == "portfolio" else PAPER, INK,
				func():
					PortfolioScript.set_work_visibility(book, wid, nxt_vis)
					book.save()
					SfxScript.play("click")
					_set_status("作品可见范围已切换，绝不贴出未公开盲测材料。")
					_refresh()
			, Vector2(260, 52), 16))

	left_box.add_child(_lbl("家庭关注偏好（仅微调候选顺序，绝不强制）", SEA, 18))
	var cur_focus: String = str(ledger.get("family_focus", "balanced"))
	var focus_order := ["balanced", "math", "chinese", "english", "science", "logic"]
	var next_focus: String = focus_order[(focus_order.find(cur_focus) + 1) % focus_order.size()]
	left_box.add_child(_btn("当前偏好：%s（点切换）" % str(PortfolioScript.FAMILY_FOCUS_LABELS.get(cur_focus, cur_focus)), PAPER, INK, func():
		ledger["family_focus"] = next_focus
		book.save()
		SfxScript.play("click")
		_refresh()
	, Vector2(260, 52), 16))

	left_box.add_child(_btn("导出家长可读成长简报 (.md · 零打分)", GOLD, INK, func():
		last_exported_md = PortfolioScript.generate_parent_report_markdown(book)
		PortfolioScript.trigger_web_report_download(last_exported_md)
		SfxScript.play("bookmark")
		_set_status("已生成家长可读 Markdown 简报（%d 字，零总分/零百分比/零盲测原题）。" % last_exported_md.length())
		_refresh()
	, Vector2(260, 54), 17))

	var clr_caption: String = "再次点击确认：仅清空学习证据（保留冒险/徽章/伙伴）" if clear_confirm_armed else "重置学习档案（仅清学习证据，保留冒险与作品）"
	left_box.add_child(_btn(clr_caption, CORAL if clear_confirm_armed else SLATE, PAPER if clear_confirm_armed else INK, func():
		if not clear_confirm_armed:
			clear_confirm_armed = true
			_set_status("二次确认：将仅清除本档学习证据与推导态，冒险进度、徽章、伙伴和作品全部保留。")
			_refresh()
		else:
			clear_confirm_armed = false
			var res: Dictionary = PortfolioScript.clear_learning_records_only(book)
			book.save()
			SfxScript.play("click")
			_set_status("已清空学习证据（旧题历史标为未知），完整保留徽章 %d 枚与伙伴 %d 只。" % [int(res.preserved_badges), int(res.preserved_pets)])
			_refresh()
	, Vector2(260, 52), 15))

	# 右侧：家长五列事实简报 + 近期证据争议复核
	right_box.add_child(_lbl("家长事实简报（不给总分/百分比 · 每句可追溯）", INK, 19))
	right_box.add_child(_lbl("学期末三句话（01E）：" + WishbookScript.generate_semester_three_sentences(book), SEA, 16))
	var rows: Array = PortfolioScript.build_parent_report_rows(book)
	for r in rows.slice(0, 5):
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style_box(PAPER, 14, Color("c4d8ce")))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 16)
		card.add_child(cv)
		cv.add_child(_lbl("%s — 【%s】" % [str(r.project), str(r.step)], INK, 17))
		cv.add_child(_lbl("依据：%s" % str(r.basis), SEA, 15))
		cv.add_child(_lbl("此时还不能推断：%s" % str(r.cannot_infer), INK, 15))
		cv.add_child(_lbl("适合一起问：%s" % str(r.prompt_question), SEA, 15))
		right_box.add_child(card)

	right_box.add_child(_lbl("最近只追加学习证据（家长可标争议，自动重算并留原记录）", INK, 18))
	var ev_log: Array = ledger.get("evidence_log", [])
	if ev_log.is_empty():
		right_box.add_child(_lbl("尚无证据记录。去完成一次隔离盲测或工坊任务后，这里会按顺序记录每次首答与依据。", SEA, 15))
	else:
		var recent: Array = ev_log.slice(maxi(0, ev_log.size() - 3), ev_log.size())
		for ev in recent:
			var seq_id: int = int(ev.get("seq", 0))
			var cid: String = str(ev.get("cluster_id", ""))
			var disp_str: String = " · 已标[%s]" % str(PortfolioScript.DISPUTE_LABELS.get(str(ev.get("dispute_kind", "")), "")) if bool(ev.get("disputed", false)) else ""
			right_box.add_child(_lbl("#%d %s · %s%s" % [seq_id, cid, "独立通过" if bool(ev.get("independent", false)) else "辅助/未过", disp_str], INK, 16))
			var drow := HBoxContainer.new()
			drow.add_theme_constant_override("separation", 16)
			for dk in ["adult_hinted", "accidental_touch", "equivalent_valid"]:
				var dkey: String = dk
				drow.add_child(_btn(str(PortfolioScript.DISPUTE_LABELS[dkey]), PAPER, INK, func():
					PortfolioScript.file_parent_dispute(ledger, seq_id, dkey, "家长在学习档案页复核标注")
					book.save()
					SfxScript.play("click")
					_set_status("已对证据 #%d 标注「%s」，原日期保留并已重算该项有效状态。" % [seq_id, str(PortfolioScript.DISPUTE_LABELS[dkey])])
					_refresh()
				, Vector2(128, 52), 14))
			right_box.add_child(drow)

# ========== Tab 2: 05E 自创图样与盲试（4×4 木框多米诺工坊） ==========
func _active_dominoes() -> Array:
	return pat_tester_dominoes if pat_blind_mode else pat_author_dominoes

func _find_piece_index(doms: Array, cell_idx: int) -> int:
	for i in doms.size():
		var d: Array = doms[i]
		if int(d[0]) == cell_idx or int(d[1]) == cell_idx:
			return i
	return -1

func _on_pattern_cell_pressed(cell_idx: int):
	var doms: Array = _active_dominoes()
	if not pat_blind_mode and pat_mode == "window":
		# 定图开窗：点空格留窗，再点撤回；若被布占用则先拆那一片，不清掉其他布
		var pi: int = _find_piece_index(doms, cell_idx)
		if pi >= 0:
			doms.remove_at(pi)
			pat_feedback = "已先拆掉压在 %s 上的那片布条（其他布保持不动）。再点一次可开窗。" % PatternScript.cell_name(cell_idx)
			SfxScript.play("click")
			_refresh()
			return
		if cell_idx in pat_windows:
			pat_windows.erase(cell_idx)
			pat_feedback = "已撤回 %s 的窗扣（当前 %d 扇窗）。" % [PatternScript.cell_name(cell_idx), pat_windows.size()]
		else:
			if pat_windows.size() >= PatternScript.MAX_WINDOWS:
				pat_feedback = "本批木框最多开 %d 扇窗，请先撤回一扇再放。" % PatternScript.MAX_WINDOWS
				SfxScript.play("chime_hint")
				_refresh()
				return
			pat_windows.append(cell_idx)
			pat_windows.sort()
			pat_feedback = "已在 %s 留窗（当前 %d / %d 扇窗，允许中途停在奇数）。" % [PatternScript.cell_name(cell_idx), pat_windows.size(), PatternScript.MAX_WINDOWS]
		pat_start_cell = -1
		SfxScript.play("valve")
		_refresh()
		return

	# 试铺模式（作者试铺 或 盲试试铺者）
	if cell_idx in pat_windows:
		pat_feedback = "%s 是窗扣，不能压布条，起点留在原处。" % PatternScript.cell_name(cell_idx)
		SfxScript.play("chime_hint")
		_refresh()
		return
	var occ_idx: int = _find_piece_index(doms, cell_idx)
	if occ_idx >= 0:
		doms.remove_at(occ_idx)
		pat_start_cell = -1
		pat_feedback = "已拆掉 %s 所在布条（其余针脚不动）。" % PatternScript.cell_name(cell_idx)
		SfxScript.play("click")
		_refresh()
		return
	if pat_start_cell == -1:
		pat_start_cell = cell_idx
		pat_feedback = "已选起点 %s，请再点一格共边相邻的空位缝成一片（再点自己取消）。" % PatternScript.cell_name(cell_idx)
		SfxScript.play("click")
		_refresh()
		return
	if pat_start_cell == cell_idx:
		pat_start_cell = -1
		pat_feedback = "已取消起点选择。"
		SfxScript.play("click")
		_refresh()
		return
	if not PatternScript.are_adjacent(pat_start_cell, cell_idx):
		pat_feedback = "%s 与 %s 不共边相邻，起点仍停在 %s（系统不会替你自动挪位）。" % [PatternScript.cell_name(pat_start_cell), PatternScript.cell_name(cell_idx), PatternScript.cell_name(pat_start_cell)]
		SfxScript.play("chime_hint")
		_refresh()
		return
	doms.append(PatternScript.canonical_edge(pat_start_cell, cell_idx))
	var placed_a: String = PatternScript.cell_name(pat_start_cell)
	var placed_b: String = PatternScript.cell_name(cell_idx)
	pat_start_cell = -1
	var chk: Dictionary = PatternScript.inspect_attempt(pat_windows, doms)
	pat_feedback = "已缝合 %s—%s！%s" % [placed_a, placed_b, str(chk.get("message", ""))]
	SfxScript.play("chime_ok" if bool(chk.get("complete", false)) else "valve")
	_refresh()

func _build_tab_pattern_studio():
	var doms: Array = _active_dominoes()
	var header_txt: String = "【盲试试铺面】答案已扣在背面 · 仅见窗位与题签" if pat_blind_mode else "4×4 木框试作台（▲ 叶柄固定在上边 · %s）" % pat_title
	left_box.add_child(_lbl(header_txt, CORAL if pat_blind_mode else INK, 19))

	# 4×4 可触控网格（每格 >= 74×58pt，字形 + 编号 + 坐标全盲可用）
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	left_box.add_child(grid)

	for idx in 16:
		var cid: int = idx
		var cname: String = PatternScript.cell_name(cid)
		var is_win: bool = cid in pat_windows
		var pi: int = _find_piece_index(doms, cid)
		var caption: String = ""
		var bg: Color = PAPER
		var fg: Color = INK
		if is_win:
			caption = "%s\n■窗" % cname
			bg = INK
			fg = GOLD
		elif pi >= 0:
			var badge: String = PIECE_BADGES[pi % PIECE_BADGES.size()]
			caption = "%s\n%s" % [cname, badge]
			bg = MINT if (pi % 2 == 0) else GOLD
			fg = INK
		elif cid == pat_start_cell:
			caption = "%s\n◎起" % cname
			bg = CORAL
			fg = PAPER
		else:
			caption = "%s\n□空" % cname
			bg = Color("f6f1de") if ((cid / 4 + cid % 4) % 2 == 0) else Color("e4ece4")
			fg = INK
		var cell_btn := _btn(caption, bg, fg, func(): _on_pattern_cell_pressed(cid), Vector2(78, 60), 15)
		cell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell_btn)

	# 快捷工具条
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 16)
	if not pat_blind_mode:
		tools.add_child(_btn("试铺布条" if pat_mode != "tile" else "★试铺中", GOLD if pat_mode == "tile" else PAPER, INK, func():
			pat_mode = "tile"
			pat_start_cell = -1
			_refresh()
		, Vector2(106, 52), 16))
		tools.add_child(_btn("定图开窗" if pat_mode != "window" else "★开窗中", GOLD if pat_mode == "window" else PAPER, INK, func():
			pat_mode = "window"
			pat_start_cell = -1
			_refresh()
		, Vector2(106, 52), 16))
	tools.add_child(_btn("拆上一片", SLATE, INK, func():
		if not doms.is_empty():
			doms.pop_back()
		pat_start_cell = -1
		pat_feedback = "已撤回上一片布条。"
		SfxScript.play("click")
		_refresh()
	, Vector2(102, 52), 16))
	tools.add_child(_btn("清空布条", SLATE, INK, func():
		doms.clear()
		pat_start_cell = -1
		pat_feedback = "已清空当前布条（保留窗位）。"
		SfxScript.play("click")
		_refresh()
	, Vector2(102, 52), 16))
	left_box.add_child(tools)

	# 盲试交接按钮
	if not pat_blind_mode:
		left_box.add_child(_btn("交给试铺者盲试（扣住作者针脚翻到空白面）", SEA, PAPER, func():
			var saved: Dictionary = PatternScript.save_custom_pattern(book, pat_title, pat_intent, pat_windows, pat_author_dominoes)
			pat_active_pattern_id = str(saved.pattern.id)
			book.save()
			pat_blind_mode = true
			pat_tester_dominoes = []
			pat_start_cell = -1
			pat_feedback = "已翻到空白试铺面！作者针脚已封在背面。试铺者完成后点「交还作者核对」。"
			SfxScript.play("paper_boat")
			_refresh()
		, Vector2(300, 54), 16))
	else:
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 16)
		brow.add_child(_btn("交还作者核对对比", GOLD, INK, func():
			var cmp: Dictionary = PatternScript.record_blind_attempt(book, pat_active_pattern_id, pat_tester_dominoes, "同伴试铺者")
			book.save()
			pat_blind_mode = false
			pat_start_cell = -1
			pat_feedback = str(cmp.get("message", "已交还作者。"))
			SfxScript.play("chime_ok" if bool(cmp.get("readable_card_confirmed", false)) else "chime_hint")
			_set_status(pat_feedback)
			_refresh()
		, Vector2(180, 54), 16))
		brow.add_child(_btn("取消临时试铺", SLATE, INK, func():
			pat_blind_mode = false
			pat_tester_dominoes.clear()
			pat_start_cell = -1
			pat_feedback = "已取消临时试铺，作者原图不受影响。"
			_refresh()
		, Vector2(140, 54), 16))
		left_box.add_child(brow)

	# 右侧：四封现成纸袋 + 题签与精确诊断器
	right_box.add_child(_lbl("05E 四封现成纸袋（点载入即试）", INK, 19))
	for bag in PatternScript.PAPER_BAGS:
		var b_dict: Dictionary = bag
		right_box.add_child(_btn(
			"纸袋《%s》（%d 窗 · %s）" % [str(b_dict.name), b_dict.windows.size(), str(PatternScript.INTENT_LABELS[str(b_dict.intent)])],
			PAPER, INK,
			func():
				pat_blind_mode = false
				pat_mode = "tile"
				pat_windows = b_dict.windows.duplicate()
				pat_author_dominoes.clear()
				pat_tester_dominoes.clear()
				pat_start_cell = -1
				pat_intent = str(b_dict.intent)
				pat_title = "纸袋《%s》" % str(b_dict.name)
				pat_feedback = str(b_dict.front_prompt)
				SfxScript.play("click")
				_refresh()
		, Vector2(360, 52), 16))

	right_box.add_child(_lbl("题签意图与核对诊断（不代替儿童自己证明）", SEA, 18))
	var irow := HBoxContainer.new()
	irow.add_theme_constant_override("separation", 16)
	for ik in ["find_one", "prove_impossible", "explore_free"]:
		var ikey: String = ik
		var ib := _btn(
			str(PatternScript.INTENT_LABELS[ikey]),
			GOLD if pat_intent == ikey else PAPER, INK,
			func():
				if pat_blind_mode:
					return
				pat_intent = ikey
				SfxScript.play("click")
				_refresh()
		, Vector2(118, 52), 14)
		ib.disabled = pat_blind_mode
		irow.add_child(ib)
	right_box.add_child(irow)

	# 05E 红线：盲试试铺期间严禁展示或启用求解诊断按钮，避免向试铺者泄露解数与答案！
	if pat_blind_mode:
		right_box.add_child(_lbl("盲试试铺进行中：求解诊断与作者针脚已扣在背面，请铺完后点击左侧「交还作者核对对比」。", CORAL, 16))
	else:
		right_box.add_child(_btn("查验整框解数与无解原因（并校验题签）", MINT, INK, func():
			var val: Dictionary = PatternScript.validate_title_card(pat_windows, pat_intent, doms)
			var diag: Dictionary = val.diagnosis
			pat_feedback = "整框合法铺法：%d 种。%s｜题签校验：%s" % [int(val.solution_count), str(diag.summary), str(val.advice)]
			SfxScript.play("chime_ok" if bool(val.ok) else "chime_hint")
			_set_status(pat_feedback)
			_refresh()
		, Vector2(340, 52), 16))

		right_box.add_child(_btn("将当前木框收入作品夹（不计入学科盲测）", PAPER, INK, func():
			var saved: Dictionary = PatternScript.save_custom_pattern(book, pat_title, pat_intent, pat_windows, pat_author_dominoes)
			pat_active_pattern_id = str(saved.pattern.id)
			book.save()
			SfxScript.play("bookmark")
			pat_feedback = "已保存作品 %s（合法铺法 %d 种），现可在作品夹与家长页查看！" % [pat_active_pattern_id, int(saved.pattern.solution_count)]
			_set_status(pat_feedback)
			_refresh()
		, Vector2(340, 52), 16))

	right_box.add_child(_lbl("现场反馈：" + pat_feedback, INK, 16))

# ========== Tab 3: 01E 小学六年的个人愿望册 ==========
func _build_tab_wishbook():
	var wb: Dictionary = WishbookScript.ensure_wishbook_state(book)
	var cur_bk: String = str(wb.get("active_book", "map"))
	var entries: Array = WishbookScript.list_entries_for_book(cur_bk)

	left_box.add_child(_lbl("三本平行愿望册（随时换册，不要求填生日/按顺序）", INK, 19))
	var bk_row := HBoxContainer.new()
	bk_row.add_theme_constant_override("separation", 16)
	for bk in ["map", "habitat", "studio"]:
		var bkey: String = bk
		var on: bool = bkey == cur_bk
		bk_row.add_child(_btn(str(WishbookScript.BOOKS[bkey].name), GOLD if on else SEA, INK if on else PAPER, func():
			WishbookScript.set_active_book(book, bkey)
			var list_for_bk: Array = WishbookScript.list_entries_for_book(bkey)
			if not list_for_bk.is_empty():
				wb_selected_entry = str(list_for_bk[0].id)
			book.save()
			SfxScript.play("click")
			_refresh()
		, Vector2(108, 52), 17))
	left_box.add_child(bk_row)

	left_box.add_child(_lbl("本册心愿：%s（任选一年段直接试作，前页可自然留空）" % str(WishbookScript.BOOKS[cur_bk].promise), SEA, 16))
	var valid_sel: bool = false
	for e in entries:
		if str(e.id) == wb_selected_entry:
			valid_sel = true
	if not valid_sel and not entries.is_empty():
		wb_selected_entry = str(entries[0].id)

	for e in entries:
		var eid: String = str(e.id)
		var saved_rec: Dictionary = wb.entries.get(eid, {})
		var st_tag: String = "未开启" if saved_rec.is_empty() else ("v%d · %s" % [int(saved_rec.get("version", 1)), str(saved_rec.get("status", ""))])
		var is_sel: bool = eid == wb_selected_entry
		left_box.add_child(_btn(
			"%s｜%s [%s]" % [str(WishbookScript.GRADE_LABELS[int(e.grade) - 1]), str(e.title), st_tag],
			GOLD if is_sel else (MINT if not saved_rec.is_empty() else PAPER),
			INK,
			func():
				wb_selected_entry = eid
				SfxScript.play("click")
				_refresh()
		, Vector2(280, 52), 15))

	# 右侧：选中年段作品交接页
	var meta: Dictionary = WishbookScript.get_catalog_entry(wb_selected_entry)
	var rec: Dictionary = wb.entries.get(wb_selected_entry, {})
	right_box.add_child(_lbl("%s · %s" % [str(WishbookScript.GRADE_LABELS[int(meta.get("grade", 1)) - 1]), str(meta.get("title", ""))], INK, 20))
	right_box.add_child(_lbl("这一小步做什么：%s" % str(meta.get("task", "")), INK, 17))
	right_box.add_child(_lbl("怎样算有人用过：%s" % str(meta.get("handoff_criteria", "")), SEA, 16))

	var msg_panel := PanelContainer.new()
	msg_panel.add_theme_stylebox_override("panel", _style_box(PAPER, 14, GOLD))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 16)
	msg_panel.add_child(mv)
	mv.add_child(_lbl("当事人试用留言：「%s」" % str(meta.get("peer_prompt", "")), INK, 16))
	mv.add_child(_lbl("对方给的修改建议：%s" % str(meta.get("peer_suggestion", "")), SEA, 16))
	if not rec.is_empty():
		mv.add_child(_lbl("当前状态：第 %d 版 · 回访 %d 次 · %s" % [int(rec.get("version", 1)), int(rec.get("peer_trial_count", 0)), str(rec.get("last_peer_note", ""))], INK, 15))
		var earliest: Dictionary = rec.get("earliest_version", {})
		var cur_v: Dictionary = rec.get("current_active", {})
		mv.add_child(_lbl("版本留档：最早 v%d / 现行 v%d（适用：%s）" % [int(earliest.get("version", 1)), int(cur_v.get("version", 1)), str(cur_v.get("scope", ""))], SEA, 15))
	right_box.add_child(msg_panel)

	right_box.add_child(_btn("1. 留下这一版，交给别人试用", GOLD, INK, func():
		WishbookScript.publish_draft(book, wb_selected_entry)
		book.save()
		SfxScript.play("chime_ok")
		_set_status("已将《%s》交给岛民试用！不影响学科盲测，随时回访看反馈。" % str(meta.title))
		_refresh()
	, Vector2(320, 54), 17))

	right_box.add_child(_btn("2. 采纳对方建议，生成共创新稿（保留最早版对照）", MINT, INK, func():
		WishbookScript.record_peer_visit(book, wb_selected_entry, "accept_revision")
		book.save()
		SfxScript.play("beacon_ignite")
		_set_status("已采纳建议并生成新版本，最早一版安全留档！")
		_refresh()
	, Vector2(340, 54), 16))

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 16)
	opt_row.add_child(_btn("保留旧版并写清适用范围", PAPER, INK, func():
		WishbookScript.record_peer_visit(book, wb_selected_entry, "keep_with_scope", "仅适用原定出发方向与晴朗时段")
		book.save()
		SfxScript.play("click")
		_set_status("已保留旧版并注明适用范围。")
		_refresh()
	, Vector2(170, 52), 15))
	opt_row.add_child(_btn("暂缓处理（绝不责怪）", SLATE, INK, func():
		WishbookScript.record_peer_visit(book, wb_selected_entry, "defer")
		book.save()
		SfxScript.play("click")
		_set_status("已暂缓处理——岛民理解你的节奏，随时回来再改。")
		_refresh()
	, Vector2(170, 52), 15))
	right_box.add_child(opt_row)

	if not rec.is_empty():
		right_box.add_child(_btn("查看并调回最早一版（恢复现行前需重新试用）", PAPER, INK, func():
			WishbookScript.record_peer_visit(book, wb_selected_entry, "restore_earliest")
			book.save()
			SfxScript.play("click")
			_set_status("已调回最早一版待复试（不会把用坏的旧设施直接摆回街上）。")
			_refresh()
		, Vector2(340, 52), 15))

	var wish_presets := [
		"我想做一张连别人也一眼看懂的岛屿图",
		"我想留一片灵兽愿意自己回来的安静栖地",
		"我想开一间让新来孩子也能照着摆的小学坊"
	]
	var cur_wish: String = str(wb.get("personal_wish", wish_presets[0]))
	var next_wish: String = wish_presets[(wish_presets.find(cur_wish) + 1) % wish_presets.size()]
	right_box.add_child(_btn("我的岛上心愿：%s（点换一句）" % cur_wish, PAPER, INK, func():
		WishbookScript.set_personal_wish(book, next_wish)
		book.save()
		SfxScript.play("click")
		_refresh()
	, Vector2(340, 52), 15))

	var act_cur: String = str(wb.get("action_level", "standard"))
	var next_act: String = "gentle" if act_cur == "standard" else ("deep" if act_cur == "gentle" else "standard")
	var act_lbl: String = "标准步骤" if act_cur == "standard" else ("轻缓少步" if act_cur == "gentle" else "深入多步")
	var lang_cur: String = str(wb.get("language_level", "standard"))
	var next_lang: String = "short_sentence" if lang_cur == "standard" else ("read_aloud" if lang_cur == "short_sentence" else "standard")
	var lang_lbl: String = "标准文字" if lang_cur == "standard" else ("短句卡片" if lang_cur == "short_sentence" else "点读朗读")
	var pref_row := HBoxContainer.new()
	pref_row.add_theme_constant_override("separation", 16)
	pref_row.add_child(_btn("操作节奏：%s" % act_lbl, SEA, PAPER, func():
		WishbookScript.set_difficulty_prefs(book, next_act, lang_cur)
		book.save()
		SfxScript.play("click")
		_refresh()
	, Vector2(166, 52), 15))
	pref_row.add_child(_btn("读写难度：%s" % lang_lbl, SEA, PAPER, func():
		WishbookScript.set_difficulty_prefs(book, act_cur, next_lang)
		book.save()
		SfxScript.play("click")
		_refresh()
	, Vector2(166, 52), 15))
	right_box.add_child(pref_row)
