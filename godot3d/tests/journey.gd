extends SceneTree
func _initialize():
	call_deferred("run")

func land_on(scene,choice):
	var board=scene.expedition
	if board.mode=="path":
		var pair=[]
		for i in 3:
			for j in 3:
				if i!=j and board.compute(board.terrain_values[i],board.terrain_values[j])==board.request: pair=[i,j]
		for k in pair:
			board.step_on(k)
			for tick in 11: scene._process(.05)
		assert(board.total==board.request)
	if board.mode=="number":
		var value=int(scene.game.answer.get_slice(" ",0))
		for tens in int(value/10): board.adjust(10)
		for ones in value%10: board.adjust(1)
		board.confirm()
	else:
		board.choose(choice)
		for tick in 11:
			if not board.lock or scene.screen!="play": break
			scene._process(.05)

func arrive(scene):
	scene.guide()
	for t in 1800:
		if scene.screen!="explore" or scene.encounters.active: break
		scene.walk(.05)
	var e=scene.encounters
	for t in 360:
		if scene.screen!="explore": break
		assert(e.active,"未触发 "+str(e.index))
		match e.kind:
			"d": e.trigger.pressed.emit()
			"j":
				if t==0: e.trigger.pressed.emit()
			"h": e.trigger.button_down.emit()
			"b":
				if e.marker.position.x>=165 and e.marker.position.x<=259: e.trigger.pressed.emit()
			"t": e.dots[e.pattern[e.count]].pressed.emit()
			"f":
				var target=e.sparks.filter(func(s):return s.visible).front().position
				var dir=Vector3(target.x-scene.pos.x,0,target.z-scene.pos.z).rotated(Vector3.UP,-scene.yaw)
				scene.pad.vector=Vector2(dir.x,dir.z).limit_length()
		if scene.screen=="explore": scene.walk(.05)
	assert(scene.screen in ["intro","play"],str([e.kind,e.index,scene.pos]))
	if scene.screen=="intro": scene.begin(scene.book.stage(scene.book.progress))

func solve(root3d):
	var g=root3d.game
	var attempts=0
	while g.status=="play" and attempts<100:
		attempts+=1
		while g.delay>0: root3d._process(.05)
		if g.mode=="grove":
			preload("res://tests/water_solver.gd").fill(g.grove)
			root3d.grove.submit()
			for frame in 14: root3d._process(.06)
		elif g.mode=="memory":
			for i in g.cards.size():
				if i in g.matched or i==g.first: continue
				if g.first<0 or g.cards[g.first][1]==g.cards[i][1]:
					land_on(root3d,i)
					break
		elif g.mode=="battle" and g.skill=="": land_on(root3d,attempts%3)
		elif root3d.expedition: land_on(root3d,g.choices.find(g.answer))
		else: root3d.pick(g.choices.find(g.answer))
	assert(root3d.screen=="result" and g.status=="won",g.spec.name)

func run():
	var scene=load("res://main.tscn").instantiate()
	scene.book.save_path="user://test-levels-%d.json"%OS.get_process_id()
	root.add_child(scene)
	scene.set_process(false)
	for id in ["fox","panda","bunny"]:
		scene.choose(id)
		scene.enter()
		scene.pets()
		scene.explore()
	scene.jump()
	scene.walk(.02)
	assert(scene.compression>0 and scene.altitude==0)
	for k in 6: scene.walk(.02)
	assert(scene.altitude>0)
	for i in 3:
		scene.travel(i)
		scene.journal()
		scene.explore()
		for j in 22:
			arrive(scene)
			solve(scene)
			assert(scene.book.progress==j+1)
			scene.explore()
			await process_frame
		scene.side()
		for d in scene.book.ch.dungeons:
			var task=d.duplicate(true)
			task.tier=4
			scene.begin(task)
			solve(scene)
			await process_frame
		scene.chapters()
		print("完成 ",scene.book.ch.name)
	scene.house()
	var nuts=scene.book.state.nuts
	scene.select_item("bookshelf")
	scene.place_item(Vector3(-1.5,0,.9))
	assert(scene.book.state.nuts==nuts)
	scene.place_item(Vector3.ZERO)
	assert(scene.book.state.nuts==nuts-25)
	scene.select_item("bookshelf")
	scene.place_item(Vector3(2,0,1))
	assert(scene.book.state.nuts==nuts-25)
	scene.explore()
	var path=scene.book.save_path
	var copy=preload("res://scripts/book.gd").new()
	copy.save_path=path
	copy.restore()
	assert(copy.state.furniture.bookshelf[0]==2)
	assert(copy.state.flags.size()==81 and copy.state.pets.size()==5)
	for suffix in ["",".backup"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	scene.queue_free()
	await process_frame
	print("PASS journey")
	quit()
