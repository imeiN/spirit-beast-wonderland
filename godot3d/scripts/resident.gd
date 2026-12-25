extends RefCounted
# 路径和道具都在各自的工作区内。只有剧情标记需要写入存档。
const Arch=preload("res://scripts/architecture.gd")
var land
var flags
var actor
var title
var flag
var stops=[]
var goal=0
var rest=0.
var stride=0.
var pace=0.
var load_amount=0.
var gesture=0.
var greeted=false
var greeting=0.
var tool
var supply
var drops=[]
var feet=[]
var origin
var shadow
var cycles=0
var carried=false
var on_shift=true
var commute=[]
var home=Vector3.INF

func model(art,parent,at):
	var mesh=MeshInstance3D.new()
	mesh.mesh=art.finish(land.architecture)
	mesh.visibility_range_end=36.
	parent.add_child(mesh)
	mesh.position=at
	return mesh

func ground(p):
	return p+Vector3.UP*(land.floor_height(p)+.009)

func _init(map,completed,npc,task,name_text,base):
	land=map
	flags=completed
	actor=npc
	title=name_text
	flag=task
	origin=base
	var rig=actor.get_child(0)
	feet=[rig.get_node("FootL"),rig.get_node("FootR")]
	shadow=MeshInstance3D.new()
	shadow.mesh=land.mesh("shade")
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.scale=Vector3(.85,1,.66)
	actor.add_child(shadow)
	shadow.position.y=.03
	var prop=Arch.new(0)
	match actor.species:
		"beaver":
			stops=[base+Vector3(-.88,0,.39),base+Vector3(.85,0,-.21)]
			for j in 2:
				var at=Vector3(0,.12*j,0)
				prop.box(at,1.88,.115,.32,Arch.PINE if j else Arch.OAK)
				for s in [-1,1]: prop.box(at+Vector3.RIGHT*s*.69,.081,.122,.326,Arch.AMBER)
			var stack=Arch.new(0)
			for j in 4: stack.box(Vector3(0,.06+.11*j,0),1.28,.105,.31,Arch.OAK if j%2 else Arch.PINE)
			var stack_pos=stops[0]+Vector3.BACK*.64
			supply=model(stack,land,ground(stack_pos))
			land.add_solid_box(stack_pos,0.64,0.20,0.52,"beaver_supply")
		"mechcoon":
			stops=[base+Vector3(-1.15,0,-.12),base+Vector3(-1.15,0,.94)]
			var cart=Node3D.new()
			land.add_child(cart)
			var cart_pos=base+Vector3.BACK*.41
			cart.position=ground(cart_pos)
			cart.scale=Vector3.ONE*.79
			preload("res://scripts/rail.gd").make_cart(cart,land.architecture,[])
			land.add_solid_cylinder(cart_pos,0.52,1.05,"mine_cart")
			prop.box(Vector3(0,.15,0),.119,.67,.116,Arch.ROCK)
			prop.box(Vector3(0,-.07,0),.126,.29,.12,Arch.ROSE)
			prop.face(Vector3(0,.46,0),.192,.119,Arch.IVORY)
			for s in [-1,1]: prop.box(Vector3(s*.142,.6,0),.105,.245,.123,Arch.IVORY)
		"deer":
			stops=[base+Vector3(2.41,0,.42),base+Vector3(4.12,0,.42)]
			prop.drum(Vector3.ZERO,.256,.36,Arch.SEA)
			prop.drum(Vector3.UP*.18,.28,.06,Arch.GOLD)
			prop.rod(Vector3(.18,0,0),Vector3(.6,.22,0),.108,Arch.SEA)
			prop.rod(Vector3(.553,.197,0),Vector3(.65,.252,0),.178,Arch.GOLD)
			for i in 6: drops.append(land.prop(actor,"ball",Vector3.ZERO,Vector3(.059,.11,.059),Color("70e1ff")))
			for point in stops:
				var pp=point+Vector3(.32,0,.64)
				planter(ground(pp))
				land.add_solid_box(pp,0.50,0.26,0.50,"planter")
		"sheep":
			stops=[base+Vector3(-3.22,0,.62),base+Vector3(-1.13,0,.62)]
			prop.part("taper",Vector3.ZERO,Vector3(.82,.4,.69),Arch.OAK,Basis(Vector3.RIGHT,PI))
			prop.drum(Vector3.UP*.186,.414,.074,Arch.AMBER)
			for i in 5:
				var p=Vector3(cos(i*2.4)*.21,.228+.073*(i%2),sin(i*2.4)*.21)
				prop.gem(p,.254,Arch.ROSE if i%2 else Arch.AMBER)
				prop.gem(p+Vector3(.03,.132,0),.085,Arch.JADE)
			for point in stops:
				var crate=Arch.new(0)
				for i in 3: crate.box(Vector3(0,.084+i*.136,0),.89,.123,.62,Arch.PINE if i%2 else Arch.OAK)
				for i in 7: crate.gem(Vector3(cos(i*2.4)*.33,.44+.055*(i%2),sin(i*2.4)*.21),.182,Arch.ROSE)
				var cp=point+Vector3.BACK*.75
				model(crate,land,ground(cp))
				land.add_solid_box(cp,0.45,0.32,0.52,"crate")
	tool=model(prop,actor,Vector3.ZERO)
	actor.position=ground(stops[0])
	actor.rotation.y=work_angle()
	rest=2.4
	pose()

