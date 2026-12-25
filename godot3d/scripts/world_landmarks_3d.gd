extends Node3D
class_name WorldLandmarks3D
# 第三阶段方向 C：3D 大世界实体化融合节点（挂于 land 下，进入室内秘境时随 land 自动隐藏，零阴影干扰、零额外光影预算）。
# 1. RD01–RD08 八座 3D 实体秘境入口传送门（按章节分布，走近即弹触屏进入提示）
# 2. I01–I06 六只 3D 巡游野生灵兽（实时响应主角接近速度：快跑温和退至第二线索点，慢走或等待则靠近）
# 3. 05F 草甸实体 5×5 风推花车木槽地标
# 4. 动态城镇地标：随 CX01–CX12 / X06 夜市街道设施 / 01B 门框身高木尺在 3D 场景实体显现

const WildScript = preload("res://scripts/core/wild_tracking_engine.gd")

const PORTAL_SPECS := [
	{"id": "RD01", "name": "潮汐星锚秘境", "chapter": 0, "pos": Vector3(-22.0, 0.0, -2.0), "color": Color("69c8db")},
	{"id": "RD02", "name": "季风风钟古塔", "chapter": 0, "pos": Vector3(17.5, 0.0, 4.0), "color": Color("f3be62")},
	{"id": "RD08", "name": "深海盐晶残垣", "chapter": 0, "pos": Vector3(-5.0, 0.0, 21.0), "color": Color("72e0d4")},
	{"id": "RD05", "name": "雾林回音迷径", "chapter": 1, "pos": Vector3(-18.0, 0.0, -5.0), "color": Color("82d49a")},
	{"id": "RD06", "name": "晶簇磁极暗窟", "chapter": 1, "pos": Vector3(17.5, 0.0, 7.0), "color": Color("b892f0")},
	{"id": "RD07", "name": "云端逆风巢穴", "chapter": 1, "pos": Vector3(0.0, 0.0, 20.0), "color": Color("9ad4fa")},
	{"id": "RD03", "name": "镜海折光棱镜塔", "chapter": 2, "pos": Vector3(-19.0, 0.0, -4.0), "color": Color("ffcf70")},
	{"id": "RD04", "name": "冰晶棋盘地宫", "chapter": 2, "pos": Vector3(17.0, 0.0, 6.0), "color": Color("8be6f8")}
]

const FLOWER_CART_POS := Vector3(-14.5, 0.0, -14.0)

var land_ref = null
var chapter_idx: int = 0
var portals: Array = []          # [{id, name, pos, node, crystal}]
var wild_actors: Array = []      # [{id, name, pos, home_pos, retreat_pos, node, retreated, phase}]
var flower_cart_node: Node3D = null
var flower_cart_world_pos: Vector3 = Vector3.ZERO
var dynamic_root: Node3D = null
var elapsed: float = 0.0
var reduced_motion: bool = false

func build_for_chapter(land, book, chap: int):
	land_ref = land
	chapter_idx = chap
	_clear_all()
	if land_ref != null and land_ref.has_method("clear_landmark_colliders"):
		land_ref.clear_landmark_colliders()

	# 1. 本章实体 3D 秘境入口门（逐个注册柱体碰撞，确保后续地标选点绝不重叠）
	for spec in PORTAL_SPECS:
		if int(spec.chapter) != chap:
			continue
		var p: Vector3 = _pick_clear_spot(spec.pos)
		var pnode: Dictionary = _build_portal_mesh(p, spec.color)
		portals.append({
			"id": str(spec.id),
			"name": str(spec.name),
			"pos": p,
			"node": pnode.root,
			"crystal": pnode.crystal
		})
		_register_portal_colliders(p)

	# 2. 本章 3D 巡游野生灵兽（03C I01–I06）
	for v in WildScript.WILD_VISITORS:
		if int(v.chapter) != chap:
			continue
		var home_p: Vector3 = _pick_clear_spot(v.spot)
		var retreat_p: Vector3 = _pick_clear_spot(v.retreat_spot)
		var actor_node: Node3D = _build_wild_visitor_mesh(home_p, v.color, v.accent)
		wild_actors.append({
			"id": str(v.id),
			"name": "%s · %s" % [str(v.species), str(v.name)],
			"pos": home_p,
			"home_pos": home_p,
			"retreat_pos": retreat_p,
			"node": actor_node,
			"retreated": false,
			"phase": float(wild_actors.size()) * 1.4
		})

	# 3. 第 0 章晨曦草甸实体 05F 风推花车木槽（05F 契约：木槽中间可步行，仅 3 块挡木与花车本体实心阻挡）
	if chap == 0:
		flower_cart_world_pos = _pick_clear_spot(FLOWER_CART_POS)
		flower_cart_node = _build_flower_cart_track_mesh(flower_cart_world_pos)
		_register_flower_cart_colliders()

	# 4. 动态成就城镇地标（CX01-CX12 / X06 设施 / 01B 门框木尺）
	dynamic_root = Node3D.new()
	dynamic_root.name = "DynamicTownLandmarks"
	add_child(dynamic_root)
	refresh_dynamic_landmarks(book)

