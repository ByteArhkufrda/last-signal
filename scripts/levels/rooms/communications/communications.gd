extends Node2D
## Last Signal — Orion room module: communications (محوطه‌ی مخابرات), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_communications.gd in this folder; its
## player, mission, radar, fx ring, door and wiring copies live here too.
## Only sprite/texture art (assets/) is still shared — art, not logic.
## All positions are GLOBAL (world) coordinates, the same as level_01.gd:
## the room builds its floor polygon, walls and doors exactly where the
## original level built them. Standalone play shows the room at its true
## map position with the camera limited to the room's floor bbox.
## Walls: one SegmentShape2D per wall edge (O-6 fallback (i) —
## CollisionPolygon2D BUILD_SEGMENTS closes the loop, so polygon runs
## cannot express the door-span gaps). Doors are built ONLY when
## standalone == true; the reassembly level owns the single canonical
## door instances (door contract, inventory §4).

const MapData := preload("res://scripts/levels/rooms/communications/ship_map_data_communications.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/door_communications.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/fx_ring_communications.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const KEYCARD_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/keycard_communications.tscn")
const PANEL_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/panel_communications.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/gate_communications.tscn")
const CHIP_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/chip_communications.tscn")
const COOLANT_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/coolant_communications.tscn")
const CORE_CONSOLE_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/core_console_communications.tscn")
const LOG_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/log_communications.tscn")
const CORE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/core_communications.gd")
const FLOOR_DECOR_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/floor_decor_communications.gd")
const PROPS_DECOR_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/props_decor_communications.gd")
const AMBIENT_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/ambient_communications.gd")
const ROOM_KEY := "communications"
const AREA_NAME := "محوطه‌ی مخابرات"
## Sound (AudioManager name) at the moment the core shuts down.
const SHUTDOWN_SOUND := "sting"
## Standalone spawn (world px): the west end of the hall, inside the first
## security zone, 60 px from the open west edge (verified walkable); the
## corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(3150, 1056)
## The room's puzzles, standalone only like the other room content. The
## three gates are three security layers around the core, one behind the
## other from west to east; the core itself stands behind the third one.
## Everything is an offset (world px) from SPAWN. The checks in
## test_rooms_communications.gd keep each spot inside the floor polygon,
## 40+ px from every wall and from the gate bars, 100+ px from the other
## spots, and reachable from its own zone while the gates are closed.
## - zone 1, west of gate 1 (the open west side, where the player starts):
##   keycard, gate-ring panel (puzzle 1) and the first crew log;
## - zone 2, between gate 1 and gate 2: the hidden chip (a radar pulse
##   reveals it), the coolant panel (puzzle 2) and the second log;
## - zone 3, between gate 2 and gate 3: the core console (puzzle 3 and the
##   finale) and the third log;
## - the core, east of gate 3: touching it ends the mission.
## The gate bars are as tall as the hall is at their place (they overshoot
## the walls a little, so nothing slips past their ends). The west side
## stays open: the room can always be entered and left.
const KEYCARD_OFFSET := Vector2(15, 114)
const PANEL_OFFSET := Vector2(10, -196)
const CHIP_OFFSET := Vector2(127, -176)
const COOLANT_OFFSET := Vector2(127, -6)
const CORE_CONSOLE_OFFSET := Vector2(231, -56)
const GATE_OFFSET := Vector2(75, 15)
const GATE2_OFFSET := Vector2(179, 11)
const GATE3_OFFSET := Vector2(283, 12)
const GATE_SIZE := Vector2(16, 606)
const GATE2_SIZE := Vector2(16, 740)
const GATE3_SIZE := Vector2(16, 660)
## The core: a pulsing circle east of gate 3 (core_communications.gd).
const CORE_OFFSET := Vector2(350, 0)
## Crew logs (port step 3): one in each of the three zones, 100+ px from
## every other spot (nothing is within each other's reach). Story only: no
## clue, nothing to solve. Each counts the first time it is read
## (logs_read, signal crew_log_read).
const LOG_OFFSETS := [Vector2(10, 234), Vector2(127, 194), Vector2(231, 124)]
const LOG_TITLES := ["لاگ خدمه — ناهنجاری", "لاگ هوش مرکزی", "پیام آخر خدمه"]
const LOG_TEXTS := [
	"ناهنجاری آروم شده. یه ضربان داره: دو تا نزدیک هم، بعد یه مکث. هوش مرکزی می‌گه داره یه چیزی رو ازش جدا می‌کنه. هر دفعه نزدیک‌تر می‌شیم، ضربانش واضح‌تر می‌شه.\nیادداشت برای بعدی‌ها: هر حلقه فقط با چرخوندن خودش هم‌تراز می‌شه. هوش مرکزی هر چند ثانیه، بعد از یه چشمک، حلقه‌ی بیرونی رو می‌لغزونه.",
	"گزارش هوش مرکزی: موضوع داخل سفینه پیدا شد. بیرون نیست، همین‌جاست. نباید به زمین برسه. دارم مسیرها رو می‌بندم.\nیکی از ما زیرش نوشته: مایع باید به هر سه شیر برسه. دما که بره بالا، همه‌چیز به‌هم می‌ریزه. هوش مرکزی هر چند ثانیه یه لوله رو می‌چرخونه؛ قبلش اون خونه قرمز می‌زنه.",
	"یه نور شدید بود. بعدش همه‌جا ساکت شد. بقیه... نیستن. ولی هنوز یه ضربان می‌شنوم. خیلی نزدیکه.\nاگه کسی رسید به کنسول: ریتم رو تکرار کن. از دور دوم، بعد از پارازیت، هوش مرکزی چند ثانیه راهنما رو پنهان می‌کنه؛ ضربه‌های خودت می‌مونن. هر دور جای خطا تنگ‌تر می‌شه.",
]

