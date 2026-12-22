extends SceneTree
# 验收契约 25（6 态 UI FSM、5 级输入仲裁、持久 HUD 2.0、触控热区、4 页签手册 2.0）+ 契约 23（WE01 三步反证台）+ 契约 24（单 SubViewport & 零孤儿节点）。
const GameRootScript = preload("res://scripts/core/game_root.gd")
const InputArbiterScript = preload("res://scripts/core/input_arbiter.gd")
const WorkbenchScript = preload("res://scripts/ui/workbench_controller.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://ui-fsm-test-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	scene.enable_hud_v2(true)
	await process_frame

	var gr = scene.game_root
	var hud = scene.hud_layer
	var hb = scene.handbook_2
	var wb = scene.workbench_layer
	var arbiter = scene.input_arbiter

	# 1. 验证持久 HUD 不被重建（记录核心按钮实例 ID）及触控硬指标（>= 52x52，separation >= 16）
	var hud_btn_id: int = hud.handbook_btn.get_instance_id()
	var jump_btn_id: int = hud.jump_btn.get_instance_id()
	var metrics: Dictionary = hud.audit_touch_metrics()
	assert(metrics.ok, "HUD 触控指标违规: " + str(metrics.violations))
	assert(metrics.button_count >= 12)

	# 2. 验证 6 态 UI FSM 合法/非法转移与零节点重建
	assert(gr.current_state == GameRootScript.UiState.EXPLORE_CALM)
	assert(gr.transition_to(GameRootScript.UiState.EXPLORE_TRACK))
	assert(hud.squad_btn.visible and hud.tool_btn.visible)
	assert(gr.transition_to(GameRootScript.UiState.SANCTUARY_ACTIVE))
	assert(hud.profile_card.visible and not hud.explore_goal_btn.visible)
	# 首领抽屉展开时自动冻结节拍计时
	var paused_events := []
	gr.boss_timer_paused.connect(func(p): paused_events.append(p))
	assert(gr.transition_to(GameRootScript.UiState.BOSS_BOARD))
	assert(hud.boss_top_panel.visible and hud.boss_drawer_panel.visible)
	hud._toggle_boss_drawer()
	assert(paused_events == [true], "展开换宠抽屉必须自动冻结节拍计时")
	hud._toggle_boss_drawer()
	assert(paused_events == [true, false])
	# 验证状态机内持久化节点未被销毁重建
	assert(hud.handbook_btn.get_instance_id() == hud_btn_id and hud.jump_btn.get_instance_id() == jump_btn_id)
	assert(gr.transition_to(GameRootScript.UiState.EXPLORE_CALM))

	# 3. 验证左手镜像模式与 5 级输入仲裁优先级
	hud.set_left_handed(true)
	assert(hud.pad_anchor.anchor_left == 1.0 and hud.action_anchor.anchor_left == 0.0)
	hud.set_left_handed(false)
	assert(hud.pad_anchor.anchor_left == 0.0 and hud.action_anchor.anchor_left == 1.0)

	arbiter.configure_zones(Vector2(1280, 960), false, Rect2(980, 20, 280, 240))
	arbiter.modal_active = false
	assert(arbiter.classify_point(Vector2(1100, 100)) == InputArbiterScript.Priority.PROFILE_CARD)
	assert(arbiter.classify_point(Vector2(100, 860)) == InputArbiterScript.Priority.ACTION_CONTROLS)
	assert(arbiter.classify_point(Vector2(640, 480)) == InputArbiterScript.Priority.ORBIT_DRAG)
	arbiter.modal_active = true
	assert(arbiter.classify_point(Vector2(640, 480)) == InputArbiterScript.Priority.UI_MODAL)

	# 4. 验证唯一 4 页签手册 2.0 + 全屏并发 SubViewport <= 1 + 连续 10 次切换零孤儿泄漏
	await process_frame
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for k in 10:
		scene.open_handbook_v2(k % 4)
		assert(gr.current_state == GameRootScript.UiState.HANDBOOK_OPEN and gr.world_time_frozen)
		assert(scene.count_active_subviewports() <= 1, "并发 SubViewport 超限: %d" % scene.count_active_subviewports())
		hb.close_handbook()
		assert(gr.current_state == GameRootScript.UiState.EXPLORE_CALM and not gr.world_time_frozen)
		await process_frame
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(orphans_after <= orphans_before, "连续开关手册泄漏孤儿节点: %d -> %d" % [orphans_before, orphans_after])

	# 5. 验证 WE01 三步实验反证台与 (4,3,4) 精确 36 解数学一致性
	var valid_434 := 0
	for a in 4:
		for b in 3:
			for c in 4:
				if WorkbenchScript.evaluate_12beat([4, 3, 4], [a, b, c]).has_window:
					valid_434 += 1
	assert(valid_434 == 36, "WE01 (4,3,4) 合法排期数应精确为 36，实得 %d" % valid_434)
	var valid_234 := 0
	for a in 2:
		for b in 3:
			for c in 4:
				if WorkbenchScript.evaluate_12beat([2, 3, 4], [a, b, c]).has_window:
					valid_234 += 1
	assert(valid_234 == 0, "WE01 (2,3,4) 必无解，实得 %d" % valid_234)

	# 走通三步反证流程：未试跑不能宣称无解 -> 试跑冲突 -> 暂存返回保留草稿 -> 重开误选干扰卡拒绝 -> 选 C1+C2 通过！
	scene.open_workbench()
	assert(gr.current_state == GameRootScript.UiState.WORKBENCH_OPEN)
	wb.toggle_disprove_mode()
	assert(not wb.disprove_mode, "未完成至少 1 次冲突试跑不得开启无解反证")
	wb.run_experiment_trial()
	assert(wb.conflict_trials == 1)
	wb.toggle_disprove_mode()
	assert(wb.disprove_mode)
	wb.toggle_card("C1")
	wb.dismiss_keep_draft()
	assert(gr.current_state == GameRootScript.UiState.EXPLORE_CALM)
	assert(scene.book.state.mistakes.is_empty(), "未正式交付不得写入错题")
	# 重开恢复草稿
	scene.open_workbench()
	assert(wb.conflict_trials == 1 and wb.disprove_mode and "C1" in wb.selected_cards)
	wb.toggle_card("D1")
	var bad_res: Dictionary = wb.submit_formal()
	assert(not bad_res.passed and bad_res.reason == "incomplete_or_distractor_proof")
	wb.toggle_card("D1")
	wb.toggle_card("C2")
	var ok_res: Dictionary = wb.submit_formal()
	assert(ok_res.passed and ok_res.reason == "proof_accepted")
	assert(gr.current_state == GameRootScript.UiState.EXPLORE_CALM)
	assert(scene.book.profile().adventure.quest_states.get("WE01", "") == "stage_3_coordinating")

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS UI FSM, InputArbiter, HUD 2.0 touch metrics, Handbook 2.0 single SubViewport, WE01 3-step workbench")
	quit()
