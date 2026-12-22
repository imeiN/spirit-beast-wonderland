extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	g.book.save_path="user://village-%d.json"%OS.get_process_id()
	root.add_child(g)
	g.set_process(false)
	g.book.select("fox")
	var count=0
	for chapter in 3:
		g.travel(chapter)
		var land=g.land
		assert(land.village_doors.size()>=5)
		for nut in g.book.ch.acorns:
			var p=land.point(nut)
			assert(land.clear_line(p,p))
		for door in land.village_doors:
			var back=door+Vector3.FORWARD*7.
			assert(not land.clear_line(back,door))
			var route=land.route(back,door)
			assert(route.size()>1 and route.back()==door)
			for stop in route:
				assert(land.clear_line(back,stop))
				back=stop
			count+=1
		if chapter!=2:
			var blade=land.sails[0]
			var angle=blade.rotation.z
			land._process(.1)
			assert(blade.rotation.z!=angle)
		g.visit_village()
		assert(g.visiting)
		g.guide()
		assert(not g.visiting and g.path.is_empty())
		g.visit_village()
		for frame in 1200:
			g._process(1./60.)
			if not g.visiting: break
		assert(g.enter_house.visible and land.near_door(g.pos))
		var at=g.pos
		g.enter_house.pressed.emit()
		assert(g.screen=="house")
		g.explore()
		assert(g.pos==at)
		g.guide()
		assert(not g.path.is_empty() or g.screen!="explore")
	for suffix in ["",".backup"]:
		var f=g.book.save_path+suffix
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("PASS 木屋绕行与进出 ",count)
	quit()
