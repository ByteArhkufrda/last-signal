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
const SHIP_TEXTURE: Texture2D = preload("res://assets/sprites/environment/ship_map.png")
const SHIP_TEXTURE_SCALE := 3.0
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const KEYCARD_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/keycard_communications.tscn")
const PANEL_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/panel_communications.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/gate_communications.tscn")
const ROOM_KEY := "communications"
const AREA_NAME := "محوطه‌ی مخابرات"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(1110, 352) * MAP_SCALE
## Gate-ring puzzle (port step 1), standalone only like the other room
## content. Everything is an offset (world px) from SPAWN, which sits in
## the middle of the main hall. The checks in test_rooms_communications.gd
## keep each spot inside the floor polygon, 40+ px from every wall and
## 100+ px from the others, and reachable before the gate opens.
## - keycard: south-west of the spawn, near the open west side;
## - panel: north of the spawn, 65 px west of the gate bar;
## - gate: a full-height bar that closes the east end of the hall (it
##   overshoots the walls a little, so nothing slips past its ends). The
##   west side stays open: the room can always be entered and left.
const KEYCARD_OFFSET := Vector2(-150, 130)
const PANEL_OFFSET := Vector2(35, -150)
const GATE_OFFSET := Vector2(100, 12)
const GATE_SIZE := Vector2(16, 636)

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_ship_visual()
	_build_walls()
	if standalone:
		_build_doors()
		_build_gate_puzzle()


func spawn_world() -> Vector2:
	return SPAWN


## Where the gate bar stands (world px).
func gate_rect() -> Rect2:
	return Rect2(SPAWN + GATE_OFFSET - GATE_SIZE * 0.5, GATE_SIZE)


## Bounding box of this room's floor polygon(s), in world px (camera limits).
func room_bbox() -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in MapData.floor_polygons():
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	return Rect2(lo, hi - lo)


## The flat-colour ship render. Standalone rooms draw an AtlasTexture crop
## of their AREAS rect (region in texture px = rect x 3); the corridor
## draws the full texture (its territory is non-rectangular). In
## reassembly this is skipped (standalone == false) and the level draws
## the ONE full-texture sprite.
func _build_ship_visual() -> void:
	if not standalone:
		return
	var sprite := Sprite2D.new()
	sprite.name = "ShipMap"
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = -10
	if ROOM_KEY == "central_corridor":
		sprite.texture = SHIP_TEXTURE
		sprite.scale = Vector2.ONE * MAP_SCALE / SHIP_TEXTURE_SCALE
	else:
		var atlas := AtlasTexture.new()
		atlas.atlas = SHIP_TEXTURE
		var r: Rect2 = MapData.AREA_RECT
		atlas.region = Rect2(r.position * SHIP_TEXTURE_SCALE, r.size * SHIP_TEXTURE_SCALE)
		sprite.texture = atlas
		sprite.position = r.position * MAP_SCALE
	add_child(sprite)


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
	var gate: StaticBody2D = GATE_SCENE.instantiate()
	gate.name = "Gate"
	gate.size = GATE_SIZE
	gate.position = gate_rect().get_center()
	add_child(gate)
	var keycard: Node2D = KEYCARD_SCENE.instantiate()
	keycard.name = "Keycard"
	keycard.position = SPAWN + KEYCARD_OFFSET
	add_child(keycard)
	var panel: Node2D = PANEL_SCENE.instantiate()
	panel.name = "Panel"
	panel.position = SPAWN + PANEL_OFFSET
	add_child(panel)
	panel.solved.connect(func() -> void: gate.open())


## Standalone only: this room's door copies seal its doorway(s).
func _build_doors() -> void:
	for door_data in MapData.DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % int(door_data["index"])
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)
