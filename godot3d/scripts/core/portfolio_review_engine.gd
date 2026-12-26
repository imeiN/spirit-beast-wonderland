extends RefCounted
class_name PortfolioReviewEngine
# 12B 个人学习档案 + 12D 间隔复习与重新核验核心引擎。
# 红线守则：
# 1. 零时间衰减：离线永不降级或扣星；历史最高态与当前有效态分列；附注不增加第八种掌握态。
# 2. 真实时间差：7 天按 7 * 86400 整秒计算；21 天 / 60 天抽检从首次稳定通过时刻起算。
# 3. 遗漏合并：错过多项抽检合并为单次当前复核邀请，不堆叠催促、不展示逾期天数。
# 4. 争议重算：家长可标「当时有人提醒 / 设备错触 / 这个解法也成立」，只追加日志并重算有效态，绝不删除原日期或倒填首答。
# 5. 报告去焦虑：不汇总总分或百分比，不将缺测当退步，不泄露未投盲测原题，不收集真实生日/学校/姓名。

const Learning = preload("res://scripts/core/learning_engine.gd")

const DAY_SEC: int = 86400
const RETEST_DELAY_DAYS: int = 7
const FOLLOWUP_1_DAYS: int = 21
const FOLLOWUP_2_DAYS: int = 60

const STATE_LABELS := {
	"unseen": "未接触",
	"exposed": "初遇",
	"practiced": "学习中",
	"independent": "能独立",
	"can_transfer": "能迁移",
	"mastered": "专题精通",
	"retained_7d": "稳固（过7日复测）",
	"retained_21d": "长效（过21日抽检）",
	"retained_60d": "扎根（过60日抽检）"
}

const DOMAIN_LABELS := {
	"math": "数学推理",
	"chinese": "语文核证",
	"english": "英语应用",
	"science": "科学对照",
	"logic": "逻辑证伪"
}

const NOTE_LABELS := {
	"needs_recheck": "需要再看这一步",
	"awaiting_new_material": "等新材料",
	"time_unverified": "时间待确认",
	"disputed_pending": "有争议待复核"
}

const FAMILY_FOCUS_LABELS := {
	"balanced": "均衡探索（默认顺序）",
	"math": "本季优先数学论证",
	"chinese": "本季优先语文核证",
	"english": "本季优先英语应用",
	"science": "本季优先科学对照",
	"logic": "本季优先逻辑反例"
}

const DISPUTE_LABELS := {
	"adult_hinted": "当时有人提醒",
	"accidental_touch": "设备错触",
	"equivalent_valid": "这个解法也成立"
}

const PARENT_PROMPT_BY_DOMAIN := {
	"math": "如果不准从头重试，你怎样说服别人没有漏掉别的办法？",
	"chinese": "哪一句是当事人自己说的，哪一句是旁人转述的？",
	"english": "换一个出发点或对话对象，这一句还能直接用吗？",
	"science": "哪一张记录能证明有人真的去量过，而不是空着没测？",
	"logic": "如果只能改掉一个条件，怎样让原来的说法立刻不成立？"
}

static func ensure_portfolio_fields(ledger: Dictionary) -> Dictionary:
	if not ledger.has("clusters") or not (ledger.clusters is Dictionary):
		ledger["clusters"] = {}
	if not ledger.has("evidence_log") or not (ledger.evidence_log is Array):
		ledger["evidence_log"] = []
	if not ledger.has("disputes") or not (ledger.disputes is Array):
		ledger["disputes"] = []
	if not ledger.has("cluster_meta") or not (ledger.cluster_meta is Dictionary):
		ledger["cluster_meta"] = {}
	if not ledger.has("family_focus"):
		ledger["family_focus"] = "balanced"
	if not ledger.has("works_visibility") or not (ledger.works_visibility is Dictionary):
		ledger["works_visibility"] = {}
	if not ledger.has("last_review_cluster"):
		ledger["last_review_cluster"] = ""
	if not ledger.has("history_unknown_since_utc"):
		ledger["history_unknown_since_utc"] = 0
	return ledger

static func ensure_cluster_meta(ledger: Dictionary, cluster_id: String) -> Dictionary:
	ensure_portfolio_fields(ledger)
	var c_existing: Dictionary = ledger.clusters[cluster_id] if (ledger.get("clusters", null) is Dictionary and ledger.clusters.get(cluster_id, null) is Dictionary) else {}
	return Learning.ensure_cluster_meta_defaults(ledger, cluster_id, c_existing, int(c_existing.get("last_activity_utc", 0)))

static func _backfill_followup_meta(c: Dictionary, m: Dictionary, ref_state: String, gate_due: int = 0) -> void:
	if int(m.followup_21d_utc) <= 0 and int(c.get("stable_utc", 0)) > 0:
		var sb: int = int(c.get("stable_utc", 0))
		m["stable_utc"] = sb
		m["followup_21d_utc"] = sb + FOLLOWUP_1_DAYS * DAY_SEC
		m["followup_60d_utc"] = sb + FOLLOWUP_2_DAYS * DAY_SEC
	if ref_state == "retained_21d":
		if int(m.followup_stage) < 1:
			m["followup_stage"] = 1
		if gate_due > int(m.followup_60d_utc):
			m["followup_60d_utc"] = gate_due
	elif ref_state in ["retained_60d", "mastered"]:
		if int(m.followup_stage) < 2:
			m["followup_stage"] = 2
		m["earliest_retest_utc"] = 0
		c["earliest_retest_utc"] = 0

static func _state_rank(st: String) -> int:
	var idx: int = Learning.STATE_ORDER.find(st)
	return idx if idx >= 0 else 0

static func _add_note(meta: Dictionary, note_key: String):
	var notes: Array = meta.get("notes", [])
	if not (note_key in notes):
		notes.append(note_key)
	meta["notes"] = notes

static func _remove_note(meta: Dictionary, note_key: String):
	var notes: Array = meta.get("notes", [])
	notes.erase(note_key)
	meta["notes"] = notes

static func _check_clock_anomaly(meta: Dictionary, now_utc: int, after_seq: int = -1, cluster_last_act: int = 0) -> bool:
	var prev_utc: int = maxi(int(meta.get("last_recorded_utc", 0)), cluster_last_act)
	if prev_utc > 0 and now_utc < prev_utc:
		Learning.record_clock_rollback(meta, prev_utc, now_utc, after_seq)
		return true
	if now_utc > prev_utc:
		meta["last_recorded_utc"] = now_utc
	return false

static func _effective_due(c: Dictionary, m: Dictionary) -> int:
	return maxi(int(m.get("earliest_retest_utc", 0)), int(c.get("earliest_retest_utc", 0)))

static func _is_review_blocked(c: Dictionary, m: Dictionary) -> bool:
	var notes: Array = m.get("notes", [])
	return ("time_unverified" in notes) or ("disputed_pending" in notes) or ("needs_recheck" in notes) or bool(c.get("time_unverified", false)) or bool(c.get("needs_recheck_transfer", false))

static func _latest_cluster_entry(ledger: Dictionary, cluster_id: String) -> Dictionary:
	if ledger.get("evidence_log", null) is Array:
		var log: Array = ledger.evidence_log
		for i in range(log.size() - 1, -1, -1):
			var e = log[i]
			if e is Dictionary and str(e.get("cluster_id", "")) == cluster_id:
				return e
	return {}

