extends RefCounted
class_name WindWellEngine
# 05C 旧风井与吞风匣：九室检修层图论推演 + 精确 10步/12步 BFS + Z08 吞风匣三段首领引擎。
# 房间布局（3×3，北排无横向门）：
#   Z07 西风眼    Z08 吞风匣    Z09 东风眼
#   Z05 涨水室    Z04 绞盘厅    Z06 回钩轨
#   Z02 织影房    Z01 南井口    Z03 试轮间
# 核心数学锚点（05C）：
# - 滑道开放最短步数 = 10 步（Z01→Z02→Z05→Z07→Z04→Z01→Z03→Z06→Z09→Z04→Z08 等镜像解）
# - 两条滑道全部封闭最短步数 = 12 步
# - Z08 第二段风量账（来风 5,2,4 / 需求 3,4,3 / 袋限 2 / 拍末清空）：唯一存法 拍1存2回0、拍2存0回0、拍3存0回1
# - Z08 第三段旧回路反证（来风 4,2,5 / 需求 3,4,3）：前两拍总来风 6 < 需求 7，严格无解！
#   可调回叶片顺序或经第二站居民同意改为 3,3,4（拍1存1回0、拍2存0回0、拍3存0回1）。

const ROOMS := {
	"Z01": {"name": "南井口", "row": 2, "col": 1, "tool": "well_sign", "prompt": "三根带子朝井里吸，其中一根系在风车轴上。先停试验轴再看哪两根仍动？", "options": ["先停试验轴，指出仍有气流的两口", "不停试验轴直接全堵上"], "correct": 0},
	"Z02": {"name": "织影房", "row": 2, "col": 0, "tool": "west_shadow_plate", "prompt": "固定底片，如何翻面让两半圆合成整圆且三角刻痕在左？", "options": ["只合圆不管三角在右", "翻面合圆并让三角刻痕落在左侧"], "correct": 1},
	"Z03": {"name": "试轮间", "row": 2, "col": 2, "tool": "east_test_gear", "prompt": "入口顺转、出口也要顺转。在两只外啮合轮之间插入几只中间轮？", "options": ["插 1 只（共三轮，奇数中间轮同向）", "插 2 只（共四轮，偶数中间轮反向）"], "correct": 0},
	"Z04": {"name": "绞盘厅", "row": 1, "col": 1, "tool": "south_ladder", "prompt": "放下通往南井口的竖梯，并核对头顶东西两块风印槽。", "options": ["先跳过南梯", "放下南梯并核对双印槽"], "correct": 1},
	"Z05": {"name": "涨水室", "row": 1, "col": 0, "tool": "water_line", "prompt": "水面在第 2 格，闸要到第 7 格。用 2 格杯和 3 格杯怎样精准加水？", "options": ["只用 2 格杯重复装（永远偶数到不了 7）", "2 格杯与 3 格杯各装 1 次（2+2+3=7）"], "correct": 1},
	"Z06": {"name": "回钩轨", "row": 1, "col": 2, "tool": "trip_strip", "prompt": "载货车经过时两块表都响。下一趟跑什么车才能找出「只数货」的实载计？", "options": ["跑一趟空车，不响的那块就是实载计", "再跑一趟载货车"], "correct": 0},
	"Z07": {"name": "西风眼", "row": 0, "col": 0, "tool": "west_seal", "req": ["west_shadow_plate", "water_line"], "prompt": "把影板扣在水线第 2 格起点上，向上数 5 个间隔（到第 7 格）放风！", "options": ["从 0 刻度重数 5 格", "起点对齐第 2 格，向上数 5 格核对朝向放风"], "correct": 1},
	"Z08": {"name": "吞风匣", "row": 0, "col": 1, "tool": "boss_clear", "req": ["west_seal", "east_seal"], "prompt": "旧风箱拴着十几根邻居的晾衣绳，完成三段合奏并决定改造方案。", "options": ["开始三段首领推演"], "correct": 0},
	"Z09": {"name": "东风眼", "row": 0, "col": 2, "tool": "east_seal", "req": ["east_test_gear", "trip_strip"], "prompt": "行程条按「空、实、空、实」排一圈，应该只在哪些位置接出风口？", "options": ["全部 4 个位置都接上", "只接第 2 位和第 4 位（实载位）"], "correct": 1}
}

