extends RefCounted
# 水量单位为格。先分水，再按当轮的天气、排水和水渠规则结算。
const NAMES=["向日葵","薄荷","睡莲"]
const TITLES=["唤醒幼苗","读懂水位","雨前留空","烈日蒸发","沿渠传水","倒推水量","两种方案","守住水源"]
const LEVELS=["观察","应用","推理","综合"]
const TOPICS=["math20","math20","math_life","math_life","math20","math_pattern","math_life","math_life"]
const CLUES=[
	"看三座水箱，把各自缺的水补齐。多分的水可以收回。",
	"已有的水也算在目标里。用目标减去原有水量。",
	"先给每座花圃预留一格雨水，再想现在还缺几格。",
	"要补回晒掉的水。哪两座没有遮阳棚？",
	"从上游多放的水会流向下游。检查水流前后总量是否相同。",
	"把三份一样多的水放好，再看还要加几个一格。",
	"先满足每处的最低水位，再试着把多余的一格换个地方。",
	"先扣除留给动物的水。再按雨量倒推各花圃该开几格。"
]
var stage=0
var initial=[0,0,0]
var taps=[0,0,0]
var target=[]
var effect=[]
var budget=0
var reserve=0
var title=""
var rule=""
var feedback=""
var first_plan=[]
var mistakes=0
var helped=false
var clean=0
var seed_value=0
var attempts=0

func _init():
	prepare()

func prepare():
	seed_value=randi_range(0,1)
	var n=seed_value
	initial=[0,0,0]
	taps=[0,0,0]
	effect=[0,0,0]
	reserve=0
	attempts=0
	helped=false
	first_plan=[]
	feedback=""
	title=TITLES[stage]
	match stage:
		0:
			target=[1,2,3]
			rule="从左到右，给三座花圃分别送 1、2、3 格水。"
		1:
			initial=[1+n,2,1]
			target=[3+n,3+n,4]
			rule="水箱里已有一些水。补到木牌标出的水位，不能溢出。"
		2:
			initial=[1,0,1]
			effect=[1,1,1]
			target=[3+n,4,3]
			rule="马上会下雨，每座花圃各增加 1 格。雨后要刚好到目标。"
		3:
			initial=[1,1,1]
			effect=[-1,0,-1]
			target=[2+n,3,3]
			rule="薄荷有遮阳棚。另两处各会蒸发 1 格，晒后要到目标。"
		4:
			effect=[-1,0,1]
			target=[2+n,3,4]
			rule="开闸后，向日葵的 1 格水会流进睡莲池。引水后要到目标。"
		5:
			target=[1+n,2+n,3+n]
			rule="用完全部水。薄荷比向日葵多 1 格，睡莲又比薄荷多 1 格。"
		6:
			target=[2,1+n,2]
			rule="每座至少达到木牌水位。分完水，再换一种分法，两种都要成立。"
		7:
			reserve=2+n
			effect=[0,1,1]
			target=[2+n,3+n,4+n]
			rule="留 %d 格给小动物。薄荷和睡莲各得 1 格雨，雨后三处水位从左到右依次多 1 格。"%reserve
	budget=total(target)-total(initial)-total(effect)+reserve+int(stage==6)

func total(values):
	return values[0]+values[1]+values[2]

func left():
	return budget-total(taps)

func set_tap(i,value):
	if i<0 or i>=3: return
	taps[i]=clampi(value,0,mini(6-initial[i],left()+taps[i]))
	feedback=""

func verify():
	if left()!=reserve:
		return "水源还要留 %d 格，现在留了 %d 格。先检查总量。"%[reserve,left()] if reserve else "还有 %d 格水没分完，试试打开别的水闸。"%left()
	var final=[]
	for i in 3: final.append(initial[i]+taps[i]+effect[i])
	if stage==5 or stage==7:
		for i in [1,2]:
			if final[i]!=final[i-1]+1:
				return "%s和%s结算后为 %d、%d 格，右边应该比左边多 1 格。"%[NAMES[i-1],NAMES[i],final[i-1],final[i]]
		return ""
	for i in 3:
		if final[i]<target[i] or (stage!=6 and final[i]>target[i]):
			var change=effect[i]
			var math="%d + %d"%[initial[i],taps[i]]
			if change!=0: math+=(" + 1" if change>0 else " − 1")
			return "%s：%s = %d 格，%s %d 格。"%[NAMES[i],math,final[i],"至少要" if stage==6 else "目标是",target[i]]
	if first_plan==taps: return "这和上次一样。试着把多出的一格送到另一座花圃。"
	return ""

func submit():
	feedback=verify()
	if feedback!="":
		attempts+=1
		mistakes+=1
		return false
	if stage==6 and first_plan.is_empty():
		first_plan=taps.duplicate()
		feedback="第一种可行！收回一格再送到别处，找出第二种方案。"
		return false
	if attempts==0 and not helped: clean+=1
	stage+=1
	if stage<TITLES.size(): prepare()
	return true
