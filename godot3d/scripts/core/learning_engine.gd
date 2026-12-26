extends RefCounted
class_name LearningEngine
# 30 核心能力簇七态演化与隔离盲测证据账本（契约 22 + 26）。
# 规则红线：
# 1. 零时间衰减：离线天数永不扣减已获状态或星级，仅超 7 天挂「待复核书签」。
# 2. 盲测隔离：仅 exposure == "blind_reserved" 可推进 mastered / retained_* 认证。
# 3. 同构防刷：相同 variant_root 仅改数字不得算作跨题型族迁移证据。
# 4. 轻提示豁免：light 提示不重置 7 天冷却；仅 full_solution 重置冷却。

const SECONDS_PER_DAY := 86400
const RETEST_DAYS_1 := 7
const RETEST_DAYS_2 := 21
const RETEST_DAYS_3 := 60

const STATE_ORDER := [
	"unseen",
	"exposed",
	"practiced",
	"independent",
	"can_transfer",
	"retained_7d",
	"retained_21d",
	"retained_60d",
	"mastered"
]

# 30 个主干能力簇（数学 14、语文 5、英语 4、科学 4、逻辑 3）
const CORE_CLUSTERS := {
	# 数学 14
	"MATH_PART_WHOLE": {"domain": "math", "label": "等分与和差倍"},
	"MATH_MOD_CYCLE": {"domain": "math", "label": "周期与最小公倍数"},
	"MATH_PIGEONHOLE_INFO": {"domain": "math", "label": "分组编码与抽屉界"},
	"MATH_PLACE_VALUE": {"domain": "math", "label": "数位与进退位运算"},
	"MATH_MUL_DIV": {"domain": "math", "label": "乘除建模与余数约束"},
	"MATH_FRACTION_RATIO": {"domain": "math", "label": "分数比例与等量代换"},
	"MATH_MEASUREMENT": {"domain": "math", "label": "长度面积体积与换算"},
	"MATH_GEOM_SHAPE": {"domain": "math", "label": "图形拼折与对称变换"},
	"MATH_PARITY_INVARIANT": {"domain": "math", "label": "奇偶性与不变量"},
	"MATH_GRAPH_PATH": {"domain": "math", "label": "图论路径与一笔画"},
	"MATH_COMBINATORICS": {"domain": "math", "label": "分类计数与枚举规划"},
	"MATH_PROB_BAYES": {"domain": "math", "label": "概率直觉与贝叶斯更新"},
	"MATH_OPT_LP": {"domain": "math", "label": "多目标优化与约束规划"},
	"MATH_SEQUENCE_PATTERN": {"domain": "math", "label": "数列规律与递推推理"},
	# 语文 5
	"CN_CHAR_STRUCTURE": {"domain": "chinese", "label": "字形构造与声调辨识"},
	"CN_VOCAB_NUANCE": {"domain": "chinese", "label": "词语搭配与近反义辨析"},
	"CN_SENTENCE_LOGIC": {"domain": "chinese", "label": "句式重组与语境衔接"},
	"CN_MULTI_SOURCE": {"domain": "chinese", "label": "多源文本核证与主旨提炼"},
	"CN_EXPRESSION_NARRATIVE": {"domain": "chinese", "label": "条理表达与证据复述"},
	# 英语 4
	"EN_PHONICS_VOCAB": {"domain": "english", "label": "自然拼读与日常高频词"},
	"EN_DAILY_DIALOG": {"domain": "english", "label": "情境对话与功能句型"},
	"EN_GRAMMAR_FRAME": {"domain": "english", "label": "基础时态与句法框架"},
	"EN_SHORT_READ": {"domain": "english", "label": "短文信息定位与对照"},
	# 科学 4
	"SCI_CONTROL_VAR": {"domain": "science", "label": "单变量对照与缺测辨识"},
	"SCI_ECOLOGY_CHAIN": {"domain": "science", "label": "生态习性与食物链观察"},
	"SCI_EARTH_ASTRO": {"domain": "science", "label": "潮汐天象与水循环规律"},
	"SCI_MECH_ENERGY": {"domain": "science", "label": "机械杠杆齿轮与能量传递"},
	# 逻辑 3
	"LOG_DEDUCTION": {"domain": "logic", "label": "条件推演与排除法"},
	"LOG_COUNTEREXAMPLE": {"domain": "logic", "label": "反例构造与归谬证伪"},
	"LOG_CODING_VERIFY": {"domain": "logic", "label": "校验编码与纠错定位"}
}

# 非认证素养体验池（生活安全、艺术审美、情绪品格，契约 26：以生活故事回响记录，不强套 7 天考级）
const EXPERIENCE_ONLY_SUBJECTS := ["heart", "art", "life", "safety"]

const TOPIC_TO_CLUSTER := {
	"math20": "MATH_PLACE_VALUE",
	"math_life": "MATH_PART_WHOLE",
	"math_pattern": "MATH_SEQUENCE_PATTERN",
	"math_mul": "MATH_MUL_DIV",
	"math_div": "MATH_MUL_DIV",
	"math_fraction": "MATH_FRACTION_RATIO",
	"math_measure": "MATH_MEASUREMENT",
	"math_geom": "MATH_GEOM_SHAPE",
	"couplet": "CN_VOCAB_NUANCE",
	"synonym_antonym": "CN_VOCAB_NUANCE",
	"pinyin": "CN_CHAR_STRUCTURE",
	"pictograph": "CN_CHAR_STRUCTURE",
	"measure_word": "CN_VOCAB_NUANCE",
	"reading": "CN_MULTI_SOURCE",
	"english_nature": "EN_PHONICS_VOCAB",
	"english_daily": "EN_DAILY_DIALOG",
	"english_grammar": "EN_GRAMMAR_FRAME",
	"science_nature": "SCI_ECOLOGY_CHAIN",
	"science_astro": "SCI_EARTH_ASTRO",
	"science_mech": "SCI_MECH_ENERGY",
	"science_exp": "SCI_CONTROL_VAR"
}

