extends Node
## Global RPG Save State, Quest Progression, Companion Spirits, Knowledge Compendium & Secret Treehouse Inventory

signal state_changed

const SAVE_PATH := "user://spirit_beast_save_v1.json"
## Bump when the save schema changes; load_game() maps older versions forward.
const SAVE_VERSION := 3

## Knowledge points tracked for mastery. Mastery folds answer accuracy, attempt
## count (confidence) and recency (spaced-repetition decay) into a 0..1 score.
const MASTERY_TOPICS := {
	"oracle_shape": "象形字 · 日月山水",
	"measure_word": "量词 · 条与座",
	"tone_3": "拼音 · 第三声",
	"couplet": "对韵歌 · 词语相对",
	"compound_char": "会意字 · 合字成义",
	"math20": "数学 · 20以内加减"
}

## Hero Definitions (3 Playable Cute Animal Protagonists)
const HERO_CATALOG := {
	"fox": {
		"id": "fox",
		"name": "阿墨",
		"species": "机灵小赤狐",
		"title": "字源寻宝探险家",
		"primary_col": Color("#F97316"),
		"belly_col": Color("#FFF7ED"),
		"accent_col": Color("#C2410C"),
		"starter_pet": "firefly",
		"desc": "耳朵灵动、背着小竹篓，擅长从大自然万物中发现古汉字与故事的秘密！"
	},
	"panda": {
		"id": "panda",
		"name": "团团",
		"species": "功夫小熊猫",
		"title": "奇械桥梁建造师",
		"primary_col": Color("#1E293B"),
		"belly_col": Color("#F8FAFC"),
		"accent_col": Color("#059669"),
		"starter_pet": "sprout",
		"desc": "圆滚滚力量大，最擅长搭建稳固的木石桥梁、配平天平与端正笔顺！"
	},
	"bunny": {
		"id": "bunny",
		"name": "糯糯",
		"species": "星月垂耳兔",
		"title": "音律古诗小法师",
		"primary_col": Color("#F472B6"),
		"belly_col": Color("#FFF1F2"),
		"accent_col": Color("#7C3AED"),
		"starter_pet": "cloud",
		"desc": "围着星光音符围巾，能把拼音四声与古诗对韵化成悦耳的声波魔法！"
	}
}

## Collectible Spirit Companions (Starter Pets + Captured Chapter Guardian Spirits)
const SPIRIT_CATALOG := {
	"firefly": {
		"id": "firefly",
		"name": "流萤星灵",
		"element": "光·启蒙",
		"color": Color("#FACC15"),
		"lore": "提着微光小灯笼的初始跟宠，在漆黑森林里为你照亮前路。"
	},
	"sprout": {
		"id": "sprout",
		"name": "竹笋团子",
		"element": "木·生长",
		"color": Color("#22C55E"),
		"lore": "头顶两片嫩绿竹叶的初始跟宠，最喜欢看你修桥盖树屋。"
	},
	"cloud": {
		"id": "cloud",
		"name": "云朵绵绵",
		"element": "风·声律",
		"color": Color("#38BDF8"),
		"lore": "软乎乎会哼歌的初始跟宠，听到优美诗句就会冒出彩虹泡泡。"
	},
	"sunbird": {
		"id": "sunbird",
		"name": "日曜小金乌",
		"element": "火·汉字神兽",
		"color": Color("#F59E0B"),
		"lore": "晨曦森友岛的守护神兽！精通《日月水火》与《对韵歌》，被你从迷糊灰雾中净化收服！"
	},
	"mechcoon": {
		"id": "mechcoon",
		"name": "发条小狸猫",
		"element": "金·数理神兽",
		"color": Color("#06B6D4"),
		"lore": "奇械矿山前哨站的算术小精灵，尾巴像精密齿轮，能一眼算出天平两端的重量！"
	}
}

