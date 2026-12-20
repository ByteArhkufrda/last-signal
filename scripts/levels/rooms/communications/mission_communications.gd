## Last Signal — mission tracker, communications copy (2026-11-30).
## Copy of scripts/systems/mission.gd, plus (port step 1) the destiny
## board: get_objectives() and the B key, the same contract as the
## laboratory and medical_wing missions. The mission logic itself is
## unchanged. The board only works in the standalone launcher (the
## mission needs the room's Player as a sibling); in the reassembled
## level the corridor owns the single mission.
## Patch 11: the board also has a status page; get_room_status() reads the
## live room (the launcher's `room`) for it.
## Patch 12: the board's difficulty page tells the mission which level was
## picked; the mission stores it in difficulty_communications.gd (static).
extends Node
## Last Signal — Mission tracker (Phase 8).
##
## Three stages: restore power (solve 3 puzzles) → activate the 3
## communication towers → send the emergency transmission. Progress is
## counted regardless of order: a tower activated early still counts
## (checked in _check_advance), so the mission can never get stuck by
## doing things "too early". Completing the mission sets is_complete and
## emits mission_completed; the level shows the win screen (Phase 10),
## which pauses the game.

signal objective_completed(id: String)
signal mission_completed

const TOTAL_PUZZLES := 3
const TOTAL_TOWERS := 3

const DestinyBoard := preload("res://scripts/levels/rooms/communications/destiny_board_communications.gd")
const STATE: GDScript = preload("res://scripts/levels/rooms/communications/state_communications.gd")
const Difficulty := preload("res://scripts/levels/rooms/communications/difficulty_communications.gd")
## The destiny board's title (the board itself holds no room strings).
const BOARD_TITLE := "تابلوی سرنوشت — محوطه‌ی مخابرات"
## The room's objectives, in board order. "node" is the name of the puzzle
## node (group "puzzles") whose `solved` signal ticks the row.
const OBJECTIVES := [
	{"id": "gate_rings", "title": "هم‌ترازی حلقه‌های دروازه", "hint": "کارت دسترسی را بردار (E) و پنل دروازه را باز کن (E)", "node": "Panel"},
	{"id": "coolant_circuit", "title": "مدار خنک‌کننده", "hint": "با رادار (Q) تراشه‌ی مخفی را پیدا کن، بردار (E) و پنل خنک‌کننده را باز کن (E)", "node": "CoolantPanel"},
	{"id": "core_beat", "title": "ضرب‌آهنگ هسته", "hint": "دو پازل قبلی را حل کن، کنسول هسته را باز کن (E) و به هسته برس", "node": "CoreConsole"},
]

var puzzles_solved: int = 0
var towers_active: int = 0
var is_complete: bool = false

## 0 = puzzles, 1 = towers, 2 = transmit, 3 = done.
var _stage: int = 0

var _player: CharacterBody2D = null
## The room the launcher built (null when the level has none): the status page reads it.
var _room: Node2D = null
var _board: Control = null
var _board_shown: bool = false
## Puzzle node name -> true once that puzzle is solved.
var _done: Dictionary = {}


func _ready() -> void:
	var level := get_parent() as Node2D
	if level == null:
		return
	_player = level.get_node_or_null("Player") as CharacterBody2D
	if _player == null:
		return  # no Player to freeze: stay dormant, never crash
	_room = level.get("room") as Node2D
	_build_board()
	for puzzle in get_tree().get_nodes_in_group("puzzles"):
		if level.is_ancestor_of(puzzle) and puzzle.has_signal("solved"):
			puzzle.solved.connect(_on_puzzle_node_solved.bind(puzzle))
	call_deferred("_show_board_once")


## The destiny board's data contract: one row per objective, from live
## state (the board itself is a dumb view). {"id", "title", "hint", "done"}.
func get_objectives() -> Array:
	var rows: Array = []
	for row in OBJECTIVES:
		rows.append({"id": row["id"], "title": row["title"], "hint": row["hint"], "done": bool(_done.get(str(row["node"]), false))})
	return rows


