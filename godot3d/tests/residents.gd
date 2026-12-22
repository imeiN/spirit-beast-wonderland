extends SceneTree

func _initialize(): call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	var save="user://villagers-%d.json"%OS.get_process_id()
	g.book.save_path=save
	root.add_child(g)
	g.set_process(false)
	g.choose("fox")
	g.enter()
	var land=g.land
	assert(land.residents.size()==4 and land.apprentice.visible and not land.mechanic.visible)
	var builder=land.residents[0]
	var technician=land.residents[1]
	var before=builder.words()
	g.visit_village()
	for n in 600:
		g._process(.05)
		if not g.visiting: break
	assert(g.enter_house.visible and g.chat_button.visible)
	g.chat_button.pressed.emit()
	assert(g.screen=="talk" and g.speaker.actor.species=="deer")
	g.redraw()
	assert(g.screen=="talk" and g.book.progress==0)
	g.explore()
	for i in 13:
		if i==2 or i==12:
			g.pos=land.sites[i]+Vector3.BACK*2.
			g.refresh_hud()
			g.talk()
			assert(g.screen=="talk" and g.speaker.flag==g.book.stage(i).flag)
			for child in g.ui.get_children():
				if child is Button and child.text=="一起帮忙": child.pressed.emit()
			assert(g.screen=="intro")
			g.explore()
		var task=g.book.stage(i)
		g.book.reward(task)
		land.mark_complete(task.flag)
		if i==10: assert(not land.apprentice.visible and land.mechanic.visible)
	assert(before!=builder.words() and technician.done())
	for villager in land.residents:
		var away=villager.origin+Vector3.BACK*7.
		var moved=false
		var used=false
		for n in 440:
			villager.tick(away,1./30.)
			var at=villager.actor.position
			var base=Vector3(at.x,0,at.z)
			assert(land.clear_line(base,base) and absf(land.floor_height(base)+.009-at.y)<.002)
			if absf(villager.feet[0].position.z-villager.feet[1].position.z)>.1: moved=true
			if villager.tool.visible: used=true
		assert(moved and villager.cycles>0)
		assert(used==(villager!=builder))
		var p=villager.actor.position
		villager.tick(Vector3(p.x,0,p.z+1.),.05)
		assert(villager.greeting>0. and villager.actor.position==p)
		villager.tick(away+Vector3.BACK*50.,.05)
		assert(villager.actor.position==p)
	g.travel(1)
	assert(g.land.residents.is_empty() and not g.chat_button.visible)
	for suffix in ["",".backup"]:
		if FileAccess.file_exists(save+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(save+suffix))
	print("PASS residents")
	quit()
