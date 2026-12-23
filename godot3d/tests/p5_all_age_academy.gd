extends SceneTree
# 第五阶段自动化单元测试：
# 1) 全龄 480 份隔离盲测库 (P1–P9)：30/30 核心能力簇全覆盖、LV1–LV6 全档齐备、
#    14E 初中衔接 U01–U30 全覆盖且每单元 2 题、480 个唯一 item_id & variant_root、
#    按目标档/单元精准抽题，且原 DEFAULT_PATHS 严格保持 360 题零回归。
# 2) 12C 五维正交支持与单步调档（手滑不计失误、照范例不升档、连胜 2 次邀三选一、拒绝不扣分）
#    + 12E L08 时间线 4 项反例 + 14E U01–U30 算理与 U30 捷径反例验证。
# 3) 13E 画室十二件实物 LX01–LX12 正面先试背面后翻、公开教学不抵盲测、LX08/10/11 数值验算。
# 4) 08A–10A 三档分层换档零重复奖与 9 组核心进阶算式 + 11A D/E -> F -> G 门控、D05/F02/F05/G06 核验。
# 5) save-v2 备份往返 + AllAgeAcademyController 四页签 UI 零 SubViewport 与零孤儿节点核查。

const BookScript = preload("res://scripts/book.gd")
const LearningScript = preload("res://scripts/core/learning_engine.gd")
const BankScript = preload("res://scripts/core/assessment_bank.gd")
const AdaptiveScript = preload("res://scripts/core/adaptive_selector_engine.gd")
const StudioScript = preload("res://scripts/core/studio_artifacts_engine.gd")
const TieredScript = preload("res://scripts/core/tiered_voyage_engine.gd")
const AcademyScene = preload("res://ui/all_age_academy_layer.tscn")

var failures: Array = []

func _check(cond: bool, msg: String):
	if not cond:
		failures.append(msg)
		push_error("FAIL: " + msg)

func _init():
	call_deferred("_run")

