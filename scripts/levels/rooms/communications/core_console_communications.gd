extends Node2D
## Last Signal — communications core console (puzzle 3 and finale, port step 2).
## Ported from the core_chamber branch; the logic is unchanged.
##
## The console in the middle of the room. Until the first two puzzles are
## solved it only says "هسته قفل است". After both, E opens the popup with
## the heartbeat puzzle (beat_communications.gd); solving it starts the
## finale (finale_communications.gd: lights dim, shake, the AI's last
## message is typed out). When the finale ends the console emits
## `finale_done` (the room opens the third gate with it). It emits
## `solved` only later, from complete(), when the player reaches the core:
## the wiring counts that in the mission (3/3, group "puzzles") and the
## room emits core_shutdown.
##
## What it needs: add_requirement(node) for each earlier puzzle panel; a
## requirement counts as met when its `is_solved` is true. The room adds
## the gate panel and the coolant panel.
##
## Same interactable interface as the other panels: group "interactable",
## interact_label / interact() / set_highlighted(), and an `interacted`
## signal with `message` for the wiring's HUD message. Without a HUD (the
## standalone launcher) the message also shows in a bubble above the panel.
##
## Closing the popup without solving gives a fresh puzzle next time (the
## popup base's progress_reset); solving is final. find_player() is the
## same lookup as the other panels'.

## Look and states (patch 2): the object is drawn by its child "Look"
## (look_communications.gd, KIND_CONSOLE: a terminal with a screen) and shows one of three states from
## get_state() (state_communications.gd): locked (dim, steady red light),
## ready (ready once both earlier puzzles are solved: blinking amber light) and solved (steady
## green light). The minimap dots read `is_active` and `power_restored`.

signal solved
signal finale_done
signal interacted(node: Node2D)
signal denied
signal finale_started

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/popup_communications.tscn")
const BEAT_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/beat_communications.gd")
const FINALE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/finale_communications.gd")
const POPUP_TITLE := "ضرب‌آهنگ هسته (۳/۳)"
const LOCKED_TEXT := "هسته قفل است"
const DONE_TEXT := "هسته خاموش شده است"
const OPEN_TEXT := "دروازه‌ی سوم باز شد. به هسته نزدیک شو."
const GLITCH_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/glitch_communications.gd")
## The AI's message that breaks off, shown the first time this puzzle opens.
const GLITCH_TEXT := "نباید… نباید… ضربان… گوش نکن… [قطع شد]"
const SOLVED_LABEL := "کنسول خاموش است"
const BUBBLE_TIME := 2.5
const BUBBLE_SIZE := Vector2(180, 20)
const BUBBLE_OFFSET := Vector2(-90, -36)
const BUBBLE_FONT_SIZE := 11
const BUBBLE_BG := Color(0.05, 0.07, 0.1, 0.9)
const BUBBLE_COLOR := Color(1.0, 0.85, 0.5)
const STATE: GDScript = preload("res://scripts/levels/rooms/communications/state_communications.gd")
const LOOK_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/look_communications.gd")

@export var interact_label: String = "استفاده از کنسول هسته"
## Text the wiring shows in the HUD after `interacted`.
@export var message: String = LOCKED_TEXT
## The wiring reads these two when the puzzle is solved (group "puzzles").
@export var powers_tower: String = ""
@export var solved_message: String = "هسته خاموش شد."

## True from the end of the finale (the beat is solved, the gate is open).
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
## True once the player reached the core (the console's `solved` was sent).
var is_completed: bool = false
## The sound the wiring plays when this puzzle's `solved` is sent: none. It is
## sent at the moment the core shuts down, and the room plays that moment's
## own sound (communications.gd SHUTDOWN_SOUND); the wiring's chime would
## play on top of it.
var solved_sound: String = ""
var popup: CanvasLayer = null
var beat: Control = null
var finale: CanvasLayer = null
var bubble_left: float = 0.0
var glitch_shown: bool = false
var glitch: CanvasLayer = null
## Earlier puzzle panels that must be solved first.
var requirements: Array = []

