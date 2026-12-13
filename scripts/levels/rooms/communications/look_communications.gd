extends Node2D
## Last Signal — communications task objects' look (patch 2).
##
## What the three task objects of the room look like: drawn with _draw only
## (no picture files), one node, three `kind`s:
##   "gate"     the gate-ring panel: a lock with three rings, each with a gap.
##              The gaps are scattered until the puzzle is solved, then they
##              all stand under the marker and a beam goes through them,
##   "coolant"  the coolant panel: a pipe with flanges, a branch and a valve
##              wheel on a mounting plate; the coolant runs in it once solved,
##   "console"  the core console: a terminal with a monitor and a key deck;
##              the monitor shows a heartbeat line, which goes flat once solved.
## The state (STATE_LOCKED dim, STATE_READY normal with a blinking amber glow,
## STATE_SOLVED bright with a green glow) comes from the object through
## show_state(); the status light is the object's own "Light" polygon, in
## LIGHT_RECTS. The card, the chip and the crew logs draw themselves.
##
## Footprint: every shape stays inside BOUNDS (about 42 x 42 px around the
## origin, the old 16x16 sprite scaled 2x was 32 x 32), so the room's spacing
## rules (40 px from walls and bars, 100 px between spots) still hold.

const STATE: GDScript = preload("res://scripts/levels/rooms/communications/state_communications.gd")
const KIND_GATE := "gate"
const KIND_COOLANT := "coolant"
const KIND_CONSOLE := "console"

## How dark a locked object is drawn (1.0 = normal).
const LOCKED_DIM := 0.45
const BODY_COLOR := Color(0.16, 0.2, 0.27)
const BODY_EDGE_COLOR := Color(0.38, 0.48, 0.58)
const BODY_DARK_COLOR := Color(0.09, 0.11, 0.15)
const SCREEN_COLOR := Color(0.03, 0.06, 0.09)
const SHADOW_COLOR := Color(0, 0, 0, 0.3)
const READY_COLOR := Color(1.0, 0.75, 0.25)
const READY_OFF_COLOR := Color(0.3, 0.22, 0.08)
const SOLVED_COLOR := Color(0.3, 1.0, 0.45)
const RING_COLOR := Color(0.5, 0.62, 0.75)
const RING_SOLVED_COLOR := Color(0.35, 0.8, 0.6)
const PIPE_COLOR := Color(0.36, 0.44, 0.5)
const PIPE_EDGE_COLOR := Color(0.55, 0.66, 0.72)
const LIQUID_COLOR := Color(0.1, 0.9, 0.95)
const HEART_COLOR := Color(0.9, 0.25, 0.25)

## The farthest every shape reaches (checked by the tests).
const BOUNDS := Rect2(-21, -21, 42, 42)
const SHADOW_RECT := Rect2(-19, 14, 38, 6)
const GLOW_RADIUS := 26.0
const GLOW_CENTER := Vector2(0, -2)
const GLOW_ALPHA := 0.1
## Where each object's status light sits (the object's "Light" polygon).
const LIGHT_RECTS := {
	"gate": Rect2(10, -13, 5, 5),
	"coolant": Rect2(10, 10, 5, 4),
	"console": Rect2(13, 8, 4, 4),
}

# Gate panel: a body, a dark well, three rings with a gap each, a marker.
const BODY_RECT := Rect2(-17, -15, 34, 30)
const WELL_RECT := Rect2(-14, -12, 28, 24)
const RING_CENTER := Vector2(0, 0)
const RING_RADII := [10.0, 6.5, 3.2]
const RING_WIDTH := 2.0
const RING_POINTS := 24
## The width of a ring's gap (radians) and where the gap of each ring is
## (angle from the +x axis; -PI/2 is straight up, under the marker).
const RING_GAP := 0.9
const GAPS_SCRAMBLED := [0.9, 2.4, -2.2]
const GAP_ALIGNED := -PI / 2.0
const MARKER_POINTS := [Vector2(-2.5, -14.5), Vector2(2.5, -14.5), Vector2(0, -11.8)]
const BEAM_END := Vector2(0, -14.0)