## Sent once, when the player reaches the core after the console's finale
## (the third gate opens when the finale ends, the shutdown comes later).
signal core_shutdown
## Sent the first time each crew log is read, with the count so far.
signal crew_log_read(count: int)

## Crew logs read so far (each counts once).
var logs_read: int = 0

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME

## True once the core has shut down (it happens once; the sound with it too).
var _core_off: bool = false


func _ready() -> void:
	_build_walls()
	if standalone:
		_build_floor_decor()
		_build_doors()
		_build_gate_puzzle()
		_build_coolant_puzzle()
		_build_core_console()
		_build_crew_logs()


func spawn_world() -> Vector2:
	return SPAWN


## Where the first gate bar stands (world px).
func gate_rect() -> Rect2:
	return Rect2(SPAWN + GATE_OFFSET - GATE_SIZE * 0.5, GATE_SIZE)


## The second and the third gate bar.
func gate2_rect() -> Rect2:
	return Rect2(SPAWN + GATE2_OFFSET - GATE2_SIZE * 0.5, GATE2_SIZE)


func gate3_rect() -> Rect2:
	return Rect2(SPAWN + GATE3_OFFSET - GATE3_SIZE * 0.5, GATE3_SIZE)


## Where the core stands (world px).
func core_position() -> Vector2:
	return SPAWN + CORE_OFFSET


## Bounding box of this room's floor polygon(s), in world px (camera limits).
func room_bbox() -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in MapData.floor_polygons():
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	return Rect2(lo, hi - lo)


## Standalone only: the tiled floor and the wall bands (D1), then the props,
## lights and the sealed vault (D2: decor_props_data_communications.gd) and
## the ambient light with the screen-edge shadow. Pure visuals: no
## collision; the flat map crop above stays underneath.
func _build_floor_decor() -> void:
	var decor: Node2D = FLOOR_DECOR_SCRIPT.new()
	decor.name = "Decor"
	decor.spawn_x = SPAWN.x
	add_child(decor)
	var props: Node2D = PROPS_DECOR_SCRIPT.new()
	props.name = "Props"
	props.spawn = SPAWN
	props.gate_rects = [gate_rect(), gate2_rect(), gate3_rect()]
	add_child(props)
	var ambient: CanvasLayer = AMBIENT_SCRIPT.new()
	ambient.name = "Ambient"
	ambient.spawn_x = SPAWN.x
	add_child(ambient)
	# The core's death is the end of the heartbeat: its lights calm down and
	# go out (the signal comes from _on_core_touched).
	core_shutdown.connect(Callable(props, "power_down"))
	core_shutdown.connect(Callable(ambient, "power_down"))


## Walls = this room's wall segments as SegmentShape2D shapes on one
## static body. Door spans / cut lines are never wall segments: the
## closed door is the only blocker across each gap.
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "ShipWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for seg in MapData.wall_segments():
		var shape := CollisionShape2D.new()
		var segment := SegmentShape2D.new()
		segment.a = seg[0]
		segment.b = seg[1]
		shape.shape = segment
		body.add_child(shape)


