extends RefCounted
class_name ApprenticeCommissionsEngine
# 第四阶段 B 核心引擎 2：04B 八种职业与二十四项带徒委托 (O01–O24)
# 每种职业按「跟做 -> 独立交付 -> 带徒复现」三阶推进，共 24 件可试用作品。
# 严守 04B 契约：
# 1) 每件首次验收 25 经验，八职总封顶 600；重复试用/换皮/换人/旧稿修订零二次首奖。
# 2) 与社区工程成果不叠加计奖（如 07B H06 已计 70 经验时仅作参考，另交独立新作品才记 O08/O09）。
# 3) 带徒阶段玩家直接接手只记演示记录(demo_only)，不冒认学徒独立通过。
# 4) 居民感谢或带徒通过绝不替代学科正式评量(grants_academic_cert = false)。
# 5) 零金币：商人与工坊一律使用演练筹码。

const PROF_ORDER := ["PR01", "PR02", "PR03", "PR04", "PR05", "PR06", "PR07", "PR08"]

const PROF_SPECIALTIES := {
	"PR01": {
		"name": "工程师",
		"independent_tool": "预插一辆检查车",
		"apprentice_report": "学徒先带回异常读数",
		"player_decision": "判断是真空载还是记录缺失",
		"works": ["O01", "O02", "O03"]
	},
	"PR02": {
		"name": "调配师",
		"independent_tool": "并看比例与容器刻度",
		"apprentice_report": "助手带来缺货单",
		"player_decision": "改库存还是改目标配比",
		"works": ["O04", "O05", "O06"]
	},
	"PR03": {
		"name": "建筑师",
		"independent_tool": "预览不同眼高与入口",
		"apprentice_report": "学徒能按图搭一次试用台",
		"player_decision": "牺牲哪一格面积保证通行",
		"works": ["O07", "O08", "O09"]
	},
	"PR04": {
		"name": "商人",
		"independent_tool": "同看现金、押金、结清后余额",
		"apprentice_report": "代班者带回退货经过",
		"player_decision": "解释哪一笔改变了利润",
		"works": ["O10", "O11", "O12"]
	},
	"PR05": {
		"name": "探险家",
		"independent_tool": "同时标注往返路线",
		"apprentice_report": "新人带回岔口拓片",
		"player_decision": "复核临时标记是否可靠",
		"works": ["O13", "O14", "O15"]
	},
	"PR06": {
		"name": "学者",
		"independent_tool": "并排两种解释",
		"apprentice_report": "学徒自己提出反例",
		"player_decision": "决定结论保留到什么范围",
		"works": ["O16", "O17", "O18"]
	},
	"PR07": {
		"name": "驯兽师",
		"independent_tool": "给同伴预留交班位",
		"apprentice_report": "伙伴可自行留下替代计划",
		"player_decision": "接受安排或重选办法",
		"works": ["O19", "O20", "O21"]
	},
	"PR08": {
		"name": "发明家",
		"independent_tool": "加入分支、停止和重试卡",
		"apprentice_report": "学徒先跑一轮故障样本",
		"player_decision": "定义哪些结果算失败",
		"works": ["O22", "O23", "O24"]
	}
}

