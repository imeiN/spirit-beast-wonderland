extends Node3D
# 地面以 XZ 米为坐标，岛屿与桥面共用同一份可行走边界。
const Arch=preload("res://scripts/architecture.gd")
var architecture=ShaderMaterial.new()
var sails=[]
var village_doors=[]
var walls=[]
var world:Dictionary
var terrain
var dawn
var follow_surface=false
var chapter=0
var batches={}
var shapes={}
var rng=RandomNumberGenerator.new()
var grass:Color
var foliage:Array
var sites=[]
var gate:Node3D
var token:MeshInstance3D
var pickups={}
var actors=[]
var residents=[]
var mechanic
var apprentice
const Resident=preload("res://scripts/resident.gd")
var milestones={}
var badges={}
var lit_model
var trail=[]
var world_landmarks_3d=null
const WorldLandmarksScript=preload("res://scripts/world_landmarks_3d.gd")
var weather_atmosphere_3d=null
const WeatherAtmosphereScript=preload("res://scripts/weather_atmosphere_3d.gd")

var clock=0.0
var spawn:Vector3
var ground_shadow:MeshInstance3D
var contact=ShaderMaterial.new()
var meadow=ShaderMaterial.new()
var canopy=ShaderMaterial.new()
var trees_material=ShaderMaterial.new()
var tree_bases=[]
const TreeMesh=preload("res://scripts/tree.gd")
const TREES=["oak","birch","pine"]

func point(obj):
	return Vector3(obj.x,0,obj.z)

func end(a):
	return Vector3(a[0],0,a[1])

func inside(p:Vector3):
	for isle in world.islands:
		if p.distance_to(point(isle))<isle.r-0.23: return isle.id
	for span in world.spans:
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,end(span.a),end(span.b)))<span.half: return "bridge"
	return ""

func floor_height(p:Vector3):
	var ground=terrain.sample(p)
	for site in sites:
		var r=p.distance_squared_to(site)
		if r<6.25: return lerpf(terrain.sample(site)+.13,ground,smoothstep(4.,6.25,r))
	var delta=p-terrain.bridge
	if absf(delta.x)<3.2 and absf(delta.z)<1.2 and (not dawn or dawn.unlocked("main")): return Arch.deck(delta.x/6.4+.5,.28,.123)
	for span in world.spans:
		var a=end(span.a)
		var v=end(span.b)-a
		var t=clampf((p-a).dot(v)/v.length_squared(),0.,1.)
		if p.distance_squared_to(a+v*t)<span.half*span.half: return Arch.deck(t,span.archY,.06)
	return ground

func camera_distance(focus:Vector3,offset:Vector3):
	var safe=1.
	for hut in terrain.huts:
		var delta=Vector2(hut.x-focus.x,hut.z-focus.z)
		var ray=Vector2(offset.x,offset.z)
		var t=delta.dot(ray)/ray.length_squared()
		var across=delta.distance_to(ray*t)
		if t<=0. or across>3.48: continue
		var front=t-sqrt(3.48*3.48-across*across)/ray.length()
		safe=minf(safe,maxf(.42,front-.045))
	for i in range(1,11):
		var t=i*.1
		var at=focus+offset*t
		if at.y<terrain.sample(at)+.65:
			safe=minf(safe,maxf(.42,t-.1))
			break
	return safe

func can_step(a,b):
	return inside(b)!="" and (not dawn or dawn.allows(b)) and clear_line(a,b)

