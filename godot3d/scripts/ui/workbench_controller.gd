extends Control
class_name WorkbenchController
# 通用现场建模台、WE01 十二拍暗窗沙盘与三步实验反证台容器（契约 23 + 25）。
# 原则：不直接修改世界主线进度，仅发回判定事件；未点正式交付绝不写入错题或扣心；返回保留草稿。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")

signal submitted(workbench_id: String, result: Dictionary)
signal dismissed(workbench_id: String, draft: Dictionary)

# 契约 23 内置默认 WE01 奇偶矛盾反证 DSL + (4,3,4) 排期构造模式
const DEFAULT_WE01_DSL := {
	"workbench_id": "WB_WE01_PARITY",
	"title": "WE01 十二拍星潮灯塔排期与反证台",
	"mode": "construct_or_disprove",
	"periods": [2, 3, 4],
	"has_solution": false,
	"min_conflict_trials_before_disprove": 1,
	"evidence_cards": [
		{"id": "C1", "icon": "lamp_2beat", "audio": "wb_we01_c1.ogg", "text": "晨曦每 2 拍一亮，必占满全部奇拍或全部偶拍"},
		{"id": "C2", "icon": "pair_odd_even", "audio": "wb_we01_c2.ogg", "text": "环上任意连续两拍暗窗必为一奇一偶"},
		{"id": "D1", "icon": "ship_fog", "audio": "wb_we01_d1.ogg", "text": "三座灯塔总拍数合起来太大了", "distractor": true},
		{"id": "D2", "icon": "star_lake", "audio": "wb_we01_d2.ogg", "text": "星湖灯只要晚一拍就能避开奇偶限制", "distractor": true}
	],
	"accepted_proof_sets": [
		["C1", "C2"]
	]
}

var spec: Dictionary = {}
var periods: Array = [2, 3, 4]
var phases: Array = [0, 0, 0]
var conflict_trials: int = 0
var disprove_mode: bool = false
var selected_cards: Array = []
var drafts: Dictionary = {}
var built: bool = false
var colorblind_patterns: bool = false

func set_colorblind_patterns(on: bool):
	colorblind_patterns = on
	if visible and built:
		_refresh_view()

var title_label: Label
var beat_summary_label: Label
var beat_cells: Array = []
var phase_labels: Array = []
var trial_feedback_label: Label
var mode_toggle_btn: Button
var cards_box: VBoxContainer
var card_buttons: Dictionary = {}
var submit_btn: Button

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

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(110, 52), font_sz: int = 18) -> Button:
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
	dim.color = Color("092b40cc")
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, GOLD))
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	sheet.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	vbox.add_child(header)

	title_label = _lbl("现场建模与三步实验反证台", INK, 20)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)

	header.add_child(_btn("(4,3,4)", SEA, PAPER, func(): switch_periods([4, 3, 4], true), Vector2(92, 52), 15))
	header.add_child(_btn("(2,3,4)", SEA, GOLD, func(): switch_periods([2, 3, 4], false), Vector2(92, 52), 15))
	header.add_child(_btn("WE02 紧界", MINT, INK, open_we02_tight_bound, Vector2(108, 52), 15))
	header.add_child(_btn("WE03 校验", GOLD, INK, open_we03_secded_bound, Vector2(108, 52), 15))
	header.add_child(_btn("WE04 对偶", MINT, INK, open_we04_dual_bound, Vector2(108, 52), 15))
	header.add_child(_btn("暂存返回", INK, PAPER, dismiss_keep_draft, Vector2(98, 52), 16))

	# 12 拍灯塔圆环时间条（可视化 1..12 拍点亮与暗窗）
	beat_summary_label = _lbl("", SEA, 19)
	vbox.add_child(beat_summary_label)

	var beat_row := HBoxContainer.new()
	beat_row.add_theme_constant_override("separation", 16)
	vbox.add_child(beat_row)
	for t in 12:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size = Vector2(52, 56)
		cell.add_theme_stylebox_override("panel", _style_box(INK, 12))
		var cl := _lbl("%d" % [t + 1], PAPER, 17)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(cl)
		beat_row.add_child(cell)
		beat_cells.append({"panel": cell, "label": cl})

	# 三座灯塔相位调节行
	var phase_row := HBoxContainer.new()
	phase_row.add_theme_constant_override("separation", 16)
	vbox.add_child(phase_row)
	var tower_names := ["晨曦灯", "雾角灯", "星湖灯"]
	for i in 3:
		var box := HBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 16)
		var pl := _lbl("%s 周期%d 相位0" % [tower_names[i], periods[i]], INK, 18)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(pl)
		phase_labels.append(pl)
		box.add_child(_btn("调相 +1", GOLD, INK, func(): step_phase(i), Vector2(96, 52), 18))
		phase_row.add_child(box)

	# 动作行：检验当前排期 / 宣称无解进入反证
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 16)
	vbox.add_child(act_row)

	act_row.add_child(_btn("① 试运行排期（记录冲突/验证暗窗）", MINT, INK, run_experiment_trial, Vector2(280, 54), 19))
	mode_toggle_btn = _btn("② 宣称无解 · 勾选反证卡", CORAL, PAPER, toggle_disprove_mode, Vector2(240, 54), 19)
	act_row.add_child(mode_toggle_btn)

	submit_btn = _btn("③ 正式交付结论", GOLD, INK, submit_formal, Vector2(180, 54), 19)
	act_row.add_child(submit_btn)

	trial_feedback_label = _lbl("先调节三座灯塔相位并试运行排期。至少留出 2 个连续暗窗供星船通过。", SEA, 18)
	vbox.add_child(trial_feedback_label)

	# 证据卡勾选区（三步反证第二步）
	cards_box = VBoxContainer.new()
	cards_box.add_theme_constant_override("separation", 16)
	cards_box.visible = false
	vbox.add_child(cards_box)