# 12D 四条演化线完整入口：
# action: "transfer" | "self_practice" | "targeted_teaching" | "delayed_retest" | "followup_check"
static func record_spaced_event(ledger: Dictionary, cluster_id: String, action: String, passed: bool, now_utc: int, extra: Dictionary = {}) -> Dictionary:
	ensure_portfolio_fields(ledger)
	if not Learning.CORE_CLUSTERS.has(cluster_id):
		return {"ok": false, "reason": "unknown_cluster"}
	var c: Dictionary = Learning.ensure_cluster(ledger, cluster_id)
	var m: Dictionary = ensure_cluster_meta(ledger, cluster_id)
	var clock_bad: bool = _check_clock_anomaly(m, now_utc, ledger.evidence_log.size(), int(c.get("last_activity_utc", 0)))
	var seq: int = ledger.evidence_log.size() + 1
	var item_id: String = str(extra.get("item_id", "%s_%s_%d" % [cluster_id, action, seq]))
	var family_id: String = str(extra.get("family_id", "FAM_" + action.to_upper()))
	var variant_root: String = str(extra.get("variant_root", item_id))
	var summary_text: String = str(extra.get("summary", ""))
	var default_exp: String = "blind_reserved" if action in ["transfer", "delayed_retest", "followup_check"] else "public_practice"
	var exposure: String = str(extra.get("exposure", default_exp))
	var eff_hint_ev: String = "full_solution" if action == "targeted_teaching" else str(extra.get("hint_level", "none"))

	# 契约 26：认证类迁移/延迟复测/抽检必须来自隔离盲测题（blind_reserved）且不可重复认证或重抽已曝光的同一 variant_root（查看完整解法按教学处理）
	if action in ["transfer", "delayed_retest", "followup_check"] and eff_hint_ev != "full_solution":
		if exposure != "blind_reserved":
			return {"ok": false, "reason": "non_blind_exposure", "counted_as_new_evidence": false, "state": str(c.state)}
		if variant_root != "" and (variant_root in c.variant_roots_seen):
			return {"ok": false, "reason": "duplicate_variant_root", "counted_as_new_evidence": false, "state": str(c.state)}

	var entry := {
		"seq": seq,
		"utc": now_utc,
		"cluster_id": cluster_id,
		"behavior_id": action,
		"item_id": item_id,
		"family_id": family_id,
		"variant_root": variant_root,
		"exposure": exposure,
		"independent": passed and action != "targeted_teaching" and eff_hint_ev != "full_solution",
		"hint_level": eff_hint_ev,
		"disputed": false,
		"triggered_needs_recheck": false,
		"comprehensive_verified": bool(extra.get("comprehensive_verified", false)),
		"summary": summary_text
	}

	var is_new_pub_ev: bool = false if exposure == "blind_reserved" else Learning.mark_public_item_seen(c, variant_root)

	# 12D:17,28：自发复玩旧题（不看完整解法）绝不重启 7 天计时，也不计作新认证证据；若主动回看完整解法，则落入下方教学处理
	if action == "self_practice" and eff_hint_ev != "full_solution":
		ledger.evidence_log.append(entry)
		return {
			"ok": true,
			"seq": seq,
			"timer_restarted": false,
			"counted_as_new_evidence": false,
			"earliest_retest_utc": _effective_due(c, m),
			"state": str(c.state)
		}

	# 12D: 针对性教学（示范关键分类 / 查看完整解法）从较晚时刻顺延 7 天，绝不缩短已排定的 21/60 天抽检等待期，也不对已完成 60d/mastered 重启轮回
	if action == "targeted_teaching" or eff_hint_ev == "full_solution":
		ledger.evidence_log.append(entry)
		if exposure == "blind_reserved" and variant_root != "" and not (variant_root in c.variant_roots_seen):
			c.variant_roots_seen.append(variant_root)
		m["last_targeted_teaching_utc"] = maxi(int(m.last_targeted_teaching_utc), now_utc)
		var anchor: int = maxi(int(m.last_valid_transfer_utc), int(m.last_targeted_teaching_utc))
		var t_rank: int = _state_rank(str(c.state))
		if anchor > 0 and ((t_rank >= _state_rank("can_transfer") and t_rank < _state_rank("retained_60d")) or "needs_recheck" in m.notes):
			var next_due: int = maxi(_effective_due(c, m), anchor + RETEST_DELAY_DAYS * DAY_SEC)
			m["earliest_retest_utc"] = next_due
			c["earliest_retest_utc"] = next_due
		if _state_rank(str(c.state)) < _state_rank("practiced"):
			c["state"] = "practiced"
		if exposure != "blind_reserved" and not (action in ["targeted_teaching", "self_practice"]):
			if Learning.apply_live_public_window(c, is_new_pub_ev, false, ""):
				if _state_rank(str(c.state)) < _state_rank("independent"):
					c["state"] = "independent"
				if not bool(m.get("disputed_requires_blind", false)):
					_remove_note(m, "disputed_pending")
		_update_peaks(c, m)
		return {
			"ok": true,
			"seq": seq,
			"timer_restarted": true,
			"earliest_retest_utc": int(m.earliest_retest_utc),
			"state": str(c.state)
		}

	# 12D: 合格迁移（第 2 次不同题型族陌生情境独立通过后进入 can_transfer 并开启 7 整日计时）
	if action == "transfer":
		# 契约 26：无论通过或失手，凡实际曝光的盲测题立即记入 variant_roots_seen，严禁复抽/重交同题
		if variant_root != "" and not (variant_root in c.variant_roots_seen):
			c.variant_roots_seen.append(variant_root)
		if passed:
			var is_new_family: bool = family_id != "" and not (family_id in c.families_seen)
			if not is_new_family:
				return {
					"ok": false,
					"seq": seq,
					"reason": "same_family_not_new_transfer",
					"counted_as_new_evidence": false,
					"earliest_retest_utc": _effective_due(c, m),
					"state": str(c.state)
				}
			ledger.evidence_log.append(entry)
			c.families_seen.append(family_id)
			if not (item_id in c.transfers_passed):
				c.transfers_passed.append(item_id)
			m["last_valid_transfer_utc"] = maxi(int(m.last_valid_transfer_utc), now_utc)
			c["last_activity_utc"] = maxi(int(c.get("last_activity_utc", 0)), now_utc)
			var was_disputed: bool = ("disputed_pending" in m.notes)
			_remove_note(m, "disputed_pending")
			m["disputed_requires_blind"] = false
			var was_recheck: bool = ("needs_recheck" in m.notes) or bool(c.get("needs_recheck_transfer", false))
			var st_before: String = str(c.state)
			if _state_rank(st_before) < _state_rank("independent"):
				c["state"] = "independent"
			var entering_can_transfer: bool = _state_rank(st_before) < _state_rank("can_transfer") and c.transfers_passed.size() >= 2
			if entering_can_transfer or was_recheck or was_disputed:
				if entering_can_transfer:
					c["state"] = "can_transfer"
				if was_recheck:
					_remove_note(m, "needs_recheck")
					c["needs_recheck_transfer"] = false
				if _state_rank(str(c.state)) >= _state_rank("can_transfer") and _state_rank(str(c.state)) < _state_rank("retained_60d"):
					var anchor_t: int = maxi(int(m.last_valid_transfer_utc), int(m.last_targeted_teaching_utc))
					var due_t: int = maxi(_effective_due(c, m), anchor_t + RETEST_DELAY_DAYS * DAY_SEC)
					m["earliest_retest_utc"] = due_t
					c["earliest_retest_utc"] = due_t
			_update_peaks(c, m)
		else:
			entry["pre_slip_state"] = str(c.state)
			entry["pre_slip_peak"] = str(m.get("historical_peak_state", str(c.state)))
			if _state_rank(str(c.state)) < _state_rank("practiced"):
				c["state"] = "practiced"
			var tr_due: int = _effective_due(c, m)
			var tr_rank: int = _state_rank(str(c.state))
			if tr_rank >= _state_rank("can_transfer") and tr_rank < _state_rank("retained_60d") and tr_due > 0 and now_utc >= tr_due:
				entry["triggered_needs_recheck"] = true
				_add_note(m, "needs_recheck")
				c["needs_recheck_transfer"] = true
			ledger.evidence_log.append(entry)
			_update_peaks(c, m)
		return {
			"ok": true,
			"seq": seq,
			"earliest_retest_utc": _effective_due(c, m),
			"state": str(c.state)
		}

	# 12D: 首次延迟复测（严格仅服务于 can_transfer -> retained_7d 阶段，必须满足真实满 7 整日、无时钟异常且不处于失手待重迁态；被拒事件绝不写入 evidence_log）
	if action == "delayed_retest":
		if str(c.state) != "can_transfer":
			var dr_reason: String = "already_retained_use_followup" if _state_rank(str(c.state)) >= _state_rank("retained_7d") else "not_ready_for_delayed_retest"
			return {
				"ok": false,
				"seq": seq,
				"reason": dr_reason,
				"state": str(c.state)
			}
		if clock_bad or "time_unverified" in m.notes:
			return {
				"ok": false,
				"seq": seq,
				"reason": "time_unverified",
				"state": str(c.state),
				"notes": m.notes.duplicate()
			}
		if "disputed_pending" in m.notes:
			return {
				"ok": false,
				"seq": seq,
				"reason": "disputed_pending",
				"state": str(c.state),
				"notes": m.notes.duplicate()
			}
		if "needs_recheck" in m.notes or bool(c.get("needs_recheck_transfer", false)):
			return {
				"ok": false,
				"seq": seq,
				"reason": "needs_fresh_transfer_first",
				"state": str(c.state),
				"notes": m.notes.duplicate()
			}
		var earliest: int = _effective_due(c, m)
		if earliest <= 0 or now_utc < earliest:
			return {
				"ok": false,
				"seq": seq,
				"reason": "cooldown_not_elapsed",
				"remaining_sec": maxi(0, earliest - now_utc),
				"state": str(c.state)
			}
		ledger.evidence_log.append(entry)
		if variant_root != "" and not (variant_root in c.variant_roots_seen):
			c.variant_roots_seen.append(variant_root)
		if not passed:
			# 失手线：保留历史作品与最高态，挂附注「需要再看这一步」并要求先在新情境重新独立迁移再等 7 天，永不清空旧记录
			entry["pre_slip_state"] = str(c.state)
			entry["pre_slip_peak"] = str(m.get("historical_peak_state", str(c.state)))
			entry["triggered_needs_recheck"] = true
			_add_note(m, "needs_recheck")
			c["needs_recheck_transfer"] = true
			m["current_effective_state"] = "can_transfer"
			return {
				"ok": true,
				"seq": seq,
				"passed": false,
				"state": str(c.state),
				"notes": m.notes.duplicate()
			}
		# 通过延迟复测 -> 稳定（retained_7d），按实际通过时刻起算 21 天 / 60 天抽检
		_promote_to_retained_7d(c, m, now_utc)
		return {
			"ok": true,
			"seq": seq,
			"passed": true,
			"state": str(c.state),
			"followup_21d_utc": int(m.followup_21d_utc),
			"followup_60d_utc": int(m.followup_60d_utc)
		}

	# 12D: 21 / 60 天抽检（若两项均错过，合并为一次复核邀请，不得一次计成两次成功；失手后须先新迁移并等 7 天；未到期绝不落盘或误挂失手）
	if action == "followup_check":
		if clock_bad or "time_unverified" in m.notes:
			return {"ok": false, "seq": seq, "reason": "time_unverified", "state": str(c.state)}
		if "disputed_pending" in m.notes:
			return {"ok": false, "seq": seq, "reason": "disputed_pending", "state": str(c.state), "notes": m.notes.duplicate()}
		if "needs_recheck" in m.notes or bool(c.get("needs_recheck_transfer", false)):
			return {"ok": false, "seq": seq, "reason": "needs_fresh_transfer_first", "state": str(c.state), "notes": m.notes.duplicate()}
		var gate_fu: int = _effective_due(c, m)
		_backfill_followup_meta(c, m, str(c.state), gate_fu)
		var stage_fu: int = int(m.followup_stage)
		if stage_fu >= 2:
			return {"ok": false, "seq": seq, "reason": "followups_completed", "state": str(c.state)}
		var base_fu: int = int(m.followup_21d_utc) if stage_fu == 0 else int(m.followup_60d_utc)
		var req_fu: int = maxi(base_fu, gate_fu)
		if base_fu <= 0 or now_utc < req_fu:
			return {"ok": false, "seq": seq, "reason": "cooldown_not_elapsed", "remaining_sec": maxi(0, req_fu - now_utc), "state": str(c.state)}
		if not passed:
			entry["pre_slip_state"] = str(c.state)
			entry["pre_slip_peak"] = str(m.get("historical_peak_state", str(c.state)))
			entry["triggered_needs_recheck"] = true
			ledger.evidence_log.append(entry)
			if variant_root != "" and not (variant_root in c.variant_roots_seen):
				c.variant_roots_seen.append(variant_root)
			_add_note(m, "needs_recheck")
			c["needs_recheck_transfer"] = true
			return {"ok": true, "seq": seq, "passed": false, "state": str(c.state), "notes": m.notes.duplicate()}
		var f_res: Dictionary = _apply_followup_pass(c, m, now_utc)
		if not bool(f_res.get("ok", false)):
			f_res["seq"] = seq
			return f_res
		ledger.evidence_log.append(entry)
		if variant_root != "" and not (variant_root in c.variant_roots_seen):
			c.variant_roots_seen.append(variant_root)
		f_res["seq"] = seq
		return f_res

	return {"ok": false, "reason": "unknown_action"}

