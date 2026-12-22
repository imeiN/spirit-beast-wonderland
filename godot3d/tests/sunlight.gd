extends SceneTree

# 固定镜头，物体始终不出现在颜色缓冲中，只切换它是否参与投影。
func _initialize():
	call_deferred("run")

func capture(nodes,mode):
	for node in nodes:
		node.cast_shadow=mode
		node.visible=mode!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await process_frame
	RenderingServer.force_draw(false)
	return root.get_texture().get_image()

func compare(nodes,label):
	var with_shadow=await capture(nodes,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	var clear=await capture(nodes,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var pixels=0
	for y in clear.get_height():
		for x in clear.get_width():
			if clear.get_pixel(x,y).get_luminance()-with_shadow.get_pixel(x,y).get_luminance()>.08:
				pixels+=1
	print(label," 影子像素 ",pixels)
	return pixels>clear.get_width()*clear.get_height()*.0008

func run():
	var g=load("res://main.tscn").instantiate()
	g.book.save_path="user://sunlight-%d.json"%OS.get_process_id()
	root.add_child(g)
	g.set_process(false)
	g.book.select("fox")
	g.explore()
	g.ui.hide()
	g._process(.016)
	g.pet.hide()
	g.land.ground_shadow.hide()
	g.land.set_process(false)
	await process_frame
	var parts=g.hero.find_children("*","MeshInstance3D")
	if not await compare(parts,"主角"):
		quit(1)
		return
	g.hero.hide()
	var hut=g.land.terrain.huts[0]
	var center=hut+Vector3.UP*g.land.floor_height(hut)
	g.cam.position=center+Vector3(4,7,11)
	g.cam.look_at(center)
	var houses=[]
	for node in g.land.get_children():
		if node is MeshInstance3D and node.position.distance_to(center)<.1: houses.append(node)
	if houses.is_empty() or not await compare(houses,"木屋"):
		quit(1)
		return
	print("PASS sunlight")
	quit()
