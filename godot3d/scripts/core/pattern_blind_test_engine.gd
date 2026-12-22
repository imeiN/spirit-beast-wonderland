extends RefCounted
class_name PatternBlindTestEngine
# 05E 自创图样与盲试：4×4 木框多米诺拼缝工坊与精确求解 / 无解诊断引擎。
# 规格锚点（05E）：
# - 4×4 木框（行 甲/乙/丙/丁 = 0..3，列 1/2/3/4 = 0..3），叶柄固定在上边（旋转/镜像改变格对视为不同布局）。
# - 最多开 6 扇窗（允许设计中途停在奇数，也允许 0 扇窗）。
# - 两格共边、都非窗格才可缝成一片；布条无编号差异，不计铺放先后，比较两幅图只比较规范化格对集合。
# - 四封现成纸袋精确验证：
#   BAG_01 花边（0 窗）-> 恰好 36 种布局
#   BAG_02 引线（甲1、丁3 开窗）-> 恰好 6 种布局（先铺甲2-乙2仍有 2 种完成法）
#   BAG_03 只能这样吗（甲1、甲2、甲4、乙2 开窗）-> 恰好 1 种唯一布局
#   BAG_04 两个来借同一格的人（甲1、甲2、甲4、乙2、丙4、丁2 开窗）-> 0 种（黑白交替相等且每格有邻，但甲3与乙4同借乙3！）
# - 严禁把试铺者的完成记成作者的独立学科证据；程序无解不可替代儿童自己的证明。

const GRID_SIZE: int = 4
const MAX_WINDOWS: int = 6
const ROW_LABELS := ["甲", "乙", "丙", "丁"]

const INTENT_LABELS := {
	"find_one": "找一种完整铺法",
	"find_two": "找两种不同缝线图",
	"check_unique": "查是否只有一种",
	"prove_impossible": "找出做不到的原因",
	"explore_free": "我也不知道（自由探索）"
}

const PAPER_BAGS := [
	{
		"id": "BAG_01",
		"name": "花边",
		"intent": "find_two",
		"windows": [],
		"front_prompt": "无窗 4×4 木框，叶柄固定在上边。请做出两张不同的缝线图（只换铺放先后不算不同）。",
		"expected_count": 36,
		"review_note": "全横与全竖都行；4×4 空框共 36 种规范布局。"
	},
	{
		"id": "BAG_02",
		"name": "引线",
		"intent": "find_one",
		"windows": [0, 14], # 甲1 (0,0), 丁3 (3,2)
		"front_prompt": "甲1、丁3 开窗，叶柄朝上。交任何一张完整缝线图即可。",
		"expected_count": 6,
		"review_note": "共 6 种合法布局；即使先铺甲2与乙2，仍保留 2 种不同完成方式。"
	},
	{
		"id": "BAG_03",
		"name": "只能这样吗",
		"intent": "check_unique",
		"windows": [0, 1, 3, 5], # 甲1(0,0), 甲2(0,1), 甲4(0,3), 乙2(1,1)
		"front_prompt": "甲1、甲2、甲4、乙2 开窗。你能找到第二种完整铺法，或说明为什么只有一种吗？",
		"expected_count": 1,
		"review_note": "唯一 1 种：甲3 只能配乙3，乙4 只能配丙4，乙1 只能配丙1，底行被迫唯一。"
	},
	{
		"id": "BAG_04",
		"name": "两个来借同一格的人",
		"intent": "prove_impossible",
		"windows": [0, 1, 3, 5, 11, 13], # 甲1(0,0), 甲2(0,1), 甲4(0,3), 乙2(1,1), 丙4(2,3), 丁2(3,1)
		"front_prompt": "开甲1、甲2、甲4、乙2、丙4、丁2 六扇窗。河狸说能铺满，请查验他的承诺！",
		"expected_count": 0,
		"review_note": "每格仍有邻居且黑白交替格同为 5:5，但甲3 与乙4 都只能借乙3，至少一格落单，故严格无解。"
	}
]

static func cell_index(r: int, c: int) -> int:
	return r * GRID_SIZE + c

static func cell_rc(idx: int) -> Vector2i:
	return Vector2i(idx / GRID_SIZE, idx % GRID_SIZE)

static func cell_name(idx: int) -> String:
	var rc: Vector2i = cell_rc(idx)
	return "%s%d" % [ROW_LABELS[clampi(rc.x, 0, 3)], rc.y + 1]

