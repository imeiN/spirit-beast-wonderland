extends RefCounted
class_name StorySidelinesEngine
# 第四阶段 B 核心引擎 1：长篇深度支线剧场 (07A–07H 全八篇)
# 完整落实 07A 树屋下的木桩、07B 没有人来的开张日、07C 地图上消失的岛（含五格偶校验纠删码）、
# 07D 被搬走的长凳（中位数/极大极小/带上限优化）、07E 谁把风借走了（跨三岛红绳与同意书范围）、
# 07F 星湖的灯该不该亮（含三潮求解器与拆信前唯一 [2,3,3] 对手博弈证明）、
# 07G 空椅背上的两扇窗（镜像翻面/六窗瓶颈）与 07H 花园跑到哪儿去了（挡木与三苗床轮作）。
# 严守红线：零金币、零强迫、零学科盲测替代、零改写玩家原话、所有证据可回看。

const NightMarketScript = preload("res://scripts/core/night_market_engine.gd")
const PatternScript = preload("res://scripts/core/pattern_blind_test_engine.gd")

const CHAPTER_IDS := ["07A", "07B", "07C", "07D", "07E", "07F", "07G", "07H"]

const CHAPTERS := {
	"07A": {
		"id": "07A",
		"title": "07A · 树屋下的木桩",
		"subtitle": "三次回来 · 折纸船、站到对岸看与自主交接班",
		"hook": "A02 / P02 / P12",
		"summary": "从歪折纸船到双面记号，再到把整班交给伙伴并只负责提问题：帽子怎么挂随时可改，不改变结局。"
	},
	"07B": {
		"id": "07B",
		"title": "07B · 没有人来的开张日",
		"subtitle": "H01–H06 · 同一双泥鞋印、两班运货与签到板分栏",
		"hook": "A22 后可选 · 工程上限 70 经验",
		"summary": "四点空席并非毁约：先查鞋印缺口与蓝粉勾，再改含混请帖、算 15:45/15:55 两班运货，最后区分「来过几回」和「有多少人」。"
	},
	"07C": {
		"id": "07C",
		"title": "07C · 地图上消失的岛",
		"subtitle": "J01–J06 · 十三站十四张纸与五格偶校验抗糊折图",
		"hook": "C22 后可选 · 不消耗工程预算",
		"summary": "星湖畔补发与星砂灯洲撞号「星七」；区分「未测」与「0」，并用五格偶校验码保证任意糊掉一列仍能唯一认出 13 座岛。"
	},
	"07D": {
		"id": "07D",
		"title": "07D · 被搬走的长凳",
		"subtitle": "T01–T06 · 合计最少 (2)、最远最少 (4) 与限 5 格 (3) 及换班反转",
		"hook": "A22 后可选 · 零新增经验",
		"summary": "「最近」原来不是同一个目标！五人位置变化后封住旧解再预测，并检验 4 号桩堆货时的双最优解 [3, 5]。"
	},
	"07E": {
		"id": "07E",
		"title": "07E · 谁把风借走了",
		"subtitle": "一根红绳过三岛 · 不擦旧图、补录溯源与借风同意范围",
		"hook": "主线表演补稿 + B22 借风夜市",
		"summary": "从花谷制动杆到矿山叠图、钟市凭单折页、星湖补录小页、画廊低窗拉绳，再到确认旧同意条只管当时那一格。"
	},
	"07F": {
		"id": "07F",
		"title": "07F · 星湖的灯该不该亮",
		"subtitle": "FL01–FL08 + 幕后拆信挑战 · 唯一 [2,3,3] 分格与信息顺序",
		"hook": "A18 后可选 · 与 SE06 共用现场",
		"summary": "八条星尾鱼三潮通行：先证 [3,3,2] 首潮直射无解，再比加罩/移灯/借板；幕后三封信证明 12 种分格里仅 [2,3,3] 必胜。"
	},
	"07G": {
		"id": "07G",
		"title": "07G · 空椅背上的两扇窗",
		"subtitle": "BZ01–BZ09 · 棋盘染色、直立框镜像与四窗/六窗反例",
		"hook": "A19 后跨三章 · 零货币门槛",
		"summary": "甲1/丁4 双圆点必无解；直立框背面是左右镜像(甲1→甲4)而非平转 180°；点线相等 6:6 的四窗与无孤格六窗仍可无解。"
	},
	"07H": {
		"id": "07H",
		"title": "07H · 花园跑到哪儿去了",
		"subtitle": "HH01–HH08 · 挡木帮停、三苗床轮作 HD01/HD05 与自主约定",
		"hook": "A06 后 · 联动 05F 花车与 04E 花圃",
		"summary": "小鹿给花园装上轮子：先用五格直槽验第四格挡木，再用三苗床轮作证明 [2,4,5] 唯一可解而挪一朵成 [2,5,4] 严格无解。"
	}
}

# 07C 标准十三座岛 5 位偶校验纠删码（与 07C 设计表逐字一致）
const ERASURE_CODEBOOK := [
	{"id": "M01", "sea": "晨曦", "name": "晨曦草甸", "bits": "00000"},
	{"id": "M02", "sea": "晨曦", "name": "星语花谷", "bits": "00011"},
	{"id": "M03", "sea": "晨曦", "name": "奇械矿山", "bits": "00101"},
	{"id": "M04", "sea": "晨曦", "name": "星湖畔", "bits": "00110"},
	{"id": "M05", "sea": "晨曦", "name": "蒲公英牧坡", "bits": "01001"},
	{"id": "S01", "sea": "四时", "name": "四时原野", "bits": "01010"},
	{"id": "S02", "sea": "四时", "name": "谷雨溪畔", "bits": "01100"},
	{"id": "S03", "sea": "四时", "name": "霜叶山丘", "bits": "01111"},
	{"id": "S04", "sea": "四时", "name": "冬雪台地", "bits": "10001"},
	{"id": "R01", "sea": "镜海", "name": "镜海词湾", "bits": "10010"},
	{"id": "R02", "sea": "镜海", "name": "珊瑚浅湾", "bits": "10100"},
	{"id": "R03", "sea": "镜海", "name": "海风礁岸", "bits": "10111"},
	{"id": "R04", "sea": "镜海", "name": "星砂灯洲", "bits": "11000"}
]