func route(start:Vector3,target:Vector3):
	var path=[]
	var dest=inside(target)
	var from=inside(start)
	if dawn and dest!=from and dest not in ["","main","bridge"] and not dawn.unlocked(dest): return []
	if dawn and from=="main" and dest=="main":
		var start_west=start.x<terrain.stream(start.z)
		var end_west=target.x<terrain.stream(target.z)
		if start_west!=end_west:
			if not dawn.unlocked("main"): return []
			var side=Vector3.RIGHT*(3.42 if start_west else -3.42)
			path.append_array([terrain.bridge-side,terrain.bridge+side])
	for span in world.spans:
		var a=end(span.a)
		var b=end(span.b)
		if from==span.island and from!=dest:
			path.append_array([b,a])
		elif from=="bridge" and start.distance_to(Geometry3D.get_closest_point_to_segment(start,a,b))<span.half:
			path.append(b if dest==span.island else a)
	if dest!="main" and dest!=from:
		for span in world.spans:
			if dest==span.island and (path.is_empty() or path.back()!=end(span.b)):
				path.append_array([end(span.a),end(span.b)])
	path.append(target)
	if walls.is_empty(): return path
	var result=[]
	for stop in path:
		if clear_line(start,stop):
			result.append(stop)
		else:
			var graph=AStar3D.new()
			graph.add_point(0,start)
			graph.add_point(1,stop)
			var island=inside(stop)
			for hut in terrain.huts:
				if inside(hut)!=island: continue
				for x in [-3.04,3.04]:
					for z in [-2.81,2.81]:
						var corner=hut+Vector3(x,0,z)
						if inside(corner)==island: graph.add_point(graph.get_point_count(),corner)
			for i in graph.get_point_count():
				for j in i:
					if clear_line(graph.get_point_position(i),graph.get_point_position(j)):
						graph.connect_points(i,j)
			var detour=graph.get_point_path(0,1)
			if detour.is_empty(): return []
			result.append_array(Array(detour.slice(1)))
		start=stop
	return result

func clear_line(a,b):
	for wall in walls:
		if wall.intersects_segment(a,b)!=null: return false
	return true

func near_door(p):
	return village_doors.any(func(d):return d.distance_squared_to(p)<2.89)

func _process(delta):
	for blade in sails: blade.rotate_z(delta*.38)

func mesh(kind:String):
	if not shapes.has(kind):
		if kind=="tuft":
			shapes[kind]=make_tuft()
			return shapes[kind]
		if kind in TREES:
			shapes[kind]=TreeMesh.new().build(TREES.find(kind),foliage,trees_material)
			return shapes[kind]
		var m
		match kind:
			"shade": m=PlaneMesh.new()
			"leaf","ball":
				m=SphereMesh.new()
				m.radial_segments=12 if kind=="leaf" else 16
				m.rings=7 if kind=="leaf" else 9
			"box": m=BoxMesh.new()
			_:
				m=CylinderMesh.new()
				m.height=1
				m.radial_segments=96 if kind=="island" else 12
				if kind=="log_rim":
					m.radial_segments=128
					m.cap_top=false
				if kind=="cone": m.top_radius=0
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=0.96
		match kind:
			"shade": m.material=contact
			"leaf": m.material=canopy
			_: m.material=mat
		shapes[kind]=m
	return shapes[kind]

func put(kind:String,p:Vector3,size:Vector3,color:Color,angle=0.0):
	var cell=Vector2i.ZERO
	if kind in TREES or (kind in ["leaf","ball","log","shade","cone","tuft"] and size.length()<17.):
		cell=Vector2i(floori(p.x/28.),floori(p.z/28.))
	var key=[kind,cell]
	if not batches.has(key): batches[key]=[]
	var basis=Basis(Vector3.UP,angle)
	if follow_surface:
		var relative_y=p.y
		p.y+=terrain.sample(p)
		if kind=="shade" or (kind=="ball" and size.y<.105 and absf(relative_y)<.02):
			basis=Basis(Quaternion(Vector3.UP,terrain.slope(p)))*basis
	batches[key].append([Transform3D(basis.scaled_local(size),p),color])

func flush():
	for key in batches:
		var kind=key[0]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh(kind)
		mm.instance_count=batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i][0])
			var tint=batches[key][i][1]
			mm.set_instance_color(i,tint if kind=="tuft" else tint.srgb_to_linear())
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		if kind in TREES or kind=="leaf": inst.add_to_group("forest_geometry")
		if kind in TREES or (kind in ["leaf","ball","log","shade","cone","tuft"] and key[1]!=Vector2i.ZERO):
			inst.visibility_range_end=39. if kind=="tuft" else 78.
		if kind in ["leaf","ball","box","shade","grass","tuft","island","log_rim"]: inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
	batches.clear()