static func resolve_cluster(topic_id: String, subject: String = "") -> String:
	if CORE_CLUSTERS.has(topic_id):
		return topic_id
	if subject in EXPERIENCE_ONLY_SUBJECTS:
		return ""
	if TOPIC_TO_CLUSTER.has(topic_id):
		return TOPIC_TO_CLUSTER[topic_id]
	if topic_id.begins_with("math"):
		return "MATH_PART_WHOLE"
	if topic_id.begins_with("chinese") or subject == "chinese":
		return "CN_VOCAB_NUANCE"
	if topic_id.begins_with("english") or subject == "english":
		return "EN_PHONICS_VOCAB"
	if topic_id.begins_with("science") or subject == "science":
		return "SCI_CONTROL_VAR"
	if topic_id.begins_with("logic") or subject == "logic":
		return "LOG_DEDUCTION"
	return ""

static func ensure_cluster(ledger: Dictionary, cluster_id: String) -> Dictionary:
	if not ledger.has("clusters") or not ledger.clusters is Dictionary:
		ledger.clusters = {}
	if not ledger.clusters.has(cluster_id):
		ledger.clusters[cluster_id] = {
			"state": "unseen",
			"recent_independent": [],
			"variant_roots_seen": [],
			"families_seen": [],
			"transfers_passed": [],
			"public_window": [],
			"public_items_seen": [],
			"earliest_retest_utc": 0,
			"last_activity_utc": 0,
			"needs_review_bookmark": false
		}
	return ledger.clusters[cluster_id]

static func ensure_cluster_meta_defaults(ledger: Dictionary, cluster_id: String, c: Dictionary = {}, prev_utc: int = 0) -> Dictionary:
	if not ledger.has("cluster_meta") or not (ledger.cluster_meta is Dictionary):
		ledger["cluster_meta"] = {}
	var meta_map: Dictionary = ledger.cluster_meta
	if not meta_map.has(cluster_id) or not (meta_map[cluster_id] is Dictionary):
		meta_map[cluster_id] = {}
	var m: Dictionary = meta_map[cluster_id]
	var c_src: Dictionary = c
	if c_src.is_empty() and ledger.get("clusters", null) is Dictionary and ledger.clusters.get(cluster_id, null) is Dictionary:
		c_src = ledger.clusters[cluster_id]
	var st: String = str(c_src.get("state", "unseen"))
	var st_rank: int = _rank(st)
	var sb: int = int(c_src.get("stable_utc", 0))
	var c_due: int = 0 if st_rank >= _rank("retained_60d") else int(c_src.get("earliest_retest_utc", 0))
	var last_rec: int = maxi(prev_utc, int(c_src.get("last_activity_utc", 0)))
	var def_f21: int = (sb + RETEST_DAYS_2 * SECONDS_PER_DAY) if sb > 0 else (c_due if st == "retained_7d" else 0)
	var def_f60: int = (sb + RETEST_DAYS_3 * SECONDS_PER_DAY) if sb > 0 else 0
	var def_stage: int = 0
	if st_rank >= _rank("retained_60d"):
		def_stage = 2
	elif st_rank >= _rank("retained_21d"):
		def_stage = 1
		if c_due > def_f60:
			def_f60 = c_due
	var def_notes: Array = []
	if bool(c_src.get("time_unverified", false)):
		def_notes.append("time_unverified")
	if bool(c_src.get("needs_recheck_transfer", false)):
		def_notes.append("needs_recheck")
	var defaults := {
		"historical_peak_state": st,
		"current_effective_state": st,
		"last_valid_transfer_utc": last_rec if st_rank >= _rank("can_transfer") else 0,
		"last_targeted_teaching_utc": 0,
		"stable_utc": sb,
		"earliest_retest_utc": c_due,
		"followup_21d_utc": def_f21,
		"followup_60d_utc": def_f60,
		"followup_stage": def_stage,
		"last_recorded_utc": last_rec,
		"notes": def_notes,
		"disputed_requires_blind": false,
		"merged_expired_checks": 0,
		"clock_anomalies": []
	}
	for k in defaults:
		if not m.has(k):
			var v = defaults[k]
			m[k] = v.duplicate() if v is Array else v
	return m

static func record_clock_rollback(meta: Dictionary, prev_utc: int, now_utc: int, after_seq: int) -> void:
	var notes: Array = meta.get("notes", [])
	if not ("time_unverified" in notes):
		notes.append("time_unverified")
	meta["notes"] = notes
	var anomalies: Array = meta.get("clock_anomalies", [])
	var dup_last: bool = not anomalies.is_empty() and anomalies[-1] is Dictionary and int(anomalies[-1].get("prev_utc", -1)) == prev_utc and int(anomalies[-1].get("observed_utc", -1)) == now_utc and int(anomalies[-1].get("after_seq", -2)) == after_seq
	if not dup_last:
		anomalies.append({
			"prev_utc": prev_utc,
			"observed_utc": now_utc,
			"after_seq": after_seq,
			"reason": "clock_rollback_detected"
		})
	meta["clock_anomalies"] = anomalies
	meta["last_recorded_utc"] = maxi(int(meta.get("last_recorded_utc", 0)), prev_utc)

