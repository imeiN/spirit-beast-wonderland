class_name HeroPreviewWidget
extends Control
## Animated 60FPS Chibi Animal Hero + Companion Spirit Showcase Widget (with Playful Greeting & Action Preview!)

var hero_id: String = "fox"
var spirit_id: String = "firefly"
var hat_id: String = "none"
var preview_scale: float = 1.85
var anim_state: String = "idle" # "idle" | "walk" | "talk" | "happy" | "showcase"
var _t: float = 0.0
var _cheer_timer: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(180, 170)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func trigger_cheer(duration: float = 1.35) -> void:
	_cheer_timer = duration

func _process(delta: float) -> void:
	_t += delta
	if _cheer_timer > 0.0:
		_cheer_timer = maxf(0.0, _cheer_timer - delta)
	queue_redraw()

func _resolve_state() -> String:
	if _cheer_timer > 0.0:
		return "happy"
	if anim_state == "showcase":
		# Selected hero cycles joyfully: wave/talk -> playful trot -> happy cheer -> calm idle
		var cyc := fmod(_t, 7.2)
		if cyc < 1.8:
			return "talk"
		elif cyc < 3.8:
			return "walk"
		elif cyc < 5.1:
			return "happy"
		return "idle"
	return anim_state

func _draw() -> void:
	var center := size * 0.5 + Vector2(0, 18)
	var st := _resolve_state()
	ArtDraw.draw_ellipse_filled(self, center + Vector2(0, 34), 64, 18, Color(0.98, 0.90, 0.65, 0.45))
	ArtDraw.draw_hero(self, center, hero_id, _t, preview_scale, st == "walk", 1.0, hat_id, st)
	if not spirit_id.is_empty():
		ArtDraw.draw_spirit_pet(self, center + Vector2(54, -26), spirit_id, _t, 1.15, 1.0, st == "happy")