# Coolant panel: a plate, supports, a pipe with two flanges, a branch, a wheel.
const PLATE_RECT := Rect2(-17, 9, 34, 6)
const SUPPORT_RECTS := [Rect2(-9, 6, 4, 3), Rect2(5, 6, 4, 3)]
const PIPE_RECT := Rect2(-14, -2, 28, 8)
const FLANGE_RECTS := [Rect2(-16, -4, 3, 12), Rect2(13, -4, 3, 12)]
const BRANCH_RECT := Rect2(-3, -9, 6, 7)
const WHEEL_CENTER := Vector2(0, -13.5)
const WHEEL_RADIUS := 4.5
const LIQUID_Y := 2.0
const LIQUID_FROM_X := -12.0
const LIQUID_TO_X := 12.0
const LIQUID_BRANCH_TOP := -8.0

# Core console: a monitor on a neck over a key deck.
const MONITOR_RECT := Rect2(-15, -17, 30, 20)
const SCREEN_RECT := Rect2(-12, -14, 24, 14)
const NECK_RECT := Rect2(-3, 3, 6, 3)
const DECK_RECT := Rect2(-18, 6, 36, 10)
const KEY_COLUMNS := 5
const KEY_ROWS := 2
const KEY_SIZE := Vector2(4, 2.5)
const KEY_ORIGIN := Vector2(-15, 8)
const KEY_STEP := Vector2(5.5, 3.5)
## The heartbeat on the monitor (two beats), and the flat line.
const HEART_POINTS := [
	Vector2(-10, -7), Vector2(-6, -7), Vector2(-4, -11), Vector2(-2, -3), Vector2(0, -7),
	Vector2(3, -7), Vector2(5, -10), Vector2(7, -4), Vector2(9, -7), Vector2(11, -7),
]
const FLAT_POINTS := [Vector2(-10, -7), Vector2(11, -7)]

## Which of the three it is (KIND_*), set before the node enters the tree.
var kind: String = KIND_GATE
var state: int = STATE.STATE_LOCKED
## The colour of the glow around the object; alpha 0 = no glow.
var glow_color: Color = STATE.NO_GLOW


## Every rectangle the shapes of all three kinds use, for the footprint test.
static func footprint_rects() -> Array:
	var rects: Array = [BODY_RECT, SHADOW_RECT, PLATE_RECT, PIPE_RECT, BRANCH_RECT, MONITOR_RECT, DECK_RECT, NECK_RECT]
	rects.append_array(FLANGE_RECTS)
	rects.append_array(SUPPORT_RECTS)
	rects.append(Rect2(WHEEL_CENTER - Vector2.ONE * (WHEEL_RADIUS + 1.0), Vector2.ONE * (WHEEL_RADIUS + 1.0) * 2.0))
	rects.append(Rect2(MARKER_POINTS[0] as Vector2, (MARKER_POINTS[1] as Vector2) - (MARKER_POINTS[0] as Vector2) + Vector2(0, 2.7)))
	return rects


## Sets the state and the glow; redraws only when one changed.
func show_state(new_state: int, new_glow: Color) -> void:
	if new_state == state and new_glow == glow_color:
		return
	state = new_state
	glow_color = new_glow
	queue_redraw()


## True while the glow is on (the lit half of the ready blink, or solved).
func is_lit() -> bool:
	return glow_color.a > 0.0


## The colour as it is drawn in the current state (locked = darker).
func shade(color: Color) -> Color:
	if state != STATE.STATE_LOCKED:
		return color
	return Color(color.r * LOCKED_DIM, color.g * LOCKED_DIM, color.b * LOCKED_DIM, color.a)


## The colour of the marker, the valve wheel and the centre light: dull when
## locked, amber blinking when ready, green when solved.
func accent_color() -> Color:
	if state == STATE.STATE_SOLVED:
		return SOLVED_COLOR
	if state == STATE.STATE_READY:
		return READY_COLOR if is_lit() else READY_OFF_COLOR
	return BODY_EDGE_COLOR


func _draw() -> void:
	draw_rect(SHADOW_RECT, SHADOW_COLOR)
	if is_lit():
		var glow: Color = glow_color
		glow.a = GLOW_ALPHA
		draw_circle(GLOW_CENTER, GLOW_RADIUS, glow)
	if kind == KIND_COOLANT:
		_draw_coolant()
	elif kind == KIND_CONSOLE:
		_draw_console()
	else:
		_draw_gate()


func _draw_body(rect: Rect2) -> void:
	draw_rect(rect, shade(BODY_COLOR))
	draw_rect(rect, shade(BODY_EDGE_COLOR), false, 2.0)
	draw_line(rect.position + Vector2(3, 3), Vector2(rect.end.x - 3.0, rect.position.y + 3.0), shade(BODY_EDGE_COLOR.lightened(0.2)), 1.0)


