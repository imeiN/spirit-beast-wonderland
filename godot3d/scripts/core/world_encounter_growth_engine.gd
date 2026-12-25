extends RefCounted
class_name WorldEncounterGrowthEngine
# 02D 世界偶遇与长期后果（Q01–Q12 精确签袋抽取与三连未中保底） + 01B 主角的八次长大（G01–G08 + 三体态 + 书签 + 双人生路线）。
# 核心红线：
# - 02D: 签重只取最高适用档（个人选择后果=3 / 新事件=2 / 旧事件新条件=1），绝不相加；
#        同事件连续 3 次符合却未被抽到 -> 第 4 次必中（同龄看最早入队再看编号）；
#        零离线扣款、零新增货币/经验、选择「这次不去」绝不自动造成惩罚。
# - 01B: 水位蓝线与身高小木叶分列；三种体态（child/preteen/teen）由孩子自选；
#        四种主页书签与「木板借不借」绝不贴性格标签（绝不写「自私」），巡游与留校随时可换且保留全部纪念物。

const ENCOUNTERS := [
	{
		"id": "Q01", "name": "水沟里的纸旗", "zone": "meadow", "facility_req": "", "excludes": [],
		"first_sight": "回草甸发现主渠两面纸旗同时倒了，轮灌时最后一面旗却没倒。",
		"decision_a": "只开主渠一侧查分流，并亲眼确认末畦水位",
		"decision_b": "交换轮灌首末次序查沿程损失并立对照牌",
		"aftermath": "小鹿把对照牌绑在闸边；若新记录推翻旧猜想则换牌，保留 A02 原路线。"
	},
	{
		"id": "Q02", "name": "退回的围裙", "zone": "valley", "facility_req": "", "excludes": [],
		"first_sight": "花谷微风里，绳上三件围裙只有中间那一件干透了。",
		"decision_a": "先换位置不换衣料，再换衣料不换位置做对照",
		"decision_b": "用绕绕布袋（或桌面风箱）逐格测风口流向",
		"aftermath": "下一回风谷会响起口哨或留下迎风手势牌。"
	},
	{
		"id": "Q03", "name": "多出来的车声", "zone": "mine", "facility_req": "", "excludes": [],
		"first_sight": "矿路上空车推过去也有一声清脆异响。",
		"decision_a": "箱与车分开，先后跑空车和同重假件定位声源",
		"decision_b": "请狸猫留样盒试车台，双行程条对照排查",
		"aftermath": "狸猫留下试车台，豆钉不在时仍可用编号样盒复验。"
	},
	{
		"id": "Q04", "name": "椅子下的新影子", "zone": "pasture", "facility_req": "", "excludes": [],
		"first_sight": "牧坡空位上多出一盘点心，椅子却还没署名。",
		"decision_a": "保留未到牌并加侧篮，确保客人到了能直接落座",
		"decision_b": "请送餐者改用暂存夹，不提前替匿名客人署名",
		"aftermath": "小羊改用侧篮与暂存夹，绝不借此提前写死寄信者。"
	},
	{
		"id": "Q05", "name": "每人一张头号票", "zone": "street", "facility_req": "mobile_stall", "excludes": ["Q06"],
		"first_sight": "移动摊两头领出来的第一张号票竟然都写着「一号」！",
		"decision_a": "给两端加来源标（花车一、钟市一）并定轮换顺序",
		"decision_b": "改按约定时段分端服务并留双存根核对",
		"aftermath": "下次移动摊自动读取上次真实结束端，改为从另一端先叫号！"
	},
	{
		"id": "Q06", "name": "反穿的雨衣", "zone": "street", "facility_req": "rain_locker", "excludes": ["Q05"],
		"first_sight": "阵雨突来，没有雨棚柜的那一端把雨衣挂在了柜前。",
		"decision_a": "征得居民本人同意后安排雨天代送（不代签收）",
		"decision_b": "启用公用雨棚分时段轮换使用并重新确认",
		"aftermath": "同意者在下一次雨天到岗；未经同意绝不强派，先留代送请求。"
	},
	{
		"id": "Q07", "name": "风车唱得太响", "zone": "valley", "facility_req": "balancer", "excludes": ["Q08"],
		"first_sight": "选装匀风轮后，花谷后台排练时风车声快把口令盖住了。",
		"decision_a": "对照开轮与停轮波形，定出先演后制错峰单",
		"decision_b": "加装可调转向片，辟出背风排练站",
		"aftermath": "留下一份错峰单或背风站；换回应急袋后旧档案仍可演练。"
	},
	{
		"id": "Q08", "name": "昨天的顺风", "zone": "valley", "facility_req": "emergency_bag", "excludes": ["Q07"],
		"first_sight": "选用应急袋后，今早只剩一根风带还鼓着，容易把存风重算。",
		"decision_a": "用实物夹分开「风向标」和「期初存量带」",
		"decision_b": "改用双栏表，连跑一班存 1、一班用 1 验证不重记",
		"aftermath": "下一次开班自动显示期初存风，演练不向真实试营借风。"
	},
	{
		"id": "Q09", "name": "第四封回信", "zone": "lake", "facility_req": "", "excludes": [],
		"first_sight": "星湖钟面慢了一格，同站重发与分区双印同时冒了出来。",
		"decision_a": "先校时再拔一条测试线，如实保留其余未齐响应",
		"decision_b": "先按来源印章分流，再逐线排查不虚报全齐",
		"aftermath": "下一次交接自动沿用玩家先查的顺序，原钟制不变。"
	},
	{
		"id": "Q10", "name": "寄回去的海图", "zone": "reef", "facility_req": "", "excludes": [],
		"first_sight": "礁岸一位旅客照着海图走，结果绕回了出发点。",
		"decision_a": "留一块岸海不变地标，做双面海图给船客反向复走",
		"decision_b": "改做穿孔对照框，从船面与岸面分别核对箭头",
		"aftermath": "礁岸留下双面图或对照框，往返旅客都能直接读懂。"
	},
	{
		"id": "Q11", "name": "不该亮的那间屋", "zone": "town", "facility_req": "", "excludes": [],
		"first_sight": "账本写着整街已装灯，可低窗住户那边其实还暗着。",
		"decision_a": "按低窗视角实走，把「已装 / 可用 / 待修」三栏分开",
		"decision_b": "优先检修待修盏并安排临时接应，修好即归档",
		"aftermath": "南枝今后每次对照复查另一项，绝不再把安装当成已可用。"
	},
	{
		"id": "Q12", "name": "别人画的门框", "zone": "treehouse", "facility_req": "", "excludes": [],
		"first_sight": "树屋门框上多了一截小满新画的短尺起点。",
		"decision_a": "请小满说清零点，两处读回同一长度即接受新画法",
		"decision_b": "保留并排刻线并加一张透明对齐片供两人对照",
		"aftermath": "门框保留并排刻线，切换巡游或留校均不清除这份纪念。"
	}
]

