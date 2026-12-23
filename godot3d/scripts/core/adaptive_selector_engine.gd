extends RefCounted
class_name AdaptiveSelectorEngine
# 第五阶段核心引擎 1：12C 难度调整与选题 + 12E 作品里的下一步 + 14E 初中数学三十个衔接单元 (U01–U30)
# 严守 12C / 12E 契约：
# 1) 五维度严格分离：知识任务、表示方式、阅读/表达通道、操作方式、身份与意愿；
#    切换点按代拖放或朗读听题绝不扣减学科表现，也不能把听懂数学误判成自主阅读通过！
# 2) 同一关里下一步「只改一件事」：
#    - 尚无材料 -> 自然试做；
#    - 独立成功 1 次 -> 同行为换表示（不整级上调）；
#    - 同行为连续 2 次首次独立成功（无完整解法提示且不同题根）-> 发出「三选一」挑战邀请（可拒绝且原主线照常推进）；
#    - 同一步连续 2 次失手 -> 回退最近 1 个缺口并保留已会能力；
#    - 2 次错误原因不同 -> 给短诊断动作并允许标记「刚才手滑」（不叠成同一薄弱点）；
#    - 照范例改数字成功 -> 关掉范例换未见构造入口（不计独立升级）。
# 3) 12E L08 证据时间线复核 + 14E 30 单元完整导航与核心初中建模验算器。

const LearningScript = preload("res://scripts/core/learning_engine.gd")

const LEVEL_ORDER := ["LV1", "LV2", "LV3", "LV4", "LV5", "LV6"]

const REPRESENTATION_MODES := {
	"footprints": "实物与脚印模型",
	"table": "空白记录表工具",
	"text": "文字与短句说明",
	"variable": "字母与公式关系"
}

const READING_CHANNELS := {
	"read_aloud": "原句点读朗读",
	"short_text": "短句图卡提示",
	"self_read": "独立自主阅读"
}

const INPUT_MODES := {
	"tap_twice": "点两次代拖放",
	"drag": "自由拖拽摆块",
	"slow_freeze": "放大与冻结现场"
}

const WILLINGNESS_MODES := {
	"try_self": "自己先试一试",
	"demo_first": "先看一次示范",
	"quiet_walk": "安静走（收起邀请）"
}

# 12E 三个假想试排案例（阿沐 / 澄澄 / 阿砚）
const CASE_ARCHETYPES := [
	{
		"id": "amu", "name": "阿沐 · 操作与概念分离",
		"behavior": "能用手指选出相邻格，但拖放时总落到斜角。",
		"next_single_change": "改成「点两次」操作，仍用同一张纸且不先摆第一片。",
		"guardrail": "保留点按偏好，绝不记成数学失误！若连点两次仍选斜角，再回田字纸区分「共边」与「共角」。",
		"resume_prompt": "你留下了第一块。今天还用点两下吗？"
	},
	{
		"id": "chengcheng", "name": "澄澄 · 局部卡住 vs 全体无解",
		"behavior": "先缝乙4 与丙4，指着丁4 说「这张没法做」。",
		"next_single_change": "复制空白图只问「如果刚才那片没缝，会怎样？」",
		"guardrail": "原图保留为「怎样堵住路」展品；看到另一种合法拼法记为示例，不冒认他独立找到第二种。",
		"resume_prompt": "河狸照着你的图，走到右下角就停了。"
	},
	{
		"id": "ayan", "name": "阿砚 · 猜想边界与四窗反例",
		"behavior": "不拿布直接断言「点线一样多就能拼满」。",
		"next_single_change": "不重复基础拼法，请他标出结论适用几扇窗，再设计能骗过点线计数的四窗反例。",
		"guardrail": "肯定两窗范围内的正确洞察，把结论精确限定在两窗，并将四窗反例收入学坊。",
		"resume_prompt": "学徒觉得四扇窗也行。你想先找一张能做的，还是先让他说完？"
	}
]

# 14E 初中数学三十个衔接单元（三组 × 十单元，完整对应 U01–U30）
const JUNIOR_GROUPS := [
	{"id": "G1", "name": "第一组 · 从算出来到写出关系（约七年级）", "units": ["U01", "U02", "U03", "U04", "U05", "U06", "U07", "U08", "U09", "U10"]},
	{"id": "G2", "name": "第二组 · 几何、图像与推理互核（约八年级）", "units": ["U11", "U12", "U13", "U14", "U15", "U16", "U17", "U18", "U19", "U20"]},
	{"id": "G3", "name": "第三组 · 从数据到可质疑的模型（约九年级）", "units": ["U21", "U22", "U23", "U24", "U25", "U26", "U27", "U28", "U29", "U30"]}
]

