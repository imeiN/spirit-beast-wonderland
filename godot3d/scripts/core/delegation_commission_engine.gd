extends RefCounted
class_name DelegationCommissionEngine
# 04D 小镇代班与居民提案 + 05D 动态委托生成与去重引擎：
# - 6 处镇民工位，三态透明班规（wait_for_me / as_usual / agreed_exception）
# - 铁律：居民代班绝不扣库存/橡果/筹码、绝不代签、绝不自动刷学科证据或经验，遇未约变化自动停在可恢复处并留证物
# - 12 张动态委托底稿（DY01–DY12）含结构指纹防换皮去重、DY02 分组容量找漏反例校验，严格限制 1 主目标 + 2 可忽略邀请。

const STATIONS := {
	"meadow": {"id": "meadow", "name": "晨曦草甸 · 引水工位", "npc": "小鹿与河狸", "default_rule": "巡查主渠/轮灌末畦，标杆松动立即停水复位"},
	"valley": {"id": "valley", "name": "花谷风车 · 风带工位", "npc": "百灵", "default_rule": "照图开合挡片；换站位留双面影像等确认"},
	"starlake": {"id": "starlake", "name": "星湖浮台 · 挡光演练", "npc": "小蛙与帮手", "default_rule": "核对潮位/时段/灯号三栏一致，换罩遇直射立即挂待核牌"},
	"bellmarket": {"id": "bellmarket", "name": "钟市夜市 · 取件柜代班", "npc": "帮厨与街坊", "default_rule": "按已确认两柜验收，单柜检修启用已约移动摊"},
	"bookhouse": {"id": "bookhouse", "name": "镜海书屋 · 邮局分拣", "npc": "值班员与邮差", "default_rule": "按双印图分拣熟悉来信，新旧站同名入待查格"},
	"cloudtown": {"id": "cloudtown", "name": "云上街区 · 巡灯总台", "npc": "南枝", "default_rule": "按清单核对低窗视线，不可见灯不自动标可用"}
}

const STATION_IDS := ["meadow", "valley", "starlake", "bellmarket", "bookhouse", "cloudtown"]

const POLICIES := {
	"wait_for_me": "每次等我（仅桌面摆影不擅动）",
	"as_usual": "照旧办（三栏全一致才按原图走）",
	"agreed_exception": "约好例外（仅在许可的一类变化内复测）"
}

