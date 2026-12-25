extends RefCounted
class_name InputArbiter
# 统一输入仲裁器（契约 25 第三节）。
# 优先级从高到低：
# 1. 模态反证台 / 万象手册控件（UI_MODAL）
# 2. 右上秘境剖面卡（PROFILE_CARD，拦截滑屏转视角）
# 3. 左摇杆与右下动作区（ACTION_CONTROLS，左手镜像时自动对调左右边界）
# 4. 空白画面拖拽转视角（ORBIT_DRAG）
# 5. 轻点地面自动寻路（GROUND_TAP）

enum Priority {
	NONE = 0,
	GROUND_TAP = 1,
	ORBIT_DRAG = 2,
	ACTION_CONTROLS = 3,
	PROFILE_CARD = 4,
	UI_MODAL = 5
}

const TAP_MAX_DIST := 18.0
const ORBIT_SENSITIVITY := 0.005

var left_handed: bool = false
var modal_active: bool = false
var profile_card_rect: Rect2 = Rect2()
var joystick_rect: Rect2 = Rect2()
var action_cluster_rect: Rect2 = Rect2()

var active_touch_id: int = -1
var touch_origin: Vector2 = Vector2.ZERO
var touch_moved: float = 0.0
var touch_owner: int = Priority.NONE

func configure_zones(viewport_size: Vector2, is_left_handed: bool, card_rect: Rect2 = Rect2()):
	left_handed = is_left_handed
	profile_card_rect = card_rect
	var pad_w := 240.0
	var pad_h := 240.0
	var act_w := 280.0
	var act_h := 280.0
	if left_handed:
		# 左手镜像：摇杆放右下，动作区放左下，几何尺寸与最小热区不变
		joystick_rect = Rect2(viewport_size.x - pad_w - 24.0, viewport_size.y - pad_h - 24.0, pad_w, pad_h)
		action_cluster_rect = Rect2(24.0, viewport_size.y - act_h - 24.0, act_w, act_h)
	else:
		joystick_rect = Rect2(24.0, viewport_size.y - pad_h - 24.0, pad_w, pad_h)
		action_cluster_rect = Rect2(viewport_size.x - act_w - 24.0, viewport_size.y - act_h - 24.0, act_w, act_h)

func classify_point(pos: Vector2) -> int:
	if modal_active:
		return Priority.UI_MODAL
	if profile_card_rect.has_area() and profile_card_rect.has_point(pos):
		return Priority.PROFILE_CARD
	if joystick_rect.has_point(pos) or action_cluster_rect.has_point(pos):
		return Priority.ACTION_CONTROLS
	return Priority.ORBIT_DRAG

func reset():
	active_touch_id = -1
	touch_moved = 0.0
	touch_owner = Priority.NONE

func process_event(e: InputEvent) -> Dictionary:
	# 返回结构化仲裁指令：{"action": "none"|"blocked"|"orbit"|"ground_tap"|"key", ...}
	if modal_active:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode == KEY_ESCAPE:
				return {"action": "escape", "priority": Priority.UI_MODAL}
			match e.keycode:
				KEY_UP, KEY_W:
					return {"action": "modal_dir", "dir": "N", "priority": Priority.UI_MODAL}
				KEY_DOWN, KEY_S:
					return {"action": "modal_dir", "dir": "S", "priority": Priority.UI_MODAL}
				KEY_LEFT, KEY_A:
					return {"action": "modal_dir", "dir": "W", "priority": Priority.UI_MODAL}
				KEY_RIGHT, KEY_D:
					return {"action": "modal_dir", "dir": "E", "priority": Priority.UI_MODAL}
		return {"action": "blocked", "priority": Priority.UI_MODAL}

	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_SPACE:
			return {"action": "key", "key": "jump", "priority": Priority.ACTION_CONTROLS}
		if e.keycode == KEY_E:
			return {"action": "key", "key": "guide", "priority": Priority.ACTION_CONTROLS}
		if e.keycode == KEY_F:
			return {"action": "key", "key": "interact", "priority": Priority.ACTION_CONTROLS}
		if e.keycode == KEY_TAB or e.keycode == KEY_M:
			return {"action": "key", "key": "handbook", "priority": Priority.ACTION_CONTROLS}
		if e.keycode == KEY_ESCAPE:
			return {"action": "escape", "priority": Priority.UI_MODAL}

	if e is InputEventScreenTouch:
		if e.pressed:
			var owner := classify_point(e.position)
			if owner >= Priority.ACTION_CONTROLS:
				return {"action": "blocked", "priority": owner}
			if active_touch_id < 0:
				active_touch_id = e.index
				touch_origin = e.position
				touch_moved = 0.0
				touch_owner = Priority.ORBIT_DRAG
		elif e.index == active_touch_id:
			var was_tap := touch_moved <= TAP_MAX_DIST
			var tap_pos: Vector2 = e.position
			reset()
			if was_tap:
				return {"action": "ground_tap", "position": tap_pos, "priority": Priority.GROUND_TAP}
		return {"action": "none", "priority": Priority.NONE}

	if e is InputEventScreenDrag and e.index == active_touch_id and touch_owner == Priority.ORBIT_DRAG:
		if profile_card_rect.has_area() and profile_card_rect.has_point(e.position):
			return {"action": "blocked", "priority": Priority.PROFILE_CARD}
		touch_moved += e.relative.length()
		return {"action": "orbit", "delta_yaw": -e.relative.x * ORBIT_SENSITIVITY, "priority": Priority.ORBIT_DRAG}

	if e is InputEventMouseMotion and e.device != -1 and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var owner := classify_point(e.position)
		if owner >= Priority.ACTION_CONTROLS:
			return {"action": "blocked", "priority": owner}
		return {"action": "orbit", "delta_yaw": -e.relative.x * ORBIT_SENSITIVITY, "priority": Priority.ORBIT_DRAG}

	return {"action": "none", "priority": Priority.NONE}