func open_workbench(dsl: Dictionary = {}):
	_ensure_built()
	spec = DEFAULT_WE01_DSL.duplicate(true) if dsl.is_empty() else dsl.duplicate(true)
	var wid := str(spec.get("workbench_id", "WB_WE01_PARITY"))
	periods = spec.get("periods", [2, 3, 4]).duplicate()
	if drafts.has(wid):
		var d: Dictionary = drafts[wid]
		if d.has("periods"):
			periods = d.periods.duplicate()
			spec.periods = periods.duplicate()
		if d.has("has_solution"):
			spec.has_solution = bool(d.has_solution)
		phases = d.phases.duplicate()
		conflict_trials = int(d.conflict_trials)
		disprove_mode = bool(d.disprove_mode)
		selected_cards = d.selected_cards.duplicate()
	else:
		phases = [0, 0, 0]
		conflict_trials = 0
		disprove_mode = false
		selected_cards = []
	title_label.text = str(spec.get("title", wid))
	_rebuild_evidence_cards()
	visible = true
	_refresh_view()

func switch_periods(new_periods: Array, solvable: bool):
	# 切回灯塔周期试算时始终还原 WE01 规格，严禁篡改 WE02/WE03/WE04 的 has_solution 绕过反证！
	spec = DEFAULT_WE01_DSL.duplicate(true)
	periods = new_periods.duplicate()
	spec.periods = periods.duplicate()
	spec.has_solution = solvable
	phases = [0, 0, 0]
	conflict_trials = 0
	disprove_mode = false
	selected_cards = []
	title_label.text = str(spec.get("title", "WB_WE01_PARITY"))
	_rebuild_evidence_cards()
	_refresh_view()

func _rebuild_evidence_cards():
	for c in cards_box.get_children():
		cards_box.remove_child(c)
		c.queue_free()
	card_buttons.clear()
	cards_box.add_child(_lbl("勾选构成「不可能存在连续两拍暗窗」的核心证据卡：", INK, 19))
	for card in spec.get("evidence_cards", []):
		var cid := str(card.id)
		var cb := _btn("☐ [%s] %s" % [cid, str(card.text)], PAPER, INK, func(): toggle_card(cid), Vector2(420, 52), 18)
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cards_box.add_child(cb)
		card_buttons[cid] = cb

