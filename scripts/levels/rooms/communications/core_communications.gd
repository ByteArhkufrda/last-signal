extends Node2D
## Last Signal — the core of the communications room (job 1, core gates).
##
## A pulsing luminous circle east of the third gate, drawn with _draw and
## the console's own colours (no art). It beats like the log says: two
## beats close together, then a pause. It does nothing until the room arms
## it (the finale is over and the third gate is open); after that, the
## first time the player comes within CONTACT_RADIUS of it, `touched` is
## sent (once) and the core shuts down: its red light dies out in
## SHUTDOWN_TIME seconds and what stays is a dead core: a dark casing
## with an empty socket and a few cracks, no glow, no beat (no circle).
## The room's heartbeat lights (ambient_communications.gd and
## props_decor_communications.gd) are told by the room's core_shutdown.
##
## Contact is a plain distance check on the nearest player of this room's
## own scene (same lookup as the panels'), so it needs no physics layers.

signal touched

const RADIUS := 22.0
const GLOW_RADIUS := 40.0
const CONTACT_RADIUS := 34.0
const CORE_COLOR := Color(0.9, 0.2, 0.2)
const RING_COLOR := Color(1.0, 0.85, 0.5)
## The dead core: a dark eight-sided casing (not a circle), an empty
## socket in its middle, a thin cold edge and a few cracks (each crack is
## two points, as fractions of RADIUS).
const DEAD_BODY_COLOR := Color(0.045, 0.047, 0.06)
const DEAD_SOCKET_COLOR := Color(0.012, 0.012, 0.018)
const DEAD_EDGE_COLOR := Color(0.15, 0.16, 0.19)
const DEAD_CRACK_COLOR := Color(0.0, 0.0, 0.0)
const DEAD_SIDES := 8
const DEAD_SOCKET_FRACTION := 0.55
const DEAD_EDGE_WIDTH := 2.0
const DEAD_CRACK_WIDTH := 1.5
const DEAD_CRACKS := [
	[Vector2(-0.9, -0.2), Vector2(-0.35, 0.1)],
	[Vector2(0.15, -0.95), Vector2(0.4, -0.45)],
	[Vector2(0.5, 0.8), Vector2(0.2, 0.35)],
]
## The last red embers in the socket die out in this many seconds.
const SHUTDOWN_TIME := 1.2
## One heartbeat cycle: beat, a second beat close behind it, then a pause.
const CYCLE_TIME := 1.6
const SECOND_BEAT_AT := 0.32
const BEAT_DECAY := 7.0
const PULSE_GROWTH := 0.22

## True once the room opened the way to the core.
var armed: bool = false
## True after the player touched it.
var shut_down: bool = false

var _time: float = 0.0
## Seconds of red afterglow left after the touch (0 once the core is dark).
var _dying: float = 0.0


func _ready() -> void:
	z_index = -1


## Strength of the pulse (0..1) `seconds` into the heartbeat cycle: two
## quick beats, each a sharp rise that fades out, then silence.
static func pulse_at(seconds: float) -> float:
	var t: float = fposmod(seconds, CYCLE_TIME)
	var first: float = exp(-BEAT_DECAY * t)
	var second: float = 0.0
	if t >= SECOND_BEAT_AT:
		second = exp(-BEAT_DECAY * (t - SECOND_BEAT_AT))
	return clampf(maxf(first, second), 0.0, 1.0)


## The room calls this when the finale is over and the third gate opens.
func arm() -> void:
	armed = true


## The corners of the dead core's eight-sided casing for `radius` (a flat
## side faces up). Pure helper, no tree needed.
static func dead_outline(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in DEAD_SIDES:
		var angle: float = TAU * (float(i) + 0.5) / float(DEAD_SIDES)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


## True once the core has shut down and its last red light is gone.
func is_dark() -> bool:
	return shut_down and _dying <= 0.0


## The player of this core's own scene: the nearest ancestor that holds a
## player decides (same lookup as the panels').
func find_player() -> Node:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	var scope: Node = get_parent()
	while scope != null:
		for candidate in players:
			if scope.is_ancestor_of(candidate):
				return candidate
		scope = scope.get_parent()
	return null if players.is_empty() else players[0]


func _physics_process(_delta: float) -> void:
	if not armed or shut_down:
		return
	var player: Node = find_player()
	if player is Node2D and (player as Node2D).global_position.distance_to(global_position) <= CONTACT_RADIUS:
		shut_down = true
		_dying = SHUTDOWN_TIME
		queue_redraw()
		touched.emit()


func _process(delta: float) -> void:
	if shut_down:
		# The heartbeat clock stays where it stopped; only the afterglow runs.
		if _dying > 0.0:
			_dying = maxf(0.0, _dying - delta)
			queue_redraw()
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if shut_down:
		_draw_dead()
		return
	var pulse: float = pulse_at(_time)
	var glow := CORE_COLOR
	glow.a = 0.12 + 0.28 * pulse
	draw_circle(Vector2.ZERO, GLOW_RADIUS * (1.0 + 0.25 * pulse), glow)
	draw_circle(Vector2.ZERO, RADIUS * (1.0 + PULSE_GROWTH * pulse), CORE_COLOR)
	draw_arc(Vector2.ZERO, RADIUS * (1.0 + PULSE_GROWTH * pulse), 0.0, TAU, 32, RING_COLOR, 2.0)


## The dead core: dark casing, empty socket, cold edge, cracks, and for
## the first SHUTDOWN_TIME seconds a red glow that fades out in the socket.
func _draw_dead() -> void:
	var body: PackedVector2Array = dead_outline(RADIUS)
	var socket: PackedVector2Array = dead_outline(RADIUS * DEAD_SOCKET_FRACTION)
	draw_colored_polygon(body, DEAD_BODY_COLOR)
	draw_colored_polygon(socket, DEAD_SOCKET_COLOR)
	var edge: PackedVector2Array = body.duplicate()
	edge.append(body[0])
	draw_polyline(edge, DEAD_EDGE_COLOR, DEAD_EDGE_WIDTH)
	for crack in DEAD_CRACKS:
		draw_line((crack[0] as Vector2) * RADIUS, (crack[1] as Vector2) * RADIUS, DEAD_CRACK_COLOR, DEAD_CRACK_WIDTH)
	if _dying > 0.0:
		var glow: float = _dying / SHUTDOWN_TIME
		draw_colored_polygon(socket, Color(CORE_COLOR, 0.85 * glow))