const COMMISSIONS := [
	{"id": "DY01", "station": "starlake", "title": "DY01 星湖 · 换灯罩", "fingerprint": "single_var_shield_angle", "object": "灯罩角度", "goal": "单变量对照消除水面亮斑", "constraints": "固定曲目亮度高度只换罩口", "evidence": "两处视角对照图", "change_source": "新灯罩短一格", "answer_space": "台上可读且低处无直射", "preset_exception": false},
	{"id": "DY02", "station": "starlake", "title": "DY02 星湖 · 少一个位置", "fingerprint": "group_slot_capacity_conflict", "object": "8条星鱼与3潮槽位", "goal": "证明 3+3+1=7 装不下 8 且识别 4,3,1 局部冲突", "constraints": "四群不可拆、首潮最多容长尾 3 条", "evidence": "指出总量缺口或 4,3,1 反例", "change_source": "末潮少一格变 3,3,1", "answer_space": "3,4,1 或 3,3,2 可行，4,3,1 仍不可行", "preset_exception": false},
	{"id": "DY03", "station": "starlake", "title": "DY03 星湖 · 改开灯时刻", "fingerprint": "schedule_interval_avoid_glare", "object": "四群节目单", "goal": "避开第二潮直射重排 2,3,3", "constraints": "四张卡不可拆按早晚限制", "evidence": "圆尾一/斑尾迟迟二/长尾三", "change_source": "新节目第二潮直射", "answer_space": "满足避光与早晚约束的排表", "preset_exception": false},
	{"id": "DY04", "station": "valley", "title": "DY04 花谷 · 两个指挥", "fingerprint": "unambiguous_pause_vs_stop", "object": "停演手势牌", "goal": "区分「暂缓」与「收场」两类指令", "constraints": "静音无声下幕后独立读懂", "evidence": "双指令提示条", "change_source": "单手势引发误收场", "answer_space": "静音可区分两动作", "preset_exception": false},
	{"id": "DY05", "station": "valley", "title": "DY05 花谷 · 布带反向", "fingerprint": "frame_reference_fixed_stake", "object": "双面风带", "goal": "固定参照桩消除正背面左右颠倒", "constraints": "两侧观察指向同一地标", "evidence": "双面实走核验", "change_source": "背面左右箭头反置", "answer_space": "固定地标或双面校正箭头", "preset_exception": true},
	{"id": "DY06", "station": "valley", "title": "DY06 花谷 · 共用后台", "fingerprint": "timeline_handover_gap_4", "object": "排练时间带", "goal": "证明 2+1+换台1=4 格 > 3 格可用", "constraints": "不可重叠且须留交接 1 格", "evidence": "摆纸带指出 1 格缺口", "change_source": "两段排练共用单台", "answer_space": "借 1 格或启用独立副台", "preset_exception": false},
	{"id": "DY07", "station": "bellmarket", "title": "DY07 钟市 · 双号", "fingerprint": "composite_key_origin_plus_num", "object": "两端取件票", "goal": "以「来源+号」区分两端同号并保留补发原单", "constraints": "不删原件，三张纸可追溯", "evidence": "按复合键拆成两有效人次", "change_source": "移动摊合流双端同号", "answer_space": "来源+号唯一对应", "preset_exception": false},
	{"id": "DY08", "station": "bellmarket", "title": "DY08 钟市 · 雨棚换边", "fingerprint": "radius_1_coverage_shift", "object": "6站街道覆盖", "goal": "柜 4 仅覆 3,4,5；0,1,2 未经同意必标待接", "constraints": "服务半径至多 1 格不虚报", "evidence": "覆盖表与另一端确认条", "change_source": "固定雨棚左换右", "answer_space": "3,4,5 覆盖，0,1,2 待接", "preset_exception": false},
	{"id": "DY09", "station": "bellmarket", "title": "DY09 钟市 · 提前取货", "fingerprint": "time_boundary_no_early_pickup", "object": "英文取货小票", "goal": "核实 4 点起取且截止未知，拒绝自动放行 3 点提前取", "constraints": "须经本人确认才可改约", "evidence": "指出允许起始时刻并拟改约条", "change_source": "客人 3 时提前到访", "answer_space": "4 点起取+待确认改约", "preset_exception": false},
	{"id": "DY10", "station": "meadow", "title": "DY10 草甸 · 两把量尺", "fingerprint": "nonzero_ruler_span_unit", "object": "旧尺(2-7)与新尺(0-5)", "goal": "先核单位再比跨度，确认同为 5 格", "constraints": "单位不明须先补参照", "evidence": "同段样条对比记录", "change_source": "两尺零点不同", "answer_space": "同单位均 5 格", "preset_exception": true},
	{"id": "DY11", "station": "meadow", "title": "DY11 草甸 · 顺序改变", "fingerprint": "order_invariant_bucket_sum", "object": "三盆(1,2,3杯)与6杯试桶", "goal": "按盆纹而非死记位置配水，证明换序不改总量", "constraints": "总水量守恒 6 杯", "evidence": "按盆纹配平实试一轮", "change_source": "两盆交换摆放位置", "answer_space": "各自到线总量 6 杯", "preset_exception": false},
	{"id": "DY12", "station": "meadow", "title": "DY12 草甸 · 多出一杯", "fingerprint": "conservation_audit_no_guess", "object": "进8杯 vs 记5+2+2=9杯", "goal": "指出 9≠8 守恒矛盾且拒绝随意减一，要求复测", "constraints": "单凭该表不可妄断哪项错", "evidence": "标注矛盾并选口补测", "change_source": "记录总和比进水多 1 杯", "answer_space": "拒绝瞎改并补测核实", "preset_exception": false}
]

const STATION_AGREED_EXCEPTIONS := {
	"valley": ["backside_stake"],
	"meadow": ["ruler_span_check"]
}

static func _ensure_lw(book) -> Dictionary:
	var prof: Dictionary = book.profile()
	if not prof.has("living_world") or not (prof.living_world is Dictionary):
		prof["living_world"] = {}
	return prof.living_world

static func get_delegation_state(book) -> Dictionary:
	var lw: Dictionary = _ensure_lw(book)
	if not lw.has("delegation"):
		lw["delegation"] = {"stations": {}, "shift_log": [], "pending_proposals": [], "completed_trials": {}}
	if not lw["delegation"].has("completed_trials"):
		lw["delegation"]["completed_trials"] = {}
	return lw["delegation"]

static func get_commission_state(book) -> Dictionary:
	var lw: Dictionary = _ensure_lw(book)
	if not lw.has("commissions"):
		lw["commissions"] = {"completed_ids": {}, "active_id": "", "seen_fingerprints": []}
	return lw["commissions"]

