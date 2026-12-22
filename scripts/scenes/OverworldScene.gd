class_name OverworldScene
extends Node2D
## Serene Hand-Painted Watercolor Picture-Book Island ("晨曦森友岛")
## Gameplay coordinator only: owns mutable world state, routes input, drives
## quests. Painting lives in WorldRenderer, chrome in WorldHUD, data in WorldConfig.

const WorldConfig = preload("res://scripts/config/WorldConfig.gd")
const WorldHUD = preload("res://scripts/ui/WorldHUD.gd")
const WorldRenderer = preload("res://scripts/scenes/WorldRenderer.gd")

signal enter_treehouse_requested
signal open_compendium_requested
signal start_boss_battle_requested
signal switch_hero_requested

var _world_canvas: Node2D
var _camera: Camera2D
var _hud_layer
var _renderer

var _player_pos: Vector2 = Vector2(370, 850)
var _pet_pos: Vector2 = Vector2(320, 865)
var _facing_x: float = 1.0
var _is_walking: bool = false
var _walk_target: Vector2 = Vector2(-1, -1)
var _walk_queue: Array = []
var _walk_final_dest: Vector2 = Vector2(-1, -1)
var _pending_interact_id: String = ""
var _pending_acorn_idx: int = -1
var _hover_world_pos: Vector2 = Vector2(-1, -1)
var _hover_spot_id: String = ""
var _hover_label: String = ""
var _mouse_held: bool = false
var _t: float = 0.0
var _dawn_blend: float = 0.0
var _hero_emote: String = ""
var _hero_emote_timer: float = 0.0
var _talking_npc_kind: String = ""
var _foot_puffs: Array = []
var _puff_cd: float = 0.0

var _modal_open: bool = false
var _acorn_pickups: Array = []
var _interactables: Array = []
var _nearest_spot: Dictionary = {}

func _ready() -> void:
	_player_pos = Vector2(
		clampf(GameState.player_last_pos.x, 120.0, WorldConfig.WORLD_W - 120.0),
		clampf(GameState.player_last_pos.y, 160.0, WorldConfig.WORLD_H - 90.0)
	)
	_player_pos = _resolve_world_Bounds(_player_pos)
	_pet_pos = _player_pos + Vector2(-52, 14)
	_dawn_blend = 1.0 if bool(GameState.world_flags.get("altar_lit", false)) else 0.0
	_populate_landmarks()

	_world_canvas = Node2D.new()
	_world_canvas.draw.connect(_draw_world)
	add_child(_world_canvas)

	_camera = Camera2D.new()
	_camera.position = _player_pos
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(WorldConfig.WORLD_W)
	_camera.limit_bottom = int(WorldConfig.WORLD_H)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	add_child(_camera)

	_hud_layer = WorldHUD.new()
	add_child(_hud_layer)
	_hud_layer.ground_input.connect(_on_ground_input)
	_hud_layer.treehouse_requested.connect(_on_hud_treehouse)
	_hud_layer.compendium_requested.connect(_on_hud_compendium)
	_hud_layer.switch_hero_requested.connect(_on_hud_switch_hero)
	_hud_layer.interact_requested.connect(_trigger_nearest_interaction)

	_renderer = WorldRenderer.new(self)

	_refresh_hud()
	GameState.state_changed.connect(_refresh_hud)

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_hud):
		GameState.state_changed.disconnect(_refresh_hud)

func _populate_landmarks() -> void:
	_acorn_pickups = []
	for pos in WorldConfig.make_acorn_spawns():
		_acorn_pickups.append({"pos": pos, "taken": false})
	_interactables = WorldConfig.make_interactables()

# --- HUD delegates -------------------------------------------------------------

func _on_hud_treehouse() -> void:
	GameState.player_last_pos = _player_pos
	enter_treehouse_requested.emit()

func _on_hud_compendium() -> void:
	GameState.player_last_pos = _player_pos
	open_compendium_requested.emit()

func _on_hud_switch_hero() -> void:
	GameState.player_last_pos = _player_pos
	switch_hero_requested.emit()

func show_toast(msg: String) -> void:
	if _hud_layer:
		_hud_layer.show_toast(msg)

func _refresh_hud() -> void:
	if not _hud_layer:
		return
	_hud_layer.refresh(
		"%s  ·  橡果 %d" % [GameState.hero_custom_name, GameState.acorns],
		GameState.get_current_quest_hint()
	)

