extends RefCounted
# 所有界面共用一个回合状态机，延时由场景驱动，离开即停止结算。
const Cases=preload("res://scripts/field_cases.gd")
var spec:Dictionary
var mode:String
var cfg:Dictionary
var shields=0
var insight=0
var hearts=3
var rounds=[]
var cards=[]
var matched=[]
var first=-1
var second=-1
var index=0
var prompt=""
var hint=""
var delay=0.0
var seconds=0.0
var status="play"
var choices=[]
var answer=""
var wrong=[]
var prefix=""
var sequence=[]
var pattern_rule=""
var health=120
var cast=0
var skill=""
var battle:Dictionary
var shield=false

var journal
var recorded=false
var changed=false
var questions=[]
var grove
var extension=[]
var first_pass=0
var base_count=0

# 同一题只记录首次作答，原地改正不能清除错题。
func assess(correct):
	if recorded or spec.has("replay"):
		recorded=true
		return
	recorded=true
	if mode=="quiz":
		var q=questions[index]
		journal.record(q.topicId,correct,q.id)
	elif mode=="battle": journal.record(battle.skills[skill].topic,correct)
	elif spec.has("puzzle"): journal.record(spec.puzzle.topic,correct)
	else: return
	changed=true

func _init(book,task:Dictionary):
	journal=book
	spec=task
	cfg=book.ch.tierCfg[str(int(task.get("tier",1)))]
	hearts=int(cfg.hearts)
	if not task.has("practice") and not task.has("demo"):
		shields=int(book.state.talents[1])
		insight=int(book.state.talents[2])
	mode=task.motif
	var pool=book.ch.questions.filter(func(q):return q.subject==task.subject)
	if pool.is_empty(): pool=book.ch.questions.duplicate()
	pool.shuffle()
	if task.has("practice"):
		pool=book.ch.questions.filter(func(q):return q.id==task.practice)
	match mode:
		"grove":
			grove=preload("res://scripts/irrigation.gd").new()
			return
		"rail":
			choices=["左","中","右"]
			for i in 6:
				var lanes=choices.duplicate()
				lanes.erase("中" if i==0 else rounds.back())
				rounds.append(lanes.pick_random())
		"memory":
			var seen=[]
			for q in pool:
				var a=q.quiz.opts[int(q.quiz.a)]
				if a in seen: continue
				seen.append(a)
				cards.append([q.quiz.q,seen.size(),"问题"])
				cards.append([a,seen.size(),"答案"])
				if seen.size()==cfg.memPairs: break
			cards.shuffle()
			delay=cfg.memPeek+insight*.6
			prompt="把问题和答案配成一对"
			return
		"classify":
			var clues=["找出表示「日」的古画石","三个峰头连在一起，猜一个字","有时成河，有时成雨，猜一个字"]
			for bowl in task.puzzle.bowls:
				rounds.append([clues[rounds.size()],task.puzzle.stones,bowl.char,task.puzzle.wrongHint])
		"complete":
			for slot in task.puzzle.slots:
				rounds.append([slot.left+"  ___  "+slot.right,task.puzzle.blocks,slot.ans,task.puzzle.wrongHint])
			for pair in [["两","光滑的石子","颗"],["三","修桥图纸","张"],["两","通往桥头的小路","条"],["一","河边的小亭子","座"]]:
				rounds.append([pair[0]+"  ___  "+pair[1],task.puzzle.blocks,pair[2],"想想它是小颗粒、平面、长条，还是建筑。"])
		"bridge":
			for i in int(cfg.bridgeRounds):
				var a=randi_range(6,int(cfg.bridgeMax)-1)
				var b=randi_range(1,mini(12,a-1))
				var plus=a+b<=cfg.bridgeMax and i%2==0
				var n=a+b if plus else a-b
				if i>=2 and i%2==0:
					rounds.append(["%d  +  ?  =  %d"%[b,a+b],Cases.numbers(a),str(a),"用总长减去已知的长度。"])
				else:
					rounds.append(["%d  %s  %d  =  ?"%[a,"+" if plus else "−",b],Cases.numbers(n),str(n),"试试先凑成整十"])
		"tune":
			var tones=task.get("tones",[]).duplicate()
			if task.has("puzzle"):
				tones=[["马","mǎ",3]]
				var samples=book.ch.toneBank.duplicate()
				samples.shuffle()
				var keys=[1,2,4,3]
				keys.shuffle()
				for key in keys:
					tones.append(samples.filter(func(entry): return entry[2]==key).front())
			else:
				var more=book.data.chapters[0].toneBank.duplicate()
				more.shuffle()
				for t in more:
					if tones.size()>=cfg.tuneRounds: break
					if not tones.has(t): tones.append(t)
				tones.shuffle()
			for t in tones:
				var options=["一声  ˉ","二声  ˊ","三声  ˇ","四声  ˋ"]
				var text="「%s」 %s  是第几声？"%[t[0],t[1]]
				if rounds.size()>=2: text="「%s」单独读时是第几声？"%t[0]
				rounds.append([text,options,options[int(t[2])-1],"一平、二扬、三拐弯、四下降"])
		"constellation":
			sequence=task.get("seq",["1","2","3","4","5","6"]).duplicate()
			var alphabet=sequence[0]=="A"
			var skip=sequence[0]=="2"
			pattern_rule="按字母顺序从 A 连到 F" if alphabet else ("从 2 开始，每次加 2" if skip else "从 1 开始，依次连线")
			if int(task.get("tier",1))>=3:
				sequence.reverse()
				pattern_rule="从 %s 倒着连到 %s"%[sequence.front(),sequence.back()]
			choices=sequence.duplicate()
			for j in int(cfg.constDecoys): choices.append(["X","Y"][j] if alphabet else str(17+j))
			choices.shuffle()
			rounds=sequence
		"battle":
			battle=book.ch.battle
			rounds=["fire_couplet","water_huiyi","thunder_math"]
		_:
			if task.has("flag") and not task.has("practice"):
				# 先做关卡主题，再跨学科应用。优先挑选未掌握的知识点。
				build_set(book.ch.questions,task.subject,clampi(int(task.get("tier",1)),1,4))
			else:
				var count=1 if task.has("practice") else int(cfg.quizRounds)
				for q in pool.slice(0,count): add_question(q)
	next()

