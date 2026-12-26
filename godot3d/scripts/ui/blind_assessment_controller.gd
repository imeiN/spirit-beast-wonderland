extends Control
class_name BlindAssessmentController
# 契约 26 隔离盲测微卷交互弹窗：
# 仅抽取 exposure_scope == "blind_reserved" 题目（48 份 P1 微包），严格区分：
# - 方向轻提示（light）：不重置 7 天延迟复测冷却；
# - 查看完整解法（full_solution）：明确提示并重置 7 天冷却；
# 每次提交直接写入 save-v2 学习证据账本，绝不污染公开练习题库。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const ReadAloudScript = preload("res://scripts/core/read_aloud_bridge.gd")
const AdaptiveScript = preload("res://scripts/core/adaptive_selector_engine.gd")
const PortfolioScript = preload("res://scripts/core/portfolio_review_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")

signal closed()
signal item_submitted(cluster_id: String, result: Dictionary)

var bank: AssessmentBankScript = null
var book = null
var active_cluster: String = "MATH_PART_WHOLE"
var preferred_level: String = ""
var preferred_behavior: String = ""
var current_item: Dictionary = {}
var used_hint_level: String = "none"
var answered: bool = false
var built: bool = false

var header_lbl: Label
var cluster_state_lbl: Label
var prompt_lbl: Label
var hint_lbl: Label
var choices_box: VBoxContainer
var light_hint_btn: Button
var full_sol_btn: Button
var motor_slip_btn: Button
var next_btn: Button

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
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(140, 54), font_sz: int = 18) -> Button:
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
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, GOLD))
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	sheet.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)

	header_lbl = _lbl("隔离盲测微卷（blind_reserved）", INK, 23)
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header_lbl)

	top.add_child(_btn("朗读题目", MINT, INK, func():
		if not current_item.is_empty():
			ReadAloudScript.speak(str(current_item.get("prompt", "")))
	, Vector2(116, 52), 18))
	top.add_child(_btn("关闭盲测", INK, PAPER, close_panel, Vector2(124, 52), 18))

	cluster_state_lbl = _lbl("", SEA, 18)
	vbox.add_child(cluster_state_lbl)

	var q_panel := PanelContainer.new()
	q_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 18, Color("c4d8ce")))
	vbox.add_child(q_panel)

	prompt_lbl = _lbl("", INK, 21)
	q_panel.add_child(prompt_lbl)

	choices_box = VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 16)
	choices_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(choices_box)

	hint_lbl = _lbl("", SEA, 18)
	vbox.add_child(hint_lbl)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 16)
	vbox.add_child(bot)

	light_hint_btn = _btn("方向轻提示（不重置冷却）", MINT, INK, use_light_hint, Vector2(236, 54), 18)
	bot.add_child(light_hint_btn)

	full_sol_btn = _btn("查看完整解法（重置 7 天冷却）", CORAL, PAPER, use_full_solution, Vector2(256, 54), 18)
	bot.add_child(full_sol_btn)

	motor_slip_btn = _btn("刚才手滑（不计失误）", PAPER, INK, mark_motor_slip, Vector2(204, 54), 17)
	motor_slip_btn.visible = false
	bot.add_child(motor_slip_btn)

	next_btn = _btn("下一道盲测题 →", GOLD, INK, load_next_item, Vector2(180, 54), 19)
	next_btn.visible = false
	bot.add_child(next_btn)

func open_cluster(book_ref, cluster_id: String, target_level: String = "", target_behavior: String = ""):
	_ensure_built()
	if bank == null:
		bank = AssessmentBankScript.new(AssessmentBankScript.ALL_AGE_PATHS)
	book = book_ref
	active_cluster = cluster_id
	preferred_level = target_level
	preferred_behavior = target_behavior
	visible = true
	load_next_item()

func close_panel():
	# 12C 规则：已看到未作答盲测题面时退出，按曝光记入 variant_roots_seen（不扣星级、不可重进刷同题）
	if visible and not current_item.is_empty() and not answered and book != null and bank != null:
		bank.record_exposed_on_exit(book, str(current_item.get("item_id", "")))
		book.save()
	ReadAloudScript.stop()
	visible = false
	closed.emit()

