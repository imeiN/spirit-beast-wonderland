extends RefCounted
class_name FlowerCartEngine
# 05F 风推花车与自造滑道：5×5 木槽四向风推物理与精确 BFS 最优吹数/最短路长求解器。
# 棋盘坐标：行 甲..戊 (0..4) 向南，列 1..5 (0..4) 向东，叶柄指北固定。
# 固定关键格：
# - 树屋出车口：戊1 = (4, 0)
# - 低窗拓印点：丙2 = (2, 1)  (bit 1)
# - 小铃拓印点：丁4 = (3, 3)  (bit 2)
# - 苗圃收车口：甲5 = (0, 4)  (需同时收齐低窗与小铃后停入才算完成)
# 六张实地试盘审阅基准（05F 原表精确复现）：
# - LC01: 乙4,丙1,丁5 -> 最少 6 吹 (2条, 均为 12 格)
# - LC02: 甲3,丙5,丁2,戊4 -> 最少 7 吹 (1条, 14 格)
# - LC03: 乙2,丁3,戊3,戊5 -> 最少 7 吹 (2条, 均为 12 格)
# - LC04: 乙1,丙3,丙4,戊5 -> 最少 7 吹 (2条, 12 格与 14 格)
# - LC05: 乙3,丙1,丁5,戊4 -> 最少 8 吹 (2条, 均为 18 格); 最短距离 16 格 (需 9 吹)
# - LC06: 乙2,丙4,戊3 -> 最少 10 吹 (3条, 14/18/20 格)

const GRID_N: int = 5
const ROW_NAMES := ["甲", "乙", "丙", "丁", "戊"]
const START_CELL := Vector2i(4, 0)     # 戊1
const LOW_WINDOW := Vector2i(2, 1)     # 丙2
const LITTLE_BELL := Vector2i(3, 3)    # 丁4
const NURSERY_GOAL := Vector2i(0, 4)   # 甲5

const DIRS := {
	"N": Vector2i(-1, 0),
	"E": Vector2i(0, 1),
	"S": Vector2i(1, 0),
	"W": Vector2i(0, -1)
}
const DIR_ORDER := ["N", "E", "S", "W"]
const DIR_LABELS := {"N": "北", "E": "东", "S": "南", "W": "西"}

const BOARDS := [
	{
		"id": "LC01",
		"name": "小鹿的第一把扇子",
		"blocks": [Vector2i(1, 3), Vector2i(2, 0), Vector2i(3, 4)], # 乙4, 丙1, 丁5
		"focus": "让路过变成停靠，回程有两个等长选择。",
		"expected_min_blows": 6,
		"expected_min_blow_routes": 2,
		"expected_blow_lengths": [12, 12],
		"expected_min_steps": 12
	},
	{
		"id": "LC02",
		"name": "折返的台阶",
		"blocks": [Vector2i(0, 2), Vector2i(2, 4), Vector2i(3, 1), Vector2i(4, 3)], # 甲3, 丙5, 丁2, 戊4
		"focus": "停进小铃后必须把刚走过的一段折返回来，才能拿到最少吹数。",
		"expected_min_blows": 7,
		"expected_min_blow_routes": 1,
		"expected_blow_lengths": [14],
		"expected_min_steps": 14
	},
	{
		"id": "LC03",
		"name": "轮印绕到背面",
		"blocks": [Vector2i(1, 1), Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 4)], # 乙2, 丁3, 戊3, 戊5
		"focus": "先向东试，比较两条同样短的收尾路线。",
		"expected_min_blows": 7,
		"expected_min_blow_routes": 2,
		"expected_blow_lengths": [12, 12],
		"expected_min_steps": 12
	},
	{
		"id": "LC04",
		"name": "谁先听见花开",
		"blocks": [Vector2i(1, 0), Vector2i(2, 2), Vector2i(2, 3), Vector2i(4, 4)], # 乙1, 丙3, 丙4, 戊5
		"focus": "两条同样少吹的路，先到低窗与先到小铃的总路长不同。",
		"expected_min_blows": 7,
		"expected_min_blow_routes": 2,
		"expected_blow_lengths": [12, 14],
		"expected_min_steps": 12
	},
	{
		"id": "LC05",
		"name": "小鹿和河狸打赌",
		"blocks": [Vector2i(1, 2), Vector2i(2, 0), Vector2i(3, 4), Vector2i(4, 3)], # 乙3, 丙1, 丁5, 戊4
		"focus": "小鹿想少挥扇子（8吹/18格），河狸想少磨轮子（9吹/16格）。",
		"expected_min_blows": 8,
		"expected_min_blow_routes": 2,
		"expected_blow_lengths": [18, 18],
		"expected_min_steps": 16
	},
	{
		"id": "LC06",
		"name": "三封不同的走法",
		"blocks": [Vector2i(1, 1), Vector2i(2, 3), Vector2i(4, 2)], # 乙2, 丙4, 戊3
		"focus": "三人同样 10 吹，路长却分别是 14、18、20 格，不能只对着一张图验收。",
		"expected_min_blows": 10,
		"expected_min_blow_routes": 3,
		"expected_blow_lengths": [14, 18, 20],
		"expected_min_steps": 14
	}
]