static func _promote_to_retained_7d(c: Dictionary, m: Dictionary, now_utc: int):
	_remove_note(m, "needs_recheck")
	c["state"] = "retained_7d"
	c["last_activity_utc"] = maxi(int(c.get("last_activity_utc", 0)), now_utc)
	c["stable_utc"] = now_utc
	c["needs_review_bookmark"] = false
	m["stable_utc"] = now_utc
	m["followup_21d_utc"] = now_utc + FOLLOWUP_1_DAYS * DAY_SEC
	m["followup_60d_utc"] = now_utc + FOLLOWUP_2_DAYS * DAY_SEC
	m["followup_stage"] = 0
	m["earliest_retest_utc"] = int(m.followup_21d_utc)
	c["earliest_retest_utc"] = int(m.followup_21d_utc)
	_update_peaks(c, m)

static func _apply_followup_pass(c: Dictionary, m: Dictionary, now_utc: int, gate_override: int = -1) -> Dictionary:
	var due_21: int = int(m.followup_21d_utc)
	var due_60: int = int(m.followup_60d_utc)
	var gate_due: int = gate_override if gate_override >= 0 else maxi(int(m.earliest_retest_utc), int(c.get("earliest_retest_utc", 0)))
	var eff_21: int = maxi(due_21, gate_due)
	var eff_60: int = maxi(due_60, gate_due)
	var both_overdue: bool = due_21 > 0 and due_60 > 0 and now_utc >= eff_60 and int(m.followup_stage) == 0
	if both_overdue:
		# 合并两次过期抽检：历史两项记为已过期并合并，本次仅记一次有效复核，并将下一轮 60d 抽检起点推至 now_utc + 60d 防止同日连跳
		_remove_note(m, "needs_recheck")
		m["merged_expired_checks"] = int(m.merged_expired_checks) + 2
		c["state"] = "retained_21d"
		m["followup_stage"] = 1
		var next_60: int = now_utc + FOLLOWUP_2_DAYS * DAY_SEC
		m["followup_60d_utc"] = next_60
		m["earliest_retest_utc"] = next_60
		c["earliest_retest_utc"] = next_60
		c["last_activity_utc"] = maxi(int(c.get("last_activity_utc", 0)), now_utc)
		c["needs_review_bookmark"] = false
		_update_peaks(c, m)
		return {
			"ok": true,
			"passed": true,
			"mode": "followup_merged",
			"merged_two_expired": true,
			"counted_successes": 1,
			"state": str(c.state)
		}
	if int(m.followup_stage) == 0:
		if due_21 <= 0 or now_utc < eff_21:
			return {"ok": false, "reason": "cooldown_not_elapsed", "remaining_sec": maxi(0, eff_21 - now_utc), "state": str(c.state)}
		_remove_note(m, "needs_recheck")
		c["state"] = "retained_21d"
		m["followup_stage"] = 1
		var next_60_s0: int = maxi(due_60, gate_due)
		m["earliest_retest_utc"] = next_60_s0
		c["earliest_retest_utc"] = next_60_s0
		c["last_activity_utc"] = maxi(int(c.get("last_activity_utc", 0)), now_utc)
		c["needs_review_bookmark"] = false
		_update_peaks(c, m)
		return {"ok": true, "passed": true, "mode": "followup_21d_passed", "state": str(c.state)}
	if int(m.followup_stage) == 1:
		if due_60 <= 0 or now_utc < eff_60:
			return {"ok": false, "reason": "cooldown_not_elapsed", "remaining_sec": maxi(0, eff_60 - now_utc), "state": str(c.state)}
		_remove_note(m, "needs_recheck")
		c["state"] = "retained_60d"
		m["followup_stage"] = 2
		m["earliest_retest_utc"] = 0
		c["earliest_retest_utc"] = 0
		c["last_activity_utc"] = maxi(int(c.get("last_activity_utc", 0)), now_utc)
		c["needs_review_bookmark"] = false
		_update_peaks(c, m)
		return {"ok": true, "passed": true, "mode": "followup_60d_passed", "state": str(c.state)}
	return {"ok": false, "reason": "followups_completed", "state": str(c.state)}

static func _update_peaks(c: Dictionary, m: Dictionary):
	var cur: String = str(c.get("state", "unseen"))
	var peak: String = str(m.get("historical_peak_state", "unseen"))
	if _state_rank(cur) > _state_rank(peak):
		m["historical_peak_state"] = cur
	m["current_effective_state"] = cur

