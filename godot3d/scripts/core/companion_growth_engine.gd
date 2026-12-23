extends RefCounted
class_name CompanionGrowthEngine
# 03D 五只伙伴的两条成长路线（前探 scout / 驻点 station，共 10 条工作线） + 03E 伙伴想先做的事（LY01–LY05 分歧短戏 + 5 组隔工位实物交接）。
# 红线守则（03D + 03E）：
# - 零忠诚分、零饥饿/强迫出勤、零战力倍率、零重复结算经验或学科证据。
# - 每只常驻伙伴学满两条路线需两次独立实际试用，绝不能用同一段录像同时记两条；随时免费切换且保留原外形。
# - 同一时刻严格至多 1 只常驻伙伴执行现场动作；两只伙伴隔工位留实物须玩家同意且第二位实收。
# - 玩家可随时收起小习惯或清空记忆注记，绝不丢失已学工作与外观；无伙伴时始终有完整公用桌替代器械。

const COMPANIONS := [
	{
		"id": "firefly", "name": "流萤星灵", "bond_look": "星灯双翼",
		"cares_about": "光落到哪里（不晃住怕光的小云兽）",
		"scout": "FL02 先去观众席再到水边，固定灯罩角度拍两侧，交小蛙复查「台上亮、水上暗」。",
		"station": "留在花谷工位保存折线底稿、固定侧灯，让百灵在两次拓印间只改台板朝向。",
		"counterexample": "角度和位置同时改变时，两张图无法证明到底是哪一项起作用！",
		"public_tool": "可转侧灯",
		"visitor_pair": "I01 绕绕（花谷对比固定刻线与移动阴影）"
	},
	{
		"id": "sprout", "name": "竹笋团子", "bond_look": "竹林背篓",
		"cares_about": "标记与旧水线会不会丢",
		"scout": "跟到浮台贴上上次水线，先辨认不动的参照桩，再决定前后记录是否可比。",
		"station": "留在苗床分开两盘编号土样，请小鹿换位浇水，核查编号是否跟着花盆走。",
		"counterexample": "若标桩跟着水面一起漂上去，水线相对桩不动并不代表水量没变！",
		"public_tool": "固定木尺",
		"visitor_pair": "I04 翻页（溪畔翻起潮湿账页） / I06 小括（词湾成对括出范围边界）"
	},
	{
		"id": "cloud", "name": "云朵绵绵", "bond_look": "雨幕披肩",
		"cares_about": "声音中间的停顿与空拍",
		"scout": "台下留下原曲与静音版本的同起点波形，再决定是否复查灯罩。",
		"station": "在花谷后台照玩家编的谱回演，换一位指挥仍严格保留空拍和准备信号。",
		"counterexample": "把空拍缩掉后总长度已经变了——听上去相似，但演员的入场点已经错位！",
		"public_tool": "波纹板与振动布带",
		"visitor_pair": "I02 点点（星湖敲不带音乐的起始点对齐两段记录）"
	},
	{
		"id": "sunbird", "name": "日曜小金乌", "bond_look": "日轮尾羽",
		"cares_about": "先低头寻人、不拿影子盖住低窗",
		"scout": "在两个已开观察点各留一面固定旗，回到低位画出旗与水线的相对位置。",
		"station": "在低桌上方投影，让百灵从高低两个眼高试读并亲手调节遮片。",
		"counterexample": "金乌自身发光也会改变亮度读数，必须在它退开后再复验一次！",
		"public_tool": "固定观察旗",
		"visitor_pair": "I05 斜斜（台地从低处留一张视野边界）"
	},
	{
		"id": "mechcoon", "name": "发条小狸猫", "bond_look": "双轮工具箱",
		"cares_about": "先把东西分清楚、留住验证过的挡木",
		"scout": "沿移动台板追到第一处分歧，保留故障前的一段完整行程给河狸复演。",
		"station": "工位先跑空车再跑实车；换班者打乱顺序后，确认检测仍能准确区分。",
		"counterexample": "空板子通过一次不能证明载着道具仍能通过——换载重后必须重测！",
		"public_tool": "手动试车台",
		"visitor_pair": "I03 豆钉（矿山交换试车箱分辨装载与车轮响声）"
	}
]

