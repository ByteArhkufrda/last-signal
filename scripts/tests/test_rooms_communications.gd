extends SceneTree
## Communications room, port step 1: the gate-ring puzzle and the destiny
## board. Run: godot --headless --path . --script res://scripts/tests/test_rooms_communications.gd
## Exit 0 = all checks pass.
##
## Parts: (1) placement: keycard, panel and gate inside the floor polygon,
## away from the walls and from each other, and BFS reachability over a
## walkability grid (everything is reachable before the gate opens, the
## entrance stays open, the east end is sealed until the gate opens);
## (2) the rings alone (coupling, solvability, keys, mouse); (3) the popup
## base; (4) the room flow through the real wiring (card, panel, popup,
## gate, mission); (5) the destiny board and get_objectives(); (6) the
## reassembled mode builds none of it.

const MapData := preload("res://scripts/levels/rooms/communications/ship_map_data_communications.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/play_communications.tscn")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/communications.tscn")
const RINGS_SCRIPT_PATH := "res://scripts/levels/rooms/communications/rings_communications.gd"
const POPUP_SCENE_PATH := "res://scenes/levels/rooms/communications/popup_communications.tscn"
const POPUP_SCRIPT_PATH := "res://scripts/levels/rooms/communications/popup_communications.gd"
const PAUSE_MENU_SCENE_PATH := "res://scenes/ui/pause_menu.tscn"
const NEW_SCRIPTS := [
	"res://scripts/levels/rooms/communications/popup_communications.gd",
	"res://scripts/levels/rooms/communications/rings_communications.gd",
	"res://scripts/levels/rooms/communications/panel_communications.gd",
	"res://scripts/levels/rooms/communications/keycard_communications.gd",
	"res://scripts/levels/rooms/communications/gate_communications.gd",
	"res://scripts/levels/rooms/communications/destiny_board_communications.gd",
]
const SHARED_SCRIPTS := [
	"res://scripts/levels/level_01_reassembled.gd",
	"res://scripts/ui/pause_menu.gd", "res://scripts/ui/hud.gd",
	"res://scripts/characters/player.gd", "res://scripts/systems/mission.gd",
]
const NEW_NAMES := ["popup_communications", "rings_communications", "panel_communications", "keycard_communications", "gate_communications", "destiny_board_communications"]

## Spawn (world px): (1110, 352) image x 3.
const SPAWN := Vector2(3330, 1056)
## A spot on the open west side (the entrance) and one in the sealed east end.
const WEST_SPOT := Vector2(3100, 1056)
const EAST_SPOT := Vector2(3480, 1056)
const SAFE_WALL := 40.0
const MIN_APART := 100.0
const GRID_STEP := 6.0
const WALK_MARGIN := 8.0
const PLAYER_HALF := 7.0
const GATE_SEEDS := 40
const GATE_DENIED_TEXT := "کارت دسترسی لازم است"
const POPUP_CONFIRM_TIME := 0.6
const POPUP_ESC := ["ui_cancel", "pause"]

var _passed := 0
var _failed := 0


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


func assert_true(ok: bool, label: String) -> void:
	_check(ok, label)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	var ok: bool = actual == expected
	_check(ok, label, "" if ok else "got %s, expected %s" % [str(actual), str(expected)])


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	paused = false
	await _test_layout()
	await _test_reach()
	await _test_rings()
	await _test_popup()
	await _test_pause_menu()
	await _test_flow()
	await _test_board()
	await _test_reassembled()
	print("test_rooms_communications: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## A standalone play scene with the board of the first frames closed.
func _new_play() -> Node2D:
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	play.mission._close_board()
	await process_frame
	return play


func _free_play(play: Node) -> void:
	play.queue_free()
	await process_frame
	await process_frame


func _wall_distance(p: Vector2) -> float:
	var best := INF
	for seg in MapData.wall_segments():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])))
	return best


func _in_floor(p: Vector2) -> bool:
	for poly in MapData.floor_polygons():
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


func _in_hole(p: Vector2) -> bool:
	for poly in MapData.hole_polygons():
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


## True when a script declares a global class: a line that starts with
## class_name (a comment that only mentions the word does not count).
func _declares_class_name(path: String) -> bool:
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges().begins_with("class_name "):
			return true
	return false