const GROWTH_STAGES := [
	{"id": "G01", "title": "新居民", "milestone": "初到群岛", "first_deed": "给四个收水处各留一个标记", "trace": "A02 后门框画下第一条水位蓝线（与身高木叶分列）", "suggested_body": "child"},
	{"id": "G02", "title": "见习星旅人", "milestone": "A06", "first_deed": "决定借出哪种水尺、先去哪一侧调查", "trace": "借具在桌面留下灰色轮廓，备用件随时可取", "suggested_body": "child"},
	{"id": "G03", "title": "探险搭档", "milestone": "A22", "first_deed": "给无名客人设计空牌和等候处，请不同身形居民试用", "trace": "家里留下的不是分数，是使用过的椅脚痕迹", "suggested_body": "child"},
	{"id": "G04", "title": "记录员", "milestone": "B22", "first_deed": "保留相互矛盾的两份记录并署名更正为实际观测", "trace": "旧记录随时可翻回，居民按更正后时间到场", "suggested_body": "preteen"},
	{"id": "G05", "title": "领航员", "milestone": "C22", "first_deed": "规划一条给低处居民使用的取件路线并召集协作", "trace": "实际使用者在图上标出仍看不清的拐角", "suggested_body": "preteen"},
	{"id": "G06", "title": "工坊师", "milestone": "D06+E06", "first_deed": "出一张能暴露空车误报的检查单，让学徒先试", "trace": "作品并列陈列第一版、返修版和学徒改法", "suggested_body": "teen"},
	{"id": "G07", "title": "建设者", "milestone": "F06", "first_deed": "在冲突街区诉求间公开预算理由并模拟故障再决策", "trace": "受益街区与仍需绕行街区都会写来真实回信", "suggested_body": "teen"},
	{"id": "G08", "title": "守护者", "milestone": "G06", "first_deed": "退后一步，让小满自己选量具、立新标并解释测法", "trace": "树屋门框第一次出现两个人的小木叶身高刻痕", "suggested_body": "teen"}
]

