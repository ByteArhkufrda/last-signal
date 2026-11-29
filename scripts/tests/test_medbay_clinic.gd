extends SceneTree
## Focused test: the Medbay clinic block on the Orion map (v2).
## Run: godot --headless --path . --script res://scripts/tests/test_medbay_clinic.gd
## Exit 0 = all checks pass. Does NOT run the stale test_runner suite
## (written for the old tile-based level; out of scope).
##
## v2 (2026-11-30): seven parts (surgery added), each placed as a
## rigid unit (mirror/rotate/reposition); scale stays 0.60, origin
## (1052.4, 1248). The walkability check rasterizes the clinic's
## REAL walkable shape from the ship polygons (hull outline minus
## the wall-wedge hole, chamfered corners, north wall band) with a
## ray-casting point-in-polygon test — the same rule the placement
## search used in Python — and requires EVERY placed cell inside
## it (v1: 19-20 cells outside). A second check keeps floor cells
## out of the corridor bands (walkable ship floor that is not
## clinic interior: rows 0-2 east of the wedge, row 3 east of the
## wedge, the east-door gap strip).

const MedbayData := preload("res://scripts/levels/medbay_clinic_data.gd")
const ShipData := preload("res://scripts/levels/ship_map_data.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")

const CLINIC_RECT := Rect2(1026, 1236, 792, 546)  # world px
const NORTH_DOOR := Rect2(1206, 1200, 96, 48)  # world px
const EAST_DOOR := Rect2(1788, 1422, 48, 96)  # world px
const GRID_ORIGIN := Vector2(1052.4, 1248)  # world px of grid (0, 0)
const GRID_CELL := 19.2  # world px per grid cell (32 * 0.6)
const EXPECTED_COUNTS := {"L": 41, "W": 110, "T": 70, "C": 98, "P": 35, "G": 37, "S": 22}

var _passed := 0
var _failed := 0


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


## Ray-casting point-in-polygon (same rule as the Python search:
## a crossing counts when the edge straddles the point's y).
func _point_in_poly(p: Vector2, poly: PackedVector2Array) -> bool:
	var inside := false
	var j: int = poly.size() - 1
	for i in poly.size():
		var xi: float = poly[i].x
		var yi: float = poly[i].y
		var xj: float = poly[j].x
		var yj: float = poly[j].y
		if (yi > p.y) != (yj > p.y):
			var x_int: float = (xj - xi) * (p.y - yi) / (yj - yi) + xi
			if p.x < x_int:
				inside = not inside
		j = i
	return inside


## True if a world point is on walkable ship floor: inside the hull
## outline and outside every wall-wedge hole.
func _walkable(p: Vector2) -> bool:
	var outlines: Array = ShipData.polygons(false)
	if outlines.is_empty() or not _point_in_poly(p, outlines[0]):
		return false
	for hole in ShipData.polygons(true):
		if _point_in_poly(p, hole):
			return false
	return true


## True if a grid cell is in a corridor band: walkable ship floor
## that is NOT clinic interior (east of the wall wedge at rows
## 0-3, or the east-door gap strip at cols 39+). Only the lobby's
## entry rows may sit north of the clinic's interior.
func _in_corridor_band(gx: int, gy: int) -> bool:
	if gy <= 2 and gx >= 17:
		return true
	if gy == 3 and gx >= 18:
		return true
	if gy >= 9 and gy <= 13 and gx >= 39:
		return true
	if gy >= 14 and gy <= 17 and gx >= 40:
		return true
	return false


