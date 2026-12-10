extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center message console (puzzle 3, cc2).
##
## E next to it opens the popup where the emergency message is put together
## and sent (compose_command_center.gd). The antenna has to be tuned first:
## until the node "Antenna" is solved the console only says so
## (panel_command_center.gd keeps that order in open_puzzle()).
##
## Solving this puzzle is the end of the room: the node emits `solved` (the
## wiring counts it and the mission completes) and then `signal_sent`, which
## the room passes on as its own `signal_sent`.

signal signal_sent

const COMPOSE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/compose_command_center.gd")
const POPUP_TITLE := "پیام اضطراری"
const DONE_TEXT := "پیام رفته. حالا فقط باید منتظر بمونیم."
const SOLVED_LABEL := "پیام فرستاده شد"
const LOCKED_TEXT := "فرستنده هنوز آماده نیست. اول آنتن رو تنظیم کن."
const SOLVED_MESSAGE := "پیام اضطراری ارسال شد!"
const REQUIRES := "Antenna"
const STEP_TEXT := "۳/۳"


func _init() -> void:
	interact_label = "ارسال پیام اضطراری"
	popup_title = POPUP_TITLE
	step_text = STEP_TEXT
	done_text = DONE_TEXT
	solved_label = SOLVED_LABEL
	locked_text = LOCKED_TEXT
	solved_message = SOLVED_MESSAGE
	requires = REQUIRES
	look_kind = LOOK_SCRIPT.KIND_MESSAGE


func _on_popup_solved() -> void:
	super()
	signal_sent.emit()


func _make_puzzle() -> Control:
	var compose: Control = COMPOSE_SCRIPT.new()
	compose.name = "Compose"
	return compose
