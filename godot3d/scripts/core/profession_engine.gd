extends RefCounted
class_name ProfessionEngine
# 八大职业五阶专精与随身器械（PR01-PR08）+ 十二项双职旗舰工程（P2 先落地 CX01-CX04 实机工单）。
# 严守零金币原则：所有工程配比均使用虚拟「工程预算筹码（筹）」，带 14J 多目标线性约束校验！

const PROFESSIONS := {
	"PR01": {"name": "水道测绘师", "tool": "虹吸测绘水准仪", "tiers": ["见习量水", "支渠标定", "双账复核", "跨层测绘", "潮汐总测绘师"]},
	"PR02": {"name": "潮汐观星手", "tool": "十二拍便携星盘", "tiers": ["认星入门", "单周期记拍", "公倍数校准", "暗窗排期", "星潮领航师"]},
	"PR03": {"name": "机关修缮匠", "tool": "双齿扭力扳手", "tiers": ["清灰上油", "齿轮配比", "双轨调相", "跨层传力", "古锚大匠"]},
	"PR04": {"name": "生态巡察员", "tool": "静默声呐观察镜", "tiers": ["留痕记录", "单变量设邀", "编码定位", "三槽协奏", "群岛生态导师"]},
	"PR05": {"name": "风帆航海家", "tool": "偏风角航向尺", "tiers": ["辨风识浪", "短途标航", "多岛联程", "逆风折航", "外海拓航长"]},
	"PR06": {"name": "古文译史官", "tool": "三源拓印核证夹", "tiers": ["识象辨形", "近反核词", "多源比勘", "古碑校注", "万象典史官"]},
	"PR07": {"name": "声律调音师", "tool": "四声共振音叉", "tiers": ["辨平仄声", "音高标定", "三频和声", "回声解阵", "天籁调音师"]},
	"PR08": {"name": "工坊统筹师", "tool": "筹码帕累托算板", "tiers": ["物资清点", "单约束配料", "双约束平衡", "帕累托择优", "群岛总统筹"]}
}