## The status page's data, from the live room: the state of the three tasks
## (their get_state()), the crew logs read and in the room, and whether the
## core is open to touch or shut down. Without a room: all locked, no logs.
func get_room_status() -> Dictionary:
	var status := {
		"panel": STATE.STATE_LOCKED,
		"coolant": STATE.STATE_LOCKED,
		"console": STATE.STATE_LOCKED,
		"logs_read": 0,
		"logs_total": 0,
		"core_armed": false,
		"core_off": false,
	}
	if _room == null:
		return status
	status["panel"] = _task_state(str(OBJECTIVES[0]["node"]))
	status["coolant"] = _task_state(str(OBJECTIVES[1]["node"]))
	status["console"] = _task_state(str(OBJECTIVES[2]["node"]))
	status["logs_read"] = int(_room.get("logs_read"))
	status["logs_total"] = _room.find_children("CrewLog*", "", false, false).size()
	var core: Node = _room.get_node_or_null("Core")
	if core != null:
		status["core_armed"] = core.get("armed") == true
		status["core_off"] = core.get("shut_down") == true
	return status


## The get_state() of the task node called `node_name` in the room (locked
## when there is no such node).
func _task_state(node_name: String) -> int:
	if _room == null:
		return STATE.STATE_LOCKED
	var task: Node = _room.get_node_or_null(node_name)
	if task != null and task.has_method("get_state"):
		return int(task.get_state())
	return STATE.STATE_LOCKED


func is_board_open() -> bool:
	return _board != null and _board.visible


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	# B toggles the board. While a puzzle popup is open the tree is paused,
	# so this never runs and B does nothing there.
	if Input.is_action_just_pressed("destiny_board"):
		_toggle_board()


## The board: a layer-2 overlay (above the HUD, below the popup at 10),
## shown once on entry. Opening it freezes the player; closing unfreezes.
func _build_board() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DestinyBoardLayer"
	layer.layer = 2
	add_child(layer)
	_board = DestinyBoard.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.visible = false
	layer.add_child(_board)
	_board.closed.connect(_on_board_closed)
	_board.difficulty_chosen.connect(_on_difficulty_chosen)


## The board's difficulty page picked a level: the task scripts read it the
## next time they build a session or a start state.
func _on_difficulty_chosen(level: int) -> void:
	Difficulty.set_level(level)


func _show_board_once() -> void:
	if _board_shown or _board == null:
		return
	_board_shown = true
	_open_board()


func _open_board() -> void:
	if _board == null:
		return
	_board.set_status(get_room_status())
	_board.set_difficulty(Difficulty.level)
	_board.open(BOARD_TITLE, get_objectives())
	if _player != null:
		_player.input_frozen = true


func _close_board() -> void:
	if _board != null:
		_board.close()


func _toggle_board() -> void:
	if is_board_open():
		_close_board()
	else:
		_open_board()


func _on_board_closed() -> void:
	if _player != null:
		_player.input_frozen = false


func _on_puzzle_node_solved(puzzle: Node) -> void:
	_done[str(puzzle.name)] = true
	if _board != null:
		_board.refresh(get_objectives())
		_board.set_status(get_room_status())


func current_text() -> String:
	match _stage:
		0:
			return "هدف: وصل کردن برق — پازل‌ها را حل کن (%d/3)" % puzzles_solved
		1:
			# This room has no towers: with all three puzzles solved the AI is
			# off and the way on leads to the command center.
			return "هوش مصنوعی خاموش شد. برو به مرکز فرماندهی."
		2:
			return "هدف: ارسال سیگنال اضطراری"
		_:
			return "مأموریت کامل شد!"


## Current stage (0 = puzzles, 1 = towers, 2 = transmit, 3 = done).
## Used by the level for the contextual HUD hint.
func current_stage() -> int:
	return _stage


func on_puzzle_solved() -> void:
	puzzles_solved += 1
	_check_advance()


func on_tower_activated() -> void:
	towers_active += 1
	_check_advance()


func try_transmit() -> bool:
	if _stage != 2 or is_complete:
		return false
	is_complete = true
	_stage = 3
	mission_completed.emit()
	return true


func _check_advance() -> void:
	if _stage == 0 and puzzles_solved >= TOTAL_PUZZLES:
		_stage = 1
		objective_completed.emit("puzzles")
	elif _stage == 1 and towers_active >= TOTAL_TOWERS:
		_stage = 2
		objective_completed.emit("towers")
