extends RefCounted
class_name WishbookEngine
# 01E 小学六年的个人愿望册 · 我想留给岛上什么。
# 核心规则：
# - 三本平行愿望册（地图册 / 栖地册 / 学坊册），每本 6 个年段 = 18 次作品交接。
# - 不要求填写现实生日或学校，不强制按顺序做（三年级孩子可直接试五年级学坊，前页自然留空，不补发过去作品）。
# - 每次交接保留最早一版、当前有效版、他人修改建议版与草稿；暂缓处理绝不责怪；作品成长不等同于学科盲测认证。

const BOOKS := {
	"map": {
		"name": "地图册",
		"promise": "一张别人用得懂的地图",
		"first_step": "从树屋走到水边，用一块固定石头标起点"
	},
	"habitat": {
		"name": "栖地册",
		"promise": "一片愿意回来的栖地",
		"first_step": "在一块叶子旁留下不碍路的观察点"
	},
	"studio": {
		"name": "学坊册",
		"promise": "一间可以自己开门的学坊",
		"first_step": "给下一位孩子留一张摆过的模型图"
	}
}

const GRADE_LABELS := [
	"一年级 · 我能认出来",
	"二年级 · 我能说清多少",
	"三年级 · 我能找出哪里变了",
	"四年级 · 我能比较两个办法",
	"五年级 · 我能知道还有没有漏",
	"六年级 · 我敢让别人改"
]

