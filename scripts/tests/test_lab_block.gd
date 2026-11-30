extends SceneTree
## Focused test: the Lab block on the Orion map (2026-12-01).
## Run: godot --headless --path . --script res://scripts/tests/test_lab_block.gd
## Exit 0 = all checks pass. Does NOT run the stale test_runner suite
## (written for the old tile-based level; out of scope).
##
## Seventeen Research Lab areas (xenobiology, ordnance, explab,
## robotics, RD office, genetics, lab, ordnance storage, testlab,
## firing range, breakroom, mechbay, cytology, checkpoint, server,
## burn chamber, freezer chamber) extracted from the SPLURT
## BoxStation map, each placed as a rigid unit (mirror/rotate/
## reposition) at scale 0.45, origin (1080, 390). The walkability
## check rasterizes the laboratory's REAL walkable shape from the
## ship polygons with a ray-casting point-in-polygon test — the same
## rule the placement search used in Python — and requires EVERY
## placed cell inside it. There is no separate corridor-band check
## here (unlike the medbay test): the lab slot's walkable shape IS
## the slot, so the walkable-shape check covers it.
##
## Scale note: at the medbay's 0.60 the slot holds only 712 walkable
## cells; a 240 s search at 0.50 placed only 8/17 pieces (689 cells).
## At 0.45 the slot holds 1251 walkable cells and the search found a
## full connected placement in 6 passes — so the lab is drawn at
## 0.45, the whole lab smaller rather than half the lab at medbay
## scale. The R corridor (137 cells, 25 items) is dropped, like the
## medbay corridor was.

const LabData := preload("res://scripts/levels/lab_block_data.gd")
const ShipData := preload("res://scripts/levels/ship_map_data.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")

const LAB_RECT := Rect2(1080, 390, 768, 414)  # world px (AREAS lab rect)
const GRID_ORIGIN := Vector2(1080, 390)  # world px of grid (0, 0)
const GRID_CELL := 14.4  # world px per grid cell (32 * 0.45)
const EXPECTED_COUNTS := {"Z": 272, "O": 94, "E": 86, "B": 84, "D": 67, "G": 58, "L": 40, "S": 37, "T": 36, "A": 32, "K": 30, "M": 29, "Y": 21, "C": 20, "V": 19, "U": 14, "F": 9}
## Lab props per part: [total, solid] (centre-cell rule).
const EXPECTED_PROPS := {"Z": [106, 42], "O": [49, 17], "E": [74, 38], "B": [116, 38], "D": [61, 20], "G": [54, 15], "L": [37, 13], "S": [16, 11], "T": [38, 10], "A": [16, 6], "K": [38, 10], "M": [12, 7], "Y": [33, 9], "C": [18, 7], "V": [19, 6], "U": [9, 0], "F": [5, 0]}
## Perimeter wall cells outside the real walkable shape, reviewed
## once (see the check at the end of _initialize()): 27 beyond the
## grid edge + 7 top row + 7 chamfer + 5 bottom row + 6 corner steps.
const KNOWN_BAD_WALLS := [Vector2i(8, 6), Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6), Vector2i(13, 6), Vector2i(15, 6), Vector2i(7, 26), Vector2i(6, 26), Vector2i(5, 26), Vector2i(4, 26), Vector2i(-1, 25), Vector2i(-1, 24), Vector2i(-1, 23), Vector2i(-1, 22), Vector2i(-1, 21), Vector2i(-1, 20), Vector2i(53, 13), Vector2i(53, 14), Vector2i(53, 15), Vector2i(53, 16), Vector2i(53, 17), Vector2i(53, 18), Vector2i(-1, 18), Vector2i(-1, 16), Vector2i(-1, 14), Vector2i(-1, 13), Vector2i(-1, 12), Vector2i(16, 26), Vector2i(34, 0), Vector2i(35, 0), Vector2i(36, 0), Vector2i(37, 0), Vector2i(39, 0), Vector2i(40, 0), Vector2i(41, 0), Vector2i(49, 1), Vector2i(52, 6), Vector2i(51, 5), Vector2i(23, 3), Vector2i(32, -1), Vector2i(31, -1), Vector2i(30, -1), Vector2i(29, -1), Vector2i(52, 27), Vector2i(53, 26), Vector2i(53, 25), Vector2i(53, 24), Vector2i(53, 22), Vector2i(53, 21), Vector2i(53, 20), Vector2i(51, 27)]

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


