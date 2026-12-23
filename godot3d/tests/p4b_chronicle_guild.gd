extends SceneTree
# 第四阶段 B 自动化单元测试：
# 1) 07A–07H 八篇长篇支线核心模型与数学不变量（H04 逆风、07C 5位偶校验纠删码与 00001 反问、
#    07D 班1/班2/4号桩堆货双最优、07E 借风同意边界、07F 三潮与幕后 12 分格唯一 [2,3,3]、
#    07G 背面镜像/6:6四窗/无孤格六窗、07H 第4格挡木与 HD01/HD05 轮作）
# 2) 04B 八职 24 项带徒委托 O01–O24（前阶门控、首奖 25×24=600 封顶、零二次首奖、
#    工程参考不叠奖、带徒接手只留 demo_only、零学科证书、O11 价格反转与 O12 押金账）
# 3) 02E 四季接力 SE01–SE12 + 第二年 4 挑战 + 先冬后春草稿保护 + 零全勤奖
# 4) 02F 草野发现 CY01–CY12 + 精确草甸 6 签袋 + 撤销草垫去伪 + 动作暂避 + 三次落选保底 + 读档锁签
# 5) 存档 save-v2 序列化往返 + ChronicleGuildController 四页签 UI 与 0 孤儿节点核查

const BookScript = preload("res://scripts/book.gd")
const SidelinesScript = preload("res://scripts/core/story_sidelines_engine.gd")
const ApprenticeScript = preload("res://scripts/core/apprentice_commissions_engine.gd")
const ExcursionScript = preload("res://scripts/core/seasonal_excursion_engine.gd")
const ChronicleScene = preload("res://ui/chronicle_guild_layer.tscn")

var failures: Array = []

func _check(cond: bool, msg: String):
	if not cond:
		failures.append(msg)
		push_error("FAIL: " + msg)

func _audit_separations(node: Node, tag: String):
	if node is BoxContainer:
		var sep: int = int(node.get_theme_constant("separation"))
		_check(sep >= 16, "%s BoxContainer separation=%d < 16 (%s)" % [tag, sep, node.name])
	for ch in node.get_children():
		_audit_separations(ch, tag)

func _init():
	call_deferred("_run")