func prop(parent,kind,p,size,color):
	var o=MeshInstance3D.new()
	o.mesh=mesh(kind)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.75
	o.material_override=mat
	o.position=p
	o.scale=size
	parent.add_child(o)
	return o

func river_bank(p:Vector3,margin:float):
	return terrain.bank_distance(p)<margin

func tree(p:Vector3,h:float,variant=-1):
	if river_bank(p,.94): return
	var close=p.distance_to(Geometry3D.get_closest_point_to_segment(p,spawn,sites[0]))
	if close<4.2 or terrain.huts.any(func(hut):return p.distance_to(hut)<5.9): return
	if tree_bases.any(func(base):return base.distance_squared_to(p)<12.25): return
	for bridge in world.spans:
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,end(bridge.a),end(bridge.b)))<bridge.half+2.3: return
	var seed_value=absf(sin(p.x*73.61+p.z*28.143)*51.87)
	if variant<0: variant=int(seed_value)%3
	var height=minf(h,lerpf(4.36,6.68,smoothstep(4.5,13.,close)))
	put(TREES[variant],p,Vector3.ONE*height,Color.WHITE,seed_value)
	put("shade",p+Vector3.UP*.023,Vector3(.398*height,1,.334*height),Color(1,1,1,.39))
	tree_bases.append(p)

func set_focus(position_world:Vector3):
	architecture.set_shader_parameter("focus",position_world)
	canopy.set_shader_parameter("focus",position_world)
	trees_material.set_shader_parameter("focus",position_world)

func bloom(p:Vector3,i:int):
	var color=[Color("ffc247"),Color("fff7e5"),Color("ff7982"),Color("ae89fd")][i%4]
	var scale_factor=.62+.47*absf(sin(i*23.31))
	var center=p+Vector3.UP*.34*scale_factor
	put("log",p+Vector3.UP*.158*scale_factor,Vector3(.025,.334*scale_factor,.025),Color("347d50"))
	for s in [-1,1]:
		var leaf=Vector3(.069*s,.105,.043*s)
		put("leaf",p+leaf,Vector3(.21,.1,.114),Color("60a749"),-.46)
	for j in 5:
		var a=j*TAU/5
		put("ball",center+Vector3(cos(a),sin(a)*.72,-sin(a)*.69)*.083*scale_factor,Vector3(.115,.111,.11)*scale_factor,color)
	put("ball",center+Vector3(0,.025,.033),Vector3.ONE*.098*scale_factor,Color("ffa929"))
	put("shade",p+Vector3.UP*.022,Vector3(.32,1,.29),Color(1,1,1,.43))

func scatter(center:Vector3,r:float):
	for i in 260:
		var p=center+Vector3(rng.randf_range(-r,r),0,rng.randf_range(-r,r))
		if p.distance_to(center)>r-3 or p.distance_to(Geometry3D.get_closest_point_to_segment(p,spawn,sites[0]))<5.0: continue
		if absf(p.x+.135*p.z)<4 and center==Vector3.ZERO: continue
		if sites.any(func(q):return q.distance_to(p)<4.5): continue
		if terrain.huts.any(func(hut):return p.distance_squared_to(hut)<22.): continue
		var h=rng.randf_range(3.5,7.5)
		if i<115: tree(p,h)
		else:
			if river_bank(p,1.): continue
			put("leaf",p,Vector3(h*.31,h*.19,h*.29),foliage[0])
			put("shade",p+Vector3.UP*.021,Vector3(h*.22,1,h*.21),Color(1,1,1,.5))
	for i in 440:
		var p=center+Vector3(rng.randf_range(-r,r),.13,rng.randf_range(-r,r))
		if p.distance_to(center)>r-1 or p.distance_to(spawn)<6: continue
		if terrain.huts.any(func(hut):return p.distance_squared_to(hut)<22.): continue
		var tint=[Color("ffbb47"),Color("fff7dd"),Color("ff8291")][i%3]
		for j in 3:
			var q=p+Vector3(j*.24,0,sin(j*3.6)*.74)
			if river_bank(q,.1) or sites.any(func(site):return q.distance_squared_to(site)<10.): continue
			put("leaf",q,Vector3(.15,.35,.14),Color("66a452"))
			put("leaf",q+Vector3.UP*.18,Vector3(.21,.18,.22),tint)

