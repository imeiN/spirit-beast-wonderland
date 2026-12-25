extends SceneTree
# 端到端验证全部可玩垂直切片 UI + 3D 交互闭环：
# 1. 探索屏「万象手册 2.0」触屏入口 + 极简 HUD 2.0 切换
# 2. BG01 3x4 可视棋盘全三阶段 + 阶段三自动拉起反证台 + 获胜晋升星航职阶与徽章
# 3. RD01 3D 室内三层秘境（SanctuaryCamera 接管与恢复 + 室内操作栏 + 跨层联动 + 古星锚点亮）
# 4. 48 题隔离盲测交互弹窗（轻提示不重置冷却 + 完整解法重置冷却 + 盲测晋升）
# 5. A02 森林引水 4-6 年级四轮阶梯延伸与 memory_choices 落盘
# 6. EP01 棱镜蝶四步观察缔约（抓双变量混淆 + 单变量通过 + 缔约入三槽小队）

const GameRootScript = preload("res://scripts/core/game_root.gd")
const EcologyScript = preload("res://scripts/core/ecology_engine.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://playable-slices-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. 探索屏触屏入口直达万象手册 2.0 + 一键切 HUD 2.0
	assert(scene.handbook_v2_button != null and scene.handbook_v2_button.visible)
	scene.handbook_v2_button.pressed.emit()
	assert(scene.handbook_2.visible and scene.game_root.current_state == GameRootScript.UiState.HANDBOOK_OPEN)
	scene.handbook_2.switch_tab(3)
	scene.enable_hud_v2(true)
	scene.handbook_2.close_handbook()
	assert(scene.hud_layer.visible and not scene.ui.visible)
	scene.enable_hud_v2(false)
	assert(scene.ui.visible)

	# 2. BG01 3x4 可视棋盘全三阶段 + 阶段三自动拉起反证台闭环
	var start_rank: int = int(scene.book.profile().adventure.star_rank)
	scene.enter_boss_board_slice("BG01")
	var bbl = scene.boss_board_layer
	assert(bbl.visible and bbl.cell_buttons.size() == 12)
	# 展开换宠抽屉 -> 停拍 -> 选零灵兽公用器械模式恢复
	bbl._on_toggle_drawer()
	assert(scene.board_battle.paused)
	bbl._set_squad([])
	assert(not scene.board_battle.paused)
	# 阶段一：移动/站上 (1,3) 触发 2 次
	scene.board_battle.player_cell = Vector2i(1, 3)
	bbl.trigger_active_combo()
	bbl.trigger_active_combo()
	assert(scene.board_battle.stage_index == 1)
	# 阶段二：站上 (0,2) 触发 2 次
	scene.board_battle.player_cell = Vector2i(0, 2)
	bbl.trigger_active_combo()
	bbl.trigger_active_combo()
	assert(scene.board_battle.stage_index == 2)
	# 阶段三：站上 (2,0) 触发核心反制台 -> 自动打开 WorkbenchLayer
	scene.board_battle.player_cell = Vector2i(2, 0)
	bbl.trigger_active_combo()
	assert(scene.workbench_layer.visible and scene.boss_waiting_workbench)
	# 在反证台走完三步反证 -> 自动结算 BG01 胜利并加星航职阶与徽章
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("C1")
	scene.workbench_layer.toggle_card("C2")
	var wb_res: Dictionary = scene.workbench_layer.submit_formal()
	assert(wb_res.passed and not bbl.visible)
	assert("BG01_CLEARED" in scene.book.profile().adventure.badges)
	assert(int(scene.book.profile().adventure.star_rank) == start_rank + 1)

	# 3. RD01 三层 3D 室内秘境相机接管 + 室内机关面板 + 点亮古星锚
	scene.enter_sanctuary_slice("RD01")
	assert(scene.sanctuary_ctrl.sanctuary_cam.current and not scene.cam.current)
	assert(scene.sanctuary_panel_layer.visible)
	scene.sanctuary_ctrl.enter_room("RD01_R03")
	scene.sanctuary_ctrl.place_proxy_stake("RD01_R03")
	scene.sanctuary_ctrl.enter_room("RD01_R01")
	scene.sanctuary_ctrl.set_r01_valve(0, 2)
	scene.sanctuary_ctrl.set_r01_valve(1, 2)
	scene.sanctuary_ctrl.set_r01_valve(2, 2)
	assert(scene.sanctuary_ctrl.r03_water_column.scale.y > 4.0)
	scene.sanctuary_panel_layer.anchor_completed.emit("RD01")
	assert("RD01_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()
	assert(scene.cam.current and not scene.sanctuary_panel_layer.visible)

	# 4. 48 题隔离盲测交互弹窗（轻提示不重置冷却 + 答对推进状态 + 完整解法重置冷却）
	scene.open_blind_assessment("MATH_PART_WHOLE")
	var bal = scene.blind_assessment_layer
	assert(bal.visible and not bal.current_item.is_empty())
	var t0 := 1798200000
	bal.use_light_hint()
	var ans1: int = int(bal.current_item.answer_index)
	var r1: Dictionary = bal.choose_option(ans1, t0)
	assert(r1.ok and r1.correct and r1.accepted_for_certification)
	bal.load_next_item()
	var ans2: int = int(bal.current_item.answer_index)
	var r2: Dictionary = bal.choose_option(ans2, t0 + 30)
	assert(r2.ok and r2.cluster_state == "can_transfer")
	var due_t: int = int(scene.book.profile().learning_ledger.clusters["MATH_PART_WHOLE"].earliest_retest_utc)
	bal.load_next_item()
	bal.use_light_hint()
	assert(int(scene.book.profile().learning_ledger.clusters["MATH_PART_WHOLE"].earliest_retest_utc) == due_t)
	bal.use_full_solution(t0 + 3600)
	assert(int(scene.book.profile().learning_ledger.clusters["MATH_PART_WHOLE"].earliest_retest_utc) > due_t)
	bal.close_panel()

	# 5. A02 森林引水 4-6 年级四轮阶梯延伸与 memory_choices 落盘
	var a02_spec: Dictionary = scene.book.stage(1)
	scene.begin(a02_spec)
	assert(scene.grove != null)
	scene.grove.toggle_upper_ladder()
	assert(scene.game.grove.upper_grade and scene.game.grove.stage_count() == 4)
	# 依次解出 4 轮高阶引水
	var upper_solutions := [[2, 4, 3], [2, 1, 3], [1, 3, 3], [4, 3, 3]]
	for sol in upper_solutions:
		for i in 3:
			scene.game.grove.set_tap(i, sol[i])
		assert(scene.game.irrigate(), "A02 高阶轮解失败: " + str(sol) + " -> " + scene.game.grove.feedback)
	assert(scene.game.status == "won")
	assert(scene.book.profile().adventure.memory_choices.get("A02", "") == "upper_ladder")
	scene.explore()

	# 6. EP01 棱镜蝶四步观察缔约（先抓双变量混淆，再单变量对照通过，和平入三槽小队）
	scene.open_ecology_observe()
	var eco_ui = scene.ecology_observe_layer
	assert(eco_ui.visible)
	eco_ui.engine.observe_trace("T1")
	eco_ui.engine.observe_trace("T2")
	assert(eco_ui.engine.step == EcologyScript.Step.DESIGN_EXPERIMENT)
	# 初始 setup_b 光照不同 -> 触发双变量混淆拦截
	var bad_exp: Dictionary = eco_ui.engine.run_controlled_experiment(eco_ui.setup_a, eco_ui.setup_b)
	assert(not bad_exp.ok and bad_exp.reason == "multi_variable_confound")
	# 固定光照一致，只改花色 -> 单变量对照通过！
	eco_ui.setup_b.light = "bright"
	var ok_exp: Dictionary = eco_ui.engine.run_controlled_experiment(eco_ui.setup_a, eco_ui.setup_b)
	assert(ok_exp.ok and eco_ui.engine.step == EcologyScript.Step.VERIFY_HABIT)
	# 反例剔除伪假设 -> 选严谨 S14 边界结论完成和平缔约
	var bad_h: Dictionary = eco_ui.engine.verify_hypothesis("H_SWEET", scene.book)
	assert(not bad_h.ok)
	var ok_h: Dictionary = eco_ui.engine.verify_hypothesis("H_BLUE_CONTROLLED", scene.book)
	assert(ok_h.ok and eco_ui.engine.step == EcologyScript.Step.PACT_FORMED)
	eco_ui._on_close()
	assert(scene.book.profile().ecology.pacts.has("EC02"))
	assert("EC02" in scene.book.profile().ecology.active_squad)
	assert("PACT_EC02" in scene.book.profile().adventure.badges)

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS playable slices: Handbook2 touch entry, BG01+workbench, RD01 3D cam, 48 blind UI, A02 grade 4-6, EP01 ecology pact")
	quit()
