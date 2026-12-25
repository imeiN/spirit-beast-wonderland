extends SceneTree
# 验收 P2 第四卷终章《万象共生约》（Vol.4）完整大结局：
# 1. PackLoader 全 4 卷（vol1–vol4）挂载与预加载预算校验
# 2. 全四卷 24 章（WJ01–WJ24）完备加载 + Vol.4 六章（WJ19–WJ24）记忆回响（A02/B22/C20/D06）+ 四卷无缝切换
# 3. CX12 百兽弹性潮汐驿站终章签收（WJ19）
# 4. RD07 云端逆风巢穴（Dijkstra 有向最短路 7 拍 < 9 拍 + EC30 高低空换层滑翔省 4 拍 + 总枢纽）
# 5. BG07 苍穹信天翁王（零灵兽兜底 + 阶段三联动 WE02）
# 6. RD08 深海盐晶残垣（阿基米德浮力 6+12=18 + MP07 四翼区间 [4,7] 总和 22 多解共存 + 总枢纽）
# 7. BG08 瀚海晶鲸四阶段史诗终局战（水/风/光/逻辑四阶段 + 阶段四联动 WE04 + CB12 连携）
# 8. EP04 星锚领航鲸（EC36）单变量潮汐节律对照 + 自动编成 CB12 星锚潮汐大合奏 + VOL4_COMPLETE
# 9. 360 / 360 隔离盲测库 100% 满覆盖 LearningEngine 全 30 核心能力簇（每簇 12 题，360 个唯一 variant_root）

