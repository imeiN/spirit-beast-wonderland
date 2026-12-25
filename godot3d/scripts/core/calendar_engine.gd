extends RefCounted
class_name CalendarEngine
# 02C 岛历与四季事件 + 01G 没有任务的出门日引擎：
# - 三种时间彻底分离：岛上作息 / 活动月份（2次不同外出翻页，绝不影响 12D 真实掌握间隔）/ 天气回放
# - 12 个月完整邀请（Y01–Y12），含 Y04 瓦片压叠、Y10 缺测与零区别、Y02→Y12→Y05 跨年风图后果
# - 零每日工资、零漏签惩罚、零全勤焦虑；随时可开启「没有任务的出门日」自由散步拓印。

const MONTHS := [
	{"id": "Y01", "month": 1, "season": "春潮", "title": "一月 · 第一滴水", "npc": "小鹿", "place": "晨曦草甸", "prompt": "试槽进 8 杯先留 2 杯，两出口各至少 2 杯，用量杯核对余水回桶。"},
	{"id": "Y02", "month": 2, "season": "春潮", "title": "二月 · 风信日", "npc": "百灵", "place": "花谷风车", "prompt": "同向试吹只换绑法；将尾端飘向与固定地标分开记录，换岸后仍可读懂。"},
	{"id": "Y03", "month": 3, "season": "春潮", "title": "三月 · 幕后春台", "npc": "小云兽", "place": "春谷舞台", "prompt": "为台下与幕后各留可用信号，静音试一场确保不登台者也能发出停演请求。"},
	{"id": "Y04", "month": 4, "season": "夏风", "title": "四月 · 雨棚漏了", "npc": "河狸", "place": "木桥檐下", "prompt": "相邻瓦片压叠 1 格：3 片各 4 格盖 10 格；换 4 片盖 12 格时第 4 片最短需 3 格。"},
	{"id": "Y05", "month": 5, "season": "夏风", "title": "五月 · 逆风餐桌", "npc": "小羊", "place": "牧坡晒场", "prompt": "读取去年 Y12 寄出的风图，从对岸视角复核：带固定地标/北针则一次摆对！"},
	{"id": "Y06", "month": 6, "season": "夏风", "title": "六月 · 短夜观星", "npc": "小蛙", "place": "星湖浮台", "prompt": "两表首读差 2 格、次读差 4 格：排除一次平移解决，保留原始读数不妄断故障。"},
	{"id": "Y07", "month": 7, "season": "秋露", "title": "七月 · 停转巡游", "npc": "小狸猫", "place": "矿山岔口", "prompt": "排演前进、转向、停靠；临时关一站仍能回库，无路原地报修绝不空转。"},
	{"id": "Y08", "month": 8, "season": "秋露", "title": "八月 · 一篮两票", "npc": "老村长", "place": "溪畔晒谷场", "prompt": "一次采收拆两趟：按收获号数篮、按行程号付运费，分别出单不混账。"},
	{"id": "Y09", "month": 9, "season": "秋露", "title": "九月 · 鲸歌试听会", "npc": "泡泡鲸", "place": "镜海书屋", "prompt": "保留疑问与陈述两种结尾，为转述补说话人，允许对没听清的句子标注存疑。"},
	{"id": "Y10", "month": 10, "season": "冬星", "title": "十月 · 灯下潮痕", "npc": "珊瑚精灵", "place": "浅湾潮表", "prompt": "观测列 [2, 空, 4] 仅 2 次有效读数（均值 3），绝不可把缺测当 0（[2,0,4] 均值 2）。"},
	{"id": "Y11", "month": 11, "season": "冬星", "title": "十一月 · 雪尺失踪", "npc": "雪台守望", "place": "冬雪台地", "prompt": "用固定参照架复原起点；若参照架自身也移动，果断拒绝给出精确雪深。"},
	{"id": "Y12", "month": 12, "season": "冬星", "title": "十二月 · 借风晚会", "npc": "小鹿与小羊", "place": "树屋窗台", "prompt": "挑两次可比记录写带条件风向建议寄给小羊，来年 Y05 用反常风检验规则！"}
]

const MEADOW_RUBBINGS := [
	{"id": "RUB_FOOTPRINT", "title": "草甸浅脚印拓片", "desc": "走走花园轮印旁多出的小脚印，记录伙伴停驻的位置。"},
	{"id": "RUB_TOOTH_LEAF", "title": "半截带齿折铃叶", "desc": "顺风吹落窗边的叶脉拓片，不附任何任务，只作散步纪念。"},
	{"id": "RUB_WOOD_WHEEL", "title": "反着走的木轮印", "desc": "拆掉挡块后花车越过低窗留下的双轨折返压痕。"}
]

static func get_state(book) -> Dictionary:
	var prof: Dictionary = book.profile()
	if not prof.has("living_world") or not (prof.living_world is Dictionary):
		prof["living_world"] = {}
	var lw: Dictionary = prof.living_world
	if not lw.has("calendar"):
		lw["calendar"] = {
			"year": 1, "month": 1, "outing_count": 0, "outing_keys": [],
			"completed_months": {}, "wind_rule_sent": {}, "weather_replay": "sunny",
			"stroll_mode": false, "rubbings": []
		}
	return lw["calendar"]

