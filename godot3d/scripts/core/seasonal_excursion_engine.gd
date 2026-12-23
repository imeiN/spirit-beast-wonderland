extends RefCounted
class_name SeasonalExcursionEngine
# 第四阶段 B 核心引擎 3：02E 四季接力与跨年故事 (SE01–SE12 + 第二年四类新条件)
# + 02F 草野发现与随机远足 (CY01–CY12 + 3/2/1 签袋、动作暂避、三次保底与读档锁签)。
# 严守红线：零全勤奖、跳季绝不覆盖正在使用的旧刻度、绝不伪造未借出的草垫脚印、
# 读档/抽签/回放不计有效外出次数。

const SEASONS := [
	{"id": "spring", "name": "春 · 台板有多长", "months": "1–3月", "episodes": ["SE01", "SE02", "SE03"]},
	{"id": "summer", "name": "夏 · 能不能把灯借给水面", "months": "4–6月", "episodes": ["SE04", "SE05", "SE06"]},
	{"id": "autumn", "name": "秋 · 借来的台板谁先用", "months": "7–9月", "episodes": ["SE07", "SE08", "SE09"]},
	{"id": "winter", "name": "冬 · 谁来写明年的第一行", "months": "10–12月", "episodes": ["SE10", "SE11", "SE12"]}
]

const SEASON_EPISODES := {
	"SE01": {"id": "SE01", "season": "spring", "title": "SE01 半块台板", "prompt": "平铺长 6 格，折起占 3 格，纸门限宽 4 格：先折起过门再展开！", "keeps": "背面折线或活动合页卡"},
	"SE02": {"id": "SE02", "season": "spring", "title": "SE02 借出去的影子", "prompt": "同位换高低灯影子端点不同：分开标出「实物边」和「光影边」。", "keeps": "影线前后照片或触摸凸点"},
	"SE03": {"id": "SE03", "season": "spring", "title": "SE03 第一张节目单", "prompt": "小云兽在幕后、百灵在台前：静音时仍靠手势/拉绳传递准备、稍等、开始。", "keeps": "无声开场手势与拉绳"},
	"SE04": {"id": "SE04", "season": "summer", "title": "SE04 落雨的座位", "prompt": "3 列 2 行放四席并留一整列给推车：四席分布另两列，实推过道。", "keeps": "雨天实走座位图"},
	"SE05": {"id": "SE05", "season": "summer", "title": "SE05 灯下两封信", "prompt": "低处怕水面亮斑、高处要看清乐谱：站到两处分别复述并同查两点。", "keeps": "双视角灯罩草图"},
	"SE06": {"id": "SE06", "season": "summer", "title": "SE06 星湖首演（联动 07F）", "prompt": "进入 FL01–FL08 同一份星湖现场，不重复多算一场工程。", "keeps": "灯罩 / 可翻节目牌 / 双环浮板"},
	"SE07": {"id": "SE07", "season": "autumn", "title": "SE07 台板只有一块", "prompt": "一天四段：厨房 1-2、排练 3-4；若增 1 段搬运共需 5 段 > 4，必须协商改条件！", "keeps": "双方确认的交接时段"},
	"SE08": {"id": "SE08", "season": "autumn", "title": "SE08 同一个箱两次过门", "prompt": "3 片折板分 2 趟运：库房记 3 件、推车记 2 趟，返修复进门不增新库存。", "keeps": "原项目号归还栏"},
	"SE09": {"id": "SE09", "season": "autumn", "title": "SE09 看台上最短的介绍", "prompt": "留两行给下任值班员：何时能借、哪格留空、有分歧找谁，不站在旁边补话。", "keeps": "两张可独立试读的版本卡"},
	"SE10": {"id": "SE10", "season": "winter", "title": "SE10 两把不一样的尺", "prompt": "旧尺 2 到 8 格与新尺 0 到 6 格同单位等长 6；未标单位的尺判证据不足！", "keeps": "附起点与单位的台板边缘刻度"},
	"SE11": {"id": "SE11", "season": "winter", "title": "SE11 不用颜色的邀请", "prompt": "遮颜色且静音：用三种独立图形区分候场/使用中/可归还，兼顾低桌高度。", "keeps": "无障碍图形状态牌"},
	"SE12": {"id": "SE12", "season": "winter", "title": "SE12 台下也有一位作者", "prompt": "由台下居民独立写下明年想改的条件；可接、另约或当观众，绝不代签！", "keeps": "明年春页新提案原稿"}
}

