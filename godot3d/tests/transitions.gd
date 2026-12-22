extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	for fps in [30,60,120]:
		var g=load("res://main.tscn").instantiate()
		g.book.save_path="user://transitions-%d-%d.json"%[OS.get_process_id(),fps]
		root.add_child(g)
		g.set_process(false)
		g.book.select("fox")
		g.explore()
		var dt=1./fps
		var key=g.land.pickups.keys()[0]
		g.land.pickups[key].position=g.pos+Vector3(.47,.58+g.land.floor_height(g.pos),-1.57)
		for i in fps:
			g.pad.vector=Vector2.UP
			g._process(dt)
		assert(g.book.state.collected.has(key) and g.book.state.nuts==1)
		assert(g.rewards.is_empty() and not key in g.land.pickups)
		var start=g.pos
		var lifted=false
		for i in fps:
			g.pad.vector=Vector2.DOWN
			g._process(dt)
			assert(absf(g.pos.x-start.x)<.28,"急转横滑")
			if g.motion.pivot>.75:
				var left=g.motion.limbs[0].foot.global_position.y
				var right=g.motion.limbs[1].foot.global_position.y
				if absf(left-right)>.055: lifted=true
		assert(lifted and absf(angle_difference(0,g.heading))<.01)
		g.pad.vector=Vector2.ZERO
		for i in fps/2: g._process(dt)
		assert(g.speed==0.)
		var yaw=g.hero.rotation.y
		g.journal()
		g.explore()
		assert(absf(angle_difference(yaw,g.hero.rotation.y))<.01)
		g.pad.vector=Vector2.DOWN
		for i in fps/2: g._process(dt)
		g.jump()
		for i in int(fps*.22): g._process(dt)
		assert(g.altitude>0)
		var launch=g.pos
		g.pad.vector=Vector2.UP
		for i in int(fps*.2): g._process(dt)
		assert(g.pos.z-launch.z>.6,"在空中反向瞬移")
		for i in fps: g._process(dt)
		assert(g.altitude==0. and g.landing==0.)
		for suffix in ["",".backup"]:
			if FileAccess.file_exists(g.book.save_path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(g.book.save_path+suffix))
		g.queue_free()
		await process_frame
	print("PASS transitions 30/60/120")
	quit()