# 07B H04 两班运货物品
const H04_ITEMS := {
	"table_legs": {"name": "桌脚", "size": 4, "deadline": 15 * 60 + 50},
	"paper": {"name": "纸", "size": 2, "deadline": 16 * 60},
	"work_box": {"name": "作品箱", "size": 3, "deadline": 16 * 60},
	"bell": {"name": "开场铃", "size": 1, "deadline": 16 * 60}
}

# 07F 星尾鱼四群约束（与 FL03 逐字一致）
const FL_FISH_GROUPS := [
	{"id": "longtail", "name": "长尾群", "count": 3, "tides": [1, 2, 3], "avoids_glare": true},
	{"id": "spot", "name": "斑尾群", "count": 2, "tides": [2, 3], "avoids_glare": false},
	{"id": "round", "name": "圆尾群", "count": 2, "tides": [1, 2], "avoids_glare": false},
	{"id": "chichi", "name": "迟迟", "count": 1, "tides": [2, 3], "avoids_glare": false}
]

static func get_state(book) -> Dictionary:
	return _state(book)

static func _state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase4_depth") or not p.phase4_depth is Dictionary:
		p["phase4_depth"] = {}
	if not p.phase4_depth.has("sidelines_07") or not p.phase4_depth.sidelines_07 is Dictionary:
		p.phase4_depth["sidelines_07"] = {
			"07A": {"recipient": "", "perspective_fix": "", "handoff_rules": [], "hat_display": "hang_both", "completed_acts": []},
			"07B": {"h01_checked": [], "h02_clear": false, "h03_done": false, "h04_done": false, "h04_wind_done": false, "h05_choice": "", "h06_done": false, "project_xp_awarded": 0},
			"07C": {"j04_done": false, "j05_mode": "", "erasure_verified": false, "keep_wrong_map": true},
			"07D": {"shift1_choice": "", "shift1_pos": -1, "shift2_pos": -1, "fault_verified": false, "ending_sign": ""},
			"07E": {"scenes_done": [], "borrowed_wind_checked": false},
			"07F": {"fl02_verified": false, "fl05_choice": "", "fl07_done": false, "backstage_verified": false},
			"07G": {"bz03_choice": "", "bz04_mirror_done": false, "bz05_trap_done": false, "bz09_share": ""},
			"07H": {"hh03_stopper_done": false, "hh05_hd01_done": false, "hh07_hd05_proved": false, "hh08_ending": ""}
		}
	return p.phase4_depth["sidelines_07"]

static func get_chapter_progress(book, chap_id: String) -> Dictionary:
	var st: Dictionary = _state(book)
	var rec: Dictionary = st.get(chap_id, {})
	var done := false
	match chap_id:
		"07A":
			done = rec.get("completed_acts", []).size() >= 3
		"07B":
			done = bool(rec.get("h04_done", false)) and bool(rec.get("h06_done", false))
		"07C":
			done = bool(rec.get("j04_done", false)) and str(rec.get("j05_mode", "")) != ""
		"07D":
			done = int(rec.get("shift1_pos", -1)) >= 0 and str(rec.get("ending_sign", "")) != ""
		"07E":
			done = rec.get("scenes_done", []).size() >= 6
		"07F":
			done = str(rec.get("fl05_choice", "")) != ""
		"07G":
			done = str(rec.get("bz03_choice", "")) != "" and bool(rec.get("bz04_mirror_done", false))
		"07H":
			done = bool(rec.get("hh03_stopper_done", false)) and bool(rec.get("hh05_hd01_done", false))
	return {"id": chap_id, "done": done, "record": rec.duplicate(true)}

# ==============================================================================
# 07A · 树屋下的木桩
# ==============================================================================
static func record_07a_act1(book, recipient: String) -> Dictionary:
	if not (recipient in ["deer", "beaver", "hand_drawn", "pocket"]):
		return {"ok": false, "reason": "invalid_recipient"}
	var rec: Dictionary = _state(book)["07A"]
	rec["recipient"] = recipient
	if recipient != "pocket" and not ("act1" in rec["completed_acts"]):
		rec["completed_acts"].append("act1")
	var msg := ""
	match recipient:
		"deer": msg = "小鹿跑到花畦尽头举起带泥点的同图印章；日后回画是一朵最晚开的花。"
		"beaver": msg = "河狸停下量板，举起桥面上的同图粉笔记号；日后回画是带刻度的木桩侧影。"
		"hand_drawn": msg = "保留你的笔画副本：居民只比对同一枚印章的副本，绝不假装能识读手绘含义。"
		"pocket": msg = "伙伴用爪子压平折角，轻轻退出，没有第二次催问；木桩上留着同一张未完成的纸。"
	return {"ok": true, "recipient": recipient, "message": msg}

static func record_07a_act2(book, fix_mode: String) -> Dictionary:
	if not (fix_mode in ["both_sides", "mast_top", "same_bank", "already_double_sided"]):
		return {"ok": false, "reason": "invalid_fix"}
	var rec: Dictionary = _state(book)["07A"]
	rec["perspective_fix"] = fix_mode
	if not ("act2" in rec["completed_acts"]):
		rec["completed_acts"].append("act2")
	var msg := ""
	match fix_mode:
		"both_sides": msg = "双面盖同印：小羊笑道「这回我倒着走也认识它啦！」"
		"mast_top": msg = "移到桅杆顶：两岸可见！但换有顶船时需重验遮挡。"
		"same_bank": msg = "移到同岸码头：桥未修时先标「尚待另一侧验证」，绝不越权假装两岸已通。"
		"already_double_sided": msg = "肯定原有双面设计，在说明纸补一枚翻转符号请小羊照做。"
	return {"ok": true, "fix_mode": fix_mode, "message": msg}