const YEAR2_CHALLENGES := {
	"Y2_BACKSIDE": {
		"id": "Y2_BACKSIDE", "title": "第二年 · 背面搬运的折线",
		"prior": "折线画在正面",
		"change": "借用者从台板背面搬运",
		"question": "哪些指示翻面后会左右反转，哪些对称刻痕仍可照读？"
	},
	"Y2_LATE_TIDE_GLARE": {
		"id": "Y2_LATE_TIDE_GLARE", "title": "第二年 · 末潮双要求",
		"prior": "去年仅把开场灯移到末潮",
		"change": "末潮新增一次无直射的远端试读",
		"question": "单靠改时刻已不够，须改灯罩朝向同时兑现两件事。"
	},
	"Y2_MOVE_SLOT": {
		"id": "Y2_MOVE_SLOT", "title": "第二年 · 搬运占满一整段",
		"prior": "去年即时交接 2+2=4 段",
		"change": "搬运改为占 1 整段，总需求 2+1+2=5 段 > 4 段",
		"question": "5 段需求压不进 4 段，须征得谁同意换地点或延时长？"
	},
	"Y2_UNKNOWN_STATE": {
		"id": "Y2_UNKNOWN_STATE", "title": "第二年 · 遇到未识别状态",
		"prior": "去年留了固定流程卡",
		"change": "新人带回无法归类的新状态",
		"question": "增加明确「停下询问」分支并附最小反例样本。"
	}
}

# 02F 十二处草野发现 (CY01–CY12)
const DISCOVERY_IDS := ["CY01", "CY02", "CY03", "CY04", "CY05", "CY06", "CY07", "CY08", "CY09", "CY10", "CY11", "CY12"]

const DISCOVERIES := {
	"CY01": {
		"id": "CY01", "zone": "meadow", "zone_name": "草甸", "title": "CY01 两道浅沟",
		"action_type": "trace_align", "clue": "树屋东侧车轮弧线中段才夹入脚印",
		"rule": "不能仅凭中段脚印断言谁推了第一把；折轮印拓片接 HH01。"
	},
	"CY02": {
		"id": "CY02", "zone": "meadow", "zone_name": "草甸", "title": "CY02 哑了一半的铃",
		"action_type": "sound_control", "clue": "木桥西岸小铃摆动但远处听不全",
		"rule": "同位对比有无软套并看低窗振动纸：分清「没听见」和「没动」。"
	},
	"CY03": {
		"id": "CY03", "zone": "meadow", "zone_name": "草甸", "title": "CY03 一格也不能少",
		"action_type": "stopper_slot", "clue": "五格直槽挡木仅一侧磨亮",
		"rule": "要停第 3 格应把挡木插第 4 格；拔掉则滑停第 5 格。"
	},
	"CY04": {
		"id": "CY04", "zone": "meadow", "zone_name": "草甸", "title": "CY04 谁用过草垫",
		"action_type": "mat_compare", "clue": "HH08 真实放置并停靠过的草垫斜压出一角",
		"rule": "空车与装花车同垫实测；未借过草垫或已撤回时绝不伪造来客！",
		"requires_mat_used": true
	},
	"CY05": {
		"id": "CY05", "zone": "valley", "zone_name": "花谷", "title": "CY05 纸风车的背面",
		"action_type": "viewpoint_flip", "clue": "两人对同一转动写了相反顺逆方向",
		"rule": "保持叶轴不动从两端看，在图旁画小眼睛标明观察面。"
	},
	"CY06": {
		"id": "CY06", "zone": "valley", "zone_name": "花谷", "title": "CY06 走丢的尾音",
		"action_type": "beat_timeline", "clue": "风带碰了三次却只听见两拍",
		"rule": "把响片与无声触碰条放同一时间线，对照同响与错开，区分少碰与重合。"
	},
	"CY07": {
		"id": "CY07", "zone": "mine", "zone_name": "矿山", "title": "CY07 歪着跑的花轮",
		"action_type": "part_swap", "clue": "试车右轮印总先到下一道刻线",
		"rule": "只互换左右轮不动车身推杆：偏斜换边查轮子，不换边保留车架或地面两种解释。"
	},
	"CY08": {
		"id": "CY08", "zone": "mine", "zone_name": "矿山", "title": "CY08 断掉的粉笔路",
		"action_type": "backtrack_range", "clue": "五格空槽向东一吹停第 5 格，开头被擦掉",
		"rule": "仅知移动过则起点可为 1..4；补上「移动 2 格」才唯一确定起点为第 3 格！"
	},
	"CY09": {
		"id": "CY09", "zone": "lake", "zone_name": "星湖", "title": "CY09 两圈水纹",
		"action_type": "frame_check", "clue": "末帧相同的两段同心圆波纹回放",
		"rule": "先后落点与同时不同半径起波可产生相同末帧，须查第一帧而非虚构访客！"
	},
	"CY10": {
		"id": "CY10", "zone": "lake", "zone_name": "星湖", "title": "CY10 被截去的半格",
		"action_type": "unit_convert", "clue": "两根浮标都报「过了 3 格」",
		"rule": "尺甲每格 2 小段得 6，尺乙每格 3 小段得 9，绝不是同一段位移！"
	},
	"CY11": {
		"id": "CY11", "zone": "meadow_slope", "zone_name": "牧坡", "title": "CY11 坡上的空篮",
		"action_type": "orient_control", "clue": "一篮朝下两篮朝上压出三处绒印",
		"rule": "在同一位置换一次朝向并保留对照，才能区分位置影响与篮口朝向影响。"
	},
	"CY12": {
		"id": "CY12", "zone": "meadow_slope", "zone_name": "牧坡", "title": "CY12 折起来的草路",
		"action_type": "reverse_rope", "clue": "四段绳在第 1、2、4 段末系结",
		"rule": "从另一头出发，三结距新起点为 [3, 2, 0] 段——原第 4 段结就在脚下！"
	}
}

