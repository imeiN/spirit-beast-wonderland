extends RefCounted
class_name EcologyEngine
# 第二部灵兽生态状态机与四步观察缔约引擎（03F / 03G / 03H / 13G EP01）。
# 原则：零暴力捕捉、零抽卡、零饥饿惩罚；通过观察线索 -> 单变量对照设邀 -> 习性验证 -> 和平缔约入三槽小队。

enum Step {
	OBSERVE_TRACES = 0,
	DESIGN_EXPERIMENT = 1,
	VERIFY_HABIT = 2,
	PACT_FORMED = 3
}

# P1 样板物种（严格遵守 Round 13 物种解耦命名）
const SPEC_EC09 := {
	"beast_id": "EC09",
	"name": "棱镜蝶",
	"lineage": "翼光谱系",
	"true_preference": {"color": "blue", "light": "bright", "humidity": "mist"},
	"target_variable": "color", # EP01：检验是否真正偏好蓝花（固定光照与湿度，只变花色！）
	"traces": [
		{"id": "T1", "text": "晨雾散开后，蓝色花瓣边缘残留细微七彩鳞粉"},
		{"id": "T2", "text": "风大或刺耳敲击时棱镜蝶立即飞走，安静观察则停留更久"},
		{"id": "T3", "text": "阴凉处的白花盆未巡逻过（属缺测，不可误判为 0）"}
	],
	"hypotheses": [
		{"id": "H_SWEET", "text": "只要放满甜糖袋，不管什么颜色和声音都会飞来", "valid": false},
		{"id": "H_BLUE_CONTROLLED", "text": "在已测的「强光+微湿+安静」条件下，蓝花显著比白花更吸引棱镜蝶（未测组合待续验）", "valid": true}
	]
}

const CATALOG_PATH := "res://data/ecology_catalog.json"

const SPEC_EC34 := {
	"beast_id": "EC34",
	"name": "盐晶晶背螺",
	"lineage": "潮汐外海谱系",
	"true_preference": {"color": "salt", "light": "bright", "humidity": "mist"},
	"target_variable": "light", # EP02：固定盐晶与微湿，单变量检验强光是否必要！
	"traces": [
		{"id": "S1", "text": "退潮后的向阳盐晶石上常见细小螺纹，背阴盐石几乎未见停留"},
		{"id": "S2", "text": "无盐晶的礁石无论光照强弱均无盐晶晶背螺靠近"}
	],
	"hypotheses": [
		{"id": "H_ANY_ROCK", "text": "只要是石头，不管有没有盐晶和阳光都会吸引它", "valid": false},
		{"id": "H_LIGHT_WITH_SALT", "text": "在固定「有盐晶 + 微湿」条件下，强光显著吸引盐晶晶背螺（未测盐度梯度待续验）", "valid": true}
	]
}

const SPEC_EC10 := {
	"beast_id": "EC10",
	"name": "蓄露灵麂",
	"lineage": "林草谱系",
	"true_preference": {"color": "moss", "light": "dim", "humidity": "mist"},
	"target_variable": "humidity", # EP03：固定苔藓台与阴凉，单变量检验微湿晨露！
	"traces": [
		{"id": "D1", "text": "清晨微湿的苔藓三阶台上常留有灵麂蹄印，正午干燥苔台却空无一兽"},
		{"id": "D2", "text": "蓄露灵麂在阴凉林间按 2、4、6 勺等差晨露停留，干燥石台无人问津"}
	],
	"hypotheses": [
		{"id": "H_DRY_OK", "text": "只要是苔藓台，不管干燥还是微湿都会吸引蓄露灵麂", "valid": false},
		{"id": "H_HUMIDITY_CONTROLLED", "text": "在固定「苔藓台 + 阴凉」条件下，微湿晨露显著吸引蓄露灵麂（未测极端大雨待续验）", "valid": true}
	]
}

const SPEC_EC36 := {
	"beast_id": "EC36",
	"name": "星锚领航鲸",
	"lineage": "潮汐外海谱系",
	"true_preference": {"color": "elastic", "light": "bright", "humidity": "mist"},
	"target_variable": "color", # EP04：固定海面星光与潮雾，单变量对比「弹性 12+e 呼吸节律」与「锁死 12 拍」！
	"traces": [
		{"id": "W1", "text": "当零号星锚留出 e∈{1..4} 弹性呼吸拍时，领航鲸发出长波和鸣并护航货船"},
		{"id": "W2", "text": "历史上强行打死 12 拍铁楔的年份，外海领航鲸群全部被迫滞留深海雾外"}
	],
	"hypotheses": [
		{"id": "H_LOCKED_12", "text": "强行把周期锁死在 12 拍、不留呼吸拍也能让领航鲸与货船共生", "valid": false},
		{"id": "H_ELASTIC_SYMBIOSIS", "text": "在固定星光与潮雾条件下，弹性周期 12+e（1≤e≤4）同时保障 ≥3/4 航道与百兽和鸣", "valid": true}
	]
}