## ---- Part 1: placement ----------------------------------------------
func _test_layout() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var panel: Node2D = room.get_node_or_null("Panel")
	var keycard: Node2D = room.get_node_or_null("Keycard")
	var gate: StaticBody2D = room.get_node_or_null("Gate")
	assert_true(panel != null and keycard != null and gate != null, "the standalone room builds the panel, the keycard and the gate")
	if panel == null or keycard == null or gate == null:
		await _free_play(play)
		return
	assert_eq([room.ROOM_KEY, room.AREA_NAME, room.spawn_world()], ["communications", "محوطه‌ی مخابرات", SPAWN], "the room keeps its key, its area name and its spawn")
	assert_eq([keycard.position, panel.position, gate.position], [SPAWN + room.KEYCARD_OFFSET, SPAWN + room.PANEL_OFFSET, SPAWN + room.GATE_OFFSET], "keycard, panel and gate stand at their offsets from the spawn")
	assert_eq(room.gate_rect(), gate.gate_rect(), "the gate node covers the rectangle the room reports")
	assert_true(room.room_bbox().has_point(keycard.position) and room.room_bbox().has_point(panel.position) and room.room_bbox().has_point(gate.position), "all three are inside the room's bounding box")
	assert_eq([_in_floor(keycard.position), _in_floor(panel.position), _in_floor(gate.position)], [true, true, true], "keycard, panel and gate centre are inside the floor polygon")
	assert_eq([_in_hole(keycard.position), _in_hole(panel.position), _in_hole(gate.position)], [false, false, false], "none of them is inside a hole")
	assert_true(_wall_distance(keycard.position) >= SAFE_WALL, "the keycard keeps %d px from every wall" % int(SAFE_WALL))
	assert_true(_wall_distance(panel.position) >= SAFE_WALL, "the panel keeps %d px from every wall" % int(SAFE_WALL))
	assert_true(keycard.position.distance_to(panel.position) >= MIN_APART, "keycard and panel are far apart")
	assert_true(keycard.position.distance_to(SPAWN) >= 60.0 and panel.position.distance_to(SPAWN) >= 60.0, "neither is on top of the spawn point")
	var gate_box: Rect2 = gate.gate_rect()
	assert_true(gate_box.grow(40.0).has_point(panel.position) == false and gate_box.grow(40.0).has_point(keycard.position) == false, "panel and keycard keep 40 px from the gate bar")
	assert_true(not gate_box.has_point(SPAWN) and not gate_box.has_point(WEST_SPOT) and SPAWN.x < gate_box.position.x, "the spawn and the west entrance are on the open side of the gate")
	# The bar spans the hall wall to wall: inside the floor 30 px from each
	# end, and both ends reach past the floor (into the walls).
	var mid_x: float = gate_box.get_center().x
	assert_eq([_in_floor(Vector2(mid_x, gate_box.position.y + 30.0)), _in_floor(Vector2(mid_x, gate_box.end.y - 30.0))], [true, true], "the gate bar stands on the floor along its length")
	assert_eq([_in_floor(Vector2(mid_x, gate_box.position.y)), _in_floor(Vector2(mid_x, gate_box.end.y))], [false, false], "both ends of the bar reach past the floor into the walls")
	assert_eq([gate.is_open, gate.collision_layer, gate.is_in_group("interactable")], [false, 1, false], "the gate starts closed on collision layer 1")
	assert_eq([panel.is_in_group("interactable"), panel.is_in_group("puzzles"), keycard.is_in_group("interactable"), keycard.is_in_group("puzzles")], [true, true, true, false], "panel and keycard are interactable, only the panel is a puzzle")
	assert_eq(room.get_node("ShipWalls").get_child_count(), MapData.wall_segments().size(), "the walls are untouched (one shape per wall segment)")
	await _free_play(play)


## Walkability grid over the floor: cells inside the floor, WALK_MARGIN
## from every wall. Returns {"cells": {Vector2i: true}, "lo": Vector2}.
func _walk_grid() -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in MapData.floor_polygons():
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	var cells := {}
	var nx: int = int((hi.x - lo.x) / GRID_STEP) + 1
	var ny: int = int((hi.y - lo.y) / GRID_STEP) + 1
	for iy in ny:
		for ix in nx:
			var p: Vector2 = lo + Vector2(ix, iy) * GRID_STEP
			if _in_floor(p) and not _in_hole(p) and _wall_distance(p) >= WALK_MARGIN:
				cells[Vector2i(ix, iy)] = true
	return {"cells": cells, "lo": lo}


func _cell_of(grid: Dictionary, p: Vector2) -> Vector2i:
	var rel: Vector2 = (p - (grid["lo"] as Vector2)) / GRID_STEP
	return Vector2i(roundi(rel.x), roundi(rel.y))


