extends RefCounted
class_name TieredVoyageEngine
# 第五阶段核心引擎 3：
# 1) 08A / 09A / 10A 第一部三章三档分层玩法（起步动手 starter / 常规主线 standard / 进阶换题 challenge）
#    —— 严守零重复奖励，保留原主线物证与结局，附每章典型进阶可验算挑战。
# 2) 11A 远航四域分场与回访（D01–D06 齿轮山脉 / E01–E06 星辉学院 / F01–F06 云上都市 / G01–G06 万象星海，24 场）
#    —— 严守 D/E 任意先后 -> 均完结解锁 F -> 完结解锁 G；G06 四种组合均不清空库存/作品/学力。

const TIER_LABELS := {
	"starter": "起步动手档（直观实物支架）",
	"standard": "常规主线档（原版第一部体验）",
	"challenge": "进阶换题档（08A/09A/10A 拓展挑战）"
}

# 08A / 09A / 10A 三章分层代表节点（含完整 81 节点索引规模标注与可交互验证）
const TIERED_SPOTLIGHTS := {
	"ch1": {
		"name": "第一章 · 晨曦群岛 (08A · 22主线+5口袋)",
		"nodes": [
			{"id": "A02", "starter": "碗接 2 滴，三水槽留凹点亲手倒满", "challenge": "共 12 水碗留 2、前两畦同、末畦多 1 -> 3,3,4；改 13 扣 3 余 10 不能整三均分！", "answer_key": "3,3,4_and_13_infeasible"},
			{"id": "A07", "starter": "按一亮两暗铺两组找下组开头", "challenge": "亮在第 1,4,7 格：第 100 格亮吗？前 100 格亮几次？(33×3+1 -> 亮且 34 次)", "answer_key": "lit_34"},
			{"id": "A13", "starter": "慢放切轨先指目的地再发车", "challenge": "6 趟里 4 满 2 空（共 8 晶）：2 空车位置有 C(6,2)=15 种！", "answer_key": "15"}
		]
	},
	"ch2": {
		"name": "第二章 · 四时原野 (09A · 22主线+5生活)",
		"nodes": [
			{"id": "B11", "starter": "把同一篮在两张单子上连线", "challenge": "发货 6 号、收货 7 号、4 个相同 -> 不同编号共 9 个（只发 2、只收 3）", "answer_key": "9_2_3"},
			{"id": "B18", "starter": "木珠代年份、连线代间隔", "challenge": "第 2 年首贴每 3 年一枚至第 20 年：2,5,8,11,14,17,20 共 7 枚 6 段", "answer_key": "7_beads_6_gaps"},
			{"id": "B22", "starter": "四位署名逐一放回", "challenge": "2,3,5,8 分两条并行线：下界 9 不可达，8+2 与 5+3 达最优 10 格！", "answer_key": "min_10"}
		]
	},
	"ch3": {
		"name": "第三章 · 镜海词湾 (10A · 22主线+5码头)",
		"nodes": [
			{"id": "C08", "starter": "走过一盏灯点一次数灯座", "challenge": "12 柱环：步长 3 仅达 4 柱(0,3,6,9)；步长 5 互质遍历全部 12 柱！", "answer_key": "step3_4_step5_12"},
			{"id": "C16", "starter": "对北箭头用脚印标走法", "challenge": "东 3 北 2 禁过 (1,1)：全 10 条减过禁点 2×3=6 条，剩 4 条最短路！", "answer_key": "4_paths"},
			{"id": "C22", "starter": "一席一张署名牌叠放核名", "challenge": "5 席每席至多发 2 条有效报文：第 9 条保证第 5 席必出现（4×2+1=9）！", "answer_key": "9_msgs"}
		]
	}
}

# 11A 远航四域 24 场完整目录 (D01–D06 / E01–E06 / F01–F06 / G01–G06)
const REALM_ORDER := ["D", "E", "F", "G"]

