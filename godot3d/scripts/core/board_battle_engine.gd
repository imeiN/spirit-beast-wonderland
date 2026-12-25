extends RefCounted
class_name BoardBattleEngine
# 契约 23 第三节：统一棋盘首领战引擎（同时驱动 1×3 首部与 3×4 第二部三阶段节拍棋盘 BG01）。
# 特性：
# 1. 支持 step_by_step（步进无计时无障碍模式）与 realtime（实时节拍模式）无缝切换。
# 2. 换宠抽屉展开时自动冻结节拍计时。
# 3. 完整支持三槽小队连携技与零灵兽「公用器械」等价触发点，绝不卡关。

const PRESET_PART1_1X3 := {
	"battle_id": "PART1_CLOUD_BOSS",
	"title": "迷糊云兽 · 1×3 符石阵",
	"rows": 1,
	"cols": 3,
	"beat_interval": 2.0,
	"max_hearts": 4,
	"stages": [
		{
			"stage": 1,
			"goal_hits": 2,
			"waves": [[Vector2i(0, 1)], [Vector2i(0, 0), Vector2i(0, 2)]],
			"combo_triggers": [{"id": "CB_PART1_WIND", "squad_req": ["cloud"], "public_instrument_cell": Vector2i(0, 2)}]
		}
	]
}

const PRESET_BG01_3X4 := {
	"battle_id": "BG01_TIDAL_NAUTILUS",
	"title": "BG01 潮汐古螺兽 · 3×4 三阶段节拍棋盘",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.6,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 潮汐波纹避让",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)],
				[Vector2i(1, 0), Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, 3)],
				[Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB02_SIPHON_WEIGHT", "squad_req": ["EC09", "EC19"], "public_instrument_cell": Vector2i(1, 3)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 潮壳共振破盾",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)],
				[Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 1)]
			],
			"combo_triggers": [
				{"id": "CB02_SIPHON_WEIGHT", "squad_req": ["EC09", "EC19"], "public_instrument_cell": Vector2i(0, 2)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · 核心反制建模台",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE01_PARITY",
			"combo_triggers": [
				{"id": "CB02_SIPHON_WEIGHT", "squad_req": ["EC09", "EC19"], "public_instrument_cell": Vector2i(2, 0)}
			]
		}
	]
}

const PRESET_BG02_3X4 := {
	"battle_id": "BG02_MONSOON_OWL",
	"title": "BG02 季风鸣钟鸮 · 3×4 斜风节拍棋盘",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.5,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 季风斜向风带",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)],
				[Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)],
				[Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 1)]
			],
			"combo_triggers": [
				{"id": "CB06_SUNDIAL_RATCHET", "squad_req": ["EC06", "EC24"], "public_instrument_cell": Vector2i(2, 0)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 双频回声风幕",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 2), Vector2i(2, 0), Vector2i(2, 2)],
				[Vector2i(0, 1), Vector2i(0, 3), Vector2i(2, 1), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB06_SUNDIAL_RATCHET", "squad_req": ["EC06", "EC24"], "public_instrument_cell": Vector2i(1, 3)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · WE02 船运紧界反制",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE02_DISPATCH",
			"combo_triggers": [
				{"id": "CB06_SUNDIAL_RATCHET", "squad_req": ["EC06", "EC24"], "public_instrument_cell": Vector2i(0, 2)}
			]
		}
	]
}

const PRESET_BG03_3X4 := {
	"battle_id": "BG03_PRISM_JELLY",
	"title": "BG03 镜海折光水母 · 3×4 三色折光棋盘",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.5,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 三色折光交叉幕",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 3), Vector2i(2, 0), Vector2i(2, 3)],
				[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)],
				[Vector2i(0, 1), Vector2i(0, 2), Vector2i(2, 1), Vector2i(2, 2)]
			],
			"combo_triggers": [
				{"id": "CB03_TERNARY_SONAR", "squad_req": ["EC15", "EC16"], "public_instrument_cell": Vector2i(0, 2)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 镜海偏振脉冲",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2), Vector2i(0, 3)],
				[Vector2i(2, 0), Vector2i(1, 2), Vector2i(0, 1), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB03_TERNARY_SONAR", "squad_req": ["EC15", "EC16"], "public_instrument_cell": Vector2i(2, 1)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · WE03 校验紧界反制",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE03_SECDED",
			"combo_triggers": [
				{"id": "CB03_TERNARY_SONAR", "squad_req": ["EC15", "EC16"], "public_instrument_cell": Vector2i(1, 3)}
			]
		}
	]
}

