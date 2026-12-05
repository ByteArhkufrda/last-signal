extends SceneTree
## ORION standalone lab — tests for the room-local lab puzzles.
## Run: godot --headless --path . --script res://scripts/tests/test_rooms_lab.gd
## Exit 0 = all checks pass.
##
## Two halves: pure-logic tests on the room-local Puzzles copy (no
## scene) and scene tests on a live play_laboratory.tscn (which adds
## the real AudioManager + real HUD before the mission, so no
## StubHUD is needed — the real HUD's labels are read instead).
## The scene half drives the real flow: S opens each panel, the AI
## event fires once on a near-miss, the chip E-read + gray rejection,
## the touchpad rhythm (real press durations), the chain locks, the
## keycard pickup, the rhythm playback after puzzle 2, and the
## panel-gated music layers. Placement is validated twice: polygon
## rules (inside FLOOR_POLYGONS, outside HOLE_POLYGONS, free stand
## point 45 px away) and BFS reachability from spawn over a 12-px
## walkability grid derived from the floor polygon.

const Puzzles := preload("res://scripts/levels/rooms/laboratory/lab_puzzles_laboratory.gd")
const LabMission := preload("res://scripts/levels/rooms/laboratory/lab_puzzles_mission_laboratory.gd")
const MapData := preload("res://scripts/levels/rooms/laboratory/ship_map_data_laboratory.gd")
const RoomLabData := preload("res://scripts/levels/rooms/laboratory/lab_block_data_laboratory.gd")
const LevelLabData := preload("res://scripts/levels/lab_block_data.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/play_laboratory.tscn")

## Spawn (world px): (488, 224) image x 3.0 (moved 2026-12-05: the
## old (488, 199) spawn overlapped a lab-block wall rect).
const SPAWN := Vector2(1464, 672)
## Stand points (world px): 45 px from the station, inside S_RANGE 48.
const STANDS := {
	"optics": Vector2(1170, 600),
	"chip_V": Vector2(1635, 510), "chip_G": Vector2(1635, 555),
	"chip_R": Vector2(1635, 600), "chip_X": Vector2(1635, 645),
	"tracker": Vector2(1725, 600),
	"vault": Vector2(1770, 495),
}

var _passed := 0
var _failed := 0
var _play: Node2D
var _mission: Node
var _player: CharacterBody2D
var _audio: Node
var _hud: CanvasLayer
var _solved_signal_ids: Array = []
var _gs: Node


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


func _initialize() -> void:
	_gs = root.get_node("GameState")
	_gs.reset_all()
	_gs.puzzle_solved.connect(_on_puzzle_solved)
	_test_trace()
	_test_chips()
	_test_rhythm()
	_test_chain_and_state()
	_test_lab_block_data()
	await _test_scene()
	_finish()


func _on_puzzle_solved(id: int) -> void:
	_solved_signal_ids.append(id)


