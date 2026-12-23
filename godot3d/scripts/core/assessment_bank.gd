extends RefCounted
class_name AssessmentBank
# 契约 26 隔离评量题库接口：
# 严格按 exposure_scope == "blind_reserved" 隔离公开题与盲测题，自动过滤已作答 variant_root。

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
	if str(item.get("item_id", "")) == "" or str(item.get("variant_root", "")) == "":
		return {"ok": false, "reason": "missing_metadata"}
	return {"ok": true, "reason": ""}

func pick_next_item(cluster_id: String, ledger: Dictionary, require_new_family: bool = false, preferred_level: String = "", preferred_behavior: String = "") -> Dictionary:
	if not by_cluster.has(cluster_id):
		return {}
	var cluster_rec: Dictionary = ledger.get("clusters", {}).get(cluster_id, {})
	var seen_roots: Array = cluster_rec.get("variant_roots_seen", [])
	var seen_fams: Array = cluster_rec.get("families_seen", [])
	var pool: Array = by_cluster[cluster_id]

	# 零优先级：若指定了 14E 衔接单元或目标难度档（LV1–LV6），先找未见过的精准匹配题
	if preferred_behavior != "":
		for it in pool:
			var vr := str(it.get("variant_root", ""))
			var b_ids: Array = it.get("behavior_ids", [])
			if not (vr in seen_roots) and preferred_behavior in b_ids:
				if preferred_level == "" or str(it.get("difficulty_level", "")) == preferred_level:
					return it
		for it in pool:
			var vr := str(it.get("variant_root", ""))
			var b_ids: Array = it.get("behavior_ids", [])
			if not (vr in seen_roots) and preferred_behavior in b_ids:
				return it

	if preferred_level != "":
		for it in pool:
			var vr := str(it.get("variant_root", ""))
			var fid := str(it.get("family_id", ""))
			if str(it.get("difficulty_level", "")) == preferred_level and not (vr in seen_roots) and not (fid in seen_fams):
				return it
		for it in pool:
			var vr := str(it.get("variant_root", ""))
			if str(it.get("difficulty_level", "")) == preferred_level and not (vr in seen_roots):
				return it

	# 第一优先级：新 variant_root 且新 family_id
	for it in pool:
		var vr := str(it.get("variant_root", ""))
		var fid := str(it.get("family_id", ""))
		if not (vr in seen_roots) and not (fid in seen_fams):
			return it
	if require_new_family:
		return {}
	# 第二优先级：新 variant_root
	for it in pool:
		var vr := str(it.get("variant_root", ""))
		if not (vr in seen_roots):
			return it
	return {}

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
	return {
		"ok": true,
		"correct": correct,
		"independent": independent,
		"cluster_state": str(ledger_res.get("cluster_state", "")),
		"accepted_for_certification": bool(ledger_res.get("accepted_for_certification", false)),
		"rejected_reason": str(ledger_res.get("rejected_reason", ""))
	}