static func load_catalog() -> Dictionary:
	if not FileAccess.file_exists(CATALOG_PATH):
		return {"species": [], "combos": []}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	return parsed if parsed is Dictionary else {"species": [], "combos": []}

static func get_active_combos(squad_ids: Array) -> Array:
	var cat := load_catalog()
	var active := []
	for cb in cat.get("combos", []):
		var req: Array = cb.get("members", [])
		var ok := not req.is_empty()
		for m in req:
			if not (str(m) in squad_ids):
				ok = false
				break
		if ok:
			active.append(cb)
	return active

static func set_evolution_branch(book, beast_id: String, branch: String) -> Dictionary:
	if book == null or not (branch in ["A", "B"]):
		return {"ok": false, "reason": "invalid_branch"}
	var pacts: Dictionary = book.profile().ecology.pacts
	if not pacts.has(beast_id):
		return {"ok": false, "reason": "not_pacted_yet"}
	var rec: Dictionary = pacts[beast_id]
	rec["branch"] = branch
	if int(rec.get("coops", 1)) >= 2:
		rec["stage"] = "dual"
	else:
		rec["stage"] = str(rec.get("stage", "grown"))
	book.save()
	return {"ok": true, "beast_id": beast_id, "branch": branch, "stage": str(rec.stage)}

var spec: Dictionary = {}
var step: int = Step.OBSERVE_TRACES
var collected_traces: Array = []
var rejected_hypotheses: Array = []
var tested_pairs: Array = []
var valid_control_passed: bool = false
var last_feedback: String = ""

func _init(species_spec: Dictionary = {}):
	reset(SPEC_EC09 if species_spec.is_empty() else species_spec)

func reset(species_spec: Dictionary):
	spec = species_spec.duplicate(true)
	step = Step.OBSERVE_TRACES
	collected_traces.clear()
	rejected_hypotheses.clear()
	tested_pairs.clear()
	valid_control_passed = false
	last_feedback = "第一步：先安静观察并记录至少 2 条生态痕迹。"

func _target_var_label() -> String:
	if str(spec.get("beast_id", "")) == "EC36":
		return "潮汐节律"
	var tv := str(spec.get("target_variable", "color"))
	if tv == "light":
		return "光照"
	if tv == "humidity":
		return "湿度"
	return "花色"

func _species_name() -> String:
	return str(spec.get("name", "棱镜蝶"))

func observe_trace(trace_id: String) -> Dictionary:
	if not (trace_id in collected_traces):
		collected_traces.append(trace_id)
	if collected_traces.size() >= 2 and step == Step.OBSERVE_TRACES:
		step = Step.DESIGN_EXPERIMENT
		last_feedback = "已收集 %d 条生态线索！进入第二步：设计「单变量对照」设邀台，验证「%s」的作用。" % [collected_traces.size(), _target_var_label()]
	else:
		last_feedback = "已记录线索 %d / 2，再观察一条生态痕迹吧。" % collected_traces.size()
	return {"step": step, "clues": collected_traces.size(), "feedback": last_feedback}

# EP01/EP02 单变量对照实验评估（严格抓双变量混淆，且按 S14 限制外推边界）
func run_controlled_experiment(setup_a: Dictionary, setup_b: Dictionary) -> Dictionary:
	if step < Step.DESIGN_EXPERIMENT:
		return {"ok": false, "reason": "need_traces_first", "feedback": "请先完成第一步：收集至少 2 条生态线索。"}
	var var_lbl := _target_var_label()
	var sp_name := _species_name()
	var diff_vars := []
	for k in ["color", "light", "humidity"]:
		if str(setup_a.get(k, "")) != str(setup_b.get(k, "")):
			diff_vars.append(k)
	if diff_vars.is_empty():
		last_feedback = "A、B 两座设邀台所有条件完全一样，没有形成对照，请只改变「%s」一个变量！" % var_lbl
		return {"ok": false, "reason": "identical_setups", "diff_vars": diff_vars, "feedback": last_feedback}
	if diff_vars.size() > 1:
		var tag := "confound_" + "_".join(diff_vars)
		if not (tag in rejected_hypotheses):
			rejected_hypotheses.append(tag)
		last_feedback = "出现双变量混淆！你同时改变了 %s，分不清是哪个条件吸引了%s。请固定其他条件，只改变「%s」！" % [str(diff_vars), sp_name, var_lbl]
		return {"ok": false, "reason": "multi_variable_confound", "diff_vars": diff_vars, "feedback": last_feedback}

	var changed_var := str(diff_vars[0])
	var target_var := str(spec.get("target_variable", "color"))
	if changed_var != target_var:
		last_feedback = "这是一组严谨的单变量对照（检验了 %s），但本轮要验证的是「%s（%s）」，请改测该变量差异！" % [changed_var, var_lbl, target_var]
		return {"ok": false, "reason": "wrong_target_variable", "diff_vars": diff_vars, "feedback": last_feedback}

	# 03G：检验两座设邀台是否真正固定在物种偏好基准条件上，且至少一侧命中 true_preference[target_var]
	var pref: Dictionary = spec.get("true_preference", {})
	for k in ["color", "light", "humidity"]:
		if k == target_var:
			continue
		if pref.has(k) and str(setup_a.get(k, "")) != str(pref[k]):
			last_feedback = "固定条件与现场线索不符：虽然保持了单变量，但固定项「%s」未对准线索观测到的「%s」，%s未能现身！" % [k, str(pref[k]), sp_name]
			return {"ok": false, "reason": "baseline_mismatch", "diff_vars": diff_vars, "feedback": last_feedback}
	if pref.has(target_var):
		var want_v: String = str(pref[target_var])
		if str(setup_a.get(target_var, "")) != want_v and str(setup_b.get(target_var, "")) != want_v:
			last_feedback = "两边都未包含目标偏好的「%s」，%s没有在任一座设邀台停留！" % [want_v, sp_name]
			return {"ok": false, "reason": "target_preference_absent", "diff_vars": diff_vars, "feedback": last_feedback}

	tested_pairs.append({"a": setup_a.duplicate(), "b": setup_b.duplicate()})
	valid_control_passed = true
	step = Step.VERIFY_HABIT
	last_feedback = "单变量对照成功！其他条件完全一致时，%s稳稳偏向了目标条件。进入第三步：选择严谨结论（注意 S14 边界）！" % sp_name
	return {"ok": true, "reason": "single_variable_valid", "diff_vars": diff_vars, "step": step, "feedback": last_feedback}