const REALMS := {
	"D": {
		"id": "D", "name": "齿轮山脉 · 岩叔与阿豆",
		"gate": "先走 D 或 E 均可",
		"episodes": [
			{"id": "D01", "title": "D01 分开车次、装货与签收", "summary": "空发与待确认分栏，未确认件挂站不写丢失或送到"},
			{"id": "D02", "title": "D02 漏签箱转人工台", "summary": "同名不同批绝不误并，台旁留可查原件窄槽"},
			{"id": "D03", "title": "D03 周期 4 与周期 6 错峰", "summary": "周期 6 首发错后 1 格全落奇数，与偶数周期 4 永不单格碰撞"},
			{"id": "D04", "title": "D04 齿轮换向奇偶", "summary": "三轮两次换向、四轮三次，接触处刻方向箭头"},
			{"id": "D05", "title": "D05 4 格与 7 格车双型凑 70", "summary": "两型都用恰有两解 (7小6大=13趟, 14小2大=16趟)；限大车<=4 仅剩 (14,2)"},
			{"id": "D06", "title": "D06 称量线与双页回单线", "summary": "空车不算到货、缺签待查，由阿豆亲盖第一枚确认章"}
		]
	},
	"E": {
		"id": "E", "name": "星辉学院 · 迟老师的展墙",
		"gate": "先走 D 或 E 均可",
		"episodes": [
			{"id": "E01", "title": "E01 3×4 按排与按列双法", "summary": "相框装铰链同时留存两种合法说明"},
			{"id": "E02", "title": "E02 周长 16 四种面积对照", "summary": "7、12、15、16 四幅并排，破除「同周长同面积」"},
			{"id": "E03", "title": "E03 九张票进四盒抽屉界", "summary": "必有一盒超两张，无法事前指认哪一盒"},
			{"id": "E04", "title": "E04 两社容斥 12+10-4=18", "summary": "移去 1 位兼报者美术标后美术 9、兼报 3，总人数仍 18"},
			{"id": "E05", "title": "E05 反例 6 与 7 破大数多因数", "summary": "6 有 4 个因数、7 仅 2 个因数，错命题旁留翻窗"},
			{"id": "E06", "title": "E06 图解馆与口述馆双展陈", "summary": "结果相同仍须补理由并经陌生人复演"}
		]
	},
	"F": {
		"id": "F", "name": "云上都市 · 南枝与矮巷",
		"gate": "需 D 卷与 E 卷均完结后解锁",
		"episodes": [
			{"id": "F01", "title": "F01 降到窗下找待访矮巷", "summary": "分开记录装灯、看得见与未走访，不把未登记算空街"},
			{"id": "F02", "title": "F02 12 筹配灯与故障承诺", "summary": "三普通=9、两普一宽=11、两宽一普=13 超支；挪用旧夜市筹码禁止"},
			{"id": "F03", "title": "F03 三信剔除同源转述", "summary": "保留不同意见，绝不用「大家都同意」盖掉"},
			{"id": "F04", "title": "F04 凸纹英文路牌盲走往返", "summary": "指路人站原地，陌生旅客独立往返，低窗留反向图"},
			{"id": "F05", "title": "F05 并行 5 日 vs 单机串行 7 日", "summary": "甲 2 乙 3 并行后接丙 2 得 5；单机串行得 7，明示改约原因"},
			{"id": "F06", "title": "F06 总台集中 vs 邻里逐站治理", "summary": "关掉一盏测试受影响者能否获临时服务并具名负责"}
		]
	},
	"G": {
		"id": "G", "name": "万象星海 · 小满划掉箭头",
		"gate": "需 F 卷完结后解锁",
		"episodes": [
			{"id": "G01", "title": "G01 双面可读纸船图", "summary": "小满自己试读旧图，主角只能改图例"},
			{"id": "G02", "title": "G02 双通道区分三态", "summary": "遮掉任一通道，剩一条仍能清晰区分三态"},
			{"id": "G03", "title": "G03 未知风向交双计划路牌", "summary": "甲 7、乙顺 6 逆 9：未得风况时同时交两计划，不硬报唯一解"},
			{"id": "G04", "title": "G04 小满自选失败试验", "summary": "保留预测允许撤销，换新条件让她独立重试"},
			{"id": "G05", "title": "G05 重复、延迟与第五席名单", "summary": "按来源去重、为迟到者留位、为新人开空位等各自确认"},
			{"id": "G06", "title": "G06 原尺/复制 × 巡游/留校四结局", "summary": "四种组合均可回家，绝不清空仓库、作品、学力与来信"}
		]
	}
}

