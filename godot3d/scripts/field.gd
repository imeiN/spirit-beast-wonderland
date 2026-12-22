extends Control
# 交互只负责把玩家碰到的对象编号送回原有回合系统，判题与奖励都由主场景处理。
const INK=Color("153c45")
const GOLD=Color("ffce68")
const PAPER=Color("fff9e6")
const MINT=Color("a4f4ce")
const FONT=preload("res://data/reader.ttf")
const SKY=[Vector2(-404,14),Vector2(-297,147),Vector2(-204,-109),Vector2(-115,60),Vector2(-32,-26),Vector2(62,163),Vector2(157,-107),Vector2(241,45),Vector2(365,-54),Vector2(410,147)]
var host
var game
var center
var targets=[]
var slots=[]
var pieces=[]
var notes=[]
var symbols=[]
var selected=-1
var pointer=Vector2.ZERO
var origin=Vector2.ZERO
var held=false
var last=-1
var hint_star=-1
var sound=AudioStreamPlayer.new()
var base:Node3D
var socket
var wildlife
var elapsed=0.
var rand_stars=[]
var hit_time=-1.
var hit_note=-1
var hint=""
var stars=false
var chimes=false
var altar=false
var previous=0
var complete=false
var echo_after=0.
var pointer_id=-1

func setup(scene):
	host=scene
	game=host.game
	stars=game.mode=="constellation"
	chimes=game.mode=="tune"
	altar=game.mode=="classify"
	center=size*.5
	base=Node3D.new()
	host.add_child(base)
	host.room=base
	host.land.gate.hide()
	host.hero.hide()
	host.land.ground_shadow.hide()
	host.pet.hide()
	var flag=game.spec.get("flag","")
	var site=host.land.milestones.get(flag,host.pos)
	site=Vector3(site.x,0,site.z)
	base.position=site+Vector3.UP*host.land.floor_height(site)
	host.cam.fov=42
	host.cam.position=base.position+Vector3(0,4.54,7.25)
	host.cam.look_at(base.position+Vector3.UP*.57)
	host.land.set_focus(base.position+Vector3.UP*.86)
	host.land.architecture.set_shader_parameter("focus",host.cam.position)
	for actor in host.land.actors:
		if actor.position.distance_to(base.position)<1.:
			wildlife=actor
			actor.rotation.y=0.
			actor.pulse=1.
	add_child(sound)
	sound.volume_db=-14
	if stars:
		var rng=RandomNumberGenerator.new()
		rng.seed=427
		for i in 165:
			rand_stars.append(Vector2(rng.randf()*size.x,rng.randf()*size.y))
		for i in game.choices.size(): slots.append(center+SKY[i]*1.13)
	elif chimes: bells()
	else:
		if altar: bowls()
		else: crossing()
		for i in game.choices.size():
			slots.append(Vector2(center.x+(i-(game.choices.size()-1)*.5)*213,size.y-178))
			if altar:
				var pict=preload("res://scripts/stone.gd").new()
				pict.mouse_filter=MOUSE_FILTER_IGNORE
				pict.symbol=game.choices[i]
				pict.size=Vector2(142,126)
				add_child(pict)
				symbols.append(pict)
	refresh()

func world(p):
	return host.cam.unproject_position(base.position+p)

func prop(kind,p,dims,tint,container=base):
	return host.land.prop(container,kind,p,dims,Color(tint))

func bowls():
	for i in 3:
		var p=Vector3((i-1)*1.39,.05,1.21)
		prop("log",p,Vector3(1.13,.22,1.13),"46556a")
		prop("log",p+Vector3.UP*.142,Vector3(1.19,.116,1.19),"d8ac67")
		prop("log",p+Vector3.UP*.24,Vector3(1.02,.137,1.02),"306162")
		var gem=prop("ball",p+Vector3.UP*.415,Vector3(.72,.57,.72),"ffbe38")
		pieces.append(gem)
		targets.append(world(p+Vector3.UP*.36))

func crossing():
	# 在任务平台前架起一座可逐段补全的小桥。
	prop("box",Vector3(0,.072,1.45),Vector3(5.65,.18,1.44),"388fac")
	for j in 14:
		prop("box",Vector3(2.53*sin(j*2.01),.168,1.43+.65*cos(j*1.74)),Vector3(.19+.13*sin(j),.019,.041),"95eced")
	for s in [-1,1]:
		prop("box",Vector3(s*2.57,.184,1.45),Vector3(.74,.29,1.68),"82b96a")
		for z in [.921,1.954]:
			var p=Vector3(s*2.284,.406,z)
			prop("log",p,Vector3(.173,.825,.173),"6c3f32")
			prop("log",p+Vector3.UP*.331,Vector3(.191,.077,.191),"ffbd59")
	prop("box",Vector3(0,.3,1.02),Vector3(4.65,.12,.128),"6c3f32")
	prop("box",Vector3(0,.3,1.88),Vector3(4.65,.12,.128),"6c3f32")
	var width=4.45/game.rounds.size()
	for i in game.rounds.size():
		var p=Vector3((i+.5)*width-2.225,.395,1.45)
		var wood=prop("box",p,Vector3(width-.045,.11,1.13),"e4a05e" if i%2 else "ffd18c")
		pieces.append(wood)
		targets.append(world(p))