func _finish() -> void:
	print("test_rooms_lab: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## --- Lab block port (2026-12-05): the room-local lab data copy
## must still match level_01's original, and the live standalone
## room must build the same LabBlock level_01 builds (948 floor
## cells, 245 wall sprites, 249 solid + 452 decor props). ---
func _test_lab_block_data() -> void:
	_check(RoomLabData.MAP == LevelLabData.MAP, "lab block: room MAP matches level_01 original")
	_check(RoomLabData.PROPS == LevelLabData.PROPS, "lab block: room PROPS matches level_01 original")
	_check(RoomLabData.PART_TRANSFORMS == LevelLabData.PART_TRANSFORMS, "lab block: room PART_TRANSFORMS matches level_01 original")
	_check(RoomLabData.lab_props().size() == 701, "lab block: room data yields 701 props", str(RoomLabData.lab_props().size()))
	var room_walls: Array = RoomLabData.perimeter_wall_cells()
	var level_walls: Array = LevelLabData.perimeter_wall_cells()
	_check(room_walls.size() == 245 and room_walls == level_walls, "lab block: perimeter wall cells = 245, matching level_01", str(room_walls.size()))
	var rows_ok := true
	for c in room_walls:
		if RoomLabData.wall_sheet_row(c.x, c.y) != LevelLabData.wall_sheet_row(c.x, c.y):
			rows_ok = false
	_check(rows_ok, "lab block: wall sheet rows match level_01")
	_check(RoomLabData.perimeter_wall_rects().size() == LevelLabData.perimeter_wall_rects().size(), "lab block: merged wall rects match level_01", str(RoomLabData.perimeter_wall_rects().size()))


func _test_lab_block_live() -> void:
	var room: Node2D = _play.get("room")
	var block: Node = room.get_node_or_null("LabBlock")
	_check(block != null, "lab block: room has LabBlock node")
	if block == null:
		return
	var floor_layer: Node = block.get_node_or_null("LabFloor")
	_check(floor_layer != null and floor_layer.get_child_count() == 948, "lab block: floor layer has 948 cell sprites", str(floor_layer.get_child_count()) if floor_layer != null else "missing")
	var walls_body: StaticBody2D = block.get_node_or_null("LabWalls")
	var shape_count := 0
	var sprite_count := 0
	if walls_body != null:
		for ch in walls_body.get_children():
			if ch is CollisionShape2D:
				shape_count += 1
			elif ch is Sprite2D:
				sprite_count += 1
	_check(sprite_count == 245, "lab block: wall sprites = 245", str(sprite_count))
	_check(shape_count == RoomLabData.perimeter_wall_rects().size(), "lab block: wall collision shapes = merged rects", "%d shapes vs %d rects" % [shape_count, RoomLabData.perimeter_wall_rects().size()])
	var solid := 0
	for ch in block.get_children():
		if (ch.name as String).begins_with("Prop_"):
			solid += 1
	var props_layer: Node = block.get_node_or_null("LabProps")
	var decor: int = props_layer.get_child_count() if props_layer != null else -1
	_check(solid == 249, "lab block: solid props = 249", str(solid))
	_check(decor == 452, "lab block: decor props = 452", str(decor))
	_check(solid + decor == 701, "lab block: total placed props = 701", str(solid + decor))


## --- Pure logic: puzzle 1 (beam trace), room-local copy. ---
func _test_trace() -> void:
	var solved: Dictionary = Puzzles.MIRRORS_SOLVED.duplicate()
	_check(Puzzles.trace(solved) == ["V", "G", "R"], "trace: solved mirrors give [V,G,R]", str(Puzzles.trace(solved)))
	_check(Puzzles.is_solved(solved), "trace: is_solved true for the solution")
	var init: Dictionary = Puzzles.MIRRORS_INITIAL.duplicate()
	_check(Puzzles.trace(init) == [], "trace: initial mirrors lose the beam", str(Puzzles.trace(init)))
	_check(not Puzzles.is_solved(init), "trace: is_solved false initially")
	var m: Dictionary = Puzzles.MIRRORS_INITIAL.duplicate()
	Puzzles.toggle_mirror(m, Vector2i(2, 1))
	_check(str(m[Vector2i(2, 1)]) == "\\", "trace: toggle / -> \\")
	Puzzles.toggle_mirror(m, Vector2i(2, 1))
	_check(str(m[Vector2i(2, 1)]) == "/", "trace: toggle \\ -> /")
	var reaching := 0
	var near_misses := 0
	var decoy_hit := false
	for bits in 8:
		var mm := {}
		for i in 3:
			mm[Puzzles.MIRROR_CELLS[i]] = "\\" if (bits >> i) & 1 == 1 else "/"
		var seen: Array = Puzzles.trace(mm)
		if not seen.is_empty() and Puzzles.trace_path(mm).has(Puzzles.SENSOR):
			reaching += 1
			_check(seen == ["V", "G", "R"], "trace: the only reaching state is [V,G,R]", str(seen))
		if Puzzles.is_near_miss(mm):
			near_misses += 1
			_check(mm == {Vector2i(2, 1): "\\", Vector2i(2, 3): "\\", Vector2i(4, 3): "\\"}, "trace: near-miss is exactly (\\,\\,\\)", str(mm))
		var path: Array = Puzzles.trace_path(mm)
		if path.has(Vector2i(1, 0)) or path.has(Vector2i(5, 1)):
			decoy_hit = true
	_check(reaching == 1, "trace: exactly 1 of 8 states reaches the sensor", str(reaching))
	_check(near_misses == 1, "trace: exactly 1 of 8 states is a near-miss", str(near_misses))
	_check(not decoy_hit, "trace: no beam ever visits a decoy cell")
	var spath: Array = Puzzles.trace_path(solved)
	_check(spath == [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0)], "trace: solved path cells in order", str(spath))


## --- Pure logic: puzzle 2 (chips), room-local copy. ---
func _test_chips() -> void:
	var slots: Array = []
	var res: Dictionary = Puzzles.chip_try(slots, "X")
	_check(not bool(res["ok"]) and str(res["reason"]) == "glitch", "chips: gray chip is a glitch")
	_check(slots.is_empty(), "chips: gray chip is not added to slots")
	res = Puzzles.chip_try(slots, "V")
	_check(bool(res["ok"]) and not bool(res["solved"]), "chips: V placed, not solved yet")
	_check(slots == ["V"], "chips: slots hold V after one placement", str(slots))
	res = Puzzles.chip_try(slots, "R")
	_check(bool(res["ok"]) and not bool(res["solved"]), "chips: R as second chip is still ok (judged at the third)")
	_check(slots == ["V", "R"], "chips: slots hold V,R after two placements", str(slots))
	res = Puzzles.chip_try(slots, "G")
	_check(not bool(res["ok"]) and str(res["reason"]) == "wrong", "chips: V,R,G is the wrong order")
	_check(slots.is_empty(), "chips: wrong order clears the slots")
	slots.clear()
	Puzzles.chip_try(slots, "V")
	Puzzles.chip_try(slots, "G")
	res = Puzzles.chip_try(slots, "V")
	_check(not bool(res["ok"]) and str(res["reason"]) == "wrong", "chips: V,G,V is the wrong order")
	_check(slots.is_empty(), "chips: wrong order clears the slots")
	slots.clear()
	Puzzles.chip_try(slots, "V")
	Puzzles.chip_try(slots, "V")
	Puzzles.chip_try(slots, "V")
	_check(slots.is_empty(), "chips: V,V,V is wrong and clears")
	slots.clear()
	Puzzles.chip_try(slots, "V")
	Puzzles.chip_try(slots, "G")
	res = Puzzles.chip_try(slots, "R")
	_check(bool(res["ok"]) and bool(res["solved"]), "chips: V,G,R solves")
	_check(slots == ["V", "G", "R"], "chips: solved slots stay V,G,R", str(slots))


