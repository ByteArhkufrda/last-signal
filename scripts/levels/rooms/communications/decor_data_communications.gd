extends RefCounted
## Last Signal — communications room decor data (D1: floor and walls).
##
## Numbers and colours only; the builders live in floor_decor_communications.gd.
## Everything here is local to this module: nothing is shared with another
## room, and the art is the existing assets only (floor_tile, floor_atlas,
## wall_metal). Positions are world px; the room's spawn x is the only
## outside number (passed in), and the mood runs along x: pale blue steel in
## the west, turquoise at the coolant zone, red at the core.

## One floor tile is 16 art px drawn at 2 world px per art px -> 32 world px
## (D1b: it was 3 px per art px = 48 px, which made the tiles too coarse).
const TEXEL := 2.0
const TILE_PX := 32.0
## How far (world px) the wall band reaches outside the floor edge.
const WALL_THICKNESS := 24.0
## Layers (z_index): the flat map crop of the room is at -10 and stays.
const Z_WALL := -7
const Z_CABLE := -6
const Z_FLOOR := -5
const Z_DETAIL := -4

## The mood runs from the spawn (progress 0) to the core (progress 1),
## 350 px east of it (the room's CORE_OFFSET.x; a test pins them together).
const PROGRESS_SPAN := 350.0

## Colours: dark steel under the tiles, then a tint per progress stop. The
## art is dark, so the tints go above 1 on purpose (modulate allows it).
const FLOOR_BASE_COLOR := Color(0.05, 0.055, 0.07)
const FLOOR_STOPS := [
	[0.0, Color(1.0, 1.2, 1.5)],
	[0.4, Color(0.8, 1.45, 1.6)],
	[0.75, Color(1.2, 1.0, 1.15)],
	[1.0, Color(1.9, 0.8, 0.8)],
]
const WALL_STOPS := [
	[0.0, Color(1.1, 1.2, 1.4)],
	[0.4, Color(0.9, 1.3, 1.4)],
	[1.0, Color(1.7, 0.9, 0.9)],
]
## Seam lines between the tiles (turquoise, going to red near the core).
const SEAM_WIDTH := 2.0
const SEAM_STEP := 16.0
const SEAM_STOPS := [
	[0.0, Color(0.45, 0.75, 0.9, 0.4)],
	[0.4, Color(0.1, 0.9, 0.95, 0.75)],
	[0.75, Color(0.7, 0.45, 0.55, 0.6)],
	[1.0, Color(0.95, 0.15, 0.12, 0.8)],
]
## Cable bundles along the wall: a dark bundle and a thin coloured cable.
const CABLE_BUNDLE_COLOR := Color(0.07, 0.08, 0.1)
const CABLE_BUNDLE_WIDTH := 5.0
const CABLE_BUNDLE_OFFSET := 0.3
const CABLE_WIRE_WIDTH := 2.0
const CABLE_WIRE_OFFSET := 0.62
const CABLE_STOPS := [
	[0.0, Color(0.3, 0.6, 0.75)],
	[0.4, Color(0.1, 0.85, 0.9)],
	[1.0, Color(0.9, 0.12, 0.1)],
]
## Worn tiles: this share (percent) of the whole floor cells shows the
## cracked tile of floor_atlas.png (its right half).
const CRACK_PERCENT := 12
const CRACK_SALT := 7
const CRACK_REGION := Rect2(16, 0, 16, 16)
## Where a wall band may continue past a corner (px of overlap check).
const JOIN_DISTANCE := 1.0


## 0 at the spawn, 1 at the core, clamped.
static func progress(x: float, spawn_x: float) -> float:
	return clampf((x - spawn_x) / PROGRESS_SPAN, 0.0, 1.0)


## Colour at `t` along a list of [t, Color] stops (linear between them).
static func gradient(stops: Array, t: float) -> Color:
	var first: Array = stops[0]
	if t <= float(first[0]):
		return first[1]
	for i in range(1, stops.size()):
		var a: Array = stops[i - 1]
		var b: Array = stops[i]
		if t <= float(b[0]):
			var span: float = float(b[0]) - float(a[0])
			var k: float = 0.0 if span <= 0.0 else (t - float(a[0])) / span
			return (a[1] as Color).lerp(b[1], k)
	var last: Array = stops[stops.size() - 1]
	return last[1]


## Whether the whole floor cell (ix, iy) shows the cracked tile (fixed hash:
## the same cells every run).
static func is_cracked(ix: int, iy: int) -> bool:
	var h: int = posmod((ix * 73856093) ^ (iy * 19349663) ^ (CRACK_SALT * 83492791), 1000003)
	return h % 100 < CRACK_PERCENT


## Area of a simple polygon (shoelace, absolute value).
static func polygon_area(points: PackedVector2Array) -> float:
	var sum := 0.0
	var n: int = points.size()
	for i in n:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % n]
		sum += a.x * b.y - b.x * a.y
	return absf(sum) * 0.5