static func record_station_trial(book, station_id: String) -> bool:
	if not STATIONS.has(station_id):
		return false
	var st: Dictionary = get_delegation_state(book)
	st.completed_trials[station_id] = true
	return true

static func has_completed_station_work(book, station_id: String) -> bool:
	if not STATIONS.has(station_id):
		return false
	var st: Dictionary = get_delegation_state(book)
	if bool(st.completed_trials.get(station_id, false)):
		return true
	var lw: Dictionary = _ensure_lw(book)
	if station_id == "bookhouse" and not lw.get("post_office", {}).get("completed_orders", {}).is_empty():
		return true
	if station_id == "bellmarket" and not lw.get("night_market", {}).get("completed_orders", {}).is_empty():
		return true
	if station_id == "meadow" and not lw.get("garden_shifts", {}).get("completed_orders", {}).is_empty():
		return true
	var done_comms: Dictionary = get_commission_state(book).get("completed_ids", {})
	for c in COMMISSIONS:
		if str(c.station) == station_id and done_comms.has(str(c.id)):
			return true
	return false

static func get_station_policy(book, station_id: String) -> String:
	var st: Dictionary = get_delegation_state(book)
	var rec: Dictionary = st.stations.get(station_id, {})
	return str(rec.get("policy", "wait_for_me"))

static func set_station_policy(book, station_id: String, policy: String) -> Dictionary:
	if not STATIONS.has(station_id) or not POLICIES.has(policy):
		return {"ok": false}
	var st: Dictionary = get_delegation_state(book)
	if not st.stations.has(station_id):
		st.stations[station_id] = {"policy": policy, "version": 1, "shift_count": 0}
	else:
		st.stations[station_id]["policy"] = policy
	return {"ok": true, "station_id": station_id, "policy": policy}

# 04D 推进单次安全代班（不扣库存、不发学科证据、遇未约例外自动停在可恢复位留证物！）
static func run_single_shift(book, station_id: String, change_kind: String = "none") -> Dictionary:
	if not STATIONS.has(station_id):
		return {"ok": false}
	var st: Dictionary = get_delegation_state(book)
	if not st.stations.has(station_id):
		st.stations[station_id] = {"policy": "wait_for_me", "version": 1, "shift_count": 0}
	var rec: Dictionary = st.stations[station_id]
	var pol: String = str(rec.get("policy", "wait_for_me"))

	var outcome := "rehearsed_waiting"
	var resident_handled := false
	var evidence_note := ""
	var needs_player := false

	if pol == "wait_for_me":
		outcome = "paused_for_player"
		evidence_note = "居民仅在桌面摆好影子模型，等你回来亲手启动。"
		needs_player = (change_kind != "none")
	elif not has_completed_station_work(book, station_id):
		outcome = "needs_prior_trial"
		resident_handled = false
		needs_player = true
		evidence_note = "该工位尚未由你亲手跑通首班演练，居民只摆模型、绝不替你首跑（请先点「亲手跑通首班演练」）。"
	elif change_kind == "none":
		outcome = "ran_as_usual"
		resident_handled = true
		rec.shift_count = int(rec.get("shift_count", 0)) + 1
		evidence_note = "条件完全一致，居民照旧完成本班并留下一枚小脚印（不自动扣物资或刷经验）。"
	elif pol == "agreed_exception" and (change_kind in STATION_AGREED_EXCEPTIONS.get(station_id, [])):
		outcome = "handled_agreed_exception"
		resident_handled = true
		rec.shift_count = int(rec.get("shift_count", 0)) + 1
		evidence_note = "属于本工位事先约好的例外，居民复测通过并保留前后两幅证物供你回看！"
	else:
		outcome = "stopped_with_evidence"
		resident_handled = false
		needs_player = true
		evidence_note = "遇到未授权变化【%s】，居民立刻停在可恢复位并挂出待核牌，绝不擅自扣物资或改约。" % change_kind

	var entry := {
		"station_id": station_id,
		"policy": pol,
		"change_kind": change_kind,
		"outcome": outcome,
		"resident_handled": resident_handled,
		"needs_player": needs_player,
		"evidence_note": evidence_note,
		"resources_deducted": 0,
		"mastery_forged": false
	}
	st.shift_log.append(entry)
	if st.shift_log.size() > 24:
		st.shift_log = st.shift_log.slice(st.shift_log.size() - 24)
	return entry

