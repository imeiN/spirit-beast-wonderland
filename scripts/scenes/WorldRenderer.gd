extends RefCounted
## All canvas painting for the overworld. Owns no gameplay state: it reads a
## view object each frame (the OverworldScene) and draws watercolor terrain,
## Y-sorted actors, guides and effects. Keeps the scene script focused on logic.

const WorldConfig = preload("res://scripts/config/WorldConfig.gd")


# Visual anchors of painted props/NPCs on bg_island.png (distinct from hit rects).
const DRAW_ANCHORS := {
	"altar": Vector2(495, 270),
	"owl": Vector2(385, 315),
	"boss": Vector2(1585, 275),
	"beaver": Vector2(955, 520),
	"lark": Vector2(1545, 805),
	"treehouse": Vector2(225, 835),
	"caged_sunbird": Vector2(1685, 255),
}
const ALTAR_DRAW_H := 118.0
const TREEHOUSE_DRAW_H := 215.0
const BRIDGE_DRAW_RECT := Rect2(1015, 470, 210, 145)
const BRIDGE_FALLBACK_RECT := Rect2(1025, 505, 185, 85)
const MIST_COUNT := 5
const MIST_BASE_X := 1340.0
const MIST_STEP_X := 105.0
const MIST_BASE_Y := 440.0

var _view: Node = null

func _init(view: Node) -> void:
	_view = view

func draw(ci: CanvasItem) -> void:
	if not is_instance_valid(_view):
		return
	var flags: Dictionary = GameState.world_flags
	var altar_lit := bool(flags.get("altar_lit", false))
	var bridge_ok := bool(flags.get("bridge_repaired", false))
	var cart_ok := bool(flags.get("cart_cleared", false))
	var boss_beaten := bool(flags.get("boss_defeated", false))
	var t := float(_view._t)
	var pp: Vector2 = _view._player_pos

	# 1. Watercolor island terrain
	var island_tex := ArtDraw.get_tex("bg_island")
	if island_tex:
		ci.draw_texture_rect(island_tex, Rect2(0, 0, WorldConfig.WORLD_W, WorldConfig.WORLD_H), false)
	else:
		ci.draw_rect(Rect2(0, 0, WorldConfig.WORLD_W, WorldConfig.WORLD_H), Color("#9DC183"))

	# 1b. Pop-up storybook scenery — thick layered bushes and faceted rocks that
	# give the flat watercolor map a sense of standing paper relief.
	_draw_scenery(ci)

	# 2. Footbridge appears once Beaver Bridge is solved
	if bridge_ok:
		var br_tex := ArtDraw.get_tex("spr_prop_bridge")
		if br_tex:
			ci.draw_texture_rect(br_tex, BRIDGE_DRAW_RECT, false)
		else:
			ArtDraw.draw_rounded_box(ci, BRIDGE_FALLBACK_RECT, Color("#C99E67"), Color("#8F683B"), 12, 2)
	else:
		ArtDraw.draw_ellipse_filled(ci, Vector2(1032, 542), 18, 10, Color(0.68, 0.53, 0.36, 0.75))
		ArtDraw.draw_ellipse_filled(ci, Vector2(1202, 546), 18, 10, Color(0.68, 0.53, 0.36, 0.75))

	# 3. Mist clouds over Northeast Hill before Lark's melody clears them
	if not cart_ok:
		for mi in range(MIST_COUNT):
			var mx := MIST_BASE_X + float(mi) * MIST_STEP_X + sin(t * 0.9 + float(mi)) * 14.0
			var my := MIST_BASE_Y + cos(t * 1.1 + float(mi)) * 6.0
			ArtDraw.draw_ellipse_filled(ci, Vector2(mx, my), 64, 26, Color(0.92, 0.90, 0.96, 0.72))

	# 4. Click destination marker & breadcrumb trail
	_draw_destination(ci, t, pp)

	# 4b. Hover ring on the single hovered friend/landmark
	if not bool(_view._modal_open) and not String(_view._hover_spot_id).is_empty():
		var h_spot: Dictionary = _view._find_spot_by_id(String(_view._hover_spot_id))
		if not h_spot.is_empty():
			var hp: Vector2 = h_spot["pos"]
			ArtDraw.draw_ellipse_filled(ci, hp + Vector2(0, 6), 54.0, 20.0, Color(1.0, 0.97, 0.84, 0.34))
			ci.draw_arc(hp + Vector2(0, 6), 44.0 + sin(t * 5.0) * 2.5, 0, TAU, 28, Color(0.31, 0.55, 0.43, 0.55), 2.0)

	# 5. Golden firefly trail toward the current quest friend
	var g_target := WorldConfig.guide_target()
	if g_target.x > 0.0 and pp.distance_to(g_target) > 135.0:
		var dir_g := (g_target - pp).normalized()
		for gi in range(1, 4):
			var phase := fmod(t * 0.55 + float(gi) * 0.33, 1.0)
			var dist := 65.0 + phase * minf(240.0, pp.distance_to(g_target) - 70.0)
			var gp := pp + dir_g * dist + Vector2(0, sin(t * 3.0 + float(gi)) * 6.0)
			var alpha := sin(phase * PI) * 0.65
			ci.draw_circle(gp, 7.0, Color(0.99, 0.92, 0.55, alpha * 0.35))
			ci.draw_circle(gp, 3.4, Color(1.0, 0.97, 0.78, alpha))

	# 6. Collectible acorns
	for ac in _view._acorn_pickups:
		if not bool(ac["taken"]):
			var ap: Vector2 = ac["pos"] + Vector2(0, sin(t * 3.2) * 3.0)
			ArtDraw.draw_ellipse_filled(ci, ap + Vector2(0, 10), 11, 4, Color(0, 0, 0, 0.14))
			ci.draw_circle(ap, 9.5, Color("#C98842"))
			ArtDraw.draw_ellipse_filled(ci, ap + Vector2(0, -6.5), 10.5, 4.8, Color("#7A5230"))

	# 6b. Footstep dust puffs
	for pf in _view._foot_puffs:
		var ratio := clampf(float(pf["life"]) / maxf(0.01, float(pf["max_life"])), 0.0, 1.0)
		var pr := float(pf["r"]) * (1.25 - ratio * 0.45)
		ci.draw_circle(pf["pos"], pr, Color(0.98, 0.95, 0.87, ratio * 0.55))

	# 7. Y-sorted landmarks, NPCs, companion & hero
	_draw_actors(ci, t, pp, altar_lit, bridge_ok, cart_ok, boss_beaten)

	# 8. Hover tooltip pill
	_draw_hover_tooltip(ci)

	# 9. Twilight tint before the sun altar is lit
	var night_alpha := (1.0 - float(_view._dawn_blend)) * 0.34
	if night_alpha > 0.01:
		ci.draw_rect(Rect2(0, 0, WorldConfig.WORLD_W, WorldConfig.WORLD_H), Color(0.11, 0.18, 0.29, night_alpha))
		ci.draw_circle(pp + Vector2(0, -24), 115.0, Color(1.0, 0.93, 0.68, (1.0 - float(_view._dawn_blend)) * 0.14))

