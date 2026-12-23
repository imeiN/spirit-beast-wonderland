extends SceneTree
# 第四阶段 A 全量回归测试：
# 05C 旧风井九室图论 (10步/12步 BFS + 实走10步 + Z08三段风量袋/反证) +
# 04A 家园 6×5 屋子通路 BFS + 第一场集市(36/32/8/38 & 退1盒27/9/6) + 12筹公共灯具(11/11/13无解) +
# 03D 五伙伴双线防同录 + 03E 五分歧短戏与隔工位实物交接 + save-v2 往返 + 零节点泄漏。

const Book = preload("res://scripts/book.gd")
const Well = preload("res://scripts/core/wind_well_engine.gd")
const Home = preload("res://scripts/core/homestead_ledger_engine.gd")
const Comp = preload("res://scripts/core/companion_growth_engine.gd")
const PanelScene = preload("res://ui/homestead_well_layer.tscn")

func _check(cond: bool, msg: String):
	if not cond:
		push_error("FAIL p4a_well_homestead_companions: " + msg)
		quit(1)

func _audit_separations(node: Node, tag: String):
	if node is BoxContainer:
		var sep: int = int(node.get_theme_constant("separation"))
		_check(sep >= 16, "%s BoxContainer separation=%d < 16 (%s)" % [tag, sep, node.name])
	elif node is GridContainer:
		var hs: int = int(node.get_theme_constant("h_separation"))
		var vs: int = int(node.get_theme_constant("v_separation"))
		_check(hs >= 16 and vs >= 16, "%s GridContainer sep=(%d,%d) < 16 (%s)" % [tag, hs, vs, node.name])
	for ch in node.get_children():
		_audit_separations(ch, tag)

func _init():
	call_deferred("_run")

