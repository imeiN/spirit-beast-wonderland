extends RefCounted
class_name WildTrackingEngine
# 03C 野外寻踪与协同冒险：六只命名野外访客（I01–I06）、潜行接近、三页演进与第二部 EC 升格。
# 核心规则（03C）：
# - 零稀有度抽取、零关笼倒计时、零刷材料；第一眼允许误判，至少两条线索。
# - 快速靠近使访客退到离线索最近的第二个落点（绝不销毁痕迹）；切到「我在这里等」让访客主动靠近。
# - 三页成长：第一页足迹 -> 第二页两次实质不同的合作（仅改数不算） -> 第三页独立居民试用（绝不能用第二次合作兼领）。
# - 形态变化后可自由切回原外形，两种工作方式随时切换；无灵兽时提供完整公用器械兜底。
# - 第二部 WJ03 后平滑升格并入 EC14/EC15/EC20/EC08/EC26/EC31 并可编入 03H 三槽小队。

const WILD_VISITORS := [
	{
		"id": "I01",
		"name": "绕绕",
		"species": "风囊鼬",
		"part2_ec_id": "EC14",
		"chapter": 0,
		"spot": Vector3(13.5, 0.0, -7.5),
		"retreat_spot": Vector3(17.5, 0.0, -10.5),
		"color": Color("f3c96b"),
		"accent": Color("fff4d6"),
		"location_name": "花谷晾衣绳",
		"clue": "风车叶没动，六枚绳结上的围裙依次鼓起：刚才见过 4、5、6 号结，来回折返且不在端点停留。",
		"prompt": "下一个空布袋应该挂在第几号绳结，再退开一步等它来？",
		"options": ["挂在 5 号结并退开一步", "挂在 1 号结直接堵住", "挂在 6 号结原位不动"],
		"correct_idx": 0,
		"wrong_hint": "重放转身爪印：在 6 号端点折返后，下一站回到 5 号结，不是跳回 1 号结！",
		"approach_sign": "绕绕把空布袋吹得圆鼓鼓，尾巴轻轻绕成一圈！",
		"collab_1": "给花谷留来风带，记录绳结迎风摆动顺序",
		"collab_2": "到风井出口短暂存气，与固定刻线对齐影子",
		"resident_tester": "百灵换了风向后仍能凭布袋辨出迎风面，缝上一根尾线验收。",
		"evolved_form": "帆耳",
		"work_modes": ["保留一帧布带朝向", "重放一股气经过的先后"],
		"public_tool": "侧灯和手摇风箱"
	},
	{
		"id": "I02",
		"name": "点点",
		"species": "叩壳螺",
		"part2_ec_id": "EC15",
		"chapter": 0,
		"spot": Vector3(-17.5, 0.0, 9.0),
		"retreat_spot": Vector3(-21.0, 0.0, 12.0),
		"color": Color("6fc8d6"),
		"accent": Color("e9fbff"),
		"location_name": "星湖浮台",
		"clue": "落雨后水面漾起细圈，桥下传来「两短一长」的轻叩声。",
		"prompt": "怎样敲击浮台才能请它探头回应？",
		"options": ["连续快速连敲六下盖过回声", "敲两短一长，空一格等它回敲", "只敲一下长音不留空拍"],
		"correct_idx": 1,
		"wrong_hint": "把两条波轨分开看：连敲会盖过它的回应，需要空出一拍留给它回敲！",
		"approach_sign": "点点把一枚圆润空壳推上岸，水面浮出清晰的叠环波纹！",
		"collab_1": "在星湖两端记录两处到声时间差",
		"collab_2": "在浮台给听不见钟声的人打出可见水波纹",
		"resident_tester": "小蛙关掉声音后，单凭水面波纹就准确分开了两声。",
		"evolved_form": "叠环",
		"work_modes": ["固定首次波峰", "叠放两次触水轨迹"],
		"public_tool": "波纹尺和纸带"
	},
	{
		"id": "I03",
		"name": "豆钉",
		"species": "铁屑貂",
		"part2_ec_id": "EC20",
		"chapter": 0,
		"spot": Vector3(11.0, 0.0, 16.0),
		"retreat_spot": Vector3(14.8, 0.0, 19.0),
		"color": Color("9aa6b8"),
		"accent": Color("ffcf70"),
		"location_name": "矿山试车台",
		"clue": "三只垫片盒里有一只在动，车底留下锯齿状拖痕，但矿车本身也在响。",
		"prompt": "怎样设计对照试验找到藏在盒里的豆钉？",
		"options": ["只用手掂最重的那一盒直接打开", "把三盒同时摇晃听总声音", "同台试空盒/1枚/3枚与同重木片盒，分离车响与盒响"],
		"correct_idx": 2,
		"wrong_hint": "只凭重量猜会和同重木片混淆！先排除矿车本身的响声，再找会随盒移动的抓挠声。",
		"approach_sign": "换车复验后，豆钉自己从装垫片的样盒里好奇地探出头！",
		"collab_1": "矿车旁定位螺丝掉落的精确位置",
		"collab_2": "在拣料棚区分装货响声与卸货响声",
		"resident_tester": "狸猫把普通车和试验车悄悄互换后，依然能单独追踪到盒响。",
		"evolved_form": "铆尾",
		"work_modes": ["留车底压痕", "回放装卸前后各一段"],
		"public_tool": "推车和有编号的样盒"
	},
	{
		"id": "I04",
		"name": "翻页",
		"species": "叶舟蛾",
		"part2_ec_id": "EC08",
		"chapter": 1,
		"spot": Vector3(11.5, 0.0, -9.0),
		"retreat_spot": Vector3(15.0, 0.0, -12.0),
		"color": Color("7ed08d"),
		"accent": Color("fff2b8"),
		"location_name": "四时溪畔浅槽",
		"clue": "账页背面留着微亮粉痕，平放的叶片在浅槽里一直打转。",
		"prompt": "怎样用单变量水槽试出它愿意落脚的叶舟？",
		"options": ["一片多倒水、一片少倒水只试一次", "平放叶与折边叶用相同水量各试两次，选不进漩涡的一只", "把叶片直接按在水底不让它漂"],
		"correct_idx": 1,
		"wrong_hint": "若两次起点或水量不同，结果会互相打架——必须保持相同水量和起点对照试两次！",
		"approach_sign": "翻页轻轻落在折边叶舟干燥的那一面，收拢叶脉翅膀！",
		"collab_1": "在晒谷棚帮居民轻轻翻开潮湿账页",
		"collab_2": "在溪边对照测试两种折边角度的叶舟",
		"resident_tester": "小羊只看你的叶片说明卡，就一次选出了本轮合用的那只叶舟。",
		"evolved_form": "风折",
		"work_modes": ["固定一张旧账影", "同时晾两片试样"],
		"public_tool": "量杯和纸叶"
	},
	{
		"id": "I05",
		"name": "斜斜",
		"species": "雪灯獭",
		"part2_ec_id": "EC26",
		"chapter": 1,
		"spot": Vector3(-13.5, 0.0, 12.0),
		"retreat_spot": Vector3(-17.0, 0.0, 15.0),
		"color": Color("cfe6f5"),
		"accent": Color("ffd773"),
		"location_name": "原野低窗台地",
		"clue": "脚印在雪尺边突然看不见了，正面强光下只剩白茫茫一片。",
		"prompt": "怎样摆灯看清背光处的两层凸痕，又不踩坏它的脚印？",
		"options": ["把强光灯举在正上方直射雪面", "顺着脚印踩过去近距离用手摸", "把模型灯降到低窗侧照，选不穿过脚印的摆灯点留回程"],
		"correct_idx": 2,
		"wrong_hint": "正面强光下凸痕会被照平变成白面！降低灯位从侧面照，同时避开脚印路径。",
		"approach_sign": "斜斜沿原路踱回来，用鼻尖在雪边轻轻印出一朵小花！",
		"collab_1": "从低窗高度点亮夜晚回程路标",
		"collab_2": "在雪尺旁标注两种不同眼高的观察线",
		"resident_tester": "河狸照着低位观察图，一次修好了被积雪挡住的窗牌。",
		"evolved_form": "霜边",
		"work_modes": ["锁定观察高度", "在模型上重现一段脚印"],
		"public_tool": "影窗和可转台灯"
	},
	{
		"id": "I06",
		"name": "小括",
		"species": "墨团鳐",
		"part2_ec_id": "EC31",
		"chapter": 2,
		"spot": Vector3(12.5, 0.0, -8.5),
		"retreat_spot": Vector3(16.0, 0.0, -11.5),
		"color": Color("475d78"),
		"accent": Color("9cf0e4"),
		"location_name": "镜海礁岸画室",
		"clue": "水面和画板映出两张方向相反的箭头，岸上看向左、船上看向右。",
		"prompt": "怎样让岸上与海上两边对出同一条路线？",
		"options": ["直接把岸上的箭头照抄到水面上", "用透明板从背侧对照，先标一块不随视角改变的固定礁石再画路线", "凭感觉把左右全部反过来画"],
		"correct_idx": 1,
		"wrong_hint": "视角反了时，必须先把同一块不变的礁石对齐，再分别从岸上与海上走一遍核对！",
		"approach_sign": "小括沿正确一侧滑过水面，留下两枚对称的括号形水纹！",
		"collab_1": "在礁岸画室对齐正反透明镜图",
		"collab_2": "用回程固定桩对照来去两个方向",
		"resident_tester": "邮差翻到纸背读图，依然把回信准确送回了原址。",
		"evolved_form": "双墨",
		"work_modes": ["保留一处固定参照", "把正反两层图叠在一起"],
		"public_tool": "透明板和固定参照钉"
	}
]