static func record_07a_act3_handoff(book, handled_rules: Array, hat_display: String = "hang_both", had_unknown_item: bool = true) -> Dictionary:
	var required := ["normal_letter", "double_receipt", "no_label", "temp_lost", "unconfirmed_arrival"]
	var missing := []
	for r in required:
		if not (r in handled_rules):
			missing.append(r)
	if not (hat_display in ["give_partner", "wear_self", "hang_both"]):
		hat_display = "hang_both"
	var rec: Dictionary = _state(book)["07A"]
	rec["handoff_rules"] = handled_rules.duplicate()
	rec["hat_display"] = hat_display
	var autonomous := missing.is_empty()
	if autonomous and not ("act3" in rec["completed_acts"]):
		rec["completed_acts"].append("act3")
	# 07A 规则：有未知件留原尾句；本轮没有未知件时仅改最后一句，保留首句「我自己送到了一封。」
	var letter := "我自己送到了一封。还有一封我不知道给谁，就留着，等你回来一起想。" if had_unknown_item else "我自己送到了一封。明天我想试试，站到你那一头去看。"
	return {
		"ok": autonomous,
		"autonomous": autonomous,
		"missing_rules": missing,
		"hat_display": hat_display,
		"swappable_anytime": true,
		"letter": letter,
		"message": "五类投递与例外全部清晰交接！伙伴自主完成当班，帽子陈设可随时自由切换。" if autonomous else "已保留通过的规则，还差 %d 条例外待与伙伴讨论。" % missing.size()
	}

# ==============================================================================
# 07B · 没有人来的开张日 (H01–H06)
# ==============================================================================
static func check_07b_h01_evidence(book, clue_id: String) -> Dictionary:
	var clues := {
		"footprints": "三组泥脚印右脚都有同一处三角缺口：同一双鞋进、退、绕窗，只能写「至少一位来过」，绝不数成三人！",
		"bell": "百灵原谱写「双响，已发」：只说明请帖送出了，看不出谁签收了。",
		"signboard": "蓝粉勾与伙伴爪色一致：是伙伴练习时画的，不是来客签名！"
	}
	if not clues.has(clue_id):
		return {"ok": false, "reason": "unknown_clue"}
	var rec: Dictionary = _state(book)["07B"]
	if not (clue_id in rec["h01_checked"]):
		rec["h01_checked"].append(clue_id)
	return {"ok": true, "clue_id": clue_id, "checked_count": rec["h01_checked"].size(), "message": clues[clue_id]}

static func verify_h04_schedule(trip1_ids: Array, trip2_ids: Array, extra_wind_min: int = 0, advance_min: int = 0, relax_deadlines: bool = false) -> Dictionary:
	var seen := {}
	var sum1 := 0
	var sum2 := 0
	for id in trip1_ids:
		if not H04_ITEMS.has(id) or seen.has(id):
			return {"ok": false, "reason": "invalid_or_duplicate_item"}
		seen[id] = 1
		sum1 += int(H04_ITEMS[id].size)
	for id in trip2_ids:
		if not H04_ITEMS.has(id) or seen.has(id):
			return {"ok": false, "reason": "invalid_or_duplicate_item"}
		seen[id] = 2
		sum2 += int(H04_ITEMS[id].size)
	if seen.size() != H04_ITEMS.size():
		return {"ok": false, "reason": "missing_items"}
	if sum1 > 5 or sum2 > 5:
		return {"ok": false, "reason": "capacity_exceeded", "trip1_load": sum1, "trip2_load": sum2}

	var travel := 4 + maxi(0, extra_wind_min)
	var arr1 := (15 * 60 + 45 - maxi(0, advance_min)) + travel
	var arr2 := (15 * 60 + 55 - maxi(0, advance_min)) + travel

	var late_items := []
	for id in trip1_ids:
		var dl: int = int(H04_ITEMS[id].deadline) + (extra_wind_min if relax_deadlines else 0)
		if arr1 > dl:
			late_items.append(id)
	for id in trip2_ids:
		var dl: int = int(H04_ITEMS[id].deadline) + (extra_wind_min if relax_deadlines else 0)
		if arr2 > dl:
			late_items.append(id)

	var feasible := late_items.is_empty()
	var impossible_without_change := (extra_wind_min >= 2 and advance_min < extra_wind_min and not relax_deadlines)
	return {
		"ok": feasible,
		"trip1_load": sum1,
		"trip2_load": sum2,
		"arr1_str": "%02d:%02d" % [arr1 / 60, arr1 % 60],
		"arr2_str": "%02d:%02d" % [arr2 / 60, arr2 % 60],
		"late_items": late_items,
		"impossible_without_change": impossible_without_change,
		"message": "两班满载 5+5 且全部准时送达（%02d:%02d / %02d:%02d）！" % [arr1 / 60, arr1 % 60, arr2 / 60, arr2 % 60] if feasible else "逆风延迟（首班 %02d:%02d、次班 %02d:%02d）：不改发车时刻或时限严格无解，请提前 2 分发车或重约两项时限。" % [arr1 / 60, arr1 % 60, arr2 / 60, arr2 % 60]
	}

