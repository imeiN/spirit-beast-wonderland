extends SceneTree
# 验收 P2 第三卷《星锚合奏》（Vol.3）完整里程碑：
# 1. PackLoader vol3 分卷挂载与异步预加载预算校验
# 2. Vol.3 六章连续剧情链 WJ13–WJ18（A02/D06 记忆回响 + VOL1/VOL2/VOL3 三卷切换 + VOL3_COMPLETE）
# 3. WE04 共创节对偶上界反证台（OM04：3x+2y≤14 且 5x+3y≤22 ⇒ 8x+5y≤36，37 人必无解）
# 4. EP03 蓄露灵麂（EC10）单变量湿度对照 UI 切换与和平缔约
# 5. RD05 雾林回音迷径（MP05 有障路径 35−18=17 + EP03 三杯等差 14 无解 vs 12=[2,4,6] + 总枢纽）
# 6. BG05 苍苔鹿灵（零灵兽兜底 + 阶段三联动 WE04）与 BG06 玄晶巨穿山甲（动态连携小队）
# 7. 全 12 项双职筹码工坊 CX01–CX12（含 CX09–CX12 最优解与 CX11/CX12 多解帕累托前沿）
# 8. RD06 晶簇磁极暗窟（EP06 十槽三态抽屉界 3²=9<10 vs 3³=27 + OM05 弹性星潮 1≤e≤4）
# 9. 288 份隔离盲测库（24 大核心能力簇 × 12 份，288 个唯一 variant_root）