## Cells reachable from the spawn; `blocker` is an extra obstacle
## (the closed gate, grown by the player's half size) or an empty rect.
func _reach(grid: Dictionary, blocker: Rect2) -> Dictionary:
	var cells: Dictionary = grid["cells"]
	var seen := {}
	var start: Vector2i = _cell_of(grid, SPAWN)
	var queue: Array = [start]
	seen[start] = true
	var head := 0
	var wall: Rect2 = blocker.grow(PLAYER_HALF)
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not cells.has(n):
				continue
			var world: Vector2 = (grid["lo"] as Vector2) + Vector2(n) * GRID_STEP
			if blocker.size != Vector2.ZERO and wall.has_point(world):
				continue
			seen[n] = true
			queue.append(n)
	return seen


func _test_reach() -> void:
	var room: Node2D = ROOM_SCENE.instantiate()
	room.standalone = true
	root.add_child(room)
	await process_frame
	var grid: Dictionary = _walk_grid()
	var keycard: Vector2 = SPAWN + room.KEYCARD_OFFSET
	var panel: Vector2 = SPAWN + room.PANEL_OFFSET
	var closed: Dictionary = _reach(grid, room.gate_rect())
	var opened: Dictionary = _reach(grid, Rect2())
	assert_true((grid["cells"] as Dictionary).size() > 1000, "the walkability grid covers the floor")
	assert_eq([closed.has(_cell_of(grid, keycard)), closed.has(_cell_of(grid, panel))], [true, true], "the keycard and the panel are reachable from the spawn while the gate is closed")
	assert_eq(closed.has(_cell_of(grid, WEST_SPOT)), true, "the open west side (the entrance) is reachable, the gate does not close it")
	assert_eq([closed.has(_cell_of(grid, EAST_SPOT)), opened.has(_cell_of(grid, EAST_SPOT))], [false, true], "the east end is sealed by the closed gate and reachable once it is open")
	assert_true(closed.size() < opened.size() and closed.size() > opened.size() / 2, "the gate closes only the east end, most of the hall stays open")
	room.queue_free()
	await process_frame


## ---- Part 2: the rings alone ----------------------------------------
func _units(rings: Control) -> Array:
	return [rings.angles[0], rings.angles[1], rings.angles[2]]


func _set_units(rings: Control, a: int, b: int, c: int) -> void:
	rings.angles[0] = a
	rings.angles[1] = b
	rings.angles[2] = c