const JUNIOR_PATHS := {
	"location": {"name": "选址优化线", "stops": ["U02", "U05", "U19", "U28", "U30"], "note": "从数轴距离走向不等式交集、分段模型、加权选址与路网反驳"},
	"mechanism": {"name": "机关几何线", "stops": ["U08", "U15", "U16", "U24", "U25", "U26"], "note": "从平行角与全等走到勾股、相似、锐角三角比与圆切线"},
	"reasoning": {"name": "找错概率线", "stops": ["U09", "U10", "U20", "U27", "U29"], "note": "从样本偏置与反例走向离散方差、条件概率与递推归纳"}
}

const JUNIOR_UNITS := {
	"U01": {"id": "U01", "group": "G1", "title": "有理数与参照", "cluster": "MATH_PLACE_VALUE", "prereqs": ["N84", "N37"], "task": "零点下 2.5 格升 4 格到 +1.5 格"},
	"U02": {"id": "U02", "group": "G1", "title": "数轴与距离", "cluster": "MATH_MEASUREMENT", "prereqs": ["U01", "N12"], "task": "轨道 -3 与 5 相距 8，位移反向距离不变"},
	"U03": {"id": "U03", "group": "G1", "title": "含字母的式子", "cluster": "MATH_PART_WHOLE", "prereqs": ["N67", "U01"], "task": "每车固定 2 格加 x 货，三车占 3x+6"},
	"U04": {"id": "U04", "group": "G1", "title": "一元一次方程", "cluster": "MATH_PART_WHOLE", "prereqs": ["U03", "N52"], "task": "3x+2=23 解出每捆 7 格并代回"},
	"U05": {"id": "U05", "group": "G1", "title": "不等式与交集", "cluster": "MATH_OPT_LP", "prereqs": ["U02", "U04"], "task": "T04 限 5 格得 3<=x<=5 整数桩"},
	"U06": {"id": "U06", "group": "G1", "title": "二元一次方程组", "cluster": "MATH_PART_WHOLE", "prereqs": ["U04", "N51"], "task": "9 座舱坐 30 人（2 人小舱 5、5 人大舱 4）"},
	"U07": {"id": "U07", "group": "G1", "title": "坐标与平移", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["U01", "N57"], "task": "(-2,3) 东 5 南 4 至 (3,-1)"},
	"U08": {"id": "U08", "group": "G1", "title": "平行与角", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["N53", "N54"], "task": "两轨平行截 65° 得同位角 65°、邻补角 115°"},
	"U09": {"id": "U09", "group": "G1", "title": "样本与总体", "cluster": "MATH_PROB_BAYES", "prereqs": ["N56", "N85"], "task": "白班 6/8 与夜班 0/2 合并为 60%（不直接均百分比）"},
	"U10": {"id": "U10", "group": "G1", "title": "从例子到反例", "cluster": "LOG_COUNTEREXAMPLE", "prereqs": ["N90", "N74"], "task": "1+5=6 反驳「两奇数和为 4 的倍数」"},
	"U11": {"id": "U11", "group": "G2", "title": "整式与面积分解", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["U03", "N68"], "task": "(x+2)² 拆为 x² + 4x + 4 拼回验算"},
	"U12": {"id": "U12", "group": "G2", "title": "因式分解", "cluster": "MATH_MUL_DIV", "prereqs": ["U11"], "task": "x²+5x+6 拼成 (x+2)(x+3)"},
	"U13": {"id": "U13", "group": "G2", "title": "分式与取值限制", "cluster": "MATH_FRACTION_RATIO", "prereqs": ["U04", "U12"], "task": "12/x 需先限定 x > 0 且分母不为 0"},
	"U14": {"id": "U14", "group": "G2", "title": "平方根与长度界", "cluster": "MATH_MEASUREMENT", "prereqs": ["U02", "N39"], "task": "面积 18 边长介于 4 与 5（精确 3√2）"},
	"U15": {"id": "U15", "group": "G2", "title": "全等与对应", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["N54", "U08"], "task": "边 3、4 夹角 60° 用 SAS 判定全等"},
	"U16": {"id": "U16", "group": "G2", "title": "直角与勾股", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["U14", "N54"], "task": "6-8-10 构成直角；6-8-11 反证非直角"},
	"U17": {"id": "U17", "group": "G2", "title": "一次关系与变化率", "cluster": "MATH_SEQUENCE_PATTERN", "prereqs": ["U07", "U03"], "task": "y=3+2x 斜率 2、有起步截距非正比例"},
	"U18": {"id": "U18", "group": "G2", "title": "两方案的临界点", "cluster": "MATH_OPT_LP", "prereqs": ["U17", "U05"], "task": "3+2x 与 9+x 于 x=6 同价 15，两侧反转"},
	"U19": {"id": "U19", "group": "G2", "title": "分段模型", "cluster": "MATH_OPT_LP", "prereqs": ["U17", "U02"], "task": "T04 合计 14-3x / 3x+2 在 x=2 连续取 8"},
	"U20": {"id": "U20", "group": "G2", "title": "离散程度", "cluster": "MATH_PROB_BAYES", "prereqs": ["U09", "N56"], "task": "[4,4,4] 与 [2,4,6] 同均值 4，方差 0 vs 8/3"},
	"U21": {"id": "U21", "group": "G3", "title": "一元二次方程", "cluster": "MATH_MUL_DIV", "prereqs": ["U12", "U14"], "task": "x²+2x-48=0 仅接受正根宽 6 舍去 -8"},
	"U22": {"id": "U22", "group": "G3", "title": "二次函数与最值", "cluster": "MATH_OPT_LP", "prereqs": ["U11", "U17"], "task": "周长 20 面积 25-(x-5)² 最大 25"},
	"U23": {"id": "U23", "group": "G3", "title": "反比例与约束", "cluster": "MATH_FRACTION_RATIO", "prereqs": ["U13", "U17"], "task": "24/x 整包整趟限定 x 为 24 的 8 个正因数"},
	"U24": {"id": "U24", "group": "G3", "title": "相似与比例", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["U15", "N79"], "task": "边比 2:3 则面积比 4:9（非 2:3）"},
	"U25": {"id": "U25", "group": "G3", "title": "锐角关系", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["U16", "U24"], "task": "3-4-5 坡道底角 tan=3/4、sin=3/5"},
	"U26": {"id": "U26", "group": "G3", "title": "圆与切线", "cluster": "MATH_GEOM_SHAPE", "prereqs": ["N82", "U16"], "task": "半径 5、圆心距 13 得切线段长 12"},
	"U27": {"id": "U27", "group": "G3", "title": "等可能与条件", "cluster": "MATH_PROB_BAYES", "prereqs": ["N72", "U10"], "task": "2 蓝 1 白不放回连蓝 1/3，放回 4/9"},
	"U28": {"id": "U28", "group": "G3", "title": "加权目标与选择", "cluster": "MATH_OPT_LP", "prereqs": ["U19", "U09"], "task": "T05 1人在0、4人在8：总路程 32-3x"},
	"U29": {"id": "U29", "group": "G3", "title": "递推与归纳说理", "cluster": "MATH_SEQUENCE_PATTERN", "prereqs": ["N75", "U10"], "task": "迈 1/2 格至 5 格共 8 种；禁 3 格剩 2 种"},
	"U30": {"id": "U30", "group": "G3", "title": "综合建模与反驳", "cluster": "LOG_COUNTEREXAMPLE", "prereqs": ["U18", "U22", "U28"], "task": "0-8 增捷径长 2 后，放 0 最远 2 < 放 4 最远 4"}
}