func structure(model,at:Vector3,angle=0.):
	var node=MeshInstance3D.new()
	node.mesh=model
	node.position=at
	node.rotation.y=angle
	node.visibility_range_end=96.
	add_child(node)
	return node

func build_bridge(a,b,half,rise,edge,river,paints):
	var builder=Arch.new(chapter)
	builder.bridge(a.distance_to(b),half,rise,edge,river,paints)
	return structure(builder.finish(architecture),a,atan2(b.x-a.x,b.z-a.z))

func prototype(kind):
	var builder=Arch.new(chapter)
	match kind:
		"cottage": builder.cottage()
		"mill","beacon": builder.tower(kind=="beacon")
		"sails": builder.sails()
		"waypoint": builder.waypoint()
		"trial","npc": builder.portal(kind=="trial")
	return builder.finish(architecture)

func build(book):
	world=book.ch.world
	chapter=int(book.state.chapter)
	rng.seed=291+int(book.state.chapter)
	grass=[Color("80bb62"),Color("c7b758"),Color("5fbe91")][int(book.state.chapter)]
	foliage=[[Color("28846a"),Color("8fbe49"),Color("5aa74a")],[Color("d47352"),Color("ffca52"),Color("ed9356")],[Color("399e94"),Color("80dcb9"),Color("5bbec5")]][int(book.state.chapter)]
	for i in book.ch.mainline.size(): sites.append(point(book.stage(i)))
	spawn=Vector3(-12,0,-21) if book.state.chapter==0 else Vector3(-10,0,9)
	meadow.shader=preload("res://scripts/meadow.gdshader")
	meadow.set_shader_parameter("start",Vector2(spawn.x,spawn.z))
	meadow.set_shader_parameter("goal",Vector2(sites[0].x,sites[0].z))
	meadow.set_shader_parameter("lawn",grass)
	trees_material.shader=preload("res://scripts/tree.gdshader")
	canopy.shader=preload("res://scripts/canopy.gdshader")
	contact.shader=preload("res://scripts/contact.gdshader")
	ground_shadow=MeshInstance3D.new()
	ground_shadow.mesh=mesh("shade")
	ground_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_shadow)
	architecture.shader=preload("res://scripts/architecture.gdshader")
	terrain=preload("res://scripts/terrain.gd").new(world,chapter,sites,meadow,book.ch.acorns)
	follow_surface=true
	tree(spawn+Vector3(-6.82,0,-5.55 if book.state.chapter==0 else -2.8),4.56,0)
	tree(spawn+Vector3(6.34,0,-5.84),4.24,1)
	for isle in world.islands:
		var c=point(isle)
		var d=isle.r*2
		follow_surface=false
		terrain.island(self,c,int(isle.r))
		put("log_rim",c-Vector3.UP*.59,Vector3(d,1.18,d),grass.darkened(.23))
		for i in 4:
			put("island",c-Vector3.UP*(3.0+i*4),Vector3(d-i*12,4.1,d-i*12),Color("bc8762").darkened(i*.07))
		follow_surface=true
		scatter(c,isle.r)
		grassland(c,isle.r)
	follow_surface=false
	var spans={}
	for span in world.spans:
		var paints=[Color.hex((int(span.deckA)<<8)|255),Color.hex((int(span.deckB)<<8)|255)]
		spans[span.island]=build_bridge(end(span.a),end(span.b),span.half,span.archY,.06,false,paints)
	terrain.creek(self)
	var bank=Vector3.RIGHT*3.2
	var river=build_bridge(terrain.bridge-bank,terrain.bridge+bank,1.12,.28,.123,true,[Color("cc9159"),Color("dfab71")])
	follow_surface=true
	riverside()
	follow_surface=false
	var decor={}
	var emblem=Arch.new(chapter)
	emblem.landmark("lit")
	lit_model=emblem.finish(architecture)
	var portals=[prototype("npc"),prototype("trial")]
	for i in sites.size():
		structure(portals[int(book.ch.mainline[i].has("trial"))],sites[i]+Vector3.UP*terrain.sample(sites[i]))
	for i in sites.size():
		var spec=book.stage(i)
		var flag=book.ch.mainline[i].flag
		milestones[flag]=sites[i]+Vector3.UP*terrain.sample(sites[i])
		if spec.motif in ["classify","complete","bridge","tune","memory","constellation"]:
			if not decor.has(spec.motif):
				var art=Arch.new(chapter)
				art.landmark(spec.motif)
				decor[spec.motif]=art.finish(architecture)
			structure(decor[spec.motif],milestones[flag])
		if book.state.flags.has(flag): mark_complete(flag)
		if not spec.has("npc"): continue
		var npc=preload("res://scripts/creature.gd").make(spec.npc)
		add_child(npc)
		npc.position=sites[i]+Vector3.UP*(.134+terrain.sample(sites[i]))
		npc.scale=Vector3.ONE*(1.0 if spec.npc=="boss" else .68)
		npc.time=i*.82
		if chapter==0 and flag in ["bridge_repaired","mine_spun"]:
			if flag=="mine_spun": mechanic=npc
			residents.append(Resident.new(self,book.state.flags,npc,flag,"河狸木匠" if npc.species=="beaver" else "发条小狸猫",sites[i]))
		else:
			if chapter==0 and flag=="mechcoon_met": apprentice=npc
			actors.append(npc)
	if chapter==0:
		dawn=preload("res://scripts/dawn.gd").new()
		add_child(dawn)
		dawn.assemble(self,book,river,spans)
	var models={}
	for i in terrain.huts.size():
		var hut=terrain.huts[i]
		var kind=terrain.hut_types[i]
		if not models.has(kind): models[kind]=prototype(kind)
		var at=hut+Vector3.UP*terrain.sample(hut)
		structure(models[kind],at)
		walls.append(AABB(hut-Vector3(2.77,1,2.5),Vector3(5.54,2,5.)))
		put("shade",at+Vector3.UP*.023,Vector3(4.05,1.,3.43),Color(1,1,1,.65))
		if kind=="mill":
			if not models.has("sails"): models.sails=prototype("sails")
			sails.append(structure(models.sails,at+Vector3(0,4.82,2.78)))
		if kind=="cottage":
			village_doors.append(hut+Vector3.BACK*3.34)
			for j in 5:
				var step=hut+Vector3(.09*sin(j*2.),0,2.63+j*.55)
				put("ball",step+Vector3.UP*terrain.sample(step),Vector3(1.18,.12,.53),Color("dec69f"))
	if dawn:
		sync_mechanic()
		for i in 2:
			var villager=preload("res://scripts/creature.gd").make(["sheep","deer"][i])
			add_child(villager)
			villager.scale=Vector3.ONE*.68
			villager.time=i*1.32
			residents.append(Resident.new(self,book.state.flags,villager,["boss_defeated","altar_lit"][i],["果农小羊","花匠小鹿"][i],village_doors[i]))
	terrain.skyline(self)
	for i in 40:
		var angle=i*.157
		var p=Vector3(cos(angle),0,sin(angle))*rng.randf_range(145,183)
		if i%4!=0: continue
		for j in 4:
			put("leaf",p*.47+Vector3(j*4,17+5*sin(j+angle*5),0),Vector3(12,7,11),Color("fffffa"))
	follow_surface=true
	# 入口两侧的树丛与灯笼避开行走路线，给近景留出层次。
	for s in [-1,1]:
		for j in 10:
			var p=spawn+Vector3(s*(5.75+.63*sin(j*2.3)),0,-8+j*.89)
			if river_bank(p,.91) or tree_bases.any(func(base):return base.distance_to(p)<1.06): continue
			put("leaf",p,Vector3(1.86,.98,1.77),foliage[j%3])
			put("shade",p+Vector3.UP*.024,Vector3(1.58,1,1.4),Color(1,1,1,.63))
			for k in 3:
				var cap=p+Vector3(-s*(.88+k*.198),.24-.049*k,.23*k)
				var scale_factor=1.-.18*k
				put("log",cap-Vector3.UP*.136,Vector3(.125,.256,.125)*scale_factor,Color("ffdfab"))
				put("ball",cap,Vector3(.41,.255,.41)*scale_factor,Color("ec6445"))
				for m in 3:
					put("ball",cap+Vector3(.102*cos(m*2),.105,.104*sin(m*2))*scale_factor,Vector3.ONE*.064*scale_factor,Color("fff7db"))
		var path=(sites[0]-spawn).normalized()
		var lantern=spawn.lerp(sites[0],.56)+path.cross(Vector3.UP)*s*2.06
		put("shade",lantern+Vector3.UP*.021,Vector3(.7,1,.67),Color(1,1,1,.68))
		put("log",lantern+Vector3.UP*.61,Vector3(.142,1.22,.142),Color("5c3830"))
		put("log",lantern+Vector3.UP*.15,Vector3(.36,.3,.36),Color("ad6b3a"))
		for h in [1.12,1.59]: put("log",lantern+Vector3.UP*h,Vector3(.475,.081,.475),Color("734134"))
		put("ball",lantern+Vector3.UP*1.36,Vector3(.44,.53,.44),Color("ffcd51"))
		put("cone",lantern+Vector3.UP*1.76,Vector3(.719,.315,.719),Color("197770"))
		put("ball",lantern+Vector3.UP*1.94,Vector3.ONE*.111,Color("ffbf42"))
	for i in 245:
		var p=spawn+Vector3(rng.randf_range(-6,6),0,rng.randf_range(-10,4))
		var d=p.distance_to(Geometry3D.get_closest_point_to_segment(p,spawn,sites[0]))
		if d<1.67 or river_bank(p,.21) or sites.any(func(site):return p.distance_squared_to(site)<10.): continue
		if i%3==0: bloom(p,i)
		else:
			for j in 3:
				var h=rng.randf_range(.08,.26)
				put("tuft",p+Vector3(.068*j,0,sin(j)*.09),Vector3(.16,h,.16),grass.darkened(.17),i)
	for i in 40:
		var t=i/40.0
		var p=spawn.lerp(sites[0],t)
		var edge=(sites[0]-spawn).normalized().cross(Vector3.UP)
		p+=edge*(sin(t*TAU)*.45+(1.16+.14*sin(i*7))*(1 if i%2 else -1))
		put("ball",p,Vector3(.23,.086,.17)*rng.randf_range(.62,1.53),Color("d4b488"),i)
	flush()
	for i in book.ch.acorns.size():
		var k=book.ch.id+"_"+str(i)
		if book.state.collected.has(k): continue
		var nut=prop(self,"ball",point(book.ch.acorns[i])+Vector3.UP*(.58+floor_height(point(book.ch.acorns[i]))),Vector3(.5,.58,.5),Color("f8af39"))
		prop(nut,"log",Vector3.UP*.31,Vector3(1.07,.34,1.07),Color("935526"))
		pickups[k]=nut
	gate=Node3D.new()
	add_child(gate)
	token=MeshInstance3D.new()
	token.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	token.mesh=prototype("waypoint")
	gate.add_child(token)
	for i in 10:
		trail.append(prop(self,"ball",Vector3.ZERO,Vector3(.21,.12,.21),Color("ffed84")))
	world_landmarks_3d=WorldLandmarksScript.new()
	world_landmarks_3d.name="WorldLandmarks3D"
	add_child(world_landmarks_3d)
	world_landmarks_3d.build_for_chapter(self,book,int(book.state.chapter))
	weather_atmosphere_3d=WeatherAtmosphereScript.new()
	weather_atmosphere_3d.name="WeatherAtmosphere3D"
	add_child(weather_atmosphere_3d)
	weather_atmosphere_3d.sync_from_book(book)

