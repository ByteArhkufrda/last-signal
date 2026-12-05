extends Node2D
## Last Signal — Orion room module: laboratory (آزمایشگاه تحقیقاتی), separated 2026-11-30.
##
## Absolute separation: this file shares NOTHING with the other rooms.
## Its geometry lives in ship_map_data_laboratory.gd in this folder; its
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

const MapData := preload("res://scripts/levels/rooms/laboratory/ship_map_data_laboratory.gd")
const LabData := preload("res://scripts/levels/rooms/laboratory/lab_block_data_laboratory.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/door_laboratory.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/fx_ring_laboratory.tscn")
const SHIP_TEXTURE: Texture2D = preload("res://assets/sprites/environment/ship_map.png")
const FLOOR_LAB_TEXTURE: Texture2D = preload("res://assets/sprites/lab/floor_lab.png")
const WALL_LAB_SHEET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/wall_sheet.png")
const SHIP_TEXTURE_SCALE := 3.0
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE
const ROOM_KEY := "laboratory"
const AREA_NAME := "آزمایشگاه تحقیقاتی"
## Standalone spawn (world px): moved 2026-12-05 from the old
## room-rect centre (488, 199) — the lab-block port put a perimeter
## wall rect at (1468.8, 591.6) overlapping the old spawn's player
## box, so physics pushed the player 1.3 px west and capped movement
## at 44 px. A first try at (502, 200) was still a pocket (41 px).
## New spawn (488, 224): same image x, 25 px south in the open
## east-west corridor — 2 px clear of every wall/prop rect, 85 px
## free run east; the corridor's spawn is the canonical SPAWN
## (520, 350) x 3.
const SPAWN := Vector2(488, 224) * MAP_SCALE

## Set by the launcher for standalone play.
var standalone: bool = false
## Area the player is currently in (test hook + HUD naming, standalone).
var current_area: String = AREA_NAME


func _ready() -> void:
	_build_ship_visual()
	_build_walls()
	if standalone:
		_build_doors()
		_build_lab_floor_walls()
		_build_lab_props()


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


## Standalone only: the lab block floor + perimeter walls ported
## from level_01's _build_lab() (2026-12-01). Mirrors the level's
## floor and walls sections exactly: one floor sprite per placed MAP
## cell, cut from floor_lab.png at the cell's ORIGINAL position (so
## a moved part keeps its own floor art), on layer "LabFloor" at
## z -5; the block's perimeter walls as merged rects (collision) +
## one real SS13 wall sprite per wall cell (wall_sheet_row junction
## art) on "LabWalls" at z -1 — 948 floor cells, 245 wall cells.
## Same world positions as level_01 (LabData.to_world(...), scale
## 0.45, origin (1080, 390)), same art (assets/, shared), same
## z-order, same node names ("LabBlock" / "LabFloor" /
## "LabWalls"). Gated on standalone like the doors and props: in
## reassembly (standalone == false) the level owns the single
## canonical floor/wall instances, and this room node is freed
## after flattening.
## The existing SegmentShape2D wall collision (_build_walls) is
## KEPT — it blocks the room's outer walls and door spans, and the
## merged wall rects only add the lab perimeter, exactly as
## level_01 has both its ShipWalls polygons and the block rects.
## The flat ShipMap atlas crop (_build_ship_visual, z -10) is also
## KEPT underneath: level_01 itself draws both the full ship-map
## texture at -10 and the per-cell floor at -5, and the crop is the
## room-local equivalent of that texture — it is the only visual
## for the room floor OUTSIDE the 948 lab cells, so removing it
## would leave void around the block. The per-cell floor sprites
## fully cover the lab cells, so the crop's flat floor is
## invisible there.
func _build_lab_floor_walls() -> void:
	var s: float = LabData.LAB_SCALE
	var block := Node2D.new()
	block.name = "LabBlock"
	add_child(block)
	# Floor: one sprite per placed MAP cell, cut from the floor art.
	var floor_layer := Node2D.new()
	floor_layer.name = "LabFloor"
	floor_layer.z_index = -5
	block.add_child(floor_layer)
	for letter in LabData.LAB_PARTS:
		for cell in LabData.part_cells(letter):
			var cx: int = cell.x
			var cy: int = cell.y
			var src: Vector2i = LabData.cell_source(cell)
			var tex := AtlasTexture.new()
			tex.atlas = FLOOR_LAB_TEXTURE
			tex.region = Rect2(src.x * LabData.CELL, src.y * LabData.CELL, LabData.CELL, LabData.CELL)
			var spr := Sprite2D.new()
			spr.name = "Cell_%s_%d_%d" % [letter, cx, cy]
			spr.texture = tex
			spr.position = LabData.to_world(Vector2(cx * LabData.CELL + LabData.CELL / 2, cy * LabData.CELL / 2))
			spr.scale = Vector2.ONE * s
			floor_layer.add_child(spr)
	# Walls: the block's own perimeter walls as merged rects
	# (collision) + one real SS13 wall sprite per wall cell.
	var walls := StaticBody2D.new()
	walls.name = "LabWalls"
	walls.collision_layer = 1
	walls.collision_mask = 0
	walls.z_index = -1
	block.add_child(walls)
	for r in LabData.perimeter_wall_rects():
		var wr: Rect2 = LabData.to_world_rect(r)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = wr.size
		shape.shape = rect
		shape.position = wr.get_center()
		walls.add_child(shape)
	for cell in LabData.perimeter_wall_cells():
		var cx: int = cell.x
		var cy: int = cell.y
		var row: int = LabData.wall_sheet_row(cx, cy)
		var tex := AtlasTexture.new()
		tex.atlas = WALL_LAB_SHEET_TEXTURE
		tex.region = Rect2(0, row * LabData.CELL, LabData.CELL, LabData.CELL)
		var spr := Sprite2D.new()
		spr.name = "Wall_%d_%d" % [cx, cy]
		spr.texture = tex
		spr.position = LabData.to_world(Vector2(cx * LabData.CELL + LabData.CELL / 2, cy * LabData.CELL / 2))
		spr.scale = Vector2.ONE * s
		walls.add_child(spr)


