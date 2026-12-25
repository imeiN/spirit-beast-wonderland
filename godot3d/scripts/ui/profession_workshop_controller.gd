extends Control
class_name ProfessionWorkshopController
# 职业专精与双职融合筹码工坊（PR01-PR08 + CX01-CX04，零金币，14J 多目标线性约束建模）。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const ProfScript = preload("res://scripts/core/profession_engine.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")

signal closed()
signal project_completed(project_id: String)

var book = null
var active_project_id: String = "CX01"
var qty_x: int = 1
var qty_y: int = 1
var built: bool = false

var title_lbl: Label
var desc_lbl: Label
var meter_lbl: Label
var x_lbl: Label
var y_lbl: Label
var feedback_lbl: Label
var project_tabs: Dictionary = {}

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

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(110, 52), font_sz: int = 18) -> Button:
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
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 28)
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

	title_lbl = _lbl("职业造物与双职融合筹码工坊", INK, 23)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title_lbl)

	top.add_child(_btn("关闭工坊", INK, PAPER, close_workshop, Vector2(124, 52), 18))

	var tab_grid := GridContainer.new()
	tab_grid.columns = 6
	tab_grid.add_theme_constant_override("h_separation", 16)
	tab_grid.add_theme_constant_override("v_separation", 16)
	vbox.add_child(tab_grid)
	for pid in ["CX01", "CX02", "CX03", "CX04", "CX05", "CX06", "CX07", "CX08", "CX09", "CX10", "CX11", "CX12"]:
		var b := _btn(pid, SEA, PAPER, func(): select_project(pid), Vector2(96, 52), 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_grid.add_child(b)
		project_tabs[pid] = b

	desc_lbl = _lbl("", SEA, 19)
	vbox.add_child(desc_lbl)

	meter_lbl = _lbl("", INK, 20)
	vbox.add_child(meter_lbl)

	var row_x := HBoxContainer.new()
	row_x.add_theme_constant_override("separation", 16)
	vbox.add_child(row_x)
	x_lbl = _lbl("", INK, 19)
	x_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_x.add_child(x_lbl)
	row_x.add_child(_btn("−", PAPER, INK, func(): adjust_qty(true, -1), Vector2(64, 52), 24))
	row_x.add_child(_btn("+", GOLD, INK, func(): adjust_qty(true, 1), Vector2(64, 52), 24))

	var row_y := HBoxContainer.new()
	row_y.add_theme_constant_override("separation", 16)
	vbox.add_child(row_y)
	y_lbl = _lbl("", INK, 19)
	y_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_y.add_child(y_lbl)
	row_y.add_child(_btn("−", PAPER, INK, func(): adjust_qty(false, -1), Vector2(64, 52), 24))
	row_y.add_child(_btn("+", GOLD, INK, func(): adjust_qty(false, 1), Vector2(64, 52), 24))

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 16)
	vbox.add_child(act_row)
	act_row.add_child(_btn("校验并签收双职旗舰工程", MINT, INK, submit_project, Vector2(280, 56), 19))

	feedback_lbl = _lbl("零金币原则：所有配比仅使用虚拟工程预算筹码（筹），寻找帕累托最优配比。", SEA, 18)
	vbox.add_child(feedback_lbl)

func open_workshop(book_ref, project_id: String = "CX01"):
	_ensure_built()
	book = book_ref
	visible = true
	select_project(project_id)

func close_workshop():
	visible = false
	closed.emit()

func select_project(project_id: String):
	active_project_id = project_id
	qty_x = 1
	qty_y = 1
	feedback_lbl.text = "调节两项工程数量，在不超筹码预算的前提下实现目标帕累托最优效益。"
	_refresh()

func adjust_qty(is_x: bool, delta: int):
	if is_x:
		qty_x = clampi(qty_x + delta, 0, 12)
	else:
		qty_y = clampi(qty_y + delta, 0, 12)
	SfxScript.play("click")
	_refresh()

func submit_project() -> Dictionary:
	var res := ProfScript.complete_project(book, active_project_id, qty_x, qty_y)
	feedback_lbl.text = str(res.get("feedback", ""))
	if bool(res.get("ok", false)):
		SfxScript.play("chime_ok")
		project_completed.emit(active_project_id)
	else:
		SfxScript.play("chime_hint")
	_refresh()
	return res

func _refresh():
	var p: Dictionary = ProfScript.FLAGSHIP_PROJECTS[active_project_id]
	var pair_names := []
	for pr_id in p.pair:
		var pr: Dictionary = ProfScript.PROFESSIONS[pr_id]
		pair_names.append("%s(%s)" % [str(pr.name), str(pr.tool)])
	title_lbl.text = "%s · 双职：%s" % [str(p.title), " + ".join(pair_names)]
	desc_lbl.text = str(p.desc)
	var eval := ProfScript.evaluate_project(active_project_id, qty_x, qty_y)
	var done_tag := ""
	if book != null and (active_project_id + "_DONE") in book.profile().adventure.badges:
		done_tag = " [✓ 已竣工]"
	meter_lbl.text = "预算消耗：%d / %d 筹 · 当前协同效益：%d（目标 ≥ %d）%s" % [
		int(eval.used_chips), int(eval.budget), int(eval.value), int(eval.target), done_tag
	]
	meter_lbl.add_theme_color_override("font_color", CORAL if int(eval.used_chips) > int(eval.budget) else (SEA if eval.ok else INK))
	x_lbl.text = "方案 A · %s  →  当前 %d 份" % [str(p.unit_x), qty_x]
	y_lbl.text = "方案 B · %s  →  当前 %d 份" % [str(p.unit_y), qty_y]

	for pid in project_tabs:
		var b: Button = project_tabs[pid]
		var on: bool = (str(pid) == active_project_id)
		b.add_theme_stylebox_override("normal", _style_box(GOLD if on else SEA, 16))
		b.add_theme_color_override("font_color", INK if on else PAPER)