const BODY_SCALES := {
	"child": {"label": "儿童体态（1.00×）", "scale": 1.00},
	"preteen": {"label": "小少年体态（1.08×）", "scale": 1.08},
	"teen": {"label": "少年体态（1.16×）", "scale": 1.16}
}

const HOME_BOOKMARKS := {
	"none": "未插书签（随性探索）",
	"try_alone": "想自己试（精简提示，先动手）",
	"hear_guide": "想听人讲（多一段暖心讲解）",
	"with_buddy": "想和伙伴一起做（优先双人合练）",
	"quiet_walk": "想安静走走（免打扰散步节奏）"
}

const PLANK_CHOICES := {
	"lend": {"label": "借给邻居", "note": "在图上标明归还地点，河狸先摆临时矮台；本人开工时随时可取代用品。"},
	"schedule_swap": {"label": "约个时间轮用", "note": "摊开两份排程错峰交接，下次收到双方签名的便条。"},
	"keep_for_now": {"label": "先留着自用", "note": "河狸改用旧支架并约你完工后比对两种结构——拒绝完全正常，绝不贴负面标签！"},
	"undecided": {"label": "还没想好", "note": "保持现状，以后随时从门边挂钩重新开口，不限时。"}
}

const LIFE_ROUTES := {
	"roam": {"name": "巡游路线", "desc": "保留小树屋与便携工具包，从上回停留的岛出发帮他人工作台，独有成果：记录众人修改足迹的航图。"},
	"academy": {"name": "留校路线", "desc": "把旧地点改造成可对比两种方法的小学坊，接最多一件远程请求，独有成果：学生独立作品架。"}
}

static func get_encounter(qid: String) -> Dictionary:
	for q in ENCOUNTERS:
		if str(q.id) == qid:
			return q
	return {}

static func ensure_world_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("world_integration") or not (p.world_integration is Dictionary):
		p["world_integration"] = {}
	var wi: Dictionary = p.world_integration
	if not wi.has("encounters") or not (wi.encounters is Dictionary):
		wi["encounters"] = {
			"history": {},            # qid -> {seen_count, resolved, last_choice, skipped_quietly, new_condition}
			"miss_streaks": {},       # qid -> int consecutive eligible misses
			"enqueue_order": {},      # qid -> int order
			"next_enqueue_seq": 1,
			"recent_actions": [],     # last 2 active qids
			"mobile_stall_last_end": "flower_cart", # flower_cart | bell_market
			"active_facility": "balancer" # balancer | emergency_bag | mobile_stall | rain_locker
		}
	if not wi.has("growth_01b") or not (wi.growth_01b is Dictionary):
		wi["growth_01b"] = {
			"unlocked_stages": ["G01"],
			"water_blue_mark_cm": 60,
			"height_leaf_notches": [108],
			"xiaoman_height_notch": 0,
			"home_bookmark": "none",
			"plank_choice": "undecided",
			"life_route": "roam",
			"route_mementos": []
		}
	return wi

