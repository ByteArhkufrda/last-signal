extends Node2D
## Last Signal — Orion room module: command_center (کنترل مرکزی), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_command_center.gd in this folder; its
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
## The room's puzzles and its story object (the transmitter panel, the
## antenna panel, the message console and the navigation display) are built
## ONLY when standalone == true too, like the doors.
## The three puzzles are solved in order (transmitter, antenna, message);
## solving the message puzzle sends the emergency message: the room emits
## `signal_sent` and the mission completes.

const MapData := preload("res://scripts/levels/rooms/command_center/ship_map_data_command_center.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/door_command_center.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/fx_ring_command_center.tscn")
const TRANSMITTER_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/transmitter_command_center.tscn")
const ANTENNA_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/antenna_command_center.tscn")
const MESSAGE_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/message_command_center.tscn")
const NAV_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/nav_display_command_center.tscn")
const ARCHIVE_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/archive_command_center.tscn")
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "command_center"
const AREA_NAME := "کنترل مرکزی"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(830, 242) * MAP_SCALE
## The room's puzzle objects, standalone only. Every position is an offset
## (world px) from SPAWN, so the layout follows the floor. The checks in
## test_rooms_command_center.gd keep each spot inside the floor polygon,
## 40+ px from every wall, 100+ px from the door centres and from the
## other spots, and reachable from the spawn. The three puzzles are solved
## in order (transmitter, then antenna, then message).
## - the transmitter panel (puzzle 1) stands in the west part of the hall,
##   not far from the west door;
## - the antenna panel (puzzle 2) stands north of the middle;
## - the message console (puzzle 3) stands south-east of the middle, on the
##   way to the south door;
## - the navigation display (the story object) stands in the east part;
## - the research archive (cc7, not a puzzle) stands in the south-west, away
##   from everything else; it opens after the message is sent.
const TRANSMITTER_OFFSET := Vector2(-250, -110)
const ANTENNA_OFFSET := Vector2(60, -200)
const MESSAGE_OFFSET := Vector2(150, 120)
const NAV_OFFSET := Vector2(290, -50)
const ARCHIVE_OFFSET := Vector2(-110, 110)

## Emitted when the emergency message has been sent (the message puzzle is
## solved): the end of the room's mission.
signal signal_sent

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME
## True once the emergency message has been sent.
var message_sent: bool = false


func _ready() -> void:
	_build_walls()
	if standalone:
		_build_doors()
		_build_transmitter()
		_build_antenna()
		_build_message()
		_build_nav_display()
		_build_archive()


func spawn_world() -> Vector2:
	return SPAWN


## Bounding box of this room's floor polygon(s), in world px (camera limits).
func room_bbox() -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in MapData.floor_polygons():
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	return Rect2(lo, hi - lo)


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


## Standalone only: this room's door copies seal its doorway(s).
func _build_doors() -> void:
	for door_data in MapData.DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % int(door_data["index"])
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)


## Standalone only: the transmitter panel (puzzle 1). Solving it is
## counted by the wiring (group "puzzles") and ticks the board's first row.
func _build_transmitter() -> void:
	var panel: Node2D = TRANSMITTER_SCENE.instantiate()
	panel.name = "Transmitter"
	panel.position = SPAWN + TRANSMITTER_OFFSET
	add_child(panel)


## Standalone only: the antenna panel (puzzle 2). It opens only after the
## transmitter is solved.
func _build_antenna() -> void:
	var panel: Node2D = ANTENNA_SCENE.instantiate()
	panel.name = "Antenna"
	panel.position = SPAWN + ANTENNA_OFFSET
	add_child(panel)


## Standalone only: the message console (puzzle 3). It opens only after the
## antenna is solved; solving it sends the message.
func _build_message() -> void:
	var panel: Node2D = MESSAGE_SCENE.instantiate()
	panel.name = "Message"
	panel.position = SPAWN + MESSAGE_OFFSET
	add_child(panel)
	panel.signal_sent.connect(_on_message_sent)


## Standalone only: the navigation display. The ship's AI speaks through it;
## it is not a puzzle.
func _build_nav_display() -> void:
	var display: Node2D = NAV_SCENE.instantiate()
	display.name = "NavDisplay"
	display.position = SPAWN + NAV_OFFSET
	add_child(display)


## Standalone only: the research archive (cc7). A terminal with three logs;
## it stays locked until the message console is solved. It is an
## interactable but not a puzzle: the mission still counts three puzzles.
func _build_archive() -> void:
	var archive: Node2D = ARCHIVE_SCENE.instantiate()
	archive.name = "Archive"
	archive.position = SPAWN + ARCHIVE_OFFSET
	add_child(archive)


## The message is out: the antenna sends rings for a few seconds (standalone
## only, the nodes exist only then), and the room says `signal_sent`.
func _on_message_sent() -> void:
	message_sent = true
	var antenna := get_node_or_null("Antenna")
	if antenna != null and antenna.has_method("start_broadcast"):
		antenna.start_broadcast()
	signal_sent.emit()
