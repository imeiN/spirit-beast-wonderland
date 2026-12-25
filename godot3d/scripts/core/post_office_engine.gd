extends RefCounted
class_name PostOfficeEngine
# 05A 纸船邮局核心引擎：
# - 12 件可乱序 DAG 委托（P01 起点，P02-P06 并行，P07/P08<-P04，P09<-P05，P10/P11<-P02，P12 综合交接）
# - 完整数学检验内核：二态节拍编码（P03）、不可拆装船（P04）、信印去重（P05）、双钟漂移（P07）、
#   丢番图船数求解（P08）、高低视角遮挡交集（P11）、以及孩子自创题精准穷举无解证明器（05A 末节）
# - 严格工程经验封顶 70（P01 +20 / P12 常规 +30 / P12 四异常 +20），零日租/燃料/偷信。

const MAX_POST_XP: int = 70

const ORDERS := {
	"P01": {"id": "P01", "title": "P01 一张新纸", "stage": "建起来", "deps": [], "summary": "小鹿与河狸都用叶印，通过改图案或位置让收件人不看手势也能准确辨认。"},
	"P02": {"id": "P02", "title": "P02 看不见的正面", "stage": "建起来", "deps": ["P01"], "summary": "单面船只能服务一岸；两岸三站须在船身双侧各贴一枚印记，同面重复两枚无效。"},
	"P03": {"id": "P03", "title": "P03 收声的罐子", "stage": "建起来", "deps": ["P01"], "summary": "两格「响/空」短信禁全空，共可编出 响响/响空/空响 3 组独立暗号（静音可用亮暗等价）。"},
	"P04": {"id": "P04", "title": "P04 谁上第一班", "stage": "管起来", "deps": ["P01"], "summary": "两班各载 5 格，不可拆货 [4,3,2]（4 格优先），另添 1 格件与 2 格第二班约束得唯一满载分组。"},
	"P05": {"id": "P05", "title": "P05 两声叮咚", "stage": "管起来", "deps": ["P01"], "summary": "按信印去重（甲甲乙=2 封），报文甲乙乙丁立即查出漏丙，同寄件人两封不同信不可合并。"},
	"P06": {"id": "P06", "title": "P06 没有名字的包裹", "stage": "管起来", "deps": ["P01"], "summary": "圆二/圆三/方二三票：只知圆再问齿数可唯一锁定；只问齿数二则无法区分圆二与方二，须先暂存。"},
	"P07": {"id": "P07", "title": "P07 两座钟", "stage": "改规则", "deps": ["P04"], "summary": "8:00→8:05、9:00→9:07 偏差匀速增 2 分/时，故屋钟 10:00 对应站钟 10:09，单纯减五分失效。"},
	"P08": {"id": "P08", "title": "P08 没写船数的单", "stage": "改规则", "deps": ["P04"], "summary": "载 3 与 5 格两型满载 31 格且各至少 1 艘：得 (7小,2大) 与 (2小,5大)；限 ≤7 艘唯一留 (2,5)。"},
	"P09": {"id": "P09", "title": "P09 半张报表", "stage": "改规则", "deps": ["P05"], "summary": "已知甲+乙=9 且 乙+丙=11，单问乙（或甲/丙）均可反推全部三站；仅复问已知和无新信息。"},
	"P10": {"id": "P10", "title": "P10 雾天的两封信", "stage": "交出去", "deps": ["P02"], "summary": "无色灰雾下仅凭颜色失效，须用三种互异轮廓或独立位置保证色盲与雾天均能无误投递。"},
	"P11": {"id": "P11", "title": "P11 只看得见船底", "stage": "交出去", "deps": ["P02"], "summary": "可达格 1–4 中空船遮 2、满船遮 3–4，唯有 1 号低台位始终可见且由矮个子独立操作。"},
	"P12": {"id": "P12", "title": "P12 请你休息一班", "stage": "交出去", "deps": [], "summary": "交接「读印→找站→等回执」规则给伙伴，经受重复回声、无标签、失联重试与未签四类异常复跑。"}
}

const ORDER_IDS := ["P01", "P02", "P03", "P04", "P05", "P06", "P07", "P08", "P09", "P10", "P11", "P12"]

static func get_state(book) -> Dictionary:
	var prof: Dictionary = book.profile()
	if not prof.has("living_world") or not (prof.living_world is Dictionary):
		prof["living_world"] = {}
	var lw: Dictionary = prof.living_world
	if not lw.has("post_office"):
		lw["post_office"] = {"completed_orders": {}, "mail_log": [], "custom_puzzles": [], "xp_awarded": 0}
	return lw["post_office"]

