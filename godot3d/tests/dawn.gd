extends SceneTree
func _initialize(): call_deferred("run")

func drive(g,correct):
	for i in 600:
		if g.screen!="play": break
		var goal=g.game.choices.find(g.game.answer)
		g.rail.steer(goal if correct else (goal+1)%3)
		g._process(.05)
	assert(g.screen=="result" and (g.game.status=="won")==correct)

func run():
	var g=load("res://main.tscn").instantiate()
	var path="user://dawn-test-%d.json"%OS.get_process_id()
	g.book.save_path=path
	root.add_child(g)
	g.set_process(false)
	g.choose("fox")
	g.enter()
	var land=g.land
	var river=land.terrain.bridge
	assert(not land.can_step(river-Vector3.RIGHT*1.1,river-Vector3.RIGHT*.9))
	assert(land.route(land.spawn,land.sites[3]).is_empty())
	var nuts=g.book.state.nuts
	g.try_rail()
	g.rail.steer(0)
	g.rail.toggle_pause()
	g._process(.05)
	assert(g.rail.distance==0.)
	g.rail.toggle_pause()
	drive(g,false)
	g.try_rail()
	drive(g,true)
	assert(g.book.progress==0 and g.book.state.nuts==nuts and not g.book.state.flags.has("mine_spun"))
	g.explore()
	for i in 13:
		var task=g.book.stage(i)
		if i==12:
			g.begin(task)
			drive(g,true)
			g.explore()
		else:
			g.book.reward(task)
			land.mark_complete(task.flag)
		if i==2:
			assert(land.dawn.crossings.main.visible)
			var route=land.route(land.spawn,land.sites[3])
			assert(river-Vector3.RIGHT*3.42 in route and river+Vector3.RIGHT*3.42 in route)
		if i==5:
			# 契约 23：唤醒云兽后西桥与东桥并行开放，北桥（星湖畔）仍需点亮矿洞后解锁。
			g.fly(3)
			assert(g.screen=="explore")
			assert(land.dawn.unlocked("west") and land.dawn.unlocked("east") and not land.dawn.unlocked("north"))
			g.fly(2)
			assert(g.screen=="soar")
			g.land_flight()
			assert(g.screen=="explore" and land.inside(g.pos)=="east")
			g.fly(1)
			assert(g.screen=="soar")
			for n in 70: g._process(.05)
			assert(g.screen=="explore" and land.inside(g.pos)=="west")
			g.fly(0)
			g.land_flight()
			assert(g.pos==land.spawn)
	assert(g.book.progress==13)
	g.persist()
	g.free()
	g=load("res://main.tscn").instantiate()
	g.book.save_path=path
	root.add_child(g)
	g.set_process(false)
	g.enter()
	assert(g.land.dawn.mine_lights.visible and g.land.dawn.unlocked("north"))
	assert(g.land.dawn.crossings.main.visible and not g.land.dawn.unlocked("south"))
	for suffix in ["",".backup"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("PASS dawn")
	quit()
