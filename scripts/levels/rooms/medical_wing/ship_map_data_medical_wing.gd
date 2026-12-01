extends RefCounted
## Last Signal — Orion room geometry: medical_wing (بخش پزشکی), separated 2026-11-30.
##
## Construction A (authorised): the single floor polygon in
## scripts/levels/ship_map_data.gd split by the 8 door-centre cut lines
## + cut (a) east of hole 2 + the comms cut x=1030, WITHOUT cut (b),
## applied as 0.5-px flat-ended buffers -> exactly 7 pieces, each with
## exactly one AREAS rect centre. Union of the 7 room floors == the
## original floor to 0.35 px^2 (0.0001%). This room's floor polygon(s)
## are its buffered-cut component PLUS its owned strips: D6, D8.
## Every vertex is either verbatim from ship_map_data.gd or a listed
## cut point (cut-line endpoint, or a 0.5-px strip corner derived from
## one). Coordinates are image px (1280x720); the room script applies
## MAP_SCALE at build, like ship_map_data.gd.
##
## Holes: each of the 4 holes is split by the segment joining its two
## incident cut endpoints (every hole has exactly two); the parts in
## HOLE_POLYGONS are this room's. Hole parts here: hole 1 (697.8 px^2).
## Walls: WALL_SEGMENTS are the original outline + hole edges, split at
## every cut point lying on them, each sub-segment assigned to the room
## whose floor is adjacent. Cut lines / door spans are NEVER wall
## segments: the closed door is the only blocker across each gap.
## Cut points touching this room: Vector2(400.0, 408.0), Vector2(434.0, 408.0), Vector2(604.0, 474.0), Vector2(604.0, 504.0)

const ROOM_KEY := "medical_wing"
const AREA_NAME := "بخش پزشکی"
const AREA_RECT := Rect2(342, 412, 264, 182)
const SPAWN_IMAGE := Vector2(475, 503)  # nudged +1 px east 2026-12-01: (474, 503) sits inside the clinic wall rect, see medical_wing.gd SPAWN
const MAP_SCALE := 3.0

## Floor polygon(s) of this room, image px (flat x, y pairs).
const FLOOR_POLYGONS := [
	[434.0, 407.5, 400.0, 407.5, 400.0, 408.5, 400.0, 411.0, 398.0, 413.0, 388.0, 413.0, 362.0, 440.0, 345.0, 445.0, 341.0, 449.0, 341.0, 517.0, 354.0, 531.0, 359.0, 533.0, 381.0, 558.0, 398.0, 560.0, 437.0, 559.0, 469.0, 589.0, 544.0, 588.0, 575.0, 556.0, 597.0, 537.0, 597.0, 506.0, 599.0, 504.0, 603.5, 504.0, 604.5, 504.0, 604.5, 474.0, 603.5, 474.0, 599.0, 474.0, 567.0, 441.0, 470.0, 440.0, 446.0, 416.0, 445.0, 413.0, 436.0, 413.0, 434.0, 411.0, 434.0, 408.5],
]

## This room's parts of the 4 solid-island holes, image px.
const HOLE_POLYGONS := [
	[604.0, 474.0, 599.0, 474.0, 567.0, 441.0, 470.0, 440.0, 446.0, 416.0, 445.0, 413.0, 436.0, 413.0, 434.0, 411.0, 434.0, 408.0, 459.5, 419.5, 475.5, 433.5, 567.5, 440.5],
]

## Wall segments of this room, image px: [x1, y1, x2, y2] per edge.
## One SegmentShape2D per edge (O-6 fallback (i): CollisionPolygon2D
## BUILD_SEGMENTS closes the loop, so polygon runs cannot express the
## door-span gaps).
const WALL_SEGMENTS := [
	[400.0, 408.0, 400.0, 411.0],
	[400.0, 411.0, 398.0, 413.0],
	[398.0, 413.0, 388.0, 413.0],
	[388.0, 413.0, 362.0, 440.0],
	[362.0, 440.0, 345.0, 445.0],
	[345.0, 445.0, 341.0, 449.0],
	[341.0, 449.0, 341.0, 517.0],
	[341.0, 517.0, 354.0, 531.0],
	[354.0, 531.0, 359.0, 533.0],
	[359.0, 533.0, 381.0, 558.0],
	[381.0, 558.0, 398.0, 560.0],
	[398.0, 560.0, 437.0, 559.0],
	[437.0, 559.0, 469.0, 589.0],
	[469.0, 589.0, 544.0, 588.0],
	[544.0, 588.0, 575.0, 556.0],
	[575.0, 556.0, 597.0, 537.0],
	[597.0, 537.0, 597.0, 506.0],
	[597.0, 506.0, 599.0, 504.0],
	[599.0, 504.0, 604.0, 504.0],
	[604.0, 474.0, 599.0, 474.0],
	[599.0, 474.0, 567.0, 441.0],
	[567.0, 441.0, 470.0, 440.0],
	[470.0, 440.0, 446.0, 416.0],
	[446.0, 416.0, 445.0, 413.0],
	[445.0, 413.0, 436.0, 413.0],
	[436.0, 413.0, 434.0, 411.0],
	[434.0, 411.0, 434.0, 408.0],
]

## This room's standalone doors (from the canonical DOORS table in
## level_01.gd:48-58 + the sides field). Standalone only; the
## reassembly level owns the single canonical instances.
const DOORS := [
	{"index": 6, "pos": Vector2(418, 408), "rot": 0.0, "sides": ["central_corridor", "medical_wing"]},
	{"index": 8, "pos": Vector2(604, 490), "rot": 90.0, "sides": ["central_corridor", "medical_wing"]},
]

## Cut points touching this room (listed cut-line endpoints).
const CUT_POINTS := [Vector2(400.0, 408.0), Vector2(434.0, 408.0), Vector2(604.0, 474.0), Vector2(604.0, 504.0)]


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
