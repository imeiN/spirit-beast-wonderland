extends Control
class_name PwaComfortController
# 第三阶段方向 D：语音点读朗读、四季 3D 天气氛围、.sbwsave.json 备份导入导出与 iPad 主屏幕 PWA 引导面板。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")
const ReadAloudScript = preload("res://scripts/core/read_aloud_bridge.gd")
const WeatherScript = preload("res://scripts/weather_atmosphere_3d.gd")
const PwaScript = preload("res://scripts/core/pwa_save_bridge.gd")

const INK = Color("153c45")
const SEA = Color("155d60")
const PAPER = Color("fff9e6")
const GOLD = Color("ffce68")
const MINT = Color("a4f4ce")
const CORAL = Color("e77965")

signal closed()
signal accessibility_changed(key: String, value: bool)
signal weather_changed(weather_key: String)
signal backup_imported(result: Dictionary)

var book = null
var built: bool = false
var polling_import: bool = false
var left_box: VBoxContainer
var right_box: VBoxContainer
var status_lbl: Label

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_ensure_built()

func _process(_dt):
	if not visible or not polling_import or book == null:
		return
	var res: Dictionary = PwaScript.poll_web_import(book)
	if bool(res.get("done", false)):
		polling_import = false
		var st_str: String = str(res.get("status", ""))
		if st_str == "cancelled":
			_set_status("已取消选择备份文件，原有进度安全保留。")
		else:
			SfxScript.play("chime_hint")
			_set_status("读取备份文件失败（%s），原有进度安全保留。" % st_str)
		return
	if bool(res.get("pending", false)):
		polling_import = false
		if bool(res.get("ok", false)):
			SfxScript.play("beacon_ignite")
			_set_status("备份导入成功！已恢复 %d 份孩子档案（SHA-256 校验通过）。" % int(res.get("profiles", 1)))
			backup_imported.emit(res)
			_refresh()
		else:
			SfxScript.play("chime_hint")
			_set_status("导入未通过校验（原因：%s），原有进度安全保留未受影响。" % str(res.get("error", "unknown")))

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

func _btn(caption: String, bg: Color, fg: Color, on_press: Callable, min_sz: Vector2 = Vector2(120, 52), font_sz: int = 16) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_sz.x, 52.0), maxf(min_sz.y, 52.0))
	b.add_theme_font_override("font", UiFontScript.get_font())
	b.add_theme_font_size_override("font_size", font_sz)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, fg)
	for k in ["normal", "hover", "pressed", "disabled"]:
		var border_col: Color = Color("c4d8ce") if bg == PAPER else Color("ffffff55")
		b.add_theme_stylebox_override(k, _style_box(bg.lightened(0.08) if k == "hover" else bg, 14, border_col))
	b.pressed.connect(on_press)
	return b

func _lbl(txt: String, col: Color = INK, sz: int = 16) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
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
	dim.color = Color("092b40d0")
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style_box(PAPER, 26, GOLD))
	margin.add_child(sheet)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 16)
	sheet.add_child(outer)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	outer.add_child(top)

	var title := _lbl("语音点读 · 四季天气氛围 · iPad 离线 PWA 助手", INK, 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	top.add_child(_btn("返回群岛", INK, GOLD, close_panel, Vector2(124, 52), 18))

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	outer.add_child(split)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lscroll.size_flags_stretch_ratio = 0.48
	split.add_child(lscroll)

	left_box = VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 16)
	lscroll.add_child(left_box)

	var rpanel := PanelContainer.new()
	rpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rpanel.size_flags_stretch_ratio = 0.52
	rpanel.add_theme_stylebox_override("panel", _style_box(Color("eef5ec"), 20, Color("c4d8ce")))
	split.add_child(rpanel)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rpanel.add_child(rscroll)

	right_box = VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 16)
	rscroll.add_child(right_box)

	status_lbl = _lbl("全离线可用 · 零云端上传 · 家长与孩子安心使用", SEA, 17)
	outer.add_child(status_lbl)

func open_panel(book_ref):
	_ensure_built()
	book = book_ref
	polling_import = false
	visible = true
	_refresh()

func close_panel():
	polling_import = false
	ReadAloudScript.stop()
	visible = false
	SfxScript.play("click")
	closed.emit()

func _clear(box: Container):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func _set_status(txt: String):
	if status_lbl != null:
		status_lbl.text = txt