func add_question(q):
	questions.append(q)
	rounds.append([q.quiz.q,q.quiz.opts,q.quiz.opts[int(q.quiz.a)],q.quiz.hint])

func build_set(bank,subject,tier):
	extension=bank.duplicate()
	extension.shuffle()
	extension.sort_custom(func(a,b): return journal.mastery(a.topicId)<journal.mastery(b.topicId))
	var seen={}
	var subjects={}
	base_count=3+tier
	for i in range(base_count-2):
		var best=-1
		var score=-1
		for j in extension.size():
			var q=extension[j]
			var rank=0
			if not seen.has(q.topicId): rank+=3
			if not subjects.has(q.subject): rank+=5
			if i%3==0 and q.subject==subject: rank+=10
			if q.id in journal.state.mistakes: rank+=1
			if rank>score:
				score=rank
				best=j
		if best<0: break
		var chosen=extension.pop_at(best)
		seen[chosen.topicId]=true
		subjects[chosen.subject]=true
		add_question(chosen)
	for q in Cases.pair(journal.state.chapter,spec.island,tier):
		add_question(q)

func irrigate():
	if mode!="grove" or status!="play": return false
	var current=grove.stage
	var used_help=grove.helped
	var initial_try=grove.attempts==0
	var ok=grove.submit()
	if not spec.has("demo") and not spec.has("replay") and not used_help and initial_try and (ok or grove.attempts>0):
		journal.record(grove.TOPICS[current%grove.TOPICS.size()],ok)
		changed=true
	if ok:
		index=grove.stage
		if index==grove.stage_count():
			status="won"
			if not spec.has("demo") and not spec.has("replay"):
				journal.set_memory_choice("A02","upper_ladder" if grove.upper_grade else "main_channel")
	return ok