static func _rank(state_name: String) -> int:
	var idx := STATE_ORDER.find(state_name)
	return idx if idx >= 0 else 0

static func _sync_meta_state(meta_rec: Dictionary, c: Dictionary, now_utc: int, clock_bad: bool) -> void:
	if meta_rec.is_empty():
		return
	var st: String = str(c.get("state", "unseen"))
	meta_rec["current_effective_state"] = st
	if _rank(st) > _rank(str(meta_rec.get("historical_peak_state", "unseen"))):
		meta_rec["historical_peak_state"] = st
	if not clock_bad:
		meta_rec["last_recorded_utc"] = maxi(int(meta_rec.get("last_recorded_utc", 0)), now_utc)

# 判定该日志是否真正作为有效通过证据（供 accidental_touch 争议门控在 file_parent_dispute 与 normalize_evidence_entry 两处共用）
static func is_effective_passing_evidence(e: Dictionary) -> bool:
	return bool(e.get("independent", false)) \
		and not bool(e.get("isomorphic_practice_only", false)) \
		and str(e.get("hint_level", "none")) != "full_solution" \
		and not (str(e.get("behavior_id", "")) in ["self_practice", "targeted_teaching"])

# 单源证据日志归一化助手：由 retract_last_slip 与 PortfolioReviewEngine.recalculate_cluster 共同调用，确保同构/争议/教学/曝光裁决零漂移
static func normalize_evidence_entry(e: Dictionary, seen_blind: Dictionary, seen_public: Dictionary = {}) -> Dictionary:
	var vr: String = str(e.get("variant_root", str(e.get("item_id", ""))))
	var is_blind: bool = str(e.get("exposure", "")) == "blind_reserved"
	var dkind: String = str(e.get("dispute_kind", ""))
	if bool(e.get("rejected", false)):
		return {"action": "skip", "added_root": false, "added_pub": false, "is_new_pub": false, "vr": vr, "is_blind": is_blind, "dkind": dkind, "sets_dispute_gate": false}
	var was_seen: bool = is_blind and vr != "" and seen_blind.has(vr)
	var added_root: bool = is_blind and vr != "" and not was_seen
	if added_root:
		seen_blind[vr] = true
	# 12B:13,37,43,48 / 12D:11,35：凡已曝光的非盲测题（含教学、复玩、手滑、误触、争议与预门控条目），单调记入 seen_public，防止已见旧题重入 5 题未见窗口
	var was_seen_pub: bool = (not is_blind) and vr != "" and seen_public.has(vr)
	var added_pub: bool = (not is_blind) and vr != "" and not was_seen_pub
	if added_pub:
		seen_public[vr] = true
	var is_new_pub: bool = (not is_blind) and (vr == "" or not was_seen_pub)
	if bool(e.get("retracted_motor_slip", false)) or dkind == "accidental_touch":
		var inv_pass: bool = (dkind == "accidental_touch") and is_effective_passing_evidence(e)
		return {"action": "skip", "added_root": added_root, "added_pub": added_pub, "is_new_pub": is_new_pub, "vr": vr, "is_blind": is_blind, "dkind": dkind, "sets_dispute_gate": inv_pass}
	if bool(e.get("disputed", false)) and dkind == "":
		return {"action": "pending_dispute", "added_root": added_root, "added_pub": added_pub, "is_new_pub": is_new_pub, "vr": vr, "is_blind": is_blind, "dkind": dkind, "sets_dispute_gate": true}
	var eff_indep: bool = bool(e.get("independent", false))
	var eff_hint: String = str(e.get("hint_level", "none"))
	var beh: String = str(e.get("behavior_id", ""))
	if dkind == "adult_hinted":
		eff_indep = false
		eff_hint = "full_solution"
	elif dkind == "equivalent_valid":
		eff_indep = true
		eff_hint = "none"
	if eff_hint == "full_solution" or beh == "targeted_teaching":
		return {"action": "teaching", "added_root": added_root, "added_pub": added_pub, "is_new_pub": is_new_pub, "vr": vr, "is_blind": is_blind, "dkind": dkind, "beh": beh, "sets_dispute_gate": (dkind == "adult_hinted") and is_effective_passing_evidence(e)}
	# 12D:17,28：不看完整解法的自发复玩旧题不计新证据也不重启计时（若看了完整解法，已在上方按 teaching 处理）
	if beh == "self_practice":
		return {"action": "skip", "added_root": added_root, "added_pub": added_pub, "is_new_pub": is_new_pub, "vr": vr, "is_blind": is_blind, "dkind": dkind, "sets_dispute_gate": false}
	var is_new_vr: bool = is_blind and vr != "" and (not was_seen) and (not bool(e.get("isomorphic_practice_only", false)))
	return {
		"action": "attempt",
		"added_root": added_root,
		"added_pub": added_pub,
		"is_new_pub": is_new_pub,
		"vr": vr,
		"is_blind": is_blind,
		"dkind": dkind,
		"eff_indep": eff_indep,
		"is_new_vr": is_new_vr,
		"beh": beh,
		"sets_dispute_gate": false
	}

# 12:29,34 / 12D:11：公开练习 5 题独立窗口单源判定（满 5 道不同适级新题、至少 4 道独立成功且覆盖 >= 2 个题型族）
static func is_public_window_independent(pub_window: Array) -> bool:
	if pub_window.size() < 5:
		return false
	var ok_cnt: int = 0
	var fams := {}
	for w in pub_window:
		if w is Dictionary and bool(w.get("ok", false)):
			ok_cnt += 1
			var wf: String = str(w.get("fam", ""))
			if wf != "":
				fams[wf] = true
	return ok_cnt >= 4 and fams.size() >= 2

