extends RefCounted
# 触发点沿用主线索引。寻路只负责抵达，现场动作在探索中完成。
const TRACKS=[
	"acdbjhtfbtdjhcdtfbdhfc",
	"bcdtjdahbdfdtchdfhjbat",
	"dctjhdafbtcdthjdbahfct"
]
const ACTION={"a":"靠近调查","d":"上前交谈","c":"唤醒机关","j":"跳跃落地","h":"持续蓄力","t":"点亮星纹","b":"合拍敲击","f":"搜集星火"}
const EVENTS=["拾取橡果","抵达村口","跳跃三次","走上桥面","徒步探索 40 米"]
var host
var index=-1
var kind=""
var active=false
var armed=false
var count=0
var phase=0.
var pattern=[]
var panel
var note
var gauge
var marker
var trigger
var dots=[]
var sparks=[]
var announced={}
var offer
var side_id=-1
var remaining=0.
var leaps=0
var walked=0.
var jumped=false
var pressed=false

func _init(scene):
	host=scene

func bind():
	index=host.book.progress
	kind=TRACKS[int(host.book.state.chapter)][index] if index<22 else ""
	armed=false
	var x=host.w*.5
	var y=host.h
	panel=host.put(Control.new(),x-343,y-285,686,184)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.rect(0,0,686,184,Color("103440f4"),30).reparent(panel,false)
	note=host.label("",12,4,662,66,24,host.PAPER)
	note.reparent(panel,false)
	gauge=host.rect(39,79,360,22,host.SEA,11)
	gauge.reparent(panel,false)
	host.rect(165,0,94,22,host.GOLD,9).reparent(gauge,false)
	marker=host.rect(0,-8,13,38,host.MINT,5)
	marker.reparent(gauge,false)
	trigger=host.button("",430,76,229,81,act,host.GOLD,host.INK,24)
	trigger.reparent(panel,false)
	trigger.button_down.connect(hold.bind(true))
	trigger.button_up.connect(hold.bind(false))
	for i in 3:
		var b=host.button(["日","月","星"][i],57+i*196,79,178,79,signal_at.bind(i),[host.GOLD,host.MINT,host.PAPER][i],host.INK,30)
		b.reparent(panel,false)
		dots.append(b)
	offer=host.button("",32,214,326,68,accept_offer,host.SEA,host.PAPER,20)
	offer.hide()
	panel.hide()

func detach():
	for spark in sparks: spark.queue_free()
	sparks.clear()
	dots.clear()
	active=false
	pressed=false
	jumped=false
	side_id=-1
	remaining=0.

func discover(i):
	if host.screen!="explore" or announced.has(i) or active or side_id>=0: return
	if host.book.state.flags.has(host.book.ch.dungeons[i].id): return
	announced[i]=true
	side_id=i
	remaining=8.
	offer.text="发现   ·   "+host.book.ch.dungeons[i].name+"   ›"
	offer.show()

func accept_offer():
	if side_id<0 or host.screen!="explore": return
	host.begin(host.dungeon(side_id))

func hold(value):
	pressed=value

func start():
	if host.screen!="explore" or index>=22 or index!=host.book.progress: return
	if active: return
	if kind in ["a","c"]:
		if kind=="c" and not host.book.stage(index).has("npc"):
			host.begin(host.book.stage(index))
		else: host.intro()
		return
	active=true
	offer.hide()
	panel.show()
	phase=0.
	count=0
	pressed=false
	jumped=false
	gauge.visible=kind in ["b","h"]
	trigger.visible=kind not in ["t","f"]
	for b in dots: b.visible=kind=="t"
	match kind:
		"d":
			trigger.position.x=229
			var task=host.book.stage(index)
			trigger.text="交谈" if task.has("npc") else "查看委托"
			note.text=task.get("speaker",task.name)+"    ·    等你来帮忙"
		"b":
			trigger.text="敲击"
			note.text="指针进入金色区时敲击两次"
		"h":
			trigger.text="按住蓄力"
			note.text="按住蓄力，填满整条能量槽"
			gauge.get_child(0).hide()
		"j":
			trigger.text="跳跃"
			note.text="在机关附近跳起并落地，震开封印"
		"t":
			pattern=[0,1,2]
			pattern.shuffle()
			update_pattern()
		"f":
			panel.hide()
			for i in 3:
				var point=host.land.sites[index]+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)*1.53
				var spark=host.land.prop(host.land,"ball",point+Vector3.UP*(host.land.floor_height(point)+.72),Vector3.ONE*.51,host.GOLD)
				host.land.prop(spark,"ball",Vector3.UP*.47,Vector3.ONE*.46,host.MINT)
				sparks.append(spark)

func update_pattern():
	var line=""
	for i in pattern: line+=["日","月","星"][i]+"   "
	note.text="依次点亮   "+line+"    %d / 3"%count

func signal_at(i):
	if not active or kind!="t": return
	if i==pattern[count]: count+=1
	else: count=0
	if count==3: launch()
	else: update_pattern()

func launch():
	if not active or host.screen!="explore" or index!=host.book.progress: return
	var task=host.book.stage(index)
	if task.has("npc"): host.intro()
	else: host.begin(task)

func act():
	if not active: return
	if kind=="d": host.intro()
	if kind=="j": host.jump()
	if kind=="b":
		if marker.position.x>=165 and marker.position.x<=259:
			count+=1
			phase=0.
			marker.position.x=0
			note.text="第一拍成功！再敲一次"
			if count==2: launch()
		else: note.text="再看准金色区    ·    %d / 2"%count

func tick(dt,manual,landed):
	if host.screen!="explore": return
	if remaining>0.:
		remaining-=dt
		if remaining<=0.:
			side_id=-1
			offer.hide()
	if landed:
		leaps+=1
		if leaps>=3: discover(2)
	if manual: walked+=host.distance
	if walked>=40.: discover(4)
	if host.land.near_door(host.pos): discover(1)
	if host.land.inside(host.pos)=="bridge" or host.pos.distance_to(host.land.terrain.bridge)<1.5: discover(3)
	if index>=22 or index!=host.book.progress: return
	var dist=host.pos.distance_to(host.land.sites[index])
	if dist>4.5:
		armed=true
		if active:
			active=false
			jumped=false
			pressed=false
			for spark in sparks: spark.queue_free()
			sparks.clear()
			panel.hide()
		return
	if not active:
		if armed and manual and dist<2.15 and not host.visiting and host.altitude==0.:
			armed=false
			start()
		return
	match kind:
		"b":
			phase+=dt*3.1
			marker.position.x=173.*(1.-cos(phase))
		"h":
			phase=clampf(phase+dt*(1.12 if pressed else -2.),0.,1.)
			marker.position=Vector2.ZERO
			marker.size=Vector2(maxf(1.,360.*phase),22)
			if phase>=1.: launch()
		"j":
			if host.altitude>.12: jumped=true
			if jumped and landed: launch()
		"f":
			phase+=dt
			for i in sparks.size():
				var spark=sparks[i]
				if not spark.visible: continue
				var at=Vector3(spark.position.x,0,spark.position.z)
				spark.position.y=host.land.floor_height(at)+.82+.13*sin(phase*4.+i)
				if at.distance_to(host.pos)<.86:
					spark.hide()
					count+=1
			if count==3: launch()
