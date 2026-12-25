extends Control
class_name HandbookController
# 万象手册 2.0（契约 06A + 25 + 24）。
# 唯一四页签左右分栏：
# 0 远征与海图 | 1 灵兽与岛民 | 2 职业造物行囊 | 3 成长天赋星图（含多孩分档、无障碍与防丢档导出）
# 严禁二级以上弹窗套弹窗；全屏严格至多 1 个按需停帧渲染的 3D 预览 SubViewport。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const Creature = preload("res://scripts/creature.gd")
const Talent = preload("res://scripts/talents.gd")
const Learning = preload("res://scripts/core/learning_engine.gd")
const EcologyScript = preload("res://scripts/core/ecology_engine.gd")
const ProfScript = preload("res://scripts/core/profession_engine.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const TAB_TITLES := ["远征与海图", "灵兽与岛民", "职业造物行囊", "成长天赋星图"]

signal closed()
signal chapter_selected(chapter_idx: int)
signal replay_requested(stage_idx: int)
signal pet_equipped(pet_id: String)
signal squad_updated(squad_ids: Array)
signal talent_adjusted(talent_idx: int, delta: int)
signal backup_exported(json_text: String)
signal vertical_slice_requested(slice_id: String)
signal blind_assessment_requested(cluster_id: String)
signal hud_mode_toggled(use_v2: bool)
signal accessibility_toggled(key: String, value: bool)
signal profile_switched(profile_id: String)

var book = null
var active_tab: int = 0
var built: bool = false
var hud_v2_enabled: bool = false

var tab_buttons: Array = []
var left_list: VBoxContainer
var right_detail: VBoxContainer
var status_label: Label
var preview_viewport: SubViewport = null
var preview_container: SubViewportContainer = null

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_ensure_built()

func _style_box(bg: Color, radius: int = 18, border: Color = Color("ffffff55")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(120, 54), font_sz: int = 19) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, 52.0), maxf(min_sz.y, 52.0))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 16))
	b.pressed.connect(on_press)
	return b

func _lbl(text_val: String, color: Color = INK, sz: int = 20) -> Label:
	var l := Label.new()
	l.text = text_val
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiFontScript.get_font())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", color)
	return l

func _ensure_built():
	if built:
		return
	built = true

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("092b40cc")
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 28, Color.WHITE))
	margin.add_child(sheet)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	sheet.add_child(outer)

	# 顶部唯一 4 页签栏 + 关闭按钮
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	outer.add_child(top_bar)

	for i in TAB_TITLES.size():
		var tb := _btn(TAB_TITLES[i], SEA, PAPER, func(): switch_tab(i), Vector2(168, 54), 20)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(tb)
		tab_buttons.append(tb)

	var close_btn := _btn("关闭手册", INK, GOLD, close_handbook, Vector2(124, 54), 20)
	top_bar.add_child(close_btn)

	# 中部左右分栏
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	outer.add_child(split)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_stretch_ratio = 0.44
	split.add_child(left_scroll)

	left_list = VBoxContainer.new()
	left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_list.add_theme_constant_override("separation", 16)
	left_scroll.add_child(left_list)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.56
	right_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(right_scroll)

	right_detail = VBoxContainer.new()
	right_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_detail.add_theme_constant_override("separation", 16)
	right_scroll.add_child(right_detail)

	status_label = _lbl("万象手册 2.0 · 时间与天气已暂停", SEA, 18)
	outer.add_child(status_label)

func open_handbook(book_ref, tab_idx: int = 0):
	_ensure_built()
	book = book_ref
	visible = true
	switch_tab(clampi(tab_idx, 0, 3))

func close_handbook():
	_release_preview_viewport()
	visible = false
	closed.emit()

func _release_preview_viewport():
	if preview_container != null and is_instance_valid(preview_container):
		var parent := preview_container.get_parent()
		if parent != null:
			parent.remove_child(preview_container)
		preview_container.queue_free()
	preview_container = null
	preview_viewport = null

func active_subviewport_count() -> int:
	return find_children("*", "SubViewport", true, false).size()

func _clear_columns():
	_release_preview_viewport()
	for c in left_list.get_children():
		left_list.remove_child(c)
		c.queue_free()
	for c in right_detail.get_children():
		right_detail.remove_child(c)
		c.queue_free()

