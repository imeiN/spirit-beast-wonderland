extends RefCounted
# 以建筑为单位合并网格，不为每块瓦片或每根栏杆创建场景节点。
const BARK=Color("593336")
const OAK=Color("9d5634")
const PINE=Color("ce8850")
const PLASTER=Color("ffe1aa")
const IVORY=Color("fff3c9")
const AMBER=Color("ffbb3e")
const GOLD=Color("ffdd73")
const GLASS=Color("ffda67")
const SHALE=Color("58627a")
const ROCK=Color("8994a0")
const SEA=Color("207f81")
const ROSE=Color("d84e37")
const JADE=Color("46cdb2")
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var grain=PackedVector2Array()
var finish_type=PackedVector2Array()
var indices=PackedInt32Array()
var primitives={}
var chapter:int
var roof:Color
var trim:Color

func _init(region:int):
	chapter=region
	roof=[Color("c94629"),Color("38716d"),Color("27679a")][chapter]
	trim=[SEA,ROSE,Color("208779")][chapter]

func part(kind:String,p:Vector3,size:Vector3,color:Color,rotation=Basis.IDENTITY):
	if not primitives.has(kind):
		var shape:PrimitiveMesh
		if kind=="box": shape=BoxMesh.new()
		elif kind=="orb":
			shape=SphereMesh.new()
			shape.radial_segments=8
			shape.rings=4
		else:
			shape=CylinderMesh.new()
			shape.radial_segments=16 if kind!="pole" else 8
			shape.height=1.
			if kind=="spire": shape.top_radius=.012
			if kind=="taper": shape.top_radius=.355
		primitives[kind]=shape.get_mesh_arrays()
	var arrays=primitives[kind]
	var start=vertices.size()
	var basis=rotation.scaled_local(size)
	var normal=basis.inverse().transposed()
	var coords=arrays[Mesh.ARRAY_VERTEX]
	var dirs=arrays[Mesh.ARRAY_NORMAL]
	# 纹理沿每根梁或木板的长边展开，跟着风车叶片和桥板旋转。
	var axis=size.max_axis_index()
	var material=0.
	if color in [OAK,PINE,BARK,trim]: material=1.
	elif color in [GLASS,GOLD]: material=2.
	elif color in [ROCK,SHALE]: material=3.
	elif color==PLASTER or color==IVORY: material=4.
	elif kind=="box" and size.y<.21 and size.x>1.8 and size.z<.5: material=1.
	var seed=fposmod(p.dot(Vector3(7.17,2.38,4.94)),5.)
	for i in coords.size():
		var local=coords[i]*size
		grain.append(Vector2(local[axis],local[(axis+1)%3]+local[(axis+2)%3]+seed))
		finish_type.append(Vector2(material,coords[i].y+.5))
		vertices.append(p+basis*coords[i])
		normals.append((normal*dirs[i]).normalized())
		colors.append(color)
	for i in arrays[Mesh.ARRAY_INDEX]: indices.append(i+start)

func box(p,x,y,z,c,rotation=Basis.IDENTITY):
	part("box",p,Vector3(x,y,z),c,rotation)

func beam(a:Vector3,b:Vector3,w:float,h:float,c:Color):
	var d=b-a
	box((a+b)*.5,w,h,d.length()+.009,c,Basis(Quaternion(Vector3.BACK,d.normalized())))

func rod(a:Vector3,b:Vector3,w:float,c:Color):
	var d=b-a
	part("pole",(a+b)*.5,Vector3(w,d.length()+.009,w),c,Basis(Quaternion(Vector3.UP,d.normalized())))

func drum(p,r,h,c):
	part("round",p,Vector3(2*r,h,2*r),c)

func gem(p,size,c):
	part("orb",p,Vector3.ONE*size,c)

func face(p,r,depth,c):
	part("round",p,Vector3(r*2,depth,r*2),c,Basis(Vector3.RIGHT,PI*.5))

func lamp(p:Vector3,s:float):
	drum(p+Vector3.DOWN*.21*s,.195*s,.09*s,BARK)
	part("orb",p,Vector3(.37,.49,.37)*s,GOLD)
	for i in 4:
		var r=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*.16*s
		rod(p+r-Vector3.UP*.18*s,p+r+Vector3.UP*.2*s,.03*s,OAK)
	part("spire",p+Vector3.UP*.32*s,Vector3(.53,.27,.53)*s,trim)
	gem(p+Vector3.UP*.47*s,.098*s,AMBER)