func _rings_mouse(rings: Control, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	rings._gui_input(ev)


func _rings_motion(rings: Control, pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	rings._gui_input(ev)


func _rings_wheel(rings: Control, pos: Vector2, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = pos
	rings._gui_input(ev)



func _test_rings() -> void:
	var rings: Control = (load(RINGS_SCRIPT_PATH) as GDScript).new()
	root.add_child(rings)
	rings.size = Vector2(416, 180)
	var aligned_count := [0]
	var slip_count := [0]
	rings.aligned.connect(func(): aligned_count[0] += 1)
	rings.slipped.connect(func(): slip_count[0] += 1)

	# Coupling: one key step turns the ring by 30 deg and the next ring by
	# half of that (15 deg); the innermost ring has no next ring.
	assert_true(rings.is_solved(), "fresh rings start in the solved state")
	assert_eq(rings.rotate_ring(0, 1), true, "rotate_ring turns a ring")
	assert_eq(_units(rings), [2, 1, 0], "turning ring 0 also turns ring 1 by half")
	assert_eq([rings.angle_deg(0), rings.angle_deg(1)], [30.0, 15.0], "the coupled ring turns half as far in degrees")
	rings.rotate_ring(1, 1)
	assert_eq(_units(rings), [2, 3, 1], "turning ring 1 also turns ring 2 by half")
	rings.rotate_ring(2, 1)
	assert_eq(_units(rings), [2, 3, 3], "the innermost ring turns alone")
	_set_units(rings, 0, 0, 0)
	rings.rotate_ring(0, -1)
	assert_eq(_units(rings), [22, 23, 0], "counter-clockwise turns wrap around")
	rings.rotate_ring(0, 1)
	assert_true(rings.is_solved(), "a move and its opposite cancel out")
	rings.locked = false
	_set_units(rings, 1, 0, 0)
	assert_eq(rings.is_ring_aligned(0), false, "one unit off is outside the tolerance")
	assert_true(rings.TOLERANCE_DEG > 0.0 and rings.TOLERANCE_DEG < rings.UNIT_DEG, "the tolerance is positive and smaller than one unit")
	assert_eq([rings.rotate_ring(5, 1), rings.rotate_ring(0, 0)], [false, false], "bad ring or zero direction is ignored")

	# Always solvable: 40 seeds, never already solved, every start state is
	# reachable (independent lattice check) and the logged solution works.
	var seen := {}
	var all_unsolved := true
	var all_reachable := true
	var all_solved_by_log := true
	for seed_value in range(1, GATE_SEEDS + 1):
		rings.scramble(seed_value)
		seen[str(_units(rings))] = true
		if rings.is_solved():
			all_unsolved = false
		if not rings.reachable(_units(rings)):
			all_reachable = false
		var moves: Array = rings.solution_moves()
		for m in moves:
			rings.rotate_ring(m.x, m.y)
		if not rings.is_solved():
			all_solved_by_log = false
	assert_true(all_unsolved, "no scrambled start is already solved")
	assert_true(all_reachable, "every scrambled start is solvable")
	assert_true(all_solved_by_log, "undoing the scramble in reverse solves it")
	assert_true(seen.size() >= 10, "different seeds give different starts")
	assert_eq([rings.reachable([0, 0, 0]), rings.reachable([2, 1, 0]), rings.reachable([1, 0, 0]), rings.reachable([0, 0, 1])], [true, true, false, false], "reachable() knows solvable and unsolvable states")
	rings.scramble(7)
	var first: Array = _units(rings)
	rings.scramble(7)
	assert_eq(_units(rings), first, "the same seed gives the same start")

	# The AI slip is a normal legal move: still solvable, ring 0 moves one
	# step, short shake; it fires on the timer, only while active and open.
	rings.scramble(3)
	rings.begin_session()
	var before: Array = _units(rings)
	rings.slip_outer()
	var after: Array = _units(rings)
	assert_true(rings.reachable(after), "a slipped puzzle is still solvable")
	assert_true(after != before and posmod(int(after[0]) - int(before[0]), 24) in [2, 22], "the slip turns the outer ring by one key step")
	assert_eq([slip_count[0], rings.shake_left], [1, rings.SHAKE_TIME], "the slip signals and starts the shake")
	_set_units(rings, 6, 6, 6)
	slip_count[0] = 0
	rings.locked = false
	rings.begin_session()
	var ticks: Array = []
	rings.step(rings.SLIP_INTERVAL - 0.5)
	ticks.append(slip_count[0])
	rings.step(1.0)
	ticks.append(slip_count[0])
	rings.step(rings.SLIP_INTERVAL + 0.1)
	ticks.append(slip_count[0])
	assert_eq(ticks, [0, 1, 2], "the slip fires every SLIP_INTERVAL seconds")
	rings.active = false
	rings.step(100.0)
	assert_eq(slip_count[0], 2, "no slip while the popup is closed")
	rings.active = true
	rings.locked = true
	rings.step(100.0)
	assert_eq(slip_count[0], 2, "no slip once the rings are locked")

	# Solved: aligned fires once, then the rings lock.
	rings.locked = false
	_set_units(rings, 2, 1, 0)
	aligned_count[0] = 0
	rings.rotate_ring(0, -1)
	assert_eq([aligned_count[0], rings.locked], [1, true], "aligning all gaps emits aligned once and locks")
	assert_eq(rings.rotate_ring(1, 1), false, "a locked puzzle ignores moves")
	rings.handle_direction(Vector2i.RIGHT)
	assert_eq(_units(rings), [0, 0, 0], "a locked puzzle ignores the keys too")
	rings.reset(5)
	assert_eq([rings.locked, rings.selected, rings.is_solved(), rings.active], [false, 0, false, true], "reset gives a fresh start with the first ring selected")

	# Keyboard: up/down pick the ring (clamped), left/right turn it.
	rings.select_ring(0)
	for i in 3:
		rings.handle_direction(Vector2i.DOWN)
	assert_eq(rings.selected, 2, "down picks the next ring and stops at the last")
	for i in 4:
		rings.handle_direction(Vector2i.UP)
	assert_eq(rings.selected, 0, "up picks the previous ring and stops at the first")
	_set_units(rings, 6, 6, 6)
	rings.select_ring(1)
	rings.handle_direction(Vector2i.RIGHT)
	assert_eq(_units(rings), [6, 8, 7], "right turns the selected ring clockwise (and the next by half)")
	rings.handle_direction(Vector2i.LEFT)
	assert_eq(_units(rings), [6, 6, 6], "left turns it back")

	# Mouse: ring hit test, click selects, drag turns, wheel turns.
	var center: Vector2 = rings.ring_center()
	var hits: Array = []
	for i in 3:
		hits.append(rings.ring_at(center + Vector2(rings.RING_RADII[i], 0)))
	assert_eq(hits, [0, 1, 2], "each ring is hit at its own radius")
	assert_eq([rings.ring_at(center + Vector2(200, 0)), rings.ring_at(center)], [-1, -1], "outside the rings and the empty centre hit nothing")
	rings.select_ring(0)
	_rings_mouse(rings, center + Vector2(rings.RING_RADII[2], 0), true)
	assert_eq(rings.selected, 2, "clicking a ring selects it")
	var drag_to: Vector2 = Vector2(cos(deg_to_rad(31.0)), sin(deg_to_rad(31.0))) * rings.RING_RADII[2]
	_rings_motion(rings, center + drag_to)
	assert_eq(_units(rings), [6, 6, 8], "dragging 31 degrees clockwise turns the ring one step")
	_rings_mouse(rings, center + drag_to, false)
	_rings_motion(rings, center + Vector2(0, rings.RING_RADII[2]))
	assert_eq(_units(rings), [6, 6, 8], "moving the mouse after releasing turns nothing")
	_rings_wheel(rings, center + Vector2(rings.RING_RADII[1], 0), MOUSE_BUTTON_WHEEL_DOWN)
	assert_eq([rings.selected, _units(rings)], [1, [6, 8, 9]], "the wheel selects the ring under the cursor and turns it")

	# Labels are explicit RTL; constants sit above the first function; no
	# global class_name; nothing shared knows the new scripts.
	var labels: Array = rings.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [2, 2], "the rings' labels are explicit RTL")
	var src: String = FileAccess.get_file_as_string(RINGS_SCRIPT_PATH)
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const SLIP_INTERVAL", "const KEY_STEP_UNITS", "const TOLERANCE_DEG"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true], "time, step and tolerance constants are at the top of the file")
	var class_names := 0
	for script_path in NEW_SCRIPTS:
		if _declares_class_name(script_path):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		for new_name in NEW_NAMES:
			if text.contains(new_name):
				leaks += 1
	assert_eq(leaks, 0, "no shared script references the new puzzle files")
	rings.queue_free()


func _hold_actions(actions: Array) -> void:
	for a in actions:
		Input.action_press(a)
	for i in 3:
		await process_frame
	for a in actions:
		Input.action_release(a)
	await process_frame


func _new_popup() -> CanvasLayer:
	return (load(POPUP_SCENE_PATH) as PackedScene).instantiate()


## ---- Part 3: the popup base -----------------------------------------
func _test_popup() -> void:
	var play: Node2D = await _new_play()
	var player: CharacterBody2D = play.player
	var popup: CanvasLayer = _new_popup()
	root.add_child(popup)
	var events: Array = []
	var dirs: Array = []
	var resets: Array = []
	popup.solved.connect(func(): events.append("solved"))
	popup.closed.connect(func(): events.append("closed"))
	popup.direction_pressed.connect(func(d: Vector2i): dirs.append(d))
	popup.progress_reset.connect(func(): resets.append(1))

	# Structure: above the HUD, always processing, explicit RTL labels,
	# a dim that swallows mouse clicks, hidden until opened.
	assert_true(popup.layer > 1, "popup layer is above the HUD")
	assert_eq(popup.process_mode, Node.PROCESS_MODE_ALWAYS, "popup keeps processing while the tree is paused")
	var labels: Array = popup.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [3, 3], "popup title, hint and solved labels are explicit RTL")
	assert_eq((popup.find_child("Dim", true, false) as Control).mouse_filter, Control.MOUSE_FILTER_STOP, "popup dim blocks mouse clicks")
	assert_eq(popup.visible, false, "popup starts hidden")

	# Open: shown, tree paused, player frozen, movement locked,
	# a second open() refused while it is open.
	assert_eq(paused, false, "tree runs before the popup opens")
	assert_eq(popup.open("عنوان آزمایشی"), true, "open() succeeds")
	await process_frame
	assert_eq([popup.is_open, popup.visible, paused], [true, true, true], "open shows the popup and pauses the tree")
	assert_eq(popup.current_title, "عنوان آزمایشی", "open sets the title")
	assert_eq([popup.can_process(), player.can_process()], [true, false], "popup runs while the player is frozen")
	var player_before: Vector2 = player.global_position
	Input.action_press("move_right")
	for i in 4:
		await physics_frame
	Input.action_release("move_right")
	assert_eq(player.global_position, player_before, "the player does not move while the popup is open")
	assert_eq(popup.open("دوباره"), false, "open() while open is refused")
	assert_eq(popup.current_title, "عنوان آزمایشی", "a refused open keeps the title")

	# Esc: closes without solving, emits closed only, game runs again.
	await _hold_actions(POPUP_ESC)
	assert_eq([popup.is_open, popup.visible, paused], [false, false, false], "Esc closes the popup and resumes the tree")
	assert_eq(events, ["closed"], "Esc emits closed and not solved")
	assert_eq(player.can_process(), true, "the player runs again after closing")

	# Solved: confirmation first (Esc ignored during it), then solved,
	# then closed. The first run uses a long confirmation so real frames
	# cannot finish it; the second checks the 0.6 s timing by hand.
	events.clear()
	popup.confirm_time = 50.0
	popup.open("حل")
	await process_frame
	assert_eq(popup.solve(), true, "solve() starts the confirmation")
	assert_eq([popup.is_confirming(), popup.is_open, events.size()], [true, true, 0], "confirmation shows and nothing is emitted yet")
	await _hold_actions(POPUP_ESC)
	assert_eq([popup.is_open, events.size()], [true, 0], "Esc is ignored during the confirmation")
	popup.step(60.0)
	assert_eq(events, ["solved", "closed"], "solved is emitted first, then closed")
	assert_eq([popup.is_open, popup.is_solved, paused], [false, true, false], "a solved popup is closed, solved and the tree runs")
	popup.confirm_time = POPUP_CONFIRM_TIME
	events.clear()
	popup.open("زمان")
	await process_frame
	assert_eq(popup.solve(), true, "solve() starts the 0.6 s confirmation")
	assert_eq(popup.solve(), false, "a second solve() during the confirmation is refused")
	popup.step(0.3)
	popup.step(0.2)
	assert_eq([popup.is_open, events.size()], [true, 0], "still confirming at 0.5 s")
	popup.step(0.2)
	assert_eq(events, ["solved", "closed"], "closes by itself after 0.6 s")
	assert_eq(popup.solve(), false, "solve() on a closed popup is refused")

	# keep_progress: false resets on an unsolved close, true keeps it.
	events.clear()
	resets.clear()
	popup.keep_progress = false
	popup.open("پیشرفت")
	await process_frame
	popup.progress["step"] = 2
	popup.close()
	assert_eq([popup.progress.size(), resets.size()], [0, 1], "an unsolved close resets progress when keep_progress is false")
	popup.keep_progress = true
	popup.open("پیشرفت")
	await process_frame
	popup.progress["step"] = 3
	popup.close()
	assert_eq([popup.progress.get("step", 0), resets.size()], [3, 1], "keep_progress keeps the progress on an unsolved close")
	assert_eq(events, ["closed", "closed"], "close() emits closed each time")
	popup.keep_progress = false

	# Direction input: arrows and WASD both come in as move_* actions.
	# The movement-lock check above already pressed move_right while the
	# popup was open, and that press was (correctly) reported too: start
	# from an empty list.
	dirs.clear()
	popup.open("جهت")
	await process_frame
	await _hold_actions(["move_right"])
	await _hold_actions(["move_up"])
	assert_eq(dirs, [Vector2i.RIGHT, Vector2i.UP], "move actions are reported as directions")
	popup.close()

	# A tree that was already paused is restored as it was.
	paused = true
	popup.open("از قبل")
	popup.close()
	assert_eq(paused, true, "closing restores a tree that was already paused")
	paused = false

	var leaks := 0
	for script_path in SHARED_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("popup_communications"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the popup")
	assert_eq(FileAccess.get_file_as_string(POPUP_SCRIPT_PATH).contains("KEY_QUOTELEFT"), false, "the popup has no trial key (the ported trial tool stays out)")
	popup.queue_free()
	await _free_play(play)

func _test_pause_menu() -> void:
	# The real pause menu: Esc closes the popup and must not open the
	# menu, whichever of the two runs first in a frame.
	for popup_first in [false, true]:
		var menu: CanvasLayer = (load(PAUSE_MENU_SCENE_PATH) as PackedScene).instantiate()
		var p: CanvasLayer = _new_popup()
		if popup_first:
			root.add_child(p)
			root.add_child(menu)
			p.process_priority = -1000
		else:
			root.add_child(menu)
			root.add_child(p)
		await process_frame
		p.open("منو")
		await process_frame
		await _hold_actions(POPUP_ESC)
		assert_eq([p.is_open, menu.visible, paused], [false, false, false], "Esc closes the popup without opening the pause menu (popup runs first: %s)" % popup_first)
		menu.queue_free()
		p.queue_free()
		await process_frame
		await process_frame

## ---- Part 4: the room flow ------------------------------------------
func _walk(player: CharacterBody2D, action: String, frames: int) -> void:
	player.velocity = Vector2.ZERO
	Input.action_press(action)
	for i in frames:
		await physics_frame
	Input.action_release(action)


func _test_flow() -> void:
	# A stray player that comes first in the "player" group, like the ones
	# a cached level leaves behind in a full test run: the panel must still
	# use the player of its own scene.
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var panel: Node2D = room.get_node("Panel")
	var keycard: Node2D = room.get_node("Keycard")
	var gate: StaticBody2D = room.get_node("Gate")
	var hud: CanvasLayer = play.get_node("HUD")
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq(player.ITEM_DISPLAY.get("keycard", ""), "کارت دسترسی", "the inventory knows the card's name")

	# Closed gate blocks the player (walk east from the spawn).
	player.global_position = SPAWN
	await _walk(player, "move_right", 60)
	assert_true(player.global_position.x < gate.gate_rect().position.x, "the closed gate stops the player")

	# No card: the panel only says so.
	player.global_position = panel.global_position + Vector2(0, 30)
	assert_eq(panel.DENIED_TEXT, GATE_DENIED_TEXT, "the denial text")
	var denied_count := [0]
	panel.denied.connect(func(): denied_count[0] += 1)
	panel.interact()
	var bubble: Label = panel.get_node("Bubble")
	assert_eq(denied_count[0], 1, "without the card the panel emits denied")
	assert_eq(panel.popup == null, true, "without the card no popup opens")
	assert_eq(panel.message, GATE_DENIED_TEXT, "the HUD message is the denial text")
	assert_eq(bubble.text, GATE_DENIED_TEXT, "the bubble holds the denial text")
	assert_eq(bubble.visible, false, "with the HUD present the bubble stays hidden")
	assert_eq(bubble.text_direction, Control.TEXT_DIRECTION_RTL, "the bubble is explicit RTL")

	# Pick the card up through the real wiring (the HUD says so).
	player.global_position = keycard.global_position + Vector2(0, 20)
	keycard.interact()
	assert_eq(int(player.inventory.get("keycard", 0)), 1, "picking the card up puts it in the inventory")
	assert_true(keycard.is_queued_for_deletion(), "the card disappears from the room")

	# With the card the popup opens with the rings inside.
	panel.interact()
	var popup: CanvasLayer = panel.popup
	assert_true(popup != null and popup.is_open and paused, "with the card the popup opens and the game freezes")
	assert_eq(popup.current_title, panel.POPUP_TITLE, "the popup carries the puzzle title")
	var popup_labels: Array = popup.find_children("*", "Label", true, false)
	var popup_rtl := 0
	for l in popup_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			popup_rtl += 1
	assert_eq([popup_labels.size(), popup_rtl], [5, 5], "every label of the open puzzle is explicit RTL")
	var puzzle_rings: Control = panel.rings
	assert_eq(puzzle_rings.get_parent(), popup.content, "the rings live inside the popup content")
	assert_eq([puzzle_rings.active, puzzle_rings.is_solved(), puzzle_rings.reachable(_units(puzzle_rings))], [true, false, true], "the rings start active, unsolved and solvable")

	# Closing without solving: nothing opens, next time is a fresh scramble.
	popup.close()
	assert_eq([popup.is_open, puzzle_rings.active, paused], [false, false, false], "closing stops the rings and unfreezes the game")
	assert_eq([gate.is_open, play.mission.puzzles_solved, panel.is_solved], [false, 0, false], "an unsolved close opens nothing")
	assert_eq(panel._fresh_needed, true, "an unsolved close asks for a fresh scramble")
	panel.interact()
	assert_eq([popup.is_open, panel._fresh_needed], [true, false], "opening again scrambles again")

	# Solve it with the keys' own signal: nothing happens until the
	# confirmation ends, then the gate opens and the mission counts it.
	var solution: Array = puzzle_rings.solution_moves()
	for m in solution:
		puzzle_rings.select_ring(m.x)
		popup.direction_pressed.emit(Vector2i(m.y, 0))
	assert_true(puzzle_rings.is_solved() and popup.is_confirming(), "the logged solution aligns the rings and starts the confirmation")
	assert_eq([gate.is_open, play.mission.puzzles_solved], [false, 0], "nothing opens before the confirmation ends")
	popup.step(1.0)
	assert_eq([popup.is_open, panel.is_solved, paused], [false, true, false], "the solved popup closes and the game runs")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved], [1, 1], "the wiring and the mission count one solved puzzle")
	assert_true(play.mission.current_text().contains("1/3"), "the mission text shows 1/3")
	assert_eq([gate.is_open, gate.collision_layer], [true, 0], "solving opens the gate and removes its collision")
	assert_true(hud.is_in_group("hud"), "the room has its own HUD in group hud")
	panel.interact()
	assert_eq([popup.is_open, panel.message], [false, panel.DONE_TEXT], "a solved panel only says the gate is open")

	# Open gate lets the player through to the east end.
	player.global_position = SPAWN
	await _walk(player, "move_right", 80)
	assert_true(player.global_position.x > gate.gate_rect().end.x + 6.0, "the player walks through the open gate")
	stray.queue_free()
	await _free_play(play)