func _run():
	var book = BookScript.new()
	book.save_path = "user://test-p4b-chronicle.json"
	book.select("fox")

	# ---------- 1. 07A–07H 长篇支线 ----------
	# 07A
	var a1 := SidelinesScript.record_07a_act1(book, "deer")
	var a2 := SidelinesScript.record_07a_act2(book, "both_sides")
	var a3_partial := SidelinesScript.record_07a_act3_handoff(book, ["normal_letter"], "give_partner")
	var a3_full := SidelinesScript.record_07a_act3_handoff(book, ["normal_letter", "double_receipt", "no_label", "temp_lost", "unconfirmed_arrival"], "hang_both", true)
	var a3_no_unk := SidelinesScript.record_07a_act3_handoff(book, ["normal_letter", "double_receipt", "no_label", "temp_lost", "unconfirmed_arrival"], "hang_both", false)
	_check(a1.ok and a2.ok and not a3_partial.ok and a3_full.ok and a3_full.autonomous, "07A 3 acts & 5-rule autonomous handoff")
	_check(str(a3_no_unk.letter).begins_with("我自己送到了一封。") and not ("不知道给谁" in str(a3_no_unk.letter)), "07A had_unknown_item=false preserves first sentence and changes only last sentence")
	_check(SidelinesScript.get_chapter_progress(book, "07A").done, "07A marked done")

	# 07B
	_check(SidelinesScript.check_07b_h01_evidence(book, "footprints").ok, "07B H01 footprints")
	_check(SidelinesScript.check_07b_h01_evidence(book, "bell").ok, "07B H01 bell")
	_check(SidelinesScript.check_07b_h01_evidence(book, "signboard").ok, "07B H01 signboard")
	var h04_ok := SidelinesScript.verify_h04_schedule(["table_legs", "bell"], ["paper", "work_box"], 0, 0, false)
	var h04_bad_load := SidelinesScript.verify_h04_schedule(["table_legs", "paper"], ["work_box", "bell"], 0, 0, false)
	var h04_wind_fail := SidelinesScript.verify_h04_schedule(["table_legs", "bell"], ["paper", "work_box"], 2, 0, false)
	var h04_wind_adv := SidelinesScript.verify_h04_schedule(["table_legs", "bell"], ["paper", "work_box"], 2, 2, false)
	var h04_wind_relax := SidelinesScript.verify_h04_schedule(["table_legs", "bell"], ["paper", "work_box"], 2, 0, true)
	_check(h04_ok.ok and h04_ok.arr1_str == "15:49" and h04_ok.arr2_str == "15:59", "07B H04 normal 15:49/15:59")
	_check(not h04_bad_load.ok and h04_bad_load.reason == "capacity_exceeded", "07B H04 rejects 6>5 overload")
	_check(not h04_wind_fail.ok and h04_wind_fail.impossible_without_change and h04_wind_fail.arr1_str == "15:51" and h04_wind_fail.arr2_str == "16:01", "07B H04 +2m wind infeasible")
	_check(h04_wind_adv.ok and h04_wind_relax.ok, "07B H04 advance 2m or renegotiate deadlines works")
	var xp_before_07b: int = int(book.profile().adventure.level_xp)
	var h03_step := SidelinesScript.complete_07b_h03(book)
	var h05_step := SidelinesScript.complete_07b_h05(book, "two_sessions")
	var h06_bad := SidelinesScript.complete_07b_h06(book, 2, 2)
	var h06_step := SidelinesScript.complete_07b_h06(book, 2, 1)
	var h06_replay := SidelinesScript.complete_07b_milestones(book, "wall_hang", 2, 1)
	_check(h03_step.ok and int(h03_step.newly_awarded) == 20, "07B H03 grants +20 XP")
	_check(h05_step.ok and int(h05_step.newly_awarded) == 30, "07B H05 grants +30 XP")
	_check(not h06_bad.ok, "07B H06 rejects counting Lark as 2 unique people")
	_check(h06_step.ok and int(h06_step.newly_awarded) == 20 and int(book.profile().adventure.level_xp) == xp_before_07b + 70 and int(book.state.xp) == xp_before_07b + 70, "07B split XP 20+30+20 = 70 synced to save-v2 & legacy")
	_check(h06_replay.ok and int(h06_replay.newly_awarded) == 0 and int(book.profile().adventure.level_xp) == xp_before_07b + 70, "07B replay grants 0 extra XP")

	# 07C
	_check(not SidelinesScript.verify_07c_j04_board(book, 2, "0", true).ok, "07C rejects turning unmeasured Star Sand into 0")
	_check(SidelinesScript.verify_07c_j04_board(book, 2, "unmeasured", true).ok, "07C accepts Star Lake 2 & Star Sand unmeasured")
	_check(not SidelinesScript.verify_07c_j05_catalog(book, "dual_stamp", false).ok, "07C rejects polluting 13 stations with masked sample")
	_check(SidelinesScript.verify_07c_j05_catalog(book, "dual_stamp", true).ok, "07C dual_stamp catalog passes")
	var er := SidelinesScript.verify_07c_erasure_code(book)
	_check(er.ok and er.islands == 13 and er.four_bit_erasure_capacity == 8 and er.five_bit_min_hamming == 2 and er.all_single_column_erasures_unique, "07C 13-island 5-bit even-parity erasure code exact")
	_check("00000" in er.ambiguous_neighbors and "00011" in er.ambiguous_neighbors, "07C unknown-pos 00001 boundary ambiguous between 00000 & 00011")
	var rec_m := SidelinesScript.recover_07c_erased_row("01?10")
	_check(rec_m.ok and rec_m.recovered_bits == "01010" and rec_m.island == "四时原野", "07C recovers single erased column uniquely")

	# 07D
	var d_s1 := SidelinesScript.solve_bench_table([0, 2, 2, 2, 8])
	_check(d_s1.min_total == 8 and d_s1.min_total_pos == [2], "07D shift1 min total = 8 at pos 2")
	_check(d_s1.min_max == 4 and d_s1.min_max_pos == [4], "07D shift1 min max = 4 at pos 4")
	_check(d_s1.min_total_under_max5 == 11 and d_s1.min_total_under_max5_pos == [3], "07D shift1 min total under max<=5 = 11 at pos 3")
	_check(not d_s1.can_all_under_3, "07D proves max<=3 impossible (3+3=6<8)")
	var d_s2 := SidelinesScript.solve_bench_table([0, 8, 8, 8, 8])
	_check(d_s2.min_total == 8 and d_s2.min_total_pos == [8], "07D shift2 min total = 8 at pos 8")
	_check(d_s2.min_max == 4 and d_s2.min_max_pos == [4], "07D shift2 min max = 4 at pos 4")
	_check(d_s2.min_total_under_max5 == 17 and d_s2.min_total_under_max5_pos == [5], "07D shift2 constrained5 = 17 at pos 5")
	var d_fault := SidelinesScript.solve_bench_table([0, 8, 8, 8, 8], 4)
	_check(d_fault.min_max == 5 and d_fault.min_max_pos == [3, 5], "07D fault blocking pos 4 yields dual min-max [3, 5]")
	_check(SidelinesScript.record_07d_decision(book, "constrained_5", 3, 5, "dual_shift_sign").ok, "07D decision recorded")

	# 07E
	for sid_e in ["A08", "A14_15", "B11_14", "B21", "C10", "C21_22"]:
		_check(SidelinesScript.record_07e_scene(book, sid_e, "ok").ok, "07E scene " + sid_e)
	_check(not SidelinesScript.verify_07e_borrowed_wind(book, true, true, "reserve_wind_slot").ok, "07E rejects auto-authorizing whole shift from 1 old slot")
	_check(SidelinesScript.verify_07e_borrowed_wind(book, true, false, "reserve_wind_slot").ok, "07E borrowed wind negotiation accepted")

	# 07F
	_check(not SidelinesScript.verify_07f_fl02_control(book, "A", "D").ok, "07F FL02 rejects confounded A+D pair")
	_check(SidelinesScript.verify_07f_fl02_control(book, "A", "B").ok, "07F FL02 accepts A+B single-variable control")
	_check(SidelinesScript.solve_fl05_tides([3, 3, 2], 1).size() == 0, "07F [3,3,2] lit=1 has 0 solutions")
	_check(SidelinesScript.solve_fl05_tides([3, 3, 2], 0).size() == 1, "07F shroud [3,3,2] lit=0 has 1 unique solution")
	_check(SidelinesScript.solve_fl05_tides([2, 3, 3], 1).size() == 2, "07F borrow plank [2,3,3] lit=1 has 2 solutions")
	_check(SidelinesScript.solve_fl05_tides([3, 2, 2], 0).size() == 0, "07F FL07 Brief B [3,2,2] total 7<8 has 0 solutions")
	var env := SidelinesScript.solve_07f_backstage_envelopes(book)
	_check(env.ok and env.total_partitions == 12 and env.winning_partitions == [[2, 3, 3]] and env.fixed_fish_before_open_wins == 0, "07F backstage proves unique [2,3,3] out of 12 & 0 wins if fish fixed first")
	_check(SidelinesScript.record_07f_fl05_choice(book, "borrow_plank").ok, "07F FL05 saved")
	_check(not bool(SidelinesScript.get_state(book)["07F"].fl07_done), "07F FL05 must NOT auto-complete FL07")
	_check(not bool(SidelinesScript.complete_07f_fl07(book, "brief_a", "glared_t1").ok), "07F FL07 Brief A rejects glare on tide 1")
	_check(bool(SidelinesScript.complete_07f_fl07(book, "brief_a", "no_glare_t1").ok), "07F FL07 Brief A passes when tide 1 unglared")
	_check(not bool(SidelinesScript.complete_07f_fl07(book, "brief_b", "force_3_tides").ok), "07F FL07 Brief B rejects forcing 8 fish into 7 slots")
	var fl07_b := SidelinesScript.complete_07f_fl07(book, "brief_b", "hold_or_4th_tide")
	_check(fl07_b.ok and int(fl07_b.solutions) == 0 and bool(SidelinesScript.get_state(book)["07F"].fl07_done), "07F FL07 Brief B proves 7<8 infeasible and marks fl07_done")

	# 07G & 07H
	var g_res := SidelinesScript.verify_07g_puzzles(book, "lead_line", "try_only")
	_check(g_res.ok and g_res.bz02_solutions == 0 and g_res.bz03_lead_solutions > 0 and g_res.bz05_balanced_unsolvable and g_res.bz06_fixed_solutions > 0 and g_res.bz06_six_window_unsolvable, "07G mirror/4-win/6-win exact geometry")
	_check(SidelinesScript.simulate_hh03_stopper(0).stop_col == 5, "07H stopper removed -> col 5")
	_check(SidelinesScript.simulate_hh03_stopper(3).stop_col == 2 and not SidelinesScript.simulate_hh03_stopper(3).rings_bell, "07H stopper at 3 -> col 2 no ring")
	_check(SidelinesScript.simulate_hh03_stopper(4).rings_bell, "07H stopper at 4 -> col 3 rings bell")
	var h_res := SidelinesScript.record_07h_progress(book, 4, "window_mat")
	_check(h_res.ok and h_res.hd01_solutions == 1 and h_res.hd05_solutions == 0, "07H HD01=1 & HD05=0 verified")

	# ---------- 2. 04B 八职廿四项带徒委托 O01–O24 ----------
	_check(ApprenticeScript.COMMISSIONS.size() == 24, "04B has exact 24 commissions O01-O24")
	var o11_50 := ApprenticeScript.compare_o11_discounts(50)
	var o11_40 := ApprenticeScript.compare_o11_discounts(40)
	_check(o11_50.shop_a == 40 and o11_50.shop_b == 41 and o11_50.winner == "shop_a", "04B O11 at 50: 80% (40) beats -9 (41)")
	_check(o11_40.shop_a == 32 and o11_40.shop_b == 31 and o11_40.winner == "shop_b", "04B O11 at 40 reverses: -9 (31) beats 80% (32)")
	var o12_l := ApprenticeScript.audit_o12_ledger()
	_check(o12_l.cash_after_sale_and_deposit == 33 and o12_l.cash_after_refund == 30 and o12_l.sales_profit == 4 and o12_l.deposit_liability == 3, "04B O12 cash 33/30, profit 4, deposit 3")

	# 前阶门控：未做 O01 不能直接做 O02
	_check(not ApprenticeScript.can_attempt(book, "O02").ok, "04B enforces guided -> independent ordering")
	# 顺序跑通全部 24 项，并在 PR01 带徒测试接手保护 & 复验零二次奖励
	var xp_before_04b: int = int(book.state.xp)
	for pid in ApprenticeScript.PROF_ORDER:
		var works: Array = ApprenticeScript.PROF_SPECIALTIES[pid].works
		for wid in works:
			var meta: Dictionary = ApprenticeScript.COMMISSIONS[wid]
			var good_id := ""
			var bad_id := ""
			for ch in meta.choices:
				if bool(ch.correct):
					good_id = str(ch.id)
				else:
					bad_id = str(ch.id)
			# 错误选项保留证物不发奖
			var fail_r := ApprenticeScript.submit_commission(book, wid, bad_id, false, false)
			_check(not fail_r.ok and fail_r.xp_gained == 0 and not fail_r.grants_academic_cert, "04B bad choice fails cleanly: " + wid)
			# 带徒阶段若导师直接接手 -> demo_only 不计通过
			if wid == "O03":
				var demo_r := ApprenticeScript.submit_commission(book, wid, good_id, true, false)
				_check(not demo_r.ok and bool(demo_r.get("demo_only", false)) and demo_r.xp_gained == 0, "04B mentor takeover records demo_only only")
			var ok_r := ApprenticeScript.submit_commission(book, wid, good_id, false, false)
			_check(ok_r.ok and ok_r.xp_gained == 25 and not ok_r.grants_academic_cert, "04B first pass grants +25 & no academic cert: " + wid)
	_check(int(book.state.xp) == xp_before_04b + 600, "04B 24 commissions total XP cap = 600")
	# 重复提交 O01 必须 0 二次首奖
	var dup_o01 := ApprenticeScript.submit_commission(book, "O01", "brake_5", false, false)
	_check(dup_o01.ok and dup_o01.xp_gained == 0 and int(book.state.xp) == xp_before_04b + 600, "04B replay grants 0 extra XP")

	# ---------- 3. 02E 四季接力 + 跨季保护 + 第二年 ----------
	_check(not ExcursionScript.verify_se07_slots(true, false).ok, "02E SE07 5>4 slots infeasible without consent")
	_check(ExcursionScript.verify_se07_slots(true, true).ok, "02E SE07 works with mutual consent")
	_check(ExcursionScript.verify_se10_rulers(2, 8, 0, 6, false).ok, "02E SE10 2..8 == 0..6 length 6")
	_check(not ExcursionScript.verify_se10_rulers(0, 6, 0, 6, true).ok, "02E SE10 unlabeled unit rejected")
	# 先做冬页 SE10，再补春页 SE01 -> 春页必须自动入草稿保护冬天正在使用的刻度！
	var w_ep := ExcursionScript.complete_season_episode(book, "SE10", "冬尺刻度", true)
	var sp_ep := ExcursionScript.complete_season_episode(book, "SE01", "春折线", true)
	_check(w_ep.ok and not w_ep.saved_as_draft_to_protect_live and w_ep.no_attendance_reward, "02E winter live accepted, no attendance reward")
	_check(sp_ep.ok and sp_ep.saved_as_draft_to_protect_live, "02E out-of-order spring saved as draft to protect live winter board")
	# 草稿必须经接手人复试才可合并；也可放弃草稿保留旧版！
	_check(not bool(ExcursionScript.resolve_season_draft(book, "SE01", true, false).ok), "02E draft merge requires recipient retest")
	var disc_d := ExcursionScript.resolve_season_draft(book, "SE01", false, false)
	_check(disc_d.ok and not disc_d.merged and disc_d.old_live_preserved, "02E discarding draft preserves live winter board")
	var sp2_ep := ExcursionScript.complete_season_episode(book, "SE02", "春复核", true)
	var merge_d := ExcursionScript.resolve_season_draft(book, "SE02", true, true)
	_check(sp2_ep.saved_as_draft_to_protect_live and merge_d.ok and merge_d.merged and not bool(ExcursionScript.get_state(book).seasons_done["SE02"].is_draft_only), "02E draft merges cleanly after recipient retest")
	for y2_id in ExcursionScript.YEAR2_CHALLENGES:
		_check(ExcursionScript.complete_year2_challenge(book, y2_id).ok, "02E Year-2 challenge " + y2_id)

	# ---------- 4. 02F 草野发现 + 精确 6 签草甸袋 + 保底 + 读档锁签 ----------
	_check(ExcursionScript.verify_cy08_chalk_path(-1).possible_starts == [1, 2, 3, 4], "02F CY08 range 1..4")
	_check(ExcursionScript.verify_cy08_chalk_path(2).possible_starts == [3], "02F CY08 moved 2 -> unique start 3")
	_check(not ExcursionScript.verify_cy10_units().same_displacement, "02F CY10 6!=9 sub-units")
	_check(ExcursionScript.verify_cy12_reverse_rope().reversed == [3, 2, 0], "02F CY12 reversed knots [3,2,0]")
	# 未借出草垫时绝不能完成或抽到 CY04
	_check(not ExcursionScript.complete_discovery(book, "CY04").ok, "02F forbids faking CY04 when mat not used")
	# 构造 02F 原文精确 6 签草甸袋：
	# CY01 旧拓片+新条件(1签), CY02 初见(2签), CY03 刚做过动作暂避(0签), CY04 草垫首次真实后果(3签)
	var ex_st := ExcursionScript.get_state(book)
	ex_st.discoveries_done["CY01"] = {"times": 1, "has_new_condition": true}
	ex_st.recent_actions = ["stopper_slot"] # CY03 action_type
	ExcursionScript.set_grass_mat_status(book, true)
	var meadow_bag := ExcursionScript.build_excursion_bag(book, "meadow")
	_check(meadow_bag.total_tickets == 6 and meadow_bag.tickets == ["CY01", "CY02", "CY02", "CY04", "CY04", "CY04"], "02F exact 6-ticket meadow bag: " + str(meadow_bag.tickets))
	# 抽第 4 签应中 CY04 并锁定出门记录，重复抽签不换题！
	var d4 := ExcursionScript.draw_excursion_invite(book, "meadow", 4, false)
	var d_reload := ExcursionScript.draw_excursion_invite(book, "meadow", 1, false)
	_check(d4.ok and d4.drawn == "CY04" and not d4.reload_locked, "02F slot 4 draws CY04")
	_check(d_reload.ok and d_reload.drawn == "CY04" and d_reload.reload_locked, "02F reload keeps locked CY04")
	# 撤销草垫应立刻将 CY04 移出候选并解除无效锁签！
	ExcursionScript.set_grass_mat_status(book, false)
	var bag_after_revoke := ExcursionScript.build_excursion_bag(book, "meadow")
	_check(not bag_after_revoke.candidate_tickets.has("CY04"), "02F revoking mat removes CY04 from bag")
	# 连续 3 次合格未中保底测试：CY01 已有 1 次落选，再抽 CY02 两次后 CY01 达到 3 次落选 -> 下次必中 CY01！
	for _i in 2:
		var dc := ExcursionScript.draw_excursion_invite(book, "meadow", 2, false) # 抽 CY02
		_check(dc.drawn == "CY02", "02F draws CY02 cleanly")
		ex_st.active_outing = {} # 模拟该次结束后继续抽签（不计为已完成以保持两候选同在）
	var d_pity := ExcursionScript.draw_excursion_invite(book, "meadow", 2, false) # 即使指槽 2 也应触发 CY01 保底！
	_check(d_pity.ok and d_pity.via_pity and d_pity.drawn == "CY01", "02F 3-miss pity forces CY01 before CY02")
	# 02F 规则：复看旧现场（substantive_action=false）绝不增加 valid_outings！
	var vo_before: int = int(ExcursionScript.get_state(book).valid_outings)
	var rep_cy := ExcursionScript.complete_discovery(book, "CY01", false)
	_check(rep_cy.ok and int(rep_cy.valid_outings) == vo_before, "02F replay (substantive_action=false) does NOT increment valid_outings")
	var sub_cy := ExcursionScript.complete_discovery(book, "CY02", true)
	_check(sub_cy.ok and int(sub_cy.valid_outings) == vo_before + 1, "02F substantive discovery increments valid_outings by 1")

	# ---------- 5. save-v2 备份往返 & ChronicleGuildController UI 核查 ----------
	var backup_json: String = book.export_backup_json()
	var book2 = BookScript.new()
	var imp := book2.import_backup_json(backup_json)
	_check(imp.ok, "save-v2 backup import preserves Phase 4B state")
	_check(SidelinesScript.get_chapter_progress(book2, "07A").done, "07A persisted across SHA-256 backup")
	_check(ApprenticeScript.get_summary(book2).completed_count == 24, "04B 24 commissions persisted across SHA-256 backup")
	_check(ExcursionScript.get_state(book2).year2_done.size() == 4, "02E Year-2 persisted across SHA-256 backup")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ui = ChronicleScene.instantiate()
	root.add_child(ui)
	ui.open_panel(book2, 0)
	for t in 4:
		ui.switch_tab(t)
		_audit_separations(ui, "ChronicleGuild Tab %d" % t)
	_check(ui.find_children("*", "SubViewport", true, false).is_empty(), "ChronicleGuildController uses 0 SubViewports")
	ui.close_panel()
	root.remove_child(ui)
	ui.free()
	await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before, "ChronicleGuildController leaves 0 orphan nodes (%d -> %d)" % [orphans_before, orphans_after])

	if failures.is_empty():
		print("PASS p4b_chronicle_guild (07A-H + 04B O01-24 + 02E/F + save-v2 + UI 0 orphans)")
		quit(0)
	else:
		print("FAIL p4b_chronicle_guild: %d failure(s)" % failures.size())
		quit(1)