# 由隔离盲测控制器提交后同步 12D 间隔复测元数据（复用共享状态推进，不重复写入 evidence_log）
static func sync_from_blind_submission(ledger: Dictionary, cluster_id: String, passed: bool, hint_level: String = "none", now_utc: int = -1, prev_state: String = "", prev_earliest: int = -1, prev_needs_recheck: bool = false, prev_disputed_pending: bool = false) -> Dictionary:
	ensure_portfolio_fields(ledger)
	if not Learning.CORE_CLUSTERS.has(cluster_id):
		return {"ok": false, "reason": "unknown_cluster"}
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var c: Dictionary = Learning.ensure_cluster(ledger, cluster_id)
	var had_meta: bool = ledger.has("cluster_meta") and ledger.cluster_meta is Dictionary and ledger.cluster_meta.has(cluster_id) and ledger.cluster_meta[cluster_id] is Dictionary
	var m: Dictionary
	if not had_meta and prev_state != "":
		var pre_snap := {
			"state": prev_state,
			"stable_utc": int(c.get("stable_utc", 0)),
			"earliest_retest_utc": prev_earliest if prev_earliest >= 0 else int(c.get("earliest_retest_utc", 0)),
			"last_activity_utc": int(c.get("last_activity_utc", 0)),
			"time_unverified": bool(c.get("time_unverified", false)),
			"needs_recheck_transfer": prev_needs_recheck
		}
		m = Learning.ensure_cluster_meta_defaults(ledger, cluster_id, pre_snap, int(c.get("last_activity_utc", 0)))
	else:
		m = ensure_cluster_meta(ledger, cluster_id)
	var latest_e: Dictionary = _latest_cluster_entry(ledger, cluster_id)
	if not latest_e.is_empty() and bool(latest_e.get("disputed", false)) and str(latest_e.get("dispute_kind", "")) == "":
		_add_note(m, "disputed_pending")
		if str(latest_e.get("exposure", "")) == "blind_reserved":
			m["disputed_requires_blind"] = true
		_update_peaks(c, m)
		return {"ok": false, "reason": "disputed_evidence_paused", "mode": "disputed_blocked", "state": str(c.state)}
	var clock_bad: bool = _check_clock_anomaly(m, now_utc, maxi(0, ledger.evidence_log.size() - 1), int(c.get("last_activity_utc", 0)))
	if hint_level == "full_solution":
		m["last_targeted_teaching_utc"] = maxi(int(m.last_targeted_teaching_utc), now_utc)
		var anchor: int = maxi(int(m.last_valid_transfer_utc), int(m.last_targeted_teaching_utc))
		var fs_s_rank: int = _state_rank(str(c.state))
		if anchor > 0 and ((fs_s_rank >= _state_rank("can_transfer") and fs_s_rank < _state_rank("retained_60d")) or "needs_recheck" in m.notes):
			var cur_due_s: int = maxi(int(m.earliest_retest_utc), int(c.get("earliest_retest_utc", 0)))
			var next_due: int = maxi(cur_due_s, anchor + RETEST_DELAY_DAYS * DAY_SEC)
			m["earliest_retest_utc"] = next_due
			c["earliest_retest_utc"] = next_due
		_update_peaks(c, m)
		return {"ok": true, "mode": "targeted_teaching", "state": str(c.state)}
	var eff_prev: String = prev_state if prev_state != "" else str(c.get("state", "unseen"))
	var cur_st: String = str(c.get("state", "unseen"))
	var earliest: int = prev_earliest if prev_earliest >= 0 else maxi(int(m.get("earliest_retest_utc", 0)), int(c.get("earliest_retest_utc", 0)))
	if not passed:
		if cur_st in ["can_transfer", "retained_7d", "retained_21d"] and earliest > 0 and now_utc >= earliest:
			_add_note(m, "needs_recheck")
			c["needs_recheck_transfer"] = true
			if ledger.evidence_log is Array and not ledger.evidence_log.is_empty():
				var last_ev = ledger.evidence_log[-1]
				if last_ev is Dictionary and str(last_ev.get("cluster_id", "")) == cluster_id and not bool(last_ev.get("independent", true)):
					last_ev["triggered_needs_recheck"] = true
		_update_peaks(c, m)
		return {"ok": true, "mode": "failed_check", "state": str(c.state)}
	# 契约 26 §2：若刚刚记录的盲测项为同构重复 variant_root，严禁越权绕过 LearningEngine 清除 needs_recheck/disputed_pending 或晋升留存态
	if not latest_e.is_empty() and bool(latest_e.get("isomorphic_practice_only", false)):
		_update_peaks(c, m)
		return {"ok": false, "reason": "isomorphic_variant_practice_only", "mode": "isomorphic_blocked", "state": str(c.state)}
	var had_disputed: bool = prev_disputed_pending or ("disputed_pending" in m.notes)
	# 12:73 / 12B:48：全新未见盲测题独立通过后解除早先争议暂缓标记
	_remove_note(m, "disputed_pending")
	m["disputed_requires_blind"] = false
	# 时钟异常时绝不推进间隔留存态，并把 c.state 回滚到提交前的 eff_prev（防止 LearningEngine 在未知 meta 下提前晋升；不依赖时钟间隔的 mastered 不回滚）
	if clock_bad or "time_unverified" in m.notes:
		if _state_rank(eff_prev) >= _state_rank("can_transfer") and _state_rank(cur_st) > _state_rank(eff_prev) and cur_st != "mastered":
			c["state"] = eff_prev
			if earliest > 0:
				c["earliest_retest_utc"] = earliest
		if cur_st == "mastered" and not had_disputed and not (prev_needs_recheck or "needs_recheck" in m.notes):
			_backfill_followup_meta(c, m, "mastered", 0)
			_update_peaks(c, m)
			return {"ok": true, "mode": "mastered_verified", "state": "mastered"}
		_update_peaks(c, m)
		return {"ok": false, "reason": "time_unverified", "mode": "clock_blocked", "state": str(c.state)}
	# 12D:14,40 / 12:27：失手线恢复或争议后新题复核，本轮仅消费于复核迁移并顺延 7 天等待，绝不同题直跳 retained_* 或 mastered
	if (prev_needs_recheck or "needs_recheck" in m.notes or had_disputed) and _state_rank(eff_prev) >= _state_rank("can_transfer"):
		_remove_note(m, "needs_recheck")
		c["needs_recheck_transfer"] = false
		if _state_rank(cur_st) > _state_rank(eff_prev):
			c["state"] = eff_prev
		m["last_valid_transfer_utc"] = maxi(int(m.last_valid_transfer_utc), now_utc)
		if _state_rank(str(c.state)) < _state_rank("retained_60d"):
			var anc_rec: int = maxi(int(m.last_valid_transfer_utc), int(m.last_targeted_teaching_utc))
			var cur_due_r: int = maxi(int(m.earliest_retest_utc), int(c.get("earliest_retest_utc", 0)))
			var due_rec: int = maxi(cur_due_r, anc_rec + RETEST_DELAY_DAYS * DAY_SEC)
			m["earliest_retest_utc"] = due_rec
			c["earliest_retest_utc"] = due_rec
		_update_peaks(c, m)
		var rec_mode: String = "dispute_reverified_rescheduled" if (had_disputed and not (prev_needs_recheck or "needs_recheck" in m.notes)) else "recheck_transfer_rescheduled"
		return {"ok": true, "mode": rec_mode, "state": str(c.state)}
	# 12D:39 / 契约22：若本轮综合评量已达成 mastered，立即收束退场，绝不落入 retained_7d/21d 抽检分支被误降级
	if cur_st == "mastered":
		_backfill_followup_meta(c, m, "mastered", 0)
		_update_peaks(c, m)
		return {"ok": true, "mode": "mastered_verified", "state": "mastered"}
	# 通过盲测：依据提交前状态 eff_prev 同步 7 日稳定点或 21/60 日抽检元数据
	if eff_prev == "can_transfer" and earliest > 0 and now_utc >= earliest:
		_promote_to_retained_7d(c, m, now_utc)
		return {"ok": true, "mode": "delayed_retest_passed", "state": str(c.state)}
	if eff_prev in ["retained_7d", "retained_21d"]:
		# 若 LearningEngine 此前未同步 m.followup_*，或刚在同次提交中先行把 m.followup_stage/60d 推进到下一档，均按提交前状态 eff_prev 精确对齐后再走共享抽检推进
		_backfill_followup_meta(c, m, eff_prev, earliest)
		if eff_prev == "retained_7d" and int(c.get("stable_utc", 0)) > 0:
			var sb_r7: int = int(c.get("stable_utc", 0))
			m["stable_utc"] = sb_r7
			m["followup_21d_utc"] = sb_r7 + FOLLOWUP_1_DAYS * DAY_SEC
			m["followup_60d_utc"] = sb_r7 + FOLLOWUP_2_DAYS * DAY_SEC
		m["followup_stage"] = 0 if eff_prev == "retained_7d" else 1
		var f_sync: Dictionary = _apply_followup_pass(c, m, now_utc, earliest)
		if bool(f_sync.get("ok", false)):
			return f_sync
		# 若未到 21/60 日真实抽检期，绝不让 c.state 越级残留与 m.followup_stage 脱节
		if _state_rank(str(c.get("state", "unseen"))) > _state_rank(eff_prev):
			c["state"] = eff_prev
			c["earliest_retest_utc"] = int(m.earliest_retest_utc)
		_update_peaks(c, m)
		return f_sync
	# 常规独立迁移或新通过：同步最后有效迁移时间与 7 日复测锚点
	m["last_valid_transfer_utc"] = maxi(int(m.last_valid_transfer_utc), now_utc)
	if str(c.get("state", "")) == "can_transfer" and int(c.get("earliest_retest_utc", 0)) > 0:
		m["earliest_retest_utc"] = maxi(int(m.earliest_retest_utc), int(c.earliest_retest_utc))
	_update_peaks(c, m)
	return {"ok": true, "mode": "synced", "state": str(c.state)}