func _draw_scenery(ci: CanvasItem) -> void:
	for sc in WorldConfig.make_scenery():
		var sp: Vector2 = sc["pos"]
		if String(sc["kind"]) == "rock":
			ArtDraw.draw_popup_rock(ci, sp, float(sc["w"]), float(sc["h"]))
		else:
			ArtDraw.draw_popup_bush(ci, sp, float(sc["w"]), float(sc["h"]), sc["tint"])

func _draw_destination(ci: CanvasItem, t: float, pp: Vector2) -> void:
	var dest_marker: Vector2 = _view._walk_final_dest if _view._walk_final_dest.x >= 0.0 else _view._walk_target
	if dest_marker.x < 0.0:
		return
	var pulse := sin(t * 6.5)
	if _view._walk_target.x >= 0.0:
		var seg: Vector2 = _view._walk_target - pp
		var seg_len: float = seg.length()
		if seg_len > 36.0:
			var step_dir: Vector2 = seg / seg_len
			var d := 28.0
			while d < minf(seg_len - 18.0, 260.0):
				ci.draw_circle(pp + step_dir * d, 3.0, Color(1.0, 0.97, 0.86, 0.55))
				d += 26.0
	ci.draw_arc(dest_marker, 18.0 + pulse * 3.0, 0, TAU, 28, Color(0.31, 0.55, 0.43, 0.65), 2.2)
	ci.draw_arc(dest_marker, 10.0 - pulse * 1.5, 0, TAU, 24, Color(1.0, 0.98, 0.90, 0.90), 2.2)
	ci.draw_circle(dest_marker, 4.0, Color(1.0, 0.95, 0.72, 0.95))

