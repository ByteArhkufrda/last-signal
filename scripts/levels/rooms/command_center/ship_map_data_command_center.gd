extends RefCounted
## Last Signal — Orion room geometry: command_center (کنترل مرکزی), separated 2026-11-30.
##
## Construction A (authorised): the single floor polygon in
## scripts/levels/ship_map_data.gd split by the 8 door-centre cut lines
## + cut (a) east of hole 2 + the comms cut x=1030, WITHOUT cut (b),
## applied as 0.5-px flat-ended buffers -> exactly 7 pieces, each with
## exactly one AREAS rect centre. Union of the 7 room floors == the
## original floor to 0.35 px^2 (0.0001%). This room's floor polygon(s)
## are its buffered-cut component PLUS its owned strips: D1, D4, A.
## Every vertex is either verbatim from ship_map_data.gd or a listed
## cut point (cut-line endpoint, or a 0.5-px strip corner derived from
## one). Coordinates are image px (1280x720); the room script applies
## MAP_SCALE at build, like ship_map_data.gd.
##
## Holes: each of the 4 holes is split by the segment joining its two
## incident cut endpoints (every hole has exactly two); the parts in
## HOLE_POLYGONS are this room's. Hole parts here: hole 2 (641.8 px^2), hole 3 (674.8 px^2).
## Walls: WALL_SEGMENTS are the original outline + hole edges, split at
## every cut point lying on them, each sub-segment assigned to the room
## whose floor is adjacent. Cut lines / door spans are NEVER wall
## segments: the closed door is the only blocker across each gap.
## Cut points touching this room: Vector2(704.0, 231.0), Vector2(704.0, 264.455), Vector2(818.0, 322.0), Vector2(851.0, 322.0), Vector2(967.0, 281.0), Vector2(1001.833, 281.0)

const ROOM_KEY := "command_center"
const AREA_NAME := "کنترل مرکزی"
const AREA_RECT := Rect2(710, 158, 240, 168)
const SPAWN_IMAGE := Vector2(830, 242)
const MAP_SCALE := 3.0

## Floor polygon(s) of this room, image px (flat x, y pairs).
const FLOOR_POLYGONS := [
	[985.0, 219.0, 974.0, 205.0, 970.0, 205.0, 960.0, 214.0, 959.0, 228.0, 957.0, 230.0, 952.0, 229.0, 950.0, 227.0, 950.0, 190.0, 948.0, 186.0, 938.0, 177.0, 893.0, 159.0, 764.0, 158.0, 749.0, 173.0, 715.0, 188.0, 708.0, 193.0, 707.0, 206.0, 709.0, 209.0, 709.0, 229.0, 707.0, 231.0, 704.5, 231.0, 703.5, 231.0, 703.5, 264.455, 704.0, 264.455, 710.0, 265.0, 713.0, 261.0, 717.0, 261.0, 756.0, 277.0, 759.0, 280.0, 759.0, 311.0, 768.0, 320.0, 793.0, 320.0, 796.0, 316.0, 816.0, 316.0, 818.0, 318.0, 818.0, 321.5, 818.0, 322.5, 851.0, 322.5, 851.0, 321.5, 851.0, 318.0, 853.0, 316.0, 873.0, 316.0, 876.0, 320.0, 904.0, 319.0, 949.0, 284.0, 950.0, 266.0, 953.0, 262.0, 959.0, 264.0, 959.0, 277.0, 962.0, 280.0, 967.0, 281.0, 967.0, 281.5, 1001.833, 281.5, 1001.833, 281.0, 1006.0, 276.0, 1006.0, 240.0],
]

## This room's parts of the 4 solid-island holes, image px.
const HOLE_POLYGONS := [
	[851.0, 322.0, 851.0, 318.0, 853.0, 316.0, 873.0, 316.0, 876.0, 320.0, 904.0, 319.0, 949.0, 284.0, 950.0, 266.0, 953.0, 262.0, 959.0, 264.0, 959.0, 277.0, 962.0, 280.0, 967.0, 281.0, 905.5, 319.5],
	[704.0, 264.455, 710.0, 265.0, 713.0, 261.0, 717.0, 261.0, 756.0, 277.0, 759.0, 280.0, 759.0, 311.0, 768.0, 320.0, 793.0, 320.0, 796.0, 316.0, 816.0, 316.0, 818.0, 318.0, 818.0, 322.0, 768.5, 320.5, 759.5, 312.5, 748.5, 281.5, 703.5, 264.5],
]