static func get_state(book) -> Dictionary:
	return _state(book)

static func _state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase4_depth") or not p.phase4_depth is Dictionary:
		p["phase4_depth"] = {}
	if not p.phase4_depth.has("excursions_02ef") or not p.phase4_depth.excursions_02ef is Dictionary:
		p.phase4_depth["excursions_02ef"] = {
			"seasons_done": {}, # SE01..SE12 -> {note, is_draft_only}
			"live_season_order": [], # 记录实际完成顺序，供跨季防覆盖校验
			"draft_changes": [],
			"year2_done": [],
			"discoveries_done": {}, # CY01..CY12 -> {times, has_new_condition, result}
			"mat_placed_used": false,
			"recent_actions": [], # 最近 2 次主动完成动作类型（02F 暂避规则）
			"miss_streak": {}, # CYxx -> int
			"wait_order": {}, # CYxx -> seq
			"next_wait_seq": 1,
			"active_outing": {}, # 读档锁定的当前出门记录
			"valid_outings": 0
		}
	return p.phase4_depth["excursions_02ef"]

# ==============================================================================
# 02E · 四季接力与跨年故事
# ==============================================================================
static func complete_season_episode(book, ep_id: String, note: String = "", has_recipient_trial: bool = true) -> Dictionary:
	if not SEASON_EPISODES.has(ep_id):
		return {"ok": false, "reason": "unknown_episode"}
	if not has_recipient_trial:
		return {"ok": false, "reason": "needs_recipient_trial", "message": "每季收尾须由当季接收人完成一次试用，可先保存草稿。"}
	var st: Dictionary = _state(book)
	var ep: Dictionary = SEASON_EPISODES[ep_id]
	var season_rank := {"spring": 1, "summer": 2, "autumn": 3, "winter": 4}
	var cur_rank: int = int(season_rank[ep.season])
	var highest_live := 0
	for k in st.seasons_done:
		if not bool(st.seasons_done[k].get("is_draft_only", false)):
			var r: int = int(season_rank[SEASON_EPISODES[k].season])
			if r > highest_live:
				highest_live = r

	# 02E 跨季防覆盖规则：先完成冬页再补春页时，春季改动先入草稿，不直接覆盖冬天正在用的刻度！
	var is_draft := (cur_rank < highest_live)
	st.seasons_done[ep_id] = {
		"season": ep.season,
		"note": note if note != "" else str(ep.keeps),
		"is_draft_only": is_draft
	}
	if not (ep_id in st.live_season_order):
		st.live_season_order.append(ep_id)
	if is_draft:
		st.draft_changes.append({"ep_id": ep_id, "season": ep.season, "note": note if note != "" else str(ep.keeps)})

	return {
		"ok": true,
		"ep_id": ep_id,
		"saved_as_draft_to_protect_live": is_draft,
		"no_attendance_reward": true,
		"message": "%s 已存入草稿（因后续季节台板正在使用，需合并对照并由接手人试一遍才启用）。" % ep_id if is_draft else "%s 试用验收完成，已留下「%s」（不设全勤奖）。" % [ep_id, str(ep.keeps)]
	}