# pact_choice (03G 三选一平等入口): "squad" 邀入三槽小队 | "camp" 先回栖木营地休息 | "atlas_only" 只收图鉴留在原地看望
func verify_hypothesis(hypothesis_id: String, book = null, pact_choice: String = "squad") -> Dictionary:
	if step < Step.VERIFY_HABIT:
		return {"ok": false, "reason": "need_experiment_first", "feedback": "请先通过第二步单变量对照实验。"}
	for h in spec.get("hypotheses", []):
		if str(h.id) != hypothesis_id:
			continue
		if not bool(h.get("valid", false)):
			if not (hypothesis_id in rejected_hypotheses):
				rejected_hypotheses.append(hypothesis_id)
			last_feedback = "这个猜测被现场反例推翻啦（或存在过度外推），再看哪一条结论严守了已测条件边界！"
			return {"ok": false, "reason": "hypothesis_refuted", "feedback": last_feedback}
		step = Step.PACT_FORMED
		var bid := str(spec.beast_id)
		var sp_name := _species_name()
		var ep_code := "EP04" if bid == "EC36" else ("EP03" if bid == "EC10" else ("EP02" if bid == "EC34" else "EP01"))
		var v_root := "V_EP04_STAR_WHALE" if bid == "EC36" else ("V_EP03_DEW_DEER" if bid == "EC10" else ("V_EP02_SALT_SNAIL" if bid == "EC34" else "V_EP01_PRISM_BUTTERFLY"))
		var choice_norm: String = pact_choice if (pact_choice in ["squad", "camp", "atlas_only"]) else "squad"
		var choice_msg: String = {
			"squad": "已编入三槽探险小队！",
			"camp": "已请它先回栖木营地休息，随时可编入小队！",
			"atlas_only": "已收录图鉴并留在原地自然栖息，绝不强留！"
		}[choice_norm]
		last_feedback = "★ 严谨结论通过！%s（%s）与你温柔缔约，%s" % [sp_name, bid, choice_msg]
		if book != null:
			book.profile().ecology.field_notes[bid] = {
				"clues": collected_traces.size(),
				"rejected_hypotheses": rejected_hypotheses.duplicate(),
				"tested_pairs": tested_pairs.size(),
				"pact_choice": choice_norm
			}
			book.record_pact(bid, {"stage": "grown", "branch": "A", "nickname": sp_name, "coops": 1, "placement": choice_norm})
			# 仅在玩家选择 "squad" 时编入三槽小队（03G：回营地/留原地同样是平等合法结局）；确保新缔约灵兽一定进入小队
			if choice_norm == "squad":
				if bid == "EC36":
					book.set_active_squad(["EC36", "EC01", "EC19"])
				else:
					var cur_sq: Array = book.profile().ecology.get("active_squad", [])
					var next_sq := cur_sq.duplicate()
					if not (bid in next_sq):
						if next_sq.size() < 3:
							next_sq.append(bid)
						else:
							next_sq[next_sq.size() - 1] = bid
					var pacts_map: Dictionary = book.profile().ecology.get("pacts", {})
					for member in ["EC01", "EC14"]:
						if pacts_map.has(member) and not (member in next_sq) and next_sq.size() < 3:
							next_sq.append(member)
					book.set_active_squad(next_sq)
			book.record_evidence({
				"cluster_id": "SCI_CONTROL_VAR",
				"item_id": "STORY_" + ep_code + "_" + bid,
				"family_id": "FAM_" + ep_code + "_OBSERVE",
				"variant_root": v_root,
				"exposure": "public_story",
				"independent": true
			})
			book.save()
		return {"ok": true, "step": step, "beast_id": bid, "pact_choice": choice_norm, "feedback": last_feedback}
	return {"ok": false, "reason": "unknown_hypothesis"}