func _register_portal_colliders(pos_p: Vector3):
	if land_ref == null or not land_ref.has_method("add_landmark_cylinder"):
		return
	land_ref.add_landmark_cylinder(pos_p + Vector3(-1.05, 0.0, 0.0), 0.28, 2.8, "portal_pillar")
	land_ref.add_landmark_cylinder(pos_p + Vector3(1.05, 0.0, 0.0), 0.28, 2.8, "portal_pillar")

func _register_flower_cart_colliders():
	if flower_cart_node == null or land_ref == null or not land_ref.has_method("add_landmark_cylinder"):
		return
	# 05F 木槽底座高仅 0.12m、中间允许角色步入，仅 3 块挡木 (h=0.42m) 与花车本体 (h=0.65m) 具备实心碰撞
	for off in [Vector3(-0.65, 0.0, 0.25), Vector3(0.55, 0.0, -0.45), Vector3(0.80, 0.0, 0.55)]:
		land_ref.add_landmark_cylinder(flower_cart_world_pos + off, 0.22, 0.42, "flower_cart_stopper")
	land_ref.add_landmark_cylinder(flower_cart_world_pos + Vector3(-0.75, 0.0, 0.78), 0.30, 0.65, "flower_cart")

func _register_static_landmark_colliders():
	if land_ref == null or not land_ref.has_method("clear_landmark_colliders"):
		return
	land_ref.clear_landmark_colliders()
	for p in portals:
		_register_portal_colliders(p.pos)
	_register_flower_cart_colliders()

func _clear_all():
	for c in get_children():
		remove_child(c)
		c.queue_free()
	portals.clear()
	wild_actors.clear()
	flower_cart_node = null
	dynamic_root = null

func _pick_clear_spot(preferred: Vector3) -> Vector3:
	if land_ref == null:
		return preferred
	var best: Vector3 = preferred
	for ring in [0.0, 2.5, 5.0, 7.5, 10.0]:
		for k in 12:
			var ang: float = float(k) * TAU / 12.0
			var cand: Vector3 = preferred + Vector3(cos(ang) * ring, 0.0, sin(ang) * ring)
			if land_ref.inside(cand) == "":
				continue
			if land_ref.river_bank(cand, 2.0):
				continue
			if cand.distance_to(land_ref.spawn) < 5.5:
				continue
			var blocked: bool = false
			for hut in land_ref.terrain.huts:
				if cand.distance_to(hut) < 6.5:
					blocked = true
					break
			if blocked:
				continue
			for site in land_ref.sites:
				if cand.distance_to(site) < 4.5:
					blocked = true
					break
			if blocked:
				continue
			if land_ref.has_method("hits_static_obstacle") and land_ref.hits_static_obstacle(cand, 0.0, 1.85):
				continue
			best = cand
			best.y = land_ref.floor_height(best)
			return best
	best.y = land_ref.floor_height(best)
	return best