func bells():
	for s in [-1,1]: prop("log",Vector3(s*2.36,1.12,1.69),Vector3(.142,2.58,.142),"87462d")
	prop("box",Vector3(0,2.35,1.69),Vector3(5.18,.17,.225),"924531")
	for i in 4:
		var p=Vector3((i-1.5)*1.148,2.29,1.69)
		var note=Node3D.new()
		base.add_child(note)
		note.position=p
		var color=["ee763d","38bda4","8665db","3689ca"][i]
		prop("log",Vector3(0,-.229,0),Vector3(.034,.46,.034),"ffd381",note)
		prop("ball",Vector3(0,-.681,0),Vector3(.8,.81,.8),color,note)
		prop("ball",Vector3(0,-.389,0),Vector3(.28,.2,.28),"ffd381",note)
		prop("ball",Vector3(0,-.681,.395),Vector3(.145,.145,.046),"ffda83",note)
		prop("box",Vector3(0,-.681,.406),Vector3(.072,.28,.035),"ffedb5",note)
		prop("box",Vector3(0,-.681,.406),Vector3(.28,.072,.035),"ffedb5",note)
		prop("log",Vector3(0,-.88,0),Vector3(.835,.107,.835),"ffd381",note)
		prop("ball",Vector3(0,-1.088,0),Vector3.ONE*.204,"ffc548",note)
		prop("box",Vector3(0,-1.442,0),Vector3(.24,.562,.045),color,note)
		notes.append(note)
		slots.append(world(p+Vector3.DOWN*.63))

# 提示仅使用题面信息，不提交答案，不写入学习记录。
func assist():
	if complete: return
	host.portrait.pulse=1.
	if stars:
		hint_star=game.choices.find(game.answer)
		hint="沿着星光找到「"+game.answer+"」，再继续往下连"
	elif chimes:
		play_note(game.choices.find(game.answer))
		hint="听听伙伴唱的音高，再敲风铃。一平、二扬、三拐弯、四下降"
	elif altar:
		hint={"日":"看看天空，哪块石头画着发光的太阳？","山":"找找连在一起、高低起伏的山峰。","水":"顺着河流看看，哪块石头画着波浪？"}[game.answer]
	elif game.mode=="complete" or " +  ?" in game.prompt:
		hint=game.prefix
	else:
		var terms=game.prompt.split(" ",false)
		var a=int(terms[0])
		var b=int(terms[2])
		var plus=terms[1]=="+"
		var step=10-a%10 if plus else a%10
		if step>0 and b>step:
			hint="把 %d 拆成 %d 和 %d，先算 %d %s %d，再算剩下的部分。"%[b,step,b-step,a,terms[1],step]
		else:
			hint="从 %d 开始，向%s数 %d 步。"%[a,"前" if plus else "后",b]
	queue_redraw()

func refresh():
	hint_star=-1
	if chimes and game.index>=2 and game.index>previous:
		echo_after=.57
	if game.index>previous:
		if wildlife: wildlife.pulse=1.
		previous=game.index
	for i in pieces.size(): pieces[i].visible=i<game.index
	if not stars and not chimes: socket=targets[game.index]
	hint=game.hint
	if hint=="":
		if stars: hint="从第一颗星开始，按顺序划过或点亮星星"
		elif chimes: hint="听音高变化，敲响对应的风铃" if game.index>=2 else "轻敲风铃，听听声调的起伏"
		else: hint="拖到亮起的石碗，或先选古画再点石碗" if altar else "选择木板，拖到金色缺口或点一下缺口"
	queue_redraw()

func celebrate():
	complete=true
	held=false
	hint="星光亮起来了！"
	if wildlife: wildlife.pulse=1.
	for part in pieces: part.show()
	for symbol in symbols: symbol.hide()
	queue_redraw()
	# 动画绑定当前控件，途中退出或切换界面时不会回调下一关。
	create_tween().tween_callback(host.result).set_delay(.68)

func _process(dt):
	elapsed+=dt
	if wildlife: wildlife.rotation.y=0.
	if echo_after>0. and not complete:
		echo_after-=dt
		if echo_after<=0.: play_note(game.choices.find(game.answer))
	if chimes:
		for i in notes.size():
			var t=elapsed-hit_time
			notes[i].rotation.z=.039*sin(elapsed*2.6+i)+(.37*sin(t*17.)*exp(-t*4.) if i==hit_note else 0.)

func play_note(i):
	var sample=AudioStreamWAV.new()
	sample.mix_rate=22050
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	var data=PackedByteArray()
	var frames=11025
	data.resize(frames*2)
	var phase=0.
	for j in frames:
		var t=float(j)/frames
		var hz=[590.,365.+292.*t,376.+600.*absf(t-.41),738.-409.*t][i] if chimes else 342.*pow(2.,i/12.)
		phase+=TAU*hz/sample.mix_rate
		var envelope=minf(1.,t*74.)*(1.-t)*(1.-t)
		data.encode_s16(j*2,int((sin(phase)+.235*sin(phase*2.021))*envelope*23500.))
	sample.data=data
	sound.stream=sample
	sound.play()

