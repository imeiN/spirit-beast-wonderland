extends Node3D
# 地面以 XZ 米为坐标，岛屿与桥面共用同一份可行走边界。
const Arch=preload("res://scripts/architecture.gd")
const HERO_RADIUS=0.42
var architecture=ShaderMaterial.new()
var sails=[]
var village_doors=[]
var walls=[]
var solid_cylinders=[]
var solid_cyl_grid={}
var solid_boxes=[]
var landmark_cylinders=[]
var landmark_boxes=[]
var _last_hit_normal:Vector3=Vector3.ZERO
var _acorn_spots:Array=[]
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

func _ray_circle_safe(focus:Vector3,ray:Vector2,ray_len:float,ray_len2:float,cx:float,cz:float,rad:float,safe:float)->float:
	var delta=Vector2(cx-focus.x,cz-focus.z)
	var t=delta.dot(ray)/ray_len2
	var across=delta.distance_to(ray*t)
	if t<=0. or across>rad: return safe
	var front=t-sqrt(rad*rad-across*across)/ray_len
	return minf(safe,maxf(.42,front-.045))

func camera_distance(focus:Vector3,offset:Vector3):
	var safe=1.
	var ray=Vector2(offset.x,offset.z)
	var ray_len2=maxf(0.0001,ray.length_squared())
	var ray_len=sqrt(ray_len2)
	for hut in terrain.huts:
		safe=_ray_circle_safe(focus,ray,ray_len,ray_len2,hut.x,hut.z,3.48,safe)
	# 高大实心建筑盒与石柱（矿洞岩壁、集市摊棚、秘境石柱等）由相机弹簧臂平滑避让，避免穿墙或挖洞擦除
	for box_list in [solid_boxes,landmark_boxes]:
		for bx in box_list:
			if float(bx.h)<1.5 or str(bx.tag)=="cottage": continue
			var cx=(float(bx.min_x)+float(bx.max_x))*.5
			var cz=(float(bx.min_z)+float(bx.max_z))*.5
			var rad=maxf(float(bx.max_x)-cx,float(bx.max_z)-cz)+.45
			safe=_ray_circle_safe(focus,ray,ray_len,ray_len2,cx,cz,rad,safe)
	for cy in landmark_cylinders:
		if float(cy.h)<2.0: continue
		safe=_ray_circle_safe(focus,ray,ray_len,ray_len2,float(cy.x),float(cy.z),float(cy.r)+.40,safe)
	for i in range(1,11):
		var t=i*.1
		var at=focus+offset*t
		if at.y<terrain.sample(at)+.65:
			safe=minf(safe,maxf(.42,t-.1))
			break
	return safe

func _cyl_cell(x:float,z:float)->Vector2i:
	return Vector2i(floori(x*0.125),floori(z*0.125))

func _rebuild_cyl_grid():
	solid_cyl_grid.clear()
	for cy in solid_cylinders:
		var ck=_cyl_cell(float(cy.x),float(cy.z))
		if not solid_cyl_grid.has(ck):
			solid_cyl_grid[ck]=[]
		solid_cyl_grid[ck].append(cy)

func add_solid_cylinder(p:Vector3,r:float,h:float,tag:String="prop"):
	var rec={"x":p.x,"z":p.z,"r":r,"h":h,"tag":tag}
	solid_cylinders.append(rec)
	var ck=_cyl_cell(p.x,p.z)
	if not solid_cyl_grid.has(ck):
		solid_cyl_grid[ck]=[]
	solid_cyl_grid[ck].append(rec)

func add_solid_box(center:Vector3,half_x:float,half_z:float,h:float,tag:String="box"):
	solid_boxes.append({
		"min_x":center.x-half_x,"max_x":center.x+half_x,
		"min_z":center.z-half_z,"max_z":center.z+half_z,
		"h":h,"tag":tag
	})

func clear_landmark_colliders():
	landmark_cylinders.clear()
	landmark_boxes.clear()

func add_landmark_cylinder(p:Vector3,r:float,h:float,tag:String="landmark"):
	landmark_cylinders.append({"x":p.x,"z":p.z,"r":r,"h":h,"tag":tag})

