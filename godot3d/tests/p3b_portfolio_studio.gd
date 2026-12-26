extends SceneTree
# 第三阶段方向 B 全量回归测试：
# 12B 个人学习档案 + 12D 间隔复习四条线 + 05E 四封纸袋/4×4精确求解与盲试 + 01E 六年愿望册 + save-v2 往返 + UI 零泄漏。

const Book = preload("res://scripts/book.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")
const Portfolio = preload("res://scripts/core/portfolio_review_engine.gd")
const Pattern = preload("res://scripts/core/pattern_blind_test_engine.gd")
const Wishbook = preload("res://scripts/core/wishbook_engine.gd")
const StudioScene = preload("res://ui/portfolio_studio_layer.tscn")

const BASE_UTC: int = 1700000000
const DAY: int = 86400

func _check(cond: bool, msg: String):
	if not cond:
		push_error("FAIL p3b_portfolio_studio: " + msg)
		quit(1)

func _init():
	call_deferred("_run")

func _run():
	var orphans_before: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var b = Book.new()
	b.save_path = "user://test-p3b-portfolio.json"
	b.select("fox")
	b.grant_badge("RD01_ANCHOR_LIT")

	# ========== 1. 12D 四条演化线与时钟异常 ==========
	var ledger: Dictionary = Portfolio.ensure_portfolio_fields(b.profile().learning_ledger)
	var cid_norm := "MATH_COMBINATORICS"
	var d9 := BASE_UTC + 9 * DAY
	var d12 := BASE_UTC + 12 * DAY
	Portfolio.record_spaced_event(ledger, cid_norm, "transfer", true, d9, {"item_id": "T1", "family_id": "F1"})
	var r12 := Portfolio.record_spaced_event(ledger, cid_norm, "transfer", true, d12, {"item_id": "T2", "family_id": "F2"})
	_check(str(r12.state) == "can_transfer", "2nd transfer must reach can_transfer")
	_check(int(r12.earliest_retest_utc) == d12 + 7 * DAY, "earliest retest must be Day 19 exact")

	# 第 15 日自发复玩旧题（不看解法）不重启计时，也不计新证据
	var r15 := Portfolio.record_spaced_event(ledger, cid_norm, "self_practice", true, BASE_UTC + 15 * DAY)
	_check(not bool(r15.timer_restarted) and not bool(r15.counted_as_new_evidence), "Day 15 self_practice must not restart timer")
	_check(int(r15.earliest_retest_utc) == d12 + 7 * DAY, "Day 15 must preserve Day 19 retest time")

	# 第 19 日差 1 小时（6 天 23 小时）必须拒测
	var r_early := Portfolio.record_spaced_event(ledger, cid_norm, "delayed_retest", true, d12 + 7 * DAY - 3600)
	_check(not bool(r_early.ok) and str(r_early.reason) == "cooldown_not_elapsed", "6d23h must NOT satisfy 7 full days")

	# 正常线：第 19 日整点通过 -> retained_7d，抽检排在第 40、79 日
	var d19 := BASE_UTC + 19 * DAY
	var r19 := Portfolio.record_spaced_event(ledger, cid_norm, "delayed_retest", true, d19)
	_check(bool(r19.ok) and str(r19.state) == "retained_7d", "Normal line Day 19 pass -> retained_7d")
	_check(int(r19.followup_21d_utc) == BASE_UTC + 40 * DAY, "Normal line 21d followup = Day 40")
	_check(int(r19.followup_60d_utc) == BASE_UTC + 79 * DAY, "Normal line 60d followup = Day 79")

	# 教学线：第 16 日针对性教学重置 7 日至第 23 日 -> 第 23 日通过排第 44、83 日
	var cid_teach := "MATH_PARITY_INVARIANT"
	Portfolio.record_spaced_event(ledger, cid_teach, "transfer", true, d9, {"item_id": "P1", "family_id": "PF1"})
	Portfolio.record_spaced_event(ledger, cid_teach, "transfer", true, d12, {"item_id": "P2", "family_id": "PF2"})
	var r16 := Portfolio.record_spaced_event(ledger, cid_teach, "targeted_teaching", false, BASE_UTC + 16 * DAY)
	_check(bool(r16.timer_restarted) and int(r16.earliest_retest_utc) == BASE_UTC + 23 * DAY, "Day 16 teaching -> earliest Day 23")
	var r23 := Portfolio.record_spaced_event(ledger, cid_teach, "delayed_retest", true, BASE_UTC + 23 * DAY)
	_check(bool(r23.ok) and int(r23.followup_21d_utc) == BASE_UTC + 44 * DAY and int(r23.followup_60d_utc) == BASE_UTC + 83 * DAY, "Teaching line followups = Day 44 & 83")

	# 失手线：第 19 日失手保留原状态并挂附注 -> 第 20 日教学 + 第 22 日重新迁移 -> 第 29 日复测通过排第 50、89 日
	var cid_slip := "SCI_CONTROL_VAR"
	Portfolio.record_spaced_event(ledger, cid_slip, "transfer", true, d9, {"item_id": "S1", "family_id": "SF1"})
	Portfolio.record_spaced_event(ledger, cid_slip, "transfer", true, d12, {"item_id": "S2", "family_id": "SF2"})
	var r19_fail := Portfolio.record_spaced_event(ledger, cid_slip, "delayed_retest", false, d19)
	_check(bool(r19_fail.ok) and not bool(r19_fail.passed) and "needs_recheck" in r19_fail.notes, "Slip line Day 19 fail attaches needs_recheck")
	var r19_bypass := Portfolio.record_spaced_event(ledger, cid_slip, "delayed_retest", true, d19 + 60, {"item_id": "S_BYPASS"})
	_check(not bool(r19_bypass.ok) and str(r19_bypass.get("reason", "")) == "needs_fresh_transfer_first", "12D slip line must block immediate same-day re-pass before fresh transfer")
	Portfolio.record_spaced_event(ledger, cid_slip, "targeted_teaching", false, BASE_UTC + 20 * DAY)
	var r22 := Portfolio.record_spaced_event(ledger, cid_slip, "transfer", true, BASE_UTC + 22 * DAY, {"item_id": "S3", "family_id": "SF3"})
	_check(int(r22.earliest_retest_utc) == BASE_UTC + 29 * DAY, "Slip line Day 22 transfer -> earliest Day 29")
	var r29 := Portfolio.record_spaced_event(ledger, cid_slip, "delayed_retest", true, BASE_UTC + 29 * DAY)
	_check(bool(r29.ok) and int(r29.followup_21d_utc) == BASE_UTC + 50 * DAY and int(r29.followup_60d_utc) == BASE_UTC + 89 * DAY, "Slip line followups = Day 50 & 89")
	# 12D：在 retained_7d 下查看完整解法绝不能缩短已排定的 21 天抽检日
	var r30_teach := Portfolio.record_spaced_event(ledger, cid_slip, "targeted_teaching", false, BASE_UTC + 30 * DAY)
	_check(int(r30_teach.earliest_retest_utc) == BASE_UTC + 50 * DAY, "Targeted teaching in retained_7d must NEVER shorten 21d followup due date")
	# 12B：对唯一延迟复测通过记录标「设备错触」后，须撤销派生的 retained_7d 并保留历史最高态
	var disp_acc_ret := Portfolio.file_parent_dispute(ledger, int(r29.seq), "accidental_touch", "复测误点")
	_check(bool(disp_acc_ret.ok) and str(disp_acc_ret.recalculated.current_effective_state) == "can_transfer" and str(disp_acc_ret.recalculated.historical_peak_state) == "retained_7d", "12B accidental_touch on sole delayed_retest must revoke retained_7d while preserving peak")
	# 12D：21/60 天抽检失手后同样进入失手线，且针对性教学延后超过 21 天时不得提前过关
	var cid_fu := "MATH_PROB_BAYES"
	Portfolio.record_spaced_event(ledger, cid_fu, "transfer", true, BASE_UTC + 1 * DAY, {"item_id": "FU1", "family_id": "FF1"})
	Portfolio.record_spaced_event(ledger, cid_fu, "transfer", true, BASE_UTC + 2 * DAY, {"item_id": "FU2", "family_id": "FF2"})
	var r_fu7 := Portfolio.record_spaced_event(ledger, cid_fu, "delayed_retest", true, BASE_UTC + 9 * DAY, {"item_id": "FU3", "family_id": "FF3"})
	_check(bool(r_fu7.ok) and str(r_fu7.state) == "retained_7d", "Setup retained_7d for followup slip/cooldown test")
	# 第 28 日看教学 -> 顺延至第 35 日（晚于原第 30 日 21 天抽检），第 31 日抽检必须拦截
	Portfolio.record_spaced_event(ledger, cid_fu, "targeted_teaching", false, BASE_UTC + 28 * DAY)
	var r_fu_early := Portfolio.record_spaced_event(ledger, cid_fu, "followup_check", true, BASE_UTC + 31 * DAY, {"item_id": "FU_EARLY"})
	_check(not bool(r_fu_early.ok) and str(r_fu_early.get("reason", "")) == "cooldown_not_elapsed", "Teaching pushing due past Day 21 must block early followup_check")
	# 第 35 日抽检失手 -> 同日再测必须被 needs_fresh_transfer_first 拦截
	var r_fu_fail := Portfolio.record_spaced_event(ledger, cid_fu, "followup_check", false, BASE_UTC + 35 * DAY, {"item_id": "FU_FAIL"})
	_check(bool(r_fu_fail.ok) and not bool(r_fu_fail.passed), "Followup fail logged cleanly")
	var r_fu_bypass := Portfolio.record_spaced_event(ledger, cid_fu, "followup_check", true, BASE_UTC + 35 * DAY + 60, {"item_id": "FU_BYPASS"})
	_check(not bool(r_fu_bypass.ok) and str(r_fu_bypass.get("reason", "")) == "needs_fresh_transfer_first", "Followup slip-line must block same-day followup re-pass")
	# 被拒事件绝不污染 evidence_log，重算后仍须保留 needs_recheck
	var rec_fu := Portfolio.recalculate_cluster(ledger, cid_fu)
	_check("needs_recheck" in rec_fu.notes, "Rejected followup bypass must NOT pollute evidence_log or clear needs_recheck on replay")

	# 离线线 + 双抽检错过合并：第 85 日回归时，cid_norm 的第 40 & 79 日抽检应合并为 1 次复核邀请且只计 1 次成功
	var q85 := Portfolio.build_review_queue(ledger, BASE_UTC + 85 * DAY)
	_check(not q85.primary_invite.is_empty(), "Queue should surface 1 primary invite on Day 85")
	_check(int(q85.total_due) >= 2 and q85.optional_queue.size() == int(q85.total_due) - 1, "Same-day multiple due items must emit 1 primary + optional_queue")
	var r_merge := Portfolio.record_spaced_event(ledger, cid_norm, "followup_check", true, BASE_UTC + 85 * DAY)
	_check(bool(r_merge.get("merged_two_expired", false)) and int(r_merge.get("counted_successes", 0)) == 1, "Missed 21d+60d must merge into 1 check and count as 1 success")
	# 同日紧接再测不得利用旧 followup_60d_utc 直接连跳 retained_60d！
	var r_same_day := Portfolio.record_spaced_event(ledger, cid_norm, "followup_check", true, BASE_UTC + 85 * DAY + 60, {"item_id": "SD_RETRY"})
	_check(not bool(r_same_day.ok) and str(r_same_day.get("reason", "")) == "cooldown_not_elapsed", "Same-day followup retry after merged overdue must be blocked")
	# 契约 26：非 blind_reserved 来源、重复 variant_root（含失手曝光题）及同族重复迁移必须拒绝认证
	var r_nonblind := Portfolio.record_spaced_event(ledger, cid_norm, "transfer", true, BASE_UTC + 86 * DAY, {"exposure": "public_practice", "item_id": "NB1"})
	_check(not bool(r_nonblind.ok) and str(r_nonblind.get("reason", "")) == "non_blind_exposure", "Non-blind exposure must be rejected for transfer cert")
	var r_dup_vr := Portfolio.record_spaced_event(ledger, cid_norm, "transfer", true, BASE_UTC + 86 * DAY, {"item_id": "T1_DUP", "variant_root": "T1"})
	_check(not bool(r_dup_vr.ok) and str(r_dup_vr.get("reason", "")) == "duplicate_variant_root", "Duplicate variant_root must be rejected")
	var cid_fam := "MATH_GEOM_SHAPE"
	var rf_fail := Portfolio.record_spaced_event(ledger, cid_fam, "transfer", false, BASE_UTC + 1 * DAY, {"item_id": "GF_FAIL", "variant_root": "V_GF_EXPOSED", "family_id": "GF1"})
	_check(bool(rf_fail.ok), "Failed blind attempt still logs cleanly")
	var rf_retry := Portfolio.record_spaced_event(ledger, cid_fam, "transfer", true, BASE_UTC + 2 * DAY, {"item_id": "GF_FAIL_RETRY", "variant_root": "V_GF_EXPOSED", "family_id": "GF1"})
	_check(not bool(rf_retry.ok) and str(rf_retry.get("reason", "")) == "duplicate_variant_root", "Failed exposed blind variant_root must never be re-submitted")
	var rf_t1 := Portfolio.record_spaced_event(ledger, cid_fam, "transfer", true, BASE_UTC + 3 * DAY, {"item_id": "GF_T1", "variant_root": "V_GF_1", "family_id": "GF_A"})
	_check(bool(rf_t1.ok), "First blind transfer in family GF_A succeeds")
	var rf_same := Portfolio.record_spaced_event(ledger, cid_fam, "transfer", true, BASE_UTC + 4 * DAY, {"item_id": "GF_T2_SAMEFAM", "variant_root": "V_GF_2", "family_id": "GF_A"})
	_check(not bool(rf_same.ok) and str(rf_same.get("reason", "")) == "same_family_not_new_transfer", "Same-family blind transfer must not advance can_transfer")
	# 12D：通过 BlindAssessmentController.choose_option() 完成 7 日复测与 21 日抽检时，cluster_meta 必须同步更新且离开过期队列
	var BlindScene := preload("res://ui/blind_assessment_layer.tscn")
	var blind_ui = BlindScene.instantiate()
	root.add_child(blind_ui)
	var b_sync = Book.new()
	b_sync.save_path = "user://test-p3b-blind-sync.json"
	b_sync.select("fox")
	var sync_cid := "MATH_PART_WHOLE"
	var sync_t0: int = BASE_UTC + 10 * DAY
	blind_ui.open_cluster(b_sync, sync_cid)
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), sync_t0)
	blind_ui.load_next_item()
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), sync_t0 + 60)
	var sync_l: Dictionary = b_sync.profile().learning_ledger
	_check(str(sync_l.clusters[sync_cid].state) == "can_transfer", "2 cross-family blind passes via controller reach can_transfer")
	var sync_t7: int = sync_t0 + 60 + 7 * DAY
	blind_ui.load_next_item()
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), sync_t7)
	var sync_m: Dictionary = Portfolio.ensure_cluster_meta(sync_l, sync_cid)
	_check(str(sync_l.clusters[sync_cid].state) == "retained_7d" and int(sync_m.stable_utc) == sync_t7, "Controller 7d blind pass must sync stable_utc in cluster_meta")
	_check(int(sync_m.followup_21d_utc) == sync_t7 + 21 * DAY and int(sync_m.followup_60d_utc) == sync_t7 + 60 * DAY, "Controller 7d sync must schedule 21d & 60d anchored to stable_utc")
	_check(int(sync_m.earliest_retest_utc) == sync_t7 + 21 * DAY, "Controller 7d sync must advance earliest_retest_utc out of stale 7d window")
	var q_after_7d: Dictionary = Portfolio.build_review_queue(sync_l, sync_t7 + 3600)
	_check(int(q_after_7d.total_due) == 0, "Cluster must leave due queue immediately after 7d blind pass")
	var sync_t21: int = sync_t7 + 21 * DAY
	blind_ui.load_next_item()
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), sync_t21)
	_check(str(sync_l.clusters[sync_cid].state) == "retained_21d" and int(sync_m.earliest_retest_utc) == sync_t7 + 60 * DAY, "21d followup must anchor 60d to stable_utc + 60d")
	# 12D §抽检后怎么处理#2：到期盲测手滑撤销后保留已曝光 variant_root，但清除 needs_recheck，立即改投未见替补无需多等 7 天
	var b_ms = Book.new()
	b_ms.save_path = "user://test-p3b-motor-slip.json"
	b_ms.select("fox")
	var ms_cid := "MATH_MOD_CYCLE"
	var ms_t0: int = BASE_UTC + 10 * DAY
	blind_ui.open_cluster(b_ms, ms_cid)
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), ms_t0)
	blind_ui.load_next_item()
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), ms_t0 + 60)
	var ms_t7: int = ms_t0 + 60 + 7 * DAY
	blind_ui.load_next_item()
	var slip_vr: String = str(blind_ui.current_item.variant_root)
	var wrong_idx: int = (int(blind_ui.current_item.answer_index) + 1) % blind_ui.current_item.choices.size()
	blind_ui.choose_option(wrong_idx, ms_t7)
	blind_ui.mark_motor_slip()
	var ms_l: Dictionary = b_ms.profile().learning_ledger
	_check(slip_vr in ms_l.clusters[ms_cid].variant_roots_seen, "Retracted motor-slip item must stay in variant_roots_seen")
	_check(not ("needs_recheck" in Portfolio.ensure_cluster_meta(ms_l, ms_cid).notes), "Motor slip retraction clears needs_recheck")
	blind_ui.load_next_item()
	_check(str(blind_ui.current_item.variant_root) != slip_vr, "Replacement blind item after motor slip must be unseen")
	blind_ui.choose_option(int(blind_ui.current_item.answer_index), ms_t7 + 30)
	_check(str(ms_l.clusters[ms_cid].state) == "retained_7d", "12D: Unseen replacement right after motor slip must pass retained_7d without extra 7d wait")
	# 12B/12D：重算不得丢弃已达成的 mastered（两套未见综合评量），也不得在 sync_from_blind_submission 时被回退到 retained_7d
	var ms_prev_due: int = int(ms_l.clusters[ms_cid].earliest_retest_utc)
	b_ms.record_evidence({"cluster_id": ms_cid, "item_id": "MC_1", "family_id": "FMC1", "variant_root": "V_MC1", "exposure": "blind_reserved", "independent": true, "comprehensive_verified": true}, ms_t7 + 120)
	b_ms.record_evidence({"cluster_id": ms_cid, "item_id": "MC_2", "family_id": "FMC2", "variant_root": "V_MC2", "exposure": "blind_reserved", "independent": true, "comprehensive_verified": true}, ms_t7 + 180)
	var ms_sync := Portfolio.sync_from_blind_submission(ms_l, ms_cid, true, "none", ms_t7 + 180, "retained_7d", ms_prev_due)
	_check(bool(ms_sync.ok) and str(ms_l.clusters[ms_cid].state) == "mastered" and int(Portfolio.ensure_cluster_meta(ms_l, ms_cid).followup_stage) == 2, "sync_from_blind_submission must preserve freshly earned mastered before 21d due")
	# 12D:17/39：已完成 mastered 后再走额外 transfer 不得重设 earliest_retest_utc
	Portfolio.record_spaced_event(ms_l, ms_cid, "transfer", true, ms_t7 + 240, {"item_id": "MC_EXTRA_T", "family_id": "FMC_EX", "variant_root": "V_MC_EX"})
	_check(int(ms_l.clusters[ms_cid].earliest_retest_utc) == 0 and int(Portfolio.ensure_cluster_meta(ms_l, ms_cid).earliest_retest_utc) == 0, "Extra transfer on mastered must never re-arm earliest_retest_utc")
	var rec_mastered := Portfolio.recalculate_cluster(ms_l, ms_cid)
	_check(str(rec_mastered.current_effective_state) == "mastered", "recalculate_cluster must preserve mastered without shadowing")
	_check(int(ms_l.clusters[ms_cid].earliest_retest_utc) == 0 and int(Portfolio.ensure_cluster_meta(ms_l, ms_cid).earliest_retest_utc) == 0, "12D:37 mastered cluster must clear earliest_retest_utc on both dicts")
	var q_mastered := Portfolio.build_review_queue(ms_l, ms_t7 + 90 * DAY)
	_check(int(q_mastered.total_due) == 0, "12D:37 mastered cluster must not stay in review queue")
	_check(Portfolio.explain_why_not_tested(ms_l, ms_cid, ms_t7 + 90 * DAY).contains("已完成两轮长效抽检"), "12D:37 mastered cluster explainer must report completed followups")
	var dr_mastered := Portfolio.record_spaced_event(ms_l, ms_cid, "delayed_retest", true, ms_t7 + 90 * DAY, {"item_id": "DR_M_BAD", "family_id": "FDM_BAD"})
	_check(not bool(dr_mastered.ok) and str(ms_l.clusters[ms_cid].state) == "mastered", "12D:14 delayed_retest must reject mastered without demoting")
	# 12D:17：已达 can_transfer 后若无 needs_recheck，额外 transfer 不得无限推迟 7 日复测锚点；失手态 needs_recheck 须排除在待复核队列与星图 due_ready 之外，且重算不将重迁与综合评量重复计次
	var cid_nt := "MATH_PLACE_VALUE"
	Portfolio.record_spaced_event(ms_l, cid_nt, "transfer", true, ms_t0, {"item_id": "PV1", "family_id": "PVF1", "variant_root": "V_PV1"})
	Portfolio.record_spaced_event(ms_l, cid_nt, "transfer", true, ms_t0 + 60, {"item_id": "PV2", "family_id": "PVF2", "variant_root": "V_PV2"})
	var pv_due0: int = int(ms_l.clusters[cid_nt].earliest_retest_utc)
	Portfolio.record_spaced_event(ms_l, cid_nt, "transfer", true, ms_t0 + 3 * DAY, {"item_id": "PV3", "family_id": "PVF3", "variant_root": "V_PV3"})
	_check(int(ms_l.clusters[cid_nt].earliest_retest_utc) == pv_due0, "12D:17 Extra transfer while already can_transfer without needs_recheck must not push earliest_retest_utc")
	Portfolio.record_spaced_event(ms_l, cid_nt, "delayed_retest", false, pv_due0 + 60, {"item_id": "PV_F1", "family_id": "PVF4", "variant_root": "V_PV4"})
	var q_pv := Portfolio.build_review_queue(ms_l, pv_due0 + 120)
	_check(int(q_pv.total_due) == 0, "12D:46 needs_recheck cluster must be excluded from build_review_queue")
	_check(Portfolio.explain_why_not_tested(ms_l, cid_nt, pv_due0 + 120).contains("需要再看这一步"), "12D:38 needs_recheck explainer must explain fresh transfer requirement")
	var sm_pv := Portfolio.get_star_map_summary(ms_l, pv_due0 + 120)
	for sm_row in sm_pv.by_domain.math:
		if str(sm_row.cluster_id) == cid_nt:
			_check(not bool(sm_row.due_ready), "needs_recheck cluster must not set due_ready in star map")
	# 失手重迁带 comprehensive_verified 时仅服务于重迁阶段，recalculate_cluster 绝不重复计入 comprehensive_passes
	var pv_rec_ts: int = pv_due0 + 300
	ms_l.evidence_log.append({"seq": ms_l.evidence_log.size() + 1, "utc": pv_rec_ts, "cluster_id": cid_nt, "behavior_id": "transfer", "item_id": "PV_REC_COMP", "family_id": "PVF5", "variant_root": "V_PV5", "exposure": "blind_reserved", "independent": true, "hint_level": "none", "disputed": false, "comprehensive_verified": true})
	Portfolio.recalculate_cluster(ms_l, cid_nt)
	_check(ms_l.clusters[cid_nt].comprehensive_passes.is_empty(), "12D:39 Retransfer recovery pass must not also count toward comprehensive_passes")
	blind_ui.close_panel()
	blind_ui.queue_free()
	await process_frame

	# 时钟倒退护栏：绝不误判作弊，标「time_unverified」并拒绝以此发证；重算既保留倒退前已合法获得的 retained_7d，也禁止倒退后的新盲测借重算升至 retained_21d
	var r_clk := Portfolio.record_spaced_event(ledger, cid_teach, "followup_check", true, BASE_UTC + 10 * DAY)
	_check(not bool(r_clk.ok) and str(r_clk.reason) == "time_unverified", "Clock rollback must block cert with time_unverified")
	# 模拟时钟回拨后继续作答并落盘日志（即使时间 <= prev_utc），重算必须按 after_seq 拒绝授予 retained_21d
	var m_clk_test: Dictionary = Portfolio.ensure_cluster_meta(ledger, cid_teach)
	m_clk_test["clock_anomalies"][0]["prev_utc"] = BASE_UTC + 60 * DAY
	ledger.clusters[cid_teach].variant_roots_seen.append("V_EXIT_ONLY_EXPOSED")
	ledger.evidence_log.append({"seq": ledger.evidence_log.size() + 1, "utc": BASE_UTC + 50 * DAY, "cluster_id": cid_teach, "behavior_id": "followup_check", "item_id": "POST_ROLLBACK_PASS", "family_id": "PF_POST", "variant_root": "V_POST_RB", "exposure": "blind_reserved", "independent": true, "hint_level": "none", "disputed": false})
	var rec_clk := Portfolio.recalculate_cluster(ledger, cid_teach)
	_check(str(rec_clk.current_effective_state) == "retained_7d", "Replay must preserve pre-rollback retained_7d AND block post-rollback retained_21d via after_seq even when ts <= prev_utc")
	_check("V_EXIT_ONLY_EXPOSED" in ledger.clusters[cid_teach].variant_roots_seen, "recalculate_cluster must NEVER erase exit-exposed variant_roots_seen")
	# 未到期或尚未进入 retained_7d（followup_21d_utc==0）时的 followup_check(false) 必须返回 cooldown_not_elapsed 而非误挂 needs_recheck
	var r_fu_pre_fail := Portfolio.record_spaced_event(ledger, cid_norm, "followup_check", false, BASE_UTC + 90 * DAY, {"item_id": "FU_PRE_FAIL"})
	_check(not bool(r_fu_pre_fail.ok) and str(r_fu_pre_fail.get("reason", "")) == "cooldown_not_elapsed", "Pre-due followup_check(false) must return cooldown_not_elapsed without setting needs_recheck")
	var cid_ct_fu := "MATH_MEASUREMENT"
	Portfolio.record_spaced_event(ledger, cid_ct_fu, "transfer", true, BASE_UTC + 1 * DAY, {"item_id": "MF1", "family_id": "MFF1"})
	Portfolio.record_spaced_event(ledger, cid_ct_fu, "transfer", true, BASE_UTC + 2 * DAY, {"item_id": "MF2", "family_id": "MFF2"})
	var r_ct_fu_fail := Portfolio.record_spaced_event(ledger, cid_ct_fu, "followup_check", false, BASE_UTC + 20 * DAY, {"item_id": "MF_BAD_FU"})
	_check(not bool(r_ct_fu_fail.ok) and str(r_ct_fu_fail.get("reason", "")) == "cooldown_not_elapsed", "can_transfer cluster without retained_7d must reject followup_check(false)")
	# 12D：先经 LearningEngine.record_evidence 推进至 retained_21d（无预建 cluster_meta），再经 sync_from_blind_submission / followup_check / 家长报告均须保留阶段与历史最高，绝不降回 retained_21d
	var b_dir := Book.new()
	b_dir.save_path = "user://p3b-direct-ret21-%d.json" % OS.get_process_id()
	b_dir.select("fox")
	var d_cid := "MATH_PROB_BAYES"
	var d_l: Dictionary = b_dir.profile().learning_ledger
	Learning.record_evidence(d_l, {"cluster_id": d_cid, "item_id": "DR1", "family_id": "DF1", "variant_root": "V_DR1", "exposure": "blind_reserved", "independent": true}, BASE_UTC)
	Learning.record_evidence(d_l, {"cluster_id": d_cid, "item_id": "DR2", "family_id": "DF2", "variant_root": "V_DR2", "exposure": "blind_reserved", "independent": true}, BASE_UTC + 60)
	Learning.record_evidence(d_l, {"cluster_id": d_cid, "item_id": "DR3", "family_id": "DF3", "variant_root": "V_DR3", "exposure": "blind_reserved", "independent": true, "is_retest": true}, BASE_UTC + 60 + 7 * DAY)
	Learning.record_evidence(d_l, {"cluster_id": d_cid, "item_id": "DR4", "family_id": "DF4", "variant_root": "V_DR4", "exposure": "blind_reserved", "independent": true, "is_retest": true}, BASE_UTC + 60 + 28 * DAY)
	_check(str(d_l.clusters[d_cid].state) == "retained_21d", "Direct LearningEngine path reaches retained_21d")
	var dir_rows: Array = Portfolio.build_parent_report_rows(b_dir, BASE_UTC + 60 + 30 * DAY)
	var dir_row := {}
	for rr in dir_rows:
		if str(rr.cluster_id) == d_cid:
			dir_row = rr
	_check(not str(dir_row.get("basis", "")).contains("未接触"), "Parent report must show real historical peak state, never 未接触")
	var dir_prev_due: int = int(d_l.clusters[d_cid].earliest_retest_utc)
	Learning.record_evidence(d_l, {"cluster_id": d_cid, "item_id": "DR5", "family_id": "DF5", "variant_root": "V_DR5", "exposure": "blind_reserved", "independent": true, "is_retest": true}, BASE_UTC + 60 + 68 * DAY)
	var dir_sync: Dictionary = Portfolio.sync_from_blind_submission(d_l, d_cid, true, "none", BASE_UTC + 60 + 68 * DAY, "retained_21d", dir_prev_due)
	_check(bool(dir_sync.ok) and str(d_l.clusters[d_cid].state) == "retained_60d" and str(dir_sync.get("mode", "")) == "followup_60d_passed", "60d sync after direct LearningEngine retained_21d must reach retained_60d without demotion")
	_check(int(Portfolio.ensure_cluster_meta(d_l, d_cid).merged_expired_checks) == 0, "60d pass from retained_21d must not falsely trigger merged_expired_checks")
	# 同理验证直调 LearningEngine 升至 retained_7d 后直接走 record_spaced_event(followup_check) 可于 +21/+60 日顺畅通关
	var d_cid2 := "MATH_GRAPH_PATH"
	Learning.record_evidence(d_l, {"cluster_id": d_cid2, "item_id": "DG1", "family_id": "DGF1", "variant_root": "V_DG1", "exposure": "blind_reserved", "independent": true}, BASE_UTC)
	Learning.record_evidence(d_l, {"cluster_id": d_cid2, "item_id": "DG2", "family_id": "DGF2", "variant_root": "V_DG2", "exposure": "blind_reserved", "independent": true}, BASE_UTC + 60)
	Learning.record_evidence(d_l, {"cluster_id": d_cid2, "item_id": "DG3", "family_id": "DGF3", "variant_root": "V_DG3", "exposure": "blind_reserved", "independent": true, "is_retest": true}, BASE_UTC + 60 + 7 * DAY)
	var dg_fu21: Dictionary = Portfolio.record_spaced_event(d_l, d_cid2, "followup_check", true, BASE_UTC + 60 + 28 * DAY, {"item_id": "DG4", "family_id": "DGF4", "variant_root": "V_DG4"})
	_check(bool(dg_fu21.ok) and str(d_l.clusters[d_cid2].state) == "retained_21d", "followup_check after direct LearningEngine retained_7d must advance cleanly to retained_21d")
	# 12D:14 / 契约22：delayed_retest 严格仅适用于 can_transfer，对 retained_21d 调用必须拒绝且绝不降级回 retained_7d
	var dg_dr_bad: Dictionary = Portfolio.record_spaced_event(d_l, d_cid2, "delayed_retest", true, BASE_UTC + 60 + 70 * DAY, {"item_id": "DG_DR_BAD", "family_id": "DGF_DR_BAD"})
	_check(not bool(dg_dr_bad.ok) and str(dg_dr_bad.get("reason", "")) == "already_retained_use_followup" and str(d_l.clusters[d_cid2].state) == "retained_21d", "delayed_retest on retained_21d must be rejected without demotion")
	# 12D:37：已完成 retained_60d 后绝不残留在待复核队列、星图 due_ready 或误触发 needs_recheck
	var d_q60 := Portfolio.build_review_queue(d_l, BASE_UTC + 60 + 120 * DAY)
	var has_d_cid_in_q := str(d_q60.primary_invite.get("cluster_id", "")) == d_cid
	for opt_i in d_q60.optional_queue:
		if str(opt_i.get("cluster_id", "")) == d_cid:
			has_d_cid_in_q = true
	_check(not has_d_cid_in_q, "Completed retained_60d cluster must not appear in build_review_queue")
	_check(Portfolio.explain_why_not_tested(d_l, d_cid, BASE_UTC + 60 + 120 * DAY).contains("已完成两轮长效抽检"), "Completed retained_60d cluster explainer must report completed followups")
	if FileAccess.file_exists(b_dir.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(b_dir.save_path))
	_check(Portfolio.explain_why_not_tested(ledger, cid_teach, BASE_UTC + 50 * DAY).contains("时间待确认"), "Explainer must mention time_unverified")

	# ========== 2. 12B 家长争议复核、Markdown 报告与独立清空 ==========
	var cid_disp := "LOG_COUNTEREXAMPLE"
	var dt1 := Portfolio.record_spaced_event(ledger, cid_disp, "transfer", true, d9, {"item_id": "L1", "family_id": "LF1"})
	var dt2 := Portfolio.record_spaced_event(ledger, cid_disp, "transfer", true, d12, {"item_id": "L2", "family_id": "LF2"})
	_check(str(dt2.state) == "can_transfer", "Dispute cluster starts at can_transfer")
	var disp_res := Portfolio.file_parent_dispute(ledger, int(dt2.seq), "adult_hinted", "大人提醒了反例构造")
	_check(bool(disp_res.ok), "Parent dispute must succeed")
	_check(str(disp_res.recalculated.historical_peak_state) == "can_transfer", "Historical peak state preserved")
	_check(str(disp_res.recalculated.current_effective_state) == "independent", "Effective state recalculated down to independent after adult_hinted")
	_check(ledger.clusters[cid_disp].transfers_passed.size() == 1 and ledger.clusters[cid_disp].families_seen.size() == 1, "12B adult_hinted must rebuild transfers_passed/families_seen down to 1")
	_check("disputed_pending" in disp_res.recalculated.notes, "disputed_pending note attached")
	# 设备错触不计失败
	var disp_touch := Portfolio.file_parent_dispute(ledger, int(dt1.seq), "accidental_touch", "手滑误触")
	_check(bool(disp_touch.ok), "Accidental touch dispute works")
	# 12:73 / 12B:48：争议暂缓后，用全新未见盲测题独立重新核实必须解除 disputed_pending 并恢复正常 7 日复测排程（不永久死锁）
	var r_disp_re1 := Portfolio.record_spaced_event(ledger, cid_disp, "transfer", true, d12 + 2 * DAY, {"item_id": "L3", "family_id": "LF3", "variant_root": "V_L3"})
	_check(bool(r_disp_re1.ok) and str(r_disp_re1.state) == "independent", "First unseen transfer clearing disputed_pending from practiced must advance to independent")
	var r_disp_re2 := Portfolio.record_spaced_event(ledger, cid_disp, "transfer", true, d12 + 3 * DAY, {"item_id": "L4", "family_id": "LF4", "variant_root": "V_L4"})
	_check(bool(r_disp_re1.ok) and bool(r_disp_re2.ok) and str(r_disp_re2.state) == "can_transfer", "Fresh unseen transfers after dispute restore can_transfer")
	_check(not ("disputed_pending" in Portfolio.ensure_cluster_meta(ledger, cid_disp).notes), "12:73 Fresh unseen blind pass clears disputed_pending live")
	var rec_disp_recovered := Portfolio.recalculate_cluster(ledger, cid_disp)
	_check(not ("disputed_pending" in rec_disp_recovered.notes) and str(rec_disp_recovered.current_effective_state) == "can_transfer", "12:73 Replay clears disputed_pending after subsequent fresh unseen blind pass")
	var q_disp_resumed := Portfolio.build_review_queue(ledger, d12 + 12 * DAY)
	var found_disp_due := str(q_disp_resumed.primary_invite.get("cluster_id", "")) == cid_disp
	for opt_d in q_disp_resumed.optional_queue:
		if str(opt_d.get("cluster_id", "")) == cid_disp:
			found_disp_due = true
	_check(found_disp_due, "12:73 Cluster recovered from dispute must resume normal review scheduling after 7d")
	# 12B:41,48 + 12:27 + 12D:14,40：
	# (a) 对早期 seq 提起 adult_hinted 时，争议提出前已落盘的下游 delayed_retest/followup_check 绝不可清除 disputed_pending 或倒填认证；
	# (b) 争议提出后在 can_transfer 状态下的新未见盲测仅消费于解除争议并顺延 7 日，绝不同题直跳 retained_7d！
	var cid_backfill := "MATH_SEQUENCE_PATTERN"
	var bf1 := Portfolio.record_spaced_event(ledger, cid_backfill, "transfer", true, d9, {"item_id": "SQ1", "family_id": "SQF1", "variant_root": "V_SQ1"})
	var bf2 := Portfolio.record_spaced_event(ledger, cid_backfill, "transfer", true, d9 + 60, {"item_id": "SQ2", "family_id": "SQF2", "variant_root": "V_SQ2"})
	var bf3 := Portfolio.record_spaced_event(ledger, cid_backfill, "delayed_retest", true, d9 + 8 * DAY, {"item_id": "SQ3", "family_id": "SQF3", "variant_root": "V_SQ3"})
	var bf4 := Portfolio.record_spaced_event(ledger, cid_backfill, "followup_check", true, d9 + 30 * DAY, {"item_id": "SQ4", "family_id": "SQF4", "variant_root": "V_SQ4"})
	_check(bool(bf1.ok) and bool(bf2.ok) and bool(bf3.ok) and bool(bf4.ok) and str(ledger.clusters[cid_backfill].state) == "retained_21d", "Backfill setup reaches retained_21d")
	var bf_disp := Portfolio.file_parent_dispute(ledger, int(bf2.seq), "adult_hinted", "早期迁移由大人提示")
	_check(str(bf_disp.recalculated.current_effective_state) == "independent" and "disputed_pending" in bf_disp.recalculated.notes, "12B:41 Pre-dispute downstream entries must NOT wipe disputed_pending or backfill can_transfer/retained_7d")
	_check(int(ledger.clusters[cid_backfill].earliest_retest_utc) == 0, "12D:12 Pre-can_transfer disputed cluster must NOT arm earliest_retest_utc")
	# 12D:17,28：self_practice 绝不计入有效独立证据、不推进状态、不推迟冷却
	var b_sp := Book.new()
	b_sp.save_path = "user://p3b-self-prac-%d.json" % OS.get_process_id()
	b_sp.select("fox")
	var sp_l: Dictionary = b_sp.profile().learning_ledger
	var cid_sp := "CN_VOCAB_NUANCE"
	for k in 5:
		Portfolio.record_spaced_event(sp_l, cid_sp, "self_practice", true, BASE_UTC + k * 60, {"item_id": "SP_%d" % k, "family_id": "SPF_%d" % k})
	var rec_sp := Portfolio.recalculate_cluster(sp_l, cid_sp)
	_check(str(rec_sp.current_effective_state) == "unseen" and int(rec_sp.valid_independent_count) == 0, "12D:28 self_practice must NEVER promote unseen or count toward valid_independent_count on replay")
	# 12D:17：主动回看完整解法（full_solution）的 self_practice 按教学处理并顺延 7 日冷却；failed transfer 到期亦须与重放一致挂 needs_recheck
	var sp_fs := Portfolio.record_spaced_event(sp_l, cid_sp, "self_practice", true, BASE_UTC + 1000, {"item_id": "SP_FS", "hint_level": "full_solution"})
	_check(bool(sp_fs.ok) and bool(sp_fs.get("timer_restarted", false)) and str(sp_l.clusters[cid_sp].state) == "practiced", "12D:17 self_practice with full_solution must be treated as teaching")
	_check(str(Portfolio.ensure_cluster_meta(sp_l, cid_sp).historical_peak_state) == "practiced", "12D:42 teaching must update historical_peak_state via _update_peaks")
	# 12B:53 / 12D:28：对非证据的 self_practice 标 accidental_touch 绝不得触发下游盲测认证降级或误挂 disputed_pending
	var cid_sp_at := "SCI_EARTH_ASTRO"
	var sp_at_noop := Portfolio.record_spaced_event(sp_l, cid_sp_at, "self_practice", true, BASE_UTC, {"item_id": "SP_NOOP"})
	Portfolio.record_spaced_event(sp_l, cid_sp_at, "transfer", true, BASE_UTC + 60, {"item_id": "EA1", "family_id": "EAF1", "variant_root": "V_EA1"})
	Portfolio.record_spaced_event(sp_l, cid_sp_at, "transfer", true, BASE_UTC + 120, {"item_id": "EA2", "family_id": "EAF2", "variant_root": "V_EA2"})
	Portfolio.record_spaced_event(sp_l, cid_sp_at, "delayed_retest", true, BASE_UTC + 120 + 8 * DAY, {"item_id": "EA3", "family_id": "EAF3", "variant_root": "V_EA3"})
	var sp_at_disp := Portfolio.file_parent_dispute(sp_l, int(sp_at_noop.seq), "accidental_touch", "复玩误触")
	_check(str(sp_at_disp.recalculated.current_effective_state) == "retained_7d" and not ("disputed_pending" in sp_at_disp.recalculated.notes), "accidental_touch on non-evidence self_practice must NEVER demote downstream retained_7d")
	# 12:34 / 12D:11：纯教学 targeted_teaching 绝不挤出 5 题独立窗口，且窗口须满 5 道不同新题才晋升 independent；adult_hinted 标在原本就是教学的条目上绝不得降级下游认证
	var cid_win := "EN_SHORT_READ"
	for wk in 3:
		Learning.record_evidence(sp_l, {"cluster_id": cid_win, "item_id": "W_%d" % wk, "family_id": "WF_%d" % (wk % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + wk * 60)
	Learning.record_evidence(sp_l, {"cluster_id": cid_win, "item_id": "W_TEACH", "behavior_id": "targeted_teaching", "exposure": "public_practice", "independent": true}, BASE_UTC + 200)
	var teach_seq_win: int = int(sp_l.evidence_log[-1].seq)
	_check(not bool(sp_l.evidence_log[-1].independent) and int(Portfolio.ensure_cluster_meta(sp_l, cid_win).last_targeted_teaching_utc) == BASE_UTC + 200, "Learning.record_evidence must normalize targeted_teaching independent=false and sync teaching timestamp")
	Learning.record_evidence(sp_l, {"cluster_id": cid_win, "item_id": "W_4", "family_id": "WF_1", "exposure": "public_practice", "independent": true}, BASE_UTC + 300)
	_check(str(sp_l.clusters[cid_win].state) == "practiced" and str(Portfolio.ensure_cluster_meta(sp_l, cid_win).historical_peak_state) == "practiced", "12:29/12D:11 Live Learning.record_evidence must hold at practiced (and peak practiced) with <5 distinct public items")
	var rec_win4 := Portfolio.recalculate_cluster(sp_l, cid_win)
	_check(str(rec_win4.current_effective_state) == "practiced", "12D:11 Public window with <5 distinct items must stay practiced while collecting")
	Learning.record_evidence(sp_l, {"cluster_id": cid_win, "item_id": "W_5", "family_id": "WF_0", "exposure": "public_practice", "independent": false}, BASE_UTC + 360)
	_check(str(sp_l.clusters[cid_win].state) == "independent" and str(Portfolio.ensure_cluster_meta(sp_l, cid_win).historical_peak_state) == "independent", "12:29/12D:11 Live Learning.record_evidence must promote to independent once 5 distinct items reach >=4/5 across >=2 families")
	var rec_win5 := Portfolio.recalculate_cluster(sp_l, cid_win)
	_check(str(rec_win5.current_effective_state) == "independent", "12:34/12D:11 Pure targeted_teaching must NOT evict valid passes; 4/5 distinct passes across 2 families reaches independent")
	# 同题重复 5 次或单一题型族 5 题均不得在实时路径越权升 independent；撤回导致窗口回退的公开失手须实时同步回 practiced
	var cid_dup_pub := "MATH_COMBINATORICS"
	for dk in 5:
		Learning.record_evidence(sp_l, {"cluster_id": cid_dup_pub, "item_id": "DUP_SAME", "variant_root": "V_DUP_PUB", "family_id": "DF_%d" % (dk % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + dk * 30)
	_check(str(sp_l.clusters[cid_dup_pub].state) == "practiced", "12:34 Repeating same public variant_root must never promote live to independent")
	var cid_1fam := "EN_DAILY_DIALOG"
	for fk in 5:
		Learning.record_evidence(sp_l, {"cluster_id": cid_1fam, "item_id": "OF_%d" % fk, "family_id": "ONLY_FAM", "exposure": "public_practice", "independent": true}, BASE_UTC + fk * 30)
	_check(str(sp_l.clusters[cid_1fam].state) == "practiced", "12D:11 Five distinct public passes in only 1 family must hold live at practiced")
	var cid_pub_ret := "CN_SENTENCE_LOGIC"
	for rk in 4:
		Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_%d" % rk, "family_id": "PRF_%d" % (rk % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + rk * 30)
	Portfolio.ensure_cluster_meta(sp_l, cid_pub_ret)
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_SLIP", "family_id": "PRF_0", "exposure": "public_practice", "independent": false}, BASE_UTC + 150)
	_check(str(sp_l.clusters[cid_pub_ret].state) == "independent", "5th distinct item reaches independent live")
	var r_pub_slip := Learning.retract_last_slip(sp_l, cid_pub_ret)
	_check(bool(r_pub_slip.retracted) and str(sp_l.clusters[cid_pub_ret].state) == "practiced" and str(Portfolio.ensure_cluster_meta(sp_l, cid_pub_ret).historical_peak_state) == "practiced" and sp_l.clusters[cid_pub_ret].public_window.size() == 4, "Retracting 5th public slip rolls back live state AND phantom historical_peak_state to practiced matching replay")
	# 12B:37 / 12D:35：已看过的手滑题 PR_SLIP 必须单调保留在 public_items_seen，重交不得顶替未见新题进入 5 题窗口
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_SLIP", "family_id": "PRF_1", "exposure": "public_practice", "independent": true}, BASE_UTC + 160)
	_check(str(sp_l.clusters[cid_pub_ret].state) == "practiced" and str(Portfolio.recalculate_cluster(sp_l, cid_pub_ret).current_effective_state) == "practiced", "12D:35 Re-submitting retracted public slip must NOT count as unseen item in live or replay")
	# 12C:41：盲测在 unseen 态手滑撤回必须同步回滚 state 与 historical_peak_state 至 unseen（与重放一致）
	var cid_bl_slip := "MATH_PART_WHOLE"
	Portfolio.ensure_cluster_meta(sp_l, cid_bl_slip)
	Learning.record_evidence(sp_l, {"cluster_id": cid_bl_slip, "item_id": "BL_SLIP0", "variant_root": "V_BL_SLIP0", "family_id": "BLF0", "exposure": "blind_reserved", "independent": false}, BASE_UTC)
	var r_bl_slip := Learning.retract_last_slip(sp_l, cid_bl_slip)
	_check(bool(r_bl_slip.retracted) and str(sp_l.clusters[cid_bl_slip].state) == "unseen" and str(Portfolio.ensure_cluster_meta(sp_l, cid_bl_slip).historical_peak_state) == "unseen" and str(Portfolio.recalculate_cluster(sp_l, cid_bl_slip).current_effective_state) == "unseen", "12C:41 Retracting blind slip on unseen cluster must roll back live state and peak to unseen matching replay")
	# 既已达成 independent 后再出现多题失败并撤回末次失手，不得误降级回 practiced
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_5_OK", "family_id": "PRF_1", "exposure": "public_practice", "independent": true}, BASE_UTC + 180)
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_F1", "family_id": "PRF_0", "exposure": "public_practice", "independent": false}, BASE_UTC + 210)
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_F2", "family_id": "PRF_0", "exposure": "public_practice", "independent": false}, BASE_UTC + 240)
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_ret, "item_id": "PR_F3", "family_id": "PRF_0", "exposure": "public_practice", "independent": false}, BASE_UTC + 270)
	var r_pub_keep := Learning.retract_last_slip(sp_l, cid_pub_ret)
	_check(bool(r_pub_keep.retracted) and str(sp_l.clusters[cid_pub_ret].state) == "independent", "Retracting later public slip must preserve previously earned independent state matching replay")
	# 对原本就是 targeted_teaching 的条目追加 adult_hinted 争议绝不得触发下游门控降级
	var ah_teach := Portfolio.file_parent_dispute(sp_l, teach_seq_win, "adult_hinted", "本来就是示范讲解")
	_check(str(ah_teach.recalculated.current_effective_state) == "independent" and not ("disputed_pending" in ah_teach.recalculated.notes), "12B:47 adult_hinted on already-teaching entry must NOT gate downstream certifications")
	# 12:27：仅含普通公开失败记录时重放须为 practiced（而非 unseen）
	var cid_pf := "CN_CHAR_STRUCTURE"
	Learning.record_evidence(sp_l, {"cluster_id": cid_pf, "item_id": "PF_1", "family_id": "PFF1", "exposure": "public_practice", "independent": false}, BASE_UTC)
	var rec_pf := Portfolio.recalculate_cluster(sp_l, cid_pf)
	_check(str(rec_pf.current_effective_state) == "practiced", "12:27 Failed public attempt must replay as practiced, not unseen")
	# 12B:42 / 12D:42：equivalent_valid 升级 eff_state 后，historical_peak_state 必须同步抬升；且教学后通过盲测须同步更新 cluster_meta.last_valid_transfer_utc 与 peak
	var cid_eqp := "EN_PHONICS_VOCAB"
	Learning.record_evidence(sp_l, {"cluster_id": cid_eqp, "item_id": "EQ_T0", "behavior_id": "targeted_teaching", "exposure": "public_practice", "independent": false}, BASE_UTC)
	Learning.record_evidence(sp_l, {"cluster_id": cid_eqp, "item_id": "EQ_B1", "family_id": "EQF1", "variant_root": "V_EQ1", "exposure": "blind_reserved", "independent": true}, BASE_UTC + 100)
	Learning.record_evidence(sp_l, {"cluster_id": cid_eqp, "item_id": "EQ_B2", "family_id": "EQF2", "variant_root": "V_EQ2", "exposure": "blind_reserved", "independent": false}, BASE_UTC + 200)
	var eqp_seq: int = int(sp_l.evidence_log[-1].seq)
	var eqp_res := Portfolio.file_parent_dispute(sp_l, eqp_seq, "equivalent_valid", "等价拼读方法正确")
	_check(str(eqp_res.recalculated.current_effective_state) == "can_transfer" and str(eqp_res.recalculated.historical_peak_state) == "can_transfer", "12D:42 equivalent_valid upgrading state must also raise historical_peak_state")
	_check(int(Portfolio.ensure_cluster_meta(sp_l, cid_eqp).last_valid_transfer_utc) == BASE_UTC + 200, "12D:52 blind transfer after teaching must update last_valid_transfer_utc above teaching")
	_check(not Portfolio.explain_why_not_tested(sp_l, cid_eqp, BASE_UTC + 300).contains("完整演示"), "12D:52 explainer after newer blind transfer must not falsely blame older teaching")
	var cid_tf := "SCI_MECH_ENERGY"
	Portfolio.record_spaced_event(sp_l, cid_tf, "transfer", false, BASE_UTC, {"item_id": "TF_F0", "family_id": "TFF0", "variant_root": "V_TF0"})
	_check(str(sp_l.clusters[cid_tf].state) == "practiced", "Failed transfer on unseen must advance to practiced matching replay")
	Portfolio.record_spaced_event(sp_l, cid_tf, "transfer", true, BASE_UTC + 60, {"item_id": "TF_1", "family_id": "TFF1", "variant_root": "V_TF1"})
	Portfolio.record_spaced_event(sp_l, cid_tf, "transfer", true, BASE_UTC + 120, {"item_id": "TF_2", "family_id": "TFF2", "variant_root": "V_TF2"})
	Portfolio.record_spaced_event(sp_l, cid_tf, "transfer", false, BASE_UTC + 120 + 8 * DAY, {"item_id": "TF_DUE_FAIL", "family_id": "TFF3", "variant_root": "V_TF3"})
	_check("needs_recheck" in Portfolio.ensure_cluster_meta(sp_l, cid_tf).notes and bool(sp_l.clusters[cid_tf].get("needs_recheck_transfer", false)), "Due failed transfer must set needs_recheck live matching replay")
	var r_tf_slip := Learning.retract_last_slip(sp_l, cid_tf)
	_check(bool(r_tf_slip.retracted) and not ("needs_recheck" in Portfolio.ensure_cluster_meta(sp_l, cid_tf).notes), "Retracting due failed transfer clears needs_recheck cleanly")
	# 12B:41,48：争议前下游公开练习记录同样受 dispute_gate_seq 隔离，不得倒填 independent；recalculate_cluster 须同步回写 last_targeted_teaching_utc/last_valid_transfer_utc
	var cid_pub_bf := "CN_EXPRESSION_NARRATIVE"
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB1", "family_id": "PBF1", "exposure": "public_practice", "independent": true}, BASE_UTC)
	var pb_disp_seq: int = int(sp_l.evidence_log[-1].seq)
	for pk in 4:
		Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB_%d" % (pk + 2), "family_id": "PBF_%d" % (pk % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + (pk + 1) * 60)
	var rec_pub_bf := Portfolio.file_parent_dispute(sp_l, pb_disp_seq, "adult_hinted", "首次由大人代答")
	_check(str(rec_pub_bf.recalculated.current_effective_state) == "practiced" and int(Portfolio.ensure_cluster_meta(sp_l, cid_pub_bf).last_targeted_teaching_utc) == BASE_UTC, "12B:41 Pre-dispute public entries must NOT backfill independent and replay must sync last_targeted_teaching_utc")
	# 12B:13,48：已见过的争议前旧题 PB_2 与纯教学/自练旧题均不可顶替未见新题；用 4 道全新未见公开题补满 5 题独立窗口后，实时与重放均须解除公开争议暂缓
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB_2", "family_id": "PBF_0", "exposure": "public_practice", "independent": true}, BASE_UTC + 550)
	_check(str(sp_l.clusters[cid_pub_bf].state) == "practiced" and sp_l.clusters[cid_pub_bf].public_window.size() == 1, "12B:13 Already-seen pre-dispute public item PB_2 must NOT re-enter public_window")
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB_POST_1", "family_id": "PBF_0", "exposure": "public_practice", "independent": true}, BASE_UTC + 600)
	_check(str(sp_l.clusters[cid_pub_bf].state) == "practiced" and sp_l.clusters[cid_pub_bf].public_window.size() == 2, "12B:41 Live public attempt after dispute must use rebuilt public_window rather than stale pre-dispute items")
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB_POST_2", "family_id": "PBF_1", "exposure": "public_practice", "independent": true}, BASE_UTC + 660)
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB_POST_3", "family_id": "PBF_0", "exposure": "public_practice", "independent": true}, BASE_UTC + 720)
	_check("disputed_pending" in Portfolio.ensure_cluster_meta(sp_l, cid_pub_bf).notes, "12B:48 Public dispute stays pending before 5-item window is rebuilt")
	Learning.record_evidence(sp_l, {"cluster_id": cid_pub_bf, "item_id": "PB_POST_4", "family_id": "PBF_1", "exposure": "public_practice", "independent": true}, BASE_UTC + 780)
	_check(str(sp_l.clusters[cid_pub_bf].state) == "independent" and not ("disputed_pending" in Portfolio.ensure_cluster_meta(sp_l, cid_pub_bf).notes), "12:73/12B:48 Rebuilding 5-item unseen public window clears public-only disputed_pending live")
	var rec_pub_rev := Portfolio.recalculate_cluster(sp_l, cid_pub_bf)
	_check(str(rec_pub_rev.current_effective_state) == "independent" and not ("disputed_pending" in rec_pub_rev.notes), "12:73/12B:48 Replay matches live clearing public-only disputed_pending after unseen public window")
	# 12:75 / 12B:53：对第 5 题公开通过标 adult_hinted 绝不得在争议条目本身自解除 disputed_pending 或放行下游盲测；且争议后失败/full_solution 均不得解除争议或晋升 independent
	var cid_p5_self := "MATH_MUL_DIV"
	for pk5 in 5:
		Learning.record_evidence(sp_l, {"cluster_id": cid_p5_self, "item_id": "MD_P%d" % pk5, "family_id": "MDF_%d" % (pk5 % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + pk5 * 30)
	var md_p5_seq: int = int(sp_l.evidence_log[-1].seq)
	Portfolio.record_spaced_event(sp_l, cid_p5_self, "transfer", true, BASE_UTC + 300, {"item_id": "MD_B1", "family_id": "MDBF1", "variant_root": "V_MDB1"})
	Portfolio.record_spaced_event(sp_l, cid_p5_self, "transfer", true, BASE_UTC + 360, {"item_id": "MD_B2", "family_id": "MDBF2", "variant_root": "V_MDB2"})
	var md_disp := Portfolio.file_parent_dispute(sp_l, md_p5_seq, "adult_hinted", "第5题有人提示")
	_check(str(md_disp.recalculated.current_effective_state) == "practiced" and "disputed_pending" in md_disp.recalculated.notes, "12B:53 adult_hinted on 5th public pass must NOT self-clear disputed_pending or ungate downstream blind transfers")
	# 4 题通过 + 第 5 题争议后，失败作答与 full_solution 均不得解除争议或晋升 independent；须待全新未见独立通过项才解除
	var cid_np_clr := "SCI_CONTROL_VAR"
	for nck in 4:
		Learning.record_evidence(sp_l, {"cluster_id": cid_np_clr, "item_id": "NC_P%d" % nck, "family_id": "NCF_%d" % (nck % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + nck * 30)
	Learning.record_evidence(sp_l, {"cluster_id": cid_np_clr, "item_id": "NC_D5", "family_id": "NCF_0", "exposure": "public_practice", "independent": true, "disputed": true}, BASE_UTC + 200)
	Learning.record_evidence(sp_l, {"cluster_id": cid_np_clr, "item_id": "NC_FAIL6", "family_id": "NCF_1", "exposure": "public_practice", "independent": false}, BASE_UTC + 260)
	_check(str(sp_l.clusters[cid_np_clr].state) == "practiced" and "disputed_pending" in Portfolio.ensure_cluster_meta(sp_l, cid_np_clr).notes, "12:75 Failed public attempt must NOT clear disputed_pending or promote independent live")
	var rec_nc_fail := Portfolio.recalculate_cluster(sp_l, cid_np_clr)
	_check(str(rec_nc_fail.current_effective_state) == "practiced" and "disputed_pending" in rec_nc_fail.notes, "12:75 Failed public attempt must NOT clear disputed_pending or promote independent on replay")
	Learning.record_evidence(sp_l, {"cluster_id": cid_np_clr, "item_id": "NC_FS7", "family_id": "NCF_0", "exposure": "public_practice", "independent": false, "hint_level": "full_solution"}, BASE_UTC + 320)
	_check(str(sp_l.clusters[cid_np_clr].state) == "practiced" and "disputed_pending" in Portfolio.ensure_cluster_meta(sp_l, cid_np_clr).notes and "disputed_pending" in Portfolio.recalculate_cluster(sp_l, cid_np_clr).notes, "12:75 full_solution must NOT clear disputed_pending or promote independent")
	# 12B:47,53：手滑与撤回之间若插入家长争议（降级 adult_hinted 或升级 equivalent_valid），撤回手滑绝不得以陈旧快照覆盖争议重算结果
	var cid_iv_down := "MATH_GEOM_SHAPE"
	var ivd1 := Portfolio.record_spaced_event(sp_l, cid_iv_down, "transfer", true, BASE_UTC, {"item_id": "IVD1", "family_id": "IVDF1", "variant_root": "V_IVD1"})
	var ivd2 := Portfolio.record_spaced_event(sp_l, cid_iv_down, "transfer", true, BASE_UTC + 60, {"item_id": "IVD2", "family_id": "IVDF2", "variant_root": "V_IVD2"})
	Portfolio.record_spaced_event(sp_l, cid_iv_down, "transfer", false, BASE_UTC + 120, {"item_id": "IVD_SLIP", "family_id": "IVDF3", "variant_root": "V_IVD3"})
	Portfolio.file_parent_dispute(sp_l, int(ivd2.seq), "adult_hinted", "中途争议降级")
	Learning.retract_last_slip(sp_l, cid_iv_down)
	_check(str(sp_l.clusters[cid_iv_down].state) == "independent" and str(Portfolio.ensure_cluster_meta(sp_l, cid_iv_down).historical_peak_state) == "can_transfer" and "disputed_pending" in Portfolio.ensure_cluster_meta(sp_l, cid_iv_down).notes, "12B:47 retract_last_slip must NOT clobber intervening adult_hinted demotion")
	var cid_iv_up := "MATH_PARITY_INVARIANT"
	Portfolio.record_spaced_event(sp_l, cid_iv_up, "transfer", true, BASE_UTC, {"item_id": "IVU1", "family_id": "IVUF1", "variant_root": "V_IVU1"})
	var ivu2 := Portfolio.record_spaced_event(sp_l, cid_iv_up, "transfer", false, BASE_UTC + 60, {"item_id": "IVU2", "family_id": "IVUF2", "variant_root": "V_IVU2"})
	Portfolio.record_spaced_event(sp_l, cid_iv_up, "transfer", false, BASE_UTC + 120, {"item_id": "IVU_SLIP", "family_id": "IVUF3", "variant_root": "V_IVU3"})
	Portfolio.file_parent_dispute(sp_l, int(ivu2.seq), "equivalent_valid", "中途争议等价通过")
	Learning.retract_last_slip(sp_l, cid_iv_up)
	_check(str(sp_l.clusters[cid_iv_up].state) == "can_transfer" and str(Portfolio.ensure_cluster_meta(sp_l, cid_iv_up).historical_peak_state) == "can_transfer", "12B:47 retract_last_slip must NOT clobber intervening equivalent_valid promotion")
	# 12B:47,53：对早先通过项标 accidental_touch 同样不得倒填争议前下游延迟复测，且盲测争议不可用公开练习解除
	var cid_at := "EN_GRAMMAR_FRAME"
	var at1 := Portfolio.record_spaced_event(sp_l, cid_at, "transfer", true, BASE_UTC, {"item_id": "AT1", "family_id": "ATF1", "variant_root": "V_AT1"})
	var at2 := Portfolio.record_spaced_event(sp_l, cid_at, "transfer", true, BASE_UTC + 60, {"item_id": "AT2", "family_id": "ATF2", "variant_root": "V_AT2"})
	var at3 := Portfolio.record_spaced_event(sp_l, cid_at, "delayed_retest", true, BASE_UTC + 8 * DAY, {"item_id": "AT3", "family_id": "ATF3", "variant_root": "V_AT3"})
	_check(bool(at1.ok) and bool(at2.ok) and bool(at3.ok) and str(sp_l.clusters[cid_at].state) == "retained_7d", "accidental_touch backfill setup reaches retained_7d")
	var at_disp := Portfolio.file_parent_dispute(sp_l, int(at2.seq), "accidental_touch", "早先误触猜中")
	_check(str(at_disp.recalculated.current_effective_state) == "independent" and "disputed_pending" in at_disp.recalculated.notes, "12B:47 accidental_touch on passing entry must NOT backfill pre-dispute delayed_retest")
	for atk in 5:
		Learning.record_evidence(sp_l, {"cluster_id": cid_at, "item_id": "AT_PUB_%d" % atk, "family_id": "ATPF_%d" % (atk % 2), "exposure": "public_practice", "independent": true}, BASE_UTC + 8 * DAY + (atk + 1) * 60)
	_check("disputed_pending" in Portfolio.ensure_cluster_meta(sp_l, cid_at).notes and "disputed_pending" in Portfolio.recalculate_cluster(sp_l, cid_at).notes, "Contract 26: Blind dispute must NOT be cleared by public practice items")
	_check(Portfolio.explain_why_not_tested(sp_l, cid_at, BASE_UTC + 9 * DAY).contains("复核"), "Disputed accidental_touch pass must pause explainer")
	if FileAccess.file_exists(b_sp.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(b_sp.save_path))
	# 单题单阶段：can_transfer 带着 disputed_pending 时，到期后的一次新未见盲测只能解除争议并顺延 7 日，绝不同题晋升 retained_7d
	var cid_1stage := "LOG_CODING_VERIFY"
	Portfolio.record_spaced_event(ledger, cid_1stage, "transfer", true, d9, {"item_id": "CV1", "family_id": "CVF1", "variant_root": "V_CV1"})
	Portfolio.record_spaced_event(ledger, cid_1stage, "transfer", true, d9 + 60, {"item_id": "CV2", "family_id": "CVF2", "variant_root": "V_CV2"})
	Learning.record_evidence(ledger, {"cluster_id": cid_1stage, "item_id": "CV_DISP", "family_id": "CVF_D", "variant_root": "V_CVD", "exposure": "blind_reserved", "independent": true, "disputed": true}, d9 + 120)
	_check("disputed_pending" in Portfolio.ensure_cluster_meta(ledger, cid_1stage).notes, "Pending dispute attaches disputed_pending on can_transfer")
	var cv_prev_due: int = int(ledger.clusters[cid_1stage].earliest_retest_utc)
	var r_cv_live := Learning.record_evidence(ledger, {"cluster_id": cid_1stage, "item_id": "CV3", "family_id": "CVF3", "variant_root": "V_CV3", "exposure": "blind_reserved", "independent": true, "is_retest": true}, d9 + 10 * DAY)
	var r_cv_sync := Portfolio.sync_from_blind_submission(ledger, cid_1stage, true, "none", d9 + 10 * DAY, "can_transfer", cv_prev_due, false, true)
	_check(str(r_cv_live.cluster_state) == "can_transfer" and str(r_cv_sync.state) == "can_transfer" and not ("disputed_pending" in Portfolio.ensure_cluster_meta(ledger, cid_1stage).notes), "12:27/12D:40 Single unseen pass clears disputed_pending without simultaneously promoting retained_7d")
	var rec_cv := Portfolio.recalculate_cluster(ledger, cid_1stage)
	_check(str(rec_cv.current_effective_state) == "can_transfer" and not ("disputed_pending" in rec_cv.notes), "12:27 Replay matches live single-stage dispute recovery")

	# ========== 3. 05E 四封现成纸袋精确验证与盲试对比 ==========
	var bag1: Dictionary = Pattern.solve_all_tilings(Pattern.PAPER_BAGS[0].windows, [], 64)
	_check(int(bag1.count) == 36, "BAG_01 花边 4x4 empty grid must have exactly 36 tilings, got %d" % int(bag1.count))

	var bag2: Dictionary = Pattern.solve_all_tilings(Pattern.PAPER_BAGS[1].windows, [], 64)
	_check(int(bag2.count) == 6, "BAG_02 引线 (甲1,丁3) must have exactly 6 tilings, got %d" % int(bag2.count))
	# 先铺 甲2(1)-乙2(5) 仍有 2 种完成方式
	var bag2_pre: Dictionary = Pattern.solve_all_tilings(Pattern.PAPER_BAGS[1].windows, [[1, 5]], 64)
	_check(int(bag2_pre.count) == 2, "BAG_02 after 甲2-乙2 must have exactly 2 completions, got %d" % int(bag2_pre.count))

	var bag3: Dictionary = Pattern.solve_all_tilings(Pattern.PAPER_BAGS[2].windows, [], 64)
	_check(int(bag3.count) == 1, "BAG_03 只能这样吗 must have exactly 1 unique tiling, got %d" % int(bag3.count))

	var bag4: Dictionary = Pattern.solve_all_tilings(Pattern.PAPER_BAGS[3].windows, [], 64)
	_check(int(bag4.count) == 0, "BAG_04 两个来借同一格的人 must have 0 tilings, got %d" % int(bag4.count))
	var diag4: Dictionary = Pattern.diagnose_impossibility(Pattern.PAPER_BAGS[3].windows)
	_check(not bool(diag4.solvable) and str(diag4.cause) == "shared_bottleneck", "BAG_04 must diagnose shared_bottleneck")
	_check(int(diag4.even_count) == 5 and int(diag4.odd_count) == 5, "BAG_04 parity must be balanced 5:5")
	_check(str(diag4.shared_cell) == "乙3", "BAG_04 shared bottleneck must be 乙3, got %s" % str(diag4.shared_cell))

	# 对角两窗经典奇偶不变量
	var diag_corner: Dictionary = Pattern.diagnose_impossibility([0, 15])
	_check(not bool(diag_corner.solvable) and str(diag_corner.cause) == "parity_mismatch", "Opposite corners [0,15] must diagnose parity_mismatch")

	# 区分「原框有解但眼下堵住」vs「整框无解」：BAG_02 先铺 丙3(10)-丙4(11) 且 乙3(6)-乙4(7) 或 丁1(12)-丁2(13) -> 测试一个真堵死前缀
	# 在 BAG_02 (窗0,14) 上先铺 丙4(11)-丁4(15) 没问题，铺 乙1(4)-丙1(8) 会让 甲2(1)-甲3(2) 或 丙2(9)-丁2(13)? 试 丙2(9)-丙3(10) 让 丁1(12),丁2(13),丁4(15) -> 丁4 孤立!
	var stuck_chk: Dictionary = Pattern.inspect_attempt([0, 14], [[11, 7], [10, 11]]) # 试 丙3(10)-丙4(11) 使 丁4(15) 孤立!
	var stuck_chk2: Dictionary = Pattern.inspect_attempt([0, 14], [[10, 11]])
	_check(bool(stuck_chk2.valid) and not bool(stuck_chk2.can_complete_from_here) and bool(stuck_chk2.whole_board_solvable), "Must distinguish blocked partial attempt from unsolvable board")

	# 盲试交接对比：同一解不同顺序 -> same_layout；不同解 -> new_valid_layout；均绝不计入作者学力
	var sol_a: Array = bag2.solutions[0]
	var sol_a_rev: Array = sol_a.duplicate(true)
	sol_a_rev.reverse()
	var sol_b: Array = bag2.solutions[1]
	var saved_pat := Pattern.save_custom_pattern(b, "我的引线框", "find_one", [0, 14], sol_a)
	var pid := str(saved_pat.pattern.id)
	var cmp_same := Pattern.record_blind_attempt(b, pid, sol_a_rev, "河狸")
	_check(str(cmp_same.kind) == "same_layout" and not bool(cmp_same.credits_author_mastery), "Reversed order is same_layout and never credits author mastery")
	var cmp_new := Pattern.record_blind_attempt(b, pid, sol_b, "小狐狸")
	_check(str(cmp_new.kind) == "new_valid_layout" and not bool(cmp_new.credits_author_mastery), "Distinct tiling is new_valid_layout and never credits author mastery")

	# ========== 4. 01E 小学六年个人愿望册（18 次交接 + 跳级直入 + 退回需复试） ==========
	_check(Wishbook.HANDOFF_CATALOG.size() == 18, "Wishbook must have exactly 3x6=18 handoff items")
	# 三年级孩子直接开启五年级学坊，不强补 1-4 年级
	var wb_pub := Wishbook.publish_draft(b, "WB_G5_STU", "空输入跳过、重复件留原件查重")
	_check(bool(wb_pub.ok) and not bool(wb_pub.credits_discipline_mastery), "Grade 5 Studio direct entry works without discipline cert")
	_check(b.profile().portfolio_studio.wishbook.entries.size() == 1, "Earlier grades remain cleanly blank")
	var wb_rev := Wishbook.record_peer_visit(b, "WB_G5_STU", "accept_revision")
	_check(int(wb_rev.entry.version) == 2 and int(wb_rev.entry.earliest_version.version) == 1, "Revision keeps earliest v1 alongside v2")
	var wb_rst := Wishbook.record_peer_visit(b, "WB_G5_STU", "restore_earliest")
	_check(bool(wb_rst.entry.retest_required_after_restore), "Restoring earliest version requires retest before street use")
	var wb_def := Wishbook.record_peer_visit(b, "WB_G2_MAP", "defer")
	_check(str(wb_def.entry.status) == "deferred_calmly", "Deferral must stay calm with zero penalty")

	# ========== 5. 12B 报告去焦虑检验 + save-v2 备份往返 + 独立清空 ==========
	var md: String = Portfolio.generate_parent_report_markdown(b, BASE_UTC + 85 * DAY)
	_check(md.contains("| 项目 | 到哪一步 | 有什么依据 | 此时还不能推断什么 | 适合一起问的一句话 |"), "Report must include 5-column table")
	_check(md.contains("不汇总跨科总分或百分比"), "Report must explicitly pledge zero cross-subject scoring")
	_check(not md.contains("%") and not md.contains("金币") and not md.contains("/100") and not md.contains("得分："), "Report must have ZERO numeric percentage/score/gold")
	_check(md.contains("我的引线框"), "Visible custom pattern appears in portfolio section")

	# 邮局自创题作品键名对齐验证（capacities/items/solvable/exhaustive）
	b.profile().living_world.post_office.custom_puzzles = [{"title": "自创装箱单", "capacities": [5, 5], "items": [4, 4, 1, 1], "solvable": true, "exhaustive": true}]
	var works_chk: Array = Portfolio.collect_child_works(b)
	var po_work_ok: bool = works_chk.any(func(w): return str(w.source) == "邮局自创题" and str(w.detail).contains("[5, 5]") and str(w.detail).contains("可行"))
	_check(po_work_ok, "collect_child_works must read capacities/items/solvable keys cleanly")

	# save-v2 磁盘保存与 .sbwsave.json SHA-256 备份往返（含空 checksum 必须拒收）
	_check(b.save(), "save-v2 with portfolio_studio must save cleanly")
	var bak_json: String = b.export_backup_json(BASE_UTC + 85 * DAY)
	var empty_cs_dict: Dictionary = JSON.parse_string(bak_json)
	empty_cs_dict["checksum"] = ""
	var empty_cs_imp: Dictionary = Book.new().import_backup_json(JSON.stringify(empty_cs_dict))
	_check(not bool(empty_cs_imp.ok) and str(empty_cs_imp.get("error", "")) == "checksum_mismatch", "Empty checksum in sbwsave-v2 must be rejected")
	var b2 = Book.new()
	var imp: Dictionary = b2.import_backup_json(bak_json)
	_check(bool(imp.ok), "Backup import round-trip must pass SHA-256")
	_check(b2.profile().portfolio_studio.pattern_studio.saved_patterns.size() == 1, "Saved pattern survives backup round-trip")
	_check(b2.profile().portfolio_studio.wishbook.entries.has("WB_G5_STU"), "Wishbook entries survive backup round-trip")
	_check(b2.profile().learning_ledger.disputes.size() == 4, "Disputes survive backup round-trip")

	# 独立清空学习档案：保留徽章与伙伴，仅清学习证据
	var clr: Dictionary = Portfolio.clear_learning_records_only(b2, BASE_UTC + 86 * DAY)
	_check(bool(clr.ok) and int(clr.preserved_badges) >= 1 and int(clr.preserved_pets) >= 1, "Clearing learning archive must preserve badges and pets")
	_check(b2.profile().learning_ledger.evidence_log.is_empty() and b2.profile().learning_ledger.clusters.is_empty(), "Learning ledger evidence cleared")

	# ========== 6. UI 4 页签实装、交互与零节点泄漏检验 ==========
	var ui = StudioScene.instantiate()
	root.add_child(ui)
	for tab_i in 4:
		ui.open_studio(b, tab_i)
		await process_frame
		_check_sep16(ui)
	# 试测 Tab 2 4×4 触控拼接两格布条（甲2 + 甲3），以及盲试模式切换页签自动取消且隐藏求解按钮
	ui.open_studio(b, 2)
	await process_frame
	ui._on_pattern_cell_pressed(1)
	ui._on_pattern_cell_pressed(2)
	_check(ui.pat_author_dominoes.size() == 1, "Clicking two adjacent cells stitches 1 domino")
	ui.pat_blind_mode = true
	ui._refresh()
	await process_frame
	_check(not _has_button_text(ui, "查验整框解数"), "Solver button must be hidden during 05E blind mode")
	ui.switch_tab(0)
	_check(not ui.pat_blind_mode, "Switching tab must exit 05E blind mode")
	ui.close_panel()
	ui.queue_free()
	await process_frame
	await process_frame

	var orphans_after: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphans_after == orphans_before, "Orphan node leak detected: %d -> %d" % [orphans_before, orphans_after])

	print("PASS p3b_portfolio_studio: 12D(4 lines+merge+clock), 12B(disputes+md-report+clear), 05E(36/6/1/0+bottleneck+blind), 01E(18+skip-grade), orphans=%d->%d" % [orphans_before, orphans_after])
	quit(0)

func _check_sep16(node: Node):
	if node is BoxContainer and node.has_theme_constant_override("separation"):
		_check(node.get_theme_constant("separation") >= 16, "Contract 25 separation >= 16 on %s" % node.name)
	if node is GridContainer:
		if node.has_theme_constant_override("h_separation"):
			_check(node.get_theme_constant("h_separation") >= 16, "Contract 25 h_separation >= 16")
		if node.has_theme_constant_override("v_separation"):
			_check(node.get_theme_constant("v_separation") >= 16, "Contract 25 v_separation >= 16")
	for ch in node.get_children():
		_check_sep16(ch)

func _has_button_text(node: Node, substr: String) -> bool:
	if node is Button and node.text.contains(substr):
		return true
	for ch in node.get_children():
		if _has_button_text(ch, substr):
			return true
	return false