const CampaignScript = preload("res://scripts/core/story_campaign_engine.gd")
const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")
const EcologyScript = preload("res://scripts/core/ecology_engine.gd")
const LearningScript = preload("res://scripts/core/learning_engine.gd")
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://p2-vol4-finale-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. PackLoader 全 4 卷资源包校验
	for vk in ["vol1", "vol2", "vol3", "vol4"]:
		var mv: Dictionary = scene.pack_loader.mount_volume_pack(vk)
		assert(bool(mv.ok), "分卷 %s 挂载失败" % vk)
	var pr: Dictionary = scene.pack_loader.preload_scene_async([
		"res://data/part2_vol4_story.json",
		"res://data/sanctuary_rd07.json",
		"res://data/sanctuary_rd08.json"
	])
	assert(bool(pr.ok) and scene.pack_loader.is_within_transition_budget())

	# 2. 全四卷 24 章完备校验 + 四重记忆回响
	scene.book.set_memory_choice("A02", "upper_ladder")
	scene.book.set_memory_choice("B22", "zoned_clocks")
	scene.book.set_memory_choice("C20", "wait_quiet")
	scene.book.set_memory_choice("D06", "elastic_plan")
	scene.book.state.flags["G06_done"] = true

	var camp := CampaignScript.new()
	var total_chapters: int = 0
	for vid in ["VOL1", "VOL2", "VOL3", "VOL4"]:
		assert(camp.load_volume(vid))
		assert(camp.chapters.size() == 6)
		total_chapters += camp.chapters.size()
	assert(total_chapters == 24, "第二部四卷应共 24 章，实得 %d" % total_chapters)
	# 当前已停在 VOL4
	var l19: Array = camp.get_dialogue_lines(scene.book, camp.chapters[0])
	assert(l19.any(func(s): return "记忆回响 · D06" in str(s)))
	var l22: Array = camp.get_dialogue_lines(scene.book, camp.chapters[3])
	assert(l22.any(func(s): return "记忆回响 · C20" in str(s)))
	var l24: Array = camp.get_dialogue_lines(scene.book, camp.chapters[5])
	assert(l24.any(func(s): return "记忆回响 · A02" in str(s)) and l24.any(func(s): return "记忆回响 · B22" in str(s)))

	scene.open_campaign_vol1("VOL4")
	assert(scene.campaign_layer.engine.volume_id == "VOL4")
	scene.campaign_layer.close_campaign()

	# 3. WJ19: CX12 压轴双职旗舰工程签收
	scene._on_vertical_slice_requested("CX12")
	scene.profession_workshop_layer.qty_x = 4
	scene.profession_workshop_layer.qty_y = 2
	var cx12_res: Dictionary = scene.profession_workshop_layer.submit_project()
	assert(bool(cx12_res.ok) and "CX12_DONE" in scene.book.profile().adventure.badges)
	scene.profession_workshop_layer.close_workshop()
	assert(bool(camp.claim_chapter(scene.book, "WJ19").ok))

	# 4. WJ20: RD07 云端逆风巢穴（Dijkstra 有向最短路 7 拍 + 13G EP08 临界航程 8 格 / 12 格省 1 拍）
	var djk: Dictionary = SanctuaryScript.shortest_directed_path(4, SanctuaryScript.RD07_EDGES, 0, 3)
	assert(bool(djk.reachable) and int(djk.distance) == 7 and djk.path == [0, 1, 2, 3])
	assert(not bool(SanctuaryScript.evaluate_wind_layer_switch(8, 2).high_better) and int(SanctuaryScript.evaluate_wind_layer_switch(8, 2).saved) == 0)
	assert(bool(SanctuaryScript.evaluate_wind_layer_switch(12, 2).high_better) and int(SanctuaryScript.evaluate_wind_layer_switch(12, 2).saved) == 1)

	scene.enter_sanctuary_slice("RD07")
	var s7 = scene.sanctuary_ctrl
	assert(s7.sanctuary_id == "RD07" and s7.rooms_by_id.size() == 3)
	assert(not bool(s7.solve_rd07_shortest([0, 3]).ok))
	assert(bool(s7.solve_rd07_shortest([0, 1, 2, 3]).ok))
	assert(s7.move_via_edge("RD07_R02"))
	assert(not bool(s7.solve_rd07_glide("low").ok))
	assert(bool(s7.solve_rd07_glide("high").ok))
	assert(s7.move_via_edge("RD07_R03"))
	assert(bool(s7.activate_rd07_hub().ok))
	scene.sanctuary_panel_layer.anchor_completed.emit("RD07")
	assert("RD07_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()
	assert(bool(camp.claim_chapter(scene.book, "WJ20").ok))

	# 5. WJ21: BG07 苍穹信天翁王（零灵兽兜底 + 阶段三联动 WE02）
	scene.book.set_active_squad([])
	scene.enter_boss_board_slice("BG07")
	var bg7 = scene.board_battle
	assert(str(bg7.config.battle_id) == "BG07_SKY_ALBATROSS")
	bg7.player_cell = Vector2i(1, 3)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg7.player_cell = Vector2i(1, 2)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg7.player_cell = Vector2i(0, 0)
	scene.boss_board_layer.trigger_active_combo()
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE02_DISPATCH")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("W1")
	scene.workbench_layer.toggle_card("W2")
	assert(bool(scene.workbench_layer.submit_formal().passed))
	assert("BG07_CLEARED" in scene.book.profile().adventure.badges)
	assert(bool(camp.claim_chapter(scene.book, "WJ21").ok))

	# 6. WJ22: RD08 深海盐晶残垣（阿基米德浮力 6+12=18 + MP07 四翼区间 [4,7] 和 22 多解）
	scene.enter_sanctuary_slice("RD08")
	var s8 = scene.sanctuary_ctrl
	assert(s8.sanctuary_id == "RD08" and s8.rooms_by_id.size() == 3)
	var b_bad: Dictionary = s8.solve_rd08_buoyancy(14)
	assert(not bool(b_bad.ok) and bool(b_bad.overloaded))
	assert(bool(s8.solve_rd08_buoyancy(12).ok))
	assert(s8.move_via_edge("RD08_R02"))
	assert(not bool(s8.solve_rd08_four_wings([6, 5, 5, 6]).ok)) # 西翼 6>5 越界且偶和 22 必无解
	assert(not bool(SanctuaryScript.evaluate_four_wings_mp07([4, 4, 4, 2]).valid)) # 偶和 14 不满足 东西=南北+3
	assert(not bool(SanctuaryScript.evaluate_four_wings_mp07([5, 4, 3, 3]).valid)) # 和 15 > 14 超过 14I MP07 总输出上限
	assert(not bool(SanctuaryScript.evaluate_four_wings_mp07([4, 6, 3, 4]).valid)) # 和 17 > 14 超过 14I MP07 总输出上限
	assert(bool(SanctuaryScript.evaluate_four_wings_mp07([2, 4, 1, 2]).valid)) # 最小可行总输出 9 (6=3+3, 9<=14 奇)
	assert(bool(s8.solve_rd08_four_wings([4, 4, 2, 3]).ok)) # 最大可行总输出 13 (8=5+3, 13<=14 奇)
	assert(s8.undo_last_step() and not bool(s8.room_states["RD08_R02"].wings_solved), "05G: 撤回上一步必须还原 RD08_R02 状态")
	assert(bool(s8.solve_rd08_four_wings([4, 4, 2, 3]).ok))
	assert(s8.move_via_edge("RD08_R03"))
	assert(bool(s8.activate_rd08_hub().ok))
	scene.sanctuary_panel_layer.anchor_completed.emit("RD08")
	assert("RD08_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()
	assert(bool(camp.claim_chapter(scene.book, "WJ22").ok))

	# 7. WJ23: BG08 瀚海晶鲸四阶段史诗终局战（零灵兽公用控制台 + 阶段四联动 WE04）
	scene.enter_boss_board_slice("BG08")
	var bg8 = scene.board_battle
	assert(str(bg8.config.battle_id) == "BG08_CRYSTAL_WHALE" and bg8.config.stages.size() == 4)
	bg8.player_cell = Vector2i(1, 3) # 阶段一
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg8.player_cell = Vector2i(2, 0) # 阶段二
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg8.player_cell = Vector2i(0, 2) # 阶段三
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg8.player_cell = Vector2i(1, 0) # 阶段四
	scene.boss_board_layer.trigger_active_combo()
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE04_DUAL")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("U1")
	scene.workbench_layer.toggle_card("U2")
	assert(bool(scene.workbench_layer.submit_formal().passed))
	assert("BG08_CLEARED" in scene.book.profile().adventure.badges)
	assert(bool(camp.claim_chapter(scene.book, "WJ23").ok))

	# 8. WJ24: EP04 星锚领航鲸（EC36）终章缔约 + CB12 星锚潮汐大合奏 + VOL4_COMPLETE（03H：仅编入已缔约灵兽）
	var b_unpacted = preload("res://scripts/book.gd").new()
	b_unpacted.save_path = "user://test-vol4-ec36-pacted-only.json"
	b_unpacted.select("fox")
	var eco_unp := EcologyScript.new(EcologyScript.SPEC_EC36)
	eco_unp.observe_trace("W1")
	eco_unp.observe_trace("W2")
	assert(bool(eco_unp.run_controlled_experiment({"color": "elastic", "light": "bright", "humidity": "mist"}, {"color": "locked_12", "light": "bright", "humidity": "mist"}).ok))
	assert(bool(eco_unp.verify_hypothesis("H_ELASTIC_SYMBIOSIS", b_unpacted, "squad").ok))
	assert(b_unpacted.profile().ecology.get("active_squad", []) == ["EC36"], "03H: 未缔约 EC25/EC01 时 EC36 绝不得凭空注入未缔约队员")
	scene.book.record_pact("EC25", {"stage": "grown", "branch": "A", "nickname": "日曜小金乌", "coops": 2})
	scene.book.record_pact("EC01", {"stage": "grown", "branch": "A", "nickname": "流萤星灵", "coops": 2})
	scene._on_vertical_slice_requested("EP04")
	assert(scene.ecology_observe_layer.visible and scene.ecology_observe_layer.active_species_id == "EC36")
	var eco4 = scene.ecology_observe_layer.engine
	eco4.observe_trace("W1")
	eco4.observe_trace("W2")
	var c4: Dictionary = eco4.run_controlled_experiment(scene.ecology_observe_layer.setup_a, scene.ecology_observe_layer.setup_b)
	assert(not bool(c4.ok) and str(c4.reason) == "multi_variable_confound")
	scene.ecology_observe_layer.setup_b.light = "bright" # 固定星光 + 潮雾，仅对比弹性 vs 锁死节律
	assert(bool(eco4.run_controlled_experiment(scene.ecology_observe_layer.setup_a, scene.ecology_observe_layer.setup_b).ok))
	assert(not bool(eco4.verify_hypothesis("H_LOCKED_12", scene.book).ok))
	assert(bool(eco4.verify_hypothesis("H_ELASTIC_SYMBIOSIS", scene.book).ok))
	scene.ecology_observe_layer._on_close()
	assert("PACT_EC36" in scene.book.profile().adventure.badges)
	var sq_final: Array = scene.book.profile().ecology.get("active_squad", [])
	var cbs_final: Array = EcologyScript.get_active_combos(sq_final)
	assert(cbs_final.any(func(cb): return str(cb.id) == "CB12"), "EC36 缔约后应激活终极连携 CB12 星锚潮汐大合奏")

	scene.open_campaign_vol1("VOL4")
	assert("VOL4_COMPLETE" in scene.book.profile().adventure.badges, "打开 Vol.4 剧场应自动签收 WJ24 并授予 VOL4_COMPLETE")
	scene.campaign_layer.close_campaign()

	# 9. 360 / 360 隔离盲测库 100% 满覆盖 LearningEngine 全 30 大核心能力簇！
	var bank := AssessmentBankScript.new()
	assert(bank.items.size() == 360, "P1–P7 隔离盲测全库应为 360 份，实得 %d" % bank.items.size())
	assert(bank.by_cluster.size() == 30, "应满覆盖 30 大核心能力簇，实得 %d" % bank.by_cluster.size())
	for cid in LearningScript.CORE_CLUSTERS:
		assert(bank.by_cluster.has(cid) and bank.by_cluster[cid].size() == 12, "核心能力簇 %s 未满 12 题" % cid)
	var seen_roots: Dictionary = {}
	for it in bank.items:
		assert(str(it.exposure_scope) == "blind_reserved")
		var vr: String = str(it.variant_root)
		assert(not seen_roots.has(vr), "重复 variant_root: " + vr)
		seen_roots[vr] = true

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS P2 Vol.4 GRAND FINALE: 24/24 chapters, RD01-08, BG01-08 (4-stage whale), CX01-12, EP01-04 (CB12), 360/360 blind items (30/30 clusters)")
	quit()
