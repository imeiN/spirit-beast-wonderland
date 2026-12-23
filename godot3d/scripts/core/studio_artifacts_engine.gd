extends RefCounted
class_name StudioArtifactsEngine
# 第五阶段核心引擎 2：13E 画室寄回的十二件实物 (LX01–LX12)
# 四科各 3 件（语文 LX01–03 / 英语 LX04–06 / 科学 LX07–09 / 逻辑 LX10–12）。
# 严守 13E 契约：
# 1) 正面先试、背面后翻（尝试后再揭示背面核对）；编号不强制顺序连做。
# 2) 使用经允许的副本；原作者私藏时仍可玩公共实物，不冒署姓名。
# 3) 全部十二件属公开教学实物，不直接授予学科正式盲测资格 (grants_academic_cert = false)。
# 4) 内置 LX08(20块窗帘上下界 [4,19] 与补样 [5,17])、LX09(相对运动 8-6=2)、
#    LX10(+2 步跳过 6)、LX11(同步更新 vs 顺序污染)、LX12(原架/试架追踪) 精确核验器。

const ARTIFACT_IDS := ["LX01", "LX02", "LX03", "LX04", "LX05", "LX06", "LX07", "LX08", "LX09", "LX10", "LX11", "LX12"]

const ARTIFACTS := {
	"LX01": {
		"id": "LX01", "subject": "chinese", "subject_label": "语文", "code": "R08",
		"title": "LX01 跑错地方的「它」",
		"front": "小羊留下「把木扣放进布袋，把它挂在门边」。门边有大小两个钩子，两只手偶各自理解错了。",
		"choices": [
			{"id": "clarify_bag", "label": "先问清指代，补写「把装好木扣的布袋挂到门边」", "correct": true},
			{"id": "guess_hook", "label": "直接猜挂木扣就行，不用改原话", "correct": false}
		],
		"back_verify": "「它」可指木扣或布袋，原话不足以决定；明确「伸手提走整袋」后再改写消除歧义 (R08)。",
		"perturb": "改成两只一样大的袋子、只有一只系白绳，怎么让没来过的人取对？"
	},
	"LX02": {
		"id": "LX02", "subject": "chinese", "subject_label": "语文", "code": "R16",
		"title": "LX02 线头的两段话",
		"front": "小羊说「我没打结」，河狸说「我到时线已脱开」，展签却写成「河狸把线拆开了」。",
		"choices": [
			{"id": "keep_unknown", "label": "实线圈出已知事实，改写「河狸来时线已脱开，原因待查」", "correct": true},
			{"id": "blame_beaver", "label": "保留「河狸把线拆开了」，因他最后到场", "correct": false}
		],
		"back_verify": "意图与到场状态都不能指认谁导致脱开，必须给未知原因留虚线 (R16)。",
		"perturb": "补一段只拍到布边抖动的影像，足不足以证明一定是风？"
	},
	"LX03": {
		"id": "LX03", "subject": "chinese", "subject_label": "语文", "code": "R11",
		"title": "LX03 给风的两句诗",
		"front": "「窗没关，风把一小块草坡，缝到了椅背上。」要把这句诗演给搭台人看。",
		"choices": [
			{"id": "stage_window", "label": "让草坡透过布窗显现或投影绿影，给搭台人可执行指令", "correct": true},
			{"id": "sew_real_grass", "label": "按字面真的挖一块真草皮缝到椅背上", "correct": false}
		],
		"back_verify": "区分诗意想象与可执行舞台指令：开窗取景或投影都能说通，不必硬缝真草皮 (R11)。",
		"perturb": "换到无草坡的室内并撤掉投影，如何用纸景说明哪一层是想象？"
	},
	"LX04": {
		"id": "LX04", "subject": "english", "subject_label": "英语", "code": "V15",
		"title": "LX04 换过位置的盒子",
		"front": "便笺：“The pins were in the blue box. They are in the small tin now.” 请帮手只取现在的盒子。",
		"choices": [
			{"id": "small_tin_now", "label": "取小铁盒 (small tin)，并标出 were(过去) 与 are...now(现在)", "correct": true},
			{"id": "blue_box", "label": "取蓝盒 (blue box)，因为最先提到它", "correct": false}
		],
		"back_verify": "were 表过去在蓝盒，are...now 表现在在小铁盒；答对还需指明时间依据 (V15)。",
		"perturb": "抹去第二句只剩过去位置，还能肯定现在在哪里吗？"
	},
	"LX05": {
		"id": "LX05", "subject": "english", "subject_label": "英语", "code": "V13",
		"title": "LX05 两个有条纹的袋子",
		"front": "“Bring the striped bag.” 桌上有一大一小两只条纹袋和一只圆点袋。",
		"choices": [
			{"id": "ask_big_small", "label": "先追问 “The big one or the small one?”，听答复后再取小条纹袋", "correct": true},
			{"id": "guess_small", "label": "不发问直接碰运气拿小条纹袋", "correct": false}
		],
		"back_verify": "只猜中物件没有展示澄清过程；先缩小候选再针对差异追问才成立 (V13)。",
		"perturb": "两只条纹袋一样大、仅绳子长短不同，原问题还管用吗？"
	},
	"LX06": {
		"id": "LX06", "subject": "english", "subject_label": "英语", "code": "V18",
		"title": "LX06 两联借用单",
		"front": "画家写 “You can show the cover, but keep the note private.” 小羊写 “Show the note only if I say yes.”（尚未回信）。",
		"choices": [
			{"id": "cover_only", "label": "只展外套、便笺收好，回复双方 “We can show the cover. We will keep the note private.”", "correct": true},
			{"id": "show_both", "label": "小羊没反对就当作同意，两件一起展出", "correct": false}
		],
		"back_verify": "“only if I say yes”在未回信时不构成同意；且需同时遵守画家的保密要求 (V18)。",
		"perturb": "小羊后来同意了，但画家原要求仍在，能否立即展出？还需和谁确认？"
	},
	"LX07": {
		"id": "LX07", "subject": "science", "subject_label": "科学", "code": "S09",
		"title": "LX07 三条会滑的布",
		"front": "同斜台同块布三次滑行落点为 4、8、6 格，招牌却写「每回都能滑八格」。",
		"choices": [
			{"id": "range_4_to_8", "label": "保留三次记录，改写为「这三次落在 4 到 8 格间，不保证每次 8 格」", "correct": true},
			{"id": "keep_always_8", "label": "既然滑到过 8 格，就留着「每回都能滑 8 格」", "correct": false}
		],
		"back_verify": "8 格仅出现一次，不能把最大值当成保证值，应如实描述波动范围 (S09)。",
		"perturb": "加第四次实测 3 格，只改受影响的那一句话。"
	},
	"LX08": {
		"id": "LX08", "subject": "science", "subject_label": "科学", "code": "S15",
		"title": "LX08 褪色的外排",
		"front": "窗帘 4 排 × 5 块 = 20 块。只查最靠窗 1 排（5 块里 4 块褪色），有人开单「全帘换 16 块」。",
		"choices": [
			{"id": "bounds_4_19", "label": "指出已知仅在 4 到 19 块之间，另三排各抽 1 片且注明未全检", "correct": true},
			{"id": "scale_16", "label": "直接按 4/5 推算全帘必然恰好 16 块褪色", "correct": false}
		],
		"back_verify": "20 块里已知 ≥4 褪、≥1 未褪，故真实数在 [4, 19]；外排受日照偏置，不能硬推 16 (S15)。",
		"perturb": "另三排各补查 1 片得「褪、未褪、未褪」，已知范围精确收窄为 [5, 17]！"
	},
	"LX09": {
		"id": "LX09", "subject": "science", "subject_label": "科学", "code": "S16",
		"title": "LX09 会走的刻线",
		"front": "固定桌边尺上布角从 6 移到 8；夹在布上的小尺两次都读 3。布相对桌子移了多少？",
		"choices": [
			{"id": "moved_2", "label": "看固定桌边尺移动了 2 格；夹尺随布同动读数不变不矛盾", "correct": true},
			{"id": "not_moved", "label": "夹在布上的小尺始终读 3，说明布没动", "correct": false}
		],
		"back_verify": "测布相对桌子的位移须选固定在桌上的参照尺 (8-6=2)；随物移动的尺相对布静止 (S16)。",
		"perturb": "若桌子本身也在地面移动，仅凭这两把尺能否说出布相对地面的位移？"
	},
	"LX10": {
		"id": "LX10", "subject": "logic", "subject_label": "逻辑", "code": "L10",
		"title": "LX10 走不到头的卷轴",
		"front": "卷轴从第 1 格起每次右跳 2 格，第 6 格放停牌，指令写「踩到停牌才停」。",
		"choices": [
			{"id": "guard_overshoot", "label": "落点 1→3→5 跳过 6 会越界！在移动前检查边界（停在 5 或最后改步长 1）", "correct": true},
			{"id": "keep_step2", "label": "保持「踩到 6 才停」，早晚会停下来", "correct": false}
		],
		"back_verify": "奇数起点加偶数步长永不到偶数 6，无越界守卫会走出卷轴 (L10)。",
		"perturb": "把停牌移到第 5 格，检验修订后的守卫规则是否仍能正常到达。"
	},
	"LX11": {
		"id": "LX11", "subject": "logic", "subject_label": "逻辑", "code": "L14",
		"title": "LX11 同时拉绳",
		"front": "两窗初态左开右关，响铃时各自变为对方响铃前的状态。帮手先改左再看已改过的左去改右。",
		"choices": [
			{"id": "snapshot_sync", "label": "先拍下响铃前快照再同步更新（左关右开→左开右关），避免两窗都关", "correct": true},
			{"id": "sequential_ok", "label": "按从左到右顺手改就行，结果一样", "correct": false}
		],
		"back_verify": "顺序就地覆写会污染状态得到「两扇都关」；同步更新必须保留旧快照 (L14)。",
		"perturb": "若两扇初始都开，为什么仅用这一例查不出帮手的顺序错误？"
	},
	"LX12": {
		"id": "LX12", "subject": "logic", "subject_label": "逻辑", "code": "L12",
		"title": "LX12 挂错的试图",
		"front": "原图朝上。步骤：① 复制原图到试架 ② 翻转试架的图 ③ 取下原架的图 ④ 交出取下的图。结果对方收到朝上的图！",
		"choices": [
			{"id": "fix_step3", "label": "第③步对象错了！应改为「取下试架的图」，保留原架原件不动", "correct": true},
			{"id": "flip_twice", "label": "把第②步翻转改成翻两次", "correct": false}
		],
		"back_verify": "追踪两张图状态流向：试架已朝下，错在第三步拿了原架，只改一处对象即可 (L12)。",
		"perturb": "若没有动作记录只看到朝上的结果，能否排除「从未翻转过」的可能？"
	}
}