func next():
	recorded=false
	wrong=[]
	hint=""
	if mode=="battle":
		if skill=="":
			prompt="雾盾升起，试试对韵之风" if shield else "选择法术，唤醒迷糊云兽"
			choices=rounds.map(func(k):return battle.skills[k].title)
			answer=""
			return
		var q=battle.banks[skill].pick_random()
		prompt=q.q
		choices=q.pool.duplicate()
		prefix=q.hint
		answer=q.get("ans",q.get("a1",""))
		sequence=[q.a2] if q.has("a2") else []
		return
	if index==rounds.size():
		status="won"
		return
	if mode=="rail":
		answer=rounds[index]
		return
	if mode=="constellation":
		answer=sequence[index]
		prompt=pattern_rule
		return
	var item=rounds[index]
	prompt=item[0]
	choices=item[1].duplicate()
	if not mode in ["tune","classify"]: choices.shuffle()
	answer=item[2]
	prefix=item[3]
	if mode=="quiz" and rounds.size()>1:
		seconds=0. if base_count>0 else cfg.quizSec

func fail(text):
	if shields>0:
		shields-=1
		hint="守护心挡下失误！  "+text
		return
	hint=text
	hearts-=1
	if hearts<=0: status="lost"

func pick(i:int):
	if delay>0 or status!="play" or i<0: return
	if mode=="memory":
		if i>=cards.size() or i in matched or i==first: return
		if first==-1:
			first=i
			hint="再翻一张，找到另一半"
		elif cards[first][1]==cards[i][1]:
			matched.append_array([first,i])
			first=-1
			hint="配对成功！"
			if matched.size()==cards.size(): status="won"
		else:
			second=i
			delay=1.05
			fail("记住这两张牌的位置")
		return
	if i>=choices.size() or i in wrong: return
	if mode=="rail":
		if choices[i]!=answer:
			fail("错过了星晶，再试一次")
		else:
			index+=1
			next()
			hint="接到星晶了！"
		return
	if mode=="battle" and skill=="":
		skill=rounds[i]
		next()
		return
	if mode=="constellation" and choices[i] in sequence.slice(0,index): return
	if choices[i]!=answer:
		assess(false)
		wrong.append(i)
		var help="先找到「"+answer+"」" if mode=="constellation" else prefix
		if mode=="quiz" and not cfg.quizWrongHeart and base_count==0: hint=help
		else: fail(help)
		return
	if mode=="battle":
		if not sequence.is_empty():
			answer=sequence.pop_front()
			prompt=prompt.replace("【  】，","【"+choices[i]+"】，")
			hint="选第二个字"
			wrong=[]
			return
		assess(true)
		var power=battle.skills[skill]
		var damage=roundi(power.baseDmg*(.75+.6*journal.mastery(power.topic)))
		if shield and not power.breakShield: damage=roundi(damage*0.4)
		health=maxi(0,health-damage)
		hearts=mini(int(cfg.hearts),hearts+int(power.heal>0))
		cast+=1
		shield=cast%2==0
		skill=""
		if health==0: status="won"
		else:
			next()
			hint="命中！  −%d"%damage
		return
	var message="答对了！"
	if base_count>0:
		if not recorded: first_pass+=1
		elif not extension.is_empty():
			# 改正原题后再独立解决同类新题。错一次只追加一次。
			var topic=questions[index].topicId
			var j=extension.find_custom(func(q):return q.topicId==topic)
			if j<0: j=extension.find_custom(func(q):return q.subject==questions[index].subject)
			if j>=0:
				add_question(extension.pop_at(j))
				message="已改正，稍后再试一道同类题。"
	assess(true)
	index+=1
	next()
	hint=message

func tick(dt:float) -> bool:
	if status!="play": return false
	if delay>0:
		delay=maxf(0,delay-dt)
		if delay==0:
			first=-1
			second=-1
			hint=""
			return true
	if seconds>0:
		seconds=maxf(0,seconds-dt)
		if seconds==0:
			assess(false)
			fail("时间到了，再想想这道题。")
			if status=="play": seconds=cfg.quizSec
			return true
	return false