static func resolve_season_draft(book, ep_id: String, accept_merge: bool, recipient_retested: bool = false) -> Dictionary:
	# 02E 跨季合并规则：合并前先对照变化，须接手人按合并稿试一遍才启用；放弃合并时旧版继续使用！
	var st: Dictionary = _state(book)
	var idx := -1
	for i in st.draft_changes.size():
		if str(st.draft_changes[i].get("ep_id", "")) == ep_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "reason": "draft_not_found"}
	if not accept_merge:
		st.draft_changes.remove_at(idx)
		return {
			"ok": true,
			"merged": false,
			"old_live_preserved": true,
			"message": "已放弃合并 %s 草稿，当前正在使用的后续季台板刻度保持不变。" % ep_id
		}
	if not recipient_retested:
		return {
			"ok": false,
			"reason": "needs_recipient_retest",
			"message": "合并跨季草稿前须先请接手人按合并稿试一遍，确认无冲突后再启用！"
		}
	st.draft_changes.remove_at(idx)
	if st.seasons_done.has(ep_id):
		st.seasons_done[ep_id]["is_draft_only"] = false
	return {
		"ok": true,
		"merged": true,
		"old_live_preserved": false,
		"message": "%s 草稿经接手人复试无冲突，已安全合并至在用台板！" % ep_id
	}

static func verify_se07_slots(include_move_slot: bool, agreed_change: bool = false) -> Dictionary:
	# 一天 4 段：厨房连用 2 段 + 排练连用 2 段；加 1 段搬运总需 5 段 > 4
	var needed := 5 if include_move_slot else 4
	var ok := (needed <= 4) or agreed_change
	return {
		"ok": ok,
		"needed_slots": needed,
		"day_slots": 4,
		"schedule": ["厨房(1-2)", "排练(3-4)"] if not include_move_slot else (["协商延至5段或换地"] if agreed_change else []),
		"message": "四段严丝合缝：厨房 1-2 段、排练 3-4 段！" if not include_move_slot else ("已征得双方同意调整地点/时段！" if agreed_change else "加 1 段搬运共需 5 段 > 4 段，严格无解，必须征得同意改地点或延时长！")
	}

static func verify_se10_rulers(old_start: int, old_end: int, new_start: int, new_end: int, unlabeled_unit: bool = false) -> Dictionary:
	if unlabeled_unit:
		return {
			"ok": false,
			"reason": "insufficient_evidence_no_unit",
			"message": "第三把尺未标明单位，证据不足，不能直接断定等长！"
		}
	var len_old := absi(old_end - old_start)
	var len_new := absi(new_end - new_start)
	return {
		"ok": len_old == len_new,
		"old_len": len_old,
		"new_len": len_new,
		"message": "旧尺 %d→%d 与新尺 %d→%d 同单位均为 %d 格，起点不同不影响真实长度！" % [old_start, old_end, new_start, new_end, len_old]
	}

static func complete_year2_challenge(book, y2_id: String) -> Dictionary:
	if not YEAR2_CHALLENGES.has(y2_id):
		return {"ok": false, "reason": "unknown_y2"}
	var st: Dictionary = _state(book)
	if not (y2_id in st.year2_done):
		st.year2_done.append(y2_id)
	return {"ok": true, "y2_id": y2_id, "done_count": st.year2_done.size(), "message": "第二年新条件「%s」已验证入档！" % str(YEAR2_CHALLENGES[y2_id].title)}

static func get_season_status_summary(book) -> Array:
	var st: Dictionary = _state(book)
	var out := []
	for s in SEASONS:
		var done := 0
		for ep in s.episodes:
			if st.seasons_done.has(ep):
				done += 1
		var rem: int = s.episodes.size() - done
		out.append({
			"id": s.id,
			"name": s.name,
			"done": done,
			"total": s.episodes.size(),
			"calm_text": "%s：已完成" % s.name if rem == 0 else "%s：还差 %d 次试用（可随时补演或跳季）" % [s.name, rem]
		})
	return out

