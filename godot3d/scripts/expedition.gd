extends Node3D
# 实景试炼。场景负责路线、动作和输入，题库及首答记录仍由 Challenge 唯一结算。
const Arch=preload("res://scripts/architecture.gd")
const Motion=preload("res://scripts/motion.gd")
const Creature=preload("res://scripts/creature.gd")
var host
var task
var runner
var gait
var style_mat=ShaderMaterial.new()
var guide
var status_text
var question
var clue
var clock_text
var layer
var layer_nodes=[]
var mode=""
var destinations=[]
var pad_names=[]
var steps=[]
var route=[]
var terrain_values=[]
var total=0
var request=0
var operation=0
var unit=""
var number_text
var selected=-1
var travel=0.
var source
var target
var period=.28
var elapsed=0.
var boss
var burst
var strike=0.
var last_health=120
var saved_hint=""
var help_button
var lock=false
var sequence_id=""
var home=Vector3(0,.03,3.27)
var w
var h

func model(art,parent,at=Vector3.ZERO):
	var node=MeshInstance3D.new()
	node.mesh=art.finish(style_mat)
	parent.add_child(node)
	node.position=at
	return node

func setup(scene):
	host=scene
	task=host.game
	w=host.w*.5
	h=host.h
	host.land.gate.hide()
	host.land.ground_shadow.hide()
	host.hero.hide()
	host.pet.hide()
	for dot in host.land.trail: dot.hide()
	position=host.pos+Vector3.UP*(host.land.floor_height(host.pos)+7.5)
	host.cam.fov=43
	host.cam.position=position+Vector3(0,9.8,10.1)
	host.cam.look_at(position)
	host.land.set_focus(position)
	style_mat.shader=preload("res://scripts/architecture.gdshader")
	style_mat.set_shader_parameter("focus",host.cam.position)
	var region=int(host.book.state.chapter)
	var arch=Arch.new(region)
	var base=[Color("246660"),Color("8d5142"),Color("345795")][region]
	arch.drum(Vector3.DOWN*.72,6.09,.86,Arch.BARK)
	arch.drum(Vector3.DOWN*.34,6.15,.142,Arch.AMBER)
	arch.drum(Vector3.DOWN*.164,6.03,.29,base)
	for i in 28:
		var turn=Basis(Vector3.UP,i*TAU/28.)
		arch.box(turn.z*5.84,1.23,.08,.31,Arch.PINE if i%2 else Arch.OAK,turn)
		arch.gem(turn.z*5.562,.097,Arch.AMBER)
	for s in [-1,1]:
		for z in [-2.49,.0,2.49]:
			var p=Vector3(s*sqrt(29.-z*z),0,z)
			arch.drum(p+Vector3.UP*.32,.13,.81,Arch.BARK)
			arch.lamp(p+Vector3.UP*.91,.93)
		for i in 6:
			var p=Vector3(s*(3.77+.27*i),0,-3.47+.31*i)
			if region==0:
				arch.part("orb",p,Vector3(1.3,1.6+i*.096,1.4),Color("57ac63") if i%2 else Color("367b56"))
				arch.gem(p+Vector3.UP*.79,.24,Arch.ROSE)
			elif region==1:
				arch.rod(p,p+Vector3.UP*1.4,.138,Arch.BARK)
				arch.part("orb",p+Vector3.UP*1.38,Vector3(1.26,1.14,1.16),Arch.ROSE if i%2 else Arch.AMBER)
			else:
				arch.part("spire",p+Vector3.UP*.46,Vector3(.88,2.+sin(i),.71),Arch.JADE if i%2 else Color("b2a1fb"))
	model(arch,self)
	runner=host.hero.duplicate()
	add_child(runner)
	runner.show()
	runner.position=home
	runner.rotation=Vector3(0,PI,0)
	runner.scale=Vector3.ONE*.55
	gait=Motion.new(runner)
	guide=Creature.make(host.book.state.pet,true)
	add_child(guide)
	guide.scale=Vector3.ONE*.34
	if task.mode=="battle":
		boss=Creature.make("boss")
		add_child(boss)
		boss.position=Vector3(0,.25,-3.02)
		var shot=Arch.new(region)
		shot.gem(Vector3.ZERO,.5,Arch.GOLD)
		burst=model(shot,self)
		burst.hide()
	host.rect(w-424,22,848,171,host.INK,28)
	status_text=host.label("",w-416,30,832,54,22,host.MINT)
	question=host.label("",w-398,76,796,106,26,host.PAPER)
	host.button("离开",host.w-177,41,143,73,host.leave_task,host.INK,host.PAPER)
	help_button=host.button("",30,40,165,74,assist,host.GOLD,host.INK,21)
	clock_text=host.label("",32,119,164,54,25,host.GOLD)
	clock_text.add_theme_color_override("font_outline_color",host.INK)
	clock_text.add_theme_constant_override("outline_size",6)
	host.rect(w-518,h-123,1036,92,host.INK,28)
	clue=host.label("",w-496,h-117,992,80,23,host.PAPER)
	refresh()