## --- Pure logic: puzzle 3 (rhythm), room-local copy. ---
func _test_rhythm() -> void:
	_check(Puzzles.classify_press(0.1) == "S", "rhythm: 0.10s is S")
	_check(Puzzles.classify_press(0.24) == "S", "rhythm: 0.24s is S")
	_check(Puzzles.classify_press(0.25) == "M", "rhythm: 0.25s boundary is M")
	_check(Puzzles.classify_press(0.4) == "M", "rhythm: 0.40s is M")
	_check(Puzzles.classify_press(0.59) == "M", "rhythm: 0.59s is M")
	_check(Puzzles.classify_press(0.6) == "L", "rhythm: 0.60s boundary is L")
	_check(Puzzles.classify_press(0.8) == "L", "rhythm: 0.80s is L")
	_check(Puzzles.classify_press(1.5) == "L", "rhythm: 1.50s is L")
	_check(Puzzles.rhythm_matches(["S", "S", "S", "L", "M", "M"]), "rhythm: target matches")
	_check(not Puzzles.rhythm_matches(["S", "S", "S", "L", "M", "S"]), "rhythm: last tap wrong does not match")
	_check(not Puzzles.rhythm_matches(["S", "S", "S", "L", "M"]), "rhythm: short pattern does not match")
	var classes: Array = []
	for b in Puzzles.BEATS:
		classes.append(Puzzles.classify_press(float(b)))
	_check(classes == ["S", "S", "S", "L", "M", "M"], "rhythm: doc beats classify to the target", str(classes))


## --- Pure logic: chain locks + GameState. ---
func _test_chain_and_state() -> void:
	var none := {1: false, 2: false, 3: false}
	_check(Puzzles.lock_message(1, none) == "", "chain: puzzle 1 never locked")
	_check(Puzzles.lock_message(2, none) != "", "chain: puzzle 2 locked until 1 solved")
	_check(Puzzles.lock_message(3, none) != "", "chain: puzzle 3 locked until 2 solved")
	var one := {1: true, 2: false, 3: false}
	_check(Puzzles.lock_message(2, one) == "", "chain: puzzle 2 opens after 1")
	_check(Puzzles.lock_message(3, one) != "", "chain: puzzle 3 still locked after 1")
	var two := {1: true, 2: true, 3: false}
	_check(Puzzles.lock_message(3, two) == "", "chain: puzzle 3 opens after 2")
	_check(_gs.light_order == ["V", "G", "R"], "state: light_order is V,G,R")
	_check(not bool(_gs.solved.get(1, true)) and not bool(_gs.solved.get(2, true)) and not bool(_gs.solved.get(3, true)), "state: nothing solved at start")
	_check(_gs.has_keycard == false, "state: no keycard at start")
	_solved_signal_ids.clear()
	_gs.solve(1)
	_check(bool(_gs.solved.get(1, false)), "state: solve(1) marks puzzle 1")
	_check(_solved_signal_ids == [1], "state: solve(1) emits puzzle_solved(1)", str(_solved_signal_ids))
	_gs.reset_all()
	_check(not bool(_gs.solved.get(1, true)), "state: reset_all clears puzzle 1")


## --- Scene tests: live play_laboratory.tscn. ---
func _test_scene() -> void:
	_play = PLAY_SCENE.instantiate()
	root.add_child(_play)
	await create_timer(0.5).timeout
	_mission = _play.get_node("Mission")
	_player = _play.get_node("Player")
	_audio = _play.get_node("AudioManager")
	_hud = _play.get_node("HUD")
	_check(_mission != null, "scene: room mission exists")
	_check(_player != null, "scene: player exists")
	_check(_audio != null, "scene: AudioManager exists (added by the play scene)")
	_check(_hud != null, "scene: HUD exists (added by the play scene)")
	_check(bool(_mission.get("_active")), "scene: room mission is always active (no new-game gate)")
	_check(_player.global_position.distance_to(SPAWN) < 1.0, "scene: player stays at spawn (1464,672)", str(_player.global_position))
	var doors := 0
	for node in _play.get_tree().get_nodes_in_group("doors"):
		if _play.is_ancestor_of(node):
			doors += 1
	_check(doors == 2, "scene: standalone door copies == 2", str(doors))
	_test_lab_block_live()
	_check((_mission.get("_room_bbox") as Rect2).has_point(SPAWN), "scene: mission room bbox contains the spawn")
	_check((_mission.get("_room_bbox") as Rect2) == (_play.get("room") as Node2D).room_bbox(), "scene: mission bbox == room.room_bbox()")
	await _test_destiny_board()
	await _test_movement()
	_check(not bool(_audio.get("_lab_music_on")), "music: silent at mission ready — only while solving")
	_check(not _any_layer_playing(), "music: no layer playing at mission ready")
	_check(not _audio.is_ambient_playing(), "music: ambient silent at mission ready")
	_test_placement_rules()
	_test_bfs_reachability()
	_test_station_nodes()
	_test_sensor_text_fits()
	await _test_door_lock()
	await _test_objective_in_lab()
	await _test_tracker_lock()
	await _test_optics_flow()
	await _test_chip_read()
	await _test_vault_lock()
	await _test_tracker_flow()
	await _test_touchpad_flow()
	_gs.reset_all()


