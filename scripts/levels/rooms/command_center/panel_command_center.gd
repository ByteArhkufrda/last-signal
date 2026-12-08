extends Node2D
## Last Signal — command_center panel base (cc2).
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

signal solved
signal interacted(node: Node2D)

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/popup_command_center.tscn")
const BUBBLE_TIME := 2.5
const BUBBLE_SIZE := Vector2(150, 20)
const BUBBLE_OFFSET := Vector2(-75, -36)
const BUBBLE_FONT_SIZE := 11
const BUBBLE_BG := Color(0.05, 0.07, 0.1, 0.9)
const BUBBLE_COLOR := Color(1.0, 0.85, 0.5)
const LIGHT_OFF_COLOR := Color(0.9, 0.2, 0.2)
const LIGHT_ON_COLOR := Color(0.2, 0.9, 0.3)
## The world is 3x the old room scale: the 16x16 panel sprite and its
## status light are drawn this much bigger.
const SPRITE_SCALE := 2.0
const LIGHT_RECT := Rect2(3, -6, 4, 4)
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
var locked_text: String = ""
var done_text: String = ""
var solved_label: String = ""
## False for an object without the little status light (the display).
var has_light: bool = true

var is_solved: bool = false
var popup: CanvasLayer = null
var puzzle: Control = null
var bubble_left: float = 0.0

var _light: Polygon2D = null
var _bubble: Label = null


func _ready() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite.scale = Vector2.ONE * SPRITE_SCALE
	if has_light:
		var light_rect := Rect2(LIGHT_RECT.position * SPRITE_SCALE, LIGHT_RECT.size * SPRITE_SCALE)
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


func interact() -> void:
	if is_solved:
		_say(done_text)
		return
	open_puzzle()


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
		return false
	_ensure_popup()
	return popup.open(popup_title)


func set_highlighted(highlighted: bool) -> void:
	modulate = HIGHLIGHT_COLOR if highlighted else Color.WHITE


func _process(delta: float) -> void:
	if bubble_left > 0.0:
		bubble_left = maxf(0.0, bubble_left - delta)
		if bubble_left == 0.0 and _bubble != null:
			_bubble.visible = false


## The puzzle widget of a puzzle panel (a Control with reset(),
## handle_direction() and a `completed` signal). Subclasses override.
func _make_puzzle() -> Control:
	return null


func _ensure_popup() -> void:
	if popup != null:
		return
	popup = POPUP_SCENE.instantiate()
	add_child(popup)
	puzzle = _make_puzzle()
	popup.content.add_child(puzzle)
	puzzle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	puzzle.reset()
	popup.direction_pressed.connect(func(direction: Vector2i) -> void: puzzle.handle_direction(direction))
	puzzle.completed.connect(func() -> void: popup.solve())
	popup.progress_reset.connect(func() -> void: puzzle.reset())
	popup.solved.connect(_on_popup_solved)


func _on_popup_solved() -> void:
	is_solved = true
	interact_label = solved_label
	if _light != null:
		_light.color = LIGHT_ON_COLOR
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