static func get_visitor(visitor_id: String) -> Dictionary:
	for v in WILD_VISITORS:
		if str(v.id) == visitor_id:
			return v
	return {}

static func ensure_tracking_state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("world_integration") or not (p.world_integration is Dictionary):
		p["world_integration"] = {}
	var wi: Dictionary = p.world_integration
	if not wi.has("wild_tracking") or not (wi.wild_tracking is Dictionary):
		wi["wild_tracking"] = {
			"visitors": {},
			"wait_calmly_mode": false
		}
	return wi.wild_tracking

static func ensure_visitor_record(book, visitor_id: String) -> Dictionary:
	var st: Dictionary = ensure_tracking_state(book)
	if not st.visitors.has(visitor_id) or not (st.visitors[visitor_id] is Dictionary):
		var meta: Dictionary = get_visitor(visitor_id)
		var modes: Array = meta.get("work_modes", ["标准模式"])
		st.visitors[visitor_id] = {
			"id": visitor_id,
			"nickname": str(meta.get("name", visitor_id)),
			"acquainted": false,
			"agreement": "none", # none | visit | stay | bookmark_only | released
			"retreated_to_clue_2": false,
			"page1_footprint": false,
			"collab_tags": [],
			"page3_resident_trial": false,
			"evolved": false,
			"appearance": "base", # base | evolved
			"work_mode": str(modes[0]) if not modes.is_empty() else "标准模式",
			"promoted_to_ec": false
		}
	return st.visitors[visitor_id]