# 单调记录非盲测公开题曝光，返回本次是否为首次未见题（确保旧题永不重入 5 题独立窗口）
static func mark_public_item_seen(c: Dictionary, item_key: String) -> bool:
	var seen_arr: Array = c.get("public_items_seen", []) if c.get("public_items_seen", null) is Array else []
	var is_new: bool = item_key == "" or not (item_key in seen_arr)
	if item_key != "" and is_new:
		seen_arr.append(item_key)
	c["public_items_seen"] = seen_arr
	return is_new

# 单源追加非盲测公开窗口槽位（仅新题入窗并判定是否达成 5 题独立窗口）
static func push_public_window_slot(pub_window: Array, is_new: bool, passed: bool, family_id: String) -> bool:
	if not is_new:
		return false
	pub_window.append({"ok": passed, "fam": family_id if passed else ""})
	if pub_window.size() > 5:
		pub_window.pop_front()
	return is_public_window_independent(pub_window)

# 实时同步能力簇的公开练习 5 题窗口（兼容未含该字段的旧存档字典）
static func apply_live_public_window(c: Dictionary, is_new: bool, passed: bool, family_id: String) -> bool:
	var pub_window: Array = c.get("public_window", []) if c.get("public_window", null) is Array else []
	var ready: bool = push_public_window_slot(pub_window, is_new, passed, family_id)
	c["public_window"] = pub_window
	return ready

