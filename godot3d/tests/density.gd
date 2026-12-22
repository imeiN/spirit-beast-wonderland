extends SceneTree
const Solver=preload("res://tests/water_solver.gd")
const Task=preload("res://scripts/challenge.gd")
const Book=preload("res://scripts/book.gd")
func _initialize(): call_deferred("run")
func run():
	var book=Book.new()
	var quizzes=0
	var sizes={}
	for chapter in 3:
		book.state.chapter=chapter
		for i in 22:
			var task=book.stage(i)
			if task.motif!="quiz": continue
			var q=Task.new(book,task)
			var count=q.questions.size()
			sizes[count]=true
			assert(count>=4 and count<=7 and q.seconds==0.)
			assert(q.questions[-2].part==1 and q.questions[-1].part==2)
			var subjects={}
			for item in q.questions:
				assert(book.ch.topics.has(item.topicId))
				subjects[item.subject]=true
			assert(subjects.size()>=2)
			var original=q.questions[0]
			q.pick((q.choices.find(q.answer)+1)%q.choices.size())
			q.pick(q.choices.find(q.answer))
			assert(original.id in book.state.mistakes and q.questions.size()==count+1)
			assert(q.questions.back().subject==original.subject and q.questions.back().id!=original.id)
			for j in count: q.pick(q.choices.find(q.answer))
			assert(q.status=="won" and q.first_pass==count)
			quizzes+=1
	assert(quizzes==36)
	var timer=book.ch.dungeons.filter(func(d):return d.motif=="quiz")[0].duplicate(true)
	timer.tier=2
	var timed=Task.new(book,timer)
	while timed.index<timed.rounds.size()-1: timed.pick(timed.choices.find(timed.answer))
	timed.tick(120.)
	assert(timed.status=="play" and timed.index==timed.rounds.size()-1)
	timed.tick(120.)
	timed.tick(120.)
	assert(timed.status=="lost")
	book.state.chapter=0
	for j in 32:
		var game=Task.new(book,book.stage(1))
		var p=game.grove
		assert(not game.irrigate() and game.index==0)
		for step in 8:
			Solver.fill(p)
			if step==6:
				assert(not game.irrigate() and not p.first_plan.is_empty())
				assert(not game.irrigate() and p.stage==6)
				Solver.fill(p)
			assert(game.irrigate() and game.index==step+1)
		assert(game.status=="won" and p.clean==6 and p.mistakes==2)
	var g=load("res://main.tscn").instantiate()
	var save="user://density-%d.json"%OS.get_process_id()
	g.book.save_path=save
	root.add_child(g)
	g.set_process(false)
	g.choose("fox")
	g.enter()
	g.try_grove()
	var state=g.book.state.duplicate(true)
	for i in 9:
		Solver.fill(g.game.grove)
		g.grove.submit()
		for j in 16: g._process(.05)
	assert(g.screen=="result" and state==g.book.state)
	g.explore()
	g.begin(g.book.stage(1))
	g.grove.change(0,1)
	g.grove.submit()
	g.leave_task()
	assert(g.book.progress==0 and g.grove==null and g.land.ground_shadow.visible)
	for suffix in ["",".backup"]:
		if FileAccess.file_exists(save+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(save+suffix))
	print("PASS density ",quizzes," sets ",sizes)
	quit()