func add_landmark_box(center:Vector3,half_x:float,half_z:float,h:float,tag:String="landmark"):
	landmark_boxes.append({
		"min_x":center.x-half_x,"max_x":center.x+half_x,
		"min_z":center.z-half_z,"max_z":center.z+half_z,
		"h":h,"tag":tag
	})

func _push_out_box(p:Vector3,box:Dictionary,radius:float)->Vector3:
	var cx=clampf(p.x,float(box.min_x),float(box.max_x))
	var cz=clampf(p.z,float(box.min_z),float(box.max_z))
	var dx=p.x-cx
	var dz=p.z-cz
	var d2=dx*dx+dz*dz
	if d2>=radius*radius:
		return Vector3.INF
	if d2>0.000001:
		var d=sqrt(d2)
		var nx=dx/d
		var nz=dz/d
		_last_hit_normal=Vector3(nx,0.,nz)
		return Vector3(cx+nx*radius,0.,cz+nz*radius)
	var left_d=p.x-float(box.min_x)
	var right_d=float(box.max_x)-p.x
	var top_d=p.z-float(box.min_z)
	var bot_d=float(box.max_z)-p.z
	var m=minf(minf(left_d,right_d),minf(top_d,bot_d))
	if m==left_d:
		_last_hit_normal=Vector3(-1.,0.,0.)
		return Vector3(float(box.min_x)-radius,0.,p.z)
	if m==right_d:
		_last_hit_normal=Vector3(1.,0.,0.)
		return Vector3(float(box.max_x)+radius,0.,p.z)
	if m==top_d:
		_last_hit_normal=Vector3(0.,0.,-1.)
		return Vector3(p.x,0.,float(box.min_z)-radius)
	_last_hit_normal=Vector3(0.,0.,1.)
	return Vector3(p.x,0.,float(box.max_z)+radius)

func _push_out_cyl(p:Vector3,ox:float,oz:float,orad:float,radius:float,move_dir:Vector3,allow_nudge:bool)->Vector3:
	var min_d=orad+radius
	var dx=p.x-ox
	var dz=p.z-oz
	var d2=dx*dx+dz*dz
	if d2>=min_d*min_d:
		return Vector3.INF
	var nx=0.
	var nz=1.
	if d2>0.000001:
		var d=sqrt(d2)
		nx=dx/d
		nz=dz/d
	elif move_dir.length_squared()>0.0001:
		var m=move_dir.normalized()
		nx=-m.x
		nz=-m.z
	var out_p=Vector3(ox+nx*min_d,0.,oz+nz*min_d)
	if allow_nudge and move_dir.length_squared()>0.0001:
		var m2=move_dir.normalized()
		if (m2.x*nx+m2.z*nz)<-0.30:
			# 取与前进方向 m2 同向的切向量，按单帧位移线性滑行（帧率无关）
			var dot_t=-nz*m2.x+nx*m2.z
			var sign_t=1. if dot_t>=0. else -1.
			var tx=-nz*sign_t
			var tz=nx*sign_t
			var slip=minf(0.20,move_dir.length()*0.88)
			out_p+=Vector3(tx,0.,tz)*slip
			var rdx=out_p.x-ox
			var rdz=out_p.z-oz
			var rd=maxf(0.0001,sqrt(rdx*rdx+rdz*rdz))
			out_p=Vector3(ox+(rdx/rd)*min_d,0.,oz+(rdz/rd)*min_d)
	_last_hit_normal=Vector3(nx,0.,nz)
	return out_p

func _walkable_ground(p:Vector3,unlocked_cache:Dictionary={},emit_alert:bool=false)->bool:
	if inside(p)=="": return false
	if not dawn: return true
	if emit_alert: return dawn.allows(p)
	return dawn.allows_point(p,unlocked_cache)