const WISH_STORIES := [
	{
		"id": "LY01", "companion": "firefly", "resident": "小云兽",
		"title": "想先看花，不想先看见我自己",
		"disagreement": "低窗试车时，流萤绕开车头把光留在墙角，小云兽怕强光直照。",
		"opt_a": "把光移到地面轮痕上，让小云兽自己掀帘决定看多少",
		"opt_b": "请流萤先收光，改用地面凸起的叶纹引导花车",
		"change_a": "下次来访先见地上温柔的短亮线，强光时仍可退到帘后。",
		"change_b": "下次来访先摸到清晰叶纹，零灯光也能安全看花。"
	},
	{
		"id": "LY02", "companion": "sprout", "resident": "风铃小鹿",
		"title": "草垫压住了昨天的老水线",
		"disagreement": "小鹿急着铺草垫接花车，团子用力拉回垫角，因为下面压着昨天和孩子留的第一道水线。",
		"opt_a": "先对齐不动木桩拓下水线（警惕小鹿拿浮木片复原的反例！）",
		"opt_b": "把草垫向旁平移一格，用空车与装花车在同一试槽分别实测",
		"change_a": "拓片挂在不动木尺下，水位变时团子会先带人核对原桩。",
		"change_b": "草垫留出缺角定位口，既不遮水线又稳稳接住车轮。"
	},
	{
		"id": "LY03", "companion": "cloud", "resident": "百灵",
		"title": "被拖长的空拍",
		"disagreement": "百灵想用短促铃声报到，绵绵却把两次响声之间的空拍拖长了。",
		"opt_a": "让百灵完整唱完，再在自然停顿处试新铃",
		"opt_b": "把第二次报到交给一条摸得到的振动布带",
		"change_a": "百灵下回会专门给铃声留一口气再接唱。",
		"change_b": "看不见舞台时也能凭两条同起点音轨与振动带准时入场。"
	},
	{
		"id": "LY04", "companion": "sunbird", "resident": "小云兽",
		"title": "窗前的鸟影",
		"disagreement": "金乌飞过低窗时影子盖住了刚滑来的花车，它自责落下来不肯再飞那一段。",
		"opt_a": "请小云兽在窗里拨动一面小旗，收到回应再起飞",
		"opt_b": "金乌停在树旁，用墙上影线画出禁停安全区",
		"change_a": "今后起飞前先等窗内小旗信号，雾天直接落地等候。",
		"change_b": "墙面留有清晰影线安全区（绝不借飞越替孩子跳关）。"
	},
	{
		"id": "LY05", "companion": "mechcoon", "resident": "河狸",
		"title": "盒里那块带刮痕的挡木",
		"disagreement": "河狸想把多余木块全清走，狸猫默默把贴着两道刮痕的那块装回了盒里。",
		"opt_a": "同一方向对照跑「有挡木 / 无挡木」两趟让河狸亲眼看停点",
		"opt_b": "先画出拿走后还能停住的位置图，再请河狸现场验证",
		"change_a": "经验证的关键挡木装上了活动铰链，随时可收可立。",
		"change_b": "工位留下可翻看停点图，狸猫回矿山后居民也能照图复核。"
	}
]

const CROSS_HANDOFFS := [
	{"id": "HO01", "from": "firefly", "to": "sunbird", "item": "带缺口的侧光片", "link": "金乌把影子投到缺口外并请孩子低处复看；灯与太阳都变时不沿用旧结论。"},
	{"id": "HO02", "from": "sprout", "to": "mechcoon", "item": "贴桩定位纸", "link": "狸猫按定位纸重放试车起点；若位置偏了叠两版请孩子重跑可比对照。"},
	{"id": "HO03", "from": "cloud", "to": "firefly", "item": "一小段空拍谱", "link": "流萤只在空拍亮一次供百灵辨认；不合拍时改留无声振动布带。"},
	{"id": "HO04", "from": "sunbird", "to": "sprout", "item": "窗边影子范围图", "link": "团子把草垫放在影子外；风向变时先重测一趟，绝不自动改约。"},
	{"id": "HO05", "from": "mechcoon", "to": "cloud", "item": "车轮触碰条", "link": "绵绵将触碰条与铃声并排，分歧时交给孩子核对是否同拍。"}
]

static func get_companion(cid: String) -> Dictionary:
	for c in COMPANIONS:
		if str(c.id) == cid:
			return c
	return {}

static func get_wish_story(ly_id: String) -> Dictionary:
	for s in WISH_STORIES:
		if str(s.id) == ly_id:
			return s
	return {}

static func ensure_companion_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase4_depth") or not (p.phase4_depth is Dictionary):
		p["phase4_depth"] = {}
	var p4: Dictionary = p.phase4_depth
	if not p4.has("companions_03de") or not (p4.companions_03de is Dictionary):
		p4["companions_03de"] = {
			"routes": {},         # cid -> {learned: [], active_route: "", appearance: "base", auto_prepare: false, switch_rule: "", trial_ids: []}
			"wishes": {},         # LY01..LY05 -> {choice: "A"|"B"|"public_rack", confirmed: bool, memory_kept: bool}
			"handoffs": {}        # HO01..HO05 -> {consented: bool, received: bool}
		}
	return p4.companions_03de

static func ensure_route_rec(book, cid: String) -> Dictionary:
	var st: Dictionary = ensure_companion_state(book)
	if not st.routes.has(cid) or not (st.routes[cid] is Dictionary):
		st.routes[cid] = {
			"learned": [],
			"active_route": "",
			"appearance": "base",
			"auto_prepare_tools": false,
			"switch_rule": "",
			"trial_ids": []
		}
	return st.routes[cid]