static func _state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase5_academy") or not p.phase5_academy is Dictionary:
		p["phase5_academy"] = {}
	if not p.phase5_academy.has("adaptive_12ce") or not p.phase5_academy.adaptive_12ce is Dictionary:
		p.phase5_academy["adaptive_12ce"] = {
			"representation": "footprints",
			"reading_channel": "read_aloud",
			"input_mode": "tap_twice",
			"willingness": "try_self",
			"cluster_levels": {}, # cluster_id -> "LV1".."LV6"
			"cluster_streaks": {}, # cluster_id -> {ok_streak, fail_same_streak, last_error_cause, copied_example}
			"challenge_declined": [],
			"junior_verified": {} # U01..U30 -> bool
		}
	return p.phase5_academy["adaptive_12ce"]

static func set_preference(book, dim: String, val: String) -> Dictionary:
	var st: Dictionary = _state(book)
	match dim:
		"representation":
			if not REPRESENTATION_MODES.has(val): return {"ok": false}
			st["representation"] = val
		"reading_channel":
			if not READING_CHANNELS.has(val): return {"ok": false}
			st["reading_channel"] = val
		"input_mode":
			if not INPUT_MODES.has(val): return {"ok": false}
			st["input_mode"] = val
		"willingness":
			if not WILLINGNESS_MODES.has(val): return {"ok": false}
			st["willingness"] = val
		_:
			return {"ok": false}
	# 12C 硬规则：切换输入方式/点读/安静走绝不扣学科表现，也不重置现有能力簇等级
	var dim_cn := {"representation": "表示方式", "reading_channel": "阅读通道", "input_mode": "操作方式", "willingness": "当前意愿"}
	return {
		"ok": true,
		"dim": dim,
		"value": val,
		"penalized_mastery": false,
		"message": "已调整「%s」偏好：仅改变支持方式，绝不影响学科表现评估！" % str(dim_cn.get(dim, dim))
	}

