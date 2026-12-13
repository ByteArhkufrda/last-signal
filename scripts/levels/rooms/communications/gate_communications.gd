extends StaticBody2D
## Last Signal — communications gate (barrier inside the room).
##
## A dark metal door that the AI has shut across the hall: a solid slab
## (collision layer 1, like the walls) with seams and rivets, drawn with
## _draw only (no picture). In the middle of it sits a small lamp that shows
## the state of the task that opens it, in the same three states and colours
## as the task's own light (state_communications.gd): locked (steady red),
## ready (blinking amber), solved (steady green). The room gives the gate its
## `task` (the gate panel, the coolant panel, the core console); get_state()
## asks it. An open gate is always STATE_SOLVED.
##
## open() switches the collision off at once and plays the door: the two
## halves of the slab draw back into the walls at both ends of the hall
## (OPEN_TIME seconds, open_progress 0 -> 1) and a faint green line is left
## on the floor of the doorway. The animation changes only the drawing.
##
## The gate is NOT in wall_rects() and not in the nav grid: no robot path
## has to cross it, and the walls / doorway computation stay as they were.

const STATE: GDScript = preload("res://scripts/levels/rooms/communications/state_communications.gd")
## Sound (AudioManager name) when a gate opens.
const OPEN_SOUND := "hydraulic"

signal opened

const DOOR_COLOR := Color(0.09, 0.1, 0.13)
const DOOR_EDGE_COLOR := Color(0.2, 0.23, 0.28)
const GROOVE_COLOR := Color(0.03, 0.035, 0.05)
const GROOVE_LIGHT_COLOR := Color(0.2, 0.24, 0.3, 0.6)
const RIVET_COLOR := Color(0.28, 0.32, 0.38)
const HOUSING_COLOR := Color(0.05, 0.06, 0.08)
const HOUSING_EDGE_COLOR := Color(0.3, 0.34, 0.4)
## The seams of the door: a groove every GROOVE_STEP px from the top.
const GROOVE_STEP := 48.0
const RIVET_INSET := 3.0
const RIVET_RADIUS := 1.0
## The lamp housing and the lens (the door is 16 px wide).
const HOUSING_SIZE := Vector2(12, 22)
const LENS_SIZE := 6.0
const GLOW_RADIUS := 16.0
const GLOW_ALPHA := 0.3
## The line left on the floor of the doorway once the gate is open.
const TRACK_WIDTH := 2.0
const TRACK_ALPHA := 0.35
const OPEN_TIME := 0.9

## Size of the door; set by the room before add_child. The body's own
## position is its centre.
var size: Vector2 = Vector2(16, 176)
var is_open: bool = false
## The task that opens this gate (set by the room); null: the gate is only
## locked (closed) or solved (open).
var task: Node = null
## 0.0 closed .. 1.0 drawn back into the walls (the animation).
var open_progress: float = 0.0:
	set(value):
		open_progress = clampf(value, 0.0, 1.0)
		queue_redraw()
## Seconds since the gate was built (drives the ready blink).
var blink_time: float = 0.0
## The state the last complete drawing showed (-1: not drawn yet).
var drawn_state: int = -1

var _drawn_lamp: Color = Color(0, 0, 0, 0)


func _ready() -> void:
	collision_layer = 0 if is_open else 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	if is_open:
		open_progress = 1.0


func _process(delta: float) -> void:
	blink_time += delta
	var current: int = get_state()
	if current != drawn_state or lamp_color() != _drawn_lamp:
		queue_redraw()


## This gate's rect in the room's local coordinates.
func gate_rect() -> Rect2:
	return Rect2(position - size * 0.5, size)


## STATE_LOCKED, STATE_READY or STATE_SOLVED: what its task says; an open
## gate is solved.
func get_state() -> int:
	if is_open:
		return STATE.STATE_SOLVED
	if task != null and is_instance_valid(task) and task.has_method("get_state"):
		return int(task.get_state())
	return STATE.STATE_LOCKED


## The colour of the lamp now (the same as the task's own light).
func lamp_color() -> Color:
	return STATE.light_color(get_state(), blink_time)


