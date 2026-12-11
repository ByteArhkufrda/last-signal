extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center message console (puzzle 3, cc2).
##
## E next to it opens the popup where the emergency message is put together
## and sent (compose_command_center.gd). The antenna has to be tuned first:
## until the node "Antenna" is solved the console only says so
## (panel_command_center.gd keeps that order in open_puzzle()).
##
## The three sentences of the message hold three facts from three objects
## (cc6, cc8): the ship's name from the sibling "Transmitter" (`ship_name`),
## the position from the sibling "NavDisplay" (`sector_code`) and the channel
## from the sibling "Antenna" (`channel`). The console reads them each time
## the popup opens; with a missing object (the full level) the message uses
## that fact's own fixed default, so it can still be finished.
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
const SOLVED_MESSAGE := "پیام ارسال شد! حالا فقط باید منتظر بمونیم."
const REQUIRES := "Antenna"
## The sibling that shows the ship's position.
const NAV_NODE := "NavDisplay"
## The siblings that give the ship's name and the channel (cc8).
const TRANSMITTER_NODE := "Transmitter"
const ANTENNA_NODE := "Antenna"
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


## The code the navigation display shows, or "" when there is no display
## (or it has no code): the message then uses its default.
func display_code() -> String:
	var parent := get_parent()
	if parent == null:
		return ""
	var nav := parent.get_node_or_null(NAV_NODE)
	if nav == null:
		return ""
	var code: Variant = nav.get("sector_code")
	return code if code is String else ""


## The ship's name written on the transmitter, or "" when there is no
## transmitter (the message then uses its default).
func transmitter_name() -> String:
	var parent := get_parent()
	if parent == null:
		return ""
	var transmitter := parent.get_node_or_null(TRANSMITTER_NODE)
	if transmitter == null:
		return ""
	var text: Variant = transmitter.get("ship_name")
	return text if text is String else ""


## The antenna's channel, or 0 when there is no antenna (the message then
## uses its default).
func antenna_channel() -> int:
	var parent := get_parent()
	if parent == null:
		return 0
	var antenna := parent.get_node_or_null(ANTENNA_NODE)
	if antenna == null:
		return 0
	var number: Variant = antenna.get("channel")
	return number if number is int else 0


## Gives the message its three facts first (the transmitter's name, the
## display's code, the antenna's channel), then opens as usual. They are
## only changed while the popup is closed (never swapped under the player's
## hands).
func open_puzzle() -> bool:
	if is_solved or not is_unlocked():
		return super()
	_ensure_popup()
	if not popup.is_open:
		puzzle.set_facts(transmitter_name(), display_code(), antenna_channel())
	return super()


func _on_popup_solved() -> void:
	super()
	signal_sent.emit()


func _make_puzzle() -> Control:
	var compose: Control = COMPOSE_SCRIPT.new()
	compose.name = "Compose"
	return compose