static func cell_label(rc: Vector2i) -> String:
	return "%s%d" % [ROW_NAMES[clampi(rc.x, 0, GRID_N - 1)], rc.y + 1]

static func is_protected_cell(rc: Vector2i) -> bool:
	return rc == START_CELL or rc == LOW_WINDOW or rc == LITTLE_BELL or rc == NURSERY_GOAL

static func _block_bitmask(blocks: Array) -> int:
	var mask: int = 0
	for b in blocks:
		var rc: Vector2i = b if (b is Vector2i) else Vector2i(int(b[0]), int(b[1]))
		if rc.x >= 0 and rc.x < GRID_N and rc.y >= 0 and rc.y < GRID_N and not is_protected_cell(rc):
			mask |= (1 << (rc.x * GRID_N + rc.y))
	return mask

static func slide_once(blocks_mask: int, pos: Vector2i, dir_key: String) -> Dictionary:
	var delta: Vector2i = DIRS.get(dir_key, Vector2i.ZERO)
	if delta == Vector2i.ZERO:
		return {"moved": false, "to": pos, "steps": 0, "path": []}
	var cur: Vector2i = pos
	var path: Array = []
	var steps: int = 0
	while true:
		var nxt: Vector2i = cur + delta
		if nxt.x < 0 or nxt.x >= GRID_N or nxt.y < 0 or nxt.y >= GRID_N:
			break
		if (blocks_mask & (1 << (nxt.x * GRID_N + nxt.y))) != 0:
			break
		cur = nxt
		steps += 1
		path.append(cur)
	return {"moved": steps > 0, "to": cur, "steps": steps, "path": path}

static func apply_stop_stamp(pos: Vector2i, visited_mask: int) -> int:
	var m: int = visited_mask
	if pos == LOW_WINDOW:
		m |= 1
	if pos == LITTLE_BELL:
		m |= 2
	return m

static func _state_id(rc: Vector2i, mask: int) -> int:
	return ((rc.x * GRID_N + rc.y) << 2) | (mask & 3)

static func _is_goal(rc: Vector2i, mask: int) -> bool:
	return rc == NURSERY_GOAL and (mask & 3) == 3