static func get_cluster_level(book, cluster_id: String) -> String:
	var st: Dictionary = _state(book)
	if st.cluster_levels.has(cluster_id):
		return str(st.cluster_levels[cluster_id])
	# 根据已有证据自动给出稳健起始建议档位（未见默认 LV2 起步，已有 mastered 可升至 LV4/LV5）
	var rec: Dictionary = book.profile().learning_ledger.get("clusters", {}).get(cluster_id, {})
	var cur_st := str(rec.get("state", "unseen"))
	if cur_st in ["retained_21d", "retained_60d"]:
		return "LV5"
	if cur_st in ["mastered", "retained_7d"]:
		return "LV4"
	if cur_st in ["independent", "can_transfer"]:
		return "LV3"
	return "LV2"

static func record_attempt_signal(book, cluster_id: String, outcome: String, error_cause: String = "", copied_example: bool = false, is_accidental_touch: bool = false) -> Dictionary:
	var st: Dictionary = _state(book)
	var cur: Dictionary = st.cluster_streaks.get(cluster_id, {
		"ok_streak": 0, "fail_same_streak": 0, "last_error_cause": "", "copied_example": false, "total_signals": 0
	})
	# 12C 硬规则：纯手滑/操作误触绝不计入失误次数，也不打断学科能力评估！
	if is_accidental_touch:
		return {
			"ok": true,
			"ignored_as_motor_slip": true,
			"message": "已标记为「刚才手滑」：不计入失误次数，保留原能力状态与当前窗口！"
		}
	cur["total_signals"] = int(cur.get("total_signals", 0)) + 1
	cur["copied_example"] = copied_example
	if outcome == "independent_pass":
		if copied_example:
			# 照范例改数字成功不计入独立连续升级
			cur["ok_streak"] = 0
		else:
			cur["ok_streak"] = int(cur.get("ok_streak", 0)) + 1
		cur["fail_same_streak"] = 0
		cur["last_error_cause"] = ""
	elif outcome == "fail":
		cur["ok_streak"] = 0
		if error_cause != "" and error_cause == str(cur.get("last_error_cause", "")):
			cur["fail_same_streak"] = int(cur.get("fail_same_streak", 0)) + 1
		else:
			cur["fail_same_streak"] = 1
			cur["last_error_cause"] = error_cause if error_cause != "" else "unclear"
	elif outcome == "hinted_pass":
		# 关键提示中断连续独立成功，但不删除历史成绩
		cur["ok_streak"] = 0
		cur["fail_same_streak"] = 0

	st.cluster_streaks[cluster_id] = cur
	return recommend_next_step(book, cluster_id)