func hit(p):
	for i in slots.size():
		var d=(p-slots[i]).abs()
		if stars and d.length()<44.: return i
		if chimes and d.x<76 and p.y>slots[i].y-96 and p.y<slots[i].y+173: return i
		if not stars and not chimes and d.x<89 and d.y<74: return i
	return -1

func submit(i):
	if i<0 or i in game.wrong: return
	if stars and game.choices[i] in game.sequence.slice(0,game.index): return
	selected=-1
	if chimes:
		hit_note=i
		hit_time=elapsed
		play_note(i)
	elif game.choices[i]==game.answer: play_note(game.index)
	host.pick(i,true)

func press(p):
	pointer=p
	origin=p
	held=true
	var i=hit(p)
	last=i
	if stars or chimes:
		submit(i)
		return
	if i<0 and selected>=0 and p.distance_to(socket)<80.:
		held=false
		submit(selected)
		return
	selected=i if not i in game.wrong else -1
	queue_redraw()

func move_to(p):
	if not held: return
	pointer=p
	if stars:
		var i=hit(p)
		if i!=last and i>=0: submit(i)
		last=i
	queue_redraw()

func release(p):
	held=false
	pointer_id=-1
	if not stars and not chimes and selected>=0 and p.distance_to(socket)<80.: submit(selected)
	queue_redraw()

func _gui_input(e):
	if complete: return
	if e is InputEventScreenTouch:
		if e.pressed and pointer_id<0:
			pointer_id=e.index
			press(e.position)
		elif not e.pressed and e.index==pointer_id:
			if e.canceled: selected=-1
			release(e.position)
	elif e is InputEventScreenDrag and e.index==pointer_id: move_to(e.position)
	elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed: press(e.position)
		else: release(e.position)
	elif e is InputEventMouseMotion and e.device!=-1: move_to(e.position)

func box(p,dims,c,border=Color.TRANSPARENT):
	draw_style_box(host.style(c,24,border,5),Rect2(p-dims*.5,dims))

func text_at(s,p,sz,c):
	var offset=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	draw_string(FONT,p+Vector2(-offset,sz*.35),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _draw():
	if not game or (game.status!="play" and not complete): return
	if stars:
		draw_rect(Rect2(Vector2.ZERO,size),Color("091837dc"))
		for p in rand_stars: draw_circle(p,1.65,Color("d3e9ffae"))
		var path=[]
		for item in game.sequence.slice(0,game.index): path.append(slots[game.choices.find(item)])
		if held and not path.is_empty(): path.append(pointer)
		for i in range(1,path.size()):
			draw_line(path[i-1],path[i],Color("55bcff69"),15,true)
			draw_line(path[i-1],path[i],GOLD,4,true)
		for i in slots.size():
			var lit=game.choices[i] in game.sequence.slice(0,game.index)
			if hint_star==i: draw_arc(slots[i],57,0,TAU,48,GOLD,6,true)
			draw_circle(slots[i],50,Color("65d6ff52"))
			draw_circle(slots[i],39,GOLD if lit else Color("f7b7a1") if i in game.wrong else PAPER)
			text_at(game.choices[i],slots[i],32,INK)
	elif chimes:
		for i in slots.size():
			var p=slots[i]+Vector2.DOWN*137
			box(p,Vector2(151,65),Color("ffb79e") if i in game.wrong else INK)
			text_at(game.choices[i],p,26,INK if i in game.wrong else PAPER)
	else:
		for i in targets.size():
			var p=targets[i]
			if i==game.index:
				draw_arc(p,54,0,TAU,48,GOLD,7,true)
				draw_circle(p,48,INK)
				text_at(game.answer if altar and i==0 else "?",p,39,GOLD)
			elif altar:
				draw_circle(p,37,MINT if i<game.index else Color("273b4abb"))
				text_at(game.rounds[i][2] if i<game.index else "·",p,28,INK if i<game.index else PAPER)
		for i in (0 if complete else slots.size()):
			var p=pointer if held and i==selected and pointer.distance_to(origin)>9 else slots[i]
			var tint=INK if altar else Color("92482a")
			if i in game.wrong: tint=Color("954345")
			box(p,Vector2(168,138),tint,GOLD if i==selected else Color("ffe1aa90"))
			if i==selected: draw_arc(p,77,0,TAU,48,GOLD,4,true)
			if altar: symbols[i].position=p-symbols[i].size*.5
			else: text_at(game.choices[i],p,40,PAPER)
	box(Vector2(center.x,97),Vector2(730,142),Color("103440f6"))
	text_at(game.spec.name+"    ·    %d / %d    ·    爱心 %d   守护 %d"%[mini(game.index+1,game.rounds.size()),game.rounds.size(),game.hearts,game.shields],Vector2(center.x,66),24,MINT)
	text_at("挑战完成" if complete else game.prompt,Vector2(center.x,121),33,PAPER)
	box(Vector2(center.x,size.y-51),Vector2(864,69),INK)
	text_at(hint,Vector2(center.x,size.y-51),23,GOLD)