func load_next_item():
	if book == null or bank == null:
		return
	used_hint_level = "none"
	answered = false
	next_btn.visible = false
	if motor_slip_btn != null:
		motor_slip_btn.visible = false
	for c in choices_box.get_children():
		choices_box.remove_child(c)
		c.queue_free()

	var info: Dictionary = Learning.CORE_CLUSTERS.get(active_cluster, {"label": active_cluster})
	var c_rec: Dictionary = book.profile().learning_ledger.get("clusters", {}).get(active_cluster, {})
	var st_name := str(c_rec.get("state", "unseen"))
	header_lbl.text = "隔离盲测 · %s（%s）" % [str(info.get("label", active_cluster)), active_cluster]
	cluster_state_lbl.text = "当前掌握态：%s · 仅使用未见过 variant_root 的盲测题，绝不扣减离线星级" % st_name

	var need_new_fam: bool = st_name in ["unseen", "exposed", "practiced", "independent"]
	current_item = bank.pick_next_item(active_cluster, book.profile().learning_ledger, need_new_fam, preferred_level, preferred_behavior)
	if current_item.is_empty() and need_new_fam:
		current_item = bank.pick_next_item(active_cluster, book.profile().learning_ledger, false, preferred_level, preferred_behavior)
	if current_item.is_empty():
		prompt_lbl.text = "本能力簇的全部隔离盲测微包已覆盖完毕！可在家长页导出 .sbwsave.json 备份证据链。"
		hint_lbl.text = "所有新变式已覆盖完毕。"
		light_hint_btn.disabled = true
		full_sol_btn.disabled = true
		return

	light_hint_btn.disabled = false
	full_sol_btn.disabled = false
	prompt_lbl.text = "[%s · %s] %s" % [str(current_item.item_id), str(current_item.difficulty_level), str(current_item.prompt)]
	hint_lbl.text = "请选择答案。查看方向轻提示不重置 7 天复测冷却。"
	ReadAloudScript.sync_from_book(book)
	var r_chan := str(AdaptiveScript.get_state(book).get("reading_channel", "read_aloud"))
	if r_chan == "read_aloud":
		ReadAloudScript.speak(str(current_item.prompt))

	var choices: Array = current_item.get("choices", [])
	for i in choices.size():
		var b := _btn("%s. %s" % [["A", "B", "C", "D"][i % 4], str(choices[i])], INK, PAPER, func(): choose_option(i), Vector2(420, 56), 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choices_box.add_child(b)

func use_light_hint():
	if current_item.is_empty() or answered:
		return
	if used_hint_level == "none":
		used_hint_level = "light"
	SfxScript.play("click")
	hint_lbl.text = "方向轻提示（不重置冷却）：" + str(current_item.get("light_hint", ""))

func use_full_solution(now_utc: int = -1):
	if current_item.is_empty() or answered:
		return
	used_hint_level = "full_solution"
	hint_lbl.text = "完整解法（已重置 7 天复测冷却）：" + str(current_item.get("full_solution", ""))
	if book != null and bank != null:
		# 立即记录查看完整解法，按契约 26 重置 7 天冷却，并同步 12D 复核元数据与 12C 信号
		var res := bank.submit_response(book, str(current_item.item_id), -1, "full_solution", false, now_utc)
		PortfolioScript.sync_from_blind_submission(book.profile().learning_ledger, active_cluster, false, "full_solution", now_utc)
		AdaptiveScript.record_attempt_signal(book, active_cluster, "hinted_pass", "", false, false)
		book.save()
		answered = true
		next_btn.visible = true
		item_submitted.emit(active_cluster, res)

func mark_motor_slip():
	if book == null or current_item.is_empty():
		return
	var r := AdaptiveScript.revert_last_motor_slip(book, active_cluster)
	# 12D：手滑撤销后立即重算该能力簇（保留已曝光 variant_root，但清除误挂的 needs_recheck，间隔已足无需多等 7 天）
	PortfolioScript.recalculate_cluster(book.profile().learning_ledger, active_cluster)
	book.save()
	if motor_slip_btn != null:
		motor_slip_btn.visible = false
	hint_lbl.text = str(r.message)

func choose_option(idx: int, now_utc: int = -1) -> Dictionary:
	if current_item.is_empty() or answered or book == null or bank == null:
		return {"ok": false}
	answered = true
	var ts: int = now_utc if now_utc >= 0 else int(Time.get_unix_time_from_system())
	var ledger: Dictionary = book.profile().learning_ledger
	PortfolioScript.ensure_portfolio_fields(ledger)
	var prev_c: Dictionary = ledger.clusters.get(active_cluster, {}) if ledger.clusters is Dictionary else {}
	var prev_m: Dictionary = PortfolioScript.ensure_cluster_meta(ledger, active_cluster)
	var prev_state: String = str(prev_c.get("state", "unseen"))
	var prev_earliest: int = maxi(int(prev_m.get("earliest_retest_utc", 0)), int(prev_c.get("earliest_retest_utc", 0)))
	var prev_needs_recheck: bool = bool(prev_c.get("needs_recheck_transfer", false)) or ("needs_recheck" in prev_m.get("notes", []))
	var prev_disputed_pending: bool = ("disputed_pending" in prev_m.get("notes", []))
	var res := bank.submit_response(book, str(current_item.item_id), idx, used_hint_level, false, ts)
	var beh_ids: Array = current_item.get("behavior_ids", [])
	var err_cause := str(beh_ids[0]) if not beh_ids.is_empty() else active_cluster
	var is_ok: bool = bool(res.get("correct", false))
	var sync_res: Dictionary = PortfolioScript.sync_from_blind_submission(ledger, active_cluster, is_ok, used_hint_level, ts, prev_state, prev_earliest, prev_needs_recheck, prev_disputed_pending)
	if str(sync_res.get("state", "")) != "":
		res["cluster_state"] = str(sync_res.state)
	AdaptiveScript.record_attempt_signal(book, active_cluster, "independent_pass" if is_ok else "fail", err_cause, false, false)
	book.save()
	var full_sol := str(current_item.get("full_solution", ""))
	if is_ok:
		SfxScript.play("chime_ok")
		hint_lbl.text = "✓ 回答正确！能力簇状态 → %s。解析：%s" % [str(res.get("cluster_state", "")), full_sol]
	else:
		SfxScript.play("chime_hint")
		hint_lbl.text = "还差一步（不扣星级）！解析：%s" % full_sol
		if motor_slip_btn != null:
			motor_slip_btn.visible = true
	cluster_state_lbl.text = "当前掌握态：%s · 已记录只追加学习证据" % str(res.get("cluster_state", ""))
	next_btn.visible = true
	item_submitted.emit(active_cluster, res)
	return res
