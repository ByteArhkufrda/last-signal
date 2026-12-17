extends Node2D
## Last Signal — communications coolant panel (puzzle 2, port step 2).
## Ported from the core_chamber branch; the logic is unchanged.
##
## Same pattern as the gate panel (panel_communications.gd), for the core
## coolant circuit: E next to it opens the popup with the pipe puzzle
## (pipes_communications.gd). It needs the regulator chip: the player's
## inventory must hold REQUIRED_ITEM ("coolant_chip", a hidden chip that a
## radar pulse reveals and E picks up). Without it the panel only says
## "تراشه‌ی تنظیم‌کننده لازم است". The chip is kept after use, so closing
## the popup never costs it.
##
## Solving the puzzle emits `solved` (the wiring counts it in the mission
## through the group "puzzles"); the room then opens the second gate.
##
## Same interactable interface as the other panels: group "interactable",
## interact_label / interact() / set_highlighted(), and an `interacted`
## signal with `message` for the wiring's HUD message. Without a HUD (the
## standalone launcher) the message also shows in a bubble above the panel.
##
## Closing the popup without solving gives a fresh puzzle next time (the popup
## base's progress_reset); the AI's clock starts again with its grace each time
## the popup opens (pipes_communications.gd); solving is final.

## Look and states (patch 2): the object is drawn by its child "Look"
## (look_communications.gd, KIND_COOLANT: a pipe with a valve) and shows one of three states from
## get_state() (state_communications.gd): locked (dim, steady red light),
## ready (ready once the gate panel is solved and the player carries the chip: blinking amber light) and solved (steady
## green light). The minimap dots read `is_active` and `power_restored`.

signal solved
signal interacted(node: Node2D)
signal denied

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/popup_communications.tscn")
const PIPES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/pipes_communications.gd")
const REQUIRED_ITEM := "coolant_chip"
const POPUP_TITLE := "مدار خنک‌کننده‌ی هسته (۲/۳)"
const DENIED_TEXT := "تراشه لازم است — رادار (Q) را بزن"
const DONE_TEXT := "مدار خنک‌کننده فعال است"
const GLITCH_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/glitch_communications.gd")
## The AI's message that breaks off, shown the first time this puzzle opens.
const GLITCH_TEXT := "خنک‌کننده… بسته‌ست… هسته… داغ می‌شه… نذار… [قطع شد]"
const SOLVED_LABEL := "پنل فعال است"
const BUBBLE_TIME := 2.5
const BUBBLE_SIZE := Vector2(180, 20)
const BUBBLE_OFFSET := Vector2(-90, -36)
const BUBBLE_FONT_SIZE := 11
const BUBBLE_BG := Color(0.05, 0.07, 0.1, 0.9)
const BUBBLE_COLOR := Color(1.0, 0.85, 0.5)
const STATE: GDScript = preload("res://scripts/levels/rooms/communications/state_communications.gd")
const LOOK_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/look_communications.gd")

@export var interact_label: String = "استفاده از پنل خنک‌کننده"
## Text the wiring shows in the HUD after `interacted`.
@export var message: String = DENIED_TEXT
## The wiring reads these two when the puzzle is solved (group "puzzles").
@export var powers_tower: String = ""
@export var solved_message: String = "پازل حل شد! دروازه‌ی دوم باز شد."

var is_solved: bool = false
## Seconds since the object was built (drives the ready blink).
var blink_time: float = 0.0
## Minimap: true when the task is done (STATE_SOLVED).
var is_active: bool:
	get:
		return get_state() == STATE.STATE_SOLVED
## Minimap: true when it is this task's turn (STATE_READY).
var power_restored: bool:
	get:
		return get_state() == STATE.STATE_READY
var popup: CanvasLayer = null
var pipes: Control = null
var bubble_left: float = 0.0
var glitch_shown: bool = false
var glitch: CanvasLayer = null

var _fresh_needed: bool = true
var _light: Polygon2D = null
var _look: Node2D = null
var _bubble: Label = null


func _ready() -> void:
	_look = LOOK_SCRIPT.new()
	_look.name = "Look"
	_look.kind = LOOK_SCRIPT.KIND_COOLANT
	add_child(_look)
	var light_rect: Rect2 = LOOK_SCRIPT.LIGHT_RECTS[LOOK_SCRIPT.KIND_COOLANT]
	_light = Polygon2D.new()
	_light.name = "Light"
	_light.polygon = PackedVector2Array([light_rect.position, Vector2(light_rect.end.x, light_rect.position.y), light_rect.end, Vector2(light_rect.position.x, light_rect.end.y)])
	_light.color = STATE.LIGHT_OFF_COLOR
	add_child(_light)
	_bubble = Label.new()
	_bubble.name = "Bubble"
	_bubble.text_direction = Control.TEXT_DIRECTION_RTL
	_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_font_size_override("font_size", BUBBLE_FONT_SIZE)
	_bubble.add_theme_color_override("font_color", BUBBLE_COLOR)
	var style := StyleBoxFlat.new()
	style.bg_color = BUBBLE_BG
	style.set_corner_radius_all(3)
	_bubble.add_theme_stylebox_override("normal", style)
	_bubble.position = BUBBLE_OFFSET
	_bubble.size = BUBBLE_SIZE
	_bubble.z_index = 10
	_bubble.visible = false
	add_child(_bubble)
	refresh()