## ---- Part 5: the destiny board ----------------------------------------
func _press_board_key() -> void:
	Input.action_press("destiny_board")
	for i in 3:
		await physics_frame
	Input.action_release("destiny_board")
	await process_frame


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


func _test_board() -> void:
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	var mission: Node = play.mission
	var player: CharacterBody2D = play.player
	var board: Control = mission.get("_board")
	# (a) The board appears on entry (shown once) and freezes the player.
	assert_true(board != null and mission.get_node_or_null("DestinyBoardLayer") != null, "the mission builds the board in its own layer")
	assert_eq([board.visible, mission.is_board_open(), player.input_frozen], [true, true, true], "the board is open on room entry and the player is frozen")
	assert_eq(board.board_title(), "تابلوی سرنوشت — محوطه‌ی مخابرات", "the board title names the room")
	assert_eq(board.PANEL_SIZE, Vector2(560, 330), "the panel fits the 640x360 viewport")
	# (b) get_objectives(): the contract rows, one objective for now.
	var rows: Array = mission.get_objectives()
	assert_eq(rows.size(), 1, "one objective for now")
	var row: Dictionary = rows[0]
	assert_eq([row["id"], row["title"], row["done"]], ["gate_rings", "هم‌ترازی حلقه‌های دروازه", false], "the objective is the gate-ring alignment, not done yet")
	assert_true(str(row["hint"]) != "" and not str(row["hint"]).contains("چپ") and not str(row["hint"]).contains("راست"), "the hint says what to do, not how to solve it")
	assert_eq(board.objectives(), rows, "the board shows what the mission reports")
	# (c) Esc closes, B reopens.
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	assert_eq([board.visible, player.input_frozen], [false, false], "Esc closes the board and unfreezes the player")
	await _press_board_key()
	assert_eq([board.visible, player.input_frozen], [true, true], "B opens the board again and freezes the player")
	mission._close_board()
	assert_eq([board.visible, player.input_frozen], [false, false], "closing the board unfreezes the player")
	# (d) A frozen player ignores the movement keys, a free one moves.
	player.global_position = SPAWN
	mission._open_board()
	await _walk(player, "move_left", 20)
	assert_eq(player.global_position, SPAWN, "the player stands still while the board is open")
	mission._close_board()
	await _walk(player, "move_left", 20)
	assert_true(player.global_position.distance_to(SPAWN) > 20.0, "the player moves again after the board closes")
	# (e) The tick: solving the panel (any way it happens) ticks the row.
	var panel: Node2D = play.room.get_node("Panel")
	panel.solved.emit()
	var after: Array = mission.get_objectives()
	assert_eq([after[0]["done"], mission.get("_done")], [true, {"Panel": true}], "solving the panel ticks the objective")
	mission._open_board()
	assert_eq(board.objectives()[0]["done"], true, "the open board shows the tick")
	mission._close_board()
	# (f) B does nothing while a puzzle popup is open (the tree is paused).
	var popup: CanvasLayer = (load(POPUP_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(popup)
	popup.open("پازل")
	await process_frame
	await _press_board_key()
	assert_eq(mission.is_board_open(), false, "B does not open the board while a popup is open")
	popup.close()
	popup.queue_free()
	await _free_play(play)


## ---- Part 6: the reassembled mode ---------------------------------------
func _test_reassembled() -> void:
	var room: Node2D = ROOM_SCENE.instantiate()
	root.add_child(room)
	await process_frame
	var absent: Array = []
	for node_name in ["Panel", "Keycard", "Gate"]:
		absent.append(room.get_node_or_null(node_name) == null)
	assert_eq([room.standalone, absent], [false, [true, true, true]], "in the reassembled level the room builds no puzzle objects")
	assert_eq(get_nodes_in_group("puzzles").size(), 0, "no puzzle node leaks into the group")
	room.queue_free()
	await process_frame
