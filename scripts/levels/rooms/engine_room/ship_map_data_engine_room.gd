extends RefCounted
## Last Signal — Orion room geometry: engine_room (نیروگاه), separated 2026-11-30.
##
## Construction A (authorised): the single floor polygon in
## scripts/levels/ship_map_data.gd split by the 8 door-centre cut lines
## + cut (a) east of hole 2 + the comms cut x=1030, WITHOUT cut (b),
## applied as 0.5-px flat-ended buffers -> exactly 7 pieces, each with
## exactly one AREAS rect centre. Union of the 7 room floors == the
## original floor to 0.35 px^2 (0.0001%). This room's floor polygon(s)
## are its buffered-cut component PLUS its owned strips: D7.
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
## Cut points touching this room: Vector2(808.0, 439.0), Vector2(841.0, 439.0)

const ROOM_KEY := "engine_room"
const AREA_NAME := "نیروگاه"
const AREA_RECT := Rect2(702, 438, 254, 142)
const SPAWN_IMAGE := Vector2(829, 509)
const MAP_SCALE := 3.0

## Floor polygon(s) of this room, image px (flat x, y pairs).
const FLOOR_POLYGONS := [
	[841.0, 438.5, 808.0, 438.5, 808.0, 439.5, 808.0, 442.0, 806.0, 444.0, 786.0, 444.0, 783.0, 441.0, 723.0, 440.0, 718.0, 444.0, 715.0, 461.0, 701.0, 476.0, 701.0, 541.0, 718.0, 559.0, 781.0, 559.0, 797.0, 580.0, 871.0, 580.0, 892.0, 563.0, 928.0, 563.0, 950.0, 541.0, 951.0, 483.0, 956.0, 479.0, 956.0, 472.0, 950.0, 466.0, 950.0, 407.0, 947.0, 403.0, 913.0, 402.0, 874.0, 439.0, 866.0, 440.0, 863.0, 444.0, 843.0, 444.0, 841.0, 442.0, 841.0, 439.5],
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
	[808.0, 439.0, 808.0, 442.0],
	[808.0, 442.0, 806.0, 444.0],
	[806.0, 444.0, 786.0, 444.0],
	[786.0, 444.0, 783.0, 441.0],
	[783.0, 441.0, 723.0, 440.0],
	[723.0, 440.0, 718.0, 444.0],
	[718.0, 444.0, 715.0, 461.0],
	[715.0, 461.0, 701.0, 476.0],
	[701.0, 476.0, 701.0, 541.0],
	[701.0, 541.0, 718.0, 559.0],
	[718.0, 559.0, 781.0, 559.0],
	[781.0, 559.0, 797.0, 580.0],
	[797.0, 580.0, 871.0, 580.0],
	[871.0, 580.0, 892.0, 563.0],
	[892.0, 563.0, 928.0, 563.0],
	[928.0, 563.0, 950.0, 541.0],
	[950.0, 541.0, 951.0, 483.0],
	[951.0, 483.0, 956.0, 479.0],
	[956.0, 479.0, 956.0, 472.0],
	[956.0, 472.0, 950.0, 466.0],
	[950.0, 466.0, 950.0, 407.0],
	[950.0, 407.0, 947.0, 403.0],
	[947.0, 403.0, 913.0, 402.0],
	[913.0, 402.0, 874.0, 439.0],
	[874.0, 439.0, 866.0, 440.0],
	[866.0, 440.0, 863.0, 444.0],
	[863.0, 444.0, 843.0, 444.0],
	[843.0, 444.0, 841.0, 442.0],
	[841.0, 442.0, 841.0, 439.0],
]

## This room's standalone doors (from the canonical DOORS table in
## level_01.gd:48-58 + the sides field). Standalone only; the
## reassembly level owns the single canonical instances.
const DOORS := [
	{"index": 7, "pos": Vector2(825, 439), "rot": 0.0, "sides": ["central_corridor", "engine_room"]},
]

## Cut points touching this room (listed cut-line endpoints).
const CUT_POINTS := [Vector2(808.0, 439.0), Vector2(841.0, 439.0)]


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