func _refresh():
	if book == null:
		return
	_clear(left_box)
	_clear(right_box)

	var acc: Dictionary = book.accessibility()
	var read_on: bool = bool(acc.get("read_aloud", true))
	var reduced: bool = bool(acc.get("reduced_motion", false))
	var prof: Dictionary = book.profile()
	if not prof.has("living_world") or not (prof.living_world is Dictionary):
		prof["living_world"] = {}
	if not prof.living_world.has("calendar") or not (prof.living_world.calendar is Dictionary):
		prof.living_world["calendar"] = {"weather_replay": "sunny"}
	var cal: Dictionary = prof.living_world.calendar
	var cur_weather: String = str(cal.get("weather_replay", "sunny"))

	# 左栏：语音点读 + 3D 四季天气粒子氛围
	left_box.add_child(_lbl("一、儿童语音点读朗读（Web Speech / 系统 TTS）", INK, 19))
	left_box.add_child(_btn(
		"自动语音点读：%s（点切换）" % ["开（盲测与剧场轻柔朗读）" if read_on else "关（纯静默阅读）"],
		GOLD if read_on else PAPER, INK,
		func():
			var next_v: bool = not read_on
			ReadAloudScript.set_enabled(next_v)
			accessibility_changed.emit("read_aloud", next_v)
			SfxScript.play("click")
			_set_status("语音点读已%s。" % ("开启" if next_v else "关闭"))
			_refresh()
	, Vector2(280, 54), 16))

	left_box.add_child(_btn("试听一句群岛点读问候", MINT, INK, func():
		ReadAloudScript.sync_from_book(book)
		var spoke: bool = ReadAloudScript.speak("欢迎回到灵兽奇境，今天不用赶路，先听一听海风和纸船的声音吧。")
		SfxScript.play("chime_ok" if spoke else "chime_hint")
		_set_status("已触发语音点读试听！" if spoke else "当前处于静默阅读模式，请先打开「自动语音点读」。")
	, Vector2(260, 52), 16))

	left_box.add_child(_lbl("二、3D 群岛四季天气粒子氛围（减少动效时自动静置）", INK, 19))
	if reduced:
		left_box.add_child(_lbl("提示：当前已开启「减少动效模式」，3D 动态粒子已自动停歇以保护视觉舒适。", SEA, 15))
	var wgrid := GridContainer.new()
	wgrid.columns = 2
	wgrid.add_theme_constant_override("h_separation", 16)
	wgrid.add_theme_constant_override("v_separation", 16)
	left_box.add_child(wgrid)
	for wk in ["sunny", "mist", "rain", "fireflies", "petals", "starlight"]:
		var wkey: String = wk
		var wname: String = str(WeatherScript.WEATHER_SPECS[wkey].name)
		var on: bool = wkey == cur_weather
		var wb := _btn(wname, GOLD if on else PAPER, INK, func():
			cal["weather_replay"] = wkey
			book.save()
			weather_changed.emit(wkey)
			SfxScript.play("paper_boat")
			_set_status("3D 群岛天气氛围已切换为：%s！" % wname)
			_refresh()
		, Vector2(140, 52), 16)
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wgrid.add_child(wb)

	# 右栏：.sbwsave.json 导入导出 + iPad Safari 添加到主屏幕 PWA 指南
	var pwa: Dictionary = PwaScript.detect_web_pwa_status()
	right_box.add_child(_lbl("三、防丢档备份导出与一键导入（SHA-256 校验）", INK, 19))
	var remind_txt: String = "建议今天导出一份最新备份快照（距上次备份已过 5 天或已有新进度）。" if book.needs_backup_reminder() else "当前存档备份状态良好，随时可跨设备迁移。"
	right_box.add_child(_lbl(remind_txt, SEA, 15))

	right_box.add_child(_btn("导出本地备份 (.sbwsave.json)", GOLD, INK, func():
		var js_str: String = book.export_backup_json()
		book.trigger_web_backup_download()
		book.save()
		SfxScript.play("bookmark")
		_set_status("已导出 .sbwsave.json 完整备份（%d 字节，含 SHA-256 校验码）。" % js_str.length())
		_refresh()
	, Vector2(320, 54), 17))

	right_box.add_child(_btn("从本地文件导入恢复 (.sbwsave.json)", MINT, INK, func():
		if OS.has_feature("web"):
			polling_import = PwaScript.trigger_web_backup_import()
			SfxScript.play("click")
			_set_status("已打开文件选择器，请挑选先前保存的 .sbwsave.json 备份文件……")
		else:
			SfxScript.play("click")
			_set_status("桌面版原生存档直接保存在 user://save-v2.json，可调用 book.import_backup_json() 恢复。")
	, Vector2(320, 54), 17))

	right_box.add_child(_lbl("四、iPad Safari 离线主屏幕安装指南（PWA）", INK, 19))
	right_box.add_child(_lbl("运行状态：" + str(pwa.status_label), SEA, 15))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_box(PAPER, 14, Color("c4d8ce")))
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 16)
	card.add_child(cv)
	for step_txt in PwaScript.get_ipad_install_steps():
		cv.add_child(_lbl(str(step_txt), INK, 15))
	right_box.add_child(card)