## --- Destiny board (generic contract): shows once on room entry,
## get_objectives() lists the 3 live rows (one per puzzle), ticks flip
## as state is driven, B reopens, Esc / close() hides it. State is
## driven by direct assignment (as previous tests do); GameState is
## reset at the end so later tests start clean. Runs before
## _test_movement: the open board freezes the player, so movement can
## only be tested after it is closed. ---
func _board() -> Control:
	return _mission.get("_board")


func _check_objectives(rows: Array, ids: Array, titles: Array, hints: Array, dones: Array, label: String) -> void:
	_check(rows.size() == 3, "board: " + label + " has exactly 3 rows", str(rows.size()))
	if rows.size() != 3:
		return
	for i in 3:
		var row := rows[i] as Dictionary
		_check(str(row.get("id", "")) == str(ids[i]), "board: " + label + " row %d id" % i, str(row.get("id", "")))
		_check(str(row.get("title", "")) == str(titles[i]), "board: " + label + " row %d title" % i, str(row.get("title", "")))
		_check(str(row.get("hint", "")) == str(hints[i]), "board: " + label + " row %d hint" % i, str(row.get("hint", "")))
		_check(bool(row.get("done", false)) == bool(dones[i]), "board: " + label + " row %d done=%s" % [i, str(dones[i])], str(row.get("done", false)))


func _board_expectations(dones: Array) -> Array:
	return [
		["puzzle_light", "puzzle_chips", "puzzle_rhythm"],
		["بازسازی نور", "چیدن تراشه‌ها", "ریتم روی صفحه‌ی ضربان"],
		["پرتو را از فیلترها بگذران: بنفش ← سبز ← قرمز", "به ترتیب رنگ‌های نور در ردیاب بچین", "ریتم تراشه‌ها را بزن و کی‌کارت را بردار"],
		dones,
	]


func _check_board(label: String, dones: Array) -> void:
	var exp := _board_expectations(dones)
	_check_objectives(_mission.get_objectives(), exp[0], exp[1], exp[2], exp[3], label + " (get_objectives)")
	_check_objectives(_board().objectives(), exp[0], exp[1], exp[2], exp[3], label + " (board copy)")


func _press_board_key() -> void:
	Input.action_press("destiny_board")
	for i in 3:
		await physics_frame
	Input.action_release("destiny_board")
	await process_frame


func _test_destiny_board() -> void:
	_gs.reset_all()
	# (a) The board appears on room entry (shown once, player
	# frozen while it is open).
	_check(_board() != null, "board: mission built the board")
	_check(_mission.get_node_or_null("DestinyBoardLayer") != null, "board: DestinyBoardLayer exists")
	_check(bool(_mission.get("_board_shown")), "board: shown once on entry")
	_check(_board().visible, "board: visible on room entry")
	_check(_board().board_title() == "تابلوی سرنوشت — آزمایشگاه", "board: title is the lab title", _board().board_title())
	# Sizing (layout correction 2026-12-01): the viewport is only
	# 640x360, so the panel must be 560x330 and the close button
	# must sit inside it — a taller panel cut the footer/button off.
	_check(_board().PANEL_SIZE == Vector2(560, 330), "board: panel is 560x330 (fits the 640x360 viewport)", str(_board().PANEL_SIZE))
	var btn: Button = _board().get("_close_button")
	var close_rect := Rect2(btn.position, btn.size)
	var pr: Rect2 = _board().panel_rect()
	_check(pr.has_point(close_rect.position) and pr.has_point(close_rect.end - Vector2(1, 1)), "board: close button is inside the panel", str(close_rect))
	_check(_player.input_frozen, "board: player frozen while the board is open")
	# (b) get_objectives() returns exactly the 3 contract rows,
	# all undone fresh.
	_check_board("fresh", [false, false, false])
	# (c) Ticks flip when state is driven by direct assignment:
	# puzzle 1 solved (the solve also exercises the live
	# puzzle_solved refresh path while the board is open).
	_gs.solve(1)
	await process_frame
	_check_board("after solve(1)", [true, false, false])
	# Puzzles 2-3 driven by direct assignment to _gs.solved.
	var solved: Dictionary = _gs.solved
	solved[2] = true
	solved[3] = true
	_board().refresh(_mission.get_objectives())
	_check_board("after solved[2,3] assigned", [true, true, true])
	# Reset so the later flows start clean.
	_gs.reset_all()
	_board().refresh(_mission.get_objectives())
	_check_board("after reset", [false, false, false])
	# (d) B reopens after dismiss: Esc closes, B opens again.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not _board().visible, "board: Esc closes it")
	_check(not _player.input_frozen, "board: player unfrozen after Esc")
	await _press_board_key()
	_check(_board().visible, "board: B reopens it after dismiss")
	_check(_player.input_frozen, "board: player frozen again after B reopen")
	# (e) Esc and close() both hide it.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not _board().visible, "board: Esc hides it again")
	await _press_board_key()
	_check(_board().visible, "board: B reopens it again")
	_board().close()
	_check(not _board().visible, "board: close() hides it")
	_check(not _player.input_frozen, "board: player unfrozen after close()")
	_gs.reset_all()


