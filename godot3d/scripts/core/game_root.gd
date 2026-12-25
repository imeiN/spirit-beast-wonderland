extends Node
class_name GameRoot
# 核心协调器与严格 6 态 UI 状态机（契约 25）。
# 严禁在本脚本内创建或排布任何 Control 按钮；仅负责状态转移、存档服务、场景上下文与全局信号总线。

enum UiState {
	EXPLORE_CALM,
	EXPLORE_TRACK,
	SANCTUARY_ACTIVE,
	BOSS_BOARD,
	WORKBENCH_OPEN,
	HANDBOOK_OPEN
}

const STATE_NAMES := {
	UiState.EXPLORE_CALM: "EXPLORE_CALM",
	UiState.EXPLORE_TRACK: "EXPLORE_TRACK",
	UiState.SANCTUARY_ACTIVE: "SANCTUARY_ACTIVE",
	UiState.BOSS_BOARD: "BOSS_BOARD",
	UiState.WORKBENCH_OPEN: "WORKBENCH_OPEN",
	UiState.HANDBOOK_OPEN: "HANDBOOK_OPEN"
}

# 合法状态转移表（契约 25 第二节）
const ALLOWED_TRANSITIONS := {
	UiState.EXPLORE_CALM: [UiState.EXPLORE_TRACK, UiState.SANCTUARY_ACTIVE, UiState.BOSS_BOARD, UiState.WORKBENCH_OPEN, UiState.HANDBOOK_OPEN],
	UiState.EXPLORE_TRACK: [UiState.EXPLORE_CALM, UiState.SANCTUARY_ACTIVE, UiState.WORKBENCH_OPEN, UiState.HANDBOOK_OPEN],
	UiState.SANCTUARY_ACTIVE: [UiState.EXPLORE_CALM, UiState.BOSS_BOARD, UiState.WORKBENCH_OPEN, UiState.HANDBOOK_OPEN],
	UiState.BOSS_BOARD: [UiState.EXPLORE_CALM, UiState.SANCTUARY_ACTIVE, UiState.WORKBENCH_OPEN, UiState.HANDBOOK_OPEN],
	UiState.WORKBENCH_OPEN: [UiState.EXPLORE_CALM, UiState.EXPLORE_TRACK, UiState.SANCTUARY_ACTIVE, UiState.BOSS_BOARD],
	UiState.HANDBOOK_OPEN: [UiState.EXPLORE_CALM, UiState.EXPLORE_TRACK, UiState.SANCTUARY_ACTIVE, UiState.BOSS_BOARD]
}

signal ui_state_changed(previous_state: int, current_state: int, context: Dictionary)
signal world_flag_changed(flag_name: String, value: bool)
signal hud_snapshot_updated(snapshot: Dictionary)
signal workbench_submitted(workbench_id: String, result: Dictionary)
signal sanctuary_bookmark_saved(sanctuary_id: String, snapshot: Dictionary)
signal boss_timer_paused(paused: bool)
signal accessibility_changed(settings: Dictionary)
signal background_interrupted(state_at_interrupt: int)

var book = null
var current_state: int = UiState.EXPLORE_CALM
var return_state: int = UiState.EXPLORE_CALM
var state_context: Dictionary = {}
var world_time_frozen: bool = false
var active_sanctuary_id: String = ""
var active_sanctuary_snapshot: Dictionary = {}
var outdoor_return_pose: Dictionary = {}

func bind_book(book_ref):
	book = book_ref

func state_name(st: int = -1) -> String:
	var target := current_state if st < 0 else st
	return str(STATE_NAMES.get(target, "UNKNOWN"))

func can_transition(target: int) -> bool:
	if target == current_state:
		return true
	var allowed: Array = ALLOWED_TRANSITIONS.get(current_state, [])
	return target in allowed

