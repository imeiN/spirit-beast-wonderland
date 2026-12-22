class_name ArtDraw
extends RefCounted
## Hand-Painted Watercolor Storybook Multi-Frame Sprite & Expressive Animation Renderer
## Supports:
##   - Multi-frame sprite cycles (idle / walk1 / walk2 / talk / happy)
##   - Pivot-safe tilt, squash-and-stretch, and elastic bounce via textured draw_polygon (preserves parent canvas scale!)
##   - Living idle quirks, hat tracking, speech/music/sparkle accents

static var _tex_cache: Dictionary = {}

static func get_tex(key: String) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var res_path := "res://assets/art/%s.png" % key
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_tex_cache[key] = tex
			return tex
	if ResourceLoader.exists(res_path):
		var loaded := load(res_path) as Texture2D
		if loaded:
			_tex_cache[key] = loaded
			return loaded
	_tex_cache[key] = null
	return null

## Baked normal-lit variant of a sprite (assets/art/lit/<key>_lit.png).
## Falls back to the plain texture when no baked version exists. Uses a namespaced
## cache key so lit and plain textures never collide.
static func get_lit_tex(key: String) -> Texture2D:
	var cached_key := "lit:" + key
	if _tex_cache.has(cached_key):
		return _tex_cache[cached_key]
	var res_path := "res://assets/art/lit/%s_lit.png" % key
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_tex_cache[cached_key] = tex
			return tex
	var plain := get_tex(key)
	_tex_cache[cached_key] = plain
	return plain

static func draw_ellipse_filled(ci: CanvasItem, center: Vector2, rx: float, ry: float, col: Color, segments: int = 24) -> void:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, col)

## Pop-up storybook pedestal: a thick watercolor disc that a standee rises from.
## Used instead of a flat ground shadow when depth > 0 (main world / arena / home).
static func draw_popup_base(ci: CanvasItem, foot: Vector2, rx: float, ry: float, depth: float = 10.0) -> void:
	var dz := depth * 0.55
	draw_ellipse_filled(ci, foot + Vector2(depth * 0.5, dz + 2.0), rx * 1.14, ry * 0.92, Color(0.16, 0.14, 0.10, 0.15), 28)
	draw_ellipse_filled(ci, foot + Vector2(0, dz), rx, ry, Color(0.42, 0.34, 0.24, 0.90), 28)
	draw_ellipse_filled(ci, foot, rx * 0.97, ry * 0.82, Color(0.85, 0.79, 0.63, 0.95), 28)
	ci.draw_arc(foot, rx * 0.84, PI * 1.06, PI * 1.94, 18, Color(0.99, 0.95, 0.82, 0.66), 1.6)

## Pop-up storybook bush: a soft watercolor cluster that sits into the painted
## ground (translucent, broken edges) instead of an opaque "green pill".
static func draw_popup_bush(ci: CanvasItem, pos: Vector2, rx: float, ry: float, tint: Color) -> void:
	var shadow_c := Color(0.22, 0.26, 0.16, 0.10)
	var side_c := Color(tint.r * 0.78, tint.g * 0.80, tint.b * 0.72, 0.34)
	var body_c := Color(tint.r, tint.g, tint.b, 0.40)
	var light_c := Color(tint.lightened(0.10).r, tint.lightened(0.10).g, tint.lightened(0.10).b, 0.34)
	draw_ellipse_filled(ci, pos + Vector2(2, 6), rx * 1.02, ry * 0.72, shadow_c, 20)
	draw_ellipse_filled(ci, pos + Vector2(0, 5), rx * 0.96, ry * 0.86, side_c, 18)
	draw_ellipse_filled(ci, pos - Vector2(rx * 0.20, ry * 0.10), rx * 0.66, ry * 0.82, body_c, 18)
	draw_ellipse_filled(ci, pos + Vector2(rx * 0.34, 0.0), rx * 0.56, ry * 0.72, body_c, 18)
	draw_ellipse_filled(ci, pos + Vector2(-rx * 0.14, -ry * 0.32), rx * 0.40, ry * 0.46, light_c, 16)
	draw_ellipse_filled(ci, pos + Vector2(rx * 0.40, -ry * 0.24), rx * 0.26, ry * 0.36, light_c, 14)