func star(p,r,c):
	for j in 4:
		var axis=Vector3.UP.rotated(Vector3.BACK,PI*.5*j)
		var len=r*(1. if j%2==0 else .78)
		part("spire",p+axis*len*.47,Vector3(.47*r,len,.27*r),c,Basis(Quaternion(Vector3.UP,axis)))
	gem(p,.61*r,c)

func door(z):
	for j in 3:
		var c=[BARK,PINE,trim][j]
		var half=.83-.099*j
		box(Vector3(0,.816,z+.066*j),2.*half,1.67,.134,c)
		face(Vector3(0,1.64,z+.066*j),half,.134,c)
	for i in range(-3,4):
		box(Vector3(i*.173,.86,z+.202),.014,1.57,.019,BARK)
	face(Vector3(0,1.748,z+.214),.307,.069,BARK)
	face(Vector3(0,1.748,z+.25),.249,.052,GLASS)
	star(Vector3(0,1.748,z+.283),.232,IVORY)
	for y in [.36,1.26]:
		box(Vector3(-.468,y,z+.224),.354,.079,.073,BARK)
		gem(Vector3(-.36,y,z+.263),.053,AMBER)
	gem(Vector3(.38,.896,z+.244),.146,AMBER)
	box(Vector3(0,.045,z+.339),1.98,.15,.71,ROCK)
	box(Vector3(0,.121,z+.26),1.75,.102,.51,IVORY)

func window(p:Vector3,side=0):
	var turn=Basis(Vector3.UP,side*PI*.5)
	box(p,1.07,1.38,.16,BARK,turn)
	box(p+turn.z*.07,.832,1.107,.09,GLASS,turn)
	box(p+turn.z*.135,.062,1.134,.055,OAK,turn)
	box(p+turn.z*.14,.911,.073,.058,OAK,turn)
	box(p+Vector3.UP*.721,1.21,.122,.36,PINE,turn)
	box(p-Vector3.UP*.71+turn.z*.113,1.164,.24,.387,OAK,turn)
	for s in [-1,1]:
		box(p+turn.x*s*.629,.225,1.24,.102,trim,turn)
		for y in [-.415,.415]: box(p+turn.x*s*.629+turn.z*.054+Vector3.UP*y,.248,.063,.048,PINE,turn)
	for j in 5:
		var sprig=p+turn.x*(j-2)*.208-Vector3.UP*.558+turn.z*.264
		gem(sprig,.265,Color("48844f"))
		gem(sprig+Vector3.UP*(.104+.051*sin(j*2.))+turn.z*.095,.155,[ROSE,IVORY,AMBER][j%3])