## Player can move >= 50 px (test_orion_rooms pattern).
func _test_movement() -> void:
	var max_move := 0.0
	for action in ["move_right", "move_left", "move_down", "move_up"]:
		_player.global_position = SPAWN
		_player.velocity = Vector2.ZERO
		Input.action_press(action)
		for i in 30:
			await physics_frame
		Input.action_release(action)
		max_move = maxf(max_move, _player.global_position.distance_to(SPAWN))
	_check(max_move >= 50.0, "scene: player can move in the standalone room", "max %.0f px" % max_move)
	_player.global_position = SPAWN
	_player.velocity = Vector2.ZERO


## Ray casting: is `pt` inside the polygon?
func _point_in_polygon(pt: Vector2, poly: PackedVector2Array) -> bool:
	var inside := false
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if (a.y > pt.y) != (b.y > pt.y):
			var xin: float = (b.x - a.x) * (pt.y - a.y) / (b.y - a.y) + a.x
			if pt.x < xin:
				inside = not inside
	return inside


func _in_floor(pt: Vector2) -> bool:
	for poly in MapData.floor_polygons():
		if _point_in_polygon(pt, poly):
			return true
	return false


func _in_hole(pt: Vector2) -> bool:
	for poly in MapData.hole_polygons():
		if _point_in_polygon(pt, poly):
			return true
	return false


func _check_station_rules(pos: Vector2, stand: Vector2, label: String) -> void:
	_check(_in_floor(pos), "placement: %s is inside FLOOR_POLYGONS" % label, str(pos))
	_check(not _in_hole(pos), "placement: %s is outside HOLE_POLYGONS" % label, str(pos))
	_check(_in_floor(stand), "placement: %s stand point is inside the floor" % label, str(stand))
	_check(not _in_hole(stand), "placement: %s stand point is outside the hole" % label, str(stand))
	_check(pos.distance_to(stand) <= LabMission.S_RANGE, "placement: %s stand point is within S_RANGE" % label, "%.0f px" % pos.distance_to(stand))


func _test_placement_rules() -> void:
	_check_station_rules(Puzzles.OPTICS_POS, STANDS["optics"], "optics table")
	_check_station_rules(Puzzles.TRACKER_POS, STANDS["tracker"], "tracker device")
	_check_station_rules(Puzzles.VAULT_POS, STANDS["vault"], "sample vault")
	for cid in ["V", "G", "R", "X"]:
		_check_station_rules(Puzzles.CHIP_POSITIONS[cid], STANDS["chip_" + cid], "chip " + cid)


## Walkability grid: 12-px cells, centre = cell * 12 + 6; walkable
## when the centre is inside the floor polygon and outside the hole.
func _cell_of(pt: Vector2) -> Vector2i:
	return Vector2i(floori(pt.x / 12.0), floori(pt.y / 12.0))


func _cell_centre(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 12 + 6, cell.y * 12 + 6)


func _cell_walkable(cell: Vector2i) -> bool:
	var pt := _cell_centre(cell)
	return _in_floor(pt) and not _in_hole(pt)


func _bfs(from: Vector2i, to: Vector2i) -> bool:
	var seen := {from: true}
	var queue: Array = [from]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == to:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + d
			if _cell_walkable(nxt) and not seen.has(nxt):
				seen[nxt] = true
				queue.append(nxt)
	return false


func _test_bfs_reachability() -> void:
	var start := _cell_of(SPAWN)
	_check(_cell_walkable(start), "reach: spawn cell is walkable", str(start))
	for key in STANDS.keys():
		var target := _cell_of(STANDS[key])
		_check(_cell_walkable(target), "reach: %s stand cell is walkable" % key, str(target))
		_check(_bfs(start, target), "reach: spawn -> %s stand" % key, str(target))