# 12B: 家长争议标注与按时间顺序重算有效掌握态（不删除原日期、不倒填首答、不收回已获纪念物）
static func file_parent_dispute(ledger: Dictionary, seq: int, kind: String, reason: String = "", now_utc: int = -1) -> Dictionary:
	ensure_portfolio_fields(ledger)
	if not DISPUTE_LABELS.has(kind):
		return {"ok": false, "reason": "invalid_dispute_kind"}
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var target: Dictionary = {}
	for e in ledger.evidence_log:
		if e is Dictionary and int(e.get("seq", -1)) == seq:
			target = e
			break
	if target.is_empty():
		return {"ok": false, "reason": "seq_not_found"}

	var cid: String = str(target.get("cluster_id", ""))
	var filed_after_seq: int = seq
	if ledger.evidence_log is Array and not ledger.evidence_log.is_empty() and ledger.evidence_log[-1] is Dictionary:
		filed_after_seq = maxi(seq, int(ledger.evidence_log[-1].get("seq", ledger.evidence_log.size())))
	var dispute_rec := {
		"seq": seq,
		"cluster_id": cid,
		"kind": kind,
		"reason": reason,
		"filed_utc": now_utc,
		"filed_after_seq": filed_after_seq,
		"original_utc": int(target.get("utc", 0)),
		"original_independent": bool(target.get("independent", false))
	}
	ledger.disputes.append(dispute_rec)
	target["disputed"] = true
	target["dispute_kind"] = kind
	target["dispute_reason"] = reason
	if kind in ["adult_hinted", "accidental_touch"] and Learning.is_effective_passing_evidence(target):
		target["dispute_filed_after_seq"] = filed_after_seq
	else:
		target.erase("dispute_filed_after_seq")

	var recalc: Dictionary = recalculate_cluster(ledger, cid)
	return {"ok": true, "dispute": dispute_rec, "recalculated": recalc}

static func recalculate_cluster(ledger: Dictionary, cluster_id: String) -> Dictionary:
	ensure_portfolio_fields(ledger)
	if not Learning.CORE_CLUSTERS.has(cluster_id):
		return {"ok": false}
	var c: Dictionary = Learning.ensure_cluster(ledger, cluster_id)
	var m: Dictionary = ensure_cluster_meta(ledger, cluster_id)
	# 保留历史最高态（12B/12D：历史成就与当前可证明范围分列）
	var old_peak: String = str(m.get("historical_peak_state", str(c.get("state", "unseen"))))
	if _state_rank(str(c.get("state", "unseen"))) > _state_rank(old_peak):
		old_peak = str(c.get("state", "unseen"))

	var independent_blind_families := {}
	var seen_roots := {}
	var rebuilt_roots: Array = []
	var rebuilt_public_seen: Array = []
	var rebuilt_families: Array = []
	var rebuilt_transfers: Array = []
	var rebuilt_comp_passes: Array = []
	var recent_public_window: Array = []
	var seen_public_items := {}
	var valid_indep_count: int = 0
	var has_disputed_hint: bool = false
	var dispute_requires_blind: bool = false
	var dispute_gate_seq: int = 0
	var last_blind_valid_utc: int = 0
	var last_teach_utc: int = 0
	var prev_ts: int = 0
	# 时钟异常按日志序号与时间轴双重推进：after_seq 精确拦截时钟回拨之后的一切新日志（即使回拨后的时间仍 <= prev_utc），同时绝不回溯抹去回拨前已合法取得的 retained_7d/21d
	var earliest_anom_prev: int = 0
	var earliest_anom_seq: int = -1
	for anom in m.get("clock_anomalies", []):
		if anom is Dictionary:
			var pv: int = int(anom.get("prev_utc", 0))
			if pv > 0 and (earliest_anom_prev == 0 or pv < earliest_anom_prev):
				earliest_anom_prev = pv
			var aseq: int = int(anom.get("after_seq", -1))
			if aseq >= 0 and (earliest_anom_seq < 0 or aseq < earliest_anom_seq):
				earliest_anom_seq = aseq
	var clock_anomalous: bool = false
	var eff_state: String = "unseen"
	var rep_due: int = 0
	var rep_stable: int = 0
	var rep_21d: int = 0
	var rep_60d: int = 0
	var rep_stage: int = 0
	var rep_needs_recheck: bool = false

	# 12B/12C/契约26: 复用单源 Learning.normalize_evidence_entry 顺序重放日志，同步防同构刷题、防时钟倒退、解除已核实争议并重建认证字段
	for e in ledger.evidence_log:
		if not (e is Dictionary) or str(e.get("cluster_id", "")) != cluster_id:
			continue
		var norm: Dictionary = Learning.normalize_evidence_entry(e, seen_roots, seen_public_items)
		var vr_e: String = str(norm.vr)
		if bool(norm.added_root):
			rebuilt_roots.append(vr_e)
		if bool(norm.added_pub):
			rebuilt_public_seen.append(vr_e)
		var act_n: String = str(norm.action)
		var e_seq: int = int(e.get("seq", 0))
		if bool(norm.get("sets_dispute_gate", false)):
			has_disputed_hint = true
			if bool(norm.is_blind):
				dispute_requires_blind = true
			dispute_gate_seq = maxi(dispute_gate_seq, int(e.get("dispute_filed_after_seq", e_seq)))
		if act_n == "skip" or act_n == "pending_dispute":
			continue
		var ts: int = int(e.get("utc", 0))
		if (earliest_anom_seq >= 0 and e_seq > earliest_anom_seq) or (prev_ts > 0 and ts > 0 and ts < prev_ts) or (earliest_anom_seq < 0 and earliest_anom_prev > 0 and ts > earliest_anom_prev):
			clock_anomalous = true
		elif ts > prev_ts:
			prev_ts = ts
		if act_n == "teaching":
			last_teach_utc = maxi(last_teach_utc, ts)
			if _state_rank(eff_state) < _state_rank("practiced"):
				eff_state = "practiced"
			if (_state_rank(eff_state) >= _state_rank("can_transfer") and _state_rank(eff_state) < _state_rank("retained_60d")) or rep_needs_recheck:
				var anc_h: int = maxi(last_blind_valid_utc, last_teach_utc)
				rep_due = maxi(rep_due, anc_h + RETEST_DELAY_DAYS * DAY_SEC)
			# 12:34 / 12B:47,53：仅正式非盲测独立考查中请求解法（且非争议前下游被隔离记录）占入 5 题独立窗口；纯教学与 self_practice 绝不混入
			var t_beh: String = str(norm.get("beh", ""))
			var gated_downstream_teach: bool = (not bool(norm.get("sets_dispute_gate", false))) and has_disputed_hint and e_seq <= dispute_gate_seq
			if not gated_downstream_teach and not bool(norm.is_blind) and not (t_beh in ["targeted_teaching", "self_practice"]):
				if Learning.push_public_window_slot(recent_public_window, bool(norm.is_new_pub), false, ""):
					if _state_rank(eff_state) < _state_rank("independent"):
						eff_state = "independent"
					if has_disputed_hint and not dispute_requires_blind:
						has_disputed_hint = false
			continue

		# 12B:41,48：争议提出之前已落盘的下游记录（含盲测与公开练习）仅保留已曝光根与历史作品，绝不清除争议暂缓、污染窗口或倒填认证
		if has_disputed_hint and e_seq <= dispute_gate_seq:
			continue
		var beh: String = str(norm.beh)
		var eff_indep: bool = bool(norm.eff_indep)
		var fam: String = str(e.get("family_id", str(e.get("item_id", ""))))
		var it_id: String = str(e.get("item_id", ""))
		if bool(norm.is_blind):
			var is_new_vr: bool = bool(norm.is_new_vr)
			if not eff_indep:
				if _state_rank(eff_state) < _state_rank("practiced"):
					eff_state = "practiced"
				if _state_rank(eff_state) >= _state_rank("can_transfer") and _state_rank(eff_state) < _state_rank("retained_60d") and rep_due > 0 and ts >= rep_due:
					rep_needs_recheck = true
				continue
			# 契约 26 §2：同构/重复 variant_root（含退出曝光/同族拒收后重交）硬拒绝，绝不计入 valid_indep_count、last_blind_valid_utc 或推进任何认证状态
			if not is_new_vr:
				continue
			valid_indep_count += 1
			last_blind_valid_utc = maxi(last_blind_valid_utc, ts)
			# 12:27 / 12B:48 / 12D:14,40：争议提出后的全新未见盲测独立通过解除争议暂缓，且在 can_transfer 及以上时仅消费于复核迁移（单题单阶段）
			var cleared_dispute_now: bool = has_disputed_hint
			has_disputed_hint = false
			dispute_requires_blind = false
			var is_new_fam: bool = fam != "" and not independent_blind_families.has(fam)
			if is_new_fam:
				independent_blind_families[fam] = true
				rebuilt_families.append(fam)
				if it_id != "" and not (it_id in rebuilt_transfers):
					rebuilt_transfers.append(it_id)
			var promoted_retention: bool = false
			if _state_rank(eff_state) < _state_rank("can_transfer"):
				if independent_blind_families.size() >= 2:
					eff_state = "can_transfer"
					rep_due = maxi(last_blind_valid_utc, last_teach_utc) + RETEST_DELAY_DAYS * DAY_SEC
					promoted_retention = true
				else:
					eff_state = "independent"
			elif rep_needs_recheck or cleared_dispute_now:
				rep_needs_recheck = false
				if _state_rank(eff_state) < _state_rank("retained_60d"):
					rep_due = maxi(rep_due, maxi(last_blind_valid_utc, last_teach_utc) + RETEST_DELAY_DAYS * DAY_SEC)
				promoted_retention = true
			elif eff_state == "can_transfer" and not clock_anomalous and rep_due > 0 and ts >= rep_due and beh != "transfer":
				eff_state = "retained_7d"
				rep_stable = ts
				rep_21d = ts + FOLLOWUP_1_DAYS * DAY_SEC
				rep_60d = ts + FOLLOWUP_2_DAYS * DAY_SEC
				rep_stage = 0
				rep_due = rep_21d
				promoted_retention = true
			elif eff_state in ["retained_7d", "retained_21d"] and not clock_anomalous and beh != "transfer":
				var eff_21_r: int = maxi(rep_21d, rep_due)
				var eff_60_r: int = maxi(rep_60d, rep_due)
				if rep_stage == 0 and rep_60d > 0 and ts >= eff_60_r:
					eff_state = "retained_21d"
					rep_stage = 1
					rep_60d = ts + FOLLOWUP_2_DAYS * DAY_SEC
					rep_due = rep_60d
					promoted_retention = true
				elif rep_stage == 0 and rep_21d > 0 and ts >= eff_21_r:
					eff_state = "retained_21d"
					rep_stage = 1
					rep_due = maxi(rep_60d, rep_due)
					promoted_retention = true
				elif rep_stage == 1 and rep_60d > 0 and ts >= eff_60_r:
					eff_state = "retained_60d"
					rep_stage = 2
					rep_due = 0
					promoted_retention = true
			# 12D：综合评量不受 retained_7d/21d 分支遮蔽，稳定后累计两套未见综合评量即可重建 mastered
			if not promoted_retention and _state_rank(eff_state) >= _state_rank("retained_7d") and _state_rank(eff_state) < _state_rank("mastered") and bool(e.get("comprehensive_verified", false)):
				if not (vr_e in rebuilt_comp_passes):
					rebuilt_comp_passes.append(vr_e)
				if rebuilt_comp_passes.size() >= 2:
					eff_state = "mastered"
					rep_stage = 2
					rep_due = 0
		else:
			if _state_rank(eff_state) < _state_rank("practiced"):
				eff_state = "practiced"
			var is_new_p: bool = bool(norm.is_new_pub)
			if eff_indep and is_new_p:
				valid_indep_count += 1
			# 12D:11 / 12:29,34 / 12B:48：独立窗口必须满 5 道不同适级未见新题且至少 4 道成功并跨 >=2 题型族；非盲测争议在重建窗口后解除暂缓
			if Learning.push_public_window_slot(recent_public_window, is_new_p, eff_indep, fam):
				if _state_rank(eff_state) < _state_rank("independent"):
					eff_state = "independent"
				if has_disputed_hint and not dispute_requires_blind:
					has_disputed_hint = false

	if _state_rank(eff_state) > _state_rank(old_peak):
		old_peak = eff_state
	m["historical_peak_state"] = old_peak
	m["current_effective_state"] = eff_state
	m["last_valid_transfer_utc"] = last_blind_valid_utc
	m["last_targeted_teaching_utc"] = last_teach_utc
	m["stable_utc"] = rep_stable
	m["followup_21d_utc"] = rep_21d
	m["followup_60d_utc"] = rep_60d
	m["followup_stage"] = rep_stage
	m["earliest_retest_utc"] = rep_due
	c["state"] = eff_state
	c["stable_utc"] = rep_stable
	c["earliest_retest_utc"] = rep_due
	c["needs_recheck_transfer"] = rep_needs_recheck
	c["public_window"] = recent_public_window.duplicate(true)
	# 12B:13,37,43,48 / 12D:35：public_items_seen 严格单调只增不减，保留已曝光、手滑、教学、复玩与争议前旧题
	var merged_pub_seen: Array = []
	var merged_pub_map := {}
	for existing_pk in c.get("public_items_seen", []):
		var spk := str(existing_pk)
		if spk != "" and not merged_pub_map.has(spk):
			merged_pub_map[spk] = true
			merged_pub_seen.append(spk)
	for rb_pk in rebuilt_public_seen:
		var rspk := str(rb_pk)
		if rspk != "" and not merged_pub_map.has(rspk):
			merged_pub_map[rspk] = true
			merged_pub_seen.append(rspk)
	c["public_items_seen"] = merged_pub_seen
	# 契约 26 §2 / 12C#4：variant_roots_seen 严格单调只增不减，保留退出曝光、同族拒收、错触与未决争议的已见盲测根
	var merged_roots: Array = []
	var merged_map := {}
	for existing_vr in c.get("variant_roots_seen", []):
		var sv := str(existing_vr)
		if sv != "" and not merged_map.has(sv):
			merged_map[sv] = true
			merged_roots.append(sv)
	for rb_vr in rebuilt_roots:
		var rsv := str(rb_vr)
		if rsv != "" and not merged_map.has(rsv):
			merged_map[rsv] = true
			merged_roots.append(rsv)
	c["variant_roots_seen"] = merged_roots
	c["families_seen"] = rebuilt_families
	c["transfers_passed"] = rebuilt_transfers
	c["comprehensive_passes"] = rebuilt_comp_passes
	if rep_needs_recheck:
		_add_note(m, "needs_recheck")
	else:
		_remove_note(m, "needs_recheck")
	m["disputed_requires_blind"] = has_disputed_hint and dispute_requires_blind
	if has_disputed_hint:
		_add_note(m, "disputed_pending")
		if last_teach_utc > 0 and rep_due <= 0 and _state_rank(eff_state) >= _state_rank("can_transfer") and _state_rank(eff_state) < _state_rank("retained_60d"):
			var anchor: int = maxi(last_blind_valid_utc, last_teach_utc)
			m["earliest_retest_utc"] = anchor + RETEST_DELAY_DAYS * DAY_SEC
			c["earliest_retest_utc"] = int(m.earliest_retest_utc)
	else:
		_remove_note(m, "disputed_pending")

	return {
		"ok": true,
		"cluster_id": cluster_id,
		"historical_peak_state": old_peak,
		"current_effective_state": eff_state,
		"valid_independent_count": valid_indep_count,
		"blind_family_count": independent_blind_families.size(),
		"notes": m.notes.duplicate()
	}