static func _award_07b_step_xp(book, rec: Dictionary, step_key: String, delta: int) -> int:
	var paid: Dictionary = rec.get("step_xp_paid", {})
	if bool(paid.get(step_key, false)):
		return 0
	var cur_total: int = int(rec.get("project_xp_awarded", 0))
	var grant: int = mini(delta, maxi(0, 70 - cur_total))
	if grant <= 0:
		return 0
	paid[step_key] = true
	rec["step_xp_paid"] = paid
	rec["project_xp_awarded"] = cur_total + grant
	var adv: Dictionary = book.profile().adventure
	adv["level_xp"] = int(adv.get("level_xp", 0)) + grant
	book.sync_v2_to_legacy()
	return grant

static func complete_07b_h03(book) -> Dictionary:
	var rec: Dictionary = _state(book)["07B"]
	rec["h02_clear"] = true
	rec["h03_done"] = true
	var g := _award_07b_step_xp(book, rec, "h03", 20)
	return {"ok": true, "newly_awarded": g, "project_xp_total": int(rec["project_xp_awarded"]), "message": "H03 可行布局核验完成（设计 +%d 经验，累计 %d/70）。" % [g, int(rec["project_xp_awarded"])]}

static func complete_07b_h05(book, seating_choice: String) -> Dictionary:
	if not (seating_choice in ["two_sessions", "wall_hang", "outdoor_table"]):
		return {"ok": false, "reason": "invalid_seating"}
	var rec: Dictionary = _state(book)["07B"]
	rec["h04_done"] = true
	rec["h04_wind_done"] = true
	rec["h05_choice"] = seating_choice
	var g := _award_07b_step_xp(book, rec, "h05", 30)
	return {"ok": true, "seating_choice": seating_choice, "newly_awarded": g, "project_xp_total": int(rec["project_xp_awarded"]), "message": "H05 来客实走交付完成（交付 +%d 经验，累计 %d/70）。" % [g, int(rec["project_xp_awarded"])]}

static func complete_07b_h06(book, lark_visits: int, lark_unique_people: int) -> Dictionary:
	if lark_visits != 2 or lark_unique_people != 1:
		return {
			"ok": false,
			"reason": "miscounted_signboard",
			"message": "百灵送了两轮信：「来过几回」记 2 回，「有多少人」只记 1 位！"
		}
	var rec: Dictionary = _state(book)["07B"]
	rec["h06_done"] = true
	var g := _award_07b_step_xp(book, rec, "h06", 20)
	return {"ok": true, "newly_awarded": g, "project_xp_total": int(rec["project_xp_awarded"]), "message": "H06 签到板分栏复核完成（复盘 +%d 经验，累计 %d/70）。" % [g, int(rec["project_xp_awarded"])]}

static func complete_07b_milestones(book, seating_choice: String, lark_visits: int, lark_unique_people: int) -> Dictionary:
	if not (seating_choice in ["two_sessions", "wall_hang", "outdoor_table"]):
		return {"ok": false, "reason": "invalid_seating"}
	if lark_visits != 2 or lark_unique_people != 1:
		return {
			"ok": false,
			"reason": "miscounted_signboard",
			"message": "百灵送了两轮信：「来过几回」记 2 回，「有多少人」只记 1 位！"
		}
	var g1 := int(complete_07b_h03(book).newly_awarded)
	var g2 := int(complete_07b_h05(book, seating_choice).newly_awarded)
	var g3 := int(complete_07b_h06(book, lark_visits, lark_unique_people).newly_awarded)
	var rec: Dictionary = _state(book)["07B"]
	return {
		"ok": true,
		"seating_choice": seating_choice,
		"project_xp_total": int(rec["project_xp_awarded"]),
		"newly_awarded": g1 + g2 + g3,
		"message": "07B 分步结案：H03(20)+H05(30)+H06(20) 工程经验封顶 70（回访绝不重发）。"
	}

# ==============================================================================
# 07C · 地图上消失的岛（含 5 位偶校验纠删码）
# ==============================================================================
static func verify_07c_j04_board(book, star_lake_reading: int, star_sand_status: String, photo_zero_allowed: bool) -> Dictionary:
	if star_lake_reading != 2:
		return {"ok": false, "reason": "wrong_star_lake", "message": "星湖畔原报与补发均为 2 格，两张属同一站，不是两座岛。"}
	if star_sand_status == "0" or star_sand_status == "zero":
		return {"ok": false, "reason": "conflated_unmeasured_with_zero", "message": "星砂灯洲尺套未拆封，属「已回信、本轮未测」，绝不能改写成 0！"}
	if star_sand_status != "unmeasured":
		return {"ok": false, "reason": "invalid_status"}
	var rec: Dictionary = _state(book)["07C"]
	rec["j04_done"] = true
	return {
		"ok": true,
		"stations_total": 13,
		"papers_total": 14,
		"measured_stations": 12,
		"zero_only_when_ruler_wet": photo_zero_allowed,
		"message": "双窗板成立：14 张纸来自 13 站（12 站有读数），星湖畔=已回/2 格，星砂灯洲=已回/未测（只有下水指零的照片样栏才填 0）。"
	}

static func verify_07c_j05_catalog(book, design_mode: String, masked_to_pending: bool) -> Dictionary:
	if not (design_mode in ["split_booklet", "dual_stamp", "custom_nameplate"]):
		return {"ok": false, "reason": "invalid_design_mode"}
	if not masked_to_pending:
		return {"ok": false, "reason": "polluted_verified_stations", "message": "无名且无可辨旁证的遮损样件必须收入待查袋，不能污染已核对的 13 站！"}
	var rec: Dictionary = _state(book)["07C"]
	rec["j05_mode"] = design_mode
	return {
		"ok": true,
		"design_mode": design_mode,
		"forward_count": 13,
		"reverse_count": 13,
		"masked_routed_to_pending": true,
		"message": "正序与倒序叠纸均稳定还原 13 站，遮损样件安全入待查袋！"
	}

static func hamming_distance(a: String, b: String) -> int:
	if a.length() != b.length():
		return -1
	var d := 0
	for i in a.length():
		if a[i] != b[i]:
			d += 1
	return d

