extends Node3D
const Arch=preload("res://scripts/architecture.gd")
const Plant=preload("res://scripts/irrigation.gd")
var host
var puzzle
var title
var objective
var supply
var feedback
var names=[]
var amounts=[]
var tanks=[]
var blossoms=[]
var awning
var rain=[]
var jets=[]
var exit_button
var forecast
var controls=[]
var launch
var meter=[]
var elapsed=0.
var settle=0.
var stage=0

func mesh(art,p):
	var node=MeshInstance3D.new()
	node.mesh=art.finish(host.land.architecture)
	add_child(node)
	node.position=p
	return node

func planter(i,x):
	var a=Arch.new(0)
	var timber=Arch.OAK
	a.drum(Vector3.ZERO,1.09,.31,Arch.BARK)
	a.drum(Vector3.UP*.17,1.014,.108,Arch.AMBER)
	a.drum(Vector3.UP*.25,.963,.092,timber)
	a.drum(Vector3.UP*.31,.85,.06,Arch.BARK)
	for side in [-1,1]:
		a.box(Vector3(side*.823,.705,.53),.13,.996,.142,timber)
		a.drum(Vector3(side*.823,1.194,.53),.097,.069,Arch.AMBER)
	a.box(Vector3(0,.48,.61),1.79,.181,.23,timber)
	for j in 6:
		a.box(Vector3((j-2.5)*.253,.731,.596),.235,.366,.23,Arch.SHALE)
		var b=Arch.new(0)
		b.box(Vector3.ZERO,.215,.326,.069,Arch.JADE)
		tanks.append(mesh(b,Vector3(x+(j-2.5)*.253,.731,.731)))
	var bloom=Arch.new(0)
	var color=[Arch.AMBER,Arch.JADE,Color("ff89aa")][i]
	for s in [-1,0,1]:
		var pos=Vector3(s*.48,1.17-.35*abs(s),-.05+.12*abs(s))
		bloom.rod(Vector3.ZERO,pos,.071,Arch.SEA)
		for d in [-1,1]:
			bloom.part("orb",pos*.5+Vector3(.16*d,0,0),Vector3(.504,.206,.198),Color("85d553"),Basis(Vector3.BACK,d*.55))
		for j in (6 if i==1 else 9):
			var r=j*TAU/(6 if i==1 else 9)
			var p=pos+Vector3(cos(r)*.22,sin(r)*.22,.032)
			bloom.part("orb",p,Vector3(.326,.173,.162),color,Basis(Vector3.BACK,r))
		bloom.gem(pos+Vector3.BACK*.077,.337,Arch.BARK if i==0 else Arch.IVORY)
	mesh(a,Vector3(x,0,0))
	blossoms.append(mesh(bloom,Vector3(x,.33,-.22)))
	var cloud=Arch.new(0)
	for j in 3: cloud.gem(Vector3((j-1)*.34,-.11*abs(j-1),0),.66-.14*abs(j-1),Color("bddcf5"))
	for j in 4: cloud.part("orb",Vector3((j-1.5)*.214,-.535+.099*(j%2),0),Vector3(.084,.197,.087),Color("53cbfa"))
	rain.append(mesh(cloud,Vector3(x,2.63,-.61)))
	for j in 8:
		var water=Arch.new(0)
		water.gem(Vector3.ZERO,.123,Color("4be9ff"))
		var drop=mesh(water,Vector3(x,1.,.5))
		drop.hide()
		jets.append(drop)

func setup(scene):
	host=scene
	puzzle=host.game.grove
	var map=host.land
	map.gate.hide()
	map.ground_shadow.hide()
	host.hero.hide()
	host.pet.hide()
	for t in map.trail: t.hide()
	position=map.milestones.trial_main_memory+Vector3.UP*.22
	host.cam.fov=42
	host.cam.position=position+Vector3(0,4.82,9.)
	host.cam.look_at(position+Vector3.UP*.81)
	map.set_focus(position+Vector3.UP*.65)
	map.architecture.set_shader_parameter("focus",host.cam.position)
	var deck=Arch.new(0)
	for i in 11:
		deck.box(Vector3(0,-.25,(i-5)*.31),8.28,.25,.302,Arch.PINE if i%2 else Arch.OAK)
	for s in [-1,1]:
		deck.box(Vector3(4.06*s,-.14,0),.19,.19,3.49,Arch.BARK)
		deck.lamp(Vector3(4.02*s,.25,1.44),1.08)
	mesh(deck,Vector3.ZERO)
	var shade=Arch.new(0)
	for s in [-1,1]: shade.box(Vector3(s*.93,1.13,-.65),.09,2.26,.09,Arch.OAK)
	for j in 7: shade.box(Vector3((j-3)*.32,2.26,0),.32,.135,1.6,Arch.IVORY if j%2 else Arch.SEA,Basis(Vector3.RIGHT,.14))
	awning=mesh(shade,Vector3.ZERO)
	var mid=host.w*.5
	var y=host.h
	host.rect(mid-415,24,830,167,host.INK,31)
	title=host.label("",mid-406,32,812,54,25,host.MINT)
	objective=host.label("",mid-390,78,780,94,27,host.PAPER)
	for i in 8: meter.append(host.rect(mid-360+i*91,175,83,7,host.SEA,3))
	exit_button=host.button("返回",host.w-176,43,142,74,host.leave_task,host.INK,host.PAPER)
	if host.game.insight>0:
		forecast=host.button("预测 × %d"%host.game.insight,34,128,155,63,predict,host.INK,host.MINT,20)
	host.button("找线索",34,43,147,74,assist,host.GOLD)
	host.button("4-6年级阶梯",host.w-196,128,162,63,toggle_upper_ladder,host.SEA,host.PAPER,19)
	for i in 3:
		planter(i,(i-1)*2.56)
		var x=mid+(i-1)*332
		host.rect(x-154,y-349,308,161,host.INK,27)
		names.append(host.label("",x-151,y-345,302,61,23,host.PAPER))
		amounts.append(host.label("",x-73,y-289,146,89,28,host.GOLD))
		for s in [-1,1]:
			controls.append(host.button("−" if s<0 else "+",x+s*102-39,y-284,78,78,change.bind(i,s),host.SEA,host.PAPER,38))
	host.rect(mid-489,y-173,978,147,Color("102e38f5"),28)
	supply=host.label("",mid-464,y-167,366,77,24,host.MINT)
	host.button("收回全部",mid-68,y-157,176,64,undo,host.SEA,host.PAPER)
	launch=host.button("开闸",mid+141,y-157,318,64,submit,host.GOLD,host.INK,27)
	feedback=host.label("",mid-470,y-89,940,56,22,host.PAPER)
	refresh()

