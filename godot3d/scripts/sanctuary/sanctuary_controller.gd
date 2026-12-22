extends Node3D
class_name SanctuaryController
# 契约 23 第一/三节：独立室内三层立体秘境子系统（与户外 terrain.gd 2.5D 高度图完全解耦）。
# 特性：
# 1. 支持真实三维垂直重叠三层 StaticBody3D + CollisionShape3D 几何碰撞体（y = 0, 5, 10m）。
# 2. SpringArm3D 室内射线防穿模相机。
# 3. 切入时隐藏户外 forest_geometry 释放显存，挂签退出无损恢复。
# 4. 跨层联动信号 + 代理桩实时读数推送至 HUD 剖面缩略卡。
# 5. 内置 RD01_R02 七龛二元/三态声呐编码实验验证器（EP05/EP06）。
# 6. 双层挂签快照与单室重置（保留跨层捷径 opened_shortcuts）。

const DEFAULT_DSL_PATH := "res://data/sanctuary_rd01.json"

signal room_changed(room_id: String, floor_num: int)
signal proxy_reading_updated(reading_text: String, val: int)
signal cross_floor_signal_emitted(signal_name: String, payload: Dictionary)

var dsl: Dictionary = {}
var sanctuary_id: String = "RD01"
var rooms_by_id: Dictionary = {}
var room_nodes: Dictionary = {}
var current_room_id: String = "RD01_R01"
var proxy_stake_room: String = ""
var proxy_stake_val: int = 0
var room_states: Dictionary = {}
var opened_shortcuts: Array = []

var camera_arm: SpringArm3D
var sanctuary_cam: Camera3D
var hidden_outdoor_nodes: Array = []
var r01_water_column: MeshInstance3D = null
var r03_water_column: MeshInstance3D = null
var r03_anchor_gem: MeshInstance3D = null
var r02_niche_meshes: Array = []

func setup(dsl_path: String = DEFAULT_DSL_PATH, outdoor_root: Node = null, saved_bookmark: Dictionary = {}) -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(dsl_path))
	if not parsed is Dictionary or not parsed.has("rooms"):
		return false
	dsl = parsed
	sanctuary_id = str(dsl.get("sanctuary_id", "RD01"))
	rooms_by_id.clear()
	room_states.clear()

	# 隐藏户外高频植被网格释放显存（契约 23 第一节）
	hidden_outdoor_nodes.clear()
	if outdoor_root != null and outdoor_root.is_inside_tree():
		for node in outdoor_root.get_tree().get_nodes_in_group("forest_geometry"):
			if node is Node3D and node.visible:
				node.visible = false
				hidden_outdoor_nodes.append(node)

	# 构建真实垂直三层重叠 3D 室内房间碰撞几何体
	for r in dsl.rooms:
		var rid := str(r.room_id)
		rooms_by_id[rid] = r
		room_states[rid] = r.get("initial_state", {}).duplicate(true)
		var r_node := _build_room_geometry(r)
		add_child(r_node)
		room_nodes[rid] = r_node

	# 弹簧臂室内防穿模镜头
	camera_arm = SpringArm3D.new()
	camera_arm.name = "IndoorSpringArm"
	camera_arm.spring_length = 7.8
	camera_arm.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
	camera_arm.collision_mask = 1
	add_child(camera_arm)

	sanctuary_cam = Camera3D.new()
	sanctuary_cam.name = "SanctuaryCamera"
	sanctuary_cam.fov = 48.0
	camera_arm.add_child(sanctuary_cam)

	var indoor_light := DirectionalLight3D.new()
	indoor_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	indoor_light.light_energy = 0.85
	add_child(indoor_light)

	if not saved_bookmark.is_empty():
		restore_bookmark(saved_bookmark)
	else:
		enter_room(str(dsl.rooms[0].room_id))
	return true