func _run():
	var book = BookScript.new()
	book.save_path = "user://test-p5-all-age.json"
	book.select("fox")

	# ---------- 1. 全龄 480 份隔离盲测库 (P1–P9) ----------
	var default_bank := BankScript.new()
	_check(default_bank.items.size() == 360, "DEFAULT_PATHS preserves exact 360 items")

	var all_bank := BankScript.new(BankScript.ALL_AGE_PATHS)
	_check(all_bank.items.size() == 480, "ALL_AGE_PATHS loads exact 480 blind items, got %d" % all_bank.items.size())
	_check(all_bank.by_cluster.size() == 30, "ALL_AGE_PATHS covers 30/30 core clusters")
	var seen_roots := {}
	var lv_counts := {}
	var u_counts := {}
	for it in all_bank.items:
		_check(str(it.exposure_scope) == "blind_reserved", "all 480 items strictly blind_reserved")
		var vr := str(it.variant_root)
		_check(not seen_roots.has(vr), "unique variant_root: " + vr)
		seen_roots[vr] = true
		var lv := str(it.difficulty_level)
		lv_counts[lv] = int(lv_counts.get(lv, 0)) + 1
		for b in it.get("behavior_ids", []):
			if str(b).begins_with("U"):
				u_counts[str(b)] = int(u_counts.get(str(b), 0)) + 1
	for lv_req in ["LV1", "LV2", "LV3", "LV4", "LV5", "LV6"]:
		_check(int(lv_counts.get(lv_req, 0)) >= 30, "level %s has >=30 items, got %d" % [lv_req, int(lv_counts.get(lv_req, 0))])
	_check(u_counts.size() == 30, "all 30 junior-high units U01-U30 covered in blind bank, got %d" % u_counts.size())
	for i in range(1, 31):
		var uid := "U%02d" % i
		_check(int(u_counts.get(uid, 0)) == 2, "unit %s has exact 2 blind items" % uid)

	# 按目标难度档 LV1 与初中单元 U30 精准抽题
	var pick_lv1 := all_bank.pick_next_item("MATH_PART_WHOLE", book.profile().learning_ledger, false, "LV1", "")
	var pick_u30 := all_bank.pick_next_item("LOG_COUNTEREXAMPLE", book.profile().learning_ledger, false, "LV5", "U30")
	_check(not pick_lv1.is_empty() and str(pick_lv1.difficulty_level) == "LV1", "preferred_level LV1 picker exact")
	_check(not pick_u30.is_empty() and "U30" in pick_u30.behavior_ids, "preferred_behavior U30 picker exact")

	# ---------- 2. 12C 自适应选题 + 12E L08 时间线 + 14E 初中 30 单元 ----------
	var pref := AdaptiveScript.set_preference(book, "input_mode", "tap_twice")
	_check(pref.ok and not pref.penalized_mastery, "12C changing input_mode never penalizes mastery")
	# 纯手滑不计入失误
	var slip := AdaptiveScript.record_attempt_signal(book, "MATH_PART_WHOLE", "fail", "calc", false, true)
	_check(slip.ok and bool(slip.get("ignored_as_motor_slip", false)), "12C motor slip ignored")
	# 照范例改数字成功不计独立升档
	var cp := AdaptiveScript.record_attempt_signal(book, "MATH_PART_WHOLE", "independent_pass", "", true, false)
	_check(cp.action == "unseen_without_example", "12C copied example triggers unseen construction without level up")
	# 独立成功 1 次 -> 换表示不跳级；连续 2 次 -> 邀请三选一升档
	var s1 := AdaptiveScript.record_attempt_signal(book, "MATH_PART_WHOLE", "independent_pass", "", false, false)
	var s2 := AdaptiveScript.record_attempt_signal(book, "MATH_PART_WHOLE", "independent_pass", "", false, false)
	_check(s1.action == "swap_representation_same_level", "12C 1 independent pass swaps representation only")
	_check(s2.action == "invite_step_up" and bool(s2.get("optional_refusable", false)), "12C 2 independent passes invite optional step-up")
	# 拒绝挑战不阻断主线、不扣分
	var dec := AdaptiveScript.apply_level_decision(book, "MATH_PART_WHOLE", "LV3", true)
	_check(dec.ok and dec.declined and dec.mainline_unblocked, "12C declining challenge keeps mainline unblocked")
	# 同意单簇升档绝不联动整科
	var up := AdaptiveScript.apply_level_decision(book, "MATH_PART_WHOLE", "LV3", false)
	_check(up.ok and up.level == "LV3" and not up.whole_subject_changed, "12C level update affects single cluster only")
	# 安静走收起邀请
	AdaptiveScript.set_preference(book, "willingness", "quiet_walk")
	_check(AdaptiveScript.recommend_next_step(book, "MATH_PART_WHOLE").suppress_invites, "12C quiet_walk suppresses invites")
	AdaptiveScript.set_preference(book, "willingness", "try_self")

	# 12E L08 证据时间线 4 项反例
	var l08_ok := AdaptiveScript.audit_12e_l08_timeline(["A", "B", "A", "B"], ["ctx1", "ctx2"], true, true)
	var l08_single_fam := AdaptiveScript.audit_12e_l08_timeline(["A", "A", "A", "A"], ["ctx1", "ctx2"], false, true)
	var l08_single_ctx := AdaptiveScript.audit_12e_l08_timeline(["A", "B", "A", "B"], ["ctx1", "ctx1"], false, true)
	var l08_eng_no_delay := AdaptiveScript.audit_12e_l08_timeline(["A", "B", "A", "B"], ["ctx1", "ctx2"], false, true)
	var l08_teach_orig := AdaptiveScript.audit_12e_l08_timeline(["A", "B", "A", "B"], ["ctx1", "ctx2"], true, false)
	_check(l08_ok.independent_met and l08_ok.transfer_met and l08_ok.earliest_retest_day == 21 and not l08_ok.day18_allowed_as_retest and l08_ok.day21_certified, "12E L08 demo on Day 14 shifts earliest retest to Day 21")
	_check(not l08_single_fam.independent_met and not l08_single_fam.transfer_met, "12E single family blocks transfer")
	_check(l08_single_ctx.independent_met and not l08_single_ctx.transfer_met, "12E single context blocks transfer")
	_check(l08_eng_no_delay.earliest_retest_day == 18, "12E unrelated English clarification does not delay L08")
	_check(not l08_teach_orig.day21_certified, "12E teaching on original drawing does not certify Day 21 retest")

	# 14E 30 单元全核验 + U30 捷径反例
	for i in range(1, 31):
		_check(AdaptiveScript.verify_14e_unit(book, "U%02d" % i).ok, "14E unit U%02d verified" % i)
	var u30_ce := AdaptiveScript.verify_u30_shortcut_counterexample()
	_check(u30_ce.ok and u30_ce.max_at_0 == 2 and u30_ce.max_at_4 == 4, "14E U30 shortcut counterexample 2 < 4")

	# ---------- 3. 13E 画室十二件实物 (LX01–LX12) ----------
	_check(StudioScript.ARTIFACTS.size() == 12, "13E has exact 12 studio artifacts")
	var b1 := StudioScript.compute_lx08_curtain_bounds(20, 4, 1)
	var b2 := StudioScript.compute_lx08_curtain_bounds(20, 5, 3)
	_check(b1.min_faded == 4 and b1.max_faded == 19 and b2.min_faded == 5 and b2.max_faded == 17, "13E LX08 bounds [4,19] -> [5,17]")
	var s10 := StudioScript.simulate_lx10_scroll(1, 2, 6, 6)
	_check(s10.visited == [1, 3, 5] and not s10.hit_stop and s10.overshot, "13E LX10 odd+2 skips 6 & overshoots")
	var w_sync := StudioScript.simulate_lx11_windows(true, false, true)
	var w_bug := StudioScript.simulate_lx11_windows(true, false, false)
	_check(not w_sync.left and w_sync.right and not w_bug.left and not w_bug.right, "13E LX11 sync swap vs sequential bug both-closed")
	# 自由逆序拆袋 LX12 -> LX01，试错也能翻背面且绝不替代正式盲测
	for lx_id in StudioScript.ARTIFACT_IDS:
		var meta: Dictionary = StudioScript.ARTIFACTS[lx_id]
		var good_ch := ""
		for ch in meta.choices:
			if bool(ch.correct): good_ch = str(ch.id)
		var ar := StudioScript.attempt_artifact(book, lx_id, good_ch)
		_check(ar.ok and ar.back_unlocked and not ar.grants_academic_cert, "13E artifact %s passed & no academic cert" % lx_id)

	# ---------- 4. 08A–10A 三档分层 + 11A 四域回访 (D01–G06) ----------
	_check(TieredScript.set_part1_tier(book, "challenge").ok and not TieredScript.set_part1_tier(book, "starter").extra_reward_granted, "08A-10A tier switch grants 0 duplicate rewards")
	_check(TieredScript.verify_part1_challenge_math().ok, "08A-10A 9 core challenge formulas verified")
	# 11A 门控：未完 D+E 时 F 和 G 锁定
	_check(TieredScript.is_realm_unlocked(book, "D") and TieredScript.is_realm_unlocked(book, "E"), "11A D & E open in any order")
	_check(not TieredScript.is_realm_unlocked(book, "F") and not TieredScript.is_realm_unlocked(book, "G"), "11A F & G gated until D+E complete")
	_check(not TieredScript.complete_realm_episode(book, "F01").ok, "11A rejects F01 before D+E complete")
	for i in range(1, 7):
		_check(TieredScript.complete_realm_episode(book, "E%02d" % i).ok, "11A E first: E%02d" % i)
	_check(not TieredScript.is_realm_unlocked(book, "F"), "11A F still locked after only E")
	for i in range(1, 7):
		_check(TieredScript.complete_realm_episode(book, "D%02d" % i).ok, "11A D next: D%02d" % i)
	_check(TieredScript.is_realm_unlocked(book, "F") and not TieredScript.is_realm_unlocked(book, "G"), "11A F unlocked after D+E, G still locked")
	for i in range(1, 7):
		_check(TieredScript.complete_realm_episode(book, "F%02d" % i).ok, "11A F%02d" % i)
	_check(TieredScript.is_realm_unlocked(book, "G"), "11A G unlocked after F")
	for i in range(1, 6):
		_check(TieredScript.complete_realm_episode(book, "G%02d" % i).ok, "11A G%02d" % i)
	var g6 := TieredScript.record_g06_finale(book, "copy_both", "roam")
	_check(g6.ok and not g6.wiped_inventory_or_mastery, "11A G06 finale preserves all inventory & mastery")
	# D05 / F02 / F05 算理
	var d05_all := TieredScript.solve_11a_d05_cars(70, 999)
	var d05_cap := TieredScript.solve_11a_d05_cars(70, 4)
	_check(d05_all.size() == 2 and d05_cap.size() == 1 and d05_cap[0].small_4 == 14 and d05_cap[0].big_7 == 2, "11A D05 (7,6)&(14,2), big<=4 -> (14,2)")
	_check(TieredScript.evaluate_11a_f02_budget(2, 1, 0, 12).ok and TieredScript.evaluate_11a_f02_budget(1, 2, 0, 12).over_budget, "11A F02 11<=12 ok, 13>12 over")
	_check(TieredScript.evaluate_11a_f05_schedule(2).days == 5 and TieredScript.evaluate_11a_f05_schedule(1).days == 7, "11A F05 parallel 5 vs serial 7")

	# ---------- 5. save-v2 备份往返 & UI 零泄漏 ----------
	var b_json: String = book.export_backup_json()
	var book2 = BookScript.new()
	_check(book2.import_backup_json(b_json).ok, "save-v2 backup preserves Phase 5 academy state")
	_check(StudioScript.get_summary(book2).passed == 12, "13E 12 artifacts persisted")
	_check(AdaptiveScript._state(book2).junior_verified.size() == 30, "14E 30 units persisted")
	_check(TieredScript.realm_completed_count(book2, "G") == 6, "11A 24 episodes persisted")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ui = AcademyScene.instantiate()
	root.add_child(ui)
	ui.open_panel(book2, 0)
	for t in 4:
		ui.switch_tab(t)
	_check(ui.find_children("*", "SubViewport", true, false).is_empty(), "AllAgeAcademyController uses 0 SubViewports")
	ui.close_panel()
	root.remove_child(ui)
	ui.free()
	await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before, "AllAgeAcademyController 0 orphans (%d -> %d)" % [orphans_before, orphans_after])

	if failures.is_empty():
		print("PASS p5_all_age_academy (480 blind LV1-LV6 + 12C/E + 13E LX01-12 + 14E U01-30 + 08A-11A + 0 orphans)")
		quit(0)
	else:
		print("FAIL p5_all_age_academy: %d failure(s)" % failures.size())
		quit(1)
