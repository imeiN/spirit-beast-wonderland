extends RefCounted
class_name NightMarketEngine
# 04C 借风夜市与镇子扩建（试算筹码三班核账 + X06 10筹公共街道覆盖）+ 04E 三班花圃约束求解器（HD01–HD06）。
# 严禁真实金币消费或个人橡果填公共预算；离线零亏空。

const FRUIT_COST: int = 2
const FRUIT_PRICE: int = 4
const FRUIT_WIND: int = 1
const LANTERN_COST: int = 3
const LANTERN_PRICE: int = 6
const LANTERN_WIND: int = 2
const DEPOSIT_PER_BASKET: int = 2

const FACILITY_COSTS := {
	"fixed_locker": 4,
	"rain_locker": 6,
	"mobile_cart": 2
}

const GARDEN_ORDERS := {
	"HD01": {"id": "HD01", "title": "HD01 给低窗的三次展示", "targets": [2, 4, 5], "water": [4, 4, 4], "clip": true, "hint": "首班早2晚1、中班早1晚1、末班早2（总用水 9 滴，唯一解）。"},
	"HD02": {"id": "HD02", "title": "HD02 只借一晚大舞台", "targets": [3, 0, 7], "water": [4, 4, 4], "clip": true, "hint": "首班早3、中班空档种晚2、末班早1（6+1=7，空档也要为明班种下！）。"},
	"HD03": {"id": "HD03", "title": "HD03 铃声之前先送到", "targets": [1, 6, 3], "water": [4, 4, 4], "clip": true, "hint": "首班早2晚1夹存1枚，中班早2得 1+3+2=6，末班早3；无保鲜夹严格无解！"},
	"HD04": {"id": "HD04", "title": "HD04 两边都愿意商量", "targets": [2, 4, 4], "water": [4, 4, 4], "clip": true, "hint": "标准供水多解共存；若中班减水至 2 滴，须靠首班晚1+中班早2夹1给末班早3。"},
	"HD05": {"id": "HD05", "title": "HD05 中午多要一枚（无解反证）", "targets": [2, 5, 4], "water": [4, 4, 4], "clip": true, "hint": "总和同 HD01 但中班要 5 枚必占光中班空床无法种晚花，导致末班最多仅 3<4，严格 0 解！"},
	"HD06": {"id": "HD06", "title": "HD06 给来客留一手", "targets": [2, 3, 6], "water": [4, 4, 4], "clip": true, "hint": "中班种晚2，或早1晚1夹存1枚给末班；去掉夹子仍留可行方案。"}
}

const GARDEN_ORDER_IDS := ["HD01", "HD02", "HD03", "HD04", "HD05", "HD06"]

static func _ensure_lw(book) -> Dictionary:
	var prof: Dictionary = book.profile()
	if not prof.has("living_world") or not (prof.living_world is Dictionary):
		prof["living_world"] = {}
	return prof.living_world

static func get_market_state(book) -> Dictionary:
	var lw: Dictionary = _ensure_lw(book)
	if not lw.has("night_market"):
		lw["night_market"] = {"completed_orders": {}, "ledger_runs": [], "street_layout": {}, "installed_facilities": []}
	return lw["night_market"]

static func get_garden_state(book) -> Dictionary:
	var lw: Dictionary = _ensure_lw(book)
	if not lw.has("garden_shifts"):
		lw["garden_shifts"] = {"completed_orders": {}, "care_mode": "window_quiet", "saved_plans": {}}
	return lw["garden_shifts"]