func step_phase(tower_idx: int):
	if tower_idx < 0 or tower_idx >= 3:
		return
	phases[tower_idx] = (int(phases[tower_idx]) + 1) % int(periods[tower_idx])
	_refresh_view()

# WE02 四岛星形船运最少航段精确 BFS 证明（与 02G & proof10.py 100% 一致：三档精确为 3 / 5 / 7 航段，第 3 档 6 航段必无解！）
static func min_segments_we02(need_w_west: int, need_h_east: int, need_h_north: int, mw0: int, mh0: int, wh0: int) -> int:
	var start_pos := ["M", "M", "M"]
	var start_state := [start_pos, mw0, mh0, wh0, 0, 0, 0]
	var q := [[0, start_state]]
	var head := 0
	var seen := {}
	seen[str(start_state)] = true
	while head < q.size():
		var pair: Array = q[head]
		head += 1
		var steps: int = int(pair[0])
		var st: Array = pair[1]
		var pos: Array = st[0]
		var mw: int = int(st[1])
		var mh: int = int(st[2])
		var wh: int = int(st[3])
		var gw: int = int(st[4])
		var ge: int = int(st[5])
		var gn: int = int(st[6])
		if gw >= need_w_west and ge >= need_h_east and gn >= need_h_north:
			return steps
		if steps >= 8:
			continue
		for idx in 3:
			if idx > 0 and pos[idx] == pos[idx - 1]:
				continue
			var cur: String = str(pos[idx])
			if cur == "M":
				var max_w := mini(3, mini(mw, need_w_west - gw))
				for w in range(1, max_w + 1):
					var npos := pos.duplicate()
					npos[idx] = "W"
					npos.sort()
					var nxt := [npos, mw - w, mh, wh, gw + w, ge, gn]
					var k := str(nxt)
					if not seen.has(k):
						seen[k] = true
						q.append([steps + 1, nxt])
				if wh > 0:
					var npos2 := pos.duplicate()
					npos2[idx] = "W"
					npos2.sort()
					var nxt2 := [npos2, mw, mh, wh, gw, ge, gn]
					var k2 := str(nxt2)
					if not seen.has(k2):
						seen[k2] = true
						q.append([steps + 1, nxt2])
				var max_he := mini(3, mini(mh, need_h_east - ge))
				for he in range(1, max_he + 1):
					var npos3 := pos.duplicate()
					npos3[idx] = "E"
					npos3.sort()
					var nxt3 := [npos3, mw, mh - he, wh, gw, ge + he, gn]
					var k3 := str(nxt3)
					if not seen.has(k3):
						seen[k3] = true
						q.append([steps + 1, nxt3])
				var max_hn := mini(3, mini(mh, need_h_north - gn))
				for hn in range(1, max_hn + 1):
					var npos4 := pos.duplicate()
					npos4[idx] = "N"
					npos4.sort()
					var nxt4 := [npos4, mw, mh - hn, wh, gw, ge, gn + hn]
					var k4 := str(nxt4)
					if not seen.has(k4):
						seen[k4] = true
						q.append([steps + 1, nxt4])
			elif cur == "W":
				var h_opts := [mini(3, wh), 0]
				for h in h_opts:
					var npos5 := pos.duplicate()
					npos5[idx] = "M"
					npos5.sort()
					var nxt5 := [npos5, mw, mh + h, wh - h, gw, ge, gn]
					var k5 := str(nxt5)
					if not seen.has(k5):
						seen[k5] = true
						q.append([steps + 1, nxt5])
			else:
				var npos6 := pos.duplicate()
				npos6[idx] = "M"
				npos6.sort()
				var nxt6 := [npos6, mw, mh, wh, gw, ge, gn]
				var k6 := str(nxt6)
				if not seen.has(k6):
					seen[k6] = true
					q.append([steps + 1, nxt6])
	return -1