# --- Frame loop ----------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	var target_dawn := 1.0 if bool(GameState.world_flags.get("altar_lit", false)) else 0.0
	_dawn_blend = move_toward(_dawn_blend, target_dawn, delta * 0.55)

	if _hero_emote_timer > 0.0:
		_hero_emote_timer = maxf(0.0, _hero_emote_timer - delta)
		if _hero_emote_timer <= 0.0:
			_hero_emote = ""

	if not _modal_open:
		_update_movement(delta)
		_check_acorn_pickups()
		_check_nearest_interactable()
	else:
		_is_walking = false

	# Soft watercolor footstep dust puffs while walking
	if _puff_cd > 0.0:
		_puff_cd = maxf(0.0, _puff_cd - delta)
	if _is_walking and _puff_cd <= 0.0:
		_puff_cd = 0.16
		_foot_puffs.append({
			"pos": _player_pos + Vector2(-10.0 * _facing_x + randf_range(-5.0, 5.0), 16.0 + randf_range(-3.0, 3.0)),
			"vel": Vector2(-18.0 * _facing_x, -12.0),
			"r": randf_range(5.5, 8.5),
			"life": 0.48,
			"max_life": 0.48
		})
	for i in range(_foot_puffs.size() - 1, -1, -1):
		var pf: Dictionary = _foot_puffs[i]
		pf["pos"] = Vector2(pf["pos"]) + Vector2(pf["vel"]) * delta
		pf["life"] = float(pf["life"]) - delta
		if float(pf["life"]) <= 0.0:
			_foot_puffs.remove_at(i)

	var desired_pet := _player_pos + Vector2(-54.0 * _facing_x, 12.0)
	_pet_pos = _pet_pos.lerp(desired_pet, minf(1.0, delta * 5.0))
	_camera.position = _player_pos
	_world_canvas.queue_redraw()