func predict():
	if settle>0. or host.game.insight<1: return
	host.game.insight-=1
	forecast.text="预测 × %d"%host.game.insight
	forecast.disabled=host.game.insight==0
	var levels=[]
	for i in 3: levels.append(puzzle.initial[i]+puzzle.taps[i]+puzzle.effect[i])
	feedback.text="当前预计水位    向日葵 %d     薄荷 %d     睡莲 %d"%levels if levels.min()>=0 else "上游水量不足，水渠还无法通水。"

func assist():
	if settle>0.: return
	puzzle.helped=true
	feedback.text=puzzle.current_clue()

func toggle_upper_ladder():
	if settle>0.: return
	if puzzle.upper_grade:
		puzzle.upper_grade=false
		puzzle.stage=0
		puzzle.prepare()
	else:
		puzzle.enable_upper_grade_ladder()
	refresh()

func change(i,step):
	if settle>0.: return
	puzzle.set_tap(i,puzzle.taps[i]+step)
	refresh()

func undo():
	if settle>0.: return
	for i in 3: puzzle.set_tap(i,0)
	refresh()

func refresh():
	stage=puzzle.stage
	exit_button.disabled=false
	awning.visible=stage==3
	title.text="%s   ·   %s      %d / %d"%[("高阶延伸" if puzzle.upper_grade else Plant.LEVELS[stage>>1]),puzzle.title,stage+1,puzzle.stage_count()]
	objective.text=puzzle.rule
	for i in 8:
		meter[i].visible=i<puzzle.stage_count()
		meter[i].add_theme_stylebox_override("panel",host.style(host.GOLD if i<=stage else host.SEA,3))
	for i in 3:
		rain[i].visible=(puzzle.effect[i]>0)
		var goal="目标 %d"%puzzle.target[i]
		if not puzzle.upper_grade and stage==6: goal="至少 %d"%puzzle.target[i]
		if not puzzle.upper_grade and stage in [5,7]: goal="水位未知"
		names[i].text=Plant.NAMES[i]+"   ·   "+goal
		amounts[i].text="%d + %d"%[puzzle.initial[i],puzzle.taps[i]]
		var level=puzzle.initial[i]+puzzle.taps[i]
		for j in 6: tanks[i*6+j].visible=j<level
		controls[i*2].disabled=puzzle.taps[i]==0
		controls[i*2+1].disabled=puzzle.left()==0 or level==6
		for k in 2: controls[i*2+k].modulate=Color("83989c") if controls[i*2+k].disabled else Color.WHITE
	supply.text="水源剩余    %d / %d 格"%[puzzle.left(),puzzle.budget]
	launch.text="验证第二种分法" if not puzzle.first_plan.is_empty() else "开闸引水"
	feedback.text=puzzle.feedback
	if feedback.text=="":
		feedback.text="原有水量 + 新分水量    ·    点加减调节水闸" if puzzle.first_plan.is_empty() else "第一种分法：%d、%d、%d 格。再找一种。"%puzzle.first_plan

func submit():
	if settle>0.: return
	var outcome=[]
	for i in 3: outcome.append(puzzle.initial[i]+puzzle.taps[i]+puzzle.effect[i])
	var ok=host.game.irrigate()
	host.save_answer()
	if not ok:
		refresh()
		return
	for i in 3:
		for j in 6: tanks[i*6+j].visible=j<outcome[i]
		amounts[i].text="%d 格"%outcome[i]
	exit_button.disabled=true
	feedback.text="水位达标，花开了！"
	launch.text="引水成功"
	settle=.72

func advance(dt):
	elapsed+=dt
	for i in 3:
		rain[i].position.y=2.62+.066*sin(elapsed*2.+i)
		var scale_to=1.18 if settle>0. else .52+.064*(puzzle.initial[i]+puzzle.taps[i])
		blossoms[i].scale=blossoms[i].scale.lerp(Vector3.ONE*scale_to,minf(1.,dt*10.))
		blossoms[i].rotation.z=.039*sin(elapsed*2.+i)
	if settle<=0.: return
	for j in jets.size():
		var t=fposmod((.72-settle)*1.9+(j%8)*.125,1.)
		var drop=jets[j]
		drop.visible=settle>.06
		drop.position=Vector3((floori(j/8.)-1)*2.56+.16*sin(j*4.),.84+2.75*t*(1.-t)-.16*t,.68-t*.94)
	settle=maxf(0.,settle-dt)
	if settle==0.:
		if host.game.status=="won": host.finish()
		else: refresh()
