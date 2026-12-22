extends Node3D
# 独立于存档的视觉实例。只更新伙伴、近景角色和界面里的预览。
var species:String
var eyes
var left
var right
var crest
var time=0.
var pulse=0.
var near=false
var bounds:AABB

static func make(kind:String,companion=false):
	var actor=new()
	actor.species=kind
	var rig=load("res://data/"+("pet_" if companion else "npc_")+kind+".scn").instantiate()
	actor.add_child(rig)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/porcelain.gdshader")
	var box=AABB()
	for part in rig.get_children():
		part.material_override=mat
		part.visibility_range_end=48
		var extent=part.get_aabb()
		extent.position+=part.position
		box=box.merge(extent)
	actor.bounds=box
	actor.eyes=rig.get_node("Eyes")
	actor.left=rig.get_node("Left")
	actor.right=rig.get_node("Right")
	actor.crest=rig.get_node("Crest")
	return actor

func animate(dt,energy=0.):
	time+=dt
	pulse=maxf(0.,pulse-dt)
	var wave=sin(pulse*PI)
	var flap=.11*sin(time*3.2)+wave*.32
	match species:
		"firefly","lark","sunbird": flap=.39*sin(time*(15.+energy*6.))
		"whale","dolphin","lanternfish": flap=.27*sin(time*3.3)
		"sprout","cloud": flap=.19*sin(time*4.6)+wave*.27
		"crab","octopus": flap=.23*sin(time*3.7)+wave*.38
	left.rotation.z=-flap
	right.rotation.z=flap+.45*wave
	crest.rotation.z=sin(time*2.9)*(.27 if species in ["beaver","mechcoon"] else .073)
	if species in ["whale","dolphin","lanternfish"]: crest.rotation.x=.32*sin(time*3.4)
	eyes.scale.y=.07+.93*smoothstep(0.,.106,absf(fmod(time,3.86)-3.1))
	get_child(0).scale.y=1.+.015*sin(time*2.8)+.045*wave
	get_child(0).rotation.x=-.09*wave
