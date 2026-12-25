extends Control
class_name EcologyObserveController
# 第二部灵兽四步观察缔约交互界面（EP01 棱镜蝶单变量对照实验 + 和平入队）。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const EcologyScript = preload("res://scripts/core/ecology_engine.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")

signal closed(pact_formed: bool, beast_id: String)

var engine: EcologyScript = null
var book = null
var built: bool = false
var active_species_id: String = "EC02"

var setup_a := {"color": "blue", "light": "bright", "humidity": "mist"}
var setup_b := {"color": "white", "light": "dim", "humidity": "mist"} # 故意初始为双变量混淆，让孩子亲手修正！

var step_lbl: Label
var feedback_lbl: Label
var content_box: VBoxContainer
var ep01_btn: Button
var ep02_btn: Button
var ep03_btn: Button
var ep04_btn: Button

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
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 34)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, MINT))
	margin.add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	sheet.add_child(vbox)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)

	step_lbl = _lbl("灵兽生态 · 四步观察缔约（EC02 棱镜蝶 · EP01）", INK, 22)
	step_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(step_lbl)

	ep01_btn = _btn("EP01 蝶", GOLD, INK, func(): switch_species("EC02"), Vector2(104, 52), 15)
	ep02_btn = _btn("EP02 螺", SEA, PAPER, func(): switch_species("EC34"), Vector2(104, 52), 15)
	ep03_btn = _btn("EP03 麂", SEA, PAPER, func(): switch_species("EC10"), Vector2(104, 52), 15)
	ep04_btn = _btn("EP04 鲸", SEA, PAPER, func(): switch_species("EC36"), Vector2(104, 52), 15)
	top.add_child(ep01_btn)
	top.add_child(ep02_btn)
	top.add_child(ep03_btn)
	top.add_child(ep04_btn)
	top.add_child(_btn("返回", INK, PAPER, _on_close, Vector2(86, 52), 16))

	content_box = VBoxContainer.new()
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 16)
	vbox.add_child(content_box)

	feedback_lbl = _lbl("", SEA, 19)
	vbox.add_child(feedback_lbl)

func open_observation(book_ref, species_id: String = "EC02"):
	_ensure_built()
	book = book_ref
	visible = true
	switch_species(species_id)

func switch_species(species_id: String):
	if species_id == "EC34":
		active_species_id = "EC34"
		engine = EcologyScript.new(EcologyScript.SPEC_EC34)
		setup_a = {"color": "salt", "light": "bright", "humidity": "mist"}
		setup_b = {"color": "rock", "light": "dim", "humidity": "mist"} # 初始双变量混淆（基质+光照）
	elif species_id == "EC10":
		active_species_id = "EC10"
		engine = EcologyScript.new(EcologyScript.SPEC_EC10)
		setup_a = {"color": "moss", "light": "dim", "humidity": "mist"}
		setup_b = {"color": "moss", "light": "bright", "humidity": "dry"} # 初始双变量混淆（光照+湿度）
	elif species_id == "EC36":
		active_species_id = "EC36"
		engine = EcologyScript.new(EcologyScript.SPEC_EC36)
		setup_a = {"color": "elastic", "light": "bright", "humidity": "mist"}
		setup_b = {"color": "locked", "light": "dim", "humidity": "mist"} # 初始双变量混淆（节律+光照）
	else:
		active_species_id = "EC02"
		engine = EcologyScript.new(EcologyScript.SPEC_EC02)
		setup_a = {"color": "blue", "light": "bright", "humidity": "mist"}
		setup_b = {"color": "white", "light": "dim", "humidity": "mist"}
	_refresh()

func _on_close():
	visible = false
	var formed: bool = (engine != null and engine.step == EcologyScript.Step.PACT_FORMED)
	closed.emit(formed, str(engine.spec.get("beast_id", "EC02")) if engine else "EC02")

