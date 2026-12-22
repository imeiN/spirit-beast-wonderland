extends RefCounted

# 米制格网，每个岛单独建面。采样时使用同一条三角形对角线，脚底与画面保持一致。
const SIDE=352
const HALF=176
var heights=PackedFloat32Array()
var chapter:int
var river:Array
var radius:int
var huts=[]
var hut_types=[]
var bridge:Vector3
var water=ShaderMaterial.new()
var terrain_material:Material

func _init(world,index,sites,material,acorns=[]):
	heights.resize(SIDE*SIDE)
	chapter=index
	terrain_material=material
	river=world.river
	radius=int(world.islands[0].r)
	bridge=Vector3(stream(world.bridge.z),0,world.bridge.z)
	water.shader=preload("res://scripts/stream.gdshader")
	water.set_shader_parameter("deep",[Color("188eab"),Color("408f96"),Color("2866b2")][chapter])
	water.set_shader_parameter("shallow",[Color("70e2ce"),Color("96d9bd"),Color("61dce8")][chapter])
	for isle in world.islands:
		var center=Vector3(isle.x,0,isle.z)
		var r=int(isle.r)
		for z in range(-r,r+1):
			var wz=z+int(center.z)
			var mid=stream(wz)
			for x in range(-r,r+1):
				var d=sqrt(x*x+z*z)
				if d>r: continue
				var wx=x+int(center.x)
				var wave=sin(.109*wx+.061*wz+chapter)*cos(.127*wz-.31*chapter)
				var ridge=sin(.073*wz+.031*wx)+.4*sin(.249*wx-.118*wz)
				var h=(1.5+wave*1.34+ridge*.76)*[1.,1.23,.72][chapter]
				h=maxf(0.,h)*smoothstep(3.,14.,r-d)
				if isle.id=="main":
					var bank=absf(wx-mid)-width(wz)
					var level=lerpf(-.31,.055,smoothstep(-1.08,1.04,bank))
					h=lerpf(level,h,smoothstep(1.08,10.,bank))
				heights[key(wx,wz)]=h
		# 村落沿着岛内布置，保证整座房子都在地面上。
		for j in 3:
			var p=center+Vector3((j-1)*8.4-r*.39,0,-r*.58+1.7*cos(j*2.5))
			if isle.id=="main" and absf(p.x-stream(p.z))<8.: p.x-=9.
			for shift in [0.,-4.,5.]:
				var candidate=p+Vector3.BACK*shift
				if candidate.distance_to(center)>r-5.: continue
				if sites.any(func(s):return candidate.distance_to(s)<6.2): continue
				if acorns.any(func(a):return candidate.distance_to(Vector3(a.x,0,a.z))<4.): continue
				if huts.any(func(h):return candidate.distance_to(h)<7.): continue
				p=candidate
				hut_types.append(("beacon" if chapter==2 else "mill") if j==1 else "cottage")
				break
			if hut_types.size()==huts.size(): continue
			huts.append(p)
			flatten(p,3.85,8.8)
	for p in sites: flatten(p,3.25,7.9)
	# 两遍距离传播，给岛缘、河岸和平台之间的坡度设置上限。
	limit_grade()
	for p in sites: level_pad(p,2.88)
	for hut in huts: level_pad(hut,3.64)
	limit_grade()

func limit_grade():
	const GRADE=.305
	for step in [1,-1]:
		for row in range(1,SIDE-1):
			var z=row if step==1 else SIDE-row-1
			for column in range(1,SIDE-1):
				var x=column if step==1 else SIDE-column-1
				var i=z*SIDE+x
				if heights[i]==0.: continue
				var j=i-step*SIDE
				var straight=minf(heights[i-step],heights[j])+GRADE
				var diagonal=minf(heights[j-1],heights[j+1])+GRADE*1.4142
				heights[i]=minf(heights[i],minf(straight,diagonal))

func level_pad(center:Vector3,rad:float):
	var pad=PackedInt32Array()
	var low=sample(center)
	for z in range(floori(center.z-rad),ceili(center.z+rad)+1):
		for x in range(floori(center.x-rad),ceili(center.x+rad)+1):
			var p=Vector3(x,0,z)
			if p.distance_to(center)>rad or bank_distance(p)<.52: continue
			var i=key(x,z)
			pad.append(i)
			low=minf(low,heights[i])
	for i in pad: heights[i]=low

func key(x:int,z:int):
	return x+HALF+(z+HALF)*SIDE

func stream(z:float):
	var i=clampi(floori(z)+160,0,river.size()-2)
	return lerpf(river[i][1],river[i+1][1],clampf(z+160-i,0.,1.))

func width(z:float):
	var base=1.88+.26*sin(.33*z)+.19*sin(.63*z+chapter)
	return base-3.6*smoothstep(radius-10.,radius-4.,absf(z))