func _build_room_geometry(room_def: Dictionary) -> Node3D:
	var r_root := Node3D.new()
	r_root.name = str(room_def.room_id)
	var c_arr: Array = room_def.get("center", [0.0, 0.0, 0.0])
	var s_arr: Array = room_def.get("size", [14.0, 4.2, 14.0])
	var center := Vector3(float(c_arr[0]), float(c_arr[1]), float(c_arr[2]))
	var sz := Vector3(float(s_arr[0]), float(s_arr[1]), float(s_arr[2]))
	r_root.position = center

	var body := StaticBody3D.new()
	body.name = "RoomCollider"
	r_root.add_child(body)

	# 地板碰撞 + 可视化地板网格（三层在 Y=0, 5, 10 真实垂直重叠！）
	var floor_shape := CollisionShape3D.new()
	var f_box := BoxShape3D.new()
	f_box.size = Vector3(sz.x, 0.4, sz.z)
	floor_shape.shape = f_box
	floor_shape.position = Vector3(0.0, -0.2, 0.0)
	body.add_child(floor_shape)

	var floor_mi := MeshInstance3D.new()
	var f_mesh := BoxMesh.new()
	f_mesh.size = Vector3(sz.x, 0.4, sz.z)
	var mat := StandardMaterial3D.new()
	var fl := int(room_def.get("floor", 1))
	mat.albedo_color = [Color("2a5c66"), Color("2f4b6e"), Color("3d6864")][(fl - 1) % 3]
	f_mesh.material = mat
	floor_mi.mesh = f_mesh
	floor_mi.position = Vector3(0.0, -0.2, 0.0)
	r_root.add_child(floor_mi)

	# 四面围墙碰撞体供 SpringArm3D 射线防穿模
	var wall_specs := [
		[Vector3(0.0, sz.y * 0.5, -sz.z * 0.5), Vector3(sz.x, sz.y, 0.4)],
		[Vector3(0.0, sz.y * 0.5, sz.z * 0.5), Vector3(sz.x, sz.y, 0.4)],
		[Vector3(-sz.x * 0.5, sz.y * 0.5, 0.0), Vector3(0.4, sz.y, sz.z)],
		[Vector3(sz.x * 0.5, sz.y * 0.5, 0.0), Vector3(0.4, sz.y, sz.z)]
	]
	for ws in wall_specs:
		var w_shape := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = ws[1]
		w_shape.shape = wb
		w_shape.position = ws[0]
		body.add_child(w_shape)

	# 各楼层专属 3D 实体机关模型（水柱 / 七座暗龛 / 虹吸古星锚）
	var rid := str(room_def.room_id)
	if rid == "RD01_R01":
		r01_water_column = _make_prop(r_root, Vector3(0.0, 0.6, -2.5), Vector3(1.6, 0.4, 1.6), Color("46d8f0"))
		for vi in 3:
			_make_prop(r_root, Vector3((vi - 1) * 2.4, 0.6, -0.5), Vector3(0.7, 1.2, 0.7), Color("ffce68"))
	elif rid == "RD01_R02":
		r02_niche_meshes.clear()
		for ni in 7:
			var n_box := _make_prop(r_root, Vector3((ni - 3) * 1.65, 1.1, -3.2), Vector3(0.95, 2.2, 0.8), Color("4f749c"))
			r02_niche_meshes.append(n_box)
	elif rid == "RD01_R03":
		r03_water_column = _make_prop(r_root, Vector3(-2.4, 0.6, -2.2), Vector3(1.6, 0.4, 1.6), Color("46d8f0"))
		r03_anchor_gem = _make_prop(r_root, Vector3(2.2, 1.6, -2.2), Vector3(1.2, 1.2, 1.2), Color("798a92"))

	return r_root

