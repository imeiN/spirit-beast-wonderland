extends RefCounted
# 进度以原始关卡标识为键，和 2D、WebGL 版分开保存。
const FILE = "user://dawn-v1.json"
const SPOTS = {1:"owl",3:"beaver",4:"lark",6:"boss",8:"windmill",11:"mechcoon",13:"mine",15:"frog",17:"observatory",19:"sheep",21:"pinwheel"}
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
const Talent=preload("res://scripts/talents.gd")
var state = {"talents":[0,0,0,0],"hat":"none","hats":["none"],"mastery":{},"mistakes":{},"hero":"","pet":"","pets":[],"chapter":0,"flags":{},"nuts":0,"xp":0,"dust":0,"growth":{},"collected":{},"furniture":{"cushion":[-1.5,0.9]}}
var save_path = FILE
var valid = true
var ch: Dictionary:
	get: return data.chapters[int(state.chapter)]
var progress: int:
	get:
		for i in ch.mainline.size():
			if not state.flags.has(ch.mainline[i].flag):
				return i
		return ch.mainline.size()

func restore():
	for suffix in ["",".backup"]:
		if not FileAccess.file_exists(save_path+suffix):
			continue
		var old = JSON.parse_string(FileAccess.get_file_as_string(save_path+suffix))
		if old is Dictionary:
			old.merge({"talents":[0,0,0,0],"hat":"none","hats":["none"],"mastery":{},"mistakes":{}})
		if old is Dictionary and not old.has("furniture"):
			old.furniture=state.furniture.duplicate(true)
		if not old is Dictionary or not old.has_all(state.keys()):
			continue
		if not old.furniture is Dictionary or not old.hats is Array or not old.hat in data.catalogs.HAT_CATALOG or not old.hat in old.hats: continue
		if not old.mastery is Dictionary or not old.mistakes is Dictionary: continue
		var safe=true
		for key in old.furniture:
			var pair=old.furniture[key]
			if not key in data.catalogs.FURNITURE_CATALOG or not pair is Array or pair.size()!=2 or not (pair[0] is float or pair[0] is int) or not (pair[1] is float or pair[1] is int):
				safe=false
		if not safe: continue
		if not data.catalogs.HERO_CATALOG.has(old.hero) or not data.catalogs.SPIRIT_CATALOG.has(old.pet):
			continue
		if not (old.flags is Dictionary and old.growth is Dictionary and old.collected is Dictionary and old.pets is Array):
			continue
		if str(old.chapter).is_valid_float() and int(old.chapter) in range(data.chapters.size()):
			if not (old.xp is float or old.xp is int) or old.xp<0: continue
			if not Talent.validate(old.talents,old.xp): old.talents=[0,0,0,0]
			old.talents=old.talents.map(func(n):return int(n))
			state = old
			valid = true
			return
	valid = not FileAccess.file_exists(save_path)

func save():
	if not valid:
		return false
	var f = FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(state))
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	if not ok: return false
	var path = ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(path) and JSON.parse_string(FileAccess.get_file_as_string(path)) is Dictionary:
		if DirAccess.copy_absolute(path,path+".backup") != OK: return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK

func select(id):
	state.hero=id
	state.pet=data.catalogs.HERO_CATALOG[id].starterPet
	if not state.pet in state.pets: state.pets.append(state.pet)

