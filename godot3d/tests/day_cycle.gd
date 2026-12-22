extends SceneTree
func _initialize(): call_deferred("run")

func follow(g,day):
	var land=g.land
	for local in land.residents:
		assert(local.on_shift==day and local.actor.visible)
		var p=local.actor.position
		p.y=0.
		assert(not local.commute.is_empty())
		for stop in local.commute:
			assert(land.clear_line(p,stop))
			for tree in land.tree_bases:
				assert(tree.distance_to(Geometry3D.get_closest_point_to_segment(tree,p,stop))>.75,"%s %s → %s tree %s"%[local.title,p,stop,tree])
			p=stop
	for i in 1100: land.animate_locals(land.spawn,.05)
	for local in land.residents:
		assert(local.commute.is_empty() and local.actor.visible==day)
		if not day: assert(local.actor.position.distance_to(local.ground(local.home))<.01)

func run():
	var g=load("res://main.tscn").instantiate()
	var save="user://day-cycle-%d.json"%OS.get_process_id()
	g.book.save_path=save
	root.add_child(g)
	g.set_process(false)
	g.choose("fox")
	g.enter()
	var clock=g.day_cycle
	g.clock_menu()
	g._process(.05)
	assert(clock.minutes==540.)
	g.set_time(1076.)
	assert(not g.land.mechanic.visible and g.land.apprentice.visible)
	g.book.state.flags.mechcoon_met=true
	g.land.mark_complete("mechcoon_met")
	for i in 42: g._process(.05)
	follow(g,false)
	g.set_time(1260.)
	assert(clock.night==1. and not g.chat_button.visible)
	g.guide()
	for n in 650:
		if g.screen=="intro": break
		g._process(.05)
	assert(g.screen=="intro")
	g.explore()
	g.set_time(1439.99)
	g._process(.05)
	assert(clock.minutes<1. and not clock.working())
	g.set_time(356.)
	for i in 42: g._process(.05)
	follow(g,true)
	g.set_time(1260.)
	g.travel(1)
	assert(clock.night==0. and not clock.village)
	g.travel(0)
	assert(clock.night==1. and not g.land.mechanic.visible)
	g.set_time(600.)
	assert(g.land.mechanic.visible and not g.land.apprentice.visible)
	for suffix in ["",".backup"]:
		if FileAccess.file_exists(save+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(save+suffix))
	print("PASS day cycle")
	quit()
