extends RefCounted
# 树高以 1 米归一化。三个树种各生成一次，整座岛按空间分块共享网格。
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var wind=PackedVector2Array()
var rng=RandomNumberGenerator.new()
var palette:Array
var bark:Color
var form:int

func radial(a):
	return Vector3(cos(a),0,sin(a))

func vertex(p,n,color,flutter=0.):
	vertices.append(p)
	normals.append(n.normalized())
	colors.append(color)
	wind.append(Vector2(flutter,0))

func join_rings(first,count):
	for j in count:
		var a=first+j
		var b=first+(j+1)%count
		indices.append_array([a,b,a+count,b,b+count,a+count])

# 沿枝条中心线放置收窄的截面，树皮的色带沿枝干连续延伸。
func wood(points,radii,sides=7):
	var start=vertices.size()
	var axis=(points[-1]-points[0]).normalized()
	var guide=Vector3.RIGHT if absf(axis.x)<.88 else Vector3.BACK
	for i in points.size():
		var along=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var u=along.cross(guide).normalized()
		var v=u.cross(along)
		for j in sides:
			var a=TAU*j/sides
			var normal=u*cos(a)+v*sin(a)
			var pos=points[i]+normal*radii[i]*(1.+.085*sin(j*4.1))
			var tint=bark.lightened(.09+.074*sin(j*6.9)).darkened(.24*(1.-smoothstep(.0,.46,pos.y)))
			vertex(pos,normal,tint)
		if i>0: join_rings(start+(i-1)*sides,sides)

func leaf(p,outward,length,tint):
	var axis=outward.normalized()
	var side=Vector3.UP.cross(axis).normalized()
	var normal=axis.cross(side)
	var mid=p+axis*length*.49+normal*length*.145
	var first=vertices.size()
	vertex(p,normal,tint.darkened(.21),.28)
	vertex(mid-side*length*.375,normal-side*.52,tint,.62)
	vertex(mid+normal*length*.093,normal,tint.lightened(.06),.74)
	vertex(mid+side*length*.375,normal+side*.52,tint,.62)
	vertex(p+axis*length,normal,tint.lightened(.18),1.)
	for i in [0,1,2,2,1,4,0,2,3,2,4,3]: indices.append(first+i)

# 不对称的分层树冠，边缘长出向外翻卷的叶片。
func crown(center,width,height,base,pine=false):
	var sides=16
	var start=vertices.size()
	var shift=rng.randf_range(0,TAU)
	var profile=[.01,.62,.98,.94,.72,.4,.01] if not pine else [.01,.72,1.,.76,.51,.29,.01]
	var levels=[-.86,-.65,-.26,.14,.54,.84,1.] if not pine else [-.3,-.22,-.08,.12,.41,.7,1.]
	for i in levels.size():
		for j in sides:
			var a=TAU*j/sides+shift+.059*sin(i*3.5)
			var radial_dir=radial(a)
			var scallop=sin(5.*a+shift)+.44*sin(8.*a+i*.73)
			var edge=profile[i]*(1.+.075*scallop)
			var y=levels[i]-.053*scallop*profile[i]
			var p=center+radial_dir*edge*width+Vector3.UP*y*height
			var n=radial_dir*profile[i]+Vector3.UP*(levels[i] if not pine else (1.1 if i>2 else -.4))
			var tint=base.darkened(.31*(1.-smoothstep(-.76,.3,y))).lightened(.13*maxf(0,y)+.026*scallop)
			vertex(p,n,tint,.29*profile[i])
		if i>0: join_rings(start+(i-1)*sides,sides)
	for i in (48 if pine else 44):
		var a=shift+i*2.39996
		var level=rng.randf_range(.03,.71) if not pine else rng.randf_range(.06,.68)
		var out=radial(a)
		var r=1.-level*.84 if pine else sqrt(1.-level*level)
		var origin=center+out*width*(r*.943+.061*sin(5.*a+shift))+Vector3.UP*level*height
		var slope=-rng.randf_range(.84,1.81) if not pine else -1.29
		var direction=out.rotated(Vector3.UP,rng.randf_range(-.87,.87))+Vector3.UP*slope
		var tint=base.lightened(rng.randf_range(.015,.22)).darkened(.09*(1.-level))
		leaf(origin,direction,width*rng.randf_range(.37,.71),tint)

func broadleaf():
	var narrow=form==1
	var lean=Vector3(.067 if narrow else -.056,0,.031)
	var fork=Vector3.UP*.338+lean*.38
	wood([Vector3.DOWN*.014,Vector3.UP*.096,Vector3.UP*.2+lean*.34,fork,Vector3.UP*.53+lean,Vector3.UP*.79+lean*.71],[.087,.052,.041,.036,.024,.009],11)
	for i in 6:
		var a=i*TAU/6.+.23
		var d=radial(a)
		wood([Vector3.UP*.15,d*.065+Vector3.UP*.042,d*.142-Vector3.UP*.007],[.027,.031,.006],6)
	for i in 5:
		var dir=radial(2.4*i+.38)
		var joint=fork+Vector3.UP*(i*.046)+lean*(i*.13)
		var end=joint+dir*(.156 if narrow else .238)+Vector3.UP*(.233 if narrow else .127)
		var elbow=joint.lerp(end,.56)-Vector3.UP*.045
		wood([joint,elbow,end],[.028,.018,.007])
		var twig=end+dir.rotated(Vector3.UP,.91)*.094-Vector3.UP*.044
		wood([elbow,twig],[.013,.004],5)
		var tint=palette[0].lerp(palette[2],.43+i*.113)
		crown(twig+Vector3.UP*.044,.102 if narrow else .126,.108,tint)
		crown(end+Vector3.UP*.076,.146 if narrow else .203,.172 if narrow else .148,tint.lerp(palette[1],.19))
	crown(Vector3.UP*.816+lean*.73,.207 if narrow else .279,.211 if narrow else .199,palette[1].lerp(palette[2],.34))

func pine_tree():
	wood([Vector3.DOWN*.01,Vector3.UP*.12,Vector3.UP*.45,Vector3.UP*.94],[.077,.046,.029,.004],10)
	for i in 4:
		var y=.31+.157*i
		var w=.304-i*.046
		for j in 5:
			var dir=radial(j*TAU/5+i)
			wood([Vector3.UP*y,Vector3.UP*(y-.018)+dir*w*.78],[.014,.003],5)
		crown(Vector3.UP*(y+.052),w,.253 if i<3 else .213,palette[0].lerp(palette[2],.25+.19*i),true)

func build(variant:int,foliage:Array,material:Material):
	form=variant
	palette=foliage
	bark=[Color("85492e"),Color("ac6c40"),Color("784328")][form]
	rng.seed=3288+form
	if form==2: pine_tree()
	else: broadleaf()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=wind
	arrays[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,material)
	return result
