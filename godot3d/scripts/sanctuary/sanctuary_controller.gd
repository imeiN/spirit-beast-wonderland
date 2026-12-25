extends Node3D
class_name SanctuaryController
# 契约 23 第一/三节：独立室内三层立体秘境子系统（与户外 terrain.gd 2.5D 高度图完全解耦）。
# P2 升级特性：
# 1. 支持 6 室三层垂直重叠 StaticBody3D + CollisionShape3D（y = 0, 5, 10m）与捷径梯 ladder_north。
# 2. 真实 3D 主角进驻室内自由漫游（摇杆/WASD 移动、跳跃、motion.gd IK 步态、室内边界防穿墙）。
# 3. SpringArm3D 室内射线防穿模相机跟随主角。
# 4. 贴近 3D 实体机关/门廊检测 nearby_interactable() 与近距一键触发。
# 5. 跨层联动信号 + 代理桩实时推送至 HUD 剖面卡 + 七龛二元/三态声呐校验 + 双层挂签快照。

const DEFAULT_DSL_PATH := "res://data/sanctuary_rd01.json"
const MotionScript = preload("res://scripts/motion.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

# 八座三层立体秘境差异化建筑材质、色板与光照氛围（零外部模型增量，契约 24 轻量化）
const SANCTUARY_THEMES := {
	"RD01": {
		"theme_id": "tidal_star_anchor",
		"floors": [Color("235763"), Color("274a6b"), Color("2f6664")],
		"pillar": Color("3f7077"),
		"trim": Color("58dce8"),
		"back_wall": Color("1a3f4a"),
		"light": Color("d8f4ff"),
		"energy": 0.96,
		"roughness": 0.52,
		"metallic": 0.08
	},
	"RD02": {
		"theme_id": "monsoon_wind_bell",
		"floors": [Color("5b4837"), Color("6c563d"), Color("786446")],
		"pillar": Color("9b7a4a"),
		"trim": Color("ffd470"),
		"back_wall": Color("413326"),
		"light": Color("fff0c8"),
		"energy": 1.05,
		"roughness": 0.44,
		"metallic": 0.22
	},
	"RD03": {
		"theme_id": "mirror_prism_tower",
		"floors": [Color("1e2c4a"), Color("25345c"), Color("2e3f6e")],
		"pillar": Color("6c88c4"),
		"trim": Color("8af2ff"),
		"back_wall": Color("15203b"),
		"light": Color("d2ebff"),
		"energy": 1.08,
		"roughness": 0.14,
		"metallic": 0.34
	},
	"RD04": {
		"theme_id": "frost_chess_crypt",
		"floors": [Color("2a475e"), Color("335870"), Color("416d82")],
		"pillar": Color("8dc5db"),
		"trim": Color("c8f4ff"),
		"back_wall": Color("1d3547"),
		"light": Color("e2f8ff"),
		"energy": 1.06,
		"roughness": 0.22,
		"metallic": 0.15
	},
	"RD05": {
		"theme_id": "mist_moss_labyrinth",
		"floors": [Color("274d3b"), Color("2f5c45"), Color("396b4e")],
		"pillar": Color("5b7350"),
		"trim": Color("9ef5bd"),
		"back_wall": Color("1b382a"),
		"light": Color("d9ffe4"),
		"energy": 0.95,
		"roughness": 0.68,
		"metallic": 0.04
	},
	"RD06": {
		"theme_id": "magnet_crystal_cavern",
		"floors": [Color("342547"), Color("402c57"), Color("4d3669")],
		"pillar": Color("7d5594"),
		"trim": Color("ff9e68"),
		"back_wall": Color("241933"),
		"light": Color("f3d8ff"),
		"energy": 1.02,
		"roughness": 0.32,
		"metallic": 0.28
	},
	"RD07": {
		"theme_id": "cloud_headwind_aerie",
		"floors": [Color("4f6e86"), Color("5d7f99"), Color("7095b0")],
		"pillar": Color("d9e7f0"),
		"trim": Color("ffe68c"),
		"back_wall": Color("3d586e"),
		"light": Color("fff9e8"),
		"energy": 1.15,
		"roughness": 0.38,
		"metallic": 0.1
	},
	"RD08": {
		"theme_id": "abyssal_salt_sanctum",
		"floors": [Color("143642"), Color("194452"), Color("215666")],
		"pillar": Color("cfe6ea"),
		"trim": Color("ffce68"),
		"back_wall": Color("0d2630"),
		"light": Color("d6fff5"),
		"energy": 1.08,
		"roughness": 0.24,
		"metallic": 0.2
	}
}

signal room_changed(room_id: String, floor_num: int)
signal proxy_reading_updated(reading_text: String, val: int)
signal cross_floor_signal_emitted(signal_name: String, payload: Dictionary)
signal proximity_changed(interactable: Dictionary)
signal anchor_lit(sanctuary_id: String)

var dsl: Dictionary = {}
var sanctuary_id: String = "RD01"
var rooms_by_id: Dictionary = {}
var room_nodes: Dictionary = {}
var room_interactables: Dictionary = {} # room_id -> Array[{id, kind, label, local_pos, ...}]
var current_room_id: String = "RD01_R01"
var proxy_stake_room: String = ""
var proxy_stake_val: int = 0
var room_states: Dictionary = {}
var room_undo_stack: Dictionary = {} # room_id -> Array[Dictionary]
var opened_shortcuts: Array = []

# 室内 3D 主角与相机
var camera_arm: SpringArm3D
var sanctuary_cam: Camera3D
var hidden_outdoor_nodes: Array = []
var indoor_hero: Node3D = null
var indoor_motion = null
var hero_local_pos: Vector3 = Vector3(0.0, 0.0, 3.2)
var hero_yaw: float = PI
var hero_altitude: float = 0.0
var hero_jump_vel: float = 0.0
var last_nearby_id: String = ""

# 实体 3D 机关引用
var r01_water_column: MeshInstance3D = null
var r03_water_column: MeshInstance3D = null
var r03_anchor_gem: MeshInstance3D = null
var r02_niche_meshes: Array = []
var r04_balance_beam: MeshInstance3D = null
var r05_mirror_disc: MeshInstance3D = null
var r06_core_beacon: MeshInstance3D = null
var rd02_bell_core: MeshInstance3D = null
var rd03_prism_core: MeshInstance3D = null
var rd04_anchor_core: MeshInstance3D = null
var rd05_moss_core: MeshInstance3D = null
var rd06_crystal_core: MeshInstance3D = null
var rd07_wind_core: MeshInstance3D = null
var rd08_abyss_core: MeshInstance3D = null
var rd02_lamp_bulbs: Array = []
var rd03_scale_beam: MeshInstance3D = null
var rd07_glide_vane: MeshInstance3D = null
var rd08_buoyancy_dais: MeshInstance3D = null
var rd08_wing_fins: Array = []
var animated_props: Array = [] # Array[{node: Node3D, base_y: float, spin: float, bob: float, phase: float}]
var active_theme: Dictionary = {}
var reduced_motion: bool = false
var anim_time: float = 0.0

func set_reduced_motion(on: bool):
	reduced_motion = on
	if reduced_motion:
		for item in animated_props:
			var n: Node3D = item.node
			if is_instance_valid(n):
				n.position.y = float(item.base_y)
				n.rotation.y = 0.0

func get_theme_info() -> Dictionary:
	return {
		"sanctuary_id": sanctuary_id,
		"theme_id": str(active_theme.get("theme_id", "tidal_star_anchor")),
		"light_color": active_theme.get("light", Color.WHITE),
		"animated_count": animated_props.size(),
		"room_count": room_nodes.size()
	}

func _process(dt: float):
	if reduced_motion or animated_props.is_empty():
		return
	anim_time += dt
	for item in animated_props:
		var n: Node3D = item.node
		if is_instance_valid(n) and n.is_visible_in_tree():
			var ph: float = float(item.phase)
			n.position.y = float(item.base_y) + sin(anim_time * 2.1 + ph) * float(item.bob)
			n.rotation.y += dt * float(item.spin)

func setup(dsl_path: String = DEFAULT_DSL_PATH, outdoor_root: Node = null, saved_bookmark: Dictionary = {}, hero_id: String = "fox", hat_id: String = "none") -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(dsl_path))
	if not parsed is Dictionary or not parsed.has("rooms"):
		return false
	dsl = parsed
	sanctuary_id = str(dsl.get("sanctuary_id", "RD01"))
	active_theme = SANCTUARY_THEMES.get(sanctuary_id, SANCTUARY_THEMES["RD01"])
	rooms_by_id.clear()
	room_states.clear()
	room_interactables.clear()
	rd02_lamp_bulbs.clear()
	rd08_wing_fins.clear()
	rd03_scale_beam = null
	rd07_glide_vane = null
	rd08_buoyancy_dais = null
	animated_props.clear()
	anim_time = 0.0

	# 隐藏户外地形、植被、户外主角/伙伴与户外日光，确保三层秘境彻底独立且显存清爽（契约 23 第一节）
	hidden_outdoor_nodes.clear()
	if outdoor_root != null and outdoor_root.is_inside_tree():
		for node in outdoor_root.get_tree().get_nodes_in_group("forest_geometry"):
			if node is Node3D and node.visible:
				node.visible = false
				hidden_outdoor_nodes.append(node)
		for prop_name in ["land", "hero", "pet"]:
			var ext = outdoor_root.get(prop_name)
			if ext is Node3D and is_instance_valid(ext) and ext.visible and not (ext in hidden_outdoor_nodes):
				ext.visible = false
				hidden_outdoor_nodes.append(ext)
		for child in outdoor_root.get_children():
			if child != self and child is DirectionalLight3D and child.visible:
				child.visible = false
				hidden_outdoor_nodes.append(child)

	# 构建真实垂直三层重叠 3D 室内房间碰撞几何体与实体机关
	for r in dsl.rooms:
		var rid := str(r.room_id)
		rooms_by_id[rid] = r
		room_states[rid] = r.get("initial_state", {}).duplicate(true)
		room_interactables[rid] = []
		var r_node := _build_room_geometry(r)
		add_child(r_node)
		room_nodes[rid] = r_node

	# 室内 3D 共享骨架主角（支持帽子挂件与 motion.gd 逆向运动学步态）
	_spawn_indoor_hero(hero_id, hat_id)

	# 弹簧臂室内防穿模镜头
	camera_arm = SpringArm3D.new()
	camera_arm.name = "IndoorSpringArm"
	camera_arm.spring_length = 7.4
	camera_arm.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
	camera_arm.collision_mask = 1
	add_child(camera_arm)

	sanctuary_cam = Camera3D.new()
	sanctuary_cam.name = "SanctuaryCamera"
	sanctuary_cam.fov = 48.0
	var s_env := Environment.new()
	s_env.background_mode = Environment.BG_COLOR
	var bg_base: Color = active_theme.get("back_wall", Color("16323d"))
	s_env.background_color = bg_base.darkened(0.32)
	s_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	s_env.ambient_light_color = active_theme.get("light", Color("d8f4ff"))
	s_env.ambient_light_energy = 0.44
	s_env.fog_enabled = false
	sanctuary_cam.environment = s_env
	camera_arm.add_child(sanctuary_cam)

	var indoor_light := DirectionalLight3D.new()
	indoor_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	indoor_light.light_color = active_theme.get("light", Color.WHITE)
	indoor_light.light_energy = float(active_theme.get("energy", 0.95))
	add_child(indoor_light)

	if not saved_bookmark.is_empty():
		restore_bookmark(saved_bookmark)
	else:
		enter_room(str(dsl.rooms[0].room_id))
	_sync_3d_props()
	return true

