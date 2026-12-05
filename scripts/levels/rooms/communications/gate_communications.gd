extends StaticBody2D
## Last Signal — communications gate (barrier inside the room, port step 1).
##
## A solid bar (collision layer 1, like the walls) that closes off the
## east end of the room. open() is called when the gate-ring puzzle is
## solved: the collision is switched off at once and the bar fades out.
## Coded shapes only, no art.
##
## The gate is NOT in wall_rects() and not in the nav grid: no robot path
## has to cross it, and the walls / doorway computation stay as they were.

## Sound (AudioManager name) when a gate opens.
const OPEN_SOUND := "hydraulic"

signal opened

const BAR_COLOR := Color(0.62, 0.2, 0.22)
const EDGE_COLOR := Color(0.3, 0.1, 0.12)
const OPEN_ALPHA := 0.0
const FADE_TIME := 0.5

## Size of the bar; set by the room before add_child. The body's own
## position is its centre.
var size: Vector2 = Vector2(16, 176)
var is_open: bool = false

var _shape: CollisionShape2D = null
var _visual: Node2D = null


func _ready() -> void:
	collision_layer = 0 if is_open else 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	add_child(_shape)
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var half: Vector2 = size * 0.5
	var bar := Polygon2D.new()
	bar.polygon = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	bar.color = BAR_COLOR
	_visual.add_child(bar)
	var edge := Polygon2D.new()
	edge.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(-half.x + 3.0, -half.y),
		Vector2(-half.x + 3.0, half.y), Vector2(-half.x, half.y)])
	edge.color = EDGE_COLOR
	_visual.add_child(edge)
	if is_open:
		_visual.modulate.a = OPEN_ALPHA


## This gate's rect in the room's local coordinates.
func gate_rect() -> Rect2:
	return Rect2(position - size * 0.5, size)


## Opens the gate for good. Safe to call twice.
func open() -> void:
	if is_open:
		return
	is_open = true
	collision_layer = 0
	_play_sound(OPEN_SOUND)
	if _visual != null:
		create_tween().tween_property(_visual, "modulate:a", OPEN_ALPHA, FADE_TIME)
	opened.emit()


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe:
## without an AudioManager, or outside the tree, nothing happens.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
