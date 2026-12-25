extends Control
class_name CampaignController
# 第二部 Vol.1《潮汐初信》（WJ01–WJ06）连续剧情剧场与任务链追踪界面。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const CampaignScript = preload("res://scripts/core/story_campaign_engine.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")

signal closed()
signal launch_slice_requested(slice_id: String)

var engine: CampaignScript = null
var book = null
var selected_idx: int = 0
var built: bool = false

var title_lbl: Label
var left_list: VBoxContainer
var right_box: VBoxContainer
var status_lbl: Label

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_ensure_built()

func _style_box(bg: Color, radius: int = 16, border: Color = Color("ffffff55")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(140, 52), font_sz: int = 18) -> Button:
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

func _lbl(txt: String, col: Color = INK, sz: int = 19) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiFontScript.get_font())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _ensure_built():
	if built:
		return
	built = true

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("092b40cc")
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, GOLD))
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	sheet.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)

	title_lbl = _lbl("第二部 · 连续剧场与双螺旋任务链", INK, 20)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_lbl)

	top.add_child(_btn("卷一·潮汐", SEA, GOLD, func(): switch_volume("VOL1"), Vector2(106, 52), 15))
	top.add_child(_btn("卷二·镜海", SEA, MINT, func(): switch_volume("VOL2"), Vector2(106, 52), 15))
	top.add_child(_btn("卷三·星锚", SEA, PAPER, func(): switch_volume("VOL3"), Vector2(106, 52), 15))
	top.add_child(_btn("卷四·共生", GOLD, INK, func(): switch_volume("VOL4"), Vector2(106, 52), 15))
	top.add_child(_btn("关闭", INK, PAPER, close_campaign, Vector2(82, 52), 16))

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	vbox.add_child(split)

	var l_scroll := ScrollContainer.new()
	l_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_scroll.size_flags_stretch_ratio = 0.42
	split.add_child(l_scroll)

	left_list = VBoxContainer.new()
	left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_list.add_theme_constant_override("separation", 16)
	l_scroll.add_child(left_list)

	var r_panel := PanelContainer.new()
	r_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_panel.size_flags_stretch_ratio = 0.58
	r_panel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(r_panel)

	right_box = VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 16)
	r_panel.add_child(right_box)

	status_lbl = _lbl("双螺旋连续剧情：支持 G06 后正式续接或 C22 后提前体验，自动回响第一部记忆抉择。", SEA, 17)
	vbox.add_child(status_lbl)

func open_campaign(book_ref, vol_id: String = "VOL1"):
	_ensure_built()
	if engine == null:
		engine = CampaignScript.new()
	book = book_ref
	visible = true
	switch_volume(vol_id)

func switch_volume(vol_id: String):
	if engine == null:
		engine = CampaignScript.new()
	engine.load_volume(vol_id)
	var auto_claimed: Array = engine.sync_auto_claims(book)
	if not auto_claimed.is_empty():
		if book != null:
			book.save()
		status_lbl.text = "已自动签收完成章节：%s · 当前星航职阶 %d" % [", ".join(auto_claimed), int(book.profile().adventure.star_rank)]
	selected_idx = 0
	for i in engine.chapters.size():
		var st := engine.get_chapter_status(book, engine.chapters[i])
		if st in ["active", "ready_to_claim"]:
			selected_idx = i
			break
	_refresh()

func close_campaign():
	visible = false
	closed.emit()

func _clear_box(box: Container):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func _refresh():
	_clear_box(left_list)
	_clear_box(right_box)
	if engine == null or book == null:
		return
	var route_tag := "G06 远航续接" if engine.has_completed_g06(book) else "C22 提前启程"
	title_lbl.text = "%s · [%s · 星航 %d 阶]" % [str(engine.data.get("title", "Vol.1")), route_tag, int(book.profile().adventure.star_rank)]

	for i in engine.chapters.size():
		var ch: Dictionary = engine.chapters[i]
		var st := engine.get_chapter_status(book, ch)
		var icon: String = str({"completed": "✓ ", "ready_to_claim": "★ ", "active": "▶ ", "locked": "◇ "}.get(st, ""))
		var bg := GOLD if i == selected_idx else (MINT if st == "completed" else (SEA if st != "locked" else Color("ccd8d2")))
		var fg := INK if (i == selected_idx or st in ["completed", "locked"]) else PAPER
		var b := _btn(icon + str(ch.title), bg, fg, func():
			selected_idx = i
			SfxScript.play("click")
			_refresh()
		, Vector2(260, 54), 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		left_list.add_child(b)

	if selected_idx < 0 or selected_idx >= engine.chapters.size():
		return
	var cur: Dictionary = engine.chapters[selected_idx]
	var cur_st := engine.get_chapter_status(book, cur)
	right_box.add_child(_lbl(str(cur.title), INK, 22))
	right_box.add_child(_lbl("讲述人：%s · 状态：%s" % [str(cur.get("entry_speaker", "")), cur_st], SEA, 18))

	for line in engine.get_dialogue_lines(book, cur):
		right_box.add_child(_lbl("「" + str(line) + "」", INK, 19))

	var slice_id := str(cur.get("target_slice", "WE01"))
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 16)
	right_box.add_child(btn_row)

	if cur_st == "ready_to_claim":
		btn_row.add_child(_btn("签收本章并解锁下一章 ★", GOLD, INK, func():
			engine.claim_chapter(book, str(cur.id))
			if book != null:
				book.save()
			SfxScript.play("beacon_ignite")
			_refresh()
		, Vector2(260, 56), 19))
	elif cur_st != "locked":
		btn_row.add_child(_btn("前往本章现场（%s） →" % slice_id, GOLD, INK, func():
			visible = false
			launch_slice_requested.emit(slice_id)
		, Vector2(260, 56), 19))
	else:
		right_box.add_child(_lbl("请先完成前置章节后解锁本章。", SEA, 18))