const PLAY_MODES := {
	"act_out": "演出来",
	"do_self": "自己做",
	"spot_bug": "给别人找漏"
}

static func get_state(book) -> Dictionary:
	return _state(book)

static func _state(book) -> Dictionary:
	var p: Dictionary = book.profile()
	if not p.has("phase5_academy") or not p.phase5_academy is Dictionary:
		p["phase5_academy"] = {}
	if not p.phase5_academy.has("studio_13e") or not p.phase5_academy.studio_13e is Dictionary:
		p.phase5_academy["studio_13e"] = {
			"tried": {}, # LX01..LX12 -> {passed, back_unlocked, perturb_checked, mode}
			"use_public_copy": true,
			"play_mode": "do_self",
			"dedup_revisions": {}
		}
	return p.phase5_academy["studio_13e"]

static func set_play_mode(book, mode: String) -> Dictionary:
	if not PLAY_MODES.has(mode):
		return {"ok": false}
	_state(book)["play_mode"] = mode
	return {"ok": true, "mode": mode, "message": "已切换画室实物体验方式为「%s」（替代操作不改变知识要求）。" % str(PLAY_MODES[mode])}

static func toggle_public_copy(book) -> Dictionary:
	var st: Dictionary = _state(book)
	var next_v: bool = not bool(st.get("use_public_copy", true))
	st["use_public_copy"] = next_v
	return {
		"ok": true,
		"use_public_copy": next_v,
		"message": "已切换为「公共实物副本」（作者私藏时同样可玩，绝不冒署姓名）。" if next_v else "已切换为「经允许的作者副本」（仅使用获授权的展示版本）。"
	}

