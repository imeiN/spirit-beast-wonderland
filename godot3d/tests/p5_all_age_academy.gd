extends SceneTree
# 第五阶段自动化单元测试（含代码评审全部高危缺陷防回归断言）：
# 1) 全龄 480 份隔离盲测库 (P1–P9)：review_status="教研待盲审"、P8/P9 选项 A/B/C 严格 20/20/20 均衡、
#    require_new_family=true 在 preferred_level/preferred_behavior 下绝不旁路 seen_fams、退出按曝光记入。
# 2) BlindAssessmentController：use_full_solution 必中断连胜、close_panel 记未答曝光、self_read 不强朗读、手滑回撤。
# 3) 12C 五维正交支持(含 reading_channel 联动 accessibility.read_aloud)、12E 五题窗口/两族/第14日示范时间线、
#    14E 直接 U* 先备门控与 U30 捷径反例。
# 4) 13E 三种体验模式/公共副本切换/变式追问/LX01-05 去重 + 08A-10A 分层代表点 + 11A 试验后暂存退出与 G06 四结局。
# 5) AllAgeAcademyController & ChronicleGuildController 朗读摘要零崩溃 + 契约 25 全容器 separation>=16 + 0 孤儿节点。

const BookScript = preload("res://scripts/book.gd")
const BankScript = preload("res://scripts/core/assessment_bank.gd")
const LearningScript = preload("res://scripts/core/learning_engine.gd")
const AdaptiveScript = preload("res://scripts/core/adaptive_selector_engine.gd")
const StudioScript = preload("res://scripts/core/studio_artifacts_engine.gd")
const TieredScript = preload("res://scripts/core/tiered_voyage_engine.gd")
const AcademyScene = preload("res://ui/all_age_academy_layer.tscn")
const ChronicleScene = preload("res://ui/chronicle_guild_layer.tscn")
const BlindScene = preload("res://ui/blind_assessment_layer.tscn")

var failures: Array = []

func _check(cond: bool, msg: String):
	if not cond:
		failures.append(msg)
		push_error("FAIL: " + msg)

func _init():
	call_deferred("_run")

func _audit_box_separations(node: Node, context_tag: String):
	if node is BoxContainer:
		var sep: int = int(node.get_theme_constant("separation"))
		_check(sep >= 16, "%s BoxContainer separation=%d < 16 (%s)" % [context_tag, sep, node.name])
	for ch in node.get_children():
		_audit_box_separations(ch, context_tag)