const HANDOFF_CATALOG := [
	# 地图册 6 年段
	{
		"id": "WB_G1_MAP", "book": "map", "grade": 1, "skill_ref": "N10",
		"title": "起点、桥与终点小图",
		"task": "画起点、桥和终点，把图翻过来依然能认出桥在哪里。",
		"peer_prompt": "我从水那边走过来，看到你的箭头正指着我自己，差点往回走了！",
		"peer_suggestion": "在桥旁边加一块固定岸石标记，正反面都能认清方向。",
		"handoff_criteria": "别人不看你的手指就能独立走出第一步。"
	},
	{
		"id": "WB_G2_MAP", "book": "map", "grade": 2, "skill_ref": "N24",
		"title": "换根木桩量路程",
		"task": "不从 0 刻度开始，改从另一根桩起量一段路并标清单位。",
		"peer_prompt": "我换了一端站位再读尺子，差一点把起点刻度算成了总长。",
		"peer_suggestion": "在路牌上同时写出起止桩号与相减后的真实步数。",
		"handoff_criteria": "对方换一次站位仍能从记录复原原意。"
	},
	{
		"id": "WB_G3_MAP", "book": "map", "grade": 3, "skill_ref": "N42",
		"title": "东来客人的回程路牌",
		"task": "带一位从东面来的人走回程，固定北向不随转身颠倒。",
		"peer_prompt": "我站在标牌背面时，左右刚好反过来了，应该做成穿孔图还是双面牌？",
		"peer_suggestion": "统一标出固定北向星锚，背面同步反向绘制箭头。",
		"handoff_criteria": "接到改动建议并保留改动前后的对照图。"
	},
	{
		"id": "WB_G4_MAP", "book": "map", "grade": 4, "skill_ref": "N56",
		"title": "五人平均路程与最远一人",
		"task": "用五人平均值还原总路程，再拿去和走得最远的那一人对照。",
		"peer_prompt": "看到平均步数很短，我还以为大家都不累，直到看见最远那位绕了大弯。",
		"peer_suggestion": "路牌同时写平均路程与最长单程，让不同体力的人自己选路线。",
		"handoff_criteria": "能说明两种路线各自适合谁，允许试用者拒绝。"
	},
	{
		"id": "WB_G5_MAP", "book": "map", "grade": 5, "skill_ref": "N73/M10",
		"title": "受阻岔路的全去法清单",
		"task": "北桥维修时，从受阻岔路找齐所有允许的绕行去法。",
		"peer_prompt": "今天又多了一处低洼积水，你昨天列的几条路里还有几条能走？",
		"peer_suggestion": "为每条路线注明失效条件（积水/涨潮时不可行）。",
		"handoff_criteria": "对方换掉一个条件，仍能立刻判断能否照用。"
	},
	{
		"id": "WB_G6_MAP", "book": "map", "grade": 6, "skill_ref": "N89/R17",
		"title": "两端居民都能质询的改道书",
		"task": "提一份两岸居民都能质询的改道约定，写明绕行代价与失效反例。",
		"peer_prompt": "如果第一班渡船全熄灯，低窗住户睡得好，可摆渡人看不清浅滩石桩！",
		"peer_suggestion": "保留「收到灯号再排班」的修订条款，把改道书的修订权交给下一批岛民。",
		"handoff_criteria": "新人独立完成变式，原作者说清保留什么、接受了什么改动。"
	},

	# 栖地册 6 年段
	{
		"id": "WB_G1_HAB", "book": "habitat", "grade": 1, "skill_ref": "N01",
		"title": "足印与模型一一对应",
		"task": "让每一枚沙地足印找到对应的模型，把多余的未知印子如实留着。",
		"peer_prompt": "我数完发现多出两枚浅印，没敢硬塞给小狐狸。",
		"peer_suggestion": "单开一格「尚未认出的印子」，不把没确认的强行归类。",
		"handoff_criteria": "别人不看提示即可按模型完成首步核对。"
	},
	{
		"id": "WB_G2_HAB", "book": "habitat", "grade": 2, "skill_ref": "N30",
		"title": "早晚观察记号分层表",
		"task": "同一观察点早晚各画一排记号，清楚分开「来访次数」与「不同个体」。",
		"peer_prompt": "早上有三个记号，但我不知道是三只棱镜蝶，还是同一只飞来了三次！",
		"peer_suggestion": "把「总次」和「已辨认个体」分成两行记录。",
		"handoff_criteria": "换人值班仍能准确复原观察原意。"
	},
	{
		"id": "WB_G3_HAB", "book": "habitat", "grade": 3, "skill_ref": "S08",
		"title": "双点同盯标志物与缺测栏",
		"task": "两处观察点盯同一块岸石，明确标出哪一次因起雾缺测，不填成零。",
		"peer_prompt": "昨天雾太大没去量，有人把空格填成 0，害我们以为灵兽搬家了。",
		"peer_suggestion": "给没观测到的格子盖上「缺测（未量）」印章，单独保留空白。",
		"handoff_criteria": "保留修改前后对照，说清缺测和 0 只的区别。"
	},
	{
		"id": "WB_G4_HAB", "book": "habitat", "grade": 4, "skill_ref": "S07",
		"title": "单变量换灯罩对比记",
		"task": "每次只改一种灯罩颜色，保留另一组静水点作为对照。",
		"peer_prompt": "我同时换了灯罩又挪了位置，结果说不清到底是哪一个吓走了水萤。",
		"peer_suggestion": "写明「本次只动灯罩、位置与亮度锁死」，对照点保持原样。",
		"handoff_criteria": "能说明两组观察分别适合回答什么问题。"
	},
	{
		"id": "WB_G5_HAB", "book": "habitat", "grade": 5, "skill_ref": "M15",
		"title": "三次过湖排队与找全",
		"task": "给三次过湖安排顺序，说明为什么还有另一种排法或已经找全。",
		"peer_prompt": "总数明明刚好对得上，可我按一早一晚排下来，怎么总有一班撞车？",
		"peer_suggestion": "画出分支树，把能排下的全部组合与被撞车删掉的支路并列展示。",
		"handoff_criteria": "换一个水位条件后，对方仍能套用这张排查法。"
	},
	{
		"id": "WB_G6_HAB", "book": "habitat", "grade": 6, "skill_ref": "M18/S17",
		"title": "附带反例的夜航栖地约定",
		"task": "交一份夜航栖地约定，并主动附上一个会让原方案失效的新水位反例。",
		"peer_prompt": "涨大潮时岸石被淹没了，幸好你在约定末尾提前写了反例触发条款！",
		"peer_suggestion": "将新水位反例写入交接约首页，允许下一位守林人继续补充反例。",
		"handoff_criteria": "新人独立完成一次变式核验，明确保留与修订边界。"
	},

	# 学坊册 6 年段
	{
		"id": "WB_G1_STU", "book": "studio", "grade": 1, "skill_ref": "L01",
		"title": "两张先后图让河狸照摆",
		"task": "选两张先后步骤图，让河狸只看图就能照顺序摆对模型。",
		"peer_prompt": "我先放了屋顶，结果梁木塞不进去——这两张图谁先谁后呀？",
		"peer_suggestion": "在左上角标上「① 先 / ② 后」的图章记号。",
		"handoff_criteria": "河狸不看手指提示就能摆出第一步。"
	},
	{
		"id": "WB_G2_STU", "book": "studio", "grade": 2, "skill_ref": "V05",
		"title": "一句话领对数量与样式",
		"task": "写一句清楚的请求，请同伴一次拿对布条的数量与长短样式。",
		"peer_prompt": "你说要「几条长布」，我拿了三条三格布回来才发现你要的是两格布。",
		"peer_suggestion": "把「数量 + 格长 + 用途」三个要素放进同一张需求卡。",
		"handoff_criteria": "换一位同伴拿货依然不会拿错。"
	},
	{
		"id": "WB_G3_STU", "book": "studio", "grade": 3, "skill_ref": "L05",
		"title": "划出第一次偏离步骤",
		"task": "让学徒对照你的步骤卡操作，并划出第一次走偏的那一步。",
		"peer_prompt": "前两步都很清楚，到第三步「对齐木槽」时我不知道该贴左还是贴右。",
		"peer_suggestion": "把第三步补上参照边名称，保留修改前后的对照记录。",
		"handoff_criteria": "留存偏离标记与修订对照。"
	},
	{
		"id": "WB_G4_STU", "book": "studio", "grade": 4, "skill_ref": "R13",
		"title": "同题图卡与表卡双版本",
		"task": "把同一道分拣难题压成「图示卡」与「表格卡」两张方法卡，保留全部原条件，让学徒自选。",
		"peer_prompt": "我更喜欢看表格卡，小妹说图示卡一眼就懂——你两种都留着真好！",
		"peer_suggestion": "两张卡底部注明各自适合什么场景，允许学徒拒用不顺手的那张。",
		"handoff_criteria": "说明两种卡片的适用对象并尊重对方选择。"
	},
	{
		"id": "WB_G5_STU", "book": "studio", "grade": 5, "skill_ref": "L15",
		"title": "边界测试分拣规则",
		"task": "拿自己写的分拣规则去试「空输入、重复件、缺标记」三种边界情况。",
		"peer_prompt": "今天送来一只空篮子和两件同号包裹，原来的规则卡在第二步停住了！",
		"peer_suggestion": "补上「空篮跳过 / 同号留存原件查重 / 缺标放待认区」三条护栏。",
		"handoff_criteria": "换一组新边界件仍能当场判断规则是否可用。"
	},
	{
		"id": "WB_G6_STU", "book": "studio", "grade": 6, "skill_ref": "L18",
		"title": "移交工具、开放问题与修订权",
		"task": "把学坊工具、尚未完全解决的开放问题和修订权正式交给新来的孩子。",
		"peer_prompt": "我只看你的图就试出了一种你没写进手册的等价摆法，能添进去吗？",
		"peer_suggestion": "接受等价解并署名共创，保留最早一版作历史对照。",
		"handoff_criteria": "新人独立完成变式，原作者明确说明保留与接受的改动。"
	}
]