# 4 项 P2 实机可玩双职融合旗舰工单（筹码约束与 14J 数学验证完全对齐）
const FLAGSHIP_PROJECTS := {
	"CX01": {
		"id": "CX01",
		"title": "CX01 跨岛潮汐测绘浮标阵",
		"pair": ["PR01", "PR02"],
		"unit_x": "长程浮标（8 筹/座，覆域 +3）",
		"unit_y": "近岸标尺（5 筹/座，覆域 +2）",
		"cost_x": 8,
		"cost_y": 5,
		"budget": 36, # 8x + 5y <= 36（14J 对偶规划原题！）
		"min_x": 1,
		"min_y": 1,
		"val_x": 3,
		"val_y": 2,
		"target_value": 14, # 最优解 x=2, y=4 -> 8*2+5*4=36筹，覆域=3*2+2*4=14！
		"desc": "在总预算 ≤ 36 筹内，至少各造 1 座长程浮标和近岸标尺，使总监测覆域达到最优 14 格！"
	},
	"CX02": {
		"id": "CX02",
		"title": "CX02 晨曦水车恒压管网",
		"pair": ["PR01", "PR03"],
		"unit_x": "主力压泵（7 筹/台，流量 +4）",
		"unit_y": "稳压副阀（4 筹/只，流量 +2）",
		"cost_x": 7,
		"cost_y": 4,
		"budget": 30, # 7x + 4y <= 30
		"min_x": 2,
		"min_y": 1,
		"val_x": 4,
		"val_y": 2,
		"target_value": 16, # x=2,y=4(30筹,16) 或 x=3,y=2(29筹,16) 均为帕累托达标解
		"desc": "预算 ≤ 30 筹，至少 2 台压泵 + 1 只副阀，让恒压总流量 ≥ 16！"
	},
	"CX03": {
		"id": "CX03",
		"title": "CX03 雾角三频航灯同步阵",
		"pair": ["PR02", "PR07"],
		"unit_x": "高频主灯（6 筹/组，穿透 +5）",
		"unit_y": "低频雾钟（5 筹/组，穿透 +4）",
		"cost_x": 6,
		"cost_y": 5,
		"budget": 28,
		"min_x": 1,
		"min_y": 2,
		"val_x": 5,
		"val_y": 4,
		"target_value": 23, # x=3, y=2 -> 18+10=28筹，穿透=15+8=23
		"desc": "预算 ≤ 28 筹，至少 1 组主灯 + 2 组雾钟，总穿透力达最优 23！"
	},
	"CX04": {
		"id": "CX04",
		"title": "CX04 星湖静默观鸟生态栈道",
		"pair": ["PR04", "PR08"],
		"unit_x": "隔音木廊（9 筹/段，静谧度 +5）",
		"unit_y": "隐蔽观镜（4 筹/台，静谧度 +2）",
		"cost_x": 9,
		"cost_y": 4,
		"budget": 35,
		"min_x": 2,
		"min_y": 2,
		"val_x": 5,
		"val_y": 2,
		"target_value": 19, # x=3, y=2 -> 27+8=35筹，静谧度=15+4=19
		"desc": "预算 ≤ 35 筹，至少 2 段木廊 + 2 台观镜，总静谧覆盖度达最优 19！"
	},
	"CX05": {
		"id": "CX05",
		"title": "CX05 镜海折光碑拓航线工程",
		"pair": ["PR05", "PR06"],
		"unit_x": "高速快艇（9 筹/艘，航线值 +5）",
		"unit_y": "拓印航标（6 筹/座，航线值 +3）",
		"cost_x": 9,
		"cost_y": 6,
		"budget": 40,
		"min_x": 1,
		"min_y": 1,
		"val_x": 5,
		"val_y": 3,
		"target_value": 21, # 唯一最优 x=3, y=2 -> 27+12=39筹 <= 40，航线值=15+6=21
		"desc": "预算 ≤ 40 筹，至少 1 艘快艇 + 1 座航标，总航线效益达唯一最优 21！"
	},
	"CX06": {
		"id": "CX06",
		"title": "CX06 棱镜折光水钟联动塔",
		"pair": ["PR03", "PR05"],
		"unit_x": "折光齿组（8 筹/套，校精度 +5）",
		"unit_y": "偏风航标（5 筹/支，校精度 +3）",
		"cost_x": 8,
		"cost_y": 5,
		"budget": 38,
		"min_x": 1,
		"min_y": 2,
		"val_x": 5,
		"val_y": 3,
		"target_value": 23, # 整数背包反贪心最优 x=1, y=6 -> 8+30=38筹，校精度=5+18=23
		"desc": "预算 ≤ 38 筹，至少 1 套齿组 + 2 支航标，消除余筹浪费达最优校精度 23！"
	},
	"CX07": {
		"id": "CX07",
		"title": "CX07 古碑声律三源回声廊",
		"pair": ["PR06", "PR07"],
		"unit_x": "三源碑拓架（7 筹/组，共鸣 +4）",
		"unit_y": "四声音叉阵（5 筹/列，共鸣 +3）",
		"cost_x": 7,
		"cost_y": 5,
		"budget": 34,
		"min_x": 1,
		"min_y": 1,
		"val_x": 4,
		"val_y": 3,
		"target_value": 20, # 唯一最优 x=2, y=4 -> 14+20=34筹，共鸣=8+12=20
		"desc": "预算 ≤ 34 筹，至少 1 组碑拓架 + 1 列音叉阵，总回声共鸣达最优 20！"
	},
	"CX08": {
		"id": "CX08",
		"title": "CX08 冰晶潮汐栖息保护区",
		"pair": ["PR04", "PR08"],
		"unit_x": "静默声呐棚（8 筹/座，守护 +5）",
		"unit_y": "筹码调度台（6 筹/套，守护 +4）",
		"cost_x": 8,
		"cost_y": 6,
		"budget": 42,
		"min_x": 2,
		"min_y": 1,
		"val_x": 5,
		"val_y": 4,
		"target_value": 27, # 唯一最优 x=3, y=3 -> 24+18=42筹，守护=15+12=27
		"desc": "预算 ≤ 42 筹，至少 2 座声呐棚 + 1 套调度台，总生态守护值达最优 27！"
	},
	"CX09": {
		"id": "CX09",
		"title": "CX09 云端磁偏校准灯塔",
		"pair": ["PR05", "PR01"],
		"unit_x": "旋转透镜塔（10 筹/座，稳标 +6）",
		"unit_y": "远山标尺桩（6 筹/根，稳标 +4）",
		"cost_x": 10,
		"cost_y": 6,
		"budget": 44,
		"min_x": 1,
		"min_y": 2,
		"val_x": 6,
		"val_y": 4,
		"target_value": 28, # 唯一最优 x=2, y=4 -> 20+24=44筹，稳标=12+16=28
		"desc": "预算 ≤ 44 筹，至少 1 座透镜塔 + 2 根标尺桩，总磁偏校准稳标达唯一最优 28！"
	},
	"CX10": {
		"id": "CX10",
		"title": "CX10 四季错峰夜市双槽核账台",
		"pair": ["PR04", "PR08"],
		"unit_x": "双槽核账箱（8 筹/台，吞吐 +5）",
		"unit_y": "押金回执桩（5 筹/只，吞吐 +3）",
		"cost_x": 8,
		"cost_y": 5,
		"budget": 39,
		"min_x": 1,
		"min_y": 1,
		"val_x": 5,
		"val_y": 3,
		"target_value": 24, # 唯一最优 x=3, y=3 -> 24+15=39筹，吞吐=15+9=24
		"desc": "预算 ≤ 39 筹，至少 1 台核账箱 + 1 只回执桩，严分货款与押金并达吞吐最优 24！"
	},
	"CX11": {
		"id": "CX11",
		"title": "CX11 跨语双面航海字典印坊",
		"pair": ["PR06", "PR02"],
		"unit_x": "双面显色版（7 筹/套，覆盖 +4）",
		"unit_y": "弱光对照灯（4 筹/盏，覆盖 +2）",
		"cost_x": 7,
		"cost_y": 4,
		"budget": 37,
		"min_x": 2,
		"min_y": 1,
		"val_x": 4,
		"val_y": 2,
		"target_value": 20, # 多解最优：x=3,y=4(37筹,20) 或 x=4,y=2(36筹,20) 均达最优 20！
		"desc": "预算 ≤ 37 筹，至少 2 套显色版 + 1 盏对照灯，找出多解帕累托最优覆盖值 20！"
	},
	"CX12": {
		"id": "CX12",
		"title": "CX12 百兽弹性潮汐驿站（T=12+e）",
		"pair": ["PR05", "PR07"],
		"unit_x": "弹性泊位墩（9 筹/座，协奏 +6）",
		"unit_y": "呼吸音叉标（6 筹/根，协奏 +4）",
		"cost_x": 9,
		"cost_y": 6,
		"budget": 48,
		"min_x": 2,
		"min_y": 2,
		"val_x": 6,
		"val_y": 4,
		"target_value": 32, # 最优 x=2,y=5 或 x=4,y=2 -> 48/48 筹，协奏=32！
		"desc": "预算 ≤ 48 筹，至少 2 座泊位墩 + 2 根音叉标，满配实现弹性潮汐协奏最优值 32！"
	}
}