func _initialize() -> void:
	# --- 1. Data extraction integrity (from the zip's medbay.gd) ---
	_check(MedbayData.MAP.size() == 41, "MAP has 41 rows", str(MedbayData.MAP.size()))
	var cols_ok := true
	for row in MedbayData.MAP:
		if (row as String).length() != 53:
			cols_ok = false
	_check(cols_ok, "MAP rows are 53 cols")
	_check(MedbayData.WALLTYPE.size() == 41, "WALLTYPE has 41 rows")
	_check(MedbayData.PROPS.size() == 195, "PROPS has 195 rows", str(MedbayData.PROPS.size()))
	var total := 0
	for letter in EXPECTED_COUNTS:
		var cells: Array = MedbayData.part_cells(letter)
		_check(cells.size() == EXPECTED_COUNTS[letter], "part %s cell count" % letter, "%d (expected %d)" % [cells.size(), EXPECTED_COUNTS[letter]])
		total += cells.size()
	_check(total == 413, "seven parts total 413 cells", str(total))
	_check(MedbayData.clinic_props().size() == 86, "clinic props = 86", str(MedbayData.clinic_props().size()))
	# Surgery props: 16 rows, 11 solid + 5 decor, incl. 2 optables.
	var s_props: Array = MedbayData.part_props("S")
	var s_solid := 0
	var s_optable := 0
	for row in s_props:
		if row[3]:
			s_solid += 1
		if row[0] == "optable":
			s_optable += 1
	_check(s_props.size() == 16, "surgery props = 16", str(s_props.size()))
	_check(s_solid == 11 and s_props.size() - s_solid == 5, "surgery props 11 solid + 5 decor", "%d solid" % s_solid)
	_check(s_optable == 2, "surgery has 2 operating tables", str(s_optable))
	var perim: Array = MedbayData.perimeter_wall_cells()
	_check(perim.size() == 82, "perimeter wall cells = 82", str(perim.size()))
	var rects: Array[Rect2] = MedbayData.perimeter_wall_rects()
	var covered := 0
	for r in rects:
		covered += int(r.size.x / MedbayData.CELL) * int(r.size.y / MedbayData.CELL)
	_check(covered == perim.size(), "wall rects cover exactly the perimeter cells", "%d rects -> %d cells" % [rects.size(), covered])
	_check(rects.size() == 45, "merged wall rects = 45", str(rects.size()))
	var rows_ok := true
	for c in perim:
		var row: int = MedbayData.wall_sheet_row(c.x, c.y)
		if row < 0 or row > 29:
			rows_ok = false
	_check(rows_ok, "wall sheet rows in 0..29")
	# Transform round-trips: every transformed cell's floor art
	# comes from its own original cell, and every cell centre maps
	# exactly onto its transformed cell's centre.
	var sources_ok := true
	var centres_ok := true
	for letter in EXPECTED_COUNTS:
		for y in range(41):
			for x in range(53):
				if (MedbayData.MAP[y] as String)[x] != letter:
					continue
				var nc: Vector2i = MedbayData.transform_cell(letter, x, y)
				if MedbayData.cell_source(nc) != Vector2i(x, y):
					sources_ok = false
				var pc: Vector2 = MedbayData.transform_point(letter, Vector2(x * 32 + 16, y * 32 + 16))
				if not (is_equal_approx(pc.x, nc.x * 32 + 16) and is_equal_approx(pc.y, nc.y * 32 + 16)):
					centres_ok = false
	_check(sources_ok, "cell_source round-trips for all 413 cells")
	_check(centres_ok, "transform_point maps every cell centre exactly")
	# Recovery resolution: T is relabelled, not duplicated; S is
	# named surgery. (The user's 11-list numbers surgery 4 while
	# the confirmed 16-list numbers chemistry 4 — both kept.)
	_check(MedbayData.PART_NAMES["T"] == "مرکز درمان (ریکاوری)", "T relabelled treatment (recovery)", MedbayData.PART_NAMES["T"])
	_check(MedbayData.PART_NAMES["S"] == "جراحی", "S named surgery", MedbayData.PART_NAMES["S"])
	_check(MedbayData.PART_NUMBERS["S"] == 4 and MedbayData.PART_NUMBERS["C"] == 4, "dual numbering kept: surgery 4 (11-list), chemistry 4 (16-list)")
	# --- 2. Placement math ---
	_check(is_equal_approx(MedbayData.MEDBAY_SCALE, 0.60), "scale = 0.60", str(MedbayData.MEDBAY_SCALE))
	_check(MedbayData.MEDBAY_ORIGIN == Vector2(1052.4, 1248), "origin = (1052.4, 1248)", str(MedbayData.MEDBAY_ORIGIN))
	var block_size: Vector2 = MedbayData.BLOCK_LOCAL_SIZE * MedbayData.MEDBAY_SCALE
	_check(is_equal_approx(block_size.x, 729.6) and is_equal_approx(block_size.y, 518.4), "scaled block size 729.6 x 518.4", str(block_size))
	var block_rect := Rect2(MedbayData.MEDBAY_ORIGIN, block_size)
	_check(CLINIC_RECT.encloses(block_rect), "block inside clinic rect", str(block_rect))
	# Lobby north opening (transformed top row, grid cols 8-12)
	# covers the north door gap in x (100%) and its top edge meets
	# the door's bottom edge (y 1248), so the doorway leads straight
	# into the lobby with no gap.
	var c0: Vector2i = MedbayData.transform_cell("L", 26, 2)
	var opening := Rect2(MedbayData.to_world(Vector2(c0.x * 32, c0.y * 32)), Vector2(5 * 32, 32) * MedbayData.MEDBAY_SCALE)
	var x_cover: float = (minf(opening.end.x, NORTH_DOOR.end.x) - maxf(opening.position.x, NORTH_DOOR.position.x)) / NORTH_DOOR.size.x
	_check(x_cover >= 0.99, "lobby opening covers north door x-range", "%.1f%% — %s vs door %s" % [x_cover * 100.0, str(opening), str(NORTH_DOOR)])
	_check(opening.position.y <= NORTH_DOOR.end.y + 0.5, "lobby opening meets door bottom edge", "opening top y %.1f vs door bottom y %.1f" % [opening.position.y, NORTH_DOOR.end.y])
	# Door gaps clear of block WALLS (floor may overlap: the lobby
	# opening IS the doorway; the east door opens onto ship floor).
	var walls_clear := true
	for r in rects:
		var wr: Rect2 = MedbayData.to_world_rect(r)
		if wr.intersects(NORTH_DOOR) or wr.intersects(EAST_DOOR):
			walls_clear = false
			print("  wall rect in door gap: " + str(wr))
	_check(walls_clear, "no block wall rect intersects either door gap")
	# Connectivity: every part shares floor edges with another part
	# (one connected block, surgery included).
	var cell_owner := {}
	for letter in EXPECTED_COUNTS:
		for c in MedbayData.part_cells(letter):
			cell_owner[c] = letter
	var shared := {}
	for c in cell_owner:
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var nb: String = str(cell_owner.get(c + d, ""))
			if nb != "" and nb != cell_owner[c]:
				var a: String = cell_owner[c]
				var key: String = a + "-" + nb if a < nb else nb + "-" + a
				shared[key] = int(shared.get(key, 0)) + 1
	var adj := {}
	for key in shared:
		var pair: PackedStringArray = key.split("-")
		adj[pair[0]] = adj.get(pair[0], [])
		adj[pair[1]] = adj.get(pair[1], [])
		if not pair[1] in adj[pair[0]]:
			adj[pair[0]].append(pair[1])
		if not pair[0] in adj[pair[1]]:
			adj[pair[1]].append(pair[0])
	var seen := {}
	var stack := ["L"]
	while not stack.is_empty():
		var n: String = stack.pop_back()
		if seen.has(n):
			continue
		seen[n] = true
		for m in adj.get(n, []):
			stack.append(m)
	_check(seen.size() == 7, "all 7 parts connected via shared floor edges", "reached %d: %s" % [seen.size(), str(seen.keys())])
	var s_edges := 0
	for key in shared:
		if key.begins_with("S-") or key.ends_with("-S"):
			s_edges += int(shared[key])
	_check(s_edges >= 1, "surgery shares floor edges with the block", "%d shared edges: %s" % [s_edges, str(shared)])
	print("  shared edges per pair: " + str(shared))
	# --- 3. Built scene ---
	var level: Node2D = LEVEL_SCENE.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var block: Node2D = level.get_node_or_null("MedbayClinic")
	_check(block != null, "level has MedbayClinic node")
	if block == null:
		_finish()
		return
	var floor_layer: Node2D = block.get_node_or_null("MedbayFloor")
	_check(floor_layer != null and floor_layer.get_child_count() == 413, "floor layer has 413 cell sprites", str(floor_layer.get_child_count()) if floor_layer != null else "missing")
	var per_part_ok := true
	for letter in EXPECTED_COUNTS:
		var n := 0
		for spr in floor_layer.get_children():
			if (spr.name as String).begins_with("Cell_%s_" % letter):
				n += 1
		if n != EXPECTED_COUNTS[letter]:
			per_part_ok = false
			print("  part %s: %d sprites, expected %d" % [letter, n, EXPECTED_COUNTS[letter]])
	_check(per_part_ok, "floor sprites per part match counts")
	# Every floor sprite's texture region is its ORIGINAL cell's
	# art (a moved part keeps its own floor).
	var art_ok := true
	for spr in floor_layer.get_children():
		var parts: PackedStringArray = (spr.name as String).split("_")
		var cell := Vector2i(int(parts[2]), int(parts[3]))
		var src: Vector2i = MedbayData.cell_source(cell)
		var tex: AtlasTexture = (spr as Sprite2D).texture
		if tex.region.position != Vector2(src.x * 32, src.y * 32):
			art_ok = false
			print("  wrong floor art: " + spr.name + " region " + str(tex.region.position) + " expected " + str(Vector2(src.x * 32, src.y * 32)))
	_check(art_ok, "floor sprites use their original cell's art")
	var walls_body: StaticBody2D = block.get_node_or_null("MedbayClinicWalls")
	var shape_count := 0
	var sprite_count := 0
	for ch in walls_body.get_children():
		if ch is CollisionShape2D:
			shape_count += 1
		elif ch is Sprite2D:
			sprite_count += 1
	_check(shape_count == rects.size(), "wall collision shapes = merged rects", "%d shapes vs %d rects" % [shape_count, rects.size()])
	_check(sprite_count == perim.size(), "wall sprites = perimeter cells", "%d sprites vs %d cells" % [sprite_count, perim.size()])
	var solid := 0
	var decor := 0
	for ch in block.get_children():
		if (ch.name as String).begins_with("Prop_"):
			solid += 1
	var props_layer: Node2D = block.get_node_or_null("MedbayProps")
	if props_layer != null:
		decor = props_layer.get_child_count()
	_check(solid == 59, "solid props = 59", str(solid))
	_check(decor == 27, "decor props = 27", str(decor))
	_check(solid + decor == 86, "total placed props = 86", str(solid + decor))
	# Every floor sprite centre inside the clinic rect.
	var inside := true
	for spr in floor_layer.get_children():
		if not CLINIC_RECT.has_point((spr as Sprite2D).position):
			inside = false
			print("  floor sprite outside clinic rect: " + spr.name + " at " + str((spr as Sprite2D).position))
	_check(inside, "all floor sprite centres inside clinic rect")
	# THE v2 check: every floor sprite centre inside the clinic
	# room's ACTUAL walkable shape (ship polygons), and none in a
	# corridor band.
	var walk_out := 0
	var band_out := 0
	for spr in floor_layer.get_children():
		var pos: Vector2 = (spr as Sprite2D).position
		if not _walkable(pos):
			walk_out += 1
			print("  floor sprite outside walkable shape: " + spr.name + " at " + str(pos))
		var gx: int = int((pos.x - GRID_ORIGIN.x) / GRID_CELL)
		var gy: int = int((pos.y - GRID_ORIGIN.y) / GRID_CELL)
		if _in_corridor_band(gx, gy):
			band_out += 1
			print("  floor sprite in corridor band: " + spr.name + " grid (%d, %d)" % [gx, gy])
	_check(walk_out == 0, "all 413 floor cells inside the real walkable shape", "%d outside" % walk_out)
	_check(band_out == 0, "no floor cell in a corridor band", "%d in bands" % band_out)
	_finish()


func _finish() -> void:
	print("test_medbay_clinic: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