func hits_static_obstacle(p:Vector3,altitude:float=0.,radius:float=HERO_RADIUS)->bool:
	for box_list in [solid_boxes,landmark_boxes]:
		for bx in box_list:
			if altitude>=float(bx.h): continue
			var cx=clampf(p.x,float(bx.min_x),float(bx.max_x))
			var cz=clampf(p.z,float(bx.min_z),float(bx.max_z))
			if (p.x-cx)*(p.x-cx)+(p.z-cz)*(p.z-cz)<radius*radius:
				return true
	var ck0=_cyl_cell(p.x,p.z)
	for dz in range(-1,2):
		for dx in range(-1,2):
			var bucket=solid_cyl_grid.get(Vector2i(ck0.x+dx,ck0.y+dz),null)
			if bucket==null: continue
			for cy in bucket:
				if altitude>=float(cy.h): continue
				var lim=float(cy.r)+radius
				var ddx=p.x-float(cy.x)
				var ddz=p.z-float(cy.z)
				if ddx*ddx+ddz*ddz<lim*lim:
					return true
	for cy in landmark_cylinders:
		if altitude>=float(cy.h): continue
		var lim=float(cy.r)+radius
		var dx=p.x-float(cy.x)
		var dz=p.z-float(cy.z)
		if dx*dx+dz*dz<lim*lim:
			return true
	return false

# 实体 3D 物理位移解算器：边界沿岸滑行 + 盒体/圆柱/动态居民灵兽迭代推离 + 跳跃越障
func resolve_move(from:Vector3,desired:Vector3,altitude:float=0.,radius:float=HERO_RADIUS,allow_tangent_nudge:bool=false,include_dynamic:bool=true,emit_alert:bool=true)->Dictionary:
	var target=Vector3(desired.x,0.,desired.z)
	var start=Vector3(from.x,0.,from.z)
	var move_dir=target-start
	var hit=false
	var hit_normal=Vector3.ZERO
	if not _walkable_ground(target,{},emit_alert):
		hit=true
		var sx=Vector3(target.x,0.,start.z)
		var sz=Vector3(start.x,0.,target.z)
		if _walkable_ground(sx,{},false): target=sx
		elif _walkable_ground(sz,{},false): target=sz
		else: return {"pos":start,"hit":true,"normal":-move_dir.normalized() if move_dir.length_squared()>0.0001 else Vector3.ZERO}
	var resolved=target
	for _pass in 3:
		var moved=false
		for box_list in [solid_boxes,landmark_boxes]:
			for bx in box_list:
				if altitude>=float(bx.h): continue
				var pushed=_push_out_box(resolved,bx,radius)
				if pushed.is_finite():
					resolved=pushed
					hit=true
					hit_normal=_last_hit_normal
					moved=true
		var ck_r=_cyl_cell(resolved.x,resolved.z)
		for dz in range(-1,2):
			for dx in range(-1,2):
				var bucket=solid_cyl_grid.get(Vector2i(ck_r.x+dx,ck_r.y+dz),null)
				if bucket==null: continue
				for cy in bucket:
					if altitude>=float(cy.h): continue
					var pushed_c=_push_out_cyl(resolved,float(cy.x),float(cy.z),float(cy.r),radius,move_dir,allow_tangent_nudge)
					if pushed_c.is_finite():
						resolved=pushed_c
						hit=true
						hit_normal=_last_hit_normal
						moved=true
		for cy in landmark_cylinders:
			if altitude>=float(cy.h): continue
			var pushed_l=_push_out_cyl(resolved,float(cy.x),float(cy.z),float(cy.r),radius,move_dir,allow_tangent_nudge)
			if pushed_l.is_finite():
				resolved=pushed_l
				hit=true
				hit_normal=_last_hit_normal
				moved=true
		# 动态实体：NPC、常驻居民、野生巡游灵兽（保持个人空间避免穿进身体）
		if include_dynamic and altitude<1.5:
			for npc in actors:
				if npc==null or not is_instance_valid(npc) or not npc.visible: continue
				var np:Vector3=npc.position
				var nr=0.46 if npc.species=="boss" else 0.34
				var pushed_n=_push_out_cyl(resolved,np.x,np.z,nr,radius,move_dir,true)
				if pushed_n.is_finite():
					resolved=pushed_n
					hit=true
					hit_normal=_last_hit_normal
					moved=true
			for local in residents:
				if local==null or local.actor==null or not is_instance_valid(local.actor) or not local.actor.visible: continue
				var lp:Vector3=local.actor.position
				var pushed_r=_push_out_cyl(resolved,lp.x,lp.z,0.34,radius,move_dir,true)
				if pushed_r.is_finite():
					resolved=pushed_r
					hit=true
					hit_normal=_last_hit_normal
					moved=true
			if world_landmarks_3d!=null and is_instance_valid(world_landmarks_3d):
				for w in world_landmarks_3d.wild_actors:
					var wp:Vector3=w.pos
					var pushed_w=_push_out_cyl(resolved,wp.x,wp.z,0.34,radius,move_dir,true)
					if pushed_w.is_finite():
						resolved=pushed_w
						hit=true
						hit_normal=_last_hit_normal
						moved=true
		if not moved:
			break
	if not _walkable_ground(resolved,{},false):
		return {"pos":start,"hit":true,"normal":hit_normal}
	# 防窄缝夹穿：若推离后仍侵入静态实心体，且起点原本合法，则回退至起点绝不挤进树干或墙体
	if hit and hits_static_obstacle(resolved,altitude,radius*0.82) and not hits_static_obstacle(start,altitude,radius*0.82):
		return {"pos":start,"hit":true,"normal":hit_normal}
	return {"pos":resolved,"hit":hit,"normal":hit_normal}