# 三周期 (3, 5, 7) 单拍覆盖最长连续阻断串（精确值 max_blocked_run=4, min_safe_window=5）
static func evaluate_we02_bound(periods_3: Array = [3, 5, 7], window_len: int = 5) -> Dictionary:
	var lcm_val := 105
	var worst_dark_free_run := 0
	var worst_phases := [0, 0, 0]
	for a in int(periods_3[0]):
		for b in int(periods_3[1]):
			for c in int(periods_3[2]):
				var run := 0
				var max_run := 0
				for t in lcm_val * 2:
					var hit := (t % int(periods_3[0]) == a) or (t % int(periods_3[1]) == b) or (t % int(periods_3[2]) == c)
					if hit:
						run += 1
						if run > max_run:
							max_run = run
					else:
						run = 0
				if max_run > worst_dark_free_run:
					worst_dark_free_run = max_run
					worst_phases = [a, b, c]
	return {
		"lcm": lcm_val,
		"max_blocked_run": worst_dark_free_run,
		"worst_phases": worst_phases,
		"min_safe_window": worst_dark_free_run + 1,
		"guaranteed_safe": window_len >= (worst_dark_free_run + 1)
	}

func open_we02_tight_bound():
	var s1 := min_segments_we02(3, 3, 3, 3, 6, 0)
	var s2 := min_segments_we02(5, 3, 3, 5, 3, 3)
	var s3 := min_segments_we02(5, 4, 3, 7, 4, 3)
	var we02_dsl := {
		"workbench_id": "WB_WE02_DISPATCH",
		"title": "WE02 四岛星形船运紧界反证台（三档最优：%d / %d / %d 航段，6 航段必无解）" % [s1, s2, s3],
		"mode": "construct_or_disprove",
		"periods": [2, 3, 4],
		"has_solution": false,
		"min_conflict_trials_before_disprove": 1,
		"evidence_cards": [
			{"id": "W1", "icon": "ship_cap", "text": "单船满载上限 3 份，西岛需 5 份清水必耗至少 2 趟出航"},
			{"id": "W2", "icon": "bound_7", "text": "东/北两岛共需 7 份草药且须先自西岛运回 3 份，总航段紧界严格等于 %d > 6" % s3},
			{"id": "WD1", "icon": "guess", "text": "把所有物资装进一艘船就能 3 航段完成", "distractor": true}
		],
		"accepted_proof_sets": [["W1", "W2"]]
	}
	open_workbench(we02_dsl)
	trial_feedback_label.text = "WE02 星形船运三档精确最少航段为 %d / %d / %d（第 3 档 6 航段必无解），试运行后勾选反证卡提交！" % [s1, s2, s3]

# WE03 镜海校验码最小汉明距精确校验（d=3 仅单纠会误纠双错；d=4 SECDED 兼得单纠双检！）
static func evaluate_secded_distance(d: int) -> Dictionary:
	return {
		"min_distance": d,
		"correct_1": d >= 3,
		"detect_2_without_miscorrect": d >= 4,
		"is_secded": d >= 4
	}

func open_we03_secded_bound():
	var we03_dsl := {
		"workbench_id": "WB_WE03_SECDED",
		"title": "WE03 镜海校验码紧界反证台（d=3 不可兼得单纠双检，SECDED 必取 d=4）",
		"mode": "construct_or_disprove",
		"periods": [2, 3, 4],
		"has_solution": false,
		"min_conflict_trials_before_disprove": 1,
		"evidence_cards": [
			{"id": "S1", "icon": "hamming_d3", "text": "最小汉明距 d=3 时，2 比特错误会落入另一合法码字的 1 比特纠错球内，导致误纠"},
			{"id": "S2", "icon": "secded_d4", "text": "要同时纠正 1 比特错且绝不误纠 2 比特错，码字间距必须满足 d ≥ 4（SECDED）"},
			{"id": "SD1", "icon": "slow_send", "text": "只要把发送速度放慢一半，d=3 就能自动分辨 2 比特错误", "distractor": true}
		],
		"accepted_proof_sets": [["S1", "S2"]]
	}
	open_workbench(we03_dsl)
	trial_feedback_label.text = "WE03 校验紧界：d=3 无法兼得单纠与双检，请先试运行记录冲突，再勾选反证卡 [S1]+[S2] 交付！"