func _draw_actors(ci: CanvasItem, t: float, pp: Vector2, altar_lit: bool, bridge_ok: bool, cart_ok: bool, boss_beaten: bool) -> void:
	var pet_pos: Vector2 = _view._pet_pos
	var draw_ables: Array = [
		{"y": 265.0, "kind": "altar"},
		{"y": 318.0, "kind": "owl"},
		{"y": 275.0, "kind": "boss"},
		{"y": 525.0, "kind": "beaver"},
		{"y": 810.0, "kind": "lark"},
		{"y": 835.0, "kind": "treehouse"},
		{"y": pet_pos.y, "kind": "pet"},
		{"y": pp.y, "kind": "hero"}
	]
	if not boss_beaten:
		draw_ables.append({"y": 258.0, "kind": "caged_sunbird"})
	draw_ables.sort_custom(func(a, b): return float(a["y"]) < float(b["y"]))

	var hero_anim := "walk" if bool(_view._is_walking) else (
		String(_view._hero_emote) if not String(_view._hero_emote).is_empty()
		else ("talk" if not String(_view._talking_npc_kind).is_empty() else "idle"))
	var pet_excited := (String(_view._hero_emote) == "happy")
	var facing := float(_view._facing_x)
	var talking := String(_view._talking_npc_kind)

	for item in draw_ables:
		var k := String(item["kind"])
		if k == "altar":
			ArtDraw.draw_landmark(ci, DRAW_ANCHORS["altar"], "altar", ALTAR_DRAW_H, altar_lit, t, 15.0, 0.28, true)
		elif k == "owl":
			var owl_st := "talk" if talking == "owl" else "idle"
			var owl_face := 1.0 if pp.x >= 385.0 else -1.0
			ArtDraw.draw_npc(ci, DRAW_ANCHORS["owl"], "owl", t, not altar_lit, owl_st, owl_face, 1.0, 10.0, 0.30, true)
		elif k == "beaver":
			var bv_st := "talk" if talking == "beaver" else "idle"
			var bv_face := 1.0 if pp.x >= 955.0 else -1.0
			ArtDraw.draw_npc(ci, DRAW_ANCHORS["beaver"], "beaver", t, altar_lit and not bridge_ok, bv_st, bv_face, 1.0, 10.0, 0.30, true)
		elif k == "lark":
			var lk_st := "talk" if talking == "lark" else "idle"
			var lk_face := 1.0 if pp.x >= 1545.0 else -1.0
			ArtDraw.draw_npc(ci, DRAW_ANCHORS["lark"], "lark", t, bridge_ok and not cart_ok, lk_st, lk_face, 1.0, 10.0, 0.30, true)
		elif k == "treehouse":
			ArtDraw.draw_landmark(ci, DRAW_ANCHORS["treehouse"], "treehouse", TREEHOUSE_DRAW_H, false, 0.0, 22.0, 0.30, true)
		elif k == "boss":
			var boss_st := "talk" if talking == "boss" else ("happy" if boss_beaten else "sleepy")
			ArtDraw.draw_fog_boss(ci, DRAW_ANCHORS["boss"], t, 0.90 if boss_beaten else 1.12, 0.0, boss_st, 16.0, 0.26, true)
		elif k == "caged_sunbird":
			ArtDraw.draw_spirit_pet(ci, DRAW_ANCHORS["caged_sunbird"], "sunbird", t, 1.05, -1.0, false, 0.0, 0.22, true)
		elif k == "pet":
			ArtDraw.draw_spirit_pet(ci, pet_pos, GameState.active_pet_id, t, 1.0, facing, pet_excited, 0.0, 0.24, true)
		elif k == "hero":
			ArtDraw.draw_hero(ci, pp, GameState.hero_id, t, 1.0, bool(_view._is_walking), facing, GameState.equipped_hat, hero_anim, 10.0, 0.34, true)

func _draw_hover_tooltip(ci: CanvasItem) -> void:
	if bool(_view._modal_open) or String(_view._hover_label).is_empty() or _view._hover_world_pos.x < 0.0:
		return
	var tip_anchor: Vector2 = _view._hover_world_pos + Vector2(0, -42)
	if not String(_view._hover_spot_id).is_empty():
		var hs: Dictionary = _view._find_spot_by_id(String(_view._hover_spot_id))
		if not hs.is_empty():
			var hr: Rect2 = hs["hit_rect"]
			tip_anchor = Vector2(hr.position.x + hr.size.x * 0.5, hr.position.y - 14.0)
	var label := String(_view._hover_label)
	var tw := maxf(96.0, float(label.length()) * 16.0 + 28.0)
	var box := Rect2(tip_anchor.x - tw * 0.5, tip_anchor.y - 30.0, tw, 30.0)
	ArtDraw.draw_rounded_box(ci, box, Color(0.99, 0.97, 0.93, 0.94), UITheme.SAND_BORDER, 15, 1)
	ci.draw_string(UITheme.bold_font, Vector2(box.position.x, box.position.y + 21.0), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 15, UITheme.INK_DARK)