func can_step(a,b):
	return _walkable_ground(b,{},false) and clear_line(a,b) and not hits_static_obstacle(b,0.,HERO_RADIUS*0.85)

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
	if walls.is_empty(): return _refine_route_obstacles(start,path)
	var result=[]
	var start0=start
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
	return _refine_route_obstacles(start0,result)

func _stamp_box_on_grid(grid:AStarGrid2D,min_gx:int,min_gz:int,gw:int,gh:int,cell:float,bx:Dictionary,pad:float):
	var x0=clampi(floori((float(bx.min_x)-pad-float(min_gx))/cell),0,gw-1)
	var x1=clampi(ceili((float(bx.max_x)+pad-float(min_gx))/cell),0,gw-1)
	var z0=clampi(floori((float(bx.min_z)-pad-float(min_gz))/cell),0,gh-1)
	var z1=clampi(ceili((float(bx.max_z)+pad-float(min_gz))/cell),0,gh-1)
	for gz in range(z0,z1+1):
		for gx in range(x0,x1+1):
			grid.set_point_solid(Vector2i(gx,gz),true)

func _stamp_cyl_on_grid(grid:AStarGrid2D,min_gx:int,min_gz:int,gw:int,gh:int,cell:float,ox:float,oz:float,rad:float):
	var x0=clampi(floori((ox-rad-float(min_gx))/cell),0,gw-1)
	var x1=clampi(ceili((ox+rad-float(min_gx))/cell),0,gw-1)
	var z0=clampi(floori((oz-rad-float(min_gz))/cell),0,gh-1)
	var z1=clampi(ceili((oz+rad-float(min_gz))/cell),0,gh-1)
	var r2=rad*rad
	for gz in range(z0,z1+1):
		var wz=float(min_gz)+float(gz)*cell
		for gx in range(x0,x1+1):
			var wx=float(min_gx)+float(gx)*cell
			var dx=wx-ox
			var dz=wz-oz
			if dx*dx+dz*dz<=r2:
				grid.set_point_solid(Vector2i(gx,gz),true)

func _segment_clear_of_obstacles(a:Vector3,b:Vector3,pad:float=HERO_RADIUS+0.08,unlocked_cache:Dictionary={})->bool:
	if not clear_line(a,b): return false
	var abx=b.x-a.x
	var abz=b.z-a.z
	var ab2=abx*abx+abz*abz
	if ab2<0.0001: return true
	var steps=maxi(2,ceili(sqrt(ab2)/0.7))
	for i in range(1,steps):
		var t=float(i)/float(steps)
		var p=Vector3(a.x+abx*t,0.,a.z+abz*t)
		if not _walkable_ground(p,unlocked_cache,false): return false
		if hits_static_obstacle(p,0.,pad): return false
	return true