func cottage():
	box(Vector3(0,1.52,0),5.,3.14,4.14,PLASTER)
	box(Vector3(0,.261,0),5.19,.58,4.29,SHALE)
	for y in [.56,2.77,3.075]: box(Vector3(0,y,0),5.28,.157,4.37,OAK)
	for s in [-1,1]:
		for x in [-2.44,-.898,.898,2.44]:
			box(Vector3(x,1.84,2.064*s),.173,3.7,.203,BARK)
		for z in [-1.,1.]: window(Vector3(2.5*s,1.622,z),s)
		for side in [-1,1]:
			var front=Vector3(0,0,2.075*side)
			window(front+Vector3(s*1.667,1.648,0))
			beam(front+Vector3(s*.89,2.77,.08*side),front+Vector3(s*1.4,3.675,.08*side),.15,.15,OAK)
	for i in 9:
		var h=3.027+.237*i
		var x=2.51-.275*i
		box(Vector3(0,h,0),x*2.,.245,4.13,PLASTER)
	# 两坡屋面使用错缝瓦，檐口略微翘起。
	for s in [-1,1]:
		for row in 9:
			var x=.335*row
			var a=Vector3(s*x,5.666-1.14*x+.092*x*x,0)
			x+=.335
			var b=Vector3(s*x,5.666-1.14*x+.092*x*x,0)
			var rot=Basis(Vector3.BACK,atan2(b.y-a.y,absf(b.x-a.x))*s)
			var width=a.distance_to(b)
			box((a+b)*.5,width+.035,.173,5.43,BARK,rot)
			for tile in 11:
				var col=roof.lightened(.051*((tile+row*3)%4))
				var mid=(a+b)*.5+Vector3(0,.127,(tile-5)*.474+.046*(row%2))
				box(mid,width+.116,.127,.467,col,rot)
			for side in [-1,1]:
				box((a+b)*.5+Vector3(0,.023,side*2.705),width+.076,.254,.165,PINE,rot)
		box(Vector3(2.928*s,3.027,0),.19,.22,5.558,BARK)
		for z in [-2.,-1.,0.,1.,2.]:
			rod(Vector3(s*2.456,2.44,z),Vector3(s*2.94,3.055,z),.138,OAK)
	rod(Vector3(0,5.77,-2.83),Vector3(0,5.77,2.83),.31,roof.darkened(.28))
	box(Vector3(1.538,4.814,-1.201),.69,2.36,.79,ROCK)
	for i in 5: box(Vector3(1.538,4.816+i*.258,-1.201),.704,.036,.803,SHALE)
	box(Vector3(1.538,6.046,-1.201),.906,.209,.981,BARK)
	for s in [-1,1]:
		var p=Vector3(0,4.017,s*2.112)
		face(p,.654,.188,OAK)
		face(p,.534,.203,GLASS)
		box(p,.094,1.122,.266,BARK)
		box(p,1.12,.094,.266,BARK)
	door(2.113)
	for j in 7:
		var c=IVORY if j%2 else trim
		box(Vector3((j-3)*.313,2.688,2.52),.314,.112,1.041,c,Basis(Vector3.RIGHT,.24))
		box(Vector3((j-3)*.313,2.486,3.008),.314,.223,.096,c)
	for s in [-1,1]:
		rod(Vector3(s*.929,2.416,2.802),Vector3(s*.929,2.125,2.802),.036,BARK)
		lamp(Vector3(s*.929,1.886,2.802),.62)

func tower(beacon:bool):
	part("taper",Vector3(0,2.825,0),Vector3(4.826,5.75,4.826),IVORY)
	for i in 6:
		var y=.437+i
		var r=2.421-y*.119
		drum(Vector3.UP*y,r,.64 if beacon and i%2==0 else .153,ROSE if beacon else OAK)
	drum(Vector3.UP*.165,2.487,.36,SHALE)
	door(2.372)
	for j in range(1,8):
		var v=Vector3.BACK.rotated(Vector3.UP,j*PI*.25)
		var yaw=Basis(Vector3.UP,j*PI*.25)
		box(v*2.178+Vector3.UP*2.06,.735,1.411,.151,BARK,yaw)
		box(v*2.236+Vector3.UP*2.06,.573,1.232,.129,GLASS,yaw)
		box(v*2.323+Vector3.UP*2.06,.646,.088,.055,OAK,yaw)
	drum(Vector3.UP*5.6,2.047,.249,BARK)
	if beacon:
		drum(Vector3.UP*6.364,1.242,1.432,GLASS)
		for j in 12:
			var v=Vector3.BACK.rotated(Vector3.UP,j*PI/6.)
			rod(v*1.26+Vector3.UP*5.65,v*1.26+Vector3.UP*7.14,.097,SEA)
			var next=v.rotated(Vector3.UP,PI/6.)
			rod(v*1.886+Vector3.UP*5.66,v*1.886+Vector3.UP*6.27,.086,OAK)
			rod(v*1.886+Vector3.UP*6.27,next*1.886+Vector3.UP*6.27,.081,OAK)
		drum(Vector3.UP*7.123,1.514,.17,trim)
	var top=7.16 if beacon else 5.69
	for i in 4:
		var d=(3.36 if beacon else 4.6)*(1.-.228*i)
		part("spire",Vector3.UP*(top+.87+i*.23),Vector3(d,1.78-i*.43,d),roof.lightened(.043*i))
	gem(Vector3.UP*(top+1.837),.255,AMBER)
	rod(Vector3.UP*(top+1.846),Vector3.UP*(top+2.915),.061,BARK)
	box(Vector3(.576,top+2.657,0),1.133,.485,.062,ROSE if beacon else trim)