static func are_adjacent(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= 16 or b >= 16 or a == b:
		return false
	var ra: int = a / GRID_SIZE
	var ca: int = a % GRID_SIZE
	var rb: int = b / GRID_SIZE
	var cb: int = b % GRID_SIZE
	return absi(ra - rb) + absi(ca - cb) == 1

static func canonical_edge(a: int, b: int) -> Array:
	return [a, b] if a < b else [b, a]

static func canonical_signature(dominoes: Array) -> String:
	var pairs: Array = []
	for d in dominoes:
		if d is Array and d.size() == 2:
			var e: Array = canonical_edge(int(d[0]), int(d[1]))
			pairs.append("%02d-%02d" % [int(e[0]), int(e[1])])
	pairs.sort()
	return "|".join(pairs)

static func clean_windows(windows: Array) -> Array:
	var seen := {}
	var out: Array = []
	for w in windows:
		var idx: int = int(w)
		if idx >= 0 and idx < 16 and not seen.has(idx):
			seen[idx] = true
			out.append(idx)
	out.sort()
	return out

static func _windows_mask(windows: Array) -> int:
	var mask: int = 0
	for w in windows:
		var idx: int = int(w)
		if idx >= 0 and idx < 16:
			mask |= (1 << idx)
	return mask

# 精确枚举所有合法铺法（支持给定已铺布条前缀，用于校验「眼下堵住 vs 整框无解」）
static func solve_all_tilings(windows: Array, preset_dominoes: Array = [], cap: int = 64) -> Dictionary:
	var win_mask: int = _windows_mask(windows)
	var occ_mask: int = win_mask
	var base_edges: Array = []
	for d in preset_dominoes:
		if not (d is Array) or d.size() != 2:
			return {"ok": false, "error": "invalid_domino", "solutions": [], "count": 0}
		var a: int = int(d[0])
		var b: int = int(d[1])
		if not are_adjacent(a, b):
			return {"ok": false, "error": "non_adjacent", "solutions": [], "count": 0}
		if (occ_mask & (1 << a)) != 0 or (occ_mask & (1 << b)) != 0:
			return {"ok": false, "error": "overlap_or_window", "solutions": [], "count": 0}
		occ_mask |= (1 << a) | (1 << b)
		base_edges.append(canonical_edge(a, b))

	var empty_count: int = 0
	for i in 16:
		if (occ_mask & (1 << i)) == 0:
			empty_count += 1
	if empty_count % 2 != 0:
		return {"ok": true, "solutions": [], "count": 0, "capped": false}

	var solutions: Array = []
	var cur: Array = base_edges.duplicate()
	var state := {"count": 0, "capped": false}
	_backtrack(occ_mask, cur, solutions, cap, state)
	return {
		"ok": true,
		"solutions": solutions,
		"count": int(state.count),
		"capped": bool(state.capped)
	}

static func _backtrack(occ_mask: int, cur: Array, solutions: Array, cap: int, state: Dictionary):
	if occ_mask == 0xFFFF:
		state.count = int(state.count) + 1
		if solutions.size() < cap:
			var snap: Array = []
			for e in cur:
				snap.append([int(e[0]), int(e[1])])
			solutions.append(snap)
		else:
			state.capped = true
		return
	# 找第一个未占用空格（标准顺序，避免重复枚举）
	var first: int = -1
	for i in 16:
		if (occ_mask & (1 << i)) == 0:
			first = i
			break
	if first < 0:
		return
	var r: int = first / GRID_SIZE
	var c: int = first % GRID_SIZE
	# 只尝试右邻与下邻即可覆盖全部配对（因为左邻和上邻若为空则必早于 first 被选中）
	var candidates: Array = []
	if c + 1 < GRID_SIZE and (occ_mask & (1 << (first + 1))) == 0:
		candidates.append(first + 1)
	if r + 1 < GRID_SIZE and (occ_mask & (1 << (first + GRID_SIZE))) == 0:
		candidates.append(first + GRID_SIZE)
	for nxt in candidates:
		var nb: int = int(nxt)
		cur.append([first, nb])
		_backtrack(occ_mask | (1 << first) | (1 << nb), cur, solutions, cap, state)
		cur.pop_back()

# 验证一份铺图，并区分「整框无解」vs「原框有解但当前针脚堵住了」
static func inspect_attempt(windows: Array, dominoes: Array) -> Dictionary:
	var clean_w: Array = clean_windows(windows)
	var win_mask: int = _windows_mask(clean_w)
	var used_mask: int = 0
	var valid_edges: Array = []
	for d in dominoes:
		if not (d is Array) or d.size() != 2:
			return {"valid": false, "complete": false, "reason": "invalid_piece"}
		var a: int = int(d[0])
		var b: int = int(d[1])
		if not are_adjacent(a, b):
			return {"valid": false, "complete": false, "reason": "not_adjacent"}
		if (win_mask & (1 << a)) != 0 or (win_mask & (1 << b)) != 0:
			return {"valid": false, "complete": false, "reason": "covers_window"}
		if (used_mask & (1 << a)) != 0 or (used_mask & (1 << b)) != 0:
			return {"valid": false, "complete": false, "reason": "overlap"}
		used_mask |= (1 << a) | (1 << b)
		valid_edges.append(canonical_edge(a, b))

	var total_non_win: int = 16 - clean_w.size()
	var covered: int = valid_edges.size() * 2
	var complete: bool = covered == total_non_win
	if complete:
		return {
			"valid": true,
			"complete": true,
			"signature": canonical_signature(valid_edges),
			"remaining_cells": 0,
			"can_complete_from_here": true,
			"whole_board_solvable": true,
			"message": "整框已完整缝好！共使用 %d 条两格布条。" % valid_edges.size()
		}

	var from_here: Dictionary = solve_all_tilings(clean_w, valid_edges, 8)
	var whole: Dictionary = solve_all_tilings(clean_w, [], 8)
	var can_continue: bool = int(from_here.get("count", 0)) > 0
	var whole_solvable: bool = int(whole.get("count", 0)) > 0
	var msg := ""
	if can_continue:
		msg = "眼下这 %d 片没有堵路，接着铺还有办法（剩余 %d 格）。" % [valid_edges.size(), total_non_win - covered]
	elif whole_solvable:
		msg = "原木框本来有解，但眼下这几片把路堵住了——可拆掉任一片或换张空框再试，不要把眼下受阻当成整题无解。"
	else:
		msg = "这张空木框本身无解：" + str(diagnose_impossibility(clean_w).summary)
	return {
		"valid": true,
		"complete": false,
		"signature": canonical_signature(valid_edges),
		"remaining_cells": total_non_win - covered,
		"can_complete_from_here": can_continue,
		"whole_board_solvable": whole_solvable,
		"message": msg
	}

# 05E 人类可读无解诊断器（奇数格 / 孤格 / 棋盘黑白奇偶 / 共享唯一邻居瓶颈 / 穷举确认）
static func diagnose_impossibility(windows: Array) -> Dictionary:
	var clean_w: Array = clean_windows(windows)
	var win_mask: int = _windows_mask(clean_w)
	var empty_cells: Array = []
	var even_n: int = 0
	var odd_n: int = 0
	for i in 16:
		if (win_mask & (1 << i)) == 0:
			empty_cells.append(i)
			var r: int = i / GRID_SIZE
			var c: int = i % GRID_SIZE
			if (r + c) % 2 == 0:
				even_n += 1
			else:
				odd_n += 1

	if empty_cells.size() % 2 != 0:
		return {
			"solvable": false,
			"cause": "odd_cell_count",
			"even_count": even_n,
			"odd_count": odd_n,
			"summary": "空位共有 %d 格（奇数），每片布占 2 格，必然至少落单 1 格。" % empty_cells.size()
		}

	# 统计每个空格的可用邻居
	var isolated: Array = []
	var single_neighbor_map := {} # shared_neighbor -> [leaf_cells]
	for idx_v in empty_cells:
		var idx: int = int(idx_v)
		var r: int = idx / GRID_SIZE
		var c: int = idx % GRID_SIZE
		var nbs: Array = []
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var nr: int = r + d.x
			var nc: int = c + d.y
			if nr >= 0 and nr < GRID_SIZE and nc >= 0 and nc < GRID_SIZE:
				var ni: int = nr * GRID_SIZE + nc
				if (win_mask & (1 << ni)) == 0:
					nbs.append(ni)
		if nbs.is_empty():
			isolated.append(cell_name(idx))
		elif nbs.size() == 1:
			var target: int = int(nbs[0])
			if not single_neighbor_map.has(target):
				single_neighbor_map[target] = []
			single_neighbor_map[target].append(idx)

	if not isolated.is_empty():
		return {
			"solvable": false,
			"cause": "isolated_cell",
			"even_count": even_n,
			"odd_count": odd_n,
			"cells": isolated,
			"summary": "孤立空格 %s 周围没有相邻空位，无法配出两格布条。" % "、".join(isolated)
		}

	if even_n != odd_n:
		return {
			"solvable": false,
			"cause": "parity_mismatch",
			"even_count": even_n,
			"odd_count": odd_n,
			"summary": "交替记号不平衡：浅格 %d 个、深格 %d 个，而每片两格布总占 1 浅 1 深，故必然落单。" % [even_n, odd_n]
		}

	for shared_nb in single_neighbor_map.keys():
		var leaves: Array = single_neighbor_map[shared_nb]
		if leaves.size() >= 2:
			var leaf_names: PackedStringArray = []
			for l in leaves:
				leaf_names.append(cell_name(int(l)))
			return {
				"solvable": false,
				"cause": "shared_bottleneck",
				"even_count": even_n,
				"odd_count": odd_n,
				"leaves": leaf_names,
				"shared_cell": cell_name(int(shared_nb)),
				"summary": "虽然每格都有邻居且交替记号同为 %d:%d，但 %s 都只能借 %s 这一格，至少一个会落单！" % [even_n, odd_n, " 与 ".join(leaf_names), cell_name(int(shared_nb))]
			}

	var solved: Dictionary = solve_all_tilings(clean_w, [], 4)
	if int(solved.get("count", 0)) == 0:
		return {
			"solvable": false,
			"cause": "exhaustive_no_solution",
			"even_count": even_n,
			"odd_count": odd_n,
			"summary": "程序穷举所有分支均无解（提示：程序无解不代替儿童自己的证明，可试着找出哪几格互相抢位）。"
		}
	return {
		"solvable": true,
		"cause": "solvable",
		"even_count": even_n,
		"odd_count": odd_n,
		"solution_count": int(solved.get("count", 0)),
		"summary": "该木框存在合法铺法（至少 %d 种）。" % int(solved.get("count", 0))
	}

# 校验题签与木框是否一致（05E：分辨一张坏图和一份坏题签）
static func validate_title_card(windows: Array, intent: String, author_solution: Array = []) -> Dictionary:
	var clean_w: Array = clean_windows(windows)
	if clean_w.size() > MAX_WINDOWS:
		return {"ok": false, "reason": "too_many_windows", "message": "本批样品最多开 6 扇窗。"}
	var solved: Dictionary = solve_all_tilings(clean_w, [], 40)
	var cnt: int = int(solved.get("count", 0))
	var diag: Dictionary = diagnose_impossibility(clean_w)
	var card_match: bool = true
	var advice := ""
	match intent:
		"find_one":
			if cnt == 0:
				card_match = false
				advice = "题签写着「找一种」，但当前木框实际无解（" + str(diag.summary) + "）。可以把题签改成「找出做不到的原因」或调整窗位。"
		"find_two":
			if cnt < 2:
				card_match = false
				advice = "当前木框只有 %d 种铺法，不足两种。请减少窗位或改题签。" % cnt
		"check_unique":
			if cnt == 0:
				card_match = false
				advice = "当前木框无解，无法作为「唯一解」题面。"
			elif cnt > 1:
				advice = "当前木框实际有 %d 种铺法（并非唯一），试铺者若找到新解法须接受并展示差异。" % cnt
		"prove_impossible":
			if cnt > 0:
				card_match = false
				advice = "题签写着「证明无法铺满」，但程序查到 %d 种合法铺法！请先核对反例。" % cnt
		_:
			advice = "自由探索模式允许成功、失败或暂存，继续留作观察样本。"
	var author_valid: bool = false
	if not author_solution.is_empty():
		var chk: Dictionary = inspect_attempt(clean_w, author_solution)
		author_valid = bool(chk.get("complete", false))
	return {
		"ok": card_match,
		"solution_count": cnt,
		"author_solution_valid": author_valid,
		"diagnosis": diag,
		"advice": advice if advice != "" else "题签与木框一致，可以封住背面交给试铺者盲试！"
	}

# 盲试交接对比：返回「同一布局不同顺序」vs「新发现的等价解」vs「未完成/冲突」
# 红线：试铺者成绩仅写入作品元信息（题签有人读懂），绝不计入作者的独立学科证据！
static func compare_blind_attempt(author_pattern: Dictionary, tester_dominoes: Array, tester_name: String = "岛民试铺者") -> Dictionary:
	var windows: Array = author_pattern.get("windows", [])
	var author_doms: Array = author_pattern.get("author_solution", [])
	var chk: Dictionary = inspect_attempt(windows, tester_dominoes)
	if not bool(chk.get("valid", false)):
		return {"ok": false, "kind": "invalid", "message": "试铺图存在不合法布条。", "credits_author_mastery": false}
	if not bool(chk.get("complete", false)):
		return {
			"ok": true,
			"kind": "incomplete",
			"whole_board_solvable": bool(chk.get("whole_board_solvable", false)),
			"message": str(chk.get("message", "")),
			"credits_author_mastery": false
		}
	var tester_sig: String = str(chk.get("signature", ""))
	var author_sig: String = canonical_signature(author_doms) if not author_doms.is_empty() else ""
	var is_same: bool = author_sig != "" and tester_sig == author_sig
	var msg := ""
	if is_same:
		msg = "%s 独立铺出了与作者完全相同的缝线布局（即使下手顺序不同，也属同一种布局）。题签已被读懂！" % tester_name
	elif author_sig != "":
		msg = "%s 独立铺出了作者未预料的新合法布局！原题签无附加方向限制时应予接受，并可由作者决定是否收入新解。" % tester_name
	else:
		msg = "%s 独立完成了一种合法铺法！题签已被读懂（仅记为作品记录，不计入作者独立学力）。" % tester_name
	return {
		"ok": true,
		"kind": "same_layout" if is_same else "new_valid_layout",
		"tester_signature": tester_sig,
		"author_signature": author_sig,
		"readable_card_confirmed": true,
		"credits_author_mastery": false,
		"message": msg
	}

static func ensure_studio_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("portfolio_studio") or not (p.portfolio_studio is Dictionary):
		p["portfolio_studio"] = {}
	var ps: Dictionary = p.portfolio_studio
	if not ps.has("pattern_studio") or not (ps.pattern_studio is Dictionary):
		ps["pattern_studio"] = {
			"saved_patterns": [],
			"blind_attempts": [],
			"bag_completed": {},
			"active_draft": {}
		}
	return ps.pattern_studio

static func save_custom_pattern(book, title: String, intent: String, windows: Array, author_solution: Array, visibility: String = "portfolio") -> Dictionary:
	var st: Dictionary = ensure_studio_state(book)
	var clean_w: Array = clean_windows(windows)
	var check: Dictionary = validate_title_card(clean_w, intent, author_solution)
	var pid := "PAT_%03d" % (st.saved_patterns.size() + 1)
	var rec := {
		"id": pid,
		"author": str(book.profile().get("display_name", "小禾")),
		"title": title if title.strip_edges() != "" else ("自创木框 #%d" % (st.saved_patterns.size() + 1)),
		"intent": intent,
		"windows": clean_w,
		"author_solution": author_solution.duplicate(true),
		"solution_count": int(check.get("solution_count", 0)),
		"version": 1,
		"visibility": visibility,
		"readable_card_confirmed": false,
		"blind_attempt_count": 0,
		"accepted_variants": []
	}
	st.saved_patterns.append(rec)
	return {"ok": true, "pattern": rec, "validation": check}

static func record_blind_attempt(book, pattern_id: String, tester_dominoes: Array, tester_name: String = "岛民试铺者") -> Dictionary:
	var st: Dictionary = ensure_studio_state(book)
	var pat: Dictionary = {}
	for item in st.saved_patterns:
		if item is Dictionary and str(item.get("id", "")) == pattern_id:
			pat = item
			break
	if pat.is_empty():
		return {"ok": false, "reason": "pattern_not_found"}
	var cmp: Dictionary = compare_blind_attempt(pat, tester_dominoes, tester_name)
	pat["blind_attempt_count"] = int(pat.get("blind_attempt_count", 0)) + 1
	if bool(cmp.get("readable_card_confirmed", false)):
		pat["readable_card_confirmed"] = true
	st.blind_attempts.append({
		"pattern_id": pattern_id,
		"tester": tester_name,
		"kind": str(cmp.get("kind", "")),
		"dominoes": tester_dominoes.duplicate(true),
		"accepted_by_author": false
	})
	return cmp
