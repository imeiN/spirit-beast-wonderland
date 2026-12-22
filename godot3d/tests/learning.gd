extends SceneTree
const Book=preload("res://scripts/book.gd")
func _initialize():
	call_deferred("run")

func run():
	var scene=load("res://main.tscn").instantiate()
	var book=scene.book
	book.save_path="user://learn-%s.json"%OS.get_process_id()
	book.select("panda")
	book.state.nuts=20
	book.state.flags.altar_lit=true
	var legacy=book.state.duplicate(true)
	for key in ["mastery","mistakes","hat","hats"]: legacy.erase(key)
	var f=FileAccess.open(book.save_path,FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	root.add_child(scene)
	scene.set_process(false)
	assert(book.progress==1 and book.state.hat=="none")
	scene.outfit("wizard_hat")
	assert(not book.wear("wizard_hat"))
	scene.leave_outfit()
	assert(book.state.hat=="none" and book.state.nuts==20)
	scene.outfit("straw_hat")
	scene.wear()
	assert(book.state.nuts==0 and book.wear("none") and book.wear("straw_hat"))
	for i in 3:
		book.state.chapter=i
		scene.study()
		for topic in book.ch.topics:
			scene.practice(topic)
			var game=scene.game
			var q=game.questions[0]
			assert(q.topicId==topic)
			var answer=game.choices.find(game.answer)
			scene.pick((answer+1)%game.choices.size())
			scene.pick(answer)
			assert(scene.screen=="result" and q.id in book.state.mistakes)
			var copy=Book.new()
			copy.save_path=book.save_path
			copy.restore()
			assert(copy.state.mastery[topic].attempts==1 and copy.state.mastery[topic].correct==0)
			assert(copy.state.hat=="straw_hat" and q.id in copy.state.mistakes)
			scene.leave_task()
			scene.review([q])
			scene.pick(scene.game.choices.find(scene.game.answer))
			assert(not q.id in book.state.mistakes and book.stars(topic)==1)
			assert(book.state.flags.size()==1 and book.state.nuts==0)
			await process_frame
	assert(book.state.mastery.size()==50)
	for suffix in ["",".backup"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(book.save_path+suffix))
	scene.queue_free()
	await process_frame
	print("PASS 50 topics, retries, legacy save, wardrobe")
	quit()
