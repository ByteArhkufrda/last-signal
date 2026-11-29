extends SceneTree
## Focused test: the Medbay clinic block on the Orion map.
## Run: godot --headless --path . --script res://scripts/tests/test_medbay_clinic.gd
## Exit 0 = all checks pass. Does NOT run the stale test_runner suite
## (written for the old tile-based level; out of scope).

const MedbayData := preload("res://scripts/levels/medbay_clinic_data.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")

const CLINIC_RECT := Rect2(1026, 1236, 792, 546)  # world px
const NORTH_DOOR := Rect2(1206, 1200, 96, 48)  # world px
const EAST_DOOR := Rect2(1788, 1422, 48, 96)  # world px
const EXPECTED_COUNTS := {"L": 41, "W": 110, "T": 70, "C": 98, "P": 35, "G": 37}

var _passed := 0
var _failed := 0


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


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
	_check(total == 391, "six parts total 391 cells", str(total))
	_check(MedbayData.clinic_props().size() == 70, "clinic props = 70", str(MedbayData.clinic_props().size()))
	var perim: Array = MedbayData.perimeter_wall_cells()
	_check(perim.size() == 102, "perimeter wall cells = 102", str(perim.size()))
	var rects: Array[Rect2] = MedbayData.perimeter_wall_rects()
	var covered := 0
	for r in rects:
		covered += int(r.size.x / MedbayData.CELL) * int(r.size.y / MedbayData.CELL)
	_check(covered == perim.size(), "wall rects cover exactly the perimeter cells", "%d rects -> %d cells" % [rects.size(), covered])
	var rows_ok := true
	for c in perim:
		var row: int = MedbayData.wall_sheet_row(c.x, c.y)
		if row < 0 or row > 29:
			rows_ok = false
	_check(rows_ok, "wall sheet rows in 0..29")
	# --- 2. Placement math ---
	_check(is_equal_approx(MedbayData.MEDBAY_SCALE, 0.60), "scale = 0.60", str(MedbayData.MEDBAY_SCALE))
	_check(MedbayData.MEDBAY_ORIGIN == Vector2(1052, 1248), "origin = (1052, 1248)", str(MedbayData.MEDBAY_ORIGIN))
	var block_size: Vector2 = MedbayData.BLOCK_LOCAL_SIZE * MedbayData.MEDBAY_SCALE
	_check(is_equal_approx(block_size.x, 614.4) and is_equal_approx(block_size.y, 441.6), "scaled block size 614.4 x 441.6", str(block_size))
	var block_rect := Rect2(MedbayData.MEDBAY_ORIGIN, block_size)
	_check(CLINIC_RECT.encloses(block_rect), "block inside clinic rect", str(block_rect))
	# Lobby north opening (MAP row 2, cols 26-30) covers the north
	# door gap in x (>= 99%) and its top edge meets the door's
	# bottom edge (y 1248), so the doorway leads straight into
	# the lobby with no gap.
	var opening := Rect2(MedbayData.to_world(Vector2(26 * 32, 2 * 32)), Vector2(5 * 32, 32) * MedbayData.MEDBAY_SCALE)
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
	_check(floor_layer != null and floor_layer.get_child_count() == 391, "floor layer has 391 cell sprites", str(floor_layer.get_child_count()) if floor_layer != null else "missing")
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
	_check(solid == 48, "solid props = 48", str(solid))
	_check(decor == 22, "decor props = 22", str(decor))
	_check(solid + decor == 70, "total placed props = 70", str(solid + decor))
	# Every floor sprite centre inside the clinic rect.
	var inside := true
	for spr in floor_layer.get_children():
		if not CLINIC_RECT.has_point((spr as Sprite2D).position):
			inside = false
			print("  floor sprite outside clinic rect: " + spr.name + " at " + str((spr as Sprite2D).position))
	_check(inside, "all floor sprite centres inside clinic rect")
	_finish()


func _finish() -> void:
	print("test_medbay_clinic: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