## Standalone only: the keycard, the gate panel and the gate of the
## gate-ring puzzle. Solving the panel opens the gate (the wiring counts
## the puzzle in the mission; the mission ticks its board row).
func _build_gate_puzzle() -> void:
	var gate: StaticBody2D = _make_gate("Gate", gate_rect())
	var keycard: Node2D = KEYCARD_SCENE.instantiate()
	keycard.name = "Keycard"
	keycard.position = SPAWN + KEYCARD_OFFSET
	add_child(keycard)
	var panel: Node2D = PANEL_SCENE.instantiate()
	panel.name = "Panel"
	panel.position = SPAWN + PANEL_OFFSET
	add_child(panel)
	gate.task = panel
	panel.solved.connect(func() -> void: gate.open())


## A gate (a dark metal door across the hall), closed, on collision layer 1.
func _make_gate(gate_name: String, rect: Rect2) -> StaticBody2D:
	var gate: StaticBody2D = GATE_SCENE.instantiate()
	gate.name = gate_name
	gate.size = rect.size
	gate.position = rect.get_center()
	add_child(gate)
	return gate


## Standalone only: the hidden chip, the coolant panel and the second gate
## of the coolant circuit. Solving the panel opens the second gate.
func _build_coolant_puzzle() -> void:
	var gate: StaticBody2D = _make_gate("Gate2", gate2_rect())
	var chip: Node2D = CHIP_SCENE.instantiate()
	chip.name = "CoolantChip"
	chip.position = SPAWN + CHIP_OFFSET
	add_child(chip)
	var panel: Node2D = COOLANT_SCENE.instantiate()
	panel.name = "CoolantPanel"
	panel.position = SPAWN + COOLANT_OFFSET
	add_child(panel)
	gate.task = panel
	panel.solved.connect(func() -> void: gate.open())


## Standalone only: the core console, the third gate and the core. The
## console needs the gate panel and the coolant panel solved. When its
## finale is over the third gate opens and the core wakes up to be
## touched; the room sends core_shutdown (and the console counts as the
## third solved puzzle) only when the player reaches the core.
func _build_core_console() -> void:
	var gate: StaticBody2D = _make_gate("Gate3", gate3_rect())
	var console: Node2D = CORE_CONSOLE_SCENE.instantiate()
	console.name = "CoreConsole"
	console.position = SPAWN + CORE_CONSOLE_OFFSET
	add_child(console)
	gate.task = console
	console.add_requirement(get_node("Panel"))
	console.add_requirement(get_node("CoolantPanel"))
	var core: Node2D = CORE_SCRIPT.new()
	core.name = "Core"
	core.position = core_position()
	add_child(core)
	console.finale_done.connect(_on_core_console_finale_done.bind(gate, core))
	core.touched.connect(_on_core_touched.bind(console))


func _on_core_console_finale_done(gate: StaticBody2D, core: Node2D) -> void:
	gate.open()
	core.arm()


func _on_core_touched(console: Node2D) -> void:
	if _core_off:
		return
	_core_off = true
	# The console's own `solved` is silent (its solved_sound is empty): the
	# shutdown has this one sound, not a chime and a sting together.
	console.complete()
	core_shutdown.emit()
	_play_sound(SHUTDOWN_SOUND)


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe:
## without an AudioManager nothing happens.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


## Standalone only: the three crew logs; the room counts each one's first
## reading.
func _build_crew_logs() -> void:
	for i in LOG_OFFSETS.size():
		var crew_log: Node2D = LOG_SCENE.instantiate()
		crew_log.name = "CrewLog%d" % (i + 1)
		crew_log.position = SPAWN + (LOG_OFFSETS[i] as Vector2)
		crew_log.log_title = LOG_TITLES[i]
		crew_log.log_text = LOG_TEXTS[i]
		crew_log.message = LOG_TITLES[i]
		add_child(crew_log)
		crew_log.first_read.connect(_on_log_first_read)


func _on_log_first_read(_node: Node2D) -> void:
	logs_read += 1
	crew_log_read.emit(logs_read)


## Standalone only: this room's door copies seal its doorway(s).
func _build_doors() -> void:
	for door_data in MapData.DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % int(door_data["index"])
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)
