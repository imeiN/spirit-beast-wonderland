extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene=load("res://main.tscn").instantiate()
	scene.book.save_path="user://relief-%d.json"%OS.get_process_id()
	root.add_child(scene)
	scene.set_process(false)
	scene.book.select("fox")
	var bridges=0
	var islands=0
	for chapter in 3:
		scene.travel(chapter)
		var land=scene.land
		var terrain=land.terrain
		var high=0.
		var slope=0.
		for node in land.get_children():
			if not node is MeshInstance3D or node.material_override!=land.meadow: continue
			islands+=1
			var arrays=node.mesh.surface_get_arrays(0)
			var points=arrays[Mesh.ARRAY_VERTEX]
			var indices=arrays[Mesh.ARRAY_INDEX]
			for j in range(0,indices.size(),3):
				var a=points[indices[j]]
				var b=points[indices[j+1]]
				var c=points[indices[j+2]]
				var p=(a+b+c)/3.
				assert(absf(terrain.sample(p)-p.y)<.0001)
				high=maxf(high,p.y)
				slope=maxf(slope,maxf(absf(a.y-b.y),absf(a.y-c.y)))
		print("章节 ",chapter+1," 高点 ",high," 最大相邻高差 ",slope)
		assert(high>1.5 and slope<.44)
		for span in land.world.spans:
			bridges+=1
			var a=land.end(span.a)
			var b=land.end(span.b)
			var previous=land.floor_height(a)
			for k in 100:
				var p=a.lerp(b,(k+1)*.01)
				assert(land.inside(p)!="")
				var h=land.floor_height(p)
				assert(absf(h-previous)<.12,"桥头高差过大 "+span.name+" "+str(h-previous))
				previous=h
		assert(terrain.sample(terrain.bridge)<-.12)
		if chapter==0:
			assert(land.floor_height(terrain.bridge)<0.)
			scene.book.state.flags.bridge_repaired=true
			land.mark_complete("bridge_repaired")
		assert(land.floor_height(terrain.bridge)>.1)
		for p in land.sites: assert(absf(land.floor_height(p)-terrain.sample(p)-.13)<.002)
		for z in range(-47,48,2):
			var p=Vector3(terrain.stream(z),0,z)
			assert(terrain.sample(p)<-.12,str([chapter,p,terrain.sample(p)]))
			assert(terrain.sample(p+Vector3.RIGHT*3.5)>-.09)
			assert(terrain.sample(p-Vector3.RIGHT*3.5)>-.09)
		scene.pos=terrain.bridge+Vector3(-4.1,0,0)
		scene.heading=PI/2
		scene.hero.rotation.y=scene.heading
		scene.pad.vector=Vector2.RIGHT
		for i in 120: scene._process(1./60.)
		assert(scene.pos.x>terrain.bridge.x+3.3)
		scene.pos=Vector3(terrain.stream(14.),0,14.)
		scene._process(1./60.)
		assert(terrain.cooldown>0)
		await process_frame
	assert(bridges==10 and islands==13)
	for suffix in ["",".backup"]:
		if FileAccess.file_exists(scene.book.save_path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.book.save_path+suffix))
	scene.queue_free()
	await process_frame
	print("PASS 13 islands, 10 spans, 3 creeks")
	quit()