const COMMISSIONS := {
	"O01": {
		"id": "O01", "prof": "PR01", "stage": "guided", "stage_label": "跟做",
		"title": "草甸水车提前一格刹车",
		"condition": "停柄拉下后车轮还会滑 1 格，目标停在第 6 格。",
		"user_action": "河狸从第 5 格刹车，实测稳停在第 6 格。",
		"artifact": "刹车点与停止点两条线",
		"choices": [
			{"id": "brake_5", "label": "第 5 格拉停柄（滑 1 格稳停第 6 格）", "correct": true},
			{"id": "brake_6", "label": "第 6 格拉停柄（会滑冲到第 7 格）", "correct": false}
		]
	},
	"O02": {
		"id": "O02", "prof": "PR01", "stage": "independent", "stage_label": "独立",
		"title": "矿山空载与称重中断分拣",
		"condition": "空车重 3，三次称得 3、7、3；只给实载车开卸料口，称重中断时入待查。",
		"user_action": "狸猫换序推车，仅重 7 进入卸料，称重中断绝不当空车。",
		"artifact": "带车重的旧单（分开空载与无记录）",
		"choices": [
			{"id": "load7_pending", "label": "仅放行重 7 车，称重中断转待查", "correct": true},
			{"id": "treat_break_empty", "label": "把称重中断直接当空车 3 放过", "correct": false}
		]
	},
	"O03": {
		"id": "O03", "prof": "PR01", "stage": "apprentice", "stage_label": "带徒",
		"title": "演练轮两转少计两齿核查",
		"condition": "每转 6 齿，两转应计 12 次却只收到 10 次。",
		"user_action": "学徒用轴上独立标线核对圈数，标出漏计，并申请同时检查齿与计数器。",
		"artifact": "两圈录像（不单凭 10 次断言一定缺齿）",
		"choices": [
			{"id": "check_both", "label": "轴标核圈数，同时查轮齿与计数器", "correct": true},
			{"id": "blame_teeth", "label": "单凭 10 次直接断言轮子一定缺齿", "correct": false}
		]
	},
	"O04": {
		"id": "O04", "prof": "PR02", "stage": "guided", "stage_label": "跟做",
		"title": "三只异形瓶等分 12 勺彩砂",
		"condition": "12 勺彩砂等分入三只高矮粗细不同的瓶。",
		"user_action": "百灵用同规格量勺取回，每瓶正好 4 勺（液面高低不同属正常）。",
		"artifact": "量勺卡（允许瓶面高低不同）",
		"choices": [
			{"id": "four_each", "label": "每瓶 4 勺，以同规格勺数而非液面高度核对", "correct": true},
			{"id": "same_height", "label": "倒到三只瓶砂面一样高", "correct": false}
		]
	},
	"O05": {
		"id": "O05", "prof": "PR02", "stage": "independent", "stage_label": "独立",
		"title": "2:3 整勺配比不溢出 18 格",
		"condition": "黄蓝按 2:3 调，容器最多 18 勺，整勺尽量装满。",
		"user_action": "小鹿装 6 黄 9 蓝（共 15 勺余 3 格）；再加一组需 20 勺会溢出。",
		"artifact": "一组 5 勺的样瓶",
		"choices": [
			{"id": "y6_b9", "label": "6 黄 9 蓝（3 组共 15 勺，余 3 格不溢）", "correct": true},
			{"id": "y8_b10", "label": "凑满 18 格装 8 黄 10 蓝（偏离 2:3）", "correct": false}
		]
	},
	"O06": {
		"id": "O06", "prof": "PR02", "stage": "apprentice", "stage_label": "带徒",
		"title": "库存瓶颈下的 3:2 改配比",
		"condition": "库存黄 8 蓝 10，改为 3:2 整勺尽量少剩。",
		"user_action": "学徒配 2 组共 10 勺（余黄 2 蓝 6），指出配第 3 组需 9 黄缺黄砂。",
		"artifact": "库存与容器双限制卡",
		"choices": [
			{"id": "two_batches_yellow", "label": "配 2 组（余黄 2 蓝 6），指出第 3 组缺黄砂", "correct": true},
			{"id": "three_batches", "label": "强配 3 组（黄 8 不足 9 勺无法整配）", "correct": false}
		]
	},
	"O07": {
		"id": "O07", "prof": "PR03", "stage": "guided", "stage_label": "跟做",
		"title": "两段木板重叠 1 格跨 6 格桥",
		"condition": "桥跨 6 格，两段板长 3 与 4，接头重合 1 格。",
		"user_action": "河狸推车从一端过到另一端，3+4-1=6 无缝隙。",
		"artifact": "接头重叠测量片",
		"choices": [
			{"id": "overlap_1", "label": "板 3 与板 4 重合 1 格得总跨 6 格", "correct": true},
			{"id": "no_overlap", "label": "直接拼接成 7 格不留接头", "correct": false}
		]
	},
	"O08": {
		"id": "O08", "prof": "PR03", "stage": "independent", "stage_label": "独立",
		"title": "16 段围绳至少围 15 株矩形园",
		"condition": "周长 16 整格矩形，每格 1 株，至少 15 株。",
		"user_action": "小羊按图复建 3×5（15 株）或 4×4（16 株），转置等价。",
		"artifact": "围绳与格纸（分开周长与面积）",
		"choices": [
			{"id": "rect_3x5_or_4x4", "label": "3×5 (15 株) 或 4×4 (16 株) 均合规", "correct": true},
			{"id": "rect_2x6", "label": "2×6 (仅 12 株不足 15)", "correct": false}
		]
	},
	"O09": {
		"id": "O09", "prof": "PR03", "stage": "apprentice", "stage_label": "带徒",
		"title": "围绳不变从 3×5 增种到 4×4 及障碍反证",
		"condition": "周长 16 不变至少多种 1 株；若 1 格被占且仍要 16 株如何回应。",
		"user_action": "学徒围成 4×4 (16 株)；遇占格时证明周长 16 满面积即 16，需清障或改条件。",
		"artifact": "1×7 / 2×6 / 3×5 / 4×4 四张对照纸",
		"choices": [
			{"id": "4x4_and_clear", "label": "围 4×4 (16 株)；占 1 格时需清障或改条件", "correct": true},
			{"id": "squeeze_17", "label": "硬塞 17 株不改围绳与占格", "correct": false}
		]
	},
	"O10": {
		"id": "O10", "prof": "PR04", "stage": "guided", "stage_label": "跟做",
		"title": "钟市演练筹码找零核对",
		"condition": "演练筹码付 20 筹，买 3 件每件 4 筹。",
		"user_action": "摊主按收货单找回 8 筹，允许多种面额组合。",
		"artifact": "交付额与实收额对照单",
		"choices": [
			{"id": "change_8", "label": "实付 12 筹，找零 8 筹（不同面额皆可）", "correct": true},
			{"id": "change_16", "label": "只扣 1 件找回 16 筹", "correct": false}
		]
	},
	"O11": {
		"id": "O11", "prof": "PR04", "stage": "independent", "stage_label": "独立",
		"title": "八折与满 40 减 9 标价反转验证",
		"condition": "两店同价不叠加：甲店八折，乙店满 40 减 9。先比 50 筹，再试 40 筹。",
		"user_action": "50 筹时甲 40 筹胜乙 41 筹；换 40 筹时乙 31 筹反超甲 32 筹！",
		"artifact": "原价、门槛、实付三栏表",
		"choices": [
			{"id": "reversal_50_40", "label": "50 筹选八折(40<41)，40 筹反转选满减(31<32)", "correct": true},
			{"id": "always_80", "label": "认为八折永远更划算", "correct": false}
		]
	},
	"O12": {
		"id": "O12", "prof": "PR04", "stage": "apprentice", "stage_label": "带徒",
		"title": "现款、押金负担与真实利润分离",
		"condition": "开局现款 20 筹，已有成本 6 筹的货售 10 筹，另收可退押金 3 筹。",
		"user_action": "学徒算得收后现款 33、退押后 30、销售利润 4，押金入负担栏绝不混利润。",
		"artifact": "退押票与负担栏账页",
		"choices": [
			{"id": "c33_r30_p4", "label": "收后 33 / 退押后 30 / 利润 4（押金单列负担）", "correct": true},
			{"id": "p7_mix", "label": "把 3 筹押金算进利润得 7 筹", "correct": false}
		]
	},
	"O13": {
		"id": "O13", "prof": "PR05", "stage": "guided", "stage_label": "跟做",
		"title": "花谷转图后先找北针定位",
		"condition": "花谷站朝北出发，向北 2 格再向东 1 格。",
		"user_action": "百灵转动图纸后仍先对准北针，准确走到 (东1, 北2)。",
		"artifact": "北针与起点标卡",
		"choices": [
			{"id": "north_first", "label": "转图后先找北针，落点 (东1, 北2)", "correct": true},
			{"id": "paper_up", "label": "不看北针只按纸张上方走", "correct": false}
		]
	},
	"O14": {
		"id": "O14", "prof": "PR05", "stage": "independent", "stage_label": "独立",
		"title": "不假定面北的固定参照返程图",
		"condition": "从 O13 终点返程，不能假设旅客朝北。",
		"user_action": "居民依固定参照牌先向西 1 格再向南 2 格安全回到起点。",
		"artifact": "去程与回程两张透明纸",
		"choices": [
			{"id": "west1_south2", "label": "标固定地标：先西 1 格再南 2 格回原点", "correct": true},
			{"id": "turn_left", "label": "只写「向左转直走」不标朝向", "correct": false}
		]
	},
	"O15": {
		"id": "O15", "prof": "PR05", "stage": "apprentice", "stage_label": "带徒",
		"title": "无风拆标后的固定窗形双向路",
		"condition": "风停飘带垂下，且拆掉一处临时路标。",
		"user_action": "学徒改用固定窗形、里程与方向双向走通；不明处回最近站询问。",
		"artifact": "失败岔口补标记录",
		"choices": [
			{"id": "fixed_window_ask", "label": "改用固定窗形与里程，遇盲区回最近站询问", "correct": true},
			{"id": "guess_ribbon", "label": "凭记忆猜垂落飘带方向硬闯", "correct": false}
		]
	},
	"O16": {
		"id": "O16", "prof": "PR06", "stage": "guided", "stage_label": "跟做",
		"title": "石坛观察与推断分栏",
		"condition": "把「看见空碗」和「我猜还没浇」拆成两张卡。",
		"user_action": "猫头鹰复述两句，只给观察盖事实章，绝不给推断盖事实章。",
		"artifact": "遮住推断再复读的原话卡",
		"choices": [
			{"id": "split_obs_inf", "label": "「空碗」记观察，「还没浇」记推断不盖事实章", "correct": true},
			{"id": "stamp_both", "label": "两句一起盖上事实章", "correct": false}
		]
	},
	"O17": {
		"id": "O17", "prof": "PR06", "stage": "independent", "stage_label": "独立",
		"title": "残稿、同源抄本与录音核证",
		"condition": "原稿缺末句，两份抄本来自同一人，旁有残存录音。",
		"user_action": "海豚老师只复原听清部分，缺处标待查，两抄本只记同一来源。",
		"artifact": "来源连线与未决版本卡",
		"choices": [
			{"id": "single_source_pending", "label": "两抄本合记一源，仅复原听清句，缺处标待查", "correct": true},
			{"id": "two_votes_win", "label": "把同源两抄本当成两票独立证据补齐", "correct": false}
		]
	},
	"O18": {
		"id": "O18", "prof": "PR06", "stage": "apprentice", "stage_label": "带徒",
		"title": "构造反例反驳「正中总和最小」",
		"condition": "有人断言「站在正中一定使所有人合计少走」。",
		"user_action": "学徒给出 [0,2,2,2,8] 放 2 合 8 < 放 4 合 14 反例，并分清最远目标另论。",
		"artifact": "坐标、人数与两种总路程表",
		"choices": [
			{"id": "counterexample_median", "label": "以 [0,2,2,2,8] 反驳总和目标，注明最远目标另论", "correct": true},
			{"id": "agree_midpoint", "label": "认为正中永远同时使总和与最远最小", "correct": false}
		]
	},
	"O19": {
		"id": "O19", "prof": "PR07", "stage": "guided", "stage_label": "跟做",
		"title": "尊重伙伴当次自主选班",
		"condition": "伙伴自由选前探、桌边观察或休息，改变主意可随时撤班。",
		"user_action": "主角记录本次选择，绝不写成伙伴的固定性格标签。",
		"artifact": "单次意愿卡（可撤销）",
		"choices": [
			{"id": "respect_once", "label": "尊重当次意愿且随时可撤，不贴固定标签", "correct": true},
			{"id": "fix_trait", "label": "把本次休息写死为伙伴胆小性格", "correct": false}
		]
	},
	"O20": {
		"id": "O20", "prof": "PR07", "stage": "independent", "stage_label": "独立",
		"title": "双时段读水牌公用尺交接",
		"condition": "两相邻时段各读一块水牌，伙伴只愿参与一段。",
		"user_action": "小蛙按表交接，另一段用固定尺或同意接班者，绝不重复占同一伙伴。",
		"artifact": "交接牌与固定尺替代方案",
		"choices": [
			{"id": "ruler_backup", "label": "伙伴值一段，另一段用固定尺或同意接班者", "correct": true},
			{"id": "double_book", "label": "让同一伙伴连值两班", "correct": false}
		]
	},
	"O21": {
		"id": "O21", "prof": "PR07", "stage": "apprentice", "stage_label": "带徒",
		"title": "无兽时的固定标尺独立转灯",
		"condition": "照纹伙伴休息时仍要读出水线。",
		"user_action": "学徒自己转灯、固定标尺再比对，伙伴回来时可自由改作观察。",
		"artifact": "休息选项与公用工具摆法图",
		"choices": [
			{"id": "public_lamp_ruler", "label": "让伙伴安心休息，学徒自转灯+固定尺独立读线", "correct": true},
			{"id": "wake_partner", "label": "叫醒休息伙伴来照纹", "correct": false}
		]
	},
	"O22": {
		"id": "O22", "prof": "PR08", "stage": "guided", "stage_label": "跟做",
		"title": "验地址→分筐→压章次序保护",
		"condition": "排列分拣箱三步次序，无地址样件试投。",
		"user_action": "河狸拿无地址样件试投，在压章前即安全转入待查筐。",
		"artifact": "第一处分歧测试卡",
		"choices": [
			{"id": "verify_before_stamp", "label": "先验地址，无地址在压章前转入待查", "correct": true},
			{"id": "stamp_first", "label": "先压章再查有没有地址", "correct": false}
		]
	},
	"O23": {
		"id": "O23", "prof": "PR08", "stage": "independent", "stage_label": "独立",
		"title": "逐件分拣与空机停机验证",
		"condition": "普通件 2 份、无号 1 份，取尽即停；空机再启动仍停。",
		"user_action": "邮差换序后核对送达 2、待查 1、台面空，空机不误触发。",
		"artifact": "输入数与各筐总数核对单",
		"choices": [
			{"id": "d2_p1_empty_stop", "label": "换序均得送达 2 / 待查 1 / 空机启动即停", "correct": true},
			{"id": "loop_empty", "label": "空机启动时输出一张默认件", "correct": false}
		]
	},
	"O24": {
		"id": "O24", "prof": "PR08", "stage": "apprentice", "stage_label": "带徒",
		"title": "空筐、同站补发与跨海撞号综合验收",
		"condition": "交新人空筐、同轮同站复本、同号不同海域原报三类故障样本。",
		"user_action": "学徒空筐停机，两海域各占一格，补发另夹原件；换序后结果一致。",
		"artifact": "最小故障样本与修订规则",
		"choices": [
			{"id": "three_faults_invariant", "label": "空筐停机 + 两海域分格 + 补发另夹且换序一致", "correct": true},
			{"id": "overwrite_short_id", "label": "按短号直接覆盖先到的海域原报", "correct": false}
		]
	}
}