const PRESET_BG04_3X4 := {
	"battle_id": "BG04_FROST_CARAPACE",
	"title": "BG04 冰晶重甲龟 · 3×4 棋盘奇偶波纹",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.5,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 黑白交替霜阵",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 1), Vector2i(1, 3), Vector2i(2, 0), Vector2i(2, 2)],
				[Vector2i(0, 1), Vector2i(0, 3), Vector2i(1, 0), Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB07_BALLAST_SCALE", "squad_req": ["EC02", "EC27"], "public_instrument_cell": Vector2i(2, 3)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 蛇形寒流巡航",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)],
				[Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB07_BALLAST_SCALE", "squad_req": ["EC02", "EC27"], "public_instrument_cell": Vector2i(1, 2)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · 冰甲校验反制台",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE03_SECDED",
			"combo_triggers": [
				{"id": "CB07_BALLAST_SCALE", "squad_req": ["EC02", "EC27"], "public_instrument_cell": Vector2i(0, 1)}
			]
		}
	]
}

const PRESET_BG05_3X4 := {
	"battle_id": "BG05_MOSS_DEER",
	"title": "BG05 苍苔鹿灵 · 3×4 等差光苔棋盘",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.5,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 雾林等差光苔",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 2), Vector2i(1, 3)],
				[Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)],
				[Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB10_PARETO_ABACUS", "squad_req": ["EC05", "EC10"], "public_instrument_cell": Vector2i(2, 2)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 双标交叉雾影",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)],
				[Vector2i(0, 1), Vector2i(0, 2), Vector2i(2, 1), Vector2i(2, 2)]
			],
			"combo_triggers": [
				{"id": "CB10_PARETO_ABACUS", "squad_req": ["EC05", "EC10"], "public_instrument_cell": Vector2i(1, 1)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · WE04 对偶上界反制",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE04_DUAL",
			"combo_triggers": [
				{"id": "CB10_PARETO_ABACUS", "squad_req": ["EC05", "EC10"], "public_instrument_cell": Vector2i(0, 0)}
			]
		}
	]
}

const PRESET_BG06_3X4 := {
	"battle_id": "BG06_MAGNET_PANGOLIN",
	"title": "BG06 玄晶巨穿山甲 · 3×4 磁极冲锋棋盘",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.45,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 磁极直线折返",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)],
				[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)],
				[Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB05_MAG_RAIL_GLIDE", "squad_req": ["EC22", "EC28"], "public_instrument_cell": Vector2i(0, 3)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 晶柱同极反弹",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)],
				[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
			],
			"combo_triggers": [
				{"id": "CB05_MAG_RAIL_GLIDE", "squad_req": ["EC22", "EC28"], "public_instrument_cell": Vector2i(2, 1)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · 磁极配平反制台",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE04_DUAL",
			"combo_triggers": [
				{"id": "CB05_MAG_RAIL_GLIDE", "squad_req": ["EC22", "EC28"], "public_instrument_cell": Vector2i(1, 0)}
			]
		}
	]
}

