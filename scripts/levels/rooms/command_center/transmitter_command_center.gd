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

## The cable puzzle (built with the popup, on first use).
var wires: Control = null


func _init() -> void:
	interact_label = POPUP_TITLE
	popup_title = POPUP_TITLE
	step_text = STEP_TEXT
	done_text = DONE_TEXT
	solved_label = SOLVED_LABEL
	solved_message = SOLVED_MESSAGE
	look_kind = LOOK_SCRIPT.KIND_TRANSMITTER


func _make_puzzle() -> Control:
	wires = WIRES_SCRIPT.new()
	wires.name = "Wires"
	return wires