static func get_state(book) -> Dictionary:
	return _state(book)

static func _state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase4_depth") or not p.phase4_depth is Dictionary:
		p["phase4_depth"] = {}
	if not p.phase4_depth.has("apprentice_04b") or not p.phase4_depth.apprentice_04b is Dictionary:
		p.phase4_depth["apprentice_04b"] = {
			"completed": {}, # work_id -> {xp_awarded, mode, choice_id, revisions, project_ref_only}
			"demo_only": {},
			"total_xp_awarded": 0
		}
	return p.phase4_depth["apprentice_04b"]

static func can_attempt(book, work_id: String) -> Dictionary:
	if not COMMISSIONS.has(work_id):
		return {"ok": false, "reason": "unknown_work"}
	var meta: Dictionary = COMMISSIONS[work_id]
	var pr_works: Array = PROF_SPECIALTIES[meta.prof].works
	var idx: int = pr_works.find(work_id)
	var st: Dictionary = _state(book)
	if idx > 0:
		var prev_id: String = pr_works[idx - 1]
		if not st.completed.has(prev_id):
			return {
				"ok": false,
				"reason": "prereq_stage_needed",
				"prereq": prev_id,
				"message": "需先完成上一阶段 %s（%s），再进入 %s（%s）。" % [prev_id, str(COMMISSIONS[prev_id].stage_label), work_id, str(meta.stage_label)]
			}
	return {"ok": true}