func _run():
	var orphans_before: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var b = Book.new()
	b.save_path = "user://test-p4a-depth.json"
	b.select("fox")

	# ========== 1. 05C 旧风井与吞风匣（精确 10 步 / 12 步 BFS + 实走 + 三段首领） ==========
	var bfs_open: Dictionary = Well.solve_min_steps(true)
	var bfs_closed: Dictionary = Well.solve_min_steps(false)
	_check(bool(bfs_open.ok) and int(bfs_open.min_steps) == 10, "Slides open min steps must be 10, got %d" % int(bfs_open.min_steps))
	_check(bool(bfs_closed.ok) and int(bfs_closed.min_steps) == 12, "Slides closed min steps must be 12, got %d" % int(bfs_closed.min_steps))

	# 按 05C 原文 10 步路线实走并逐室完成机关：Z01->Z02->Z05->Z07->Z04->Z01->Z03->Z06->Z09->Z04->Z08
	Well.reset_run(b, true)
	# 双风印未齐前绝不允许直接结算 Z08 最终改造或选装装置
	_check(not bool(Well.check_stage3_resolution(b, "restore_blades", false).ok), "Cannot resolve Z08 stage 3 before collecting both seals")
	_check(not bool(Well.choose_windmill_device(b, "emergency_bag").ok), "Cannot choose windmill device before Z08 clear")
	# 确认各室正确选项分布多样（非全 0），且选错必返回失败
	_check(int(Well.ROOMS["Z02"].correct) == 1 and int(Well.ROOMS["Z05"].correct) == 1, "05C room correct indices must vary (not all 0)")
	_check(bool(Well.attempt_room_action(b, "Z01", int(Well.ROOMS["Z01"].correct)).ok), "Z01 action")
	_check(bool(Well.move_to_room(b, "Z02").ok), "Z01->Z02")
	_check(not bool(Well.attempt_room_action(b, "Z02", 0).ok), "Z02 wrong option must fail")
	_check(bool(Well.attempt_room_action(b, "Z02", int(Well.ROOMS["Z02"].correct)).ok), "Z02 shadow plate")
	_check(bool(Well.move_to_room(b, "Z05").ok) and not bool(Well.attempt_room_action(b, "Z05", 0).ok) and bool(Well.attempt_room_action(b, "Z05", int(Well.ROOMS["Z05"].correct)).ok), "Z05 water line 2+2+3=7")
	_check(bool(Well.move_to_room(b, "Z07").ok) and bool(Well.attempt_room_action(b, "Z07", int(Well.ROOMS["Z07"].correct)).ok), "Z07 west seal")
	_check(bool(Well.move_to_room(b, "Z04").ok), "Z07->Z04 west slide")
	# 进入 Z04 后未亲手放下南梯前绝不可自动解锁通往 Z01 的南梯！
	_check(not bool(Well.move_to_room(b, "Z01").ok), "Z04->Z01 must remain locked until player lowers south ladder")
	_check(bool(Well.attempt_room_action(b, "Z04", int(Well.ROOMS["Z04"].correct)).ok), "Z04 player action lowers south ladder")
	_check(bool(Well.move_to_room(b, "Z01").ok), "Z04->Z01 via south ladder after lowering")
	_check(bool(Well.move_to_room(b, "Z03").ok) and bool(Well.attempt_room_action(b, "Z03", int(Well.ROOMS["Z03"].correct)).ok), "Z03 east test gear (1 idler)")
	_check(bool(Well.move_to_room(b, "Z06").ok) and bool(Well.attempt_room_action(b, "Z06", int(Well.ROOMS["Z06"].correct)).ok), "Z06 empty cart trip strip")
	_check(bool(Well.move_to_room(b, "Z09").ok) and bool(Well.attempt_room_action(b, "Z09", int(Well.ROOMS["Z09"].correct)).ok), "Z09 east seal slots 2&4")
	_check(bool(Well.move_to_room(b, "Z04").ok), "Z09->Z04 east slide")
	var enter_boss: Dictionary = Well.move_to_room(b, "Z08")
	_check(bool(enter_boss.ok) and int(enter_boss.steps) == 10, "Full 10-step walk reaches Z08 in exact 10 steps")

	# Z08 首领三段精确核验
	_check(bool(Well.check_boss_stage1("circle_then_guard").ok) and bool(Well.check_boss_stage1("guard_then_square").ok), "Boss stage 1 both valid plans pass")
	var s2_ok: Dictionary = Well.verify_wind_bag_schedule([5, 2, 4], [3, 4, 3], [2, 0, 0])
	_check(bool(s2_ok.ok) and int(s2_ok.trace[2].vent) == 1, "Stage 2 [2,0,0] passes with beat3 vent=1")
	_check(not bool(Well.verify_wind_bag_schedule([5, 2, 4], [3, 4, 3], [1, 0, 0]).ok), "Stage 2 storing only 1 fails beat 2")
	_check(not bool(Well.verify_wind_bag_schedule([5, 2, 4], [3, 4, 3], [2, 0, 1]).ok), "Stage 2 non-empty bag at end fails")
	var s3_imp: Dictionary = Well.verify_wind_bag_schedule([4, 2, 5], [3, 4, 3], [1, 0, 0])
	_check(not bool(s3_imp.ok) and bool(s3_imp.impossible_prefix), "Stage 3 [4,2,5] vs [3,4,3] must prove impossible prefix (6<7)")
	_check(not bool(Well.check_stage3_resolution(b, "defer_station2", false).ok), "Cannot overwrite Station 2 without resident consent")
	_check(bool(Well.check_stage3_resolution(b, "defer_station2", true).ok), "With resident consent, [3,3,4] succeeds")
	var dev: Dictionary = Well.choose_windmill_device(b, "emergency_bag")
	_check(bool(dev.ok) and not bool(dev.stacks_with_other), "Device chosen cleanly without stacking")

	# ========== 2. 04A 家园 6×5 屋子通路 + 四本账 + 集市试算 + 12 筹公共灯具 ==========
	var blocked_chk: Dictionary = Home.check_room_reachability(Home.DEFAULT_BLOCKING_CRATES)
	_check(not bool(blocked_chk.all_reachable) and "甲3" in blocked_chk.unreachable_labels, "乙4+甲4+甲2 crates must disconnect 甲3")
	var saved_live_bad: Dictionary = Home.save_layout(b, "normal", Home.DEFAULT_BLOCKING_CRATES, false)
	_check(not bool(saved_live_bad.ok) and not bool(saved_live_bad.replaced_live_room), "Blocked layout cannot replace live room")
	var saved_model: Dictionary = Home.save_layout(b, "normal", Home.DEFAULT_BLOCKING_CRATES, true)
	_check(bool(saved_model.ok) and bool(saved_model.saved_as_model_only), "Blocked layout allowed as model-only")
	# 只挪走甲4 (3,0) -> 立刻恢复全畅通！
	var cleared_crates := [Vector2i(3, 1), Vector2i(1, 0)]
	var ok_chk: Dictionary = Home.check_room_reachability(cleared_crates)
	_check(bool(ok_chk.all_reachable), "Removing only 甲4 must restore reachability to 甲3/戊3/戊2")

	var led: Dictionary = Home.summarize_four_ledgers(b)
	_check(not bool(led.cross_transfer_allowed) and int(led.chapter1_mainline_budget.mainline_surplus) == 78 and int(led.chapter1_mainline_budget.motifs_at_5_each) == 5, "Four ledgers & Ch1 math exact (318-240=78, 28/5=5r3)")

	var mk0: Dictionary = Home.simulate_first_market(0, false)
	_check(int(mk0.cashbox_with_deposit) == 36 and int(mk0.cash_after_refund) == 32 and int(mk0.inventory_cost) == 6 and int(mk0.profit) == 8 and int(mk0.total_equity) == 38, "First market exact: 36/32/6/8/38")
	var mk1: Dictionary = Home.simulate_first_market(1, false)
	_check(int(mk1.cash_after_refund) == 27 and int(mk1.inventory_cost) == 9 and int(mk1.profit) == 6 and int(mk1.total_equity) == 36, "Return 1 intact box exact: 27/9/6/36")
	_check(bool(Home.simulate_first_market(1, true).requires_new_condition), "Damaged return requires new condition")

	var pub_a: Dictionary = Home.evaluate_public_lighting(2, 1, 0, 12)
	var pub_b: Dictionary = Home.evaluate_public_lighting(3, 0, 1, 12)
	var pub_both: Dictionary = Home.evaluate_public_lighting(2, 1, 1, 12)
	_check(bool(pub_a.ok) and int(pub_a.cost) == 11 and bool(pub_a.satisfies_order1) and not bool(pub_a.satisfies_order2), "Plan A = 11 chips, order1 only")
	_check(bool(pub_b.ok) and int(pub_b.cost) == 11 and bool(pub_b.satisfies_order2) and not bool(pub_b.satisfies_order1), "Plan B = 11 chips, order2 only")
	_check(not bool(pub_both.ok) and int(pub_both.cost) == 13 and not bool(pub_both.can_top_up_with_acorns), "Both = 13 > 12 impossible, cannot top up with acorns")

	# ========== 3. 03D 五伙伴双线成长 + 03E 五分歧短戏与隔工位实物交接 ==========
	_check(Comp.COMPANIONS.size() == 5 and Comp.WISH_STORIES.size() == 5 and Comp.CROSS_HANDOFFS.size() == 5, "03D/03E 5 companions + 5 stories + 5 handoffs")
	_check("I06" in str(Comp.get_companion("sprout").visitor_pair), "03D sprout must include I06 小括 visitor pair")
	var c1: Dictionary = Comp.complete_work_route(b, "firefly", "scout", "TRIAL_F1")
	_check(bool(c1.ok) and not bool(c1.grants_extra_xp), "Firefly scout learned with 0 extra XP")
	_check(str(Comp.ensure_route_rec(b, "firefly").appearance) == "base", "03D learning 1 route must preserve base appearance (never force bond look)")
	var c_dup: Dictionary = Comp.complete_work_route(b, "firefly", "station", "TRIAL_F1")
	_check(not bool(c_dup.ok) and str(c_dup.reason) == "duplicate_trial_not_allowed", "Same trial cannot certify both routes")
	var c2: Dictionary = Comp.complete_work_route(b, "firefly", "station", "TRIAL_F2")
	_check(bool(c2.ok) and c2.learned.size() == 2, "Distinct trial unlocks 2nd route")
	_check(bool(Comp.unlock_bond_appearance(b, "firefly").ok), "03D unlock_bond_appearance works")
	Comp.set_switch_rule_and_prefs(b, "firefly", "scout", "bond", true, "先测亮暗再决定去留")
	_check(str(Comp.ensure_route_rec(b, "firefly").appearance) == "bond" and str(Comp.ensure_route_rec(b, "firefly").switch_rule) != "", "03D free appearance toggle + switch rule saved")

	var w1: Dictionary = Comp.resolve_wish_story(b, "LY02", "public_rack")
	_check(bool(w1.ok) and not bool(w1.grants_loyalty_score), "Public rack fallback works with zero loyalty score")
	var wf: Dictionary = Comp.forget_wish_memory(b, "LY02")
	_check(bool(wf.ok) and bool(wf.routes_preserved), "Forgetting wish memory preserves learned routes")
	_check(not bool(Comp.complete_cross_handoff(b, "HO01", true, false).ok), "Handoff requires both consent and actual receipt")
	var ho: Dictionary = Comp.complete_cross_handoff(b, "HO01", true, true)
	_check(bool(ho.ok) and int(ho.max_simultaneous_active_companions) == 1, "Cross-companion handoff keeps max 1 simultaneous companion")

	# ========== 4. UI 四页签 + save-v2 SHA-256 备份往返 + 零节点泄漏 ==========
	var ui = PanelScene.instantiate()
	root.add_child(ui)
	for tab_i in 4:
		ui.open_panel(b, tab_i)
		await process_frame
		_audit_separations(ui, "HomesteadWell Tab %d" % tab_i)
	ui.close_panel()
	ui.queue_free()
	await process_frame
	await process_frame

	_check(b.save(), "save-v2 with phase4_depth must save cleanly")
	var bak: String = b.export_backup_json()
	var b2 = Book.new()
	var imp: Dictionary = b2.import_backup_json(bak)
	_check(bool(imp.ok) and str(b2.profile().phase4_depth.wind_well.chosen_device) == "emergency_bag", "Backup preserves wind_well device")
	_check(b2.profile().phase4_depth.companions_03de.handoffs.has("HO01"), "Backup preserves 03E handoffs")

	var orphans_after: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphans_after == orphans_before, "Orphan node leak detected: %d -> %d" % [orphans_before, orphans_after])

	print("PASS p4a_well_homestead_companions: 05C(10/12 BFS+10step+Z08), 04A(6x5+36/32/8+12chip), 03D/E(5x2+LY01-05+HO01-05), orphans=%d->%d" % [orphans_before, orphans_after])
	quit(0)