func _test_station_nodes() -> void:
	for node_name in ["OpticsTable", "TrackerDevice", "SampleVault", "Chip_V", "Chip_G", "Chip_R", "Chip_X"]:
		_check(_mission.get_node_or_null(node_name) != null, "scene: station node exists: " + node_name)
	_check(_mission.get_node("OpticsTable").global_position.distance_to(Puzzles.OPTICS_POS) < 1.0, "scene: optics table at its world position")
	_check(_mission.get_node("TrackerDevice").global_position.distance_to(Puzzles.TRACKER_POS) < 1.0, "scene: tracker at its world position")
	_check(_mission.get_node("SampleVault").global_position.distance_to(Puzzles.VAULT_POS) < 1.0, "scene: vault at its world position")
	for cid in ["V", "G", "R", "X"]:
		_check(_mission.get_node("Chip_" + cid).global_position.distance_to(Puzzles.CHIP_POSITIONS[cid]) < 1.0, "scene: chip %s at its world position" % cid)


func _hud_message() -> String:
	return str(_hud.get_node("MessageLabel").text)


func _hud_objective() -> String:
	return str(_hud.get_node("ObjectiveLabel").text)


func _teleport_to(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	await create_timer(0.15).timeout


## Teleport next to a station and press S (medbay pattern:
## action_press + physics frames, so the mission's just_pressed
## check sees it).
func _press_s_near(pos: Vector2) -> void:
	_player.global_position = pos + Vector2(24, 0)
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_down")
	await physics_frame
	await physics_frame
	Input.action_release("move_down")
	await create_timer(0.1).timeout


## Teleport next to a chip and press E (the player's E-interact).
func _press_e_near(pos: Vector2) -> void:
	_player.global_position = pos + Vector2(24, 0)
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("interact")
	await physics_frame
	await physics_frame
	Input.action_release("interact")
	await create_timer(0.1).timeout


## One key tap for the panel (medbay pattern: physical keycode +
## process frames).
func _press_key(code: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


## Hold Space for `secs` real seconds, then release (the touchpad
## classifies the press by its real duration).
func _tap(secs: float) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = KEY_SPACE
	down.pressed = true
	Input.parse_input_event(down)
	if secs > 0.05:
		await create_timer(secs).timeout
	else:
		await process_frame
	var up := InputEventKey.new()
	up.physical_keycode = KEY_SPACE
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


func _panel() -> Control:
	return _mission.get("_panel")


## Lab music (panel-gated, 2026-12-01): only while a puzzle panel
## is open. Helpers read the AudioManager's layer state.
func _layer_volumes() -> Array:
	var out := []
	for lp in (_audio.get("_layer_players") as Array):
		out.append(float(lp.volume_db))
	return out


func _any_layer_playing() -> bool:
	for lp in (_audio.get("_layer_players") as Array):
		if bool(lp.playing):
			return true
	return false


func _check_music(on: bool, vols: Array, label: String) -> void:
	_check(bool(_audio.get("_lab_music_on")) == on, "music: " + label + " on=" + str(on), "lab_music_on=" + str(_audio.get("_lab_music_on")))
	_check(_layer_volumes() == vols, "music: " + label + " volumes " + str(vols), str(_layer_volumes()))
	# The ambient hum follows the same gate: on exactly when a
	# panel is open, silent otherwise.
	_check(_audio.is_ambient_playing() == on, "music: " + label + " ambient playing=" + str(on), "is_ambient_playing=" + str(_audio.is_ambient_playing()))
	if on:
		_check(_any_layer_playing(), "music: " + label + " a layer is playing")
	else:
		_check(not _any_layer_playing(), "music: " + label + " no layer playing")


func _test_sensor_text_fits() -> void:
	# Regression (review 2026-12-01): the optics sensor text was drawn
	# on one line in the side column (x = panel.x + 356, 184 px to the
	# panel edge) but wrapped at the full-panel width 520 — the waiting
	# text (220 px at size 14) overflowed the panel border by 16 px,
	# the solved text (289 px) by 105 px. The panel now wraps it at
	# SENSOR_COL_WIDTH; every wrapped line must fit the column.
	var panel: Control = _panel()
	var col_w: float = panel.PANEL_SIZE.x - 356.0 - 20.0
	_check(is_equal_approx(float(panel.SENSOR_COL_WIDTH), col_w), "panel: sensor column width is 184 px", str(panel.SENSOR_COL_WIDTH))
	var f: Font = panel.get_theme_default_font()
	for label in ["waiting", "solved"]:
		var text: String = Puzzles.SENSOR_TEXT if label == "waiting" else "سیگنال بازسازی شد: بنفش ← سبز ← قرمز"
		var lines: Array = panel._wrap_text(f, text, 14, float(panel.SENSOR_COL_WIDTH))
		_check(lines.size() > 1, "panel: sensor %s text wraps in the column" % label, str(lines))
		var widest := 0.0
		for line in lines:
			widest = maxf(widest, f.get_string_size(str(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		_check(widest <= float(panel.SENSOR_COL_WIDTH), "panel: sensor %s text fits the 184 px column" % label, "widest %.1f px" % widest)


## Regression (review 2026-12-01): the room door copy had lost the
## original's locked/set_locked (the medbay copy kept it) — a locked
## lab door must stay shut for the sensor and must shut at once when
## locked while open.
func _test_door_lock() -> void:
	var door: Node = (_play.get("room") as Node2D).get_node("AutoDoor2")
	_check(door != null and door.has_method("set_locked"), "door: room door has set_locked (original parity)")
	door.set_locked(true)
	_player.global_position = Vector2(417, 263) * 3.0
	_player.velocity = Vector2.ZERO
	for i in 6:
		await physics_frame
	_check(not bool(door.get("is_open")), "door: locked door stays shut for the sensor")
	door.set_locked(false)
	for i in 6:
		await physics_frame
	_check(bool(door.get("is_open")), "door: unlocked door opens for the sensor")
	door.set_locked(true)
	_check(not bool(door.get("is_open")), "door: locking an open door shuts it at once")
	door.set_locked(false)
	_player.global_position = SPAWN
	_player.velocity = Vector2.ZERO
	for i in 6:
		await physics_frame


func _test_objective_in_lab() -> void:
	await _teleport_to(SPAWN)
	await create_timer(0.2).timeout
	_check(_hud_objective() == _mission.current_text(), "scene: lab objective shows in the lab", _hud_objective())
	# HUD / minimap naming (review 2026-12-01): the standalone room
	# names itself "آزمایشگاه تحقیقاتی" everywhere the player sees it.
	_check(str(_play.get("current_area")) == "آزمایشگاه تحقیقاتی", "scene: play root area is آزمایشگاه تحقیقاتی", str(_play.get("current_area")))
	_check(str((_play.get("room") as Node2D).get("current_area")) == "آزمایشگاه تحقیقاتی", "scene: room area is آزمایشگاه تحقیقاتی")
	_check(str(_hud.get_node("MinimapLabel").text) == "آزمایشگاه تحقیقاتی", "scene: minimap label is آزمایشگاه تحقیقاتی", str(_hud.get_node("MinimapLabel").text))
	# Walking in the lab with no panel open: silence.
	_check(not bool(_audio.get("_lab_music_on")), "music: still silent walking in the lab (no panel open)")
	_check(not _audio.is_ambient_playing(), "music: ambient still silent walking in the lab")


func _test_tracker_lock() -> void:
	await _press_s_near(Puzzles.TRACKER_POS)
	_check(not _panel().visible, "scene: tracker locked before puzzle 1")
	_check(_hud_message().contains("قفل است"), "scene: tracker lock shows a message", _hud_message())


func _test_optics_flow() -> void:
	await _press_s_near(Puzzles.OPTICS_POS)
	var panel: Control = _panel()
	_check(panel.visible and str(panel.get("mode")) == "optics", "scene: S opens the optics panel")
	# Music starts with the panel: base only (nothing solved yet).
	_check_music(true, [-6.0, -80.0, -80.0], "optics open: base only")
	# Esc closes the panel and the music stops with it; S reopens.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not panel.visible, "music: Esc closes the optics panel")
	_check_music(false, [-6.0, -80.0, -80.0], "optics closed by Esc: silent")
	await _press_s_near(Puzzles.OPTICS_POS)
	_check(panel.visible and str(panel.get("mode")) == "optics", "music: S reopens the optics panel")
	_check_music(true, [-6.0, -80.0, -80.0], "optics reopened: base only")
	# Near-miss: A -> \, then B -> \ gives trace [V,G] and fires
	# the AI event exactly once.
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	var state: Dictionary = _mission.get("_optics_state")
	_check(bool(state["ai_event"]), "scene: AI event fired on the near-miss")
	_check(bool(state["dim"]), "scene: AI event cut the lights (dim)")
	_check(str(state["mirrors"][Vector2i(2, 1)]) == "/", "scene: AI event scrambled mirror A back to /")
	_check(_hud.get("_flash_tween") != null, "scene: AI event flashed the emergency colour")
	_check(panel.visible, "scene: optics panel stays open after the AI event")
	# Solve: A -> \ and C -> / (B is already \).
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.2).timeout
	_check(bool(_gs.solved.get(1, false)), "scene: puzzle 1 solved")
	_check(not panel.visible, "scene: optics panel closed after solving")
	_check(not _player.input_frozen, "scene: player unfrozen after puzzle 1")
	# The panel closed with the solve, so the music stopped too.
	_check_music(false, [-6.0, -80.0, -80.0], "optics solved: silent after close")
	# The solved optics table no longer opens.
	await _press_s_near(Puzzles.OPTICS_POS)
	_check(not panel.visible, "scene: solved optics does not reopen")


func _test_chip_read() -> void:
	await _press_e_near(Puzzles.CHIP_POSITIONS["V"])
	var read: Dictionary = _mission.get("_chips_read")
	_check(bool(read.get("V", false)), "scene: E reads chip V (mission records it)")
	_check(_hud_message().contains("بنفش"), "scene: chip V log shows on the HUD", _hud_message())


func _test_vault_lock() -> void:
	await _press_s_near(Puzzles.VAULT_POS)
	_check(not _panel().visible, "scene: vault locked before puzzle 2")
	_check(_hud_message().contains("قفل است"), "scene: vault lock shows a message", _hud_message())


func _test_tracker_flow() -> void:
	await _press_s_near(Puzzles.TRACKER_POS)
	var panel: Control = _panel()
	_check(panel.visible and str(panel.get("mode")) == "tracker", "scene: S opens the tracker panel")
	# Puzzle 1 is solved, so the tension layer joins the base.
	_check_music(true, [-6.0, -6.0, -80.0], "tracker open: base + tension")
	# Esc closes the tracker panel too; S reopens it.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not panel.visible, "music: Esc closes the tracker panel")
	_check_music(false, [-6.0, -6.0, -80.0], "tracker closed by Esc: silent")
	await _press_s_near(Puzzles.TRACKER_POS)
	_check(panel.visible and str(panel.get("mode")) == "tracker", "music: S reopens the tracker panel")
	_check_music(true, [-6.0, -6.0, -80.0], "tracker reopened: base + tension")
	# Gray chip first: glitch, slots stay empty.
	for i in 3:
		await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	var state: Dictionary = _mission.get("_tracker_state")
	_check((state["slots"] as Array).is_empty(), "scene: gray chip rejected, slots empty")
	# Wrong order: V, R, then G completes the triplet wrong.
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	state = _mission.get("_tracker_state")
	_check((state["slots"] as Array) == ["V", "R"], "scene: partial order V,R kept until the third chip", str(state["slots"]))
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	state = _mission.get("_tracker_state")
	_check((state["slots"] as Array).is_empty(), "scene: wrong order clears the slots")
	# Correct order: V, G, R (sel is 1 after the wrong triplet,
	# so one A brings it back to V).
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.1).timeout
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	await create_timer(0.3).timeout
	_check(bool(_gs.solved.get(2, false)), "scene: puzzle 2 solved")
	_check(not panel.visible, "scene: tracker panel closed after solving")
	_check_music(false, [-6.0, -6.0, -80.0], "tracker solved: silent after close")
	# The full rhythm plays after puzzle 2 (beats + 0.2 s each).
	_check(bool(_mission.get("_rhythm_playing")), "scene: rhythm plays after puzzle 2")
	await create_timer(4.2).timeout
	_check(not bool(_mission.get("_rhythm_playing")), "scene: rhythm finished")
	_check(_hud_message().contains("ریتم کامل"), "scene: rhythm-complete message shows", _hud_message())


func _test_touchpad_flow() -> void:
	await _press_s_near(Puzzles.VAULT_POS)
	var panel: Control = _panel()
	_check(panel.visible and str(panel.get("mode")) == "touchpad", "scene: S opens the touchpad panel")
	# Puzzles 1-2 solved: all three layers while solving.
	_check_music(true, [-6.0, -6.0, -6.0], "touchpad open: all three layers")
	# Esc closes the touchpad panel too; S reopens it.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	_check(not panel.visible, "music: Esc closes the touchpad panel")
	_check_music(false, [-6.0, -6.0, -6.0], "touchpad closed by Esc: silent")
	await _press_s_near(Puzzles.VAULT_POS)
	_check(panel.visible and str(panel.get("mode")) == "touchpad", "music: S reopens the touchpad panel")
	_check_music(true, [-6.0, -6.0, -6.0], "touchpad reopened: all three layers")
	# Wrong rhythm first: six shorts.
	for i in 6:
		await _tap(0.0)
	var state: Dictionary = _mission.get("_touchpad_state")
	_check((state["got"] as Array).is_empty(), "scene: wrong rhythm clears the taps")
	_check(panel.visible, "scene: touchpad stays open after a wrong rhythm")
	# Correct rhythm: S S S L M M (real press durations).
	await _tap(0.0)
	await _tap(0.0)
	await _tap(0.0)
	await _tap(0.8)
	await _tap(0.4)
	await _tap(0.4)
	await create_timer(0.3).timeout
	_check(bool(_gs.solved.get(3, false)), "scene: puzzle 3 solved")
	_check(_gs.has_keycard, "scene: keycard received")
	_check(not panel.visible, "scene: touchpad panel closed after solving")
	_check_music(false, [-6.0, -6.0, -6.0], "touchpad solved: silent after close")
	_check(_mission.get("_keycard").visible, "scene: keycard sprite appears on the vault")
	# The real HUD keeps only the LAST message: _open_vault shows
	# the vault text, then _ai_say("p3_open") overwrites it in the
	# same call stack (test_lab_puzzles' StubHUD kept a history
	# array, so it could find the vault text there). Assert both
	# halves where they land: the vault text in the panel's own
	# state, the AI line as the HUD's final message.
	var touch_state: Dictionary = _mission.get("_touchpad_state")
	_check(str(touch_state.get("message", "")) == Puzzles.VAULT_TEXT, "scene: vault panel names sample zero", str(touch_state.get("message", "")))
	_check(_hud_message().contains("دیدی؟"), "scene: AI speaks after the vault opens", _hud_message())