## The player of this panel's own scene: the nearest ancestor that holds a
## player decides, so a stray player elsewhere in the tree (another level
## that is still loaded) is never mistaken for it. With one player in the
## game this is simply that player. Same lookup as the gate panel's.
func find_player() -> Node:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	var scope: Node = get_parent()
	while scope != null:
		for candidate in players:
			if scope.is_ancestor_of(candidate):
				return candidate
		scope = scope.get_parent()
	return null if players.is_empty() else players[0]


## True when the player carries the regulator chip.
func has_chip() -> bool:
	var player: Node = find_player()
	if player == null:
		return false
	var inventory: Variant = player.get("inventory")
	if not (inventory is Dictionary):
		return false
	return int((inventory as Dictionary).get(REQUIRED_ITEM, 0)) > 0


func interact() -> void:
	if is_solved:
		_say(DONE_TEXT)
		return
	if not has_chip():
		_say(DENIED_TEXT)
		_play_sound("error")
		denied.emit()
		return
	open_puzzle()


## Opens the popup with the pipes (built on first use). False when it is
## already open.
func open_puzzle() -> bool:
	_ensure_popup()
	if not popup.open(POPUP_TITLE):
		return false
	if _fresh_needed:
		_fresh_needed = false
		pipes.reset()
	else:
		pipes.begin_session()
	_play_glitch()
	return true


## The AI's message that breaks off, once: in the banner above the popup (the
## popup hides the bubble and the HUD) and as the usual bubble / HUD message.
func _play_glitch() -> void:
	if glitch_shown:
		return
	glitch_shown = true
	if glitch == null:
		glitch = GLITCH_SCRIPT.new()
		glitch.name = "Glitch"
		add_child(glitch)
	glitch.show_text(GLITCH_TEXT)
	_say(GLITCH_TEXT)


## STATE_SOLVED, STATE_READY or STATE_LOCKED right now (worked out each time
## it is read, so it is always up to date). It is ready once the gate panel is solved and the player carries the regulator chip.
func get_state() -> int:
	return STATE.state_of(is_solved, _gate_panel_done() and has_chip())


## True when the gate panel (the puzzle before this one) is solved. A room
## without that panel does not hold the coolant panel back.
func _gate_panel_done() -> bool:
	var parent: Node = get_parent()
	if parent == null:
		return true
	var other: Node = parent.get_node_or_null("Panel")
	return other == null or other.get("is_solved") == true


## Brings the status light and the drawing up to date with get_state().
func refresh() -> void:
	var current: int = get_state()
	if _light != null:
		_light.color = STATE.light_color(current, blink_time)
	if _look != null:
		_look.show_state(current, STATE.glow_color(current, blink_time))


func set_highlighted(highlighted: bool) -> void:
	modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE


func _process(delta: float) -> void:
	blink_time += delta
	refresh()
	if bubble_left > 0.0:
		bubble_left = maxf(0.0, bubble_left - delta)
		if bubble_left == 0.0 and _bubble != null:
			_bubble.visible = false


func _ensure_popup() -> void:
	if popup != null:
		return
	popup = POPUP_SCENE.instantiate()
	add_child(popup)
	pipes = PIPES_SCRIPT.new()
	pipes.name = "Pipes"
	popup.content.add_child(pipes)
	pipes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.direction_pressed.connect(func(direction: Vector2i) -> void: pipes.handle_direction(direction))
	pipes.completed.connect(func() -> void: popup.solve())
	popup.progress_reset.connect(_on_progress_reset)
	popup.closed.connect(_on_popup_closed)
	popup.solved.connect(_on_popup_solved)


func _on_progress_reset() -> void:
	_fresh_needed = true


func _on_popup_closed() -> void:
	if pipes != null:
		pipes.active = false


func _on_popup_solved() -> void:
	is_solved = true
	interact_label = SOLVED_LABEL
	refresh()
	solved.emit()


## Shows `text`: through the wiring's HUD message (interacted) and, when
## there is no HUD (standalone launcher), in the bubble above the panel.
func _say(text: String) -> void:
	message = text
	if _bubble != null:
		_bubble.text = text
		_bubble.visible = get_tree().get_first_node_in_group("hud") == null
		bubble_left = BUBBLE_TIME if _bubble.visible else 0.0
	interacted.emit(self)


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