## Pop-up storybook rock: faceted solid with a lit top plane and shaded side.
static func draw_popup_rock(ci: CanvasItem, pos: Vector2, w: float, h: float) -> void:
	var base := Color("#8E8577")
	var top := Color("#B6AC99")
	var side := Color("#6E665A")
	draw_ellipse_filled(ci, pos + Vector2(2, 4), w * 0.62, h * 0.24, Color(0.16, 0.14, 0.10, 0.14), 18)
	var face := PackedVector2Array([
		pos + Vector2(-w * 0.5, h * 0.28),
		pos + Vector2(w * 0.5, h * 0.28),
		pos + Vector2(w * 0.38, -h * 0.30),
		pos + Vector2(-w * 0.30, -h * 0.42)
	])
	ci.draw_colored_polygon(face, side)
	var cap := PackedVector2Array([
		pos + Vector2(-w * 0.30, -h * 0.42),
		pos + Vector2(w * 0.38, -h * 0.30),
		pos + Vector2(w * 0.16, -h * 0.62),
		pos + Vector2(-w * 0.16, -h * 0.58)
	])
	ci.draw_colored_polygon(cap, top)
	ci.draw_line(pos + Vector2(-w * 0.30, -h * 0.42), pos + Vector2(w * 0.16, -h * 0.58), base, 1.0)