static func submit_commission(book, work_id: String, choice_id: String, mentor_took_over: bool = false, reuse_project_reward: bool = false) -> Dictionary:
	var gate := can_attempt(book, work_id)
	if not gate.ok:
		return gate
	var meta: Dictionary = COMMISSIONS[work_id]
	var st: Dictionary = _state(book)

	# 04B 规则：带徒阶段若玩家直接接手，只留演示记录，不计学徒独立通过
	if meta.stage == "apprentice" and mentor_took_over:
		st.demo_only[work_id] = {"choice_id": choice_id, "note": "演示记录，下一次由学徒自己动手"}
		return {
			"ok": false,
			"demo_only": true,
			"xp_gained": 0,
			"grants_academic_cert": false,
			"message": "已保存为演示记录！带徒验收须把操作权留给学徒，下次再让学徒独立复现。"
		}

	var matched := false
	for ch in meta.choices:
		if str(ch.id) == choice_id:
			matched = bool(ch.correct)
			break
	if not matched:
		return {
			"ok": false,
			"reason": "test_failed",
			"artifact_kept": str(meta.artifact),
			"xp_gained": 0,
			"grants_academic_cert": false,
			"message": "现场试用暴露边界，已保留证物「%s」，请换用另一套规则修订再试！" % str(meta.artifact)
		}

	var already_done: bool = st.completed.has(work_id)
	var xp_gained := 0
	if not already_done and not reuse_project_reward and int(st.get("total_xp_awarded", 0)) < 600:
		xp_gained = mini(25, 600 - int(st.get("total_xp_awarded", 0)))
		st["total_xp_awarded"] = int(st.get("total_xp_awarded", 0)) + xp_gained
		var adv: Dictionary = book.profile().adventure
		adv["level_xp"] = int(adv.get("level_xp", 0)) + xp_gained
		book.sync_v2_to_legacy()

	var prev_rev: int = int(st.completed.get(work_id, {}).get("revisions", 0))
	st.completed[work_id] = {
		"prof": meta.prof,
		"stage": meta.stage,
		"choice_id": choice_id,
		"xp_awarded": 25 if (xp_gained > 0 or int(st.completed.get(work_id, {}).get("xp_awarded", 0)) > 0) else 0,
		"revisions": prev_rev + 1,
		"project_ref_only": reuse_project_reward and not already_done,
		"grants_academic_cert": false
	}

	var msg := ""
	if already_done:
		msg = "%s 复验通过（修订第 %d 次，不重复发首奖；不抵学科正式评量）。" % [work_id, prev_rev + 1]
	elif reuse_project_reward:
		msg = "%s 已作为工程参考收录（不叠加发 25 经验，保持单一归属）。" % work_id
	else:
		msg = "%s（%s·%s）验收通过！首次奖励 +%d 经验（累计 %d/600；不抵学科评量）。" % [
			work_id, str(PROF_SPECIALTIES[meta.prof].name), str(meta.stage_label), xp_gained, int(st["total_xp_awarded"])
		]
	return {
		"ok": true,
		"work_id": work_id,
		"xp_gained": xp_gained,
		"total_xp_awarded": int(st["total_xp_awarded"]),
		"grants_academic_cert": false,
		"message": msg
	}