static func mark_perturb_checked(book, lx_id: String) -> Dictionary:
	if not ARTIFACTS.has(lx_id):
		return {"ok": false}
	var st: Dictionary = _state(book)
	if not st.tried.has(lx_id) or not bool(st.tried[lx_id].get("back_unlocked", false)):
		return {"ok": false, "reason": "try_front_first", "message": "请先在正面亲手试一次并翻开背面，再试「改变一件事」追问！"}
	st.tried[lx_id]["perturb_checked"] = true
	return {"ok": true, "lx_id": lx_id, "message": "%s 变式追问已完成记录：%s" % [lx_id, str(ARTIFACTS[lx_id].perturb)]}

static func attempt_artifact(book, lx_id: String, choice_id: String, revision_key: String = "") -> Dictionary:
	if not ARTIFACTS.has(lx_id):
		return {"ok": false, "reason": "unknown_artifact"}
	var meta: Dictionary = ARTIFACTS[lx_id]
	var correct := false
	for ch in meta.choices:
		if str(ch.id) == choice_id:
			correct = bool(ch.correct)
			break
	var st: Dictionary = _state(book)
	# 13E 去重规则：两件材料服务于同一修订时（如 LX01 与 LX05 翻译对）仅记一笔观察
	var dedup_hit := false
	if revision_key != "":
		var rev_map: Dictionary = st.get("dedup_revisions", {})
		if rev_map.has(revision_key) and str(rev_map[revision_key]) != lx_id:
			dedup_hit = true
		else:
			rev_map[revision_key] = lx_id
			st["dedup_revisions"] = rev_map
	var prev: Dictionary = st.tried.get(lx_id, {"passed": false, "back_unlocked": false, "perturb_checked": false})
	# 13E 规则：试过一次即可翻开背面核对，绝不替代正式学科盲测
	st.tried[lx_id] = {
		"passed": bool(prev.get("passed", false)) or correct,
		"back_unlocked": true,
		"perturb_checked": bool(prev.get("perturb_checked", false)),
		"mode": str(st.get("play_mode", "do_self"))
	}
	return {
		"ok": correct,
		"lx_id": lx_id,
		"dedup_single_record": dedup_hit,
		"back_unlocked": true,
		"back_verify": str(meta.back_verify),
		"perturb": str(meta.perturb),
		"grants_academic_cert": false,
		"message": "正面尝试通过（%s），已翻开背面核对：%s" % [str(PLAY_MODES.get(st.get("play_mode", "do_self"), "自己做")), str(meta.back_verify)] if correct else "已保留本次试探并翻开背面对照：%s" % str(meta.back_verify)
	}

