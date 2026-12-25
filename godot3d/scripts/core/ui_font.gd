extends RefCounted
class_name UiFont
# 统一中文字体与几何符号回退链（零额外 .pck 字体增量）：
# 主字形复用精简 reader.ttf，缺失汉字与无障碍几何符号（▲◆✖◇●☑⛵）自动回退至系统 CJK / 符号字体，彻底杜绝豆腐块（□）。

const BASE_FONT := preload("res://data/reader.ttf")
const PART2_FONT := preload("res://data/reader_part2.ttf")
const SYM_FONT := preload("res://data/reader_sym.ttf")

static var _cached: FontVariation = null

static func get_font() -> FontVariation:
	if _cached != null:
		return _cached
	var fv := FontVariation.new()
	fv.base_font = BASE_FONT
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Noto Sans CJK SC", "Microsoft YaHei", "sans-serif"])
	fv.fallbacks = [PART2_FONT, SYM_FONT, sys_font]
	_cached = fv
	return _cached

static func clear_cache() -> void:
	_cached = null