# 03D 学习前探/驻点路线：两条路线必须来自不同的实际试用 trial_id，严禁同一录像兼领两条！
static func complete_work_route(book, cid: String, route_kind: String, trial_id: String) -> Dictionary:
	if get_companion(cid).is_empty() or not (route_kind in ["scout", "station"]):
		return {"ok": false, "reason": "invalid_args"}
	var rec: Dictionary = ensure_route_rec(book, cid)
	var trials: Array = rec.get("trial_ids", [])
	if trial_id == "" or (trial_id in trials):
		return {
			"ok": false,
			"reason": "duplicate_trial_not_allowed",
			"message": "学会另一条工作路线需要另一次新的实际试用，不能拿同一段录像同时记两条！"
		}
	trials.append(trial_id)
	rec["trial_ids"] = trials
	var learned: Array = rec.get("learned", [])
	if not (route_kind in learned):
		learned.append(route_kind)
		rec["learned"] = learned
	rec["active_route"] = route_kind
	# 03D 规则：羁绊外形需完成 03A 个人故事解锁，学一门路线不强制改掉原外形（保留 base，可随时免费切换）
	return {
		"ok": true,
		"learned": learned.duplicate(),
		"grants_extra_xp": false,
		"message": "%s 已掌握「%s」路线！原外形完整保留，可随时免费切换外形与工作方式。" % [str(get_companion(cid).name), "跟着主角前探" if route_kind == "scout" else "留在工位驻点"]
	}

static func unlock_bond_appearance(book, cid: String) -> Dictionary:
	if get_companion(cid).is_empty():
		return {"ok": false}
	var rec: Dictionary = ensure_route_rec(book, cid)
	rec["bond_story_done"] = true
	return {"ok": true, "message": "%s 已完成个人故事，可在原外形与「%s」之间随时免费切换！" % [str(get_companion(cid).name), str(get_companion(cid).bond_look)]}

static func set_switch_rule_and_prefs(book, cid: String, active_route: String, appearance: String, auto_prepare: bool, switch_rule: String = "") -> Dictionary:
	var rec: Dictionary = ensure_route_rec(book, cid)
	if active_route != "" and active_route in rec.get("learned", []):
		rec["active_route"] = active_route
	if appearance in ["base", "bond"]:
		rec["appearance"] = appearance
	rec["auto_prepare_tools"] = auto_prepare
	if switch_rule != "":
		rec["switch_rule"] = switch_rule
	return {"ok": true, "rec": rec.duplicate(true)}

# 03E 五段分歧短戏：支持选方案 A、方案 B、或暂用公用架（不强迫立刻和好！）
static func resolve_wish_story(book, ly_id: String, choice: String) -> Dictionary:
	var meta: Dictionary = get_wish_story(ly_id)
	if meta.is_empty() or not (choice in ["A", "B", "public_rack"]):
		return {"ok": false}
	var st: Dictionary = ensure_companion_state(book)
	st.wishes[ly_id] = {
		"choice": choice,
		"confirmed": choice in ["A", "B"],
		"memory_kept": true
	}
	var msg := ""
	if choice == "A":
		msg = "双方试用达成一致：" + str(meta.change_a)
	elif choice == "B":
		msg = "双方试用达成一致：" + str(meta.change_b)
	else:
		msg = "先借公用架把车安顿好，留着未决问题改天再约，不强迫立刻和好。"
	return {"ok": true, "grants_loyalty_score": false, "message": msg}

# 03E 记忆可放下：收起习惯注记，绝不丢失已学会的工作路线和旧外形
static func forget_wish_memory(book, ly_id: String) -> Dictionary:
	var st: Dictionary = ensure_companion_state(book)
	if st.wishes.has(ly_id):
		st.wishes[ly_id]["memory_kept"] = false
	return {"ok": true, "routes_preserved": true, "message": "已轻柔放下这段约定记忆，伙伴已学会的工作方式与外观全部保留。"}

# 03E 两只常驻伙伴隔工位实物交接（须玩家同意且第二位确认收到；单次现场严格仅 1 只伙伴在场）
static func complete_cross_handoff(book, ho_id: String, player_consented: bool, recipient_received: bool) -> Dictionary:
	var meta := {}
	for h in CROSS_HANDOFFS:
		if str(h.id) == ho_id:
			meta = h
			break
	if meta.is_empty():
		return {"ok": false, "reason": "unknown_handoff"}
	if not player_consented or not recipient_received:
		return {"ok": false, "reason": "needs_consent_and_receipt", "message": "隔工位留实物必须经过玩家同意，且由下一位伙伴实际收到后才生效。"}
	var st: Dictionary = ensure_companion_state(book)
	st.handoffs[ho_id] = {"consented": true, "received": true}
	return {
		"ok": true,
		"max_simultaneous_active_companions": 1,
		"message": "实物「%s」已隔工位顺利交接！%s" % [str(meta.item), str(meta.link)]
	}