static func verify_07c_erasure_code(book = null) -> Dictionary:
	var n_bits := 5
	var min_dist := 999
	for i in ERASURE_CODEBOOK.size():
		var bi: String = ERASURE_CODEBOOK[i].bits
		var ones := 0
		for ch_idx in bi.length():
			if bi[ch_idx] == "1":
				ones += 1
		if ones % 2 != 0:
			return {"ok": false, "reason": "odd_parity_row", "row": i}
		for j in range(i + 1, ERASURE_CODEBOOK.size()):
			var d := hamming_distance(bi, ERASURE_CODEBOOK[j].bits)
			if d < min_dist:
				min_dist = d

	# 验证任意遮掉 1 列（0..4）均能唯一还原全部 13 座岛
	var all_erasures_unique := true
	for col in n_bits:
		var patterns := {}
		for entry in ERASURE_CODEBOOK:
			var b: String = entry.bits
			var masked := b.substr(0, col) + "?" + b.substr(col + 1)
			if patterns.has(masked):
				all_erasures_unique = false
				break
			patterns[masked] = entry.name

	# 边界反问：若不知哪格坏了，收到 00001 与 00000 和 00011 均只差 1 格 -> 必须退回重印
	var unknown_err_sample := "00001"
	var close_matches := []
	for entry in ERASURE_CODEBOOK:
		if hamming_distance(unknown_err_sample, entry.bits) == 1:
			close_matches.append(entry.bits)

	if book != null and min_dist >= 2 and all_erasures_unique:
		_state(book)["07C"]["erasure_verified"] = true

	return {
		"ok": min_dist >= 2 and all_erasures_unique and close_matches.size() >= 2,
		"islands": ERASURE_CODEBOOK.size(),
		"four_bit_erasure_capacity": 8,
		"five_bit_min_hamming": min_dist,
		"all_single_column_erasures_unique": all_erasures_unique,
		"unknown_error_sample": unknown_err_sample,
		"ambiguous_neighbors": close_matches,
		"message": "4 格糊掉 1 列至多 8<13 种；5 格偶校验全册最小海明距 %d，任意 1 列糊掉均可唯一补回；但若不知出错位收到 00001 同时距 00000 与 00011 为 1，应退回重印！" % min_dist
	}

static func recover_07c_erased_row(masked_bits: String) -> Dictionary:
	if masked_bits.length() != 5 or masked_bits.count("?") != 1:
		return {"ok": false, "reason": "need_exact_one_erasure"}
	var ones := 0
	for i in 5:
		if masked_bits[i] == "1":
			ones += 1
	var fill := "1" if (ones % 2 == 1) else "0"
	var recovered := masked_bits.replace("?", fill)
	for entry in ERASURE_CODEBOOK:
		if entry.bits == recovered:
			return {"ok": true, "recovered_bits": recovered, "island": entry.name, "sea": entry.sea}
	return {"ok": false, "recovered_bits": recovered, "reason": "not_in_book_mark_pending"}

# ==============================================================================
# 07D · 被搬走的长凳 (T01–T06)
# ==============================================================================
static func evaluate_bench(pos: int, riders: Array, blocked_pos: int = -1) -> Dictionary:
	if pos < 0 or pos > 8 or pos == blocked_pos:
		return {"ok": false, "reason": "blocked_or_oob"}
	var total := 0
	var max_d := 0
	for r in riders:
		var d: int = absi(int(r) - pos)
		total += d
		if d > max_d:
			max_d = d
	return {"ok": true, "pos": pos, "total_steps": total, "max_steps": max_d}

static func solve_bench_table(riders: Array, blocked_pos: int = -1) -> Dictionary:
	var table := []
	var best_sum := 9999
	var best_sum_pos := []
	var best_max := 9999
	var best_max_pos := []
	var best_c5_sum := 9999
	var best_c5_pos := []
	var can_max_3 := false
	for p in range(0, 9):
		if p == blocked_pos:
			continue
		var ev := evaluate_bench(p, riders, blocked_pos)
		table.append(ev)
		var s: int = ev.total_steps
		var m: int = ev.max_steps
		if s < best_sum:
			best_sum = s
			best_sum_pos = [p]
		elif s == best_sum:
			best_sum_pos.append(p)
		if m < best_max:
			best_max = m
			best_max_pos = [p]
		elif m == best_max:
			best_max_pos.append(p)
		if m <= 5:
			if s < best_c5_sum:
				best_c5_sum = s
				best_c5_pos = [p]
			elif s == best_c5_sum:
				best_c5_pos.append(p)
		if m <= 3:
			can_max_3 = true
	return {
		"table": table,
		"min_total": best_sum,
		"min_total_pos": best_sum_pos,
		"min_max": best_max,
		"min_max_pos": best_max_pos,
		"min_total_under_max5": best_c5_sum,
		"min_total_under_max5_pos": best_c5_pos,
		"can_all_under_3": can_max_3
	}

static func record_07d_decision(book, shift1_choice: String, shift1_pos: int, shift2_pos: int, ending_sign: String) -> Dictionary:
	if not (ending_sign in ["fixed_sign", "dual_shift_sign", "five_clip_rope"]):
		return {"ok": false, "reason": "invalid_sign"}
	var s1 := evaluate_bench(shift1_pos, [0, 2, 2, 2, 8])
	var s2 := evaluate_bench(shift2_pos, [0, 8, 8, 8, 8])
	if not s1.ok or not s2.ok:
		return {"ok": false, "reason": "invalid_pos"}
	var fault := solve_bench_table([0, 8, 8, 8, 8], 4)
	var rec: Dictionary = _state(book)["07D"]
	rec["shift1_choice"] = shift1_choice
	rec["shift1_pos"] = shift1_pos
	rec["shift2_pos"] = shift2_pos
	rec["fault_verified"] = true
	rec["ending_sign"] = ending_sign
	return {
		"ok": true,
		"shift1": s1,
		"shift2": s2,
		"fault_min_max_pos": fault.min_max_pos,
		"ending_sign": ending_sign,
		"xp_added": 0,
		"message": "第一班桩 %d（合 %d / 最远 %d），换班后桩 %d（合 %d / 最远 %d）；4 号桩堆货时最远最小退至 %s。" % [
			shift1_pos, s1.total_steps, s1.max_steps, shift2_pos, s2.total_steps, s2.max_steps, str(fault.min_max_pos)
		]
	}