const PRESET_BG07_3X4 := {
	"battle_id": "BG07_SKY_ALBATROSS",
	"title": "BG07 苍穹信天翁王 · 3×4 高空侧风棋盘",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.45,
	"max_hearts": 5,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 顺逆侧风走廊",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
				[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
				[Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
			],
			"combo_triggers": [
				{"id": "CB04_LEAF_WIND_FERRY", "squad_req": ["EC11", "EC14"], "public_instrument_cell": Vector2i(1, 3)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 浮石交叉气流",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 2), Vector2i(2, 1), Vector2i(2, 3)],
				[Vector2i(0, 1), Vector2i(0, 3), Vector2i(2, 0), Vector2i(2, 2)]
			],
			"combo_triggers": [
				{"id": "CB04_LEAF_WIND_FERRY", "squad_req": ["EC11", "EC14"], "public_instrument_cell": Vector2i(1, 2)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · WE02 航程紧界反制",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE02_DISPATCH",
			"combo_triggers": [
				{"id": "CB04_LEAF_WIND_FERRY", "squad_req": ["EC11", "EC14"], "public_instrument_cell": Vector2i(0, 0)}
			]
		}
	]
}

const PRESET_BG08_3X4 := {
	"battle_id": "BG08_CRYSTAL_WHALE",
	"title": "BG08 瀚海晶鲸 · 3×4 四阶段终局大合奏",
	"rows": 3,
	"cols": 4,
	"beat_interval": 1.45,
	"max_hearts": 6,
	"stages": [
		{
			"stage": 1,
			"name": "阶段一 · 水相潮汐共振",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)],
				[Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB12_STAR_ANCHOR_SYMPHONY", "squad_req": ["EC25", "EC36"], "public_instrument_cell": Vector2i(1, 3)}
			]
		},
		{
			"stage": 2,
			"name": "阶段二 · 风相斜向和鸣",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2)],
				[Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 1)]
			],
			"combo_triggers": [
				{"id": "CB12_STAR_ANCHOR_SYMPHONY", "squad_req": ["EC25", "EC36"], "public_instrument_cell": Vector2i(2, 0)}
			]
		},
		{
			"stage": 3,
			"name": "阶段三 · 光相黑白奇偶潮",
			"goal_hits": 2,
			"waves": [
				[Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 1), Vector2i(1, 3), Vector2i(2, 0), Vector2i(2, 2)],
				[Vector2i(0, 1), Vector2i(0, 3), Vector2i(1, 0), Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, 3)]
			],
			"combo_triggers": [
				{"id": "CB12_STAR_ANCHOR_SYMPHONY", "squad_req": ["EC25", "EC36"], "public_instrument_cell": Vector2i(0, 2)}
			]
		},
		{
			"stage": 4,
			"name": "阶段四 · 零号星锚终局反制台",
			"goal_hits": 1,
			"waves": [[Vector2i(1, 1), Vector2i(1, 2)]],
			"core_workbench": "WB_WE04_DUAL",
			"combo_triggers": [
				{"id": "CB12_STAR_ANCHOR_SYMPHONY", "squad_req": ["EC25", "EC36"], "public_instrument_cell": Vector2i(1, 0)}
			]
		}
	]
}

var config: Dictionary = {}
var rows: int = 3
var cols: int = 4
var stage_index: int = 0
var stage_hits: int = 0
var beat: int = 0
var beat_timer: float = 0.0
var step_by_step: bool = true
var paused: bool = false
var hearts: int = 5
var player_cell: Vector2i = Vector2i(1, 0)
var last_safe_cell: Vector2i = Vector2i(1, 0)
var guard_cooldown: int = 0
var active_squad: Array = []
var status: String = "active" # active | need_workbench | won | lost
var last_event: String = ""

func _init(cfg: Dictionary = {}, squad: Array = [], step_mode: bool = true):
	setup(PRESET_BG01_3X4 if cfg.is_empty() else cfg, squad, step_mode)

func setup(cfg: Dictionary, squad: Array = [], step_mode: bool = true):
	config = cfg.duplicate(true)
	rows = int(config.get("rows", 3))
	cols = int(config.get("cols", 4))
	hearts = int(config.get("max_hearts", 5))
	stage_index = 0
	stage_hits = 0
	beat = 0
	beat_timer = 0.0
	step_by_step = step_mode
	paused = false
	active_squad = squad.duplicate()
	player_cell = Vector2i(mini(1, rows - 1), 0)
	last_safe_cell = player_cell
	guard_cooldown = 0
	status = "active"
	last_event = "battle_started"

func current_stage() -> Dictionary:
	var stages: Array = config.get("stages", [])
	if stage_index < 0 or stage_index >= stages.size():
		return {}
	return stages[stage_index]

func current_danger_cells() -> Array:
	var st := current_stage()
	var waves: Array = st.get("waves", [])
	if waves.is_empty():
		return []
	return waves[beat % waves.size()]

func next_danger_cells() -> Array:
	var st := current_stage()
	var waves: Array = st.get("waves", [])
	if waves.is_empty():
		return []
	return waves[(beat + 1) % waves.size()]

func next_two_danger_cells() -> Array:
	var st := current_stage()
	var waves: Array = st.get("waves", [])
	if waves.is_empty():
		return []
	return waves[(beat + 2) % waves.size()]

func set_paused(is_paused: bool):
	paused = is_paused

func set_step_by_step(enabled: bool):
	step_by_step = enabled
	beat_timer = 0.0

func tick(dt: float) -> bool:
	if status != "active" or paused or step_by_step:
		return false
	beat_timer += dt
	var interval: float = float(config.get("beat_interval", 1.6))
	if beat_timer >= interval:
		beat_timer -= interval
		advance_beat()
		return true
	return false

func move_player(delta: Vector2i) -> Dictionary:
	if status != "active" or paused:
		return {"moved": false, "beat_advanced": false}
	var prev_safe := player_cell
	if not (prev_safe in current_danger_cells()):
		last_safe_cell = prev_safe
	var target := Vector2i(clampi(player_cell.x + delta.x, 0, rows - 1), clampi(player_cell.y + delta.y, 0, cols - 1))
	player_cell = target
	var advanced := false
	if step_by_step:
		advance_beat(false)
		advanced = true
	return {"moved": true, "cell": player_cell, "beat_advanced": advanced, "hearts": hearts, "status": status}