func mark_complete(flag):
	if milestones.has(flag) and not badges.has(flag):
		badges[flag]=structure(lit_model,milestones[flag])
		if dawn:
			dawn.changed(flag)
			if flag=="mechcoon_met":
				sync_mechanic()
				for local in residents:
					if local.actor==mechanic: local.set_shift(local.on_shift,true)

func sync_mechanic():
	mechanic.visible=dawn.flags.has("mechcoon_met")
	apprentice.visible=not mechanic.visible

func nearby(p):
	var closest=null
	var best=4.44*4.44
	for local in residents:
		var at=local.actor.position
		at.y=0.
		var d=p.distance_squared_to(at)
		if local.actor.visible and d<best and clear_line(p,at):
			closest=local
			best=d
	return closest

func animate_locals(p,dt):
	for local in residents: local.tick(p,dt)
	for npc in actors:
		if not npc.visible: continue
		var delta=p-npc.position
		if delta.length_squared()>225.:
			npc.near=false
			continue
		var close=delta.length_squared()<25.
		if close and not npc.near: npc.pulse=1.
		npc.near=close
		npc.rotation.y=lerp_angle(npc.rotation.y,atan2(delta.x,delta.z),minf(1,dt*6))
		npc.animate(dt)
		if npc.species in ["whale","dolphin","lanternfish","boss","seahorse"]:
			npc.position.y=terrain.sample(npc.position)+.32+.095*sin(npc.time*2.)