# 04C 三班逐行核账模拟器（严格复现 04C 三个基准账本：emergency_bag 54/24、balancer 56/26、defer_s2 56/26+寄存条）
static func simulate_night_market(wind_device: String = "emergency_bag", accept_extra_s1: bool = false, defer_s2_fruit: bool = false) -> Dictionary:
	var cash: int = 30
	var refundable: int = 0
	var inv_fruit: int = 0
	var ledger: Array = []
	var carried_wind: int = 0
	var pickup_slip: bool = false
	var net_fruit_sold: int = 0
	var net_lantern_sold: int = 0

	ledger.append({"step": "开局", "cash": cash, "refundable": refundable, "inv_cost": 0, "profit": 0})

	# 第一班（正风 6 格）：承诺 3 果 1 灯，可选加单 +1 果
	var s1_f: int = 4 if accept_extra_s1 else 3
	var s1_l: int = 1
	var s1_wind: int = s1_f * FRUIT_WIND + s1_l * LANTERN_WIND
	if s1_wind > 6:
		return {"ok": false, "reason": "s1_over_wind"}
	if wind_device == "emergency_bag":
		carried_wind = mini(1, 6 - s1_wind)
	var s1_cost: int = s1_f * FRUIT_COST + s1_l * LANTERN_COST
	cash -= s1_cost
	ledger.append({"step": "第一班采购制作 %d果%d灯" % [s1_f, s1_l], "cash": cash, "refundable": refundable, "inv_cost": s1_cost, "profit": (cash - refundable) + s1_cost - 30})

	var s1_rev: int = s1_f * FRUIT_PRICE + s1_l * LANTERN_PRICE
	cash += s1_rev + DEPOSIT_PER_BASKET
	refundable += DEPOSIT_PER_BASKET
	net_fruit_sold += s1_f
	net_lantern_sold += s1_l
	ledger.append({"step": "第一班交货并收押筐", "cash": cash, "refundable": refundable, "inv_cost": 0, "profit": (cash - refundable) - 30})

	# 第二班（逆风 4 格）：先退押金
	cash -= DEPOSIT_PER_BASKET
	refundable -= DEPOSIT_PER_BASKET
	ledger.append({"step": "第二班先退筐押", "cash": cash, "refundable": refundable, "inv_cost": 0, "profit": (cash - refundable) - 30})

	var s2_cap: int = 4
	if wind_device == "balancer" or wind_device == "hand_crank":
		s2_cap += 1
	elif wind_device == "emergency_bag":
		s2_cap += carried_wind

	var s2_f: int = 0 if defer_s2_fruit else 1
	var s2_l: int = 2
	if defer_s2_fruit:
		pickup_slip = true
	var s2_wind: int = s2_f * FRUIT_WIND + s2_l * LANTERN_WIND
	if s2_wind > s2_cap:
		return {"ok": false, "reason": "s2_short_wind", "needed": s2_wind, "available": s2_cap}
	var s2_cost: int = s2_f * FRUIT_COST + s2_l * LANTERN_COST
	var s2_rev: int = s2_f * FRUIT_PRICE + s2_l * LANTERN_PRICE
	cash = cash - s2_cost + s2_rev
	net_fruit_sold += s2_f
	net_lantern_sold += s2_l
	ledger.append({"step": "第二班交付 %d果%d灯" % [s2_f, s2_l], "cash": cash, "refundable": refundable, "inv_cost": 0, "profit": (cash - refundable) - 30})

	# 第三班前：X04 退回 1 包完好果干（退 4 筹，按成本 2 入库存）
	cash -= FRUIT_PRICE
	inv_fruit += 1
	net_fruit_sold -= 1
	ledger.append({"step": "第三班前退完好果干1包", "cash": cash, "refundable": refundable, "inv_cost": inv_fruit * FRUIT_COST, "profit": (cash - refundable) + inv_fruit * FRUIT_COST - 30})

	# 第三班（平风 6 格）：新客 3 果 1 灯 + 若延交则补 1 果；先用退回库存（不再耗风干也不再付进价）
	var s3_f_demand: int = 3 + (1 if defer_s2_fruit else 0)
	var s3_l_demand: int = 1
	var reuse_f: int = mini(inv_fruit, s3_f_demand)
	inv_fruit -= reuse_f
	var new_s3_f: int = s3_f_demand - reuse_f
	var s3_wind: int = new_s3_f * FRUIT_WIND + s3_l_demand * LANTERN_WIND
	if s3_wind > 6:
		return {"ok": false, "reason": "s3_over_wind"}
	var s3_cost: int = new_s3_f * FRUIT_COST + s3_l_demand * LANTERN_COST
	var s3_rev: int = s3_f_demand * FRUIT_PRICE + s3_l_demand * LANTERN_PRICE
	cash = cash - s3_cost + s3_rev
	net_fruit_sold += s3_f_demand
	net_lantern_sold += s3_l_demand
	var final_profit: int = (cash - refundable) + inv_fruit * FRUIT_COST - 30
	var check_profit: int = net_fruit_sold * (FRUIT_PRICE - FRUIT_COST) + net_lantern_sold * (LANTERN_PRICE - LANTERN_COST)
	ledger.append({"step": "第三班用旧货1+新制%d果%d灯封账" % [new_s3_f, s3_l_demand], "cash": cash, "refundable": refundable, "inv_cost": inv_fruit * FRUIT_COST, "profit": final_profit})

	return {
		"ok": true,
		"wind_device": wind_device,
		"end_cash": cash,
		"final_profit": final_profit,
		"reconciled_profit": check_profit,
		"balanced": final_profit == check_profit,
		"net_fruit_sold": net_fruit_sold,
		"net_lantern_sold": net_lantern_sold,
		"pickup_slip": pickup_slip,
		"ledger": ledger
	}

