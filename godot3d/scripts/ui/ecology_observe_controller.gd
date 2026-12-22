extends Control
class_name EcologyObserveController
# 第二部灵兽四步观察缔约交互界面（EP01 棱镜蝶单变量对照实验 + 和平入队）。

const FONT = preload("res://data/reader.ttf")
const EcologyScript = preload("res://scripts/core/ecology_engine.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")

signal closed(pact_formed: bool, beast_id: String)

var engine: EcologyScript = null
var book = null
var built: bool = false

var setup_a := {"color": "blue", "light": "bright", "humidity": "mist"}
var setup_b := {"color": "white", "light": "dim", "humidity": "mist"} # 故意初始为双变量混淆，让孩子亲手修正！

var step_lbl: Label
var feedback_lbl: Label
var content_box: VBoxContainer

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
	b.add_theme_font_override("font", FONT)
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
	l.add_theme_font_override("font", FONT)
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
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, MINT))
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	sheet.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)

	step_lbl = _lbl("灵兽生态 · 四步观察缔约（EC09 棱镜蝶 · EP01）", INK, 23)
	step_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(step_lbl)

	top.add_child(_btn("返回探索", INK, PAPER, _on_close, Vector2(124, 52), 18))

	content_box = VBoxContainer.new()
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 14)
	vbox.add_child(content_box)

	feedback_lbl = _lbl("", SEA, 19)
	vbox.add_child(feedback_lbl)

func open_observation(book_ref):
	_ensure_built()
	book = book_ref
	engine = EcologyScript.new()
	setup_a = {"color": "blue", "light": "bright", "humidity": "mist"}
	setup_b = {"color": "white", "light": "dim", "humidity": "mist"}
	visible = true
	_refresh()

func _on_close():
	visible = false
	var formed: bool = (engine != null and engine.step == EcologyScript.Step.PACT_FORMED)
	closed.emit(formed, str(engine.spec.get("beast_id", "EC09")) if engine else "EC09")

func _refresh():
	for c in content_box.get_children():
		content_box.remove_child(c)
		c.queue_free()
	if engine == null:
		return
	var names := ["① 潜行观察留痕", "② 单变量对照设邀（EP01）", "③ 习性边界核证（S14）", "④ 和平缔约入三槽小队"]
	step_lbl.text = "EC09 棱镜蝶 · %s" % names[clampi(engine.step, 0, 3)]
	feedback_lbl.text = engine.last_feedback

	match engine.step:
		EcologyScript.Step.OBSERVE_TRACES:
			content_box.add_child(_lbl("轻点现场生态痕迹做笔记（至少记录 2 条进入设邀对照）：", INK, 19))
			for tr in engine.spec.traces:
				var tid := str(tr.id)
				var done: bool = tid in engine.collected_traces
				var b := _btn("%s %s" % ["✓" if done else "○", str(tr.text)], MINT if done else SEA, INK if done else PAPER, func():
					engine.observe_trace(tid)
					_refresh()
				, Vector2(460, 56), 18)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				content_box.add_child(b)
		EcologyScript.Step.DESIGN_EXPERIMENT:
			content_box.add_child(_lbl("目标：设计两组公平对照实验，单独验证棱镜蝶是否偏好「蓝花」。提示：别让光照或湿度同时不同！", INK, 19))
			var row_a := HBoxContainer.new()
			row_a.add_theme_constant_override("separation", 16)
			content_box.add_child(row_a)
			row_a.add_child(_lbl("实验台 A：", INK, 19))
			row_a.add_child(_btn("花色：" + ("蓝花" if setup_a.color == "blue" else "白花"), SEA, PAPER, func():
				setup_a.color = "white" if setup_a.color == "blue" else "blue"
				_refresh()
			, Vector2(148, 52), 17))
			row_a.add_child(_btn("光照：" + ("强光" if setup_a.light == "bright" else "阴凉"), SEA, PAPER, func():
				setup_a.light = "dim" if setup_a.light == "bright" else "bright"
				_refresh()
			, Vector2(148, 52), 17))
			row_a.add_child(_btn("湿度：" + ("微湿" if setup_a.humidity == "mist" else "干燥"), SEA, PAPER, func():
				setup_a.humidity = "dry" if setup_a.humidity == "mist" else "mist"
				_refresh()
			, Vector2(148, 52), 17))

			var row_b := HBoxContainer.new()
			row_b.add_theme_constant_override("separation", 16)
			content_box.add_child(row_b)
			row_b.add_child(_lbl("对照台 B：", INK, 19))
			row_b.add_child(_btn("花色：" + ("蓝花" if setup_b.color == "blue" else "白花"), GOLD, INK, func():
				setup_b.color = "white" if setup_b.color == "blue" else "blue"
				_refresh()
			, Vector2(148, 52), 17))
			row_b.add_child(_btn("光照：" + ("强光" if setup_b.light == "bright" else "阴凉"), GOLD, INK, func():
				setup_b.light = "dim" if setup_b.light == "bright" else "bright"
				_refresh()
			, Vector2(148, 52), 17))
			row_b.add_child(_btn("湿度：" + ("微湿" if setup_b.humidity == "mist" else "干燥"), GOLD, INK, func():
				setup_b.humidity = "dry" if setup_b.humidity == "mist" else "mist"
				_refresh()
			, Vector2(148, 52), 17))

			content_box.add_child(_btn("放置对照设邀台并观察棱镜蝶落点", MINT, INK, func():
				engine.run_controlled_experiment(setup_a, setup_b)
				_refresh()
			, Vector2(340, 56), 19))
		EcologyScript.Step.VERIFY_HABIT:
			content_box.add_child(_lbl("单变量对照完成！选择符合科学边界（S14）的观察结论以和平缔约：", INK, 19))
			for hyp in engine.spec.hypotheses:
				var hid := str(hyp.id)
				var hb := _btn(str(hyp.text), SEA, PAPER, func():
					engine.verify_hypothesis(hid, book)
					_refresh()
				, Vector2(520, 62), 18)
				hb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				content_box.add_child(hb)
		EcologyScript.Step.PACT_FORMED:
			content_box.add_child(_lbl("★ 缔约成功！EC09 棱镜蝶已加入你的生态伙伴图鉴，并自动编入三槽小队（EC01 星萤 + EC14 绕绕 + EC09 棱镜蝶）。", SEA, 21))
			content_box.add_child(_lbl("无需任何抽卡或数值刷级，在秘境和 BG01 棋盘中可随时激活三槽连携！", INK, 18))
			content_box.add_child(_btn("完成并返回探索", GOLD, INK, _on_close, Vector2(220, 56), 19))