func point(at):
	return host.cam.unproject_position(position+at)

func panel_button(txt,x,y,sx,sy,callback,color,ink,font=24):
	var btn=host.button("",x-sx*.5,y-sy*.5,sx,sy,callback,color,ink)
	var text=host.label(txt,x-sx*.5+7,y-sy*.5+2,sx-14,sy-4,font,ink)
	layer_nodes.append_array([btn,text])
	return btn

func podium(at,r,color):
	var a=Arch.new(0)
	a.drum(Vector3.DOWN*.102,r,.19,Arch.BARK)
	a.drum(Vector3.ZERO,r,.055,Arch.AMBER)
	a.drum(Vector3.UP*.038,r*.93,.066,color)
	return model(a,layer,at)

func refresh():
	if task.status!="play": return
	if layer: layer.queue_free()
	for node in layer_nodes:
		node.hide()
		node.queue_free()
	layer_nodes.clear()
	layer=Node3D.new()
	add_child(layer)
	steps.clear()
	destinations.clear()
	pad_names.clear()
	selected=-1
	travel=0.
	lock=false
	help_button.text="洞察  × %d"%task.insight if task.insight else "玩法说明"
	var summary="%d / %d"%[task.index+1,task.rounds.size()]
	mode=task.mode
	var text=task.prompt
	if mode=="memory":
		summary="%d / %d 对"%[task.matched.size()/2,task.cards.size()/2]
		text="翻出互相匹配的问题和答案"
		memory()
	elif mode=="battle":
		summary="云兽体力 %d"%task.health
		if last_health>task.health:
			strike=.46
			boss.pulse=1.
			burst.show()
		last_health=task.health
		battle()
	elif task.questions[task.index].has("part"):
		mode="number"
		build_number()
	else:
		mode="path"
		crossing()
	question.text=text
	status_text.text="%s    ·    %s    ·    爱心 %d    守护 %d"%[task.spec.name,summary,task.hearts,task.shields]
	saved_hint=clue.text
	if task.hint!="" and task.hint!="答对了！": clue.text=task.hint

func memory():
	var count=task.cards.size()
	var columns=ceili(count*.5)
	var wide=minf(306.,1040./columns)
	for i in count:
		var p=Vector3((i%columns-(columns-1)*.5)*(wide/96.),.07,(-1.38 if i<columns else 1.35))
		destinations.append(p+Vector3.BACK*1.11)
		var done=i in task.matched
		var seen=done or task.first==i or task.second==i or (task.delay>0 and task.first<0)
		var color=host.MINT if done else host.GOLD if seen else host.INK
		podium(p,.85,Arch.JADE if done else Arch.OAK)
		var xy=point(p)
		var caption=task.cards[i][0] if seen else "★   %d"%(i+1)
		var btn=panel_button(caption,w+(i%columns-(columns-1)*.5)*wide,xy.y,wide-13,145,choose.bind(i),color,host.INK if seen else host.PAPER,19 if columns>=4 else 22)
		btn.disabled=done
	clue.text="记住位置，星牌即将翻回" if task.delay>0 and task.first<0 else "点选两块星牌配对。找对一组就能留在场上。"

