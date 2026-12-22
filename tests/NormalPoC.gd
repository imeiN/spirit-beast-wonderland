extends Node2D
## Isolated PoC: pure fragment-space normal-mapped directional lighting via a
## canvas_item shader (no Light2D). Left = plain node, right = shader-material node.

var _plain: Texture2D

func _ready() -> void:
	_plain = load("res://assets/art/spr_hero_fox.png") as Texture2D
	var nimg := Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/normals/spr_hero_fox_normal.png"))
	var ntex := ImageTexture.create_from_image(nimg)
	var sh := load("res://tests/normal_lit.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("normal_tex", ntex)
	mat.set_shader_parameter("light_dir", Vector2(-0.55, -0.83))
	mat.set_shader_parameter("strength", 2.4)
	mat.set_shader_parameter("ambient", 0.32)

	var LitScript := preload("res://tests/LitSprite.gd")
	var lit := Node2D.new()
	lit.set_script(LitScript)
	lit.set("tex", _plain)
	lit.material = mat
	lit.position = Vector2(500, 150)
	add_child(lit)

	await get_tree().process_frame
	await get_tree().process_frame
	var shot := get_viewport().get_texture().get_image()
	shot.save_png("user://normal_poc.png")
	print("[POC] saved viewport")
	get_tree().quit()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 900, 600), Color("#b9c4ad"))
	draw_texture_rect(_plain, Rect2(150, 150, 235, 325), false)