var _fresh_needed: bool = true
var _finale_pending: bool = false
var _light: Polygon2D = null
var _look: Node2D = null
var _bubble: Label = null


func _ready() -> void:
	_look = LOOK_SCRIPT.new()
	_look.name = "Look"
	_look.kind = LOOK_SCRIPT.KIND_CONSOLE
	add_child(_look)
	var light_rect: Rect2 = LOOK_SCRIPT.LIGHT_RECTS[LOOK_SCRIPT.KIND_CONSOLE]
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


## The player of this console's own scene: the nearest ancestor that holds
## a player decides, so a stray player elsewhere in the tree (another level
## that is still loaded) is never mistaken for it. Same lookup as the
## other panels'.
func find_player() -> Node:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	var scope: Node = get_parent()
	while scope != null:
		for candidate in players:
			if scope.is_ancestor_of(candidate):
				return candidate
		scope = scope.get_parent()
	return null if players.is_empty() else players[0]


## An earlier puzzle panel that has to be solved before the core opens.
func add_requirement(node: Node) -> void:
	if node != null and not requirements.has(node):
		requirements.append(node)


## True when every requirement is solved (no requirement: unlocked).
func is_unlocked() -> bool:
	for node in requirements:
		if not is_instance_valid(node) or node.get("is_solved") != true:
			return false
	return true


## True from the end of the popup until the finale is over.
func finale_running() -> bool:
	return _finale_pending or (finale != null and finale.running)


func interact() -> void:
	if is_solved:
		_say(DONE_TEXT if is_completed else OPEN_TEXT)
		return
	if finale_running():
		return
	if not is_unlocked():
		_say(LOCKED_TEXT)
		_play_sound("error")
		denied.emit()
		return
	open_puzzle()


## Opens the popup with the heartbeat puzzle (built on first use). False
## when it is already open.
func open_puzzle() -> bool:
	_ensure_popup()
	if not popup.open(POPUP_TITLE):
		return false
	if _fresh_needed:
		_fresh_needed = false
		beat.reset()
	else:
		beat.begin_session()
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
## it is read, so it is always up to date). It is ready once both earlier puzzles are solved.
func get_state() -> int:
	return STATE.state_of(is_solved, is_unlocked())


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
	beat = BEAT_SCRIPT.new()
	beat.name = "Beat"
	popup.content.add_child(beat)
	beat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beat.completed.connect(func() -> void: popup.solve())
	popup.progress_reset.connect(_on_progress_reset)
	popup.closed.connect(_on_popup_closed)
	popup.solved.connect(_on_popup_solved)


func _ensure_finale() -> void:
	if finale != null:
		return
	finale = FINALE_SCRIPT.new()
	finale.name = "Finale"
	add_child(finale)
	finale.finished.connect(_on_finale_finished)


func _on_progress_reset() -> void:
	_fresh_needed = true


func _on_popup_solved() -> void:
	_finale_pending = true


## The finale starts once the popup has closed (and given the game back
## its previous paused state), so the two never fight over the pause.
func _on_popup_closed() -> void:
	if beat != null:
		beat.active = false
	if not _finale_pending:
		return
	_finale_pending = false
	_ensure_finale()
	var player: Node = find_player()
	var camera: Camera2D = null
	if player != null:
		camera = player.get_node_or_null("Camera2D") as Camera2D
	finale.start(camera)
	finale_started.emit()


func _on_finale_finished() -> void:
	is_solved = true
	interact_label = SOLVED_LABEL
	refresh()
	_say(OPEN_TEXT)
	finale_done.emit()


## Called by the room when the player reaches the core: only now the
## console counts as solved (once).
func complete() -> void:
	if is_completed or not is_solved:
		return
	is_completed = true
	solved.emit()


## Shows `text`: through the wiring's HUD message (interacted) and, when
## there is no HUD (standalone launcher), in the bubble above the console.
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
