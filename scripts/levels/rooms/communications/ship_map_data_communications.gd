extends RefCounted
## Last Signal — Orion room geometry: communications (محوطه‌ی مخابرات), separated 2026-11-30.
##
## Construction A (authorised): the single floor polygon in
## scripts/levels/ship_map_data.gd split by the 8 door-centre cut lines
## + cut (a) east of hole 2 + the comms cut x=1030, WITHOUT cut (b),
## applied as 0.5-px flat-ended buffers -> exactly 7 pieces, each with
## exactly one AREAS rect centre. Union of the 7 room floors == the
## original floor to 0.35 px^2 (0.0001%). This room's floor polygon(s)
## are its buffered-cut component PLUS its owned strips: COMMS.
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
## Cut points touching this room: Vector2(1030.0, 266.0), Vector2(1030.0, 472.5)

const ROOM_KEY := "communications"
const AREA_NAME := "محوطه‌ی مخابرات"
const AREA_RECT := Rect2(1030, 232, 160, 240)
const SPAWN_IMAGE := Vector2(1110, 352)
const MAP_SCALE := 3.0

## Floor polygon(s) of this room, image px (flat x, y pairs).
const FLOOR_POLYGONS := [
	[1046.0, 466.0, 1049.0, 455.0, 1054.0, 450.0, 1084.0, 450.0, 1103.0, 471.0, 1107.0, 471.0, 1123.0, 464.0, 1136.0, 461.0, 1153.0, 452.0, 1159.0, 452.0, 1169.0, 446.0, 1173.0, 441.0, 1173.0, 418.0, 1187.0, 401.0, 1187.0, 319.0, 1189.0, 317.0, 1195.0, 319.0, 1195.0, 403.0, 1200.0, 405.0, 1246.0, 386.0, 1246.0, 383.0, 1243.0, 380.0, 1244.0, 325.0, 1202.0, 307.0, 1197.0, 307.0, 1193.0, 313.0, 1188.0, 312.0, 1174.0, 295.0, 1172.0, 271.0, 1169.0, 266.0, 1109.0, 240.0, 1103.0, 240.0, 1083.0, 264.0, 1055.0, 264.0, 1051.0, 261.0, 1045.0, 245.0, 1032.0, 242.0, 1030.0, 244.0, 1030.0, 266.0, 1029.5, 266.0, 1029.5, 472.5, 1030.0, 472.5, 1033.0, 473.0],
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
	[1030.0, 472.5, 1033.0, 473.0],
	[1033.0, 473.0, 1046.0, 466.0],
	[1046.0, 466.0, 1049.0, 455.0],
	[1049.0, 455.0, 1054.0, 450.0],
	[1054.0, 450.0, 1084.0, 450.0],
	[1084.0, 450.0, 1103.0, 471.0],
	[1103.0, 471.0, 1107.0, 471.0],
	[1107.0, 471.0, 1123.0, 464.0],
	[1123.0, 464.0, 1136.0, 461.0],
	[1136.0, 461.0, 1153.0, 452.0],
	[1153.0, 452.0, 1159.0, 452.0],
	[1159.0, 452.0, 1169.0, 446.0],
	[1169.0, 446.0, 1173.0, 441.0],
	[1173.0, 441.0, 1173.0, 418.0],
	[1173.0, 418.0, 1187.0, 401.0],
	[1187.0, 401.0, 1187.0, 319.0],
	[1187.0, 319.0, 1189.0, 317.0],
	[1189.0, 317.0, 1195.0, 319.0],
	[1195.0, 319.0, 1195.0, 403.0],
	[1195.0, 403.0, 1200.0, 405.0],
	[1200.0, 405.0, 1246.0, 386.0],
	[1246.0, 386.0, 1246.0, 383.0],
	[1246.0, 383.0, 1243.0, 380.0],
	[1243.0, 380.0, 1244.0, 325.0],
	[1244.0, 325.0, 1202.0, 307.0],
	[1202.0, 307.0, 1197.0, 307.0],
	[1197.0, 307.0, 1193.0, 313.0],
	[1193.0, 313.0, 1188.0, 312.0],
	[1188.0, 312.0, 1174.0, 295.0],
	[1174.0, 295.0, 1172.0, 271.0],
	[1172.0, 271.0, 1169.0, 266.0],
	[1169.0, 266.0, 1109.0, 240.0],
	[1109.0, 240.0, 1103.0, 240.0],
	[1103.0, 240.0, 1083.0, 264.0],
	[1083.0, 264.0, 1055.0, 264.0],
	[1055.0, 264.0, 1051.0, 261.0],
	[1051.0, 261.0, 1045.0, 245.0],
	[1045.0, 245.0, 1032.0, 242.0],
	[1032.0, 242.0, 1030.0, 244.0],
	[1030.0, 244.0, 1030.0, 266.0],
]

## This room's standalone doors (from the canonical DOORS table in
## level_01.gd:48-58 + the sides field). Standalone only; the
## reassembly level owns the single canonical instances.
const DOORS := [
	# (none — no door; open-floor boundary with the corridor)
]

## Cut points touching this room (listed cut-line endpoints).
const CUT_POINTS := [Vector2(1030.0, 266.0), Vector2(1030.0, 472.5)]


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
