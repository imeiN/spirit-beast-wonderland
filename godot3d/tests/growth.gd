extends SceneTree
const Book=preload("res://scripts/book.gd")
func _initialize(): call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	var path="user://progression-%d.json"%OS.get_process_id()
	var b=g.book
	b.save_path=path
	b.select("fox")
	var legacy=b.state.duplicate(true)
	legacy.erase("talents")
	legacy.xp=180
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	root.add_child(g)
	g.set_process(false)
	assert(b.level()==5 and b.points()==5)
	g.level_button.pressed.emit()
	for i in 4: g.distribute(i,1)
	g.distribute(1,1)
	g.distribute(1,1)
	assert(b.points()==0 and b.state.talents==[1,2,1,1])
	assert(not b.adjust(0,1) and not b.adjust(-1,-1))
	g.distribute(1,-1)
	assert(b.points()==1)
	var load_again=Book.new()
	load_again.save_path=path
	load_again.restore()
	assert(load_again.state.talents==[1,1,1,1] and load_again.points()==1)
	g.choose("bunny")
	g.enter()
	assert(b.state.talents==[1,1,1,1])
	var xp=b.state.xp
	var key=g.land.pickups.keys()[0]
	g.land.pickups[key].position=g.pos+Vector3(0,g.land.floor_height(g.pos)+.3,1.61)
	g._process(.01)
	assert(b.state.xp==xp+1 and g.encounters.side_id==0)
	g.encounters.offer.pressed.emit()
	assert(g.screen=="play" and g.expedition and g.game.shields==1)
	var board=g.expedition
	board.choose(0)
	assert(not board.lock)
	board.assist()
	assert(g.game.insight==0)
	g.leave_task()
	g.begin(b.stage(0))
	g.pick(1)
	assert(g.game.shields==0 and g.game.hearts==3)
	g.leave_task()
	g.begin(b.stage(1))
	g.grove.predict()
	assert(g.game.insight==0)
	g.leave_task()
	g.begin(b.stage(7))
	while not g.game.questions[g.game.index].has("part"):
		g.pick(g.game.choices.find(g.game.answer))
	g.expedition.confirm()
	assert(g.game.shields==0 and g.game.hearts==3 and g.game.recorded)
	g.leave_task()
	assert(b.progress==0)
	for chapter in 3:
		for i in 5:
			g.travel(chapter)
			var e=g.encounters
			match i:
				0: e.discover(0)
				1:
					g.pos=g.land.village_doors[0]
					e.tick(.05,false,false)
				2:
					for j in 3: e.tick(.05,false,true)
				3:
					g.pos=g.land.terrain.bridge
					e.tick(.05,false,false)
				4:
					g.distance=.2
					for j in 202: e.tick(.05,true,false)
			assert(e.side_id==i and g.screen=="explore")
			e.accept_offer()
			assert(g.screen=="play" and g.game.spec.id==b.ch.dungeons[i].id)
			g.leave_task()
			await process_frame
	assert(b.progress==0)
	g.travel(0)
	g.journal()
	g.replay_stage()
	assert(g.screen=="journal")
	b.state.flags.altar_lit=true
	g.step_info(0)
	g.replay_button.pressed.emit()
	var previous=b.state.duplicate(true)
	assert(g.game.spec.replay)
	while g.screen=="play": g.pick(g.game.choices.find(g.game.answer))
	assert(g.screen=="result" and g.award.is_empty() and b.state==previous)
	g.leave_task()
	assert(g.screen=="journal")
	b.state.talents=[-1,9,1,2]
	assert(b.save())
	load_again.restore()
	assert(load_again.state.talents==[0,0,0,0] and load_again.state.xp==xp+1)
	for suffix in ["",".backup"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("PASS growth, respec, legacy save, 15 encounters")
	quit()
