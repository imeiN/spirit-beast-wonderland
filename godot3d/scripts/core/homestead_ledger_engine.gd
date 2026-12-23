extends RefCounted
class_name HomesteadLedgerEngine
# 04A 家园建设与四本账：6×5 屋子通路 BFS 推演 + 四本独立账本 + 第一场集市押金利润试算 + 12 筹公共灯具无解反证。
# 红线（04A）：
# - 零房产评分榜、零真实债务、四本账严格独立绝不混转（绝不能拿个人橡果填公共工程 12 筹预算！）。
# - 地板 6 列（甲..己 = 0..5）× 5 行（1..5 = 0..4），门格固定在丙5 (4,2)、丁5 (4,3) 必留空。
# - 试摆题精确复现：长桌乙丙丁2-3行（用格甲3、戊3），架子戊1己1（取物格戊2）；堆箱乙4、甲4、甲2 断开甲3；只挪甲4 即恢复！
# - 第一场集市精确复现：初始30，进6×3=18，售4×5=20，押金+4 -> 钱箱36，退押后32，库存2×3=6，利润8，总计38；退1完好盒后实有27，余货9，利润6！
# - 公共工程 12 筹精确复现：甲案(2普1宽=11)、乙案(3普1移=11)、两者兼得最低 5+3+3+2=13 > 12 无解！

const COLS: int = 6
const ROWS: int = 5
const COL_NAMES := ["甲", "乙", "丙", "丁", "戊", "己"]
const DOORS := [Vector2i(4, 2), Vector2i(4, 3)] # 丙5, 丁5

# 04A 标准试摆家具占位与使用格
const PRESET_TABLE_CELLS := [
	Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), # 乙2, 丙2, 丁2
	Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)  # 乙3, 丙3, 丁3
]
const PRESET_SHELF_CELLS := [Vector2i(0, 4), Vector2i(0, 5)] # 戊1, 己1
const PRESET_USE_CELLS := {
	"table_west": Vector2i(2, 0),  # 甲3
	"table_east": Vector2i(2, 4),  # 戊3
	"shelf_access": Vector2i(1, 4) # 戊2
}
const DEFAULT_BLOCKING_CRATES := [Vector2i(3, 1), Vector2i(3, 0), Vector2i(1, 0)] # 乙4, 甲4, 甲2

static func cell_label(rc: Vector2i) -> String:
	return "%s%d" % [COL_NAMES[clampi(rc.y, 0, COLS - 1)], rc.x + 1]

static func ensure_homestead_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase4_depth") or not (p.phase4_depth is Dictionary):
		p["phase4_depth"] = {}
	var p4: Dictionary = p.phase4_depth
	if not p4.has("homestead") or not (p4.homestead is Dictionary):
		p4["homestead"] = {
			"active_layout_slot": "normal", # normal | guest
			"layouts": {
				"normal": {"crates": [[3, 1], [1, 0]]}, # 乙4, 甲2（甲4 已挪开，畅通）
				"guest": {"crates": [[3, 1], [3, 0], [1, 0]]} # 试摆题初始隔断草稿
			},
			"saved_model_only": [],
			"engineering_loans": [
				{"id": "LOAN_BOARD", "name": "家园练习木板", "owner": "公用木棚", "status": "in_use"},
				{"id": "LOAN_SCALE", "name": "双盘水尺秤", "owner": "测量台", "status": "returned"},
				{"id": "LOAN_LAMP", "name": "可调低窗灯架", "owner": "照明工坊", "status": "temp_substitute"}
			],
			"market_verified": false,
			"public_works_proposal": ""
		}
	return p4.homestead

static func _to_vec_array(raw: Array) -> Array:
	var out: Array = []
	for item in raw:
		if item is Vector2i:
			out.append(item)
		elif item is Array and item.size() == 2:
			out.append(Vector2i(int(item[0]), int(item[1])))
	return out