# 潜行接近判定：跑太快时退到第二个落点（绝不销毁痕迹）；切到「我在这里等」可恢复接近
static func evaluate_approach(book, visitor_id: String, approach_speed: float, wait_calmly: bool = false) -> Dictionary:
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	var meta: Dictionary = get_visitor(visitor_id)
	if wait_calmly:
		rec["retreated_to_clue_2"] = false
		return {
			"state": "approaching_calmly",
			"clues_intact": true,
			"message": "你切换为「我在这里等」，%s 慢悠悠地从草丛边朝线索靠近了！" % str(meta.get("name", visitor_id))
		}
	if approach_speed > 4.2:
		rec["retreated_to_clue_2"] = true
		return {
			"state": "retreated_to_clue_2",
			"clues_intact": true,
			"message": "脚步太快啦！%s 轻轻退到了离线索最近的第二个落点（所有痕迹完好保留，放慢脚步或点「我在这里等」）。" % str(meta.get("name", visitor_id))
		}
	rec["retreated_to_clue_2"] = false
	return {
		"state": "within_observation",
		"clues_intact": true,
		"message": "你放轻脚步靠近了 %s 的%s，可以清楚观察两条线索。" % [str(meta.get("name", visitor_id)), str(meta.get("location_name", ""))]
	}

# 提交邀请决定（第一页足迹 + 相识）
static func attempt_invitation(book, visitor_id: String, option_idx: int, agreement: String = "visit") -> Dictionary:
	var meta: Dictionary = get_visitor(visitor_id)
	if meta.is_empty():
		return {"ok": false, "reason": "unknown_visitor"}
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	rec["page1_footprint"] = true
	if option_idx != int(meta.correct_idx):
		return {
			"ok": false,
			"passed": false,
			"message": str(meta.wrong_hint)
		}
	rec["acquainted"] = true
	rec["retreated_to_clue_2"] = false
	rec["agreement"] = agreement if (agreement in ["visit", "stay", "bookmark_only", "decline", "later"]) else "visit"
	var ag_note: String = str({
		"visit": "已约定来访合作。",
		"stay": "已约定常来营地小住。",
		"bookmark_only": "已仅留足迹书签。",
		"decline": "已温和谢绝同行，仅留足迹纪念（随时可改约）。",
		"later": "已约定改日再约，不催促不限时。"
	}.get(str(rec.agreement), "已收录足迹与相识页。"))
	return {
		"ok": true,
		"passed": true,
		"agreement": str(rec.agreement),
		"message": str(meta.approach_sign) + " " + ag_note
	}

static func set_agreement(book, visitor_id: String, agreement: String) -> Dictionary:
	if not (agreement in ["visit", "stay", "bookmark_only", "decline", "later", "released"]):
		return {"ok": false, "reason": "invalid_agreement"}
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	rec["agreement"] = agreement
	return {"ok": true, "agreement": agreement}

