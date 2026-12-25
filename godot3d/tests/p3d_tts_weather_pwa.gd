extends SceneTree
# 第三阶段方向 D 全量回归测试：
# Web Speech / 原生点读朗读桥接 + 四季 3D 天气粒子（含 reduced_motion 保护）+
# .sbwsave.json 导入校验与 iPad PWA 离线引导 + UI 零节点泄漏。

const Book = preload("res://scripts/book.gd")
const Land = preload("res://scripts/land.gd")
const ReadAloud = preload("res://scripts/core/read_aloud_bridge.gd")
const Weather = preload("res://scripts/weather_atmosphere_3d.gd")
const Pwa = preload("res://scripts/core/pwa_save_bridge.gd")
const ComfortScene = preload("res://ui/pwa_comfort_layer.tscn")

func _check(cond: bool, msg: String):
	if not cond:
		push_error("FAIL p3d_tts_weather_pwa: " + msg)
		quit(1)

func _init():
	call_deferred("_run")

func _run():
	var orphans_before: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var b = Book.new()
	b.save_path = "user://test-p3d-pwa.json"
	b.select("fox")

	# ========== 1. 语音点读桥接：符号剥离、语言识别与静音门控 ==========
	ReadAloud.reset_telemetry()
	ReadAloud.sync_from_book(b)
	_check(ReadAloud.enabled, "Default read_aloud must be true")
	var ok_zh: bool = ReadAloud.speak("★ 欢迎回到◎晨曦群岛\n今天一起放纸船！")
	_check(ok_zh and ReadAloud.speak_count == 1 and ReadAloud.last_lang == "zh-CN", "Chinese speech must dispatch as zh-CN")
	_check(not ReadAloud.last_text.contains("★") and not ReadAloud.last_text.contains("◎") and not ReadAloud.last_text.contains("\n"), "Decorative glyphs must be stripped before TTS")

	var ok_en: bool = ReadAloud.speak("Find the red lantern beside the river bridge.")
	_check(ok_en and ReadAloud.speak_count == 2 and ReadAloud.last_lang == "en-US", "English-only prompt must detect en-US")

	ReadAloud.set_enabled(false)
	var muted: bool = ReadAloud.speak("不应该发声")
	_check(not muted and ReadAloud.speak_count == 2, "Disabled read_aloud must strictly suppress speech")
	ReadAloud.set_enabled(true)

	# ========== 2. 3D 四季天气粒子氛围与 reduced_motion 保护 ==========
	var land = Land.new()
	root.add_child(land)
	land.build(b)
	var wa = land.weather_atmosphere_3d
	_check(wa != null and wa.mm_inst != null, "Land must mount WeatherAtmosphere3D")
	_check(not wa.mm_inst.visible, "Default sunny weather must keep particle mesh hidden for baseline parity")

	for wk in ["mist", "rain", "fireflies", "petals", "starlight"]:
		wa.set_weather(wk, false)
		_check(wa.mm_inst.visible and wa.current_weather == wk, "Weather %s must activate particles" % wk)
		wa.tick(Vector3.ZERO, 0.05, false)
	# 开启减少动效时立即隐藏动态粒子
	wa.set_weather("fireflies", true)
	_check(not wa.mm_inst.visible, "reduced_motion=true must disable drifting weather particles")
	land.queue_free()
	await process_frame
	await process_frame

	# ========== 3. .sbwsave.json 备份导入校验与 iPad PWA 状态 ==========
	b.profile().living_world.calendar.weather_replay = "petals"
	b.profile().accessibility.read_aloud = false
	var bak: String = b.export_backup_json()
	var b2 = Book.new()
	b2.save_path = "user://test-p3d-import.json"
	var imp_ok: Dictionary = Pwa.import_from_json_string(b2, bak)
	_check(bool(imp_ok.ok), "Valid .sbwsave.json import must pass")
	_check(str(b2.profile().living_world.calendar.weather_replay) == "petals", "Imported backup preserves weather_replay")
	_check(not bool(b2.accessibility().read_aloud), "Imported backup preserves read_aloud preference")

	var tampered: String = bak.replace("petals", "rain")
	var imp_bad: Dictionary = Pwa.import_from_json_string(b2, tampered)
	_check(not bool(imp_bad.ok) and str(imp_bad.get("error", "")) == "checksum_mismatch", "Tampered backup must fail SHA-256")
	_check(str(b2.profile().living_world.calendar.weather_replay) == "petals", "Failed import must leave existing save untouched")

	var pwa_info: Dictionary = Pwa.detect_web_pwa_status()
	_check(str(pwa_info.status_label) != "" and Pwa.get_ipad_install_steps().size() == 3, "PWA guide must provide 3 clear steps")

	# ========== 4. PwaComfortLayer UI 与零泄漏 ==========
	var ui = ComfortScene.instantiate()
	root.add_child(ui)
	ui.open_panel(b2)
	await process_frame
	_check_sep16(ui)
	ui.close_panel()
	ui.queue_free()
	await process_frame
	await process_frame

	var orphans_after: int = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphans_after == orphans_before, "Orphan node leak detected: %d -> %d" % [orphans_before, orphans_after])

	print("PASS p3d_tts_weather_pwa: ReadAloud(zh/en/strip/mute), Weather3D(6 modes+reduced_motion), PwaSave(import+SHA256+guide), orphans=%d->%d" % [orphans_before, orphans_after])
	quit(0)

func _check_sep16(node: Node):
	if node is BoxContainer and node.has_theme_constant_override("separation"):
		_check(node.get_theme_constant("separation") >= 16, "Contract 25 separation >= 16 on %s" % node.name)
	if node is GridContainer:
		if node.has_theme_constant_override("h_separation"):
			_check(node.get_theme_constant("h_separation") >= 16, "Contract 25 h_separation >= 16")
		if node.has_theme_constant_override("v_separation"):
			_check(node.get_theme_constant("v_separation") >= 16, "Contract 25 v_separation >= 16")
	for ch in node.get_children():
		_check_sep16(ch)