# 05D DY02 分组容量反例核心检验：
# 4 群星鱼（长尾3 + 圆尾2 + 斑尾2 + 迟迟1 = 8 条），首潮仅容长尾 3 条，圆尾不可拆！
# - [3,3,1]：总量 7 < 8 必无解
# - [4,3,1]：虽总和 8，但首潮最多放 3（长尾），圆尾(2)不可拆放不进剩余 1 格 -> 实际最多放 7 条，仍无解！
# - [3,4,1] 与 [3,3,2]：均可完整放下 8 条！
static func evaluate_dy02_fish_tides(tide_caps: Array) -> Dictionary:
	if tide_caps.size() != 3:
		return {"feasible": false, "max_fish": 0, "reason": "bad_tides"}
	var c0: int = int(tide_caps[0])
	var c1: int = int(tide_caps[1])
	var c2: int = int(tide_caps[2])
	var total_cap: int = c0 + c1 + c2
	if total_cap < 8:
		return {"feasible": false, "total_cap": total_cap, "max_fish": total_cap, "reason": "total_shortage_7_lt_8"}
	# 首潮只允许长尾(3)先过（无法拆开圆尾2来填多余的1格），故首潮有效承载 min(c0, 3)；
	# 剩余 5 条（圆尾2+斑尾2+迟迟1）须分配到第二、三潮（不可拆）
	var rem_groups := [2, 2, 1]
	var can_fit_rem := false
	for mask in 8:
		var load1: int = 0
		var load2: int = 0
		for gi in 3:
			if ((mask >> gi) & 1) == 0:
				load1 += int(rem_groups[gi])
			else:
				load2 += int(rem_groups[gi])
		if load1 <= c1 and load2 <= c2:
			can_fit_rem = true
			break
	var first_ok: bool = c0 >= 3
	var feasible: bool = first_ok and can_fit_rem
	var max_fish: int = 8 if feasible else mini(7, mini(c0, 3) + c1 + c2)
	return {
		"feasible": feasible,
		"total_cap": total_cap,
		"max_fish": max_fish,
		"reason": "feasible" if feasible else "group_slot_local_conflict"
	}

# 05D 动态委托筛选与防换皮去重（最多返回 1 主目标 + 2 可忽略邀请；散步模式全部静默收起！）
static func recommend_commissions(book, stroll_mode: bool = false) -> Dictionary:
	if stroll_mode:
		return {"primary": {}, "optional": [], "silenced_for_stroll": true}
	var cst: Dictionary = get_commission_state(book)
	var seen_fp: Array = cst.get("seen_fingerprints", [])
	var done: Dictionary = cst.get("completed_ids", {})
	var candidates: Array = []
	for c in COMMISSIONS:
		var cid: String = str(c.id)
		var fp: String = str(c.fingerprint)
		if done.has(cid):
			continue
		if fp in seen_fp:
			continue
		# 检查是否已在约好例外中由居民代办完毕
		var pol: String = get_station_policy(book, str(c.station))
		if pol == "agreed_exception" and bool(c.get("preset_exception", false)):
			continue
		candidates.append(c)
	var primary: Dictionary = candidates[0] if not candidates.is_empty() else {}
	var optional: Array = candidates.slice(1, 3) if candidates.size() > 1 else []
	return {
		"primary": primary,
		"optional": optional,
		"silenced_for_stroll": false,
		"remaining_unique": candidates.size()
	}

# 审阅换皮候选：若两候选结构指纹一致，拒绝认定为陌生迁移！
static func is_reskin_duplicate(cand_a: Dictionary, cand_b: Dictionary) -> bool:
	return str(cand_a.get("fingerprint", "")) != "" and str(cand_a.get("fingerprint", "")) == str(cand_b.get("fingerprint", ""))

static func complete_commission(book, commission_id: String, responsibility: String = "try") -> Dictionary:
	var found: Dictionary = {}
	for c in COMMISSIONS:
		if str(c.id) == commission_id:
			found = c
			break
	if found.is_empty():
		return {"ok": false}
	var cst: Dictionary = get_commission_state(book)
	var fp: String = str(found.fingerprint)
	cst.completed_ids[commission_id] = {"responsibility": responsibility, "fingerprint": fp}
	var fps: Array = cst.get("seen_fingerprints", [])
	if not (fp in fps):
		fps.append(fp)
		cst.seen_fingerprints = fps
	return {"ok": true, "commission_id": commission_id, "responsibility": responsibility, "completed_count": cst.completed_ids.size()}