# 02D 精确签袋构建与抽取（复现 02D 第 28–32 行算例：Q02 占 1–2 签，Q07 占 3–5 签，抽 4 命中 Q07；三连未中第 4 次必中）
static func build_ticket_bag(book, zone: String, active_facilities: Array = [], personal_choice_consequences: Array = []) -> Dictionary:
	var wi: Dictionary = ensure_world_state(book)
	var enc: Dictionary = wi.encounters
	var hist: Dictionary = enc.history
	var recent: Array = enc.get("recent_actions", [])
	var misses: Dictionary = enc.miss_streaks
	var order_map: Dictionary = enc.enqueue_order

	var candidates: Array = []
	var ticket_slots: Array = [] # [{slot_index_1based, qid, weight}]
	var pity_candidates: Array = []
	var admitted_ids: Dictionary = {}

	for q in ENCOUNTERS:
		var qid: String = str(q.id)
		if zone != "" and str(q.zone) != zone:
			continue
		var freq: String = str(q.facility_req)
		if freq != "" and not (freq in active_facilities):
			continue
		# 02D 互斥约束（如 Q05/Q06、Q07/Q08）：若互斥项已在本轮入袋或刚近两次触发，则不再同袋冲突
		var excluded: bool = false
		for ex_id in q.get("excludes", []):
			var exs: String = str(ex_id)
			if admitted_ids.has(exs) or (exs in recent):
				excluded = true
				break
		if excluded:
			continue
		var rec: Dictionary = hist.get(qid, {})
		if bool(rec.get("skipped_quietly", false)) and not bool(rec.get("new_condition", false)):
			continue
		if qid in recent:
			continue
		# 只取最高适用档，绝不相加（3 / 2 / 1）
		var seen: int = int(rec.get("seen_count", 0))
		var is_conseq: bool = qid in personal_choice_consequences and seen == 0
		var has_new_cond: bool = bool(rec.get("new_condition", false))
		var weight: int = 0
		if is_conseq:
			weight = 3
		elif seen == 0:
			weight = 2
		elif has_new_cond:
			weight = 1
		else:
			continue

		if not order_map.has(qid):
			order_map[qid] = int(enc.next_enqueue_seq)
			enc.next_enqueue_seq = int(enc.next_enqueue_seq) + 1

		var streak: int = int(misses.get(qid, 0))
		var cand := {
			"id": qid,
			"name": str(q.name),
			"weight": weight,
			"miss_streak": streak,
			"enqueue_seq": int(order_map[qid])
		}
		candidates.append(cand)
		admitted_ids[qid] = true
		if streak >= 3:
			pity_candidates.append(cand)
		for _t in weight:
			ticket_slots.append({"slot": ticket_slots.size() + 1, "id": qid, "weight": weight})

	pity_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.miss_streak) != int(b.miss_streak):
			return int(a.miss_streak) > int(b.miss_streak)
		if int(a.enqueue_seq) != int(b.enqueue_seq):
			return int(a.enqueue_seq) < int(b.enqueue_seq)
		return str(a.id) < str(b.id)
	)

	return {
		"candidates": candidates,
		"ticket_slots": ticket_slots,
		"total_tickets": ticket_slots.size(),
		"pity_target": pity_candidates[0] if not pity_candidates.is_empty() else {}
	}

# deterministic_slot_1based > 0 时按指定签号抽取（便于精确单元测试与可复核重演）
# 实时抵达抽取（deterministic_slot_1based <= 0）会锁定本次抵达签果直至玩家处理或略过，防止读档/重开刷签！
static func draw_encounter(book, zone: String, active_facilities: Array = [], personal_choice_consequences: Array = [], deterministic_slot_1based: int = -1) -> Dictionary:
	var wi: Dictionary = ensure_world_state(book)
	var enc: Dictionary = wi.encounters
	var fac_sorted: Array = active_facilities.duplicate()
	fac_sorted.sort()
	var arrival_key: String = "%s|%s" % [zone, ",".join(PackedStringArray(fac_sorted))]
	var bag: Dictionary = build_ticket_bag(book, zone, active_facilities, personal_choice_consequences)
	var cands: Array = bag.candidates
	if deterministic_slot_1based <= 0 and enc.get("locked_draw", {}) is Dictionary:
		var ld: Dictionary = enc.get("locked_draw", {})
		var lqid: String = str(ld.get("qid", ""))
		if lqid != "" and str(ld.get("key", "")) == arrival_key:
			for c in cands:
				if str(c.id) == lqid:
					return {
						"ok": true,
						"quiet_walk": false,
						"locked_replay": true,
						"via_pity": bool(ld.get("via_pity", false)),
						"slot": int(ld.get("slot", 0)),
						"total_tickets": int(ld.get("total_tickets", int(bag.total_tickets))),
						"drawn": get_encounter(lqid),
						"bag": bag
					}
	if cands.is_empty():
		return {"ok": true, "drawn": {}, "quiet_walk": true, "message": "当前没有新偶遇候选，安静逛逛岛屿吧。"}
	var misses: Dictionary = enc.miss_streaks

	var picked_id: String = ""
	var via_pity: bool = false
	var chosen_slot: int = 0
	if not bag.pity_target.is_empty():
		picked_id = str(bag.pity_target.id)
		via_pity = true
	else:
		var total: int = int(bag.total_tickets)
		if deterministic_slot_1based >= 1 and deterministic_slot_1based <= total:
			chosen_slot = deterministic_slot_1based
		else:
			chosen_slot = (randi() % total) + 1
		picked_id = str(bag.ticket_slots[chosen_slot - 1].id)

	# 更新连未中计数：抽中者归零，其余合格候选 +1
	for c in cands:
		var cid: String = str(c.id)
		if cid == picked_id:
			misses[cid] = 0
		else:
			misses[cid] = int(misses.get(cid, 0)) + 1

	if deterministic_slot_1based <= 0:
		enc["locked_draw"] = {
			"key": arrival_key,
			"qid": picked_id,
			"slot": chosen_slot,
			"total_tickets": int(bag.total_tickets),
			"via_pity": via_pity
		}

	return {
		"ok": true,
		"quiet_walk": false,
		"locked_replay": false,
		"via_pity": via_pity,
		"slot": chosen_slot,
		"total_tickets": int(bag.total_tickets),
		"drawn": get_encounter(picked_id),
		"bag": bag
	}