func planter(at):
	var a=Arch.new(0)
	a.box(Vector3.UP*.139,.93,.27,.46,Arch.OAK)
	a.box(Vector3.UP*.266,1.,.089,.51,Arch.PINE)
	for i in 5:
		var p=Vector3(.17*(i-2),.474+.096*sin(i*4.),.067*cos(i*3.))
		a.rod(Vector3(p.x,.26,0),p,.042,Arch.SEA)
		for j in 5: a.gem(p+Vector3(.068*cos(j*TAU/5.),.068*sin(j*TAU/5.),0),.105,Arch.ROSE if i%2 else Arch.IVORY)
		a.gem(p+Vector3.BACK*.045,.088,Arch.AMBER)
	model(a,land,at)

func work_angle():
	if actor.species=="mechcoon": return PI*.5
	if actor.species=="beaver" and goal==1: return PI
	return 0.

func done():
	return flags.has(flag)

func set_shift(day,instant):
	on_shift=day
	commute.clear()
	if not home.is_finite():
		for door in land.village_doors:
			if land.inside(door)==land.inside(origin) and origin.distance_squared_to(door)<origin.distance_squared_to(home):
				home=door
		home+=Vector3.FORWARD*.67
	var allowed=actor.species!="mechcoon" or flags.has("mechcoon_met")
	goal=0
	rest=2.4
	gesture=0.
	pace=0.
	greeting=0.
	greeted=false
	load_amount=0.
	carried=false
	var p=Vector3(actor.position.x,0,actor.position.z)
	var destination=stops[0] if day else home
	if instant or not allowed:
		actor.position=ground(destination)
		actor.rotation.y=work_angle()
		actor.visible=day and allowed
	else:
		actor.show()
		# 河狸从石坛西侧绕行，矿工沿村口的林间空地走。
		var via=[]
		if actor.species=="beaver":
			var altar=land.milestones.altar_lit
			via=[land.spawn,Vector3(altar.x-3.34,0,altar.z+2.9),Vector3(altar.x-3.34,0,altar.z-3.32)]
		elif actor.species=="mechcoon":
			via=[home+Vector3(3.6,0,9.5)]
		if day: via.reverse()
		via.append(destination)
		for stop in via:
			var section=land.route(p,stop)
			if section.is_empty():
				commute.clear()
				break
			commute.append_array(section)
			p=stop
		if commute.is_empty():
			actor.position=ground(destination)
			actor.visible=day
	pose()

func commute_step(dt):
	var p=Vector3(actor.position.x,0,actor.position.z)
	var target=commute[0]-p
	var angle=atan2(target.x,target.z)
	actor.rotation.y=rotate_toward(actor.rotation.y,angle,dt*4.3)
	var step=0.
	if absf(angle_difference(actor.rotation.y,angle))<.22:
		step=minf(dt*1.18,target.length())
		p=p.move_toward(commute[0],step)
		stride+=step*TAU/.56
		actor.position=ground(p)
	if p.distance_squared_to(commute[0])<.00001:
		commute.pop_front()
		if commute.is_empty(): actor.visible=on_shift
	pace=move_toward(pace,float(step>0.),dt*9.)
	actor.animate(dt)
	pose()

func tick(player,dt):
	if not commute.is_empty():
		commute_step(dt)
		return
	if not actor.visible or player.distance_squared_to(origin)>576.: return
	var p=Vector3(actor.position.x,0,actor.position.z)
	var delta=player-p
	if delta.length_squared()>16.: greeted=false
	if not greeted and delta.length_squared()<6.25:
		greeted=true
		greeting=1.32
		actor.pulse=1.
	var target=stops[goal]-p
	var walking=rest<=0. and target.length()>.001
	var angle=atan2(target.x,target.z) if walking else work_angle()
	if greeting>0.:
		greeting=maxf(0.,greeting-dt)
		angle=atan2(delta.x,delta.z)
	actor.rotation.y=rotate_toward(actor.rotation.y,angle,dt*4.3)
	var aligned=absf(angle_difference(actor.rotation.y,angle))<.1 and greeting<=0.
	var step=0.
	if aligned and walking:
		# 玩家站在工作路线上时先让行，不改变玩家的碰撞和寻路。
		var blocked=delta.length_squared()<1.21 and target.dot(delta)>0.
		step=0. if blocked else minf(dt*(.76 if load_amount>.5 else .97),target.length())
		p+=target.normalized()*step
		stride+=step*TAU/.56
		actor.position=ground(p)
	elif aligned:
		if rest<=0.: rest=2.85
		rest-=dt
		if rest<=0.:
			goal=1-goal
			if goal==0: cycles+=1
	pace=move_toward(pace,float(step>0.),dt*9.)
	gesture=move_toward(gesture,float(aligned and not walking),dt*5.)
	if aligned and rest>0.:
		if goal==0 and rest<.56: carried=true
		if goal==1 and rest<2.16: carried=false
	if actor.species=="beaver" and done(): carried=false
	load_amount=move_toward(load_amount,float(carried),dt*3.)
	actor.animate(dt)
	pose()