# ==============================================================================
# 07E · 谁把风借走了（六场红绳 + B22 借风夜市同意范围）
# ==============================================================================
static func record_07e_scene(book, scene_id: String, choice: String) -> Dictionary:
	var valid := {
		"A08": "先松制动并在同风下只换一片对照，用红绳套在制动杆起点！",
		"A14_15": "另铺新纸保留旧图，用活结把两张图拴在一起，不擦掉旧凹痕！",
		"B11_14": "折出编号与流向并护住小羊名字，核实 24 篮只入库一次，由百灵亲自更正！",
		"B21": "请猫头鹰老师到最后一排听尾音，再结合四站失联演练，道歉不替代演练。",
		"C10": "先框出有依据三栏 (2+0+4=6)，再核对灯笼鱼同轮补录小页 (+3=9)，保留原空格，不照搬给 J04。",
		"C21_22": "把红绳挂低半掌，让海星自己亲手拉绳点亮签名灯，绳尾分出两股。"
	}
	if not valid.has(scene_id):
		return {"ok": false, "reason": "unknown_scene"}
	var rec: Dictionary = _state(book)["07E"]
	if not (scene_id in rec["scenes_done"]):
		rec["scenes_done"].append(scene_id)
	return {"ok": true, "scene_id": scene_id, "choice": choice, "done_count": rec["scenes_done"].size(), "message": valid[scene_id]}

static func verify_07e_borrowed_wind(book, old_slot_consent: bool, auto_authorize_whole_shift: bool, resolution: String) -> Dictionary:
	if auto_authorize_whole_shift:
		return {
			"ok": false,
			"reason": "overbroad_consent",
			"message": "百灵当时在跟拍子点头，且吞风匣旧同意条只管当时那一格，绝不自动授权今晚整班！"
		}
	if not (resolution in ["hand_crank", "reserve_wind_slot", "renegotiate"]):
		return {"ok": false, "reason": "invalid_resolution"}
	_state(book)["07E"]["borrowed_wind_checked"] = true
	var res_labels := {"hand_crank": "临时手摇", "reserve_wind_slot": "预留风位", "renegotiate": "重新议价"}
	return {
		"ok": true,
		"old_slot_consent": old_slot_consent,
		"resolution": resolution,
		"message": "已分清旧同意条的适用边界，通过「%s」完成今夜借风协商。" % str(res_labels.get(resolution, resolution))
	}

# ==============================================================================
# 07F · 星湖的灯该不该亮（FL01–08 + 幕后三封信 [2,3,3] 唯一解证明）
# ==============================================================================
static func verify_07f_fl02_control(book, pair_a: String, pair_b: String) -> Dictionary:
	var p := [pair_a, pair_b]
	p.sort()
	var key := "%s_%s" % [p[0], p[1]]
	if key == "A_D":
		return {
			"ok": false,
			"reason": "confounded_variables",
			"message": "甲与丁同时改了「声音」和「灯罩朝向」两个条件，不足以分辨！请选甲乙或丙丁。"
		}
	if key == "A_B" or key == "C_D":
		_state(book)["07F"]["fl02_verified"] = true
		return {
			"ok": true,
			"isolated": "water_glare",
			"message": "单变量对照成立（%s）：声音不变、仅转灯罩避开水面直射，长尾群即顺利过线！" % key
		}
	if key == "A_C" or key == "B_D":
		return {
			"ok": true,
			"isolated": "sound_no_effect",
			"message": "对照（%s）核实了本次模型里歌声本身没有吓退长尾群，再比甲乙即可确认直射光影响。" % key
		}
	return {"ok": false, "reason": "invalid_pair"}

static func solve_fl05_tides(caps: Array, lit_tide: int) -> Array:
	# 精确枚举四群在三潮 (1,2,3) 的全部合法安排（caps 长度 3，lit_tide=0 表示无直射）
	var solutions := []
	if caps.size() != 3:
		return solutions
	var g0: Dictionary = FL_FISH_GROUPS[0] # longtail (3)
	var g1: Dictionary = FL_FISH_GROUPS[1] # spot (2)
	var g2: Dictionary = FL_FISH_GROUPS[2] # round (2)
	var g3: Dictionary = FL_FISH_GROUPS[3] # chichi (1)
	for t0 in g0.tides:
		if g0.avoids_glare and t0 == lit_tide:
			continue
		for t1 in g1.tides:
			for t2 in g2.tides:
				for t3 in g3.tides:
					var used := [0, 0, 0]
					used[t0 - 1] += int(g0.count)
					used[t1 - 1] += int(g1.count)
					used[t2 - 1] += int(g2.count)
					used[t3 - 1] += int(g3.count)
					if used[0] <= int(caps[0]) and used[1] <= int(caps[1]) and used[2] <= int(caps[2]):
						solutions.append({
							"longtail": t0,
							"spot": t1,
							"round": t2,
							"chichi": t3
						})
	return solutions

