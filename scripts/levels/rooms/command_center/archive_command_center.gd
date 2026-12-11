extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center research archive (cc7).
##
## A small server terminal that opens after the emergency message is sent.
## E opens the popup (logs_reader_command_center.gd) with three research
## logs. The player reads them in any order; a log counts the moment it is
## shown. Each new log raises the HUD counter («آرشیو تحقیقاتی رو بخون
## (۰/۳)») and when all three were seen the node says `logs_read`, its light
## turns green and the status line says so.
##
## Not a puzzle: the node is in group "interactable" only (never in
## "puzzles"), so the mission still counts three puzzles, the destiny board
## still has three rows and nothing is ticked when the logs are read. It
## stays locked until the node "Message" is solved (the order check of
## panel_command_center.gd): E then only says so and plays the error sound.
## The state of the light follows the logs, not `is_solved`: locked (red),
## ready (amber, blinking), read (green).
##
## The popup is the panel base's popup, but it is never "solved": the
## reader never emits `completed`, so it stays open until Esc and the logs
## can be read again. The title bar shows which log is on screen («۲/۳»).

## A log was seen for the first time; `count` logs have been seen.
signal log_seen(count: int)
## All three logs have been seen (emitted once).
signal logs_read

const READER_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/logs_reader_command_center.gd")
const POPUP_TITLE := "آرشیو تحقیقاتی"
const LOCKED_TEXT := "پایگاه داده قفله. اول پیام اضطراری رو بفرست."
const DONE_TEXT := "همه‌ی لاگ‌ها رو خوندی."
const SOLVED_LABEL := "خواندن دوباره‌ی لاگ‌ها"
const REQUIRES := "Message"
const STEP_TEXT := "۱/۳"

## True once all three logs have been seen.
var is_read: bool = false

var _reader_wired: bool = false


func _init() -> void:
	interact_label = "آرشیو تحقیقاتی"
	popup_title = POPUP_TITLE
	step_text = STEP_TEXT
	done_text = DONE_TEXT
	solved_label = SOLVED_LABEL
	locked_text = LOCKED_TEXT
	requires = REQUIRES
	look_kind = LOOK_SCRIPT.KIND_ARCHIVE


## How many logs have been seen (0 before the popup was ever opened).
func logs_seen() -> int:
	if puzzle == null:
		return 0
	return puzzle.seen_count()


## STATE_SOLVED once every log is read, STATE_READY while the message is
## sent and logs are left, STATE_LOCKED before the message is sent.
func get_state() -> int:
	if is_read:
		return STATE_SOLVED
	if is_unlocked():
		return STATE_READY
	return STATE_LOCKED


## Opens the popup (the base checks the lock) and shows the first log.
func open_puzzle() -> bool:
	var opened: bool = super()
	if opened:
		puzzle.show_current()
	return opened


func _ensure_popup() -> void:
	super()
	if _reader_wired or puzzle == null:
		return
	_reader_wired = true
	puzzle.index_changed.connect(_on_index_changed)
	puzzle.log_seen.connect(_on_log_seen)
	puzzle.all_read.connect(_on_all_read)


func _make_puzzle() -> Control:
	var reader: Control = READER_SCRIPT.new()
	reader.name = "Reader"
	return reader


func _on_index_changed(_index: int) -> void:
	step_text = puzzle.step_label()
	if popup != null:
		popup.step_text = step_text


func _on_log_seen(count: int) -> void:
	log_seen.emit(count)


func _on_all_read() -> void:
	is_read = true
	interact_label = solved_label
	refresh()
	logs_read.emit()
