extends RefCounted
class_name SfxSynth
# 零外部音频包体增量的纯程序化五声/拟音合成器（契约 24 首包 <= 8 MB 约束）。
# 运行期按需合成 16-bit PCM AudioStreamWAV 并做内存缓存；无头测试跳过音频设备播放但保留遥测与波形可测性。

const MIX_RATE: int = 11025
const ALL_CUES := [
	"click",
	"valve",
	"chime_ok",
	"chime_hint",
	"beat_step",
	"boss_break",
	"beacon_ignite",
	"paper_boat",
	"bookmark"
]

static var enabled: bool = true
static var last_cue: String = ""
static var play_count: int = 0
static var _cache: Dictionary = {}
static var _player: AudioStreamPlayer = null

static func bind_host(host: Node) -> void:
	if host == null:
		return
	if _player != null and is_instance_valid(_player):
		return
	var existing = host.get_node_or_null("V2SfxPlayer")
	if existing is AudioStreamPlayer:
		_player = existing
		return
	var p := AudioStreamPlayer.new()
	p.name = "V2SfxPlayer"
	p.volume_db = -13.5
	host.add_child(p)
	_player = p

static func set_enabled(on: bool) -> void:
	enabled = on
	if not enabled and _player != null and is_instance_valid(_player):
		_player.stop()

static func reset_stats() -> void:
	last_cue = ""
	play_count = 0

static func clear_cache() -> void:
	_cache.clear()

static func play(cue_name: String, pitch_step: int = 0) -> void:
	if not enabled:
		return
	last_cue = cue_name
	play_count += 1
	if DisplayServer.get_name() == "headless":
		return
	if _player == null or not is_instance_valid(_player):
		return
	var wav: AudioStreamWAV = build_cue_wav(cue_name, pitch_step)
	_player.stream = wav
	_player.play()

static func build_cue_wav(cue_name: String, pitch_step: int = 0) -> AudioStreamWAV:
	var key: String = "%s_%d" % [cue_name, clampi(pitch_step, -6, 12)]
	if _cache.has(key):
		return _cache[key]

	var duration: float = 0.14
	match cue_name:
		"click":
			duration = 0.075
		"valve":
			duration = 0.16
		"chime_ok":
			duration = 0.34
		"chime_hint":
			duration = 0.22
		"beat_step":
			duration = 0.09
		"boss_break":
			duration = 0.42
		"beacon_ignite":
			duration = 0.56
		"paper_boat":
			duration = 0.24
		"bookmark":
			duration = 0.18
		_:
			duration = 0.12

	var frames: int = maxi(256, int(round(duration * float(MIX_RATE))))
	var data := PackedByteArray()
	data.resize(frames * 2)

	var pitch_mul: float = pow(2.0, float(clampi(pitch_step, -6, 12)) / 12.0)
	var phase_a: float = 0.0
	var phase_b: float = 0.0
	var phase_c: float = 0.0

	for i in frames:
		var t: float = float(i) / float(MIX_RATE)
		var u: float = float(i) / float(frames)
		var sample_val: float = 0.0

		match cue_name:
			"click":
				var hz: float = 540.0 * pitch_mul
				phase_a += TAU * hz / float(MIX_RATE)
				var env: float = minf(1.0, u * 35.0) * exp(-u * 6.5)
				sample_val = (sin(phase_a) + 0.22 * sin(phase_a * 2.0)) * env * 0.55
			"valve":
				var hz_v: float = (340.0 + 180.0 * u) * pitch_mul
				phase_a += TAU * hz_v / float(MIX_RATE)
				phase_b += TAU * (hz_v * 1.5) / float(MIX_RATE)
				var env_v: float = minf(1.0, u * 24.0) * pow(1.0 - u, 1.6)
				sample_val = (0.75 * sin(phase_a) + 0.25 * sin(phase_b)) * env_v * 0.68
			"chime_ok":
				var note_hz: float = 523.25 if u < 0.33 else (659.25 if u < 0.66 else 783.99)
				var local_u: float = fmod(u * 3.0, 1.0)
				phase_a += TAU * note_hz / float(MIX_RATE)
				phase_b += TAU * (note_hz * 2.0) / float(MIX_RATE)
				var env_ok: float = minf(1.0, local_u * 26.0) * exp(-local_u * 2.6) * (1.0 - u * 0.25)
				sample_val = (0.8 * sin(phase_a) + 0.2 * sin(phase_b)) * env_ok * 0.72
			"chime_hint":
				var hz_h: float = 587.33 if u < 0.48 else 440.0
				var lu: float = (u / 0.48) if u < 0.48 else ((u - 0.48) / 0.52)
				phase_a += TAU * hz_h / float(MIX_RATE)
				var env_h: float = minf(1.0, lu * 20.0) * pow(1.0 - lu, 1.5)
				sample_val = sin(phase_a) * env_h * 0.55
			"beat_step":
				var hz_b: float = 392.0 * pitch_mul
				phase_a += TAU * hz_b / float(MIX_RATE)
				var env_b: float = minf(1.0, u * 40.0) * exp(-u * 7.0)
				sample_val = (sin(phase_a) + 0.18 * sin(phase_a * 2.75)) * env_b * 0.58
			"boss_break":
				var base_hz: float = 440.0 * pitch_mul
				phase_a += TAU * base_hz / float(MIX_RATE)
				phase_b += TAU * (base_hz * 1.498) / float(MIX_RATE)
				phase_c += TAU * (base_hz * 2.0) / float(MIX_RATE)
				var env_br: float = minf(1.0, u * 30.0) * exp(-u * 3.4)
				sample_val = (0.55 * sin(phase_a) + 0.28 * sin(phase_b) + 0.17 * sin(phase_c)) * env_br * 0.8
			"beacon_ignite":
				var arp := [261.63, 392.0, 523.25, 659.25, 783.99]
				var idx: int = clampi(int(u * 5.0), 0, 4)
				var f1: float = float(arp[idx])
				var f2: float = 523.25
				var f3: float = 783.99
				phase_a += TAU * f1 / float(MIX_RATE)
				phase_b += TAU * f2 / float(MIX_RATE)
				phase_c += TAU * f3 / float(MIX_RATE)
				var env_ig: float = minf(1.0, u * 18.0) * pow(1.0 - u, 1.15)
				sample_val = (0.5 * sin(phase_a) + 0.3 * sin(phase_b) + 0.2 * sin(phase_c)) * env_ig * 0.82
			"paper_boat":
				var hz_pb: float = 330.0 + 180.0 * sin(u * PI)
				phase_a += TAU * hz_pb / float(MIX_RATE)
				var env_pb: float = sin(u * PI) * 0.45
				sample_val = sin(phase_a) * env_pb
			"bookmark":
				var hz_bm: float = 587.33 if u < 0.45 else 880.0
				var lu_bm: float = (u / 0.45) if u < 0.45 else ((u - 0.45) / 0.55)
				phase_a += TAU * hz_bm / float(MIX_RATE)
				var env_bm: float = minf(1.0, lu_bm * 28.0) * exp(-lu_bm * 3.5)
				sample_val = sin(phase_a) * env_bm * 0.62
			_:
				phase_a += TAU * 440.0 / float(MIX_RATE)
				sample_val = sin(phase_a) * (1.0 - u) * 0.5

		var pcm: int = clampi(int(round(sample_val * 26000.0)), -32767, 32767)
		data.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.mix_rate = MIX_RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	wav.data = data
	_cache[key] = wav
	return wav