## The two halves of the door that are still drawn, upper and lower, in the
## gate's own coordinates: they shrink towards the two ends of the hall as
## open_progress grows, and are gone at 1.0.
func leaf_rects() -> Array:
	var half_h: float = size.y * 0.5
	var leaf_h: float = half_h * (1.0 - open_progress)
	var upper := Rect2(-size.x * 0.5, -half_h, size.x, leaf_h)
	var lower := Rect2(-size.x * 0.5, half_h - leaf_h, size.x, leaf_h)
	return [upper, lower]


## Opens the gate for good. Safe to call twice.
func open() -> void:
	if is_open:
		return
	is_open = true
	collision_layer = 0
	_play_sound(OPEN_SOUND)
	if is_inside_tree():
		var tween: Tween = create_tween()
		tween.tween_property(self, "open_progress", 1.0, OPEN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		open_progress = 1.0
	opened.emit()


func _draw() -> void:
	var current: int = get_state()
	_drawn_lamp = lamp_color()
	for leaf in leaf_rects():
		_draw_leaf(leaf as Rect2)
	var half_h: float = size.y * 0.5
	if open_progress > 0.0:
		var track := Color(STATE.LIGHT_ON_COLOR.r, STATE.LIGHT_ON_COLOR.g, STATE.LIGHT_ON_COLOR.b, TRACK_ALPHA * open_progress)
		draw_line(Vector2(0, -half_h), Vector2(0, half_h), track, TRACK_WIDTH)
	if open_progress < 1.0:
		_draw_lamp(1.0 - open_progress, current)
	# Last: a drawing that stopped half way (a script error) never says it was done.
	drawn_state = current


## One half of the door: a dark slab, light edges, seams with a rivet at each
## side. The seams stand at the same places however far the door is open.
func _draw_leaf(rect: Rect2) -> void:
	if rect.size.y < 0.5:
		return
	draw_rect(rect, DOOR_COLOR)
	draw_line(Vector2(rect.position.x + 0.5, rect.position.y), Vector2(rect.position.x + 0.5, rect.end.y), DOOR_EDGE_COLOR, 1.0)
	draw_line(Vector2(rect.end.x - 0.5, rect.position.y), Vector2(rect.end.x - 0.5, rect.end.y), DOOR_EDGE_COLOR, 1.0)
	var top: float = -size.y * 0.5
	var k: int = ceili((rect.position.y - top) / GROOVE_STEP)
	while true:
		var y: float = top + GROOVE_STEP * float(k)
		if y >= rect.end.y:
			break
		draw_line(Vector2(rect.position.x + 2.0, y), Vector2(rect.end.x - 2.0, y), GROOVE_COLOR, 2.0)
		draw_line(Vector2(rect.position.x + 2.0, y + 1.5), Vector2(rect.end.x - 2.0, y + 1.5), GROOVE_LIGHT_COLOR, 1.0)
		draw_circle(Vector2(rect.position.x + RIVET_INSET, y + 5.0), RIVET_RADIUS, RIVET_COLOR)
		draw_circle(Vector2(rect.end.x - RIVET_INSET, y + 5.0), RIVET_RADIUS, RIVET_COLOR)
		k += 1


## The state lamp in the middle of the door: a dark housing with a square
## lens in the state colour and, while it is lit, a soft glow around it.
## `fade` (1.0 closed .. 0.0) goes down as the door draws back.
func _draw_lamp(fade: float, current: int) -> void:
	var housing := Rect2(-HOUSING_SIZE * 0.5, HOUSING_SIZE)
	draw_rect(housing, _faded(HOUSING_COLOR, fade))
	draw_rect(housing, _faded(HOUSING_EDGE_COLOR, fade), false, 1.0)
	var glow: Color = STATE.glow_color(current, blink_time)
	if glow.a > 0.0:
		draw_circle(Vector2.ZERO, GLOW_RADIUS, Color(glow.r, glow.g, glow.b, GLOW_ALPHA * fade))
	draw_rect(Rect2(Vector2.ONE * (-LENS_SIZE * 0.5), Vector2.ONE * LENS_SIZE), _faded(_drawn_lamp, fade))


func _faded(color: Color, fade: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * fade)


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe:
## without an AudioManager, or outside the tree, nothing happens.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