# 12D: 同一天十件事到期 -> 默认主动只给 1 件邀请，其余收在可选队列，不显示催促逾期天数
static func build_review_queue(ledger: Dictionary, now_utc: int = -1) -> Dictionary:
	ensure_portfolio_fields(ledger)
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var focus: String = str(ledger.get("family_focus", "balanced"))
	var last_cid: String = str(ledger.get("last_review_cluster", ""))
	var eligible: Array = []

	for cid in Learning.CORE_CLUSTERS.keys():
		var c: Dictionary = ledger.clusters.get(cid, {})
		if c.is_empty():
			continue
		var m: Dictionary = ensure_cluster_meta(ledger, cid)
		if _is_review_blocked(c, m):
			continue
		var st: String = str(c.get("state", "unseen"))
		if st in ["retained_60d", "mastered"]:
			_backfill_followup_meta(c, m, st, 0)
			continue
		var due: int = _effective_due(c, m)
		if due > 0 and now_utc >= due and _state_rank(st) >= _state_rank("can_transfer"):
			_backfill_followup_meta(c, m, st, due)
			if int(m.get("followup_stage", 0)) >= 2:
				continue
			var domain: String = str(Learning.CORE_CLUSTERS[cid].domain)
			var due_21: int = int(m.get("followup_21d_utc", 0))
			var due_60: int = int(m.get("followup_60d_utc", 0))
			var merged: bool = due_21 > 0 and due_60 > 0 and now_utc >= due_60 and int(m.get("followup_stage", 0)) == 0
			eligible.append({
				"cluster_id": cid,
				"label": str(Learning.CORE_CLUSTERS[cid].label),
				"domain": domain,
				"state": st,
				"due_utc": due,
				"merged_overdue": merged,
				"focus_match": (focus != "balanced" and domain == focus),
				"was_last_shown": cid == last_cid
			})

	eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		# 家庭关注方向仅微调合适候选之间的顺序；同时间到期优先上次未出现的动作
		if int(a.due_utc) != int(b.due_utc):
			return int(a.due_utc) < int(b.due_utc)
		if bool(a.focus_match) != bool(b.focus_match):
			return bool(a.focus_match)
		if bool(a.was_last_shown) != bool(b.was_last_shown):
			return not bool(a.was_last_shown)
		return str(a.cluster_id) < str(b.cluster_id)
	)

	var primary: Dictionary = eligible[0] if not eligible.is_empty() else {}
	var optional: Array = eligible.slice(1) if eligible.size() > 1 else []
	return {
		"primary_invite": primary,
		"optional_queue": optional,
		"total_due": eligible.size()
	}