static func get_summary(book) -> Dictionary:
	var st: Dictionary = _state(book)
	var by_prof := {}
	for pid in PROF_ORDER:
		var done_n := 0
		for wid in PROF_SPECIALTIES[pid].works:
			if st.completed.has(wid):
				done_n += 1
		by_prof[pid] = done_n
	return {
		"completed_count": st.completed.size(),
		"total_count": COMMISSIONS.size(),
		"total_xp_awarded": int(st.get("total_xp_awarded", 0)),
		"xp_cap": 600,
		"by_prof": by_prof
	}

# 数学核验助手（供 O11 / O12 / O08 / O06 单元测试与 UI 现场演示调用）
static func compare_o11_discounts(price: int) -> Dictionary:
	var shop_a: int = int(round(float(price) * 0.8)) # 八折
	var shop_b: int = price - 9 if price >= 40 else price # 满 40 减 9
	var winner := "shop_a" if shop_a < shop_b else ("shop_b" if shop_b < shop_a else "tie")
	return {"price": price, "shop_a": shop_a, "shop_b": shop_b, "winner": winner}

static func audit_o12_ledger(opening_cash: int = 20, cost: int = 6, sale_price: int = 10, deposit: int = 3) -> Dictionary:
	return {
		"cash_after_sale_and_deposit": opening_cash + sale_price + deposit,
		"cash_after_refund": opening_cash + sale_price,
		"sales_profit": sale_price - cost,
		"deposit_liability": deposit
	}