func sails():
	for i in 4:
		var rot=Basis(Vector3.BACK,i*PI/2.)
		rod(Vector3.ZERO,rot.y*3.387,.146,BARK)
		box(rot*Vector3(.353,2.149,-.022),.681,2.191,.101,IVORY,rot)
		for j in 6: box(rot*Vector3(.351,1.136+j*.399,.066),.735,.061,.064,PINE,rot)
		box(rot*Vector3(.705,2.116,.043),.074,2.185,.077,OAK,rot)
		box(rot*Vector3(.36,3.098,.081),.661,.183,.042,trim,rot)
	face(Vector3.ZERO,.463,.417,BARK)
	face(Vector3.BACK*.221,.348,.18,AMBER)
	star(Vector3.BACK*.344,.295,IVORY)

func waypoint():
	face(Vector3.ZERO,.35,.105,BARK)
	face(Vector3.BACK*.055,.315,.06,AMBER)
	face(Vector3.BACK*.093,.261,.031,trim)
	star(Vector3.BACK*.123,.238,GOLD)

func finish(material):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=grain
	arrays[Mesh.ARRAY_TEX_UV2]=finish_type
	arrays[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,material)
	return result

static func deck(t:float,rise:float,edge:float):
	return edge+rise*4.*t*(1.-t)

# 沿局部 +Z 铺桥，桥面与寻路高度共用同一条抛物线。
func bridge(length:float,half:float,rise:float,edge:float,river:bool,planks:Array):
	var n=ceili(length/.404)
	var posts=4 if river else ceili(length/2.25)
	for i in n:
		var t=(i+.5)/n
		var y=deck(t,rise,edge)
		var z=t*length
		var rot=Basis(Vector3.RIGHT,-atan(4.*rise*(1.-2.*t)/length))
		box(Vector3(0,y-.092,z),half*2.+.29,.183,length/n-.015,planks[i%2],rot)
		for s in [-1,1]:
			drum(Vector3(s*(half-.156),y+.002,z),.031,.014,BARK)
	for s in [-1,1]:
		var x=s*half
		for i in posts+1:
			var t=float(i)/posts
			var base=Vector3(x,deck(t,rise,edge),t*length)
			var tall=i==0 or i==posts
			var h=1.16 if tall else .868
			box(base+Vector3.UP*(h*.5-.18),.202 if tall else .157,h+.36,.205 if tall else .167,BARK)
			for y in [.118,h-.121]:
				box(base+Vector3.UP*y,.24,.094,.237,AMBER if tall else PINE)
			if tall:
				box(base+Vector3.UP*h,.318,.112,.329,trim)
				lamp(base+Vector3.UP*(h+.32),.98)
			if i==posts: continue
			var other=Vector3(x,deck(float(i+1)/posts,rise,edge),float(i+1)/posts*length)
			beam(base-Vector3.UP*.266,other-Vector3.UP*.266,.192,.272,OAK)
			if river:
				beam(base+Vector3.UP*.845,other+Vector3.UP*.845,.188,.117,trim)
				beam(base+Vector3.UP*.183,other+Vector3.UP*.718,.071,.074,PINE)
				beam(base+Vector3.UP*.718,other+Vector3.UP*.183,.071,.074,PINE)
				beam(base-Vector3.UP*.28,other-Vector3.UP*.28,.279,.366,ROCK)
			else:
				for height in [.424,.861]:
					var prev=base+Vector3.UP*height
					for j in range(1,5):
						var u=j*.25
						var q=base.lerp(other,u)+Vector3.UP*(height-.118*sin(PI*u))
						rod(prev,q,.071,Color("d69d61"))
						prev=q
						if j==2: rod(q,q-Vector3.UP*.346,.036,OAK)