static func resolve_encounter(book, qid: String, choice: String) -> Dictionary:
	var q: Dictionary = get_encounter(qid)
	if q.is_empty():
		return {"ok": false, "reason": "unknown_encounter"}
	var wi: Dictionary = ensure_world_state(book)
	var enc: Dictionary = wi.encounters
	var rec: Dictionary = enc.history.get(qid, {"seen_count": 0, "resolved": false, "last_choice": "", "skipped_quietly": false, "new_condition": false})
	var ld_cur = enc.get("locked_draw", {})
	if ld_cur is Dictionary and str(ld_cur.get("qid", "")) == qid:
		enc["locked_draw"] = {}
	if choice == "skip_this_time":
		rec["skipped_quietly"] = true
		enc.history[qid] = rec
		return {"ok": true, "skipped": true, "grants_currency_or_xp": false, "message": "已记下「这次不去」，暂不主动提示，也不会产生任何负面后果。"}
	rec["seen_count"] = int(rec.get("seen_count", 0)) + 1
	rec["resolved"] = true
	rec["last_choice"] = choice
	rec["skipped_quietly"] = false
	rec["new_condition"] = false
	enc.history[qid] = rec
	# 保留最近两次主动完成记录以防连刷重复
	var recent: Array = enc.get("recent_actions", [])
	recent.append(qid)
	if recent.size() > 2:
		recent.pop_front()
	enc["recent_actions"] = recent

	var extra_note := ""
	# Q05 移动摊双一号票：记录上次结束端并自动切换下一回先叫另一端
	if qid == "Q05":
		var prev_end: String = str(enc.get("mobile_stall_last_end", "flower_cart"))
		var next_first: String = "bell_market" if prev_end == "flower_cart" else "flower_cart"
		enc["mobile_stall_last_end"] = next_first
		extra_note = " 下一次开摊自动从「%s」先叫号，绝不重复上一回结束端。" % ("钟市端" if next_first == "bell_market" else "花车端")

	return {
		"ok": true,
		"skipped": false,
		"grants_currency_or_xp": false,
		"aftermath": str(q.aftermath) + extra_note
	}

# ========== 01B 主角的八次长大 ==========
static func get_hero_body_scale(book) -> float:
	if book == null:
		return 1.0
	var stage: String = str(book.profile().get("body_stage", "child"))
	return float(BODY_SCALES.get(stage, BODY_SCALES["child"]).scale)

static func set_body_stage(book, stage_key: String) -> Dictionary:
	if not BODY_SCALES.has(stage_key):
		return {"ok": false, "reason": "invalid_body_stage"}
	book.profile()["body_stage"] = stage_key
	var g: Dictionary = ensure_world_state(book).growth_01b
	var notch_val: int = 108 if stage_key == "child" else (124 if stage_key == "preteen" else 142)
	var notches: Array = g.get("height_leaf_notches", [108])
	if not (notch_val in notches):
		notches.append(notch_val)
		notches.sort()
	g["height_leaf_notches"] = notches
	return {
		"ok": true,
		"body_stage": stage_key,
		"scale": float(BODY_SCALES[stage_key].scale),
		"water_blue_mark_cm": int(g.water_blue_mark_cm),
		"height_leaf_notches": notches.duplicate()
	}