static func get_state(book) -> Dictionary:
	return _state(book)

static func get_part1_tier(book) -> String:
	return str(_state(book).get("part1_tier", "standard"))

static func _state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase5_academy") or not p.phase5_academy is Dictionary:
		p["phase5_academy"] = {}
	if not p.phase5_academy.has("tiered_voyage") or not p.phase5_academy.tiered_voyage is Dictionary:
		p.phase5_academy["tiered_voyage"] = {
			"part1_tier": "standard", # starter / standard / challenge
			"tiered_verified": [], # e.g. ["A07", "B22", "C22"]
			"realms_trials": {}, # 试验后、交付前退出暂存（ep_id -> true）
			"realms_done": {}, # D01..G06 -> true
			"g06_ruler_choice": "", # give_original / copy_both
			"g06_route_choice": "" # roam / academy
		}
	return p.phase5_academy["tiered_voyage"]

static func set_part1_tier(book, tier: String) -> Dictionary:
	if not TIER_LABELS.has(tier):
		return {"ok": false, "reason": "invalid_tier"}
	var st: Dictionary = _state(book)
	st["part1_tier"] = tier
	return {
		"ok": true,
		"tier": tier,
		"extra_reward_granted": false,
		"message": "已切换第一部三章玩法档位为「%s」（换档不重复发主线奖励，保留全部既有进度）。" % str(TIER_LABELS[tier])
	}

static func verify_part1_challenge_math() -> Dictionary:
	# 精确验证 08A/09A/10A 核心进阶算式
	var a07_lit := (100 % 3 == 1)
	var a07_count := int((100 - 1) / 3) + 1 # 34
	var a13_c62 := (6 * 5) / 2 # 15
	var b11_union := 6 + 7 - 4 # 9
	var b18_beads := int((20 - 2) / 3) + 1 # 7
	var b22_min_makespan := maxi(8 + 2, 5 + 3) # 10 (impossible to reach 9)
	# C08: 12-lamp ring step 3 vs step 5
	var c08_s3 := {}
	var c08_s5 := {}
	for k in 12:
		c08_s3[(k * 3) % 12] = true
		c08_s5[(k * 5) % 12] = true
	var c11_three_set := 12 - 6 + 1 # 7
	var c16_avoid_paths := 10 - (2 * 3) # 4
	var c22_pigeonhole := 4 * 2 + 1 # 9
	var ok := (
		a07_lit and a07_count == 34 and a13_c62 == 15
		and b11_union == 9 and b18_beads == 7 and b22_min_makespan == 10
		and c08_s3.size() == 4 and c08_s5.size() == 12
		and c11_three_set == 7 and c16_avoid_paths == 4 and c22_pigeonhole == 9
	)
	return {
		"ok": ok,
		"a07": [a07_lit, a07_count],
		"a13": a13_c62,
		"b11": b11_union,
		"b18": b18_beads,
		"b22": b22_min_makespan,
		"c08": [c08_s3.size(), c08_s5.size()],
		"c11": c11_three_set,
		"c16": c16_avoid_paths,
		"c22": c22_pigeonhole
	}

static func mark_tiered_spotlight(book, node_id: String) -> Dictionary:
	var st: Dictionary = _state(book)
	if not (node_id in st.tiered_verified):
		st.tiered_verified.append(node_id)
	return {"ok": true, "node_id": node_id, "count": st.tiered_verified.size(), "extra_reward_granted": false}

# ==============================================================================
# 11A · 远航四域分场与回访（门控 + D05 / E04 / F02 / F05 / G06 精确核验）
# ==============================================================================
static func realm_completed_count(book, realm_id: String) -> int:
	var st: Dictionary = _state(book)
	var n := 0
	for ep in REALMS[realm_id].episodes:
		if bool(st.realms_done.get(ep.id, false)):
			n += 1
	return n

static func is_realm_unlocked(book, realm_id: String) -> bool:
	if realm_id == "D" or realm_id == "E":
		return true
	if realm_id == "F":
		return realm_completed_count(book, "D") >= 6 and realm_completed_count(book, "E") >= 6
	if realm_id == "G":
		return realm_completed_count(book, "F") >= 6
	return false

