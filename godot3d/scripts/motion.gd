extends RefCounted

# 模型朝 +Z。脚踝距鞋底 0.16，骨长直接从模型的关节支点读取。
var body:Node3D
var chest:Node3D
var head:Node3D
var eyes:Node3D
var smile:Node3D
var mantle:Node3D
var leg_length:float
var hip_height:float
var limbs=[]
var phase=0.0
var effort=0.0
var running=0.0
var banking=0.0
var time=0.0
var previous_yaw=0.0
var previous_speed=0.
var braking=0.
var pivot=0.
var pivot_phase=0.
var pivot_direction=1.
var collect_side=0
var collecting=0.

func reset_direction():
	previous_yaw=body.rotation.y
	previous_speed=0.
	planted=[null,null]
	banking=0.
	pivot=0.

func collect(side):
	collect_side=1 if side>0 else 0
	collecting=.52

var airborne=0.0
var planted=[null,null]

func _init(actor):
	body=actor
	chest=actor.get_node("Chest")
	head=chest.get_node("Head")
	eyes=head.get_node("Eyes")
	smile=head.get_node("Smile")
	mantle=chest.get_node("Mantle")
	hip_height=chest.position.y
	for side in ["L","R"]:
		var arm=chest.get_node("Arm"+side)
		var elbow=arm.get_node("Elbow"+side)
		var hip=actor.get_node("Hip"+side)
		var knee=hip.get_node("Knee"+side)
		limbs.append({"arm":arm,"elbow":elbow,"hand":elbow.get_node("Wrist"+side),
			"hip":hip,"knee":knee,"foot":knee.get_node("Ankle"+side)})

	leg_length=-limbs[0].knee.position.y-limbs[0].foot.position.y

# 两段逆向运动学。膝盖只向前屈，鞋底在支撑期与地面平行。
func solve_leg(leg,depth,height,pitch,lateral,yaw):
	var a=-leg.knee.position.y
	var b=-leg.foot.position.y
	var vertical=leg.hip.position.y-height
	var bank=atan2(lateral,vertical)
	var down=Vector2(vertical,lateral).length()
	var length=clampf(Vector2(down,depth).length(),absf(a-b)+.001,a+b-.00001)
	var bend=acos(clampf((length*length-a*a-b*b)/(2*a*b),-1,1))
	var flex=-atan2(depth,down)-atan2(b*sin(bend),a+b*cos(bend))
	leg.hip.basis=Basis(Vector3.BACK,bank)*Basis(Vector3.RIGHT,flex)
	leg.knee.rotation.x=bend
	leg.foot.basis=(leg.hip.basis*leg.knee.basis).transposed()*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)

