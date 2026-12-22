extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene=load("res://main.tscn").instantiate()
	scene.book.save_path="user://motion-check-%d"%OS.get_process_id()
	root.add_child(scene)
	scene.set_process(false)
	for id in ["fox","panda","bunny"]:
		scene.book.select(id)
		scene.selected=id
		for hat in scene.book.data.catalogs.HAT_CATALOG:
			scene.models(hat)
			scene.explore()
			scene.pos=scene.START
			var dt=1./60.
			var m=scene.motion
			assert(absf(m.hip_height-.94)<.001 and absf(m.leg_length-.78)<.001)
			assert(m.smile.get_parent()==m.head and m.mantle.get_parent()==m.chest)
			var mantle_peak=0.
			var blink=false
			for i in 240:
				scene.pad.vector=Vector2(0,-.31 if i<90 else (-1. if i<211 else 0.))
				if i==150: scene.jump()
				scene._process(dt)
				mantle_peak=maxf(mantle_peak,m.mantle.rotation.x)
				blink=blink or m.eyes.scale.y<.1
				var contact=false
				for leg in scene.motion.limbs:
					assert(absf(leg.arm.global_position.distance_to(leg.elbow.global_position)-.345*.92)<.001)
					assert(absf(leg.elbow.global_position.distance_to(leg.hand.global_position)-.295*.92)<.001)
					var ankle=leg.foot.global_position
					var knee=leg.knee.global_position
					var hip=leg.hip.global_position
					assert(absf(hip.distance_to(knee)-.395*.92)<.001)
					assert(absf(ankle.distance_to(knee)-.385*.92)<.001)
					assert(leg.knee.rotation.x>=0 and leg.knee.rotation.x<2.36, str([i,leg.knee.rotation.x,leg.targets,leg.hip.position]))
					var sole=leg.foot.to_global(Vector3(0,-.159,.049))
					var gap=sole.y-scene.land.floor_height(Vector3(sole.x,0,sole.z))
					assert(gap>-.022,"鞋底穿地 %f 步 %d"%[gap,i])
					if gap<.025: contact=true
				if i in range(20,89) or i in range(113,149):
					for j in 2:
						var anchor=scene.motion.planted[j]
						if anchor!=null:
							var drift=scene.motion.limbs[j].foot.global_position-anchor
							assert(Vector2(drift.x,drift.z).length()<.003,"支撑脚滑动 "+str(drift))
				if i<90 or i>227: assert(contact, "慢走或站立时悬空")
				if i==174: assert(scene.altitude>.6)
			assert(scene.altitude==0 and scene.speed==0)
			assert(blink and m.eyes.scale.y>.99 and mantle_peak>.4)
			var rest=m.smile.scale.y
			m.time=2.2
			m.pose(dt,0.,0.,0.,0.,true,scene.land.floor_height)
			assert(m.smile.scale.y>rest+.3 and m.limbs[1].hand.global_position.y>m.chest.global_position.y)
			await process_frame
	print("PASS motion 12 models")
	scene.queue_free()
	await process_frame
	quit()