func switch_tab(tab_idx: int):
	active_tab = clampi(tab_idx, 0, 3)
	SfxScript.play("click")
	for i in tab_buttons.size():
		var on := i == active_tab
		var tb: Button = tab_buttons[i]
		var tab_bg: Color = GOLD if on else SEA
		var tab_fg: Color = INK if on else PAPER
		for sk in ["normal", "hover", "pressed"]:
			tb.add_theme_stylebox_override(sk, _style_box(tab_bg.lightened(0.06) if sk == "hover" else tab_bg, 16))
		for ck in ["font_color", "font_hover_color", "font_pressed_color"]:
			tb.add_theme_color_override(ck, tab_fg)
	_clear_columns()
	if book == null:
		return
	match active_tab:
		0: _build_tab_voyage()
		1: _build_tab_ecology()
		2: _build_tab_craft()
		3: _build_tab_growth()

func _build_tab_voyage():
	left_list.add_child(_lbl("第一部 · 三大群岛星图", INK, 22))
	for i in book.data.chapters.size():
		var c = book.data.chapters[i]
		var done: int = book.completed_mainline_count(i)
		left_list.add_child(_btn(
			"第 %d 章 %s · %d / 22" % [i + 1, c.name, done],
			GOLD if i == int(book.state.chapter) else INK,
			INK if i == int(book.state.chapter) else PAPER,
			func(): chapter_selected.emit(i),
			Vector2(240, 56)
		))

	left_list.add_child(_lbl("第二部 · 潮汐外的新星图（P1 可玩样板）", SEA, 21))
	left_list.add_child(_btn("WE01 · 十二拍星潮航灯台（反证）", MINT, INK, func(): vertical_slice_requested.emit("WE01"), Vector2(240, 56)))
	left_list.add_child(_btn("RD01 · 潮汐星锚三层秘境（3D室内）", GOLD, INK, func(): vertical_slice_requested.emit("RD01"), Vector2(240, 56)))
	left_list.add_child(_btn("BG01 · 3×4 节拍棋盘首领战", SEA, PAPER, func(): vertical_slice_requested.emit("BG01"), Vector2(240, 56)))
	left_list.add_child(_btn("EP01 · 棱镜蝶四步观察缔约", MINT, INK, func(): vertical_slice_requested.emit("EP01"), Vector2(240, 56)))
	left_list.add_child(_btn("WE02 · 三潮 (3,5,7) 紧界反证", GOLD, INK, func(): vertical_slice_requested.emit("WE02"), Vector2(240, 56)))
	left_list.add_child(_btn("CX01 · 双职融合筹码工坊", SEA, GOLD, func(): vertical_slice_requested.emit("CX01"), Vector2(240, 56)))
	left_list.add_child(_btn("★ 第三阶段 · 活态群岛长期日常", GOLD, INK, func(): vertical_slice_requested.emit("LIVING_WORLD"), Vector2(240, 56)))

	right_detail.add_child(_lbl("第二部 · 连续剧场与进阶试炼（不挤压左侧列表）", SEA, 21))
	right_detail.add_child(_btn("▶ 第二部 Vol.1《潮汐初信》六章剧场（WJ01–06）", GOLD, INK, func(): vertical_slice_requested.emit("VOL1"), Vector2(360, 56), 18))
	right_detail.add_child(_btn("RD02 · 季风风钟古塔（三层同余/欧拉秘境）", MINT, INK, func(): vertical_slice_requested.emit("RD02"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG02 · 季风鸣钟鸮（3×4 斜风节拍首领）", SEA, PAPER, func(): vertical_slice_requested.emit("BG02"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("▶ 第二部 Vol.2《镜海回声》六章剧场（WJ07–12）", GOLD, INK, func(): vertical_slice_requested.emit("VOL2"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("RD03 · 镜海折光棱镜塔（九珠天平/SECDED）", MINT, INK, func(): vertical_slice_requested.emit("RD03"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("RD04 · 冰晶棋盘地宫（黑白奇偶/哈密顿）", MINT, INK, func(): vertical_slice_requested.emit("RD04"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG03 · 镜海折光水母（3×4 三色折光）", SEA, PAPER, func(): vertical_slice_requested.emit("BG03"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG04 · 冰晶重甲龟（3×4 棋盘波纹）", SEA, PAPER, func(): vertical_slice_requested.emit("BG04"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("▶ 第二部 Vol.3《星锚合奏》六章剧场（WJ13–18）", GOLD, INK, func(): vertical_slice_requested.emit("VOL3"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("RD05 · 雾林回音迷径（有障路径/等差露）", MINT, INK, func(): vertical_slice_requested.emit("RD05"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("RD06 · 晶簇磁极暗窟（抽屉界/弹性星潮）", MINT, INK, func(): vertical_slice_requested.emit("RD06"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG05 · 苍苔鹿灵（3×4 等差光苔）", SEA, PAPER, func(): vertical_slice_requested.emit("BG05"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG06 · 玄晶巨穿山甲（3×4 磁极冲锋）", SEA, PAPER, func(): vertical_slice_requested.emit("BG06"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("▶ 第二部 Vol.4《万象共生约》终章剧场（WJ19–24）", GOLD, INK, func(): vertical_slice_requested.emit("VOL4"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("RD07 · 云端逆风巢穴（有向最短路/滑翔）", MINT, INK, func(): vertical_slice_requested.emit("RD07"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("RD08 · 深海盐晶残垣（浮力/四翼配平）", MINT, INK, func(): vertical_slice_requested.emit("RD08"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG07 · 苍穹信天翁王（3×4 侧风棋盘）", SEA, PAPER, func(): vertical_slice_requested.emit("BG07"), Vector2(360, 54), 18))
	right_detail.add_child(_btn("BG08 · 瀚海晶鲸（四阶段终局大合奏）", GOLD, INK, func(): vertical_slice_requested.emit("BG08"), Vector2(360, 54), 18))

	right_detail.add_child(_lbl("当前可推进的并行线索（DAG 开放节点）", INK, 20))
	var avail: Array = book.available_stages()
	if avail.is_empty():
		right_detail.add_child(_lbl("本章全部 22 项主线已完成！可前往星图或开启第二部远征。", SEA, 19))
	else:
		for idx in avail.slice(0, 6):
			var st = book.stage(idx)
			right_detail.add_child(_lbl("• 第 %d 关 %s — %s" % [idx + 1, st.name, st.get("hint", "")], INK, 18))

	var bmk: Dictionary = book.get_sanctuary_bookmark("RD01")
	if not bmk.is_empty():
		right_detail.add_child(_lbl("秘境挂签已保存：RD01 房间 %s（代理桩 %s）" % [str(bmk.get("room_id", "R01")), str(bmk.get("proxy_stake_room", "无"))], SEA, 18))

func _build_tab_ecology():
	var catalog = book.data.catalogs.SPIRIT_CATALOG
	left_list.add_child(_lbl("同行伙伴与三槽生态小队", INK, 22))
	for key in catalog:
		var unlocked: bool = key in book.state.pets
		var label_str := "%s · %s" % [catalog[key].name, "同行中" if key == book.state.pet else ("已结识" if unlocked else "待相遇")]
		left_list.add_child(_btn(
			label_str,
			GOLD if key == book.state.pet else (MINT if unlocked else Color("d8e3dc")),
			INK,
			func(): _show_pet_detail(key),
			Vector2(240, 54)
		))
	left_list.add_child(_btn("★ 03C 野外灵兽寻踪与大世界冒险", GOLD, INK, func(): vertical_slice_requested.emit("WILD_TRACKING"), Vector2(240, 54), 17))
	left_list.add_child(_btn("★ 03D/E 五伙伴双线成长与分歧短戏", MINT, INK, func(): vertical_slice_requested.emit("COMPANION_GROWTH"), Vector2(240, 54), 17))
	var start_pet := str(book.state.pet) if str(book.state.pet) != "" else str(catalog.keys()[0])
	_show_pet_detail(start_pet)

func _show_pet_detail(pet_id: String):
	_release_preview_viewport()
	for c in right_detail.get_children():
		right_detail.remove_child(c)
		c.queue_free()
	var item = book.data.catalogs.SPIRIT_CATALOG[pet_id]
	right_detail.add_child(_lbl("%s · %s" % [item.name, item.element], INK, 24))

	# 契约 24：全屏至多 1 个按需停帧渲染的 3D 预览视口（UPDATE_ONCE / 无多视口）
	preview_container = SubViewportContainer.new()
	preview_container.custom_minimum_size = Vector2(220, 190)
	preview_container.stretch = true
	preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_detail.add_child(preview_container)

	preview_viewport = SubViewport.new()
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	preview_container.add_child(preview_viewport)

	var actor = Creature.make(pet_id, true)
	preview_viewport.add_child(actor)
	var lens := Camera3D.new()
	preview_viewport.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	var extent: AABB = actor.bounds
	lens.size = maxf(extent.size.x, extent.size.y) * 1.3
	var center := extent.get_center()
	lens.position = center + Vector3(0, 0.45, 5.5)
	lens.look_at(center)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -45, 0)
	preview_viewport.add_child(sun)

	right_detail.add_child(_lbl(str(item.lore), SEA, 18))
	if pet_id in book.state.pets:
		right_detail.add_child(_btn("设为当前同行伙伴", GOLD, INK, func(): pet_equipped.emit(pet_id), Vector2(220, 54)))
	var squad: Array = book.profile().ecology.get("active_squad", [])
	var active_cbs := EcologyScript.get_active_combos(squad)
	var cb_names := []
	for cb in active_cbs:
		cb_names.append(str(cb.id) + " " + str(cb.name))
	var cat := EcologyScript.load_catalog()
	var pacts: Dictionary = book.profile().ecology.get("pacts", {})
	right_detail.add_child(_lbl("第二部生态图鉴：已收录 %d 种（六大谱系） · 已缔约 %d 种" % [cat.get("species", []).size(), pacts.size()], INK, 17))
	right_detail.add_child(_lbl("当前三槽小队：%s · 激活连携：%s" % [str(squad), "无（可用公用器械兜底）" if cb_names.is_empty() else " / ".join(cb_names)], SEA, 17))
	# 已缔约灵兽支持 A/B 双分支纯机制进化切换（零数值刷级）
	if not pacts.is_empty():
		var first_bid := str(pacts.keys()[0])
		var cur_br := str(pacts[first_bid].get("branch", "A"))
		var next_br := "B" if cur_br == "A" else "A"
		right_detail.add_child(_btn("切换 %s 双分支形态（当前 %s → 切至 %s）" % [first_bid, cur_br, next_br], MINT, INK, func():
			EcologyScript.set_evolution_branch(book, first_bid, next_br)
			_show_pet_detail(pet_id)
		, Vector2(320, 52), 17))

func _build_tab_craft():
	var adv: Dictionary = book.profile().adventure
	left_list.add_child(_lbl("造型与行囊（橡果 %d · 星尘 %d）" % [int(book.state.nuts), int(book.state.dust)], INK, 22))
	left_list.add_child(_lbl("当前帽子：%s（共享主角骨架挂件，非整模复制）" % str(book.state.hat), SEA, 18))
	left_list.add_child(_lbl("星航职阶：第 %d 阶 · 徽章 %d 枚" % [int(adv.get("star_rank", 1)), adv.get("badges", []).size()], INK, 19))
	left_list.add_child(_btn("05E 自创图样与盲试工坊（4×4木框）", GOLD, INK, func(): vertical_slice_requested.emit("PATTERN_STUDIO"), Vector2(240, 54), 17))
	left_list.add_child(_btn("01E 小学六年个人愿望册（18项交接）", MINT, INK, func(): vertical_slice_requested.emit("WISHBOOK"), Vector2(240, 54), 17))
	left_list.add_child(_btn("★ 05C 旧风井吞风匣与 04A 家园四本账", SEA, GOLD, func(): vertical_slice_requested.emit("WIND_WELL"), Vector2(240, 54), 17))
	left_list.add_child(_btn("★ 07A-H 支线 · 04B 带徒 · 02E/F 远足", GOLD, INK, func(): vertical_slice_requested.emit("CHRONICLE_GUILD"), Vector2(240, 54), 17))
	left_list.add_child(_btn("★ 全龄学坊 · 12C/13E/14E/分层回访", MINT, INK, func(): vertical_slice_requested.emit("ALL_AGE_ACADEMY"), Vector2(240, 54), 17))

	right_detail.add_child(_lbl("八大职业五阶专精与随身器械（零金币 · 工程筹码制）", INK, 21))
	var profs_saved: Dictionary = adv.get("professions", {})
	for pr_id in ["PR01", "PR02", "PR03", "PR04", "PR05", "PR06", "PR07", "PR08"]:
		var meta: Dictionary = ProfScript.PROFESSIONS[pr_id]
		var rec: Dictionary = profs_saved.get(pr_id, {"tier": 1, "works": []})
		var tier_n: int = clampi(int(rec.get("tier", 1)), 1, 5)
		right_detail.add_child(_lbl("• %s %s（%d阶 · 器械：%s）" % [pr_id, str(meta.name), tier_n, str(meta.tool)], SEA, 17))
	right_detail.add_child(_btn("打开双职融合筹码工坊（CX01–CX12 全十二项）", GOLD, INK, func(): vertical_slice_requested.emit("CX01"), Vector2(300, 54), 18))
	right_detail.add_child(_btn("进入活态群岛长期日常（邮局/四季/夜市/花圃/代班）", MINT, INK, func(): vertical_slice_requested.emit("LIVING_WORLD"), Vector2(300, 54), 18))
	right_detail.add_child(_btn("进入 04B 八职廿四项带徒委托（O01–O24）", SEA, GOLD, func(): vertical_slice_requested.emit("APPRENTICE_GUILD"), Vector2(300, 54), 18))

func _build_tab_growth():
	var lv: int = book.level()
	var pts: int = book.points()
	left_list.add_child(_lbl("主角成长 · Lv.%d（可分配 %d 点）" % [lv, pts], INK, 22))
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var n: int = int(book.state.talents[i])
		var name_lbl := _lbl("%s %d/6" % [Talent.NAMES[i], n], INK, 19)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)
		row.add_child(_btn("−", PAPER, INK, func():
			talent_adjusted.emit(i, -1)
			switch_tab(3)
		, Vector2(56, 52), 24))
		row.add_child(_btn("+", GOLD, INK, func():
			talent_adjusted.emit(i, 1)
			switch_tab(3)
		, Vector2(56, 52), 24))
		left_list.add_child(row)

	left_list.add_child(_lbl("多孩子分档隔离（同档换装共享）", SEA, 20))
	for prof in book.list_profiles():
		var pid := str(prof.id)
		var is_cur := pid == str(book.doc.active_profile_id)
		left_list.add_child(_btn(
			"%s · Lv.%d %s" % [prof.display_name, int(prof.level), "(当前)" if is_cur else ""],
			MINT if is_cur else PAPER,
			INK,
			func():
				profile_switched.emit(pid)
				switch_tab(3)
		, Vector2(220, 52), 18))

	left_list.add_child(_lbl("第三阶段 · 个人档案与共创工坊", SEA, 20))
	left_list.add_child(_btn("★ 个人学习档案 · 星图 · 盲试与愿望册", GOLD, INK, func(): vertical_slice_requested.emit("PORTFOLIO_STUDIO"), Vector2(240, 56), 17))
	left_list.add_child(_btn("★ 3D 大世界 · 花车滑道/寻踪/偶遇/长大", MINT, INK, func(): vertical_slice_requested.emit("WORLD_ADVENTURE"), Vector2(240, 56), 17))
	left_list.add_child(_btn("★ 语音点读 · 天气氛围与 iPad 导入", PAPER, INK, func(): vertical_slice_requested.emit("PWA_COMFORT"), Vector2(240, 56), 17))

	right_detail.add_child(_lbl("全 30 核心能力簇 · 480 份全龄隔离盲测（LV1–LV6 覆盖 6–15 岁）", INK, 20))
	var clusters: Dictionary = book.profile().learning_ledger.get("clusters", {})
	var flagged := Learning.refresh_review_bookmarks(book.profile().learning_ledger)
	right_detail.add_child(_lbl("已追踪主干簇：%d / %d · 待复核柔和书签：%d" % [clusters.size(), Learning.CORE_CLUSTERS.size(), flagged.size()], SEA, 18))
	var p1_clusters := [
		["MATH_PART_WHOLE", "等分与和差倍（12题盲测）"],
		["MATH_MOD_CYCLE", "周期与最小公倍数（12题盲测）"],
		["MATH_PIGEONHOLE_INFO", "分组编码与抽屉界（12题盲测）"],
		["SCI_CONTROL_VAR", "单变量对照与缺测（12题盲测）"],
		["CN_MULTI_SOURCE", "语文多源文本核证（12题盲测）"],
		["EN_SHORT_READ", "英语短文信息对照（12题盲测）"],
		["MATH_PARITY_INVARIANT", "奇偶性与不变量（12题盲测）"],
		["MATH_GRAPH_PATH", "图论路径与一笔画（12题盲测）"],
		["MATH_PROB_BAYES", "概率直觉与贝叶斯（12题盲测）"],
		["MATH_OPT_LP", "多目标优化与筹码（12题盲测）"],
		["LOG_COUNTEREXAMPLE", "反例构造与归谬（12题盲测）"],
		["SCI_EARTH_ASTRO", "潮汐天象与水循环（12题盲测）"],
		["LOG_CODING_VERIFY", "校验编码与纠错定位（12题盲测）"],
		["MATH_FRACTION_RATIO", "分数比例与等量代换（12题盲测）"],
		["MATH_COMBINATORICS", "分类计数与枚举规划（12题盲测）"],
		["SCI_MECH_ENERGY", "机械杠杆与能量传递（12题盲测）"],
		["MATH_GEOM_SHAPE", "图形拼折与对称变换（12题盲测）"],
		["MATH_SEQUENCE_PATTERN", "数列规律与递推推理（12题盲测）"],
		["SCI_ECOLOGY_CHAIN", "生态习性与食物链（12题盲测）"],
		["LOG_DEDUCTION", "条件推演与排除法（12题盲测）"],
		["MATH_MEASUREMENT", "长度面积体积与换算（12题盲测）"],
		["MATH_MUL_DIV", "乘除建模与余数约束（12题盲测）"],
		["CN_SENTENCE_LOGIC", "句式重组与语境衔接（12题盲测）"],
		["EN_GRAMMAR_FRAME", "基础时态与句法框架（12题盲测）"],
		["MATH_PLACE_VALUE", "数位与进退位运算（12题盲测）"],
		["CN_CHAR_STRUCTURE", "字形构造与声调辨识（12题盲测）"],
		["CN_VOCAB_NUANCE", "词语搭配与近反义辨析（12题盲测）"],
		["CN_EXPRESSION_NARRATIVE", "条理表达与证据复述（12题盲测）"],
		["EN_PHONICS_VOCAB", "自然拼读与高频词（12题盲测）"],
		["EN_DAILY_DIALOG", "情境对话与功能句型（12题盲测）"]
	]
	for pair in p1_clusters:
		var cid: String = pair[0]
		var st_str: String = str(clusters.get(cid, {}).get("state", "unseen"))
		right_detail.add_child(_btn("%s · [%s]" % [pair[1], st_str], MINT if st_str != "unseen" else PAPER, INK, func():
			blind_assessment_requested.emit(cid)
		, Vector2(320, 52), 17))

	var acc: Dictionary = book.accessibility()
	right_detail.add_child(_lbl("横屏界面与家长备份（防 Safari 七天清档）", INK, 20))
	right_detail.add_child(_btn(
		"探索界面模式：%s" % ["极简 HUD 2.0" if hud_v2_enabled else "经典探索 HUD"],
		GOLD, INK,
		func():
			hud_v2_enabled = not hud_v2_enabled
			hud_mode_toggled.emit(hud_v2_enabled)
			switch_tab(3)
	, Vector2(260, 52), 18))
	right_detail.add_child(_btn(
		"左手镜像模式：%s" % ["开" if bool(acc.get("left_handed", false)) else "关"],
		SEA, PAPER,
		func():
			accessibility_toggled.emit("left_handed", not bool(acc.get("left_handed", false)))
			switch_tab(3)
	, Vector2(260, 52), 18))
	right_detail.add_child(_btn(
		"首领步进无计时：%s" % ["开" if bool(acc.get("step_by_step_boss", true)) else "关"],
		SEA, PAPER,
		func():
			accessibility_toggled.emit("step_by_step_boss", not bool(acc.get("step_by_step_boss", true)))
			switch_tab(3)
	, Vector2(260, 52), 18))
	right_detail.add_child(_btn(
		"减少动效模式：%s" % ["开" if bool(acc.get("reduced_motion", false)) else "关"],
		SEA, PAPER,
		func():
			accessibility_toggled.emit("reduced_motion", not bool(acc.get("reduced_motion", false)))
			switch_tab(3)
	, Vector2(260, 52), 18))
	right_detail.add_child(_btn(
		"色觉友好纹样：%s" % ["开" if bool(acc.get("colorblind_patterns", false)) else "关"],
		SEA, PAPER,
		func():
			accessibility_toggled.emit("colorblind_patterns", not bool(acc.get("colorblind_patterns", false)))
			switch_tab(3)
	, Vector2(260, 52), 18))
	right_detail.add_child(_btn(
		"轻柔交互音效：%s" % ["开" if bool(acc.get("sfx_enabled", true)) else "关"],
		SEA, PAPER,
		func():
			accessibility_toggled.emit("sfx_enabled", not bool(acc.get("sfx_enabled", true)))
			switch_tab(3)
	, Vector2(260, 52), 18))
	right_detail.add_child(_btn(
		"导出本地备份 (.sbwsave.json)",
		GOLD, INK,
		func():
			var json_str: String = book.export_backup_json()
			book.trigger_web_backup_download()
			SfxScript.play("bookmark")
			status_label.text = "已生成 .sbwsave.json 备份快照（%d 字节，含 SHA-256 校验）" % json_str.length()
			backup_exported.emit(json_str)
	, Vector2(280, 54), 19))