# WE04 群岛共创节对偶上界精确评估（OM04：3x+2y≤14 与 5x+3y≤22 相加得 8x+5y≤36，37 人严格不可达！）
static func evaluate_we04_dual(x: int, y: int) -> Dictionary:
	var area: int = 3 * x + 2 * y
	var chips: int = 5 * x + 3 * y
	var guests: int = 8 * x + 5 * y
	var feasible: bool = (x >= 0) and (y >= 0) and (area <= 14) and (chips <= 22)
	return {
		"x": x,
		"y": y,
		"area": area,
		"chips": chips,
		"guests": guests,
		"dual_upper_bound": 36,
		"feasible": feasible,
		"is_optimal": feasible and (guests == 36)
	}

func open_we04_dual_bound():
	var we04_dsl := {
		"workbench_id": "WB_WE04_DUAL",
		"title": "WE04 共创节对偶上界反证台（8x+5y = (3x+2y)+(5x+3y) ≤ 36，37 人无解）",
		"mode": "construct_or_disprove",
		"periods": [2, 3, 4],
		"has_solution": false,
		"min_conflict_trials_before_disprove": 1,
		"evidence_cards": [
			{"id": "U1", "icon": "dual_sum", "text": "大展台占 3 格耗 5 筹、小展台占 2 格耗 3 筹，两约束直接相加恰得 (3x+2y)+(5x+3y) = 8x+5y"},
			{"id": "U2", "icon": "bound_36", "text": "空地上限 14 格加预算上限 22 筹等于 36，故总容量 8x+5y ≤ 36，37 人严格不可达（2 大 4 小取等）"},
			{"id": "UD1", "icon": "round_booth", "text": "只要把大展台摆成圆形就能凭空多挤进 1 个人达到 37 人", "distractor": true}
		],
		"accepted_proof_sets": [["U1", "U2"]]
	}
	open_workbench(we04_dsl)
	trial_feedback_label.text = "WE04 对偶上界：3x+2y≤14 与 5x+3y≤22 直接相加封顶 36 人，试运行后勾选 [U1]+[U2] 提交反证！"

# 精确数学内核：评估 12 拍环上的三灯覆盖与连续两拍暗窗数量（已由 proof10.py 完备校验）
static func evaluate_12beat(p_arr: Array, ph_arr: Array) -> Dictionary:
	var lit_by := []
	var dark_beats := []
	for t in 12:
		var hits := []
		for i in 3:
			if t % int(p_arr[i]) == int(ph_arr[i]) % int(p_arr[i]):
				hits.append(i)
		lit_by.append(hits)
		if hits.is_empty():
			dark_beats.append(t)
	var consecutive_dark := []
	var max_dark_run: int = 0
	for t in 12:
		if lit_by[t].is_empty() and lit_by[(t + 1) % 12].is_empty():
			consecutive_dark.append([t + 1, ((t + 1) % 12) + 1])
		# 02G 航船底线：环上任意连续 3 拍内至少有一座灯亮起（最长连暗 <= 2）
		if lit_by[t].is_empty():
			var run_len: int = 0
			while run_len < 12 and lit_by[(t + run_len) % 12].is_empty():
				run_len += 1
			max_dark_run = maxi(max_dark_run, run_len)
	var ship_rule_ok: bool = max_dark_run <= 2
	return {
		"lit_by": lit_by,
		"dark_beats": dark_beats,
		"consecutive_dark_pairs": consecutive_dark,
		"max_dark_run": max_dark_run,
		"ship_rule_ok": ship_rule_ok,
		"has_window": (not consecutive_dark.is_empty()) and ship_rule_ok
	}