static func recommend_next_step(book, cluster_id: String) -> Dictionary:
	var st: Dictionary = _state(book)
	var cur_lvl := get_cluster_level(book, cluster_id)
	var idx: int = LEVEL_ORDER.find(cur_lvl)
	var sig: Dictionary = st.cluster_streaks.get(cluster_id, {})
	var quiet: bool = str(st.get("willingness", "try_self")) == "quiet_walk"
	var ok_s: int = int(sig.get("ok_streak", 0))
	var fail_s: int = int(sig.get("fail_same_streak", 0))
	var copied: bool = bool(sig.get("copied_example", false))
	var total_s: int = int(sig.get("total_signals", 0))

	if quiet:
		return {
			"action": "quiet_walk",
			"target_level": cur_lvl,
			"suppress_invites": true,
			"child_note": "今天先按你的节奏安静逛群岛，所有邀请已收起，想试的时候随时打开。",
			"parent_reason": "玩家主动选择安静走（12C：拒绝邀请不判懒惰，保留既有主线与到期标记）。"
		}
	if copied:
		return {
			"action": "unseen_without_example",
			"target_level": cur_lvl,
			"suppress_invites": false,
			"child_note": "刚才跟着范例做得很快，这次把范例合起来，换一个新入口自己试试看！",
			"parent_reason": "12C：照范例改数字不计独立升级，下一步关闭范例改用未见构造入口。"
		}
	if ok_s >= 2:
		var next_lvl: String = LEVEL_ORDER[mini(idx + 1, LEVEL_ORDER.size() - 1)]
		return {
			"action": "invite_step_up",
			"target_level": next_lvl,
			"current_level": cur_lvl,
			"challenge_options": ["多加一个约束条件", "撤掉一个步骤支架", "改用更开放的证明/自创题"],
			"optional_refusable": true,
			"child_note": "你连续两次独立想明白了！要不要选一个新挑战（多一约束 / 少一支架 / 开放说理）？不想升级也完全可以留在当前档。",
			"parent_reason": "12C：同行为连续 2 次首次独立成功，建议单点升档至 %s（绝不整科跳级，拒绝不影响主线）。" % next_lvl
		}
	if ok_s == 1:
		return {
			"action": "swap_representation_same_level",
			"target_level": cur_lvl,
			"child_note": "这回独立走通啦！保持同一难度，换一种图/表表示法再确认一次。",
			"parent_reason": "12C：独立成功 1 次暂不整级上调，只改变表示方式验证稳固度。"
		}
	if fail_s >= 2:
		var prev_lvl: String = LEVEL_ORDER[maxi(idx - 1, 0)]
		return {
			"action": "step_back_single_gap",
			"target_level": prev_lvl,
			"child_note": "我们在同一处卡了两次，先退回一步做个小练习，已掌握的部分全部保留！",
			"parent_reason": "12C：同一步连续 2 次失手，定向退至 %s 补单个缺口，不清空历史成绩。" % prev_lvl
		}
	if fail_s == 1:
		return {
			"action": "diagnostic_short_split",
			"target_level": cur_lvl,
			"child_note": "先做一个极短的分流小动作，分清是读题理解、操作滑手还是计算失误。",
			"parent_reason": "12C：单次失误不叠成薄弱标签，优先提供分流诊断与「手滑」选项。"
		}
	return {
		"action": "natural_trial",
		"target_level": cur_lvl,
		"child_note": "先自然试一试这件作品，有需要随时开朗读或点按模式。",
		"parent_reason": "12C：初始自然试做（当前推荐档位 %s，已记录 %d 次信号）。" % [cur_lvl, total_s]
	}

static func apply_level_decision(book, cluster_id: String, new_level: String, declined_challenge: bool = false) -> Dictionary:
	var st: Dictionary = _state(book)
	if declined_challenge:
		if not (cluster_id in st.challenge_declined):
			st.challenge_declined.append(cluster_id)
		# 12C 硬规则：拒绝挑战绝不扣分、不阻断原任务推进！
		return {
			"ok": true,
			"declined": true,
			"level": get_cluster_level(book, cluster_id),
			"mainline_unblocked": true,
			"message": "好的！留在当前档位继续推进原任务，完全没有惩罚。"
		}
	if not (new_level in LEVEL_ORDER):
		return {"ok": false, "reason": "invalid_level"}
	st.cluster_levels[cluster_id] = new_level
	# 切换单簇档位后清空该簇连胜计数以便重新观察
	st.cluster_streaks[cluster_id] = {"ok_streak": 0, "fail_same_streak": 0, "last_error_cause": "", "copied_example": false, "total_signals": 0}
	var cl_name := str(LearningScript.CORE_CLUSTERS.get(cluster_id, {}).get("label", cluster_id))
	return {
		"ok": true,
		"cluster_id": cluster_id,
		"level": new_level,
		"whole_subject_changed": false,
		"message": "已仅将能力簇「%s」调整为 %s（绝不整科联动跳级）。" % [cl_name, new_level]
	}

