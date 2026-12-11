extends Node2D
## Last Signal — command_center panel base (cc2, looks and states cc3).
##
## What the antenna panel, the message console and the navigation display
## share: the interactable interface of the game (group "interactable",
## interact_label / interact() / set_highlighted(), an `interacted` signal
## with `message` for the wiring's HUD message), a small bubble above the
## object for a bare room without HUD, and, for the two puzzle panels, the
## popup with a puzzle inside it.
##
## A subclass sets its texts in _init() and, when it is a puzzle panel,
## returns the puzzle widget from _make_puzzle(). The widget must have
## reset(), handle_direction(Vector2i) and a `completed` signal; this base
## wires it into the popup the same way the transmitter panel does.
##
## Order: a panel with `requires` set (the name of a sibling puzzle node)
## refuses to open until that sibling is solved. The check lives in
## open_puzzle(), so there is no way in that skips it. When the sibling is
## missing the panel stays shut.
##
## Solving emits `solved` (the wiring counts it in the mission through the
## group "puzzles"; the destiny board ticks its row through the node name).
## Closing the popup without solving gives a fresh puzzle next time; solving
## is final.
##
## Popup look (cc5): the panel gives the popup its step number (`step_text`,
## "۱/۳" .. "۳/۳") and, when the puzzle has a `popup_hint`, that hint line.
##
## Sound (cc4, sfx_command_center.gd): a locked panel says error, an opened
## popup calls puzzle_panel_opened and a closed one puzzle_panel_closed. The
## chime for a solved puzzle comes from the room's wiring, not from here.
##
## Minimap (cc8): the minimap draws a task as a dot by two properties,
## worked out from get_state() each time they are read (nothing runs every
## frame for them): `is_active` (done: green) and `power_restored` (it is its
## turn: amber); locked, both are false (grey).
##
## Look (cc3): the object is drawn by the child "Look"
## (look_command_center.gd, kind = `look_kind`), and a puzzle panel shows one
## of three states, from get_state():
##   STATE_LOCKED  the puzzle before it is not solved: the object is dim and
##                 the status light ("Light") is a steady red,
##   STATE_READY   it can be opened: the light blinks amber,
##   STATE_SOLVED  done: the light is a steady green.
## refresh() brings the light and the look up to date; it runs every frame
## (so the lock opens the moment the sibling is solved) and right after the
## panel is solved. The panel without a light (the display) has no state.

signal solved
signal interacted(node: Node2D)

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/popup_command_center.tscn")
const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")
const LOOK_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/look_command_center.gd")
const STATE_LOCKED := 0
const STATE_READY := 1
const STATE_SOLVED := 2
## One blink of the ready light takes this long (lit for the first half).
const BLINK_PERIOD := 1.0
const BUBBLE_TIME := 2.5
const BUBBLE_SIZE := Vector2(150, 20)
const BUBBLE_OFFSET := Vector2(-75, -36)
const BUBBLE_FONT_SIZE := 11
const BUBBLE_BG := Color(0.05, 0.07, 0.1, 0.9)
const BUBBLE_COLOR := Color(1.0, 0.85, 0.5)
## Locked: a steady red light.
const LIGHT_OFF_COLOR := Color(0.85, 0.15, 0.15)
## Ready: the light blinks between these two.
const LIGHT_READY_COLOR := Color(1.0, 0.75, 0.25)
const LIGHT_BLINK_OFF_COLOR := Color(0.3, 0.22, 0.08)
## Solved: a steady green light.
const LIGHT_ON_COLOR := Color(0.2, 0.9, 0.3)
## The solved light turns this much towards white at the top of a pulse.
const LIGHT_PULSE_MIX := 0.6
const HIGHLIGHT_COLOR := Color(1.5, 1.4, 0.7)

## Text of the prompt over the object.
var interact_label: String = ""
## Text the wiring shows in the HUD after `interacted`.
var message: String = ""
## The wiring reads these two when the puzzle is solved (group "puzzles").
var powers_tower: String = ""
var solved_message: String = ""
## Name of the sibling puzzle that must be solved first ("" = none).
var requires: String = ""
var popup_title: String = ""
## Step number the popup shows in its title bar (for example "۱/۳").
var step_text: String = ""
var locked_text: String = ""
var done_text: String = ""
var solved_label: String = ""
## False for an object without the little status light (the display).
var has_light: bool = true
## Which drawing the Look child makes (look_command_center.gd KIND_*).
var look_kind: String = LOOK_SCRIPT.KIND_TRANSMITTER
## 0.0 .. 1.0: how strongly the solved object glows (the antenna while it
## sends); see antenna_command_center.gd.
var pulse: float = 0.0
## Seconds since the panel was built (drives the blink).
var blink_time: float = 0.0

var is_solved: bool = false
## Minimap (cc8): true when the task is done (STATE_SOLVED).
var is_active: bool:
	get:
		return get_state() == STATE_SOLVED
## Minimap (cc8): true when it is this task's turn (STATE_READY).
var power_restored: bool:
	get:
		return get_state() == STATE_READY
var popup: CanvasLayer = null
var puzzle: Control = null
var bubble_left: float = 0.0

var _light: Polygon2D = null
var _look: Node2D = null
var _bubble: Label = null


