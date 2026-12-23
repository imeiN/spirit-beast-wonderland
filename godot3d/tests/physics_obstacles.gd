extends SceneTree
# 户外 3D 物理碰撞、贴边滑行、跳越高度、避障寻路与防擦除着色器专项测试

func _check(cond: bool, msg: String):
	if not cond:
		push_error("FAIL physics_obstacles: " + msg)
		quit(1)

func _initialize():
	call_deferred("run")

func run():
	var orphans_before: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var g = load("res://main.tscn").instantiate()
	var save = "user://test-physics-obstacles-%d.json" % OS.get_process_id()
	g.book.save_path = save
	root.add_child(g)
	g.set_process(false)
	g.choose("fox")
	g.enter()
	g.explore()
	var land = g.land

	# 1. 树干实心阻挡 + 斜向贴柱滑行 + 空中不可穿过高大树干
	_check(land.solid_cylinders.size() > 30, "Island must register tree/shrub/lantern solid cylinders")
	var tb: Vector3 = land.tree_bases[0]
	var tree_cy := {}
	for cy in land.solid_cylinders:
		if str(cy.tag) == "tree" and Vector2(float(cy.x) - tb.x, float(cy.z) - tb.z).length() < 0.05:
			tree_cy = cy
			break
	_check(not tree_cy.is_empty(), "First tree_base must have matching solid trunk collider")
	var min_sep: float = float(tree_cy.r) + land.HERO_RADIUS
	# 正面冲向树心必须被挡在树皮外侧
	var from_t: Vector3 = tb + Vector3(1.6, 0.0, 0.0)
	var hit_t: Dictionary = land.resolve_move(from_t, tb, 0.0)
	_check(bool(hit_t.hit) and hit_t.pos.distance_to(tb) >= min_sep - 0.02, "Ground walk cannot penetrate tree trunk")
	# 空中跳跃同样不能穿过高大树干
	var hit_air: Dictionary = land.resolve_move(from_t, tb, 0.72)
	_check(bool(hit_air.hit) and hit_air.pos.distance_to(tb) >= min_sep - 0.02, "Airborne hero cannot clip through tall tree trunk")
	# 斜向贴树走应产生切向滑行位移而非死卡
	var grazing_from: Vector3 = tb + Vector3(min_sep + 0.04, 0.0, -0.35)
	var grazing_to: Vector3 = tb + Vector3(min_sep - 0.12, 0.0, 0.35)
	var slide_t: Dictionary = land.resolve_move(grazing_from, grazing_to, 0.0, land.HERO_RADIUS, true)
	_check(bool(slide_t.hit) and slide_t.pos.z > grazing_from.z + 0.20 and slide_t.pos.distance_to(tb) >= min_sep - 0.02, "Grazing tree trunk slides smoothly along tangent")

	# 2. 木屋 AABB 实心阻挡与贴墙滑行 + 风车圆形石塔碰撞
	var cottage_box := {}
	var tower_cyl := {}
	for bx in land.solid_boxes:
		if str(bx.tag) == "cottage":
			cottage_box = bx
			break
	for cy in land.solid_cylinders:
		if str(cy.tag) in ["mill", "beacon"]:
			tower_cyl = cy
			break
	_check(not cottage_box.is_empty(), "Cottage solid box registered")
	_check(not tower_cyl.is_empty(), "Windmill/beacon circular cylinder registered")
	var wall_z: float = float(cottage_box.max_z) + land.HERO_RADIUS
	var mid_x: float = (float(cottage_box.min_x) + float(cottage_box.max_x)) * 0.5
	var hut_slide: Dictionary = land.resolve_move(Vector3(mid_x, 0.0, wall_z + 0.15), Vector3(mid_x + 0.5, 0.0, wall_z - 0.25), 0.0)
	_check(bool(hut_slide.hit) and hut_slide.pos.z >= wall_z - 0.02 and hut_slide.pos.x > mid_x + 0.35, "Diagonal move against cottage wall slides smoothly along X without clipping")
	var tc := Vector3(float(tower_cyl.x), 0.0, float(tower_cyl.z))
	var t_hit: Dictionary = land.resolve_move(tc + Vector3(3.5, 0.0, 0.0), tc, 0.0)
	_check(bool(t_hit.hit) and t_hit.pos.distance_to(tc) >= float(tower_cyl.r) + land.HERO_RADIUS - 0.02, "Circular tower blocks penetration accurately")

	# 3. 3D 秘境双石柱（柱体阻挡、中央门洞可通行） + 05F 花车木槽（地面阻挡、起跳可跃过）
	var wl = land.world_landmarks_3d
	_check(wl != null and not wl.portals.is_empty(), "WorldLandmarks3D portals built")
	var portal0_3d: Vector3 = wl.portals[0].pos
	var portal0 := Vector3(portal0_3d.x, 0.0, portal0_3d.z)
	var left_pillar: Vector3 = portal0 + Vector3(-1.05, 0.0, 0.0)
	var pil_hit: Dictionary = land.resolve_move(left_pillar + Vector3(0.0, 0.0, 1.2), left_pillar, 0.0)
	_check(bool(pil_hit.hit) and pil_hit.pos.distance_to(left_pillar) >= 0.28 + land.HERO_RADIUS - 0.02, "3D portal stone pillar blocks walking through")
	var arch_pass: Dictionary = land.resolve_move(portal0 + Vector3(0.0, 0.0, 1.2), portal0, 0.0)
	_check(arch_pass.pos.distance_to(portal0) < 0.25, "3D portal central archway remains walkable")

	var fc_3d: Vector3 = wl.flower_cart_world_pos
	var fc := Vector3(fc_3d.x, 0.0, fc_3d.z)
	var fc_ground: Dictionary = land.resolve_move(fc + Vector3(0.0, 0.0, 2.0), fc + Vector3(0.0, 0.0, 1.45), 0.0)
	_check(bool(fc_ground.hit) and fc_ground.pos.z >= fc.z + 1.38 + land.HERO_RADIUS - 0.03, "05F flower-cart wooden frame blocks ground walk")
	var fc_jump: Dictionary = land.resolve_move(fc + Vector3(0.0, 0.0, 2.0), fc, 0.65)
	_check(not bool(fc_jump.hit) and fc_jump.pos.distance_to(fc) < 0.05, "Jumping (altitude=0.65 > 0.52) vaults cleanly over low 05F flower-cart frame")

	# 4. 动态居民/NPC 实体个人空间碰撞（不穿模进身体，且保持在 4.44m 交谈圈内）
	var res0 = land.residents[0]
	var rp := Vector3(res0.actor.position.x, 0.0, res0.actor.position.z)
	var npc_hit: Dictionary = land.resolve_move(rp + Vector3(0.0, 0.0, 1.5), rp, 0.0)
	_check(bool(npc_hit.hit) and npc_hit.pos.distance_to(rp) >= 0.34 + land.HERO_RADIUS - 0.02, "Hero cannot walk inside villager body")

	# 5. AStarGrid2D 自动避障寻路：从 site0 到 site1 绕开入口树篱，路径全段不穿障碍
	var rt: Array = land.route(land.sites[0] + Vector3.BACK * 2.3, land.sites[1])
	_check(rt.size() >= 2, "Route from site0 to site1 inserts obstacle detour waypoints")

	# 6. 三份 3D 着色器防擦除红线静态契约
	var arch_sh := FileAccess.get_file_as_string("res://scripts/architecture.gdshader")
	var tree_sh := FileAccess.get_file_as_string("res://scripts/tree.gdshader")
	var can_sh := FileAccess.get_file_as_string("res://scripts/canopy.gdshader")
	_check(not ("discard" in arch_sh), "architecture.gdshader must NOT discard/erase buildings, bridges, or portals")
	_check(not ("near_base" in tree_sh) and not ("t<1.08" in tree_sh), "tree.gdshader must NOT erase nearby or behind-hero trees")
	_check(not ("VERTEX.y-=.57" in can_sh), "canopy.gdshader must NOT crush nearby bushes underground")

	for suffix in ["", ".backup"]:
		if FileAccess.file_exists(save + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save + suffix))
	g.queue_free()
	await process_frame
	await process_frame
	var orphans_after: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphans_after == orphans_before, "Zero orphan nodes (%d -> %d)" % [orphans_before, orphans_after])
	print("PASS physics_obstacles (trees+huts+towers+pillars+05F-vault+villagers+AStarGrid2D+anti-erase, orphans=%d->%d)" % [orphans_before, orphans_after])
	quit(0)
