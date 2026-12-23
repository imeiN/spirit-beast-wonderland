extends RefCounted
# 统一存档与学习证据账本（save-v2 契约 22 + 23 + 26）。
# 兼容读取与无损迁移旧版 dawn-v1.json，移除时间衰减，支持多孩子分档隔离与 .sbwsave.json 防清档备份。
const FILE = "user://save-v2.json"
const LEGACY_FILE = "user://dawn-v1.json"
const BACKUP_FORMAT = "sbwsave-v2"
const ISLAND_PICKUP_XP_CAP = 20
const REVIEW_BOOKMARK_DAYS = 7
const BACKUP_REMINDER_DAYS = 5
const SPOTS = {1:"owl",3:"beaver",4:"lark",6:"boss",8:"windmill",11:"mechcoon",13:"mine",15:"frog",17:"observatory",19:"sheep",21:"pinwheel"}

const Talent = preload("res://scripts/talents.gd")
const Dag = preload("res://scripts/core/dag_evaluator.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
var save_path = FILE
var valid = true

# save-v2 顶层文档结构
var doc: Dictionary = {}

# 兼容旧脚本与测试的扁平视图（与当前激活 profile 双向同步）
var state: Dictionary = {}

var ch: Dictionary:
	get: return data.chapters[int(state.chapter)]

var progress: int:
	get:
		for i in ch.mainline.size():
			if not state.flags.has(ch.mainline[i].flag):
				return i
		return ch.mainline.size()

func _init():
	doc = _default_doc()
	sync_v2_to_legacy()

static func _default_profile(display_name: String = "小探险家", avatar: String = "") -> Dictionary:
	return {
		"display_name": display_name,
		"active_avatar": avatar,
		"body_stage": "child",
		"last_backup_utc": 0,
		"last_progress_utc": 0,
		"accessibility": {
			"read_aloud": true,
			"left_handed": false,
			"reduced_motion": false,
			"step_by_step_boss": true,
			"colorblind_patterns": false,
			"sfx_enabled": true
		},
		"adventure": {
			"chapter": 0,
			"level_xp": 0,
			"talents": {"dash": 0, "guard": 0, "sight": 0, "treasure": 0},
			"island_pickup_xp": {},
			"star_rank": 1,
			"acorns": 0,
			"stardust": 0,
			"badges": [],
			"world_flags": {},
			"memory_choices": {},
			"quest_states": {},
			"professions": {},
			"hat": "none",
			"hats": ["none"],
			"growth": {},
			"collected": {},
			"furniture": {"cushion": [-1.5, 0.9]}
		},
		"ecology": {
			"active_pet": "",
			"pets": [],
			"pacts": {},
			"active_squad": [],
			"field_notes": {}
		},
		"sanctuary_bookmarks": {},
		"living_world": {
			"calendar": {
				"year": 1,
				"month": 1,
				"outing_count": 0,
				"outing_keys": [],
				"completed_months": {},
				"wind_rule_sent": {},
				"weather_replay": "sunny",
				"stroll_mode": false,
				"rubbings": []
			},
			"post_office": {
				"completed_orders": {},
				"mail_log": [],
				"custom_puzzles": [],
				"xp_awarded": 0
			},
			"night_market": {
				"completed_orders": {},
				"ledger_runs": [],
				"street_layout": {},
				"installed_facilities": []
			},
			"garden_shifts": {
				"completed_orders": {},
				"care_mode": "window_quiet",
				"saved_plans": {}
			},
			"delegation": {
				"stations": {},
				"shift_log": [],
				"pending_proposals": []
			},
			"commissions": {
				"completed_ids": {},
				"active_id": "",
				"seen_fingerprints": []
			}
		},
		"portfolio_studio": {
			"pattern_studio": {
				"saved_patterns": [],
				"blind_attempts": [],
				"bag_completed": {},
				"active_draft": {}
			},
			"wishbook": {
				"active_book": "map",
				"personal_wish": "我想做一张连别人也一眼看懂的岛屿图",
				"action_level": "standard",
				"language_level": "standard",
				"entries": {}
			}
		},
		"world_integration": {
			"flower_cart": {
				"verified_boards": {},
				"hand_delivered": [],
				"custom_boards": []
			},
			"wild_tracking": {
				"visitors": {},
				"wait_calmly_mode": false
			},
			"encounters": {
				"history": {},
				"miss_streaks": {},
				"enqueue_order": {},
				"next_enqueue_seq": 1,
				"recent_actions": [],
				"mobile_stall_last_end": "flower_cart",
				"active_facility": "balancer"
			},
			"growth_01b": {
				"unlocked_stages": ["G01"],
				"water_blue_mark_cm": 60,
				"height_leaf_notches": [108],
				"xiaoman_height_notch": 0,
				"home_bookmark": "none",
				"plank_choice": "undecided",
				"life_route": "roam",
				"route_mementos": []
			}
		},
		"phase4_depth": {
			"wind_well": {
				"current_room": "Z01",
				"steps": 0,
				"slides_open": true,
				"south_ladder_down": false,
				"tools": [],
				"visited": ["Z01"],
				"boss_stage": 1,
				"resident_consented_s3": false,
				"chosen_device": "",
				"best_steps_open": 0,
				"best_steps_closed": 0
			},
			"homestead": {
				"active_layout_slot": "normal",
				"layouts": {
					"normal": {"crates": [[3, 1], [1, 0]]},
					"guest": {"crates": [[3, 1], [3, 0], [1, 0]]}
				},
				"saved_model_only": [],
				"engineering_loans": [
					{"id": "LOAN_BOARD", "name": "家园练习木板", "owner": "公用木棚", "status": "in_use"},
					{"id": "LOAN_SCALE", "name": "双盘水尺秤", "owner": "测量台", "status": "returned"},
					{"id": "LOAN_LAMP", "name": "可调低窗灯架", "owner": "照明工坊", "status": "temp_substitute"}
				],
				"market_verified": false,
				"public_works_proposal": ""
			},
			"companions_03de": {
				"routes": {},
				"wishes": {},
				"handoffs": {}
			},
			"sidelines_07": {
				"07A": {"recipient": "", "perspective_fix": "", "handoff_rules": [], "hat_display": "hang_both", "completed_acts": []},
				"07B": {"h01_checked": [], "h02_clear": false, "h03_done": false, "h04_done": false, "h04_wind_done": false, "h05_choice": "", "h06_done": false, "project_xp_awarded": 0},
				"07C": {"j04_done": false, "j05_mode": "", "erasure_verified": false, "keep_wrong_map": true},
				"07D": {"shift1_choice": "", "shift1_pos": -1, "shift2_pos": -1, "fault_verified": false, "ending_sign": ""},
				"07E": {"scenes_done": [], "borrowed_wind_checked": false},
				"07F": {"fl02_verified": false, "fl05_choice": "", "fl07_done": false, "backstage_verified": false},
				"07G": {"bz03_choice": "", "bz04_mirror_done": false, "bz05_trap_done": false, "bz09_share": ""},
				"07H": {"hh03_stopper_done": false, "hh05_hd01_done": false, "hh07_hd05_proved": false, "hh08_ending": ""}
			},
			"apprentice_04b": {
				"completed": {},
				"demo_only": {},
				"total_xp_awarded": 0
			},
			"excursions_02ef": {
				"seasons_done": {},
				"live_season_order": [],
				"draft_changes": [],
				"year2_done": [],
				"discoveries_done": {},
				"mat_placed_used": false,
				"recent_actions": [],
				"miss_streak": {},
				"wait_order": {},
				"next_wait_seq": 1,
				"active_outing": {},
				"valid_outings": 0
			}
		},
		"phase5_academy": {
			"adaptive_12ce": {
				"representation": "footprints",
				"reading_channel": "read_aloud",
				"input_mode": "tap_twice",
				"willingness": "try_self",
				"cluster_levels": {},
				"cluster_streaks": {},
				"challenge_declined": [],
				"junior_verified": {}
			},
			"studio_13e": {
				"tried": {},
				"use_public_copy": true,
				"play_mode": "do_self",
				"dedup_revisions": {}
			},
			"tiered_voyage": {
				"part1_tier": "standard",
				"tiered_verified": [],
				"realms_trials": {},
				"realms_done": {},
				"g06_ruler_choice": "",
				"g06_route_choice": ""
			}
		},
		"learning_ledger": {
			"clusters": {},
			"evidence_log": [],
			"legacy_mastery": {},
			"mistakes": {},
			"legacy_placement_hint": {},
			"disputes": [],
			"cluster_meta": {},
			"family_focus": "balanced",
			"works_visibility": {},
			"last_review_cluster": "",
			"history_unknown_since_utc": 0
		}
	}

static func _default_doc() -> Dictionary:
	return {
		"schema_version": 2,
		"active_profile_id": "child_01",
		"profiles": {
			"child_01": _default_profile("小禾", "")
		}
	}

static func _default_legacy_state() -> Dictionary:
	return {
		"talents": [0, 0, 0, 0],
		"hat": "none",
		"hats": ["none"],
		"mastery": {},
		"mistakes": {},
		"hero": "",
		"pet": "",
		"pets": [],
		"chapter": 0,
		"flags": {},
		"nuts": 0,
		"xp": 0,
		"dust": 0,
		"growth": {},
		"collected": {},
		"furniture": {"cushion": [-1.5, 0.9]}
	}

func profile() -> Dictionary:
	if not doc.has("profiles") or not doc.profiles is Dictionary or doc.profiles.is_empty():
		doc = _default_doc()
	var pid := str(doc.get("active_profile_id", "child_01"))
	if not doc.profiles.has(pid):
		pid = str(doc.profiles.keys()[0])
		doc.active_profile_id = pid
	return doc.profiles[pid]

func list_profiles() -> Array:
	var out := []
	for pid in doc.profiles:
		var p: Dictionary = doc.profiles[pid]
		out.append({
			"id": pid,
			"display_name": str(p.get("display_name", pid)),
			"active_avatar": str(p.get("active_avatar", "")),
			"star_rank": int(p.adventure.get("star_rank", 1)),
			"level": Talent.level(int(p.adventure.get("level_xp", 0)))
		})
	return out

func create_profile(display_name: String, avatar: String = "fox") -> String:
	sync_legacy_to_v2()
	var idx: int = doc.profiles.size() + 1
	var pid := "child_%02d" % idx
	while doc.profiles.has(pid):
		idx += 1
		pid = "child_%02d" % idx
	var p := _default_profile(display_name, avatar)
	if avatar != "" and data.catalogs.HERO_CATALOG.has(avatar):
		var starter := str(data.catalogs.HERO_CATALOG[avatar].starterPet)
		p.ecology.active_pet = starter
		p.ecology.pets = [starter]
	doc.profiles[pid] = p
	doc.active_profile_id = pid
	sync_v2_to_legacy()
	return pid

func switch_profile(profile_id: String) -> bool:
	if not doc.profiles.has(profile_id):
		return false
	sync_legacy_to_v2()
	doc.active_profile_id = profile_id
	sync_v2_to_legacy()
	return true

func sync_legacy_to_v2():
	if state.is_empty():
		return
	var p := profile()
	p.active_avatar = str(state.get("hero", ""))
	var adv: Dictionary = p.adventure
	adv.chapter = int(state.get("chapter", 0))
	adv.level_xp = int(state.get("xp", 0))
	var t_arr = state.get("talents", [0, 0, 0, 0])
	if t_arr is Array and t_arr.size() == 4:
		adv.talents = {
			"dash": int(t_arr[0]),
			"guard": int(t_arr[1]),
			"sight": int(t_arr[2]),
			"treasure": int(t_arr[3])
		}
	adv.acorns = int(state.get("nuts", 0))
	adv.stardust = int(state.get("dust", 0))
	adv.world_flags = state.get("flags", {})
	adv.hat = str(state.get("hat", "none"))
	adv.hats = state.get("hats", ["none"])
	adv.growth = state.get("growth", {})
	adv.collected = state.get("collected", {})
	adv.furniture = state.get("furniture", {"cushion": [-1.5, 0.9]})
	var eco: Dictionary = p.ecology
	eco.active_pet = str(state.get("pet", ""))
	eco.pets = state.get("pets", [])
	var led: Dictionary = p.learning_ledger
	led.legacy_mastery = state.get("mastery", {})
	led.mistakes = state.get("mistakes", {})

func sync_v2_to_legacy():
	var p := profile()
	var adv: Dictionary = p.adventure
	var eco: Dictionary = p.ecology
	var led: Dictionary = p.learning_ledger
	var t_dict: Dictionary = adv.get("talents", {"dash": 0, "guard": 0, "sight": 0, "treasure": 0})
	state = {
		"talents": [int(t_dict.get("dash", 0)), int(t_dict.get("guard", 0)), int(t_dict.get("sight", 0)), int(t_dict.get("treasure", 0))],
		"hat": str(adv.get("hat", "none")),
		"hats": adv.get("hats", ["none"]),
		"mastery": led.get("legacy_mastery", {}),
		"mistakes": led.get("mistakes", {}),
		"hero": str(p.get("active_avatar", "")),
		"pet": str(eco.get("active_pet", "")),
		"pets": eco.get("pets", []),
		"chapter": int(adv.get("chapter", 0)),
		"flags": adv.get("world_flags", {}),
		"nuts": int(adv.get("acorns", 0)),
		"xp": int(adv.get("level_xp", 0)),
		"dust": int(adv.get("stardust", 0)),
		"growth": adv.get("growth", {}),
		"collected": adv.get("collected", {}),
		"furniture": adv.get("furniture", {"cushion": [-1.5, 0.9]})
	}

func _validate_furniture(furn) -> bool:
	if not furn is Dictionary:
		return false
	for key in furn:
		var pair = furn[key]
		if not key in data.catalogs.FURNITURE_CATALOG or not pair is Array or pair.size() != 2:
			return false
		if not (pair[0] is float or pair[0] is int) or not (pair[1] is float or pair[1] is int):
			return false
	return true

func _migrate_legacy_dict(old: Dictionary) -> Dictionary:
	var copy := old.duplicate(true)
	copy.merge({"talents": [0, 0, 0, 0], "hat": "none", "hats": ["none"], "mastery": {}, "mistakes": {}})
	if not copy.has("furniture"):
		copy.furniture = {"cushion": [-1.5, 0.9]}
	if not copy.has_all(_default_legacy_state().keys()):
		return {}
	if not _validate_furniture(copy.furniture):
		return {}
	if not copy.hats is Array or not copy.hat in data.catalogs.HAT_CATALOG or not copy.hat in copy.hats:
		return {}
	if not copy.mastery is Dictionary or not copy.mistakes is Dictionary:
		return {}
	if not data.catalogs.HERO_CATALOG.has(copy.hero) or not data.catalogs.SPIRIT_CATALOG.has(copy.pet):
		return {}
	if not (copy.flags is Dictionary and copy.growth is Dictionary and copy.collected is Dictionary and copy.pets is Array):
		return {}
	if not str(copy.chapter).is_valid_float() or not (int(copy.chapter) in range(data.chapters.size())):
		return {}
	if not (copy.xp is float or copy.xp is int) or copy.xp < 0:
		return {}
	if not Talent.validate(copy.talents, copy.xp):
		copy.talents = [0, 0, 0, 0]
	var t: Array = copy.talents.map(func(n): return int(n))

	var p := _default_profile("小禾", str(copy.hero))
	p.adventure.chapter = int(copy.chapter)
	p.adventure.level_xp = int(copy.xp)
	p.adventure.talents = {"dash": t[0], "guard": t[1], "sight": t[2], "treasure": t[3]}
	p.adventure.acorns = int(copy.nuts)
	p.adventure.stardust = int(copy.dust)
	p.adventure.world_flags = copy.flags.duplicate(true)
	p.adventure.hat = str(copy.hat)
	p.adventure.hats = copy.hats.duplicate(true)
	p.adventure.growth = copy.growth.duplicate(true)
	p.adventure.collected = copy.collected.duplicate(true)
	p.adventure.furniture = copy.furniture.duplicate(true)
	p.ecology.active_pet = str(copy.pet)
	p.ecology.pets = copy.pets.duplicate(true)
	p.learning_ledger.legacy_mastery = copy.mastery.duplicate(true)
	p.learning_ledger.mistakes = copy.mistakes.duplicate(true)

	# 契约 22：旧 mastery 星级仅转入 legacy_placement_hint，绝不伪造盲测证据！
	for topic_id in copy.mastery:
		var e = copy.mastery[topic_id]
		if e is Dictionary and e.has_all(["correct", "attempts"]):
			var raw_m := clampf(float(e.correct) / maxf(4.0, float(e.attempts)), 0.0, 1.0)
			p.learning_ledger.legacy_placement_hint[topic_id] = {
				"legacy_stars": 3 if raw_m >= 0.8 else 2 if raw_m >= 0.5 else 1 if raw_m > 0.0 else 0,
				"attempts": int(e.attempts),
				"correct": int(e.correct)
			}
	return {
		"schema_version": 2,
		"active_profile_id": "child_01",
		"profiles": {"child_01": p}
	}

func _validate_and_normalize_v2(raw: Dictionary) -> Dictionary:
	if int(raw.get("schema_version", 0)) != 2:
		return {}
	if not raw.has("profiles") or not raw.profiles is Dictionary or raw.profiles.is_empty():
		return {}
	var normalized := {
		"schema_version": 2,
		"active_profile_id": str(raw.get("active_profile_id", raw.profiles.keys()[0])),
		"profiles": {}
	}
	if not raw.profiles.has(normalized.active_profile_id):
		normalized.active_profile_id = str(raw.profiles.keys()[0])
	for pid in raw.profiles:
		var src = raw.profiles[pid]
		if not src is Dictionary:
			return {}
		var p := _default_profile(str(src.get("display_name", pid)), str(src.get("active_avatar", "")))
		p.body_stage = str(src.get("body_stage", "child"))
		p.last_backup_utc = int(src.get("last_backup_utc", 0))
		p.last_progress_utc = int(src.get("last_progress_utc", 0))
		if src.has("accessibility") and src.accessibility is Dictionary:
			p.accessibility.merge(src.accessibility, true)
		if not src.has("adventure") or not src.adventure is Dictionary:
			return {}
		p.adventure.merge(src.adventure, true)
		if src.has("ecology") and src.ecology is Dictionary:
			p.ecology.merge(src.ecology, true)
		if src.has("sanctuary_bookmarks") and src.sanctuary_bookmarks is Dictionary:
			p.sanctuary_bookmarks = src.sanctuary_bookmarks.duplicate(true)
		if src.has("living_world") and src.living_world is Dictionary:
			for lk in p.living_world:
				if src.living_world.has(lk) and src.living_world[lk] is Dictionary:
					p.living_world[lk].merge(src.living_world[lk].duplicate(true), true)
		if src.has("portfolio_studio") and src.portfolio_studio is Dictionary:
			for pk in p.portfolio_studio:
				if src.portfolio_studio.has(pk) and src.portfolio_studio[pk] is Dictionary:
					p.portfolio_studio[pk].merge(src.portfolio_studio[pk].duplicate(true), true)
		if src.has("world_integration") and src.world_integration is Dictionary:
			for wk in p.world_integration:
				if src.world_integration.has(wk) and src.world_integration[wk] is Dictionary:
					p.world_integration[wk].merge(src.world_integration[wk].duplicate(true), true)
		if src.has("phase4_depth") and src.phase4_depth is Dictionary:
			for p4k in p.phase4_depth:
				if src.phase4_depth.has(p4k) and src.phase4_depth[p4k] is Dictionary:
					p.phase4_depth[p4k].merge(src.phase4_depth[p4k].duplicate(true), true)
		if src.has("phase5_academy") and src.phase5_academy is Dictionary:
			for p5k in p.phase5_academy:
				if src.phase5_academy.has(p5k) and src.phase5_academy[p5k] is Dictionary:
					p.phase5_academy[p5k].merge(src.phase5_academy[p5k].duplicate(true), true)
		if src.has("learning_ledger") and src.learning_ledger is Dictionary:
			p.learning_ledger.merge(src.learning_ledger, true)

		var adv: Dictionary = p.adventure
		var eco: Dictionary = p.ecology
		if not _validate_furniture(adv.furniture):
			return {}
		if not adv.hats is Array or not adv.hat in data.catalogs.HAT_CATALOG or not adv.hat in adv.hats:
			return {}
		if p.active_avatar != "" and not data.catalogs.HERO_CATALOG.has(p.active_avatar):
			return {}
		if eco.active_pet != "" and not data.catalogs.SPIRIT_CATALOG.has(eco.active_pet):
			return {}
		if not (adv.world_flags is Dictionary and adv.growth is Dictionary and adv.collected is Dictionary and eco.pets is Array):
			return {}
		var ch_idx := int(adv.chapter)
		if not (ch_idx in range(data.chapters.size())):
			return {}
		if not (adv.level_xp is int or adv.level_xp is float) or adv.level_xp < 0:
			return {}
		adv.level_xp = int(adv.level_xp)
		var td = adv.talents
		var t_arr := [0, 0, 0, 0]
		if td is Dictionary:
			t_arr = [int(td.get("dash", 0)), int(td.get("guard", 0)), int(td.get("sight", 0)), int(td.get("treasure", 0))]
		elif td is Array:
			t_arr = td
		if not Talent.validate(t_arr, adv.level_xp):
			t_arr = [0, 0, 0, 0]
		adv.talents = {"dash": int(t_arr[0]), "guard": int(t_arr[1]), "sight": int(t_arr[2]), "treasure": int(t_arr[3])}
		normalized.profiles[pid] = p
	return normalized

func _try_load_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return false
	var loaded := {}
	if int(parsed.get("schema_version", 0)) >= 2:
		loaded = _validate_and_normalize_v2(parsed)
	else:
		loaded = _migrate_legacy_dict(parsed)
	if loaded.is_empty():
		return false
	doc = loaded
	sync_v2_to_legacy()
	valid = true
	return true

func restore():
	var candidates := [save_path, save_path + ".bak", save_path + ".backup"]
	if save_path == FILE:
		candidates.append_array([LEGACY_FILE, LEGACY_FILE + ".backup"])
	for candidate in candidates:
		if _try_load_file(candidate):
			return
	valid = not FileAccess.file_exists(save_path)

func save() -> bool:
	if not valid:
		return false
	sync_legacy_to_v2()
	var p := profile()
	p.last_progress_utc = int(Time.get_unix_time_from_system())
	var payload := JSON.stringify(doc)
	if not (JSON.parse_string(payload) is Dictionary):
		return false
	var tmp_path: String = save_path + ".tmp"
	var f = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(payload)
	f.flush()
	var ok = f.get_error() == OK
	f.close()
	if not ok:
		return false
	# 读回校验 JSON 完整性
	if not (JSON.parse_string(FileAccess.get_file_as_string(tmp_path)) is Dictionary):
		return false
	var path = ProjectSettings.globalize_path(save_path)
	var global_tmp = ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(path) and JSON.parse_string(FileAccess.get_file_as_string(path)) is Dictionary:
		if DirAccess.copy_absolute(path, path + ".bak") != OK:
			return false
		DirAccess.copy_absolute(path, path + ".backup")
	return DirAccess.rename_absolute(global_tmp, path) == OK

static func _canonical_json(val) -> String:
	if val == null:
		return "null"
	if val is bool:
		return "true" if val else "false"
	if val is int:
		return str(val)
	if val is float:
		if abs(val) < 1e15 and abs(val - round(val)) < 1e-9:
			return str(int(round(val)))
		return str(val)
	if val is String:
		return JSON.stringify(val)
	if val is Array:
		var parts: PackedStringArray = []
		for item in val:
			parts.append(_canonical_json(item))
		return "[" + ",".join(parts) + "]"
	if val is Dictionary:
		var keys: Array = val.keys()
		keys.sort_custom(func(a, b): return str(a) < str(b))
		var parts: PackedStringArray = []
		for k in keys:
			parts.append(JSON.stringify(str(k)) + ":" + _canonical_json(val[k]))
		return "{" + ",".join(parts) + "}"
	return JSON.stringify(val)

# 防 iOS Safari 七天清档：导出 / 导入 .sbwsave.json 完整备份
func export_backup_json(now_utc: int = -1) -> String:
	sync_legacy_to_v2()
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	profile().last_backup_utc = now_utc
	var payload_str := _canonical_json(doc)
	var wrapper := {
		"format": BACKUP_FORMAT,
		"exported_utc": now_utc,
		"checksum": payload_str.sha256_text(),
		"payload": doc
	}
	return JSON.stringify(wrapper, "  ")

func import_backup_json(raw: String) -> Dictionary:
	var parsed = JSON.parse_string(raw)
	if not parsed is Dictionary:
		return {"ok": false, "error": "invalid_json"}
	var payload = parsed
	if str(parsed.get("format", "")) == BACKUP_FORMAT:
		if not parsed.has("payload") or not parsed.payload is Dictionary:
			return {"ok": false, "error": "missing_payload"}
		var expected := str(parsed.get("checksum", ""))
		var actual := _canonical_json(parsed.payload).sha256_text()
		if expected != "" and expected != actual:
			return {"ok": false, "error": "checksum_mismatch"}
		payload = parsed.payload
	var normalized := {}
	if int(payload.get("schema_version", 0)) >= 2:
		normalized = _validate_and_normalize_v2(payload)
	else:
		normalized = _migrate_legacy_dict(payload)
	if normalized.is_empty():
		return {"ok": false, "error": "invalid_schema"}
	doc = normalized
	sync_v2_to_legacy()
	valid = true
	return {"ok": true, "profiles": doc.profiles.size(), "active_profile_id": doc.active_profile_id}

func needs_backup_reminder(now_utc: int = -1) -> bool:
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var p := profile()
	var last_prog := int(p.get("last_progress_utc", 0))
	var last_bak := int(p.get("last_backup_utc", 0))
	if last_prog <= 0:
		return false
	if last_bak <= 0:
		return state.flags.size() >= 2
	return (now_utc - last_bak) >= BACKUP_REMINDER_DAYS * Learning.SECONDS_PER_DAY and last_prog > last_bak

func trigger_web_backup_download() -> bool:
	if not OS.has_feature("web"):
		return false
	var content := export_backup_json()
	var b64 := Marshalls.utf8_to_base64(content)
	var js := """
	(function(){
		var bytes = Uint8Array.from(atob('%s'), function(c){ return c.charCodeAt(0); });
		var blob = new Blob([bytes], {type: 'application/json'});
		var a = document.createElement('a');
		a.href = URL.createObjectURL(blob);
		a.download = 'spirit-beast-backup.sbwsave.json';
		document.body.appendChild(a);
		a.click();
		document.body.removeChild(a);
		setTimeout(function(){ URL.revokeObjectURL(a.href); }, 1000);
	})();
	""" % b64
	JavaScriptBridge.eval(js, true)
	return true

# 换装同档共享（契约 22）：只改外形，不重置学习证据与冒险进度
func select(id):
	state.hero = id
	var starter = data.catalogs.HERO_CATALOG[id].starterPet
	if state.pet == "":
		state.pet = starter
	elif not starter in state.pets:
		state.pet = starter
	if not starter in state.pets:
		state.pets.append(starter)
	sync_legacy_to_v2()

# DAG 上下文与非线性解锁判定（契约 23）
func dag_context() -> Dictionary:
	sync_legacy_to_v2()
	var adv: Dictionary = profile().adventure
	return {
		"world_flags": adv.world_flags,
		"flags": adv.world_flags,
		"quest_states": adv.quest_states,
		"badges": adv.badges,
		"star_rank": int(adv.star_rank)
	}

func is_stage_unlocked(i: int) -> bool:
	var prereq := Dag.stage_prereq(int(state.chapter), i, ch.mainline)
	return Dag.eval(prereq, dag_context())

func available_stages() -> Array:
	var out := []
	for i in ch.mainline.size():
		if not state.flags.has(ch.mainline[i].flag) and is_stage_unlocked(i):
			out.append(i)
	return out

func completed_mainline_count(chapter_idx: int = -1) -> int:
	var idx := int(state.chapter) if chapter_idx < 0 else chapter_idx
	var c = data.chapters[idx]
	var n := 0
	for m in c.mainline:
		if state.flags.has(m.flag):
			n += 1
	return n

func stage(i: int) -> Dictionary:
	var step = ch.mainline[i]
	var spec = step.duplicate(true)
	spec.name = step.title
	spec.motif = "quiz"
	spec.subject = "science"
	spec.reward = {"acorns": 12, "xp": 18, "stardust": 1}
	if step.has("trial"):
		for t in ch.trials:
			if t.id == step.trial: spec.merge(t, true)
	elif state.chapter == 0:
		var key = SPOTS[i + 1]
		spec.merge(ch.npcs.get(key, ch.landmarks.get(key, {})), true)
		spec.id = step.id
		if ch.npcs.has(key):
			spec.npc = key
			for dialog in ch.dialogs.values():
				if dialog.initial.npc == key:
					spec.speaker = dialog.initial.speaker
					if i == 5: spec.lines = dialog.initial.lines
		if i + 1 in [1, 3, 4]:
			var puzzle = ch.puzzles[{1: "altar_oracle", 3: "bridge_balance", 4: "sonic_minecart"}[i + 1]]
			spec.puzzle = puzzle
			spec.motif = puzzle.template
			spec.subject = "chinese"
			spec.reward = puzzle.reward
			spec.lines = ch.dialogs[{1: "owl_altar", 3: "beaver_bridge", 4: "lark_minecart"}[i + 1]].initial.lines
		elif i == 5:
			spec.motif = "battle"
			spec.reward = {"acorns": 50, "xp": 80, "stardust": 0}
		else:
			spec.subject = {8: "science", 11: "heart", 13: "math", 15: "science", 17: "science", 19: "heart", 21: "art"}[i + 1]
	else:
		for sigil in ch.sigils:
			if sigil.flag == step.flag:
				spec.merge(sigil, true)
				spec.subject = sigil.domain
	if state.chapter == 0:
		match spec.flag:
			"trial_main_memory":
				spec.x = -22.
				spec.z = -12.
				spec.title = "森林引水"
				spec.name = spec.title
				spec.motif = "grove"
				spec.domain = "math"
				spec.subject = "math"
				spec.hint = "去西岸花圃，分配水源，让三种植物重新开花"
				spec.lines = ["溪水回来了，可三座花圃还渴着呢。", "调节水闸，留意雨水、阳光和水流方向。最后还要为小动物留水！"]
				spec.verse = "八轮引水    ·    观察、应用、推理、综合"
				spec.story = "花圃重新开花了！你学会了分配水源、倒推水量，还给小动物留下了饮用水。"
			"mine_spun":
				spec.motif = "rail"
				spec.npc = "mechcoon"
				spec.speaker = "发条小狸猫"
				spec.lines = ["矿洞里的齿轮停了！和我一起搭矿车，沿途收集六颗星晶，重新点亮矿灯。", "看准星晶在哪条轨道，点左、中、右切换。错过星晶会失去一颗爱心。"]
				spec.verse = "矿灯亮起后，前往星湖的北桥就会开启。"
	return spec

func level():
	return Talent.level(state.xp)

func points():
	var available = level()
	for n in state.talents: available -= int(n)
	return available

func adjust(i, delta):
	if i < 0 or i >= 4 or not delta in [-1, 1]: return false
	var next = state.talents[i] + delta
	if next < 0 or next > Talent.LIMIT or (delta > 0 and points() == 0): return false
	state.talents[i] = next
	sync_legacy_to_v2()
	return true

# 寻宝术每岛拾取经验上限 20 XP（契约 22 / 卷 21，保护 24 级上限）
func award_pickup_xp(island_key: String) -> int:
	var bonus := int(state.talents[3])
	if bonus <= 0:
		return 0
	var map: Dictionary = profile().adventure.island_pickup_xp
	var used := int(map.get(island_key, 0))
	var grant := mini(bonus, maxi(0, ISLAND_PICKUP_XP_CAP - used))
	if grant > 0:
		map[island_key] = used + grant
		state.xp += grant
		sync_legacy_to_v2()
	return grant

func reward(spec: Dictionary) -> Dictionary:
	var key = spec.get("flag", spec.id)
	if state.flags.has(key): return {}
	var multiplier = 1.0
	if spec.has("trial") or not spec.has("flag"):
		multiplier = ch.tierCfg[str(int(spec.get("tier", 1)))].rewardMul
	var prize = {"nuts": roundi(spec.reward.acorns * multiplier), "xp": roundi(spec.reward.xp * multiplier), "dust": int(spec.reward.get("stardust", 0))}
	var previous = level()
	for k in prize: state[k] += prize[k]
	if level() > previous: prize.up = level() - previous
	var subject = spec.get("domain", spec.subject)
	state.growth[subject] = state.growth.get(subject, 0) + 2
	state.flags[key] = true
	var unlock = {"boss_defeated": "sunbird", "mechcoon_met": "mechcoon", "altar_lit": "firefly", "bridge_repaired": "sprout", "cart_cleared": "cloud"}.get(key, "")
	if unlock != "" and not unlock in state.pets:
		state.pets.append(unlock)
		prize.pet = data.catalogs.SPIRIT_CATALOG[unlock].name
	sync_legacy_to_v2()
	return prize

func wear(id):
	if not id in data.catalogs.HAT_CATALOG: return false
	if not id in state.hats:
		var cost = data.catalogs.HAT_CATALOG[id].cost
		if state.nuts < cost: return false
		state.nuts -= cost
		state.hats.append(id)
	state.hat = id
	sync_legacy_to_v2()
	return true

func record(topic, correct, qid = "", meta: Dictionary = {}):
	if not topic in ch.topics: return
	var now_utc := int(meta.get("utc", Time.get_unix_time_from_system()))
	var entry = state.mastery.get(topic, {"correct": 0, "attempts": 0})
	entry.attempts += 1
	entry.correct += int(correct)
	entry.last = now_utc
	state.mastery[topic] = entry
	if qid != "":
		if correct: state.mistakes.erase(qid)
		else: state.mistakes[qid] = true
	var ev := {
		"topic_id": str(topic),
		"subject": str(meta.get("subject", ch.topics[topic].get("subject", ""))),
		"item_id": str(qid if qid != "" else (str(topic) + "_" + str(entry.attempts))),
		"family_id": str(meta.get("family_id", topic)),
		"variant_root": str(meta.get("variant_root", qid if qid != "" else topic)),
		"exposure": str(meta.get("exposure", "public_practice")),
		"independent": bool(correct),
		"hint_level": str(meta.get("hint_level", "none"))
	}
	Learning.record_evidence(profile().learning_ledger, ev, now_utc)
	sync_legacy_to_v2()

func record_evidence(ev: Dictionary, now_utc: int = -1) -> Dictionary:
	var res := Learning.record_evidence(profile().learning_ledger, ev, now_utc)
	sync_legacy_to_v2()
	return res

# 契约 22：彻底拆除 1 - days * 0.08 时间衰减，长期未玩绝不扣减已获掌握度！
func mastery(topic):
	var e = state.mastery.get(topic)
	if not e is Dictionary or not e.has_all(["correct", "attempts", "last"]): return 0.0
	return clampf(float(e.correct) / maxf(4.0, float(e.attempts)), 0.0, 1.0)

func needs_review_bookmark(topic, now_utc: int = -1) -> bool:
	var e = state.mastery.get(topic)
	if not e is Dictionary or not e.has("last") or int(e.get("attempts", 0)) <= 0:
		return false
	if now_utc < 0:
		now_utc = int(Time.get_unix_time_from_system())
	var days := maxf(0.0, float(now_utc - int(e.last))) / float(Learning.SECONDS_PER_DAY)
	return days >= float(REVIEW_BOOKMARK_DAYS)

func stars(topic):
	var m = mastery(topic)
	return 3 if m >= 0.8 else 2 if m >= 0.5 else 1 if m > 0.0 else 0

# 第二部双螺旋 & 生态 & 秘境挂签 API
func set_quest_state(quest_id: String, quest_state: String):
	profile().adventure.quest_states[quest_id] = quest_state

func set_memory_choice(node_id: String, choice: String):
	profile().adventure.memory_choices[node_id] = choice

func grant_badge(badge_id: String):
	var badges: Array = profile().adventure.badges
	if not (badge_id in badges):
		badges.append(badge_id)

func add_star_rank(delta: int = 1) -> int:
	var adv: Dictionary = profile().adventure
	adv.star_rank = clampi(int(adv.get("star_rank", 1)) + delta, 1, 12)
	return int(adv.star_rank)

func record_pact(beast_id: String, info: Dictionary):
	profile().ecology.pacts[beast_id] = info.duplicate(true)

func set_active_squad(squad_ids: Array) -> bool:
	var clean := []
	for id in squad_ids:
		var s := str(id)
		if s != "" and not (s in clean) and clean.size() < 3:
			clean.append(s)
	profile().ecology.active_squad = clean
	return true

func save_sanctuary_bookmark(sanctuary_id: String, snapshot: Dictionary):
	profile().sanctuary_bookmarks[sanctuary_id] = snapshot.duplicate(true)

func get_sanctuary_bookmark(sanctuary_id: String) -> Dictionary:
	return profile().sanctuary_bookmarks.get(sanctuary_id, {})

func accessibility() -> Dictionary:
	return profile().accessibility
