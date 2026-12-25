extends SceneTree
# 验收契约 26（world.json 去重 + 48 份 P1 隔离盲测微包 + 盲测闭环）+ 契约 23（统一 1x3/3x4 棋盘首领战 + RD01 三层立体秘境与跨层代理桩 & 七龛声呐）。
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")
const BoardBattleScript = preload("res://scripts/core/board_battle_engine.gd")
const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")
const GameRootScript = preload("res://scripts/core/game_root.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://p1-slice-test-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. 验证 world.json 353 题干 100% 唯一（0 重复）
	var seen_stems := {}
	var total_q := 0
	for c in scene.book.data.chapters:
		for q in c.questions:
			total_q += 1
			var stem := str(q.quiz.q)
			assert(not seen_stems.has(stem), "world.json 仍有重复题干: " + stem)
			seen_stems[stem] = true
	assert(total_q == 353 and seen_stems.size() == 353)

	# 2. 验证 P1 48 份隔离盲测题包 + 盲测闭环
	var bank := AssessmentBankScript.new()
	assert(bank.items.size() >= 48, "P1 隔离盲测微包至少 48 份，实得 %d" % bank.items.size())
	for cid in ["MATH_PART_WHOLE", "MATH_MOD_CYCLE", "MATH_PIGEONHOLE_INFO", "SCI_CONTROL_VAR"]:
		assert(bank.by_cluster.has(cid) and bank.by_cluster[cid].size() == 12)
	# 硬拒绝公开题
	var bad_pub := bank.validate_candidate_for_blind_test({"item_id": "Q1", "variant_root": "V1", "exposure_scope": "public_story"})
	assert(not bad_pub.ok)
	# 走通独立 -> 跨族迁移 -> 7天延迟复测完整盲测链路
	var t0 := 1798100000
	var it1 := bank.pick_next_item("MATH_PIGEONHOLE_INFO", scene.book.profile().learning_ledger, true)
	assert(not it1.is_empty())
	var r1 := bank.submit_response(scene.book, str(it1.item_id), int(it1.answer_index), "none", false, t0)
	assert(r1.ok and r1.correct and r1.accepted_for_certification)
	var it2 := bank.pick_next_item("MATH_PIGEONHOLE_INFO", scene.book.profile().learning_ledger, true)
	assert(not it2.is_empty() and str(it2.family_id) != str(it1.family_id))
	var r2 := bank.submit_response(scene.book, str(it2.item_id), int(it2.answer_index), "none", false, t0 + 60)
	assert(r2.ok and r2.cluster_state == "can_transfer")
	var it3 := bank.pick_next_item("MATH_PIGEONHOLE_INFO", scene.book.profile().learning_ledger, false)
	assert(not it3.is_empty() and str(it3.variant_root) != str(it1.variant_root) and str(it3.variant_root) != str(it2.variant_root))
	var r3 := bank.submit_response(scene.book, str(it3.item_id), int(it3.answer_index), "none", true, t0 + 8 * Learning.SECONDS_PER_DAY)
	assert(r3.ok and r3.cluster_state == "retained_7d")

	# 3. 验证统一 BoardBattleEngine（1x3 首部 + 3x4 第二部 BG01 + 零灵兽公用器械 + 步进无计时 + 换宠停拍）
	var b1 := BoardBattleScript.new(BoardBattleScript.PRESET_PART1_1X3, [], true)
	assert(b1.rows == 1 and b1.cols == 3)
	b1.move_player(Vector2i(0, 1)) # 第 1 拍安全步进 (0,1)
	b1.move_player(Vector2i(0, 1)) # 第 2 拍安全到达 (0,2) 公用器械格
	assert(b1.player_cell == Vector2i(0, 2))
	var p1_c := b1.trigger_combo("CB_PART1_WIND")
	assert(p1_c.ok and p1_c.via == "public_instrument")

	# 第二部 BG01 3x4 零灵兽通关全链路
	scene.enter_boss_board_slice("BG01")
	var bg = scene.board_battle
	assert(scene.game_root.current_state == GameRootScript.UiState.BOSS_BOARD)
	assert(bg.rows == 3 and bg.cols == 4 and bg.step_by_step)
	# 换宠抽屉展开 -> 冻结节拍
	scene.hud_layer._toggle_boss_drawer()
	assert(bg.paused)
	assert(not bg.move_player(Vector2i(0, 1)).moved)
	scene.hud_layer._toggle_boss_drawer()
	assert(not bg.paused)
	# 阶段一：零灵兽站上公用器械格 (1,3) 连续触发 2 次进入阶段二
	bg.player_cell = Vector2i(1, 3)
	assert(bg.trigger_combo("CB02_SIPHON_WEIGHT").via == "public_instrument")
	assert(bg.trigger_combo("CB02_SIPHON_WEIGHT").stage_index == 1)
	# 阶段二：站上公用器械格 (0,2) 触发 2 次进入阶段三
	bg.player_cell = Vector2i(0, 2)
	assert(bg.trigger_combo("CB02_SIPHON_WEIGHT").ok)
	assert(bg.trigger_combo("CB02_SIPHON_WEIGHT").stage_index == 2)
	# 阶段三：站上 (2,0) 触发核心反制台 -> 完成反制台赢得首领战
	bg.player_cell = Vector2i(2, 0)
	var s3: Dictionary = bg.trigger_combo("CB02_SIPHON_WEIGHT")
	assert(s3.ok and s3.open_workbench == "WB_WE01_PARITY" and bg.status == "need_workbench")
	var win: Dictionary = bg.complete_core_workbench(true)
	assert(win.ok and win.status == "won")

	# 4. 验证 RD01 室内三层立体秘境前三室 + 户外植被卸载恢复 + 跨层代理桩 + 七龛声呐 + 双层挂签
	var orig_pos: Vector3 = scene.pos
	var orig_yaw: float = scene.yaw
	var forest_nodes: Array = scene.get_tree().get_nodes_in_group("forest_geometry")
	assert(not forest_nodes.is_empty() and forest_nodes[0].visible)

	scene.enter_sanctuary_slice("RD01")
	var sanc = scene.sanctuary_ctrl
	assert(scene.game_root.current_state == GameRootScript.UiState.SANCTUARY_ACTIVE)
	assert(not forest_nodes[0].visible, "进入室内秘境应隐藏户外高频植被释放显存")
	# 验证真实三维垂直三层重叠 StaticBody3D 坐标
	assert(is_equal_approx(sanc.room_nodes["RD01_R01"].position.y, 0.0))
	assert(is_equal_approx(sanc.room_nodes["RD01_R02"].position.y, 5.0))
	assert(is_equal_approx(sanc.room_nodes["RD01_R03"].position.y, 10.0))
	assert(sanc.camera_arm is SpringArm3D)

	# 走通 1F -> 2F -> 3F 插代理桩 -> 滑道回 1F 调水阀联动 3F 水位与 HUD 剖面读数！
	assert(sanc.move_via_edge("RD01_R02") and sanc.current_floor() == 2)
	# EP05/EP06 七龛声呐编码验证：2 组二元必撞箱，3 组二元唯一锁定全部 7 龛
	var fail_2: Dictionary = sanc.solve_r02_sonar([[1, 3, 5, 7], [2, 3, 6, 7]])
	assert(not fail_2.unique_identifiable and fail_2.pigeonhole_impossible)
	var pass_3: Dictionary = sanc.solve_r02_sonar([[1, 3, 5, 7], [2, 3, 6, 7], [4, 5, 6, 7]])
	assert(pass_3.unique_identifiable and pass_3.signatures.size() == 7)
	assert(sanc.room_states["RD01_R02"].unlocked)

	assert(sanc.move_via_edge("RD01_R03") and sanc.current_floor() == 3)
	sanc.place_proxy_stake("RD01_R03")
	assert(sanc.move_via_edge("RD01_R01") and sanc.current_floor() == 1)
	assert("chute_3_1" in sanc.opened_shortcuts)
	sanc.set_r01_valve(0, 2)
	sanc.set_r01_valve(1, 2)
	var v_res: Dictionary = sanc.set_r01_valve(2, 2)
	assert(v_res.water_level == 6 and v_res.aligned and sanc.proxy_stake_val == 6)
	assert("6 / 6" in scene.hud_layer.profile_proxy_label.text, "跨层代理桩应将读数实时推送至右上剖面卡")

	# 挂签暂离 -> 户外位置/朝向/植被无损恢复 -> 再进秒回原房间状态 -> 单室重置不丢捷径
	scene.exit_sanctuary_with_bookmark()
	await process_frame
	assert(scene.game_root.current_state == GameRootScript.UiState.EXPLORE_CALM)
	assert(forest_nodes[0].visible, "挂签退回户外应无损恢复植被")
	assert(scene.pos.is_equal_approx(orig_pos) and is_equal_approx(scene.yaw, orig_yaw))

	scene.enter_sanctuary_slice("RD01")
	var sanc2 = scene.sanctuary_ctrl
	assert(sanc2.current_room_id == "RD01_R01" and sanc2.proxy_stake_room == "RD01_R03" and sanc2.proxy_stake_val == 6)
	assert("chute_3_1" in sanc2.opened_shortcuts)
	sanc2.reset_current_room()
	assert(sanc2.room_states["RD01_R01"].water_level == 0 and "chute_3_1" in sanc2.opened_shortcuts, "重置本室只清本室机关，保留跨层捷径")
	scene.exit_sanctuary_with_bookmark()

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS P1 vertical slice: 353 unique stems, 48 blind items, 1x3/3x4 boss board, RD01 3-floor sanctuary + sonar + bookmark")
	quit()
