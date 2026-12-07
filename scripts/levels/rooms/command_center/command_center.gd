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
## The room's puzzles (cc1: the transmitter panel; later patches add the
## antenna panel and the message console) are built ONLY when standalone
## == true too, like the doors.

const MapData := preload("res://scripts/levels/rooms/command_center/ship_map_data_command_center.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/door_command_center.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/fx_ring_command_center.tscn")
const TRANSMITTER_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/transmitter_command_center.tscn")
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
##   not far from the west door.
const TRANSMITTER_OFFSET := Vector2(-250, -110)

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_walls()
	if standalone:
		_build_doors()
		_build_transmitter()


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
