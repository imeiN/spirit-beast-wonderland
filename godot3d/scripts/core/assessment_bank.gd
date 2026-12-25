extends RefCounted
class_name AssessmentBank
# 契约 26 隔离评量题库接口：
# 严格按 exposure_scope == "blind_reserved" 隔离公开题与盲测题，自动过滤已作答 variant_root。

const LearningScript = preload("res://scripts/core/learning_engine.gd")

const DEFAULT_PATHS := [
	"res://data/reserved_p1_bank.json",
	"res://data/reserved_p2_bank.json",
	"res://data/reserved_p3_bank.json",
	"res://data/reserved_p4_bank.json",
	"res://data/reserved_p5_bank.json",
	"res://data/reserved_p6_bank.json",
	"res://data/reserved_p7_bank.json"
]

const ALL_AGE_PATHS := [
	"res://data/reserved_p1_bank.json",
	"res://data/reserved_p2_bank.json",
	"res://data/reserved_p3_bank.json",
	"res://data/reserved_p4_bank.json",
	"res://data/reserved_p5_bank.json",
	"res://data/reserved_p6_bank.json",
	"res://data/reserved_p7_bank.json",
	"res://data/reserved_p8_lv12_bank.json",
	"res://data/reserved_p9_junior_14e_bank.json"
]

var items: Array = []
var by_id: Dictionary = {}
var by_cluster: Dictionary = {}
# 12C 审核门禁开关：内测默认 false 兼容契约 26「教研待盲审」种子包；正式上线可置 true 仅放行已审题
var strict_reviewed_only: bool = false

func _init(bank_paths = null):
	if bank_paths == null:
		load_banks(DEFAULT_PATHS)
	elif bank_paths is String:
		load_banks([bank_paths])
	elif bank_paths is Array:
		load_banks(bank_paths)

func load_banks(paths: Array) -> bool:
	items.clear()
	by_id.clear()
	by_cluster.clear()
	var loaded_any := false
	for p in paths:
		if _append_bank(str(p)):
			loaded_any = true
	return loaded_any

func load_bank(bank_path: String) -> bool:
	return load_banks([bank_path])

func _append_bank(bank_path: String) -> bool:
	if not FileAccess.file_exists(bank_path):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(bank_path))
	if not parsed is Dictionary or not parsed.has("items") or not parsed.items is Array:
		return false
	for raw in parsed.items:
		if not raw is Dictionary:
			continue
		# 硬隔离门禁：公开题绝不进入盲测保留库
		if str(raw.get("exposure_scope", "")) != "blind_reserved":
			continue
		var iid := str(raw.get("item_id", ""))
		var cid := str(raw.get("cluster_id", ""))
		if iid == "" or cid == "" or by_id.has(iid):
			continue
		items.append(raw)
		by_id[iid] = raw
		if not by_cluster.has(cid):
			by_cluster[cid] = []
		by_cluster[cid].append(raw)
	return not items.is_empty()

func validate_candidate_for_blind_test(item: Dictionary) -> Dictionary:
	var scope := str(item.get("exposure_scope", "public_practice"))
	if scope != "blind_reserved":
		return {"ok": false, "reason": "exposure_violation:" + scope}
	var rev := str(item.get("review_status", ""))
	if rev == "rejected" or rev == "deprecated":
		return {"ok": false, "reason": "review_rejected:" + rev}
	if strict_reviewed_only and rev != "教研已核" and rev != "approved":
		return {"ok": false, "reason": "review_pending:" + rev}
	if str(item.get("item_id", "")) == "" or str(item.get("variant_root", "")) == "" or str(item.get("family_id", "")) == "":
		return {"ok": false, "reason": "missing_metadata"}
	return {"ok": true, "reason": ""}

func _find_matching_item(pool: Array, seen_roots: Array, seen_fams: Array, forbid_seen_fam: bool, req_level: String, req_behavior: String) -> Dictionary:
	for it in pool:
		if not validate_candidate_for_blind_test(it).ok:
			continue
		var vr := str(it.get("variant_root", ""))
		var fid := str(it.get("family_id", ""))
		if vr in seen_roots:
			continue
		if forbid_seen_fam and (fid in seen_fams):
			continue
		if req_level != "" and str(it.get("difficulty_level", "")) != req_level:
			continue
		if req_behavior != "" and not (req_behavior in it.get("behavior_ids", [])):
			continue
		return it
	return {}

