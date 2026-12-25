extends SceneTree
# 验收 P2 第二卷《镜海回声》（Vol.2）完整里程碑：
# 1. PackLoader vol2 分卷挂载与异步预加载预算校验
# 2. Vol.2 六章连续剧情链 WJ07–WJ12（B22/C20 记忆回响 + VOL1/VOL2 卷册切换 + 全六章签收 VOL2_COMPLETE）
# 3. WE03 SECDED d=4 vs d=3 反例证明工作台
# 4. EP02 盐晶晶背螺单变量对照 UI 切换与和平缔约
# 5. RD03 镜海折光棱镜塔（九珠 3-3-3 两称 + SECDED d=4 + 总枢纽）
# 6. BG03 折光水母（零灵兽兜底 + 阶段三联动 WE03）与 BG04 冰晶重甲龟（动态小队连携）
# 7. CX05–CX08 四项双职筹码整数规划最优解（含 CX06 反贪心整数最优 (1,6)=23）
# 8. RD04 冰晶棋盘地宫（MP04 8黑6白无解 vs 7黑7白可解 + OM07 4×4 蛇形哈密顿闭环 16 格）
# 9. 192 份隔离盲测库（16 大核心能力簇 × 12 份，192 个唯一 variant_root）

const CampaignScript = preload("res://scripts/core/story_campaign_engine.gd")
const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")
const WorkbenchScript = preload("res://scripts/ui/workbench_controller.gd")
const ProfScript = preload("res://scripts/core/profession_engine.gd")
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://p2-vol2-expansion-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. PackLoader vol2 分卷挂载与预加载预算检查
	var m_res: Dictionary = scene.pack_loader.mount_volume_pack("vol2")
	assert(bool(m_res.ok), "vol2 分卷资源应全部可达")
	var p_res: Dictionary = scene.pack_loader.preload_scene_async([
		"res://data/part2_vol2_story.json",
		"res://data/sanctuary_rd03.json",
		"res://data/sanctuary_rd04.json"
	])
	assert(bool(p_res.ok) and scene.pack_loader.is_within_transition_budget())

	# 2. Vol.2 剧场加载 + B22/C20 记忆回响 + 卷册切换
	scene.book.set_memory_choice("B22", "zoned_clocks")
	scene.book.set_memory_choice("C20", "wait_quiet")
	scene.book.state.flags["G06_done"] = true
	var camp := CampaignScript.new()
	assert(camp.load_volume("VOL2"))
	assert(camp.chapters.size() == 6)
	var lines_wj07: Array = camp.get_dialogue_lines(scene.book, camp.chapters[0])
	assert(lines_wj07.any(func(s): return "记忆回响 · B22" in str(s)), "WJ07 应注入 B22 记忆回响")
	var lines_wj12: Array = camp.get_dialogue_lines(scene.book, camp.chapters[5])
	assert(lines_wj12.any(func(s): return "记忆回响 · C20" in str(s)), "WJ12 应注入 C20 记忆回响")

	scene.open_campaign_vol1("VOL1")
	assert(scene.campaign_layer.engine.volume_id == "VOL1")
	scene.campaign_layer.switch_volume("VOL2")
	assert(scene.campaign_layer.engine.volume_id == "VOL2")
	scene.campaign_layer.close_campaign()

	# 3. WE03 SECDED d=4 vs d=3 反证台 + WJ07 签收
	var d3: Dictionary = WorkbenchScript.evaluate_secded_distance(3)
	var d4: Dictionary = WorkbenchScript.evaluate_secded_distance(4)
	assert(bool(d3.correct_1) and not bool(d3.detect_2_without_miscorrect) and not bool(d3.is_secded))
	assert(bool(d4.correct_1) and bool(d4.detect_2_without_miscorrect) and bool(d4.is_secded))

	scene._on_vertical_slice_requested("WE03")
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE03_SECDED")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("S1")
	scene.workbench_layer.toggle_card("SD1")
	var bad_we03: Dictionary = scene.workbench_layer.submit_formal()
	assert(not bool(bad_we03.passed), "干扰卡 SD1 必须被拒绝")
	scene.workbench_layer.toggle_card("SD1")
	scene.workbench_layer.toggle_card("S2")
	var ok_we03: Dictionary = scene.workbench_layer.submit_formal()
	assert(bool(ok_we03.passed))
	assert(str(scene.book.profile().adventure.quest_states.get("WE03", "")) == "completed")
	assert(bool(camp.claim_chapter(scene.book, "WJ07").ok))

	# 4. EP02 盐晶晶背螺生态观察 UI + WJ08 签收
	scene._on_vertical_slice_requested("EP02")
	assert(scene.ecology_observe_layer.visible and scene.ecology_observe_layer.active_species_id == "EC34")
	var eco = scene.ecology_observe_layer.engine
	eco.observe_trace("S1")
	eco.observe_trace("S2")
	var conf: Dictionary = eco.run_controlled_experiment(scene.ecology_observe_layer.setup_a, scene.ecology_observe_layer.setup_b)
	assert(not bool(conf.ok) and str(conf.reason) == "multi_variable_confound", "初始双变量混淆应被检出")
	scene.ecology_observe_layer.setup_b.color = "salt" # 固定盐晶石与微湿，只对比强光 vs 阴凉
	var good_ep02: Dictionary = eco.run_controlled_experiment(scene.ecology_observe_layer.setup_a, scene.ecology_observe_layer.setup_b)
	assert(bool(good_ep02.ok))
	assert(not bool(eco.verify_hypothesis("H_ANY_ROCK", scene.book).ok))
	assert(bool(eco.verify_hypothesis("H_LIGHT_WITH_SALT", scene.book).ok))
	scene.ecology_observe_layer._on_close()
	assert("PACT_EC34" in scene.book.profile().adventure.badges)
	assert(bool(camp.claim_chapter(scene.book, "WJ08").ok))

	# 5. RD03 镜海折光棱镜塔（九珠 3-3-3 两称 + SECDED d=4 + 总枢纽）+ WJ09 签收
	scene.enter_sanctuary_slice("RD03")
	var s3 = scene.sanctuary_ctrl
	assert(s3.sanctuary_id == "RD03" and s3.rooms_by_id.size() == 3)
	var w441: Dictionary = s3.solve_rd03_ternary_scale([4, 4, 1])
	assert(not bool(w441.ok) and int(w441.total_weighings) == 3)
	var w333: Dictionary = s3.solve_rd03_ternary_scale([3, 3, 3])
	assert(bool(w333.ok) and int(w333.total_weighings) == 2)
	assert(s3.move_via_edge("RD03_R02"))
	assert(not bool(s3.solve_rd03_secded(3).ok))
	assert(bool(s3.solve_rd03_secded(4).ok))
	assert(s3.move_via_edge("RD03_R03"))
	assert(bool(s3.activate_rd03_hub().ok))
	scene.sanctuary_panel_layer.anchor_completed.emit("RD03")
	assert("RD03_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()
	assert(bool(camp.claim_chapter(scene.book, "WJ09").ok))

	# 6. BG03 镜海折光水母（零灵兽公用器械兜底 + 阶段三联动 WE03）+ WJ10 签收
	scene.book.set_active_squad([])
	scene.enter_boss_board_slice("BG03")
	var bg3 = scene.board_battle
	assert(str(bg3.config.battle_id) == "BG03_PRISM_JELLY")
	bg3.player_cell = Vector2i(0, 2)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg3.player_cell = Vector2i(2, 1)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg3.player_cell = Vector2i(1, 3)
	scene.boss_board_layer.trigger_active_combo()
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE03_SECDED")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("S1")
	scene.workbench_layer.toggle_card("S2")
	var wb3: Dictionary = scene.workbench_layer.submit_formal()
	assert(bool(wb3.passed) and "BG03_CLEARED" in scene.book.profile().adventure.badges)
	assert(bool(camp.claim_chapter(scene.book, "WJ10").ok))

	# BG04 冰晶重甲龟动态匹配已缔约小队连携验证（未缔约绝不凭空刷出小队）
	scene.enter_boss_board_slice("BG04")
	assert(str(scene.board_battle.config.battle_id) == "BG04_FROST_CARAPACE")
	for req_m in scene.board_battle.current_stage().combo_triggers[0].squad_req:
		scene.book.record_pact(str(req_m), {"stage": "grown", "branch": "A", "coops": 1})
	scene.boss_board_layer._equip_stage_combo_squad()
	var bg4_hit: Dictionary = scene.boss_board_layer.trigger_active_combo()
	assert(bool(bg4_hit.ok) and str(bg4_hit.via) == "squad_combo")
	scene.boss_board_layer._on_exit_pressed()

	# 7. CX05–CX08 双职筹码整数规划校验 + WJ11 签收
	assert(not bool(ProfScript.evaluate_project("CX05", 2, 3).ok)) # 19 < 21
	assert(bool(ProfScript.evaluate_project("CX05", 3, 2).ok)) # 39/40 筹，最优 21
	assert(not bool(ProfScript.evaluate_project("CX06", 3, 2).ok)) # 贪心浪费 4 筹仅 21 < 23
	assert(bool(ProfScript.evaluate_project("CX06", 1, 6).ok)) # 反贪心整数最优 38/38 筹，23！
	assert(bool(ProfScript.evaluate_project("CX07", 2, 4).ok)) # 34/34 筹，20
	assert(bool(ProfScript.evaluate_project("CX08", 3, 3).ok)) # 42/42 筹，27

	scene._on_vertical_slice_requested("CX05")
	assert(scene.profession_workshop_layer.visible and scene.profession_workshop_layer.active_project_id == "CX05")
	scene.profession_workshop_layer.qty_x = 3
	scene.profession_workshop_layer.qty_y = 2
	var cx5_res: Dictionary = scene.profession_workshop_layer.submit_project()
	assert(bool(cx5_res.ok) and "CX05_DONE" in scene.book.profile().adventure.badges)
	scene.profession_workshop_layer.close_workshop()
	assert(bool(camp.claim_chapter(scene.book, "WJ11").ok))

	# 8. RD04 冰晶棋盘地宫（MP04 8黑6白无解 vs 7黑7白可解 + OM07 4×4 哈密顿闭环）+ WJ12 自动签收 VOL2_COMPLETE
	var bad_ham: Dictionary = SanctuaryScript.verify_hamiltonian_cycle_4x4([[0, 0], [0, 1], [1, 1]])
	assert(not bool(bad_ham.valid_cycle))

	scene.enter_sanctuary_slice("RD04")
	var s4 = scene.sanctuary_ctrl
	assert(s4.sanctuary_id == "RD04" and s4.rooms_by_id.size() == 3)
	var par_bad: Dictionary = s4.solve_rd04_parity([[0, 0], [3, 3]])
	assert(not bool(par_bad.ok) and int(par_bad.black) == 8 and int(par_bad.white) == 6)
	var par_ok: Dictionary = s4.solve_rd04_parity([[0, 0], [3, 2]])
	assert(bool(par_ok.ok) and int(par_ok.black) == 7 and int(par_ok.white) == 7)
	assert(s4.move_via_edge("RD04_R02"))
	var ham_ok: Dictionary = s4.solve_rd04_hamilton()
	assert(bool(ham_ok.ok) and int(ham_ok.visited_count) == 16 and bool(ham_ok.closed))
	assert(s4.move_via_edge("RD04_R03"))
	assert(bool(s4.activate_rd04_hub().ok))
	scene.sanctuary_panel_layer.anchor_completed.emit("RD04")
	assert("RD04_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()

	scene.open_campaign_vol1("VOL2")
	assert("VOL2_COMPLETE" in scene.book.profile().adventure.badges, "打开 Vol.2 剧场应自动签收 WJ12 并授予 VOL2_COMPLETE")
	scene.campaign_layer.close_campaign()

	# 9. 192 份隔离盲测库（16 大能力簇 × 12 份，全部唯一 variant_root）
	var bank := AssessmentBankScript.new()
	assert(bank.items.size() >= 192, "P1–P4 隔离盲测库应至少 192 份，实得 %d" % bank.items.size())
	assert(bank.by_cluster.size() >= 16, "应覆盖至少 16 大能力簇，实得 %d" % bank.by_cluster.size())
	var seen_roots: Dictionary = {}
	for it in bank.items:
		assert(str(it.exposure_scope) == "blind_reserved")
		var vr: String = str(it.variant_root)
		assert(not seen_roots.has(vr), "重复 variant_root: " + vr)
		seen_roots[vr] = true
	for cid in ["LOG_CODING_VERIFY", "MATH_FRACTION_RATIO", "MATH_COMBINATORICS", "SCI_MECH_ENERGY"]:
		assert(bank.by_cluster.has(cid) and bank.by_cluster[cid].size() == 12)

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS P2 Vol.2 expansion: WJ07-12 + B22/C20 echo, WE03 SECDED, EP02, RD03/RD04, BG03/BG04, CX05-08, 192 blind items")
	quit()