const BASE_BIDIR_EDGES := [
	["Z02", "Z01"], ["Z01", "Z03"],
	["Z05", "Z04"], ["Z04", "Z06"],
	["Z02", "Z05"], ["Z05", "Z07"],
	["Z03", "Z06"], ["Z06", "Z09"]
]

const GRID_ORDER := ["Z07", "Z08", "Z09", "Z05", "Z04", "Z06", "Z02", "Z01", "Z03"]

static func ensure_well_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase4_depth") or not (p.phase4_depth is Dictionary):
		p["phase4_depth"] = {}
	var p4: Dictionary = p.phase4_depth
	if not p4.has("wind_well") or not (p4.wind_well is Dictionary):
		p4["wind_well"] = {
			"current_room": "Z01",
			"steps": 0,
			"slides_open": true,
			"south_ladder_down": false,
			"tools": [],
			"visited": ["Z01"],
			"boss_stage": 1, # 1..4 (4 = cleared)
			"resident_consented_s3": false,
			"chosen_device": "", # balancer | emergency_bag
			"best_steps_open": 0,
			"best_steps_closed": 0
		}
	return p4.wind_well

static func get_neighbors(room_id: String, south_ladder_down: bool, west_seal: bool, east_seal: bool, slides_open: bool) -> Array:
	var out: Array = []
	for pair in BASE_BIDIR_EDGES:
		if str(pair[0]) == room_id:
			out.append(str(pair[1]))
		elif str(pair[1]) == room_id:
			out.append(str(pair[0]))
	if south_ladder_down:
		if room_id == "Z01" and not ("Z04" in out):
			out.append("Z04")
		elif room_id == "Z04" and not ("Z01" in out):
			out.append("Z01")
	if slides_open:
		if room_id == "Z07" and west_seal and not ("Z04" in out):
			out.append("Z04")
		elif room_id == "Z09" and east_seal and not ("Z04" in out):
			out.append("Z04")
	if west_seal and east_seal:
		if room_id == "Z04" and not ("Z08" in out):
			out.append("Z08")
		elif room_id == "Z08" and not ("Z04" in out):
			out.append("Z04")
	out.sort()
	return out

static func move_to_room(book, target_room: String) -> Dictionary:
	var st: Dictionary = ensure_well_state(book)
	var cur: String = str(st.current_room)
	var tools: Array = st.tools
	var nbs: Array = get_neighbors(
		cur,
		bool(st.south_ladder_down),
		"west_seal" in tools,
		"east_seal" in tools,
		bool(st.slides_open)
	)
	if not (target_room in nbs):
		return {"ok": false, "reason": "not_adjacent_or_locked", "message": "无法直接从 %s 走到 %s（请检查通道、南梯或双风印条件）。" % [cur, target_room]}
	st["current_room"] = target_room
	st["steps"] = int(st.steps) + 1
	var vis: Array = st.visited
	if not (target_room in vis):
		vis.append(target_room)
		st["visited"] = vis
	if target_room == "Z08":
		if bool(st.slides_open):
			if int(st.best_steps_open) == 0 or int(st.steps) < int(st.best_steps_open):
				st["best_steps_open"] = int(st.steps)
		else:
			if int(st.best_steps_closed) == 0 or int(st.steps) < int(st.best_steps_closed):
				st["best_steps_closed"] = int(st.steps)
	return {"ok": true, "room": target_room, "steps": int(st.steps), "message": "已进入 %s %s（累计 %d 步）。" % [target_room, str(ROOMS[target_room].name), int(st.steps)]}

static func attempt_room_action(book, room_id: String, option_idx: int) -> Dictionary:
	if not ROOMS.has(room_id):
		return {"ok": false, "reason": "unknown_room"}
	var st: Dictionary = ensure_well_state(book)
	var meta: Dictionary = ROOMS[room_id]
	var tools: Array = st.tools
	for req in meta.get("req", []):
		if not (str(req) in tools):
			return {"ok": false, "reason": "missing_prereq", "missing": str(req), "message": "本室还缺前置工具或风印（%s），请先去侧室备齐。" % str(req)}
	if option_idx != int(meta.correct):
		return {"ok": false, "passed": false, "message": "这一步的试验出现了反例，不妨换另一种做法再试一次（局部回退不扣步数）。"}
	var reward_tool: String = str(meta.tool)
	if reward_tool != "" and not (reward_tool in tools):
		tools.append(reward_tool)
		st["tools"] = tools
	if room_id == "Z04":
		st["south_ladder_down"] = true
	return {"ok": true, "passed": true, "tool": reward_tool, "message": "完成 %s %s！已留存「%s」。" % [room_id, str(meta.name), reward_tool]}

