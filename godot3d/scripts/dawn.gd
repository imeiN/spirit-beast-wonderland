extends Node3D

# 晨曦群岛的通行与地标由 DAG 规则与世界标志推导（契约 23），解除东桥硬锁实现东西线并行。
const Arch=preload("res://scripts/architecture.gd")
const Dag=preload("res://scripts/core/dag_evaluator.gd")
const CLUES={"west":"唤醒云兽，让金乌驱散西桥与东桥迷雾","east":"唤醒云兽驱散迷雾，或完成花谷星尘问答，开启东桥","north":"点亮矿洞，启动北桥","south":"启动观星台，开启南桥"}
const CHANGE={
	"altar_lit":"石坛点亮了，晨曦森林重新开花",
	"bridge_repaired":"木桥已修好，可以过河了",
	"boss_defeated":"金乌驱散迷雾，西桥、东桥与飞行已开启",
	"trial_west_quiz":"花谷星尘已汇集",
	"mechcoon_met":"小狸猫会帮你驾驶矿车",
	"mine_spun":"矿洞亮起来了，北桥已开启",
	"star_gazed":"星光照亮南桥，可以前往牧坡了"
}
var land
var book_ref
var flags={}
var crossings={}
var obstructions={}
var hints={}
var gardens={}
var mine_wheel
var mine_lights
var fog=1.
var morning=0.
var alert=""
var alert_time=0.

func assemble(map,book,river,spans):
	land=map
	book_ref=book
	flags=book.state.flags
	crossings=spans
	crossings.main=river
	make_seal("main",land.terrain.bridge,Vector3.RIGHT)
	for span in land.world.spans:
		var a=land.end(span.a)
		var b=land.end(span.b)
		make_seal(span.island,a,(b-a).normalized())
	gardens.trial_main_memory=flowers("trial_main_memory")
	gardens.altar_lit=flowers("altar_lit")
	gardens.boss_defeated=flowers("boss_defeated")
	mine()
	fog=0. if flags.has("boss_defeated") else 1.
	morning=1. if flags.has("altar_lit") else 0.
	for id in crossings: sync_bridge(id)
	for flag in gardens: gardens[flag].visible=flags.has(flag)
	mine_lights.visible=flags.has("mine_spun")
	var source=land.milestones.boss_defeated
	for mat in [land.meadow,land.trees_material]:
		mat.set_shader_parameter("mist_center",Vector2(source.x,source.z))
		mat.set_shader_parameter("dawn_isles",true)
	update_light()

func unlocked(id):
	var rule=Dag.DAWN_BRIDGE_RULES.get(id,{"flag":"__unknown__"})
	var ctx=book_ref.dag_context() if book_ref else {"world_flags":flags}
	return Dag.eval(rule,ctx)

func unlock_snapshot()->Dictionary:
	var ctx=book_ref.dag_context() if book_ref else {"world_flags":flags}
	var snap:Dictionary={}
	for id in Dag.DAWN_BRIDGE_RULES:
		snap[id]=Dag.eval(Dag.DAWN_BRIDGE_RULES[id],ctx)
	return snap

func sync_bridge(id):
	crossings[id].visible=unlocked(id)
	obstructions[id].visible=not unlocked(id)

func changed(flag):
	if CHANGE.has(flag):
		alert=CHANGE[flag]
		alert_time=6.
	for id in crossings:
		sync_bridge(id)
	if gardens.has(flag): gardens[flag].show()
	if flag=="mine_spun": mine_lights.show()

func update_light():
	for mat in [land.meadow,land.trees_material]:
		mat.set_shader_parameter("mist",fog)
		mat.set_shader_parameter("daybreak",morning)

func _process(dt):
	alert_time=maxf(0.,alert_time-dt)
	if mine_lights.visible: mine_wheel.rotate_z(-dt*.86)
	if (fog>0. and flags.has("boss_defeated")) or (morning<1. and flags.has("altar_lit")):
		if flags.has("boss_defeated"): fog=move_toward(fog,0.,dt*.44)
		if flags.has("altar_lit"): morning=move_toward(morning,1.,dt*.57)
		update_light()

func message(p):
	if alert_time>0.: return alert
	for id in hints:
		if not unlocked(id) and p.distance_to(hints[id])<8.:
			return "找河狸修好木桥后再过河" if id=="main" else CLUES[id]
	return ""

func allows_point(p:Vector3,unlocked_cache:Dictionary={})->bool:
	var main_ok:bool=bool(unlocked_cache["main"]) if unlocked_cache.has("main") else unlocked("main")
	if p.x>land.terrain.stream(p.z)-.96 and not main_ok:
		return false
	for span in land.world.spans:
		var a=land.end(span.a)
		if p.distance_squared_to(a)>=7.0225: continue
		var v=(land.end(span.b)-a).normalized()
		var span_ok:bool=bool(unlocked_cache[span.island]) if unlocked_cache.has(span.island) else unlocked(span.island)
		if (p-a).dot(v)>-.25 and not span_ok:
			return false
	return true

