extends RefCounted
class_name DagEvaluator
# 数据驱动 DAG 前置表达式与效果执行器（契约 23）。
# 支持 flag / not_flag / quest / star_rank_gte / badge / flag_count_in / all / any / not。

const DAWN_BRIDGE_RULES := {
	"main": {"flag": "bridge_repaired"},
	"west": {"flag": "boss_defeated"},
	"east": {"any": [{"flag": "boss_defeated"}, {"flag": "trial_west_quiz"}]},
	"north": {"flag": "mine_spun"},
	"south": {"flag": "star_gazed"}
}

static func eval(expr, context: Dictionary) -> bool:
	if expr == null:
		return true
	if expr is bool:
		return expr
	if not expr is Dictionary or expr.is_empty():
		return true
	var flags: Dictionary = context.get("world_flags", context.get("flags", {}))
	var quests: Dictionary = context.get("quest_states", {})
	var badges: Array = context.get("badges", [])
	var star_rank: int = int(context.get("star_rank", 1))

	if expr.has("flag"):
		if not bool(flags.get(str(expr.flag), false)):
			return false
	if expr.has("not_flag"):
		if bool(flags.get(str(expr.not_flag), false)):
			return false
	if expr.has("quest"):
		var want_state := str(expr.get("state", "completed"))
		if str(quests.get(str(expr.quest), "")) != want_state:
			return false
	if expr.has("badge"):
		if not (str(expr.badge) in badges):
			return false
	if expr.has("star_rank_gte"):
		if star_rank < int(expr.star_rank_gte):
			return false
	if expr.has("flag_count_in"):
		var spec = expr.flag_count_in
		if spec is Dictionary:
			var list = spec.get("flags", [])
			var needed := int(spec.get("min", 1))
			var hits := 0
			for f in list:
				if bool(flags.get(str(f), false)):
					hits += 1
			if hits < needed:
				return false
	if expr.has("not"):
		if eval(expr["not"], context):
			return false
	if expr.has("all"):
		var arr = expr.all
		if arr is Array:
			for sub in arr:
				if not eval(sub, context):
					return false
	if expr.has("any"):
		var arr = expr.any
		if arr is Array and not arr.is_empty():
			var ok := false
			for sub in arr:
				if eval(sub, context):
					ok = true
					break
			if not ok:
				return false
	return true

static func apply_effects(effects: Array, book) -> Array:
	var applied := []
	for eff in effects:
		if not eff is Dictionary:
			continue
		if eff.has("set_flag"):
			var k := str(eff.set_flag)
			var val = eff.get("value", true)
			if val:
				book.state.flags[k] = true
			else:
				book.state.flags.erase(k)
			book.sync_legacy_to_v2()
			applied.append({"type": "flag", "key": k, "value": val})
		if eff.has("set_quest_state"):
			var qid := str(eff.set_quest_state)
			var st := str(eff.get("state", "completed"))
			book.set_quest_state(qid, st)
			applied.append({"type": "quest", "key": qid, "state": st})
		if eff.has("unlock_world_change"):
			var wid := str(eff.unlock_world_change)
			book.state.flags["world_change_" + wid] = true
			book.sync_legacy_to_v2()
			applied.append({"type": "world_change", "key": wid})
		if eff.has("grant_badge"):
			var bid := str(eff.grant_badge)
			book.grant_badge(bid)
			applied.append({"type": "badge", "key": bid})
		if eff.has("set_memory_choice"):
			var mid := str(eff.set_memory_choice)
			var choice := str(eff.get("choice", ""))
			book.set_memory_choice(mid, choice)
			applied.append({"type": "memory_choice", "key": mid, "choice": choice})
	if not applied.is_empty() and book != null:
		book.save()
	return applied

static func dawn_stage_prereq(index: int, ch_mainline: Array) -> Dictionary:
	# 第 1 章晨曦群岛：前期修桥前顺序推进，驱散云兽后花谷（西线 6..9）与矿山（东线 10..13）并行开放。
	if index <= 0:
		return {}
	if index == 1:
		return {"flag": "altar_lit"}
	if index == 2:
		return {"any": [{"flag": "altar_lit"}, {"flag": "trial_main_memory"}]}
	if index in [3, 4, 5]:
		return {"flag": ch_mainline[index - 1].flag}
	if index == 6:
		return {"flag": "boss_defeated"}
	if index in [7, 8, 9]:
		return {"flag": ch_mainline[index - 1].flag}
	if index == 10:
		# 东桥矿山线与西桥花谷线并行开放（契约 23 / 卷 16）
		return {"any": [{"flag": "boss_defeated"}, {"flag": "trial_west_quiz"}]}
	if index in [11, 12, 13]:
		return {"flag": ch_mainline[index - 1].flag}
	if index == 14:
		return {"flag": "mine_spun"}
	if index in [15, 16, 17]:
		return {"flag": ch_mainline[index - 1].flag}
	if index == 18:
		return {"flag": "star_gazed"}
	return {"flag": ch_mainline[index - 1].flag}

static func stage_prereq(chapter_index: int, stage_index: int, ch_mainline: Array) -> Dictionary:
	if stage_index < 0 or stage_index >= ch_mainline.size():
		return {"flag": "__impossible__"}
	var step = ch_mainline[stage_index]
	if step is Dictionary and step.has("prereq"):
		return step.prereq
	if chapter_index == 0:
		return dawn_stage_prereq(stage_index, ch_mainline)
	if stage_index == 0:
		return {}
	return {"flag": ch_mainline[stage_index - 1].flag}