const CampaignScript = preload("res://scripts/core/story_campaign_engine.gd")
const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")
const WorkbenchScript = preload("res://scripts/ui/workbench_controller.gd")
const ProfScript = preload("res://scripts/core/profession_engine.gd")
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://p2-vol3-expansion-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. PackLoader vol3 分卷挂载与预加载预算检查
	var m_res: Dictionary = scene.pack_loader.mount_volume_pack("vol3")
	assert(bool(m_res.ok), "vol3 分卷资源应全部可达")
	var p_res: Dictionary = scene.pack_loader.preload_scene_async([
		"res://data/part2_vol3_story.json",
		"res://data/sanctuary_rd05.json",
		"res://data/sanctuary_rd06.json"
	])
	assert(bool(p_res.ok) and scene.pack_loader.is_within_transition_budget())

	# 2. Vol.3 剧场加载 + A02/D06 记忆回响 + 三卷切换
	scene.book.set_memory_choice("A02", "upper_ladder")
	scene.book.set_memory_choice("D06", "elastic_plan")
	scene.book.state.flags["G06_done"] = true
	var camp := CampaignScript.new()
	assert(camp.load_volume("VOL3"))
	assert(camp.chapters.size() == 6)
	var lines_wj13: Array = camp.get_dialogue_lines(scene.book, camp.chapters[0])
	assert(lines_wj13.any(func(s): return "记忆回响 · A02" in str(s)), "WJ13 应注入 A02 记忆回响")
	var lines_wj18: Array = camp.get_dialogue_lines(scene.book, camp.chapters[5])
	assert(lines_wj18.any(func(s): return "记忆回响 · D06" in str(s)), "WJ18 应注入 D06 记忆回响")

	scene.open_campaign_vol1("VOL1")
	assert(scene.campaign_layer.engine.volume_id == "VOL1")
	scene.campaign_layer.switch_volume("VOL2")
	assert(scene.campaign_layer.engine.volume_id == "VOL2")
	scene.campaign_layer.switch_volume("VOL3")
	assert(scene.campaign_layer.engine.volume_id == "VOL3")
	scene.campaign_layer.close_campaign()

	# 3. WE04 对偶上界（3x+2y<=14, 5x+3y<=22 => 8x+5y<=36）+ WJ13 签收
	var opt_dual: Dictionary = WorkbenchScript.evaluate_we04_dual(2, 4)
	assert(bool(opt_dual.feasible) and int(opt_dual.guests) == 36 and bool(opt_dual.is_optimal))
	var bad_dual: Dictionary = WorkbenchScript.evaluate_we04_dual(3, 3)
	assert(not bool(bad_dual.feasible))

	scene._on_vertical_slice_requested("WE04")
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE04_DUAL")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("U1")
	scene.workbench_layer.toggle_card("UD1")
	assert(not bool(scene.workbench_layer.submit_formal().passed), "干扰卡 UD1 必须被拒绝")
	scene.workbench_layer.toggle_card("UD1")
	scene.workbench_layer.toggle_card("U2")
	var ok_we04: Dictionary = scene.workbench_layer.submit_formal()
	assert(bool(ok_we04.passed))
	assert(str(scene.book.profile().adventure.quest_states.get("WE04", "")) == "completed")
	assert(bool(camp.claim_chapter(scene.book, "WJ13").ok))

	# 4. EP03 蓄露灵麂（EC10）单变量湿度对照 + WJ14 签收
	scene._on_vertical_slice_requested("EP03")
	assert(scene.ecology_observe_layer.visible and scene.ecology_observe_layer.active_species_id == "EC10")
	var eco = scene.ecology_observe_layer.engine
	eco.observe_trace("D1")
	eco.observe_trace("D2")
	var conf3: Dictionary = eco.run_controlled_experiment(scene.ecology_observe_layer.setup_a, scene.ecology_observe_layer.setup_b)
	assert(not bool(conf3.ok) and str(conf3.reason) == "multi_variable_confound")
	scene.ecology_observe_layer.setup_b.light = "dim" # 固定苔藓台 + 阴凉，仅对比微湿 vs 干燥
	var ok_ep03: Dictionary = eco.run_controlled_experiment(scene.ecology_observe_layer.setup_a, scene.ecology_observe_layer.setup_b)
	assert(bool(ok_ep03.ok))
	assert(not bool(eco.verify_hypothesis("H_DRY_OK", scene.book).ok))
	assert(bool(eco.verify_hypothesis("H_HUMIDITY_CONTROLLED", scene.book).ok))
	scene.ecology_observe_layer._on_close()
	assert("PACT_EC10" in scene.book.profile().adventure.badges)
	assert(bool(camp.claim_chapter(scene.book, "WJ14").ok))

	# 5. RD05 雾林回音迷径（MP05 17 路径 + EP03 等差配露）+ WJ15 签收
	assert(SanctuaryScript.count_grid_paths_blocked(4, 3, []) == 35)
	assert(SanctuaryScript.count_grid_paths_blocked(4, 3, [[2, 1]]) == 17)
	scene.enter_sanctuary_slice("RD05")
	var s5 = scene.sanctuary_ctrl
	assert(s5.sanctuary_id == "RD05" and s5.rooms_by_id.size() == 3)
	assert(not bool(s5.solve_rd05_paths(35).ok))
	assert(bool(s5.solve_rd05_paths(17).ok))
	assert(s5.move_via_edge("RD05_R02"))
	var d14: Dictionary = s5.solve_rd05_dew(14)
	assert(not bool(d14.ok) and int(d14.mod3) == 2)
	var d12: Dictionary = s5.solve_rd05_dew(12)
	assert(bool(d12.ok) and d12.cups == [2, 4, 6])
	assert(s5.move_via_edge("RD05_R03"))
	assert(bool(s5.activate_rd05_hub().ok))
	scene.sanctuary_panel_layer.anchor_completed.emit("RD05")
	assert("RD05_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()
	assert(bool(camp.claim_chapter(scene.book, "WJ15").ok))

	# 6. BG05 苍苔鹿灵（零灵兽兜底 + 阶段三联动 WE04）+ WJ16 签收
	scene.book.set_active_squad([])
	scene.enter_boss_board_slice("BG05")
	var bg5 = scene.board_battle
	assert(str(bg5.config.battle_id) == "BG05_MOSS_DEER")
	bg5.player_cell = Vector2i(2, 2)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg5.player_cell = Vector2i(1, 1)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg5.player_cell = Vector2i(0, 0)
	scene.boss_board_layer.trigger_active_combo()
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE04_DUAL")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("U1")
	scene.workbench_layer.toggle_card("U2")
	var wb5: Dictionary = scene.workbench_layer.submit_formal()
	assert(bool(wb5.passed) and "BG05_CLEARED" in scene.book.profile().adventure.badges)
	assert(bool(camp.claim_chapter(scene.book, "WJ16").ok))

	# BG06 玄晶巨穿山甲动态已缔约小队连携检验
	scene.enter_boss_board_slice("BG06")
	assert(str(scene.board_battle.config.battle_id) == "BG06_MAGNET_PANGOLIN")
	for req_m in scene.board_battle.current_stage().combo_triggers[0].squad_req:
		scene.book.record_pact(str(req_m), {"stage": "grown", "branch": "A", "coops": 1})
	scene.boss_board_layer._equip_stage_combo_squad()
	var bg6_hit: Dictionary = scene.boss_board_layer.trigger_active_combo()
	assert(bool(bg6_hit.ok) and str(bg6_hit.via) == "squad_combo")
	scene.boss_board_layer._on_exit_pressed()

	# 7. 全 12 项双职筹码旗舰工程 CX01–CX12 验证 + CX09 签收 WJ17
	assert(ProfScript.FLAGSHIP_PROJECTS.size() == 12, "十二项双职旗舰工程应全部就位")
	assert(not bool(ProfScript.evaluate_project("CX09", 3, 2).ok)) # 26 < 28
	assert(bool(ProfScript.evaluate_project("CX09", 2, 4).ok)) # 44/44 筹，最优 28
	assert(bool(ProfScript.evaluate_project("CX10", 3, 3).ok)) # 39/39 筹，最优 24
	assert(bool(ProfScript.evaluate_project("CX11", 3, 4).ok) and bool(ProfScript.evaluate_project("CX11", 4, 2).ok)) # 多解共存 20
	assert(bool(ProfScript.evaluate_project("CX12", 2, 5).ok) and bool(ProfScript.evaluate_project("CX12", 4, 2).ok)) # 多解共存 32

	scene._on_vertical_slice_requested("CX09")
	assert(scene.profession_workshop_layer.visible and scene.profession_workshop_layer.active_project_id == "CX09")
	scene.profession_workshop_layer.qty_x = 2
	scene.profession_workshop_layer.qty_y = 4
	var cx9_res: Dictionary = scene.profession_workshop_layer.submit_project()
	assert(bool(cx9_res.ok) and "CX09_DONE" in scene.book.profile().adventure.badges)
	scene.profession_workshop_layer.close_workshop()
	assert(bool(camp.claim_chapter(scene.book, "WJ17").ok))

	# 8. RD06 晶簇磁极暗窟（10 槽抽屉界 + 弹性星潮 1<=e<=4）+ WJ18 自动签收 VOL3_COMPLETE
	scene.enter_sanctuary_slice("RD06")
	var s6 = scene.sanctuary_ctrl
	assert(s6.sanctuary_id == "RD06" and s6.rooms_by_id.size() == 3)
	var pg2: Dictionary = s6.solve_rd06_pigeonhole(2)
	assert(not bool(pg2.ok) and int(pg2.capacity) == 9 and bool(pg2.pigeonhole_blocked))
	var pg3: Dictionary = s6.solve_rd06_pigeonhole(3)
	assert(bool(pg3.ok) and int(pg3.capacity) == 27)
	assert(s6.move_via_edge("RD06_R02"))
	assert(not bool(SanctuaryScript.evaluate_elastic_tide(0).valid))
	assert(not bool(s6.solve_rd06_elastic(5).ok)) # 12/17 < 3/4
	for valid_e in [1, 2, 3, 4]:
		assert(bool(SanctuaryScript.evaluate_elastic_tide(valid_e).valid))
	assert(bool(s6.solve_rd06_elastic(4).ok))
	assert(s6.move_via_edge("RD06_R03"))
	assert(bool(s6.activate_rd06_hub().ok))
	scene.sanctuary_panel_layer.anchor_completed.emit("RD06")
	assert("RD06_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()

	scene.open_campaign_vol1("VOL3")
	assert("VOL3_COMPLETE" in scene.book.profile().adventure.badges, "打开 Vol.3 剧场应自动签收 WJ18 并授予 VOL3_COMPLETE")
	scene.campaign_layer.close_campaign()

	# 9. 288 份隔离盲测库（24 大核心能力簇 × 12 份，全部唯一 variant_root）
	var bank := AssessmentBankScript.new()
	assert(bank.items.size() >= 288, "P1–P6 隔离盲测库应至少 288 份，实得 %d" % bank.items.size())
	assert(bank.by_cluster.size() >= 24, "应覆盖至少 24 大能力簇，实得 %d" % bank.by_cluster.size())
	var seen_roots: Dictionary = {}
	for it in bank.items:
		assert(str(it.exposure_scope) == "blind_reserved")
		var vr: String = str(it.variant_root)
		assert(not seen_roots.has(vr), "重复 variant_root: " + vr)
		seen_roots[vr] = true
	for cid in ["MATH_GEOM_SHAPE", "MATH_SEQUENCE_PATTERN", "SCI_ECOLOGY_CHAIN", "LOG_DEDUCTION", "MATH_MEASUREMENT", "MATH_MUL_DIV", "CN_SENTENCE_LOGIC", "EN_GRAMMAR_FRAME"]:
		assert(bank.by_cluster.has(cid) and bank.by_cluster[cid].size() == 12)

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS P2 Vol.3 expansion: WJ13-18 + A02/D06 echo, WE04 dual<=36, EP03, RD05/RD06, BG05/BG06, CX01-12 all 12, 288 blind items")
	quit()