static func ensure_wishbook_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("portfolio_studio") or not (p.portfolio_studio is Dictionary):
		p["portfolio_studio"] = {}
	var ps: Dictionary = p.portfolio_studio
	if not ps.has("wishbook") or not (ps.wishbook is Dictionary):
		ps["wishbook"] = {
			"active_book": "map",
			"personal_wish": "我想做一张连别人也一眼看懂的岛屿图",
			"action_level": "standard",
			"language_level": "standard",
			"entries": {}
		}
	return ps.wishbook

static func list_entries_for_book(book_key: String) -> Array:
	var out: Array = []
	for item in HANDOFF_CATALOG:
		if str(item.book) == book_key:
			out.append(item)
	return out

static func get_catalog_entry(entry_id: String) -> Dictionary:
	for item in HANDOFF_CATALOG:
		if str(item.id) == entry_id:
			return item
	return {}

static func set_active_book(book, book_key: String) -> bool:
	if not BOOKS.has(book_key):
		return false
	var wb: Dictionary = ensure_wishbook_state(book)
	wb["active_book"] = book_key
	return true

static func set_personal_wish(book, wish_text: String):
	var wb: Dictionary = ensure_wishbook_state(book)
	wb["personal_wish"] = wish_text.strip_edges()

static func set_difficulty_prefs(book, action_level: String, language_level: String):
	var wb: Dictionary = ensure_wishbook_state(book)
	if action_level in ["gentle", "standard", "deep"]:
		wb["action_level"] = action_level
	if language_level in ["read_aloud", "short_sentence", "standard"]:
		wb["language_level"] = language_level

