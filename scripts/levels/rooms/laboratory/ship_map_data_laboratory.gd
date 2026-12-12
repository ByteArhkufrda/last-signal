extends RefCounted
## Last Signal — Orion room geometry: laboratory (آزمایشگاه تحقیقاتی), separated 2026-11-30.
##
## Construction A (authorised): the single floor polygon in
## scripts/levels/ship_map_data.gd split by the 8 door-centre cut lines
## + cut (a) east of hole 2 + the comms cut x=1030, WITHOUT cut (b),
## applied as 0.5-px flat-ended buffers -> exactly 7 pieces, each with
## exactly one AREAS rect centre. Union of the 7 room floors == the
## original floor to 0.35 px^2 (0.0001%). This room's floor polygon(s)
## are its buffered-cut component PLUS its owned strips: D2, D3.
## Every vertex is either verbatim from ship_map_data.gd or a listed
## cut point (cut-line endpoint, or a 0.5-px strip corner derived from
## one). Coordinates are image px (1280x720); the room script applies
## MAP_SCALE at build, like ship_map_data.gd.
##
## Holes: each of the 4 holes is split by the segment joining its two
## incident cut endpoints (every hole has exactly two); the parts in
## HOLE_POLYGONS are this room's. Hole parts here: hole 4 (456.5 px^2).
## Walls: WALL_SEGMENTS are the original outline + hole edges, split at
## every cut point lying on them, each sub-segment assigned to the room
## whose floor is adjacent. Cut lines / door spans are NEVER wall
## segments: the closed door is the only blocker across each gap.
## Cut points touching this room: Vector2(399.556, 263.0), Vector2(433.0, 263.0), Vector2(504.0, 290.0), Vector2(537.0, 290.0)

const ROOM_KEY := "laboratory"
const AREA_NAME := "آزمایشگاه تحقیقاتی"
const AREA_RECT := Rect2(360, 130, 256, 138)
const SPAWN_IMAGE := Vector2(488, 224)  # moved +0/+25 image px 2026-12-05: (488, 199) sits inside the lab-block wall rect, see laboratory.gd SPAWN
const MAP_SCALE := 3.0

## Floor polygon(s) of this room, image px (flat x, y pairs).
const FLOOR_POLYGONS := [
	[539.0, 284.0, 559.0, 284.0, 562.0, 287.0, 576.0, 287.0, 608.0, 260.0, 613.0, 259.0, 616.0, 256.0, 616.0, 170.0, 601.0, 147.0, 598.0, 139.0, 591.0, 132.0, 584.0, 130.0, 564.0, 130.0, 559.0, 134.0, 524.0, 134.0, 519.0, 130.0, 497.0, 130.0, 489.0, 134.0, 477.0, 147.0, 458.0, 158.0, 438.0, 158.0, 434.0, 162.0, 395.0, 162.0, 391.0, 164.0, 377.0, 179.0, 370.0, 182.0, 358.0, 194.0, 358.0, 252.0, 363.0, 258.0, 375.0, 259.0, 378.0, 257.0, 398.0, 257.0, 400.0, 259.0, 399.611, 262.5, 399.556, 262.5, 399.556, 263.5, 433.0, 263.5, 433.0, 262.5, 433.0, 259.0, 435.0, 257.0, 455.0, 257.0, 457.0, 259.0, 455.0, 270.0, 471.0, 286.0, 479.0, 287.0, 482.0, 284.0, 502.0, 284.0, 504.0, 286.0, 504.0, 289.5, 504.0, 290.5, 537.0, 290.5, 537.0, 289.5, 537.0, 286.0],
]

## This room's parts of the 4 solid-island holes, image px.
const HOLE_POLYGONS := [
	[433.0, 263.0, 433.0, 259.0, 435.0, 257.0, 455.0, 257.0, 457.0, 259.0, 455.0, 270.0, 471.0, 286.0, 479.0, 287.0, 482.0, 284.0, 502.0, 284.0, 504.0, 286.0, 504.0, 290.0, 471.5, 286.5],
]

## Wall segments of this room, image px: [x1, y1, x2, y2] per edge.
## One SegmentShape2D per edge (O-6 fallback (i): CollisionPolygon2D
## BUILD_SEGMENTS closes the loop, so polygon runs cannot express the
## door-span gaps).
const WALL_SEGMENTS := [
	[537.0, 290.0, 537.0, 286.0],
	[537.0, 286.0, 539.0, 284.0],
	[539.0, 284.0, 559.0, 284.0],
	[559.0, 284.0, 562.0, 287.0],
	[562.0, 287.0, 576.0, 287.0],
	[576.0, 287.0, 608.0, 260.0],
	[608.0, 260.0, 613.0, 259.0],
	[613.0, 259.0, 616.0, 256.0],
	[616.0, 256.0, 616.0, 170.0],
	[616.0, 170.0, 601.0, 147.0],
	[601.0, 147.0, 598.0, 139.0],
	[598.0, 139.0, 591.0, 132.0],
	[591.0, 132.0, 584.0, 130.0],
	[584.0, 130.0, 564.0, 130.0],
	[564.0, 130.0, 559.0, 134.0],
	[559.0, 134.0, 524.0, 134.0],
	[524.0, 134.0, 519.0, 130.0],
	[519.0, 130.0, 497.0, 130.0],
	[497.0, 130.0, 489.0, 134.0],
	[489.0, 134.0, 477.0, 147.0],
	[477.0, 147.0, 458.0, 158.0],
	[458.0, 158.0, 438.0, 158.0],
	[438.0, 158.0, 434.0, 162.0],
	[434.0, 162.0, 395.0, 162.0],
	[395.0, 162.0, 391.0, 164.0],
	[391.0, 164.0, 377.0, 179.0],
	[377.0, 179.0, 370.0, 182.0],
	[370.0, 182.0, 358.0, 194.0],
	[358.0, 194.0, 358.0, 252.0],
	[358.0, 252.0, 363.0, 258.0],
	[363.0, 258.0, 375.0, 259.0],
	[375.0, 259.0, 378.0, 257.0],
	[378.0, 257.0, 398.0, 257.0],
	[398.0, 257.0, 400.0, 259.0],
	[400.0, 259.0, 399.556, 263.0],
	[433.0, 259.0, 435.0, 257.0],
	[435.0, 257.0, 455.0, 257.0],
	[455.0, 257.0, 457.0, 259.0],
	[457.0, 259.0, 455.0, 270.0],
	[455.0, 270.0, 471.0, 286.0],
	[471.0, 286.0, 479.0, 287.0],
	[479.0, 287.0, 482.0, 284.0],
	[482.0, 284.0, 502.0, 284.0],
	[502.0, 284.0, 504.0, 286.0],
	[504.0, 286.0, 504.0, 290.0],
	[433.0, 263.0, 433.0, 259.0],
]

## This room's standalone doors (from the canonical DOORS table in
## level_01.gd:48-58 + the sides field). Standalone only; the
## reassembly level owns the single canonical instances.
const DOORS := [
	{"index": 2, "pos": Vector2(417, 263), "rot": 0.0, "sides": ["central_corridor", "laboratory"]},
	{"index": 3, "pos": Vector2(521, 290), "rot": 0.0, "sides": ["central_corridor", "laboratory"]},
]

## Cut points touching this room (listed cut-line endpoints).
const CUT_POINTS := [Vector2(399.556, 263.0), Vector2(433.0, 263.0), Vector2(504.0, 290.0), Vector2(537.0, 290.0)]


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