static func record_evidence(ledger: Dictionary, ev: Dictionary, now_utc: int = -1) -> Dictionary:
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	if not ledger.has("evidence_log") or not ledger.evidence_log is Array:
		ledger.evidence_log = []
	var seq: int = ledger.evidence_log.size() + 1
	var cluster_id := str(ev.get("cluster_id", ""))
	if cluster_id == "":
		cluster_id = resolve_cluster(str(ev.get("topic_id", "")), str(ev.get("subject", "")))
	var exposure := str(ev.get("exposure", ev.get("exposure_scope", "public_practice")))
	var behavior_id := str(ev.get("behavior_id", ""))
	var hint_level := str(ev.get("hint_level", "none")) # none | light | full_solution
	var is_teaching_ev: bool = (hint_level == "full_solution" or behavior_id == "targeted_teaching")
	var eff_hint_rec: String = "full_solution" if behavior_id == "targeted_teaching" else hint_level
	var independent := bool(ev.get("independent", false)) and (not is_teaching_ev)
	var item_id := str(ev.get("item_id", ""))
	var family_id := str(ev.get("family_id", ""))
	var variant_root := str(ev.get("variant_root", item_id))
	var is_retest := bool(ev.get("is_retest", false))

	var entry := {
		"seq": seq,
		"utc": now_utc,
		"cluster_id": cluster_id,
		"behavior_id": behavior_id,
		"item_id": item_id,
		"family_id": family_id,
		"variant_root": variant_root,
		"exposure": exposure,
		"independent": independent,
		"hint_level": eff_hint_rec,
		"disputed": bool(ev.get("disputed", false)),
		"triggered_needs_recheck": false,
		"isomorphic_practice_only": false,
		"comprehensive_verified": bool(ev.get("comprehensive_verified", false))
	}
	ledger.evidence_log.append(entry)

	var result := {
		"accepted_for_certification": false,
		"rejected_reason": "",
		"cluster_state": "experience_only"
	}
	if cluster_id == "" or not CORE_CLUSTERS.has(cluster_id):
		return result

	var c: Dictionary = ensure_cluster(ledger, cluster_id)
	var meta_map = ledger.get("cluster_meta", null)
	var meta_rec: Dictionary = meta_map.get(cluster_id, {}) if (meta_map is Dictionary and meta_map.get(cluster_id, null) is Dictionary) else {}
	var meta_notes: Array = meta_rec.get("notes", []) if meta_rec.get("notes", null) is Array else []
	var prev_act: int = maxi(int(c.get("last_activity_utc", 0)), int(meta_rec.get("last_recorded_utc", 0)))
	var rolled_back: bool = prev_act > 0 and now_utc < prev_act
	var clock_bad: bool = rolled_back or bool(c.get("time_unverified", false)) or ("time_unverified" in meta_notes)
	if rolled_back:
		# 12D:44：直调 Learning.record_evidence 检测时钟倒退时，持久化完整 schema 的 cluster_meta 与 time_unverified 防止后续前拨时间继续发证
		c["time_unverified"] = true
		var cm: Dictionary = ensure_cluster_meta_defaults(ledger, cluster_id, c, prev_act)
		record_clock_rollback(cm, prev_act, now_utc, seq - 1)
		meta_rec = cm
		meta_notes = cm.get("notes", [])

	# 契约 26 / 12B：凡已曝光的隔离盲测题或公开题（包括争议、复玩、教学、失手或看完整解法），立即单调记入对应曝光集合防止重抽
	var is_blind: bool = (exposure == "blind_reserved")
	var is_new_variant: bool = variant_root != "" and not (variant_root in c.variant_roots_seen)
	var is_new_family: bool = family_id != "" and not (family_id in c.families_seen)
	if is_blind and is_new_variant:
		c.variant_roots_seen.append(variant_root)
	var is_new_pub: bool = false if is_blind else mark_public_item_seen(c, variant_root)
	var pre_state: String = str(c.state)
	var pre_peak: String = str(meta_rec.get("historical_peak_state", pre_state)) if not meta_rec.is_empty() else pre_state

	# 12B/契约 26：被标为争议的证据暂停参与任何状态晋升认证，并同步挂起 disputed_pending 待新题核实（不污染 last_activity_utc/last_valid_transfer_utc）
	if bool(ev.get("disputed", false)):
		if str(ev.get("dispute_kind", "")) == "":
			var cm_d: Dictionary = ensure_cluster_meta_defaults(ledger, cluster_id, c, prev_act)
			var dn: Array = cm_d.get("notes", [])
			if not ("disputed_pending" in dn):
				dn.append("disputed_pending")
			cm_d["notes"] = dn
			cm_d["disputed_requires_blind"] = bool(cm_d.get("disputed_requires_blind", false)) or is_blind
			if not clock_bad:
				cm_d["last_recorded_utc"] = maxi(int(cm_d.get("last_recorded_utc", 0)), now_utc)
		result.rejected_reason = "disputed_evidence_paused"
		result.cluster_state = str(c.state)
		return result

	# 12D:17,28 / 12:34：不看完整解法的自发复玩旧题不计新证据、不推进认证状态、不污染 last_activity_utc 也不重启 7 日间隔（若看完整解法按下方教学规则处理）
	if behavior_id == "self_practice" and not is_teaching_ev:
		if not meta_rec.is_empty() and not clock_bad:
			meta_rec["last_recorded_utc"] = maxi(int(meta_rec.get("last_recorded_utc", 0)), now_utc)
		result.rejected_reason = "self_practice_not_new_evidence"
		result.cluster_state = str(c.state)
		return result

	# 仅在正式考查中主动看完整解法或针对性教学时顺延 7 天冷却（绝不缩短既有的 21/60 天等待期，且已完成 60d/mastered 不重启轮回）；轻提示不重置（契约 26）。失手/看解法不清除待复核书签。
	if is_teaching_ev:
		var fs_rank: int = _rank(str(c.state))
		if fs_rank < _rank("practiced"):
			c.state = "practiced"
		# 12:34 / 12D:11：仅正式非盲测考查中请求解法占入 5 题独立窗口；纯教学与 self_practice 绝不混入
		var pub_win_ready_t: bool = false
		if not is_blind and not (behavior_id in ["targeted_teaching", "self_practice"]):
			pub_win_ready_t = apply_live_public_window(c, is_new_pub, false, "")
			if pub_win_ready_t and _rank(str(c.state)) < _rank("independent"):
				c.state = "independent"
		# 先按早退前的 c.last_activity_utc / prev_act 初始化 cluster_meta（防止把本次教学时间误填成 last_valid_transfer_utc），再写入 last_targeted_teaching_utc
		var cm_t: Dictionary = ensure_cluster_meta_defaults(ledger, cluster_id, c, prev_act)
		if pub_win_ready_t and not bool(cm_t.get("disputed_requires_blind", false)) and cm_t.get("notes", null) is Array:
			cm_t.notes.erase("disputed_pending")
		cm_t["last_targeted_teaching_utc"] = maxi(int(cm_t.get("last_targeted_teaching_utc", 0)), now_utc)
		var teach_anchor: int = maxi(int(cm_t.get("last_valid_transfer_utc", 0)), int(cm_t.get("last_targeted_teaching_utc", 0)))
		if teach_anchor > 0 and ((fs_rank >= _rank("can_transfer") and fs_rank < _rank("retained_60d")) or ("needs_recheck" in cm_t.get("notes", [])) or bool(c.get("needs_recheck_transfer", false))):
			var fs_due: int = maxi(maxi(int(c.earliest_retest_utc), int(cm_t.get("earliest_retest_utc", 0))), teach_anchor + RETEST_DAYS_1 * SECONDS_PER_DAY)
			c.earliest_retest_utc = fs_due
			cm_t["earliest_retest_utc"] = fs_due
		if not clock_bad:
			c.last_activity_utc = maxi(int(c.get("last_activity_utc", 0)), now_utc)
		_sync_meta_state(cm_t, c, now_utc, clock_bad)
		result.rejected_reason = "full_solution_resets_cooldown"
		result.cluster_state = str(c.state)
		return result

	if not clock_bad:
		c.last_activity_utc = maxi(int(c.get("last_activity_utc", 0)), now_utc)

	if _rank(str(c.state)) < _rank("exposed"):
		c.state = "exposed"

	if not independent:
		entry["pre_slip_state"] = pre_state
		entry["pre_slip_peak"] = pre_peak
		if _rank(str(c.state)) < _rank("practiced"):
			c.state = "practiced"
		if not is_blind:
			if apply_live_public_window(c, is_new_pub, false, ""):
				if _rank(str(c.state)) < _rank("independent"):
					c.state = "independent"
				if not meta_rec.is_empty() and not bool(meta_rec.get("disputed_requires_blind", false)) and meta_rec.get("notes", null) is Array:
					meta_rec.notes.erase("disputed_pending")
		# 12D 失手线：仅当尚未完成 60d/mastered 且已到复测/抽检窗口的盲测失败，才挂待重迁标记要求换新情境再等 7 天；到期前轻提示练习不重置冷却（契约 26）
		var eff_fail_due: int = maxi(int(c.earliest_retest_utc), int(meta_rec.get("earliest_retest_utc", 0)))
		var st_fail_rank: int = _rank(str(c.state))
		if is_blind and st_fail_rank >= _rank("can_transfer") and st_fail_rank < _rank("retained_60d") and eff_fail_due > 0 and now_utc >= eff_fail_due:
			entry["triggered_needs_recheck"] = true
			c["needs_recheck_transfer"] = true
			if not meta_rec.is_empty() and meta_rec.get("notes", null) is Array and not ("needs_recheck" in meta_rec.notes):
				meta_rec.notes.append("needs_recheck")
		else:
			entry["triggered_needs_recheck"] = false
		_sync_meta_state(meta_rec, c, now_utc, clock_bad)
		result.rejected_reason = "not_independent"
		result.cluster_state = str(c.state)
		return result

	# 公开练习 / 剧情题：严禁污染隔离盲测 variant_roots_seen / families_seen，严禁越权授予盲测认证；按 12:29 / 12D:11 满 5 道不同适级新题且 >=4/5 跨 >=2 题型族才升 independent
	if not is_blind:
		c.needs_review_bookmark = false
		if item_id != "" and not (item_id in c.recent_independent):
			c.recent_independent.append(item_id)
			if c.recent_independent.size() > 8:
				c.recent_independent.pop_front()
		if _rank(str(c.state)) < _rank("practiced"):
			c.state = "practiced"
		if apply_live_public_window(c, is_new_pub, true, family_id):
			if _rank(str(c.state)) < _rank("independent"):
				c.state = "independent"
			# 12:73 / 12B:48：仅当争议来自公开题而非盲测题时，以新未见公开题重建 5 题独立窗口方可解除 disputed_pending
			if not meta_rec.is_empty() and not bool(meta_rec.get("disputed_requires_blind", false)) and meta_rec.get("notes", null) is Array:
				meta_rec.notes.erase("disputed_pending")
		_sync_meta_state(meta_rec, c, now_utc, clock_bad)
		result.rejected_reason = "public_item_cannot_certify"
		result.cluster_state = str(c.state)
		return result

	# 契约 26 §2 / 12C:31-32：同构重复 variant_root（含退出曝光/先前失手重交）硬拒绝认证，不清除待复核书签、不晋升 independent、不解除争议
	if not is_new_variant:
		entry["isomorphic_practice_only"] = true
		result.accepted_for_certification = false
		result.rejected_reason = "isomorphic_variant_practice_only"
		result.cluster_state = str(c.state)
		return result

	# 全新未见盲测题独立通过后才清除待复核书签并记入独立认证轨迹
	c.needs_review_bookmark = false
	if item_id != "" and not (item_id in c.recent_independent):
		c.recent_independent.append(item_id)
		if c.recent_independent.size() > 8:
			c.recent_independent.pop_front()

	# 隔离盲测题（blind_reserved）：同构防刷，仅全新 variant_root + 新 family_id 可计为跨族迁移
	if is_new_family:
		c.families_seen.append(family_id)
	result.accepted_for_certification = true
	if is_new_family and item_id != "" and not (item_id in c.transfers_passed):
		c.transfers_passed.append(item_id)

	var had_disputed_pending: bool = ("disputed_pending" in meta_notes)
	if had_disputed_pending and meta_rec.get("notes", null) is Array:
		meta_rec.notes.erase("disputed_pending")
	if not meta_rec.is_empty():
		meta_rec["disputed_requires_blind"] = false

	var cur_rank := _rank(str(c.state))
	if cur_rank < _rank("independent"):
		c.state = "independent"
		cur_rank = _rank("independent")

	# 至少 2 个不同 variant_root 且不同 family_id 的盲测独立通过 -> can_transfer；
	# 12D：严格按真实时间满 7/21/60 日（21/60 日自首次稳定通过 stable_utc 起算，遇时钟倒退绝不发证，失手/争议复核后须重新独立迁移再等 7 天，单题单阶段）；
	# 专题精通 mastered 仅在稳定后经两套不同未见综合评量授予
	var needs_retransfer: bool = bool(c.get("needs_recheck_transfer", false)) or ("needs_recheck" in meta_notes)
	var consumed_for_retention: bool = false
	if cur_rank < _rank("can_transfer") and c.transfers_passed.size() >= 2:
		c.state = "can_transfer"
		c.earliest_retest_utc = maxi(int(c.earliest_retest_utc), now_utc + RETEST_DAYS_1 * SECONDS_PER_DAY)
		cur_rank = _rank("can_transfer")
		consumed_for_retention = true
	elif cur_rank >= _rank("can_transfer") and (needs_retransfer or had_disputed_pending):
		# 12D:14,40 / 12:27：失手线恢复或争议后新题复核，本轮仅消费于复核迁移并按较晚时刻顺延 7 整日（已完成 60d/mastered 不重开计时），绝不同题晋升留存态或 mastered
		c["needs_recheck_transfer"] = false
		if meta_rec.get("notes", null) is Array:
			meta_rec.notes.erase("needs_recheck")
		if cur_rank < _rank("retained_60d"):
			var recheck_due: int = maxi(maxi(int(c.earliest_retest_utc), int(meta_rec.get("earliest_retest_utc", 0))), now_utc + RETEST_DAYS_1 * SECONDS_PER_DAY)
			c.earliest_retest_utc = recheck_due
			if not meta_rec.is_empty():
				meta_rec["earliest_retest_utc"] = recheck_due
		if not meta_rec.is_empty():
			meta_rec["last_valid_transfer_utc"] = maxi(int(meta_rec.get("last_valid_transfer_utc", 0)), now_utc)
		consumed_for_retention = true
	elif not clock_bad and cur_rank == _rank("can_transfer") and int(c.earliest_retest_utc) > 0 and now_utc >= int(c.earliest_retest_utc) and is_new_variant:
		c.state = "retained_7d"
		c["stable_utc"] = now_utc
		c.earliest_retest_utc = now_utc + RETEST_DAYS_2 * SECONDS_PER_DAY
		if not meta_rec.is_empty():
			meta_rec["stable_utc"] = now_utc
			meta_rec["followup_21d_utc"] = now_utc + RETEST_DAYS_2 * SECONDS_PER_DAY
			meta_rec["followup_60d_utc"] = now_utc + RETEST_DAYS_3 * SECONDS_PER_DAY
			meta_rec["followup_stage"] = 0
		consumed_for_retention = true
	elif not clock_bad and cur_rank == _rank("retained_7d") and int(c.earliest_retest_utc) > 0 and now_utc >= int(c.earliest_retest_utc) and is_new_variant:
		c.state = "retained_21d"
		var st_base: int = int(c.get("stable_utc", 0))
		var sched_60: int = (st_base + RETEST_DAYS_3 * SECONDS_PER_DAY) if st_base > 0 else (now_utc + (RETEST_DAYS_3 - RETEST_DAYS_2) * SECONDS_PER_DAY)
		# 12D 逾期合并护栏：若 21/60 日均已逾期，则本次合并为一次复核并将下一轮 60d 推至 now_utc + 60d，严禁同日连跳 retained_60d
		c.earliest_retest_utc = (now_utc + RETEST_DAYS_3 * SECONDS_PER_DAY) if now_utc >= sched_60 else sched_60
		if not meta_rec.is_empty():
			meta_rec["followup_stage"] = 1
			meta_rec["followup_60d_utc"] = int(c.earliest_retest_utc)
		consumed_for_retention = true
	elif not clock_bad and cur_rank == _rank("retained_21d") and int(c.earliest_retest_utc) > 0 and now_utc >= int(c.earliest_retest_utc) and is_new_variant:
		c.state = "retained_60d"
		c.earliest_retest_utc = 0
		if not meta_rec.is_empty():
			meta_rec["earliest_retest_utc"] = 0
			meta_rec["followup_stage"] = 2
		consumed_for_retention = true
	if not consumed_for_retention and cur_rank >= _rank("retained_7d") and cur_rank < _rank("mastered") and bool(ev.get("comprehensive_verified", false)) and is_new_variant:
		var comp_list: Array = c.get("comprehensive_passes", [])
		if variant_root != "" and not (variant_root in comp_list):
			comp_list.append(variant_root)
		c["comprehensive_passes"] = comp_list
		if comp_list.size() >= 2:
			c.state = "mastered"
			c.earliest_retest_utc = 0
			if not meta_rec.is_empty():
				meta_rec["earliest_retest_utc"] = 0
				meta_rec["followup_stage"] = 2
	elif not consumed_for_retention and clock_bad and cur_rank >= _rank("can_transfer") and (is_retest or (int(c.earliest_retest_utc) > 0 and now_utc >= int(c.earliest_retest_utc) and is_new_variant)):
		result.rejected_reason = "time_unverified"

	if not meta_rec.is_empty():
		meta_rec["last_valid_transfer_utc"] = maxi(int(meta_rec.get("last_valid_transfer_utc", 0)), now_utc)
		meta_rec["earliest_retest_utc"] = int(c.earliest_retest_utc)
		_sync_meta_state(meta_rec, c, now_utc, clock_bad)

	result.cluster_state = str(c.state)
	return result