static func reset_run(book, slides_open: bool = true):
	var st: Dictionary = ensure_well_state(book)
	st["current_room"] = "Z01"
	st["steps"] = 0
	st["slides_open"] = slides_open
	st["south_ladder_down"] = false
	st["tools"] = []
	st["visited"] = ["Z01"]

# 05C 精确 BFS 步数证明器：验证滑道开放 = 10 步、两条滑道全关闭 = 12 步！
# 状态位掩码（7 bits）：
# bit 0: west_shadow_plate (Z02)
# bit 1: water_line (Z05)
# bit 2: west_seal (Z07, 需 bit 0 & 1)
# bit 3: east_test_gear (Z03)
# bit 4: trip_strip (Z06)
# bit 5: east_seal (Z09, 需 bit 3 & 4)
# bit 6: south_ladder_down (Z04)
static func solve_min_steps(slides_open: bool = true) -> Dictionary:
	var room_ids := ["Z01", "Z02", "Z03", "Z04", "Z05", "Z06", "Z07", "Z08", "Z09"]
	var r2i := {}
	for i in room_ids.size():
		r2i[room_ids[i]] = i

	var start_key: int = (0 << 7) | 0 # Z01, flags=0
	var dist := {start_key: 0}
	var parent := {}
	var queue: Array = [start_key]
	var head: int = 0
	var goal_key: int = -1

	while head < queue.size():
		var cur_k: int = int(queue[head])
		head += 1
		var r_idx: int = cur_k >> 7
		var flags: int = cur_k & 127
		var r_name: String = room_ids[r_idx]
		if r_name == "Z08":
			goal_key = cur_k
			break
		var d: int = int(dist[cur_k])
		var ladder: bool = (flags & 64) != 0
		var w_seal: bool = (flags & 4) != 0
		var e_seal: bool = (flags & 32) != 0
		var nbs: Array = get_neighbors(r_name, ladder, w_seal, e_seal, slides_open)
		for nb in nbs:
			var nb_s: String = str(nb)
			var nflags: int = flags
			match nb_s:
				"Z02": nflags |= 1
				"Z05": nflags |= 2
				"Z07":
					if (nflags & 3) == 3:
						nflags |= 4
				"Z03": nflags |= 8
				"Z06": nflags |= 16
				"Z09":
					if (nflags & 24) == 24:
						nflags |= 32
				"Z04": nflags |= 64
			var nk: int = (int(r2i[nb_s]) << 7) | nflags
			if not dist.has(nk):
				dist[nk] = d + 1
				parent[nk] = cur_k
				queue.append(nk)

	if goal_key < 0:
		return {"ok": false, "min_steps": -1, "path": []}
	var path: Array = []
	var walk: int = goal_key
	while true:
		path.push_front(room_ids[walk >> 7])
		if not parent.has(walk):
			break
		walk = int(parent[walk])
	return {"ok": true, "min_steps": int(dist[goal_key]), "path": path}

# ========== Z08 吞风匣三段首领引擎 ==========
# 第一段：反卷两拍走位/举板校验
static func check_boss_stage1(plan_id: String) -> Dictionary:
	if plan_id in ["circle_then_guard", "guard_then_square"]:
		return {"ok": true, "message": "第一段反卷稳稳化解！（先走圆再挡，或原地挡再走方均成立）"}
	return {"ok": false, "message": "这一拍刚好落在风浪扫过区域（一浪扫三角与方，二浪扫圆与三角），换个顺序再试。"}