static func current_month_spec(book) -> Dictionary:
	var m: int = clampi(int(get_state(book).get("month", 1)), 1, 12)
	return MONTHS[m - 1]

static func record_outing(book, outing_key: String) -> Dictionary:
	var st: Dictionary = get_state(book)
	var keys: Array = st.get("outing_keys", [])
	if outing_key in keys:
		return {"added": false, "outing_count": int(st.outing_count), "ready_to_flip": int(st.outing_count) >= 2}
	keys.append(outing_key)
	st.outing_keys = keys
	st.outing_count = keys.size()
	return {"added": true, "outing_count": int(st.outing_count), "ready_to_flip": int(st.outing_count) >= 2}

static func advance_month(book, target_month: int = -1, force_jump: bool = false) -> Dictionary:
	var st: Dictionary = get_state(book)
	var cur_m: int = clampi(int(st.get("month", 1)), 1, 12)
	var cur_y: int = maxi(1, int(st.get("year", 1)))
	if target_month >= 1 and target_month <= 12:
		if target_month < cur_m and not force_jump:
			cur_y += 1
		st.month = target_month
		st.year = cur_y
		st.outing_count = 0
		st.outing_keys = []
		return {"ok": true, "year": st.year, "month": st.month, "jumped": true}
	if not force_jump and int(st.get("outing_count", 0)) < 2:
		return {"ok": false, "reason": "need_two_distinct_outings", "outing_count": int(st.get("outing_count", 0))}
	var next_m: int = cur_m + 1
	if next_m > 12:
		next_m = 1
		cur_y += 1
	st.month = next_m
	st.year = cur_y
	st.outing_count = 0
	st.outing_keys = []
	return {"ok": true, "year": st.year, "month": st.month, "jumped": false}

static func evaluate_y04_tiles(lengths: Array, overlap: int = 1, target_span: int = 10) -> Dictionary:
	if lengths.is_empty():
		return {"covered": 0, "enough": false, "min_additional_tile": target_span}
	var s: int = 0
	for v in lengths:
		s += int(v)
	var covered: int = s - overlap * (lengths.size() - 1)
	var need_extra: int = maxi(0, target_span - covered)
	var min_next: int = (need_extra + overlap) if need_extra > 0 else 0
	return {
		"covered": covered,
		"target": target_span,
		"enough": covered >= target_span,
		"min_additional_tile": min_next
	}

static func evaluate_y10_tide_mean(readings: Array) -> Dictionary:
	var valid_vals: Array = []
	var missing_count: int = 0
	var total_sum: float = 0.0
	for r in readings:
		if r == null:
			missing_count += 1
		else:
			var f: float = float(r)
			valid_vals.append(f)
			total_sum += f
	var obs_mean: float = total_sum / float(valid_vals.size()) if not valid_vals.is_empty() else 0.0
	return {
		"observed_count": valid_vals.size(),
		"missing_count": missing_count,
		"observed_mean": obs_mean,
		"has_missing_data": missing_count > 0
	}

static func record_wind_map(book, has_fixed_landmark: bool, send_to_sheep: bool = true) -> Dictionary:
	var st: Dictionary = get_state(book)
	var y: int = maxi(1, int(st.get("year", 1)))
	var rec := {
		"year": y,
		"has_fixed_landmark": has_fixed_landmark,
		"sent_to_sheep": send_to_sheep
	}
	st.wind_rule_sent[str(y)] = rec
	st.completed_months["Y02"] = true
	if send_to_sheep:
		st.completed_months["Y12"] = true
	return rec

static func evaluate_y05_cross_year_consequence(book) -> Dictionary:
	var st: Dictionary = get_state(book)
	var rules: Dictionary = st.get("wind_rule_sent", {})
	if rules.is_empty():
		return {"source": "public_sample", "sheep_first_try_ok": false, "feedback": "尚未寄出去年风图，先借公用样张演练。"}
	var keys: Array = rules.keys()
	keys.sort()
	var latest: Dictionary = rules[keys[keys.size() - 1]]
	var has_lm: bool = bool(latest.get("has_fixed_landmark", false))
	st.completed_months["Y05"] = true
	if has_lm:
		return {
			"source": "player_wind_map",
			"sheep_first_try_ok": true,
			"feedback": "小羊站在对岸一看你标注的河岸地标/北针，一次就把晒场摆对了！"
		}
	return {
		"source": "player_wind_map",
		"sheep_first_try_ok": false,
		"feedback": "小羊站在桌子另一边，去年只画了「往右」箭头反了方向——补充固定地标或北针即可修正！"
	}

static func complete_month_event(book, month_id: String) -> Dictionary:
	var st: Dictionary = get_state(book)
	st.completed_months[month_id] = true
	record_outing(book, "cal_" + month_id + "_y" + str(st.get("year", 1)))
	return {"ok": true, "month_id": month_id, "completed_count": st.completed_months.size()}

static func set_stroll_mode(book, enabled: bool) -> void:
	get_state(book)["stroll_mode"] = enabled

static func collect_rubbing(book, rubbing_id: String) -> Dictionary:
	var st: Dictionary = get_state(book)
	var rubs: Array = st.get("rubbings", [])
	if not (rubbing_id in rubs):
		rubs.append(rubbing_id)
		st.rubbings = rubs
	return {"ok": true, "rubbings": rubs.duplicate()}