# 直接开启任意年段作品（允许三年级直接试五年级学坊，不强制补前页）
static func publish_draft(book, entry_id: String, note: String = "") -> Dictionary:
	var meta: Dictionary = get_catalog_entry(entry_id)
	if meta.is_empty():
		return {"ok": false, "reason": "unknown_entry"}
	var wb: Dictionary = ensure_wishbook_state(book)
	var rec: Dictionary = wb.entries.get(entry_id, {})
	var is_first: bool = rec.is_empty()
	var ver: int = 1 if is_first else (int(rec.get("version", 1)) + 1)
	var snap := {
		"version": ver,
		"note": note if note.strip_edges() != "" else str(meta.task),
		"scope": "全场景试用"
	}
	if is_first:
		rec = {
			"id": entry_id,
			"book": str(meta.book),
			"grade": int(meta.grade),
			"title": str(meta.title),
			"version": 1,
			"status": "shared_for_trial",
			"earliest_version": snap.duplicate(true),
			"current_active": snap.duplicate(true),
			"peer_modified": {},
			"last_peer_note": str(meta.peer_prompt),
			"peer_trial_count": 0,
			"retest_required_after_restore": false
		}
	else:
		rec["version"] = ver
		rec["status"] = "shared_for_trial"
		rec["current_active"] = snap.duplicate(true)
		rec["retest_required_after_restore"] = false
	wb.entries[entry_id] = rec
	return {"ok": true, "entry": rec, "credits_discipline_mastery": false}

# 回访：记录对方试用结果（首次独立使用/遇到走不通处/提出等价新解）
static func record_peer_visit(book, entry_id: String, decision: String, scope_note: String = "") -> Dictionary:
	var meta: Dictionary = get_catalog_entry(entry_id)
	if meta.is_empty():
		return {"ok": false, "reason": "unknown_entry"}
	var wb: Dictionary = ensure_wishbook_state(book)
	if not wb.entries.has(entry_id):
		publish_draft(book, entry_id, "")
	var rec: Dictionary = wb.entries[entry_id]
	rec["peer_trial_count"] = int(rec.get("peer_trial_count", 0)) + 1
	match decision:
		"accept_revision":
			var new_v: int = int(rec.get("version", 1)) + 1
			rec["version"] = new_v
			rec["peer_modified"] = {
				"version": new_v,
				"who": "来访同伴共创",
				"change": str(meta.peer_suggestion),
				"unverified_point": "换下一批新来访者再试用一次"
			}
			rec["current_active"] = {
				"version": new_v,
				"note": str(meta.peer_suggestion),
				"scope": scope_note if scope_note != "" else "已吸纳试用建议"
			}
			rec["status"] = "handed_off"
			rec["last_peer_note"] = "已采纳建议生成 v%d，原最早版仍留档对照。" % new_v
		"keep_with_scope":
			var cur: Dictionary = rec.get("current_active", {})
			cur["scope"] = scope_note if scope_note != "" else "仅适用原定出发方向与晴朗时段"
			rec["current_active"] = cur
			rec["status"] = "scoped_active"
			rec["last_peer_note"] = "保留旧版并写明适用范围：%s。" % str(cur.scope)
		"defer":
			rec["status"] = "deferred_calmly"
			rec["last_peer_note"] = "已暂缓处理——岛民完全理解，随时有空再来改就行。"
		"restore_earliest":
			# 01E: 旧版随时可看，恢复为现行版前必须重新试用，绝不直接把用坏的摆回街上
			rec["current_active"] = rec.get("earliest_version", {}).duplicate(true)
			rec["status"] = "needs_retest_before_use"
			rec["retest_required_after_restore"] = true
			rec["last_peer_note"] = "已调回最早一版草稿，重新试用确认安全后再放回街上。"
		_:
			return {"ok": false, "reason": "unknown_decision"}
	wb.entries[entry_id] = rec
	return {"ok": true, "entry": rec, "credits_discipline_mastery": false}

# 01E: 学期末留给家长的三句话（前两句事实，末句建议；无记录则明说未观察到）
static func generate_semester_three_sentences(book) -> String:
	var wb: Dictionary = ensure_wishbook_state(book)
	var child_name: String = str(book.profile().get("display_name", "小探险家"))
	var active_entries: Array = []
	for eid in wb.entries.keys():
		var rec: Dictionary = wb.entries[eid]
		if str(rec.get("status", "blank")) != "blank":
			active_entries.append(rec)
	if active_entries.is_empty():
		return "本季愿望册尚未观察到新的作品交接记录，孩子可以按自己喜欢的节奏随时开启任一年段的一小步。"
	var first_rec: Dictionary = active_entries[0]
	var latest_rec: Dictionary = active_entries[active_entries.size() - 1]
	var s1 := "%s 在愿望册里亲手留下了《%s》（当前第 %d 版，共 %d 件作品开启交接）。" % [child_name, str(first_rec.title), int(first_rec.version), active_entries.size()]
	var s2 := "最近一次针对《%s》的试用回访显示：%s" % [str(latest_rec.title), str(latest_rec.last_peer_note)]
	var s3 := "下一次可以请孩子自己挑一个会让当前方案失效的新条件，再和大人一起验证是否需要修订。"
	return s1 + s2 + s3
