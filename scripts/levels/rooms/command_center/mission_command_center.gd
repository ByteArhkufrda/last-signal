## Last Signal — mission tracker, command_center copy (2026-11-30).
## Copy of scripts/systems/mission.gd, plus (cc1) the destiny board:
## get_objectives() and the B key, the same contract as the other rooms'
## missions. The stage logic is unchanged; only current_text() speaks about
## this room's mission (the emergency message) instead of the towers. The
## board only works in the standalone launcher (the mission needs the
## room's Player as a sibling); in the reassembled level the corridor owns
## the single mission.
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

const DestinyBoard := preload("res://scripts/levels/rooms/command_center/destiny_board_command_center.gd")
## The destiny board's title (the board itself holds no room strings).
const BOARD_TITLE := "تابلوی سرنوشت — کنترل مرکزی"
## The room's objectives, in board order. "node" is the name of the puzzle
## node (group "puzzles") whose `solved` signal ticks the row.
const OBJECTIVES := [
	{"id": "transmitter", "title": "ترمیم فرستنده", "hint": "کابل‌ها رو به درگاه هم‌رنگشون وصل کن", "node": "Transmitter"},
	{"id": "antenna", "title": "تنظیم آنتن", "hint": "موج خودت رو روی موج هدف بیانداز", "node": "Antenna"},
	{"id": "emergency_message", "title": "ارسال پیام اضطراری", "hint": "پیام رو کامل کن و دکمه‌ی ارسال رو نگه دار", "node": "Message"},
]

var puzzles_solved: int = 0
var towers_active: int = 0
var is_complete: bool = false

## 0 = puzzles, 1 = towers, 2 = transmit, 3 = done.
var _stage: int = 0

var _player: CharacterBody2D = null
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


func _show_board_once() -> void:
	if _board_shown or _board == null:
		return
	_board_shown = true
	_open_board()


func _open_board() -> void:
	if _board == null:
		return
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


## The HUD's objective line: this room has no towers, its three puzzles ARE
## the mission (the emergency message), counted by puzzles_solved.
func current_text() -> String:
	if _stage == 0:
		return "هدف: ارسال پیام اضطراری (%d/3)" % puzzles_solved
	return "پیام اضطراری ارسال شد!"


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