func _keyboard_move_vector() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.limit_length(1.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if _modal_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_E:
			if not _nearest_spot.is_empty():
				_trigger_nearest_interaction()

func _update_movement(delta: float) -> void:
	var dir := _keyboard_move_vector()
	var speed := 275.0
	if dir.length() > 0.05:
		_clear_walk_plan()
	else:
		if _walk_target.x < 0.0 and not _walk_queue.is_empty():
			_walk_target = _walk_queue.pop_front()
		if _walk_target.x >= 0.0:
			var diff := _walk_target - _player_pos
			if diff.length() < 12.0:
				_player_pos = _resolve_world_Bounds(_walk_target)
				if not _walk_queue.is_empty():
					_walk_target = _walk_queue.pop_front()
				else:
					_walk_target = Vector2(-1, -1)
					_walk_final_dest = Vector2(-1, -1)
					_on_reached_click_destination()
			else:
				dir = diff.normalized()

	_is_walking = dir.length() > 0.05
	if _is_walking:
		if absf(dir.x) > 0.08:
			_facing_x = 1.0 if dir.x > 0.0 else -1.0
		_player_pos = _resolve_world_Bounds(_player_pos + dir * speed * delta)

	# Auto-trigger pending clicked NPC/Door as soon as hero walks within reach!
	if not _pending_interact_id.is_empty():
		var target_spot := _find_spot_by_id(_pending_interact_id)
		if not target_spot.is_empty() and _player_pos.distance_to(target_spot["pos"]) <= float(target_spot["radius"]) - 10.0:
			var sid := _pending_interact_id
			_clear_walk_plan()
			_nearest_spot = target_spot
			_trigger_spot_by_id(sid)

func _clear_walk_plan() -> void:
	_walk_target = Vector2(-1, -1)
	_walk_queue.clear()
	_walk_final_dest = Vector2(-1, -1)
	_pending_interact_id = ""
	_pending_acorn_idx = -1

func _find_spot_by_id(sid: String) -> Dictionary:
	for s in _interactables:
		if String(s["id"]) == sid:
			return s
	return {}

func _on_reached_click_destination() -> void:
	if not _pending_interact_id.is_empty():
		var sid := _pending_interact_id
		_pending_interact_id = ""
		var sp := _find_spot_by_id(sid)
		if not sp.is_empty():
			_nearest_spot = sp
			_trigger_spot_by_id(sid)

func _stream_center_x(y: float) -> float:
	return WorldConfig.stream_center_x(y)

func _resolve_world_Bounds(candidate: Vector2) -> Vector2:
	var p := Vector2(
		clampf(candidate.x, WorldConfig.BOUND_LEFT, WorldConfig.WORLD_W - WorldConfig.BOUND_RIGHT_MARGIN),
		clampf(candidate.y, WorldConfig.BOUND_TOP, WorldConfig.WORLD_H - WorldConfig.BOUND_BOTTOM_MARGIN)
	)
	var bridge_ok := bool(GameState.world_flags.get("bridge_repaired", false))
	var scx := WorldConfig.stream_center_x(p.y)
	var half_w := WorldConfig.STREAM_HALF_W
	var in_stream := p.x > (scx - half_w) and p.x < (scx + half_w)
	var on_bridge := p.y > WorldConfig.BRIDGE_Y_MIN and p.y < WorldConfig.BRIDGE_Y_MAX
	if in_stream and not (bridge_ok and on_bridge):
		if _player_pos.x <= scx:
			p.x = scx - half_w
		else:
			p.x = scx + half_w

	var cart_ok := bool(GameState.world_flags.get("cart_cleared", false))
	if not cart_ok and p.x > (scx + half_w) and p.y < WorldConfig.MIST_BARRIER_Y:
		p.y = maxf(p.y, WorldConfig.MIST_BARRIER_Y)
	return p

func _get_world_mouse() -> Vector2:
	if _world_canvas:
		return _world_canvas.get_global_mouse_position()
	return _player_pos

func _hit_test_spot(world_pt: Vector2) -> Dictionary:
	for spot in _interactables:
		var hr: Rect2 = spot["hit_rect"]
		if hr.has_point(world_pt) or world_pt.distance_to(spot["pos"]) < 72.0:
			return spot
	return {}

func _hit_test_acorn(world_pt: Vector2) -> int:
	for i in range(_acorn_pickups.size()):
		var ac: Dictionary = _acorn_pickups[i]
		if not bool(ac["taken"]) and world_pt.distance_to(ac["pos"]) < 36.0:
			return i
	return -1

func _plan_walk_to(raw_dest: Vector2, interact_id: String = "") -> void:
	var dest := Vector2(
		clampf(raw_dest.x, WorldConfig.BOUND_LEFT, WorldConfig.WORLD_W - WorldConfig.BOUND_RIGHT_MARGIN),
		clampf(raw_dest.y, WorldConfig.BOUND_TOP, WorldConfig.WORLD_H - WorldConfig.BOUND_BOTTOM_MARGIN)
	)
	_walk_queue.clear()
	_walk_target = Vector2(-1, -1)
	_pending_interact_id = interact_id

	var bridge_ok := bool(GameState.world_flags.get("bridge_repaired", false))
	var cart_ok := bool(GameState.world_flags.get("cart_cleared", false))
	var cur_west: bool = (_player_pos.x < WorldConfig.stream_center_x(_player_pos.y))
	var dst_west: bool = (dest.x < WorldConfig.stream_center_x(dest.y))

	# Clicking across the river: auto-route across the wooden bridge (or guide to Beaver if bridge isn't fixed!)
	if cur_west != dst_west:
		if not bridge_ok and cur_west:
			var beaver_spot := _find_spot_by_id("beaver_bridge")
			var b_stand: Vector2 = beaver_spot.get("stand_pos", Vector2(925, 538))
			_pending_interact_id = "beaver_bridge"
			_walk_queue = [b_stand]
			_walk_final_dest = b_stand
			show_toast("木桥还没修好，先找河狸木匠帮忙吧")
			return
		if cur_west:
			_walk_queue.append(WorldConfig.WEST_BRIDGE_HEAD)
			_walk_queue.append(WorldConfig.EAST_BRIDGE_HEAD)
			if not cart_ok and dest.y < WorldConfig.MIST_BARRIER_Y:
				var lark_spot := _find_spot_by_id("lark_minecart")
				var l_stand: Vector2 = lark_spot.get("stand_pos", Vector2(1485, 815))
				_pending_interact_id = "lark_minecart"
				_walk_queue.append(l_stand)
				_walk_final_dest = l_stand
				show_toast("北边山坡有睡雾，先找百灵鸟调好音律吧")
				return
		else:
			_walk_queue.append(WorldConfig.EAST_BRIDGE_HEAD)
			_walk_queue.append(WorldConfig.WEST_BRIDGE_HEAD)
	else:
		if not cur_west and not cart_ok and dest.y < WorldConfig.MIST_BARRIER_Y:
			var lark_spot := _find_spot_by_id("lark_minecart")
			var l_stand: Vector2 = lark_spot.get("stand_pos", Vector2(1485, 815))
			_pending_interact_id = "lark_minecart"
			_walk_queue.append(l_stand)
			_walk_final_dest = l_stand
			show_toast("北边山坡有睡雾，先找百灵鸟调好音律吧")
			return
		# Keep same-bank long walks clear of the curved stream bank
		if cur_west and maxf(_player_pos.x, dest.x) > WorldConfig.SAME_BANK_WEST_THRESHOLD and absf(_player_pos.y - dest.y) > WorldConfig.SAME_BANK_Y_THRESHOLD:
			_walk_queue.append(Vector2(WorldConfig.WEST_BANK_WAYPOINT_X, (_player_pos.y + dest.y) * 0.5))
		elif not cur_west and minf(_player_pos.x, dest.x) < WorldConfig.SAME_BANK_EAST_THRESHOLD and absf(_player_pos.y - dest.y) > WorldConfig.SAME_BANK_Y_THRESHOLD:
			_walk_queue.append(Vector2(WorldConfig.EAST_BANK_WAYPOINT_X, (_player_pos.y + dest.y) * 0.5))

	# Snap dest out of stream water if user clicked directly on the river
	var scx_d := WorldConfig.stream_center_x(dest.y)
	var on_bridge_y := dest.y > WorldConfig.BRIDGE_Y_MIN and dest.y < WorldConfig.BRIDGE_Y_MAX
	if absf(dest.x - scx_d) < 78.0 and not (bridge_ok and on_bridge_y):
		dest.x = (scx_d - 82.0) if dst_west else (scx_d + 82.0)

	_walk_queue.append(dest)
	_walk_final_dest = dest

func _update_hover_state(world_pt: Vector2) -> void:
	_hover_world_pos = world_pt
	_hover_spot_id = ""
	_hover_label = ""
	var sp := _hit_test_spot(world_pt)
	if not sp.is_empty():
		_hover_spot_id = String(sp["id"])
		_hover_label = String(sp.get("hover", ""))
		_hud_layer.set_cursor(Control.CURSOR_POINTING_HAND)
		return
	var ac_idx := _hit_test_acorn(world_pt)
	if ac_idx >= 0:
		_hover_label = "星光橡果"
		_hud_layer.set_cursor(Control.CURSOR_POINTING_HAND)
		return
	if world_pt.distance_to(_player_pos + Vector2(0, -28)) < 46.0:
		_hover_label = "和%s打招呼" % GameState.hero_custom_name
		_hud_layer.set_cursor(Control.CURSOR_POINTING_HAND)
		return
	_hud_layer.set_cursor(Control.CURSOR_ARROW)

func _on_ground_input(event: InputEvent) -> void:
	if _modal_open:
		_mouse_held = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		_mouse_held = mb.pressed
		if mb.pressed:
			var world_click := _get_world_mouse()
			_update_hover_state(world_click)
			var clicked_spot := _hit_test_spot(world_click)
			if not clicked_spot.is_empty():
				_mouse_held = false
				var sid := String(clicked_spot["id"])
				if _player_pos.distance_to(clicked_spot["pos"]) <= float(clicked_spot["radius"]):
					_clear_walk_plan()
					_nearest_spot = clicked_spot
					_trigger_spot_by_id(sid)
				else:
					AudioSynth.play_ui_click()
					var stand_pt: Vector2 = clicked_spot.get("stand_pos", clicked_spot["pos"])
					_plan_walk_to(stand_pt, sid)
				return
			# Clicking directly on your animal hero makes them cheerfully jump & wave!
			if world_click.distance_to(_player_pos + Vector2(0, -28)) < 46.0:
				_mouse_held = false
				_clear_walk_plan()
				_trigger_hero_emote("happy", 1.25)
				AudioSynth.play_chime(3)
				return
			var ac_idx := _hit_test_acorn(world_click)
			if ac_idx >= 0:
				_mouse_held = false
				AudioSynth.play_ui_click()
				_pending_acorn_idx = ac_idx
				_plan_walk_to(_acorn_pickups[ac_idx]["pos"], "")
				return
			_plan_walk_to(world_click, "")
	elif event is InputEventMouseMotion:
		var world_pt := _get_world_mouse()
		_update_hover_state(world_pt)
		if _mouse_held:
			_plan_walk_to(world_pt, "")

func _trigger_hero_emote(emote: String, duration: float = 1.2) -> void:
	_hero_emote = emote
	_hero_emote_timer = duration

func _check_acorn_pickups() -> void:
	for ac in _acorn_pickups:
		if not bool(ac["taken"]) and _player_pos.distance_to(ac["pos"]) < 52.0:
			ac["taken"] = true
			AudioSynth.play_chime(4)
			GameState.add_rewards(10, 10)
			_trigger_hero_emote("happy", 0.85)
			show_toast("拾到星光橡果 +10")

func _check_nearest_interactable() -> void:
	_nearest_spot = {}
	var best_d := 99999.0
	for spot in _interactables:
		var d := _player_pos.distance_to(spot["pos"])
		if d <= float(spot["radius"]) and d < best_d:
			best_d = d
			_nearest_spot = spot
	if _nearest_spot.is_empty():
		_hud_layer.set_interaction_prompt("", false)
	else:
		_hud_layer.set_interaction_prompt(String(_nearest_spot["btn"]), true)

func _trigger_nearest_interaction() -> void:
	if _modal_open or _nearest_spot.is_empty():
		return
	_trigger_spot_by_id(String(_nearest_spot["id"]))

func _trigger_spot_by_id(sid: String) -> void:
	if _modal_open or sid.is_empty():
		return
	AudioSynth.play_ui_click()

	if sid == "treehouse_door":
		GameState.player_last_pos = _player_pos
		GameState.save_game()
		enter_treehouse_requested.emit()
	elif sid == "owl_altar":
		var lit := bool(GameState.world_flags.get("altar_lit", false))
		var dlg := StoryDialogBox.new()
		if not lit:
			dlg.setup_dialog(
				"owl", "猫头鹰爷爷",
				[
					"%s，森林里的太阳石睡着了，天色还有点暗呢。" % GameState.hero_custom_name,
					"帮我把三块古画石放回日、山、水石碗里，唤醒早晨的阳光吧。"
				],
				"课本识字：日 · 山 · 水（古人照着太阳和山水画出的象形字）",
				"点亮石坛", "open_altar"
			)
		else:
			dlg.setup_dialog(
				"owl", "猫头鹰爷爷",
				["阳光暖洋洋的真舒服呀，想再看看古画石吗？"],
				"天地分上下，日月照今古。", "再玩一次", "open_altar"
			)
		_open_dialog(dlg)
	elif sid == "beaver_bridge":
		var fixed := bool(GameState.world_flags.get("bridge_repaired", false))
		var dlg := StoryDialogBox.new()
		if not fixed:
			dlg.setup_dialog(
				"beaver", "河狸木匠",
				[
					"去河对岸的小木桥缺了两块木板，我正发愁呢。",
					"帮我选对「一条小河」和「一座木桥」两块木头补上去吧。"
				],
				"课本词句：一条弯弯的小河 · 一座结实的木桥",
				"修好木桥", "open_bridge"
			)
		else:
			dlg.setup_dialog(
				"beaver", "河狸木匠",
				["小木桥稳稳当当，随时可以走过去玩啦。"],
				"一道小溪，一孔石桥，一丛翠竹，一群飞鸟。", "再修一次", "open_bridge"
			)
		_open_dialog(dlg)
	elif sid == "lark_minecart":
		var cleared := bool(GameState.world_flags.get("cart_cleared", false))
		var dlg := StoryDialogBox.new()
		if not cleared:
			dlg.setup_dialog(
				"lark", "百灵鸟歌手",
				[
					"北边山坡飘着一层睡雾，歌声传不过去啦。",
					"帮我把音律滑梯拉成「马 mǎ」的第三声拐弯形状，唤醒山坡吧。"
				],
				"课本拼音：一声平，二声扬，三声拐弯，四声降",
				"调好音律", "open_minecart"
			)
		else:
			dlg.setup_dialog(
				"lark", "百灵鸟歌手",
				["山坡上的雾散开啦，快去北边看看迷糊的小云兽吧。"],
				"三声拐弯，先降后升。", "再调一次", "open_minecart"
			)
		_open_dialog(dlg)
	elif sid == "fog_boss":
		var beaten := bool(GameState.world_flags.get("boss_defeated", false))
		var dlg := StoryDialogBox.new()
		if not beaten:
			dlg.setup_dialog(
				"boss", "迷糊小云兽",
				[
					"呼噜……云对什么，花对什么，我全忘啦……",
					"快用《对韵歌》和造字魔法帮我清醒一下，我就让小金乌陪你去探险。"
				],
				"课本对韵：云对雨，雪对风。花对树，鸟对虫。",
				"施展魔法", "start_boss"
			)
		else:
			dlg.setup_dialog(
				"boss", "清醒的小云兽",
				["云对雨，花对树，我都记住啦！要再切磋一下吗？"],
				"山清对水秀，柳绿对桃红。", "切磋魔法", "start_boss"
			)
		_open_dialog(dlg)

func _open_dialog(dlg: StoryDialogBox) -> void:
	_modal_open = true
	_mouse_held = false
	_clear_walk_plan()
	_talking_npc_kind = dlg._npc_kind
	var npc_positions := {
		"owl": Vector2(385, 315), "beaver": Vector2(955, 520),
		"lark": Vector2(1545, 805), "boss": Vector2(1585, 275)
	}
	if npc_positions.has(_talking_npc_kind):
		var np: Vector2 = npc_positions[_talking_npc_kind]
		_facing_x = 1.0 if np.x >= _player_pos.x else -1.0
	_hud_layer.add_child(dlg)
	dlg.dialog_finished.connect(func(action_id: String):
		_modal_open = false
		_talking_npc_kind = ""
		if action_id == "open_altar":
			_open_world_puzzle("altar_oracle")
		elif action_id == "open_bridge":
			_open_world_puzzle("bridge_balance")
		elif action_id == "open_minecart":
			_open_world_puzzle("sonic_minecart")
		elif action_id == "start_boss":
			GameState.player_last_pos = _player_pos
			GameState.save_game()
			start_boss_battle_requested.emit()
	)

func _open_world_puzzle(pid: String) -> void:
	_modal_open = true
	var modal := WorldPuzzleModal.new()
	modal.setup_puzzle(pid)
	_hud_layer.add_child(modal)
	modal.puzzle_closed.connect(func(): _modal_open = false)
	modal.puzzle_solved.connect(func(solved_id: String):
		_modal_open = false
		_on_puzzle_completed(solved_id)
	)

func _on_puzzle_completed(solved_id: String) -> void:
	_trigger_hero_emote("happy", 2.2)
	if solved_id == "altar_oracle":
		var first := not bool(GameState.world_flags.get("altar_lit", false))
		GameState.set_world_flag("altar_lit", true)
		GameState.add_rewards(25 if first else 10, 35, {
			"id": "card_oracle_sun",
			"title": "日月山水 · 象形字印记",
			"summary": "古人照着太阳、大山和溪水的样子，画出了日、山、水。"
		})
		show_toast("太阳石点亮了，森林迎来了温暖的早晨（橡果 +25）")
	elif solved_id == "bridge_balance":
		var first := not bool(GameState.world_flags.get("bridge_repaired", false))
		GameState.set_world_flag("bridge_repaired", true)
		GameState.add_rewards(30 if first else 10, 40, {
			"id": "card_bridge_ten",
			"title": "一条小河 · 一座木桥",
			"summary": "细长的河用「一条」，稳固的桥用「一座」。"
		})
		show_toast("木桥修好啦，可以走过小河去东岸了（橡果 +30）")
	elif solved_id == "sonic_minecart":
		var first := not bool(GameState.world_flags.get("cart_cleared", false))
		GameState.set_world_flag("cart_cleared", true)
		GameState.add_rewards(30 if first else 10, 40, {
			"id": "card_tone_v",
			"title": "拼音四声 · 三声拐弯",
			"summary": "一声平，二声扬，三声拐弯先降后升，四声降。"
		})
		show_toast("北边山坡的睡雾散开啦，快去找小云兽吧（橡果 +30）")

func _draw_world() -> void:
	if _renderer:
		_renderer.draw(_world_canvas)
