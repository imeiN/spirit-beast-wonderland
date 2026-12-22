extends SceneTree
const Book=preload("res://scripts/book.gd")
const Task=preload("res://scripts/challenge.gd")
const Land=preload("res://scripts/land.gd")
func solve(game):
	var n=0
	while game.status=="play" and n<100:
		n+=1
		game.tick(2.1 if game.mode=="memory" else 0)
		if game.mode=="grove":
			preload("res://tests/water_solver.gd").fill(game.grove)
			game.irrigate()
		elif game.mode=="memory":
			var key=0
			for i in game.cards.size():
				if i in game.matched: continue
				if key==0:
					key=game.cards[i][1]
					game.pick(i)
				elif game.cards[i][1]==key:
					game.pick(i)
					break
		elif game.mode=="battle" and game.skill=="": game.pick(n%3)
		else:
			assert(game.answer in game.choices)
			game.pick(game.choices.find(game.answer))
	assert(game.status=="won",game.spec.name)

func _initialize():
	var book=Book.new()
	book.save_path="user://_test-%s.json"%OS.get_process_id()
	book.select("fox")
	var land=Land.new()
	var count=0
	for i in 3:
		book.state.chapter=i
		land.world=book.ch.world
		var prev=Vector3(-12,0,-21)
		for j in 22:
			var task=book.stage(j)
			var p=land.point(task)
			assert(land.inside(p)!="",task.name)
			for stop in land.route(prev,p):
				for k in 101:
					assert(land.inside(prev.lerp(stop,k*.01))!="",task.name+" route")
				prev=stop
			solve(Task.new(book,task))
			assert(not book.reward(task).is_empty())
			assert(book.reward(task).is_empty())
			assert(book.progress==j+1)
			count+=1
		for side in book.ch.dungeons:
			solve(Task.new(book,side))
			assert(not book.reward(side).is_empty())
			count+=1
		print(book.ch.name," 通关 ",count)
	assert(book.save())
	var loaded=Book.new()
	loaded.save_path=book.save_path
	loaded.restore()
	assert(loaded.progress==22 and loaded.state.flags.size()==81)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(book.save_path))
	land.free()
	print("PASS 66+15")
	quit()
