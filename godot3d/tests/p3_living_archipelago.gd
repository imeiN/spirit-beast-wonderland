extends SceneTree
# 第三阶段 · 活态群岛长期日常系统（05A 纸船邮局 / 02C 四季岛历 / 01G 散步 / 04C 借风夜市 / 04E 三班花圃 / 04D 代班 / 05D 防重委托）全量数学与存档回归测试。

const BookScript = preload("res://scripts/book.gd")
const PostScript = preload("res://scripts/core/post_office_engine.gd")
const CalScript = preload("res://scripts/core/calendar_engine.gd")
const MarketScript = preload("res://scripts/core/night_market_engine.gd")
const DelScript = preload("res://scripts/core/delegation_commission_engine.gd")
const LivingScene = preload("res://ui/living_world_layer.tscn")

func _initialize():
	call_deferred("run")

func run():
	var save_path := "user://p3-living-%d.json" % OS.get_process_id()
	var b = BookScript.new()
	b.save_path = save_path
	b.restore()

	# 1. 05A 纸船邮局：12 单 DAG、70 XP 封顶、数学求解与自创题不可拆无解穷举证明
	assert(PostScript.ORDER_IDS.size() == 12, "纸船邮局应有 12 件委托 P01-P12")
	assert(PostScript.is_unlocked(b, "P01") and not PostScript.is_unlocked(b, "P02") and not PostScript.is_unlocked(b, "P12"), "初始仅 P01 解锁")
	var r_p01: Dictionary = PostScript.complete_order(b, "P01")
	assert(bool(r_p01.ok) and int(r_p01.xp_gain) == 20, "P01 首交应得 20 经验")
	assert(PostScript.is_unlocked(b, "P02") and PostScript.is_unlocked(b, "P04") and PostScript.is_unlocked(b, "P05"), "P01 后 P02-P06 应并行解锁")
	assert(not PostScript.is_unlocked(b, "P12"), "未凑齐地址+运输+例外前 P12 不可解锁")
	PostScript.complete_order(b, "P02")
	PostScript.complete_order(b, "P04")
	PostScript.complete_order(b, "P05")
	assert(PostScript.is_unlocked(b, "P07") and PostScript.is_unlocked(b, "P08") and PostScript.is_unlocked(b, "P09") and PostScript.is_unlocked(b, "P12"), "P02/P04/P05 完成后下游与 P12 应解锁")
	var r_p12: Dictionary = PostScript.complete_order(b, "P12", ["我试过", "朋友能用", "我讲得清"], true)
	assert(bool(r_p12.ok) and int(r_p12.total_post_xp) == 70, "邮局总经验应精确封顶 70，实得 %d" % int(r_p12.total_post_xp))
	var r_p12_again: Dictionary = PostScript.complete_order(b, "P12", ["我试过"], true)
	assert(int(r_p12_again.xp_gain) == 0 and int(r_p12_again.total_post_xp) == 70, "重复交付 P12 不得突破 70 封顶")

	# 05A 数学求解核验
	var p3: Dictionary = PostScript.evaluate_p03_beats(2, true)
	assert(int(p3.usable_count) == 3, "P03 两格禁全空必得 3 组暗号")
	var p4_ok: Dictionary = PostScript.evaluate_p04_cargo([4, 1], [3, 2], 5, 4, 2)
	assert(bool(p4_ok.valid) and bool(p4_ok.full_both), "P04 [4,1]+[3,2] 应双满载合法")
	var p5: Dictionary = PostScript.evaluate_p05_dedup(["甲", "乙", "丙", "丁"], ["甲", "乙", "乙", "丁"])
	assert(int(p5.unique_letters) == 3 and p5.missing_seals == ["丙"], "P05 应去重乙并精准找出漏丙")
	var p7: Dictionary = PostScript.evaluate_p07_clocks([{"house_min": 480, "station_min": 485}, {"house_min": 540, "station_min": 547}], 600)
	assert(not bool(p7.is_constant_offset) and int(p7.predicted_station_min) == 609, "P07 10:00 应预测站钟 10:09 (609分)")
	var p8_16: Dictionary = PostScript.evaluate_p08_boats(16, 3, 5)
	assert(p8_16.all_solutions == [[2, 2]], "P08 16格满载应唯一解 [2,2]")
	var p8_31: Dictionary = PostScript.evaluate_p08_boats(31, 3, 5, 7)
	assert(p8_31.all_solutions.size() == 2 and p8_31.filtered_solutions == [[2, 5]], "P08 31格限<=7艘应唯一留 [2,5]")
	var p11: Dictionary = PostScript.evaluate_p11_reach([1, 2, 3, 4], [2], [3, 4])
	assert(p11.always_reachable == [1], "P11 空满船双态无遮挡交集必唯一为 [1]")
	var cp_bad: Dictionary = PostScript.evaluate_custom_boat_puzzle([5, 5], [4, 4, 2])
	assert(bool(cp_bad.exhaustive) and not bool(cp_bad.solvable) and int(cp_bad.total_cap) == 10, "自创题 [5,5] 装不可拆 [4,4,2] 必无解")
	var cp_fix: Dictionary = PostScript.save_custom_puzzle(b, "拆包可行", [5, 5], [4, 4, 1, 1])
	assert(bool(cp_fix.solvable), "拆成 [4,4,1,1] 必可解")

	# 2. 02C 四季岛历 + 01G 无任务出门日
	assert(CalScript.MONTHS.size() == 12, "岛历应有 12 个月 Y01-Y12")
	var fail_flip: Dictionary = CalScript.advance_month(b, -1, false)
	assert(not bool(fail_flip.ok), "未满 2 次不同外出不得自然翻月")
	CalScript.record_outing(b, "trip_a")
	var dup_out: Dictionary = CalScript.record_outing(b, "trip_a")
	assert(not bool(dup_out.added) and int(dup_out.outing_count) == 1, "同一外出成果重复登记只算 1 次")
	CalScript.record_outing(b, "trip_b")
	var ok_flip: Dictionary = CalScript.advance_month(b, -1, false)
	assert(bool(ok_flip.ok) and int(ok_flip.month) == 2, "满 2 次不同外出应翻到第 2 月")
	var y04_3: Dictionary = CalScript.evaluate_y04_tiles([4, 4, 4], 1, 10)
	var y04_4: Dictionary = CalScript.evaluate_y04_tiles([4, 4, 4], 1, 12)
	assert(int(y04_3.covered) == 10 and int(y04_4.min_additional_tile) == 3, "Y04 压叠1格：3×4=10，盖12需第4片最短3")
	var y10_m: Dictionary = CalScript.evaluate_y10_tide_mean([2, null, 4])
	var y10_z: Dictionary = CalScript.evaluate_y10_tide_mean([2, 0, 4])
	assert(int(y10_m.observed_count) == 2 and is_equal_approx(float(y10_m.observed_mean), 3.0), "Y10 [2,空,4] 实测均值必为 3.0")
	assert(int(y10_z.observed_count) == 3 and is_equal_approx(float(y10_z.observed_mean), 2.0), "Y10 [2,0,4] 实测均值必为 2.0")
	CalScript.record_wind_map(b, false, true)
	var y05_no_lm: Dictionary = CalScript.evaluate_y05_cross_year_consequence(b)
	assert(not bool(y05_no_lm.sheep_first_try_ok), "无固定地标风图对岸会反")
	CalScript.record_wind_map(b, true, true)
	var y05_lm: Dictionary = CalScript.evaluate_y05_cross_year_consequence(b)
	assert(bool(y05_lm.sheep_first_try_ok), "带固定地标风图小羊一次摆对")
	CalScript.collect_rubbing(b, "RUB_FOOTPRINT")

	# 3. 04C 借风夜市精确核账 + X06 10 筹街道设施覆盖
	var m_bag: Dictionary = MarketScript.simulate_night_market("emergency_bag", false, false)
	var m_bal: Dictionary = MarketScript.simulate_night_market("balancer", true, false)
	var m_def: Dictionary = MarketScript.simulate_night_market("emergency_bag", true, true)
	assert(bool(m_bag.ok) and int(m_bag.end_cash) == 54 and int(m_bag.final_profit) == 24 and bool(m_bag.balanced), "应急袋线应结余 54 / 利润 24")
	assert(bool(m_bal.ok) and int(m_bal.end_cash) == 56 and int(m_bal.final_profit) == 26 and bool(m_bal.balanced), "匀风轮线应结余 56 / 利润 26")
	assert(bool(m_def.ok) and int(m_def.end_cash) == 56 and int(m_def.final_profit) == 26 and bool(m_def.pickup_slip), "延交线应结余 56 且留寄存条")
	var opt0: Dictionary = MarketScript.optimize_single_shift(6, 4, 2, 0)
	var opt2: Dictionary = MarketScript.optimize_single_shift(6, 4, 2, 2)
	assert(int(opt0.best_fruit) == 4 and int(opt0.best_lantern) == 1 and int(opt0.best_profit) == 11, "无约束单班最优应为 (4,1)=11")
	assert(int(opt2.best_fruit) == 2 and int(opt2.best_lantern) == 2 and int(opt2.best_profit) == 10, "必供2灯单班最优应为 (2,2)=10")
	var st_ok: Dictionary = MarketScript.commit_street_layout(b, "双柜+移动摊", [{"type": "fixed_locker", "pos": 1}, {"type": "fixed_locker", "pos": 4}, {"type": "mobile_cart", "pos": 2}])
	var st_gap: Dictionary = MarketScript.evaluate_street_layout([{"type": "rain_locker", "pos": 1}, {"type": "rain_locker", "pos": 4}], 10)
	var st_bad: Dictionary = MarketScript.evaluate_street_layout([{"type": "fixed_locker", "pos": 0}, {"type": "fixed_locker", "pos": 2}, {"type": "mobile_cart", "pos": 4}], 10)
	assert(bool(st_ok.valid_plan) and int(st_ok.total_cost) == 10 and bool(st_ok.covers_all_6), "X06 (1,4)+移动摊=10筹必全覆盖合法")
	assert(bool(st_gap.valid_gap_report) and int(st_gap.budget_gap) == 2, "X06 双雨棚=12筹缺口2应判为合规议事报告")
	assert(not bool(st_bad.covers_all_6) and not bool(st_bad.valid_plan), "X06 移动摊不可顶替平日固定柜")

	# 4. 04E 三班花圃约束求解（HD01–HD06 精确核验）
	assert(MarketScript.enumerate_garden_solutions([2, 4, 5], [4, 4, 4], true).size() == 1, "HD01 应唯一 1 解")
	assert(MarketScript.enumerate_garden_solutions([3, 0, 7], [4, 4, 4], true).size() == 1, "HD02 应唯一 1 解")
	assert(MarketScript.enumerate_garden_solutions([1, 6, 3], [4, 4, 4], true).size() == 1, "HD03 有保鲜夹应 1 解")
	assert(MarketScript.enumerate_garden_solutions([1, 6, 3], [4, 4, 4], false).size() == 0, "HD03 无保鲜夹必 0 解")
	assert(MarketScript.enumerate_garden_solutions([2, 4, 4], [4, 4, 4], true).size() == 3, "HD04 标准供水精确 3 解")
	assert(MarketScript.enumerate_garden_solutions([2, 4, 4], [4, 2, 4], true).size() == 1, "HD04 中班限水 2 滴精确剩 1 解")
	assert(MarketScript.enumerate_garden_solutions([2, 5, 4], [4, 4, 4], true).size() == 0, "HD05 [2,5,4] 严格 0 解")
	assert(MarketScript.enumerate_garden_solutions([2, 3, 6], [4, 4, 4], true).size() == 3, "HD06 有夹子精确 3 解")
	assert(MarketScript.enumerate_garden_solutions([2, 3, 6], [4, 4, 4], false).size() == 2, "HD06 无夹子精确剩 2 解")
	var hd5_res: Dictionary = MarketScript.complete_garden_order(b, "HD05", [[2, 1], [2, 0], [3, 0]])
	assert(bool(hd5_res.ok) and bool(hd5_res.proved_impossible), "HD05 无解反证应合规结案")
	var hd3_noclip: Dictionary = MarketScript.complete_garden_order(b, "HD03", [[1, 1], [2, 0], [3, 0]], "window_quiet", false, [4, 4, 4])
	assert(not bool(hd3_noclip.ok) and str(hd3_noclip.get("reason", "")) == "clip_required_for_order", "HD03 关夹不得误判为合规无解结案")

	# 5. 04D 小镇代班三态班规（需先首班演练 + 站点专属例外校验）+ 05D 动态防换皮委托与 DY02 分组容量反例
	assert(DelScript.STATION_IDS.size() == 6 and DelScript.COMMISSIONS.size() == 12, "应有 6 处镇民工位与 12 张动态委托底稿")
	DelScript.set_station_policy(b, "starlake", "as_usual")
	var sh_pre: Dictionary = DelScript.run_single_shift(b, "starlake", "none")
	assert(not bool(sh_pre.resident_handled) and str(sh_pre.outcome) == "needs_prior_trial", "未首跑演练前居民不得照旧代班")
	DelScript.record_station_trial(b, "starlake")
	var sh_ok: Dictionary = DelScript.run_single_shift(b, "starlake", "none")
	var sh_stop: Dictionary = DelScript.run_single_shift(b, "starlake", "slot_missing")
	assert(bool(sh_ok.resident_handled) and int(sh_ok.resources_deducted) == 0 and not bool(sh_ok.mastery_forged), "常规代班不扣物资不伪造学习证据")
	assert(not bool(sh_stop.resident_handled) and bool(sh_stop.needs_player), "未约变化必安全停机留证等待玩家")
	DelScript.set_station_policy(b, "starlake", "agreed_exception")
	var sh_wrong_st: Dictionary = DelScript.run_single_shift(b, "starlake", "backside_stake")
	assert(not bool(sh_wrong_st.resident_handled), "非花谷工位不得放行 backside_stake 例外")
	DelScript.set_station_policy(b, "valley", "agreed_exception")
	DelScript.record_station_trial(b, "valley")
	var sh_val_ok: Dictionary = DelScript.run_single_shift(b, "valley", "backside_stake")
	assert(bool(sh_val_ok.resident_handled), "花谷工位应放行约好的 backside_stake 例外")
	assert(not bool(DelScript.evaluate_dy02_fish_tides([3, 3, 1]).feasible), "DY02 [3,3,1] 总量 7<8 必无解")
	assert(not bool(DelScript.evaluate_dy02_fish_tides([4, 3, 1]).feasible), "DY02 [4,3,1] 虽共 8 格但受分组约束仍无解")
	assert(bool(DelScript.evaluate_dy02_fish_tides([3, 4, 1]).feasible) and bool(DelScript.evaluate_dy02_fish_tides([3, 3, 2]).feasible), "DY02 [3,4,1] 与 [3,3,2] 均可行")
	var rec_on: Dictionary = DelScript.recommend_commissions(b, false)
	assert(not rec_on.primary.is_empty() and rec_on.optional.size() <= 2, "推荐必满足 <=1 主目标 + <=2 可忽略")
	var rec_stroll: Dictionary = DelScript.recommend_commissions(b, true)
	assert(bool(rec_stroll.silenced_for_stroll) and rec_stroll.primary.is_empty(), "散步模式应彻底收起委托推荐")
	assert(DelScript.is_reskin_duplicate(DelScript.COMMISSIONS[1], {"fingerprint": "group_slot_capacity_conflict"}), "同结构指纹换皮题必被拦截")
	DelScript.complete_commission(b, "DY02", "audit")

	# 6. UI 5 页签无孤儿渲染 + save-v2 与 .sbwsave.json 备份无损往返
	await process_frame
	var orph0: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var lw_ui = LivingScene.instantiate()
	root.add_child(lw_ui)
	lw_ui.open_living_world(b, 0)
	for ti in 5:
		lw_ui.switch_tab(ti)
		await process_frame
		_assert_sep16(lw_ui)
	lw_ui.close_panel()
	lw_ui.queue_free()
	await process_frame
	await process_frame
	var orph1: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(orph1 <= orph0, "活态群岛 5 页签切换释放存在孤儿节点泄漏: %d -> %d" % [orph0, orph1])

	assert(b.save(), "living_world save-v2 保存失败")
	var b2 = BookScript.new()
	b2.save_path = save_path
	b2.restore()
	assert(int(PostScript.get_state(b2).xp_awarded) == 70, "重载后邮局 70 XP 状态丢失")
	assert(MarketScript.get_garden_state(b2).completed_orders.has("HD05"), "重载后三班花圃 HD05 记录丢失")
	var bjson: String = b2.export_backup_json()
	var b3 = BookScript.new()
	b3.save_path = save_path + ".imp"
	var imp_r: Dictionary = b3.import_backup_json(bjson)
	assert(bool(imp_r.ok) and DelScript.get_commission_state(b3).completed_ids.has("DY02"), "SHA-256 备份导入后 living_world 丢失")

	for p in [save_path, save_path + ".imp"]:
		for suf in ["", ".bak", ".backup", ".tmp"]:
			var fp := ProjectSettings.globalize_path(p + suf)
			if FileAccess.file_exists(fp):
				DirAccess.remove_absolute(fp)

	print("PASS p3_living_archipelago: 05A(12 orders+70XP+custom), 02C(12 months+Y04/Y10/Y05), 04C(54/24+56/26+X06), 04E(HD01-06), 04D(6 stations)+05D(12 DY+DY02), orphans=%d->%d" % [orph0, orph1])
	quit()

func _assert_sep16(node: Node):
	if node is BoxContainer and node.has_theme_constant_override("separation"):
		assert(node.get_theme_constant("separation") >= 16, "Contract 25 violation: separation < 16 on %s" % node.name)
	if node is GridContainer:
		if node.has_theme_constant_override("h_separation"):
			assert(node.get_theme_constant("h_separation") >= 16, "Contract 25 violation: h_separation < 16")
		if node.has_theme_constant_override("v_separation"):
			assert(node.get_theme_constant("v_separation") >= 16, "Contract 25 violation: v_separation < 16")
	for ch in node.get_children():
		_assert_sep16(ch)
