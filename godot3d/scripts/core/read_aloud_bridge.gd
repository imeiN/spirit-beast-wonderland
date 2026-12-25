extends RefCounted
class_name ReadAloudBridge
# 第三阶段方向 D：儿童语音点读朗读桥接（Web Speech API + Godot 原生 TTS + 无头遥测）。
# 特性：
# 1. 严格遵循 book.accessibility().read_aloud 开关；关闭时立刻停止播报且绝不发声。
# 2. 自动剥离 UI 装饰符号（★ ◎ ◆ ■ □ ▲ ▶ ✓ 等），只朗读自然语句。
# 3. Web 端通过 window.speechSynthesis 自动取消上一句防堆叠，匹配儿童温和语速（rate=0.94）。
# 4. 无头测试模式下记录完整遥测（speak_count / last_text / last_lang），零音频设备依赖。

static var enabled: bool = true
static var speak_count: int = 0
static var last_text: String = ""
static var last_lang: String = "zh-CN"

const STRIP_CHARS := ["★", "◎", "◆", "■", "□", "▲", "▶", "✓", "○", "◔", "◑", "◕", "⌂", "｜", "•", "·"]

static func set_enabled(on: bool):
	enabled = on
	if not enabled:
		stop()

static func sync_from_book(book):
	if book == null:
		return
	set_enabled(bool(book.accessibility().get("read_aloud", true)))

static func sanitize_text(raw: String) -> String:
	var txt: String = raw
	for ch in STRIP_CHARS:
		txt = txt.replace(ch, " ")
	txt = txt.replace("\n", "，").strip_edges()
	while txt.contains("  "):
		txt = txt.replace("  ", " ")
	if txt.length() > 220:
		txt = txt.substr(0, 220)
	return txt

static func detect_lang(clean_text: String) -> String:
	var cjk: int = 0
	var latin: int = 0
	for i in clean_text.length():
		var code: int = clean_text.unicode_at(i)
		if code >= 0x4E00 and code <= 0x9FFF:
			cjk += 1
		elif (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
			latin += 1
	if cjk == 0 and latin >= 4:
		return "en-US"
	return "zh-CN"

static func speak(raw_text: String, force_lang: String = "") -> bool:
	if not enabled:
		return false
	var clean: String = sanitize_text(raw_text)
	if clean == "":
		return false
	var lang: String = force_lang if force_lang != "" else detect_lang(clean)
	speak_count += 1
	last_text = clean
	last_lang = lang

	if OS.has_feature("web"):
		var b64: String = Marshalls.utf8_to_base64(clean)
		var js_lang: String = JSON.stringify(lang)
		var js := """
		(function(){
			try {
				if (!('speechSynthesis' in window)) return;
				var bin = atob('%s');
				var bytes = new Uint8Array(bin.length);
				for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
				var text = new TextDecoder('utf-8').decode(bytes);
				window.speechSynthesis.cancel();
				var u = new SpeechSynthesisUtterance(text);
				u.lang = %s;
				u.rate = 0.94;
				u.pitch = 1.04;
				window.speechSynthesis.speak(u);
			} catch (e) {}
		})();
		""" % [b64, js_lang]
		JavaScriptBridge.eval(js, true)
		return true

	if DisplayServer.get_name() != "headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language(lang.substr(0, 2))
		if not voices.is_empty():
			DisplayServer.tts_stop()
			DisplayServer.tts_speak(clean, voices[0], 55, 1.04, 0.94)
	return true

static func stop():
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { if ('speechSynthesis' in window) window.speechSynthesis.cancel(); } catch(e) {}", true)
	elif DisplayServer.get_name() != "headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()

static func reset_telemetry():
	speak_count = 0
	last_text = ""
	last_lang = "zh-CN"