func _refresh():
	for c in content_box.get_children():
		content_box.remove_child(c)
		c.queue_free()
	if engine == null:
		return
	var is_ep02: bool = (active_species_id == "EC34")
	var is_ep03: bool = (active_species_id == "EC10")
	var is_ep04: bool = (active_species_id == "EC36")
	var ep_tag: String = "EP04" if is_ep04 else ("EP03" if is_ep03 else ("EP02" if is_ep02 else "EP01"))
	var sp_name: String = str(engine.spec.get("name", "棱镜蝶"))
	if ep01_btn != null and ep02_btn != null and ep03_btn != null and ep04_btn != null:
		ep01_btn.add_theme_stylebox_override("normal", _style_box(GOLD if active_species_id == "EC02" else SEA, 16))
		ep01_btn.add_theme_color_override("font_color", INK if active_species_id == "EC02" else PAPER)
		ep02_btn.add_theme_stylebox_override("normal", _style_box(GOLD if is_ep02 else SEA, 16))
		ep02_btn.add_theme_color_override("font_color", INK if is_ep02 else PAPER)
		ep03_btn.add_theme_stylebox_override("normal", _style_box(GOLD if is_ep03 else SEA, 16))
		ep03_btn.add_theme_color_override("font_color", INK if is_ep03 else PAPER)
		ep04_btn.add_theme_stylebox_override("normal", _style_box(GOLD if is_ep04 else SEA, 16))
		ep04_btn.add_theme_color_override("font_color", INK if is_ep04 else PAPER)
	var names := ["① 潜行观察留痕", "② 单变量对照设邀（%s）" % ep_tag, "③ 习性边界核证（S14）", "④ 和平缔约入三槽小队"]
	step_lbl.text = "%s %s · %s" % [active_species_id, sp_name, names[clampi(engine.step, 0, 3)]]
	feedback_lbl.text = engine.last_feedback

	match engine.step:
		EcologyScript.Step.OBSERVE_TRACES:
			content_box.add_child(_lbl("轻点现场生态痕迹做笔记（至少记录 2 条进入设邀对照）：", INK, 19))
			for tr in engine.spec.traces:
				var tid := str(tr.id)
				var done: bool = tid in engine.collected_traces
				var b := _btn("%s %s" % ["✓" if done else "○", str(tr.text)], MINT if done else SEA, INK if done else PAPER, func():
					engine.observe_trace(tid)
					SfxScript.play("click")
					_refresh()
				, Vector2(460, 56), 18)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				content_box.add_child(b)
		EcologyScript.Step.DESIGN_EXPERIMENT:
			var goal_txt := "目标：固定「星光 + 潮雾」，单独对比弹性潮汐 (12+e) 与锁死 12 拍对星锚领航鲸的影响！" if is_ep04 else ("目标：固定「苔藓台 + 阴凉」，单独验证蓄露灵麂是否需要「微湿晨露」。提示：先统一光照再对比湿度！" if is_ep03 else ("目标：固定「盐晶石 + 微湿」，单独验证盐晶晶背螺是否需要「强光」。提示：先统一基质再对比光照！" if is_ep02 else "目标：设计两组公平对照实验，单独验证棱镜蝶是否偏好「蓝花」。提示：别让光照或湿度同时不同！"))
			content_box.add_child(_lbl(goal_txt, INK, 19))
			_add_setup_row("实验台 A：", setup_a, SEA, PAPER, is_ep02, is_ep03, is_ep04)
			_add_setup_row("对照台 B：", setup_b, GOLD, INK, is_ep02, is_ep03, is_ep04)

			content_box.add_child(_btn("放置对照设邀台并观察%s落点" % sp_name, MINT, INK, func():
				var exp_res: Dictionary = engine.run_controlled_experiment(setup_a, setup_b)
				SfxScript.play("chime_ok" if bool(exp_res.get("ok", false)) else "chime_hint")
				_refresh()
			, Vector2(360, 56), 19))
		EcologyScript.Step.VERIFY_HABIT:
			content_box.add_child(_lbl("单变量对照完成！选择符合科学边界（S14）的观察结论，并自由决定缔约后的去向（03G 三选一平等）：", INK, 18))
			var choice_row := HBoxContainer.new()
			choice_row.add_theme_constant_override("separation", 16)
			content_box.add_child(choice_row)
			var cur_choice: String = str(get_meta("pact_choice", "squad"))
			for cpair in [["squad", "邀入探险小队"], ["camp", "请回栖木营地休息"], ["atlas_only", "只收图鉴原地看望"]]:
				var ck: String = str(cpair[0])
				choice_row.add_child(_btn(str(cpair[1]), GOLD if cur_choice == ck else PAPER, INK, func():
					set_meta("pact_choice", ck)
					SfxScript.play("click")
					_refresh()
				, Vector2(180, 52), 16))
			for hyp in engine.spec.hypotheses:
				var hid := str(hyp.id)
				var hb := _btn(str(hyp.text), SEA, PAPER, func():
					var p_choice: String = str(get_meta("pact_choice", "squad"))
					var v_res: Dictionary = engine.verify_hypothesis(hid, book, p_choice)
					SfxScript.play("beacon_ignite" if bool(v_res.get("ok", false)) else "chime_hint")
					_refresh()
				, Vector2(520, 62), 18)
				hb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				content_box.add_child(hb)
		EcologyScript.Step.PACT_FORMED:
			content_box.add_child(_lbl("★ 缔约成功！%s %s 已记入生态伙伴图鉴（%s）。" % [active_species_id, sp_name, engine.last_feedback], SEA, 20))
			content_box.add_child(_lbl("无需任何抽卡或数值刷级，随时可在栖木调整出战三槽或使用公用器械兜底！", INK, 18))
			content_box.add_child(_btn("完成并返回探索", GOLD, INK, _on_close, Vector2(220, 56), 19))