func pose():
	var rig=actor.get_child(0)
	var beat=sin(actor.time*5.)
	var bend=gesture*(.5+.5*beat)
	var lift=.041*absf(sin(stride))*pace
	rig.position.y=lift
	rig.rotation.z=.038*cos(stride)*pace
	rig.rotation.x+=.11*bend
	for i in 2:
		var phase=stride+i*PI
		var foot=feet[i]
		foot.position.z=.103+.142*cos(phase)*pace
		foot.position.y=.122-lift+.124*maxf(0.,sin(phase))*pace
		foot.rotation.x=.23*sin(phase)*pace
		var arm=[actor.left,actor.right][i]
		arm.rotation.x=.52*cos(phase)*pace
	if not on_shift or not commute.is_empty():
		tool.hide()
		for drop in drops: drop.hide()
		if supply: supply.visible=not done()
		for arm in [actor.left,actor.right]:
			arm.scale=Vector3.ONE
			arm.position.z=0.
			arm.rotation.y=0.
		return
	var grip=load_amount
	tool.visible=true
	match actor.species:
		"beaver","sheep":
			if supply: supply.visible=not done() and grip<.5
			tool.visible=grip>.05
			tool.position=Vector3(0,.41+.2*grip,.75)
			tool.scale=Vector3.ONE*maxf(.001,smoothstep(0.,.51,grip))
			if done() and actor.species=="beaver": actor.right.rotation.z+=.97*bend
		"deer":
			grip=1.
			tool.position=Vector3(.11,.71+.14*bend,.77)
			tool.rotation.z=-1.02*bend
			for i in drops.size():
				var drop=drops[i]
				var t=fposmod(actor.time*2.7+i*.1667,1.)
				drop.visible=bend>.46
				drop.position=tool.position+tool.basis*Vector3(.65,.252,0)+Vector3(.13*t,-.63*t*t,.14*t)
		"mechcoon":
			grip=gesture
			tool.position=Vector3(.18,.57,.79)
			tool.rotation.z=gesture*(beat*.83-.34)
			tool.visible=grip>.05
			tool.scale=Vector3.ONE*maxf(.001,grip)
	for arm in [actor.left,actor.right]:
		var side=1. if arm==actor.left else -1.
		arm.rotation.y=grip*side*1.84
		arm.rotation.z=lerpf(arm.rotation.z,-side*.44,grip)
		arm.rotation.x=lerpf(arm.rotation.x,-.33,grip)
		arm.scale=Vector3(1.+.37*grip,1.+.24*grip,1.)
		arm.position.z=.098*grip

func words():
	if not commute.is_empty():
		return "早安！我正准备去上工，一起走吧。" if on_shift else "天色暗了，我要回木屋了。明早六点再见！夜里也能点金色任务条继续探险。"
	match actor.species:
		"beaver":
			return "桥板都铺牢了！我在检查两边的栏杆。过桥后，沿着鸟鸣声找百灵鸟吧。" if done() else "我正把木板搬到河边。长短不同的桥板要对准缺口，咱们一起把桥修好吧！"
		"mechcoon":
			return "矿灯又亮了！北桥现在能走了。想再坐一趟矿车吗？" if done() else "我在拧紧车轮的螺栓。出发后看远一点，星晶在哪条轨道，就提前往那边切。"
		"deer":
			if flags.has("trial_main_memory"): return "多亏你引来了溪水！花儿喝够了水，小动物也有水喝了。"
			return "石坛亮起后，林子里的花都开了。西岸的花圃还得靠你引水，记得下雨前留出空位。" if done() else "每天早晨我都来浇花。可林子里还有许多花没开。去找石坛旁的猫头鹰吧，它知道原因。"
		_:
			return "雾散了，今天的苹果可以送去西岛了。点金乌飞行就能过去！" if done() else "我在把果子装进篮子。西桥还罩着雾，等云兽醒来，就能给西岛的朋友送苹果了。"
