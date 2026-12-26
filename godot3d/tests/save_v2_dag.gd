extends SceneTree
# 验收契约 22（save-v2 存档与学习证据）+ 契约 23（DAG 解锁引擎）+ 契约 26（隔离评量规则）。
const Book = preload("res://scripts/book.gd")
const Dag = preload("res://scripts/core/dag_evaluator.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")

func _cleanup(base_path: String):
	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(base_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)

func _initialize():
	var pid := OS.get_process_id()
	var path := "user://save-v2-test-%d.json" % pid
	_cleanup(path)

	# 1. dawn-v1 无损迁移测试（含 legacy_placement_hint 且不伪造盲测证据）
	var legacy_v1 := {
		"talents": [1, 1, 0, 1],
		"hat": "straw_hat",
		"hats": ["none", "straw_hat"],
		"mastery": {"math20": {"correct": 4, "attempts": 4, "last": 1700000000}},
		"mistakes": {"math_q1": true},
		"hero": "fox",
		"pet": "firefly",
		"pets": ["firefly", "sprout"],
		"chapter": 0,
		"flags": {"altar_lit": true, "bridge_repaired": true},
		"nuts": 88,
		"xp": 190,
		"dust": 6,
		"growth": {"math": 4},
		"collected": {"ch1_0": true},
		"furniture": {"cushion": [-1.5, 0.9], "lantern": [1.0, 0.5]}
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy_v1))
	f.close()

	var b := Book.new()
	b.save_path = path
	b.restore()
	assert(b.valid and int(b.doc.schema_version) == 2, "迁移后 schema_version 应为 2")
	assert(b.state.nuts == 88 and b.state.xp == 190 and b.state.hat == "straw_hat")
	assert(b.profile().learning_ledger.legacy_placement_hint.has("math20"))
	assert(b.profile().learning_ledger.evidence_log.is_empty(), "旧 mastery 不得伪造盲测证据")

	# 2. 零时间衰减验证（离线 90 天不降星，只挂待复核书签）
	var ninety_days_later := 1700000000 + 90 * Learning.SECONDS_PER_DAY
	assert(absf(b.mastery("math20") - 1.0) < 0.001, "90 天后掌握度不应衰减")
	assert(b.stars("math20") == 3, "90 天后星级不应扣减")
	assert(b.needs_review_bookmark("math20", ninety_days_later), "超 7 天应挂待复核书签")

	# 3. 原子保存 + 主档损坏后从 .bak 无损恢复
	assert(b.save())
	b.state.nuts = 99
	assert(b.save()) # 此时 .bak 是 nuts=88，主档是 nuts=99
	var raw_v2 = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(raw_v2 is Dictionary and int(raw_v2.schema_version) == 2)
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("{corrupted json")
	corrupt.close()
	var recovered := Book.new()
	recovered.save_path = path
	recovered.restore()
	assert(recovered.valid and recovered.state.nuts == 88, "主档损坏应自动从 .bak 恢复")

	# 4. 多孩子档案隔离 vs 同档案换装共享
	var p2 := b.create_profile("小满", "bunny")
	assert(p2 == "child_02" and b.state.nuts == 0 and b.state.flags.is_empty(), "新孩子档案应完全隔离")
	assert(b.switch_profile("child_01") and b.state.nuts == 99)
	b.select("panda")
	assert(b.state.hero == "panda" and b.state.nuts == 99 and b.state.flags.has("altar_lit"), "同档换外形应共享成长与进度")

	# 5. 隔离盲测、同构防刷与轻提示豁免冷却（契约 26）
	var t0 := 1798000000
	var r_pub := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "PUB_01",
		"family_id": "FAM_A",
		"variant_root": "V_PUB_1",
		"exposure": "public_story",
		"independent": true
	}, t0)
	# 12:29 / 12D:11 / 12C:37：公开练习单题独立成功暂不整级上调为 independent（须满 5 道不同适级新题且 >=4/5 跨 >=2 题型族）
	assert(not r_pub.accepted_for_certification and r_pub.cluster_state == "practiced")
	# 契约 26：公开题严禁污染隔离盲测的 variant_roots_seen / families_seen
	assert(not ("V_PUB_1" in b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].variant_roots_seen), "公开题不得污染盲测 variant_roots_seen")
	assert(not ("FAM_A" in b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].families_seen), "公开题不得污染盲测 families_seen")
	# 争议证据必须暂停认证晋升
	var r_disp := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_DISP",
		"family_id": "FAM_DISP",
		"variant_root": "V_DISP_1",
		"exposure": "blind_reserved",
		"independent": true,
		"disputed": true
	}, t0 + 5)
	assert(not r_disp.accepted_for_certification and r_disp.rejected_reason == "disputed_evidence_paused")
	assert("V_DISP_1" in b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].variant_roots_seen, "契约26/12B: 争议盲测题同样已曝光，必须记入 variant_roots_seen 防止重抽")
	var r_res1 := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_01",
		"family_id": "FAM_CYCLE_A",
		"variant_root": "V_RING_1",
		"exposure": "blind_reserved",
		"independent": true
	}, t0 + 10)
	assert(r_res1.accepted_for_certification)
	# 同构改数字（相同 variant_root）禁止算作第二次跨族迁移
	var r_iso := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_01_NUMSWAP",
		"family_id": "FAM_CYCLE_B",
		"variant_root": "V_RING_1",
		"exposure": "blind_reserved",
		"independent": true
	}, t0 + 20)
	assert(not r_iso.accepted_for_certification and r_iso.rejected_reason == "isomorphic_variant_practice_only" and r_iso.cluster_state == "independent")
	# 契约26 / 12C:31-32：已曝光但未独立通过的 variant_root 同构重交绝不可清除待复核书签或晋升 independent
	var b_iso_bm := Book.new()
	b_iso_bm.save_path = "user://test-save-v2-isobm.json"
	b_iso_bm.select("fox")
	var ibm_l: Dictionary = b_iso_bm.profile().learning_ledger
	var ibm_c: Dictionary = Learning.ensure_cluster(ibm_l, "MATH_FRACTION_RATIO")
	ibm_c["state"] = "practiced"
	ibm_c["needs_review_bookmark"] = true
	ibm_c["variant_roots_seen"] = ["V_SEEN_ON_EXIT"]
	var r_iso_bm := Learning.record_evidence(ibm_l, {"cluster_id": "MATH_FRACTION_RATIO", "item_id": "FR_DUP", "family_id": "FRF1", "variant_root": "V_SEEN_ON_EXIT", "exposure": "blind_reserved", "independent": true}, t0)
	assert(not r_iso_bm.accepted_for_certification and r_iso_bm.rejected_reason == "isomorphic_variant_practice_only" and r_iso_bm.cluster_state == "practiced" and bool(ibm_c.needs_review_bookmark), "契约26 同构重复题绝不得置 accepted_for_certification、清待复核书签或晋升 independent")
	_cleanup(b_iso_bm.save_path)
	# 不同题型族 + 不同 variant_root -> 晋升 can_transfer 并设定 7 天后复测窗
	var r_res2 := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_02",
		"family_id": "FAM_CYCLE_B",
		"variant_root": "V_CLOCK_2",
		"exposure": "blind_reserved",
		"independent": true
	}, t0 + 30)
	assert(r_res2.cluster_state == "can_transfer")
	var due_before := int(b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].earliest_retest_utc)
	assert(due_before == t0 + 30 + 7 * Learning.SECONDS_PER_DAY)
	# 轻提示不重置 7 天冷却
	b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_03",
		"family_id": "FAM_CYCLE_C",
		"variant_root": "V_LIGHT_3",
		"exposure": "blind_reserved",
		"independent": false,
		"hint_level": "light"
	}, t0 + 3600)
	assert(int(b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].earliest_retest_utc) == due_before, "轻提示不得重置冷却")
	# 完整解法重置 7 天冷却，且盲测题即便看完整解法也必须记入 variant_roots_seen 防复抽同题
	b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_04",
		"family_id": "FAM_CYCLE_C",
		"variant_root": "V_FULL_4",
		"exposure": "blind_reserved",
		"independent": false,
		"hint_level": "full_solution"
	}, t0 + 7200)
	assert(int(b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].earliest_retest_utc) > due_before, "完整解法应重置 7 天冷却")
	assert("V_FULL_4" in b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].variant_roots_seen, "看完整解法的盲测题必须记入 variant_roots_seen 防止重抽")
	# 7 天后复测通过 -> retained_7d，21 天抽检后 60 天抽检须锚定 stable_utc + 60 天，且时钟倒退禁止晋升；再过 30 天只挂书签不降级
	var t_retest := t0 + 7200 + 8 * Learning.SECONDS_PER_DAY
	var r_ret := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_05_RETEST",
		"family_id": "FAM_CYCLE_D",
		"variant_root": "V_RETEST_5",
		"exposure": "blind_reserved",
		"independent": true,
		"is_retest": true
	}, t_retest)
	assert(r_ret.cluster_state == "retained_7d")
	# 12D：在 retained_7d 下看完整解法绝不得把 21 天抽检期缩短为 +7 天
	b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_05B_FULLSOL",
		"family_id": "FAM_CYCLE_D2",
		"variant_root": "V_RETEST_5B",
		"exposure": "blind_reserved",
		"independent": false,
		"hint_level": "full_solution"
	}, t_retest + 2 * Learning.SECONDS_PER_DAY)
	assert(int(b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].earliest_retest_utc) == t_retest + 21 * Learning.SECONDS_PER_DAY, "12D: retained_7d 看解法不得缩短 21 天等待期")
	var t_ret21 := t_retest + 21 * Learning.SECONDS_PER_DAY
	var r_ret21 := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_06_RETEST21",
		"family_id": "FAM_CYCLE_E",
		"variant_root": "V_RETEST_6",
		"exposure": "blind_reserved",
		"independent": true,
		"is_retest": true
	}, t_ret21)
	assert(r_ret21.cluster_state == "retained_21d")
	assert(int(b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].earliest_retest_utc) == t_retest + 60 * Learning.SECONDS_PER_DAY, "12D: 60天抽检必须自首次稳定通过 stable_utc 起算")
	# 12D：专题精通需稳定后两套不同未见综合评量，单套不得直接发 mastered
	var r_comp1 := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_COMP_1",
		"family_id": "FAM_COMP_1",
		"variant_root": "V_COMP_1",
		"exposure": "blind_reserved",
		"independent": true,
		"comprehensive_verified": true
	}, t_ret21 + 60)
	assert(r_comp1.cluster_state == "retained_21d", "12D: 仅 1 套综合评量不得提前授予 mastered")
	# 12D 逾期合并护栏：retained_7d 逾期超过 60 天后首次通过只进 retained_21d，同日再测严禁连跳 retained_60d
	var b_ov := Book.new()
	b_ov.save_path = "user://test-save-v2-overdue.json"
	b_ov.select("fox")
	b_ov.record_evidence({"cluster_id": "MATH_PART_WHOLE", "item_id": "OV1", "family_id": "OF1", "variant_root": "V_OV1", "exposure": "blind_reserved", "independent": true}, t0)
	b_ov.record_evidence({"cluster_id": "MATH_PART_WHOLE", "item_id": "OV2", "family_id": "OF2", "variant_root": "V_OV2", "exposure": "blind_reserved", "independent": true}, t0 + 60)
	var t_ov7 := t0 + 8 * Learning.SECONDS_PER_DAY
	var r_ov7 := b_ov.record_evidence({"cluster_id": "MATH_PART_WHOLE", "item_id": "OV3", "family_id": "OF3", "variant_root": "V_OV3", "exposure": "blind_reserved", "independent": true, "is_retest": true}, t_ov7)
	assert(r_ov7.cluster_state == "retained_7d")
	var t_ov65 := t_ov7 + 65 * Learning.SECONDS_PER_DAY
	var r_ov65 := b_ov.record_evidence({"cluster_id": "MATH_PART_WHOLE", "item_id": "OV4", "family_id": "OF4", "variant_root": "V_OV4", "exposure": "blind_reserved", "independent": true, "is_retest": true}, t_ov65)
	assert(r_ov65.cluster_state == "retained_21d")
	var r_ov_same := b_ov.record_evidence({"cluster_id": "MATH_PART_WHOLE", "item_id": "OV5", "family_id": "OF5", "variant_root": "V_OV5", "exposure": "blind_reserved", "independent": true, "is_retest": true}, t_ov65 + 60)
	assert(r_ov_same.cluster_state == "retained_21d", "12D: 逾期超 60 天合并复核后，同日不得连跳 retained_60d")
	var r_clk_bad := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_07_CLK_ROLLBACK",
		"family_id": "FAM_CYCLE_F",
		"variant_root": "V_RETEST_7",
		"exposure": "blind_reserved",
		"independent": true,
		"is_retest": true
	}, t_retest + 5 * Learning.SECONDS_PER_DAY)
	assert(r_clk_bad.cluster_state == "retained_21d" and r_clk_bad.rejected_reason == "time_unverified", "12D: 时钟倒退禁止推进留存态")
	# 12D:44：时钟倒退必须持久记入 time_unverified，后续即使把时钟拨回未来也不得继续发证 retained_60d
	var r_clk_after := b.record_evidence({
		"cluster_id": "MATH_MOD_CYCLE",
		"item_id": "RES_08_POST_CLK_FORWARD",
		"family_id": "FAM_CYCLE_G",
		"variant_root": "V_RETEST_8",
		"exposure": "blind_reserved",
		"independent": true,
		"is_retest": true
	}, t_retest + 65 * Learning.SECONDS_PER_DAY)
	assert(r_clk_after.cluster_state == "retained_21d" and r_clk_after.rejected_reason == "time_unverified", "12D:44 持久 time_unverified 须阻断回拨后前拨时间的留存发证")
	# 验证 Learning.record_evidence 触发回拨后的 cluster_meta 与 PortfolioReviewEngine 完全兼容（生成家长报告与教学同步绝不缺键崩溃）
	var PortfolioMod := preload("res://scripts/core/portfolio_review_engine.gd")
	var rpt_after_clk: String = PortfolioMod.generate_parent_report_markdown(b, t_retest + 65 * Learning.SECONDS_PER_DAY)
	assert(rpt_after_clk.contains("时间待确认"), "回拨后家长报告须稳定渲染且标注时间待确认")
	var sync_after_clk: Dictionary = PortfolioMod.sync_from_blind_submission(b.profile().learning_ledger, "MATH_MOD_CYCLE", false, "full_solution", t_retest + 66 * Learning.SECONDS_PER_DAY)
	assert(bool(sync_after_clk.ok), "回拨后 sync_from_blind_submission(full_solution) 绝不因缺键报错")
	# 12B:37：retract_last_slip 仅检查最新记录，绝不跨越 full_solution / targeted_teaching / 通过记录回溯篡改旧失败；撤回手滑须同步清 cluster_meta.notes["needs_recheck"]
	var b_slip := Book.new()
	b_slip.save_path = "user://test-save-v2-slip.json"
	b_slip.select("fox")
	var sl_l: Dictionary = b_slip.profile().learning_ledger
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_T1", "family_id": "GF1", "variant_root": "V_GS1", "exposure": "blind_reserved", "independent": true}, t0)
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_T2", "family_id": "GF2", "variant_root": "V_GS2", "exposure": "blind_reserved", "independent": true}, t0 + 60)
	var t_gs7 := t0 + 60 + 7 * Learning.SECONDS_PER_DAY
	# 到期盲测真实失败 -> 挂双处 needs_recheck，随后若出现公开练习失败或第二次盲测失败并撤回后者，原有 needs_recheck 绝不可被误清！
	var cm_gs: Dictionary = PortfolioMod.ensure_cluster_meta(sl_l, "MATH_GEOM_SHAPE")
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_FAIL_OLD", "family_id": "GF3", "variant_root": "V_GS3", "exposure": "blind_reserved", "independent": false}, t_gs7)
	assert(bool(sl_l.clusters["MATH_GEOM_SHAPE"].get("needs_recheck_transfer", false)) and "needs_recheck" in cm_gs.notes, "到期盲测失败须同步挂双处 needs_recheck")
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_PUB_FAIL", "family_id": "GF3P", "variant_root": "V_GS3P", "exposure": "public_practice", "independent": false}, t_gs7 + 20)
	var r_pub_retract := Learning.retract_last_slip(sl_l, "MATH_GEOM_SHAPE")
	assert(bool(r_pub_retract.retracted) and bool(sl_l.clusters["MATH_GEOM_SHAPE"].get("needs_recheck_transfer", false)) and "needs_recheck" in cm_gs.notes, "撤回公开练习失手绝不得清空早先到期盲测失手挂上的 needs_recheck")
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_FAIL_2", "family_id": "GF3B", "variant_root": "V_GS3B", "exposure": "blind_reserved", "independent": false}, t_gs7 + 40)
	var r_second_fail_retract := Learning.retract_last_slip(sl_l, "MATH_GEOM_SHAPE")
	assert(bool(r_second_fail_retract.retracted) and bool(sl_l.clusters["MATH_GEOM_SHAPE"].get("needs_recheck_transfer", false)) and "needs_recheck" in cm_gs.notes, "连续两次盲测失败仅撤回第二次时，第一次未解决的 needs_recheck 必须保留")
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_FS", "family_id": "GF4", "variant_root": "V_GS4", "exposure": "blind_reserved", "independent": false, "hint_level": "full_solution"}, t_gs7 + 60)
	var r_no_retract := Learning.retract_last_slip(sl_l, "MATH_GEOM_SHAPE")
	assert(not bool(r_no_retract.retracted), "12B:37 最新记录为 full_solution 时绝不得跨越回溯撤回更早的失败")
	assert(bool(sl_l.clusters["MATH_GEOM_SHAPE"].get("needs_recheck_transfer", false)) and "needs_recheck" in cm_gs.notes, "拒绝撤回后原有 needs_recheck 须保持完整")
	# 独立直调 Learning.record_evidence 失手恢复后须同步清除 cluster_meta.notes["needs_recheck"]，满 7 天即可晋升 retained_7d（不陷入无限 7 天循环）
	var t_gs_rec := t_gs7 + 120
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_RECHECK", "family_id": "GF5", "variant_root": "V_GS5", "exposure": "blind_reserved", "independent": true}, t_gs_rec)
	assert(not bool(sl_l.clusters["MATH_GEOM_SHAPE"].get("needs_recheck_transfer", false)) and not ("needs_recheck" in cm_gs.notes), "直调 record_evidence 失手恢复须同时清除 cluster_meta.notes 中的 needs_recheck")
	var r_gs_7d := b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_R7", "family_id": "GF6", "variant_root": "V_GS6", "exposure": "blind_reserved", "independent": true, "is_retest": true}, t_gs_rec + 7 * Learning.SECONDS_PER_DAY)
	assert(r_gs_7d.cluster_state == "retained_7d", "失手恢复满 7 天后直调 record_evidence 须顺利晋升 retained_7d，绝不陷入无限 7 天陷阱")
	# 真正最新一条手滑失败撤回 -> 双处 needs_recheck 清除，且二次点击不得回溯更早记录
	var t_gs_21 := t_gs_rec + 28 * Learning.SECONDS_PER_DAY
	# 若历史上曾有一条到期前 transfer 失败或已裁定 equivalent_valid 的争议记录，后续单次真正手滑撤回仍须顺利清掉 needs_recheck
	PortfolioMod.record_spaced_event(sl_l, "MATH_GEOM_SHAPE", "transfer", false, t_gs_rec + 10 * Learning.SECONDS_PER_DAY, {"item_id": "GS_PRE_TFAIL", "family_id": "GF_PTF", "variant_root": "V_GS_PTF"})
	b_slip.record_evidence({"cluster_id": "MATH_GEOM_SHAPE", "item_id": "GS_SLIP", "family_id": "GF7", "variant_root": "V_GS7", "exposure": "blind_reserved", "independent": false}, t_gs_21)
	assert("needs_recheck" in cm_gs.notes, "21 天到期失手须同步挂 needs_recheck")
	var r_slip_ok := Learning.retract_last_slip(sl_l, "MATH_GEOM_SHAPE")
	assert(bool(r_slip_ok.retracted) and not ("needs_recheck" in cm_gs.notes), "最新手滑撤回须同步清除 cluster_meta.notes 中的 needs_recheck（不被前期未触发 transfer 失败卡死）")
	var r_slip_twice := Learning.retract_last_slip(sl_l, "MATH_GEOM_SHAPE")
	assert(not bool(r_slip_twice.retracted), "连续二次调用 retract_last_slip 绝不得跨越已撤回记录继续篡改旧历史")
	# 12D 教学线 + 契约26 同构防刷校验：
	# (a) 先看 blind full_solution 再满 7 天手滑撤回，full_solution 不得误判为未解决失手阻断清 needs_recheck；
	# (b) 到期盲测真实失败后仅重做同构旧 variant_root 通过，随后再失手并撤回后者时，早先真实失败的 needs_recheck 绝不可被误清！
	var b_teach_slip := Book.new()
	b_teach_slip.save_path = "user://test-save-v2-teach-slip.json"
	b_teach_slip.select("fox")
	var ts_l: Dictionary = b_teach_slip.profile().learning_ledger
	var ts_cm: Dictionary = PortfolioMod.ensure_cluster_meta(ts_l, "MATH_MUL_DIV")
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD1", "family_id": "MDF1", "variant_root": "V_MD1", "exposure": "blind_reserved", "independent": true}, t0)
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD2", "family_id": "MDF2", "variant_root": "V_MD2", "exposure": "blind_reserved", "independent": true}, t0 + 60)
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_FS", "family_id": "MDF3", "variant_root": "V_MD3", "exposure": "blind_reserved", "independent": false, "hint_level": "full_solution"}, t0 + 120)
	var t_md7 := t0 + 120 + 7 * Learning.SECONDS_PER_DAY
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_SLIP", "family_id": "MDF4", "variant_root": "V_MD4", "exposure": "blind_reserved", "independent": false}, t_md7)
	assert("needs_recheck" in ts_cm.notes, "教学线满 7 天到期盲测失手须挂 needs_recheck")
	var r_ts_ok := Learning.retract_last_slip(ts_l, "MATH_MUL_DIV")
	assert(bool(r_ts_ok.retracted) and not ("needs_recheck" in ts_cm.notes) and not bool(ts_l.clusters["MATH_MUL_DIV"].get("needs_recheck_transfer", false)), "12D:35 教学线前置 full_solution 绝不得阻断后续手滑撤回清 needs_recheck")
	# 同构旧 variant_root 盲测通过绝不可解除早先真实到期失败挂上的 needs_recheck
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_REAL_FAIL", "family_id": "MDF5", "variant_root": "V_MD5", "exposure": "blind_reserved", "independent": false}, t_md7 + 60)
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_ISO_PASS", "family_id": "MDF1", "variant_root": "V_MD1", "exposure": "blind_reserved", "independent": true}, t_md7 + 120)
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_SLIP_2", "family_id": "MDF6", "variant_root": "V_MD6", "exposure": "blind_reserved", "independent": false}, t_md7 + 180)
	var r_iso_keep := Learning.retract_last_slip(ts_l, "MATH_MUL_DIV")
	assert(bool(r_iso_keep.retracted) and bool(ts_l.clusters["MATH_MUL_DIV"].get("needs_recheck_transfer", false)) and "needs_recheck" in ts_cm.notes, "契约26 同构重复 variant_root 通过不得解除早先真实失败的 needs_recheck")
	# 契约26：退出已曝光但未入日志的 variant_root 后续提交会被标 isomorphic_practice_only；recalculate_cluster 与 sync_from_blind_submission 均不得越权放行
	ts_l.clusters["MATH_MUL_DIV"].variant_roots_seen.append("V_EXIT_EXP_ONLY")
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_EXIT_DUP", "family_id": "MDF_EX", "variant_root": "V_EXIT_EXP_ONLY", "exposure": "blind_reserved", "independent": true}, t_md7 + 200)
	var sync_iso := PortfolioMod.sync_from_blind_submission(ts_l, "MATH_MUL_DIV", true, "none", t_md7 + 200, "can_transfer", t_md7, true)
	assert(not bool(sync_iso.ok) and str(sync_iso.reason) == "isomorphic_variant_practice_only" and "needs_recheck" in ts_cm.notes, "sync_from_blind_submission 绝不得越权放行 isomorphic_practice_only")
	PortfolioMod.recalculate_cluster(ts_l, "MATH_MUL_DIV")
	assert(bool(ts_l.clusters["MATH_MUL_DIV"].get("needs_recheck_transfer", false)) and "needs_recheck" in ts_cm.notes, "recalculate_cluster 必须尊重 isomorphic_practice_only 标志，不得为退出曝光题放行或清 needs_recheck")
	# 12B:41：家长对原 full_solution 裁定 equivalent_valid 后，retract_last_slip 须与 recalculate_cluster 一致视其为有效新变式恢复
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_EQ_FS", "family_id": "MDF7", "variant_root": "V_MD7", "exposure": "blind_reserved", "independent": false, "hint_level": "full_solution"}, t_md7 + 240)
	var eq_seq: int = int(ts_l.evidence_log[-1].seq)
	PortfolioMod.file_parent_dispute(ts_l, eq_seq, "equivalent_valid", "孩子独立给出了等价图解")
	b_teach_slip.record_evidence({"cluster_id": "MATH_MUL_DIV", "item_id": "MD_SLIP_AFTER_EQ", "family_id": "MDF8", "variant_root": "V_MD8", "exposure": "blind_reserved", "independent": false}, t_md7 + 240 + 7 * Learning.SECONDS_PER_DAY)
	var r_after_eq := Learning.retract_last_slip(ts_l, "MATH_MUL_DIV")
	assert(bool(r_after_eq.retracted) and not ("needs_recheck" in ts_cm.notes), "12B:41 equivalent_valid 覆写 full_solution 后，后续单次手滑撤回须顺利清除 needs_recheck")
	_cleanup(b_teach_slip.save_path)
	_cleanup(b_slip.save_path)
	var flagged := Learning.refresh_review_bookmarks(b.profile().learning_ledger, t_ret21 + 50 * Learning.SECONDS_PER_DAY)
	assert("MATH_MOD_CYCLE" in flagged and b.profile().learning_ledger.clusters["MATH_MOD_CYCLE"].state == "retained_21d")
	# 时钟异常下不依赖时间间隔的 comprehensive_verified 实时路径须与重算一致晋升 mastered
	b.record_evidence({"cluster_id": "MATH_MOD_CYCLE", "item_id": "MC_CLK1", "family_id": "FMCC1", "variant_root": "V_MCC1", "exposure": "blind_reserved", "independent": true, "comprehensive_verified": true}, t_retest + 70 * Learning.SECONDS_PER_DAY)
	var r_clk_m := b.record_evidence({"cluster_id": "MATH_MOD_CYCLE", "item_id": "MC_CLK2", "family_id": "FMCC2", "variant_root": "V_MCC2", "exposure": "blind_reserved", "independent": true, "comprehensive_verified": true}, t_retest + 71 * Learning.SECONDS_PER_DAY)
	assert(r_clk_m.cluster_state == "mastered", "时钟异常下两套未见综合评量须实时晋升 mastered 与重算保持一致")
	assert(Learning.CORE_CLUSTERS.size() == 30, "主干能力簇总数应精确为 30")

	# 6. .sbwsave.json 导出、防篡改校验与导入恢复
	var bak_str := b.export_backup_json(t0)
	var tampered := bak_str.replace('"acorns": 99', '"acorns": 999999')
	var bad_imp := b.import_backup_json(tampered)
	assert(not bad_imp.ok and bad_imp.error == "checksum_mismatch")
	var fresh := Book.new()
	fresh.save_path = path
	var good_imp := fresh.import_backup_json(bak_str)
	assert(good_imp.ok and fresh.state.nuts == 99 and fresh.list_profiles().size() == 2)

	# 7. 寻宝术单岛拾取 XP 上限 20
	b.state.talents[3] = 6
	var gained := 0
	for k in 10:
		gained += b.award_pickup_xp("ch1_main")
	assert(gained == 20, "单岛寻宝拾取经验上限应为 20，实得 %d" % gained)

	# 8. DAG 前置求值器 + 东西线并行开放
	b.state.flags["boss_defeated"] = true
	b.sync_legacy_to_v2()
	assert(Dag.eval(Dag.DAWN_BRIDGE_RULES.west, b.dag_context()))
	assert(Dag.eval(Dag.DAWN_BRIDGE_RULES.east, b.dag_context()), "打完云兽后东桥应与西桥并行开放")
	assert(not Dag.eval(Dag.DAWN_BRIDGE_RULES.north, b.dag_context()))
	assert(b.is_stage_unlocked(6) and b.is_stage_unlocked(10), "花谷(6)与矿山(10)应并行开放")
	Dag.apply_effects([{"set_quest_state": "WJ01", "state": "completed"}, {"grant_badge": "PR01_T4"}], b)
	assert(Dag.eval({"all": [{"quest": "WJ01", "state": "completed"}, {"badge": "PR01_T4"}]}, b.dag_context()))

	_cleanup(path)
	print("PASS save-v2, zero-decay, 30 clusters, blind isolation, backup, DAG")
	quit()