func stage(i:int) -> Dictionary:
	var step = ch.mainline[i]
	var spec = step.duplicate(true)
	spec.name=step.title
	spec.motif="quiz"
	spec.subject="science"
	spec.reward={"acorns":12,"xp":18,"stardust":1}
	if step.has("trial"):
		for t in ch.trials:
			if t.id==step.trial: spec.merge(t,true)
	elif state.chapter==0:
		var key = SPOTS[i+1]
		spec.merge(ch.npcs.get(key,ch.landmarks.get(key,{})),true)
		spec.id=step.id
		if ch.npcs.has(key):
			spec.npc=key
			for dialog in ch.dialogs.values():
				if dialog.initial.npc==key:
					spec.speaker=dialog.initial.speaker
					if i==5: spec.lines=dialog.initial.lines
		if i+1 in [1,3,4]:
			var puzzle = ch.puzzles[{1:"altar_oracle",3:"bridge_balance",4:"sonic_minecart"}[i+1]]
			spec.puzzle=puzzle
			spec.motif=puzzle.template
			spec.subject="chinese"
			spec.reward=puzzle.reward
			spec.lines=ch.dialogs[{1:"owl_altar",3:"beaver_bridge",4:"lark_minecart"}[i+1]].initial.lines
		elif i==5:
			spec.motif="battle"
			spec.reward={"acorns":50,"xp":80,"stardust":0}
		else:
			spec.subject={8:"science",11:"heart",13:"math",15:"science",17:"science",19:"heart",21:"art"}[i+1]
	else:
		for sigil in ch.sigils:
			if sigil.flag==step.flag:
				spec.merge(sigil,true)
				spec.subject=sigil.domain
	if state.chapter==0:
		match spec.flag:
			"trial_main_memory":
				# 修桥前的两处任务都在西岸。保留旧存档的任务键。
				spec.x=-22.
				spec.z=-12.
				spec.title="森林引水"
				spec.name=spec.title
				spec.motif="grove"
				spec.domain="math"
				spec.subject="math"
				spec.hint="去西岸花圃，分配水源，让三种植物重新开花"
				spec.lines=["溪水回来了，可三座花圃还渴着呢。","调节水闸，留意雨水、阳光和水流方向。最后还要为小动物留水！"]
				spec.verse="八轮引水    ·    观察、应用、推理、综合"
				spec.story="花圃重新开花了！你学会了分配水源、倒推水量，还给小动物留下了饮用水。"
			"mine_spun":
				spec.motif="rail"
				spec.npc="mechcoon"
				spec.speaker="发条小狸猫"
				spec.lines=["矿洞里的齿轮停了！和我一起搭矿车，沿途收集六颗星晶，重新点亮矿灯。","看准星晶在哪条轨道，点左、中、右切换。错过星晶会失去一颗爱心。"]
				spec.verse="矿灯亮起后，前往星湖的北桥就会开启。"
	return spec

func level():
	return Talent.level(state.xp)

func points():
	var available=level()
	for n in state.talents: available-=int(n)
	return available

func adjust(i,delta):
	if i<0 or i>=4 or not delta in [-1,1]: return false
	var next=state.talents[i]+delta
	if next<0 or next>Talent.LIMIT or (delta>0 and points()==0): return false
	state.talents[i]=next
	return true

func reward(spec:Dictionary) -> Dictionary:
	var key = spec.get("flag",spec.id)
	if state.flags.has(key): return {}
	var multiplier = 1.0
	if spec.has("trial") or not spec.has("flag"):
		multiplier=ch.tierCfg[str(int(spec.get("tier",1)))].rewardMul
	var prize = {"nuts":roundi(spec.reward.acorns*multiplier),"xp":roundi(spec.reward.xp*multiplier),"dust":int(spec.reward.get("stardust",0))}
	var previous=level()
	for k in prize: state[k]+=prize[k]
	if level()>previous: prize.up=level()-previous
	var subject=spec.get("domain",spec.subject)
	state.growth[subject]=state.growth.get(subject,0)+2
	state.flags[key]=true
	var unlock={"boss_defeated":"sunbird","mechcoon_met":"mechcoon","altar_lit":"firefly","bridge_repaired":"sprout","cart_cleared":"cloud"}.get(key,"")
	if unlock!="" and not unlock in state.pets:
		state.pets.append(unlock)
		prize.pet=data.catalogs.SPIRIT_CATALOG[unlock].name
	return prize

func wear(id):
	if not id in data.catalogs.HAT_CATALOG: return false
	if not id in state.hats:
		var cost=data.catalogs.HAT_CATALOG[id].cost
		if state.nuts<cost: return false
		state.nuts-=cost
		state.hats.append(id)
	state.hat=id
	return true

func record(topic,correct,qid=""):
	if not topic in ch.topics: return
	var entry=state.mastery.get(topic,{"correct":0,"attempts":0})
	entry.attempts+=1
	entry.correct+=int(correct)
	entry.last=int(Time.get_unix_time_from_system())
	state.mastery[topic]=entry
	if qid!="":
		if correct: state.mistakes.erase(qid)
		else: state.mistakes[qid]=true

func mastery(topic):
	var e=state.mastery.get(topic)
	if not e is Dictionary or not e.has_all(["correct","attempts","last"]): return 0.0
	var days=maxf(0,Time.get_unix_time_from_system()-e.last)/86400.0
	return clampf(float(e.correct)/maxf(4,e.attempts),0,1)*clampf(1-days*.08,.45,1)

func stars(topic):
	var m=mastery(topic)
	return 3 if m>=.8 else 2 if m>=.5 else 1 if m>0 else 0