## Standalone only: the lab props ported from level_01's
## _build_lab() (2026-12-01). The room shares level_01's global
## world frame, so each prop sits at exactly its level_01 world
## position — LabData.to_world(LabData.transform_point(...)),
## scale 0.45, origin (1080, 390) — built from the room-local
## copy of the lab data (lab_block_data_laboratory.gd). Same
## sprites (assets/, shared), same collision behaviour: solid
## props get a 32x32 (scaled) collision rect, tall sprites hang
## above their body centre by SPRITE_Y_OFFSET, decor props are
## bare sprites on "LabProps" at z -1. 701 props (249 solid + 452
## decor); none dropped. Gated on standalone like the doors: in
## reassembly (standalone == false) the level owns the single
## canonical prop instances, and this room node is freed after
## flattening. Solid prop bodies are children of "LabBlock",
## exactly as in level_01.
func _build_lab_props() -> void:
	var s: float = LabData.LAB_SCALE
	var block: Node = get_node_or_null("LabBlock")
	var props_layer := Node2D.new()
	props_layer.name = "LabProps"
	props_layer.z_index = -1
	block.add_child(props_layer)
	var lab_props: Array = LabData.lab_props()
	for i in range(lab_props.size()):
		var prow: Array = lab_props[i]
		var key: String = prow[0]
		var pos: Vector2 = LabData.to_world(LabData.transform_point(LabData.prop_part(prow), Vector2(prow[1], prow[2])))
		var solid: bool = prow[3]
		var tex: Texture2D = load(LabData.PROP_TEXTURES[key])
		var yoff: float = 0.0
		if LabData.SPRITE_Y_OFFSET.has(key):
			yoff = float(LabData.SPRITE_Y_OFFSET[key]) * s
		if solid:
			var body := StaticBody2D.new()
			body.name = "Prop_%s_%d" % [key, i]
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			var sprite := Sprite2D.new()
			sprite.texture = tex
			sprite.scale = Vector2.ONE * s
			sprite.position = Vector2(0, yoff)
			body.add_child(sprite)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(LabData.CELL, LabData.CELL) * s
			shape.shape = rect
			body.add_child(shape)
			block.add_child(body)
		else:
			var sprite2 := Sprite2D.new()
			sprite2.name = "Decor_%s_%d" % [key, i]
			sprite2.texture = tex
			sprite2.position = pos + Vector2(0, yoff)
			sprite2.scale = Vector2.ONE * s
			props_layer.add_child(sprite2)