# ==============================================================================
# 02F · 草野发现与随机远足 (CY01–CY12 + 3/2/1 签袋与保底)
# ==============================================================================
static func set_grass_mat_status(book, placed_and_used: bool) -> Dictionary:
	var st: Dictionary = _state(book)
	st["mat_placed_used"] = placed_and_used
	# 若撤销草垫，立刻清掉以 CY04 为目标的未完成出门锁签（不扣资格）
	if not placed_and_used and str(st.active_outing.get("id", "")) == "CY04":
		st["active_outing"] = {}
	return {"ok": true, "mat_placed_used": placed_and_used}

static func verify_cy08_chalk_path(moved_steps: int = -1) -> Dictionary:
	# 五格空槽向东一吹停第 5 格：仅知移动过 -> 起点 {1,2,3,4}；补「移动 2 格」-> 唯一起点 3
	if moved_steps <= 0:
		return {"ok": true, "possible_starts": [1, 2, 3, 4], "unique": false, "message": "仅知向东移动过且停在第 5 格，第 1–4 格均可能是起点！"}
	var start_col := 5 - moved_steps
	if start_col < 1 or start_col > 4:
		return {"ok": false, "possible_starts": [], "unique": false, "message": "超出五格直槽范围。"}
	return {"ok": true, "possible_starts": [start_col], "unique": true, "message": "补上「移动 %d 格」后唯一反推出起点为第 %d 格！" % [moved_steps, start_col]}

static func verify_cy10_units() -> Dictionary:
	return {"ok": true, "ruler_a_subunits": 3 * 2, "ruler_b_subunits": 3 * 3, "same_displacement": false, "message": "尺甲 3×2=6 小段、尺乙 3×3=9 小段：同报「3 格」并非同一段位移！"}

static func verify_cy12_reverse_rope() -> Dictionary:
	var forward_knots := [1, 2, 4]
	var reversed_knots := []
	for k in forward_knots:
		reversed_knots.append(4 - int(k))
	return {"ok": true, "forward": forward_knots, "reversed": reversed_knots, "underfoot_knot": 4, "message": "从另一端出发，原 [1,2,4] 结距新起点变为 %s——原第 4 段结就在脚下 (0 段)！" % str(reversed_knots)}

static func build_excursion_bag(book, zone_filter: String = "") -> Dictionary:
	var st: Dictionary = _state(book)
	var recent: Array = st.get("recent_actions", [])
	var tickets := []
	var candidate_tickets := {}
	var skipped := {}

	for cid in DISCOVERY_IDS:
		var meta: Dictionary = DISCOVERIES[cid]
		if zone_filter != "" and str(meta.zone) != zone_filter:
			continue
		# 1. 删掉不真实候选（例如未借出/已撤销的 CY04 草垫）
		if bool(meta.get("requires_mat_used", false)) and not bool(st.get("mat_placed_used", false)):
			skipped[cid] = "untrue_mat_not_used"
			continue
		# 2. 按最近 2 次动作暂避
		if str(meta.action_type) in recent:
			skipped[cid] = "recent_action_cooldown"
			continue
		# 3. 单档取最高票数：真实选择首次后果=3，全新=2，旧事新条件=1
		var done_rec: Dictionary = st.discoveries_done.get(cid, {})
		var w := 0
		if cid == "CY04" and bool(st.get("mat_placed_used", false)) and done_rec.is_empty():
			w = 3
		elif done_rec.is_empty():
			w = 2
		elif bool(done_rec.get("has_new_condition", false)):
			w = 1
		if w <= 0:
			skipped[cid] = "already_done_no_new_condition"
			continue
		candidate_tickets[cid] = w
		for _i in w:
			tickets.append(cid)

	return {
		"tickets": tickets,
		"total_tickets": tickets.size(),
		"candidate_tickets": candidate_tickets,
		"skipped": skipped
	}