static func draw_rounded_box(ci: CanvasItem, rect: Rect2, col: Color, border_col: Color = Color.TRANSPARENT, radius: float = 14.0, border_w: float = 2.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	if border_col.a > 0.01:
		sb.border_color = border_col
		sb.set_border_width_all(int(border_w))
	ci.draw_style_box(sb, rect)

## Draw a soft 4-point storybook star sparkle
static func draw_sparkle(ci: CanvasItem, center: Vector2, r: float, col: Color) -> void:
	var ir := r * 0.34
	var pts := PackedVector2Array([
		center + Vector2(0, -r),
		center + Vector2(ir, -ir),
		center + Vector2(r, 0),
		center + Vector2(ir, ir),
		center + Vector2(0, r),
		center + Vector2(-ir, ir),
		center + Vector2(-r, 0),
		center + Vector2(-ir, -ir)
	])
	ci.draw_colored_polygon(pts, col)

## Draw a tiny watercolor musical note (for singing Lark!)
static func draw_music_note(ci: CanvasItem, pos: Vector2, scale_f: float, col: Color) -> void:
	draw_ellipse_filled(ci, pos, 4.2 * scale_f, 3.0 * scale_f, col, 12)
	ci.draw_line(pos + Vector2(3.4 * scale_f, -1.0 * scale_f), pos + Vector2(3.4 * scale_f, -13.0 * scale_f), col, 2.0 * scale_f)
	ci.draw_line(pos + Vector2(3.4 * scale_f, -13.0 * scale_f), pos + Vector2(9.5 * scale_f, -10.0 * scale_f), col, 2.2 * scale_f)

## Pivot-safe rotated & squashed textured quad anchored at foot_pos!
## Uses draw_polygon with UVs so parent CanvasItem transforms (sx, sy) are NEVER overwritten.
## depth > 0 extrudes a paper-board side wall (pop-up book volume); shade > 0 applies a
## top-lit / bottom-shaded vertex gradient so the flat sprite reads as a rounded solid.
static func _draw_sprite_anchored(
	ci: CanvasItem,
	tex: Texture2D,
	foot_pos: Vector2,
	target_h: float,
	flip_h: bool = false,
	squash: Vector2 = Vector2.ONE,
	modulate_col: Color = Color.WHITE,
	tilt_rad: float = 0.0,
	depth: float = 0.0,
	shade: float = 0.0
) -> void:
	var ts := tex.get_size()
	if ts.y <= 1.0:
		return
	var ratio := ts.x / ts.y
	var h := target_h * squash.y
	var w := target_h * ratio * squash.x
	var sink := target_h * 0.16

	# Local corners relative to foot_pos pivot
	var tl := Vector2(-w * 0.5, -h + sink).rotated(tilt_rad) + foot_pos
	var tr := Vector2(w * 0.5, -h + sink).rotated(tilt_rad) + foot_pos
	var br := Vector2(w * 0.5, sink).rotated(tilt_rad) + foot_pos
	var bl := Vector2(-w * 0.5, sink).rotated(tilt_rad) + foot_pos

	# Pop-up board thickness: extrude down-right (light comes from upper-left).
	if depth > 0.5:
		var ex := Vector2(depth * 0.34, depth * 0.22)
		var side_col := Color(0.36, 0.29, 0.22, 0.72)
		var side_top := Color(0.48, 0.39, 0.29, 0.62)
		ci.draw_colored_polygon(PackedVector2Array([tr, br, br + ex, tr + ex]), side_col)
		ci.draw_colored_polygon(PackedVector2Array([bl, br, br + ex, bl + ex]), side_top)

	var pts := PackedVector2Array([tl, tr, br, bl])
	var cols := PackedColorArray([modulate_col, modulate_col, modulate_col, modulate_col])
	if shade > 0.001:
		var lift := clampf(shade, 0.0, 0.55)
		cols = PackedColorArray([
			modulate_col * Color(1.0 + lift * 0.55, 1.0 + lift * 0.55, 1.0 + lift * 0.5, 1.0),
			modulate_col * Color(1.0 + lift * 0.42, 1.0 + lift * 0.42, 1.0 + lift * 0.4, 1.0),
			modulate_col * Color(1.0 - lift * 0.5, 1.0 - lift * 0.5, 1.0 - lift * 0.42, 1.0),
			modulate_col * Color(1.0 - lift * 0.62, 1.0 - lift * 0.62, 1.0 - lift * 0.55, 1.0),
		])
	var u0 := 1.0 if flip_h else 0.0
	var u1 := 0.0 if flip_h else 1.0
	var uvs := PackedVector2Array([
		Vector2(u0, 0.0),
		Vector2(u1, 0.0),
		Vector2(u1, 1.0),
		Vector2(u0, 1.0)
	])
	ci.draw_polygon(pts, cols, uvs, tex)

## Draw Playable Watercolor Animal Hero ("fox" | "panda" | "bunny") with Full Multi-Frame Actions!
static func draw_hero(
	ci: CanvasItem,
	pos: Vector2,
	hero_id: String,
	time: float,
	scale_f: float = 1.0,
	walking: bool = false,
	facing_x: float = 1.0,
	hat_id: String = "none",
	anim_state: String = "",
	depth: float = 0.0,
	shade: float = 0.0,
	lit: bool = false
) -> void:
	var hid := hero_id if hero_id in ["fox", "panda", "bunny"] else "fox"
	var eff_shade := 0.0 if lit else shade
	var state := anim_state
	if state.is_empty():
		state = "walk" if walking else "idle"

	var base_key := "spr_hero_" + hid
	var frame_key := base_key
	var hop := 0.0
	var tilt := 0.0
	var squash := Vector2.ONE
	var shadow_scale := 1.0
	var draw_sparkles := false

	if state == "walk":
		var step_phase := time * 8.6
		var stride_wave := sin(step_phase)
		frame_key = base_key + ("_walk1" if stride_wave >= 0.0 else "_walk2")
		hop = -absf(stride_wave) * 8.5 * scale_f
		tilt = stride_wave * 0.068 + (0.045 if facing_x >= 0.0 else -0.045)
		var contact_sq := cos(step_phase * 2.0) * 0.042
		squash = Vector2(1.0 + contact_sq, 1.0 - contact_sq)
		shadow_scale = 1.0 - absf(stride_wave) * 0.16
	elif state == "talk":
		var speech_rhythm := sin(time * 9.5) + sin(time * 4.1) * 0.45
		var mouth_open := speech_rhythm > -0.15
		frame_key = (base_key + "_talk") if mouth_open else base_key
		hop = -maxf(0.0, sin(time * 5.2)) * 3.8 * scale_f
		tilt = sin(time * 4.8) * 0.05 * (1.0 if facing_x >= 0.0 else -1.0)
		var talk_sq := 0.03 if mouth_open else 0.0
		squash = Vector2(1.0 - talk_sq * 0.6, 1.0 + talk_sq)
	elif state == "happy" or state == "cast":
		frame_key = base_key + "_happy"
		var jump_wave := absf(sin(time * 7.2))
		hop = -jump_wave * 15.0 * scale_f
		tilt = sin(time * 7.2) * 0.075
		squash = Vector2(1.0 - jump_wave * 0.06, 1.0 + jump_wave * 0.07)
		shadow_scale = 1.0 - jump_wave * 0.24
		draw_sparkles = true
	else:
		# Living idle: gentle breathing + friendly occasional wave/glance every ~6 seconds
		var quirk_cycle := fmod(time + (1.3 if hid == "panda" else (2.7 if hid == "bunny" else 0.0)), 6.2)
		if quirk_cycle > 5.35:
			frame_key = base_key + "_talk"
			hop = -sin((quirk_cycle - 5.35) / 0.85 * PI) * 3.0 * scale_f
			tilt = sin(time * 5.5) * 0.04 * (1.0 if facing_x >= 0.0 else -1.0)
		else:
			hop = sin(time * 2.4) * 1.6 * scale_f
			tilt = sin(time * 1.7) * 0.022
		squash = Vector2(1.0 + sin(time * 2.4) * 0.02, 1.0 - sin(time * 2.4) * 0.02)

	var tex := get_lit_tex(frame_key) if lit else get_tex(frame_key)
	if tex == null:
		tex = get_lit_tex(base_key) if lit else get_tex(base_key)

	if depth > 0.5:
		draw_popup_base(ci, pos + Vector2(0, 20 * scale_f), 24.0 * scale_f * shadow_scale, 7.5 * scale_f * shadow_scale, depth)
	else:
		draw_ellipse_filled(
			ci,
			pos + Vector2(0, 20 * scale_f),
			24.0 * scale_f * shadow_scale,
			7.5 * scale_f * shadow_scale,
			Color(0.18, 0.16, 0.12, 0.18)
		)

	var foot_pt := pos + Vector2(0, 14.0 * scale_f + hop)
	var base_h := 96.0 * scale_f
	if tex:
		_draw_sprite_anchored(ci, tex, foot_pt, base_h, facing_x < 0.0, squash, Color.WHITE, tilt, depth, eff_shade)
	else:
		ci.draw_circle(pos + Vector2(0, hop), 22 * scale_f, Color("#E59A54"))

	# Celebratory sparkles orbiting raised paws during happy / cast animation
	if draw_sparkles:
		for si in range(3):
			var ang := time * 3.6 + float(si) * (TAU / 3.0)
			var sp := foot_pt + Vector2(cos(ang) * 44.0 * scale_f, -56.0 * scale_f + sin(ang * 1.3) * 16.0 * scale_f)
			var sr := (5.5 + sin(time * 8.0 + float(si)) * 2.0) * scale_f
			draw_sparkle(ci, sp, sr, Color(0.99, 0.88, 0.45, 0.88))

	# Gentle storybook hat accessory perched above head (tracks exact foot pivot, tilt & bounce!)
	if hat_id != "none" and not hat_id.is_empty():
		var head_local := Vector2(0.0, -82.0 * scale_f * squash.y)
		var hat_c := foot_pt + head_local.rotated(tilt)
		if hat_id == "straw_hat":
			draw_ellipse_filled(ci, hat_c, 24 * scale_f, 5.5 * scale_f, Color("#E5B869"))
			draw_ellipse_filled(ci, hat_c + Vector2(0, -4 * scale_f).rotated(tilt), 14 * scale_f, 6.5 * scale_f, Color("#F3D58D"))
		elif hat_id == "scholar_cap":
			draw_rounded_box(ci, Rect2(hat_c + Vector2(-15 * scale_f, -9 * scale_f), Vector2(30 * scale_f, 11 * scale_f)), Color("#B85042"), Color("#E7C873"), 5 * scale_f, 2)
		elif hat_id == "wizard_hat":
			draw_ellipse_filled(ci, hat_c, 22 * scale_f, 5 * scale_f, Color("#6C5B8E"))
			var cone := PackedVector2Array([
				hat_c + Vector2(-13 * scale_f, 0).rotated(tilt),
				hat_c + Vector2(2 * scale_f, -22 * scale_f).rotated(tilt),
				hat_c + Vector2(13 * scale_f, 0).rotated(tilt)
			])
			ci.draw_colored_polygon(cone, Color("#8472A8"))

## Draw Floating Companion Spirit with Wing Flutter & Playful Excited Twirl
static func draw_spirit_pet(
	ci: CanvasItem,
	pos: Vector2,
	spirit_id: String,
	time: float,
	scale_f: float = 1.0,
	facing_x: float = 1.0,
	excited: bool = false,
	depth: float = 0.0,
	shade: float = 0.0,
	lit: bool = false
) -> void:
	var hover_spd := 6.8 if excited else 3.4
	var eff_shade := 0.0 if lit else shade
	var hover_amp := 9.0 if excited else 4.5
	var hover := sin(time * hover_spd) * hover_amp * scale_f
	var orbit_x := cos(time * 6.0) * 6.0 * scale_f if excited else 0.0
	var c := pos + Vector2(orbit_x, hover)
	var flap := Vector2(1.0 + sin(time * (13.0 if excited else 6.8)) * 0.06, 1.0 - sin(time * (13.0 if excited else 6.8)) * 0.05)
	var tilt := sin(time * (5.2 if excited else 2.6)) * (0.14 if excited else 0.06)

	draw_ellipse_filled(ci, pos + Vector2(0, 16 * scale_f), 12 * scale_f, 4 * scale_f, Color(0.18, 0.16, 0.12, 0.13))

	if spirit_id == "sunbird":
		var tex := get_lit_tex("spr_spirit_sunbird") if lit else get_tex("spr_spirit_sunbird")
		if tex:
			ci.draw_circle(c + Vector2(0, -10 * scale_f), 24 * scale_f, Color(0.98, 0.86, 0.45, 0.22 if excited else 0.16))
			_draw_sprite_anchored(ci, tex, c + Vector2(0, 12 * scale_f), 54.0 * scale_f, facing_x < 0.0, flap, Color.WHITE, tilt, 0.0, eff_shade)
			return
	elif spirit_id == "firefly":
		var tex_f := get_lit_tex("spr_spirit_firefly") if lit else get_tex("spr_spirit_firefly")
		if tex_f:
			ci.draw_circle(c + Vector2(0, -8 * scale_f), 20 * scale_f, Color(0.98, 0.91, 0.55, 0.24 if excited else 0.18))
			_draw_sprite_anchored(ci, tex_f, c + Vector2(0, 12 * scale_f), 46.0 * scale_f, facing_x < 0.0, flap, Color.WHITE, tilt, 0.0, eff_shade)
			return

	# Soft watercolor pastel spirit orb for sprout / cloud / mechcoon
	if spirit_id == "sprout":
		ci.draw_circle(c, 11 * scale_f, Color("#A7D7A9"))
		draw_ellipse_filled(ci, c + Vector2(-4 * scale_f, -11 * scale_f), 5 * scale_f, 3 * scale_f, Color("#5E9E68"))
		draw_ellipse_filled(ci, c + Vector2(4 * scale_f, -11 * scale_f), 5 * scale_f, 3 * scale_f, Color("#74B47E"))
		ci.draw_circle(c + Vector2(-3.5 * scale_f, -1 * scale_f), 1.6 * scale_f, Color("#3A352F"))
		ci.draw_circle(c + Vector2(3.5 * scale_f, -1 * scale_f), 1.6 * scale_f, Color("#3A352F"))
	elif spirit_id == "cloud":
		ci.draw_circle(c + Vector2(-5 * scale_f, 1 * scale_f), 7.5 * scale_f, Color("#E6F2F8"))
		ci.draw_circle(c + Vector2(5 * scale_f, 1 * scale_f), 7.5 * scale_f, Color("#E6F2F8"))
		ci.draw_circle(c + Vector2(0, -2.5 * scale_f), 9 * scale_f, Color("#F9FCFF"))
		ci.draw_circle(c + Vector2(-3.5 * scale_f, -1 * scale_f), 1.6 * scale_f, Color("#49657A"))
		ci.draw_circle(c + Vector2(3.5 * scale_f, -1 * scale_f), 1.6 * scale_f, Color("#49657A"))
	else:
		ci.draw_circle(c, 10 * scale_f, Color("#F6DF8E"))
		ci.draw_circle(c + Vector2(-3 * scale_f, -1 * scale_f), 1.5 * scale_f, Color("#4A3B28"))
		ci.draw_circle(c + Vector2(3 * scale_f, -1 * scale_f), 1.5 * scale_f, Color("#4A3B28"))

## Draw Friendly Watercolor Village NPC ("owl" | "beaver" | "lark") with Live Speech & Idle Gestures!
static func draw_npc(
	ci: CanvasItem,
	pos: Vector2,
	npc_kind: String,
	time: float,
	has_quest: bool = false,
	anim_state: String = "idle",
	facing_x: float = 1.0,
	scale_f: float = 1.0,
	depth: float = 0.0,
	shade: float = 0.0,
	lit: bool = false
) -> void:
	var kind := npc_kind if npc_kind in ["owl", "beaver", "lark"] else "owl"
	var eff_shade := 0.0 if lit else shade
	var base_key := "spr_npc_" + kind
	var use_talk_frame := false
	var hop := 0.0
	var tilt := 0.0
	var squash := Vector2(1.0 + sin(time * 2.0) * 0.016, 1.0 - sin(time * 2.0) * 0.016)
	var show_music := false

	if anim_state == "talk":
		var cadence := sin(time * 8.8) + sin(time * 3.6) * 0.45
		use_talk_frame = cadence > -0.18
		hop = -maxf(0.0, sin(time * 5.6)) * 4.5 * scale_f
		tilt = sin(time * 5.2) * 0.055 * (1.0 if facing_x >= 0.0 else -1.0)
		var sq := 0.035 if use_talk_frame else 0.0
		squash = Vector2(1.0 - sq * 0.5, 1.0 + sq)
		show_music = (kind == "lark")
	elif anim_state == "happy":
		use_talk_frame = true
		hop = -absf(sin(time * 6.8)) * 9.0 * scale_f
		tilt = sin(time * 6.8) * 0.06
		show_music = (kind == "lark")
	else:
		# Living idle animations so village friends feel genuinely alive!
		var offset := 0.5 if kind == "owl" else (2.1 if kind == "beaver" else 3.4)
		var period := 5.2 if kind == "owl" else (4.4 if kind == "beaver" else 3.8)
		var phase := fmod(time + offset, period)
		if phase > (period - 0.85):
			use_talk_frame = true
			var sub := (phase - (period - 0.85)) / 0.85
			hop = -sin(sub * PI) * (5.5 if kind == "lark" else 3.0) * scale_f
			tilt = sin(sub * TAU) * 0.045
			if kind == "lark":
				show_music = true
		else:
			tilt = sin(time * 1.6 + offset) * 0.02

	var tex_key := base_key + "_talk" if use_talk_frame else base_key
	var tex := get_lit_tex(tex_key) if lit else get_tex(tex_key)
	if tex == null:
		tex = get_lit_tex(base_key) if lit else get_tex(base_key)

	if depth > 0.5:
		draw_popup_base(ci, pos + Vector2(0, 20 * scale_f), 23 * scale_f, 7.5 * scale_f, depth)
	else:
		draw_ellipse_filled(ci, pos + Vector2(0, 20 * scale_f), 23 * scale_f, 7.5 * scale_f, Color(0.18, 0.16, 0.12, 0.17))

	# Normalize height slightly for Lark's wide spread-wing pose so head scale stays super steady
	var h := (75.0 if (kind == "lark" and use_talk_frame) else (78.0 if kind == "lark" else 94.0)) * scale_f
	if tex:
		_draw_sprite_anchored(ci, tex, pos + Vector2(0, 14.0 * scale_f + hop), h, facing_x < 0.0, squash, Color.WHITE, tilt, depth, eff_shade)
	else:
		ci.draw_circle(pos, 20 * scale_f, Color("#B08968"))

	# Gentle floating musical note when Songbird Lark chirps or sings!
	if show_music:
		var m_phase := fmod(time * 1.4, 1.0)
		var mp := pos + Vector2((18.0 if facing_x >= 0.0 else -18.0) * scale_f + sin(m_phase * TAU) * 5.0, -h * 0.72 - m_phase * 22.0 * scale_f)
		draw_music_note(ci, mp, 0.85 * scale_f, Color(0.31, 0.55, 0.43, sin(m_phase * PI) * 0.9))

	# Quiet, calm ivory speech-dot bubble when NPC has an active story beat
	if has_quest and anim_state == "idle":
		var qy := pos.y - h - 8.0 * scale_f + sin(time * 3.0) * 3.0
		draw_rounded_box(ci, Rect2(Vector2(pos.x - 19, qy - 12), Vector2(38, 22)), Color(0.99, 0.97, 0.93, 0.95), Color("#CBBBA2"), 11, 2)
		for di in [-7.0, 0.0, 7.0]:
			ci.draw_circle(Vector2(pos.x + di, qy - 1), 2.1, Color("#5E8C71"))

## Draw Sleepy / Talking / Awakened Watercolor Cloud Spirit Boss
static func draw_fog_boss(
	ci: CanvasItem,
	pos: Vector2,
	time: float,
	scale_f: float = 1.0,
	hurt_flash: float = 0.0,
	anim_state: String = "sleepy",
	depth: float = 0.0,
	shade: float = 0.0,
	lit: bool = false
) -> void:
	var eff_shade := 0.0 if lit else shade
	var hover := sin(time * (3.8 if anim_state == "happy" else 2.2)) * (7.0 if anim_state == "happy" else 5.0) * scale_f
	var shake := Vector2(sin(time * 48.0) * 8.0 * hurt_flash * scale_f, 0.0) if hurt_flash > 0.01 else Vector2.ZERO
	var tilt := sin(time * 2.4) * 0.045
	var use_happy := (anim_state == "happy")
	if anim_state == "talk":
		use_happy = (sin(time * 7.5) > -0.1)
		tilt = sin(time * 5.0) * 0.065

	if depth > 0.5:
		draw_popup_base(ci, pos + Vector2(0, 26 * scale_f), 34 * scale_f, 10 * scale_f, depth)
	else:
		draw_ellipse_filled(ci, pos + Vector2(0, 26 * scale_f), 34 * scale_f, 10 * scale_f, Color(0.18, 0.16, 0.12, 0.17))
	var tex_key := "spr_boss_cloud_happy" if use_happy else "spr_boss_cloud"
	var tex := get_lit_tex(tex_key) if lit else get_tex(tex_key)
	if tex == null:
		tex = get_lit_tex("spr_boss_cloud") if lit else get_tex("spr_boss_cloud")
	var target_h := (104.0 if use_happy else 92.0) * scale_f
	var mod := Color.WHITE.lerp(Color(1.25, 1.25, 1.25, 1.0), hurt_flash)
	if tex:
		_draw_sprite_anchored(ci, tex, pos + shake + Vector2(0, 16 * scale_f + hover), target_h, false, Vector2.ONE, mod, tilt, depth, eff_shade)
	else:
		draw_ellipse_filled(ci, pos + Vector2(0, hover), 32 * scale_f, 24 * scale_f, Color("#9B8EC4"))

	# Gentle sleepy bubbles while snoozing vs happy golden sparkles when awakened!
	if anim_state == "sleepy" and hurt_flash <= 0.01:
		for bi in range(2):
			var bp := fmod(time * 0.45 + float(bi) * 0.5, 1.0)
			var bubble_pt := pos + Vector2(24.0 * scale_f + sin(bp * TAU) * 5.0, -56.0 * scale_f - bp * 26.0 * scale_f)
			ci.draw_arc(bubble_pt, (3.2 + bp * 3.0) * scale_f, 0, TAU, 14, Color(0.84, 0.80, 0.94, sin(bp * PI) * 0.75), 1.6)
	elif anim_state == "happy":
		for si in range(2):
			var ang := time * 2.8 + float(si) * PI
			var sp := pos + Vector2(cos(ang) * 44.0 * scale_f, -44.0 * scale_f + sin(ang) * 14.0 * scale_f)
			draw_sparkle(ci, sp, 5.2 * scale_f, Color(0.99, 0.88, 0.45, 0.82))

## Draw Landmark Prop Sprite ("treehouse" | "altar" | "bridge")
static func draw_landmark(ci: CanvasItem, pos: Vector2, prop_key: String, target_h: float, glow: bool = false, time: float = 0.0, depth: float = 0.0, shade: float = 0.0, lit: bool = false) -> void:
	if glow:
		ci.draw_circle(pos + Vector2(0, -target_h * 0.35), target_h * 0.56 + sin(time * 2.5) * 4.0, Color(0.99, 0.89, 0.52, 0.22))
	var tex_key := "spr_prop_" + prop_key
	var tex := get_lit_tex(tex_key) if lit else get_tex(tex_key)
	if tex:
		if depth > 0.5:
			draw_popup_base(ci, pos, target_h * 0.30, target_h * 0.10, depth * 1.2)
		_draw_sprite_anchored(ci, tex, pos, target_h, false, Vector2.ONE, Color.WHITE, 0.0, depth, 0.0 if lit else shade)

## Draw Soft Storybook Treehouse Furniture
static func draw_furniture(ci: CanvasItem, pos: Vector2, item_id: String, selected: bool = false) -> void:
	if selected:
		draw_ellipse_filled(ci, pos + Vector2(0, 18), 44, 16, Color(0.31, 0.55, 0.43, 0.25))
	draw_ellipse_filled(ci, pos + Vector2(0, 28), 32, 9, Color(0.20, 0.15, 0.10, 0.14))

	if item_id == "bookshelf":
		draw_rounded_box(ci, Rect2(pos - Vector2(34, 44), Vector2(68, 86)), Color("#A97C50"), Color("#865E38"), 10, 2)
		draw_rounded_box(ci, Rect2(pos - Vector2(26, 34), Vector2(13, 24)), Color("#D68C78"), Color.TRANSPARENT, 3)
		draw_rounded_box(ci, Rect2(pos - Vector2(10, 34), Vector2(13, 24)), Color("#7FA8B8"), Color.TRANSPARENT, 3)
		draw_rounded_box(ci, Rect2(pos + Vector2(6, -34), Vector2(16, 24)), Color("#84B08C"), Color.TRANSPARENT, 3)
		draw_rounded_box(ci, Rect2(pos + Vector2(-24, 2), Vector2(18, 24)), Color("#E2B874"), Color.TRANSPARENT, 3)
		draw_rounded_box(ci, Rect2(pos + Vector2(-2, 2), Vector2(22, 24)), Color("#A696C4"), Color.TRANSPARENT, 3)
	elif item_id == "lantern":
		ci.draw_circle(pos, 32, Color(0.99, 0.90, 0.55, 0.22))
		draw_ellipse_filled(ci, pos, 22, 26, Color("#F9E7A8"))
		draw_rounded_box(ci, Rect2(pos - Vector2(12, 28), Vector2(24, 6)), Color("#9E744B"), Color.TRANSPARENT, 3)
		draw_rounded_box(ci, Rect2(pos + Vector2(-12, 22), Vector2(24, 6)), Color("#9E744B"), Color.TRANSPARENT, 3)
	elif item_id == "telescope":
		ci.draw_line(pos + Vector2(0, 6), pos + Vector2(-18, 34), Color("#8B6542"), 4.0)
		ci.draw_line(pos + Vector2(0, 6), pos + Vector2(18, 34), Color("#8B6542"), 4.0)
		ci.draw_line(pos + Vector2(-24, -14), pos + Vector2(22, 8), Color("#CFA05E"), 11.0)
		ci.draw_circle(pos + Vector2(-26, -15), 7, Color("#9CC8E4"))
	elif item_id == "bonsai":
		draw_rounded_box(ci, Rect2(pos + Vector2(-22, 10), Vector2(44, 18)), Color("#6D9488"), Color("#52746A"), 7, 2)
		ci.draw_line(pos + Vector2(0, 10), pos + Vector2(-5, -10), Color("#8A6443"), 6.0)
		draw_ellipse_filled(ci, pos + Vector2(-10, -16), 18, 11, Color("#6BA375"))
		draw_ellipse_filled(ci, pos + Vector2(10, -9), 16, 10, Color("#82B88B"))
	elif item_id == "globe":
		draw_rounded_box(ci, Rect2(pos + Vector2(-16, 20), Vector2(32, 8)), Color("#8D6744"), Color.TRANSPARENT, 4)
		ci.draw_circle(pos, 20, Color("#7EAEC8"))
		draw_ellipse_filled(ci, pos + Vector2(-4, -4), 8, 6, Color("#84B58C"))
		draw_ellipse_filled(ci, pos + Vector2(7, 5), 6, 5, Color("#84B58C"))
	else:
		draw_ellipse_filled(ci, pos + Vector2(0, 8), 32, 18, Color("#D98270"))
		ci.draw_circle(pos + Vector2(-12, 4), 5, Color("#FBF6EE"))
		ci.draw_circle(pos + Vector2(10, 2), 6, Color("#FBF6EE"))
		ci.draw_circle(pos + Vector2(1, 13), 4, Color("#FBF6EE"))