func _add_setup_row(prefix: String, setup_dict: Dictionary, bg: Color, fg: Color, is_ep02: bool, is_ep03: bool, is_ep04: bool):
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content_box.add_child(row)
	row.add_child(_lbl(prefix, INK, 19))
	if is_ep04:
		row.add_child(_btn("节律：" + ("弹性12+e" if setup_dict.color == "elastic" else "锁死12拍"), bg, fg, func():
			setup_dict.color = "locked" if setup_dict.color == "elastic" else "elastic"
			_refresh()
		, Vector2(168, 52), 17))
	elif is_ep03:
		row.add_child(_btn("台面：" + ("苔藓台" if setup_dict.color == "moss" else "光石台"), bg, fg, func():
			setup_dict.color = "stone" if setup_dict.color == "moss" else "moss"
			_refresh()
		, Vector2(160, 52), 17))
	elif is_ep02:
		row.add_child(_btn("基质：" + ("盐晶石" if setup_dict.color == "salt" else "普通礁石"), bg, fg, func():
			setup_dict.color = "rock" if setup_dict.color == "salt" else "salt"
			_refresh()
		, Vector2(160, 52), 17))
	else:
		row.add_child(_btn("花色：" + ("蓝花" if setup_dict.color == "blue" else "白花"), bg, fg, func():
			setup_dict.color = "white" if setup_dict.color == "blue" else "blue"
			_refresh()
		, Vector2(148, 52), 17))
	row.add_child(_btn("光照：" + ("强光" if setup_dict.light == "bright" else "阴凉"), bg, fg, func():
		setup_dict.light = "dim" if setup_dict.light == "bright" else "bright"
		_refresh()
	, Vector2(148, 52), 17))
	row.add_child(_btn("湿度：" + ("微湿" if setup_dict.humidity == "mist" else "干燥"), bg, fg, func():
		setup_dict.humidity = "dry" if setup_dict.humidity == "mist" else "mist"
		_refresh()
	, Vector2(148, 52), 17))
