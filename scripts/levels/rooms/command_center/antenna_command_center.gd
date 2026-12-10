extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center antenna panel (puzzle 2, cc2).
##
## E next to it opens the popup with the wave puzzle (wave_command_center.gd:
## an oscilloscope with three knobs, frequency, amplitude and phase, a signal
## strength bar and a lock bar).
## The transmitter has to be repaired first: until the node "Transmitter"
## is solved the panel only says so (panel_command_center.gd keeps that
## order in open_puzzle()).
##
## Send effect (cc3): when the message goes out, the room calls
## start_broadcast(). For BROADCAST_TIME seconds rings leave the dish (the
## room's fx ring, one every RING_INTERVAL) and the green light pulses.
## It changes nothing else: no win screen, no scene change.

signal broadcast_finished

const WAVE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wave_command_center.gd")
const POPUP_TITLE := "تنظیم آنتن"
const DONE_TEXT := "آنتن تنظیمه"
const SOLVED_LABEL := "آنتن تنظیمه"
const LOCKED_TEXT := "بدون فرستنده فایده نداره. اول فرستنده رو درست کن."
const SOLVED_MESSAGE := "آنتن تنظیم شد! حالا پیام رو بفرست."
const REQUIRES := "Transmitter"
const STEP_TEXT := "۲/۳"
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/fx_ring_command_center.tscn")
const BROADCAST_TIME := 3.0
const RING_INTERVAL := 0.6
const RING_DURATION := 1.2
const RING_RADIUS := 70.0
const RING_COLOR := Color(0.3, 1.0, 0.45)
## How many full pulses of the light fit in the broadcast.
const PULSES := 4
## Where the rings start: over the dish.
const RING_ORIGIN := Vector2(0, -37)

## Seconds of the send effect left (0 = not sending).
var broadcast_left: float = 0.0
## How many rings the effect has sent since it started.
var rings_spawned: int = 0
## True once the send effect has run to its end.
var broadcast_done: bool = false

var _ring_clock: float = 0.0


func _init() -> void:
	interact_label = POPUP_TITLE
	popup_title = POPUP_TITLE
	step_text = STEP_TEXT
	done_text = DONE_TEXT
	solved_label = SOLVED_LABEL
	locked_text = LOCKED_TEXT
	solved_message = SOLVED_MESSAGE
	requires = REQUIRES
	look_kind = LOOK_SCRIPT.KIND_ANTENNA


func _make_puzzle() -> Control:
	var wave: Control = WAVE_SCRIPT.new()
	wave.name = "Wave"
	return wave


## True while the send effect runs.
func is_broadcasting() -> bool:
	return broadcast_left > 0.0


## Starts the send effect (rings from the dish and a pulsing light) for
## BROADCAST_TIME seconds. Starting it again while it runs does nothing.
func start_broadcast() -> void:
	if is_broadcasting():
		return
	broadcast_left = BROADCAST_TIME
	broadcast_done = false
	rings_spawned = 0
	_ring_clock = 0.0
	_spawn_ring()
	refresh()


func _process(delta: float) -> void:
	if is_broadcasting():
		_step_broadcast(delta)
	super(delta)


## Moves the send effect on by `delta` seconds: a new ring every
## RING_INTERVAL, the light pulse follows the time left, and at the end the
## light is steady again.
func _step_broadcast(delta: float) -> void:
	var elapsed := BROADCAST_TIME - broadcast_left
	broadcast_left = maxf(0.0, broadcast_left - delta)
	_ring_clock += delta
	while _ring_clock >= RING_INTERVAL and broadcast_left > 0.0:
		_ring_clock -= RING_INTERVAL
		_spawn_ring()
	if broadcast_left > 0.0:
		pulse = 0.5 + 0.5 * sin(TAU * float(PULSES) * (elapsed + delta) / BROADCAST_TIME)
	else:
		pulse = 0.0
		broadcast_done = true
		broadcast_finished.emit()
	refresh()


func _spawn_ring() -> void:
	var ring: Node2D = FX_RING_SCENE.instantiate()
	ring.ring_color = RING_COLOR
	ring.max_radius = RING_RADIUS
	ring.duration = RING_DURATION
	ring.position = RING_ORIGIN
	add_child(ring)
	rings_spawned += 1
	SFX.play(self, SFX.SOUND_PULSE)
