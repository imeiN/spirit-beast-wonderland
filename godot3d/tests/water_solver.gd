extends RefCounted
# 独立枚举水闸组合，用题面的守恒条件检验答案。
static func solutions(p):
	var plans=[]
	for a in range(7-p.initial[0]):
		for b in range(7-p.initial[1]):
			var c=p.budget-p.reserve-a-b
			if c<0 or c+p.initial[2]>6: continue
			var plan=[a,b,c]
			var ok=true
			if p.stage==5: ok=(b==a+1 and c==b+1)
			elif p.stage==7: ok=(b==a and c==b+1)
			else:
				for i in 3:
					var level=p.initial[i]+plan[i]+p.effect[i]
					if level<p.target[i] or (level!=p.target[i] and p.stage!=6): ok=false
			if ok: plans.append(plan)
	return plans

static func fill(p):
	var answers=solutions(p)
	assert(answers.size()==(3 if p.stage==6 else 1))
	var plan=answers[0] if p.first_plan.is_empty() else answers[1]
	for i in 3: p.set_tap(i,0)
	for i in 3: p.set_tap(i,plan[i])
