extends Node
## Gentle Music-Box & Kalimba Audio + Clean Natural Voice Helper (Zero Harsh Beeps, Zero Emoji Reading!)

var sound_enabled: bool = true
var voice_enabled: bool = true
var _zh_voice_id: String = ""
var _players: Array[AudioStreamPlayer] = []
const MIX_RATE := 22050

func _ready() -> void:
	for i in range(5):
		var p := AudioStreamPlayer.new()
		p.volume_db = -13.5
		add_child(p)
		_players.append(p)
	_detect_chinese_voice()

func _detect_chinese_voice() -> void:
	var voices := DisplayServer.tts_get_voices_for_language("zh")
	if voices.size() > 0:
		_zh_voice_id = voices[0]
		return
	for v in DisplayServer.tts_get_voices():
		var lang := String(v.get("language", "")).to_lower()
		if lang.begins_with("zh") or lang.contains("cn") or lang.contains("hans"):
			_zh_voice_id = String(v.get("id", ""))
			return

## Strip brackets, symbols & emojis so TTS reads only warm, natural Chinese words
func _clean_for_tts(raw: String) -> String:
	var out := raw
	for sym in ["【", "】", "「", "」", "（", "）", "(", ")", "·", "｜", "|", "→", "▶", "✕", "✓", "✅",
		"①", "②", "③", "④", "🎯", "💡", "🌅", "🌉", "🚂", "⚡", "🔥", "🌊", "🐾", "🌰", "📖", "🏡",
		"✨", "🎉", "⚠️", "🔮", "🆘", "🧭", "🛠️", "💬", "🔊", "🔄", "🏳️", "🌟", "🎩", "🪑", "🏅"]:
		out = out.replace(sym, "")
	return out.strip_edges()

func speak(text: String, interrupt: bool = true) -> void:
	if not voice_enabled:
		return
	var cleaned := _clean_for_tts(text)
	if cleaned.is_empty():
		return
	if interrupt:
		DisplayServer.tts_stop()
	if not _zh_voice_id.is_empty():
		DisplayServer.tts_speak(cleaned, _zh_voice_id, 72, 1.0, 0.96)

func stop_speech() -> void:
	DisplayServer.tts_stop()

func _get_free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	return _players[0]

func _play_kalimba(notes: Array, vol: float = 0.22) -> void:
	if not sound_enabled:
		return
	var total_sec := 0.0
	for n in notes:
		total_sec += float(n[1])
	var total_frames := maxi(64, int(total_sec * MIX_RATE))
	var data := PackedByteArray()
	data.resize(total_frames * 2)

	var cursor := 0
	var phase := 0.0
	for n in notes:
		var freq := float(n[0])
		var dur := float(n[1])
		var frames := maxi(1, int(dur * MIX_RATE))
		for i in range(frames):
			if cursor >= total_frames:
				break
			var t := float(i) / float(frames)
			# Soft rounded attack + silky music-box exponential decay (zero click/buzz)
			var attack := sin(minf(1.0, t * 10.0) * PI * 0.5)
			var decay := pow(1.0 - t, 1.9)
			var sample := 0.0
			if freq > 10.0:
				phase += TAU * freq / float(MIX_RATE)
				sample = sin(phase) * 0.88 + sin(phase * 2.0) * 0.12
			var val := clampi(int(sample * attack * decay * vol * 32767.0), -32767, 32767)
			data[cursor * 2] = val & 0xFF
			data[cursor * 2 + 1] = (val >> 8) & 0xFF
			cursor += 1

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data

	var player := _get_free_player()
	player.stream = wav
	player.play()

func play_ui_click() -> void:
	_play_kalimba([[587.33, 0.09]], 0.16)

func play_step() -> void:
	# Intentionally silent — walking in a calm storybook meadow produces zero repetitive beeps!
	pass

func play_chime(idx: int = 0) -> void:
	var pentatonic := [523.25, 587.33, 659.25, 783.99, 880.0]
	var f: float = pentatonic[posmod(idx, pentatonic.size())]
	_play_kalimba([[f, 0.24]], 0.22)

func play_error_gentle() -> void:
	_play_kalimba([[392.0, 0.14], [349.23, 0.18]], 0.18)

func play_magic_cast() -> void:
	_play_kalimba([[523.25, 0.09], [659.25, 0.09], [783.99, 0.11], [1046.5, 0.28]], 0.24)

func play_world_unlock() -> void:
	_play_kalimba([[523.25, 0.12], [659.25, 0.12], [783.99, 0.14], [1046.5, 0.34]], 0.25)

func play_capture_fanfare() -> void:
	_play_kalimba([[523.25, 0.11], [659.25, 0.11], [783.99, 0.11], [1046.5, 0.36]], 0.26)