func _initialize() -> void:
	# --- 1. Data extraction integrity (from lab_godot_data.json) ---
	_check(LabData.MAP.size() == 52, "MAP has 52 rows", str(LabData.MAP.size()))
	var cols_ok := true
	for row in LabData.MAP:
		if (row as String).length() != 49:
			cols_ok = false
	_check(cols_ok, "MAP rows are 49 cols")
	_check(LabData.WALLTYPE.size() == 52, "WALLTYPE has 52 rows")
	_check(LabData.PROPS.size() == 759, "PROPS has 759 rows", str(LabData.PROPS.size()))
	var total := 0
	for letter in EXPECTED_COUNTS:
		var cells: Array = LabData.part_cells(letter)
		_check(cells.size() == EXPECTED_COUNTS[letter], "part %s cell count" % letter, "%d (expected %d)" % [cells.size(), EXPECTED_COUNTS[letter]])
		total += cells.size()
	_check(total == 948, "seventeen parts total 948 cells", str(total))
	_check(LabData.lab_props().size() == 701, "lab props = 701", str(LabData.lab_props().size()))
	# Props per part (centre-cell rule) + every prop key has a
	# sprite in PROP_TEXTURES.
	for letter in EXPECTED_PROPS:
		var props: Array = LabData.part_props(letter)
		var solid := 0
		var keys_ok := true
		for row in props:
			if row[3]:
				solid += 1
			if not LabData.PROP_TEXTURES.has(row[0]):
				keys_ok = false
				print("  prop key missing texture: " + str(row[0]))
		var exp: Array = EXPECTED_PROPS[letter]
		_check(props.size() == exp[0] and solid == exp[1], "part %s props = %d (%d solid)" % [letter, exp[0], exp[1]], "%d props, %d solid" % [props.size(), solid])
		_check(keys_ok, "part %s prop keys all have textures" % letter)
	# The dropped corridor is not a placed part; the Persian part
	# names are the translator's (the user never named the lab parts).
	_check(not "R" in LabData.LAB_PARTS, "R corridor not placed")
	_check(LabData.PART_NAMES["Z"] == "زیست بیگانه" and LabData.PART_NAMES["B"] == "رباتیک" and LabData.PART_NAMES["G"] == "ژنتیک", "parts named in Persian")
	var perim: Array = LabData.perimeter_wall_cells()
	# 247 raw wall cells, minus the 2 that land on the door gaps
	# ((33,27),(34,27)) and are skipped by _transformed_wall_map().
	_check(perim.size() == 245, "perimeter wall cells = 245", str(perim.size()))
	var rects: Array[Rect2] = LabData.perimeter_wall_rects()
	var covered := 0
	for r in rects:
		covered += int(r.size.x / LabData.CELL) * int(r.size.y / LabData.CELL)
	_check(covered == perim.size(), "wall rects cover exactly the perimeter cells", "%d rects -> %d cells" % [rects.size(), covered])
	_check(rects.size() > 0, "merged wall rects exist", str(rects.size()))
	var rows_ok := true
	for c in perim:
		var row: int = LabData.wall_sheet_row(c.x, c.y)
		if row < 0 or row > 36:
			rows_ok = false
	_check(rows_ok, "wall sheet rows in 0..36")
	# Transform round-trips: every transformed cell's floor art
	# comes from its own original cell, and every cell centre maps
	# exactly onto its transformed cell's centre.
	var sources_ok := true
	var centres_ok := true
	for letter in EXPECTED_COUNTS:
		for y in range(52):
			for x in range(49):
				if (LabData.MAP[y] as String)[x] != letter:
					continue
				var nc: Vector2i = LabData.transform_cell(letter, x, y)
				if LabData.cell_source(nc) != Vector2i(x, y):
					sources_ok = false
				var pc: Vector2 = LabData.transform_point(letter, Vector2(x * 32 + 16, y * 32 + 16))
				if not (is_equal_approx(pc.x, nc.x * 32 + 16) and is_equal_approx(pc.y, nc.y * 32 + 16)):
					centres_ok = false
	_check(sources_ok, "cell_source round-trips for all 948 cells")
	_check(centres_ok, "transform_point maps every cell centre exactly")
	# --- 2. Placement math ---
	_check(is_equal_approx(LabData.LAB_SCALE, 0.45), "scale = 0.45", str(LabData.LAB_SCALE))
	_check(LabData.LAB_ORIGIN == Vector2(1080, 390), "origin = (1080, 390)", str(LabData.LAB_ORIGIN))
	var block_size: Vector2 = LabData.BLOCK_LOCAL_SIZE * LabData.LAB_SCALE
	_check(is_equal_approx(block_size.x, 763.2) and is_equal_approx(block_size.y, 403.2), "scaled block size 763.2 x 403.2", str(block_size))
	var block_rect := Rect2(LabData.LAB_ORIGIN, block_size)
	_check(LAB_RECT.encloses(block_rect), "block inside lab rect", str(block_rect))
	# Door gaps clear of block WALLS (the generator skips wall
	# cells on DOOR_GAP_CELLS; two cells (33,27),(34,27) would
	# otherwise have been walls).
	var gaps_clear := true
	for c in perim:
		if LabData.DOOR_GAP_CELLS.has(c):
			gaps_clear = false
			print("  wall cell on door gap: " + str(c))
	_check(gaps_clear, "no perimeter wall cell on a door gap")
	# The doorway itself must be passable: at least one gap column
	# has its row-26 cell NOT a wall, so the player can step north
	# out of the door. (No merged-rect check here: E's south wall
	# runs along row 26 right up to door 1, so its merged rect
	# overlaps the door rect's corner — the passage is still clear
	# via the 1-cell jog at col 12, and door 2 opens straight onto
	# Z floor at row 26.)
	var door1_step := not perim.has(Vector2i(12, 26))
	var door2_step := not perim.has(Vector2i(33, 26)) or not perim.has(Vector2i(34, 26))
	_check(door1_step, "door 1 passage: step north open at col 12 (col 11 is E's wall)")
	_check(door2_step, "door 2 passage: step north open at cols 33-34 (Z floor)")
	# The step cell itself is walkable ship floor (door 1) — door
	# 2's step cells are lab floor, covered by the walkability
	# check below.
	_check(_walkable(LabData.to_world(Vector2(12 * 32 + 16, 26 * 32 + 16))), "door 1 step cell (12,26) is walkable ship floor")
	# Each door actually leads into the lab: lab floor within two
	# rows north of each door gap.
	var cell_owner := {}
	for letter in EXPECTED_COUNTS:
		for c in LabData.part_cells(letter):
			cell_owner[c] = letter
	var door1_ok := false
	var door2_ok := false
	for c in cell_owner:
		if c.y >= 25 and c.y <= 26 and (c.x == 11 or c.x == 12):
			door1_ok = true
		if c.y >= 25 and c.y <= 26 and (c.x == 33 or c.x == 34):
			door2_ok = true
	_check(door1_ok, "lab floor within 2 rows north of door 1 gap")
	_check(door2_ok, "lab floor within 2 rows north of door 2 gap")
	# Connectivity: every part shares floor edges with another part
	# (one connected block).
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
	var stack := ["Z"]
	while not stack.is_empty():
		var n: String = stack.pop_back()
		if seen.has(n):
			continue
		seen[n] = true
		for m in adj.get(n, []):
			stack.append(m)
	_check(seen.size() == 17, "all 17 parts connected via shared floor edges", "reached %d: %s" % [seen.size(), str(seen.keys())])
	_check(cell_owner.size() == 948, "no two parts share a cell (948 distinct cells)", str(cell_owner.size()))
	print("  shared edges per pair: " + str(shared))
	# --- 3. Built scene ---
	var level: Node2D = LEVEL_SCENE.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var block: Node2D = level.get_node_or_null("LabBlock")
	_check(block != null, "level has LabBlock node")
	if block == null:
		_finish()
		return
	var floor_layer: Node2D = block.get_node_or_null("LabFloor")
	_check(floor_layer != null and floor_layer.get_child_count() == 948, "floor layer has 948 cell sprites", str(floor_layer.get_child_count()) if floor_layer != null else "missing")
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
		var src: Vector2i = LabData.cell_source(cell)
		var tex: AtlasTexture = (spr as Sprite2D).texture
		if tex.region.position != Vector2(src.x * 32, src.y * 32):
			art_ok = false
			print("  wrong floor art: " + spr.name + " region " + str(tex.region.position) + " expected " + str(Vector2(src.x * 32, src.y * 32)))
	_check(art_ok, "floor sprites use their original cell's art")
	var walls_body: StaticBody2D = block.get_node_or_null("LabWalls")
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
	var props_layer: Node2D = block.get_node_or_null("LabProps")
	if props_layer != null:
		decor = props_layer.get_child_count()
	_check(solid == 249, "solid props = 249", str(solid))
	_check(decor == 452, "decor props = 452", str(decor))
	_check(solid + decor == 701, "total placed props = 701", str(solid + decor))
	# Every floor sprite centre inside the lab rect.
	var inside := true
	for spr in floor_layer.get_children():
		if not LAB_RECT.has_point((spr as Sprite2D).position):
			inside = false
			print("  floor sprite outside lab rect: " + spr.name + " at " + str((spr as Sprite2D).position))
	_check(inside, "all floor sprite centres inside lab rect")
	# THE check: every floor sprite centre inside the laboratory's
	# ACTUAL walkable shape (ship polygons).
	var walk_out := 0
	for spr in floor_layer.get_children():
		var pos: Vector2 = (spr as Sprite2D).position
		if not _walkable(pos):
			walk_out += 1
			print("  floor sprite outside walkable shape: " + spr.name + " at " + str(pos))
	_check(walk_out == 0, "all 948 floor cells inside the real walkable shape", "%d outside" % walk_out)
	# Perimeter walls: a wall sprite may sit on void (wall over
	# empty ship floor). The placement search only constrained floor
	# cells, so the block's perimeter walls legitimately fall
	# outside the walkable shape wherever the slot's walkable shape
	# ends — 52 cells, reviewed once and encoded here (same pattern
	# as the medbay test's 3 known T-chamfer cells):
	# - 27 beyond the grid edge (x=-1: 11, x=53: 12, y=-1: 4),
	#   on the ship's wall band around the slot;
	# - 7 on the top row (row 0, cols 34-41), the north wall band;
	# - 7 on the chamfer (row 6, cols 8-15), the slot's chamfered
	#   north-west edge north of robotics;
	# - 5 on the bottom row (row 26, cols 4-7 and 16), the south
	#   wall band south of explab;
	# - 6 on corner steps ((49,1), (52,6), (51,5), (23,3), (52,27),
	#   (51,27)), where the hull outline jogs.
	# Any wall outside this list is a real regression (a wall
	# floating in walkable floor).
	var bad_walls := []
	for c in perim:
		var wpos: Vector2 = LabData.to_world(Vector2(c.x * 32 + 16, c.y * 32 + 16))
		if not _walkable(wpos):
			bad_walls.append(c)
	var known := {}
	for c in KNOWN_BAD_WALLS:
		known[c] = true
	var bad_ok := bad_walls.size() == KNOWN_BAD_WALLS.size()
	for c in bad_walls:
		if not known.has(c):
			bad_ok = false
			print("  unexpected wall outside walkable shape: " + str(c))
	_check(bad_ok, "perimeter walls outside walkable shape = only the 52 known boundary cells", str(bad_walls))
	_finish()


func _finish() -> void:
	print("test_lab_block: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