# 05I：举板与移动互斥；举板挡住本拍擦伤并令下一拍进入护板翻面冷却（cooldown=1）
func guard_beat() -> Dictionary:
	if status != "active" or paused:
		return {"ok": false, "reason": "not_active"}
	if guard_cooldown > 0:
		return {"ok": false, "reason": "guard_cooldown", "guard_cooldown": guard_cooldown}
	var res := advance_beat(true)
	res["ok"] = true
	return res

func advance_beat(is_guarding: bool = false) -> Dictionary:
	if status != "active" or paused:
		return {"beat": beat, "hit": false, "status": status}
	# 注意：不在 beat+1 之前覆写 last_safe_cell，确保玩家在步进或实时模式下踏入下一拍危险格时仍能精确退回上一安全格（05I）
	beat += 1
	var danger := current_danger_cells()
	var hit := player_cell in danger
	if is_guarding:
		guard_cooldown = 1
		hit = false
		if not (player_cell in danger):
			last_safe_cell = player_cell
		last_event = "wave_guarded"
	else:
		guard_cooldown = maxi(0, guard_cooldown - 1)
		if hit:
			hearts = maxi(0, hearts - 1)
			# 05I：被波纹擦中退回上一安全格并重放本拍（若耗尽爱心则重开本阶段）
			player_cell = last_safe_cell
			beat = maxi(0, beat - 1)
			last_event = "wave_hit_knockback"
			if hearts <= 0:
				status = "lost"
		else:
			last_safe_cell = player_cell
			last_event = "wave_dodged"
	return {"beat": beat, "hit": hit, "guarded": is_guarding, "guard_cooldown": guard_cooldown, "hearts": hearts, "status": status}

func can_trigger_combo(combo_id: String) -> Dictionary:
	var st := current_stage()
	for trig in st.get("combo_triggers", []):
		if str(trig.get("id", "")) != combo_id:
			continue
		var req: Array = trig.get("squad_req", [])
		var has_squad := not req.is_empty()
		for r in req:
			if not (str(r) in active_squad):
				has_squad = false
				break
		if has_squad:
			return {"ok": true, "via": "squad_combo"}
		# 零灵兽兜底：站在公用器械等价触发格上同样可释放连携反制！
		var inst_cell: Vector2i = trig.get("public_instrument_cell", Vector2i(-1, -1))
		if player_cell == inst_cell:
			return {"ok": true, "via": "public_instrument"}
		return {"ok": false, "reason": "move_to_public_instrument", "instrument_cell": inst_cell}
	return {"ok": false, "reason": "combo_not_in_stage"}

func trigger_combo(combo_id: String) -> Dictionary:
	if status != "active" or paused:
		return {"ok": false, "reason": "not_active"}
	var check := can_trigger_combo(combo_id)
	if not check.ok:
		return check
	var st := current_stage()
	beat += 1
	guard_cooldown = maxi(0, guard_cooldown - 1)
	stage_hits += 1
	last_event = "combo_triggered:" + str(check.via)
	var needed := int(st.get("goal_hits", 1))
	if stage_hits >= needed:
		if st.has("core_workbench"):
			status = "need_workbench"
			return {"ok": true, "via": check.via, "stage_cleared": true, "open_workbench": str(st.core_workbench)}
		stage_index += 1
		stage_hits = 0
		var stages: Array = config.get("stages", [])
		if stage_index >= stages.size():
			status = "won"
		elif stages[stage_index].has("core_workbench"):
			# 进入阶段三，允许直接触发核心反制台或按步进操作
			last_event = "entered_stage_3"
	return {"ok": true, "via": check.via, "stage_index": stage_index, "status": status}

func complete_core_workbench(passed: bool) -> Dictionary:
	if status != "need_workbench":
		return {"ok": false, "status": status}
	if passed:
		stage_index += 1
		stage_hits = 0
		var stages: Array = config.get("stages", [])
		status = "won" if stage_index >= stages.size() else "active"
		last_event = "workbench_counter_success"
		return {"ok": true, "status": status}
	# 取消或未通过反制台时恢复 active，防止永久卡死在 need_workbench
	status = "active"
	stage_hits = maxi(0, stage_hits - 1)
	last_event = "workbench_retry"
	return {"ok": false, "status": status}