# 6×5 屋子从两扇门（丙5、丁5）出发的四向整格 BFS 通路校验
static func check_room_reachability(crates_raw: Array) -> Dictionary:
	var crates: Array = _to_vec_array(crates_raw)
	var blocked := {}
	for t in PRESET_TABLE_CELLS:
		blocked[t] = "table"
	for s in PRESET_SHELF_CELLS:
		blocked[s] = "shelf"
	for c in crates:
		if not (c in DOORS) and not blocked.has(c):
			blocked[c] = "crate"

	var visited := {}
	var queue: Array = []
	for d in DOORS:
		visited[d] = true
		queue.append(d)
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for delta in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var nxt: Vector2i = cur + delta
			if nxt.x < 0 or nxt.x >= ROWS or nxt.y < 0 or nxt.y >= COLS:
				continue
			if blocked.has(nxt) or visited.has(nxt):
				continue
			visited[nxt] = true
			queue.append(nxt)

	var unreachable: Array = []
	for key in PRESET_USE_CELLS.keys():
		var target: Vector2i = PRESET_USE_CELLS[key]
		if not visited.has(target):
			unreachable.append(cell_label(target))

	return {
		"all_reachable": unreachable.is_empty(),
		"unreachable_labels": unreachable,
		"reachable_count": visited.size(),
		"visited_map": visited,
		"message": "从门口（丙5、丁5）可顺畅抵达全部使用格（甲3、戊3、戊2），布局可直接启用！" if unreachable.is_empty() else ("断路提醒：箱子把门口通往 %s 的路隔断了（可挪开甲4 恢复，或先存为「只作模型」）。" % "、".join(unreachable))
	}

static func save_layout(book, slot: String, crates_raw: Array, model_only: bool = false) -> Dictionary:
	var st: Dictionary = ensure_homestead_state(book)
	var chk: Dictionary = check_room_reachability(crates_raw)
	var ser: Array = []
	for v in _to_vec_array(crates_raw):
		ser.append([v.x, v.y])
	if model_only:
		st.saved_model_only.append({"crates": ser, "all_reachable": bool(chk.all_reachable)})
		return {"ok": true, "saved_as_model_only": true, "replaced_live_room": false, "check": chk}
	if not bool(chk.all_reachable):
		return {"ok": false, "reason": "blocked_path", "replaced_live_room": false, "check": chk}
	st.layouts[slot] = {"crates": ser}
	st["active_layout_slot"] = slot
	return {"ok": true, "saved_as_model_only": false, "replaced_live_room": true, "check": chk}

# ========== 四本独立账本与一章核算 ==========
static func summarize_four_ledgers(book) -> Dictionary:
	var st: Dictionary = ensure_homestead_state(book)
	var acorns: int = int(book.state.get("nuts", 0))
	var dust: int = int(book.state.get("dust", 0))
	return {
		"cross_transfer_allowed": false,
		"personal_acorns": acorns,
		"personal_stardust": dust,
		"stardust_motifs_affordable": dust / 5,
		"stardust_remainder": dust % 5,
		"chapter1_mainline_budget": {
			"mainline_acorns": 318,
			"bundle_cost": 15 + 20 + 25 + 60 + 120, # 240
			"mainline_surplus": 318 - 240, # 78
			"mainline_stardust": 28,
			"motifs_at_5_each": 28 / 5, # 5
			"stardust_left": 28 % 5 # 3
		},
		"engineering_loans": st.engineering_loans.duplicate(true)
	}

