extends RefCounted
# 每组共用一个情境。第二步使用第一步求出的量，再改变一个条件。
static func numbers(value,unit=""):
	# 干扰项不固定在答案两侧，避免总能选三个数的中位数。
	var gaps=[-3,-2,-1,1,2,3]
	gaps.shuffle()
	var options=[str(value)+unit]
	for gap in gaps:
		if value+gap>=0: options.append(str(value+gap)+unit)
		if options.size()==3: break
	return options

static func item(topic,text,value,unit,clue,step):
	return {"topicId":topic,"subject":"math","id":"","part":step,
		"quiz":{"q":text,"a":0,"hint":clue,"opts":numbers(value,unit)}}

static func pair(chapter,isle,tier):
	var a=randi_range(2,4)
	var b=randi_range(2,3)
	var c=randi_range(1,2)
	var n=a+b
	var k=a*b
	var extra=tier>=3
	match str(int(chapter))+isle:
		"0west":
			var m=n+(2 if extra else 1)
			return [item("math20","风车转了 %d 圈，风停前又转了 %d 圈。共转几圈？"%[a,b],n," 圈","合并前后两段。",1),
				item("math_life","共转 %d 圈。每圈抽 2 桶水，浇花用掉 %d 桶，还剩多少？"%[n,m],2*n-m," 桶","把两个相同的圈数相加，再减去用掉的水。",2)]
		"0east":
			return [item("math20","两辆矿车分别有 %d 块和 %d 块晶石。一共有多少块？"%[a,b],n," 块","两辆车的数量合起来。",1),
				item("math_life","共 %d 块晶石。留下 %d 块作样品，余下都装进能放 8 块的空箱。还空几格？"%[n,c],8-n+c," 格","留下的样品不进箱。先算进箱的数量。",2)]
		"0north":
			return [item("math_pattern","星湖灯阵每排比前一排多 %d 盏。首排 %d 盏，第三排有多少？"%[b,a],a+2*b," 盏","从第一排到第三排增加了两次。",1),
				item("math20","第三排 %d 盏，第二排少 %d 盏。两排共坏了 %d 盏，还有几盏亮？"%[a+2*b,b,c],2*a+3*b-c," 盏","先还原第二排，再合并并减去坏灯。",2)]
		"0south":
			return [item("math20","牧场有 %d 只羊，其中 %d 只在树下，其余在坡上。坡上几只？"%[n,b],a," 只","总数里已经包含树下的羊。",1),
				item("math_life","坡上 %d 只羊，每只吃 2 束草。现有 %d 束，至少再割几束？"%[a,b],2*a-b," 束","先算需要多少，再看还差多少。",2)]
		"1main":
			return [item("time_clock","观察池塘，从上午 8:10 开始，过了 %d 分钟。现在是 8 点几分？"%[a*10],10+a*10," 分","时针还在 8 和 9 之间。",1),
				item("time_clock","现在是 8:%d，9:00 开船。走到码头要 %d 分钟，还能观察几分钟？"%[10+a*10,b+2],50-a*10-b-2," 分钟","先算离整点的时间，再扣掉路程。",2)]
		"1west":
			return [item("mul_table","果园里有 %d 筐梨，每筐 %d 个。共有多少个？"%[a,b],k," 个","这是几个相同数量的和。",1),
				item("div_basic","%d 个梨平均分给 %d 人。每人吃了 1 个，每人还剩几个？"%[k,b],a-1," 个","先平均分，再从每个人那份里减。",2)]
		"1east":
			return [item("math_measure","两条彩带分别长 %d 厘米和 %d 厘米。接头重叠 %d 厘米，接好后多长？"%[10*a,10*b,c],10*n-c," 厘米","重叠的部分只能算一次。",1),
				item("math_measure","接好的彩带长 %d 厘米。每封信要 10 厘米，最多能绑几封？"%[10*n-c],n-1," 封","不足 10 厘米的余料不能再绑一封。",2)]
		"1north":
			return [item("math_data","雪地足迹记录：上午 %d 行，下午比上午多 %d 行。全天共几行？"%[a,b],2*a+b," 行","先算下午，再合计全天。",1),
				item("math_100","共记下 %d 行，其中 %d 行重复。若目标是 15 行不同足迹，至少再找几行？"%[2*a+b,c],15-2*a-b+c," 行","先剔除重复记录，再与目标比较。",2)]
		"2main":
			return [item("mul_begin","珊瑚苗排成 %d 排，每排 %d 株。共有几株？"%[a,b],k," 株","每排的数量相同。",1),
				item("math_calc3","%d 株苗排成 %d 排，每排一样多。每排最东边 1 株移走后，还剩几株？"%[k,a],k-a," 株","每排都要移走一株。",2)]
		"2west":
			return [item("data_stats","前两次潮位记录为 %d 厘米和 %d 厘米。两次相差多少厘米？"%[a*10,a*10+b],b," 厘米","用高水位减低水位。",1),
				item("math_calc3","刚才上涨 %d 厘米到 %d 厘米。若接下来下降刚才涨幅的两倍，潮位是多少？"%[b,a*10+b],a*10-b," 厘米","现在的水位要减去两份涨幅。",2)]
		"2east":
			return [item("math_perimeter","长方形信封长 %d 厘米、宽 %d 厘米。沿四边贴彩带，要多少厘米？"%[n,b],2*(n+b)," 厘米","两条长边加两条短边。",1),
				item("math_calc3","每封用 %d 厘米。做两封后还剩 %d 厘米，原来有多少厘米？"%[2*(n+b),c],4*(n+b)+c," 厘米","倒着推，把用掉的和剩下的合起来。",2)]
		_:
			return [item("data_stats","灯塔记录了 %d 艘红船、%d 艘蓝船和 %d 艘白船。一共几艘？"%[a,b,c],n+c," 艘","合并三种颜色的记录。",1),
				item("math_calc3","共 %d 艘船，每艘需要 3 盏灯。已装好 %d 盏，还差几盏？"%[n+c,a],3*(n+c)-a," 盏","先算所有船总共要几盏灯。",2)]
