extends Node2D
var tex: Texture2D
func _draw() -> void:
	if tex:
		draw_texture_rect(tex, Rect2(0, 0, 235, 325), false)