func _run():
	var book = BookScript.new()
	book.save_path = "user://test-p5-all-age.json"
	book.select("fox")

	# ---------- 1. 全龄 480 题盲测库 + 防旁路门禁 + 选项分布 + 审核态 ----------
	var default_bank := BankScript.new()
	_check(default_bank.items.size() == 360, "DEFAULT_PATHS preserves exact 360 items")

	var all_bank := BankScript.new(BankScript.ALL_AGE_PATHS)
	_check(all_bank.items.size() == 480, "ALL_AGE_PATHS loads exact 480 blind items, got %d" % all_bank.items.size())
	_check(all_bank.by_cluster.size() == 30, "ALL_AGE_PATHS covers 30/30 core clusters")

	var seen_roots := {}
	var lv_counts := {}
	var u_counts := {}
	var p8_ans := {0: 0, 1: 0, 2: 0}
	var p9_ans := {0: 0, 1: 0, 2: 0}
	for it in all_bank.items:
		_check(str(it.exposure_scope) == "blind_reserved", "strictly blind_reserved")
		var vr := str(it.variant_root)
		_check(not seen_roots.has(vr), "unique variant_root: " + vr)
		seen_roots[vr] = true
		lv_counts[str(it.difficulty_level)] = int(lv_counts.get(str(it.difficulty_level), 0)) + 1
		var iid := str(it.item_id)
		if iid.begins_with("RES_P8_"):
			_check(str(it.review_status) == "教研待盲审", "P8 review_status 教研待盲审")
			p8_ans[int(it.answer_index)] = int(p8_ans.get(int(it.answer_index), 0)) + 1
		elif iid.begins_with("RES_P9_"):
			_check(str(it.review_status) == "教研待盲审", "P9 review_status 教研待盲审")
			p9_ans[int(it.answer_index)] = int(p9_ans.get(int(it.answer_index), 0)) + 1
		for b in it.get("behavior_ids", []):
			if str(b).begins_with("U"):
				u_counts[str(b)] = int(u_counts.get(str(b), 0)) + 1

	_check(p8_ans[0] == 20 and p8_ans[1] == 20 and p8_ans[2] == 20, "P8 answer_index balanced 20/20/20")
	_check(p9_ans[0] == 20 and p9_ans[1] == 20 and p9_ans[2] == 20, "P9 answer_index balanced 20/20/20")
	_check(u_counts.size() == 30, "all 30 U01-U30 covered")

	# 关键防回归：require_new_family=true 在 preferred_behavior/preferred_level 下绝不能返回已见 family_id！
	var fake_ledger := {
		"clusters": {
			"LOG_COUNTEREXAMPLE": {
				"variant_roots_seen": [],
				"families_seen": ["FAM_P9_U30_LV5", "FAM_P9_U30_LV6"]
			}
		}
	}
	var guarded_pick := all_bank.pick_next_item("LOG_COUNTEREXAMPLE", fake_ledger, true, "LV5", "U30")
	_check(not ("FAM_P9_U30_LV5" == str(guarded_pick.get("family_id", ""))) and not ("FAM_P9_U30_LV6" == str(guarded_pick.get("family_id", ""))), "require_new_family=true never bypasses seen_fams even with preferred_behavior")
	# 12C 审核门禁开关验证：strict_reviewed_only=true 拒绝「教研待盲审」
	all_bank.strict_reviewed_only = true
	var strict_chk := all_bank.validate_candidate_for_blind_test(all_bank.by_id["RES_P8_LV1_01"])
	_check(not strict_chk.ok and str(strict_chk.reason).begins_with("review_pending:"), "strict_reviewed_only rejects pending items")
	all_bank.strict_reviewed_only = false

	# ---------- 2. BlindAssessmentController 曝光、full_solution 断连胜与手滑回撤 ----------
	var bal = BlindScene.instantiate()
	root.add_child(bal)
	AdaptiveScript.set_preference(book, "reading_channel", "self_read")
	_check(not bool(book.accessibility().get("read_aloud", true)), "reading_channel=self_read syncs accessibility.read_aloud=false")
	bal.open_cluster(book, "MATH_PART_WHOLE", "LV1", "")
	_audit_box_separations(bal, "BlindAssessmentController")
	var exposed_vr := str(bal.current_item.get("variant_root", ""))
	_check(exposed_vr != "" and str(bal.current_item.get("difficulty_level", "")) == "LV1", "blind controller picks LV1 item")
	# 未作答退出 -> 必须按曝光记入 variant_roots_seen
	bal.close_panel()
	var seen_after_exit: Array = book.profile().learning_ledger.get("clusters", {}).get("MATH_PART_WHOLE", {}).get("variant_roots_seen", [])
	_check(exposed_vr in seen_after_exit, "12C closing unanswered blind item records variant_root exposure")

	# 连续两次独立通过 -> 查看 full_solution 必须中断连胜！
	AdaptiveScript.record_attempt_signal(book, "MATH_PART_WHOLE", "independent_pass", "", false, false)
	bal.open_cluster(book, "MATH_PART_WHOLE", "LV2", "")
	bal.use_full_solution(1798400000)
	_check(int(AdaptiveScript.get_state(book).cluster_streaks["MATH_PART_WHOLE"].ok_streak) == 0, "12C use_full_solution resets ok_streak to 0")
	bal.close_panel()
	root.remove_child(bal)
	bal.free()

	# ---------- 3. 12C / 12E 五题窗口 + 14E 先备逐项校验 ----------
	var pref := AdaptiveScript.set_preference(book, "input_mode", "tap_twice")
	_check(pref.ok and not pref.penalized_mastery, "12C input_mode zero penalty")
	AdaptiveScript.record_attempt_signal(book, "MATH_OPT_LP", "fail", "M18", false, false)
	book.record_evidence({"cluster_id": "MATH_OPT_LP", "item_id": "SLIP_TEST", "variant_root": "VR_SLIP_TEST", "exposure": "public_practice", "independent": false})
	var rev_slip := AdaptiveScript.revert_last_motor_slip(book, "MATH_OPT_LP")
	var ev_log: Array = book.profile().learning_ledger.evidence_log
	var last_ev: Dictionary = ev_log[ev_log.size() - 1]
	_check(rev_slip.ok and bool(rev_slip.ledger_retracted) and int(AdaptiveScript.get_state(book).cluster_streaks["MATH_OPT_LP"].fail_same_streak) == 0, "12C revert_last_motor_slip rolls back fail streak & retracts ledger slip")
	_check(bool(last_ev.get("retracted_motor_slip", false)) and not bool(last_ev.get("counts_as_attempt", true)), "12C evidence_log marks retracted_motor_slip=true & counts_as_attempt=false")

	# 12E L08 严格 5 题窗口校验（至少 4/5 对且跨 >=2 族）
	var w5_ok := [{"fam": "A", "ok": true}, {"fam": "A", "ok": false}, {"fam": "B", "ok": true}, {"fam": "A", "ok": true}, {"fam": "B", "ok": true}]
	var w5_single := [{"fam": "A", "ok": true}, {"fam": "A", "ok": false}, {"fam": "A", "ok": true}, {"fam": "A", "ok": true}, {"fam": "A", "ok": true}]
	var w4_short := [{"fam": "A", "ok": true}, {"fam": "B", "ok": true}, {"fam": "A", "ok": true}, {"fam": "B", "ok": true}]
	var t_full := AdaptiveScript.audit_12e_l08_timeline(w5_ok, ["ctx1", "ctx2"], "l08_full_demo", "unseen_formal_pass", 11)
	var t_eng := AdaptiveScript.audit_12e_l08_timeline(w5_ok, ["ctx1", "ctx2"], "unrelated_lx05_english", "unseen_formal_pass", 11)
	var t_1fam := AdaptiveScript.audit_12e_l08_timeline(w5_single, ["ctx1", "ctx2"], "unrelated_lx05_english", "unseen_formal_pass", 11)
	var t_short := AdaptiveScript.audit_12e_l08_timeline(w4_short, ["ctx1", "ctx2"], "unrelated_lx05_english", "unseen_formal_pass", 11)
	var t_orig := AdaptiveScript.audit_12e_l08_timeline(w5_ok, ["ctx1", "ctx2"], "l08_full_demo", "teach_on_original", 11)
	_check(t_full.independent_met and t_full.transfer_met and t_full.earliest_retest_day == 21 and t_full.day21_certified, "12E L08 full timeline passes")
	_check(t_eng.earliest_retest_day == 18, "12E unrelated LX05 keeps earliest Day 18")
	_check(not t_1fam.independent_met and not t_short.independent_met, "12E requires 5-item window and >=2 families")
	_check(not t_orig.day21_certified, "12E teaching on original does not certify Day 21")

	# 14E 直接先备门控：未做 U01 时直接校准 U02 必须被拦！同时核查小学 N* 先备诚实提示
	var u1_pre := AdaptiveScript.check_14e_all_prereqs(book, "U01")
	_check(u1_pre.missing_u.is_empty() and not u1_pre.missing_n.is_empty(), "14E check_14e_all_prereqs surfaces elementary missing_n prereqs")
	var u2_early := AdaptiveScript.verify_14e_unit(book, "U02", true)
	_check(not u2_early.ok and "U01" in u2_early.missing_prereqs, "14E enforces direct U01 prereq before U02")
	for i in range(1, 31):
		var ur := AdaptiveScript.verify_14e_unit(book, "U%02d" % i, true)
		_check(ur.ok, "14E sequential prereq-gated verify U%02d" % i)
	_check(AdaptiveScript.verify_u30_shortcut_counterexample().ok, "14E U30 counterexample 2 < 4")

	# ---------- 4. 13E 三模式/公共副本/变式/去重 + 08A-11A ----------
	_check(StudioScript.set_play_mode(book, "spot_bug").ok, "13E set play mode")
	_check(StudioScript.toggle_public_copy(book).ok, "13E toggle public copy")
	var lx1 := StudioScript.attempt_artifact(book, "LX01", "clarify_bag", "trans_pair")
	var lx5 := StudioScript.attempt_artifact(book, "LX05", "ask_big_small", "trans_pair")
	_check(lx1.ok and not lx1.dedup_single_record and lx5.ok and lx5.dedup_single_record, "13E LX01+LX05 revision dedup")
	_check(StudioScript.mark_perturb_checked(book, "LX01").ok, "13E perturb_checked recorded")
	for lx_id in StudioScript.ARTIFACT_IDS:
		var good_ch := ""
		for ch in StudioScript.ARTIFACTS[lx_id].choices:
			if bool(ch.correct): good_ch = str(ch.id)
		_check(StudioScript.attempt_artifact(book, lx_id, good_ch).ok, "13E artifact " + lx_id)

	_check(TieredScript.set_part1_tier(book, "challenge").ok and TieredScript.get_part1_tier(book) == "challenge", "08A-10A tier set/get")
	_check(TieredScript.mark_tiered_spotlight(book, "A07").count == 1, "08A spotlight marked")
	_check(TieredScript.verify_part1_challenge_math().ok, "08A-10A challenge formulas")
	# 11A 试验后暂存退出 -> 正式交付 -> G06 四结局
	var stg := TieredScript.stage_realm_trial(book, "D01")
	_check(stg.ok and stg.staged_only and TieredScript.realm_completed_count(book, "D") == 0, "11A stage_realm_trial saves without completing")
	for r_id in ["E", "D", "F"]:
		for k in range(1, 7):
			_check(TieredScript.complete_realm_episode(book, "%s%02d" % [r_id, k]).ok, "11A %s%02d" % [r_id, k])
	for k in range(1, 6):
		_check(TieredScript.complete_realm_episode(book, "G%02d" % k).ok, "11A G%02d" % k)
	var g6 := TieredScript.record_g06_finale(book, "give_original", "academy")
	_check(g6.ok and not g6.wiped_inventory_or_mastery, "11A G06 ending preserves all data")

	# ---------- 5. save-v2 往返 + UI 契约 25 separation>=16 + 朗读零崩溃 + 0 孤儿 ----------
	var b_json: String = book.export_backup_json()
	var book2 = BookScript.new()
	var imp_res := book2.import_backup_json(b_json)
	_check(imp_res.ok, "save-v2 backup roundtrip: " + str(imp_res))
	_check(StudioScript.get_summary(book2).passed == 12, "13E persisted")
	_check(AdaptiveScript.get_state(book2).junior_verified.size() == 30, "14E persisted")
	_check(TieredScript.realm_completed_count(book2, "G") == 6, "11A persisted")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ui = AcademyScene.instantiate()
	root.add_child(ui)
	ui.open_panel(book2, 0)
	for t in 4:
		ui.switch_tab(t)
		_audit_box_separations(ui, "AllAgeAcademy Tab %d" % t)
	# 实测朗读摘要按钮回调绝不再报类型错！
	ui._on_read_aloud()
	_check(ui.find_children("*", "SubViewport", true, false).is_empty(), "0 SubViewports")
	ui.close_panel()
	root.remove_child(ui)
	ui.free()

	# 顺带核验 ChronicleGuildController 朗读摘要同样修复零崩溃
	var cg = ChronicleScene.instantiate()
	root.add_child(cg)
	cg.open_panel(book2, 0)
	cg._on_read_aloud()
	cg.close_panel()
	root.remove_child(cg)
	cg.free()

	await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before, "0 orphan nodes (%d -> %d)" % [orphans_before, orphans_after])

	if failures.is_empty():
		print("PASS p5_all_age_academy (review-hardened: 480 balanced blind + strict family gate + exposure + sep>=16 + TTS safe + 0 orphans)")
		quit(0)
	else:
		print("FAIL p5_all_age_academy: %d failure(s)" % failures.size())
		quit(1)