func transition_to(target: int, context: Dictionary = {}, force: bool = false) -> bool:
	if not force and not can_transition(target):
		return false
	if target == current_state and context.is_empty():
		return true
	var prev := current_state
	if target in [UiState.HANDBOOK_OPEN, UiState.WORKBENCH_OPEN] and not (prev in [UiState.HANDBOOK_OPEN, UiState.WORKBENCH_OPEN]):
		return_state = prev
	current_state = target
	state_context = context.duplicate(true)
	world_time_frozen = target in [UiState.HANDBOOK_OPEN, UiState.WORKBENCH_OPEN]
	ui_state_changed.emit(prev, current_state, state_context)
	return true

func close_overlay() -> bool:
	if current_state in [UiState.HANDBOOK_OPEN, UiState.WORKBENCH_OPEN]:
		return transition_to(return_state, {"restored_from": state_name(current_state)})
	return false

func enter_sanctuary(sanctuary_id: String, outdoor_pose: Dictionary, initial_snapshot: Dictionary) -> bool:
	if not transition_to(UiState.SANCTUARY_ACTIVE, {"sanctuary_id": sanctuary_id}):
		return false
	outdoor_return_pose = outdoor_pose.duplicate(true)
	active_sanctuary_id = sanctuary_id
	active_sanctuary_snapshot = initial_snapshot.duplicate(true)
	if book != null:
		book.save_sanctuary_bookmark(sanctuary_id, active_sanctuary_snapshot)
		book.save()
		sanctuary_bookmark_saved.emit(sanctuary_id, active_sanctuary_snapshot)
	return true

func update_sanctuary_snapshot(snapshot: Dictionary):
	if active_sanctuary_id != "" and not snapshot.is_empty():
		active_sanctuary_snapshot = snapshot.duplicate(true)

func bookmark_and_exit_sanctuary(current_snapshot: Dictionary = {}) -> Dictionary:
	if active_sanctuary_id != "":
		if not current_snapshot.is_empty():
			active_sanctuary_snapshot = current_snapshot.duplicate(true)
		if book != null:
			book.save_sanctuary_bookmark(active_sanctuary_id, active_sanctuary_snapshot)
			book.save()
			sanctuary_bookmark_saved.emit(active_sanctuary_id, active_sanctuary_snapshot)
	transition_to(UiState.EXPLORE_CALM, {"returned_from_sanctuary": active_sanctuary_id}, true)
	active_sanctuary_id = ""
	return outdoor_return_pose.duplicate(true)

func submit_workbench_result(workbench_id: String, result: Dictionary):
	# 契约 25：工作台只发回判定事件，由协调层决定后续业务结算与状态退回
	workbench_submitted.emit(workbench_id, result.duplicate(true))
	if bool(result.get("close_on_submit", true)):
		close_overlay()

func set_boss_drawer_open(opened: bool):
	if current_state == UiState.BOSS_BOARD:
		boss_timer_paused.emit(opened)

func update_accessibility(patch: Dictionary):
	if book == null:
		return
	var acc: Dictionary = book.accessibility()
	acc.merge(patch, true)
	book.sync_legacy_to_v2()
	book.save()
	accessibility_changed.emit(acc.duplicate(true))

func notify_world_flag(flag_name: String, value: bool = true):
	world_flag_changed.emit(flag_name, value)

func publish_hud_snapshot(snapshot: Dictionary):
	hud_snapshot_updated.emit(snapshot)

func handle_background_interrupt():
	# 契约 25 切后台保护：探索落盘、秘境刷新挂签、首领冻结计时、手册零副作用
	match current_state:
		UiState.EXPLORE_CALM, UiState.EXPLORE_TRACK:
			if book != null:
				book.save()
		UiState.SANCTUARY_ACTIVE:
			if book != null and active_sanctuary_id != "":
				book.save_sanctuary_bookmark(active_sanctuary_id, active_sanctuary_snapshot)
				book.save()
		UiState.BOSS_BOARD:
			boss_timer_paused.emit(true)
		UiState.WORKBENCH_OPEN:
			if book != null:
				book.save()
		UiState.HANDBOOK_OPEN:
			pass
	background_interrupted.emit(current_state)

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		handle_background_interrupt()
