extends Node2D
## Last Signal — Orion room module: medical_wing (بخش پزشکی), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_medical_wing.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/medical_wing/ship_map_data_medical_wing.gd")
const ClinicData := preload("res://scripts/levels/rooms/medical_wing/medbay_clinic_data_medical_wing.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/medical_wing/door_medical_wing.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/medical_wing/fx_ring_medical_wing.tscn")
const SHIP_TEXTURE: Texture2D = preload("res://assets/sprites/environment/ship_map.png")
const SHIP_TEXTURE_SCALE := 3.0
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "medical_wing"
const AREA_NAME := "بخش پزشکی"
## Standalone spawn (world px): the room-rect centre (verified walkable);
## the corridor's spawn is the canonical SPAWN (520, 350) x 3.
const SPAWN := Vector2(474, 503) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_ship_visual()
	_build_walls()
	if standalone:
		_build_doors()
		_build_clinic_props()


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


## Standalone only: this room's door copies seal its doorway(s).
func _build_doors() -> void:
	for door_data in MapData.DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % int(door_data["index"])
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)


## Standalone only: the clinic props ported from level_01's
## _build_medbay() (2026-12-01). The room shares level_01's global
## world frame, so each prop sits at exactly its level_01 world
## position — ClinicData.to_world(ClinicData.transform_point(...)),
## scale 0.60, origin (1052.4, 1248) — built from the room-local
## copy of the clinic data (medbay_clinic_data_medical_wing.gd).
## Same sprites (assets/, shared), same collision behaviour:
## solid props get a 32x32 (scaled) collision rect, decor props
## are bare sprites. 111 props (76 solid + 35 decor); none
## dropped. Gated on standalone like the doors: in reassembly
## (standalone == false) the level owns the single canonical
## prop instances, and this room node is freed after flattening.
## The flat atlas-crop floor/wall rendering is untouched.
func _build_clinic_props() -> void:
	var s: float = ClinicData.MEDBAY_SCALE
	var props_layer := Node2D.new()
	props_layer.name = "MedbayProps"
	props_layer.z_index = -1
	add_child(props_layer)
	var clinic_props: Array = ClinicData.clinic_props()
	for i in range(clinic_props.size()):
		var prow: Array = clinic_props[i]
		var key: String = prow[0]
		var pos: Vector2 = ClinicData.to_world(ClinicData.transform_point(ClinicData.prop_part(prow), Vector2(prow[1], prow[2])))
		var solid: bool = prow[3]
		var tex: Texture2D = load(ClinicData.PROP_TEXTURES[key])
		if solid:
			var body := StaticBody2D.new()
			body.name = "Prop_%s_%d" % [key, i]
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			var sprite := Sprite2D.new()
			sprite.texture = tex
			sprite.scale = Vector2.ONE * s
			if key.begins_with("locker_"):
				sprite.position = Vector2(0, -8) * s
			body.add_child(sprite)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(ClinicData.CELL, ClinicData.CELL) * s
			shape.shape = rect
			body.add_child(shape)
			add_child(body)
		else:
			var sprite2 := Sprite2D.new()
			sprite2.name = "Decor_%s_%d" % [key, i]
			sprite2.texture = tex
			sprite2.position = pos
			sprite2.scale = Vector2.ONE * s
			props_layer.add_child(sprite2)