static func is_unlocked(book, order_id: String) -> bool:
	if not ORDERS.has(order_id):
		return false
	var done: Dictionary = get_state(book).get("completed_orders", {})
	if order_id == "P01":
		return true
	if order_id == "P12":
		var has_addr: bool = done.has("P02") or done.has("P03")
		var has_ship: bool = done.has("P04")
		var has_exc: bool = done.has("P05") or done.has("P06")
		return has_addr and has_ship and has_exc
	var deps: Array = ORDERS[order_id].get("deps", [])
	for d in deps:
		if not done.has(str(d)):
			return false
	return true

static func evaluate_p03_beats(slots: int = 2, forbid_all_empty: bool = true) -> Dictionary:
	var total: int = int(round(pow(2.0, float(maxi(1, slots)))))
	var usable: int = total - (1 if forbid_all_empty else 0)
	var codes: Array = []
	for mask in range(1 if forbid_all_empty else 0, total):
		var s := ""
		for b in range(slots - 1, -1, -1):
			s += "响" if ((mask >> b) & 1) == 1 else "空"
		codes.append(s)
	return {"slots": slots, "usable_count": usable, "codes": codes}

static func evaluate_p04_cargo(shift1: Array, shift2: Array, cap: int = 5, must_first: int = 4, must_second: int = -1) -> Dictionary:
	var s1: int = 0
	for v in shift1:
		s1 += int(v)
	var s2: int = 0
	for v in shift2:
		s2 += int(v)
	var cap_ok: bool = (s1 <= cap) and (s2 <= cap)
	var first_ok: bool = (must_first < 0) or (must_first in shift1)
	var second_ok: bool = (must_second < 0) or (must_second in shift2)
	return {
		"shift1_load": s1,
		"shift2_load": s2,
		"cap_ok": cap_ok,
		"priority_ok": first_ok and second_ok,
		"full_both": (s1 == cap and s2 == cap),
		"valid": cap_ok and first_ok and second_ok
	}

static func evaluate_p05_dedup(expected_seals: Array, received_seals: Array) -> Dictionary:
	var seen: Dictionary = {}
	var unique_list: Array = []
	var dup_count: int = 0
	for s in received_seals:
		var k: String = str(s)
		if seen.has(k):
			dup_count += 1
		else:
			seen[k] = true
			unique_list.append(k)
	var missing: Array = []
	for e in expected_seals:
		var ek: String = str(e)
		if not seen.has(ek):
			missing.append(ek)
	return {
		"received_pings": received_seals.size(),
		"unique_letters": unique_list.size(),
		"duplicate_echoes": dup_count,
		"missing_seals": missing
	}

static func evaluate_p07_clocks(samples: Array, query_house_min: int) -> Dictionary:
	if samples.size() < 2:
		return {"ok": false}
	var h0: int = int(samples[0].house_min)
	var s0: int = int(samples[0].station_min)
	var h1: int = int(samples[1].house_min)
	var s1: int = int(samples[1].station_min)
	var diff0: int = s0 - h0
	var diff1: int = s1 - h1
	var dh: int = h1 - h0
	if dh == 0:
		return {"ok": false}
	var drift_per_hour: float = float(diff1 - diff0) * 60.0 / float(dh)
	var pred_diff: float = float(diff0) + float(diff1 - diff0) * float(query_house_min - h0) / float(dh)
	var pred_station: int = query_house_min + int(round(pred_diff))
	return {
		"ok": true,
		"is_constant_offset": diff0 == diff1,
		"drift_min_per_hour": drift_per_hour,
		"predicted_station_min": pred_station,
		"naive_offset_min": query_house_min + diff0
	}

static func evaluate_p08_boats(target: int, small_cap: int = 3, big_cap: int = 5, max_boats: int = 999) -> Dictionary:
	var all_sols: Array = []
	var filtered: Array = []
	var max_y: int = target / big_cap
	for y in range(1, max_y + 1):
		var rem: int = target - y * big_cap
		if rem > 0 and rem % small_cap == 0:
			var x: int = rem / small_cap
			if x >= 1:
				var pair: Array = [x, y]
				all_sols.append(pair)
				if x + y <= max_boats:
					filtered.append(pair)
	return {
		"target": target,
		"all_solutions": all_sols,
		"filtered_solutions": filtered,
		"unique_filtered": filtered.size() == 1
	}

static func evaluate_p11_reach(reachable: Array, empty_blocked: Array, full_blocked: Array) -> Dictionary:
	var always_ok: Array = []
	for slot in reachable:
		if not (slot in empty_blocked) and not (slot in full_blocked):
			always_ok.append(int(slot))
	return {"always_reachable": always_ok, "has_safe_slot": not always_ok.is_empty()}

