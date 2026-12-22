extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	g.book.save_path="user://field-%d.json"%OS.get_process_id()
	root.add_child(g)
	g.set_process(false)
	g.book.select("fox")
	g.explore()
	g.pets("mechcoon")
	g.equip("mechcoon")
	assert(g.book.state.pet=="firefly")
	for id in g.book.data.catalogs.SPIRIT_CATALOG:
		g.pets(id)
		assert(g.portrait.species==id)
		g._process(.055)
		assert(g.portrait.right.rotation.z!=0.)
	g.explore()
	g.begin(g.book.stage(0))
	var f=g.field
	f.press(f.slots[1])
	f.release(f.socket)
	assert(g.game.index==0 and g.game.hearts==2)
	g.leave_task()
	assert(g.book.progress==0 and g.field==null and g.hero.visible)
	var total=0
	for chapter in 3:
		g.travel(chapter)
		for i in 22:
			var spec=g.book.stage(i)
			if not spec.motif in ["classify","complete","bridge","tune","constellation"]: continue
			g.begin(spec)
			f=g.field
			var rounds=g.game.rounds.size()
			for j in rounds:
				var health=g.game.hearts
				f.assist()
				assert(g.game.index==j and g.game.hearts==health and f.hint!="")
				var at=f.slots[g.game.choices.find(g.game.answer)]
				if f.stars and j>0: f.move_to(at)
				elif f.stars: f.press(at)
				elif f.chimes:
					f.press(at)
					f.release(at)
				elif j%2==0:
					f.press(at)
					f.move_to(f.socket)
					f.release(f.socket)
				else:
					f.press(at)
					f.release(at)
					f.press(f.socket)
					f.release(f.socket)
				assert(g.game.index==j+1, str([spec.name,j]))
			assert(g.game.status=="won" and f.complete)
			assert(g.land.badges.has(spec.flag))
			var nuts=g.book.state.nuts
			g.pick(0)
			assert(g.book.state.nuts==nuts)
			g.leave_task()
			total+=1
			await process_frame
		var count=g.land.badges.size()
		g.travel(chapter)
		assert(g.land.badges.size()==count)
	for suffix in ["",".backup"]:
		var path=g.book.save_path+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS field ",total)
	quit()