# 精确双目标求解器：
# 1) BFS 求最少吹数 min_blows 及所有达到 min_blows 的全部方向序列与各自总路长；
# 2) Dijkstra 求最短总路长 min_steps 及达到 min_steps 的最少吹数。
static func analyze_board(blocks: Array, start_pos: Vector2i = START_CELL, start_mask: int = 0) -> Dictionary:
	var bmask: int = _block_bitmask(blocks)
	var init_mask: int = apply_stop_stamp(start_pos, start_mask)
	var init_sid: int = _state_id(start_pos, init_mask)

	# 预计算 100 个状态的邻接表
	var transitions: Array = []
	transitions.resize(100)
	for r in GRID_N:
		for c in GRID_N:
			var rc := Vector2i(r, c)
			var cell_bit: int = 1 << (r * GRID_N + c)
			for vm in 4:
				var sid: int = _state_id(rc, vm)
				var edges: Array = []
				if (bmask & cell_bit) == 0:
					for dk in DIR_ORDER:
						var sl: Dictionary = slide_once(bmask, rc, dk)
						if bool(sl.moved):
							var to_rc: Vector2i = sl.to
							var nmask: int = apply_stop_stamp(to_rc, vm)
							edges.append({
								"dir": dk,
								"to_sid": _state_id(to_rc, nmask),
								"to_rc": to_rc,
								"to_mask": nmask,
								"steps": int(sl.steps)
							})
				transitions[sid] = edges

	# 1. BFS 寻找最少吹数与全部最优路径
	var dist_blows: PackedInt32Array = PackedInt32Array()
	dist_blows.resize(100)
	dist_blows.fill(-1)
	var parents: Array = []
	parents.resize(100)
	for i in 100:
		parents[i] = []

	var queue: Array = [init_sid]
	dist_blows[init_sid] = 0
	var goal_sid: int = _state_id(NURSERY_GOAL, 3)
	var head: int = 0
	while head < queue.size():
		var u: int = int(queue[head])
		head += 1
		var du: int = dist_blows[u]
		if dist_blows[goal_sid] >= 0 and du >= dist_blows[goal_sid]:
			continue
		for e in transitions[u]:
			var v: int = int(e.to_sid)
			if dist_blows[v] == -1:
				dist_blows[v] = du + 1
				parents[v].append({"from": u, "dir": str(e.dir), "steps": int(e.steps)})
				queue.append(v)
			elif dist_blows[v] == du + 1:
				parents[v].append({"from": u, "dir": str(e.dir), "steps": int(e.steps)})

	var min_blows: int = dist_blows[goal_sid]
	if min_blows < 0:
		return {
			"solvable": false,
			"min_blows": -1,
			"min_blow_routes": [],
			"min_blow_lengths": [],
			"min_steps": -1,
			"min_steps_blows": -1,
			"min_steps_route": []
		}

	var blow_routes: Array = []
	_collect_paths(goal_sid, init_sid, parents, [], 0, blow_routes, 32)
	var blow_lengths: Array = []
	for rt in blow_routes:
		blow_lengths.append(int(rt.steps))
	blow_lengths.sort()

	# 2. Dijkstra 寻找最短总路长（同路长下最少吹数）
	var best_steps: PackedInt32Array = PackedInt32Array()
	best_steps.resize(100)
	best_steps.fill(999999)
	var best_steps_blows: PackedInt32Array = PackedInt32Array()
	best_steps_blows.resize(100)
	best_steps_blows.fill(999999)
	var prev_step: Array = []
	prev_step.resize(100)
	var visited: Array = []
	visited.resize(100)
	visited.fill(false)

	best_steps[init_sid] = 0
	best_steps_blows[init_sid] = 0
	for _iter in 100:
		var u: int = -1
		var best_s: int = 999999
		var best_b: int = 999999
		for s in 100:
			if not bool(visited[s]):
				if best_steps[s] < best_s or (best_steps[s] == best_s and best_steps_blows[s] < best_b):
					best_s = best_steps[s]
					best_b = best_steps_blows[s]
					u = s
		if u < 0 or best_s >= 999999:
			break
		visited[u] = true
		for e in transitions[u]:
			var v: int = int(e.to_sid)
			var ns: int = best_steps[u] + int(e.steps)
			var nb: int = best_steps_blows[u] + 1
			if ns < best_steps[v] or (ns == best_steps[v] and nb < best_steps_blows[v]):
				best_steps[v] = ns
				best_steps_blows[v] = nb
				prev_step[v] = {"from": u, "dir": str(e.dir)}

	var step_route: Array = []
	var cur_s: int = goal_sid
	while cur_s != init_sid and prev_step[cur_s] != null:
		var rec: Dictionary = prev_step[cur_s]
		step_route.push_front(str(rec.dir))
		cur_s = int(rec.from)

	return {
		"solvable": true,
		"min_blows": min_blows,
		"min_blow_routes": blow_routes,
		"min_blow_lengths": blow_lengths,
		"min_steps": best_steps[goal_sid],
		"min_steps_blows": best_steps_blows[goal_sid],
		"min_steps_route": step_route
	}

static func _collect_paths(u: int, start_sid: int, parents: Array, dirs_rev: Array, steps_acc: int, out: Array, limit: int):
	if out.size() >= limit:
		return
	if u == start_sid:
		var seq: Array = dirs_rev.duplicate()
		seq.reverse()
		out.append({"dirs": seq, "steps": steps_acc})
		return
	for p in parents[u]:
		dirs_rev.append(str(p.dir))
		_collect_paths(int(p.from), start_sid, parents, dirs_rev, steps_acc + int(p.steps), out, limit)
		dirs_rev.pop_back()