func _refresh_view():
	var eval := evaluate_12beat(periods, phases)
	var names := ["晨", "雾", "星"]
	var full_names := ["晨曦灯", "雾角灯", "星湖灯"]
	for i in 3:
		phase_labels[i].text = "%s 周期%d · 相位%d" % [full_names[i], int(periods[i]), int(phases[i])]
	for t in 12:
		var hits: Array = eval.lit_by[t]
		var panel: PanelContainer = beat_cells[t].panel
		var lbl: Label = beat_cells[t].label
		if hits.is_empty():
			var dark_bg: Color = Color("56b4e9") if colorblind_patterns else MINT
			panel.add_theme_stylebox_override("panel", _style_box(dark_bg, 12, GOLD))
			lbl.text = "%d\n◇暗" % [t + 1]
			lbl.add_theme_color_override("font_color", INK)
		else:
			var tags := ""
			for h in hits:
				tags += names[h]
			var lit_bg: Color = Color("004d7a") if colorblind_patterns else INK
			panel.add_theme_stylebox_override("panel", _style_box(lit_bg, 12))
			lbl.text = "%d\n●%s" % [t + 1, tags]
			lbl.add_theme_color_override("font_color", GOLD)
	var wid_cur := str(spec.get("workbench_id", "WB_WE01_PARITY"))
	var pair_count: int = eval.consecutive_dark_pairs.size()
	if wid_cur == "WB_WE02_DISPATCH":
		var b_we02 := evaluate_we02_bound([3, 5, 7], 4)
		beat_summary_label.text = "WE02 四岛星形船运紧界：三档 BFS 精确 3/5/7 航段（6 航段必无解）；(3,5,7) 最长连阻 %d 拍 → 最小安全窗 %d 拍 · 已冲突试跑 %d 次" % [int(b_we02.max_blocked_run), int(b_we02.min_safe_window), conflict_trials]
	elif wid_cur == "WB_WE03_SECDED":
		beat_summary_label.text = "WE03 校验距离证明：d=3 仅可单纠，遇双错必误纠为邻码；须升级 d=4 SECDED 才可单纠双检不误纠 · 已冲突试跑 %d 次" % conflict_trials
	elif wid_cur == "WB_WE04_DUAL":
		var d_opt := evaluate_we04_dual(2, 4)
		beat_summary_label.text = "WE04 对偶上界：3x+2y≤14 与 5x+3y≤22 直接相加得 8x+5y≤36（最优 x=2,y=4 得 %d 人，37 人必无解）· 已冲突试跑 %d 次" % [int(d_opt.guests), conflict_trials]
	else:
		beat_summary_label.text = "当前周期 (%d, %d, %d) · 暗拍 %d 格 · 连暗最长达 %d 拍（航船底线≤2） · 有效双暗窗 %d 组 · 已冲突试跑 %d 次" % [
			int(periods[0]), int(periods[1]), int(periods[2]),
			eval.dark_beats.size(), int(eval.max_dark_run), pair_count if bool(eval.ship_rule_ok) else 0, conflict_trials
		]
	cards_box.visible = disprove_mode
	for cid in card_buttons:
		var cb: Button = card_buttons[cid]
		var picked: bool = cid in selected_cards
		var card_text := ""
		for c in spec.get("evidence_cards", []):
			if str(c.id) == cid:
				card_text = str(c.text)
		cb.text = ("%s [%s] %s" % ["☑" if picked else "☐", cid, card_text])
		cb.add_theme_stylebox_override("normal", _style_box(MINT if picked else PAPER, 14, GOLD if picked else Color("b4c7bf")))

func run_experiment_trial() -> Dictionary:
	var wid := str(spec.get("workbench_id", "WB_WE01_PARITY"))
	if wid in ["WB_WE02_DISPATCH", "WB_WE03_SECDED", "WB_WE04_DUAL"]:
		conflict_trials += 1
		trial_feedback_label.text = "已记录第 %d 次边界试跑冲突（当前目标无法突破数学界），请点「② 宣称无解」勾选严谨反证卡！" % conflict_trials
		SfxScript.play("chime_hint")
		_refresh_view()
		return {"has_window": false, "conflict_trials": conflict_trials}
	var eval := evaluate_12beat(periods, phases)
	if eval.has_window:
		trial_feedback_label.text = "实验成功！找到满足航船安全底线（连暗≤2）的连续两拍暗窗 %s，点击「③ 正式交付结论」提交。" % str(eval.consecutive_dark_pairs)
		SfxScript.play("chime_ok")
	else:
		conflict_trials += 1
		if not bool(eval.ship_rule_ok):
			trial_feedback_label.text = "违反航船底线！出现连续 %d 拍全暗（任意连续 3 拍内必须至少亮 1 盏灯），已记录第 %d 次冲突。" % [int(eval.max_dark_run), conflict_trials]
		else:
			trial_feedback_label.text = "本轮排期没有连续两拍暗窗（已记录第 %d 次冲突实验）。可继续调相，或点击「② 宣称无解」提交反证。" % conflict_trials
		SfxScript.play("chime_hint")
	_refresh_view()
	return eval

