extends SceneTree
# 第三阶段方向 C 全量回归测试：
# 05F 风推花车 LC01–LC06 精确 BFS/最短路长核对 + 03C 野外寻踪潜行与三页演进 +
# 02D 3/2/1 签袋与三连未中保底 + 01B 八次长大与三体态 + 3D 秘境门/巡游灵兽/动态地标 + 零节点泄漏。

const Book = preload("res://scripts/book.gd")
const Land = preload("res://scripts/land.gd")
const Cart = preload("res://scripts/core/flower_cart_engine.gd")
const Wild = preload("res://scripts/core/wild_tracking_engine.gd")
const World = preload("res://scripts/core/world_encounter_growth_engine.gd")
const WorldAdvScene = preload("res://ui/world_adventure_layer.tscn")

func _check(cond: bool, msg: String):
	if not cond:
		push_error("FAIL p3c_world_integration: " + msg)
		quit(1)

func _init():
	call_deferred("_run")

func _run():
	var orphans_before: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var b = Book.new()
	b.save_path = "user://test-p3c-world.json"
	b.select("fox")

	# ========== 1. 05F 风推花车 LC01–LC06 全六盘精确复现 ==========
	for board in Cart.BOARDS:
		var bid: String = str(board.id)
		var res: Dictionary = Cart.analyze_board(board.blocks, Cart.START_CELL, 0)
		_check(bool(res.solvable), "%s must be solvable" % bid)
		_check(int(res.min_blows) == int(board.expected_min_blows), "%s min_blows expected %d got %d" % [bid, int(board.expected_min_blows), int(res.min_blows)])
		_check(res.min_blow_routes.size() == int(board.expected_min_blow_routes), "%s min_blow_routes expected %d got %d" % [bid, int(board.expected_min_blow_routes), res.min_blow_routes.size()])
		_check(res.min_blow_lengths == board.expected_blow_lengths, "%s min_blow_lengths expected %s got %s" % [bid, str(board.expected_blow_lengths), str(res.min_blow_lengths)])
		_check(int(res.min_steps) == int(board.expected_min_steps), "%s min_steps expected %d got %d" % [bid, int(board.expected_min_steps), int(res.min_steps)])
		if bid == "LC05":
			_check(int(res.min_steps_blows) == 9, "LC05 shortest distance 16 must require 9 blows, got %d" % int(res.min_steps_blows))

	# 05F 失败动作检验：LC01 拿走丙1 (2,0) -> 整张盘无解
	var lc01_broken: Array = [Vector2i(1, 3), Vector2i(3, 4)]
	var broken_res: Dictionary = Cart.analyze_board(lc01_broken, Cart.START_CELL, 0)
	_check(not bool(broken_res.solvable), "LC01 without 丙1 must be unsolvable")
	# 端花盘兜底不授予「滑道已验证」
	var fb: Dictionary = Cart.deliver_by_hand_fallback(b, "LC02")
	_check(bool(fb.story_continued) and not bool(fb.track_verified), "Hand fallback continues story without track_verified")

	# ========== 2. 03C 野外灵兽寻踪、潜行接近与三页进化 ==========
	_check(Wild.WILD_VISITORS.size() == 6, "03C must have 6 named wild visitors")
	var rush: Dictionary = Wild.evaluate_approach(b, "I01", 5.5, false)
	_check(str(rush.state) == "retreated_to_clue_2" and bool(rush.clues_intact), "Fast approach retreats visitor without destroying clues")
	var wait_ap: Dictionary = Wild.evaluate_approach(b, "I01", 0.0, true)
	_check(str(wait_ap.state) == "approaching_calmly", "wait_calmly brings visitor forward")
	var bad_inv: Dictionary = Wild.attempt_invitation(b, "I01", 1)
	_check(not bool(bad_inv.passed), "Knot 1 wrong for I01")
	var ok_inv: Dictionary = Wild.attempt_invitation(b, "I01", 0, "visit")
	_check(bool(ok_inv.passed), "Knot 5 passes I01")
	_check(bool(Wild.record_collaboration(b, "I01", "c1").ok), "First collab passes")
	_check(bool(Wild.record_collaboration(b, "I01", "c1").duplicate_action), "Duplicate collab must be rejected")
	_check(not bool(Wild.record_resident_trial(b, "I01").ok), "Page 3 trial blocked before 2nd distinct collab")
	_check(bool(Wild.record_collaboration(b, "I01", "c2").ok), "Second distinct collab passes")
	var evo: Dictionary = Wild.record_resident_trial(b, "I01")
	_check(bool(evo.ok) and str(evo.evolved_form) == "帆耳", "I01 evolves to 帆耳 after independent resident trial")
	var tog: Dictionary = Wild.toggle_appearance_and_mode(b, "I01", "base", 1)
	_check(bool(tog.ok) and str(tog.appearance) == "base", "Can freely toggle back to base appearance")
	# 03C 校验：答案索引分布不统一为 0，且升格需第二部 WJ03 前置
	var idxs := {}
	for wv in Wild.WILD_VISITORS:
		idxs[int(wv.correct_idx)] = true
	_check(idxs.size() >= 3, "03C visitors must vary correct_idx across 0/1/2")
	var prom_blocked: Dictionary = Wild.promote_to_part2_squad(b, "I01")
	_check(not bool(prom_blocked.ok) and str(prom_blocked.get("reason", "")) == "wj03_not_unlocked", "Promotion blocked before Part 2 WJ03")
	b.profile().adventure.quest_states["WJ03"] = "completed"
	var prom: Dictionary = Wild.promote_to_part2_squad(b, "I01")
	_check(bool(prom.ok) and str(prom.part2_ec_id) == "EC14" and b.profile().ecology.pacts.has("EC14"), "I01 smoothly promotes to EC14 after WJ03")
	var rel: Dictionary = Wild.release_agreement(b, "I01")
	_check(bool(rel.ok) and bool(rel.footprint_preserved), "Releasing agreement preserves footprints")

	# ========== 3. 02D 世界偶遇精确签袋（Q02 1-2签, Q07 3-5签）与三连未中保底 ==========
	_check(World.ENCOUNTERS.size() == 12, "02D must have 12 encounters Q01-Q12")
	var bag_v: Dictionary = World.build_ticket_bag(b, "valley", ["balancer"], ["Q07"])
	_check(int(bag_v.total_tickets) == 5, "Valley bag (Q02=2 + Q07=3, Q08 excluded) must have 5 tickets, got %d" % int(bag_v.total_tickets))
	var d_slot4: Dictionary = World.draw_encounter(b, "valley", ["balancer"], ["Q07"], 4)
	_check(str(d_slot4.drawn.id) == "Q07" and not bool(d_slot4.via_pity), "Slot 4 must draw Q07")
	# 再抽两次 Q07（不解决，累计 Q02 连续三次符合未中）-> 第四次必须由保底抽中 Q02！
	World.draw_encounter(b, "valley", ["balancer"], ["Q07"], 3)
	World.draw_encounter(b, "valley", ["balancer"], ["Q07"], 5)
	var d_pity: Dictionary = World.draw_encounter(b, "valley", ["balancer"], ["Q07"], 4)
	_check(bool(d_pity.via_pity) and str(d_pity.drawn.id) == "Q02", "4th draw after 3 consecutive misses must pity-guarantee Q02")

	# Q05 移动摊双一号票交替轮换 + 跳过零惩罚
	var r_q05_1: Dictionary = World.resolve_encounter(b, "Q05", "A")
	_check(not bool(r_q05_1.grants_currency_or_xp) and str(b.profile().world_integration.encounters.mobile_stall_last_end) == "bell_market", "Q05 switches next first end to bell_market")
	var r_skip: Dictionary = World.resolve_encounter(b, "Q01", "skip_this_time")
	_check(bool(r_skip.skipped) and not bool(r_skip.grants_currency_or_xp), "skip_this_time is calm and penalty-free")
	# 02D 互斥与抵达锁签验证（在干净新档上校验 Q05/Q06 互斥与抵达未决前锁签）
	var b_ex = Book.new()
	b_ex.select("fox")
	var bag_ex: Dictionary = World.build_ticket_bag(b_ex, "street", ["mobile_stall", "rain_locker"], [])
	_check(bag_ex.candidates.size() == 1, "Mutually exclusive Q05/Q06 must not both enter the same bag")
	var ld1: Dictionary = World.draw_encounter(b_ex, "street", ["mobile_stall"], [])
	var ld2: Dictionary = World.draw_encounter(b_ex, "street", ["mobile_stall"], [])
	_check(bool(ld2.get("locked_replay", false)) and str(ld1.drawn.id) == str(ld2.drawn.id), "Live draw must stay locked per arrival until resolved")
	World.resolve_encounter(b_ex, str(ld1.drawn.id), "skip_this_time")

	# ========== 4. 01B 八次长大、水位与身高分列、木板借不借与双人生路线 ==========
	_check(World.GROWTH_STAGES.size() == 8, "01B must have 8 growth stages")
	var bs: Dictionary = World.set_body_stage(b, "teen")
	_check(is_equal_approx(float(bs.scale), 1.16) and int(bs.water_blue_mark_cm) == 60 and (142 in bs.height_leaf_notches), "Body stage scales to 1.16 while water mark stays 60cm")
	# 01B 里程碑精确按章门槛：A03(bridge_repaired) 不得提前解锁 G02(A06)，A06(boss_defeated) 解锁 G02 但不得提前解锁 G03(A22) 或 G05(C22)
	var b_gr = Book.new()
	b_gr.save_path = "user://test-p3c-growth-gate.json"
	b_gr.select("fox")
	b_gr.state.flags["bridge_repaired"] = true
	_check(not World.is_growth_stage_earned(b_gr, "G02"), "A03 bridge_repaired must NOT unlock G02 (A06)")
	b_gr.state.flags["boss_defeated"] = true
	_check(World.is_growth_stage_earned(b_gr, "G02"), "A06 boss_defeated unlocks G02")
	_check(not World.is_growth_stage_earned(b_gr, "G03"), "A06 boss_defeated must NOT unlock G03 (A22)")
	_check(not World.is_growth_stage_earned(b_gr, "G05"), "A06 boss_defeated must NOT unlock G05 (C22)")
	# 04-成长与经济 / 01H:52：职业徽章与第二部早期 WJ06/12/24 均不得绕过远航四域 D06+E06/F06/G06 里程碑
	for bi in 6:
		b_gr.grant_badge("CX0%d_DONE" % (bi + 1))
	b_gr.set_quest_state("WJ06", "completed")
	b_gr.set_quest_state("WJ12", "completed")
	b_gr.set_quest_state("WJ24", "completed")
	_check(not World.is_growth_stage_earned(b_gr, "G04") and not World.is_growth_stage_earned(b_gr, "G06") and not World.is_growth_stage_earned(b_gr, "G07") and not World.is_growth_stage_earned(b_gr, "G08"), "Profession badges and early Part-2 WJ quests must NEVER bypass 01B voyage growth gates")
	b_gr.profile()["phase5_academy"] = {"tiered_voyage": {"realms_done": {"D06": true, "E06": true, "F06": true, "G06": true}}}
	_check(World.is_growth_stage_earned(b_gr, "G06") and World.is_growth_stage_earned(b_gr, "G07") and World.is_growth_stage_earned(b_gr, "G08"), "D06+E06 / F06 / G06 voyage completion unlocks G06 / G07 / G08")
	var g8: Dictionary = World.unlock_growth_stage(b, "G08")
	_check(int(g8.xiaoman_height_notch) == 104, "G08 adds Xiaoman height notch")
	var pl: Dictionary = World.choose_plank_borrow(b, "keep_for_now")
	_check(not bool(pl.touches_bridge_planks) and str(pl.negative_label) == "", "keep_for_now protects A03 bridge and avoids negative labels")
	var rt1: Dictionary = World.switch_life_route(b, "academy")
	var rt2: Dictionary = World.switch_life_route(b, "roam")
	var rt3: Dictionary = World.switch_life_route(b, "academy")
	_check(not bool(rt3.newly_granted_memento) and rt3.mementos.size() == 2, "Switching life routes preserves mementos without double-granting")

	# ========== 5. 3D 大世界实体集成（8座秘境门 + 6只巡游灵兽 + 花车木槽 + 动态地标） ==========
	b.grant_badge("CX01_MASTER")
	b.profile().living_world.night_market.installed_facilities = ["rain_locker_01"]
	var total_portals: int = 0
	var total_wilds: int = 0
	var ch0_has_cart: bool = false
	for ch_i in 3:
		b.state.chapter = ch_i
		b.sync_legacy_to_v2()
		var land = Land.new()
		root.add_child(land)
		land.build(b)
		var lm = land.world_landmarks_3d
		_check(lm != null, "Land chapter %d must mount WorldLandmarks3D" % ch_i)
		total_portals += lm.portals.size()
		total_wilds += lm.wild_actors.size()
		if ch_i == 0:
			ch0_has_cart = lm.flower_cart_node != null
			_check(lm.dynamic_root.get_child_count() >= 3, "Ch0 dynamic landmarks must show ruler + X06 facility + CX monument")
			# 验证走近秘境门触发 proximity prompt
			var p0_pos: Vector3 = lm.portals[0].pos
			var near_p: Dictionary = lm.find_nearby_interactable(p0_pos + Vector3(1.0, 0.0, 0.0), 4.0)
			_check(str(near_p.get("kind", "")) == "portal" and str(near_p.get("id", "")) == str(lm.portals[0].id), "Walking near 3D portal must trigger prompt")
			# 验证快跑惊退未相识的 I02 野生灵兽
			var w_i02: Dictionary = lm.wild_actors[1]
			lm.tick(w_i02.pos + Vector3(2.0, 0.0, 0.0), 6.0, 0.1, b)
			_check(bool(w_i02.retreated), "Sprinting near unacquainted I02 must make it step back to retreat_pos")
		land.queue_free()
		await process_frame
		await process_frame
	_check(total_portals == 8, "Total physical 3D sanctuary portals across 3 chapters must be 8, got %d" % total_portals)
	_check(total_wilds == 6, "Total physical 3D roaming wild visitors across 3 chapters must be 6, got %d" % total_wilds)
	_check(ch0_has_cart, "Chapter 0 must render physical 3D 05F flower cart meadow track")

	# ========== 6. UI 四页签 + LC01 6吹实玩通关 + save-v2 备份往返 + 零节点泄漏 ==========
	b.state.chapter = 0
	var ui = WorldAdvScene.instantiate()
	root.add_child(ui)
	for tab_i in 4:
		ui.open_world_adventure(b, tab_i)
		await process_frame
		_check_sep16(ui)
	# 在 Tab 0 实际挥扇 6 次跑通 LC01（北、东、北、西、东、北 -> 6 吹 12 格！）
	ui.open_world_adventure(b, 0, "LC01")
	await process_frame
	for dk in ["N", "E", "N", "W", "E", "N"]:
		ui._blow_cart(dk)
	_check(ui.fc_pos == Cart.NURSERY_GOAL and ui.fc_mask == 3 and ui.fc_blows == 6 and ui.fc_steps == 12, "LC01 interactive 6-blow run must finish at 甲5 in 6 blows / 12 steps")
	_check(b.profile().world_integration.flower_cart.verified_boards.has("LC01"), "LC01 verified persisted in book")
	# 改动挡木后通关绝不代认官方 LC02，而是写入 custom_boards；且编辑态屏蔽方向键，非编辑态由 InputArbiter 统一路由（契约 25 §1）
	ui._load_cart_board("LC02")
	ui.fc_edit_mode = true
	_check(not ui.handle_direction_key("N"), "Direction key must be ignored during fc_edit_mode")
	ui._toggle_block_at(Vector2i(0, 0))
	_check(ui.fc_is_custom_edited, "Editing blocks flags custom board")
	ui.fc_edit_mode = false
	var arb := preload("res://scripts/core/input_arbiter.gd").new()
	arb.modal_active = true
	var ev_up := InputEventKey.new()
	ev_up.keycode = KEY_UP
	ev_up.pressed = true
	var arb_cmd: Dictionary = arb.process_event(ev_up)
	_check(str(arb_cmd.get("action", "")) == "modal_dir" and str(arb_cmd.get("dir", "")) == "N", "InputArbiter routes modal direction keys centrally")
	ui.close_panel()
	ui.queue_free()
	await process_frame
	await process_frame

	_check(b.save(), "save-v2 with world_integration must save cleanly")
	var bak_json: String = b.export_backup_json()
	var b2 = Book.new()
	var imp: Dictionary = b2.import_backup_json(bak_json)
	_check(bool(imp.ok) and b2.profile().world_integration.flower_cart.verified_boards.has("LC01"), "Backup SHA-256 round-trip preserves world_integration")
	_check(str(b2.profile().body_stage) == "teen", "Backup preserves 01B body_stage")

	var orphans_after: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphans_after == orphans_before, "Orphan node leak detected: %d -> %d" % [orphans_before, orphans_after])

	print("PASS p3c_world_integration: 05F(LC01-06 exact+6blow run), 03C(6 visitors+stealth+evo+EC14), 02D(3/2/1 bag+pity), 01B(8 stages+3 scales), 3D(8 portals+6 wild+landmarks), orphans=%d->%d" % [orphans_before, orphans_after])
	quit(0)

func _check_sep16(node: Node):
	if node is BoxContainer and node.has_theme_constant_override("separation"):
		_check(node.get_theme_constant("separation") >= 16, "Contract 25 separation >= 16 on %s" % node.name)
	if node is GridContainer:
		if node.has_theme_constant_override("h_separation"):
			_check(node.get_theme_constant("h_separation") >= 16, "Contract 25 h_separation >= 16")
		if node.has_theme_constant_override("v_separation"):
			_check(node.get_theme_constant("v_separation") >= 16, "Contract 25 v_separation >= 16")
	for ch in node.get_children():
		_check_sep16(ch)