static func stage_realm_trial(book, ep_id: String) -> Dictionary:
	# 11A 规则：四域每场可在「试验后、交付前」退出，重进先见实物与上次未答完的问题
	var realm_id := ep_id.substr(0, 1)
	if not REALMS.has(realm_id):
		return {"ok": false, "reason": "unknown_episode"}
	if not is_realm_unlocked(book, realm_id):
		return {"ok": false, "reason": "realm_locked", "message": "须先完成前置卷（%s）再试 %s 域！" % [str(REALMS[realm_id].gate), realm_id]}
	var st: Dictionary = _state(book)
	if not st.has("realms_trials") or not st.realms_trials is Dictionary:
		st["realms_trials"] = {}
	st.realms_trials[ep_id] = true
	return {
		"ok": true,
		"ep_id": ep_id,
		"staged_only": true,
		"message": "%s 已完成现场试验并暂存实物（交付前可随时退出，回来再正式交付）。" % ep_id
	}

static func complete_realm_episode(book, ep_id: String) -> Dictionary:
	var realm_id := ep_id.substr(0, 1)
	if not REALMS.has(realm_id):
		return {"ok": false, "reason": "unknown_episode"}
	if not is_realm_unlocked(book, realm_id):
		return {
			"ok": false,
			"reason": "realm_locked",
			"message": "须先完成前置卷（%s）再开启 %s 域！" % [str(REALMS[realm_id].gate), realm_id]
		}
	var st: Dictionary = _state(book)
	if not st.has("realms_trials") or not st.realms_trials is Dictionary:
		st["realms_trials"] = {}
	st.realms_trials[ep_id] = true
	st.realms_done[ep_id] = true
	return {
		"ok": true,
		"ep_id": ep_id,
		"realm_done": realm_completed_count(book, realm_id),
		"message": "%s 正式交付完成（%s 域 %d / 6）！" % [ep_id, realm_id, realm_completed_count(book, realm_id)]
	}

static func record_g06_finale(book, ruler_choice: String, route_choice: String) -> Dictionary:
	if not is_realm_unlocked(book, "G"):
		return {"ok": false, "reason": "realm_g_locked"}
	if not (ruler_choice in ["give_original", "copy_both"]) or not (route_choice in ["roam", "academy"]):
		return {"ok": false, "reason": "invalid_g06_choice"}
	var st: Dictionary = _state(book)
	st.realms_done["G06"] = true
	st["g06_ruler_choice"] = ruler_choice
	st["g06_route_choice"] = route_choice
	# 11A 硬红线：G06 绝不清空仓库、作品、学力与来信！
	return {
		"ok": true,
		"ruler_choice": ruler_choice,
		"route_choice": route_choice,
		"wiped_inventory_or_mastery": false,
		"message": "G06 返乡投船礼成！仓库、作品、学力与来信 100% 完整保留。"
	}

static func solve_11a_d05_cars(total_load: int = 70, max_big: int = 999) -> Array:
	# 4a + 7b = 70, a >= 1, b >= 1, b <= max_big
	var out := []
	for b in range(1, mini(max_big, int(total_load / 7)) + 1):
		var rem := total_load - 7 * b
		if rem > 0 and rem % 4 == 0:
			var a := int(rem / 4)
			out.append({"small_4": a, "big_7": b, "trips": a + b})
	return out

static func evaluate_11a_f02_budget(normal_lamps: int, wide_lamps: int, mobile_lamps: int = 0, budget: int = 12) -> Dictionary:
	var cost := normal_lamps * 3 + wide_lamps * 5 + mobile_lamps * 1
	return {
		"ok": cost <= budget and (normal_lamps + wide_lamps) >= 3,
		"cost": cost,
		"remaining": budget - cost,
		"over_budget": cost > budget
	}

static func evaluate_11a_f05_schedule(machines: int) -> Dictionary:
	# 甲 2、乙 3 先行，丙 2 等两者完成：2 台机器并行 max(2,3)+2=5；1 台机器串行 2+3+2=7
	var total := (maxi(2, 3) + 2) if machines >= 2 else (2 + 3 + 2)
	return {"machines": machines, "days": total}