## Hats / Outfits for Hero Customization in Treehouse
const HAT_CATALOG := {
	"none": {"id": "none", "name": "清爽原貌", "cost": 0, "color": Color.TRANSPARENT},
	"straw_hat": {"id": "straw_hat", "name": "探险家小草帽", "cost": 20, "color": Color("#FBBF24")},
	"scholar_cap": {"id": "scholar_cap", "name": "小状元书生冠", "cost": 35, "color": Color("#DC2626")},
	"wizard_hat": {"id": "wizard_hat", "name": "星辰大法师帽", "cost": 50, "color": Color("#6D28D9")}
}

## Treehouse Furniture Shop & Placement Catalog
const FURNITURE_CATALOG := {
	"bookshelf": {"id": "bookshelf", "name": "古诗万卷书架", "cost": 25, "default_pos": Vector2(280, 300)},
	"lantern": {"id": "lantern", "name": "暖阳纸灯笼", "cost": 20, "default_pos": Vector2(500, 260)},
	"cushion": {"id": "cushion", "name": "绒绒蘑菇坐垫", "cost": 15, "default_pos": Vector2(420, 470)},
	"telescope": {"id": "telescope", "name": "观星铜望远镜", "cost": 40, "default_pos": Vector2(880, 320)},
	"bonsai": {"id": "bonsai", "name": "迎客小松盆景", "cost": 30, "default_pos": Vector2(740, 480)},
	"globe": {"id": "globe", "name": "奇械齿轮地球仪", "cost": 45, "default_pos": Vector2(610, 340)}
}

var hero_created: bool = false
var hero_id: String = "fox"
var hero_custom_name: String = "阿墨"
var hero_level: int = 1
var hero_xp: int = 0
var acorns: int = 30
var equipped_hat: String = "none"
var owned_hats: Array = ["none"]

var active_pet_id: String = "firefly"
var captured_spirits: Array = ["firefly"]
var unlocked_cards: Array = [] # Learned Chinese & Math knowledge cards!
## Per-topic learning telemetry: topic -> {"correct": int, "attempts": int, "last": int(unix)}
var mastery: Dictionary = {}

## Chapter 1 ("晨曦森友岛" — Grade 1 Unit 1 Literacy + Sound Valley + Math Balance Bridge) World Flags
var world_flags := {
	"altar_lit": false,        # Quest 1: 日月水火 Oracle Totem Altar -> lights up dark forest into golden dawn!
	"bridge_repaired": false,  # Quest 2: 河狸木匠 Broken Bridge -> Word Measure & Number Balance repairs bridge!
	"cart_cleared": false,     # Quest 3: 百灵鸟四声调音律矿车 -> clears sonic crystal barrier!
	"boss_defeated": false     # Quest 4: 山谷守关 Boss「迷糊云雾兽」Turn-Based Magic Battle -> captures 日曜小金乌!
}

var player_last_pos: Vector2 = Vector2(360, 560)
var owned_furniture: Array = ["cushion"]
var furniture_positions: Dictionary = {
	"cushion": [420.0, 470.0]
}

func _ready() -> void:
	load_game()

func create_new_hero(chosen_id: String, custom_name: String) -> void:
	hero_id = chosen_id if HERO_CATALOG.has(chosen_id) else "fox"
	var meta: Dictionary = HERO_CATALOG[hero_id]
	hero_custom_name = custom_name.strip_edges() if not custom_name.strip_edges().is_empty() else String(meta["name"])
	hero_created = true
	hero_level = 1
	hero_xp = 0
	acorns = 35
	equipped_hat = "none"
	owned_hats = ["none"]
	active_pet_id = String(meta["starter_pet"])
	captured_spirits = [active_pet_id]
	unlocked_cards = []
	mastery = {}
	world_flags = {
		"altar_lit": false,
		"bridge_repaired": false,
		"cart_cleared": false,
		"boss_defeated": false
	}
	player_last_pos = Vector2(370, 850)
	owned_furniture = ["cushion"]
	furniture_positions = {"cushion": [420.0, 470.0]}
	save_game()
	state_changed.emit()