func portal(trial:bool):
	var color=[SEA,Color("ba5134"),Color("385fba")][chapter]
	drum(Vector3.UP*.008,2.29,.124,SHALE)
	drum(Vector3.UP*.071,2.17,.102,ROCK)
	drum(Vector3.UP*.117,1.94,.026,Color("f1ca8d") if not trial else Color("476689"))
	drum(Vector3.UP*.13,1.55,.012,Color("ffe9b9") if not trial else Color("668cb2"))
	for i in 16:
		var rot=Basis(Vector3.UP,i*TAU/16.)
		box(rot.z*2.039+Vector3.UP*.107,.728,.067,.218,IVORY if i%4 else GOLD,rot)
		box(rot.z*1.754+Vector3.UP*.134,.152,.014,.139,AMBER,rot*Basis(Vector3.UP,PI*.25))
	for s in [-1,1]:
		var p=Vector3(s*1.57,.13,-.74)
		box(p+Vector3.UP*.159,.634,.339,.623,SHALE)
		box(p+Vector3.UP*.338,.526,.107,.525,PINE)
		if trial:
			box(p+Vector3.UP*.876,.383,1.156,.395,color)
			for h in [.519,1.31]:
				box(p+Vector3.UP*h,.478,.097,.48,AMBER)
			star(p+Vector3(0,.93,.216),.214,IVORY)
		else:
			box(p+Vector3.UP*.626,.242,.621,.219,BARK)
			lamp(p+Vector3.UP*1.143,1.04)
	if trial:
		for i in 16:
			var a=i*PI/16.
			var b=(i+1)*PI/16.
			var c=Vector3(0,1.535,-.74)
			var p=c+Vector3(cos(a),sin(a),0)*1.57
			var q=c+Vector3(cos(b),sin(b),0)*1.57
			rod(p,q,.393,AMBER if i%4==0 else color)
			rod(p+Vector3.BACK*.181,q+Vector3.BACK*.181,.069,JADE)
			if i%2==0: gem(p+Vector3.BACK*.212,.119,IVORY)
		face(Vector3(0,3.12,-.581),.439,.185,BARK)
		face(Vector3(0,3.12,-.462),.366,.127,trim)
		star(Vector3(0,3.12,-.377),.37,GOLD)

# 每种试炼只烘焙一份布景。完成后，原地留下点亮的徽记。
func landmark(mode:String):
	match mode:
		"classify":
			for i in 9:
				var a=i*PI/8
				var p=Vector3(cos(a)*1.96,.67+sin(a)*1.97,-1.19)
				box(p,.46,.53,.51,ROCK if i%2 else SHALE,Basis(Vector3.BACK,a))
				star(p+Vector3.BACK*.261,.158,AMBER)
			face(Vector3(0,2.65,-.817),.397,.156,BARK)
			face(Vector3(0,2.65,-.72),.332,.119,GOLD)
		"complete","bridge":
			for s in [-1,1]:
				var p=Vector3(s*1.99,.15,.61)
				box(p+Vector3.UP*.48,.19,1.,.19,OAK)
				box(p+Vector3.UP*.95,.23,.108,.23,AMBER)
				beam(p+Vector3.UP*.76,p+Vector3(-s*.428,.87,-1.37),.13,.126,BARK)
				for i in 3:
					box(p+Vector3(.02*s,.12*i,-.355),.27,.1,.93,PINE if i%2 else OAK)
		"tune":
			for s in [-1,1]:
				var p=Vector3(2.11*s,0,-.99)
				rod(p,p+Vector3.UP*2.86,.134,OAK)
				gem(p+Vector3.UP*2.86,.246,AMBER)
				for i in 3:
					var q=p+Vector3(-s*.21*i,2.35+.125*i,0)
					rod(q,q+Vector3.DOWN*.55,.084,GOLD)
					gem(q+Vector3.DOWN*.59,.115,JADE)
		"memory":
			for s in [-1,1]:
				for i in 3:
					var p=Vector3(s*(1.996-.16*i),.688+i*.488,-.44)
					box(p,.47,.57,.117,BARK,Basis(Vector3.BACK,-s*.25))
					box(p+Vector3.BACK*.055,.418,.527,.059,SEA,Basis(Vector3.BACK,-s*.25))
					star(p+Vector3.BACK*.096,.172,GOLD)
		"constellation":
			for i in 7:
				var p=Vector3((i-3)*.629,2.14+.38*sin(i*2.1),-.315)
				star(p,.231,AMBER)
				if i>0: rod(p,Vector3((i-4)*.629,2.14+.38*sin((i-1)*2.1),-.315),.024,GOLD)
		"lit":
			for s in [-1,1]:
				var p=Vector3(s*1.53,.16,.987)
				drum(p,.246,.113,SEA)
				star(p+Vector3.UP*.33,.29,GOLD)
				gem(p+Vector3.UP*.685,.12,JADE)