# 04C 单班利润极值分析（6 格风，上限 4 果 2 灯：无约束 (4,1)=11；限至少 2 灯 (2,2)=10）
static func optimize_single_shift(wind_cap: int = 6, max_fruit: int = 4, max_lantern: int = 2, min_lantern: int = 0) -> Dictionary:
	var best_profit: int = -1
	var best_pair: Array = [0, 0]
	var table: Array = []
	for l in range(min_lantern, max_lantern + 1):
		var rem_w: int = wind_cap - l * LANTERN_WIND
		if rem_w < 0:
			continue
		var f: int = mini(max_fruit, rem_w / FRUIT_WIND)
		var prof: int = f * (FRUIT_PRICE - FRUIT_COST) + l * (LANTERN_PRICE - LANTERN_COST)
		table.append({"fruit": f, "lantern": l, "profit": prof})
		if prof > best_profit:
			best_profit = prof
			best_pair = [f, l]
	return {"best_fruit": best_pair[0], "best_lantern": best_pair[1], "best_profit": best_profit, "candidates": table}

# 04C X06 公共街道 6 站点（0..5）设施覆盖与 10 筹沙盘校验
static func evaluate_street_layout(facilities: Array, budget: int = 10) -> Dictionary:
	var total_cost: int = 0
	var fixed_covered: Dictionary = {}
	var rain_count: int = 0
	var mobile_count: int = 0
	var fixed_positions: Array = []
	for fac in facilities:
		var ftype: String = str(fac.get("type", ""))
		var pos: int = clampi(int(fac.get("pos", 0)), 0, 5)
		total_cost += int(FACILITY_COSTS.get(ftype, 0))
		if ftype == "fixed_locker" or ftype == "rain_locker":
			fixed_positions.append(pos)
			if ftype == "rain_locker":
				rain_count += 1
			for d in [-1, 0, 1]:
				var p2: int = pos + d
				if p2 >= 0 and p2 <= 5:
					fixed_covered[p2] = true
		elif ftype == "mobile_cart":
			mobile_count += 1
	var covers_all_6: bool = fixed_covered.size() == 6
	var within_budget: bool = total_cost <= budget
	var has_contingency: bool = (mobile_count >= 1) or (rain_count >= 1)
	var valid_plan: bool = covers_all_6 and within_budget and has_contingency
	var valid_gap_report: bool = covers_all_6 and (rain_count >= 2) and (total_cost == 12) and (total_cost - budget == 2)
	return {
		"total_cost": total_cost,
		"budget": budget,
		"budget_gap": maxi(0, total_cost - budget),
		"covered_count": fixed_covered.size(),
		"covers_all_6": covers_all_6,
		"within_budget": within_budget,
		"has_contingency": has_contingency,
		"valid_plan": valid_plan,
		"valid_gap_report": valid_gap_report,
		"fixed_positions": fixed_positions
	}

static func commit_street_layout(book, layout_name: String, facilities: Array) -> Dictionary:
	var ev: Dictionary = evaluate_street_layout(facilities, 10)
	var st: Dictionary = get_market_state(book)
	if bool(ev.valid_plan) or bool(ev.valid_gap_report):
		st.street_layout = {"name": layout_name, "facilities": facilities.duplicate(true), "eval": ev}
		st.completed_orders["X06"] = true
		var inst: Array = []
		for fac in facilities:
			inst.append("%s@%d" % [str(fac.type), int(fac.pos)])
		st.installed_facilities = inst
	return ev