# 12D: 「为什么今天没给我测」自然语言解释
static func explain_why_not_tested(ledger: Dictionary, cluster_id: String, now_utc: int = -1) -> String:
	ensure_portfolio_fields(ledger)
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var info: Dictionary = Learning.CORE_CLUSTERS.get(cluster_id, {"label": cluster_id})
	var label: String = str(info.get("label", cluster_id))
	var c: Dictionary = ledger.clusters.get(cluster_id, {})
	if c.is_empty() or str(c.get("state", "unseen")) == "unseen":
		return "「%s」还没有遇到过，不用着急测评；等冒险或工坊里自然遇到时再一起看。" % label
	var m: Dictionary = ensure_cluster_meta(ledger, cluster_id)
	var notes: Array = m.get("notes", [])
	if "time_unverified" in notes or bool(c.get("time_unverified", false)):
		return "「%s」的本地时钟出现过倒退，当前标为「时间待确认」。你仍可以照常练习与冒险，只是暂不以这段间隔发证。" % label
	if "disputed_pending" in notes:
		return "「%s」有一条记录正在复核（例如当时有大人提醒），复核完成前先暂缓新的复测邀请，其他学科照常。" % label
	var st: String = str(c.get("state", "unseen"))
	if st in ["retained_60d", "mastered"] or int(m.get("followup_stage", 0)) >= 2:
		_backfill_followup_meta(c, m, st, 0)
		return "「%s」已完成两轮长效抽检，无需反复刷题，等以后复杂作品自然带出这个方法即可。" % label
	if "needs_recheck" in notes or bool(c.get("needs_recheck_transfer", false)):
		return "「%s」上次复核遇到卡壳（需要再看这一步），暂不发间隔复测邀请；先在新情境独立展示一次，再隔 7 整日复核。" % label
	if _state_rank(st) >= _state_rank("can_transfer"):
		var due: int = _effective_due(c, m)
		if due > now_utc:
			var remain_h: int = int(ceil(float(due - now_utc) / 3600.0))
			var remain_d: int = remain_h / 24
			var rem_h_part: int = remain_h % 24
			if int(m.get("last_targeted_teaching_utc", 0)) >= int(m.get("last_valid_transfer_utc", 0)) and int(m.get("last_targeted_teaching_utc", 0)) > 0:
				return "这个方法你刚一起看过完整演示，我们留足间隔再试（还差约 %d 天 %d 小时），下次不看图也能自己想出来吗？" % [remain_d, rem_h_part]
			return "「%s」已经在两个新情境里用过啦！再隔约 %d 天 %d 小时满整日后，我会带一张没见过的新委托来请你试。" % [label, remain_d, rem_h_part]
		if due > 0 and now_utc >= due:
			return "「%s」已经满足间隔，今天随时可以从手册里接一次新的未见复测，也可以今天先跳过，不影响任何冒险或称号。" % label
	return "「%s」目前处在「%s」阶段，还可以先在不同情境里多试两次独立迁移。" % [label, str(STATE_LABELS.get(st, st))]

# 12B: 30 核心能力簇星图总览（五大学科分组）
static func get_star_map_summary(ledger: Dictionary, now_utc: int = -1) -> Dictionary:
	ensure_portfolio_fields(ledger)
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var by_domain := {"math": [], "chinese": [], "english": [], "science": [], "logic": []}
	var state_counts := {}
	for st in Learning.STATE_ORDER:
		state_counts[st] = 0
	for cid in Learning.CORE_CLUSTERS.keys():
		var info: Dictionary = Learning.CORE_CLUSTERS[cid]
		var dom: String = str(info.domain)
		var c: Dictionary = ledger.clusters.get(cid, {})
		var m: Dictionary = ensure_cluster_meta(ledger, cid)
		var st: String = str(c.get("state", "unseen"))
		var peak: String = str(m.get("historical_peak_state", st))
		if _state_rank(st) > _state_rank(peak):
			peak = st
		state_counts[st] = int(state_counts.get(st, 0)) + 1
		var notes_sm: Array = m.get("notes", [])
		var blocked_sm: bool = _is_review_blocked(c, m)
		var due: int = 0 if st in ["retained_60d", "mastered"] else _effective_due(c, m)
		by_domain[dom].append({
			"cluster_id": cid,
			"label": str(info.label),
			"domain": dom,
			"state": st,
			"state_label": str(STATE_LABELS.get(st, st)),
			"historical_peak": peak,
			"notes": notes_sm.duplicate(),
			"due_ready": (not blocked_sm) and due > 0 and now_utc >= due and _state_rank(st) >= _state_rank("can_transfer") and _state_rank(st) < _state_rank("retained_60d") and int(m.get("followup_stage", 0)) < 2,
			"needs_bookmark": bool(c.get("needs_review_bookmark", false)),
			"transfers": c.get("transfers_passed", []).size()
		})
	return {
		"total_clusters": Learning.CORE_CLUSTERS.size(),
		"by_domain": by_domain,
		"state_counts": state_counts
	}

# 12B: 收集孩子作品夹（零盲测题泄露，严格遵守自选展示范围）
static func collect_child_works(book) -> Array:
	var works: Array = []
	if book == null:
		return works
	var p: Dictionary = book.profile()
	var ledger: Dictionary = ensure_portfolio_fields(p.learning_ledger)
	var vis_map: Dictionary = ledger.works_visibility
	var lw: Dictionary = p.get("living_world", {})

	var po: Dictionary = lw.get("post_office", {})
	for oid in po.get("completed_orders", {}).keys():
		var wid := "WORK_PO_" + str(oid)
		works.append({
			"work_id": wid,
			"source": "纸船邮局",
			"title": "邮局委托 %s 航线记录" % str(oid),
			"detail": "已完成试航与实寄，按原方案可再次回放。",
			"visibility": str(vis_map.get(wid, "portfolio"))
		})
	var custom_po: Array = po.get("custom_puzzles", [])
	for idx in custom_po.size():
		var cp: Dictionary = custom_po[idx]
		var wid := "WORK_POC_" + str(idx + 1)
		var caps: Array = cp.get("capacities", cp.get("boats", []))
		var items: Array = cp.get("items", cp.get("boxes", []))
		var is_solv: bool = bool(cp.get("solvable", cp.get("feasible", false)))
		var is_exh: bool = bool(cp.get("exhaustive", true))
		var verdict_txt: String = "可行" if is_solv else ("已证明无解" if is_exh else "超出穷举上限（未证明无解）")
		works.append({
			"work_id": wid,
			"source": "邮局自创题",
			"title": str(cp.get("title", "自创装箱单 #%d" % (idx + 1))),
			"detail": "船舱 %s / 货物 %s（%s）" % [str(caps), str(items), verdict_txt],
			"visibility": str(vis_map.get(wid, "portfolio"))
		})

	var ps: Dictionary = p.get("portfolio_studio", {})
	var saved_pats: Array = ps.get("pattern_studio", {}).get("saved_patterns", [])
	for pat in saved_pats:
		if not (pat is Dictionary):
			continue
		var wid := "WORK_PAT_" + str(pat.get("id", ""))
		works.append({
			"work_id": wid,
			"source": "05E自创图样",
			"title": str(pat.get("title", "未命名木框图样")),
			"detail": "窗位 %d 扇 · 合法铺法 %d 种 · 盲试记录 %d 次" % [pat.get("windows", []).size(), int(pat.get("solution_count", 0)), int(pat.get("blind_attempt_count", 0))],
			"visibility": str(vis_map.get(wid, str(pat.get("visibility", "portfolio"))))
		})

	var wb_entries: Dictionary = ps.get("wishbook", {}).get("entries", {})
	for eid in wb_entries.keys():
		var rec: Dictionary = wb_entries[eid]
		if str(rec.get("status", "blank")) == "blank":
			continue
		var wid := "WORK_WB_" + str(eid)
		works.append({
			"work_id": wid,
			"source": "六年愿望册",
			"title": str(rec.get("title", eid)),
			"detail": "版本 v%d · 试用反馈：%s" % [int(rec.get("version", 1)), str(rec.get("last_peer_note", "等待试用"))],
			"visibility": str(vis_map.get(wid, "portfolio"))
		})

	var nm: Dictionary = lw.get("night_market", {})
	if not nm.get("installed_facilities", []).is_empty():
		var wid := "WORK_X06_STREET"
		works.append({
			"work_id": wid,
			"source": "借风夜市 X06",
			"title": "十筹公共街道设施方案",
			"detail": "已装设施 %d 项，可随时复盘覆盖站点。" % nm.get("installed_facilities", []).size(),
			"visibility": str(vis_map.get(wid, "portfolio"))
		})
	return works

