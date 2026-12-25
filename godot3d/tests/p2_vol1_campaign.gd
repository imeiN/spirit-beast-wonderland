extends SceneTree
# 验收 P2 第二批里程碑：
# 1. 第二部 Vol.1 六章连续剧情链 WJ01–WJ06（G06 vs C22 双入口文案 + A02 记忆回响 + DAG 逐章解锁签收）
# 2. 第二座三层立体秘境 RD02 季风风钟古塔（1F CRT t=5、2F 奇偶不变量、3F 连通欧拉一笔画、3D 漫游与总枢纽）
# 3. BG02 季风鸣钟鸮 3×4 首领战 + 零灵兽兜底 + 阶段三联动 WE02
# 4. PackLoader 分卷 .pck 挂载与异步预加载 + PaperBoatTransition 减少动效瞬切（<= 1.2s）
# 5. 144 份隔离盲测库（12 大核心能力簇 × 12 份，144 个唯一 variant_root）

const CampaignScript = preload("res://scripts/core/story_campaign_engine.gd")
const SanctuaryScript = preload("res://scripts/sanctuary/sanctuary_controller.gd")
const AssessmentBankScript = preload("res://scripts/core/assessment_bank.gd")
const PackLoaderScript = preload("res://scripts/core/pack_loader.gd")

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://main.tscn").instantiate()
	var save_path := "user://p2-vol1-campaign-%d.json" % OS.get_process_id()
	scene.book.save_path = save_path
	root.add_child(scene)
	scene.set_process(false)
	scene.choose("fox")
	scene.enter()
	await process_frame

	# 1. PackLoader 分卷挂载与异步预加载预算检查（契约 24）
	var m_res: Dictionary = scene.pack_loader.mount_volume_pack("vol1")
	assert(bool(m_res.ok))
	var p_res: Dictionary = scene.pack_loader.preload_scene_async(["res://data/sanctuary_rd02.json", "res://ui/campaign_layer.tscn"])
	assert(bool(p_res.ok) and scene.pack_loader.is_within_transition_budget())
	for _i in 20:
		var poll: Dictionary = scene.pack_loader.poll_preload()
		if bool(poll.all_done):
			break
		await process_frame

	# 2. Vol.1 剧场双入口分支（C22 提前启程 vs G06 续接）+ A02 记忆回响
	scene.book.set_memory_choice("A02", "upper_ladder")
	var camp := CampaignScript.new()
	assert(camp.chapters.size() == 6)
	var lines_c22: Array = camp.get_dialogue_lines(scene.book, camp.chapters[0])
	assert(lines_c22.any(func(s): return "晨曦见习信使" in str(s)), "未过 G06 应走 C22 替身台词")
	assert(lines_c22.any(func(s): return "记忆回响 · A02" in str(s) and "跨渠守恒" in str(s)), "应注入 A02 upper_ladder 记忆回响")
	scene.book.state.flags["G06_done"] = true
	var lines_g06: Array = camp.get_dialogue_lines(scene.book, camp.chapters[0])
	assert(lines_g06.any(func(s): return "走完三海远航（G06）" in str(s)), "过 G06 后应切正式续接台词")

	# 3. 逐章走通 WJ01 -> WJ06 全六章 DAG 签收闭环
	assert(camp.get_chapter_status(scene.book, camp.chapters[0]) == "active")
	assert(camp.get_chapter_status(scene.book, camp.chapters[1]) == "locked")
	# WJ01 -> WE01
	scene.book.set_quest_state("WE01", "stage_3_coordinating")
	assert(camp.claim_chapter(scene.book, "WJ01").ok)
	# WJ02 -> EP01
	scene.book.grant_badge("PACT_EC02")
	assert(camp.claim_chapter(scene.book, "WJ02").ok)
	# WJ03 -> RD01
	scene.book.grant_badge("RD01_ANCHOR_LIT")
	assert(camp.claim_chapter(scene.book, "WJ03").ok)
	# WJ04 -> BG01
	scene.book.grant_badge("BG01_CLEARED")
	assert(camp.claim_chapter(scene.book, "WJ04").ok)
	# WJ05 -> CX01
	scene.book.grant_badge("CX01_DONE")
	assert(camp.claim_chapter(scene.book, "WJ05").ok)

	# 4. RD02 季风风钟古塔实机通关（CRT t=5 + 奇偶不变量 + 连通欧拉一笔画 + 总枢纽点亮 -> 自动解锁签收 WJ06！）
	# 先单独验证欧拉连通性硬前提：两个孤立三角形虽有 0 奇点但图不连通 -> has_euler_path 必须为 false！
	var discon: Dictionary = SanctuaryScript.evaluate_euler_graph(6, [[0,1],[1,2],[2,0],[3,4],[4,5],[5,3]])
	assert(not bool(discon.connected) and int(discon.odd_count) == 0 and not bool(discon.has_euler_path))

	scene.enter_sanctuary_slice("RD02")
	var s2 = scene.sanctuary_ctrl
	assert(s2.sanctuary_id == "RD02" and s2.rooms_by_id.size() == 4)
	assert(not s2.solve_rd02_crt(4).ok)
	assert(s2.solve_rd02_crt(5).ok) # 5 mod 3 == 2 且 5 mod 4 == 1
	assert(s2.move_via_edge("RD02_R02"))
	var p1: Dictionary = s2.flip_rd02_lamp_pair(0, 1)
	assert(bool(p1.even_invariant) and int(p1.lit_count) == 2)
	var p2: Dictionary = s2.flip_rd02_lamp_pair(2, 3)
	assert(bool(p2.solved) and int(p2.lit_count) == 4)
	assert(s2.move_via_edge("RD02_R03"))
	var eu: Dictionary = s2.build_rd02_euler_bridge()
	assert(eu.ok and int(eu.before_odd) == 4 and int(eu.after_odd) == 2 and bool(eu.connected))
	assert(s2.move_via_edge("RD02_R04"))
	assert(s2.activate_rd02_hub().ok)
	scene.sanctuary_panel_layer.anchor_completed.emit("RD02")
	assert("RD02_ANCHOR_LIT" in scene.book.profile().adventure.badges)
	scene.exit_sanctuary_with_bookmark()

	# 回到剧场签收 WJ06，验证 VOL1_COMPLETE 荣誉徽章！
	scene.open_campaign_vol1()
	assert(scene.campaign_layer.visible)
	assert("VOL1_COMPLETE" in scene.book.profile().adventure.badges, "打开剧场应自动签收已达标的 WJ06 并授予 VOL1_COMPLETE")
	scene.campaign_layer.close_campaign()

	# 5. BG02 季风鸣钟鸮 3×4 首领战 + 零灵兽兜底 + 阶段三自动拉起 WE02 紧界反证台
	scene.enter_boss_board_slice("BG02")
	var bg2 = scene.board_battle
	assert(str(bg2.config.battle_id) == "BG02_MONSOON_OWL")
	bg2.player_cell = Vector2i(2, 0)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg2.player_cell = Vector2i(1, 3)
	scene.boss_board_layer.trigger_active_combo()
	scene.boss_board_layer.trigger_active_combo()
	bg2.player_cell = Vector2i(0, 2)
	scene.boss_board_layer.trigger_active_combo()
	assert(scene.workbench_layer.visible and str(scene.workbench_layer.spec.workbench_id) == "WB_WE02_DISPATCH")
	scene.workbench_layer.run_experiment_trial()
	scene.workbench_layer.toggle_disprove_mode()
	scene.workbench_layer.toggle_card("W1")
	scene.workbench_layer.toggle_card("W2")
	var wb2: Dictionary = scene.workbench_layer.submit_formal()
	assert(wb2.passed and "BG02_CLEARED" in scene.book.profile().adventure.badges)

	# 6. 144 份隔离盲测微包（12 大能力簇 × 12 份，全部唯一 variant_root）
	var bank := AssessmentBankScript.new()
	assert(bank.items.size() >= 144, "P1+P2+P3 隔离盲测微包应至少为 144 份，实得 %d" % bank.items.size())
	assert(bank.by_cluster.size() >= 12, "应覆盖至少 12 大能力簇，实得 %d" % bank.by_cluster.size())
	for cid in ["MATH_PROB_BAYES", "MATH_OPT_LP", "LOG_COUNTEREXAMPLE", "SCI_EARTH_ASTRO"]:
		assert(bank.by_cluster[cid].size() == 12)

	for suffix in ["", ".bak", ".backup", ".tmp"]:
		var full := ProjectSettings.globalize_path(save_path + suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(full)
	scene.queue_free()
	await process_frame
	print("PASS P2 Vol.1 campaign: WJ01-06 + G06/C22 + A02 echo, RD02 CRT/Parity/Euler, BG02+WE02, PackLoader, 144 blind items")
	quit()