static func evaluate_project(project_id: String, x: int, y: int) -> Dictionary:
	if not FLAGSHIP_PROJECTS.has(project_id):
		return {"ok": false, "reason": "unknown_project"}
	var p: Dictionary = FLAGSHIP_PROJECTS[project_id]
	var used_chips: int = x * int(p.cost_x) + y * int(p.cost_y)
	var total_val: int = x * int(p.val_x) + y * int(p.val_y)
	var budget: int = int(p.budget)
	var min_x: int = int(p.min_x)
	var min_y: int = int(p.min_y)
	var target_v: int = int(p.target_value)

	if x < min_x or y < min_y:
		return {
			"ok": false,
			"reason": "below_min_requirement",
			"used_chips": used_chips,
			"budget": budget,
			"value": total_val,
			"target": target_v,
			"feedback": "未满足最低配置：至少需要 %d 份方案 A 与 %d 份方案 B。" % [min_x, min_y]
		}
	if used_chips > budget:
		return {
			"ok": false,
			"reason": "over_budget",
			"used_chips": used_chips,
			"budget": budget,
			"value": total_val,
			"target": target_v,
			"feedback": "超出工程预算！已用 %d 筹 > 上限 %d 筹，请重新权衡配比。" % [used_chips, budget]
		}
	if total_val < target_v:
		return {
			"ok": false,
			"reason": "suboptimal_plan",
			"used_chips": used_chips,
			"budget": budget,
			"value": total_val,
			"target": target_v,
			"feedback": "方案可行（%d/%d 筹），但总效益仅 %d，还能继续优化到 ≥ %d！" % [used_chips, budget, total_val, target_v]
		}
	return {
		"ok": true,
		"reason": "pareto_optimal",
		"used_chips": used_chips,
		"budget": budget,
		"value": total_val,
		"target": target_v,
		"feedback": "★ 帕累托最优工程达标！用 %d / %d 筹实现效益 %d，双职协同签收成功！" % [used_chips, budget, total_val]
	}

static func complete_project(book, project_id: String, x: int, y: int) -> Dictionary:
	var eval := evaluate_project(project_id, x, y)
	if not eval.ok or book == null:
		return eval
	var p: Dictionary = FLAGSHIP_PROJECTS[project_id]
	var profs: Dictionary = book.profile().adventure.professions
	var badges: Array = book.profile().adventure.badges
	var already_done: bool = (project_id + "_DONE") in badges
	for pr_id in p.pair:
		var rec: Dictionary = profs.get(pr_id, {"tier": 1, "works": []})
		var works: Array = rec.get("works", [])
		if not (project_id in works):
			works.append(project_id)
		rec.works = works
		rec.tier = mini(5, maxi(int(rec.get("tier", 1)), 1 + works.size()))
		profs[pr_id] = rec
		book.grant_badge("%s_T%d" % [pr_id, int(rec.tier)])
	# 04F 红线：重复提交相同工程绝不重复发放星航职阶或伪造第二份证据（幂等）
	if not already_done:
		book.grant_badge(project_id + "_DONE")
		book.add_star_rank(1)
		book.record_evidence({
			"cluster_id": "MATH_OPT_LP",
			"item_id": "STORY_" + project_id,
			"family_id": "FAM_LP_CHIPS",
			"variant_root": "V_" + project_id,
			"exposure": "public_story",
			"independent": true
		})
	else:
		eval["already_completed"] = true
		eval["feedback"] = "★ 该工程此前已竣工签收！方案仍为帕累托最优，复核完成（不重复发奖励）。"
	book.save()
	return eval