# 第二页：记录实质不同的两次合作（同一动作仅改数不算第二次！）
static func record_collaboration(book, visitor_id: String, collab_tag: String) -> Dictionary:
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	if not bool(rec.acquainted):
		return {"ok": false, "reason": "not_acquainted_yet"}
	var tags: Array = rec.get("collab_tags", [])
	var is_duplicate: bool = collab_tag in tags
	if not is_duplicate:
		tags.append(collab_tag)
		rec["collab_tags"] = tags
	return {
		"ok": not is_duplicate,
		"duplicate_action": is_duplicate,
		"collab_count": tags.size(),
		"message": "同一动作重复练习不计为第二次不同合作，请换一种实质不同的任务意图。" if is_duplicate else ("已记录第 %d 次实质合作！" % tags.size())
	}

# 第三页：独立居民试用验收（不能用第二次合作兼领，完成后解锁新形态且可自由切回原外形）
static func record_resident_trial(book, visitor_id: String) -> Dictionary:
	var meta: Dictionary = get_visitor(visitor_id)
	if meta.is_empty():
		return {"ok": false, "reason": "unknown_visitor"}
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	if rec.get("collab_tags", []).size() < 2:
		return {
			"ok": false,
			"reason": "needs_two_distinct_collabs_first",
			"message": "需先完成第二页两次实质不同的合作，再由其他居民单独做一次独立试用验收。"
		}
	rec["page3_resident_trial"] = true
	rec["evolved"] = true
	rec["appearance"] = "evolved"
	return {
		"ok": true,
		"evolved_form": str(meta.evolved_form),
		"message": "%s 形态进化为「%s」！随时可切回原外形，两种工作方式自由切换。" % [str(meta.name), str(meta.evolved_form)]
	}

static func toggle_appearance_and_mode(book, visitor_id: String, appearance: String, work_mode_idx: int = 0) -> Dictionary:
	var meta: Dictionary = get_visitor(visitor_id)
	if meta.is_empty():
		return {"ok": false}
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	if appearance in ["base", "evolved"]:
		if appearance == "evolved" and not bool(rec.evolved):
			return {"ok": false, "reason": "not_evolved"}
		rec["appearance"] = appearance
	var modes: Array = meta.get("work_modes", [])
	if not modes.is_empty():
		rec["work_mode"] = str(modes[clampi(work_mode_idx, 0, modes.size() - 1)])
	return {"ok": true, "appearance": str(rec.appearance), "work_mode": str(rec.work_mode)}

# 解除约定：图鉴与旧作品保留，绝不删记录、不扣橡果
static func release_agreement(book, visitor_id: String) -> Dictionary:
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	rec["agreement"] = "released"
	return {"ok": true, "footprint_preserved": bool(rec.page1_footprint), "message": "已温和解除当前约定，图鉴足迹与旧作品完整保留，随时可回头再约。"}

static func has_wj03_unlocked(book) -> bool:
	if book == null:
		return false
	var adv: Dictionary = book.profile().get("adventure", {})
	var qs: Dictionary = adv.get("quest_states", {})
	var wf: Dictionary = adv.get("world_flags", {})
	return str(qs.get("WJ03", "")) == "completed" or bool(wf.get("WJ03_done", false)) or bool(wf.get("WJ03", false)) or bool(book.state.flags.get("WJ03_done", false))

# 第二部 WJ03 后平滑升格并入 03F / 03H 三槽小队
static func promote_to_part2_squad(book, visitor_id: String) -> Dictionary:
	var meta: Dictionary = get_visitor(visitor_id)
	if meta.is_empty():
		return {"ok": false, "reason": "unknown_visitor"}
	var rec: Dictionary = ensure_visitor_record(book, visitor_id)
	if not bool(rec.acquainted):
		return {"ok": false, "reason": "not_acquainted"}
	if not has_wj03_unlocked(book):
		return {
			"ok": false,
			"reason": "wj03_not_unlocked",
			"message": "03C 规约：需先在第二部 Vol.1 完成 WJ03《会挑水的叶子》解锁便携栖木包，再将野外访客正式编入 03H 三槽小队。"
		}
	var ec_id: String = str(meta.part2_ec_id)
	rec["promoted_to_ec"] = true
	book.record_pact(ec_id, {
		"origin_visitor": visitor_id,
		"name": str(rec.nickname),
		"branch": "B" if str(rec.appearance) == "evolved" else "A",
		"memories_preserved": true
	})
	return {"ok": true, "part2_ec_id": ec_id, "message": "%s 已平滑升格为第二部 %s，原有记忆完整保留并可编入三槽小队！" % [str(rec.nickname), ec_id]}