## A ring lock: three rings, each with a gap. Scattered gaps while it is shut;
## once solved they all stand under the marker and a beam goes through them.
func _draw_gate() -> void:
	_draw_body(BODY_RECT)
	draw_rect(WELL_RECT, shade(SCREEN_COLOR))
	var aligned: bool = state == STATE.STATE_SOLVED
	var ring_color: Color = RING_SOLVED_COLOR if aligned else RING_COLOR
	var half_gap: float = RING_GAP * 0.5
	for i in RING_RADII.size():
		var gap_at: float = GAP_ALIGNED if aligned else float(GAPS_SCRAMBLED[i])
		draw_arc(RING_CENTER, float(RING_RADII[i]), gap_at + half_gap, gap_at + TAU - half_gap, RING_POINTS, shade(ring_color), RING_WIDTH)
	var accent: Color = accent_color()
	if aligned:
		draw_line(RING_CENTER, BEAM_END, SOLVED_COLOR, 1.5)
	draw_circle(RING_CENTER, 1.4, shade(accent))
	draw_colored_polygon(PackedVector2Array(MARKER_POINTS), shade(accent))


## A pipe on a plate: two flanges, a branch up to a valve wheel. Once solved
## the coolant runs through the pipe and the branch.
func _draw_coolant() -> void:
	draw_rect(PLATE_RECT, shade(BODY_COLOR))
	draw_rect(PLATE_RECT, shade(BODY_EDGE_COLOR), false, 1.0)
	for support in SUPPORT_RECTS:
		draw_rect(support as Rect2, shade(BODY_DARK_COLOR))
	draw_rect(BRANCH_RECT, shade(PIPE_COLOR))
	draw_rect(BRANCH_RECT, shade(PIPE_EDGE_COLOR), false, 1.0)
	draw_rect(PIPE_RECT, shade(PIPE_COLOR))
	draw_rect(PIPE_RECT, shade(PIPE_EDGE_COLOR), false, 1.0)
	for flange in FLANGE_RECTS:
		draw_rect(flange as Rect2, shade(BODY_EDGE_COLOR))
		draw_rect(flange as Rect2, shade(BODY_DARK_COLOR), false, 1.0)
	if state == STATE.STATE_SOLVED:
		draw_line(Vector2(LIQUID_FROM_X, LIQUID_Y), Vector2(LIQUID_TO_X, LIQUID_Y), LIQUID_COLOR, 2.0)
		draw_line(Vector2(0, LIQUID_Y), Vector2(0, LIQUID_BRANCH_TOP), LIQUID_COLOR, 2.0)
	var wheel_color: Color = shade(accent_color())
	draw_arc(WHEEL_CENTER, WHEEL_RADIUS, 0.0, TAU, 20, wheel_color, 2.0)
	draw_line(WHEEL_CENTER - Vector2(WHEEL_RADIUS, 0), WHEEL_CENTER + Vector2(WHEEL_RADIUS, 0), wheel_color, 1.5)
	draw_line(WHEEL_CENTER - Vector2(0, WHEEL_RADIUS), WHEEL_CENTER + Vector2(0, WHEEL_RADIUS), wheel_color, 1.5)


## A terminal: a monitor on a neck over a deck of keys. The monitor shows the
## core's heartbeat (a flat dim line while the console is locked) and goes
## to a flat green line once the console is solved.
func _draw_console() -> void:
	draw_rect(DECK_RECT, shade(BODY_COLOR))
	draw_rect(DECK_RECT, shade(BODY_EDGE_COLOR), false, 1.5)
	for row in KEY_ROWS:
		for col in KEY_COLUMNS:
			var key := Rect2(KEY_ORIGIN + Vector2(KEY_STEP.x * float(col), KEY_STEP.y * float(row)), KEY_SIZE)
			draw_rect(key, shade(BODY_EDGE_COLOR))
	draw_rect(NECK_RECT, shade(BODY_DARK_COLOR))
	_draw_body(MONITOR_RECT)
	draw_rect(SCREEN_RECT, shade(SCREEN_COLOR))
	if state == STATE.STATE_SOLVED:
		draw_polyline(PackedVector2Array(FLAT_POINTS), SOLVED_COLOR, 1.5)
	elif state == STATE.STATE_READY:
		draw_polyline(PackedVector2Array(HEART_POINTS), HEART_COLOR, 1.5)
	else:
		draw_polyline(PackedVector2Array(FLAT_POINTS), shade(BODY_EDGE_COLOR), 1.5)