func add_rewards(acorn_gain: int, xp_gain: int, card_entry: Dictionary = {}) -> void:
	acorns += acorn_gain
	hero_xp += xp_gain
	while hero_xp >= hero_level * 50:
		hero_xp -= hero_level * 50
		hero_level += 1
	if not card_entry.is_empty():
		var cid := String(card_entry.get("id", ""))
		var exists := false
		for c in unlocked_cards:
			if String(c.get("id", "")) == cid:
				exists = true
				break
		if not exists:
			unlocked_cards.append(card_entry)
	save_game()
	state_changed.emit()

## Record one answer attempt for a knowledge topic. `correct` adds to both
## counters; a wrong answer still counts as an attempt so accuracy drops.
func record_mastery(topic: String, correct: bool) -> void:
	if not MASTERY_TOPICS.has(topic):
		return
	var e: Dictionary = mastery.get(topic, {"correct": 0, "attempts": 0, "last": 0})
	e["attempts"] = int(e.get("attempts", 0)) + 1
	if correct:
		e["correct"] = int(e.get("correct", 0)) + 1
	e["last"] = int(Time.get_unix_time_from_system())
	mastery[topic] = e
	save_game()
	state_changed.emit()

## 0..1 mastery = accuracy × confidence(sample size) × recency(spaced repetition).
## Never learned -> 0; one perfect answer is not enough for full mastery.
func get_mastery(topic: String) -> float:
	if not mastery.has(topic):
		return 0.0
	var e: Dictionary = mastery[topic]
	var attempts := maxi(1, int(e.get("attempts", 0)))
	var correct := clampi(int(e.get("correct", 0)), 0, attempts)
	var accuracy := float(correct) / float(attempts)
	var confidence := clampf(float(attempts) / 4.0, 0.0, 1.0)
	var last := int(e.get("last", 0))
	var recency := 1.0
	if last > 0:
		var days := float(maxi(0, Time.get_unix_time_from_system() - last)) / 86400.0
		recency = clampf(1.0 - days * 0.08, 0.45, 1.0)
	return clampf(accuracy * confidence * recency, 0.0, 1.0)

func get_mastery_stars(topic: String) -> int:
	var m := get_mastery(topic)
	if m >= 0.8:
		return 3
	if m >= 0.5:
		return 2
	if m > 0.0:
		return 1
	return 0

## Battle damage multiplier from mastery: unlearned 0.75x, mastered 1.35x.
func mastery_damage_mult(topic: String) -> float:
	return 0.75 + get_mastery(topic) * 0.6

func capture_spirit(spirit_id: String) -> void:
	if not captured_spirits.has(spirit_id):
		captured_spirits.append(spirit_id)
	active_pet_id = spirit_id
	save_game()
	state_changed.emit()

func set_world_flag(flag_name: String, val: bool = true) -> void:
	world_flags[flag_name] = val
	save_game()
	state_changed.emit()

func get_current_quest_hint() -> String:
	if not bool(world_flags.get("altar_lit", false)):
		return "去北边草地找猫头鹰爷爷"
	if not bool(world_flags.get("bridge_repaired", false)):
		return "去河边帮河狸木匠修木桥"
	if not bool(world_flags.get("cart_cleared", false)):
		return "过桥去东南边找百灵鸟"
	if not bool(world_flags.get("boss_defeated", false)):
		return "去东北山谷唤醒迷糊云兽"
	return "自由探索小岛，或回树屋布置家园"