func _make_mesh_part(parent: Node3D, mesh: Mesh, pos: Vector3, scale_v: Vector3, col: Color, emissive: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45 if emissive else 0.78
	if emissive:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.85
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _build_portal_mesh(world_pos: Vector3, tint: Color) -> Dictionary:
	var root := Node3D.new()
	root.position = world_pos
	add_child(root)

	var box := BoxMesh.new()
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 10
	var sph := SphereMesh.new()
	sph.radial_segments = 10
	sph.rings = 6

	# 石台底座 + 双石柱 + 拱梁
	_make_mesh_part(root, cyl, Vector3(0, 0.14, 0), Vector3(2.1, 0.28, 2.1), Color("d5ceb9"))
	_make_mesh_part(root, box, Vector3(-1.05, 1.35, 0), Vector3(0.42, 2.35, 0.42), Color("6b7c85"))
	_make_mesh_part(root, box, Vector3(1.05, 1.35, 0), Vector3(0.42, 2.35, 0.42), Color("6b7c85"))
	_make_mesh_part(root, box, Vector3(0, 2.65, 0), Vector3(2.8, 0.36, 0.56), Color("4f646e"))
	# 顶部星晶（旋转发光体）
	var crystal := _make_mesh_part(root, sph, Vector3(0, 1.65, 0), Vector3(0.46, 0.68, 0.46), tint, true)
	return {"root": root, "crystal": crystal}

func _build_wild_visitor_mesh(world_pos: Vector3, body_col: Color, accent_col: Color) -> Node3D:
	var root := Node3D.new()
	root.position = world_pos
	add_child(root)

	var sph := SphereMesh.new()
	sph.radial_segments = 10
	sph.rings = 6
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 10

	# 地面柔和线索环（保留痕迹用）
	_make_mesh_part(root, cyl, Vector3(0, 0.04, 0), Vector3(1.15, 0.04, 1.15), accent_col, true)
	# 灵兽小身躯 + 头部 + 双耳 + 尾巴
	_make_mesh_part(root, sph, Vector3(0, 0.48, 0), Vector3(0.58, 0.46, 0.72), body_col)
	_make_mesh_part(root, sph, Vector3(0, 0.78, 0.34), Vector3(0.38, 0.34, 0.38), accent_col)
	_make_mesh_part(root, sph, Vector3(-0.14, 1.02, 0.32), Vector3(0.11, 0.22, 0.11), body_col)
	_make_mesh_part(root, sph, Vector3(0.14, 1.02, 0.32), Vector3(0.11, 0.22, 0.11), body_col)
	_make_mesh_part(root, sph, Vector3(0, 0.54, -0.45), Vector3(0.24, 0.24, 0.38), accent_col)
	return root

func _build_flower_cart_track_mesh(world_pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = world_pos
	add_child(root)

	var box := BoxMesh.new()
	var sph := SphereMesh.new()
	sph.radial_segments = 8
	sph.rings = 5

	# 5×5 草甸微缩木槽外框 + 3 块挡木 + 推车花篮
	_make_mesh_part(root, box, Vector3(0, 0.06, 0), Vector3(2.8, 0.1, 2.8), Color("b88b58"))
	_make_mesh_part(root, box, Vector3(0, 0.12, 0), Vector3(2.45, 0.05, 2.45), Color("e9dfc3"))
	_make_mesh_part(root, box, Vector3(-0.65, 0.25, 0.25), Vector3(0.34, 0.28, 0.34), Color("7a5330"))
	_make_mesh_part(root, box, Vector3(0.55, 0.25, -0.45), Vector3(0.34, 0.28, 0.34), Color("7a5330"))
	_make_mesh_part(root, box, Vector3(0.8, 0.25, 0.55), Vector3(0.34, 0.28, 0.34), Color("7a5330"))
	# 木花车
	_make_mesh_part(root, box, Vector3(-0.75, 0.32, 0.78), Vector3(0.48, 0.28, 0.42), Color("d96b52"))
	_make_mesh_part(root, sph, Vector3(-0.75, 0.55, 0.78), Vector3(0.32, 0.22, 0.32), Color("ffd166"), true)
	return root

func refresh_dynamic_landmarks(book):
	if dynamic_root == null or book == null or land_ref == null:
		return
	for c in dynamic_root.get_children():
		dynamic_root.remove_child(c)
		c.queue_free()
	_register_static_landmark_colliders()

	var p: Dictionary = book.profile()
	var adv: Dictionary = p.get("adventure", {})
	var lw: Dictionary = p.get("living_world", {})
	var box := BoxMesh.new()
	var cyl := CylinderMesh.new()
	cyl.radial_segments = 10
	var sph := SphereMesh.new()
	sph.radial_segments = 8
	sph.rings = 5

	# 1. 01B 门框身高木尺标志（第 0 章草甸旁：水位蓝线 + 小木叶身高刻度分列）
	if chapter_idx == 0:
		var ruler_p: Vector3 = _pick_clear_spot(Vector3(-19.0, 0.0, -16.5))
		var post := Node3D.new()
		post.position = ruler_p
		dynamic_root.add_child(post)
		land_ref.add_landmark_cylinder(ruler_p, 0.22, 2.1, "height_ruler")
		_make_mesh_part(post, box, Vector3(0, 1.05, 0), Vector3(0.24, 2.1, 0.14), Color("8d5c36"))
		# 固定水位蓝线
		_make_mesh_part(post, box, Vector3(0, 0.65, 0.08), Vector3(0.28, 0.07, 0.04), Color("4ea8de"), true)
		# 随体态生长的小木叶身高刻痕
		var body_st: String = str(p.get("body_stage", "child"))
		var leaf_y: float = 1.05 if body_st == "child" else (1.35 if body_st == "preteen" else 1.68)
		_make_mesh_part(post, sph, Vector3(0.16, leaf_y, 0.06), Vector3(0.18, 0.12, 0.12), Color("7ad99c"), true)

	# 2. X06 借风夜市已装公共街道设施（雨棚柜 / 公共路灯）
	var installed_facs: Array = lw.get("night_market", {}).get("installed_facilities", [])
	if chapter_idx == 0 and not installed_facs.is_empty():
		var fac_base: Vector3 = _pick_clear_spot(Vector3(7.5, 0.0, -16.5))
		var fac_node := Node3D.new()
		fac_node.position = fac_base
		dynamic_root.add_child(fac_node)
		land_ref.add_landmark_box(fac_base, 0.78, 0.48, 1.8, "night_market_stall")
		land_ref.add_landmark_cylinder(fac_base + Vector3(1.4, 0.0, 0.0), 0.18, 2.4, "night_market_lamp")
		# 木制雨棚柜 + 暖光街灯
		_make_mesh_part(fac_node, box, Vector3(0, 0.75, 0), Vector3(1.5, 1.4, 0.9), Color("99663c"))
		_make_mesh_part(fac_node, box, Vector3(0, 1.62, 0), Vector3(1.9, 0.22, 1.3), Color("1e6f72"))
		_make_mesh_part(fac_node, cyl, Vector3(1.4, 1.1, 0), Vector3(0.16, 2.2, 0.16), Color("5a4636"))
		_make_mesh_part(fac_node, sph, Vector3(1.4, 2.28, 0), Vector3(0.36, 0.36, 0.36), Color("ffd86b"), true)

	# 3. CX01–CX12 已完成双职融合纪念碑（至多展示 4 座微缩工艺台）
	var badges: Array = adv.get("badges", [])
	var cx_done: int = 0
	for b in badges:
		if str(b).begins_with("CX"):
			cx_done += 1
	if cx_done > 0:
		var plaza: Vector3 = _pick_clear_spot(Vector3(11.0, 0.0, -14.0))
		var count: int = mini(cx_done, 4)
		for i in count:
			var offset := Vector3(float(i) * 1.4, 0.0, float(i % 2) * 0.9)
			var spot: Vector3 = plaza + offset
			spot.y = land_ref.floor_height(spot)
			var mon := Node3D.new()
			mon.position = spot
			dynamic_root.add_child(mon)
			land_ref.add_landmark_cylinder(spot, 0.36, 1.3, "cx_bench")
			_make_mesh_part(mon, cyl, Vector3(0, 0.55, 0), Vector3(0.62, 1.1, 0.62), Color("d4c7a9"))
			_make_mesh_part(mon, sph, Vector3(0, 1.32, 0), Vector3(0.38, 0.38, 0.38), Color("ffce68"), true)

func tick(hero_pos: Vector3, hero_speed: float, dt: float, book):
	elapsed += dt
	var r_motion: bool = reduced_motion
	if book != null:
		r_motion = bool(book.accessibility().get("reduced_motion", false))

	# 1. 秘境星晶轻柔浮转（减少动效模式下静置）
	for p in portals:
		var cry: MeshInstance3D = p.crystal
		if cry != null and is_instance_valid(cry):
			if r_motion:
				cry.position.y = 1.65
			else:
				cry.position.y = 1.65 + sin(elapsed * 2.2) * 0.14
				cry.rotation.y += dt * 0.9

	# 2. 巡游野生灵兽呼吸起伏与潜行距离响应（03C）
	var wait_mode: bool = false
	if book != null:
		wait_mode = bool(WildScript.ensure_tracking_state(book).get("wait_calmly_mode", false))

	for w in wild_actors:
		var node: Node3D = w.node
		if node == null or not is_instance_valid(node):
			continue
		var cur_p: Vector3 = w.pos
		var flat_dist: float = Vector2(hero_pos.x - cur_p.x, hero_pos.z - cur_p.z).length()
		var target_p: Vector3 = w.home_pos
		if book != null:
			var vrec: Dictionary = WildScript.ensure_visitor_record(book, str(w.id))
			if not bool(vrec.get("acquainted", false)) and not wait_mode and flat_dist < 7.5 and hero_speed > 4.2:
				w.retreated = true
				vrec["retreated_to_clue_2"] = true
			elif wait_mode or flat_dist > 11.0 or bool(vrec.get("acquainted", false)):
				w.retreated = false
				vrec["retreated_to_clue_2"] = false
		if bool(w.retreated):
			target_p = w.retreat_pos

		var move_rate: float = 1.0 if r_motion else minf(1.0, dt * 3.0)
		var next_p: Vector3 = cur_p.lerp(target_p, move_rate)
		if land_ref != null:
			if cur_p.distance_squared_to(next_p) > 0.0004 and land_ref.has_method("resolve_move"):
				var wmv: Dictionary = land_ref.resolve_move(cur_p, next_p, 0.0, 0.34, true, false, false)
				next_p = wmv.pos
			next_p.y = land_ref.floor_height(next_p)
		w.pos = next_p
		var bob: float = 0.0 if r_motion else (sin(elapsed * 2.8 + float(w.phase)) * 0.06)
		node.position = next_p + Vector3.UP * bob
		if flat_dist < 10.0:
			var look_dx: float = hero_pos.x - next_p.x
			var look_dz: float = hero_pos.z - next_p.z
			node.rotation.y = lerp_angle(node.rotation.y, atan2(look_dx, look_dz), minf(1.0, dt * 4.0))

# 返回主角周围 4.0m 内最近的实体交互目标（秘境传送门 / 野生灵兽 / 05F 草甸花车木槽）
func find_nearby_interactable(hero_pos: Vector3, radius: float = 4.0) -> Dictionary:
	var best := {}
	var best_d2: float = radius * radius

	for p in portals:
		var pos_p: Vector3 = p.pos
		var d2: float = Vector2(hero_pos.x - pos_p.x, hero_pos.z - pos_p.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = {"kind": "portal", "id": str(p.id), "label": "进入 3D 秘境 · %s (%s)" % [str(p.name), str(p.id)]}

	for w in wild_actors:
		var pos_w: Vector3 = w.pos
		var d2: float = Vector2(hero_pos.x - pos_w.x, hero_pos.z - pos_w.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			var tag: String = "（已退至第二线索点）" if bool(w.retreated) else ""
			best = {"kind": "wild", "id": str(w.id), "label": "寻踪观察 · %s%s" % [str(w.name), tag]}

	if flower_cart_node != null:
		var d2: float = Vector2(hero_pos.x - flower_cart_world_pos.x, hero_pos.z - flower_cart_world_pos.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = {"kind": "flower_cart", "id": "LC01", "label": "05F 风推花车草甸木槽"}

	return best