func _astar_detour_segment(sa:Vector3,sb:Vector3,unlocked_cache:Dictionary={})->Array:
	if _segment_clear_of_obstacles(sa,sb,HERO_RADIUS+0.08,unlocked_cache):
		return [sb]
	var min_x=floori(minf(sa.x,sb.x))-12
	var max_x=ceili(maxf(sa.x,sb.x))+12
	var min_z=floori(minf(sa.z,sb.z))-12
	var max_z=ceili(maxf(sa.z,sb.z))+12
	var span_x=float(max_x-min_x)
	var span_z=float(max_z-min_z)
	var cell=1.0
	if maxf(span_x,span_z)>72.0:
		cell=1.5
	var gw=maxi(8,ceili(span_x/cell)+1)
	var gh=maxi(8,ceili(span_z/cell)+1)
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(0,0,gw,gh)
	grid.cell_size=Vector2(cell,cell)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	# 1. 标记不可行走水域/锁桥边界（纯无副作用查询 + 预计算 DAG 解锁快照）
	for gz in gh:
		var wz=float(min_z)+float(gz)*cell
		for gx in gw:
			var wp=Vector3(float(min_x)+float(gx)*cell,0.,wz)
			if not _walkable_ground(wp,unlocked_cache,false):
				grid.set_point_solid(Vector2i(gx,gz),true)
	# 2. 按每个障碍自身包围盒直接印章（O(N*r²)，比全格遍历快约千倍）
	var obs_pad=HERO_RADIUS+0.18
	for box_list in [solid_boxes,landmark_boxes]:
		for bx in box_list:
			_stamp_box_on_grid(grid,min_x,min_z,gw,gh,cell,bx,obs_pad)
	for cyl_list in [solid_cylinders,landmark_cylinders]:
		for cy in cyl_list:
			_stamp_cyl_on_grid(grid,min_x,min_z,gw,gh,cell,float(cy.x),float(cy.z),float(cy.r)+obs_pad)
	for npc in actors:
		if npc!=null and is_instance_valid(npc) and npc.visible:
			var nr=0.46 if npc.species=="boss" else 0.34
			_stamp_cyl_on_grid(grid,min_x,min_z,gw,gh,cell,npc.position.x,npc.position.z,nr+obs_pad)

	var s_id=Vector2i(clampi(roundi((sa.x-float(min_x))/cell),0,gw-1),clampi(roundi((sa.z-float(min_z))/cell),0,gh-1))
	var e_id=Vector2i(clampi(roundi((sb.x-float(min_x))/cell),0,gw-1),clampi(roundi((sb.z-float(min_z))/cell),0,gh-1))
	# 若起点紧贴柱体/NPC导致原格被标固，优先挑最近且无遮挡的起步行进格
	if grid.is_point_solid(s_id):
		var best_s=s_id
		var best_d=999999.
		for dz in range(-2,3):
			for dx in range(-2,3):
				var c=Vector2i(clampi(s_id.x+dx,0,gw-1),clampi(s_id.y+dz,0,gh-1))
				if grid.is_point_solid(c): continue
				var wp=Vector3(float(min_x)+float(c.x)*cell,0.,float(min_z)+float(c.y)*cell)
				var d=sa.distance_squared_to(wp)
				if d<best_d:
					best_d=d
					best_s=c
		s_id=best_s
	grid.set_point_solid(s_id,false)
	grid.set_point_solid(e_id,false)
	var id_path=grid.get_id_path(s_id,e_id)
	if id_path.size()<=1:
		return [sb]
	var raw:Array=[sa]
	for k in range(0,id_path.size()-1):
		var id:Vector2i=id_path[k]
		var wp=Vector3(float(min_x)+float(id.x)*cell,0.,float(min_z)+float(id.y)*cell)
		if wp.distance_squared_to(sa)>0.16:
			raw.append(wp)
	raw.append(sb)
	# 视线拉直（string-pulling），避免多余折点同时确保每段绕开实心障碍
	var smooth:Array=[]
	var cur_i=0
	while cur_i<raw.size()-1:
		var far_i=cur_i+1
		for try_i in range(raw.size()-1,cur_i,-1):
			if _segment_clear_of_obstacles(raw[cur_i],raw[try_i],HERO_RADIUS+0.04,unlocked_cache):
				far_i=try_i
				break
		smooth.append(raw[far_i])
		cur_i=far_i
	return smooth