func bank_distance(p:Vector3):
	if absf(p.z)>radius-4.: return 1000.
	return absf(p.x-stream(p.z))-width(p.z)

func flatten(p:Vector3,inner:float,outer:float):
	var h=sample(p)
	for z in range(floori(p.z-outer),ceili(p.z+outer)+1):
		for x in range(floori(p.x-outer),ceili(p.x+outer)+1):
			var pt=Vector3(x,0,z)
			var t=1.-smoothstep(inner,outer,pt.distance_to(p))
			if t<=0: continue
			t*=smoothstep(.2,1.6,bank_distance(pt))
			var i=key(x,z)
			heights[i]=lerpf(heights[i],h,t)

func sample(p:Vector3):
	var x=floori(p.x)
	var z=floori(p.z)
	if x< -HALF or z< -HALF or x>=HALF-1 or z>=HALF-1: return 0.
	var i=key(x,z)
	var u=p.x-x
	var v=p.z-z
	var b=heights[i+1]
	var c=heights[i+SIDE]
	if u+v<=1.: return heights[i]*(1.-u-v)+b*u+c*v
	return heights[i+SIDE+1]*(u+v-1.)+b*(1.-v)+c*(1.-u)

func slope(p:Vector3):
	var x=Vector3.RIGHT*.36
	var z=Vector3.BACK*.36
	return Vector3(sample(p-x)-sample(p+x),.72,sample(p-z)-sample(p+z)).normalized()

func surface(parent,points,tex,faces,material):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=tex
	arrays[Mesh.ARRAY_INDEX]=faces
	var node=MeshInstance3D.new()
	node.mesh=ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func island(parent,center:Vector3,r:int):
	var points=PackedVector3Array()
	var tex=PackedVector2Array()
	var faces=PackedInt32Array()
	var n=2*r+1
	for z in range(-r,r+1):
		for x in range(-r,r+1):
			var p=center+Vector3(x,0,z)
			var i=points.size()
			var d=sqrt(x*x+z*z)
			p.y=heights[key(int(p.x),int(p.z))]
			points.append(p)
			tex.append(Vector2(d-r,bank_distance(p)))
			if x<r and z<r and d<r+1.42:
				faces.append_array([i,i+1,i+n,i+1,i+n+1,i+n])
	surface(parent,points,tex,faces,terrain_material)

func creek(parent):
	var points=PackedVector3Array()
	var tex=PackedVector2Array()
	var faces=PackedInt32Array()
	for z in range(-radius+4,radius-3):
		var i=points.size()
		for x in [-1.,1.]:
			points.append(Vector3(stream(z)+x*3.45,-.105,z))
			tex.append(Vector2(x*3.45,width(z)))
		if i>0: faces.append_array([i-2,i-1,i,i-1,i+1,i])
	surface(parent,points,tex,faces,water)

var wakes=[Vector3(0,0,1),Vector3(0,0,1)]
var next_wake=0
var cooldown=0.
func ripples(p:Vector3,wet:bool,dt:float):
	cooldown=maxf(0.,cooldown-dt)
	if wet and cooldown==0. and sample(p)<-.117:
		wakes[next_wake]=Vector3(p.x,p.z,0)
		next_wake=1-next_wake
		cooldown=.24
	for j in 2:
		wakes[j].z=minf(1.,wakes[j].z+dt)
		water.set_shader_parameter("wake_a" if j==0 else "wake_b",wakes[j])

# 远山用连续的山脊轮廓，按章节分配岩石和山顶颜色。
func skyline(parent):
	var points=PackedVector3Array()
	var colors=PackedColorArray()
	var triangles=PackedInt32Array()
	var rock=[Color("47898a"),Color("a57769"),Color("49799b")][chapter]
	var cap=[Color("98cdb4"),Color("ffe5be"),Color("bbebf5")][chapter]
	for layer in 2:
		var start=points.size()
		for i in 385:
			var a=TAU*i/384.
			var t=a+layer*1.41+chapter*.73
			var peak=6.*sin(t*8.)+4.*sin(t*19.)+1.86*cos(t*37.)+1.2*sin(t*59.)
			var h=19.+layer*15.+peak
			var k=points.size()
			for j in 4:
				var d=169.+layer*18.+j*3.+4.*sin(t*11.+j*.26)
				var y=[-16.,h*.52,h-2.2-sin(t*22.)*1.6,h][j]
				points.append(Vector3(d*cos(a),y,d*sin(a)))
				var tint=rock.lerp(cap,[.08,.05,.35,.98][j])
				colors.append(tint.lightened(.062*(1.+sin(t*45.))+.08*layer))
			if k==start: continue
			for j in 3:
				var u=k+j
				triangles.append_array([u-4,u-3,u,u,u-3,u+1])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	var ridge=MeshInstance3D.new()
	ridge.mesh=ArrayMesh.new()
	ridge.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	ridge.material_override=mat
	ridge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ridge)