static func draw_excursion_invite(book, zone_filter: String = "", slot_1based: int = 1, walk_alone: bool = false) -> Dictionary:
	var st: Dictionary = _state(book)
	if walk_alone:
		return {"ok": true, "mode": "walk_alone", "drawn": "", "message": "「让我自己走」：不弹任何抽签，草野常驻痕迹与小现场均可直接蹲下探索！"}
	# 02F 规则 5：当前已有锁定出门记录时，读档/重开绝不换题！
	if not st.active_outing.is_empty():
		var locked_id := str(st.active_outing.get("id", ""))
		return {
			"ok": true,
			"reload_locked": true,
			"drawn": locked_id,
			"bag": st.active_outing.get("bag_snapshot", {}),
			"message": "沿用本次已锁定的远足记录 %s（读档与重开手册不换题）。" % locked_id
		}

	var bag := build_excursion_bag(book, zone_filter)
	if bag.tickets.is_empty():
		return {"ok": false, "reason": "no_eligible_candidates", "bag": bag, "message": "当前区域暂无新的自动邀请，可自由探索或重玩目录旧现场。"}

	# 02F 规则 4：连续 3 次合格未中保底，优先最早进入等待队列者，再按编号
	var pity_cands := []
	for cid in bag.candidate_tickets:
		if int(st.miss_streak.get(cid, 0)) >= 3:
			pity_cands.append(cid)
	var chosen := ""
	var via_pity := false
	if not pity_cands.is_empty():
		pity_cands.sort_custom(func(a, b):
			var wa: int = int(st.wait_order.get(a, 999999))
			var wb: int = int(st.wait_order.get(b, 999999))
			if wa != wb:
				return wa < wb
			return str(a) < str(b)
		)
		chosen = str(pity_cands[0])
		via_pity = true
	else:
		var idx: int = clampi(slot_1based - 1, 0, bag.tickets.size() - 1)
		chosen = str(bag.tickets[idx])

	# 更新落选计数与等待顺序
	for cid in bag.candidate_tickets:
		if cid == chosen:
			st.miss_streak[cid] = 0
			st.wait_order.erase(cid)
		else:
			st.miss_streak[cid] = int(st.miss_streak.get(cid, 0)) + 1
			if not st.wait_order.has(cid):
				st.wait_order[cid] = int(st.next_wait_seq)
				st.next_wait_seq = int(st.next_wait_seq) + 1

	st["active_outing"] = {
		"id": chosen,
		"zone": str(DISCOVERIES[chosen].zone),
		"via_pity": via_pity,
		"bag_snapshot": bag.candidate_tickets.duplicate(true)
	}
	return {
		"ok": true,
		"reload_locked": false,
		"via_pity": via_pity,
		"drawn": chosen,
		"bag": bag,
		"message": "远足邀请抽中 %s（%s%s；已写入出门记录，读档不换题）。" % [
			chosen, str(DISCOVERIES[chosen].title), " · 触发三次落选保底" if via_pity else ""
		]
	}

static func complete_discovery(book, cy_id: String, substantive_action: bool = true) -> Dictionary:
	if not DISCOVERIES.has(cy_id):
		return {"ok": false, "reason": "unknown_cy"}
	var meta: Dictionary = DISCOVERIES[cy_id]
	var st: Dictionary = _state(book)
	if bool(meta.get("requires_mat_used", false)) and not bool(st.get("mat_placed_used", false)):
		return {"ok": false, "reason": "mat_not_used", "message": "未借出并实停过草垫，绝不伪造草垫压痕！"}
	var prev: Dictionary = st.discoveries_done.get(cy_id, {"times": 0, "has_new_condition": false})
	st.discoveries_done[cy_id] = {
		"times": int(prev.get("times", 0)) + 1,
		"has_new_condition": false,
		"rule_verified": true
	}
	# 记录最近 2 次动作类型供下次暂避
	var act := str(meta.action_type)
	var rec_acts: Array = st.get("recent_actions", [])
	rec_acts.erase(act)
	rec_acts.append(act)
	while rec_acts.size() > 2:
		rec_acts.pop_front()
	st["recent_actions"] = rec_acts

	if str(st.active_outing.get("id", "")) == cy_id:
		st["active_outing"] = {}
	if substantive_action:
		st["valid_outings"] = int(st.get("valid_outings", 0)) + 1
	return {
		"ok": true,
		"cy_id": cy_id,
		"valid_outings": int(st.get("valid_outings", 0)),
		"recent_actions": rec_acts.duplicate(),
		"message": "%s 现场调查完成：%s" % [str(meta.title), str(meta.rule)]
	}