# 第二段 / 第三段：精确风量袋逐拍核账器
# incoming: [int, int, int], demands: [int, int, int], store_plan: [int, int, int] (每拍末存进袋中的风量)
static func verify_wind_bag_schedule(incoming: Array, demands: Array, store_plan: Array, bag_cap: int = 2) -> Dictionary:
	if incoming.size() != 3 or demands.size() != 3 or store_plan.size() != 3:
		return {"ok": false, "reason": "bad_length"}
	# 先检验前缀和是否绝对无解（绝不能从未来借风！）
	var inc_sum: int = 0
	var dem_sum: int = 0
	for i in 3:
		inc_sum += int(incoming[i])
		dem_sum += int(demands[i])
		if inc_sum < dem_sum:
			return {
				"ok": false,
				"impossible_prefix": true,
				"failed_beat": i + 1,
				"message": "前 %d 拍总来风只有 %d 格，但街上需要 %d 格——不能从未来借风，任何存放法都会缺风！" % [i + 1, inc_sum, dem_sum]
			}
	var bag: int = 0
	var trace: Array = []
	for i in 3:
		var avail: int = bag + int(incoming[i])
		var req: int = int(demands[i])
		if avail < req:
			return {"ok": false, "impossible_prefix": false, "failed_beat": i + 1, "message": "第 %d 拍可用风只有 %d 格，不够街上需要的 %d 格！" % [i + 1, avail, req]}
		var leftover: int = avail - req
		var want_store: int = int(store_plan[i])
		if want_store < 0 or want_store > bag_cap or want_store > leftover:
			return {"ok": false, "impossible_prefix": false, "failed_beat": i + 1, "message": "第 %d 拍存袋 %d 格不合法（剩余 %d 格，袋上限 %d 格）。" % [i + 1, want_store, leftover, bag_cap]}
		var vent: int = leftover - want_store
		bag = want_store
		trace.append({"beat": i + 1, "avail": avail, "deliver": req, "store": want_store, "vent": vent})
	if bag != 0:
		return {"ok": false, "impossible_prefix": false, "failed_beat": 3, "message": "第三拍结束时袋里还剩 %d 格风，必须清空袋子才不会让旧回路再次鼓起！" % bag}
	return {"ok": true, "impossible_prefix": false, "trace": trace, "message": "三拍风量严丝合缝！袋子准时清空，整排灯笼齐齐亮起！"}

static func check_stage3_resolution(book, mode: String, resident_consented: bool = false) -> Dictionary:
	var st: Dictionary = ensure_well_state(book)
	var tools: Array = st.get("tools", [])
	if not ("west_seal" in tools and "east_seal" in tools):
		return {"ok": false, "reason": "seals_required", "message": "需先点亮西风眼与东风眼双风印、开启 Z08 吞风匣大门后再完成最终改造！"}
	if mode == "restore_blades":
		var v: Dictionary = verify_wind_bag_schedule([5, 2, 4], [3, 4, 3], [2, 0, 0])
		if bool(v.ok):
			st["boss_stage"] = 4
		return {"ok": bool(v.ok), "mode": mode, "message": "已把叶片顺序调回 5、2、4，风量回路恢复稳定！"}
	if mode == "defer_station2":
		if not resident_consented:
			return {"ok": false, "reason": "needs_resident_consent", "message": "还没征得第二站居民同意，目前只能试算，绝不能私自覆盖原单！"}
		var v2: Dictionary = verify_wind_bag_schedule([4, 2, 5], [3, 3, 4], [1, 0, 0])
		if bool(v2.ok):
			st["resident_consented_s3"] = true
			st["boss_stage"] = 4
		return {"ok": bool(v2.ok), "mode": mode, "message": "经第二站居民同意将 1 格推迟到第三拍（3、3、4），先存 1、次拍放尽、末拍回谷 1，稳稳通关！"}
	return {"ok": false, "reason": "unknown_mode"}

static func choose_windmill_device(book, device_key: String) -> Dictionary:
	if not (device_key in ["balancer", "emergency_bag"]):
		return {"ok": false}
	var st: Dictionary = ensure_well_state(book)
	if int(st.get("boss_stage", 1)) < 4:
		return {"ok": false, "reason": "boss_not_cleared", "message": "请先通过 Z08 吞风匣三段推演，再选装匀风轮或应急袋接回夜市！"}
	st["chosen_device"] = device_key
	# 同步到 02D 世界设施状态（旧井口免费换装，两者不叠加）
	var p: Dictionary = book.profile()
	if p.has("world_integration") and p.world_integration.has("encounters"):
		p.world_integration.encounters["active_facility"] = device_key
	var desc: String = "匀风轮：下次夜市逆风时可补回 1 格工作。" if device_key == "balancer" else "应急袋：下次夜市可把 1 格未用工作存入下一班。"
	return {"ok": true, "device": device_key, "stacks_with_other": false, "message": "已选装%s（旧井口随时免费换装，不叠加）" % desc}
