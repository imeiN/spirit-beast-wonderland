extends Node3D
class_name WeatherAtmosphere3D
# 第三阶段方向 D：轻量单 DrawCall 3D 四季天气粒子氛围（MultiMeshInstance3D，零阴影、零额外光照）。
# 特性：
# - 默认晴朗（sunny）完全隐藏（visible = false），确保原生 trees.gd / sunlight.gd 像素基线 100% 一致。
# - 支持 mist（晨雾）/ rain（细雨）/ fireflies（夏萤）/ petals（花瓣风）/ starlight（星潮夜光）。
# - 严格响应 accessibility.reduced_motion：开启减少动效时立即静止或隐藏动态粒子。
# - 挂于 land 下，进入室内 3D 秘境时自动随 land 隐藏，零泄漏。

const PARTICLE_COUNT: int = 36

const WEATHER_SPECS := {
	"sunny": {"name": "晴朗微风（默认）", "active": false, "color": Color("fff9e6"), "scale": Vector3(0.08, 0.08, 0.08), "vel": Vector3(0, 0, 0)},
	"mist": {"name": "清晨薄雾", "active": true, "color": Color("e8f4f8"), "scale": Vector3(0.55, 0.22, 0.55), "vel": Vector3(0.45, 0.05, 0.25)},
	"rain": {"name": "海风细雨", "active": true, "color": Color("9ad4f5"), "scale": Vector3(0.04, 0.52, 0.04), "vel": Vector3(0.35, -7.2, 0.2)},
	"fireflies": {"name": "夏夜流萤", "active": true, "color": Color("ffe27a"), "scale": Vector3(0.14, 0.14, 0.14), "vel": Vector3(0.28, 0.18, -0.22)},
	"petals": {"name": "花瓣顺风", "active": true, "color": Color("ffb7c5"), "scale": Vector3(0.18, 0.06, 0.14), "vel": Vector3(1.15, -0.85, 0.48)},
	"starlight": {"name": "星潮夜光", "active": true, "color": Color("8cf0e4"), "scale": Vector3(0.12, 0.22, 0.12), "vel": Vector3(0.12, 0.55, 0.1)}
}

var current_weather: String = "sunny"
var reduced_motion: bool = false
var mm_inst: MultiMeshInstance3D = null
var mm: MultiMesh = null
var mat: StandardMaterial3D = null
var offsets: Array = [] # Array[Vector3]
var phases: Array = []  # Array[float]
var elapsed: float = 0.0

func _ready():
	_build_mesh()

func _build_mesh():
	if mm_inst != null:
		return
	var box := BoxMesh.new()
	mat = StandardMaterial3D.new()
	mat.albedo_color = Color("fff9e6")
	mat.emission_enabled = true
	mat.emission = Color("fff9e6")
	mat.emission_energy_multiplier = 0.75
	mat.roughness = 0.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material = mat

	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = PARTICLE_COUNT

	mm_inst = MultiMeshInstance3D.new()
	mm_inst.name = "WeatherMultiMesh"
	mm_inst.multimesh = mm
	mm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm_inst.visible = false
	add_child(mm_inst)

	var rng := RandomNumberGenerator.new()
	rng.seed = 202612
	offsets.clear()
	phases.clear()
	for i in PARTICLE_COUNT:
		# 环形分布在主角外围 2.5m..13m，绝不遮挡近景主角面部
		var ang: float = rng.randf_range(0.0, TAU)
		var rad: float = rng.randf_range(2.6, 13.0)
		var y: float = rng.randf_range(0.8, 7.5)
		offsets.append(Vector3(cos(ang) * rad, y, sin(ang) * rad))
		phases.append(rng.randf_range(0.0, TAU))

func set_weather(weather_key: String, is_reduced_motion: bool = false):
	if mm_inst == null:
		_build_mesh()
	var wkey: String = weather_key if WEATHER_SPECS.has(weather_key) else "sunny"
	current_weather = wkey
	reduced_motion = is_reduced_motion
	var spec: Dictionary = WEATHER_SPECS[wkey]
	var active: bool = bool(spec.active) and not reduced_motion
	mm_inst.visible = active
	var col: Color = spec.color
	col.a = 0.45 if wkey == "mist" else (0.72 if wkey == "rain" else 0.88)
	mat.albedo_color = col
	mat.emission = spec.color

func sync_from_book(book):
	if book == null:
		return
	var w: String = str(book.profile().get("living_world", {}).get("calendar", {}).get("weather_replay", "sunny"))
	var rm: bool = bool(book.accessibility().get("reduced_motion", false))
	set_weather(w, rm)

func tick(center_pos: Vector3, dt: float, is_reduced_motion: bool = false):
	if mm_inst == null:
		return
	if is_reduced_motion != reduced_motion:
		set_weather(current_weather, is_reduced_motion)
	if not mm_inst.visible:
		return
	elapsed += dt
	var spec: Dictionary = WEATHER_SPECS[current_weather]
	var vel: Vector3 = spec.vel
	var sc: Vector3 = spec.scale

	for i in PARTICLE_COUNT:
		var o: Vector3 = offsets[i]
		var ph: float = float(phases[i])
		o += vel * dt
		if current_weather in ["fireflies", "petals", "mist"]:
			o.x += sin(elapsed * 1.4 + ph) * 0.32 * dt
			o.z += cos(elapsed * 1.2 + ph) * 0.28 * dt
		if o.y < 0.4:
			o.y = 7.6
		elif o.y > 7.8:
			o.y = 0.7
		if o.x > 13.5: o.x = -13.0
		elif o.x < -13.5: o.x = 13.0
		if o.z > 13.5: o.z = -13.0
		elif o.z < -13.5: o.z = 13.0
		offsets[i] = o
		var world_p: Vector3 = center_pos + o
		var rot_y: float = 0.0 if current_weather == "rain" else (elapsed * 1.1 + ph)
		var basis := Basis(Vector3.UP, rot_y).scaled(sc)
		mm.set_instance_transform(i, Transform3D(basis, world_p))