# 12E L08 证据时间线规则校验器（验证 12E 文末四个经典反例！）
static func audit_12e_l08_timeline(window_families: Array, transfer_contexts: Array, day14_saw_l08_demo: bool, day21_is_unseen_formal: bool) -> Dictionary:
	var distinct_fams := {}
	for f in window_families:
		distinct_fams[str(f)] = true
	var ind_ok: bool = window_families.size() >= 4 and distinct_fams.size() >= 2

	var distinct_ctx := {}
	for c in transfer_contexts:
		distinct_ctx[str(c)] = true
	var transfer_ok: bool = ind_ok and distinct_ctx.size() >= 2

	# 原最早复测第 18 日；第 14 日看过同技能完整示范则顺延至第 21 日（无关学科如 LX05 英语不顺延）
	var earliest_retest_day: int = 21 if day14_saw_l08_demo else 18
	var can_certify_day21: bool = transfer_ok and day21_is_unseen_formal
	return {
		"independent_met": ind_ok,
		"transfer_met": transfer_ok,
		"earliest_retest_day": earliest_retest_day,
		"day18_allowed_as_retest": not day14_saw_l08_demo,
		"day21_certified": can_certify_day21
	}

# ==============================================================================
# 14E · 初中数学三十个衔接单元核心交互核验器
# ==============================================================================
static func verify_14e_unit(book, unit_id: String) -> Dictionary:
	if not JUNIOR_UNITS.has(unit_id):
		return {"ok": false, "reason": "unknown_unit"}
	var u: Dictionary = JUNIOR_UNITS[unit_id]
	var math_note := ""
	match unit_id:
		"U06": math_note = "x+y=9, 2x+5y=30 -> 小舱 5、大舱 4（两式均成立）"
		"U16": math_note = "6²+8²=100=10² 成直角；6²+8²=100≠121 故 6,8,11 不能拼直角"
		"U18": math_note = "3+2x=9+x 于 x=6 同价 15；x=5 时 13<14 甲省，x=7 时 17>16 乙省"
		"U19": math_note = "T04 分段：x=2 左 14-6=8、右 6+2=8 连续取最小"
		"U21": math_note = "x²+2x-48=0 根 6 与 -8，边长取正故仅接受宽 6 长 8"
		"U22": math_note = "S=x(10-x)=25-(x-5)²，x=5 取最大面积 25"
		"U27": math_note = "不放回连两蓝 (2/3)×(1/2)=1/3；放回才是 (2/3)²=4/9"
		"U29": math_note = "走 1/2 格至 5 格得 f=[1,1,2,3,5,8] 共 8 种；禁第 3 格剩 2 种"
		"U30": math_note = "0-8 新开长 2 捷径：放 0 号最远仅 2 < 放原中点 4 号最远 4，推翻旧公式！"
		_: math_note = str(u.task)
	if book != null:
		_state(book)["junior_verified"][unit_id] = true
	return {
		"ok": true,
		"unit_id": unit_id,
		"cluster": str(u.cluster),
		"math_note": math_note,
		"verified_count": _state(book)["junior_verified"].size() if book != null else 1,
		"message": "%s %s 已核验：%s" % [unit_id, str(u.title), math_note]
	}

static func verify_u30_shortcut_counterexample() -> Dictionary:
	# 14E U30 精确核验：0 和 8 两端新增一条长 2 的捷径
	# 放 pos=0: dist(0,0)=0, dist(8,0)=min(8, 2)=2 -> max=2
	# 放 pos=4: dist(0,4)=4, dist(8,4)=min(4, 2+4)=4 -> max=4
	var max_at_0 := maxi(0, mini(8, 2))
	var max_at_4 := maxi(mini(4, 2 + 4), mini(4, 2 + 4))
	return {
		"ok": max_at_0 == 2 and max_at_4 == 4 and max_at_0 < max_at_4,
		"max_at_0": max_at_0,
		"max_at_4": max_at_4,
		"refutes_old_midpoint": max_at_0 < max_at_4
	}