static func solve_07f_backstage_envelopes(book = null) -> Dictionary:
	# 枚举全部满足 1<=ci<=4 且 c1+c2+c3=8 的有序三分格（严格 12 种）
	var all_partitions := []
	var winning_partitions := []
	var winning_plans := {}
	for c1 in range(1, 5):
		for c2 in range(1, 5):
			var c3 := 8 - c1 - c2
			if c3 < 1 or c3 > 4:
				continue
			var part := [c1, c2, c3]
			all_partitions.append(part)
			var ok_all := true
			var per_lit := {}
			for lit in [1, 2, 3]:
				var sols := solve_fl05_tides(part, lit)
				if sols.is_empty():
					ok_all = false
					break
				per_lit[lit] = sols
			if ok_all:
				winning_partitions.append(part)
				winning_plans[str(part)] = per_lit

	# 若连鱼群时刻也要在拆信前写死：对手总可直接令长尾所在潮直射 -> 必然 0 个必胜方案！
	var fixed_fish_survives := 0

	if book != null and winning_partitions.size() == 1 and winning_partitions[0] == [2, 3, 3]:
		_state(book)["07F"]["backstage_verified"] = true

	return {
		"ok": all_partitions.size() == 12 and winning_partitions.size() == 1 and winning_partitions[0] == [2, 3, 3],
		"total_partitions": all_partitions.size(),
		"winning_partitions": winning_partitions,
		"winning_plans": winning_plans,
		"fixed_fish_before_open_wins": fixed_fish_survives,
		"message": "12 种合法三分格里仅 [2, 3, 3] 能扛住三封信任意亮灯！若提前写死鱼卡顺序则对手必选长尾所在潮直射（0 胜）：板可以先装，先等灯号，再挂鱼卡。"
	}

static func record_07f_fl05_choice(book, choice: String) -> Dictionary:
	if not (choice in ["shroud", "move_lamp", "borrow_plank", "prove_infeasible"]):
		return {"ok": false, "reason": "invalid_choice"}
	var rec: Dictionary = _state(book)["07F"]
	rec["fl05_choice"] = choice
	var sols_count := 0
	match choice:
		"prove_infeasible": sols_count = solve_fl05_tides([3, 3, 2], 1).size()
		"shroud": sols_count = solve_fl05_tides([3, 3, 2], 0).size()
		"move_lamp": sols_count = solve_fl05_tides([3, 3, 2], 2).size()
		"borrow_plank": sols_count = solve_fl05_tides([2, 3, 3], 1).size()
	return {"ok": true, "choice": choice, "solution_count": sols_count}

static func complete_07f_fl07(book, brief_id: String, resolution: String) -> Dictionary:
	# FL07 次日变动：甲 [3,2,3]（首潮无直射可解，首潮直射仍需重谈灯）；乙 [3,2,2] 总量 7<8 严格无解！
	var rec: Dictionary = _state(book)["07F"]
	if brief_id == "brief_a":
		var sols := solve_fl05_tides([3, 2, 3], 0 if resolution == "no_glare_t1" else 1)
		if sols.is_empty():
			return {"ok": false, "reason": "brief_a_still_glared", "message": "简报甲 [3,2,3] 若首潮仍直射水面，首潮至多过 2 条仍需重谈灯光！"}
		rec["fl07_done"] = true
		rec["fl07_brief"] = "brief_a"
		return {"ok": true, "solutions": sols.size(), "message": "FL07 简报甲 [3,2,3]（首潮无直射）通过：长尾首潮、圆尾次潮、斑尾+迟迟末潮！"}
	if brief_id == "brief_b":
		if resolution != "hold_or_4th_tide":
			return {"ok": false, "reason": "brief_b_only_7_slots", "message": "简报乙 [3,2,2] 总容量仅 7 < 8 条鱼，无论哪潮亮灯都装不下，只能暂不开闸或单列批准第四潮！"}
		rec["fl07_done"] = true
		rec["fl07_brief"] = "brief_b"
		return {"ok": true, "solutions": 0, "message": "FL07 简报乙 [3,2,2] 证毕少 1 格无解，已提交暂不开闸说明（额外通行单列第四潮，绝不算入原三潮解）。"}
	return {"ok": false, "reason": "unknown_brief"}

# ==============================================================================
# 07G · 空椅背上的两扇窗 (BZ01–BZ09)
# ==============================================================================
static func transform_07g_coord(r: int, c: int, action: String) -> Vector2i:
	# 07G BZ04：直立透明框站到背面看（头顶朝上）= 左右镜像 (r, 3-c)；平放转半圈 = 180° 旋转 (3-r, 3-c)
	if action == "back_mirror":
		return Vector2i(r, 3 - c)
	if action == "flat_rotate_180":
		return Vector2i(3 - r, 3 - c)
	return Vector2i(r, c)