# ========== 04A 第一场集市精确试算（含退一盒完好商品与损坏边界） ==========
static func simulate_first_market(returned_intact_boxes: int = 0, damaged_return: bool = false) -> Dictionary:
	if damaged_return:
		return {
			"ok": false,
			"requires_new_condition": true,
			"message": "退回商品已损坏，不能再按每盒 3 枚的完好库存估值，必须按新条件重新核算！"
		}
	var start_cash: int = 30
	var bought_boxes: int = 6
	var unit_cost: int = 3
	var sold_boxes: int = 4 - clampi(returned_intact_boxes, 0, 4)
	var unit_price: int = 5
	var deposit_held: int = 4
	var revenue: int = sold_boxes * unit_price
	var cogs: int = sold_boxes * unit_cost
	var profit: int = revenue - cogs
	var cash_after_refund: int = start_cash - (bought_boxes * unit_cost) + revenue
	var cashbox_with_deposit: int = cash_after_refund + deposit_held
	var unsold_boxes: int = bought_boxes - sold_boxes
	var inventory_cost: int = unsold_boxes * unit_cost
	var total_equity: int = cash_after_refund + inventory_cost
	return {
		"ok": true,
		"cashbox_with_deposit": cashbox_with_deposit,
		"deposit_owed": deposit_held,
		"cash_after_refund": cash_after_refund,
		"unsold_boxes": unsold_boxes,
		"inventory_cost": inventory_cost,
		"profit": profit,
		"total_equity": total_equity,
		"message": "钱箱现款 %d（含应退筐押金 %d）；退押后实有现款 %d，余货 %d 盒成本 %d，真实利润 %d，资金+货值共 %d。" % [
			cashbox_with_deposit, deposit_held, cash_after_refund, unsold_boxes, inventory_cost, profit, total_equity
		]
	}

# ========== 04A 12 筹公共灯具工程评估（严禁用个人橡果贴补） ==========
static func evaluate_public_lighting(normal_lamps: int, wide_lamps: int, mobile_lamps: int, budget: int = 12) -> Dictionary:
	var fixed_total: int = normal_lamps + wide_lamps
	var cost: int = normal_lamps * 3 + wide_lamps * 5 + mobile_lamps * 2
	var within_budget: bool = cost <= budget
	var has_three_fixed: bool = fixed_total >= 3
	var satisfies_order1_both_sides: bool = wide_lamps >= 1
	var satisfies_order2_backup: bool = mobile_lamps >= 1
	var min_cost_both: int = 5 + 3 + 3 + 2 # 13
	var can_top_up_with_acorns: bool = false
	var summary := ""
	if not within_budget:
		summary = "总花费 %d 筹超出公共预算 %d 筹！两项全要最低需 %d 筹（5+3+3+2），12 筹内严格无解，且绝不能拿个人橡果填账，须在公共听证会上提议改约束。" % [cost, budget, min_cost_both]
	elif not has_three_fixed:
		summary = "三处站点每站至少需 1 盏固定灯（当前仅 %d 盏固定灯），请先补足三站固定灯。" % fixed_total
	elif satisfies_order1_both_sides and not satisfies_order2_backup:
		summary = "方案甲成立（花费 %d / 余 %d 筹）：远站可同时照清两面告示；但缺移动灯，模拟熄灯时需请邻站暂代。" % [cost, budget - cost]
	elif satisfies_order2_backup and not satisfies_order1_both_sides:
		summary = "方案乙成立（花费 %d / 余 %d 筹）：任一灯熄灭都有移动灯替补；但远站需分两次转动告示。" % [cost, budget - cost]
	else:
		summary = "当前配置花费 %d 筹（余 %d 筹），固定灯 %d 盏，宽灯 %d，移动灯 %d。" % [cost, budget - cost, fixed_total, wide_lamps, mobile_lamps]
	return {
		"ok": within_budget and has_three_fixed,
		"cost": cost,
		"remainder": budget - cost,
		"within_budget": within_budget,
		"has_three_fixed": has_three_fixed,
		"satisfies_order1": satisfies_order1_both_sides,
		"satisfies_order2": satisfies_order2_backup,
		"min_cost_for_both": min_cost_both,
		"can_top_up_with_acorns": can_top_up_with_acorns,
		"message": summary
	}