func guide(p,goal,dt):
	clock+=dt
	gate.position=goal+Vector3.UP*floor_height(goal)
	token.rotation.z=.11*sin(clock*1.7)
	token.position.y=4+.16*sin(clock*3)
	for i in trail.size():
		var d=(i+fmod(clock*1.65,1.0))*.97+1
		trail[i].visible=d<p.distance_to(goal)
		var marker=p.move_toward(goal,d)
		trail[i].position=marker+Vector3.UP*(floor_height(marker)+.23+.07*sin(clock*4+i))

func make_tuft():
	var vertices=PackedVector3Array()
	var indices=PackedInt32Array()
	for i in 6:
		var side=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p=side.cross(Vector3.UP)*(.12+i*.057)
		var lean=side*(.09+.12*sin(i))
		var base=vertices.size()
		var half=side*.104
		var mid=p+Vector3.UP*.46+lean
		vertices.append_array([p-half,p+half,mid-half*.61,mid+half*.61,p+Vector3.UP*(.87+.13*sin(i))+lean*2.])
		for k in [0,1,2,1,3,2,2,3,4]: indices.append(base+k)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=indices
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/blades.gdshader")
	m.surface_set_material(0,mat)
	return m

func grassland(center,r):
	var patch=RandomNumberGenerator.new()
	patch.seed=445+int(center.x*20+center.z)
	for i in int(r*r*.46):
		var p=center+Vector3(patch.randf_range(-r,r),0,patch.randf_range(-r,r))
		if p.distance_to(center)>r-1.4 or river_bank(p,.56): continue
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,spawn,sites[0]))<1.65: continue
		if sites.any(func(site):return p.distance_squared_to(site)<7.): continue
		if terrain.huts.any(func(hut):return p.distance_squared_to(hut)<22.): continue
		var lush=sin(p.x*.54)+cos(p.z*.65)
		var size=patch.randf_range(.14,.29)+.058*lush
		for j in (4 if lush>.4 else 1):
			var q=p+Vector3(cos(2.4*j),0,sin(2.4*j))*.22*j
			put("tuft",q,Vector3(.33,size,.33),grass.darkened(patch.randf_range(.04,.28)),j+i)

func riverside():
	var stones=[Color("817f72"),Color("97978b"),Color("bba88a"),Color("727d84")]
	for i in 470:
		var z=rng.randf_range(6.-terrain.radius,terrain.radius-6.)
		if absf(z-terrain.bridge.z)<1.57: continue
		var side=1 if i%2==0 else -1
		var p=Vector3(terrain.stream(z)+side*(terrain.width(z)+rng.randf_range(-.37,.61)),0,z)
		var r=rng.randf_range(.134,.62)
		put("ball",p,Vector3(r,r*.61,r*.87),stones[i%4],i)
		if i%4 not in [0,1] or i%5!=0: continue
		p.x+=side*.69
		for j in 4:
			put("tuft",p+Vector3(0,0,j*.12),Vector3(.41,.34+.31*absf(sin(i+j)),.41),grass.darkened(.23),i+j)
		if i%3!=0:
			put("log",p+Vector3.UP*.35,Vector3(.026,.79,.026),Color("779447"))
			put("ball",p+Vector3.UP*.73,Vector3(.086,.291,.086),Color("a45230"))
