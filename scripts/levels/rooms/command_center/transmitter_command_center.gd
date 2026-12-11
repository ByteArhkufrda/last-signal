extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center transmitter panel (puzzle 1, cc1; on the
## panel base since cc3).
##
## The panel in the room: E next to it opens the popup with the cable
## puzzle (wires_command_center.gd). Nothing is needed to start it: it is
## the first of the room's three puzzles, so it is never locked (ready, then
## solved).
##
## Solving the puzzle emits `solved` (the wiring counts it in the mission
## through the group "puzzles"; the destiny board ticks its row through the
## node name "Transmitter").
##
## The interactable interface, the popup, the bubble and the states come
## from panel_command_center.gd. Closing the popup without solving gives a
## fresh layout next time (the popup base's progress_reset); solving is
## final.

const WIRES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wires_command_center.gd")
const POPUP_TITLE := "ترمیم فرستنده"
const DONE_TEXT := "فرستنده درست شده"
const SOLVED_LABEL := "فرستنده سالمه"
const SOLVED_MESSAGE := "فرستنده درست شد! حالا آنتن رو تنظیم کن."
const STEP_TEXT := "۱/۳"
## The ship's name, written on the transmitter's body (cc8). The message
## console reads it (`ship_name`) for the first sentence of the message.
const SHIP_NAME := "ORION"
## What E says once the transmitter is repaired.
const NAME_TEXT := "روی بدنه‌ی فرستنده نوشته: %s"

## The cable puzzle (built with the popup, on first use).
var wires: Control = null
## The name on the transmitter's body.
var ship_name: String = SHIP_NAME


func _init() -> void:
	interact_label = POPUP_TITLE
	popup_title = POPUP_TITLE
	step_text = STEP_TEXT
	done_text = DONE_TEXT
	solved_label = SOLVED_LABEL
	solved_message = SOLVED_MESSAGE
	look_kind = LOOK_SCRIPT.KIND_TRANSMITTER


## Once repaired, every E reads the name on its body aloud (cc8).
func solved_text() -> String:
	return NAME_TEXT % ship_name


func _make_puzzle() -> Control:
	wires = WIRES_SCRIPT.new()
	wires.name = "Wires"
	return wires