# 精确数学/逻辑核验助手
static func compute_lx08_curtain_bounds(total: int = 20, known_faded: int = 4, known_unfaded: int = 1) -> Dictionary:
	return {
		"min_faded": known_faded,
		"max_faded": total - known_unfaded,
		"can_guarantee_16": false
	}

static func simulate_lx10_scroll(start_pos: int = 1, step: int = 2, stop_pos: int = 6, max_pos: int = 6) -> Dictionary:
	var visited := [start_pos]
	var cur := start_pos
	var hit_stop := false
	var overshot := false
	for _i in 20:
		if cur == stop_pos:
			hit_stop = true
			break
		cur += step
		if cur > max_pos:
			overshot = true
			break
		visited.append(cur)
	return {"visited": visited, "hit_stop": hit_stop, "overshot": overshot}

static func simulate_lx11_windows(left_open: bool, right_open: bool, synchronous: bool) -> Dictionary:
	if synchronous:
		# 同时读取旧状态：左变原右，右变原左
		return {"left": right_open, "right": left_open}
	# 帮手顺序错误：先用原右覆写左，再用已经变掉的左去改右
	var new_left := right_open
	var new_right := new_left
	return {"left": new_left, "right": new_right}

static func get_summary(book) -> Dictionary:
	var st: Dictionary = _state(book)
	var passed := 0
	for k in st.tried:
		if bool(st.tried[k].get("passed", false)):
			passed += 1
	return {"passed": passed, "tried": st.tried.size(), "total": ARTIFACT_IDS.size()}
