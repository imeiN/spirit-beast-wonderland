extends SceneTree
# 需要实际渲染器。固定同一帧姿势，比较开关树木和灌木前后的角色可见像素。
func _initialize():
	call_deferred("run")

func coverage():
	RenderingServer.force_draw(false)
	var frame=root.get_texture().get_image()
	var count=0
	for x in range(frame.get_width()/3,frame.get_width()*2/3):
		for y in range(0,frame.get_height()):
			var c=frame.get_pixel(x,y)
			if c.r>.92 and c.g<.1 and c.b>.92: count+=1
	return count

func run():
	# 关闭多重采样，避免角色轮廓与树后天空混色影响掩码。
	root.msaa_3d=Viewport.MSAA_DISABLED
	var g=load("res://main.tscn").instantiate()
	g.book.save_path="user://forest-view-%d.json"%OS.get_process_id()
	root.add_child(g)
	g.set_process(false)
	g.book.select("bunny")
	g.selected="bunny"
	g.models()
	var shader=Shader.new()
	shader.code="shader_type spatial; render_mode unshaded,fog_disabled; void fragment(){ALBEDO=vec3(1.,0.,1.);}"
	var marker=ShaderMaterial.new()
	marker.shader=shader
	for part in g.hero.find_children("*","MeshInstance3D"): part.material_override=marker
	g.pet.hide()
	g.ui.hide()
	var total=0
	var worst=0.
	for chapter in 3:
		g.travel(chapter)
		g.pet.hide()
		await process_frame
		var trees=get_nodes_in_group("forest_geometry")
		assert(not trees.is_empty() and g.land.tree_bases.size()>20)
		for i in 8:
			g.yaw=i*TAU/8.
			# 树干与大灌木均已具备实体物理碰撞，仅校验物理可达的树后前景视角 [1.1, 4.0, 6.7]
			for d in [1.1,4.,6.7]:
				var raw_pos=g.land.tree_bases[i%2]-Vector3.BACK.rotated(Vector3.UP,g.yaw)*d
				g.altitude=.71 if (i+chapter)%2==0 else 0.
				if g.land._hits_static_obstacle(raw_pos,g.altitude,g.land.HERO_RADIUS*0.85):
					continue
				g.pos=raw_pos
				g._process(.0)
				await process_frame
				var actual=coverage()
				for inst in trees: inst.visible=false
				var reference=coverage()
				for inst in trees: inst.visible=true
				if reference<100:
					push_error("主角轮廓不可见")
					quit(1)
					return
				var loss=1.-float(actual)/reference
				worst=maxf(worst,loss)
				if loss>.005: print("遮挡 ",chapter," ",i," ",d," ",loss)
				total+=1
				await process_frame
		# 反向防擦除校验：角色站在树干身旁/前方（树不挡相机）时，整棵树必须保持实体渲染、绝不能被擦除！
		g.yaw=0.
		var tb:Vector3=g.land.tree_bases[0]
		g.pos=tb+Vector3(1.15,0.,0.1)
		g.altitude=0.
		g._process(.0)
		await process_frame
		RenderingServer.force_draw(false)
		var img_with=root.get_texture().get_image()
		for inst in trees: inst.visible=false
		await process_frame
		RenderingServer.force_draw(false)
		var img_without=root.get_texture().get_image()
		for inst in trees: inst.visible=true
		var diff_px=0
		for x in range(0,img_with.get_width(),2):
			for y in range(0,img_with.get_height(),2):
				var c1=img_with.get_pixel(x,y)
				var c2=img_without.get_pixel(x,y)
				if absf(c1.r-c2.r)+absf(c1.g-c2.g)+absf(c1.b-c2.b)>.12:
					diff_px+=1
		if diff_px<300:
			push_error("角色身旁的树被错误擦除了！chapter=%d diff_px=%d"%[chapter,diff_px])
			quit(1)
			return
		# 实心树干物理碰撞校验：试图走入树心必须被挡在树皮外侧
		var mv=g.land.resolve_move(tb+Vector3(1.5,0.,0.),tb,0.)
		if not bool(mv.hit) or mv.pos.distance_to(tb)<0.65:
			push_error("树干缺少实心物理碰撞！chapter=%d pos=%s"%[chapter,str(mv.pos)])
			quit(1)
			return
	print("测试视角 ",total," 最大轮廓损失 ",worst)
	if worst<=.005: print("PASS forest visibility")
	quit(0 if worst<=.005 else 1)