func _make_prop(parent: Node3D, at: Vector3, dims: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = dims
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45
	bm.material = mat
	mi.mesh = bm
	mi.position = at
	parent.add_child(mi)
	return mi

func activate_camera(outdoor_cam: Camera3D = null):
	if outdoor_cam != null:
		outdoor_cam.current = false
	if sanctuary_cam != null:
		sanctuary_cam.current = true

func restore_camera(outdoor_cam: Camera3D = null):
	if sanctuary_cam != null:
		sanctuary_cam.current = false
	if outdoor_cam != null:
		outdoor_cam.current = true

func _sync_3d_props():
	var w1: int = int(room_states.get("RD01_R01", {}).get("water_level", 0))
	if r01_water_column != null and is_instance_valid(r01_water_column):
		var h1 := 0.25 + float(w1) * 0.42
		r01_water_column.scale.y = h1 / 0.4
		r01_water_column.position.y = h1 * 0.5
	var w3: int = int(room_states.get("RD01_R03", {}).get("observed_water_level", 0))
	var aligned: bool = bool(room_states.get("RD01_R03", {}).get("anchor_aligned", false))
	if r03_water_column != null and is_instance_valid(r03_water_column):
		var h3 := 0.25 + float(w3) * 0.42
		r03_water_column.scale.y = h3 / 0.4
		r03_water_column.position.y = h3 * 0.5
	if r03_anchor_gem != null and is_instance_valid(r03_anchor_gem):
		var mat: StandardMaterial3D = r03_anchor_gem.mesh.material
		mat.albedo_color = Color("ffce68") if aligned else Color("798a92")
	var unlocked2: bool = bool(room_states.get("RD01_R02", {}).get("unlocked", false))
	for nm in r02_niche_meshes:
		if is_instance_valid(nm):
			var nmat: StandardMaterial3D = nm.mesh.material
			nmat.albedo_color = Color("a4f4ce") if unlocked2 else Color("4f749c")

func restore_outdoor_vegetation():
	for node in hidden_outdoor_nodes:
		if is_instance_valid(node):
			node.visible = true
	hidden_outdoor_nodes.clear()

func current_floor() -> int:
	if not rooms_by_id.has(current_room_id):
		return 1
	return int(rooms_by_id[current_room_id].get("floor", 1))

func enter_room(room_id: String) -> bool:
	if not rooms_by_id.has(room_id):
		return false
	current_room_id = room_id
	var fl := current_floor()
	# 契约 24：室内秘境按相邻室可见性休眠非相邻房间
	var neighbors := [room_id]
	for edge in rooms_by_id[room_id].get("edges", []):
		neighbors.append(str(edge.to))
	for rid in room_nodes:
		room_nodes[rid].visible = (rid in neighbors)
	if camera_arm != null:
		camera_arm.position = room_nodes[room_id].position + Vector3(0.0, 2.2, 0.0)
	room_changed.emit(room_id, fl)
	return true

func move_via_edge(target_room_id: String) -> bool:
	if not rooms_by_id.has(current_room_id):
		return false
	for edge in rooms_by_id[current_room_id].get("edges", []):
		if str(edge.to) == target_room_id:
			var sc := str(edge.get("shortcut_id", ""))
			if sc != "" and not (sc in opened_shortcuts):
				opened_shortcuts.append(sc)
			return enter_room(target_room_id)
	return false

func place_proxy_stake(room_id: String = ""):
	proxy_stake_room = current_room_id if room_id == "" else room_id
	_refresh_proxy_reading()

func _refresh_proxy_reading():
	if proxy_stake_room == "RD01_R03":
		proxy_stake_val = int(room_states["RD01_R03"].get("observed_water_level", 0))
		var target_v := int(room_states["RD01_R03"].get("target_water_level", 6))
		proxy_reading_updated.emit("代理桩[3F观测台]：水位 %d / %d" % [proxy_stake_val, target_v], proxy_stake_val)
	elif proxy_stake_room != "":
		proxy_reading_updated.emit("代理桩[%s]：读数 %d" % [proxy_stake_room, proxy_stake_val], proxy_stake_val)

# RD01_R01 一层水阀调节 -> 跨层触发 upper_water_level_delta 影响三层 RD01_R03！
func set_r01_valve(valve_idx: int, value: int) -> Dictionary:
	if not room_states.has("RD01_R01") or valve_idx < 0 or valve_idx >= 3:
		return {"ok": false}
	var st: Dictionary = room_states["RD01_R01"]
	var valves: Array = st.valves
	valves[valve_idx] = clampi(value, 0, 3)
	var sum_val := int(valves[0]) + int(valves[1]) + int(valves[2])
	st.water_level = sum_val
	# 跨层联动到三层观测台
	if room_states.has("RD01_R03"):
		var r3: Dictionary = room_states["RD01_R03"]
		r3.observed_water_level = sum_val
		r3.anchor_aligned = (sum_val == int(r3.target_water_level))
	cross_floor_signal_emitted.emit("upper_water_level_delta", {"source": "RD01_R01", "target": "RD01_R03", "water_level": sum_val})
	_sync_3d_props()
	_refresh_proxy_reading()
	return {"ok": true, "valves": valves.duplicate(), "water_level": sum_val, "aligned": bool(room_states["RD01_R03"].anchor_aligned)}

# RD01_R02 七龛二元/三态声呐编码验证器（EP05 / EP06，与 proof11.py 数学结论完全一致）
static func evaluate_sonar_plan(niche_count: int, probe_sets: Array, states_per_probe: int = 2) -> Dictionary:
	# probe_sets: Array of Arrays/Dictionaries，二元时每个 probe 是被探测的龛号数组（1..niche_count）
	var signatures := {}
	var collisions := []
	for niche in range(1, niche_count + 1):
		var sig_parts: PackedStringArray = []
		for p in probe_sets:
			if p is Array:
				sig_parts.append("1" if (niche in p) else "0")
			elif p is Dictionary:
				sig_parts.append(str(p.get(niche, 0)))
		var sig := "".join(sig_parts)
		if signatures.has(sig):
			collisions.append([int(signatures[sig]), niche, sig])
		else:
			signatures[sig] = niche
	var capacity := int(round(pow(float(states_per_probe), float(probe_sets.size()))))
	return {
		"unique_identifiable": collisions.is_empty(),
		"signatures": signatures,
		"collisions": collisions,
		"capacity": capacity,
		"pigeonhole_impossible": capacity < niche_count
	}

func solve_r02_sonar(probe_sets: Array) -> Dictionary:
	var eval := evaluate_sonar_plan(7, probe_sets, 2)
	if room_states.has("RD01_R02"):
		room_states["RD01_R02"].probes_binary = probe_sets.duplicate(true)
		if eval.unique_identifiable:
			room_states["RD01_R02"].unlocked = true
	_sync_3d_props()
	return eval

func reset_current_room() -> bool:
	# 契约 22/05G：重置本室仅恢复 room_initial_state，绝不丢失已开启跨层捷径 opened_shortcuts！
	if not rooms_by_id.has(current_room_id):
		return false
	room_states[current_room_id] = rooms_by_id[current_room_id].get("initial_state", {}).duplicate(true)
	if current_room_id == "RD01_R01" and room_states.has("RD01_R03"):
		room_states["RD01_R03"].observed_water_level = 0
		room_states["RD01_R03"].anchor_aligned = false
		_refresh_proxy_reading()
	_sync_3d_props()
	return true

func export_bookmark() -> Dictionary:
	var cur_state: Dictionary = room_states.get(current_room_id, {}).duplicate(true)
	var init_state: Dictionary = rooms_by_id[current_room_id].get("initial_state", {}).duplicate(true) if rooms_by_id.has(current_room_id) else {}
	return {
		"room_id": current_room_id,
		"proxy_stake_room": proxy_stake_room,
		"proxy_stake_val": proxy_stake_val,
		"current_state": cur_state,
		"room_initial_state": init_state,
		"all_room_states": room_states.duplicate(true),
		"opened_shortcuts": opened_shortcuts.duplicate()
	}

func restore_bookmark(bmk: Dictionary):
	if bmk.has("all_room_states") and bmk.all_room_states is Dictionary:
		for rid in bmk.all_room_states:
			if rooms_by_id.has(rid):
				room_states[rid] = bmk.all_room_states[rid].duplicate(true)
	var rid := str(bmk.get("room_id", "RD01_R01"))
	if bmk.has("current_state") and bmk.current_state is Dictionary and rooms_by_id.has(rid):
		room_states[rid] = bmk.current_state.duplicate(true)
	proxy_stake_room = str(bmk.get("proxy_stake_room", ""))
	proxy_stake_val = int(bmk.get("proxy_stake_val", 0))
	opened_shortcuts = bmk.get("opened_shortcuts", []).duplicate()
	enter_room(rid)
	_refresh_proxy_reading()