static func set_work_visibility(book, work_id: String, visibility: String) -> bool:
	if not (visibility in ["self_only", "portfolio", "archived"]):
		return false
	var ledger: Dictionary = ensure_portfolio_fields(book.profile().learning_ledger)
	ledger.works_visibility[work_id] = visibility
	return true

# 12B: 只删除学习证据档案，保留冒险进度、纪念物、伙伴与作品（二次确认后调用）
static func clear_learning_records_only(book, now_utc: int = -1) -> Dictionary:
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var p: Dictionary = book.profile()
	var preserved_badges: int = p.adventure.get("badges", []).size()
	var preserved_pets: int = p.ecology.get("pets", []).size()
	var old_vis: Dictionary = p.learning_ledger.get("works_visibility", {}).duplicate(true)
	p["learning_ledger"] = {
		"clusters": {},
		"evidence_log": [],
		"legacy_mastery": {},
		"mistakes": {},
		"legacy_placement_hint": {},
		"disputes": [],
		"cluster_meta": {},
		"family_focus": "balanced",
		"works_visibility": old_vis,
		"last_review_cluster": "",
		"history_unknown_since_utc": now_utc
	}
	book.sync_v2_to_legacy()
	return {
		"ok": true,
		"cleared_evidence": true,
		"history_unknown_since_utc": now_utc,
		"preserved_badges": preserved_badges,
		"preserved_pets": preserved_pets
	}

# 12B + 01E: 家长可读成长简报与 Markdown 导出（零总分/零百分比/零盲测原题泄露）
static func build_parent_report_rows(book, now_utc: int = -1) -> Array:
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var ledger: Dictionary = ensure_portfolio_fields(book.profile().learning_ledger)
	var rows: Array = []
	var representative_ids: Array = []
	for cid in ledger.clusters.keys():
		if Learning.CORE_CLUSTERS.has(cid):
			representative_ids.append(cid)
	# 若尚无记录，给出五大领域代表行以明说「未接触」而非「能力低」
	if representative_ids.is_empty():
		representative_ids = ["MATH_COMBINATORICS", "CN_MULTI_SOURCE", "SCI_CONTROL_VAR", "EN_DAILY_DIALOG", "LOG_COUNTEREXAMPLE"]
	representative_ids.sort()

	for cid in representative_ids:
		var info: Dictionary = Learning.CORE_CLUSTERS[cid]
		var dom: String = str(info.domain)
		var c: Dictionary = ledger.clusters.get(cid, {})
		var m: Dictionary = ensure_cluster_meta(ledger, cid)
		var st: String = str(c.get("state", "unseen"))
		var transfers: int = c.get("transfers_passed", []).size()
		var indep_n: int = c.get("recent_independent", []).size()
		var notes: Array = m.get("notes", [])

		var basis := ""
		var cannot_infer := ""
		if st == "unseen":
			basis = "尚未在任务或盲测中记录该项行为。"
			cannot_infer = "缺乏证据，不能据此判断该项能力薄弱或退步。"
		elif st in ["exposed", "practiced"]:
			basis = "已有初步练习或带提示操作，独立证据 %d 条。" % indep_n
			cannot_infer = "尚不能推断已稳定掌握，也不能跨场景迁移。"
		elif st == "independent":
			basis = "已在当前情境独立完成 %d 次不同变式。" % maxi(1, indep_n)
			cannot_infer = "尚未在两个陌生情境独立迁移，更未过 7 日延迟复测。"
		elif st == "can_transfer":
			basis = "已在 %d 类不同陌生情境独立迁移通过。" % maxi(2, transfers)
			cannot_infer = "尚未通过满 7 整日后的独立延迟复测，更未通过整个学科专题。"
		else:
			var peak_st: String = str(m.historical_peak_state)
			if _state_rank(st) > _state_rank(peak_st):
				peak_st = st
			basis = "已通过延迟验证（状态：%s），历史最高：%s。" % [str(STATE_LABELS.get(st, st)), str(STATE_LABELS.get(peak_st, st))]
			cannot_infer = "仅代表本核心簇达标，不代表整门学科全免修。"
		if not notes.is_empty():
			var note_txts: PackedStringArray = []
			for nk in notes:
				note_txts.append(str(NOTE_LABELS.get(nk, nk)))
			basis += "（附注：" + "、".join(note_txts) + "）"

		rows.append({
			"cluster_id": cid,
			"project": "%s · %s" % [str(DOMAIN_LABELS.get(dom, dom)), str(info.label)],
			"step": str(STATE_LABELS.get(st, st)),
			"basis": basis,
			"cannot_infer": cannot_infer,
			"prompt_question": str(PARENT_PROMPT_BY_DOMAIN.get(dom, "下次换个条件，你还想怎么试？")),
			"why_not_tested": explain_why_not_tested(ledger, cid, now_utc)
		})
	return rows

static func generate_parent_report_markdown(book, now_utc: int = -1) -> String:
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var p: Dictionary = book.profile()
	var child_name: String = str(p.get("display_name", "小探险家"))
	var ledger: Dictionary = ensure_portfolio_fields(p.learning_ledger)
	var rows: Array = build_parent_report_rows(book, now_utc)
	var works: Array = collect_child_works(book)
	var visible_works: Array = []
	for w in works:
		if str(w.get("visibility", "portfolio")) == "portfolio":
			visible_works.append(w)

	var lines: PackedStringArray = []
	lines.append("# %s 的个人学习档案简报（仅本机生成）" % child_name)
	lines.append("")
	lines.append("> 本简报依据真实操作与只追加学习证据生成，不汇总跨科总分或百分比，不将缺测写成能力下降，也不含未投放的隔离盲测原题。")
	lines.append("")
	lines.append("## 一、本周事实摘要（不打分 · 只讲依据）")
	if ledger.evidence_log.is_empty() and visible_works.is_empty():
		lines.append("本周期暂无新的学科证据或公开作品记录，等孩子下次按自己的节奏探索后再自然累积。")
	else:
		var tracked: int = ledger.clusters.size()
		var work_titles: PackedStringArray = []
		for w in visible_works.slice(0, 3):
			work_titles.append("《%s》" % str(w.title))
		var work_part: String = ("已留存作品：" + "、".join(work_titles) + "。") if not work_titles.is_empty() else "作品夹目前设为仅孩子自己可见或尚未上架。"
		lines.append("%s 目前已在 %d 个核心能力簇留下真实探索记录（共 %d 条只追加证据）。%s下一次可以请孩子自己挑一个会让方案失效的反例条件来考考大人。" % [child_name, tracked, ledger.evidence_log.size(), work_part])
	lines.append("")
	lines.append("## 二、分项事实对照表")
	lines.append("| 项目 | 到哪一步 | 有什么依据 | 此时还不能推断什么 | 适合一起问的一句话 |")
	lines.append("|---|---|---|---|---|")
	for r in rows:
		lines.append("| %s | %s | %s | %s | %s |" % [str(r.project), str(r.step), str(r.basis), str(r.cannot_infer), str(r.prompt_question)])
	lines.append("")
	lines.append("## 三、孩子愿意展示的作品夹（%d 件）" % visible_works.size())
	if visible_works.is_empty():
		lines.append("- 暂无设为「在本档案展示」的作品。")
	else:
		for w in visible_works:
			lines.append("- **%s**（%s）：%s" % [str(w.title), str(w.source), str(w.detail)])
	if not ledger.disputes.is_empty():
		lines.append("")
		lines.append("## 四、家长复核与争议记录（%d 条）" % ledger.disputes.size())
		for d in ledger.disputes:
			lines.append("- 证据 #%d（%s）：标记「%s」%s" % [int(d.seq), str(d.cluster_id), str(DISPUTE_LABELS.get(str(d.kind), str(d.kind))), ("—" + str(d.reason)) if str(d.reason) != "" else ""])
	return "\n".join(lines)

static func trigger_web_report_download(markdown_text: String, filename: String = "spirit-beast-learning-report.md") -> bool:
	if not OS.has_feature("web"):
		return false
	var b64: String = Marshalls.utf8_to_base64(markdown_text)
	var js_name: String = JSON.stringify(filename)
	var js := """
	(function(){
		var bytes = Uint8Array.from(atob('%s'), function(c){ return c.charCodeAt(0); });
		var blob = new Blob([bytes], {type: 'text/markdown;charset=utf-8'});
		var a = document.createElement('a');
		a.href = URL.createObjectURL(blob);
		a.download = %s;
		document.body.appendChild(a);
		a.click();
		document.body.removeChild(a);
		setTimeout(function(){ URL.revokeObjectURL(a.href); }, 1000);
	})();
	""" % [b64, js_name]
	JavaScriptBridge.eval(js, true)
	return true
