extends Node2D
## Last Signal — the core of the communications room (job 1, core gates).
##
## A pulsing luminous circle east of the third gate, drawn with _draw and
## the console's own colours (no art). It beats like the log says: two
## beats close together, then a pause. It does nothing until the room arms
## it (the finale is over and the third gate is open); after that, the
## first time the player comes within CONTACT_RADIUS of it, `touched` is
## sent (once) and the core goes dark and still.
##
## Contact is a plain distance check on the nearest player of this room's
## own scene (same lookup as the panels'), so it needs no physics layers.

signal touched

const RADIUS := 22.0
const GLOW_RADIUS := 40.0
const CONTACT_RADIUS := 34.0
const CORE_COLOR := Color(0.9, 0.2, 0.2)
const RING_COLOR := Color(1.0, 0.85, 0.5)
const OFF_COLOR := Color(0.35, 0.37, 0.4)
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
		queue_redraw()
		touched.emit()


func _process(delta: float) -> void:
	if shut_down:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if shut_down:
		draw_circle(Vector2.ZERO, RADIUS, OFF_COLOR)
		return
	var pulse: float = pulse_at(_time)
	var glow := CORE_COLOR
	glow.a = 0.12 + 0.28 * pulse
	draw_circle(Vector2.ZERO, GLOW_RADIUS * (1.0 + 0.25 * pulse), glow)
	draw_circle(Vector2.ZERO, RADIUS * (1.0 + PULSE_GROWTH * pulse), CORE_COLOR)
	draw_arc(Vector2.ZERO, RADIUS * (1.0 + PULSE_GROWTH * pulse), 0.0, TAU, 32, RING_COLOR, 2.0)