static func refresh_review_bookmarks(ledger: Dictionary, now_utc: int = -1) -> Array:
	# 离线超 7 天只挂待复核书签，永不扣减 state！
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var flagged := []
	if not ledger.has("clusters") or not ledger.clusters is Dictionary:
		return flagged
	for cid in ledger.clusters:
		var c = ledger.clusters[cid]
		if not c is Dictionary:
			continue
		var last_t := int(c.get("last_activity_utc", 0))
		var due := int(c.get("earliest_retest_utc", 0))
		var stale := (last_t > 0 and now_utc - last_t >= RETEST_DAYS_1 * SECONDS_PER_DAY) or (due > 0 and now_utc >= due)
		if stale and _rank(str(c.get("state", "unseen"))) >= _rank("practiced"):
			c.needs_review_bookmark = true
			flagged.append(cid)
	return flagged

static func retract_last_slip(ledger: Dictionary, cluster_id: String) -> Dictionary:
	# 12B:37 / 12C:40 / 12D:35：仅允许撤销该能力簇「最新一条」未撤回、非争议、非正式解法/教学的失手记录，绝不跨越后续记录回溯篡改历史失败；
	# 且仅当被撤回的正是触发 needs_recheck 的那条失手且此前无未解决的旧失手时，才同步清除 needs_recheck 门控
	var retracted := false
	var retracted_idx := -1
	var retracted_entry: Dictionary = {}
	var this_triggered_recheck := false
	var retracted_is_blind := false
	if ledger.has("evidence_log") and ledger.evidence_log is Array:
		var log: Array = ledger.evidence_log
		for i in range(log.size() - 1, -1, -1):
			var entry = log[i]
			if not (entry is Dictionary) or str(entry.get("cluster_id", "")) != cluster_id:
				continue
			if not bool(entry.get("independent", true)) \
				and not bool(entry.get("retracted_motor_slip", false)) \
				and not bool(entry.get("disputed", false)) \
				and str(entry.get("hint_level", "")) != "full_solution" \
				and str(entry.get("behavior_id", "")) != "targeted_teaching":
				entry["retracted_motor_slip"] = true
				entry["counts_as_attempt"] = false
				retracted = true
				retracted_idx = i
				retracted_entry = entry
				retracted_is_blind = (str(entry.get("exposure", "")) == "blind_reserved")
				this_triggered_recheck = bool(entry.get("triggered_needs_recheck", false)) if entry.has("triggered_needs_recheck") else retracted_is_blind
			break
		if retracted:
			# 复用单源 normalize_evidence_entry 与 push_public_window_slot 顺序前向扫描，同步回滚手滑造成的误升态、幻影峰值与争议标记，并严格保持已曝光题单调只增
			var prior_unresolved := false
			var seen_blind := {}
			var seen_pub := {}
			var has_disputed_hint := false
			var dispute_requires_blind := false
			var dispute_gate_seq := 0
			var rebuilt_pub_win: Array = []
			var ever_reached_pub_indep := false
			var has_valid_blind_pass := false
			var has_effective_activity := false
			for j in range(retracted_idx):
				var prev = log[j]
				if not (prev is Dictionary) or str(prev.get("cluster_id", "")) != cluster_id:
					continue
				var norm: Dictionary = normalize_evidence_entry(prev, seen_blind, seen_pub)
				var act_p: String = str(norm.action)
				var p_seq: int = int(prev.get("seq", j + 1))
				if bool(norm.get("sets_dispute_gate", false)):
					has_disputed_hint = true
					if bool(norm.is_blind):
						dispute_requires_blind = true
					dispute_gate_seq = maxi(dispute_gate_seq, int(prev.get("dispute_filed_after_seq", p_seq)))
				if act_p == "skip" or act_p == "pending_dispute":
					continue
				if act_p == "teaching":
					has_effective_activity = true
					var gated_t: bool = (not bool(norm.get("sets_dispute_gate", false))) and has_disputed_hint and p_seq <= dispute_gate_seq
					if not gated_t and not bool(norm.is_blind) and not (str(norm.get("beh", "")) in ["targeted_teaching", "self_practice"]):
						if push_public_window_slot(rebuilt_pub_win, bool(norm.is_new_pub), false, ""):
							ever_reached_pub_indep = true
							if has_disputed_hint and not dispute_requires_blind:
								has_disputed_hint = false
					continue
				if act_p != "attempt":
					continue
				if has_disputed_hint and p_seq <= dispute_gate_seq:
					continue
				has_effective_activity = true
				if bool(norm.is_blind):
					if bool(norm.eff_indep):
						if bool(norm.is_new_vr):
							has_disputed_hint = false
							dispute_requires_blind = false
							prior_unresolved = false
							has_valid_blind_pass = true
					elif bool(prev.get("triggered_needs_recheck", false)) if prev.has("triggered_needs_recheck") else true:
						prior_unresolved = true
				else:
					var p_fam: String = str(prev.get("family_id", str(prev.get("item_id", ""))))
					if push_public_window_slot(rebuilt_pub_win, bool(norm.is_new_pub), bool(norm.eff_indep), p_fam):
						ever_reached_pub_indep = true
						if has_disputed_hint and not dispute_requires_blind:
							has_disputed_hint = false
			var c_ref: Dictionary = ledger.clusters[cluster_id] if (ledger.has("clusters") and ledger.clusters is Dictionary and ledger.clusters.get(cluster_id, null) is Dictionary) else {}
			var cm_ref: Dictionary = ledger.cluster_meta[cluster_id] if (ledger.has("cluster_meta") and ledger.cluster_meta is Dictionary and ledger.cluster_meta.get(cluster_id, null) is Dictionary) else {}
			if this_triggered_recheck and not prior_unresolved:
				if not c_ref.is_empty():
					c_ref["needs_recheck_transfer"] = false
				if not cm_ref.is_empty() and cm_ref.get("notes", null) is Array:
					cm_ref.notes.erase("needs_recheck")
			if not retracted_is_blind and not c_ref.is_empty():
				c_ref["public_window"] = rebuilt_pub_win
				# 12B:37 / 12D:35：已看过的手滑题保留在 public_items_seen 中严禁抹去
				var ret_vr: String = str(retracted_entry.get("variant_root", str(retracted_entry.get("item_id", ""))))
				if ret_vr != "":
					seen_pub[ret_vr] = true
				var merged_pub: Array = []
				var merged_pub_map := {}
				for ex_pk in c_ref.get("public_items_seen", []):
					var s_pk := str(ex_pk)
					if s_pk != "" and not merged_pub_map.has(s_pk):
						merged_pub_map[s_pk] = true
						merged_pub.append(s_pk)
				for rb_pk in seen_pub.keys():
					var rs_pk := str(rb_pk)
					if rs_pk != "" and not merged_pub_map.has(rs_pk):
						merged_pub_map[rs_pk] = true
						merged_pub.append(rs_pk)
				c_ref["public_items_seen"] = merged_pub
			if not c_ref.is_empty():
				if retracted_entry.has("pre_slip_state"):
					c_ref["state"] = str(retracted_entry["pre_slip_state"])
				else:
					var cur_st: String = str(c_ref.get("state", "unseen"))
					if cur_st == "independent" and not has_valid_blind_pass and not ever_reached_pub_indep:
						c_ref["state"] = "practiced" if has_effective_activity else "unseen"
					elif cur_st == "practiced" and not has_effective_activity:
						c_ref["state"] = "unseen"
			if not cm_ref.is_empty():
				cm_ref["current_effective_state"] = str(c_ref.get("state", "unseen"))
				if retracted_entry.has("pre_slip_peak"):
					cm_ref["historical_peak_state"] = str(retracted_entry["pre_slip_peak"])
				cm_ref["disputed_requires_blind"] = has_disputed_hint and dispute_requires_blind
				if cm_ref.get("notes", null) is Array:
					if has_disputed_hint and not ("disputed_pending" in cm_ref.notes):
						cm_ref.notes.append("disputed_pending")
					elif not has_disputed_hint:
						cm_ref.notes.erase("disputed_pending")
	return {"ok": true, "retracted": retracted, "cluster_id": cluster_id}