func _spawn_indoor_hero(hero_id: String, hat_id: String):
	var path := "res://data/hero_%s.scn" % hero_id
	if not ResourceLoader.exists(path):
		path = "res://data/hero_fox.scn"
	indoor_hero = load(path).instantiate()
	var head_node = indoor_hero.get_node_or_null("Chest/Head")
	if head_node != null:
		var crown = head_node.get_node_or_null("Crown")
		if crown != null:
			crown.visible = (hat_id == "none")
		var socket = head_node.get_node_or_null("HatSocket")
		if socket != null and hat_id != "none":
			var hat_path := "res://data/hat_%s.scn" % hat_id
			if ResourceLoader.exists(hat_path):
				socket.add_child(load(hat_path).instantiate())
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://scripts/porcelain.gdshader")
	for part in indoor_hero.find_children("*", "MeshInstance3D"):
		part.material_override = silk
	indoor_hero.scale = Vector3.ONE * 0.9
	add_child(indoor_hero)
	indoor_motion = MotionScript.new(indoor_hero)

func _register_interactable(rid: String, item: Dictionary):
	if not room_interactables.has(rid):
		room_interactables[rid] = []
	room_interactables[rid].append(item)

func _build_room_geometry(room_def: Dictionary) -> Node3D:
	var r_root := Node3D.new()
	var rid := str(room_def.room_id)
	r_root.name = rid
	var c_arr: Array = room_def.get("center", [0.0, 0.0, 0.0])
	var s_arr: Array = room_def.get("size", [14.0, 4.2, 14.0])
	var center := Vector3(float(c_arr[0]), float(c_arr[1]), float(c_arr[2]))
	var sz := Vector3(float(s_arr[0]), float(s_arr[1]), float(s_arr[2]))
	r_root.position = center

	var body := StaticBody3D.new()
	body.name = "RoomCollider"
	r_root.add_child(body)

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
	var fl_palette: Array = active_theme.get("floors", [Color("2a5c66"), Color("2f4b6e"), Color("3d6864")])
	mat.albedo_color = fl_palette[(fl - 1) % fl_palette.size()]
	mat.roughness = float(active_theme.get("roughness", 0.48))
	mat.metallic = float(active_theme.get("metallic", 0.1))
	f_mesh.material = mat
	floor_mi.mesh = f_mesh
	floor_mi.position = Vector3(0.0, -0.2, 0.0)
	r_root.add_child(floor_mi)

	# 差异化建筑围栏：四角柱廊、背墙装饰拱、地板发光星纹边框、室内氛围点光
	var pillar_col: Color = active_theme.get("pillar", Color("4a7580"))
	var trim_col: Color = active_theme.get("trim", Color("ffce68"))
	var back_col: Color = active_theme.get("back_wall", Color("1a3a45"))
	var hx: float = sz.x * 0.5 - 0.55
	var hz: float = sz.z * 0.5 - 0.55
	for sx in [-1.0, 1.0]:
		for sz_s in [-1.0, 1.0]:
			_make_cylinder(r_root, Vector3(sx * hx, sz.y * 0.46, sz_s * hz), 0.34, sz.y * 0.92, pillar_col, 0.45, 0.15)
			_make_prop(r_root, Vector3(sx * hx, 0.18, sz_s * hz), Vector3(0.95, 0.36, 0.95), pillar_col.darkened(0.18))
			_make_prop(r_root, Vector3(sx * hx, sz.y * 0.92, sz_s * hz), Vector3(0.95, 0.24, 0.95), trim_col, 0.55)

	# 四周发光地板嵌线（强化横屏纵深感）
	_make_prop(r_root, Vector3(0.0, 0.02, -hz), Vector3(sz.x - 1.4, 0.05, 0.14), trim_col, 0.45)
	_make_prop(r_root, Vector3(0.0, 0.02, hz), Vector3(sz.x - 1.4, 0.05, 0.14), trim_col, 0.35)
	_make_prop(r_root, Vector3(-hx, 0.02, 0.0), Vector3(0.14, 0.05, sz.z - 1.4), trim_col, 0.35)
	_make_prop(r_root, Vector3(hx, 0.02, 0.0), Vector3(0.14, 0.05, sz.z - 1.4), trim_col, 0.35)

	# 远端 (-Z) 与左右两侧 (-X/+X) 建筑主题墙面与顶部楣梁（+Z 侧敞开确保相机零遮挡）
	_make_prop(r_root, Vector3(0.0, sz.y * 0.48, -sz.z * 0.5 + 0.12), Vector3(sz.x - 0.8, sz.y * 0.94, 0.24), back_col)
	_make_prop(r_root, Vector3(0.0, sz.y * 0.88, -sz.z * 0.5 + 0.28), Vector3(sz.x - 1.6, 0.24, 0.30), trim_col, 0.38)
	_make_prop(r_root, Vector3(-sz.x * 0.5 + 0.12, sz.y * 0.42, 0.0), Vector3(0.24, sz.y * 0.84, sz.z - 0.8), back_col.lightened(0.05))
	_make_prop(r_root, Vector3(sz.x * 0.5 - 0.12, sz.y * 0.42, 0.0), Vector3(0.24, sz.y * 0.84, sz.z - 0.8), back_col.lightened(0.05))
	_make_prop(r_root, Vector3(-sz.x * 0.5 + 0.28, sz.y * 0.82, 0.0), Vector3(0.22, 0.18, sz.z - 1.6), trim_col, 0.28)
	_make_prop(r_root, Vector3(sz.x * 0.5 - 0.28, sz.y * 0.82, 0.0), Vector3(0.22, 0.18, sz.z - 1.6), trim_col, 0.28)

	var room_omni := OmniLight3D.new()
	room_omni.name = "RoomAtmosphereLight"
	room_omni.position = Vector3(0.0, sz.y * 0.78, -0.6)
	room_omni.light_color = active_theme.get("light", Color.WHITE)
	room_omni.light_energy = 1.25
	room_omni.omni_range = maxf(sz.x, sz.z) * 1.15
	room_omni.shadow_enabled = false
	r_root.add_child(room_omni)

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

	# 门廊/电梯/捷径实景拱门标志物与贴近交互点
	for edge in room_def.get("edges", []):
		var dp: Array = edge.get("door_pos", [5.2, 0.0, 0.0])
		var dvec := Vector3(float(dp[0]), 0.0, float(dp[2]))
		var target_id := str(edge.to)
		var kind := str(edge.kind)
		var door_col := Color("a4f4ce") if kind == "shortcut_ladder" else Color("ffce68")
		if kind == "shortcut_ladder":
			_make_cylinder(r_root, dvec + Vector3(-0.38, 1.25, 0.0), 0.07, 2.5, door_col, 0.4)
			_make_cylinder(r_root, dvec + Vector3(0.38, 1.25, 0.0), 0.07, 2.5, door_col, 0.4)
			for rung_i in 4:
				_make_prop(r_root, dvec + Vector3(0.0, 0.45 + rung_i * 0.52, 0.0), Vector3(0.84, 0.09, 0.12), door_col, 0.45)
		else:
			_make_prop(r_root, dvec + Vector3(-0.56, 1.1, 0.0), Vector3(0.24, 2.2, 0.42), pillar_col)
			_make_prop(r_root, dvec + Vector3(0.56, 1.1, 0.0), Vector3(0.24, 2.2, 0.42), pillar_col)
			_make_prop(r_root, dvec + Vector3(0.0, 2.25, 0.0), Vector3(1.48, 0.28, 0.48), door_col, 0.55)
			_make_prop(r_root, dvec + Vector3(0.0, 0.04, 0.0), Vector3(1.16, 0.08, 0.72), door_col, 0.5)
		_register_interactable(rid, {
			"id": "door_" + target_id,
			"kind": "door",
			"target_room": target_id,
			"edge_kind": kind,
			"label": "前往 %s" % target_id,
			"local_pos": dvec
		})

	# 各室专属雕塑级 3D 实体机关与贴近互动点
	match rid:
		"RD01_R01":
			_make_cylinder(r_root, Vector3(0.0, 0.14, -2.8), 1.05, 0.28, Color("8a764c"), 0.35, 0.4)
			r01_water_column = _make_water_column(r_root, Vector3(0.0, 0.2, -2.8), 0.78, 0.4, Color("46d8f0"))
			var r01_halo := _make_torus(r_root, Vector3(0.0, 2.35, -2.8), 0.96, 0.08, Color("58dce8"), 0.55)
			r01_halo.rotation_degrees = Vector3(72.0, 0.0, 12.0)
			animated_props.append({"node": r01_halo, "base_y": 2.35, "spin": 0.48, "bob": 0.09, "phase": 0.1})
			for vi in 3:
				var vp := Vector3((vi - 1) * 2.4, 0.0, -0.6)
				_make_cylinder(r_root, vp + Vector3(0.0, 0.55, 0.0), 0.32, 1.1, Color("b98c44"), 0.32, 0.45)
				_make_torus(r_root, vp + Vector3(0.0, 1.18, 0.0), 0.44, 0.08, Color("ffce68"), 0.35)
				_register_interactable(rid, {
					"id": "valve_%d" % vi,
					"kind": "valve",
					"valve_index": vi,
					"label": "调节 %d 号水阀 (+1)" % [vi + 1],
					"local_pos": vp
				})
		"RD01_R02":
			r02_niche_meshes.clear()
			for ni in 7:
				var np := Vector3((ni - 3) * 1.65, 0.0, -3.2)
				_make_prop(r_root, np + Vector3(0.0, 0.45, 0.0), Vector3(1.05, 0.9, 0.95), Color("28475c"))
				var n_box := _make_prop(r_root, np + Vector3(0.0, 1.45, 0.0), Vector3(0.84, 1.25, 0.65), Color("4f749c"), 0.25)
				r02_niche_meshes.append(n_box)
			_register_interactable(rid, {
				"id": "sonar_console",
				"kind": "sonar_solve",
				"label": "启动七龛二进制声呐扫描",
				"local_pos": Vector3(0.0, 0.0, -1.5)
			})
		"RD01_R03":
			_make_cylinder(r_root, Vector3(-2.4, 0.14, -2.2), 1.05, 0.28, Color("8a764c"), 0.35, 0.4)
			r03_water_column = _make_water_column(r_root, Vector3(-2.4, 0.2, -2.2), 0.78, 0.4, Color("46d8f0"))
			r03_anchor_gem = _make_beacon_altar(r_root, Vector3(2.2, 0.0, -2.2), Color("798a92"), Color("58dce8"), 0.4)
			_register_interactable(rid, {
				"id": "proxy_pedestal",
				"kind": "proxy_stake",
				"label": "在此插下跨层代理桩",
				"local_pos": Vector3(-2.4, 0.0, -0.4)
			})
		"RD01_R04":
			_make_cylinder(r_root, Vector3(0.0, 0.48, -1.8), 0.35, 0.96, pillar_col)
			r04_balance_beam = _make_prop(r_root, Vector3(0.0, 1.04, -1.8), Vector3(4.8, 0.28, 0.75), Color("e5a454"), 0.2)
			_register_interactable(rid, {
				"id": "ballast_balance",
				"kind": "r04_balance",
				"label": "校准副渠压载并放下北侧捷径梯",
				"local_pos": Vector3(0.0, 0.0, -0.6)
			})
		"RD01_R05":
			_make_cylinder(r_root, Vector3(0.0, 0.42, -2.0), 0.42, 0.84, pillar_col)
			r05_mirror_disc = _make_prop(r_root, Vector3(0.0, 1.55, -2.0), Vector3(1.9, 1.85, 0.22), Color("8ae5df"), 0.45)
			_register_interactable(rid, {
				"id": "echo_mirror",
				"kind": "r05_mirror",
				"label": "旋转回声镜至 45° 对齐三层枢机",
				"local_pos": Vector3(0.0, 0.0, -0.4)
			})
		"RD01_R06":
			r06_core_beacon = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("58dce8"), 0.9)
			_register_interactable(rid, {
				"id": "harmonic_core",
				"kind": "r06_core",
				"label": "共鸣启动古星锚核心枢机",
				"local_pos": Vector3(0.0, 0.0, -0.4)
			})
		"RD02_R01":
			_make_cylinder(r_root, Vector3(0.0, 0.45, -2.0), 0.85, 0.9, Color("8a6a3f"), 0.35, 0.38)
			var crt_ring := _make_torus(r_root, Vector3(0.0, 1.25, -2.0), 1.05, 0.14, Color("ffd470"), 0.45)
			animated_props.append({"node": crt_ring, "base_y": 1.25, "spin": 0.45, "bob": 0.08, "phase": 0.3})
			_register_interactable(rid, {
				"id": "rd02_crt_dial",
				"kind": "rd02_crt",
				"label": "拨动风闸刻度（当前+1，寻找 t≡2(mod3), t≡1(mod4)）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD02_R02":
			rd02_lamp_bulbs.clear()
			for li in 5:
				var lx: float = (li - 2) * 1.85
				_make_cylinder(r_root, Vector3(lx, 0.55, -2.6), 0.24, 1.1, Color("7d603a"), 0.4, 0.3)
				var bulb := _make_sphere(r_root, Vector3(lx, 1.38, -2.6), 0.38, Color("5a6670"), 0.15)
				rd02_lamp_bulbs.append(bulb)
			_register_interactable(rid, {
				"id": "rd02_parity_console",
				"kind": "rd02_parity",
				"label": "翻转一对风灯并检验奇偶不变量",
				"local_pos": Vector3(0.0, 0.0, -0.6)
			})
		"RD02_R03":
			_make_prop(r_root, Vector3(0.0, 0.48, -2.2), Vector3(4.2, 0.35, 2.2), Color("5b735f"))
			_make_prop(r_root, Vector3(0.0, 0.86, -2.2), Vector3(3.6, 0.18, 0.42), Color("a4f4ce"), 0.45)
			_register_interactable(rid, {
				"id": "rd02_euler_bridge",
				"kind": "rd02_euler",
				"label": "在两个奇点岛间架设风桥完成一笔画",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD02_R04":
			rd02_bell_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("ffd470"), 1.2)
			_register_interactable(rid, {
				"id": "rd02_bell_hub",
				"kind": "rd02_hub",
				"label": "敲响季风风钟总枢纽",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD03_R01":
			_make_cylinder(r_root, Vector3(0.0, 0.6, -2.0), 0.28, 1.2, Color("6c88c4"), 0.2, 0.4)
			rd03_scale_beam = _make_prop(r_root, Vector3(0.0, 1.26, -2.0), Vector3(4.4, 0.22, 0.35), Color("ffce68"), 0.35)
			_make_cylinder(r_root, Vector3(-1.85, 0.88, -2.0), 0.65, 0.16, Color("8af2ff"), 0.4)
			_make_cylinder(r_root, Vector3(1.85, 0.88, -2.0), 0.65, 0.16, Color("8af2ff"), 0.4)
			var r03_crown := _make_prism(r_root, Vector3(0.0, 2.2, -2.0), Vector3(0.55, 0.78, 0.55), Color("8af2ff"), 0.55)
			animated_props.append({"node": r03_crown, "base_y": 2.2, "spin": 0.52, "bob": 0.08, "phase": 0.4})
			_register_interactable(rid, {
				"id": "rd03_ternary_scale",
				"kind": "rd03_ternary",
				"label": "按 3-3-3 三分法称量九颗星珠",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD03_R02":
			for pi in 4:
				var pr := _make_prism(r_root, Vector3((pi - 1.5) * 1.15, 1.15, -2.1), Vector3(0.62, 1.45, 0.62), Color("62c8d8"), 0.45)
				animated_props.append({"node": pr, "base_y": 1.15, "spin": 0.4, "bob": 0.07, "phase": float(pi) * 0.7})
			_register_interactable(rid, {
				"id": "rd03_secded_console",
				"kind": "rd03_secded",
				"label": "切换至 d=4 SECDED 单纠双检码",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD03_R03":
			rd03_prism_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("8af2ff"), 1.5)
			_register_interactable(rid, {
				"id": "rd03_prism_hub",
				"kind": "rd03_hub",
				"label": "点亮镜海折光棱镜总枢纽",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD04_R01":
			_build_chess_plinth(r_root, Vector3(0.0, 0.35, -2.0), Color("233b54"), Color("d8f3ff"))
			var r04_gem := _make_prism(r_root, Vector3(0.0, 2.15, -2.0), Vector3(0.62, 0.92, 0.62), Color("c8f4ff"), 0.55)
			animated_props.append({"node": r04_gem, "base_y": 2.15, "spin": 0.5, "bob": 0.09, "phase": 0.6})
			_register_interactable(rid, {
				"id": "rd04_parity_board",
				"kind": "rd04_parity",
				"label": "移冰柱至异色格达成 7 黑 7 白",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD04_R02":
			_build_chess_plinth(r_root, Vector3(0.0, 0.35, -2.0), Color("204d4e"), Color("a4f4ce"))
			_register_interactable(rid, {
				"id": "rd04_hamilton_board",
				"kind": "rd04_hamilton",
				"label": "验证 4×4 蛇形哈密顿闭环",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD04_R03":
			rd04_anchor_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("c8f4ff"), 1.8)
			_register_interactable(rid, {
				"id": "rd04_anchor_hub",
				"kind": "rd04_hub",
				"label": "点亮冰晶棋盘卷终星锚",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD05_R01":
			_make_prop(r_root, Vector3(0.0, 0.45, -2.0), Vector3(4.0, 0.35, 3.0), Color("3c6e54"))
			_make_prop(r_root, Vector3(0.4, 0.95, -2.0), Vector3(0.85, 0.9, 0.85), Color("e77965"), 0.25)
			var r05_lantern := _make_sphere(r_root, Vector3(0.0, 2.25, -2.0), 0.36, Color("9ef5bd"), 0.75)
			animated_props.append({"node": r05_lantern, "base_y": 2.25, "spin": 0.45, "bob": 0.1, "phase": 0.8})
			_register_interactable(rid, {
				"id": "rd05_path_board",
				"kind": "rd05_paths",
				"label": "提交有障格图最短路径数（17 条）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD05_R02":
			for ci in 3:
				var cx: float = (ci - 1) * 1.9
				_make_cylinder(r_root, Vector3(cx, 0.35 + ci * 0.18, -2.2), 0.52, 0.7 + ci * 0.36, Color("4b6b4d"))
				_make_water_column(r_root, Vector3(cx, 0.75 + ci * 0.34, -2.2), 0.38, 0.42 + ci * 0.16, Color("8ef5c8"))
			_register_interactable(rid, {
				"id": "rd05_dew_cups",
				"kind": "rd05_dew",
				"label": "配平 12 勺等差晨露（2, 4, 6）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD05_R03":
			rd05_moss_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("9ef5bd"), 2.1)
			_register_interactable(rid, {
				"id": "rd05_moss_hub",
				"kind": "rd05_hub",
				"label": "点亮雾林苍苔星锚总枢纽",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD06_R01":
			for ri in 3:
				var coil := _make_torus(r_root, Vector3((ri - 1) * 1.6, 1.2, -2.0), 0.62, 0.11, Color("ff9e68"), 0.55)
				animated_props.append({"node": coil, "base_y": 1.2, "spin": 0.6 + float(ri) * 0.15, "bob": 0.09, "phase": float(ri)})
			_register_interactable(rid, {
				"id": "rd06_pigeonhole_console",
				"kind": "rd06_pigeonhole",
				"label": "升至 3 轮三态校验（3³=27 ≥ 10）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD06_R02":
			_make_cylinder(r_root, Vector3(0.0, 0.6, -2.0), 0.95, 1.2, Color("5a3b7a"), 0.25, 0.3)
			var el_ring := _make_torus(r_root, Vector3(0.0, 1.48, -2.0), 1.12, 0.13, Color("ffce68"), 0.55)
			animated_props.append({"node": el_ring, "base_y": 1.48, "spin": -0.5, "bob": 0.1, "phase": 1.1})
			_register_interactable(rid, {
				"id": "rd06_elastic_dial",
				"kind": "rd06_elastic",
				"label": "校准弹性呼吸拍 e=4（12/16 ≥ 3/4）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD06_R03":
			rd06_crystal_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("ff9e68"), 2.4)
			_register_interactable(rid, {
				"id": "rd06_crystal_hub",
				"kind": "rd06_hub",
				"label": "点亮晶簇磁极星锚总枢纽",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD07_R01":
			_make_prop(r_root, Vector3(0.0, 0.45, -2.0), Vector3(4.2, 0.32, 2.6), Color("d9e7f0"))
			for wi in 4:
				_make_sphere(r_root, Vector3((wi - 1.5) * 1.05, 0.88, -2.0 + (wi % 2) * 0.55), 0.24, Color("ffe68c"), 0.5)
			var r07_ring := _make_torus(r_root, Vector3(0.0, 2.15, -2.0), 0.95, 0.08, Color("ffe68c"), 0.55)
			animated_props.append({"node": r07_ring, "base_y": 2.15, "spin": 0.55, "bob": 0.09, "phase": 0.9})
			_register_interactable(rid, {
				"id": "rd07_shortest_map",
				"kind": "rd07_shortest",
				"label": "提交有向风图最短航线 0→1→2→3（7 拍）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD07_R02":
			rd07_glide_vane = _make_prop(r_root, Vector3(0.0, 1.45, -2.0), Vector3(3.6, 0.18, 0.72), Color("a4f4ce"), 0.45)
			animated_props.append({"node": rd07_glide_vane, "base_y": 1.45, "spin": 0.55, "bob": 0.12, "phase": 0.5})
			_make_cylinder(r_root, Vector3(0.0, 0.65, -2.0), 0.25, 1.3, Color("d9e7f0"))
			_register_interactable(rid, {
				"id": "rd07_glide_console",
				"kind": "rd07_glide",
				"label": "切换高空顺风滑翔（2+3=5 拍 < 低空 6 拍）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD07_R03":
			rd07_wind_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("ffe68c"), 2.7)
			_register_interactable(rid, {
				"id": "rd07_wind_hub",
				"kind": "rd07_hub",
				"label": "点亮云端风标星锚总枢纽",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD08_R01":
			_make_water_column(r_root, Vector3(0.0, 0.24, -2.0), 1.9, 0.42, Color("46d8f0"))
			rd08_buoyancy_dais = _make_cylinder(r_root, Vector3(0.0, 0.68, -2.0), 1.25, 0.34, Color("e8f4f6"), 0.2, 0.2)
			animated_props.append({"node": rd08_buoyancy_dais, "base_y": 0.68, "spin": 0.15, "bob": 0.08, "phase": 0.2})
			_register_interactable(rid, {
				"id": "rd08_buoyancy_platform",
				"kind": "rd08_buoyancy",
				"label": "配平浮台盐晶载重 12（6+12=18 排水）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD08_R02":
			rd08_wing_fins.clear()
			_make_cylinder(r_root, Vector3(0.0, 0.52, -2.0), 0.72, 1.04, Color("cfe6ea"), 0.2, 0.25)
			for w_idx in 4:
				var ang: float = float(w_idx) * PI * 0.5
				var wing_pos := Vector3(cos(ang) * 1.45, 1.15, -2.0 + sin(ang) * 0.95)
				var wf := _make_prop(r_root, wing_pos, Vector3(0.82, 0.24, 0.48), Color("62a8ba"), 0.25)
				rd08_wing_fins.append(wf)
			_register_interactable(rid, {
				"id": "rd08_wings_panel",
				"kind": "rd08_wings",
				"label": "同步四翼区间配平 [4, 4, 2, 3]（和 13≤14 恒奇）",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})
		"RD08_R03":
			rd08_abyss_core = _make_beacon_altar(r_root, Vector3(0.0, 0.0, -2.0), Color("7b8c95"), Color("ffce68"), 3.0)
			_register_interactable(rid, {
				"id": "rd08_abyss_hub",
				"kind": "rd08_hub",
				"label": "点亮深海零号星锚终局总枢纽",
				"local_pos": Vector3(0.0, 0.0, -0.5)
			})

	return r_root

func _make_mat(col: Color, emit_strength: float = 0.0, rough: float = 0.42, metal: float = 0.12, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.roughness = rough
	mat.metallic = metal
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_strength > 0.001:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emit_strength
	return mat

func _make_prop(parent: Node3D, at: Vector3, dims: Vector3, col: Color, emit_strength: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = dims
	bm.material = _make_mat(col, emit_strength, 0.42, 0.12)
	mi.mesh = bm
	mi.position = at
	parent.add_child(mi)
	return mi

func _make_cylinder(parent: Node3D, at: Vector3, radius: float, height: float, col: Color, rough: float = 0.4, metal: float = 0.18) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 12
	cm.material = _make_mat(col, 0.0, rough, metal)
	mi.mesh = cm
	mi.position = at
	parent.add_child(mi)
	return mi

func _make_water_column(parent: Node3D, at: Vector3, radius: float, height: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 18
	cm.material = _make_mat(col, 0.35, 0.12, 0.1, 0.80)
	mi.mesh = cm
	mi.position = at
	parent.add_child(mi)
	return mi

func _make_sphere(parent: Node3D, at: Vector3, radius: float, col: Color, emit_strength: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	sm.material = _make_mat(col, emit_strength, 0.25, 0.15)
	mi.mesh = sm
	mi.position = at
	parent.add_child(mi)
	return mi

func _make_prism(parent: Node3D, at: Vector3, dims: Vector3, col: Color, emit_strength: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = dims
	pm.material = _make_mat(col, emit_strength, 0.18, 0.28)
	mi.mesh = pm
	mi.position = at
	parent.add_child(mi)
	return mi

func _make_torus(parent: Node3D, at: Vector3, outer_r: float, pipe_r: float, col: Color, emit_strength: float = 0.45) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.08, outer_r - pipe_r)
	tm.outer_radius = outer_r
	tm.rings = 14
	tm.ring_segments = 8
	tm.material = _make_mat(col, emit_strength, 0.22, 0.35)
	mi.mesh = tm
	mi.position = at
	parent.add_child(mi)
	return mi

func _build_chess_plinth(parent: Node3D, at: Vector3, dark_col: Color, light_col: Color) -> void:
	_make_prop(parent, at + Vector3(0.0, -0.18, 0.0), Vector3(3.7, 0.28, 3.7), dark_col.darkened(0.25))
	for r in 4:
		for c in 4:
			var is_light: bool = ((r + c) % 2 == 0)
			var tile_pos := at + Vector3((float(c) - 1.5) * 0.84, 0.04, (float(r) - 1.5) * 0.84)
			_make_prop(parent, tile_pos, Vector3(0.78, 0.16, 0.78), light_col if is_light else dark_col, 0.22 if is_light else 0.0)

func _make_beacon_altar(parent: Node3D, base_pos: Vector3, core_col: Color, halo_col: Color, phase_offset: float) -> MeshInstance3D:
	_make_cylinder(parent, base_pos + Vector3(0.0, 0.26, 0.0), 1.35, 0.52, active_theme.get("pillar", Color("507080")), 0.38, 0.22)
	_make_cylinder(parent, base_pos + Vector3(0.0, 0.62, 0.0), 0.92, 0.24, halo_col, 0.25, 0.35)
	var core := _make_prism(parent, base_pos + Vector3(0.0, 1.88, 0.0), Vector3(1.18, 1.72, 1.18), core_col, 0.25)
	var halo := _make_torus(parent, base_pos + Vector3(0.0, 1.88, 0.0), 1.18, 0.10, halo_col, 0.65)
	halo.rotation_degrees = Vector3(68.0, 0.0, 18.0)
	animated_props.append({"node": core, "base_y": base_pos.y + 1.88, "spin": 0.55, "bob": 0.14, "phase": phase_offset})
	animated_props.append({"node": halo, "base_y": base_pos.y + 1.88, "spin": -0.85, "bob": 0.10, "phase": phase_offset + 1.2})
	return core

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

func restore_outdoor_vegetation():
	for node in hidden_outdoor_nodes:
		if is_instance_valid(node):
			node.visible = true
	hidden_outdoor_nodes.clear()

func current_floor() -> int:
	if not rooms_by_id.has(current_room_id):
		return 1
	return int(rooms_by_id[current_room_id].get("floor", 1))

func _room_origin(rid: String = "") -> Vector3:
	var key := current_room_id if rid == "" else rid
	if room_nodes.has(key):
		return room_nodes[key].position
	return Vector3.ZERO

func enter_room(room_id: String, spawn_local: Vector3 = Vector3(0.0, 0.0, 3.2)) -> bool:
	if not rooms_by_id.has(room_id):
		return false
	current_room_id = room_id
	hero_local_pos = spawn_local
	hero_altitude = 0.0
	hero_jump_vel = 0.0
	hero_yaw = PI
	last_nearby_id = ""
	var fl := current_floor()
	# 契约 24：按相邻室可见性休眠非相邻室
	var neighbors := [room_id]
	for edge in rooms_by_id[room_id].get("edges", []):
		neighbors.append(str(edge.to))
	for rid in room_nodes:
		room_nodes[rid].visible = (rid in neighbors)
		var rl = room_nodes[rid].get_node_or_null("RoomAtmosphereLight")
		if rl is OmniLight3D:
			rl.visible = (rid == room_id)
	_sync_hero_and_camera(0.016, 0.0)
	room_changed.emit(room_id, fl)
	_check_proximity()
	return true

func move_indoor_hero(dt: float, input_vec: Vector2, jump_pressed: bool = false):
	if indoor_hero == null or not rooms_by_id.has(current_room_id):
		return
	var s_arr: Array = rooms_by_id[current_room_id].get("size", [14.0, 4.2, 14.0])
	var half_x: float = float(s_arr[0]) * 0.5 - 1.15
	var half_z: float = float(s_arr[2]) * 0.5 - 1.15
	var dir := Vector3(input_vec.x, 0.0, input_vec.y)
	var dist := 0.0
	if dir.length() > 0.08:
		dir = dir.limit_length(1.0)
		var step_v := dir * (4.6 * dt)
		var next_p := hero_local_pos + step_v
		next_p.x = clampf(next_p.x, -half_x, half_x)
		next_p.z = clampf(next_p.z, -half_z, half_z)
		dist = next_p.distance_to(hero_local_pos)
		hero_local_pos = next_p
		hero_yaw = lerp_angle(hero_yaw, atan2(dir.x, dir.z), minf(1.0, dt * 10.0))
	if jump_pressed and hero_altitude <= 0.001:
		hero_jump_vel = 4.9
	if hero_jump_vel > 0.0 or hero_altitude > 0.0:
		hero_altitude = maxf(0.0, hero_altitude + hero_jump_vel * dt - 7.5 * dt * dt)
		hero_jump_vel -= 15.0 * dt
		if hero_altitude <= 0.0:
			hero_jump_vel = 0.0
	_sync_hero_and_camera(dt, dist)
	_check_proximity()

func _sync_hero_and_camera(dt: float, move_dist: float):
	var origin := _room_origin()
	if indoor_hero != null:
		indoor_hero.position = origin + hero_local_pos + Vector3(0.0, hero_altitude, 0.0)
		indoor_hero.rotation.y = hero_yaw
		if indoor_motion != null:
			var floor_y := origin.y
			indoor_motion.pose(dt, move_dist, hero_altitude, hero_jump_vel, 0.0, false, func(_p): return floor_y)
	if camera_arm != null:
		camera_arm.position = origin + hero_local_pos + Vector3(0.0, 2.0 + hero_altitude * 0.4, 0.0)

func nearby_interactable(radius: float = 2.4) -> Dictionary:
	var items: Array = room_interactables.get(current_room_id, [])
	var best := {}
	var best_d := radius
	for it in items:
		var lp: Vector3 = it.local_pos
		var d := Vector2(hero_local_pos.x - lp.x, hero_local_pos.z - lp.z).length()
		if d < best_d:
			best_d = d
			best = it
	return best

func _check_proximity():
	var near := nearby_interactable()
	var nid := str(near.get("id", ""))
	if nid != last_nearby_id:
		last_nearby_id = nid
		proximity_changed.emit(near)

func trigger_nearby_interactable() -> Dictionary:
	var near := nearby_interactable()
	if near.is_empty():
		return {"ok": false, "reason": "nothing_nearby"}
	match str(near.get("kind", "")):
		"door":
			var target_id := str(near.target_room)
			var ok := move_via_edge(target_id)
			return {"ok": ok, "action": "move_room", "target": target_id}
		"valve":
			var vi := int(near.valve_index)
			var cur := int(room_states["RD01_R01"].valves[vi])
			var next_v := (cur + 1) % 4
			return set_r01_valve(vi, next_v)
		"sonar_solve":
			return solve_r02_sonar([[1, 3, 5, 7], [2, 3, 6, 7], [4, 5, 6, 7]])
		"proxy_stake":
			place_proxy_stake("RD01_R03")
			return {"ok": true, "action": "proxy_placed", "room": "RD01_R03"}
		"r04_balance":
			return solve_r04_ballast()
		"r05_mirror":
			return align_r05_mirror()
		"r06_core":
			return activate_r06_core()
		"rd02_crt":
			var cur_t: int = int(room_states["RD02_R01"].get("dial_t", 1))
			return solve_rd02_crt((cur_t % 12) + 1)
		"rd02_parity":
			return flip_rd02_lamp_pair(0, 1)
		"rd02_euler":
			return build_rd02_euler_bridge()
		"rd02_hub":
			return activate_rd02_hub()
		"rd03_ternary":
			var cur_sp: Array = room_states["RD03_R01"].get("split", [4, 4, 1])
			var nxt_sp: Array = [3, 3, 3] if cur_sp == [4, 4, 1] else [4, 4, 1]
			return solve_rd03_ternary_scale(nxt_sp)
		"rd03_secded":
			var cur_md: int = int(room_states["RD03_R02"].get("min_distance", 3))
			return solve_rd03_secded(4 if cur_md == 3 else 3)
		"rd03_hub":
			return activate_rd03_hub()
		"rd04_parity":
			var cur_rem: Array = room_states["RD04_R01"].get("removed_cells", [[0, 0], [3, 3]])
			var nxt_rem: Array = [[0, 0], [3, 2]] if cur_rem == [[0, 0], [3, 3]] else [[0, 0], [3, 3]]
			return solve_rd04_parity(nxt_rem)
		"rd04_hamilton":
			return solve_rd04_hamilton()
		"rd04_hub":
			return activate_rd04_hub()
		"rd05_paths":
			var cur_g: int = int(room_states["RD05_R01"].get("selected_count", 35))
			return solve_rd05_paths(17 if cur_g != 17 else 35)
		"rd05_dew":
			var cur_d: int = int(room_states["RD05_R02"].get("total_spoons", 14))
			return solve_rd05_dew(12 if cur_d != 12 else 14)
		"rd05_hub":
			return activate_rd05_hub()
		"rd06_pigeonhole":
			var cur_pr: int = int(room_states["RD06_R01"].get("probe_rounds", 2))
			return solve_rd06_pigeonhole(3 if cur_pr == 2 else 2)
		"rd06_elastic":
			var cur_e: int = int(room_states["RD06_R02"].get("elastic_e", 5))
			return solve_rd06_elastic((cur_e % 5) + 1)
		"rd06_hub":
			return activate_rd06_hub()
		"rd07_shortest":
			var cur_p: Array = room_states["RD07_R01"].get("chosen_path", [0, 3])
			return solve_rd07_shortest([0, 1, 2, 3] if cur_p == [0, 3] else [0, 3])
		"rd07_glide":
			var cur_m: String = str(room_states["RD07_R02"].get("mode", "low"))
			return solve_rd07_glide("high" if cur_m == "low" else "low")
		"rd07_hub":
			return activate_rd07_hub()
		"rd08_buoyancy":
			var cur_sl: int = int(room_states["RD08_R01"].get("salt_load", 14))
			return solve_rd08_buoyancy(12 if cur_sl != 12 else 14)
		"rd08_wings":
			var cur_wg: Array = room_states["RD08_R02"].get("wings", [4, 4, 4, 2])
			return solve_rd08_four_wings([4, 4, 2, 3] if cur_wg != [4, 4, 2, 3] else [4, 4, 4, 2])
		"rd08_hub":
			return activate_rd08_hub()
	return {"ok": false, "reason": "unknown_kind"}

func _push_room_undo(rid: String):
	if not room_states.has(rid):
		return
	if not room_undo_stack.has(rid):
		room_undo_stack[rid] = []
	var stack: Array = room_undo_stack[rid]
	stack.append(room_states[rid].duplicate(true))
	if stack.size() > 16:
		stack.pop_front()
	room_undo_stack[rid] = stack

# 05G：「撤回上一步」与「复原本室初态」并列提供
func undo_last_step() -> bool:
	var stack: Array = room_undo_stack.get(current_room_id, [])
	if stack.is_empty():
		return false
	room_states[current_room_id] = stack.pop_back()
	if current_room_id == "RD01_R01" and room_states.has("RD01_R03"):
		var w: int = int(room_states["RD01_R01"].get("water_level", 0))
		room_states["RD01_R03"].observed_water_level = w
		room_states["RD01_R03"].anchor_aligned = (w == int(room_states["RD01_R03"].target_water_level))
		_refresh_proxy_reading()
	elif current_room_id == "RD01_R04" and not bool(room_states["RD01_R04"].get("ladder_lowered", false)):
		opened_shortcuts.erase("ladder_north")
	_sync_3d_props()
	SfxScript.play("click")
	return true

# RD02_R01 中国剩余定理同余风闸（t ≡ 2 mod 3 且 t ≡ 1 mod 4 -> 最小正解 t = 5）
func solve_rd02_crt(t_val: int) -> Dictionary:
	if not room_states.has("RD02_R01"):
		return {"ok": false}
	_push_room_undo("RD02_R01")
	var st: Dictionary = room_states["RD02_R01"]
	st.dial_t = clampi(t_val, 1, 12)
	var ok: bool = (int(st.dial_t) % 3 == 2) and (int(st.dial_t) % 4 == 1)
	st.crt_solved = ok
	SfxScript.play("chime_ok" if ok else "click")
	return {"ok": ok, "dial_t": st.dial_t, "mod3": st.dial_t % 3, "mod4": st.dial_t % 4}

# RD02_R02 奇偶不变量灯厅（每次必须翻 2 盏灯 -> 亮灯数永远为偶数，5 盏全亮不可能，4 盏偶达标！）
func flip_rd02_lamp_pair(i: int, j: int) -> Dictionary:
	if not room_states.has("RD02_R02") or i == j or i < 0 or j < 0 or i >= 5 or j >= 5:
		return {"ok": false}
	_push_room_undo("RD02_R02")
	var lamps: Array = room_states["RD02_R02"].lamps
	lamps[i] = 1 - int(lamps[i])
	lamps[j] = 1 - int(lamps[j])
	var lit_count := 0
	for v in lamps:
		lit_count += int(v)
	var solved := (lit_count == 4)
	room_states["RD02_R02"].parity_solved = solved
	_sync_3d_props()
	SfxScript.play("chime_ok" if solved else "click")
	return {"ok": true, "lamps": lamps.duplicate(), "lit_count": lit_count, "even_invariant": lit_count % 2 == 0, "solved": solved}

# RD02_R03 连通图欧拉一笔画校验（严格校验连通前提 + 奇点个数 ∈ {0, 2}，落实 Round 13 MP06 修订！）
static func evaluate_euler_graph(node_count: int, edges: Array) -> Dictionary:
	var deg := []
	var adj := []
	for _i in node_count:
		deg.append(0)
		adj.append([])
	for e in edges:
		var u: int = int(e[0])
		var v: int = int(e[1])
		deg[u] += 1
		deg[v] += 1
		adj[u].append(v)
		adj[v].append(u)
	# BFS 检查所有有边顶点是否连通
	var start := -1
	for i in node_count:
		if deg[i] > 0:
			start = i
			break
	var visited := {}
	if start >= 0:
		var q := [start]
		visited[start] = true
		var h := 0
		while h < q.size():
			var u: int = int(q[h])
			h += 1
			for nb in adj[u]:
				if not visited.has(nb):
					visited[nb] = true
					q.append(nb)
	var connected := true
	var odd_nodes := []
	for i in node_count:
		if deg[i] > 0 and not visited.has(i):
			connected = false
		if deg[i] % 2 == 1:
			odd_nodes.append(i)
	var has_euler_path := connected and (odd_nodes.size() == 0 or odd_nodes.size() == 2)
	return {
		"connected": connected,
		"odd_nodes": odd_nodes,
		"odd_count": odd_nodes.size(),
		"has_euler_path": has_euler_path
	}

func build_rd02_euler_bridge() -> Dictionary:
	if not room_states.has("RD02_R03"):
		return {"ok": false}
	_push_room_undo("RD02_R03")
	# 原图 4 岛 7 桥（类似哥尼斯堡 4 奇点 [3,3,3,5]），在 0 和 1 两个奇点间加 1 座新桥后奇点降为 2！
	var base_edges := [[0,1],[0,2],[0,3],[1,2],[1,3],[2,3],[3,3]]
	var before := evaluate_euler_graph(4, base_edges)
	var after_edges := base_edges.duplicate(true)
	after_edges.append([0, 1])
	var after := evaluate_euler_graph(4, after_edges)
	room_states["RD02_R03"].extra_bridge_added = true
	room_states["RD02_R03"].euler_solved = bool(after.has_euler_path)
	SfxScript.play("chime_ok" if bool(after.has_euler_path) else "chime_hint")
	return {"ok": bool(after.has_euler_path), "before_odd": int(before.odd_count), "after_odd": int(after.odd_count), "connected": bool(after.connected)}

func activate_rd02_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD02_R01", {}).get("crt_solved", false))
	var r3_ok: bool = bool(room_states.get("RD02_R03", {}).get("euler_solved", false))
	if not r1_ok or not r3_ok:
		return {"ok": false, "reason": "need_rd02_r01_and_r03", "r1_ok": r1_ok, "r3_ok": r3_ok}
	var was_lit: bool = bool(room_states["RD02_R04"].get("bell_lit", false))
	room_states["RD02_R04"].bell_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "bell_lit": true, "already_lit": was_lit}

# RD03_R01 九珠无砝码三进制天平（3² = 9，首次称量必分 3-3-3 才能两称必出！）
static func evaluate_ternary_balance(total_balls: int, first_split: Array) -> Dictionary:
	if first_split.size() != 3:
		return {"valid_split": false, "max_branch": total_balls, "total_weighings": 99, "solved_in_two": false, "info_capacity": 9}
	var left_n: int = int(first_split[0])
	var right_n: int = int(first_split[1])
	var rest_n: int = int(first_split[2])
	var valid: bool = (left_n >= 1) and (left_n == right_n) and (rest_n >= 0) and (left_n + right_n + rest_n == total_balls)
	if not valid:
		return {"valid_split": false, "max_branch": total_balls, "total_weighings": 99, "solved_in_two": false, "info_capacity": 9}
	var max_branch: int = maxi(left_n, rest_n)
	var extra_w: int = 0
	var rem: int = max_branch
	while rem > 1:
		rem = int(ceil(float(rem) / 3.0))
		extra_w += 1
	var total_w: int = 1 + extra_w
	return {
		"valid_split": true,
		"max_branch": max_branch,
		"total_weighings": total_w,
		"solved_in_two": total_w <= 2,
		"info_capacity": 9
	}

func solve_rd03_ternary_scale(split: Array) -> Dictionary:
	if not room_states.has("RD03_R01"):
		return {"ok": false}
	_push_room_undo("RD03_R01")
	var ev: Dictionary = evaluate_ternary_balance(9, split)
	var st: Dictionary = room_states["RD03_R01"]
	st.split = split.duplicate()
	st.total_weighings = int(ev.total_weighings)
	st.ternary_solved = bool(ev.solved_in_two)
	ev["ok"] = bool(ev.solved_in_two)
	_sync_3d_props()
	SfxScript.play("chime_ok" if bool(ev.solved_in_two) else "chime_hint")
	return ev

# RD03_R02 SECDED 奇偶校验廊（d=3 仅单纠会误纠双错；d=4 单纠双检不误纠！）
static func evaluate_secded(min_hamming_dist: int) -> Dictionary:
	var correct_1: bool = min_hamming_dist >= 3
	var detect_2_safe: bool = min_hamming_dist >= 4
	return {
		"min_distance": min_hamming_dist,
		"correct_1_bit": correct_1,
		"detect_2_bit_no_miscorrect": detect_2_safe,
		"secded_valid": correct_1 and detect_2_safe
	}

func solve_rd03_secded(min_dist: int) -> Dictionary:
	if not room_states.has("RD03_R02"):
		return {"ok": false}
	_push_room_undo("RD03_R02")
	var ev: Dictionary = evaluate_secded(min_dist)
	var st: Dictionary = room_states["RD03_R02"]
	st.min_distance = min_dist
	st.secded_solved = bool(ev.secded_valid)
	ev["ok"] = bool(ev.secded_valid)
	SfxScript.play("chime_ok" if bool(ev.secded_valid) else "chime_hint")
	return ev

func activate_rd03_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD03_R01", {}).get("ternary_solved", false))
	var r2_ok: bool = bool(room_states.get("RD03_R02", {}).get("secded_solved", false))
	if not r1_ok or not r2_ok:
		return {"ok": false, "reason": "need_rd03_r01_and_r02", "r1_ok": r1_ok, "r2_ok": r2_ok}
	var was_lit: bool = bool(room_states["RD03_R03"].get("prism_lit", false))
	room_states["RD03_R03"].prism_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "prism_lit": true, "already_lit": was_lit}

# RD04_R01 4×4 残角冰砖黑白奇偶不变量（MP04：挖同色两角剩 8黑6白 必无解；移至异色格成 7黑7白 可解！）
static func evaluate_board_parity(board_size: int, removed_cells: Array) -> Dictionary:
	var rem_map: Dictionary = {}
	for cell in removed_cells:
		if cell is Array and cell.size() == 2:
			rem_map["%d,%d" % [int(cell[0]), int(cell[1])]] = true
	var black_cnt: int = 0
	var white_cnt: int = 0
	for r in board_size:
		for c in board_size:
			var key := "%d,%d" % [r, c]
			if rem_map.has(key):
				continue
			if (r + c) % 2 == 1:
				black_cnt += 1
			else:
				white_cnt += 1
	return {
		"black": black_cnt,
		"white": white_cnt,
		"balanced": black_cnt == white_cnt,
		"domino_possible": black_cnt == white_cnt
	}

func solve_rd04_parity(removed_cells: Array) -> Dictionary:
	if not room_states.has("RD04_R01"):
		return {"ok": false}
	_push_room_undo("RD04_R01")
	var ev: Dictionary = evaluate_board_parity(4, removed_cells)
	var st: Dictionary = room_states["RD04_R01"]
	st.removed_cells = removed_cells.duplicate(true)
	st.parity_solved = bool(ev.balanced)
	ev["ok"] = bool(ev.balanced)
	SfxScript.play("chime_ok" if bool(ev.balanced) else "chime_hint")
	return ev

# RD04_R02 4×4 蛇形哈密顿闭环校验（OM07：每格恰好走一次且首尾正交相邻成环）
static func default_serpentine_cycle_4x4() -> Array:
	return [
		[0, 0], [0, 1], [0, 2], [0, 3],
		[1, 3], [1, 2], [1, 1], [2, 1],
		[2, 2], [2, 3], [3, 3], [3, 2],
		[3, 1], [3, 0], [2, 0], [1, 0]
	]

static func verify_hamiltonian_cycle_4x4(path: Array) -> Dictionary:
	var seen: Dictionary = {}
	for i in path.size():
		var pt = path[i]
		if not (pt is Array) or pt.size() != 2:
			return {"valid_cycle": false, "visited_count": seen.size(), "closed": false, "reason": "bad_point"}
		var r: int = int(pt[0])
		var c: int = int(pt[1])
		if r < 0 or r >= 4 or c < 0 or c >= 4:
			return {"valid_cycle": false, "visited_count": seen.size(), "closed": false, "reason": "out_of_bounds"}
		var k := "%d,%d" % [r, c]
		if seen.has(k):
			return {"valid_cycle": false, "visited_count": seen.size(), "closed": false, "reason": "duplicate_cell"}
		seen[k] = true
		if i > 0:
			var prev: Array = path[i - 1]
			var md: int = absi(r - int(prev[0])) + absi(c - int(prev[1]))
			if md != 1:
				return {"valid_cycle": false, "visited_count": seen.size(), "closed": false, "reason": "non_adjacent_step"}
	if path.size() != 16:
		return {"valid_cycle": false, "visited_count": seen.size(), "closed": false, "reason": "incomplete_cells"}
	var first_pt: Array = path[0]
	var last_pt: Array = path[15]
	var close_d: int = absi(int(first_pt[0]) - int(last_pt[0])) + absi(int(first_pt[1]) - int(last_pt[1]))
	var closed: bool = (close_d == 1)
	return {
		"valid_cycle": closed,
		"visited_count": seen.size(),
		"closed": closed,
		"reason": "ok" if closed else "not_closed"
	}

func solve_rd04_hamilton(path: Array = []) -> Dictionary:
	if not room_states.has("RD04_R02"):
		return {"ok": false}
	_push_room_undo("RD04_R02")
	var use_path: Array = default_serpentine_cycle_4x4() if path.is_empty() else path
	var ev: Dictionary = verify_hamiltonian_cycle_4x4(use_path)
	var st: Dictionary = room_states["RD04_R02"]
	st.cycle_verified = bool(ev.valid_cycle)
	st.path_len = int(ev.visited_count)
	ev["ok"] = bool(ev.valid_cycle)
	SfxScript.play("chime_ok" if bool(ev.valid_cycle) else "chime_hint")
	return ev

func activate_rd04_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD04_R01", {}).get("parity_solved", false))
	var r2_ok: bool = bool(room_states.get("RD04_R02", {}).get("cycle_verified", false))
	if not r1_ok or not r2_ok:
		return {"ok": false, "reason": "need_rd04_r01_and_r02", "r1_ok": r1_ok, "r2_ok": r2_ok}
	var was_lit: bool = bool(room_states["RD04_R03"].get("anchor_lit", false))
	room_states["RD04_R03"].anchor_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "anchor_lit": true, "already_lit": was_lit}

# RD05_R01 4×3 有障格图最短路径精确 DP 计数（MP05：全路径 35 − 经障碍 (2,1) 的 3×6=18 = 17 条）
static func count_grid_paths_blocked(dx: int, dy: int, blocked: Array) -> int:
	var blk: Dictionary = {}
	for pt in blocked:
		if pt is Array and pt.size() == 2:
			blk["%d,%d" % [int(pt[0]), int(pt[1])]] = true
	var dp: Array = []
	for y in range(dy + 1):
		var row: Array = []
		for x in range(dx + 1):
			row.append(0)
		dp.append(row)
	if not blk.has("0,0"):
		dp[0][0] = 1
	for y in range(dy + 1):
		for x in range(dx + 1):
			if (x == 0 and y == 0) or blk.has("%d,%d" % [x, y]):
				continue
			var ways: int = 0
			if x > 0:
				ways += int(dp[y][x - 1])
			if y > 0:
				ways += int(dp[y - 1][x])
			dp[y][x] = ways
	return int(dp[dy][dx])

func solve_rd05_paths(guess: int) -> Dictionary:
	if not room_states.has("RD05_R01"):
		return {"ok": false}
	_push_room_undo("RD05_R01")
	var exact: int = count_grid_paths_blocked(4, 3, [[2, 1]])
	var ok: bool = (guess == exact)
	var st: Dictionary = room_states["RD05_R01"]
	st.selected_count = guess
	st.paths_solved = ok
	SfxScript.play("chime_ok" if ok else "chime_hint")
	return {"ok": ok, "guess": guess, "exact": exact}

# RD05_R02 三杯等差配露不变量（EP03：公差 d=2 时三杯和必为中间杯 3 倍；14 勺无整解，12 勺为 [2,4,6]）
static func evaluate_arithmetic_dew(total_spoons: int, diff: int = 2) -> Dictionary:
	var div3: bool = (total_spoons % 3 == 0)
	var mid: int = total_spoons / 3
	var ok: bool = div3 and (mid > diff)
	var cups: Array = [mid - diff, mid, mid + diff] if ok else []
	return {"solvable": ok, "total": total_spoons, "mod3": total_spoons % 3, "cups": cups}

func solve_rd05_dew(total_spoons: int) -> Dictionary:
	if not room_states.has("RD05_R02"):
		return {"ok": false}
	_push_room_undo("RD05_R02")
	var ev: Dictionary = evaluate_arithmetic_dew(total_spoons, 2)
	var st: Dictionary = room_states["RD05_R02"]
	st.total_spoons = total_spoons
	st.dew_solved = bool(ev.solvable)
	ev["ok"] = bool(ev.solvable)
	SfxScript.play("chime_ok" if bool(ev.solvable) else "chime_hint")
	return ev

func activate_rd05_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD05_R01", {}).get("paths_solved", false))
	var r2_ok: bool = bool(room_states.get("RD05_R02", {}).get("dew_solved", false))
	if not r1_ok or not r2_ok:
		return {"ok": false, "reason": "need_rd05_r01_and_r02", "r1_ok": r1_ok, "r2_ok": r2_ok}
	var was_lit: bool = bool(room_states["RD05_R03"].get("moss_lit", false))
	room_states["RD05_R03"].moss_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "moss_lit": true, "already_lit": was_lit}

# RD06_R01 十航槽三态抽屉信息界（EP06：2 轮最多 3²=9 < 10 必有盲区，3 轮 3³=27 ≥ 10 可唯一锁定）
static func evaluate_ternary_pigeonhole(slot_count: int, probe_rounds: int) -> Dictionary:
	var cap: int = int(round(pow(3.0, float(maxi(0, probe_rounds)))))
	var ok: bool = cap >= slot_count
	return {"slots": slot_count, "rounds": probe_rounds, "capacity": cap, "unique_possible": ok, "pigeonhole_blocked": not ok}

func solve_rd06_pigeonhole(probe_rounds: int) -> Dictionary:
	if not room_states.has("RD06_R01"):
		return {"ok": false}
	_push_room_undo("RD06_R01")
	var ev: Dictionary = evaluate_ternary_pigeonhole(10, probe_rounds)
	var st: Dictionary = room_states["RD06_R01"]
	st.probe_rounds = probe_rounds
	st.pigeonhole_solved = bool(ev.unique_possible)
	ev["ok"] = bool(ev.unique_possible)
	SfxScript.play("chime_ok" if bool(ev.unique_possible) else "chime_hint")
	return ev

# RD06_R02 弹性星潮通式区间（OM05：T=12+e，12/(12+e) ≥ 3/4 ⇔ 48 ≥ 36+3e ⇔ e ≤ 4，且 e ≥ 1）
static func evaluate_elastic_tide(e: int, min_e: int = 1) -> Dictionary:
	var total_t: int = 12 + e
	var shipping_ok: bool = (48 >= 3 * total_t)
	var wildlife_ok: bool = (e >= min_e)
	return {
		"e": e,
		"total_period": total_t,
		"shipping_ok": shipping_ok,
		"wildlife_ok": wildlife_ok,
		"valid": shipping_ok and wildlife_ok
	}

func solve_rd06_elastic(e: int) -> Dictionary:
	if not room_states.has("RD06_R02"):
		return {"ok": false}
	_push_room_undo("RD06_R02")
	var ev: Dictionary = evaluate_elastic_tide(e, 1)
	var st: Dictionary = room_states["RD06_R02"]
	st.elastic_e = e
	st.elastic_solved = bool(ev.valid)
	ev["ok"] = bool(ev.valid)
	SfxScript.play("chime_ok" if bool(ev.valid) else "chime_hint")
	return ev

func activate_rd06_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD06_R01", {}).get("pigeonhole_solved", false))
	var r2_ok: bool = bool(room_states.get("RD06_R02", {}).get("elastic_solved", false))
	if not r1_ok or not r2_ok:
		return {"ok": false, "reason": "need_rd06_r01_and_r02", "r1_ok": r1_ok, "r2_ok": r2_ok}
	var was_lit: bool = bool(room_states["RD06_R03"].get("crystal_lit", false))
	room_states["RD06_R03"].crystal_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "crystal_lit": true, "already_lit": was_lit}

# RD07_R01 有向加权最短路 Dijkstra（OM03/M19：顺逆风非对称图，0->1->2->3=7 < 0->1->3=8 < 0->3=9）
const RD07_EDGES := [[0, 3, 9], [0, 1, 2], [1, 2, 2], [2, 3, 3], [0, 2, 6], [1, 3, 6]]

static func shortest_directed_path(node_count: int, directed_edges: Array, start_node: int, end_node: int) -> Dictionary:
	var INF_COST: int = 999999
	var dist: Array = []
	var prev_n: Array = []
	var used: Array = []
	for _i in node_count:
		dist.append(INF_COST)
		prev_n.append(-1)
		used.append(false)
	dist[start_node] = 0
	for _step in node_count:
		var u: int = -1
		var best: int = INF_COST
		for i in node_count:
			if not bool(used[i]) and int(dist[i]) < best:
				best = int(dist[i])
				u = i
		if u < 0:
			break
		used[u] = true
		for e in directed_edges:
			if int(e[0]) == u:
				var v: int = int(e[1])
				var w: int = int(e[2])
				if int(dist[u]) + w < int(dist[v]):
					dist[v] = int(dist[u]) + w
					prev_n[v] = u
	var reachable: bool = int(dist[end_node]) < INF_COST
	var path: Array = []
	if reachable:
		var cur: int = end_node
		while cur >= 0:
			path.push_front(cur)
			cur = int(prev_n[cur])
	return {"reachable": reachable, "distance": int(dist[end_node]), "path": path}

func solve_rd07_shortest(chosen_path: Array) -> Dictionary:
	if not room_states.has("RD07_R01"):
		return {"ok": false}
	_push_room_undo("RD07_R01")
	var opt: Dictionary = shortest_directed_path(4, RD07_EDGES, 0, 3)
	var total_cost: int = 0
	var valid_edges: bool = chosen_path.size() >= 2 and int(chosen_path[0]) == 0 and int(chosen_path[chosen_path.size() - 1]) == 3
	if valid_edges:
		for i in range(chosen_path.size() - 1):
			var u: int = int(chosen_path[i])
			var v: int = int(chosen_path[i + 1])
			var found_w: int = -1
			for e in RD07_EDGES:
				if int(e[0]) == u and int(e[1]) == v:
					found_w = int(e[2])
					break
			if found_w < 0:
				valid_edges = false
				break
			total_cost += found_w
	var ok: bool = valid_edges and total_cost == int(opt.distance)
	var st: Dictionary = room_states["RD07_R01"]
	st.chosen_path = chosen_path.duplicate()
	st.cost = total_cost if valid_edges else -1
	st.shortest_solved = ok
	SfxScript.play("chime_ok" if ok else "chime_hint")
	return {"ok": ok, "cost": st.cost, "optimal_distance": int(opt.distance), "optimal_path": opt.path}

# RD07_R02 高低双层顺逆风滑翔换层（13G EP08 精确规约：低空逆风 2 格/拍，高空顺风 4 格/拍 + 爬升耗 2 拍 -> 临界航程 8 格）
static func evaluate_wind_layer_switch(distance: int, climb_cost: int = 2) -> Dictionary:
	var low_beats: int = int(ceil(float(distance) / 2.0))
	var high_beats: int = climb_cost + int(ceil(float(distance) / 4.0))
	return {
		"distance": distance,
		"low_beats": low_beats,
		"high_beats": high_beats,
		"critical_distance": climb_cost * 4,
		"saved": low_beats - high_beats,
		"high_better": high_beats < low_beats
	}

func solve_rd07_glide(mode: String) -> Dictionary:
	if not room_states.has("RD07_R02"):
		return {"ok": false}
	_push_room_undo("RD07_R02")
	var ev: Dictionary = evaluate_wind_layer_switch(12, 2)
	var ok: bool = (mode == "high") and bool(ev.high_better)
	var st: Dictionary = room_states["RD07_R02"]
	st.mode = mode
	st.glide_solved = ok
	ev["ok"] = ok
	ev["mode"] = mode
	_sync_3d_props()
	SfxScript.play("chime_ok" if ok else "chime_hint")
	return ev

func activate_rd07_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD07_R01", {}).get("shortest_solved", false))
	var r2_ok: bool = bool(room_states.get("RD07_R02", {}).get("glide_solved", false))
	if not r1_ok or not r2_ok:
		return {"ok": false, "reason": "need_rd07_r01_and_r02", "r1_ok": r1_ok, "r2_ok": r2_ok}
	var was_lit: bool = bool(room_states["RD07_R03"].get("wind_lit", false))
	room_states["RD07_R03"].wind_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "wind_lit": true, "already_lit": was_lit}

# RD08_R01 阿基米德浮力线性吃水配平（排水量 = 自重 + 载重；6 + 12 = 18 恰好稳态吃水）
static func evaluate_buoyancy_balance(hull_weight: int, salt_load: int, target_disp: int) -> Dictionary:
	var total: int = hull_weight + salt_load
	return {
		"total_weight": total,
		"target_displacement": target_disp,
		"overloaded": total > target_disp,
		"balanced": total == target_disp and salt_load > 0
	}

func solve_rd08_buoyancy(salt_load: int) -> Dictionary:
	if not room_states.has("RD08_R01"):
		return {"ok": false}
	_push_room_undo("RD08_R01")
	var ev: Dictionary = evaluate_buoyancy_balance(6, salt_load, 18)
	var st: Dictionary = room_states["RD08_R01"]
	st.salt_load = salt_load
	st.buoyancy_solved = bool(ev.balanced)
	ev["ok"] = bool(ev.balanced)
	_sync_3d_props()
	SfxScript.play("chime_ok" if bool(ev.balanced) else "chime_hint")
	return ev

# RD08_R02 零号星锚四翼区间约束与奇偶不变量（14I MP07 精确规约：西∈[2,5]、东∈[3,6]、南∈[1,4]、北∈[2,4]，东西之和 == 南北之和 + 3，且总输出 ≤ 14 -> 最小 9 最大 13 且恒为奇数）
static func evaluate_four_wings_mp07(wings: Array) -> Dictionary:
	if wings.size() != 4:
		return {"valid": false, "sum": 0, "all_in_range": false, "diff_ok": false, "is_odd": false, "total_ok": false}
	var w: int = int(wings[0])
	var e: int = int(wings[1])
	var s: int = int(wings[2])
	var n: int = int(wings[3])
	var in_rng: bool = (w >= 2 and w <= 5) and (e >= 3 and e <= 6) and (s >= 1 and s <= 4) and (n >= 2 and n <= 4)
	var we_sum: int = w + e
	var sn_sum: int = s + n
	var diff_ok: bool = (we_sum == sn_sum + 3)
	var total: int = we_sum + sn_sum
	var is_odd: bool = (total % 2 == 1)
	var total_ok: bool = (total <= 14)
	return {
		"valid": in_rng and diff_ok and is_odd and total_ok,
		"sum": total,
		"we_sum": we_sum,
		"sn_sum": sn_sum,
		"all_in_range": in_rng,
		"diff_ok": diff_ok,
		"is_odd": is_odd,
		"total_ok": total_ok
	}

func solve_rd08_four_wings(wings: Array) -> Dictionary:
	if not room_states.has("RD08_R02"):
		return {"ok": false}
	_push_room_undo("RD08_R02")
	var ev: Dictionary = evaluate_four_wings_mp07(wings)
	var st: Dictionary = room_states["RD08_R02"]
	st.wings = wings.duplicate()
	st.wings_solved = bool(ev.valid)
	ev["ok"] = bool(ev.valid)
	_sync_3d_props()
	SfxScript.play("chime_ok" if bool(ev.valid) else "chime_hint")
	return ev

func activate_rd08_hub() -> Dictionary:
	var r1_ok: bool = bool(room_states.get("RD08_R01", {}).get("buoyancy_solved", false))
	var r2_ok: bool = bool(room_states.get("RD08_R02", {}).get("wings_solved", false))
	if not r1_ok or not r2_ok:
		return {"ok": false, "reason": "need_rd08_r01_and_r02", "r1_ok": r1_ok, "r2_ok": r2_ok}
	var was_lit: bool = bool(room_states["RD08_R03"].get("abyss_lit", false))
	room_states["RD08_R03"].abyss_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "abyss_lit": true, "already_lit": was_lit}

func move_via_edge(target_room_id: String) -> bool:
	if not rooms_by_id.has(current_room_id):
		return false
	for edge in rooms_by_id[current_room_id].get("edges", []):
		if str(edge.to) == target_room_id:
			var sc := str(edge.get("shortcut_id", ""))
			if sc == "ladder_north" and not (sc in opened_shortcuts):
				# 北侧捷径梯需在 R04 校准压载后开启，或从 R05 下放
				if current_room_id == "RD01_R04":
					return false
				opened_shortcuts.append(sc)
			elif sc != "" and not (sc in opened_shortcuts):
				opened_shortcuts.append(sc)
			SfxScript.play("click")
			return enter_room(target_room_id)
	return false

func solve_r04_ballast() -> Dictionary:
	if not room_states.has("RD01_R04"):
		return {"ok": false}
	_push_room_undo("RD01_R04")
	var st: Dictionary = room_states["RD01_R04"]
	st.weights = [2, 2]
	st.balanced = true
	st.ladder_lowered = true
	if not ("ladder_north" in opened_shortcuts):
		opened_shortcuts.append("ladder_north")
	_sync_3d_props()
	return {"ok": true, "shortcut_unlocked": "ladder_north"}

func align_r05_mirror() -> Dictionary:
	if not room_states.has("RD01_R05"):
		return {"ok": false}
	_push_room_undo("RD01_R05")
	var st: Dictionary = room_states["RD01_R05"]
	st.mirror_angle = 45
	st.aligned = true
	_sync_3d_props()
	return {"ok": true, "mirror_angle": 45}

func activate_r06_core() -> Dictionary:
	var r3_ok: bool = bool(room_states.get("RD01_R03", {}).get("anchor_aligned", false))
	var r5_ok: bool = bool(room_states.get("RD01_R05", {}).get("aligned", false))
	if not r3_ok or not r5_ok:
		return {"ok": false, "reason": "need_r03_and_r05", "r03_ok": r3_ok, "r05_ok": r5_ok}
	var was_lit: bool = bool(room_states["RD01_R06"].get("harmonic_lit", false))
	room_states["RD01_R06"].harmonic_lit = true
	_sync_3d_props()
	SfxScript.play("beacon_ignite")
	if not was_lit:
		anchor_lit.emit(sanctuary_id)
	return {"ok": true, "harmonic_lit": true, "already_lit": was_lit}

func place_proxy_stake(room_id: String = ""):
	proxy_stake_room = current_room_id if room_id == "" else room_id
	SfxScript.play("bookmark")
	_refresh_proxy_reading()

func _refresh_proxy_reading():
	if proxy_stake_room == "RD01_R03":
		proxy_stake_val = int(room_states["RD01_R03"].get("observed_water_level", 0))
		var target_v := int(room_states["RD01_R03"].get("target_water_level", 6))
		proxy_reading_updated.emit("代理桩[3F观测台]：水位 %d / %d" % [proxy_stake_val, target_v], proxy_stake_val)
	elif proxy_stake_room != "":
		proxy_reading_updated.emit("代理桩[%s]：读数 %d" % [proxy_stake_room, proxy_stake_val], proxy_stake_val)

func _set_beacon_lit(mi: MeshInstance3D, lit: bool):
	if mi == null or not is_instance_valid(mi):
		return
	var mat: StandardMaterial3D = mi.mesh.material
	var col: Color = Color("ffce68") if lit else Color("7b8c95")
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.65 if lit else 0.18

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
	_set_beacon_lit(r03_anchor_gem, aligned)
	var unlocked2: bool = bool(room_states.get("RD01_R02", {}).get("unlocked", false))
	for nm in r02_niche_meshes:
		if is_instance_valid(nm):
			var nmat: StandardMaterial3D = nm.mesh.material
			nmat.albedo_color = Color("a4f4ce") if unlocked2 else Color("4f749c")
			nmat.emission = nmat.albedo_color
			nmat.emission_energy_multiplier = 0.85 if unlocked2 else 0.18
	if not rd02_lamp_bulbs.is_empty() and room_states.has("RD02_R02"):
		var lmps: Array = room_states["RD02_R02"].get("lamps", [])
		for idx in mini(rd02_lamp_bulbs.size(), lmps.size()):
			var b_mi: MeshInstance3D = rd02_lamp_bulbs[idx]
			if is_instance_valid(b_mi):
				var on_l: bool = int(lmps[idx]) == 1
				var lmat: StandardMaterial3D = b_mi.mesh.material
				lmat.albedo_color = Color("ffde73") if on_l else Color("54636e")
				lmat.emission_enabled = true
				lmat.emission = lmat.albedo_color
				lmat.emission_energy_multiplier = 1.45 if on_l else 0.1
	if r04_balance_beam != null and is_instance_valid(r04_balance_beam):
		var b4: bool = bool(room_states.get("RD01_R04", {}).get("balanced", false))
		r04_balance_beam.rotation.z = 0.0 if b4 else 0.18
	if r05_mirror_disc != null and is_instance_valid(r05_mirror_disc):
		var a5: bool = bool(room_states.get("RD01_R05", {}).get("aligned", false))
		r05_mirror_disc.rotation.y = deg_to_rad(45.0) if a5 else 0.0
	if rd03_scale_beam != null and is_instance_valid(rd03_scale_beam):
		var t3: bool = bool(room_states.get("RD03_R01", {}).get("ternary_solved", false))
		rd03_scale_beam.rotation.z = 0.0 if t3 else 0.22
	if rd07_glide_vane != null and is_instance_valid(rd07_glide_vane):
		var g7: bool = bool(room_states.get("RD07_R02", {}).get("glide_solved", false))
		var target_y7: float = 2.08 if g7 else 1.38
		for ap in animated_props:
			if ap.node == rd07_glide_vane:
				ap.base_y = target_y7
		rd07_glide_vane.position.y = target_y7
	if rd08_buoyancy_dais != null and is_instance_valid(rd08_buoyancy_dais):
		var b8: bool = bool(room_states.get("RD08_R01", {}).get("buoyancy_solved", false))
		var target_y8: float = 0.80 if b8 else 0.44
		for ap in animated_props:
			if ap.node == rd08_buoyancy_dais:
				ap.base_y = target_y8
		rd08_buoyancy_dais.position.y = target_y8
	if not rd08_wing_fins.is_empty():
		var w8: bool = bool(room_states.get("RD08_R02", {}).get("wings_solved", false))
		for wf in rd08_wing_fins:
			if is_instance_valid(wf):
				var wmat: StandardMaterial3D = wf.mesh.material
				wmat.albedo_color = Color("ffce68") if w8 else Color("62a8ba")
				wmat.emission_enabled = true
				wmat.emission = wmat.albedo_color
				wmat.emission_energy_multiplier = 1.35 if w8 else 0.22
	_set_beacon_lit(r06_core_beacon, bool(room_states.get("RD01_R06", {}).get("harmonic_lit", false)))
	_set_beacon_lit(rd02_bell_core, bool(room_states.get("RD02_R04", {}).get("bell_lit", false)))
	_set_beacon_lit(rd03_prism_core, bool(room_states.get("RD03_R03", {}).get("prism_lit", false)))
	_set_beacon_lit(rd04_anchor_core, bool(room_states.get("RD04_R03", {}).get("anchor_lit", false)))
	_set_beacon_lit(rd05_moss_core, bool(room_states.get("RD05_R03", {}).get("moss_lit", false)))
	_set_beacon_lit(rd06_crystal_core, bool(room_states.get("RD06_R03", {}).get("crystal_lit", false)))
	_set_beacon_lit(rd07_wind_core, bool(room_states.get("RD07_R03", {}).get("wind_lit", false)))
	_set_beacon_lit(rd08_abyss_core, bool(room_states.get("RD08_R03", {}).get("abyss_lit", false)))

func set_r01_valve(valve_idx: int, value: int) -> Dictionary:
	if not room_states.has("RD01_R01") or valve_idx < 0 or valve_idx >= 3:
		return {"ok": false}
	_push_room_undo("RD01_R01")
	var st: Dictionary = room_states["RD01_R01"]
	var valves: Array = st.valves
	valves[valve_idx] = clampi(value, 0, 3)
	var sum_val := int(valves[0]) + int(valves[1]) + int(valves[2])
	st.water_level = sum_val
	var is_aligned: bool = false
	if room_states.has("RD01_R03"):
		var r3: Dictionary = room_states["RD01_R03"]
		r3.observed_water_level = sum_val
		is_aligned = (sum_val == int(r3.target_water_level))
		r3.anchor_aligned = is_aligned
	cross_floor_signal_emitted.emit("upper_water_level_delta", {"source": "RD01_R01", "target": "RD01_R03", "water_level": sum_val})
	_sync_3d_props()
	_refresh_proxy_reading()
	SfxScript.play("chime_ok" if is_aligned else "valve", sum_val)
	return {"ok": true, "valves": valves.duplicate(), "water_level": sum_val, "aligned": is_aligned}

static func evaluate_sonar_plan(niche_count: int, probe_sets: Array, states_per_probe: int = 2) -> Dictionary:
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
		_push_room_undo("RD01_R02")
		room_states["RD01_R02"].probes_binary = probe_sets.duplicate(true)
		if eval.unique_identifiable:
			room_states["RD01_R02"].unlocked = true
			SfxScript.play("chime_ok")
		else:
			SfxScript.play("chime_hint")
	_sync_3d_props()
	return eval

func reset_current_room() -> bool:
	if not rooms_by_id.has(current_room_id):
		return false
	room_undo_stack[current_room_id] = []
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
		"hero_local_pos": [hero_local_pos.x, hero_local_pos.y, hero_local_pos.z],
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
	var spawn_p := Vector3(0.0, 0.0, 3.2)
	if bmk.has("hero_local_pos") and bmk.hero_local_pos is Array and bmk.hero_local_pos.size() == 3:
		spawn_p = Vector3(float(bmk.hero_local_pos[0]), float(bmk.hero_local_pos[1]), float(bmk.hero_local_pos[2]))
	enter_room(rid, spawn_p)
	_sync_3d_props()
	_refresh_proxy_reading()