func _ready() -> void:
	_look = LOOK_SCRIPT.new()
	_look.name = "Look"
	_look.kind = look_kind
	add_child(_look)
	if has_light:
		var light_rect: Rect2 = LOOK_SCRIPT.LIGHT_RECTS[look_kind]
		_light = Polygon2D.new()
		_light.name = "Light"
		_light.polygon = PackedVector2Array([light_rect.position, Vector2(light_rect.end.x, light_rect.position.y), light_rect.end, Vector2(light_rect.position.x, light_rect.end.y)])
		_light.color = LIGHT_OFF_COLOR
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


func interact() -> void:
	if is_solved:
		_say(solved_text())
		return
	open_puzzle()


## What E says once the puzzle is solved (cc8): `done_text`, unless the
## object has a fact to give (the transmitter's name, the antenna's channel).
func solved_text() -> String:
	return done_text


## True when the puzzle that has to come first is solved (or none is
## needed). A named sibling that does not exist keeps the panel shut.
func is_unlocked() -> bool:
	if requires == "":
		return true
	var parent := get_parent()
	if parent == null:
		return false
	var other := parent.get_node_or_null(requires)
	if other == null:
		return false
	return other.get("is_solved") == true


## Opens the popup with the puzzle (built on first use). False when the
## panel is already solved, when the puzzle before it is not solved yet
## (it says so), or when the popup is already open.
func open_puzzle() -> bool:
	if is_solved:
		return false
	if not is_unlocked():
		_say(locked_text)
		SFX.play(self, SFX.SOUND_ERROR)
		return false
	_ensure_popup()
	var opened: bool = popup.open(popup_title)
	if opened:
		SFX.panel_opened(self)
	return opened


func set_highlighted(highlighted: bool) -> void:
	modulate = HIGHLIGHT_COLOR if highlighted else Color.WHITE


func _process(delta: float) -> void:
	blink_time += delta
	if bubble_left > 0.0:
		bubble_left = maxf(0.0, bubble_left - delta)
		if bubble_left == 0.0 and _bubble != null:
			_bubble.visible = false
	refresh()


## STATE_SOLVED, STATE_READY or STATE_LOCKED right now (worked out from the
## puzzle before it, so it is always up to date).
func get_state() -> int:
	if is_solved:
		return STATE_SOLVED
	if is_unlocked():
		return STATE_READY
	return STATE_LOCKED


## True in the lit half of the ready blink.
func blink_is_on() -> bool:
	return fmod(blink_time, BLINK_PERIOD) < BLINK_PERIOD * 0.5


## The colour the status light has now: steady red (locked), blinking amber
## (ready) or steady green (solved; towards white while it pulses).
func light_color() -> Color:
	var current := get_state()
	if current == STATE_SOLVED:
		if pulse <= 0.0:
			return LIGHT_ON_COLOR
		return LIGHT_ON_COLOR.lerp(Color.WHITE, LIGHT_PULSE_MIX * pulse)
	if current == STATE_READY:
		return LIGHT_READY_COLOR if blink_is_on() else LIGHT_BLINK_OFF_COLOR
	return LIGHT_OFF_COLOR


## The glow around the object: none when locked or in the dark half of the
## blink, amber (ready) or green (solved) otherwise.
func glow_color() -> Color:
	var current := get_state()
	if current == STATE_SOLVED:
		return LIGHT_ON_COLOR
	if current == STATE_READY and blink_is_on():
		return LIGHT_READY_COLOR
	return Color(0, 0, 0, 0)


## Brings the status light and the drawing up to date with get_state().
func refresh() -> void:
	if not has_light:
		return
	if _light != null:
		_light.color = light_color()
	if _look != null:
		_look.show_state(get_state(), glow_color(), pulse)


## The puzzle widget of a puzzle panel (a Control with reset(),
## handle_direction() and a `completed` signal). Subclasses override.
func _make_puzzle() -> Control:
	return null


func _ensure_popup() -> void:
	if popup != null:
		return
	popup = POPUP_SCENE.instantiate()
	add_child(popup)
	popup.step_text = step_text
	puzzle = _make_puzzle()
	var hint: Variant = puzzle.get("popup_hint")
	if hint is String and hint != "":
		popup.hint_text = hint
	popup.content.add_child(puzzle)
	puzzle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	puzzle.reset()
	popup.direction_pressed.connect(func(direction: Vector2i) -> void: puzzle.handle_direction(direction))
	puzzle.completed.connect(func() -> void: popup.solve())
	popup.progress_reset.connect(func() -> void: puzzle.reset())
	popup.solved.connect(_on_popup_solved)
	popup.closed.connect(func() -> void: SFX.panel_closed(self))


func _on_popup_solved() -> void:
	is_solved = true
	interact_label = solved_label
	refresh()
	solved.emit()


## Shows `text`: through the wiring's HUD message (interacted) and, when
## there is no HUD (a bare room), in the bubble above the object.
func _say(text: String) -> void:
	message = text
	if _bubble != null:
		_bubble.text = text
		_bubble.visible = get_tree().get_first_node_in_group("hud") == null
		bubble_left = BUBBLE_TIME if _bubble.visible else 0.0
	interacted.emit(self)
