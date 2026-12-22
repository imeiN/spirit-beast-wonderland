extends ColorRect
class_name PaperBoatTransition
# 契约 24：温和纸船淡切转场（支持 accessibility.reduced_motion 无动效瞬切，总时长 <= 0.35s 远低于 1.2s 红线）。

const UiFontScript = preload("res://scripts/core/ui_font.gd")
const SfxScript = preload("res://scripts/core/sfx_synth.gd")

var caption_lbl: Label
var reduced_motion: bool = false
var active_tween: Tween = null

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("0e2d3900")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	caption_lbl = Label.new()
	caption_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	caption_lbl.offset_left = -260
	caption_lbl.offset_right = 260
	caption_lbl.offset_top = -36
	caption_lbl.offset_bottom = 36
	caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_lbl.add_theme_font_override("font", UiFontScript.get_font())
	caption_lbl.add_theme_font_size_override("font_size", 24)
	caption_lbl.add_theme_color_override("font_color", Color("ffce68"))
	caption_lbl.text = "◇ 纸船正在驶向新海域……"
	add_child(caption_lbl)

func play_transition(label_text: String, on_midpoint: Callable, is_reduced_motion: bool = false):
	reduced_motion = is_reduced_motion
	SfxScript.play("paper_boat")
	caption_lbl.text = "◇ " + label_text
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()
	if reduced_motion or DisplayServer.get_name() == "headless":
		# 减少动效模式或无头模式直接执行回调，零延时零眩晕
		on_midpoint.call()
		visible = false
		return
	visible = true
	color = Color("0e2d3900")
	active_tween = create_tween()
	active_tween.tween_property(self, "color", Color("0e2d39e8"), 0.14)
	active_tween.tween_callback(on_midpoint)
	active_tween.tween_property(self, "color", Color("0e2d3900"), 0.18)
	active_tween.tween_callback(func(): visible = false)