## Wall segments of this room, image px: [x1, y1, x2, y2] per edge.
## One SegmentShape2D per edge (O-6 fallback (i): CollisionPolygon2D
## BUILD_SEGMENTS closes the loop, so polygon runs cannot express the
## door-span gaps).
const WALL_SEGMENTS := [
	[1001.833, 281.0, 1006.0, 276.0],
	[1006.0, 276.0, 1006.0, 240.0],
	[1006.0, 240.0, 985.0, 219.0],
	[985.0, 219.0, 974.0, 205.0],
	[974.0, 205.0, 970.0, 205.0],
	[970.0, 205.0, 960.0, 214.0],
	[960.0, 214.0, 959.0, 228.0],
	[959.0, 228.0, 957.0, 230.0],
	[957.0, 230.0, 952.0, 229.0],
	[952.0, 229.0, 950.0, 227.0],
	[950.0, 227.0, 950.0, 190.0],
	[950.0, 190.0, 948.0, 186.0],
	[948.0, 186.0, 938.0, 177.0],
	[938.0, 177.0, 893.0, 159.0],
	[893.0, 159.0, 764.0, 158.0],
	[764.0, 158.0, 749.0, 173.0],
	[749.0, 173.0, 715.0, 188.0],
	[715.0, 188.0, 708.0, 193.0],
	[708.0, 193.0, 707.0, 206.0],
	[707.0, 206.0, 709.0, 209.0],
	[709.0, 209.0, 709.0, 229.0],
	[709.0, 229.0, 707.0, 231.0],
	[707.0, 231.0, 704.0, 231.0],
	[851.0, 322.0, 851.0, 318.0],
	[851.0, 318.0, 853.0, 316.0],
	[853.0, 316.0, 873.0, 316.0],
	[873.0, 316.0, 876.0, 320.0],
	[876.0, 320.0, 904.0, 319.0],
	[904.0, 319.0, 949.0, 284.0],
	[949.0, 284.0, 950.0, 266.0],
	[950.0, 266.0, 953.0, 262.0],
	[953.0, 262.0, 959.0, 264.0],
	[959.0, 264.0, 959.0, 277.0],
	[959.0, 277.0, 962.0, 280.0],
	[962.0, 280.0, 967.0, 281.0],
	[704.0, 264.455, 710.0, 265.0],
	[710.0, 265.0, 713.0, 261.0],
	[713.0, 261.0, 717.0, 261.0],
	[717.0, 261.0, 756.0, 277.0],
	[756.0, 277.0, 759.0, 280.0],
	[759.0, 280.0, 759.0, 311.0],
	[759.0, 311.0, 768.0, 320.0],
	[768.0, 320.0, 793.0, 320.0],
	[793.0, 320.0, 796.0, 316.0],
	[796.0, 316.0, 816.0, 316.0],
	[816.0, 316.0, 818.0, 318.0],
	[818.0, 318.0, 818.0, 322.0],
]

## This room's standalone doors (from the canonical DOORS table in
## level_01.gd:48-58 + the sides field). Standalone only; the
## reassembly level owns the single canonical instances.
const DOORS := [
	{"index": 1, "pos": Vector2(704, 248), "rot": 90.0, "sides": ["central_corridor", "command_center"]},
	{"index": 4, "pos": Vector2(835, 322), "rot": 0.0, "sides": ["central_corridor", "command_center"]},
]

## Cut points touching this room (listed cut-line endpoints).
const CUT_POINTS := [Vector2(704.0, 231.0), Vector2(704.0, 264.455), Vector2(818.0, 322.0), Vector2(851.0, 322.0), Vector2(967.0, 281.0), Vector2(1001.833, 281.0)]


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