static func is_growth_stage_earned(book, stage_id: String) -> bool:
	if book == null or stage_id == "G01":
		return true
	var p: Dictionary = book.profile()
	var adv: Dictionary = p.get("adventure", {})
	var wf: Dictionary = adv.get("world_flags", {})
	var qs: Dictionary = adv.get("quest_states", {})
	var tv_done: Dictionary = p.get("phase5_academy", {}).get("tiered_voyage", {}).get("realms_done", {})
	var ch0_done: int = book.completed_mainline_count(0)
	var ch1_done: int = book.completed_mainline_count(1)
	var ch2_done: int = book.completed_mainline_count(2)
	match stage_id:
		"G02":
			return ch0_done >= 6 or bool(wf.get("boss_defeated", false)) or bool(book.state.flags.get("boss_defeated", false)) or str(qs.get("A06", "")) == "completed"
		"G03":
			return ch0_done >= 22 or bool(wf.get("trial_south_memory", false)) or bool(book.state.flags.get("trial_south_memory", false)) or str(qs.get("A22", "")) == "completed"
		"G04":
			return ch1_done >= 22 or bool(wf.get("trial_gate_ch2_star_tower", false)) or bool(book.state.flags.get("trial_gate_ch2_star_tower", false)) or str(qs.get("B22", "")) == "completed"
		"G05":
			return ch2_done >= 22 or bool(wf.get("trial_gate_ch3_lighthouse", false)) or bool(book.state.flags.get("trial_gate_ch3_lighthouse", false)) or str(qs.get("C22", "")) == "completed"
		"G06":
			var d_ok: bool = bool(tv_done.get("D06", false)) or bool(wf.get("D06_done", false)) or str(qs.get("D06", "")) == "completed"
			var e_ok: bool = bool(tv_done.get("E06", false)) or bool(wf.get("E06_done", false)) or str(qs.get("E06", "")) == "completed"
			return (d_ok and e_ok) or str(qs.get("WJ06", "")) == "completed"
		"G07":
			return bool(tv_done.get("F06", false)) or bool(wf.get("F06_done", false)) or str(qs.get("F06", "")) == "completed" or str(qs.get("WJ12", "")) == "completed"
		"G08":
			return bool(tv_done.get("G06", false)) or bool(wf.get("G06_done", false)) or str(qs.get("G06", "")) == "completed" or str(qs.get("WJ24", "")) == "completed"
	return false

static func unlock_growth_stage(book, stage_id: String, enforce_milestone: bool = false) -> Dictionary:
	var g: Dictionary = ensure_world_state(book).growth_01b
	var unlocked: Array = g.get("unlocked_stages", ["G01"])
	if enforce_milestone and not (stage_id in unlocked) and not is_growth_stage_earned(book, stage_id):
		return {
			"ok": false,
			"earned": false,
			"unlocked_count": unlocked.size(),
			"xiaoman_height_notch": int(g.get("xiaoman_height_notch", 0))
		}
	if not (stage_id in unlocked):
		unlocked.append(stage_id)
	g["unlocked_stages"] = unlocked
	if stage_id == "G08" and int(g.get("xiaoman_height_notch", 0)) == 0:
		g["xiaoman_height_notch"] = 104
	return {"ok": true, "earned": true, "unlocked_count": unlocked.size(), "xiaoman_height_notch": int(g.get("xiaoman_height_notch", 0))}

static func set_home_bookmark(book, bookmark_key: String) -> bool:
	if not HOME_BOOKMARKS.has(bookmark_key):
		return false
	ensure_world_state(book).growth_01b["home_bookmark"] = bookmark_key
	return true

static func choose_plank_borrow(book, choice_key: String) -> Dictionary:
	if not PLANK_CHOICES.has(choice_key):
		return {"ok": false}
	ensure_world_state(book).growth_01b["plank_choice"] = choice_key
	return {
		"ok": true,
		"choice": choice_key,
		"touches_bridge_planks": false,
		"negative_label": "",
		"note": str(PLANK_CHOICES[choice_key].note)
	}

static func switch_life_route(book, route_key: String) -> Dictionary:
	if not LIFE_ROUTES.has(route_key):
		return {"ok": false}
	var g: Dictionary = ensure_world_state(book).growth_01b
	g["life_route"] = route_key
	var mementos: Array = g.get("route_mementos", [])
	var tag: String = "MEMENTO_" + route_key.to_upper()
	var newly_granted: bool = false
	if not (tag in mementos):
		mementos.append(tag)
		newly_granted = true
	g["route_mementos"] = mementos
	return {
		"ok": true,
		"life_route": route_key,
		"newly_granted_memento": newly_granted,
		"mementos": mementos.duplicate()
	}