func pick_next_item(cluster_id: String, ledger: Dictionary, require_new_family: bool = false, preferred_level: String = "", preferred_behavior: String = "") -> Dictionary:
	if not by_cluster.has(cluster_id):
		return {}
	var cluster_rec: Dictionary = ledger.get("clusters", {}).get(cluster_id, {})
	var seen_roots: Array = cluster_rec.get("variant_roots_seen", [])
	var seen_fams: Array = cluster_rec.get("families_seen", [])
	var pool: Array = by_cluster[cluster_id]

	# 严格遵守契约 26：当 require_new_family=true 时，所有优先级绝不旁路 seen_fams 门禁！
	var fam_passes := [true] if require_new_family else [true, false]
	for forbid_fam in fam_passes:
		if preferred_behavior != "":
			if preferred_level != "":
				var hit_bl := _find_matching_item(pool, seen_roots, seen_fams, forbid_fam, preferred_level, preferred_behavior)
				if not hit_bl.is_empty():
					return hit_bl
			var hit_b := _find_matching_item(pool, seen_roots, seen_fams, forbid_fam, "", preferred_behavior)
			if not hit_b.is_empty():
				return hit_b
		if preferred_level != "":
			var hit_l := _find_matching_item(pool, seen_roots, seen_fams, forbid_fam, preferred_level, "")
			if not hit_l.is_empty():
				return hit_l
		var hit_any := _find_matching_item(pool, seen_roots, seen_fams, forbid_fam, "", "")
		if not hit_any.is_empty():
			return hit_any
	return {}

func record_exposed_on_exit(book, item_id: String) -> bool:
	# 12C 规则：孩子已看见关键盲测材料时退出，按曝光处理（记入 variant_roots_seen，不扣星级、不作废历史成绩）
	if book == null or not by_id.has(item_id):
		return false
	var item: Dictionary = by_id[item_id]
	var cid := str(item.get("cluster_id", ""))
	var vr := str(item.get("variant_root", ""))
	if cid == "" or vr == "":
		return false
	var ledger: Dictionary = book.profile().learning_ledger
	var rec: Dictionary = LearningScript.ensure_cluster(ledger, cid)
	var roots: Array = rec.get("variant_roots_seen", [])
	if not (vr in roots):
		roots.append(vr)
		rec["variant_roots_seen"] = roots
	if str(rec.get("state", "unseen")) == "unseen":
		rec["state"] = "exposed"
	return true

func submit_response(book, item_id: String, chosen_index: int, hint_level: String = "none", is_retest: bool = false, now_utc: int = -1) -> Dictionary:
	if not by_id.has(item_id):
		return {"ok": false, "error": "item_not_found"}
	var item: Dictionary = by_id[item_id]
	var check := validate_candidate_for_blind_test(item)
	if not check.ok:
		return {"ok": false, "error": check.reason}
	var correct: bool = int(chosen_index) == int(item.get("answer_index", -1))
	var independent: bool = correct and hint_level != "full_solution"
	var ev := {
		"cluster_id": str(item.cluster_id),
		"behavior_id": str(item.behavior_ids[0]) if item.behavior_ids is Array and not item.behavior_ids.is_empty() else "",
		"item_id": item_id,
		"family_id": str(item.family_id),
		"variant_root": str(item.variant_root),
		"exposure": "blind_reserved",
		"independent": independent,
		"hint_level": hint_level,
		"is_retest": is_retest
	}
	var ledger_res: Dictionary = book.record_evidence(ev, now_utc)
	book.save()
	return {
		"ok": true,
		"correct": correct,
		"independent": independent,
		"cluster_state": str(ledger_res.get("cluster_state", "")),
		"accepted_for_certification": bool(ledger_res.get("accepted_for_certification", false)),
		"rejected_reason": str(ledger_res.get("rejected_reason", ""))
	}