static func verify_07g_puzzles(book, bz03_choice: String, bz09_share: String = "try_only") -> Dictionary:
	if not (bz03_choice in ["lead_line", "hinged_flap", "keep_original"]):
		return {"ok": false, "reason": "invalid_bz03"}
	# BZ02: 甲1(0) & 丁4(15) -> 6 dots vs 8 dashes -> 0 solutions
	var bz02_w := [PatternScript.cell_index(0, 0), PatternScript.cell_index(3, 3)]
	var bz02 := PatternScript.solve_all_tilings(bz02_w)
	# BZ03 lead_line: 甲1(0) & 丁3(14) -> solvable!
	var bz03_w := [PatternScript.cell_index(0, 0), PatternScript.cell_index(3, 2)]
	var bz03_lead := PatternScript.solve_all_tilings(bz03_w)
	# BZ04: back_mirror(0,0)=(0,3)[甲4], back_mirror(3,2)=(3,1)[丁2], flat_rotate_180(0,0)=(3,3)[丁4]
	var mirror_a1 := transform_07g_coord(0, 0, "back_mirror")
	var mirror_d3 := transform_07g_coord(3, 2, "back_mirror")
	var rot_a1 := transform_07g_coord(0, 0, "flat_rotate_180")
	# BZ05: 四窗 甲2(0,1), 乙1(1,0), 乙2(1,1), 丙3(2,2) -> 6:6 平衡却孤立甲1(0,0) -> 0 解！
	var bz05_w := [
		PatternScript.cell_index(0, 1), PatternScript.cell_index(1, 0),
		PatternScript.cell_index(1, 1), PatternScript.cell_index(2, 2)
	]
	var bz05 := PatternScript.solve_all_tilings(bz05_w)
	var bz05_diag := PatternScript.diagnose_impossibility(bz05_w)
	# BZ06 修复：只把丙3(2,2) 移到甲1(0,0) -> 窗为 甲1, 甲2, 乙1, 乙2 -> 可铺满！
	var bz06_fix_w := [
		PatternScript.cell_index(0, 0), PatternScript.cell_index(0, 1),
		PatternScript.cell_index(1, 0), PatternScript.cell_index(1, 1)
	]
	var bz06_fixed := PatternScript.solve_all_tilings(bz06_fix_w)
	# BZ06 拔高六窗无孤格反例：甲1(0,0), 甲2(0,1), 甲4(0,3), 乙2(1,1), 丙4(2,3), 丁2(3,1) -> 5:5 且每格有邻却 0 解！
	var bz06_six_w := [
		PatternScript.cell_index(0, 0), PatternScript.cell_index(0, 1), PatternScript.cell_index(0, 3),
		PatternScript.cell_index(1, 1), PatternScript.cell_index(2, 3), PatternScript.cell_index(3, 1)
	]
	var bz06_six := PatternScript.solve_all_tilings(bz06_six_w)
	var bz06_six_diag := PatternScript.diagnose_impossibility(bz06_six_w)

	var ok := (
		int(bz02.count) == 0
		and int(bz03_lead.count) > 0
		and mirror_a1 == Vector2i(0, 3)
		and mirror_d3 == Vector2i(3, 1)
		and rot_a1 == Vector2i(3, 3)
		and int(bz05.count) == 0 and int(bz05_diag.even_count) == int(bz05_diag.odd_count) and str(bz05_diag.cause) == "isolated_cell"
		and int(bz06_fixed.count) > 0
		and int(bz06_six.count) == 0 and str(bz06_six_diag.cause) != "isolated_cell"
	)
	if ok and book != null:
		var rec: Dictionary = _state(book)["07G"]
		rec["bz03_choice"] = bz03_choice
		rec["bz04_mirror_done"] = true
		rec["bz05_trap_done"] = true
		rec["bz09_share"] = bz09_share
	return {
		"ok": ok,
		"bz02_solutions": int(bz02.count),
		"bz03_lead_solutions": int(bz03_lead.count),
		"mirror_a1": mirror_a1,
		"mirror_d3": mirror_d3,
		"flat_rot_a1": rot_a1,
		"bz05_balanced_unsolvable": int(bz05.count) == 0 and int(bz05_diag.even_count) == int(bz05_diag.odd_count),
		"bz06_fixed_solutions": int(bz06_fixed.count),
		"bz06_six_window_unsolvable": int(bz06_six.count) == 0,
		"message": "07G 全组几何核验通过：对角双窗 0 解、背面镜像甲1→甲4/丁3→丁2、点线 6:6 四窗仍孤立甲1、六窗无孤格亦 0 解！"
	}

# ==============================================================================
# 07H · 花园跑到哪儿去了 (HH01–HH08)
# ==============================================================================
static func simulate_hh03_stopper(block_col: int) -> Dictionary:
	# 5 格直槽（1..5），车从第 1 格向右吹，小铃在第 3 格；挡木占 block_col（0 表示拿走挡木）
	var stop_col := 5
	if block_col >= 2 and block_col <= 5:
		stop_col = block_col - 1
	var rings_bell := (stop_col == 3 and block_col != 3)
	var msg := ""
	if block_col == 0:
		msg = "拿走挡木后车一口气滑到第 5 格，直接冲过小铃！"
	elif block_col == 3:
		msg = "挡木占住第 3 格，车停在第 2 格，压不到小铃。"
	elif block_col == 4:
		msg = "挡木插在第 4 格：车正好稳稳停在第 3 格压响小铃！它既是拦车的，也是帮车停的。"
	else:
		msg = "挡木插在第 %d 格，车停在第 %d 格。" % [block_col, stop_col]
	return {"ok": rings_bell, "block_col": block_col, "stop_col": stop_col, "rings_bell": rings_bell, "message": msg}

static func record_07h_progress(book, block_col: int, ending_choice: String) -> Dictionary:
	var stop_res := simulate_hh03_stopper(block_col)
	var hd01_sols := NightMarketScript.enumerate_garden_solutions([2, 4, 5], [4, 4, 4], true)
	var hd05_sols := NightMarketScript.enumerate_garden_solutions([2, 5, 4], [4, 4, 4], true)
	if not (ending_choice in ["window_mat", "bell_soft_cover", "flip_stop_sign", "treehouse_tray"]):
		ending_choice = "window_mat"
	var ok: bool = bool(stop_res.rings_bell) and hd01_sols.size() == 1 and hd05_sols.size() == 0
	if ok and book != null:
		var rec: Dictionary = _state(book)["07H"]
		rec["hh03_stopper_done"] = true
		rec["hh05_hd01_done"] = true
		rec["hh07_hd05_proved"] = true
		rec["hh08_ending"] = ending_choice
	return {
		"ok": ok,
		"stopper": stop_res,
		"hd01_solutions": hd01_sols.size(),
		"hd05_solutions": hd05_sols.size(),
		"ending_choice": ending_choice,
		"message": "07H 验证完成：第 4 格挡木稳停第 3 格小铃；HD01 [2,4,5] 唯一可解，挪一朵成 HD05 [2,5,4] 严格 0 解！"
	}
