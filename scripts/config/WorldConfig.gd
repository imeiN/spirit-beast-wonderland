extends RefCounted
## Central configuration for the晨曦森友岛 overworld: dimensions, landmarks,
## spawn points and the painted river curve. Gameplay code reads from here so a
## layout tweak is a data edit instead of a hunt through scene logic.

# --- World dimensions & navigation bounds -------------------------------------
const WORLD_W := 2000.0
const WORLD_H := 1125.0
const BRIDGE_Y_MIN := 485.0
const BRIDGE_Y_MAX := 605.0

const BOUND_LEFT := 95.0
const BOUND_RIGHT_MARGIN := 95.0
const BOUND_TOP := 145.0
const BOUND_BOTTOM_MARGIN := 85.0

const STREAM_HALF_W := 76.0
const MIST_BARRIER_Y := 455.0

# River crossing waypoints (used by click-to-walk routing)
const WEST_BRIDGE_HEAD := Vector2(985, 542)
const EAST_BRIDGE_HEAD := Vector2(1245, 542)
const WEST_BANK_WAYPOINT_X := 840.0
const EAST_BANK_WAYPOINT_X := 1285.0
const SAME_BANK_Y_THRESHOLD := 280.0
const SAME_BANK_EAST_THRESHOLD := 1260.0
const SAME_BANK_WEST_THRESHOLD := 870.0

# Quest guide targets, ordered by progression. First unfinished flag wins.
const GUIDE_TARGETS := [
	{"flag": "altar_lit", "pos": Vector2(435, 295)},
	{"flag": "bridge_repaired", "pos": Vector2(955, 525)},
	{"flag": "cart_cleared", "pos": Vector2(1545, 805)},
	{"flag": "boss_defeated", "pos": Vector2(1590, 285)},
]

static func guide_target() -> Vector2:
	for entry in GUIDE_TARGETS:
		if not bool(GameState.world_flags.get(String(entry["flag"]), false)):
			return Vector2(entry["pos"])
	return Vector2(-1, -1)

## Matches the painted pastel river curve on bg_island.png.
static func stream_center_x(y: float) -> float:
	if y < 320.0:
		return lerpf(1310.0, 1105.0, clampf(y / 320.0, 0.0, 1.0))
	elif y < 650.0:
		return lerpf(1105.0, 1118.0, (y - 320.0) / 330.0)
	return lerpf(1118.0, 935.0, clampf((y - 650.0) / 475.0, 0.0, 1.0))

## Pop-up storybook scenery. Pure decoration, placed clear of landmarks, hit
## rects and the river so it never obscures quests or click-to-walk routing.
## Each entry: pos, kind ("bush" | "rock"), w, h, tint (for bush).
static func make_scenery() -> Array:
	return [
		{"pos": Vector2(120, 210), "kind": "bush", "w": 46, "h": 20, "tint": Color("#7FAE7C")},
		{"pos": Vector2(250, 175), "kind": "rock", "w": 34, "h": 22},
		{"pos": Vector2(610, 205), "kind": "bush", "w": 52, "h": 23, "tint": Color("#8FBF88")},
		{"pos": Vector2(720, 330), "kind": "bush", "w": 40, "h": 18, "tint": Color("#6E9E74")},
		{"pos": Vector2(300, 640), "kind": "rock", "w": 30, "h": 20},
		{"pos": Vector2(560, 720), "kind": "bush", "w": 48, "h": 21, "tint": Color("#83B07E")},
		{"pos": Vector2(760, 900), "kind": "bush", "w": 58, "h": 25, "tint": Color("#79A977")},
		{"pos": Vector2(980, 940), "kind": "rock", "w": 40, "h": 26},
		{"pos": Vector2(640, 1010), "kind": "bush", "w": 44, "h": 20, "tint": Color("#8CBB85")},
		{"pos": Vector2(1330, 250), "kind": "bush", "w": 50, "h": 22, "tint": Color("#83B07E")},
		{"pos": Vector2(1460, 180), "kind": "rock", "w": 32, "h": 21},
		{"pos": Vector2(1860, 220), "kind": "bush", "w": 54, "h": 24, "tint": Color("#79A977")},
		{"pos": Vector2(1760, 470), "kind": "bush", "w": 42, "h": 19, "tint": Color("#8CBB85")},
		{"pos": Vector2(1880, 640), "kind": "rock", "w": 36, "h": 24},
		{"pos": Vector2(1320, 980), "kind": "bush", "w": 50, "h": 22, "tint": Color("#83B07E")},
		{"pos": Vector2(1720, 960), "kind": "bush", "w": 46, "h": 20, "tint": Color("#79A977")},
		{"pos": Vector2(120, 1000), "kind": "bush", "w": 52, "h": 23, "tint": Color("#8FBF88")},
	]

static func make_acorn_spawns() -> Array:
	return [
		Vector2(430, 580), Vector2(760, 470),
		Vector2(1380, 620), Vector2(1490, 460)
	]

## Clickable story landmarks: visual pos, walk-to stand pos, hit rect, radius, labels.
static func make_interactables() -> Array:
	return [
		{
			"id": "treehouse_door", "pos": Vector2(235, 835),
			"stand_pos": Vector2(260, 845), "hit_rect": Rect2(120, 640, 220, 215),
			"radius": 125.0, "hover": "秘密树屋", "btn": "进秘密树屋"
		},
		{
			"id": "owl_altar", "pos": Vector2(435, 295),
			"stand_pos": Vector2(435, 342), "hit_rect": Rect2(330, 165, 235, 180),
			"radius": 135.0, "hover": "猫头鹰爷爷 · 石坛", "btn": "和猫头鹰爷爷说话"
		},
		{
			"id": "beaver_bridge", "pos": Vector2(955, 525),
			"stand_pos": Vector2(925, 538), "hit_rect": Rect2(890, 435, 150, 130),
			"radius": 135.0, "hover": "河狸木匠 · 小木桥", "btn": "帮河狸木匠修木桥"
		},
		{
			"id": "lark_minecart", "pos": Vector2(1545, 805),
			"stand_pos": Vector2(1485, 815), "hit_rect": Rect2(1480, 710, 135, 125),
			"radius": 135.0, "hover": "百灵鸟歌手", "btn": "和百灵鸟一起调音"
		},
		{
			"id": "fog_boss", "pos": Vector2(1590, 285),
			"stand_pos": Vector2(1520, 325), "hit_rect": Rect2(1495, 180, 235, 145),
			"radius": 145.0, "hover": "小云兽", "btn": "唤醒迷糊小云兽"
		}
	]