func battle():
	runner.position=home
	var n=task.choices.size()
	for i in n:
		var p=Vector3((i-(n-1)*.5)*2.65,.1,.86)
		destinations.append(p)
		podium(p,1.,[Arch.JADE,Arch.ROSE,Arch.AMBER,Arch.SHALE][i%4])
		var xy=point(p)
		var btn=panel_button(task.choices[i],xy.x,xy.y,222,102,choose.bind(i),host.INK if i in task.wrong else host.PAPER,host.SEA if i in task.wrong else host.INK,23)
		btn.disabled=i in task.wrong
	clue.text="雾盾已升起，用对韵之风破盾" if task.shield else "踏上符石施法，答对后击退云兽"

func crossing():
	runner.position=home
	runner.rotation.y=PI
	route.clear()
	var key=str(task.index)
	if sequence_id!=key:
		sequence_id=key
		operation=(task.index+int(host.book.state.chapter))%3
		var low=randi_range(1,3)
		terrain_values=[low,low+1,low+3]
		terrain_values.shuffle()
		request=compute(terrain_values[0],terrain_values[1])
		terrain_values.shuffle()
	for i in 3:
		var x=(i-1)*3.52
		var goal=Vector3(x,.07,-2.06)
		destinations.append(goal)
		var a=Arch.new(0)
		for s in [-1,1]:
			a.box(Vector3(s*1.45,.53,0),.13,1.17,.16,Arch.OAK)
			a.gem(Vector3(s*1.45,1.18,0),.28,Arch.GOLD)
		a.box(Vector3(0,1.17,0),3.26,.128,.26,Arch.AMBER)
		model(a,layer,goal)
		var xy=point(goal)
		var btn=panel_button(task.choices[i],xy.x,xy.y-44,276,103,choose.bind(i),Color("ae9c93") if i in task.wrong else host.PAPER,host.INK,22)
		btn.disabled=i in task.wrong
		var p=Vector3(x*.84,.04,.89)
		steps.append(p)
		podium(p,1.05,Arch.SEA)
		var spot=point(p)
		var tile=panel_button(str(terrain_values[i]),spot.x,spot.y,124,73,step_on.bind(i),host.GOLD,host.INK,28)
		pad_names.append(tile)
	panel_button("重走",w-411,h-199,161,68,reset_path,host.INK,host.PAPER,22)
	show_route()

func compute(a,b):
	match operation:
		1: return absi(a-b)
		2: return 2*a+b
	return a+b

func show_route():
	total=0
	if route.size()==2: total=compute(terrain_values[route[0]],terrain_values[route[1]])
	var rule=["两数相加","大数减小数","第一块算两次，再加第二块"][operation]
	clue.text="目标 %d    ·    %s。踩两块踏板，再走向答案出口。"%[request,rule]
	if route.size()==2:
		clue.text="能量刚好！选择正确的出口。" if total==request else "%s得到 %d，需要 %d。可收回踏板或重走。"%[rule,total,request]

func reset_path():
	if lock: return
	route.clear()
	runner.position=home
	for btn in pad_names: btn.modulate=Color.WHITE
	show_route()

func step_on(i):
	if lock: return
	if i in route:
		route.erase(i)
		pad_names[i].modulate=Color.WHITE
	elif route.size()<2:
		route.append(i)
		pad_names[i].modulate=Color("73eed7")
	else: return
	show_route()
	move_to(steps[i],-1)