static func simulate_p12_handover(rules: Dictionary) -> Dictionary:
	var handles_normal: bool = bool(rules.get("read_seal_and_route", false))
	var handles_dup: bool = bool(rules.get("dedup_echo", false))
	var handles_unlabeled: bool = bool(rules.get("hold_unlabeled", false))
	var handles_offline: bool = bool(rules.get("retry_offline", false))
	var handles_unsigned: bool = bool(rules.get("wait_signature", false))
	var normal_ok: bool = handles_normal
	var all_four_ok: bool = handles_normal and handles_dup and handles_unlabeled and handles_offline and handles_unsigned
	var missing_rules: Array = []
	if not handles_dup: missing_rules.append("重复回声去重")
	if not handles_unlabeled: missing_rules.append("无标签件暂存")
	if not handles_offline: missing_rules.append("暂时失联重试")
	if not handles_unsigned: missing_rules.append("到岸未签不报齐")
	return {
		"normal_ok": normal_ok,
		"all_exceptions_ok": all_four_ok,
		"missing_rules": missing_rules
	}

static func evaluate_custom_boat_puzzle(capacities: Array, items: Array) -> Dictionary:
	var total_cap: int = 0
	for c in capacities:
		total_cap += int(c)
	var total_load: int = 0
	for it in items:
		total_load += int(it)
	if capacities.size() > 4 or items.size() > 8:
		return {"exhaustive": false, "solvable": false, "total_cap": total_cap, "total_load": total_load, "reason": "beyond_exhaustive_scope"}
	if total_load > total_cap:
		return {"exhaustive": true, "solvable": false, "total_cap": total_cap, "total_load": total_load, "reason": "total_exceeds_capacity", "assignment": []}
	var rem_caps: Array = []
	for c in capacities:
		rem_caps.append(int(c))
	var assign: Array = []
	for _i in items.size():
		assign.append(-1)
	var found: bool = _dfs_bin_pack(items, 0, rem_caps, assign)
	return {
		"exhaustive": true,
		"solvable": found,
		"total_cap": total_cap,
		"total_load": total_load,
		"reason": "feasible" if found else "unsplittable_packing_conflict",
		"assignment": assign if found else []
	}

static func _dfs_bin_pack(items: Array, idx: int, rem_caps: Array, assign: Array) -> bool:
	if idx >= items.size():
		return true
	var w: int = int(items[idx])
	for bi in rem_caps.size():
		if int(rem_caps[bi]) >= w:
			rem_caps[bi] = int(rem_caps[bi]) - w
			assign[idx] = bi
			if _dfs_bin_pack(items, idx + 1, rem_caps, assign):
				return true
			rem_caps[bi] = int(rem_caps[bi]) + w
			assign[idx] = -1
	return false

static func complete_order(book, order_id: String, seals: Array = ["我试过", "朋友能用", "我讲得清"], with_p12_exceptions: bool = false) -> Dictionary:
	if not ORDERS.has(order_id):
		return {"ok": false, "reason": "unknown_order"}
	if not is_unlocked(book, order_id):
		return {"ok": false, "reason": "locked_prereq"}
	var st: Dictionary = get_state(book)
	var done: Dictionary = st.completed_orders
	var first_time: bool = not done.has(order_id)
	var prev_exc: bool = bool(done.get(order_id, {}).get("exceptions_passed", false))
	done[order_id] = {
		"seals": seals.duplicate(),
		"exceptions_passed": prev_exc or with_p12_exceptions,
		"version": int(done.get(order_id, {}).get("version", 0)) + 1
	}
	var xp_gain: int = 0
	var cur_xp: int = int(st.get("xp_awarded", 0))
	if order_id == "P01" and first_time:
		xp_gain = mini(20, MAX_POST_XP - cur_xp)
	elif order_id == "P12":
		if first_time:
			xp_gain += mini(30, MAX_POST_XP - cur_xp - xp_gain)
		if with_p12_exceptions and not prev_exc:
			xp_gain += mini(20, MAX_POST_XP - cur_xp - xp_gain)
	if xp_gain > 0:
		st.xp_awarded = cur_xp + xp_gain
		book.profile().adventure.level_xp = int(book.profile().adventure.level_xp) + xp_gain
		book.sync_v2_to_legacy()
	var mail_log: Array = st.mail_log
	mail_log.append({"order_id": order_id, "status": "replied", "seals": seals.duplicate()})
	if mail_log.size() > 24:
		st.mail_log = mail_log.slice(mail_log.size() - 24)
	return {"ok": true, "order_id": order_id, "xp_gain": xp_gain, "total_post_xp": int(st.xp_awarded)}

static func save_custom_puzzle(book, title: String, capacities: Array, items: Array) -> Dictionary:
	var ev: Dictionary = evaluate_custom_boat_puzzle(capacities, items)
	var st: Dictionary = get_state(book)
	var rec := {
		"title": title,
		"capacities": capacities.duplicate(),
		"items": items.duplicate(),
		"solvable": bool(ev.solvable),
		"exhaustive": bool(ev.exhaustive),
		"reason": str(ev.reason)
	}
	st.custom_puzzles.append(rec)
	if st.custom_puzzles.size() > 16:
		st.custom_puzzles = st.custom_puzzles.slice(st.custom_puzzles.size() - 16)
	return rec