# 模拟完整路线并输出 05F 要求的三种清晰回音：
# - solved_optimal / solved_non_optimal
# - stuck_now（原盘有解，但眼下位置回不去了）
# - board_unsolvable（整张盘无解，如 LC01 拿走丙1）
static func evaluate_session(blocks: Array, pos: Vector2i, visited_mask: int, blows_used: int, steps_used: int) -> Dictionary:
	var whole: Dictionary = analyze_board(blocks, START_CELL, 0)
	if _is_goal(pos, visited_mask):
		var is_min_blow: bool = int(whole.min_blows) == blows_used
		var is_min_step: bool = int(whole.min_steps) == steps_used
		var msg := ""
		if is_min_blow and is_min_step:
			msg = "花车稳稳停进苗圃！你同时达到了最少吹数（%d 吹）与最短路长（%d 格）！" % [blows_used, steps_used]
		elif is_min_blow:
			msg = "花车停进苗圃！达到了最少吹数 %d 吹（总路长 %d 格；最短路长可到 %d 格）。" % [blows_used, steps_used, int(whole.min_steps)]
		elif is_min_step:
			msg = "花车停进苗圃！达到了最短路长 %d 格（共用 %d 吹；最少吹数可到 %d 吹）。" % [steps_used, blows_used, int(whole.min_blows)]
		else:
			msg = "花车成功送达苗圃（%d 吹 / %d 格）！标准交付已通过；还可以再试试最少 %d 吹或最短 %d 格。" % [blows_used, steps_used, int(whole.min_blows), int(whole.min_steps)]
		return {
			"status": "solved_optimal" if (is_min_blow or is_min_step) else "solved_non_optimal",
			"whole": whole,
			"message": msg
		}
	if not bool(whole.solvable):
		return {
			"status": "board_unsolvable",
			"whole": whole,
			"message": "整张滑道目前无解（比如抽走了关键挡木后，花车只会路过却停不住低窗或小铃）。可装回挡木或改作找错题！"
		}
	var from_here: Dictionary = analyze_board(blocks, pos, visited_mask)
	if not bool(from_here.solvable):
		return {
			"status": "stuck_now",
			"whole": whole,
			"message": "原滑道本来有解，但花车停在 %s 后暂时转不出去了——点「退一步」或「推回树屋起点」重试。" % cell_label(pos)
		}
	return {
		"status": "in_progress",
		"whole": whole,
		"remaining_blows_hint": int(from_here.min_blows),
		"message": "当前停在 %s（%d 吹 / %d 格，低窗:%s 小铃:%s），继续挥扇还能送达苗圃。" % [
			cell_label(pos), blows_used, steps_used,
			"已印" if (visited_mask & 1) != 0 else "未停",
			"已印" if (visited_mask & 2) != 0 else "未停"
		]
	}

static func ensure_cart_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("world_integration") or not (p.world_integration is Dictionary):
		p["world_integration"] = {}
	var wi: Dictionary = p.world_integration
	if not wi.has("flower_cart") or not (wi.flower_cart is Dictionary):
		wi["flower_cart"] = {
			"verified_boards": {},
			"hand_delivered": [],
			"custom_boards": []
		}
	return wi.flower_cart

static func record_board_verified(book, board_id: String, blows: int, steps: int, dirs: Array) -> Dictionary:
	var st: Dictionary = ensure_cart_state(book)
	var prev: Dictionary = st.verified_boards.get(board_id, {})
	var best_b: int = blows if prev.is_empty() else mini(int(prev.get("best_blows", blows)), blows)
	var best_s: int = steps if prev.is_empty() else mini(int(prev.get("best_steps", steps)), steps)
	st.verified_boards[board_id] = {
		"verified": true,
		"best_blows": best_b,
		"best_steps": best_s,
		"last_dirs": dirs.duplicate()
	}
	return st.verified_boards[board_id]

static func save_custom_board(book, title: String, blocks: Array, blows: int = 0, steps: int = 0) -> Dictionary:
	var st: Dictionary = ensure_cart_state(book)
	var analysis: Dictionary = analyze_board(blocks, START_CELL, 0)
	var ser_blocks: Array = []
	for b in blocks:
		var rc: Vector2i = b if (b is Vector2i) else Vector2i(int(b[0]), int(b[1]))
		ser_blocks.append([rc.x, rc.y])
	var rec := {
		"id": "CUSTOM_%d" % (st.custom_boards.size() + 1),
		"title": title,
		"blocks": ser_blocks,
		"solvable": bool(analysis.solvable),
		"min_blows": int(analysis.min_blows),
		"min_steps": int(analysis.min_steps),
		"player_blows": blows,
		"player_steps": steps
	}
	st.custom_boards.append(rec)
	if st.custom_boards.size() > 16:
		st.custom_boards = st.custom_boards.slice(st.custom_boards.size() - 16)
	return rec

# 05F 兜底：实在不想玩滑道可以直接端花盘送花，推进故事但不授予「滑道已验证」
static func deliver_by_hand_fallback(book, board_id: String) -> Dictionary:
	var st: Dictionary = ensure_cart_state(book)
	if not (board_id in st.hand_delivered):
		st.hand_delivered.append(board_id)
	return {
		"ok": true,
		"story_continued": true,
		"track_verified": st.verified_boards.has(board_id),
		"message": "你端起花盘直接把花送到低窗与苗圃，故事继续推进！（需在滑道里真跑通才记「滑道已验证」）"
	}
