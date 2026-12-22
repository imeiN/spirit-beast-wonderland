extends Node
## Warm Low-Saturation Children's Picture-Book UI Theme (Ghibli / Khan Academy Kids Soft Ivory & Sage)

const CREAM_PANEL := Color(0.985, 0.969, 0.937, 0.95) # #FBF7EF
const CREAM_CARD := Color(0.965, 0.942, 0.898, 0.96)  # #F6F0E5
const SAND_BORDER := Color("#D8CCB8")
const SAGE_GREEN := Color("#4E8B6E")
const SAGE_DARK := Color("#3B6E56")
const OAT_BTN := Color("#EFE8DA")
const OAT_BORDER := Color("#D2C5AF")
const WARM_AMBER := Color("#D99B4E")
const INK_DARK := Color("#3A352F")
const INK_MUTED := Color("#7A7065")

var cn_font: SystemFont
var bold_font: SystemFont

func _ready() -> void:
	cn_font = SystemFont.new()
	cn_font.font_names = PackedStringArray([
		"PingFang SC",
		"Hiragino Sans GB",
		"Heiti SC",
		"STHeiti",
		"Microsoft YaHei",
		"Noto Sans CJK SC",
		"Arial Unicode MS"
	])
	cn_font.font_weight = 500
	cn_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	cn_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO

	bold_font = SystemFont.new()
	bold_font.font_names = cn_font.font_names
	bold_font.font_weight = 700
	bold_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	var def_theme := ThemeDB.get_default_theme()
	if def_theme:
		def_theme.default_font = cn_font
		def_theme.default_font_size = 18

func make_panel_style(
	bg: Color = CREAM_PANEL,
	border: Color = SAND_BORDER,
	radius: int = 22,
	border_w: int = 2,
	shadow_size: int = 8
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(maxi(1, mini(border_w, 2)))
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 13
	sb.content_margin_bottom = 13
	if shadow_size > 0:
		sb.shadow_color = Color(0.18, 0.14, 0.10, 0.11)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 4)
	return sb

func style_button(
	btn: Button,
	bg: Color = SAGE_GREEN,
	border: Color = SAGE_DARK,
	text_col: Color = Color.WHITE,
	font_size: int = 17,
	radius: int = 18
) -> void:
	btn.add_theme_font_override("font", bold_font)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)

	var normal := make_panel_style(bg, border, radius, 2, 4)
	var hover := make_panel_style(bg.lightened(0.06), border, radius, 2, 5)
	var pressed := make_panel_style(bg.darkened(0.07), border, radius, 2, 1)
	var disabled := make_panel_style(Color(0.85, 0.82, 0.77, 0.7), SAND_BORDER, radius, 1, 0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func style_quiet_button(btn: Button, font_size: int = 16) -> void:
	style_button(btn, OAT_BTN, OAT_BORDER, INK_DARK, font_size, 18)

func style_label(lbl: Label, size: int = 18, col: Color = INK_DARK, is_bold: bool = true) -> void:
	lbl.add_theme_font_override("font", bold_font if is_bold else cn_font)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
