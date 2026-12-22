extends RefCounted
const NAMES=["疾风步","守护心","洞察力","寻宝术"]
const LIMIT=6

# 等级和已获得的点数只由经验推导，切换探险家、重玩或读旧档都不重复发放。
static func threshold(rank):
	return rank*30+5*rank*(rank-1)

static func level(xp):
	var lv=1
	while lv<24 and xp>=threshold(lv): lv+=1
	return lv

static func validate(values,xp):
	if not values is Array or values.size()!=4: return false
	var used=0
	for rank in values:
		if not (rank is int or rank is float) or int(rank)!=rank or rank<0 or rank>LIMIT: return false
		used+=int(rank)
	return used<=level(xp)

static func detail(i,n):
	match i:
		0: return "奔跑 +%d%%   ·   跳跃高度 +%d%%"%[n*6,n*5]
		1: return "每次挑战可抵挡 %d 次失误"%n
		2: return "寻路提示 %d 次   ·   记忆预览 +%.1f 秒"%[n,n*.6]
		_: return "拾取距离 %.1f 米   ·   拾取额外经验 +%d"%[1.4+n*.4,n]

static func panel(g):
	var book=g.book
	var lv=book.level()
	var x=g.w*.5
	var y=g.h*.5
	g.modal("talents","主角成长    ·    "+book.data.catalogs.HERO_CATALOG[g.selected].name,g.explore)
	g.rect(x-490,y-230,304,452,g.INK,30)
	g._release_active_preview()
	var frame=SubViewportContainer.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.put(frame,x-476,y-229,276,258)
	frame.stretch=true
	g.active_preview_frame=frame
	var stage=SubViewport.new()
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_DISABLED
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	frame.add_child(stage)
	var avatar=g.hero.duplicate()
	stage.add_child(avatar)
	avatar.show()
	avatar.position=Vector3.ZERO
	avatar.rotation=Vector3(0,.3,0)
	var pose=preload("res://scripts/motion.gd").new(avatar)
	pose.pose(.02,0.,0.,0.,0.,true,func(_p):return 0.)
	var lens=Camera3D.new()
	stage.add_child(lens)
	lens.position=Vector3(0,1.57,4.38)
	lens.fov=38
	lens.look_at(Vector3.UP*1.26)
	var lamp=DirectionalLight3D.new()
	stage.add_child(lamp)
	lamp.rotation_degrees=Vector3(-38,-33,0)
	g.label("等级 %d    ·    %s"%[lv,["见习旅人","林地向导","秘境行者","星海领航员","万象守护者"][mini(4,int(lv/5))]],x-484,y+25,292,56,22,g.GOLD)
	var xp=int(book.state.xp)
	var goal=threshold(lv)
	var base=threshold(lv-1)
	var ratio=1. if lv==24 else float(xp-base)/(goal-base)
	g.rect(x-457,y+92,238,12,g.SEA,6)
	if ratio>0: g.rect(x-457,y+92,238*ratio,12,g.MINT,6)
	g.label("经验  %d / %d"%[xp,goal] if lv<24 else "已满级    ·    %d 经验"%xp,x-485,y+107,294,49,20,g.PAPER)
	g.label("可分配   %d 点"%book.points(),x-485,y+151,294,58,26,g.MINT)
	for i in 4:
		var top=y-229+i*114
		var n=int(book.state.talents[i])
		g.rect(x-158,top,642,105,Color("e2efe3"),21)
		g.label(NAMES[i]+"    %d / 6"%n,x-132,top+4,304,48,25,g.INK,true)
		g.label(detail(i,n),x-132,top+47,451,48,20,g.SEA,true)
		for j in LIMIT: g.rect(x+100+j*24,top+22,18,12,g.SEA if j<n else Color("b3cfc6"),4)
		g.button("−",x+296,top+16,74,73,g.distribute.bind(i,-1),g.PAPER,g.INK,34).disabled=n==0
		var can=book.points()>0 and n<LIMIT
		g.button("+",x+387,top+16,74,73,g.distribute.bind(i,1),g.GOLD if can else Color("c6dbd5"),g.INK,34).disabled=not can
	g.label("升级获得能力点，可随时用减号收回。所有造型共用成长进度。" if not g.save_error else "未能写入存档，请检查存储空间。",x-478,y+243,944,58,22,g.SEA)
