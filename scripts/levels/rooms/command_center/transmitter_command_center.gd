extends Node2D
## Last Signal — command_center transmitter panel (puzzle 1, cc1).
##
## The panel in the room: E next to it opens the popup with the cable
## puzzle (wires_command_center.gd). Nothing is needed to start it: it is
## the first of the room's three puzzles.
##
## Solving the puzzle emits `solved` (the wiring counts it in the mission
## through the group "puzzles"; the destiny board ticks its row through the
## node name "Transmitter").
##
## Same interactable interface as the other consoles of the game: group
## "interactable", interact_label / interact() / set_highlighted(), and an
## `interacted` signal with `message` for the wiring's HUD message. When
## there is no HUD (a bare room in a test) the panel also shows the message
## in a small bubble above itself.
##
## Closing the popup without solving gives a fresh layout next time (the
## popup base's progress_reset); solving is final.

signal solved
signal interacted(node: Node2D)

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/popup_command_center.tscn")
const WIRES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wires_command_center.gd")
const POPUP_TITLE := "ترمیم فرستنده"
const DONE_TEXT := "فرستنده درست شده"
const SOLVED_LABEL := "فرستنده سالمه"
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

@export var interact_label: String = "ترمیم فرستنده"
## Text the wiring shows in the HUD after `interacted`.
@export var message: String = ""
## The wiring reads these two when the puzzle is solved (group "puzzles").
@export var powers_tower: String = ""
@export var solved_message: String = "فرستنده درست شد! حالا آنتن رو تنظیم کن."

var is_solved: bool = false
var popup: CanvasLayer = null
var wires: Control = null
var bubble_left: float = 0.0

var _light: Polygon2D = null
var _bubble: Label = null


func _ready() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite.scale = Vector2.ONE * SPRITE_SCALE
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
		_say(DONE_TEXT)
		return
	open_puzzle()


## Opens the popup with the cables (built on first use). False when it is
## already open.
func open_puzzle() -> bool:
	_ensure_popup()
	return popup.open(POPUP_TITLE)


func set_highlighted(highlighted: bool) -> void:
	modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE


func _process(delta: float) -> void:
	if bubble_left > 0.0:
		bubble_left = maxf(0.0, bubble_left - delta)
		if bubble_left == 0.0 and _bubble != null:
			_bubble.visible = false


func _ensure_popup() -> void:
	if popup != null:
		return
	popup = POPUP_SCENE.instantiate()
	add_child(popup)
	wires = WIRES_SCRIPT.new()
	wires.name = "Wires"
	popup.content.add_child(wires)
	wires.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wires.reset()
	popup.direction_pressed.connect(func(direction: Vector2i) -> void: wires.handle_direction(direction))
	wires.completed.connect(func() -> void: popup.solve())
	popup.progress_reset.connect(func() -> void: wires.reset())
	popup.solved.connect(_on_popup_solved)


func _on_popup_solved() -> void:
	is_solved = true
	interact_label = SOLVED_LABEL
	_light.color = LIGHT_ON_COLOR
	solved.emit()


## Shows `text`: through the wiring's HUD message (interacted) and, when
## there is no HUD (a bare room), in the bubble above the panel.
func _say(text: String) -> void:
	message = text
	if _bubble != null:
		_bubble.text = text
		_bubble.visible = get_tree().get_first_node_in_group("hud") == null
		bubble_left = BUBBLE_TIME if _bubble.visible else 0.0
	interacted.emit(self)
