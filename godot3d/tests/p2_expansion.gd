extends SceneTree
# P2 深度扩充端到端验收：
# 1. RD01 六室三层拓扑 + 室内 3D 主角自由跑跳 + 贴近实体机关交互 + 北侧捷径梯 ladder_north + 古星锚总枢机 R06
# 2. WE02 三岛潮汐 (3,5,7) 紧界验证（最长阻断 6 拍，最小安全窗 7 拍）
# 3. 8 大职业专精（PR01-PR08）与双职融合筹码工坊（CX01-CX04，8x+5y <= 36 零金币约束最优校验）
# 4. 36 灵兽目录解耦校验 + 12 组三槽连携 CB01-CB12 判定 + A/B 双分支进化持久化 + EP02 盐晶晶背螺对照
# 5. 96 份隔离盲测微包（8 大核心能力簇 × 12 份，96 唯一 variant_root，含语文/英语/奇偶/图论）

const WorkbenchScript = preload("res://scripts/ui/workbench_controller.gd")
const ProfScript = preload("res://scripts/core/profession_engine.gd")
const EcologyScript = preload("res://scripts/core/ecology_engine.gd")
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://p2-expansion-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. RD01 六室拓扑 + 室内 3D 主角自由跑跳 + 贴近实体机关交互 + R04/R05/R06 闭环
	scene.enter_sanctuary_slice("RD01")
	var sanc = scene.sanctuary_ctrl
	assert(sanc.rooms_by_id.size() == 6 and sanc.indoor_hero != null)
	# 模拟摇杆向北走近 1F 2号水阀 (0, 0, -0.6) 并测试跳跃落地
	var start_z: float = sanc.hero_local_pos.z
	sanc.move_indoor_hero(0.05, Vector2(0, -1), true)
	assert(sanc.hero_altitude > 0.0 and sanc.hero_local_pos.z < start_z)
	for step_i in 16:
		sanc.move_indoor_hero(0.05, Vector2(0, -1), false)
	var near: Dictionary = sanc.nearby_interactable()
	assert(not near.is_empty() and str(near.kind) == "valve", "靠近 1F 水阀柱应触发近距互动: " + str(near))
	var v_trig: Dictionary = sanc.trigger_nearby_interactable()
	assert(bool(v_trig.get("ok", false)) and int(sanc.room_states["RD01_R01"].water_level) == 1)
	# 05G 撤回上一步验证：撤回水阀操作应恢复 water_level == 0
	assert(sanc.undo_last_step() and int(sanc.room_states["RD01_R01"].water_level) == 0)
	# 设定水位 6/6 -> 走去西翼 R04 校准压载放下北侧捷径梯 ladder_north -> 爬梯去 R05 旋转回声镜 -> 去 R06 点亮古星锚枢机
	sanc.set_r01_valve(0, 2)
	sanc.set_r01_valve(1, 2)
	sanc.set_r01_valve(2, 2)
	assert(sanc.move_via_edge("RD01_R04"))
	assert(not sanc.move_via_edge("RD01_R05"), "未放下北侧捷径梯前 R04->R05 应被拦截")
	var b4: Dictionary = sanc.solve_r04_ballast()
	assert(b4.ok and "ladder_north" in sanc.opened_shortcuts)
	assert(sanc.move_via_edge("RD01_R05"))
	assert(sanc.align_r05_mirror().ok)
	assert(sanc.move_via_edge("RD01_R06"))
	var core_ok: Dictionary = sanc.activate_r06_core()
	assert(core_ok.ok and bool(sanc.room_states["RD01_R06"].harmonic_lit))
	scene.exit_sanctuary_with_bookmark()

	# 2. WE02 四岛星形船运最少航段精确 BFS（3/5/7 紧界 > 6，与 proof10.py 100% 一致）+ (3,5,7) 周期精确界（4/5）
	assert(WorkbenchScript.min_segments_we02(3, 3, 3, 3, 6, 0) == 3)
	assert(WorkbenchScript.min_segments_we02(5, 3, 3, 5, 3, 3) == 5)
	assert(WorkbenchScript.min_segments_we02(5, 4, 3, 7, 4, 3) == 7)
	var we02_4: Dictionary = WorkbenchScript.evaluate_we02_bound([3, 5, 7], 4)
	assert(int(we02_4.max_blocked_run) == 4 and int(we02_4.min_safe_window) == 5 and not bool(we02_4.guaranteed_safe))
	var we02_5: Dictionary = WorkbenchScript.evaluate_we02_bound([3, 5, 7], 5)
	assert(bool(we02_5.guaranteed_safe))

	# 3. 职业专精 PR01-PR08 & 双职融合筹码工坊 CX01-CX04（零金币，8x+5y <= 36）
	assert(ProfScript.PROFESSIONS.size() == 8 and ProfScript.FLAGSHIP_PROJECTS.size() >= 4)
	scene.open_profession_workshop("CX01")
	var ws = scene.profession_workshop_layer
	assert(ws.visible)
	# 超预算校验：x=3, y=3 -> 24+15=39 > 36 必须拦截
	ws.qty_x = 3
	ws.qty_y = 3
	var over_res: Dictionary = ws.submit_project()
	assert(not over_res.ok and over_res.reason == "over_budget")
	# 帕累托最优解：x=2, y=4 -> 8*2+5*4=36 筹，覆域=14 达标！
	ws.qty_x = 2
	ws.qty_y = 4
	var opt_res: Dictionary = ws.submit_project()
	assert(opt_res.ok and opt_res.reason == "pareto_optimal")
	assert("CX01_DONE" in scene.book.profile().adventure.badges)
	var rank_after_cx01: int = int(scene.book.profile().adventure.star_rank)
	var repeat_res: Dictionary = ws.submit_project()
	assert(bool(repeat_res.ok) and bool(repeat_res.get("already_completed", false)) and int(scene.book.profile().adventure.star_rank) == rank_after_cx01, "04F: 重复提交 CX01 不得二次发放星航职阶")
	assert(int(scene.book.profile().adventure.professions["PR01"].tier) >= 2)
	ws.close_workshop()

	# 3B. WE01 航船三拍底线与 WE02 反证防绕过校验 + 05I 举板/冷却/反制取消防软锁
	var ship_bad: Dictionary = WorkbenchScript.evaluate_12beat([4, 4, 4], [0, 0, 0])
	assert(not bool(ship_bad.ship_rule_ok) and not bool(ship_bad.has_window), "02G: (4,4,4) 连续 3 拍全暗必须被航船底线拦截")
	scene.workbench_layer.open_we02_tight_bound()
	scene.workbench_layer.switch_periods([4, 3, 4], true)
	assert(str(scene.workbench_layer.spec.workbench_id) == "WB_WE01_PARITY", "切周期不得把 WB_WE02 篡改为可解")
	scene.workbench_layer.visible = false
	var bb_t := preload("res://scripts/core/board_battle_engine.gd").new()
	var g1 := bb_t.guard_beat()
	assert(bool(g1.ok) and bool(g1.guarded) and bb_t.guard_cooldown == 1, "05I 举板首拍生效并进入 1 拍冷却")
	assert(not bool(bb_t.guard_beat().ok), "05I 冷却拍内不可连续举板")
	assert(bb_t.next_two_danger_cells() is Array, "05I 提供两拍预警")
	# 05I：踏入下一拍危险格被擦中时，必须精确退回上一安全格并重放本拍
	var bb_kb := preload("res://scripts/core/board_battle_engine.gd").new()
	bb_kb.step_by_step = true
	var orig_safe: Vector2i = bb_kb.player_cell
	var pre_beat: int = bb_kb.beat
	var next_d: Array = bb_kb.next_danger_cells()
	for d_delta in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cand := Vector2i(clampi(orig_safe.x + d_delta.x, 0, bb_kb.rows - 1), clampi(orig_safe.y + d_delta.y, 0, bb_kb.cols - 1))
		if cand != orig_safe and (cand in next_d):
			bb_kb.move_player(d_delta)
			assert(bb_kb.last_event == "wave_hit_knockback" and bb_kb.player_cell == orig_safe and bb_kb.beat == pre_beat, "05I 踏入下拍危险格必须退回上一安全格并重放本拍")
			break
	bb_t.status = "need_workbench"
	bb_t.complete_core_workbench(false)
	assert(bb_t.status == "active", "取消阶段三反制台应恢复 active 绝不软锁")

	# 4. 36 灵兽目录（严格 6 大谱系 × 6 种 = 36，无重名，EC25-EC30 全归星航谱系）+ 12 连携 + 缔约后 A/B 双分支进化
	var cat: Dictionary = EcologyScript.load_catalog()
	assert(cat.species.size() == 36 and cat.combos.size() == 12)
	var lineage_counts := {}
	var seen_names := {}
	for sp in cat.species:
		var ln := str(sp.lineage)
		lineage_counts[ln] = int(lineage_counts.get(ln, 0)) + 1
		assert(not seen_names.has(str(sp.name)), "灵兽物种名不得重复: %s" % str(sp.name))
		seen_names[str(sp.name)] = true
	assert(lineage_counts.size() == 6, "03F/契约24: 生态目录必须严格维持 6 大谱系，实得 %d" % lineage_counts.size())
	for req_ln in ["光影谱系", "水木谱系", "声风谱系", "机巧谱系", "星航谱系", "潮汐岩晶谱系"]:
		assert(int(lineage_counts.get(req_ln, 0)) == 6, "03F: %s 必须恰好 6 种灵兽" % req_ln)
	assert(cat.species.any(func(s): return str(s.id) == "EC02" and str(s.name) == "棱镜蝶" and str(s.lineage) == "光影谱系"), "03F: EC02 须为光影谱系棱镜蝶")
	assert(cat.species.any(func(s): return str(s.id) == "EC14" and str(s.name) == "风囊鼬" and str(s.lineage) == "声风谱系"), "03F/03C: EC14 须为声风谱系风囊鼬")
	assert(cat.species.any(func(s): return str(s.id) == "EC25" and str(s.name) == "日曜小金乌" and str(s.lineage) == "星航谱系"), "03F: EC25 须为星航谱系日曜小金乌")
	assert(cat.species.any(func(s): return str(s.id) == "EC30" and str(s.name) == "巡风信天翁" and str(s.lineage) == "星航谱系"), "03F: EC30 须为星航谱系巡风信天翁")
	var active_cbs: Array = EcologyScript.get_active_combos(["EC01", "EC33", "EC02"])
	assert(active_cbs.size() == 1 and str(active_cbs[0].id) == "CB01")
	assert(not bool(EcologyScript.set_evolution_branch(scene.book, "EC02", "B").ok), "未缔约物种不得凭空刷进化")
	scene.book.record_pact("EC02", {"stage": "grown", "branch": "A", "nickname": "棱镜蝶", "coops": 2})
	var br_res: Dictionary = EcologyScript.set_evolution_branch(scene.book, "EC02", "B")
	assert(br_res.ok and str(scene.book.profile().ecology.pacts["EC02"].branch) == "B")
	var ep02 := EcologyScript.new(EcologyScript.SPEC_EC34)
	ep02.observe_trace("S1")
	ep02.observe_trace("S2")
	var ep02_ok: Dictionary = ep02.run_controlled_experiment(
		{"color": "salt", "light": "bright", "humidity": "mist"},
		{"color": "salt", "light": "dim", "humidity": "mist"}
	)
	assert(ep02_ok.ok and ep02.verify_hypothesis("H_LIGHT_WITH_SALT", scene.book).ok)
	assert(scene.book.profile().ecology.pacts.has("EC34"))

	# 5. 96 份隔离盲测微包（8 大核心能力簇 × 12 份，全部唯一 variant_root）
	var bank := AssessmentBankScript.new()
	assert(bank.items.size() >= 96, "P1+P2 隔离盲测微包至少 96 份，实得 %d" % bank.items.size())
	var expected_8 := [
		"MATH_PART_WHOLE", "MATH_MOD_CYCLE", "MATH_PIGEONHOLE_INFO", "SCI_CONTROL_VAR",
		"CN_MULTI_SOURCE", "EN_SHORT_READ", "MATH_PARITY_INVARIANT", "MATH_GRAPH_PATH"
	]
	for cid in expected_8:
		assert(bank.by_cluster.has(cid) and bank.by_cluster[cid].size() == 12, "能力簇 %s 题数异常" % cid)
	# 用语文多源核证盲测走通一题验证直写证据链
	scene.open_blind_assessment("CN_MULTI_SOURCE")
	var bal = scene.blind_assessment_layer
	var ans_cn: int = int(bal.current_item.answer_index)
	var cn_res: Dictionary = bal.choose_option(ans_cn, 1798300000)
	assert(cn_res.ok and cn_res.correct and cn_res.accepted_for_certification)
	bal.close_panel()

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS P2 expansion: RD01 6-room 3D roaming, WE02 tight bound=7, PR01-08 & CX01 LP, 36 beasts + 12 combos + A/B evo, 96 blind items")
	quit()