func _refine_route_obstacles(origin:Vector3,waypoints:Array)->Array:
	if waypoints.is_empty(): return waypoints
	var unlocked_cache:Dictionary=dawn.unlock_snapshot() if dawn else {}
	var out:Array=[]
	var cur=origin
	for wp in waypoints:
		var seg=_astar_detour_segment(cur,wp,unlocked_cache)
		out.append_array(seg)
		cur=wp
	return out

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
	add_solid_cylinder(p,clampf(height*0.075,0.28,0.46),height,"tree")

func set_focus(position_world:Vector3):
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
			if _acorn_spots.any(func(ap):return Vector2(ap.x-p.x,ap.z-p.z).length()<=1.35): continue
			var sx=h*.31
			var sy=h*.19
			put("leaf",p,Vector3(sx,sy,h*.29),foliage[0])
			put("shade",p+Vector3.UP*.021,Vector3(h*.22,1,h*.21),Color(1,1,1,.5))
			# 大灌木具备实体阻挡，低矮小灌木可从上方跃过（确保不遮挡橡果与出生通道）
			if sx>=1.15 and p.distance_to(spawn)>4.0:
				add_solid_cylinder(p,clampf(sx*0.40,0.42,0.88),clampf(sy*0.52,0.34,0.78),"shrub")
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
	_acorn_spots.clear()
	for ac in book.ch.acorns: _acorn_spots.append(point(ac))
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
		var is_trial=book.ch.mainline[i].has("trial")
		structure(portals[int(is_trial)],sites[i]+Vector3.UP*terrain.sample(sites[i]))
		# 阶段石门/灯柱左右实体柱基（按真实模型尺寸：石门柱 r=0.21m、木灯柱 r=0.14m，中央留空便于交谈与搜集星火）
		var pr=0.21 if is_trial else 0.14
		for s in [-1,1]:
			add_solid_cylinder(sites[i]+Vector3(s*1.57,0.,-.74),pr,2.2,"stage_pillar")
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
		if kind=="cottage":
			add_solid_box(hut,2.64,2.24,5.2,"cottage")
		else:
			add_solid_cylinder(hut,2.50,7.0,kind)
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
			if river_bank(p,.91) or tree_bases.any(func(base):return base.distance_to(p)<2.0): continue
			put("leaf",p,Vector3(1.86,.98,1.77),foliage[j%3])
			put("shade",p+Vector3.UP*.024,Vector3(1.58,1,1.4),Color(1,1,1,.63))
			add_solid_cylinder(p,0.74,0.52,"entrance_shrub")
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
		add_solid_cylinder(lantern,0.28,2.0,"lantern")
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
		var ap=point(book.ch.acorns[i])
		var nut=prop(self,"ball",ap+Vector3.UP*(.58+floor_height(ap)),Vector3(.5,.58,.5),Color("f8af39"))
		prop(nut,"log",Vector3.UP*.31,Vector3(1.07,.34,1.07),Color("935526"))
		pickups[k]=nut
	_rebuild_cyl_grid()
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
		if r>=0.48 and absf(z-terrain.bridge.z)>2.5 and p.distance_to(spawn)>4.0:
			add_solid_cylinder(p,r*0.42,r*0.32,"boulder")
		if i%4 not in [0,1] or i%5!=0: continue
		p.x+=side*.69
		for j in 4:
			put("tuft",p+Vector3(0,0,j*.12),Vector3(.41,.34+.31*absf(sin(i+j)),.41),grass.darkened(.23),i+j)
		if i%3!=0:
			put("log",p+Vector3.UP*.35,Vector3(.026,.79,.026),Color("779447"))
			put("ball",p+Vector3.UP*.73,Vector3(.086,.291,.086),Color("a45230"))