func allows(p):
	if p.x>land.terrain.stream(p.z)-.96 and not unlocked("main"):
		alert="先帮河狸修桥，才能到达对岸"
		alert_time=2.
		return false
	for span in land.world.spans:
		var a=land.end(span.a)
		if p.distance_squared_to(a)>=7.0225: continue
		var v=(land.end(span.b)-a).normalized()
		if (p-a).dot(v)>-.25 and not unlocked(span.island):
			alert=CLUES[span.island]
			alert_time=2.
			return false
	return true

func mesh_of(art,at):
	var model=MeshInstance3D.new()
	model.mesh=art.finish(land.architecture)
	model.position=at
	model.visibility_range_end=89
	add_child(model)
	return model

func make_seal(id,at,direction):
	var art=Arch.new(0)
	for s in [-1,1]:
		var post=Vector3(s*1.08,0,0)
		art.rod(post-Vector3.UP*.22,post+Vector3.UP*1.43,.21,Arch.BARK)
		art.lamp(post+Vector3.UP*1.55,.81)
		for y in [.23,1.19]: art.drum(post+Vector3.UP*y,.134,.081,Arch.AMBER)
		art.beam(Vector3(-1.1,.72+s*.392,0),Vector3(1.1,.72-s*.392,0),.173,.153,Arch.OAK)
	art.face(Vector3(0,.73,-.12),.393,.142,Arch.BARK)
	art.face(Vector3(0,.73,-.2),.315,.067,Arch.ROSE)
	art.box(Vector3(0,.73,-.25),.439,.103,.046,Arch.IVORY)
	if id=="main":
		for z in [.53,.96,1.39,4.51,4.94,5.37,5.8]:
			art.box(Vector3(0,.044,z-.53),2.46,.155,.392,Arch.PINE)
		at-=direction*2.73
	hints[id]=at
	var stop=mesh_of(art,at)
	stop.rotation.y=atan2(direction.x,direction.z)
	obstructions[id]=stop

func flowers(flag):
	var art=Arch.new(0)
	var center=land.milestones[flag]
	for i in 65:
		var a=i*2.4
		var v=Vector3(cos(a),0,sin(a))*(2.48+fmod(i*.84,3.17))
		v.y=land.terrain.sample(center+v)-center.y
		var p=v+Vector3.UP*(.21+.21*absf(sin(i)))
		art.rod(v-Vector3.UP*.035,p,.029,Arch.SEA)
		for j in 5:
			art.gem(p+Vector3(.081*cos(j*TAU/5),.047*sin(j*TAU/5),.073*sin(j*TAU/5)),.114,[Arch.IVORY,Color("ff8292"),Arch.AMBER][i%3])
		art.gem(p+Vector3.UP*.046,.084,Arch.GOLD)
	return mesh_of(art,center)

func mine():
	var at=land.milestones.mine_spun
	var art=Arch.new(0)
	var lights=Arch.new(0)
	for s in [-1,1]:
		for j in 5:
			var b=Vector3(s*(2.18+.421*j),.12,-1.83-.15*j)
			art.part("spire",b,Vector3(2.24,5.51-j*.67,2.54),Arch.SHALE if j%2 else Arch.ROCK)
			lights.part("spire",b+Vector3(0,.78,1.),Vector3(.54,1.86,.54),Arch.JADE)
		art.box(Vector3(s*1.49,1.39,-1.58),.39,3.44,.48,Arch.OAK)
		lights.lamp(Vector3(s*1.49,2.32,-1.22),1.34)
		art.box(Vector3(s*.49,.163,.91),.093,.088,4.73,Arch.SHALE)
	for i in 9: art.box(Vector3(0,.119,i*.53-1.23),1.48,.058,.216,Arch.BARK)
	art.box(Vector3(0,1.46,-1.96),3.,3.,.24,Color("282137"))
	art.box(Vector3(0,3.,-1.57),3.96,.424,.62,Arch.OAK)
	# 矿洞两侧岩柱、支撑木柱与后方洞壁注册实心碰撞体，保持中央矿车轨道开放通行
	land.add_solid_box(at+Vector3(-2.85,0.,-2.15),1.45,0.95,4.5,"mine_rock")
	land.add_solid_box(at+Vector3(2.85,0.,-2.15),1.45,0.95,4.5,"mine_rock")
	land.add_solid_box(at+Vector3(0.,0.,-2.02),1.55,0.22,3.2,"mine_wall")
	for s in [-1,1]:
		land.add_solid_cylinder(at+Vector3(s*1.49,0.,-1.58),0.24,3.4,"mine_post")
	mesh_of(art,at)
	mine_lights=mesh_of(lights,at)
	var wheel=Arch.new(0)
	wheel.face(Vector3.ZERO,.63,.177,Arch.AMBER)
	wheel.face(Vector3.BACK*.104,.44,.096,Arch.BARK)
	for i in 10:
		var rot=Basis(Vector3.BACK,TAU*i/10.)
		wheel.box(rot.y*.659,.184,.226,.161,Arch.AMBER,rot)
	wheel.star(Vector3.BACK*.197,.345,Arch.GOLD)
	mine_wheel=mesh_of(wheel,at+Vector3(0,3.04,-1.116))
