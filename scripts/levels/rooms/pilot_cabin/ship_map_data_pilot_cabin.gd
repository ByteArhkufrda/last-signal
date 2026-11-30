extends RefCounted
## Last Signal — Orion room geometry: pilot_cabin (کابین خلبان), separated 2026-11-30.
##
## Construction A (authorised): the single floor polygon in
## scripts/levels/ship_map_data.gd split by the 8 door-centre cut lines
## + cut (a) east of hole 2 + the comms cut x=1030, WITHOUT cut (b),
## applied as 0.5-px flat-ended buffers -> exactly 7 pieces, each with
## exactly one AREAS rect centre. Union of the 7 room floors == the
## original floor to 0.35 px^2 (0.0001%). This room's floor polygon(s)
## are its buffered-cut component PLUS its owned strips: D5.
## Every vertex is either verbatim from ship_map_data.gd or a listed
## cut point (cut-line endpoint, or a 0.5-px strip corner derived from
## one). Coordinates are image px (1280x720); the room script applies
## MAP_SCALE at build, like ship_map_data.gd.
##
## Holes: each of the 4 holes is split by the segment joining its two
## incident cut endpoints (every hole has exactly two); the parts in
## HOLE_POLYGONS are this room's. Hole parts here: none.
## Walls: WALL_SEGMENTS are the original outline + hole edges, split at
## every cut point lying on them, each sub-segment assigned to the room
## whose floor is adjacent. Cut lines / door spans are NEVER wall
## segments: the closed door is the only blocker across each gap.
## Cut points touching this room: Vector2(279.0, 329.0), Vector2(279.0, 359.0)

const ROOM_KEY := "pilot_cabin"
const AREA_NAME := "کابین خلبان"
const AREA_RECT := Rect2(80, 258, 192, 190)
const SPAWN_IMAGE := Vector2(176, 353)
const MAP_SCALE := 3.0

## Floor polygon(s) of this room, image px (flat x, y pairs).
const FLOOR_POLYGONS := [
	[279.5, 359.0, 279.5, 329.0, 278.5, 329.0, 274.0, 329.0, 272.0, 327.0, 272.0, 260.0, 270.0, 258.0, 241.0, 258.0, 234.0, 267.0, 162.0, 268.0, 149.0, 278.0, 93.0, 297.0, 91.0, 310.0, 80.0, 320.0, 80.0, 386.0, 91.0, 396.0, 92.0, 407.0, 102.0, 413.0, 150.0, 429.0, 165.0, 443.0, 222.0, 444.0, 224.0, 442.0, 224.0, 436.0, 228.0, 431.0, 270.0, 418.0, 272.0, 415.0, 272.0, 361.0, 274.0, 359.0, 278.5, 359.0],
]

## This room's parts of the 4 solid-island holes, image px.
const HOLE_POLYGONS := [
	# (none)
]

## Wall segments of this room, image px: [x1, y1, x2, y2] per edge.
## One SegmentShape2D per edge (O-6 fallback (i): CollisionPolygon2D
## BUILD_SEGMENTS closes the loop, so polygon runs cannot express the
## door-span gaps).
const WALL_SEGMENTS := [
	[80.0, 320.0, 80.0, 386.0],
	[80.0, 386.0, 91.0, 396.0],
	[91.0, 396.0, 92.0, 407.0],
	[92.0, 407.0, 102.0, 413.0],
	[102.0, 413.0, 150.0, 429.0],
	[150.0, 429.0, 165.0, 443.0],
	[165.0, 443.0, 222.0, 444.0],
	[222.0, 444.0, 224.0, 442.0],
	[224.0, 442.0, 224.0, 436.0],
	[224.0, 436.0, 228.0, 431.0],
	[228.0, 431.0, 270.0, 418.0],
	[270.0, 418.0, 272.0, 415.0],
	[272.0, 415.0, 272.0, 361.0],
	[272.0, 361.0, 274.0, 359.0],
	[274.0, 359.0, 279.0, 359.0],
	[279.0, 329.0, 274.0, 329.0],
	[274.0, 329.0, 272.0, 327.0],
	[272.0, 327.0, 272.0, 260.0],
	[272.0, 260.0, 270.0, 258.0],
	[270.0, 258.0, 241.0, 258.0],
	[241.0, 258.0, 234.0, 267.0],
	[234.0, 267.0, 162.0, 268.0],
	[162.0, 268.0, 149.0, 278.0],
	[149.0, 278.0, 93.0, 297.0],
	[93.0, 297.0, 91.0, 310.0],
	[91.0, 310.0, 80.0, 320.0],
]

## This room's standalone doors (from the canonical DOORS table in
## level_01.gd:48-58 + the sides field). Standalone only; the
## reassembly level owns the single canonical instances.
const DOORS := [
	{"index": 5, "pos": Vector2(279, 345), "rot": 90.0, "sides": ["central_corridor", "pilot_cabin"]},
]

## Cut points touching this room (listed cut-line endpoints).
const CUT_POINTS := [Vector2(279.0, 329.0), Vector2(279.0, 359.0)]


static func floor_polygons() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for flat in FLOOR_POLYGONS:
		var pts := PackedVector2Array()
		for j in range(0, flat.size(), 2):
			pts.append(Vector2(flat[j], flat[j + 1]) * MAP_SCALE)
		out.append(pts)
	return out


static func hole_polygons() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for flat in HOLE_POLYGONS:
		var pts := PackedVector2Array()
		for j in range(0, flat.size(), 2):
			pts.append(Vector2(flat[j], flat[j + 1]) * MAP_SCALE)
		out.append(pts)
	return out


static func wall_segments() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for s in WALL_SEGMENTS:
		out.append(PackedVector2Array([
			Vector2(s[0], s[1]) * MAP_SCALE,
			Vector2(s[2], s[3]) * MAP_SCALE]))
	return out