func pose(dt,distance,height,vertical,compression,preview,floor_at:Callable):
	time+=dt
	var speed=distance/maxf(dt,.0001)
	var stride=lerpf(.92,2.48,smoothstep(.6,4.9,speed))
	var moving=smoothstep(.02,.88,speed)
	effort=move_toward(effort,moving,dt*7.)
	running=move_toward(running,smoothstep(1.55,3.9,speed),dt*6.)
	airborne=move_toward(airborne,1. if height>0 else 0.,dt*10.)
	var turn=angle_difference(previous_yaw,body.rotation.y)
	previous_yaw=body.rotation.y
	if preview: turn=0.
	var rate=turn/maxf(dt,.001)
	var turning=smoothstep(1.4,4.7,absf(rate))*(1.-smoothstep(.45,2.,speed))*(1.-airborne)
	if turning>.12:
		pivot_direction=signf(turn)
		pivot_phase=fposmod(pivot_phase+absf(turn)/PI,1.)
	pivot=move_toward(pivot,turning,dt*9.)
	braking=lerpf(braking,clampf((previous_speed-speed)/maxf(dt*21.,.01),0.,1.)*(1.-airborne),1.-exp(-dt*12.))
	previous_speed=speed
	collecting=maxf(0.,collecting-dt)
	var reach_hand=sin(PI*collecting/.52)*(1.-airborne)
	banking=lerpf(banking,clampf(turn/maxf(dt,.001),-4.,4.)*effort,1.-exp(-dt*10.))
	if height<=0:
		phase=fposmod(phase+distance/stride,1.)
	var extent=leg_length*.477
	var duty=minf(lerpf(.58,.285,running),2.*extent*body.scale.x/stride)
	var reach=minf(extent,stride*duty*.5/body.scale.x)
	var weight=effort*(1.-airborne)*(1.-.88*compression)*(1.-pivot)
	var beat=TAU*(phase-duty*.5)
	var transfer=cos(beat)*weight
	var breath=sin(time*2.45)
	var lift=lerpf(.027,-.051,running)*cos(2.*beat)
	var pelvis=hip_height-.016+weight*(lift-.052+.014*running)-compression*.136-.035*braking-.045*pivot-.027*reach_hand
	var wave=(1.-smoothstep(.42,1.04,absf(fmod(time,5.6)-2.2))) if preview else 0.
	chest.rotation=Vector3(.16*running+.21*compression+.052*airborne,.128*transfer,-.051*transfer-.04*banking-.065*wave)
	head.rotation=Vector3(.03*breath-.62*chest.rotation.x,.096*sin(time*1.26)-chest.rotation.y*.72+.051*banking,.038*sin(time*1.68)-.64*chest.rotation.z+.072*wave)
	chest.rotation.x+=.125*reach_hand-.128*braking
	chest.rotation.y+=.125*pivot*pivot_direction
	head.rotation.x+=.13*reach_hand
	head.rotation.y+=.18*pivot*pivot_direction
	var blink=smoothstep(0.,.088,absf(fmod(time,3.89)-2.73))
	eyes.scale.y=.06+.94*blink
	eyes.position.z=(1.-blink)*.018
	# 张口时略向前移，使嘴唇贴着曲面。披肩绕肩背向后扬起。
	var grin=maxf(wave,reach_hand)
	smile.scale.y=.65+.54*grin+.18*running+.26*airborne
	smile.position.z=(1.-smile.scale.y)*.023
	mantle.rotation.x=.045+.045*breath+.38*running+.23*airborne+.096*weight*sin(2.*beat-.64)
	mantle.rotation.z=-.046*transfer-.039*banking
	for i in 2:
		var s=2*i-1
		var leg=limbs[i]
		var step=fposmod(phase+i*.5,1.)
		var swing=clampf((step-duty)/(1.-duty),0.,1.)
		var arc=sin(PI*swing)
		var z=reach*(1.-2.*step/duty) if step<duty else reach*(2.*smoothstep(.05,.94,swing)-1.)
		var pitch=arc*(.34+running*.52)*cos(swing*PI*.86)
		var up=arc*(.117+.16*running)+maxf(0,sin(pitch))*.106
		# 支撑脚锁定世界坐标，迈步或方向变化时释放。
		if step<duty and weight>.96 and absf(turn)<.018 and distance>0:
			if planted[i]==null: planted[i]=body.to_global(Vector3(leg.hip.position.x,0,z))
			z=clampf(body.to_local(planted[i]).z,-extent-.005,extent+.005)
			pelvis=minf(pelvis,.16+sqrt(maxf(.0,leg_length*leg_length-z*z)))
		else:
			planted[i]=null
		var tuck=clampf(.5+vertical*.101,0.,1.)
		var fly_z=(.21 if i==0 else -.234)*(.32+.68*tuck)
		var fly_up=(.21 if i==0 else .125)*(.44+.56*tuck)
		leg.targets=Vector3(z*weight+fly_z*airborne,.16+up*weight+fly_up*airborne,pitch*weight+.28*airborne)
		# 原地转向时双脚交替承担体重，支撑鞋保持朝向，抬脚后向前换步。
		var pivot_t=fposmod(pivot_phase+.5*i,1.)
		var angle=(.25-pivot_t)*PI if pivot_t<.5 else lerpf(-PI*.25,PI*.25,smoothstep(.5,1.,pivot_t))
		angle*=pivot_direction*pivot
		var anchor=Vector3(leg.hip.position.x,0,0)
		var offset=anchor.rotated(Vector3.UP,angle)-anchor
		leg.targets.z+=offset.z
		leg.targets.y+=.119*sin(PI*maxf(0.,pivot_t*2.-1.))*pivot
		# 两脚分别取样，上下坡时支撑脚跟随真实坡面。
		var foot_point=body.to_global(Vector3(leg.hip.position.x+offset.x,0,leg.targets.x))
		foot_point.y=0.
		var delta_y=(floor_at.call(foot_point)-body.position.y+height+.003)/body.scale.y
		var adjustment=clampf(delta_y,-.15,.15)*(1.-airborne)
		leg.targets.y+=adjustment
		if leg.targets.y<.21:
			pelvis=minf(pelvis,leg.targets.y+sqrt(maxf(.01,leg_length*leg_length-leg.targets.x*leg.targets.x-offset.x*offset.x)))
		leg.side=offset.x
		leg.yaw=angle
		# 手臂和同侧腿反相，抬手动作由肩、肘、腕分担。
		var arm_wave=wave if i==1 else 0.
		var swing_arm=-sin(beat+i*PI)*weight
		leg.arm.rotation=Vector3(.14+(.47+.43*running)*swing_arm+.49*compression+s*.67*airborne-.34*arm_wave,0,s*(.204+.024*breath+.087*running+.42*airborne+1.16*arm_wave))
		leg.elbow.rotation=Vector3(-.224-.58*running-.28*airborne-.12*maxf(0,-swing_arm),0,s*.024+arm_wave*(1.37+.239*sin(time*10.)))
		if i==collect_side:
			leg.arm.rotation.x=lerpf(leg.arm.rotation.x,-.81,reach_hand)
			leg.elbow.rotation.x=lerpf(leg.elbow.rotation.x,-.46,reach_hand)
		leg.hand.rotation.z=arm_wave*(.26+.37*sin(time*10.-.52))
	chest.position.y=pelvis+.007*breath
	for leg in limbs:
		leg.hip.position.y=pelvis
		# 落地缓冲优先于抬脚，避免脚跟撞进大腿。
		leg.targets.y=minf(leg.targets.y,pelvis-.218)
		solve_leg(leg,leg.targets.x,leg.targets.y,leg.targets.z,leg.side,leg.yaw)
