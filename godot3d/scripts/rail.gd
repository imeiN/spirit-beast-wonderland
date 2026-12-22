extends Node3D
# 矿车固定在镜头前方，连续的六米隧道段循环移动；星晶抵达车头时才检查实际车道。
const Arch=preload("res://scripts/architecture.gd")
const LANE=2.38
const LENGTH=6.
const RUN=15.
var host
var cart
var crystal
var buddy
var segments=[]
var tiles=[]
var gauge
var feedback
var material=ShaderMaterial.new()
var lane=1
var elapsed=0.
var track=0.
var distance=0.
var running=false
var paused=false
var pause_button
var flash=0.
var wheels=[]
var riddle=""

static func instance(geometry,at,container):
	var model=MeshInstance3D.new()
	model.mesh=geometry
	model.position=at
	container.add_child(model)
	return model

func tunnel(variant):
	var a=Arch.new(0)
	var rock=[Color("333551"),Color("373254"),Color("394666")][variant]
	a.box(Vector3(0,-.21,-3),11.,.38,6.04,rock)
	a.box(Vector3(0,6.21,-3),11.,.6,6.04,rock)
	for s in [-1,1]:
		a.box(Vector3(s*5.05,2.93,-3),.72,6.21,6.04,rock)
		for i in 5:
			var p=Vector3(s*4.876,1.55+.22*sin(i+variant),-i*1.25-.5)
			a.part("orb",p,Vector3(1.287+.34*cos(i),5.96,2.352),rock.lightened(.054*(i%3)))
		a.box(Vector3(4.052*s,2.38,-.34),.39,5.19,.42,Arch.BARK)
		a.beam(Vector3(s*4.052,3.44,-.34),Vector3(s*2.51,5.1,-.34),.36,.33,Arch.OAK)
		for y in [.33,3.13,4.61]:
			a.box(Vector3(4.052*s,y,-.34),.475,.209,.489,Arch.AMBER)
		a.lamp(Vector3(s*3.78,2.72,-.32),1.5)
		for j in 3:
			var p=Vector3(s*(4.18-j*.24),.37,-2.71+.225*j)
			var c=[Color("50eddd"),Color("b089ff"),Color("64b7ff")][(variant+j)%3]
			a.part("spire",p,Vector3(.464,2.86-j*.71,.56),c,Basis(Vector3.BACK,.31*(j-1)))
	a.box(Vector3(0,5.056,-.34),8.76,.442,.476,Arch.OAK)
	a.box(Vector3(0,4.826,-.34),8.76,.073,.476,Arch.AMBER)
	for i in 3:
		var x=(i-1)*LANE
		for j in 8: a.box(Vector3(x,.033,-.75*j),1.833,.125,.212,Arch.OAK)
		for s in [-1,1]:
			a.box(Vector3(x+s*.6,.151,-3),.136,.166,6.01,Arch.ROCK)
			a.box(Vector3(x+s*.6,.24,-3),.137,.024,6.01,Arch.IVORY)
	return a.finish(material)

static func make_cart(cart,material,wheels):
	var a=Arch.new(0)
	a.box(Vector3(0,.64,0),1.43,.404,1.68,Arch.BARK)
	for i in 3: a.box(Vector3(0,.851+i*.185,0),1.426+i*.054,.172,1.64+i*.045,Arch.PINE if i==1 else Arch.OAK)
	a.box(Vector3(0,1.346,0),1.64,.112,1.851,Arch.AMBER)
	a.box(Vector3(0,1.395,0),1.39,.037,1.603,Arch.BARK)
	for s in [-1,1]: a.box(Vector3(.588*s,.966,.871),.114,.761,.088,Arch.SHALE)
	for s in [-1,1]:
		a.box(Vector3(s*.729,1.481,0),.12,.26,1.792,Arch.OAK)
		a.box(Vector3(s*.729,1.621,0),.135,.066,1.824,Arch.AMBER)
	a.box(Vector3(0,1.497,.834),1.426,.238,.123,Arch.PINE)
	a.face(Vector3(0,.993,.91),.302,.125,Arch.SEA)
	a.star(Vector3(0,.993,.991),.234,Arch.GOLD)
	instance(a.finish(material),Vector3.ZERO,cart)
	var wheel=Arch.new(0)
	wheel.face(Vector3.ZERO,.269,.154,Arch.SHALE)
	wheel.face(Vector3.BACK*.088,.163,.091,Arch.AMBER)
	wheel.box(Vector3.BACK*.146,.26,.064,.03,Arch.BARK)
	var rim=wheel.finish(material)
	for s in [-1,1]:
		for z in [-.63,.63]:
			var part=instance(rim,Vector3(s*.7,.495,z),cart)
			part.rotation.y=s*PI*.5
			wheels.append(part)

func vehicle():
	cart=Node3D.new()
	add_child(cart)
	make_cart(cart,material,wheels)
	var rider=host.hero.duplicate()
	cart.add_child(rider)
	rider.show()
	rider.position=Vector3(-.206,.96,0)
	rider.rotation=Vector3(0,PI,0)
	rider.scale=Vector3.ONE*.52
	for side in ["L","R"]:
		rider.get_node("Chest/Arm"+side).rotation=Vector3(-.64,0,0)
	buddy=preload("res://scripts/creature.gd").make("mechcoon",true)
	cart.add_child(buddy)
	buddy.position=Vector3(.44,1.761,-.06)
	buddy.scale=Vector3.ONE*.326
	buddy.rotation.y=-.49