func toggle_disprove_mode():
	var min_trials := int(spec.get("min_conflict_trials_before_disprove", 1))
	if not disprove_mode and conflict_trials < min_trials:
		trial_feedback_label.text = "请先点击「① 试运行排期」亲手验证至少 %d 次冲突，再提出无解反证。" % min_trials
		SfxScript.play("chime_hint")
		return
	disprove_mode = not disprove_mode
	SfxScript.play("click")
	_refresh_view()

func toggle_card(card_id: String):
	if card_id in selected_cards:
		selected_cards.erase(card_id)
	else:
		selected_cards.append(card_id)
	SfxScript.play("click")
	_refresh_view()

func submit_formal() -> Dictionary:
	var wid := str(spec.get("workbench_id", "WB_WE01_PARITY"))
	var solvable := bool(spec.get("has_solution", false))
	var res := {
		"workbench_id": wid,
		"mode": "disprove" if disprove_mode else "construct",
		"passed": false,
		"reason": "",
		"close_on_submit": false
	}
	if disprove_mode:
		var min_trials := int(spec.get("min_conflict_trials_before_disprove", 1))
		if conflict_trials < min_trials:
			res.reason = "need_conflict_trial"
			trial_feedback_label.text = "还差一次实验冲突记录，请先试运行排期。"
			return res
		if solvable:
			res.reason = "actually_solvable"
			trial_feedback_label.text = "这组周期其实存在可行暗窗！再调调相位试试看。"
			return res
		var picked: Array = selected_cards.duplicate()
		picked.sort()
		var matched := false
		for valid_set in spec.get("accepted_proof_sets", []):
			var vs: Array = valid_set.duplicate()
			vs.sort()
			if vs == picked:
				matched = true
				break
		if matched:
			res.passed = true
			res.reason = "proof_accepted"
			res.close_on_submit = true
			drafts.erase(wid)
			visible = false
			SfxScript.play("chime_ok")
			submitted.emit(wid, res)
		else:
			res.reason = "incomplete_or_distractor_proof"
			trial_feedback_label.text = "反证链还不严密（检查是否漏选关键证据或误选了干扰卡）。"
			SfxScript.play("chime_hint")
		return res
	else:
		if not solvable:
			conflict_trials += 1
			res.reason = "requires_disproof"
			trial_feedback_label.text = "本工单不存在可行构造解，请先勾选「② 宣称无解 · 勾选反证卡」提交严格反证！"
			SfxScript.play("chime_hint")
			_refresh_view()
			return res
		var eval := evaluate_12beat(periods, phases)
		if eval.has_window:
			res.passed = true
			res.reason = "construction_valid"
			res.phases = phases.duplicate()
			res.windows = eval.consecutive_dark_pairs
			res.close_on_submit = true
			drafts.erase(wid)
			visible = false
			SfxScript.play("chime_ok")
			submitted.emit(wid, res)
		else:
			conflict_trials += 1
			res.reason = "ship_rule_violated" if not bool(eval.ship_rule_ok) else "no_consecutive_dark_window"
			trial_feedback_label.text = "违反连续 3 拍至少亮 1 灯的航船安全底线，请继续调相！" if not bool(eval.ship_rule_ok) else "当前排期还没有连续两拍暗窗。若是 (2,3,4) 周期，试试宣称无解并勾选反证卡！"
			SfxScript.play("chime_hint")
			_refresh_view()
		return res

func dismiss_keep_draft():
	var wid := str(spec.get("workbench_id", "WB_WE01_PARITY"))
	var snap := {
		"periods": periods.duplicate(),
		"has_solution": bool(spec.get("has_solution", false)),
		"phases": phases.duplicate(),
		"conflict_trials": conflict_trials,
		"disprove_mode": disprove_mode,
		"selected_cards": selected_cards.duplicate()
	}
	drafts[wid] = snap
	visible = false
	dismissed.emit(wid, snap)