func build_number():
	runner.position=Vector3(-3.56,.06,1.46)
	runner.rotation.y=.78
	unit=task.answer.get_slice(" ",1)
	total=0
	number_text=host.label("",w-198,point(Vector3(0,1.2,-1.39)).y-56,396,111,46,host.GOLD)
	layer_nodes.append(number_text)
	for i in 2:
		var x=w-132+264*i
		for signum in [-1,1]:
			panel_button(("+ " if signum>0 else "− ")+str([10,1][i]),x,h*.5+52+signum*51,216,83,adjust.bind(signum*[10,1][i]),host.PAPER if signum<0 else host.MINT,host.INK,30)
	panel_button("启动机关",w,h-195,355,83,confirm,host.GOLD,host.INK,27)
	var frame=Arch.new(0)
	frame.box(Vector3(0,1.2,-1.39),4.96,1.67,.23,Arch.OAK)
	for y in [.36,2.]: frame.box(Vector3(0,y,-1.39),5.18,.139,.35,Arch.AMBER)
	model(frame,layer)
	adjust(0)
	clue.text="情境推理  %d / 2    ·    调节十位和个位，自己配出答案。"%task.questions[task.index].part

func adjust(delta):
	total=clampi(total+delta,0,99)
	number_text.text="%d  %s"%[total,unit]
	number_text.add_theme_color_override("font_outline_color",host.INK)
	number_text.add_theme_constant_override("outline_size",7)
	guide.pulse=1.

func confirm():
	if lock: return
	if total==int(task.answer.get_slice(" ",0)):
		host.pick(task.choices.find(task.answer))
	else:
		task.assess(false)
		task.fail(task.prefix)
		host.save_answer()
		if task.status=="lost": host.finish()
		else:
			clue.text=task.hint
			status_text.text="%s    ·    重新推算    ·    爱心 %d    守护 %d"%[task.spec.name,task.hearts,task.shields]

func choose(i):
	if lock or task.delay>0 or i in task.wrong: return
	if mode=="memory" and (i in task.matched or task.first==i): return
	if mode=="path" and (route.size()!=2 or total!=request):
		show_route()
		return
	move_to(destinations[i],i)

func move_to(p,i):
	selected=i
	source=runner.position
	target=p
	period=clampf(source.distance_to(p)/13.,.17,.48)
	travel=0.
	lock=true
	runner.rotation.y=atan2(p.x-source.x,p.z-source.z)

func assist():
	if lock: return
	if task.insight<=0:
		clue.text=saved_hint
		return
	match mode:
		"path":
			for i in 3:
				for j in 3:
					if i!=j and compute(terrain_values[i],terrain_values[j])==request:
						clue.text="目标 %d。可以从 %d 开始，想想第二块该选哪个数。"%[request,terrain_values[i]]
		"number": clue.text=task.prefix
		"battle":
			if task.skill=="": return
			clue.text=task.prefix
		"memory":
			if task.delay>0. or task.first>=0: return
			task.delay=2.
	task.insight-=1
	guide.pulse=1.
	if mode=="memory": refresh()
	else: help_button.text="洞察  × %d"%task.insight if task.insight else "玩法说明"

func advance(dt):
	elapsed+=dt
	guide.animate(dt)
	guide.position=Vector3(3.42,1.21+.14*sin(elapsed*2.),2.65)
	if boss:
		boss.animate(dt)
		boss.position.y=.28+.13*sin(elapsed*3.)
		if strike>0.:
			strike=maxf(0.,strike-dt)
			burst.position=home.lerp(boss.position,1.-strike/.46)+Vector3.UP*(1.+sin(PI*strike/.46))
			if strike==0.: burst.hide()
	if task.seconds>0.: clock_text.text="%d 秒"%ceili(task.seconds)
	if not lock:
		gait.pose(dt,0.,0.,0.,0.,false,func(_p):return runner.position.y)
		if task.tick(dt):
			host.save_answer()
			if task.status!="play": host.finish()
			else: refresh()
		return
	travel=minf(1.,travel+dt/period)
	var hop=sin(travel*PI)
	runner.position=source.lerp(target,travel)+Vector3.UP*hop*.91
	gait.pose(dt,.0,hop,0.,.0,false,func(_p):return 0.)
	if travel>=1.:
		lock=false
		runner.position=target
		gait.pose(.02,0.,0.,0.,0.,true,func(_p):return 0.)
		if selected>=0: host.pick(selected)