func setup(scene):
	host=scene
	material.shader=preload("res://scripts/architecture.gdshader")
	host.land.hide()
	host.hero.hide()
	host.pet.hide()
	host.cam.position=Vector3(0,4.56,6.65)
	host.cam.fov=54
	host.cam.look_at(Vector3(0,1.03,-4.7))
	material.set_shader_parameter("focus",host.cam.position)
	material.set_shader_parameter("mist_color",Vector3(.084,.061,.161))
	for i in 3: tiles.append(tunnel(i))
	for i in 9: segments.append(instance(tiles[i%3],Vector3(0,0,(1-i)*LENGTH),self))
	var end=Arch.new(0)
	end.box(Vector3(0,2.61,-39.),12.,8.,.4,Color("211d38"))
	instance(end.finish(material),Vector3.ZERO,self)
	vehicle()
	var jewel=Arch.new(0)
	jewel.part("spire",Vector3.UP*.38,Vector3(1.18,.78,1.18),Color("5cfbe7"))
	jewel.part("spire",Vector3.DOWN*.38,Vector3(1.18,.78,1.18),Color("31b8dd"),Basis(Vector3.RIGHT,PI))
	for j in 12:
		var a=j*TAU/12
		jewel.rod(Vector3(cos(a),sin(a),0)*.932,Vector3(cos(a+PI/6),sin(a+PI/6),0)*.932,.056,Arch.GOLD)
	jewel.star(Vector3.BACK*.62,.35,Arch.IVORY)
	crystal=instance(jewel.finish(material),Vector3.ZERO,self)
	var x=host.w*.5
	host.rect(x-339,29,678,106,host.INK)
	gauge=host.label("",x-330,31,660,54,28,host.GOLD)
	feedback=host.label("",x-330,84,660,40,21,host.PAPER)
	pause_button=host.button("暂停",39,39,132,72,toggle_pause,host.INK,host.PAPER)
	host.button("返回",host.w-171,39,132,72,host.leave_task,host.INK,host.PAPER)
	for i in 3:
		var button=host.button(["←   左轨","中轨","右轨   →"][i],x-385+262*i,host.h-130,246,93,steer.bind(i),host.INK,host.PAPER,28)
		controls.append(button)
	refresh()

var controls=[]
func refresh():
	var task=host.game
	distance=0.
	crystal.position=Vector3((task.choices.find(task.answer)-1)*LANE,1.392,-RUN)
	gauge.text="齿轮矿洞   星晶 %d / 6   爱心 %d   守护 %d"%[task.index,task.hearts,task.shields]
	# 后半程由算式提前预告轨道，星晶进入近景才显形。
	var goal=task.choices.find(task.answer)+1
	var n=task.index+3
	riddle="%d − %d = 几号轨？    左 1   中 2   右 3"%[n,n-goal] if task.index>=3 else ""
	crystal.visible=riddle==""
	feedback.text="点选轨道出发，接住前方的星晶" if not running else task.hint
	flash=.91
	if task.hint=="接到星晶了！": buddy.pulse=1.
	highlight()

func highlight():
	for i in 3:
		controls[i].add_theme_stylebox_override("normal",host.style(host.SEA if i!=lane else Color("af5923"),23,host.GOLD if i==lane else Color.TRANSPARENT,5))

func toggle_pause():
	paused=not paused
	pause_button.text="继续" if paused else "暂停"
	feedback.text="矿车已暂停" if paused else "看准星晶，切换轨道" if running else "点选轨道出发，接住前方的星晶"

func steer(i):
	if paused: return
	lane=clampi(i,0,2)
	running=true
	highlight()

func _unhandled_key_input(event):
	if host.rail!=self or not event.pressed or event.echo: return
	match event.keycode:
		KEY_A,KEY_LEFT: steer(lane-1)
		KEY_D,KEY_RIGHT: steer(lane+1)
		KEY_S,KEY_DOWN: steer(1)
		KEY_SPACE: toggle_pause()

func advance(dt):
	if paused: return
	elapsed+=dt
	buddy.animate(dt)
	crystal.rotation.y=.56*sin(elapsed*3.)
	crystal.position.y=1.49+.145*sin(elapsed*4.)
	if not running: return
	var shift=(lane-1)*LANE-cart.position.x
	cart.position.x=move_toward(cart.position.x,(lane-1)*LANE,dt*10.)
	cart.rotation.z=lerpf(cart.rotation.z,clampf(-shift*.089,-.15,.15),1.-exp(-12.*dt))
	if riddle!="" and distance<RUN*.62:
		feedback.text=riddle
	else: crystal.show()
	var travel=minf(RUN-distance,dt*(4.75+.48*host.game.index)*(.67 if riddle!="" else 1.))
	track=fposmod(track+travel,LENGTH*9.)
	for i in segments.size(): segments[i].position.z=2.*LENGTH-fposmod((1+i)*LENGTH-track,LENGTH*9.)
	for wheel in wheels: wheel.rotate_object_local(Vector3.BACK,signf(wheel.position.x)*travel/.27)
	distance+=travel
	crystal.position.z=distance-RUN
	flash-=dt
	if flash<=0. and crystal.visible: feedback.text="左右键切轨    ·    也可以直接点下方轨道"
	if distance>=RUN-.0001:
		host.pick(clampi(roundi(cart.position.x/LANE)+1,0,2))