# 04E 三班花圃逐班精确模拟（plans = [[e0,l0], [e1,l1], [e2,0]]）
static func simulate_garden_shifts(plans: Array, targets: Array, water_caps: Array = [4, 4, 4], use_clip: bool = true) -> Dictionary:
	if plans.size() != 3 or targets.size() != 3 or water_caps.size() != 3:
		return {"valid": false, "reason": "bad_shape"}
	var occ_late: int = 0
	var clip_held: int = 0
	var total_water: int = 0
	var trace: Array = []
	for s in 3:
		var e: int = int(plans[s][0])
		var l: int = int(plans[s][1])
		if s == 2 and l > 0:
			return {"valid": false, "reason": "no_late_on_shift3", "shift": s}
		var free_beds: int = 3 - occ_late
		if e < 0 or l < 0 or (e + l) > free_beds:
			return {"valid": false, "reason": "bed_overflow", "shift": s, "free_beds": free_beds}
		var w_used: int = e + l * 2
		if w_used > int(water_caps[s]):
			return {"valid": false, "reason": "water_overflow", "shift": s, "water_used": w_used, "cap": int(water_caps[s])}
		total_water += w_used
		var late_blooms: int = occ_late * 3
		var new_blooms: int = late_blooms + e
		var avail: int = clip_held + new_blooms
		var req: int = int(targets[s])
		if avail < req:
			return {"valid": false, "reason": "shortage", "shift": s, "available": avail, "target": req}
		var need_from_new: int = maxi(0, req - clip_held)
		var surplus_new: int = new_blooms - need_from_new
		var next_clip: int = mini(1, surplus_new) if (use_clip and s < 2) else 0
		trace.append({
			"shift": s + 1,
			"free_beds": free_beds,
			"early": e,
			"late": l,
			"water_used": w_used,
			"bloomed": new_blooms,
			"clip_in": clip_held,
			"delivered": req,
			"clip_out": next_clip
		})
		occ_late = l
		clip_held = next_clip
	return {"valid": true, "total_water": total_water, "trace": trace}

# 04E 精确穷举全部合法三班安排（与 04E 标准表完全一致：HD01=1, HD02=1, HD03=1/0, HD04=3/1, HD05=0, HD06=3/2）
static func enumerate_garden_solutions(targets: Array, water_caps: Array = [4, 4, 4], use_clip: bool = true) -> Array:
	var sols: Array = []
	for e0 in range(0, 4):
		for l0 in range(0, 4 - e0):
			if e0 + 2 * l0 > int(water_caps[0]): continue
			if e0 < int(targets[0]): continue
			for e1 in range(0, 4 - l0):
				for l1 in range(0, 4 - l0 - e1):
					if e1 + 2 * l1 > int(water_caps[1]): continue
					for e2 in range(0, 4 - l1):
						if e2 > int(water_caps[2]): continue
						var plan: Array = [[e0, l0], [e1, l1], [e2, 0]]
						var sim: Dictionary = simulate_garden_shifts(plan, targets, water_caps, use_clip)
						if bool(sim.valid):
							sols.append(plan)
	return sols

static func complete_garden_order(book, order_id: String, plan: Array, care_mode: String = "window_quiet", use_clip_override = null, water_caps_override: Array = []) -> Dictionary:
	if not GARDEN_ORDERS.has(order_id):
		return {"ok": false, "reason": "unknown_order"}
	var spec: Dictionary = GARDEN_ORDERS[order_id]
	var st: Dictionary = get_garden_state(book)
	st.care_mode = care_mode
	var eff_clip: bool = bool(spec.clip) if use_clip_override == null else bool(use_clip_override)
	var eff_water: Array = spec.water if water_caps_override.size() != 3 else water_caps_override
	var sols: Array = enumerate_garden_solutions(spec.targets, eff_water, eff_clip)
	if order_id == "HD05":
		var canonical_sols: Array = enumerate_garden_solutions(spec.targets, spec.water, true)
		var proved_impossible: bool = canonical_sols.is_empty()
		if proved_impossible:
			st.completed_orders["HD05"] = {"proved_impossible": true, "care_mode": care_mode}
		return {"ok": proved_impossible, "proved_impossible": proved_impossible, "solution_count": canonical_sols.size()}
	if sols.is_empty():
		return {
			"ok": false,
			"proved_impossible": false,
			"reason": "clip_required_for_order" if (not eff_clip and bool(spec.clip)) else "infeasible_under_current_toggle",
			"solution_count": 0
		}
	var sim: Dictionary = simulate_garden_shifts(plan, spec.targets, eff_water, eff_clip)
	if bool(sim.valid):
		st.completed_orders[order_id] = {"plan": plan.duplicate(true), "water": int(sim.total_water), "care_mode": care_mode, "use_clip": eff_clip, "water_caps": eff_water.duplicate()}
		st.saved_plans[order_id] = plan.duplicate(true)
	sim["ok"] = bool(sim.valid)
	return sim
