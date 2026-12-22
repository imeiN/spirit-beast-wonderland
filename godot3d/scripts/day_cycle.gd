extends RefCounted
# 一秒探索时间对应两分钟岛上时间。菜单、对话和挑战不会消耗探索时间。
const DAWN=360.
const DUSK=1080.
var minutes=540.
var last_minute=-1
var night=0.
var lights=0.
var sky
var sun
var env
var village
var gleam
var sparks
var swarm_node
var bank=[]
var last_door=Vector3.INF

func _init(environment,source):
	env=environment
	sky=env.sky.sky_material
	sun=source

func attach(map):
	village=map if map.dawn else null
	last_door=Vector3.INF
	bank=[]
	if village:
		bank=[map.architecture,map.meadow,map.canopy,map.trees_material,map.terrain.water,map.mesh("tuft").surface_get_material(0)]
		swarm_node=add_fireflies()
		gleam=ShaderMaterial.new()
		gleam.shader=preload("res://scripts/lamplight.gdshader")
		var glass=QuadMesh.new()
		glass.size=Vector2(3.45,3.45)
		glass.material=gleam
		for door in village.village_doors:
			var at=door+Vector3.UP*village.terrain.sample(door+Vector3.FORWARD*3.34)
			for s in [-1,1]:
				var glow=village.structure(glass,at+Vector3(s*1.667,1.65,-.94))
				glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				glow.visibility_range_end=25.
				glow.visibility_range_end_margin=4.
		for local in village.residents: local.set_shift(working(),true)
	update_light()
	last_minute=int(minutes)

func working():
	return minutes>=DAWN and minutes<DUSK

func caption():
	var part="清晨" if minutes<480. else "白天" if minutes<990. else "黄昏"
	if minutes<300. or minutes>=1170.: part="夜晚"
	return "%s   %02d:%02d"%[part,int(minutes/60.),int(minutes)%60]

func skip(to):
	minutes=to
	for local in village.residents: local.set_shift(working(),true)
	last_minute=int(minutes)
	update_light()

func advance(dt,player):
	var on_duty=working()
	minutes=fposmod(minutes+dt*2.,1440.)
	if on_duty!=working():
		for local in village.residents: local.set_shift(working(),false)
	if last_minute!=int(minutes):
		last_minute=int(minutes)
		update_light()
	# 仅把最近的两座木屋传给草地着色器。
	if player.distance_squared_to(last_door)>16.:
		last_door=player
		var doors=village.village_doors.duplicate()
		doors.sort_custom(func(a,b): return a.distance_squared_to(player)<b.distance_squared_to(player))
		village.meadow.set_shader_parameter("porches",Vector4(doors[0].x,doors[0].z,doors[1].x,doors[1].z))

func update_light():
	var edge=absf(minutes-720.) if village else 0.
	night=smoothstep(328.,460.,edge)
	lights=smoothstep(310.,378.,edge)
	var gold=smoothstep(245.,355.,edge)*(1.-night)
	var tint=Vector3.ONE.lerp(Vector3(1.11,.73,.56),gold).lerp(Vector3(.238,.337,.565),night)
	for mat in bank: mat.set_shader_parameter("day_tint",tint)
	if village:
		village.architecture.set_shader_parameter("lamps",lights)
		village.meadow.set_shader_parameter("lamps",lights)
		gleam.set_shader_parameter("brightness",lights)
		swarm_node.visible=lights>0.
		sparks.set_shader_parameter("brightness",lights)
	environment_light(gold,night)

func environment_light(gold,dark):
	sun.light_color=Color.WHITE.lerp(Color("ffae69"),gold).lerp(Color("849df2"),dark)
	sun.light_energy=lerpf(.31,.135,dark)
	sun.rotation_degrees=Vector3(-46.+23.*gold,-52.+36.*gold,0.)
	env.ambient_light_color=Color("fff5ed").lerp(Color("ffccac"),gold).lerp(Color("647fd1"),dark)
	env.fog_light_color=Color("b6e5ed").lerp(Color("ffb386"),gold).lerp(Color("243661"),dark)
	sky.sky_top_color=Color("3286ce").lerp(Color("80588a"),gold).lerp(Color("101636"),dark)
	sky.sky_horizon_color=Color("ffefc8").lerp(Color("ffa454"),gold).lerp(Color("445385"),dark)
	sky.ground_horizon_color=sky.sky_horizon_color
	sky.ground_bottom_color=Color("8ddbe5").lerp(Color("273762"),dark)

func add_fireflies():
	var rng=RandomNumberGenerator.new()
	rng.seed=524
	var dots=MultiMeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(.48,.48)
	sparks=ShaderMaterial.new()
	sparks.shader=preload("res://scripts/fireflies.gdshader")
	quad.material=sparks
	var swarm=MultiMesh.new()
	swarm.transform_format=MultiMesh.TRANSFORM_3D
	swarm.mesh=quad
	var anchors=[village.spawn,village.terrain.bridge,village.sites[0],village.village_doors[0],village.village_doors[1]]
	swarm.instance_count=anchors.size()*14
	for i in swarm.instance_count:
		var point=anchors[i%anchors.size()]+Vector3(rng.randf_range(-6.,6.),0,rng.randf_range(-3.,5.))
		point.y=village.floor_height(point)+rng.randf_range(.52,1.98)
		swarm.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
	dots.multimesh=swarm
	dots.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	village.add_child(dots)
	return dots