func save_game() -> void:
	var payload := {
		"save_version": SAVE_VERSION,
		"hero_created": hero_created,
		"hero_id": hero_id,
		"hero_custom_name": hero_custom_name,
		"hero_level": hero_level,
		"hero_xp": hero_xp,
		"acorns": acorns,
		"equipped_hat": equipped_hat,
		"owned_hats": owned_hats,
		"active_pet_id": active_pet_id,
		"captured_spirits": captured_spirits,
		"unlocked_cards": unlocked_cards,
		"mastery": mastery,
		"world_flags": world_flags,
		"player_last_pos": [player_last_pos.x, player_last_pos.y],
		"owned_furniture": owned_furniture,
		"furniture_positions": furniture_positions
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("[GameState] Save file is not a valid object; starting fresh.")
		return
	var d: Dictionary = parsed

	# Version 1 files had no "save_version" key. Treat them as legacy and let
	# each migration step fill in fields added since.
	var version := int(d.get("save_version", 1))
	if version > SAVE_VERSION:
		push_warning("[GameState] Save version %d is newer than supported %d; loading defensively." % [version, SAVE_VERSION])
	version = mini(version, SAVE_VERSION)
	var data := _migrate_save(d, version)

	hero_created = bool(data.get("hero_created", false))
	hero_id = String(data.get("hero_id", "fox"))
	hero_custom_name = String(data.get("hero_custom_name", "阿墨"))
	hero_level = maxi(1, int(data.get("hero_level", 1)))
	hero_xp = maxi(0, int(data.get("hero_xp", 0)))
	acorns = maxi(0, int(data.get("acorns", 30)))
	equipped_hat = String(data.get("equipped_hat", "none"))
	owned_hats = _safe_string_array(data.get("owned_hats", ["none"]), ["none"])
	active_pet_id = String(data.get("active_pet_id", "firefly"))
	captured_spirits = _safe_string_array(data.get("captured_spirits", ["firefly"]), ["firefly"])
	unlocked_cards = _safe_dict_array(data.get("unlocked_cards", []))
	mastery = _safe_mastery(data.get("mastery", {}))
	owned_furniture = _safe_string_array(data.get("owned_furniture", ["cushion"]), ["cushion"])

	# world_flags: never let a corrupt save drop a required quest key.
	for key in world_flags.keys():
		world_flags[key] = false
	var wf = data.get("world_flags", {})
	if typeof(wf) == TYPE_DICTIONARY:
		for k in wf.keys():
			world_flags[String(k)] = bool(wf[k])

	var pp = data.get("player_last_pos", [340.0, 560.0])
	if typeof(pp) == TYPE_ARRAY and pp.size() >= 2:
		player_last_pos = Vector2(float(pp[0]), float(pp[1]))
	var fp = data.get("furniture_positions", {"cushion": [420.0, 470.0]})
	if typeof(fp) == TYPE_DICTIONARY:
		furniture_positions = fp

## Applies schema migrations in order. Each step returns a new dictionary so the
## parsed original is never mutated. Add a step here whenever SAVE_VERSION bumps.
func _migrate_save(data: Dictionary, from_version: int) -> Dictionary:
	var result := data.duplicate(true)
	if from_version <= 1:
		# v1 -> v2: save_version was absent; defaults cover the added fields.
		if not result.has("save_version"):
			result["save_version"] = 2
	if from_version <= 2:
		# v2 -> v3: mastery telemetry added; old saves simply start with none.
		if not result.has("mastery"):
			result["mastery"] = {}
	return result

func _safe_string_array(raw, fallback: Array) -> Array:
	if typeof(raw) != TYPE_ARRAY:
		return fallback.duplicate()
	var out: Array = []
	for item in raw:
		out.append(String(item))
	return out if not out.is_empty() else fallback.duplicate()

func _safe_mastery(raw) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var out: Dictionary = {}
	for k in raw.keys():
		var topic := String(k)
		if not MASTERY_TOPICS.has(topic):
			continue
		var e = raw[k]
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var attempts := clampi(int(e.get("attempts", 0)), 0, 100000)
		out[topic] = {
			"correct": clampi(int(e.get("correct", 0)), 0, attempts),
			"attempts": attempts,
			"last": maxi(0, int(e.get("last", 0)))
		}
	return out

func _safe_dict_array(raw) -> Array:
	if typeof(raw) != TYPE_ARRAY:
		return []
	var out: Array = []
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			out.append(item)
	return out
