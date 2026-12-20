extends SceneTree
## Communications room, port steps 1-3: the gate-ring puzzle, the coolant
## circuit with its hidden chip, the core heartbeat with the finale, the
## three gates, the three crew logs, the AI's broken-off messages and the
## destiny board. Run: godot --headless --path . --script res://scripts/tests/test_rooms_communications.gd
## Exit 0 = all checks pass.
##
## Core gates: the three gates are three security zones (keycard, ring
## panel and log 1 in zone 1; chip, pipe panel and log 2 in zone 2;
## console and log 3 in zone 3; the core behind gate 3). The finale opens
## gate 3; core_shutdown and the 3/3 mission come only when the player
## reaches the core.
##
## Floor and walls (D1): the standalone room tiles its floor polygon (one
## polygon per 32 px slab, tinted from the west to the core), draws seams,
## a few cracked tiles and a wall band with cables along every wall
## segment; all pure visuals, no collision, nothing from another module.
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
const DecorData := preload("res://scripts/levels/rooms/communications/decor_data_communications.gd")
const PropsData := preload("res://scripts/levels/rooms/communications/decor_props_data_communications.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/play_communications.tscn")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/communications.tscn")
const RINGS_SCRIPT_PATH := "res://scripts/levels/rooms/communications/rings_communications.gd"
const POPUP_SCENE_PATH := "res://scenes/levels/rooms/communications/popup_communications.tscn"
const POPUP_SCRIPT_PATH := "res://scripts/levels/rooms/communications/popup_communications.gd"
const PAUSE_MENU_SCENE_PATH := "res://scenes/ui/pause_menu.tscn"
const NEW_SCRIPTS := [
	"res://scripts/levels/rooms/communications/log_communications.gd",
	"res://scripts/levels/rooms/communications/glitch_communications.gd",
	"res://scripts/levels/rooms/communications/pipes_communications.gd",
	"res://scripts/levels/rooms/communications/coolant_communications.gd",
	"res://scripts/levels/rooms/communications/chip_communications.gd",
	"res://scripts/levels/rooms/communications/beat_communications.gd",
	"res://scripts/levels/rooms/communications/core_console_communications.gd",
	"res://scripts/levels/rooms/communications/core_communications.gd",
	"res://scripts/levels/rooms/communications/finale_communications.gd",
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
const NEW_NAMES := ["popup_communications", "rings_communications", "panel_communications", "keycard_communications", "gate_communications", "destiny_board_communications", "pipes_communications", "coolant_communications", "chip_communications", "beat_communications", "core_console_communications", "core_communications", "finale_communications", "log_communications", "glitch_communications"]

## Spawn (world px): the west end of the hall, in the first zone.
const SPAWN := Vector2(3150, 1056)
## A spot on the open west side (the entrance) and one in the sealed east end.
const WEST_SPOT := Vector2(3100, 1056)
const EAST_SPOT := Vector2(3480, 1056)
## One free spot in each zone (zone 1 is the spawn): between gate 1 and 2,
## between gate 2 and 3, and the core's zone behind gate 3.
const ZONE2_SPOT := Vector2(3260, 1130)
const ZONE3_SPOT := Vector2(3360, 1130)
const ZONE4_SPOT := Vector2(3470, 1056)
const SAFE_WALL := 40.0
const MIN_APART := 100.0
const GRID_STEP := 6.0
const WALK_MARGIN := 8.0
const PLAYER_HALF := 7.0
const GATE_SEEDS := 40
## East of every gate bar, behind the core (the wall is at x 3561 there):
## reachable only once all three gates are open.
const BEYOND_SPOT := Vector2(3535, 1056)
## Before the core's contact radius (the core stands 350 px east of the spawn).
const CORE_NEAR_SPOT := Vector2(3400, 1056)
## The D1 floor and wall decor scripts (every res:// path in them stays in
## this module; the only assets are the three environment textures).
const DECOR_SCRIPTS := [
	"res://scripts/levels/rooms/communications/decor_data_communications.gd",
	"res://scripts/levels/rooms/communications/decor_lines_communications.gd",
	"res://scripts/levels/rooms/communications/floor_decor_communications.gd",
]
const DECOR_ASSETS := [
	"res://assets/sprites/environment/floor_tile.png",
	"res://assets/sprites/environment/floor_atlas.png",
	"res://assets/sprites/environment/wall_metal.png",
]
## Words that would mean a reference to another room's data.
const OTHER_ROOM_WORDS := ["medical_wing", "laboratory", "level_01", "core_chamber", "central_corridor", "medbay"]
## The D2 props, lights and ambient scripts, and the one folder of art they
## may draw from (the existing sprites of the shared lab folder).
const PROPS_SCRIPTS := [
	"res://scripts/levels/rooms/communications/decor_props_data_communications.gd",
	"res://scripts/levels/rooms/communications/props_decor_communications.gd",
	"res://scripts/levels/rooms/communications/ambient_communications.gd",
]
const LAB_SPRITE_DIR := "res://assets/sprites/lab/"
## Sprites the brief names; each must be used by the decor.
const PROPS_NAMED_SPRITES := ["ai_module_law_core", "aicard", "circuitboard_aicore", "brain_processor_organic", "camera_directional_north", "button_door_directional_south", "closet_emcloset", "chair_office"]
## Rows of the data file (a change here is a change of the decor).
const PROPS_COUNTS := {"floor": 18, "wall": 11, "vault": 7, "glows": 18, "steam": 3, "lines": 15}
const PROPS_TILE_STEP := 2.0
const PIPES_SCRIPT_PATH := "res://scripts/levels/rooms/communications/pipes_communications.gd"
const PIPES_SEEDS := 40
const PIPES_DENIED_TEXT := "تراشه لازم است — رادار (Q) را بزن"
const PIPES_CHIP_NAME := "تراشه‌ی خنک‌کننده"
const BEAT_SCRIPT_PATH := "res://scripts/levels/rooms/communications/beat_communications.gd"
const BEAT_LOCKED_TEXT := "هسته قفل است"
const BEAT_FINAL_MESSAGE := "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن."
const LOG_TITLES := ["لاگ خدمه — ناهنجاری", "لاگ هوش مرکزی", "پیام آخر خدمه"]
const LOG_TEXTS := [
	"ناهنجاری آروم شده. یه ضربان داره: دو تا نزدیک هم، بعد یه مکث. هوش مرکزی می‌گه داره یه چیزی رو ازش جدا می‌کنه. هر دفعه نزدیک‌تر می‌شیم، ضربانش واضح‌تر می‌شه.\nیادداشت برای بعدی‌ها: هر حلقه فقط با چرخوندن خودش هم‌تراز می‌شه. هوش مرکزی هر چند ثانیه، بعد از یه چشمک، حلقه‌ی بیرونی رو می‌لغزونه.",
	"گزارش هوش مرکزی: موضوع داخل سفینه پیدا شد. بیرون نیست، همین‌جاست. نباید به زمین برسه. دارم مسیرها رو می‌بندم.\nیکی از ما زیرش نوشته: مایع باید به هر سه شیر برسه. دما که بره بالا، همه‌چیز به‌هم می‌ریزه. هوش مرکزی هر چند ثانیه یه لوله رو می‌چرخونه؛ قبلش اون خونه قرمز می‌زنه.",
	"یه نور شدید بود. بعدش همه‌جا ساکت شد. بقیه... نیستن. ولی هنوز یه ضربان می‌شنوم. خیلی نزدیکه.\nاگه کسی رسید به کنسول: ریتم رو تکرار کن. از دور دوم، بعد از پارازیت، هوش مرکزی چند ثانیه راهنما رو پنهان می‌کنه؛ ضربه‌های خودت می‌مونن. هر دور جای خطا تنگ‌تر می‌شه.",
]
const GLITCH_TEXTS := [
	"دروازه… قفله… برگرد… بر… [قطع شد]",
	"خنک‌کننده… بسته‌ست… هسته… داغ می‌شه… نذار… [قطع شد]",
	"نباید… نباید… ضربان… گوش نکن… [قطع شد]",
]
const GATE_DENIED_TEXT := "کارت دسترسی لازم است"
const POPUP_CONFIRM_TIME := 0.6
const POPUP_ESC := ["ui_cancel", "pause"]

var _passed := 0
var _failed := 0
## The play scene a test has open right now (see _guarded).
var _open_play: Node = null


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
	await _test_layout2()
	await _test_reach2()
	await _test_pipes_grid()
	await _test_pipes_room()
	await _test_beat_puzzle()
	await _test_beat_room()
	await _test_board3()
	await _test_layout3()
	await _test_logs()
	await _test_glitch()
	await _test_core_unit()
	await _test_decor_floor_walls()
	await _test_decor_props()
	await _test_decor_light()
	await _guarded(_test_core_shutdown_light, "_test_core_shutdown_light", 9)
	await _guarded(_test_task_looks, "_test_task_looks", 15)
	await _guarded(_test_ai_parts_dark, "_test_ai_parts_dark", 3)
	await _guarded(_test_gate_doors, "_test_gate_doors", 11)
	await _guarded(_test_pipes_popup_ui, "_test_pipes_popup_ui", 8)
	await _guarded(_test_beat_ai_and_ui, "_test_beat_ai_and_ui", 13)
	await _guarded(_test_rings_ai_and_ui, "_test_rings_ai_and_ui", 14)
	await _guarded(_test_patch9_feel, "_test_patch9_feel", 7)
	await _guarded(_test_pipes_heat, "_test_pipes_heat", 12)
	await _guarded(_test_rings_independent, "_test_rings_independent", 5)
	await _guarded(_test_log_dots, "_test_log_dots", 3)
	await _guarded(_test_log_tips, "_test_log_tips", 7)
	await _guarded(_test_board_pages, "_test_board_pages", 9)
	await _guarded(_test_board_rows, "_test_board_rows", 5)
	await _guarded(_test_patch11_hints, "_test_patch11_hints", 2)
	await _guarded(_test_difficulty_scales, "_test_difficulty_scales", 4)
	await _guarded(_test_difficulty_sessions, "_test_difficulty_sessions", 4)
	await _guarded(_test_difficulty_page, "_test_difficulty_page", 4)
	print("test_rooms_communications: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## Runs one test and checks that it ran every check it should (`expected`).
## A script error in a test stops that test at once, so the checks after the
## error would otherwise be missing without a word; here the missing ones show
## up as one failed check, and the play scene the test left open is freed.
func _guarded(test: Callable, test_name: String, expected: int) -> void:
	var before: int = _passed + _failed
	await test.call()
	var ran: int = _passed + _failed - before
	if ran != expected:
		_check(false, "%s ran all its checks" % test_name, "ran %d, expected %d" % [ran, expected])
		paused = false
		if _open_play != null and is_instance_valid(_open_play):
			await _free_play(_open_play)


## A standalone play scene with the board of the first frames closed.
func _new_play() -> Node2D:
	var play: Node2D = PLAY_SCENE.instantiate()
	_open_play = play
	root.add_child(play)
	await process_frame
	await process_frame
	play.mission._close_board()
	await process_frame
	return play


func _free_play(play: Node) -> void:
	if play == _open_play:
		_open_play = null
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


## On the floor, or on its edge (within a pixel).
func _near_floor(p: Vector2) -> bool:
	for step in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
		if _in_floor(p + step):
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
	assert_true(closed.size() < opened.size() and closed.size() > opened.size() / 5, "the first gate closes only the east part: the first zone is a real, sizeable part of the hall")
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

	# Independent rings: one key step turns that ring by 30 deg and no other ring.
	assert_true(rings.is_solved(), "fresh rings start in the solved state")
	assert_eq(rings.rotate_ring(0, 1), true, "rotate_ring turns a ring")
	assert_eq(_units(rings), [2, 0, 0], "turning ring 0 turns ring 0 only")
	assert_eq([rings.angle_deg(0), rings.angle_deg(1)], [30.0, 0.0], "the other ring does not move")
	rings.rotate_ring(1, 1)
	assert_eq(_units(rings), [2, 2, 0], "turning ring 1 turns ring 1 only")
	rings.rotate_ring(2, 1)
	assert_eq(_units(rings), [2, 2, 2], "turning ring 2 turns ring 2 only")
	_set_units(rings, 0, 0, 0)
	rings.rotate_ring(0, -1)
	assert_eq(_units(rings), [22, 0, 0], "counter-clockwise turns wrap around")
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
	assert_eq([rings.reachable([0, 0, 0]), rings.reachable([2, 4, 0]), rings.reachable([1, 0, 0]), rings.reachable([0, 0, 1])], [true, true, false, false], "reachable() knows solvable and unsolvable states")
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
	rings.step(rings.SLIP_FIRST_DELAY + rings.SLIP_WARN_TIME - 0.5)
	ticks.append(slip_count[0])
	rings.step(1.0)
	ticks.append(slip_count[0])
	rings.step(rings.SLIP_INTERVAL + 0.1)
	ticks.append(slip_count[0])
	assert_eq(ticks, [0, 1, 2], "the first slip comes after the grace and the warning, then one every SLIP_INTERVAL seconds")
	rings.active = false
	rings.step(100.0)
	assert_eq(slip_count[0], 2, "no slip while the popup is closed")
	rings.active = true
	rings.locked = true
	rings.step(100.0)
	assert_eq(slip_count[0], 2, "no slip once the rings are locked")

	# Solved: aligned fires once, then the rings lock.
	rings.locked = false
	_set_units(rings, 2, 0, 0)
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
	assert_eq(_units(rings), [6, 8, 6], "right turns the selected ring clockwise (and no other ring)")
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
	assert_eq([rings.selected, _units(rings)], [1, [6, 8, 8]], "the wheel selects the ring under the cursor and turns it")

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
	assert_eq(rows.size(), 3, "three objectives")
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
	for node_name in ["Panel", "Keycard", "Gate", "Gate2", "Gate3", "CoolantChip", "CoolantPanel", "CoreConsole", "Core"]:
		absent.append(room.get_node_or_null(node_name) == null)
	assert_eq([room.standalone, absent], [false, [true, true, true, true, true, true, true, true, true]], "in the reassembled level the room builds no puzzle objects, chip, gates or core")
	assert_eq(get_nodes_in_group("puzzles").size(), 0, "no puzzle node leaks into the group")
	room.queue_free()
	await process_frame


## ---- Port step 2: placement of the new objects and the three gates ------
func _count_in_subtree(group: String, scope: Node) -> int:
	var count := 0
	for node in get_nodes_in_group(group):
		if scope.is_ancestor_of(node):
			count += 1
	return count


## True when any entry is null (a missing node). Compared one by one: an
## array literal with null does not equal an array that holds null objects.
func _any_null(nodes: Array) -> bool:
	for n in nodes:
		if n == null:
			return true
	return false


func _test_layout2() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var chip: Node2D = room.get_node_or_null("CoolantChip")
	var coolant: Node2D = room.get_node_or_null("CoolantPanel")
	var console: Node2D = room.get_node_or_null("CoreConsole")
	var gates: Array = [room.get_node_or_null("Gate"), room.get_node_or_null("Gate2"), room.get_node_or_null("Gate3")]
	assert_true(chip != null and coolant != null and console != null and not _any_null(gates), "the standalone room builds the chip, the coolant panel, the core console and three gates")
	if chip == null or coolant == null or console == null or _any_null(gates):
		await _free_play(play)
		return
	assert_eq([chip.position, coolant.position, console.position], [SPAWN + room.CHIP_OFFSET, SPAWN + room.COOLANT_OFFSET, SPAWN + room.CORE_CONSOLE_OFFSET], "chip, coolant panel and core console stand at their offsets from the spawn")
	var spots: Dictionary = {"keycard": room.get_node("Keycard"), "panel": room.get_node("Panel"), "chip": chip, "coolant": coolant, "console": console}
	var inside := true
	var no_hole := true
	var wall_ok := true
	var spawn_ok := true
	for spot_name in spots:
		var p: Vector2 = (spots[spot_name] as Node2D).position
		if not _in_floor(p):
			inside = false
		if _in_hole(p):
			no_hole = false
		if _wall_distance(p) < SAFE_WALL:
			wall_ok = false
		if p.distance_to(SPAWN) < 60.0:
			spawn_ok = false
	assert_eq([inside, no_hole], [true, true], "every spot is inside the floor polygon and outside the holes")
	assert_eq([wall_ok, spawn_ok], [true, true], "every spot keeps %d px from every wall and is off the spawn point" % int(SAFE_WALL))
	var apart_ok := true
	var names: Array = spots.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			if (spots[names[i]] as Node2D).position.distance_to((spots[names[j]] as Node2D).position) < MIN_APART:
				apart_ok = false
	assert_true(apart_ok, "every two spots are %d px apart or more (nothing is within each other's reach)" % int(MIN_APART))
	var rects: Array = [room.gate_rect(), room.gate2_rect(), room.gate3_rect()]
	var clear_ok := true
	for rect in rects:
		for spot_name in spots:
			if (rect as Rect2).grow(SAFE_WALL).has_point((spots[spot_name] as Node2D).position):
				clear_ok = false
	assert_true(clear_ok, "every spot keeps %d px from every gate bar" % int(SAFE_WALL))
	# Zones: the number of gate bars west of a spot is its zone (0 = west of gate 1).
	var zones: Dictionary = {}
	for spot_name in spots:
		var zone := 0
		for rect in rects:
			if (rect as Rect2).get_center().x < (spots[spot_name] as Node2D).position.x:
				zone += 1
		zones[spot_name] = zone
	assert_eq(zones, {"keycard": 0, "panel": 0, "chip": 1, "coolant": 1, "console": 2}, "the keycard and the ring panel stand in zone 1, the chip and the pipe panel in zone 2, the console in zone 3")
	assert_eq([(gates[0] as Node2D).position, (gates[1] as Node2D).position, (gates[2] as Node2D).position], [(rects[0] as Rect2).get_center(), (rects[1] as Rect2).get_center(), (rects[2] as Rect2).get_center()], "the gate nodes stand at the rectangles the room reports")
	assert_true((rects[0] as Rect2).end.x < (rects[1] as Rect2).position.x and (rects[1] as Rect2).end.x < (rects[2] as Rect2).position.x, "the three bars stand one behind the other, west to east, without touching")
	assert_true((rects[1] as Rect2).position.x - (rects[0] as Rect2).end.x >= 14.0 and (rects[2] as Rect2).position.x - (rects[1] as Rect2).end.x >= 14.0, "the gaps between the bars are wider than the player")
	var sealed_ok := true
	var closed_ok := true
	for i in 3:
		var rect: Rect2 = rects[i]
		var mid_x: float = rect.get_center().x
		if not (_in_floor(Vector2(mid_x, rect.position.y + 60.0)) and _in_floor(Vector2(mid_x, rect.end.y - 60.0))):
			sealed_ok = false
		if _in_floor(Vector2(mid_x, rect.position.y)) or _in_floor(Vector2(mid_x, rect.end.y)):
			sealed_ok = false
		var gate: StaticBody2D = gates[i]
		if gate.is_open or gate.collision_layer != 1 or gate.is_in_group("interactable"):
			closed_ok = false
	assert_true(sealed_ok, "each bar stands on the floor and both of its ends reach past it into the walls")
	# Each bar covers the whole height of the hall where it stands. Rect2.has_point
	# leaves out the right and bottom edge, so the bar is grown by half a pixel
	# for this check (the line at x = end.x belongs to the bar).
	var bbox: Rect2 = room.room_bbox()
	var cover_ok := true
	for rect in rects:
		var bar: Rect2 = (rect as Rect2).grow(0.5)
		for x in [(rect as Rect2).position.x, (rect as Rect2).get_center().x, (rect as Rect2).end.x]:
			var y: float = bbox.position.y
			while y <= bbox.end.y:
				if _in_floor(Vector2(x, y)) and not bar.has_point(Vector2(x, y)):
					cover_ok = false
				y += 3.0
	assert_true(cover_ok, "no floor point on a bar's line lies outside the bar (nothing slips past its ends)")
	var widths_ok := true
	for rect in rects:
		if (rect as Rect2).size.x != room.GATE_SIZE.x:
			widths_ok = false
	assert_true(widths_ok, "the three bars are the same width")
	var zone_gaps_ok := true
	for i in 2:
		if (rects[i + 1] as Rect2).position.x - (rects[i] as Rect2).end.x < 2.0 * SAFE_WALL:
			zone_gaps_ok = false
	assert_true(zone_gaps_ok, "each zone between two bars is wide enough for a spot with %d px clear on both sides" % int(SAFE_WALL))
	assert_true(closed_ok, "all three gates start closed on collision layer 1")
	assert_eq([chip.is_in_group("hidden"), chip.is_in_group("interactable"), chip.visible, chip.is_revealed], [true, false, false, false], "the chip is a hidden object, out of reach until a radar pulse reveals it")
	assert_eq([coolant.is_in_group("interactable"), coolant.is_in_group("puzzles"), console.is_in_group("interactable"), console.is_in_group("puzzles")], [true, true, true, true], "the coolant panel and the core console are interactable puzzles")
	assert_eq(_count_in_subtree("puzzles", room), 3, "the room holds three puzzles")
	assert_eq(_count_in_subtree("hidden", room), 1, "the room holds one hidden object")
	assert_eq([console.requirements.size(), console.requirements.has(room.get_node("Panel")), console.requirements.has(coolant)], [2, true, true], "the core console waits for the gate panel and the coolant panel")
	var core: Node2D = room.get_node_or_null("Core")
	assert_true(core != null, "the standalone room builds the core")
	if core != null:
		var core_pos: Vector2 = core.position
		assert_eq([core_pos, room.core_position(), core_pos - SPAWN], [SPAWN + room.CORE_OFFSET, SPAWN + room.CORE_OFFSET, room.CORE_OFFSET], "the core stands at its offset from the spawn")
		assert_eq([_in_floor(core_pos), _in_hole(core_pos), _wall_distance(core_pos) >= SAFE_WALL], [true, false, true], "the core is on the floor and keeps %d px from every wall" % int(SAFE_WALL))
		assert_true(core_pos.x > (rects[2] as Rect2).end.x + SAFE_WALL, "the core stands east of the third bar, %d px clear of it" % int(SAFE_WALL))
		var core_apart := true
		for spot_name in spots:
			if core_pos.distance_to((spots[spot_name] as Node2D).position) < MIN_APART:
				core_apart = false
		assert_true(core_apart, "the core is %d px from every other spot" % int(MIN_APART))
		assert_eq([core.is_in_group("interactable"), core.is_in_group("puzzles"), core.is_in_group("hidden")], [false, false, false], "the core is no interactable, puzzle or hidden object")
		assert_true(core.CONTACT_RADIUS > 10.0 and core.CONTACT_RADIUS < 60.0, "the contact area is small")
	assert_eq(room.get_node("ShipWalls").get_child_count(), MapData.wall_segments().size(), "the walls are still untouched")
	await _free_play(play)


## Cells reachable from `from` (the spawn by default) with several blocking
## rectangles.
func _reach_many(grid: Dictionary, blockers: Array, from: Vector2 = SPAWN) -> Dictionary:
	var cells: Dictionary = grid["cells"]
	var seen := {}
	var start: Vector2i = _cell_of(grid, from)
	var queue: Array = [start]
	seen[start] = true
	var head := 0
	var grown: Array = []
	for b in blockers:
		grown.append((b as Rect2).grow(PLAYER_HALF))
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not cells.has(n):
				continue
			var world: Vector2 = (grid["lo"] as Vector2) + Vector2(n) * GRID_STEP
			var blocked := false
			for g in grown:
				if (g as Rect2).has_point(world):
					blocked = true
			if blocked:
				continue
			seen[n] = true
			queue.append(n)
	return seen


func _test_reach2() -> void:
	var room: Node2D = ROOM_SCENE.instantiate()
	room.standalone = true
	root.add_child(room)
	await process_frame
	var grid: Dictionary = _walk_grid()
	var rects: Array = [room.gate_rect(), room.gate2_rect(), room.gate3_rect()]
	var closed: Dictionary = _reach_many(grid, rects)
	# Every object is reachable from its own zone with all three gates
	# closed, and only from there (the bars seal the zones from each other).
	var zone_starts: Array = [SPAWN, ZONE2_SPOT, ZONE3_SPOT, ZONE4_SPOT]
	var zone_reach: Array = []
	for start in zone_starts:
		zone_reach.append(_reach_many(grid, rects, start))
	var objects := {
		"keycard": [room.KEYCARD_OFFSET, 0], "panel": [room.PANEL_OFFSET, 0], "log1": [room.LOG_OFFSETS[0], 0],
		"chip": [room.CHIP_OFFSET, 1], "coolant": [room.COOLANT_OFFSET, 1], "log2": [room.LOG_OFFSETS[1], 1],
		"console": [room.CORE_CONSOLE_OFFSET, 2], "log3": [room.LOG_OFFSETS[2], 2],
		"core": [room.CORE_OFFSET, 3],
	}
	var own_ok := true
	var sealed_ok := true
	for object_name in objects:
		var spot: Vector2 = SPAWN + (objects[object_name][0] as Vector2)
		var own: int = objects[object_name][1]
		for z in zone_reach.size():
			var has: bool = (zone_reach[z] as Dictionary).has(_cell_of(grid, spot))
			if z == own and not has:
				own_ok = false
			if z != own and has:
				sealed_ok = false
	assert_true(own_ok, "every object is reachable from its own zone while the three gates are closed")
	assert_true(sealed_ok, "no object is reachable from another zone while the gates are closed")
	assert_eq(closed.has(_cell_of(grid, SPAWN + room.PANEL_OFFSET)), true, "the ring panel is reachable from the spawn")
	assert_eq(closed.has(_cell_of(grid, SPAWN + room.CHIP_OFFSET)), false, "the chip is not reachable from the spawn before the first gate opens")
	# Opening the gates one after the other opens one zone after the other.
	var after_one: Dictionary = _reach_many(grid, [rects[1], rects[2]])
	var after_two: Dictionary = _reach_many(grid, [rects[2]])
	var reached: Array = []
	for r in [closed, after_one, after_two, _reach_many(grid, [])]:
		reached.append([(r as Dictionary).has(_cell_of(grid, SPAWN + room.CHIP_OFFSET)), (r as Dictionary).has(_cell_of(grid, SPAWN + room.CORE_CONSOLE_OFFSET)), (r as Dictionary).has(_cell_of(grid, SPAWN + room.CORE_OFFSET))])
	assert_eq(reached, [[false, false, false], [true, false, false], [true, true, false], [true, true, true]], "each open gate gives the next zone: chip, then console, then the core")
	assert_eq(closed.has(_cell_of(grid, WEST_SPOT)), true, "the open west side (the entrance) stays reachable with every gate closed")
	assert_eq(closed.has(_cell_of(grid, BEYOND_SPOT)), false, "the far east end is sealed while the gates are closed")
	var alone_ok := true
	for i in 3:
		if _reach_many(grid, [rects[i]]).has(_cell_of(grid, BEYOND_SPOT)):
			alone_ok = false
	assert_true(alone_ok, "each of the three bars seals the east end on its own")
	var open_all: Dictionary = _reach_many(grid, [])
	assert_eq([open_all.has(_cell_of(grid, BEYOND_SPOT)), open_all.size() > closed.size()], [true, true], "with all three gates open the far east end is reachable")
	room.queue_free()
	await process_frame


## ---- Puzzle 2: the pipe grid alone -----------------------------------
func _pipes_click(pipes: Control, pos: Vector2, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = pos
	pipes._gui_input(ev)


func _pipes_accept(pipes: Control) -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	pipes._gui_input(ev)



## The hand-made solved layout of the pipe grid (a trunk along row 1 and a T at
## its end feeding the three valves); with `broken` the trunk piece at (2, 1)
## is one quarter turn from right, so the liquid stops after (1, 1).
func _pipes_hand_layout(pipes: Control, broken: bool) -> void:
	for i in pipes.COLS * pipes.ROWS:
		pipes.set_piece(i, 0, 0)
	for c in pipes.COLS:
		pipes.set_piece(pipes.cell_index(c, 1), 0, 1)
	pipes.set_piece(pipes.cell_index(4, 1), 2, 3)
	pipes.set_piece(pipes.cell_index(4, 0), 1, 1)
	pipes.set_piece(pipes.cell_index(4, 2), 2, 1)
	pipes.set_piece(pipes.cell_index(4, 3), 1, 0)
	if broken:
		pipes.set_piece(pipes.cell_index(2, 1), 0, 0)


## How many cells the liquid fills.
func _pipes_wet(pipes: Control) -> int:
	var n := 0
	for flag in pipes.fill_cells():
		if flag:
			n += 1
	return n


func _test_pipes_grid() -> void:
	var pipes: Control = (load(PIPES_SCRIPT_PATH) as GDScript).new()
	root.add_child(pipes)
	pipes.size = Vector2(416, 180)
	var done_count := [0]
	var warn_count := [0]
	var turn_count := [0]
	pipes.completed.connect(func(): done_count[0] += 1)
	pipes.warned.connect(func(_cell): warn_count[0] += 1)
	pipes.interfered.connect(func(_cell): turn_count[0] += 1)
	var cols: int = pipes.COLS

	# Pieces: turning a mask clockwise, and which kind fits which openings.
	assert_eq([pipes.COLS, pipes.ROWS, pipes.SOURCE_ROW, pipes.VALVE_ROWS], [5, 4, 1, [0, 2, 3]], "the grid is 5x4, source on row 1, valves on rows 0, 2 and 3")
	assert_eq([pipes.rotate_mask(1, 1), pipes.rotate_mask(8, 1), pipes.rotate_mask(5, 1), pipes.rotate_mask(3, 4)], [2, 1, 10, 3], "turning a piece moves its openings clockwise")
	assert_eq([pipes.kind_for_mask(5), pipes.kind_for_mask(10), pipes.kind_for_mask(3), pipes.kind_for_mask(6), pipes.kind_for_mask(11)], [0, 0, 1, 1, 2], "two opposite openings are straight, two adjacent bent, three a T")

	# Connections, on a hand-made layout: a trunk along row 1 and a T at
	# the right end feeding the three valves.
	for i in cols * 4:
		pipes.set_piece(i, 0, 0)
	assert_eq([pipes.valves_filled(), pipes.fill_cells()[pipes.cell_index(0, 1)]], [0, false], "a source cell that does not open to the left stays dry")
	for c in cols:
		pipes.set_piece(pipes.cell_index(c, 1), 0, 1)
	assert_eq([pipes.fill_cells()[pipes.cell_index(4, 1)], pipes.valves_filled()], [true, 0], "the trunk carries the liquid to the right end but no valve yet")
	pipes.set_piece(pipes.cell_index(4, 1), 2, 3)
	pipes.set_piece(pipes.cell_index(4, 0), 1, 1)
	assert_eq(pipes.valves_filled(), 1, "the first valve is fed")
	pipes.set_piece(pipes.cell_index(4, 2), 2, 1)
	assert_eq(pipes.valves_filled(), 2, "the second valve is fed")
	pipes.set_piece(pipes.cell_index(4, 3), 1, 0)
	assert_eq([pipes.valves_filled(), pipes.is_solved()], [3, true], "all three valves fed means solved")
	pipes.set_piece(pipes.cell_index(2, 1), 0, 0)
	assert_eq([pipes.valves_filled(), pipes.is_solved()], [0, false], "a turned trunk piece cuts the liquid")
	pipes.set_piece(pipes.cell_index(2, 1), 0, 1)
	pipes.set_piece(pipes.cell_index(1, 1), 1, 0)
	assert_eq([pipes.fill_cells()[pipes.cell_index(1, 1)], pipes.valves_filled()], [false, 0], "an opening facing a closed side is not a connection")
	pipes.set_piece(pipes.cell_index(1, 1), 0, 1)
	assert_true(pipes.is_solved(), "putting the pieces back restores the flow")

	# A real turn solves it: break one piece, turn it back with rotate_cell.
	var key_cell: int = pipes.cell_index(2, 1)
	pipes.set_piece(key_cell, 0, 0)
	assert_eq([pipes.rotate_cell(99), pipes.rotate_cell(key_cell, 0)], [false, false], "a bad cell or a zero turn is ignored")
	assert_eq(pipes.rotate_cell(key_cell), true, "rotate_cell turns a piece")
	assert_eq([done_count[0], pipes.locked, pipes.is_solved()], [1, true, true], "the last turn emits completed once and locks the grid")
	assert_eq(pipes.rotate_cell(key_cell), false, "a locked grid ignores turns")
	pipes.handle_direction(Vector2i.RIGHT)
	assert_eq(pipes.cursor, Vector2i(0, 1), "a locked grid ignores the cursor keys")

	# Always solvable: 40 seeds. Never already solved; the carved tree is a
	# tree (2-3 openings per cell, source and valves open outwards, edges =
	# cells - 1); the listed turns solve it; the same seed repeats.
	var seen := {}
	var all_unsolved := true
	var all_solved_by_turns := true
	var all_tree_ok := true
	var all_kinds_fit := true
	var all_turns_positive := true
	for seed_value in range(1, PIPES_SEEDS + 1):
		pipes.build(seed_value)
		seen[str(pipes.tree_masks)] = true
		if pipes.is_solved():
			all_unsolved = false
		var tree_cells := 0
		var bits := 0
		for i in cols * 4:
			var m: int = pipes.tree_masks[i]
			if m == 0:
				continue
			tree_cells += 1
			bits += pipes.bit_count(m)
			if pipes.bit_count(m) < 2 or pipes.bit_count(m) > 3:
				all_tree_ok = false
			if pipes.kinds[i] != pipes.kind_for_mask(m):
				all_kinds_fit = false
		if pipes.tree_masks[pipes.cell_index(0, 1)] & pipes.LEFT == 0:
			all_tree_ok = false
		for r in pipes.VALVE_ROWS:
			if pipes.tree_masks[pipes.cell_index(cols - 1, r)] & pipes.RIGHT == 0:
				all_tree_ok = false
		# 4 openings face outwards (the inlet and three outlets); the rest pair up into edges.
		if bits - 4 != 2 * (tree_cells - 1):
			all_tree_ok = false
		var turns: int = pipes.solution_turns()
		if turns <= 0:
			all_turns_positive = false
		var moves: Array = pipes.solution_moves()
		for i in moves:
			pipes.rotate_cell(i)
		if not pipes.is_solved():
			all_solved_by_turns = false
	assert_true(all_unsolved, "no built grid is already solved")
	assert_true(all_tree_ok, "every carved solution is a tree fed by the source and ending at the three valves")
	assert_true(all_kinds_fit, "every tree cell has the piece kind its openings need")
	assert_true(all_turns_positive, "every start needs at least one turn")
	assert_true(all_solved_by_turns, "the listed turns solve every built grid")
	assert_true(seen.size() >= 10, "different seeds give different layouts")
	pipes.build(7)
	var first_rots: Array = pipes.rots.duplicate()
	var first_masks: Array = pipes.tree_masks.duplicate()
	pipes.build(7)
	assert_eq([pipes.rots, pipes.tree_masks], [first_rots, first_masks], "the same seed gives the same grid")

	# The AI's interference (patch 6): nothing during the grace, then one warning
	# (the piece blinks, the status line says so), one quarter turn of a piece the
	# liquid has reached so that the liquid retreats, the next one AI_INTERVAL
	# later. It never completes the path, picks pieces next to the liquid when
	# none on it would hurt, and its clock stops when the popup is closed.
	var pick_rng := RandomNumberGenerator.new()
	pick_rng.seed = 3
	pipes.reset(5)
	assert_eq([pipes.active, pipes.cursor, pipes.locked, pipes.warn_cell, pipes.ai_left], [true, Vector2i(0, 1), false, -1, pipes.AI_FIRST_DELAY + pipes.AI_WARN_TIME], "reset gives an open session, the cursor on the source row and the AI's clock at its grace")
	_pipes_hand_layout(pipes, true)
	pipes.begin_session()
	var status_label: Label = pipes.get_node("StatusLabel")
	pipes.step(pipes.AI_FIRST_DELAY - 0.1)
	var quiet: Array = [pipes.warn_cell, warn_count[0], turn_count[0]]
	pipes.step(0.2)
	assert_eq([quiet, pipes.warn_cell >= 0, warn_count[0], turn_count[0]], [[-1, 0, 0], true, 1, 0], "no warning during the grace; the first warning comes right after it and nothing turns yet")
	var ai_target: int = pipes.warn_cell
	assert_eq([pipes.fill_cells()[ai_target], status_label.text], [true, pipes.AI_WARN_TEXT], "the AI warns about a piece the liquid has reached, and the status line says so")
	var wet_before: int = _pipes_wet(pipes)
	var target_turns: int = pipes.rots[ai_target]
	pipes.step(pipes.AI_WARN_TIME)
	assert_eq([turn_count[0], pipes.rots[ai_target], pipes.warn_cell, _pipes_wet(pipes) < wet_before, pipes.message_left], [1, posmod(target_turns + 1, 4), -1, true, pipes.AI_MESSAGE_TIME], "after the warning the AI turns that piece a quarter turn and the liquid retreats")
	var after_turn_text: String = status_label.text
	pipes.step(pipes.AI_MESSAGE_TIME + 0.1)
	assert_eq([after_turn_text, status_label.text], [pipes.AI_TURN_TEXT, pipes.STATUS_TEXT % [pipes.fa_digits(pipes.valves_filled()), pipes.fa_digits(pipes.temperature_percent())]], "the status line tells that the AI turned a pipe, then shows the fed valves and the temperature again")
	pipes.step(pipes.AI_INTERVAL - pipes.AI_WARN_TIME - (pipes.AI_MESSAGE_TIME + 0.1) - 0.1)
	var before_next: int = pipes.warn_cell
	pipes.step(0.2)
	assert_eq([before_next, pipes.warn_cell >= 0, warn_count[0]], [-1, true, 2], "the next warning comes AI_INTERVAL seconds after the turn")
	# Never completes the path: a turn that would solve the grid is skipped.
	_pipes_hand_layout(pipes, true)
	var key_turn_cell: int = pipes.cell_index(2, 1)
	var turns_before: int = turn_count[0]
	var picks_ok := true
	for n in 40:
		if pipes.pick_ai_target(pick_rng) == key_turn_cell:
			picks_ok = false
	pipes.warn_cell = key_turn_cell
	pipes.ai_left = 0.01
	pipes.step(0.02)
	assert_eq([turn_count[0] - turns_before, pipes.is_solved(), pipes.locked, pipes.warn_cell, pipes.ai_left, picks_ok], [0, false, false, -1, pipes.AI_INTERVAL, true], "the AI never picks, and never makes, a turn that would complete the path")
	# No piece on the liquid hurts: it picks one next to the liquid (or next to the source when dry).
	for i in cols * 4:
		pipes.set_piece(i, 0, 0)
	pipes.set_piece(pipes.cell_index(0, 1), 2, 2)
	pipes.set_piece(pipes.cell_index(0, 2), 0, 1)
	var neighbours: Array = [pipes.cell_index(0, 0), pipes.cell_index(1, 1), pipes.cell_index(0, 2)]
	var next_ok: bool = _pipes_wet(pipes) == 1
	for n in 40:
		if not neighbours.has(pipes.pick_ai_target(pick_rng)):
			next_ok = false
	pipes.set_piece(pipes.cell_index(0, 1), 0, 0)
	var dry_ok: bool = _pipes_wet(pipes) == 0
	var dry_choices: Array = neighbours + [pipes.cell_index(0, 1)]
	for n in 40:
		if not dry_choices.has(pipes.pick_ai_target(pick_rng)):
			dry_ok = false
	assert_true(next_ok and dry_ok, "with no piece on the liquid to hurt, the AI picks one next to the liquid, or next to the source while it is dry")
	# A closed popup and a solved grid freeze the AI's clock.
	pipes.begin_session()
	var frozen_before: Array = [pipes.ai_left, pipes.warn_cell, turn_count[0]]
	pipes.active = false
	pipes.step(100.0)
	pipes.active = true
	pipes.locked = true
	pipes.step(100.0)
	assert_eq([pipes.ai_left, pipes.warn_cell, turn_count[0]], frozen_before, "a closed popup and a solved grid do not move the AI's clock")
	# Opening again starts the clock over, with the grace.
	pipes.locked = false
	pipes.step(4.0)
	pipes.reset(6)
	assert_eq([pipes.ai_left, pipes.warn_cell, pipes.message_left, pipes.cursor], [pipes.AI_FIRST_DELAY + pipes.AI_WARN_TIME, -1, 0.0, Vector2i(0, 1)], "a new session starts the AI's clock over with the grace, with no warning or message left")

	# Keyboard: the cursor moves (clamped), Space / Enter (ui_accept) turns.
	for i in 7:
		pipes.handle_direction(Vector2i.RIGHT)
	assert_eq(pipes.cursor, Vector2i(cols - 1, 1), "right moves the cursor and stops at the last column")
	for i in 5:
		pipes.handle_direction(Vector2i.DOWN)
	assert_eq(pipes.cursor, Vector2i(cols - 1, 3), "down stops at the last row")
	for i in 9:
		pipes.handle_direction(Vector2i.UP)
		pipes.handle_direction(Vector2i.LEFT)
	assert_eq(pipes.cursor, Vector2i(0, 0), "up and left stop at the first cell")
	for i in cols * 4:
		pipes.set_piece(i, 0, 0)
	_pipes_accept(pipes)
	assert_eq(pipes.rots[0], 1, "ui_accept turns the selected piece one quarter clockwise")

	# Mouse: hit test, click selects and turns, right click turns back.
	var target: Vector2i = Vector2i(2, 3)
	assert_eq([pipes.cell_at(pipes.cell_center(2, 3)), pipes.cell_at(Vector2(5, 5)), pipes.cell_at(pipes.GRID_ORIGIN + Vector2(cols * pipes.CELL + 1.0, 1.0))], [target, Vector2i(-1, -1), Vector2i(-1, -1)], "cells are hit inside the grid only")
	var target_cell: int = pipes.cell_index(target.x, target.y)
	_pipes_click(pipes, pipes.cell_center(target.x, target.y), MOUSE_BUTTON_LEFT)
	assert_eq([pipes.cursor, pipes.rots[target_cell]], [target, 1], "a left click selects a piece and turns it clockwise")
	_pipes_click(pipes, pipes.cell_center(target.x, target.y), MOUSE_BUTTON_RIGHT)
	assert_eq(pipes.rots[target_cell], 0, "a right click turns it back")

	# Labels are explicit RTL; constants sit above the first function; no
	# global class_name; nothing shared knows the new scripts.
	var labels: Array = pipes.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [2, 2], "the pipe grid's two labels (status and hint) are explicit RTL")
	var src: String = FileAccess.get_file_as_string(PIPES_SCRIPT_PATH)
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const AI_FIRST_DELAY", "const AI_INTERVAL", "const AI_WARN_TIME"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true], "the AI timing constants are at the top of the file")
	var class_names := 0
	for script_path in NEW_SCRIPTS:
		if _declares_class_name(script_path):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		if text.contains("pipes_communications") or text.contains("coolant_communications") or text.contains("chip_communications"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the new puzzle files")
	pipes.queue_free()



## ---- Puzzle 2: the room flow (chip, radar, panel, popup, second gate) ----
func _test_pipes_room() -> void:
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var coolant: Node2D = room.get_node("CoolantPanel")
	var chip: Node2D = room.get_node("CoolantChip")
	var gate1: StaticBody2D = room.get_node("Gate")
	var gate2: StaticBody2D = room.get_node("Gate2")
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq([gate2.collision_layer, gate2.is_open, gate2.gate_rect() != gate1.gate_rect()], [1, false, true], "the second gate starts closed on collision layer 1, behind the first")

	# The first puzzle counts first (simulated: the flow test solves it for
	# real); its gate opens, so the walk below can reach the second one.
	room.get_node("Panel").solved.emit()
	assert_eq([play.mission.puzzles_solved, gate1.is_open], [1, true], "the first puzzle counts and opens the first gate")
	player.global_position = ZONE2_SPOT
	player.velocity = Vector2.ZERO
	await _walk(player, "move_right", 40)
	assert_true(player.global_position.x < gate2.gate_rect().position.x, "the closed second gate stops the player")
	assert_true(player.global_position.x > gate1.gate_rect().end.x, "the player is past the open first gate")

	# No chip: the panel only says so.
	player.global_position = coolant.global_position + Vector2(0, 30)
	assert_eq(coolant.DENIED_TEXT, PIPES_DENIED_TEXT, "the denial text")
	var denied_count := [0]
	coolant.denied.connect(func(): denied_count[0] += 1)
	coolant.interact()
	var bubble: Label = coolant.get_node("Bubble")
	assert_eq([denied_count[0], coolant.popup == null], [1, true], "without the chip the panel emits denied and opens nothing")
	assert_eq([coolant.message, bubble.text], [PIPES_DENIED_TEXT, PIPES_DENIED_TEXT], "the HUD message and the bubble show the denial text")
	assert_eq([bubble.visible, bubble.text_direction], [get_nodes_in_group("hud").is_empty(), Control.TEXT_DIRECTION_RTL], "the bubble shows only without a HUD and is explicit RTL")

	# The chip: a radar pulse (Q) reveals it, picking it up fills the inventory.
	player.global_position = chip.global_position + Vector2(-30, -20)
	player.velocity = Vector2.ZERO
	for i in 2:
		await physics_frame
	Input.action_press("radar_pulse")
	for i in 5:
		await physics_frame
	Input.action_release("radar_pulse")
	for i in 120:
		if chip.is_revealed:
			break
		await physics_frame
	assert_eq([chip.is_revealed, chip.visible, chip.is_in_group("interactable")], [true, true, true], "a radar pulse reveals the chip and makes it interactable")
	assert_eq(player.ITEM_DISPLAY.get("coolant_chip", ""), PIPES_CHIP_NAME, "the inventory knows the chip's name")
	chip.interact()
	assert_eq(int(player.inventory.get("coolant_chip", 0)), 1, "picking the chip up puts it in the inventory")
	assert_true(chip.is_queued_for_deletion(), "the chip disappears from the room")

	# With the chip the popup opens with the pipe grid inside.
	coolant.interact()
	var popup: CanvasLayer = coolant.popup
	assert_true(popup != null and popup.is_open and paused, "with the chip the popup opens and the game freezes")
	assert_eq(popup.current_title, coolant.POPUP_TITLE, "the popup carries the puzzle title")
	var popup_labels: Array = popup.find_children("*", "Label", true, false)
	var popup_rtl := 0
	for l in popup_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			popup_rtl += 1
	assert_eq([popup_labels.size(), popup_rtl], [5, 5], "every label of the open puzzle is explicit RTL")
	var grid: Control = coolant.pipes
	assert_eq(grid.get_parent(), popup.content, "the pipe grid lives inside the popup content")
	assert_eq([grid.active, grid.is_solved(), grid.ai_left, grid.temperature], [true, false, grid.AI_FIRST_DELAY + grid.AI_WARN_TIME, 0.0], "the grid starts active, unsolved, cold and with the AI's grace running")

	# Closing without solving: nothing opens, the AI's clock starts over next time.
	grid.step(10.0)
	popup.close()
	assert_eq([popup.is_open, grid.active, paused], [false, false, false], "closing stops the AI's clock and unfreezes the game")
	assert_eq([gate2.is_open, play.mission.puzzles_solved, coolant.is_solved, coolant._fresh_needed], [false, 1, false, true], "an unsolved close opens nothing and asks for a fresh puzzle")
	coolant.interact()
	assert_eq([popup.is_open, grid.ai_left, grid.temperature, coolant._fresh_needed], [true, grid.AI_FIRST_DELAY + grid.AI_WARN_TIME, 0.0, false], "opening again gives a new puzzle, a cold core and the AI's clock over with the grace")

	# Solve it with the keys' own path: cursor + ui_accept.
	var solution: Array = grid.solution_moves()
	for i in solution:
		grid.cursor = Vector2i(grid.col_of(i), grid.row_of(i))
		_pipes_accept(grid)
	assert_true(grid.is_solved() and popup.is_confirming(), "the listed turns solve the grid and start the confirmation")
	assert_eq([gate2.is_open, play.mission.puzzles_solved], [false, 1], "nothing opens before the confirmation ends")
	popup.step(1.0)
	assert_eq([popup.is_open, coolant.is_solved, paused], [false, true, false], "the solved popup closes and the game runs")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved], [2, 2], "the wiring and the mission count two solved puzzles")
	assert_true(play.mission.current_text().contains("2/3"), "the mission text shows 2/3")
	assert_eq([gate2.is_open, gate2.collision_layer, gate1.is_open], [true, 0, true], "solving opens the second gate and leaves the first one open")
	coolant.interact()
	assert_eq([popup.is_open, coolant.message], [false, coolant.DONE_TEXT], "a solved panel only says it is active")

	# Open second gate lets the player on (the third one stops them).
	player.global_position = ZONE2_SPOT
	player.velocity = Vector2.ZERO
	await _walk(player, "move_right", 40)
	assert_true(player.global_position.x > gate2.gate_rect().end.x, "the player walks through the open second gate")
	assert_true(player.global_position.x < room.gate3_rect().position.x, "the closed third gate stops the player")
	stray.queue_free()
	await _free_play(play)


## ---- Puzzle 3: the heartbeat alone ------------------------------------
## Press times that repeat `offsets`, the first one at `origin`.
func _beat_presses(offsets: Array, origin: float) -> Array:
	var presses: Array = []
	for offset in offsets:
		presses.append(origin + float(offset))
	return presses


## Steps the puzzle until it waits for the player.
func _beat_to_input(beat: Control) -> void:
	for i in 2000:
		if beat.phase == beat.PHASE_INPUT:
			return
		beat.step(0.1)


## Taps `offsets` with exact timing. With use_events the taps come through
## _gui_input: Space / Enter actions on even beats, the left mouse button on
## odd ones (each one pressed and released at once).
func _beat_play(beat: Control, offsets: Array, use_events: bool = false) -> void:
	for i in offsets.size():
		if i > 0:
			beat.step(float(offsets[i]) - float(offsets[i - 1]))
		if not use_events:
			beat.press()
		elif i % 2 == 0:
			var action := InputEventAction.new()
			action.action = "ui_accept"
			action.pressed = true
			beat._gui_input(action)
			action.pressed = false
			beat._gui_input(action)
		else:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = Vector2(100, 60)
			click.pressed = true
			beat._gui_input(click)
			click.pressed = false
			beat._gui_input(click)


## Plays the current round of the puzzle correctly.
func _beat_clear_round(beat: Control) -> void:
	_beat_to_input(beat)
	_beat_play(beat, beat.offsets_of(beat.round_index))



func _test_beat_puzzle() -> void:
	var beat: Control = (load(BEAT_SCRIPT_PATH) as GDScript).new()
	root.add_child(beat)
	beat.size = Vector2(416, 180)
	var done_count := [0]
	var mistakes := [0]
	var cleared: Array = []
	beat.completed.connect(func(): done_count[0] += 1)
	beat.mistake.connect(func(): mistakes[0] += 1)
	beat.round_cleared.connect(func(index): cleared.append(index))

	# Rounds: 3, 4 and 5 beats, the first at 0, never closer than MIN_BEAT_GAP,
	# all on the timeline; round one is a heartbeat (two close beats, a pause).
	var sizes: Array = []
	var shape_ok := true
	var distinct := {}
	for pattern in beat.ROUND_PATTERNS:
		sizes.append(pattern.size())
		distinct[str(pattern)] = true
		if float(pattern[0]) != 0.0 or float(pattern[pattern.size() - 1]) > beat.TIMELINE_SPAN:
			shape_ok = false
		for i in range(1, pattern.size()):
			if float(pattern[i]) - float(pattern[i - 1]) < beat.MIN_BEAT_GAP:
				shape_ok = false
	var first_round: Array = beat.ROUND_PATTERNS[0]
	var heartbeat_like: bool = float(first_round[1]) - float(first_round[0]) < float(first_round[2]) - float(first_round[1])
	assert_eq([sizes, shape_ok, distinct.size(), heartbeat_like], [[3, 4, 5], true, 3, true], "three different rounds of 3, 4 and 5 beats, well spaced, the first like a heartbeat")
	assert_true(beat.MIN_BEAT_GAP >= 0.4 and beat.TIMING_WINDOW >= 0.35 and beat.TIMING_WINDOW <= 0.45, "the spacing and the error window are the agreed constants")
	assert_eq([beat.fa_digits(12), beat.fa_digits(3)], ["۱۲", "۳"], "round numbers are written in Persian digits")
	assert_true(is_equal_approx(beat.ecg_wave(0.3), 1.0) and beat.ecg_wave(0.9) == 0.0, "the heartbeat line has a sharp peak and a flat rest")
	assert_true(beat.INPUT_TEXT.contains("Space") and beat.INPUT_TEXT.contains("کلیک") and beat.INPUT_TEXT.contains("سریع"), "the hint tells the player to tap quickly with Space or a click")

	# The timeline: dots spaced like the time between the beats.
	assert_true(is_equal_approx(beat.timeline_x(0.0), beat.TIMELINE_X_FROM) and is_equal_approx(beat.timeline_x(beat.TIMELINE_SPAN), beat.TIMELINE_X_TO), "the timeline runs from its first to its last x")
	assert_true(is_equal_approx((beat.timeline_x(1.0) - beat.timeline_x(0.0)) * 2.0, beat.timeline_x(2.0) - beat.timeline_x(0.0)), "double the time is double the distance on the timeline")

	# The judge: pure, no real time. Only the spacing from the first press counts.
	var pattern: Array = [0.0, 0.5, 1.6]
	assert_eq([beat.judge(pattern, _beat_presses(pattern, 0.0)), beat.judge(pattern, _beat_presses(pattern, 123.4))], [true, true], "a perfect repeat is right, wherever the first press comes")
	assert_eq(beat.first_error(pattern, _beat_presses(pattern, 0.0)), -1, "a right repeat has no wrong press")
	var late: Array = _beat_presses(pattern, 0.0)
	late[2] = float(late[2]) + beat.TIMING_WINDOW - 0.05
	assert_true(beat.judge(pattern, late), "a press inside the error window is still right")
	late[2] = float(late[2]) + 0.1
	assert_eq([beat.judge(pattern, late), beat.first_error(pattern, late)], [false, 2], "a press outside the window is wrong, and the judge says which one")
	var early: Array = _beat_presses(pattern, 0.0)
	early[1] = float(early[1]) - beat.TIMING_WINDOW - 0.05
	assert_eq([beat.judge(pattern, early), beat.first_error(pattern, early)], [false, 1], "a press that comes too early is wrong too")
	var fewer: Array = _beat_presses(pattern, 0.0)
	fewer.pop_back()
	var extra: Array = _beat_presses(pattern, 0.0)
	extra.append(5.0)
	assert_eq([beat.first_error(pattern, fewer), beat.first_error(pattern, extra), beat.first_error(pattern, [])], [2, 3, 0], "a missing, an extra or no press at all is wrong")

	# The pattern plays: every beat is lit exactly while it pulses.
	beat.reset()
	assert_eq([beat.active, beat.phase == beat.PHASE_SHOW, beat.round_index, beat.ecg_visible()], [true, true, 0, false], "a fresh puzzle starts by showing round one, without the heartbeat line")
	var lit_ok := true
	for r in 3:
		var round_offsets: Array = beat.offsets_of(r)
		for i in round_offsets.size():
			var start: float = float(round_offsets[i])
			if beat.lit_beat(r, start) != i or beat.lit_beat(r, start + beat.PULSE_TIME + 0.01) != -1 or beat.lit_beat(r, start - 0.01) != -1:
				lit_ok = false
	assert_true(lit_ok, "every beat of every round is lit exactly while it pulses")
	assert_eq([beat.press(), beat.presses.size()], [false, 0], "tapping while the pattern plays does nothing")
	_beat_to_input(beat)
	assert_eq([beat.phase == beat.PHASE_INPUT, beat.message], [true, beat.INPUT_TEXT], "after the pattern the puzzle waits for the player")

	# A mistake: the same round again, same pattern, with a message; the taps
	# on the timeline are green where right and red where wrong.
	var round_offsets0: Array = beat.offsets_of(0).duplicate()
	var shifted: Array = round_offsets0.duplicate()
	shifted[1] = float(shifted[1]) + 0.5
	_beat_play(beat, shifted)
	assert_eq([beat.phase == beat.PHASE_BAD, mistakes[0], beat.round_index, beat.message], [true, 1, 0, beat.BAD_TEXT], "a wrong repeat is a mistake with a message, nothing more")
	assert_eq([beat.press_ok(0), beat.press_ok(1), beat.press_ok(2)], [true, false, true], "the taps are green where they fall right and red where they do not")
	beat.step(beat.BAD_PAUSE + 0.01)
	assert_eq([beat.phase == beat.PHASE_SHOW, beat.round_index, beat.offsets_of(0), beat.presses.size()], [true, 0, round_offsets0, 0], "the same round starts again from the beginning with the same pattern")

	# Round one cleared: story line, no heartbeat line yet, then round two.
	_beat_clear_round(beat)
	assert_eq([beat.phase == beat.PHASE_OK, cleared, beat.story_text, done_count[0]], [true, [0], beat.STORY_LINES[0], 0], "round one cleared shows the first story line")
	assert_eq([beat.round_index, beat.ecg_visible()], [0, false], "the heartbeat line is not there before round two")
	beat.step(beat.OK_PAUSE + beat.STORY_TIME + 0.01)
	assert_eq([beat.phase == beat.PHASE_SHOW, beat.round_index, beat.ecg_visible(), beat.story_text, beat.offsets_of(1).size()], [true, 1, true, "", 4], "round two shows the heartbeat line and a longer pattern")

	# Giving up halfway is a mistake; waiting before the first tap only replays.
	_beat_to_input(beat)
	beat.press()
	beat.step(beat.STALL_LIMIT + 0.1)
	assert_eq([beat.phase == beat.PHASE_BAD, mistakes[0]], [true, 2], "stopping halfway through the pattern is a mistake")
	beat.step(beat.BAD_PAUSE + 0.01)
	_beat_to_input(beat)
	beat.step(beat.IDLE_REPLAY + 0.1)
	assert_eq([beat.phase == beat.PHASE_SHOW, mistakes[0], beat.round_index], [true, 2, 1], "no tap at all only replays the pattern, no mistake")

	# Only the moment of the tap counts, not how long the key is held; each
	# tap lights the core.
	_beat_to_input(beat)
	var hold := InputEventAction.new()
	hold.action = "ui_accept"
	hold.pressed = true
	beat._gui_input(hold)
	assert_eq([beat.presses.size(), beat.glow], [1, 1.0], "a tap is counted when the key goes down and lights the core")
	beat.step(0.8)
	hold.pressed = false
	beat._gui_input(hold)
	assert_eq([beat.presses.size(), beat.phase == beat.PHASE_INPUT], [1, true], "holding the key longer makes no difference and releasing adds no tap")
	beat.step(beat.STALL_LIMIT + 0.1)
	beat.step(beat.BAD_PAUSE + 0.01)

	# Round two, then round three: the last one finishes the puzzle once.
	_beat_clear_round(beat)
	assert_eq([beat.phase == beat.PHASE_OK, cleared, beat.story_text], [true, [0, 1], beat.STORY_LINES[1]], "round two cleared shows the second story line")
	beat.step(beat.OK_PAUSE + beat.STORY_TIME + 0.01)
	assert_eq([beat.round_index, beat.offsets_of(2).size()], [2, 5], "round three is the longest")
	_beat_clear_round(beat)
	assert_eq([done_count[0], beat.locked, beat.phase == beat.PHASE_DONE, cleared], [1, true, true, [0, 1, 2]], "round three emits completed once and locks the puzzle")
	assert_eq(beat.press(), false, "a finished puzzle ignores the player")
	beat.step(30.0)
	assert_eq([done_count[0], beat.phase == beat.PHASE_DONE], [1, true], "time passing never completes it twice")

	# Real input events: Space / Enter (ui_accept) and the left mouse button.
	beat.reset()
	_beat_to_input(beat)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	beat._gui_input(right_click)
	right_click.pressed = false
	beat._gui_input(right_click)
	assert_eq(beat.presses.size(), 0, "the right mouse button does nothing")
	_beat_play(beat, beat.offsets_of(0), true)
	assert_eq([beat.phase == beat.PHASE_OK, cleared.size()], [true, 4], "ui_accept and the left mouse button play the pattern")
	assert_eq([beat.focus_mode, beat.mouse_filter], [Control.FOCUS_ALL, Control.MOUSE_FILTER_STOP], "the puzzle takes keyboard focus and the mouse")

	# Source checks.
	var labels: Array = beat.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [3, 3], "the puzzle's labels are explicit RTL")
	var src: String = FileAccess.get_file_as_string(BEAT_SCRIPT_PATH)
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const ROUND_PATTERNS", "const MIN_BEAT_GAP", "const TIMING_WINDOW", "const STORY_LINES"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true, true], "the patterns, spacing, error window and story lines are constants at the top of the file")
	var class_names := 0
	for script_path in NEW_SCRIPTS:
		if _declares_class_name(script_path):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		if text.contains("beat_communications") or text.contains("core_console_communications") or text.contains("finale_communications"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the new puzzle files")
	beat.queue_free()



## ---- Puzzle 3: the room flow (locked console, popup, finale, third gate) ---
func _test_beat_room() -> void:
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var console: Node2D = room.get_node("CoreConsole")
	var gate_panel: Node2D = room.get_node("Panel")
	var coolant: Node2D = room.get_node("CoolantPanel")
	var gate1: StaticBody2D = room.get_node("Gate")
	var gate2: StaticBody2D = room.get_node("Gate2")
	var gate3: StaticBody2D = room.get_node("Gate3")
	var core: Node2D = room.get_node("Core")
	var shutdown_count := [0]
	room.core_shutdown.connect(func(): shutdown_count[0] += 1)
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq([gate3.collision_layer, gate3.is_open, gate3.gate_rect()], [1, false, room.gate3_rect()], "the third gate starts closed on collision layer 1")
	assert_eq([core.position, core.armed, core.shut_down], [room.core_position(), false, false], "the core stands at its place, not armed, not shut down")
	# An unarmed core ignores the player (nothing is behind the gates yet).
	var before_core: Vector2 = player.global_position
	player.global_position = core.global_position
	await physics_frame
	await physics_frame
	assert_eq([core.shut_down, shutdown_count[0], console.is_completed], [false, 0, false], "standing on the core before the finale does nothing")
	player.global_position = before_core

	# Locked: until both earlier puzzles are solved the core only says so.
	player.global_position = console.global_position + Vector2(0, 30)
	var denied_count := [0]
	console.denied.connect(func(): denied_count[0] += 1)
	console.interact()
	var bubble: Label = console.get_node("Bubble")
	assert_eq([denied_count[0], console.popup == null], [1, true], "with no puzzle solved the console emits denied and opens nothing")
	assert_eq([console.message, bubble.text], [BEAT_LOCKED_TEXT, BEAT_LOCKED_TEXT], "the HUD message and the bubble show that the core is locked")
	assert_eq([bubble.visible, bubble.text_direction], [get_nodes_in_group("hud").is_empty(), Control.TEXT_DIRECTION_RTL], "the bubble shows only without a HUD and is explicit RTL")
	# Puzzle 2 alone is not enough (simulated: their own tests solve them for real).
	coolant.is_solved = true
	coolant.solved.emit()
	console.interact()
	assert_eq([denied_count[0], console.popup == null, play.mission.puzzles_solved, gate2.is_open], [2, true, 1, true], "one solved puzzle still leaves the core locked")
	gate_panel.is_solved = true
	gate_panel.solved.emit()
	assert_eq([console.is_unlocked(), play.mission.puzzles_solved, gate1.is_open], [true, 2, true], "both earlier puzzles solved unlock the core")

	# The third gate is still closed: it stops a walk to the east.
	var stand: Vector2 = player.global_position
	player.global_position = ZONE3_SPOT
	player.velocity = Vector2.ZERO
	await _walk(player, "move_right", 80)
	assert_true(player.global_position.x < gate3.gate_rect().position.x and player.global_position.x > gate2.gate_rect().end.x, "the closed third gate stops the player, past the open first two")
	player.global_position = stand

	# Unlocked: the popup opens with the heartbeat puzzle inside.
	console.interact()
	var popup: CanvasLayer = console.popup
	assert_true(popup != null and popup.is_open and paused, "unlocked, the popup opens and the game freezes")
	assert_eq(popup.current_title, console.POPUP_TITLE, "the popup carries the puzzle title")
	var popup_labels: Array = popup.find_children("*", "Label", true, false)
	var popup_rtl := 0
	for l in popup_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			popup_rtl += 1
	assert_eq([popup_labels.size(), popup_rtl], [6, 6], "every label of the open puzzle is explicit RTL")
	var puzzle: Control = console.beat
	assert_eq(puzzle.get_parent(), popup.content, "the heartbeat puzzle lives inside the popup content")
	assert_eq([puzzle.active, puzzle.phase == puzzle.PHASE_SHOW, puzzle.round_index], [true, true, 0], "the puzzle starts active, on round one")

	# Closing without solving resets the progress: round one again, nothing opened.
	_beat_clear_round(puzzle)
	puzzle.step(puzzle.OK_PAUSE + puzzle.STORY_TIME + 0.01)
	assert_eq(puzzle.round_index, 1, "round one cleared moves on to round two")
	popup.close()
	assert_eq([popup.is_open, puzzle.active, paused], [false, false, false], "closing stops the puzzle and unfreezes the game")
	assert_eq([gate3.is_open, play.mission.puzzles_solved, console.is_solved, console.finale == null, console._fresh_needed], [false, 2, false, true, true], "an unsolved close opens nothing and asks for a fresh puzzle")
	console.interact()
	assert_eq([popup.is_open, puzzle.round_index, puzzle.presses.size(), console._fresh_needed], [true, 0, 0, false], "opening again starts from round one")

	# The three rounds, for real. Nothing happens until the confirmation ends.
	for r in 3:
		assert_eq(puzzle.round_index, r, "round %d is the one being played" % (r + 1))
		_beat_clear_round(puzzle)
		if r < 2:
			puzzle.step(puzzle.OK_PAUSE + puzzle.STORY_TIME + 0.01)
	assert_true(puzzle.locked and popup.is_confirming(), "the third round starts the confirmation")
	assert_eq([gate3.is_open, play.mission.puzzles_solved, console.is_solved, console.finale == null], [false, 2, false, true], "nothing opens before the confirmation ends")
	var cam_base: Vector2 = player.camera.offset
	popup.step(1.0)
	var finale: CanvasLayer = console.finale
	assert_true(finale != null and finale.running, "when the popup closes the finale starts")
	assert_eq([popup.is_open, paused, console.finale_running()], [false, true, true], "the game stays frozen while the finale plays")
	assert_eq([gate3.is_open, play.mission.puzzles_solved, console.is_solved, shutdown_count[0]], [false, 2, false, 0], "the gate, the mission and the shutdown wait for the end of the finale")
	assert_eq(finale.start(null), false, "a running finale cannot be started again")
	assert_eq(finale.FINAL_MESSAGE, BEAT_FINAL_MESSAGE, "the finale's message is exactly the AI's last sentence")

	# The finale: lights dim, the camera shakes, the message is typed out.
	finale.step(finale.DIM_TIME * 0.5)
	assert_true(is_equal_approx(finale.dim_alpha, finale.DIM_ALPHA * 0.5) and finale.visible, "the lights go down gradually")
	assert_true(finale.shake_offset == Vector2.ZERO and player.camera.offset == cam_base, "the camera is still while the lights go down")
	var message: Label = finale.get_node("Message")
	assert_eq([finale.typed_count, message.visible], [0, false], "no letter is typed while the lights are still going down")
	finale.step(finale.DIM_TIME * 0.5 + finale.TYPE_DELAY + 0.01)
	assert_eq([finale.phase == finale.PHASE_TYPE, finale.dim_alpha, finale.shake_offset != Vector2.ZERO and player.camera.offset == cam_base + finale.shake_offset], [true, finale.DIM_ALPHA, true], "then the message starts, in the dark, and the camera has begun to shake")
	finale.step(finale.TYPE_INTERVAL * 5.0 + 0.005)
	assert_eq([finale.typed_count, message.visible_characters, message.visible, message.text], [5, 5, true, BEAT_FINAL_MESSAGE], "the message is typed letter by letter")
	assert_eq(message.text_direction, Control.TEXT_DIRECTION_RTL, "the message label is explicit RTL")
	finale.step(10.0)
	assert_eq([finale.typed_count, message.visible_characters, finale.phase == finale.PHASE_HOLD], [BEAT_FINAL_MESSAGE.length(), BEAT_FINAL_MESSAGE.length(), true], "the whole sentence is typed and stays")
	finale.step(finale.HOLD_TIME + 0.01)
	assert_true(finale.phase == finale.PHASE_LIGHTS and console.finale_running(), "then the lights come back")
	finale.step(finale.LIGHTS_TIME * 0.5)
	assert_true(is_equal_approx(finale.dim_alpha, finale.DIM_ALPHA * 0.5), "the lights come back gradually")
	finale.step(finale.LIGHTS_TIME)

	# After the finale: the third gate opens and the core wakes up, but the
	# mission is still 2/3 and nothing is shut down until the core is reached.
	assert_eq([finale.running, finale.visible, paused, player.camera.offset], [false, false, false, cam_base], "the finale ends: the game runs again and the camera is back")
	assert_eq([console.is_solved, console.is_completed, console.finale_running(), shutdown_count[0]], [true, false, false, 0], "the beat is solved, the core is not reached yet, core_shutdown has not been sent")
	assert_eq([gate3.is_open, gate3.collision_layer, core.armed, core.shut_down], [true, 0, true, false], "the third gate opens and loses its collision, the core is armed")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved], [2, 2], "the wiring and the mission still count two puzzles")
	assert_true(play.mission.current_stage() == 0 and play.mission.current_text().contains("2/3"), "the mission still shows 2/3 and has not moved on")
	assert_eq(play.mission.get_objectives()[2]["done"], false, "the third objective is not ticked yet")
	console.interact()
	assert_eq([popup.is_open, console.message], [false, console.OPEN_TEXT], "the console tells the player the gate is open and to go to the core")

	# The gate is open but the core is off the line of this walk: nothing is touched.
	player.global_position = ZONE3_SPOT
	player.velocity = Vector2.ZERO
	await _walk(player, "move_right", 60)
	assert_true(player.global_position.x > gate3.gate_rect().end.x + 6.0, "the player walks through all three open gates")
	assert_eq([core.shut_down, shutdown_count[0], play.mission.puzzles_solved], [false, 0, 2], "walking past the core at a distance does nothing")

	# Reaching the core: only now the mission counts 3/3 and core_shutdown is sent, once.
	player.global_position = CORE_NEAR_SPOT
	player.velocity = Vector2.ZERO
	await _walk(player, "move_right", 60)
	assert_eq([core.shut_down, shutdown_count[0], console.is_completed], [true, 1, true], "reaching the core shuts it down: core_shutdown is sent once")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved], [3, 3], "the wiring and the mission count three solved puzzles at the core")
	assert_eq(play.mission.current_stage(), 1, "three puzzles solved moves the mission on to the next stage")
	assert_true(play.mission.current_text().contains("مرکز فرماندهی") and not play.mission.current_text().contains("دکل"), "the mission text says the AI is off and sends the player to the command center (this room has no towers)")
	assert_eq(play.mission.get_objectives()[2]["done"], true, "the third objective is ticked at the core")
	await _walk(player, "move_left", 20)
	await _walk(player, "move_right", 20)
	assert_eq([shutdown_count[0], play.mission.puzzles_solved], [1, 3], "touching the core again counts nothing more")
	console.interact()
	assert_eq([popup.is_open, console.message], [false, console.DONE_TEXT], "a finished console only says the core is off")
	stray.queue_free()
	await _free_play(play)


## ---- The destiny board with three objectives ----------------------------
func _test_board3() -> void:
	var play: Node2D = await _new_play()
	var mission: Node = play.mission
	var board: Control = mission.get("_board")
	var rows: Array = mission.get_objectives()
	var ids: Array = []
	var titles: Array = []
	var done: Array = []
	var hints_ok := true
	for row in rows:
		ids.append(row["id"])
		titles.append(row["title"])
		done.append(row["done"])
		if str(row["hint"]) == "" or str(row["hint"]).contains("چپ") or str(row["hint"]).contains("راست"):
			hints_ok = false
	assert_eq(ids, ["gate_rings", "coolant_circuit", "core_beat"], "the board lists the three objectives in order")
	assert_eq(titles, ["هم‌ترازی حلقه‌های دروازه", "مدار خنک‌کننده", "ضرب‌آهنگ هسته"], "the three objective titles")
	assert_eq([done, hints_ok], [[false, false, false], true], "nothing is done at the start and the hints say what to do, not how to solve")
	assert_eq(board.objectives(), rows, "the board shows what the mission reports")
	var room: Node2D = play.room
	room.get_node("Panel").solved.emit()
	assert_eq([mission.get_objectives()[0]["done"], mission.get_objectives()[1]["done"], mission.get_objectives()[2]["done"]], [true, false, false], "solving the gate panel ticks the first objective")
	room.get_node("CoolantPanel").solved.emit()
	assert_eq([mission.get_objectives()[0]["done"], mission.get_objectives()[1]["done"], mission.get_objectives()[2]["done"]], [true, true, false], "solving the coolant panel ticks the second objective")
	room.get_node("CoreConsole").solved.emit()
	var final_rows: Array = mission.get_objectives()
	assert_eq([final_rows[0]["done"], final_rows[1]["done"], final_rows[2]["done"]], [true, true, true], "solving the core console ticks the third objective")
	assert_eq(mission.get("_done"), {"Panel": true, "CoolantPanel": true, "CoreConsole": true}, "the mission remembers the three solved puzzles by node name")
	mission._open_board()
	assert_eq([board.objectives()[0]["done"], board.objectives()[1]["done"], board.objectives()[2]["done"]], [true, true, true], "the open board shows three ticks")
	assert_eq([board.visible, play.player.input_frozen], [true, true], "the board is open and the player is frozen")
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	assert_eq([board.visible, play.player.input_frozen], [false, false], "Esc closes the board and unfreezes the player")
	await _press_board_key()
	assert_eq(board.visible, true, "B opens the board again")
	mission._close_board()
	await _free_play(play)


## ---- Port step 3: the three crew logs ------------------------------------
func _test_layout3() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var logs: Array = []
	for i in 3:
		logs.append(room.get_node_or_null("CrewLog%d" % (i + 1)))
	assert_true(not _any_null(logs), "the standalone room builds three crew logs")
	if _any_null(logs):
		await _free_play(play)
		return
	var others: Array = []
	for node_name in ["Keycard", "Panel", "CoolantChip", "CoolantPanel", "CoreConsole", "Core"]:
		others.append(room.get_node(node_name))
	var rects: Array = [room.gate_rect(), room.gate2_rect(), room.gate3_rect()]
	var floor_ok := true
	var wall_ok := true
	var apart_ok := true
	var gate_ok := true
	var spawn_ok := true
	for i in 3:
		var p: Vector2 = (logs[i] as Node2D).position
		if p != SPAWN + (room.LOG_OFFSETS[i] as Vector2):
			floor_ok = false
		if not _in_floor(p) or _in_hole(p):
			floor_ok = false
		if _wall_distance(p) < SAFE_WALL:
			wall_ok = false
		if p.distance_to(SPAWN) < 60.0:
			spawn_ok = false
		for other in others:
			if p.distance_to((other as Node2D).position) < MIN_APART:
				apart_ok = false
		for j in range(i + 1, 3):
			if p.distance_to((logs[j] as Node2D).position) < MIN_APART:
				apart_ok = false
		for rect in rects:
			if (rect as Rect2).grow(SAFE_WALL).has_point(p):
				gate_ok = false
	assert_true(floor_ok, "the logs stand at their offsets from the spawn, inside the floor polygon")
	assert_eq([wall_ok, spawn_ok], [true, true], "every log keeps %d px from every wall and is off the spawn point" % int(SAFE_WALL))
	assert_eq([apart_ok, gate_ok], [true, true], "every log is %d px from every other spot and %d px from every gate bar" % [int(MIN_APART), int(SAFE_WALL)])
	var groups_ok := true
	for crew_log in logs:
		if not crew_log.is_in_group("interactable") or crew_log.is_in_group("puzzles") or crew_log.is_in_group("hidden"):
			groups_ok = false
	assert_true(groups_ok, "the logs are interactable, not puzzles or hidden objects")
	assert_eq([_count_in_subtree("puzzles", room), _count_in_subtree("hidden", room)], [3, 1], "the logs do not change the puzzle or hidden-object count")
	assert_eq(_count_in_subtree("interactable", room), 7, "the room holds seven interactables at the start (keycard, two panels, the console, three logs; the hidden chip is not one yet)")
	await _free_play(play)
	# Reachable from the spawn with all three gates closed.
	var room2: Node2D = ROOM_SCENE.instantiate()
	room2.standalone = true
	root.add_child(room2)
	await process_frame
	var grid: Dictionary = _walk_grid()
	var gate_rects: Array = [room2.gate_rect(), room2.gate2_rect(), room2.gate3_rect()]
	var reach_ok := true
	var zone_starts: Array = [SPAWN, ZONE2_SPOT, ZONE3_SPOT]
	for i in 3:
		var from_own: Dictionary = _reach_many(grid, gate_rects, zone_starts[i])
		if not from_own.has(_cell_of(grid, SPAWN + (room2.LOG_OFFSETS[i] as Vector2))):
			reach_ok = false
	assert_true(reach_ok, "each log is reachable from its own zone while the gates are closed")
	var zone_of_log: Array = []
	for i in 3:
		var zone := 0
		for rect in gate_rects:
			if (rect as Rect2).get_center().x < (SPAWN + (room2.LOG_OFFSETS[i] as Vector2)).x:
				zone += 1
		zone_of_log.append(zone)
	assert_eq(zone_of_log, [0, 1, 2], "one log in each zone: log 1 in zone 1, log 2 in zone 2, log 3 in zone 3")
	room2.queue_free()
	await process_frame


func _test_logs() -> void:
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var logs: Array = []
	for i in 3:
		logs.append(room.get_node("CrewLog%d" % (i + 1)))
	var read_counts: Array = []
	room.crew_log_read.connect(func(count): read_counts.append(count))

	# Content: exactly the agreed texts, story only, no clue to solve anything.
	assert_eq([room.LOG_TITLES, room.LOG_TEXTS], [LOG_TITLES, LOG_TEXTS], "the room carries exactly the agreed titles and texts")
	assert_eq([room.LOG_TEXTS.size(), room.LOG_TITLES.size(), room.LOG_OFFSETS.size()], [3, 3, 3], "three logs, each with a title, a text and a place")
	var prefix_ok := true
	var spoiler_free := true
	var distinct := {}
	for text in room.LOG_TEXTS:
		if str(text).begins_with("می ") or str(text).contains(" می "):
			prefix_ok = false
		if str(text).contains("پیام را ارسال نکن") or str(text).contains("[قطع شد]"):
			spoiler_free = false
		distinct[str(text)] = true
	assert_eq([prefix_ok, spoiler_free, distinct.size()], [true, true, 3], "no log uses a plain-space می prefix, gives the finale away, and the logs differ")
	assert_eq([room.LOG_TEXTS[0].contains("نزدیک") and room.LOG_TEXTS[0].contains("مکث"), room.LOG_TEXTS[1].contains("نباید به زمین برسه"), room.LOG_TEXTS[2].contains("ضربان")], [true, true, true], "the logs follow the story: the rhythm, the AI's report, the last message")
	assert_eq(room.logs_read, 0, "no log is read at the start")

	# Reading: the popup opens with the title and the text, explicit RTL.
	logs[0].interact()
	var popup: CanvasLayer = logs[0].popup
	assert_true(popup != null and popup.is_open and paused, "E opens the log in the popup and the game freezes")
	assert_eq([popup.current_title, logs[0].text_label.text], [LOG_TITLES[0], LOG_TEXTS[0]], "the popup shows the log's title and text")
	var popup_labels: Array = popup.find_children("*", "Label", true, false)
	var popup_rtl := 0
	for l in popup_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			popup_rtl += 1
	assert_eq([popup_labels.size(), popup_rtl, logs[0].close_button.text_direction], [4, 4, Control.TEXT_DIRECTION_RTL], "every label and the close button of the open log are explicit RTL")
	assert_eq([logs[0].text_label.get_parent(), logs[0].close_button.get_parent()], [popup.content, popup.content], "the text and the button live inside the popup content")
	assert_eq([logs[0].was_read, room.logs_read, read_counts], [true, 1, [1]], "the first reading is counted once")
	logs[0].close_button.pressed.emit()
	assert_eq([popup.is_open, paused], [false, false], "the close button closes the log and unfreezes the game")
	logs[0].interact()
	popup.close()
	logs[0].interact()
	popup.close()
	assert_eq([room.logs_read, read_counts], [1, [1]], "reading the same log again never counts twice")
	for i in [1, 2]:
		logs[i].interact()
		assert_eq([logs[i].popup.current_title, logs[i].text_label.text], [LOG_TITLES[i], LOG_TEXTS[i]], "log %d opens with its own title and text" % (i + 1))
		logs[i].popup.close()
	assert_eq([room.logs_read, read_counts], [3, [1, 2, 3]], "each of the three logs is counted once, in order")
	assert_eq([play.mission.puzzles_solved, play.wiring.puzzles_solved()], [0, 0], "reading logs solves nothing")
	assert_eq([_count_in_subtree("puzzles", room), play.mission.get_objectives()[0]["done"]], [3, false], "reading logs ticks no objective")

	# Source checks: constants at the top, no global class names, no leaks.
	var room_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/communications.gd")
	var first_func: int = room_src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const LOG_OFFSETS", "const LOG_TITLES", "const LOG_TEXTS"]:
		var at: int = room_src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true], "the log places, titles and texts are constants at the top of the room file")
	var class_names := 0
	for script_path in NEW_SCRIPTS:
		if _declares_class_name(script_path):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		for new_name in ["log_communications", "glitch_communications"]:
			if text.contains(new_name):
				leaks += 1
	assert_eq(leaks, 0, "no shared script references the new files")
	stray.queue_free()
	await _free_play(play)


## ---- Port step 3: the AI's broken-off messages ----------------------------
func _test_glitch() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var gate_panel: Node2D = room.get_node("Panel")
	var coolant: Node2D = room.get_node("CoolantPanel")
	var console: Node2D = room.get_node("CoreConsole")
	player.inventory["keycard"] = 1
	player.inventory["coolant_chip"] = 1
	var puzzles: Array = [gate_panel, coolant, console]
	var texts: Array = []
	var shown_ok := true
	var text_ok := true
	var once_ok := true
	var rtl_ok := true
	var clean_ok := true
	for n in puzzles.size():
		var puzzle: Node2D = puzzles[n]
		var before_shown: bool = puzzle.glitch_shown
		puzzle.interact()
		if before_shown or not puzzle.popup.is_open or not puzzle.glitch_shown or not puzzle.glitch.running:
			shown_ok = false
		if puzzle.glitch.text != GLITCH_TEXTS[n] or puzzle.GLITCH_TEXT != GLITCH_TEXTS[n] or puzzle.message != GLITCH_TEXTS[n]:
			text_ok = false
		if puzzle.glitch.layer <= puzzle.popup.layer:
			shown_ok = false
		for ch in ["#", "%", "~"]:
			if puzzle.GLITCH_TEXT.contains(ch):
				clean_ok = false
		if not puzzle.GLITCH_TEXT.ends_with("[قطع شد]"):
			clean_ok = false
		var banner_labels: Array = puzzle.glitch.find_children("*", "Label", true, false)
		if banner_labels.size() != 1 or (banner_labels[0] as Label).text_direction != Control.TEXT_DIRECTION_RTL or (banner_labels[0] as Label).text != GLITCH_TEXTS[n]:
			rtl_ok = false
		texts.append(puzzle.GLITCH_TEXT)
		puzzle.glitch.step(puzzle.glitch.SHOW_TIME + 0.1)
		if puzzle.glitch.running or puzzle.glitch.visible:
			shown_ok = false
		puzzle.popup.close()
		puzzle.interact()
		if not puzzle.popup.is_open or puzzle.glitch.show_count != 1 or puzzle.glitch.running:
			once_ok = false
		puzzle.popup.close()
		if puzzle == gate_panel or puzzle == coolant:
			puzzle.is_solved = true
	assert_eq([shown_ok, rtl_ok], [true, true], "each puzzle shows its message above the popup, in an explicit RTL banner")
	assert_eq(text_ok, true, "the three messages are exactly the agreed texts")
	assert_eq([once_ok, clean_ok], [true, true], "the message comes only the first time a puzzle opens, with no censor characters, ending with the cut-off mark")
	var texts_differ := {}
	for text in texts:
		texts_differ[text] = true
	assert_eq(texts_differ.size(), 3, "the three puzzles have three different messages")
	await _free_play(play)
	# The message is not shown when the puzzle refuses to open.
	var play2: Node2D = await _new_play()
	var locked_console: Node2D = play2.room.get_node("CoreConsole")
	locked_console.interact()
	assert_eq([locked_console.glitch_shown, locked_console.glitch == null], [false, true], "a locked console shows no message")
	await _free_play(play2)

	# Source checks.
	var on_top: Array = []
	for script_path in ["res://scripts/levels/rooms/communications/panel_communications.gd", "res://scripts/levels/rooms/communications/coolant_communications.gd", "res://scripts/levels/rooms/communications/core_console_communications.gd"]:
		var src: String = FileAccess.get_file_as_string(script_path)
		var at: int = src.find("const GLITCH_TEXT")
		on_top.append(at >= 0 and at < src.find("\nfunc "))
	assert_eq(on_top, [true, true, true], "the corrupted messages are constants at the top of their files")
	assert_eq(FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/glitch_communications.gd").contains("GARBLE"), false, "the banner no longer knows censor characters")


## ---- The core: pulse and contact (unit) -------------------------------
func _test_core_unit() -> void:
	var core_script: GDScript = load("res://scripts/levels/rooms/communications/core_communications.gd")
	assert_true(core_script != null, "the core script loads")
	if core_script == null:
		return
	# The pulse: two quick beats, then a pause, repeating.
	var probe: Node2D = core_script.new()
	var at_first: float = probe.pulse_at(0.0)
	var at_second: float = probe.pulse_at(probe.SECOND_BEAT_AT)
	var between: float = probe.pulse_at(probe.SECOND_BEAT_AT * 0.5)
	var in_pause: float = probe.pulse_at(probe.CYCLE_TIME * 0.8)
	assert_eq([is_equal_approx(at_first, 1.0), is_equal_approx(at_second, 1.0)], [true, true], "the pulse peaks at both beats")
	assert_true(between < 0.5 and in_pause < 0.05, "it fades between the beats and is quiet in the pause")
	assert_true(is_equal_approx(probe.pulse_at(0.13), probe.pulse_at(0.13 + probe.CYCLE_TIME)), "the heartbeat repeats every cycle")
	var in_range := true
	for i in 200:
		var v: float = probe.pulse_at(i * 0.037)
		if v < 0.0 or v > 1.0:
			in_range = false
	assert_true(in_range, "the pulse always stays between 0 and 1")
	probe.free()
	# Contact: a core and a player in one scene.
	var scene := Node2D.new()
	root.add_child(scene)
	var core: Node2D = core_script.new()
	core.position = Vector2(500, 0)
	scene.add_child(core)
	var player := CharacterBody2D.new()
	player.add_to_group("player")
	scene.add_child(player)
	var touches := [0]
	core.touched.connect(func(): touches[0] += 1)
	player.global_position = core.global_position
	await physics_frame
	await physics_frame
	assert_eq([core.armed, core.shut_down, touches[0]], [false, false, 0], "an unarmed core is not touched, even with the player on it")
	core.arm()
	player.global_position = core.global_position + Vector2(core.CONTACT_RADIUS + 6.0, 0)
	await physics_frame
	await physics_frame
	assert_eq([core.shut_down, touches[0]], [false, 0], "just outside the contact area nothing happens")
	player.global_position = core.global_position + Vector2(core.CONTACT_RADIUS - 4.0, 0)
	await physics_frame
	await physics_frame
	assert_eq([core.shut_down, touches[0]], [true, 1], "inside the contact area the core is touched once")
	player.global_position = core.global_position
	await physics_frame
	await physics_frame
	assert_eq(touches[0], 1, "it is never touched twice")
	await process_frame
	scene.queue_free()
	await process_frame
	# Source checks: constants on top, explicit colours from the room's own palette.
	var src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/core_communications.gd")
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const RADIUS", "const CONTACT_RADIUS", "const CYCLE_TIME", "const CORE_COLOR"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true, true], "the core's size, contact radius, heartbeat and colours are constants at the top of its file")
	assert_true(src.contains("func _draw") and not src.contains("preload(\"res://assets"), "the core is drawn with _draw, no art")
	var room_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/communications.gd")
	var room_first_func: int = room_src.find("\nfunc ")
	var room_top: Array = []
	for const_name in ["const GATE_OFFSET", "const GATE2_OFFSET", "const GATE3_OFFSET", "const GATE_SIZE", "const GATE2_SIZE", "const GATE3_SIZE", "const CORE_OFFSET", "const SPAWN"]:
		var at2: int = room_src.find(const_name)
		room_top.append(at2 >= 0 and at2 < room_first_func)
	assert_eq(room_top, [true, true, true, true, true, true, true, true], "the gate, core and spawn positions are constants at the top of the room file")


## ---- D1: the tiled floor and the wall bands (standalone only) -----------
func _test_decor_floor_walls() -> void:
	var plain: Node2D = ROOM_SCENE.instantiate()
	root.add_child(plain)
	await process_frame
	assert_true(plain.get_node_or_null("Decor") == null, "the reassembled room draws no decor of its own")
	plain.queue_free()
	await process_frame

	var room: Node2D = ROOM_SCENE.instantiate()
	room.standalone = true
	root.add_child(room)
	await process_frame
	var decor: Node2D = room.get_node_or_null("Decor")
	assert_true(decor != null, "the standalone room builds its Decor node")
	if decor == null:
		room.queue_free()
		return
	assert_eq([decor.spawn_x, room.get_node_or_null("ShipMap") != null, room.get_node("ShipWalls").get_child_count()], [room.SPAWN.x, true, MapData.wall_segments().size()], "the mood starts at the spawn, the map crop and the collision walls are untouched")
	assert_eq([decor.find_children("*", "CollisionObject2D", true, false).size(), decor.find_children("*", "CollisionShape2D", true, false).size()], [0, 0], "the decor has no collision of any kind")
	var floor_poly: PackedVector2Array = MapData.floor_polygons()[0]

	# Floor tiles.
	var pieces: Array = []
	var cracks: Array = []
	var corners: Array = []
	var bands: Array = []
	var bases: Array = []
	for child in decor.get_children():
		var child_name := str(child.name)
		if child_name.begins_with("Floor_"):
			pieces.append(child)
		elif child_name.begins_with("Crack_"):
			cracks.append(child)
		elif child_name.begins_with("Corner_"):
			corners.append(child)
		elif child_name.begins_with("Wall_"):
			bands.append(child)
		elif child_name.begins_with("FloorBase"):
			bases.append(child)
	var piece_area := 0.0
	var inside_ok := true
	var style_ok := true
	for piece in pieces:
		var poly: PackedVector2Array = (piece as Polygon2D).polygon
		piece_area += DecorData.polygon_area(poly)
		var cut: Array = Geometry2D.intersect_polygons(poly, floor_poly)
		var cut_area := 0.0
		for c in cut:
			cut_area += DecorData.polygon_area(c)
		if absf(cut_area - DecorData.polygon_area(poly)) > 1.0:
			inside_ok = false
		var tiles: Polygon2D = piece
		if tiles.texture == null or tiles.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED or tiles.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST or tiles.uv.size() != poly.size() or tiles.z_index != DecorData.Z_FLOOR:
			style_ok = false
	assert_true(pieces.size() >= 12, "the floor is cut into slabs of tiles (one per tile column)")
	assert_true(absf(piece_area - DecorData.polygon_area(floor_poly)) < 2.0, "the tiled slabs add up to exactly the floor polygon")
	assert_true(inside_ok, "every tiled piece lies on the floor")
	assert_true(style_ok, "every piece repeats the floor tile with crisp pixels, UVs and the floor layer")
	assert_eq([bases.size(), (bases[0] as Polygon2D).polygon == floor_poly], [1, true], "one dark base polygon with the shape of the floor lies under the tiles")
	var west_tint: Color = (pieces[0] as Polygon2D).color
	var east_tint: Color = (pieces[pieces.size() - 1] as Polygon2D).color
	assert_true(west_tint.b > west_tint.r and east_tint.r > east_tint.b, "the floor is blue in the west and red near the core")

	# Cracked tiles on whole cells only.
	var whole := 0
	var expected_cracks := 0
	var box: Rect2 = decor.floor_bbox()
	var tile: float = DecorData.TILE_PX
	for ix in range(int(floorf(box.position.x / tile)), int(ceilf(box.end.x / tile))):
		for iy in range(int(floorf(box.position.y / tile)), int(ceilf(box.end.y / tile))):
			var square := PackedVector2Array([Vector2(ix, iy) * tile, Vector2(ix + 1, iy) * tile, Vector2(ix + 1, iy + 1) * tile, Vector2(ix, iy + 1) * tile])
			var cut2: Array = Geometry2D.intersect_polygons(square, floor_poly)
			if cut2.size() == 1 and absf(DecorData.polygon_area(cut2[0]) - tile * tile) < 1.0:
				whole += 1
				if DecorData.is_cracked(ix, iy):
					expected_cracks += 1
	assert_eq(cracks.size(), expected_cracks, "a cracked tile sits on exactly the whole cells the fixed hash picks")
	assert_true(whole > 50 and cracks.size() * 100 >= whole * 5 and cracks.size() * 100 <= whole * 20, "a few of the whole cells (5 to 20 percent) are cracked")
	var crack_ok := true
	for crack in cracks:
		var spr: Sprite2D = crack
		var centre: Vector2 = spr.position + Vector2.ONE * tile * 0.5
		if not _in_floor(spr.position + Vector2(1, 1)) or not _in_floor(spr.position + Vector2.ONE * (tile - 1.0)) or not _in_floor(centre) or spr.scale != Vector2.ONE * DecorData.TEXEL:
			crack_ok = false
	assert_true(crack_ok, "every cracked tile is a whole %d px cell on the floor, drawn at the tile's pixel size" % int(tile))
	assert_eq([DecorData.TILE_PX, DecorData.TEXEL * 16.0, DecorData.SEAM_STEP * 2.0], [32.0, 32.0, 32.0], "the tile is 32 px (16 art px at 2 px each) and a seam piece is half a tile")

	# Seams.
	var seam_layer: Node2D = decor.get_node_or_null("Seams")
	assert_true(seam_layer != null and seam_layer.lines.size() > 100, "the tile seams are drawn")
	var seam_ok := true
	var seam_west := Color.BLACK
	var seam_east := Color.BLACK
	var west_x := INF
	var east_x := -INF
	for row in seam_layer.lines:
		var pts: PackedVector2Array = row[0]
		for sp in pts:
			if not _near_floor(sp):
				seam_ok = false
		var mid_x: float = (pts[0].x + pts[1].x) * 0.5
		if mid_x < west_x:
			west_x = mid_x
			seam_west = row[1]
		if mid_x > east_x:
			east_x = mid_x
			seam_east = row[1]
	assert_true(seam_ok, "every seam piece stays on the floor")
	assert_true(seam_west.b > seam_west.r and seam_east.r > seam_east.b and seam_east.a <= 1.0, "the seams go from blue to red toward the core")

	# Walls.
	var segments: Array[PackedVector2Array] = MapData.wall_segments()
	var long_segments := 0
	for seg in segments:
		if seg[0].distance_to(seg[1]) >= 1.0:
			long_segments += 1
	assert_eq(bands.size(), long_segments, "one wall band per wall segment")
	var along_ok := true
	var outside_ok := true
	var thick_ok := true
	for band in bands:
		var index: int = int(str(band.name).substr(5))
		var quad: PackedVector2Array = (band as Polygon2D).polygon
		if quad.size() != 4 or quad[0] != segments[index][0] or quad[1] != segments[index][1]:
			along_ok = false
			continue
		var centre2: Vector2 = (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
		if Geometry2D.is_point_in_polygon(centre2, floor_poly):
			outside_ok = false
		if absf(quad[1].distance_to(quad[2]) - DecorData.WALL_THICKNESS) > 0.01 or (band as Polygon2D).z_index != DecorData.Z_WALL or (band as Polygon2D).texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
			thick_ok = false
	assert_true(along_ok, "every band starts on its wall segment")
	assert_true(outside_ok, "every band lies outside the floor")
	assert_true(thick_ok, "every band is %d px deep, on the wall layer, with a repeating texture" % int(DecorData.WALL_THICKNESS))
	assert_true(corners.size() > 10 and corners.size() <= segments.size(), "corner pieces close the wedges between bands")
	var cable_layer: Node2D = decor.get_node_or_null("WallCables")
	assert_eq(cable_layer.lines.size() if cable_layer != null else -1, bands.size() * 2, "each band has a dark cable bundle and a thin coloured cable")
	# The open west side stays open to the eye too: no band covers it.
	var covered := 0
	for probe in [Vector2(3085, 900), Vector2(3085, 1056), Vector2(3085, 1300), Vector2(3095, 900), Vector2(3095, 1300)]:
		for band in bands + corners:
			if Geometry2D.is_point_in_polygon(probe, (band as Polygon2D).polygon):
				covered += 1
	assert_eq(covered, 0, "no wall band covers the open west side")

	# Layers and numbers.
	var shipmap_z: int = (room.get_node("ShipMap") as Sprite2D).z_index
	assert_true(shipmap_z < DecorData.Z_WALL and DecorData.Z_WALL < DecorData.Z_CABLE and DecorData.Z_CABLE < DecorData.Z_FLOOR and DecorData.Z_FLOOR < DecorData.Z_DETAIL and DecorData.Z_DETAIL < 0, "the layers go map, wall, cables, floor, seams, then the room's objects")
	assert_eq(DecorData.PROGRESS_SPAN, room.CORE_OFFSET.x, "the mood reaches full red exactly at the core")
	assert_eq([DecorData.progress(room.SPAWN.x - 80.0, room.SPAWN.x), DecorData.progress(room.SPAWN.x, room.SPAWN.x), DecorData.progress(room.core_position().x, room.SPAWN.x), DecorData.progress(room.SPAWN.x + 900.0, room.SPAWN.x)], [0.0, 0.0, 1.0, 1.0], "the progress is 0 up to the spawn, 1 at the core and beyond")
	var first_stop: Color = DecorData.FLOOR_STOPS[0][1]
	var last_stop: Color = DecorData.FLOOR_STOPS[DecorData.FLOOR_STOPS.size() - 1][1]
	assert_true(DecorData.gradient(DecorData.FLOOR_STOPS, 0.0).is_equal_approx(first_stop) and DecorData.gradient(DecorData.FLOOR_STOPS, 1.0).is_equal_approx(last_stop), "the gradient starts and ends on its first and last stop")
	room.queue_free()
	await process_frame

	# The scripts stay inside this module, with the existing art only.
	var refs_ok := true
	var assets_ok := true
	var words_ok := true
	var room_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/communications.gd")
	for script_path in DECOR_SCRIPTS:
		var src: String = FileAccess.get_file_as_string(script_path)
		for word in OTHER_ROOM_WORDS:
			if src.contains(word):
				words_ok = false
		for line in src.split("\n"):
			var at: int = line.find("res://")
			while at >= 0:
				var stop: int = line.find("\"", at)
				var ref: String = line.substr(at, stop - at)
				if ref.begins_with("res://assets/"):
					if not DECOR_ASSETS.has(ref):
						assets_ok = false
				elif not ref.contains("communications"):
					refs_ok = false
				at = line.find("res://", stop)
	assert_true(refs_ok, "the decor scripts load only this module's own scripts")
	assert_true(assets_ok, "the decor uses only floor_tile, floor_atlas and wall_metal from assets")
	assert_true(words_ok, "the decor scripts name no other room")
	assert_true(room_src.contains("floor_decor_communications.gd") and not room_src.contains("res://scripts/levels/rooms/medical_wing"), "the room loads its own decor script")


## ---- D2: props, lights, the sealed vault --------------------------------
## Distance from a point to a rectangle (0 inside).
func _point_rect_distance(p: Vector2, r: Rect2) -> float:
	var dx: float = maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0)
	var dy: float = maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)
	return Vector2(dx, dy).length()


## Gap between two rectangles (0 when they touch or overlap).
func _rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0)
	var dy: float = maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)
	return Vector2(dx, dy).length()


## The visible part's centre and corners/edge middles of a prop rect, as
## sample points for "wholly on the floor".
func _rect_samples(r: Rect2) -> Array:
	var out: Array = []
	for fx in [0.0, 0.5, 1.0]:
		for fy in [0.0, 0.5, 1.0]:
			var q := Vector2(r.position.x + r.size.x * float(fx), r.position.y + r.size.y * float(fy))
			out.append(q.move_toward(r.get_center(), 0.5))
	return out


## The nearest wall segment's angle in degrees, folded into (-90, 90].
func _nearest_wall_angle(p: Vector2) -> float:
	var best := INF
	var angle := 0.0
	for seg in MapData.wall_segments():
		var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1]))
		if d < best:
			best = d
			angle = rad_to_deg((seg[1] - seg[0]).angle())
	if angle > 90.0:
		angle -= 180.0
	elif angle <= -90.0:
		angle += 180.0
	return angle


func _game_object_spots(room: Node2D) -> Array:
	var spots: Array = [SPAWN, SPAWN + room.KEYCARD_OFFSET, SPAWN + room.PANEL_OFFSET, SPAWN + room.CHIP_OFFSET, SPAWN + room.COOLANT_OFFSET, SPAWN + room.CORE_CONSOLE_OFFSET, SPAWN + room.CORE_OFFSET]
	for offset in room.LOG_OFFSETS:
		spots.append(SPAWN + (offset as Vector2))
	return spots


func _test_decor_props() -> void:
	var plain: Node2D = ROOM_SCENE.instantiate()
	root.add_child(plain)
	await process_frame
	assert_eq([plain.get_node_or_null("Props") == null, plain.get_node_or_null("Ambient") == null], [true, true], "the reassembled room draws no props and no ambient light of its own")
	plain.queue_free()
	await process_frame

	var room: Node2D = ROOM_SCENE.instantiate()
	room.standalone = true
	root.add_child(room)
	await process_frame
	var props: Node2D = room.get_node_or_null("Props")
	var ambient: CanvasLayer = room.get_node_or_null("Ambient")
	assert_eq([props != null, ambient != null], [true, true], "the standalone room builds its Props node and its Ambient layer")
	if props == null or ambient == null:
		room.queue_free()
		return
	assert_eq([props.spawn, props.gate_rects], [SPAWN, [room.gate_rect(), room.gate2_rect(), room.gate3_rect()]], "the props know the spawn and the three gate bars")
	assert_eq([props.find_children("*", "CollisionObject2D", true, false).size(), props.find_children("*", "CollisionShape2D", true, false).size(), ambient.find_children("*", "CollisionObject2D", true, false).size()], [0, 0, 0], "props, lights and ambient layer have no collision of any kind")
	assert_eq([room.get_node("ShipWalls").get_child_count(), room.gate_rect().size, room.gate2_rect().size, room.gate3_rect().size], [MapData.wall_segments().size(), room.GATE_SIZE, room.GATE2_SIZE, room.GATE3_SIZE], "the walls and the gate bars keep their size")

	# ---- the data tables ----
	var floor_rows: Array = PropsData.FLOOR_PROPS
	var wall_rows: Array = PropsData.WALL_PROPS
	var vault_rows: Array = PropsData.VAULT_PROPS
	assert_eq([floor_rows.size(), wall_rows.size(), vault_rows.size(), PropsData.GLOWS.size(), PropsData.STEAM.size(), PropsData.FLOOR_LINES.size()], [PROPS_COUNTS["floor"], PROPS_COUNTS["wall"], PROPS_COUNTS["vault"], PROPS_COUNTS["glows"], PROPS_COUNTS["steam"], PROPS_COUNTS["lines"]], "the decor has 18 floor props, 11 wall props, 7 vault props, 18 glows, 3 steam emitters and 15 floor lines")
	var all_rows: Array = floor_rows + wall_rows + vault_rows
	var ids := {}
	var rows_ok := true
	var used_keys := {}
	for row in all_rows:
		ids[str(row[0])] = true
		used_keys[str(row[1])] = true
		var key := str(row[1])
		var scale_value: float = row[3]
		if (row as Array).size() != 6 or not PropsData.SPRITES.has(key) or not PropsData.TINTS.has(str(row[4])) or not [PropsData.SMALL_SCALE, PropsData.PROP_SCALE, PropsData.BRAIN_SCALE].has(scale_value):
			rows_ok = false
	assert_eq([ids.size(), rows_ok], [all_rows.size(), true], "every prop has its own id, a known sprite, a known tint and one of the three sizes")
	var sprite_nodes: Array = []
	for child in props.get_children():
		if child is Sprite2D and not str(child.name).begins_with("Glow_"):
			sprite_nodes.append(child)
	assert_eq(sprite_nodes.size(), all_rows.size(), "one sprite is built per prop row")
	var placed_ok := true
	for row in all_rows:
		var node: Sprite2D = props.get_node_or_null(str(row[0]))
		var rot: float = row[5]
		var scale_value2: float = row[3]
		if node == null or node.texture == null or node.scale != Vector2.ONE * scale_value2 or not is_equal_approx(node.rotation_degrees, rot) or node.z_index != PropsData.Z_PROP:
			placed_ok = false
			continue
		if not node.position.is_equal_approx(PropsData.sprite_position(str(row[1]), SPAWN + (row[2] as Vector2), scale_value2, rot)) or node.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
			placed_ok = false
	assert_true(placed_ok, "every sprite sits where the data puts it (the centre of its visible part on the anchor), pixel-sharp, on the prop layer")
	# Sprites: only the existing lab pictures; the table matches the files.
	var tex_keys: Array = props.TEXTURES.keys()
	tex_keys.sort()
	var sprite_keys: Array = PropsData.SPRITES.keys()
	sprite_keys.sort()
	var used_list: Array = used_keys.keys()
	used_list.sort()
	assert_eq([tex_keys, sprite_keys], [used_list, used_list], "the textures, the sprite table and the used sprites are the same list")
	var files_ok := true
	var boxes_ok := true
	for key in PropsData.SPRITES:
		var path: String = LAB_SPRITE_DIR + str(key) + ".png"
		if not ResourceLoader.exists(path):
			files_ok = false
			continue
		var tex: Texture2D = props.TEXTURES[key]
		var meta: Array = PropsData.SPRITES[key]
		if tex == null or tex.get_size() != (meta[0] as Vector2):
			boxes_ok = false
			continue
		var img: Image = tex.get_image()
		if img != null:
			var used: Rect2i = img.get_used_rect()
			if Rect2(used) != (meta[1] as Rect2):
				boxes_ok = false
	assert_true(files_ok, "every sprite file exists in the shared lab folder")
	assert_true(boxes_ok, "every sprite's size and visible part in the table match its picture")
	var named_ok := true
	for key in PROPS_NAMED_SPRITES:
		if not used_keys.has(key):
			named_ok = false
	assert_true(named_ok, "the AI core parts, the camera, the button, a locker and a chair are all used")

	# ---- placement rules ----
	var spots: Array = _game_object_spots(room)
	var rects: Array = [room.gate_rect(), room.gate2_rect(), room.gate3_rect()]
	var floor_rects: Array = []
	var f_floor := true
	var f_foot := true
	var f_wall := true
	var f_gate := true
	var f_obj := true
	var f_door := true
	for row in floor_rows:
		var anchor: Vector2 = SPAWN + (row[2] as Vector2)
		var rect: Rect2 = PropsData.foot_rect(str(row[1]), anchor, float(row[3]))
		floor_rects.append(rect)
		if not _in_floor(anchor) or _in_hole(anchor):
			f_floor = false
		for q in _rect_samples(rect):
			if not _in_floor(q):
				f_foot = false
		if _wall_distance(anchor) < PropsData.FLOOR_PROP_WALL_GAP:
			f_wall = false
		for g in rects:
			if _point_rect_distance(anchor, g) < PropsData.FLOOR_PROP_GATE_GAP or _rect_gap(rect, g) < 4.0:
				f_gate = false
		for spot in spots:
			if anchor.distance_to(spot) < PropsData.FLOOR_PROP_OBJECT_GAP:
				f_obj = false
		if anchor.x < SPAWN.x - 45.0:
			f_door = false
	assert_eq([f_floor, f_foot], [true, true], "every floor prop stands on the floor, its visible part wholly on it")
	assert_eq([f_wall, f_gate], [true, true], "floor props keep 40 px from every wall and every gate bar, and never touch a bar")
	assert_eq([f_obj, f_door], [true, true], "floor props keep 60 px from every game object and off the open west edge")
	var apart_ok := true
	for i in floor_rects.size():
		for j in range(i + 1, floor_rects.size()):
			if (floor_rects[i] as Rect2).grow(PropsData.PROP_SPACING * 0.45).intersects((floor_rects[j] as Rect2).grow(PropsData.PROP_SPACING * 0.45)):
				apart_ok = false
	assert_true(apart_ok, "no two floor props overlap")
	var w_out := true
	var w_near := true
	var w_rot := true
	var w_obj := true
	var w_gate := true
	for row in wall_rows:
		var anchor2: Vector2 = SPAWN + (row[2] as Vector2)
		if _in_floor(anchor2):
			w_out = false
		if _wall_distance(anchor2) > PropsData.WALL_PROP_MAX_WALL_DIST:
			w_near = false
		if absf(_nearest_wall_angle(anchor2) - float(row[5])) > 2.0:
			w_rot = false
		for spot in spots:
			if anchor2.distance_to(spot) < PropsData.FLOOR_PROP_OBJECT_GAP:
				w_obj = false
		for g in rects:
			if _point_rect_distance(anchor2, g) < PropsData.WALL_PROP_GATE_GAP:
				w_gate = false
	assert_eq([w_out, w_near], [true, true], "wall props sit in the wall band, outside the floor and within 12 px of a wall")
	assert_eq([w_rot, w_obj, w_gate], [true, true, true], "wall props turn along their wall, keep 60 px from game objects and 20 px from a bar")
	var v_floor := true
	var v_wall := true
	var v_side := true
	var vault_rects: Array = []
	for row in vault_rows:
		var anchor3: Vector2 = SPAWN + (row[2] as Vector2)
		var rect3: Rect2 = PropsData.foot_rect(str(row[1]), anchor3, float(row[3]))
		vault_rects.append(rect3)
		for q in _rect_samples(rect3):
			if not _in_floor(q):
				v_floor = false
		if _wall_distance(anchor3) < PropsData.VAULT_PROP_WALL_GAP:
			v_wall = false
		if anchor3.x < SPAWN.x + PropsData.VAULT_MIN_X:
			v_side = false
	assert_eq([v_floor, v_wall, v_side], [true, true, true], "vault props lie wholly on the east lobe's floor, 30 px from its walls")
	var v_apart := true
	for i in vault_rects.size():
		for j in range(i + 1, vault_rects.size()):
			if (vault_rects[i] as Rect2).grow(PropsData.PROP_SPACING * 0.45).intersects((vault_rects[j] as Rect2).grow(PropsData.PROP_SPACING * 0.45)):
				v_apart = false
	assert_true(v_apart, "no two vault props overlap")
	assert_eq(PropsData.CORE_OFFSET, room.CORE_OFFSET, "the data's core offset is the room's")

	# ---- reachability ----
	var grid: Dictionary = _walk_grid()
	var open_all: Dictionary = _reach_many(grid, [])
	var vault_cells := 0
	var vault_reached := 0
	for cell in grid["cells"]:
		var world: Vector2 = (grid["lo"] as Vector2) + Vector2(cell) * GRID_STEP
		if world.x >= SPAWN.x + PropsData.VAULT_MIN_X:
			vault_cells += 1
			if open_all.has(cell):
				vault_reached += 1
	assert_eq([vault_cells > 100, vault_reached], [true, 0], "the vault has plenty of floor, yet no cell of it can be reached from the spawn even with every gate open")
	var vault_props_free := true
	for row in vault_rows:
		if open_all.has(_cell_of(grid, SPAWN + (row[2] as Vector2))):
			vault_props_free = false
	assert_true(vault_props_free, "no vault prop stands where the player can walk")
	# Even if every floor prop were solid, each zone stays connected and each
	# object stays reachable (the props are not solid; this is the strict case).
	var starts: Array = [SPAWN, SPAWN + room.COOLANT_OFFSET, SPAWN + room.CORE_CONSOLE_OFFSET, SPAWN + room.CORE_OFFSET]
	var zone_of := {"keycard": 0, "panel": 0, "log1": 0, "chip": 1, "coolant": 1, "log2": 1, "console": 2, "log3": 2, "core": 3}
	var offsets := {"keycard": room.KEYCARD_OFFSET, "panel": room.PANEL_OFFSET, "log1": room.LOG_OFFSETS[0], "chip": room.CHIP_OFFSET, "coolant": room.COOLANT_OFFSET, "log2": room.LOG_OFFSETS[1], "console": room.CORE_CONSOLE_OFFSET, "log3": room.LOG_OFFSETS[2], "core": room.CORE_OFFSET}
	var objects_ok := true
	var pockets := 0
	for z in starts.size():
		var bare: Dictionary = _reach_many(grid, rects, starts[z])
		var dressed: Dictionary = _reach_many(grid, rects + floor_rects, starts[z])
		for object_name in zone_of:
			if zone_of[object_name] == z and not dressed.has(_cell_of(grid, SPAWN + (offsets[object_name] as Vector2))):
				objects_ok = false
		for cell in bare:
			if dressed.has(cell):
				continue
			var at: Vector2 = (grid["lo"] as Vector2) + Vector2(cell) * GRID_STEP
			var inside_prop := false
			for r in floor_rects:
				if (r as Rect2).grow(PLAYER_HALF).has_point(at):
					inside_prop = true
			if not inside_prop:
				pockets += 1
	assert_eq([objects_ok, pockets], [true, 0], "even if the props were solid, every object stays reachable from its zone and no prop cuts off a pocket of floor")
	var open_dressed: Dictionary = _reach_many(grid, floor_rects)
	assert_eq([open_dressed.has(_cell_of(grid, BEYOND_SPOT)), open_dressed.has(_cell_of(grid, SPAWN + room.CORE_OFFSET))], [true, true], "with the gates open the core and the far east end are reachable around the props")
	var zone_props := {1: 0, 2: 0, 3: 0, 4: 0}
	for row in floor_rows:
		var gx: float = (row[2] as Vector2).x
		var zone_index := 1
		if gx > room.GATE3_OFFSET.x:
			zone_index = 4
		elif gx > room.GATE2_OFFSET.x:
			zone_index = 3
		elif gx > room.GATE_OFFSET.x:
			zone_index = 2
		zone_props[zone_index] += 1
	assert_eq([zone_props[1], zone_props[2], zone_props[3], zone_props[4]], [5, 3, 4, 6], "five props in the entrance, three at the coolant, four at the consoles, six around the core")

	# ---- the zones' mood and contents ----
	var kinds := {"lockers": 0, "chairs": 0, "tanks": 0, "pump": 0, "consoles": 0, "camera": 0, "button": 0, "ai_parts": 0}
	for row in all_rows:
		var key2 := str(row[1])
		if key2.begins_with("closet_"):
			kinds["lockers"] += 1
		elif key2.begins_with("chair_"):
			kinds["chairs"] += 1
		elif key2.contains("canister"):
			kinds["tanks"] += 1
		elif key2.contains("pump"):
			kinds["pump"] += 1
		elif key2.begins_with("computer_") or key2.begins_with("modular_computer"):
			kinds["consoles"] += 1
		elif key2.begins_with("camera_"):
			kinds["camera"] += 1
		elif key2.begins_with("button_"):
			kinds["button"] += 1
		elif ["brain_processor_organic", "circuitboard_aicore", "ai_module_law_core", "aicard"].has(key2):
			kinds["ai_parts"] += 1
	assert_eq(kinds, {"lockers": 3, "chairs": 2, "tanks": 2, "pump": 1, "consoles": 4, "camera": 1, "button": 1, "ai_parts": 13}, "lockers and chairs at the entrance, tanks and a pump, consoles, a camera, a button, AI core parts")
	var ring_parts := 0
	var core_at: Vector2 = SPAWN + room.CORE_OFFSET
	for row in floor_rows:
		var d: float = (SPAWN + (row[2] as Vector2)).distance_to(core_at)
		if str(row[0]).begins_with("Core") and d >= 60.0 and d <= 200.0:
			ring_parts += 1
	assert_eq(ring_parts, 6, "six AI core parts stand around the core, 60 to 200 px from it")
	var tint_cold: Color = PropsData.TINTS["cold"]
	var tint_turq: Color = PropsData.TINTS["turq"]
	var tint_red: Color = PropsData.TINTS["red"]
	assert_true(tint_cold.b > tint_cold.r and tint_turq.g > tint_turq.r and tint_red.r > tint_red.b and tint_red.r > tint_red.g, "the tints are blue-grey, turquoise and red")
	var zone_tint_ok := true
	for row in all_rows:
		var id := str(row[0])
		if (id.begins_with("Z1") and row[4] != "cold" and not id.begins_with("Z1Lamp")) or (id.begins_with("Z2") and row[4] != "turq") or (id.begins_with("Core") and row[4] != "red") or (id.begins_with("Vault") and row[4] != "red"):
			zone_tint_ok = false
	assert_true(zone_tint_ok, "the entrance props are cold, the coolant ones turquoise, the core and vault ones red")
	var lamp_row: Array = []
	for row in wall_rows:
		if row[0] == "Z1Lamp":
			lamp_row = row
	assert_eq([lamp_row.size() > 0, lamp_row[4] if lamp_row.size() > 4 else "", PropsData.GLOWS[0][0], PropsData.GLOWS[0][4]], [true, "red", "Z1Lamp", "flicker"], "the entrance has one red emergency lamp, flickering")
	_check_props_sources()
	room.queue_free()
	await process_frame


func _check_props_sources() -> void:
	var data_src: String = FileAccess.get_file_as_string(PROPS_SCRIPTS[0])
	var data_first_func: int = data_src.find("\nstatic func ")
	var on_top: Array = []
	for const_name in ["const SPRITES", "const TINTS", "const FLOOR_PROPS", "const WALL_PROPS", "const VAULT_PROPS", "const GLOWS", "const STEAM", "const FLOOR_LINES", "const AMBIENT_STOPS", "const VIGNETTE_STRENGTH", "const VAULT_MIN_X"]:
		var at: int = data_src.find(const_name)
		on_top.append(at >= 0 and at < data_first_func)
	assert_eq(on_top, [true, true, true, true, true, true, true, true, true, true, true], "every number and row of the decor is a constant at the top of the data file")
	var refs_ok := true
	var assets_ok := true
	var words_ok := true
	var class_ok := true
	for path in PROPS_SCRIPTS:
		var src: String = FileAccess.get_file_as_string(path)
		for word in OTHER_ROOM_WORDS:
			if src.contains(word):
				words_ok = false
		for line in src.split("\n"):
			if line.begins_with("class_name "):
				class_ok = false
			var at2: int = line.find("res://")
			while at2 >= 0:
				var stop: int = line.find("\"", at2)
				var ref: String = line.substr(at2, stop - at2) if stop >= 0 else line.substr(at2)
				if ref.begins_with("res://assets/"):
					var file_name: String = ref.get_file().get_basename()
					if not ref.begins_with(LAB_SPRITE_DIR) or not PropsData.SPRITES.has(file_name):
						assets_ok = false
				elif not ref.begins_with("res://scripts/levels/rooms/communications/"):
					refs_ok = false
				at2 = line.find("res://", at2 + 1) if stop < 0 else line.find("res://", stop)
	assert_true(refs_ok, "the D2 scripts load only this module's own scripts")
	assert_true(assets_ok, "the D2 scripts load only sprites of the shared lab folder that the table lists")
	assert_true(words_ok, "the D2 scripts name no other room")
	assert_true(class_ok, "the D2 scripts declare no global class")
	var room_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/communications.gd")
	assert_true(room_src.contains("props_decor_communications.gd") and room_src.contains("ambient_communications.gd"), "the room loads its own props and ambient scripts")


func _test_decor_light() -> void:
	var room: Node2D = ROOM_SCENE.instantiate()
	room.standalone = true
	root.add_child(room)
	await process_frame
	var props: Node2D = room.get_node_or_null("Props")
	var ambient: CanvasLayer = room.get_node_or_null("Ambient")
	if props == null or ambient == null:
		assert_true(false, "the props and the ambient layer exist")
		room.queue_free()
		return
	var core_at: Vector2 = SPAWN + room.CORE_OFFSET
	# Layers.
	assert_true(PropsData.Z_LINE == -4 and PropsData.Z_LINE < PropsData.Z_PROP and PropsData.Z_PROP < PropsData.Z_GLOW and PropsData.Z_GLOW < 0, "lines, props and glows are layered above the floor decor and below the player")
	# Glows.
	var glows: Array = []
	var steam: Array = []
	var lines: Dictionary = {}
	for child in props.get_children():
		var child_name := str(child.name)
		if child_name.begins_with("Glow_"):
			glows.append(child)
		elif child is CPUParticles2D:
			steam.append(child)
		elif child_name.begins_with("Line_") or child_name == "Pipes" or child_name == "Pipes_Body" or child_name == "CoreRings" or child_name.begins_with("GateLight"):
			lines[child_name] = child
	assert_eq([glows.size(), steam.size()], [PropsData.GLOWS.size(), PropsData.STEAM.size()], "one glow per glow row and one steam emitter per steam row")
	var glow_ok := true
	var colour_ok := true
	for row in PropsData.GLOWS:
		var node: Sprite2D = props.get_node_or_null("Glow_" + str(row[0]))
		if node == null:
			glow_ok = false
			continue
		if not _near_floor(node.position) or node.position != SPAWN + (row[1] as Vector2) or node.texture == null or not (node.material is CanvasItemMaterial) or (node.material as CanvasItemMaterial).blend_mode != CanvasItemMaterial.BLEND_MODE_ADD:
			glow_ok = false
		var c: Color = PropsData.LIGHT_COLORS[str(row[3])]
		var id := str(row[0])
		if (id.begins_with("Z2") and not (c.g > c.r and c.b > c.r)) or ((id.begins_with("Core") or id.begins_with("Vault") or id == "Z3Lamp" or id == "Z1Lamp") and not (c.r > c.g and c.r > c.b)):
			colour_ok = false
	assert_true(glow_ok, "every glow is additive, on the floor and where the data puts it")
	assert_true(colour_ok, "the coolant glows are turquoise and the lamp, core and vault glows are red")
	# Glow rhythm.
	var core_script: GDScript = room.CORE_SCRIPT
	var level_a: float = PropsData.glow_level("beat", 0.0, core_script.pulse_at(0.0))
	var level_gap: float = PropsData.glow_level("beat", 0.2, core_script.pulse_at(0.2))
	var level_b: float = PropsData.glow_level("beat", core_script.SECOND_BEAT_AT, core_script.pulse_at(core_script.SECOND_BEAT_AT))
	var level_rest: float = PropsData.glow_level("beat", 1.2, core_script.pulse_at(1.2))
	assert_true(level_a > level_gap and level_b > level_gap and level_b > level_rest and level_rest < 0.5, "a beat glow flashes twice close together, then rests")
	var modes_ok := true
	for mode in ["static", "slow", "flicker", "beat"]:
		for k in 40:
			var v: float = PropsData.glow_level(mode, float(k) * 0.37, core_script.pulse_at(float(k) * 0.37))
			if v < 0.0 or v > 1.0:
				modes_ok = false
	assert_true(modes_ok, "every glow mode stays between 0 and 1")
	props.step(0.0)
	var before: float = (props.get_node("Glow_Core") as Sprite2D).modulate.a
	props.step(0.1)
	var after: float = (props.get_node("Glow_Core") as Sprite2D).modulate.a
	assert_true(before > 0.0 and after != before, "the core's glow moves with the beat")
	# Steam.
	var steam_ok := true
	for node in steam:
		var emitter: CPUParticles2D = node
		if not emitter.emitting or emitter.amount != PropsData.STEAM_AMOUNT or not _near_floor(emitter.position) or emitter.local_coords:
			steam_ok = false
	assert_true(steam_ok, "the steam emitters run, on the floor, in world space")
	# Lines.
	var line_nodes_ok := true
	var line_points_ok := true
	for row in PropsData.FLOOR_LINES:
		var core_line: Node2D = lines.get("Line_" + str(row[0]))
		var body_line: Node2D = lines.get("Line_" + str(row[0]) + "_Body")
		if core_line == null or body_line == null:
			line_nodes_ok = false
			continue
		for p in (core_line.lines[0][0] as PackedVector2Array):
			if not _near_floor(p):
				line_points_ok = false
	assert_true(line_nodes_ok, "every floor line has its dark body and its lit core")
	assert_true(line_points_ok, "every floor line runs on the floor")
	# Pipes along the walls of the coolant zone.
	var pipes: Node2D = lines.get("Pipes")
	var pipe_rows: Array = pipes.lines if pipes != null else []
	var pipes_ok := pipe_rows.size() >= 2
	for row in pipe_rows:
		var pts: PackedVector2Array = row[0]
		var mid_x: float = (pts[0].x + pts[1].x) * 0.5 - SPAWN.x
		if mid_x < PropsData.PIPE_RANGE.x or mid_x > PropsData.PIPE_RANGE.y:
			pipes_ok = false
		for p in pts:
			if _wall_distance(p) > DecorData.WALL_THICKNESS:
				pipes_ok = false
	assert_true(pipes_ok, "pipes run along the walls of the coolant zone, inside the wall band")
	# Ring floor.
	var rings: Node2D = lines.get("CoreRings")
	var ring_rows: Array = rings.lines if rings != null else []
	assert_eq(ring_rows.size(), PropsData.RING_RADII.size() + PropsData.RING_TICKS, "the ring floor is two circles and its ticks")
	var ring_ok := true
	var ring_max := 0.0
	for i in PropsData.RING_RADII.size():
		for p in (ring_rows[i][0] as PackedVector2Array):
			ring_max = maxf(ring_max, p.distance_to(core_at))
			if absf(p.distance_to(core_at) - float(PropsData.RING_RADII[i])) > 0.01 or not _in_floor(p):
				ring_ok = false
	assert_true(ring_ok, "the rings are true circles around the core, on the floor")
	assert_true(core_at.x - ring_max > room.gate3_rect().end.x, "the rings stay clear of the third bar")
	# Gate lights.
	var gate_ok := true
	var gate_count := true
	for i in 3:
		var light: Node2D = lines.get("GateLight%d" % (i + 1))
		var bar: Rect2 = [room.gate_rect(), room.gate2_rect(), room.gate3_rect()][i]
		if light == null:
			gate_ok = false
			continue
		var sharp := 0
		var sides := {}
		for row in light.lines:
			var pts: PackedVector2Array = row[0]
			for p in pts:
				if not _near_floor(p) or bar.has_point(p) or p.y < bar.position.y or p.y > bar.end.y:
					gate_ok = false
			if is_equal_approx(float(row[2]), PropsData.GATE_LIGHT_WIDTH):
				sharp += 1
				sides[signf(pts[0].x - bar.get_center().x)] = true
				if not is_equal_approx(pts[0].x, pts[1].x) or absf(pts[0].x - bar.get_center().x) < bar.size.x * 0.5 + PropsData.GATE_LIGHT_GAP - 0.01:
					gate_ok = false
		if sharp < 2 or sides.size() != 2:
			gate_count = false
	assert_true(gate_ok, "each bar has a light line beside it, on the floor, never on the bar")
	assert_true(gate_count, "each bar is lit on both sides")
	var gate_nodes_ok := true
	for gate_name in PropsData.GATE_NODE_NAMES:
		if room.get_node_or_null(str(gate_name)) == null:
			gate_nodes_ok = false
	assert_true(gate_nodes_ok, "the gate node names in the data are the room's")
	var first_light: Node2D = lines.get("GateLight1")
	var second_light: Node2D = lines.get("GateLight2")
	props.step(2.0)
	var lit_before: float = first_light.modulate.a
	room.get_node("Gate").open()
	props.step(2.0)
	assert_true(lit_before > PropsData.GATE_LIGHT_OPEN_LEVEL + 0.1 and first_light.modulate.a <= PropsData.GATE_LIGHT_OPEN_LEVEL + 0.001 and second_light.modulate.a > PropsData.GATE_LIGHT_OPEN_LEVEL + 0.1, "an open gate's light line dims; the others stay lit")
	assert_eq([room.gate_rect().size, room.get_node("Gate").collision_layer], [room.GATE_SIZE, 0], "the bar's size is unchanged and the open gate has no collision")

	# ---- the ambient layer ----
	var wash: ColorRect = ambient.wash
	var vignette: ColorRect = ambient.vignette
	assert_true(wash != null and vignette != null, "the ambient layer has a wash and a vignette rectangle")
	if wash == null or vignette == null:
		room.queue_free()
		return
	assert_eq([wash.mouse_filter, vignette.mouse_filter], [Control.MOUSE_FILTER_IGNORE, Control.MOUSE_FILTER_IGNORE], "neither rectangle takes the mouse")
	var shader_material: ShaderMaterial = vignette.material as ShaderMaterial
	assert_true(shader_material != null and shader_material.shader != null and shader_material.shader.code.contains("smoothstep") and shader_material.shader.code.contains("shader_type canvas_item"), "the vignette is a small canvas shader made in code")
	assert_eq([shader_material.get_shader_parameter("strength"), shader_material.get_shader_parameter("inner"), shader_material.get_shader_parameter("outer")], [PropsData.VIGNETTE_STRENGTH, PropsData.VIGNETTE_INNER, PropsData.VIGNETTE_OUTER], "the vignette uses the data's strength and radii")
	assert_true(PropsData.VIGNETTE_INNER < PropsData.VIGNETTE_OUTER and PropsData.VIGNETTE_STRENGTH > 0.0 and PropsData.VIGNETTE_STRENGTH < 1.0, "the vignette darkens the edge and leaves the middle clear")
	var wash_material: CanvasItemMaterial = wash.material as CanvasItemMaterial
	assert_true(wash_material != null and wash_material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "the wash adds light (one additive rectangle)")
	# Its rhythm is the core's: two close beats, then a pause; and very soft.
	var a0: float = ambient.alpha_at(0.0)
	var a_gap: float = ambient.alpha_at(0.2)
	var a_second: float = ambient.alpha_at(core_script.SECOND_BEAT_AT)
	var a_rest: float = ambient.alpha_at(1.2)
	assert_true(a0 > a_gap and a_second > a_gap and a_second > a_rest, "the wash swells twice close together, then rests")
	assert_true(is_equal_approx(ambient.alpha_at(0.0), ambient.alpha_at(core_script.CYCLE_TIME)) and is_equal_approx(ambient.alpha_at(0.3), ambient.alpha_at(0.3 + core_script.CYCLE_TIME)), "the wash repeats with the core's cycle")
	var soft := true
	for k in 100:
		var a: float = ambient.alpha_at(float(k) * 0.05)
		if a < PropsData.AMBIENT_BASE_ALPHA - 0.0001 or a > 0.1:
			soft = false
	assert_true(soft, "the wash never goes above a tenth of full strength")
	# Its colour follows the player: blue-grey at the entrance, red at the core.
	var cold: Color = ambient.colour_at(0.0)
	var hot: Color = ambient.colour_at(1.0)
	var mid: Color = ambient.colour_at(0.4)
	assert_true(cold.b > cold.r and hot.r > hot.b and hot.r > hot.g and mid.g > mid.r, "the wash goes blue-grey, turquoise, red toward the core")
	var walker := Node2D.new()
	walker.add_to_group("player")
	root.add_child(walker)
	walker.global_position = core_at
	ambient.step(5.0)
	var at_core: Array = [ambient.progress_now(), wash.color.r > wash.color.b]
	walker.global_position = SPAWN
	ambient.step(5.0)
	var at_spawn: Array = [ambient.progress_now(), wash.color.b > wash.color.r]
	walker.queue_free()
	assert_eq([at_core, at_spawn], [[1.0, true], [0.0, true]], "the wash colour follows the player from the spawn (blue-grey) to the core (red)")
	room.queue_free()
	await process_frame

	# Below the HUD, in the real play scene.
	var play: Node2D = await _new_play()
	var play_ambient: CanvasLayer = play.room.get_node_or_null("Ambient")
	var hud: CanvasLayer = play.get_node_or_null("HUD")
	assert_true(play_ambient != null and hud != null and play_ambient.layer <= hud.layer and play.room.get_index() < hud.get_index(), "in the play scene the ambient layer is not above the HUD")
	await _free_play(play)


## ---- The core's death: the dead core and the heartbeat lights going out ---
## Touching the armed core shuts it down: the core becomes a dark, still
## casing (no circle), and the ambient wash and every "beat" light calm down
## and fade out; the other lamps stay lit. Nine checks, always.
func _test_core_shutdown_light() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var core: Node2D = room.get_node_or_null("Core")
	var props: Node2D = room.get_node_or_null("Props")
	var ambient: CanvasLayer = room.get_node_or_null("Ambient")
	assert_true(core != null and props != null and ambient != null, "the room has its core, its props and its ambient light")
	if core == null or props == null or ambient == null:
		await _free_play(play)
		return
	var calm_time: float = PropsData.SHUTDOWN_CALM_TIME
	var fade_time: float = PropsData.SHUTDOWN_FADE_TIME
	# The curves: untouched before the shutdown, calm first, then dark.
	assert_eq([PropsData.shutdown_calm(-1.0), PropsData.shutdown_fade(-1.0), PropsData.shutdown_calm(0.0), PropsData.shutdown_fade(0.0)], [1.0, 1.0, 1.0, 1.0], "before the shutdown the beat and the light are whole")
	assert_eq([PropsData.shutdown_calm(calm_time), PropsData.shutdown_fade(calm_time), PropsData.shutdown_fade(calm_time + fade_time)], [0.0, 1.0, 0.0], "the beat is calm after CALM_TIME, the light is out after CALM_TIME + FADE_TIME")
	var wash_ok: bool = ambient.alpha_at(0.0, -1.0) == ambient.alpha_at(0.0)
	wash_ok = wash_ok and ambient.alpha_at(0.0, calm_time) == ambient.alpha_at(0.8, calm_time)
	wash_ok = wash_ok and ambient.alpha_at(0.0, calm_time) > 0.0 and ambient.alpha_at(0.0, calm_time + fade_time) == 0.0
	assert_true(wash_ok, "the wash is unchanged while alive, steady once calm (no beat), and zero once faded")
	assert_eq([ambient.is_powered_down(), props.is_powered_down(), core.shut_down], [false, false, false], "before the touch nothing is powered down")
	# Touch the armed core.
	core.arm()
	play.player.global_position = core.global_position
	await physics_frame
	await physics_frame
	assert_eq([core.shut_down, ambient.is_powered_down(), props.is_powered_down()], [true, true, true], "touching the core powers the ambient light and the props down (core_shutdown)")
	# The dead core: dark, no circle; the red afterglow runs out.
	var dark_before: bool = core.is_dark()
	core._process(core.SHUTDOWN_TIME + 0.1)
	assert_eq([dark_before, core.is_dark()], [false, true], "the core keeps a short red afterglow, then it is dark")
	# Let the lights calm and fade out.
	props.step(calm_time + fade_time + 0.1)
	ambient.step(calm_time + fade_time + 0.1)
	var off_ok: bool = ambient.wash.color.a == 0.0
	for row in PropsData.GLOWS:
		var glow: Sprite2D = props.get_node_or_null("Glow_" + str(row[0]))
		if glow == null:
			off_ok = false
		elif str(row[4]) == "beat":
			off_ok = off_ok and glow.modulate.a == 0.0
		else:
			off_ok = off_ok and glow.modulate.a > 0.0
	var ring_floor: Node2D = props.get_node_or_null("CoreRings")
	var core_cable: Node2D = props.get_node_or_null("Line_CoreCable_CoreBrain")
	var coolant_line: Node2D = props.get_node_or_null("Line_CoolantMain")
	if ring_floor == null or core_cable == null or coolant_line == null:
		off_ok = false
	else:
		off_ok = off_ok and ring_floor.modulate.a == 0.0 and core_cable.modulate.a == 0.0 and coolant_line.modulate.a > 0.0
	assert_true(off_ok, "the wash and every beat light are out; the other lamps and lines stay on")
	# The dead outline and the source: no grey disc is left.
	var outline: PackedVector2Array = core.dead_outline(core.RADIUS)
	var outline_ok: bool = outline.size() == core.DEAD_SIDES
	for p in outline:
		outline_ok = outline_ok and absf(p.length() - core.RADIUS) < 0.01
	var core_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/core_communications.gd")
	assert_true(outline_ok and not core_src.contains("OFF_COLOR"), "the dead core is an eight-sided casing and the old grey disc colour is gone")
	await _free_play(play)


## ---- Patch 2: task states, looks and minimap dots ------------------------
const TASK_STATE_SCRIPT_PATH := "res://scripts/levels/rooms/communications/state_communications.gd"
const TASK_LOOK_SCRIPT_PATH := "res://scripts/levels/rooms/communications/look_communications.gd"
const TASK_WIRING_SCRIPT_PATH := "res://scripts/levels/rooms/communications/wiring_communications.gd"


## The minimap's dot state of every node it was given: 0 grey, 1 amber, 2 green.
func _dot_states(map: Control) -> Array:
	var out: Array = []
	for tower in map.towers.slice(0, 3):
		out.append(map.tower_state(tower))
	return out


## The gate panel, the coolant panel and the core console each show three
## states (locked: dim with a steady red light, ready: blinking amber, solved:
## steady green) in the order of the room, are drawn in code, and give the
## minimap a dot each; the chip is a dot only once revealed; the logs draw
## their own datapad. Fifteen checks, always.
func _test_task_looks() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var hud: CanvasLayer = play.get_node_or_null("HUD")
	var panel: Node2D = room.get_node_or_null("Panel")
	var coolant: Node2D = room.get_node_or_null("CoolantPanel")
	var console: Node2D = room.get_node_or_null("CoreConsole")
	var chip: Node2D = room.get_node_or_null("CoolantChip")
	var crew_log: Node2D = room.get_node_or_null("CrewLog1")
	var all_there: bool = panel != null and coolant != null and console != null and chip != null and crew_log != null and hud != null
	assert_true(all_there, "the room has its three task objects, the chip, a log and a HUD")
	if not all_there:
		await _free_play(play)
		return
	var state_script: GDScript = load(TASK_STATE_SCRIPT_PATH)
	var look_script: GDScript = load(TASK_LOOK_SCRIPT_PATH)
	var map: Control = hud.minimap
	var tasks: Array = [panel, coolant, console]
	var kinds: Array = []
	var lights: Array = []
	var sprites := 0
	for task in tasks:
		kinds.append(task.get_node("Look").kind)
		lights.append(task.get_node_or_null("Light") != null)
		sprites += task.find_children("*", "Sprite2D", true, false).size()
	assert_eq([kinds, lights, sprites], [["gate", "coolant", "console"], [true, true, true], 0], "each task object draws its own look (ring lock, pipe and valve, terminal), has a status light and holds no sprite")
	var red: Color = state_script.LIGHT_OFF_COLOR
	var green: Color = state_script.LIGHT_ON_COLOR
	for task in tasks:
		task.refresh()
	var trace: Array = [_dot_states(map)]
	assert_eq([[panel.get_state(), coolant.get_state(), console.get_state()], [panel._light.color, coolant._light.color, console._light.color]], [[0, 0, 0], [red, red, red]], "at the start all three are locked: a steady red light")
	# The gate panel is ready once the player carries the card; the light blinks.
	player.inventory[panel.REQUIRED_ITEM] = 1
	panel.blink_time = 0.0
	panel.refresh()
	var on_color: Color = panel._light.color
	var on_lit: bool = panel.get_node("Look").is_lit()
	panel.blink_time = 0.6
	panel.refresh()
	var off_color: Color = panel._light.color
	var off_lit: bool = panel.get_node("Look").is_lit()
	trace.append(_dot_states(map))
	assert_eq([panel.get_state(), on_color, off_color, on_lit, off_lit], [1, state_script.LIGHT_READY_COLOR, state_script.LIGHT_BLINK_OFF_COLOR, true, false], "with the card the gate panel is ready: the light and the glow blink amber")
	# Solved: steady green; the coolant panel waits for the chip as well.
	panel.is_solved = true
	panel.refresh()
	coolant.refresh()
	var coolant_without_chip: int = coolant.get_state()
	player.inventory[coolant.REQUIRED_ITEM] = 1
	trace.append(_dot_states(map))
	assert_eq([panel.get_state(), panel._light.color, coolant_without_chip, coolant.get_state()], [2, green, 0, 1], "a solved panel is a steady green; the coolant panel stays locked until it has the chip, then it is ready")
	coolant.is_solved = true
	var console_before: int = console.get_state()
	trace.append(_dot_states(map))
	console.is_solved = true
	for task in tasks:
		task.refresh()
	trace.append(_dot_states(map))
	assert_eq([console_before, [panel.get_state(), coolant.get_state(), console.get_state()], [panel._light.color, coolant._light.color, console._light.color]], [1, [2, 2, 2], [green, green, green]], "both panels solved make the console ready; all three solved: three steady greens")
	var names: Array = []
	for tower in map.towers:
		names.append(str(tower.name))
	assert_eq([names.slice(0, 3), map.hidden_objects.size(), chip.is_revealed], [["Panel", "CoolantPanel", "CoreConsole"], 1, false], "the minimap gets the three tasks first, in the room's order, and the chip only as a hidden object (no dot until it is revealed)")
	assert_eq(trace, [[0, 0, 0], [1, 0, 0], [2, 1, 0], [2, 2, 1], [2, 2, 2]], "the dots follow the order: grey, amber for its turn, green when done")
	assert_eq([panel.is_active, panel.power_restored, console.is_active, console.power_restored], [true, false, true, false], "done = is_active, not power_restored")
	# The chip: revealed, then picked up: it leaves the minimap's list.
	var hidden_before: int = map.hidden_objects.size()
	chip.reveal()
	chip.interact()
	assert_eq([hidden_before, map.hidden_objects.size(), map.hidden_objects.has(chip)], [1, 0, false], "a picked-up chip is taken out of the minimap's hidden list")
	# Every look in every state.
	var held := 0
	for task in tasks:
		task.set_process(false)
		var each: Node2D = task.get_node("Look")
		for st in 3:
			each.show_state(st, Color(1.0, 0.75, 0.25, 1.0))
			await process_frame
			if each.state == st:
				held += 1
		task.set_process(true)
	assert_eq(held, 9, "each of the three looks is drawn in each of the three states")
	var inside := true
	for rect in look_script.footprint_rects():
		if not look_script.BOUNDS.encloses(rect):
			inside = false
	assert_true(inside, "every shape of every look stays inside its 42 x 42 px footprint")
	# The crew log draws its own datapad and redraws when it is read.
	var log_sprites: int = crew_log.find_children("*", "Sprite2D", true, false).size()
	var read_before: bool = crew_log.was_read
	var redraws_before: int = crew_log.redraw_count
	var opened_log: bool = crew_log.open_log()
	var redraws_after: int = crew_log.redraw_count
	if crew_log.popup != null:
		crew_log.popup.close()
	var bright: Color = crew_log.pad_line_color(false)
	var dim: Color = crew_log.pad_line_color(true)
	assert_eq([log_sprites, read_before, opened_log, crew_log.was_read, redraws_after - redraws_before, dim.g < bright.g], [0, false, true, true, 1, true], "a crew log is a drawn datapad, with no sprite; the first reading redraws it once and the text lines are dimmer once read")
	# Source: no picture, no label in the look; no sprite code or sprite in the scenes; the shared files know nothing of it.
	var look_src: String = FileAccess.get_file_as_string(TASK_LOOK_SCRIPT_PATH)
	var bad := 0
	for scene_name in ["panel", "coolant", "core_console", "log"]:
		var scene_text: String = FileAccess.get_file_as_string("res://scenes/levels/rooms/communications/%s_communications.tscn" % scene_name)
		var script_text: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/%s_communications.gd" % scene_name)
		if scene_text.contains("Sprite2D") or scene_text.contains("res://assets/") or script_text.contains("SPRITE_SCALE") or script_text.contains("res://assets/"):
			bad += 1
	var leaks := 0
	for shared_path in ["res://scripts/ui/minimap.gd", "res://scripts/ui/hud.gd", "res://scenes/ui/hud.tscn"]:
		var shared_text: String = FileAccess.get_file_as_string(shared_path)
		for new_name in ["look_communications", "state_communications", "wiring_communications"]:
			if shared_text.contains(new_name):
				leaks += 1
	assert_eq([look_src.contains("res://assets/"), look_src.contains("Label.new()"), bad, leaks], [false, false, 0, 0], "no picture or label in the look, no sprite left in the four scenes, nothing in the shared minimap and HUD files")
	# A room without those objects gives the minimap no dots.
	var empty_root := Node2D.new()
	root.add_child(empty_root)
	var lone: Node = (load(TASK_WIRING_SCRIPT_PATH) as GDScript).new()
	lone._root = empty_root
	assert_eq([lone.task_dot_nodes().size(), lone.hidden_dot_nodes().size(), lone.TASK_DOT_NAMES], [0, 0, ["Panel", "CoolantPanel", "CoreConsole"]], "with none of the objects in the room the dot lists stay empty")
	lone.free()
	empty_root.queue_free()
	await _free_play(play)


## At the core's shutdown the red AI parts (brains, boards, law modules,
## cards) turn dark with the lights; the other props are not touched.
## Three checks, always.
func _test_ai_parts_dark() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var props: Node2D = room.get_node_or_null("Props")
	var brain: Sprite2D = null
	var board: Sprite2D = null
	var vault_brain: Sprite2D = null
	var locker: Sprite2D = null
	if props != null:
		brain = props.get_node_or_null("CoreBrain")
		board = props.get_node_or_null("CoreBoard")
		vault_brain = props.get_node_or_null("VaultBrain")
		locker = props.get_node_or_null("Z1Locker1")
	var all_there: bool = brain != null and board != null and vault_brain != null and locker != null
	assert_true(all_there, "the props hold the core's brain and board, the vault brain and an entrance locker")
	if not all_there:
		await _free_play(play)
		return
	var red: Color = PropsData.TINTS["red"]
	var cold: Color = PropsData.TINTS["cold"]
	var dark: Color = PropsData.SHUTDOWN_DARK_TINT
	assert_eq([brain.modulate, board.modulate, vault_brain.modulate, locker.modulate], [red, red, red, cold], "while the core lives its AI parts are red and the locker is cold")
	props.power_down()
	props.step(PropsData.SHUTDOWN_CALM_TIME + PropsData.SHUTDOWN_FADE_TIME + 0.1)
	var dark_ok: bool = brain.modulate.is_equal_approx(dark) and board.modulate.is_equal_approx(dark) and vault_brain.modulate.is_equal_approx(dark)
	assert_true(dark_ok and locker.modulate == cold, "after the shutdown the brains and boards are dark, the locker is as it was")
	await _free_play(play)


## ---- Patch 3: the gates are dark metal doors with a state lamp ------------
## Each gate is a dark door (drawn in code, no red bar, no sprite) that the AI
## has shut; its lamp follows the task that opens it (gate panel, coolant
## panel, core console) in the same three states; the collision goes off at
## once when it opens and the two halves of the door draw back into the walls.
## Eleven checks, always.
func _test_gate_doors() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var gates: Array = [room.get_node_or_null("Gate"), room.get_node_or_null("Gate2"), room.get_node_or_null("Gate3")]
	var panel: Node2D = room.get_node_or_null("Panel")
	var coolant: Node2D = room.get_node_or_null("CoolantPanel")
	var console: Node2D = room.get_node_or_null("CoreConsole")
	var all_there: bool = not _any_null(gates) and panel != null and coolant != null and console != null
	assert_true(all_there, "the room has its three gates and the three task objects")
	if not all_there:
		await _free_play(play)
		return
	var state_script: GDScript = load(TASK_STATE_SCRIPT_PATH)
	var gate: StaticBody2D = gates[0]
	var gate2: StaticBody2D = gates[1]
	var gate3: StaticBody2D = gates[2]
	var red: Color = state_script.LIGHT_OFF_COLOR
	assert_eq([gate.task == panel, gate2.task == coolant, gate3.task == console], [true, true, true], "each gate asks the task that opens it: the gate panel, the coolant panel, the core console")
	var starts: Array = []
	var lamps_red := true
	var layers: Array = []
	var progress: Array = []
	for each in gates:
		starts.append(each.get_state())
		if each.lamp_color() != red:
			lamps_red = false
		layers.append(each.collision_layer)
		progress.append(each.open_progress)
	assert_eq([starts, lamps_red, layers, progress], [[0, 0, 0], true, [1, 1, 1], [0.0, 0.0, 0.0]], "at the start all three doors are shut: locked, a steady red lamp, collision on, nothing drawn back")
	var drawn: Array = []
	await process_frame
	await process_frame
	drawn.append(gate.drawn_state)
	# Ready: the player carries the card, the lamp blinks.
	player.inventory[panel.REQUIRED_ITEM] = 1
	gate.blink_time = 0.0
	var lamp_on: Color = gate.lamp_color()
	gate.blink_time = 0.6
	var lamp_off: Color = gate.lamp_color()
	assert_eq([gate.get_state(), gate2.get_state(), gate3.get_state(), lamp_on, lamp_off], [1, 0, 0, state_script.LIGHT_READY_COLOR, state_script.LIGHT_BLINK_OFF_COLOR], "with the card the first door's lamp blinks amber; the other two stay locked")
	await process_frame
	await process_frame
	drawn.append(gate.drawn_state)
	# Solved: the gate opens at once, the picture follows.
	panel.is_solved = true
	panel.solved.emit()
	var progress_at_open: float = gate.open_progress
	await process_frame
	await process_frame
	drawn.append(gate.drawn_state)
	assert_eq([gate.is_open, gate.collision_layer, progress_at_open, gate.get_state()], [true, 0, 0.0, 2], "solving the panel opens the first door at once: collision off, solved, the drawing starts from shut")
	assert_eq(drawn, [0, 1, 2], "the door is drawn in each of the three states")
	# The two halves draw back towards the two ends of the hall.
	var geometry_ok := true
	var sums: Array = []
	var half_h: float = gate2.size.y * 0.5
	for p in [0.0, 0.5, 1.0]:
		gate2.open_progress = p
		var leaves: Array = gate2.leaf_rects()
		sums.append((leaves[0] as Rect2).size.y + (leaves[1] as Rect2).size.y)
		if not (is_equal_approx((leaves[0] as Rect2).position.y, -half_h) and is_equal_approx((leaves[1] as Rect2).end.y, half_h)):
			geometry_ok = false
	gate2.open_progress = 0.0
	assert_true(geometry_ok and is_equal_approx(sums[0], gate2.size.y) and is_equal_approx(sums[1], gate2.size.y * 0.5) and is_equal_approx(sums[2], 0.0), "the halves keep their outer ends in the walls and are gone when the door has drawn back")
	var shape_sizes: Array = []
	var polygons := 0
	for each in gates:
		var shapes: Array = each.find_children("*", "CollisionShape2D", true, false)
		shape_sizes.append(((shapes[0] as CollisionShape2D).shape as RectangleShape2D).size if shapes.size() == 1 else Vector2.ZERO)
		polygons += each.find_children("*", "Polygon2D", true, false).size()
	assert_eq([shape_sizes, polygons], [[room.GATE_SIZE, room.GATE2_SIZE, room.GATE3_SIZE], 0], "each door keeps its size and its one collision shape and holds no polygon")
	assert_true(gate.DOOR_COLOR.v < 0.2 and gate.HOUSING_SIZE.x <= gate.size.x and gate.LENS_SIZE < gate.HOUSING_SIZE.x and gate.GROOVE_STEP > 0.0, "the door is dark and its lamp fits in its width")
	# The other two doors follow their tasks.
	player.inventory[coolant.REQUIRED_ITEM] = 1
	var second_ready: int = gate2.get_state()
	coolant.is_solved = true
	var third_ready: int = gate3.get_state()
	console.is_solved = true
	assert_eq([second_ready, third_ready, gate3.get_state()], [1, 1, 2], "the second door is ready with the chip, the third once both panels are solved, solved with the console")
	var gate_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/communications/gate_communications.gd")
	assert_eq([gate_src.contains("Polygon2D"), gate_src.contains("BAR_COLOR"), gate_src.contains("res://assets"), gate_src.contains("tween_property(self, \"open_progress\""), gate_src.contains("\"hydraulic\"")], [false, false, false, true, true], "no red bar and no picture; the door is drawn back by a tween and still opens with the hydraulic sound")
	await _free_play(play)

## ---- Patch 6: the coolant popup's look and the AI's clock --------------------
## One title bar with the stage number, a status line, a hint line, fonts of 12
## or more, a frame within 80% of the viewport, everything inside the content
## area; the AI's clock runs only while the popup is open and starts over with
## the grace each time it opens. Eight checks, always.
func _test_pipes_popup_ui() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var coolant: Node2D = room.get_node_or_null("CoolantPanel")
	var all_there: bool = coolant != null
	assert_true(all_there, "the room has its coolant panel")
	if not all_there:
		await _free_play(play)
		return
	player.inventory[coolant.REQUIRED_ITEM] = 1
	coolant.interact()
	var popup: CanvasLayer = coolant.popup
	var grid: Control = coolant.pipes
	var status_label: Label = grid.get_node("StatusLabel")
	var hint_label: Label = grid.get_node("HintLabel")
	assert_eq([coolant.POPUP_TITLE.contains("۲/۳"), popup.current_title, status_label.text != "", hint_label.text], [true, coolant.POPUP_TITLE, true, grid.HINT_TEXT], "the title bar carries the stage number (2/3), with a status line and one hint line under it")
	var small_fonts := 0
	for label in popup.find_children("*", "Label", true, false):
		if (label as Label).get_theme_font_size("font_size") < 12:
			small_fonts += 1
	assert_eq(small_fonts, 0, "no label of the popup or the pipe grid has a font smaller than 12")
	var view := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 640)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 360)))
	assert_true(popup.FRAME_SIZE.x <= view.x * 0.8 and popup.FRAME_SIZE.y <= view.y * 0.8, "the popup frame is at most 80% of the viewport")
	var content: Vector2 = popup.FRAME_SIZE - Vector2(popup.CONTENT_MARGIN.x + popup.CONTENT_MARGIN.z, popup.CONTENT_MARGIN.y + popup.CONTENT_MARGIN.w)
	var left_edge: float = grid.GRID_ORIGIN.x - grid.STUB_LENGTH - grid.END_RADIUS
	var right_edge: float = grid.GRID_ORIGIN.x + float(grid.COLS) * grid.CELL + grid.STUB_LENGTH + grid.END_RADIUS
	var bottom_edge: float = grid.GRID_ORIGIN.y + float(grid.ROWS) * grid.CELL
	var bar_ok: bool = grid.BAR_RECT.position.y >= grid.STATUS_HEIGHT and grid.BAR_RECT.end.y <= grid.GRID_ORIGIN.y and grid.BAR_RECT.end.x <= content.x
	assert_true(bar_ok and left_edge >= 0.0 and right_edge <= content.x and grid.GRID_ORIGIN.y >= grid.STATUS_HEIGHT and bottom_edge <= content.y - grid.HINT_HEIGHT, "the temperature bar, the grid, the source and the valves sit between the status line and the hint line, inside the content area")
	var running_from: float = grid.ai_left
	for i in 3:
		await process_frame
	assert_true(grid.ai_left < running_from, "the AI's clock runs while the popup is open")
	popup.close()
	var frozen_at: float = grid.ai_left
	for i in 3:
		await process_frame
	assert_eq(grid.ai_left, frozen_at, "the AI's clock stands still while the popup is closed")
	coolant.interact()
	assert_eq([popup.is_open, grid.ai_left, grid.warn_cell], [true, grid.AI_FIRST_DELAY + grid.AI_WARN_TIME, -1], "opening the popup again starts the AI's clock over with the grace")
	popup.close()
	await _free_play(play)


## ---- Patch 7: the core console's AI jamming, narrower windows, popup look ---
## Steps the puzzle by `seconds` in small chunks, with the player "present":
## the idle replay never fires.
func _beat_wait(beat: Control, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		var chunk: float = minf(0.25, left)
		beat._idle = 0.0
		beat.step(chunk)
		left -= chunk


## The error window narrows round by round; from round two the AI warns (the
## core flashes, the status line says so) and then cuts the guide for a while,
## with no failure, and its clock runs only while the popup is open; the popup
## has the stage number in its title, a status line and a hint line, fonts of
## 12 or more, and sits within 80% of the viewport. Thirteen checks, always.
func _test_beat_ai_and_ui() -> void:
	var beat: Control = (load(BEAT_SCRIPT_PATH) as GDScript).new()
	root.add_child(beat)
	beat.size = Vector2(416, 180)
	var warned := [0]
	var hid := [0]
	var mistakes := [0]
	beat.jam_warned.connect(func(): warned[0] += 1)
	beat.guide_hidden.connect(func(): hid[0] += 1)
	beat.mistake.connect(func(): mistakes[0] += 1)
	var status_label: Label = beat.get_node("StatusLabel")
	assert_eq([beat.ROUND_WINDOWS, beat.TIMING_WINDOW == beat.ROUND_WINDOWS[0], beat.window_of(0), beat.window_of(1), beat.window_of(2), beat.window_of(9)], [[0.35, 0.32, 0.30], true, 0.35, 0.32, 0.30, 0.30], "the error window is 0.35, 0.32 and 0.30 seconds in rounds one to three")
	var pattern: Array = [0.0, 0.5, 1.6]
	var late33: Array = _beat_presses(pattern, 0.0)
	late33[2] = float(late33[2]) + 0.33
	var late31: Array = _beat_presses(pattern, 0.0)
	late31[2] = float(late31[2]) + 0.31
	var by_round_33: Array = []
	var by_round_31: Array = []
	for r in 3:
		by_round_33.append(beat.judge(pattern, late33, beat.window_of(r)))
		by_round_31.append(beat.judge(pattern, late31, beat.window_of(r)))
	assert_eq([by_round_33, by_round_31], [[true, false, false], [true, true, false]], "the same late tap passes in round one and fails in the later rounds, as the window narrows")
	beat.reset()
	beat.round_index = 0
	beat.presses = [0.0, 0.5, 1.6 + 0.33]
	var ok_round_one: bool = beat.press_ok(2)
	beat.round_index = 1
	beat.presses = [0.0, 0.5, 1.5 + 0.33]
	var ok_round_two: bool = beat.press_ok(2)
	beat.round_index = 2
	beat.presses = [0.0, 0.45, 1.25 + 0.31]
	assert_eq([ok_round_one, ok_round_two, beat.press_ok(2)], [true, false, false], "the live puzzle colours a tap with its own round's window")
	# Round one is never jammed; the grace is in place after a reset.
	beat.reset()
	var fresh_state: Array = [beat.jam_left, beat.jam_warning, beat.hidden_left]
	_beat_to_input(beat)
	_beat_wait(beat, 20.0)
	assert_eq([fresh_state, beat.jam_warning, beat.hidden_left, warned[0], beat.jam_left], [[beat.JAM_FIRST_DELAY + beat.JAM_WARN_TIME, false, 0.0], false, 0.0, 0, beat.JAM_FIRST_DELAY + beat.JAM_WARN_TIME], "a fresh puzzle starts with the grace, and round one is never jammed")
	# Round two: the warning (core flashes, status line says so) ...
	beat.reset()
	beat.round_index = 1
	beat.begin_session()
	_beat_to_input(beat)
	beat.jam_left = beat.JAM_WARN_TIME + 2.0
	_beat_wait(beat, 1.9)
	var before_warn: Array = [beat.jam_warning, warned[0]]
	_beat_wait(beat, 0.2)
	assert_eq([before_warn, beat.jam_warning, status_label.text, warned[0], beat.hidden_left], [[false, 0], true, beat.JAM_WARN_TEXT, 1, 0.0], "from round two the AI warns first: a status line and one warning, the guide still there")
	# ... then the guide is cut for JAM_HIDE_TIME; nothing fails.
	_beat_wait(beat, beat.JAM_WARN_TIME + 0.01)
	var hidden_now: bool = beat.hidden_left > beat.JAM_HIDE_TIME - 0.1 and beat.hidden_left <= beat.JAM_HIDE_TIME
	var next_jam_set: bool = beat.jam_left <= beat.JAM_INTERVAL and beat.jam_left > beat.JAM_INTERVAL - 0.1
	assert_eq([beat.jam_warning, hid[0], beat.guide_visible(), status_label.text, hidden_now, next_jam_set], [false, 1, false, beat.JAM_HIDE_TEXT, true, true], "then the AI cuts the guide: the dots vanish, the status line says so, the next jam is JAM_INTERVAL away")
	beat.jam_left = 100.0
	_beat_wait(beat, beat.JAM_HIDE_TIME + 0.05)
	assert_eq([beat.hidden_left, beat.guide_visible(), mistakes[0], beat.phase == beat.PHASE_INPUT, status_label.text], [0.0, true, 0, true, beat.INPUT_TEXT], "the guide comes back after JAM_HIDE_TIME, with no mistake and the same round")
	# Finishing the round while the guide is cut brings it back; judging ignores the jam.
	beat.jam_left = beat.JAM_WARN_TIME + 0.05
	_beat_wait(beat, 0.2)
	_beat_wait(beat, beat.JAM_WARN_TIME + 0.01)
	var cut_before_play: bool = beat.hidden_left > 0.0
	_beat_play(beat, beat.offsets_of(1))
	assert_eq([cut_before_play, beat.phase == beat.PHASE_OK, beat.hidden_left, beat.guide_visible(), beat.jam_warning, mistakes[0]], [true, true, 0.0, true, false, 0], "a right repeat while the guide is cut still clears the round, and the guide is back")
	# The clock runs only while the popup is open and starts over when it opens.
	beat.reset()
	beat.round_index = 1
	beat.begin_session()
	_beat_to_input(beat)
	beat.active = false
	var left_before: float = beat.jam_left
	beat.step(100.0)
	assert_eq([beat.jam_left, beat.jam_warning, beat.hidden_left], [left_before, false, 0.0], "a closed popup does not move the AI's clock")
	beat.begin_session()
	assert_eq([beat.jam_left, beat.jam_warning, beat.hidden_left, beat.phase == beat.PHASE_SHOW], [beat.JAM_FIRST_DELAY + beat.JAM_WARN_TIME, false, 0.0, true], "opening again starts the clock over with the grace and shows the pattern first")
	beat.queue_free()
	# The popup: title with the stage number, status line, hint line, fonts, frame.
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var console: Node2D = room.get_node_or_null("CoreConsole")
	if console == null:
		await _free_play(play)
		return
	room.get_node("Panel").is_solved = true
	room.get_node("CoolantPanel").is_solved = true
	console.interact()
	var popup: CanvasLayer = console.popup
	var live: Control = console.beat
	var hint_label: Label = live.get_node("StoryLabel")
	var live_status: Label = live.get_node("StatusLabel")
	var hint_at_start: String = hint_label.text
	live.story_text = "تست"
	live._refresh_labels()
	var hint_with_story: String = hint_label.text
	live.story_text = ""
	live._refresh_labels()
	assert_eq([console.POPUP_TITLE.contains("۳/۳"), popup.current_title, hint_at_start, hint_with_story, hint_label.text, live_status.text != ""], [true, console.POPUP_TITLE, live.HINT_TEXT, "تست", live.HINT_TEXT, true], "the title bar carries the stage number (3/3); one status line, one hint line (the story line takes its place for a moment)")
	var small_fonts := 0
	for label in popup.find_children("*", "Label", true, false):
		if (label as Label).get_theme_font_size("font_size") < 12:
			small_fonts += 1
	var view := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 640)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 360)))
	assert_true(small_fonts == 0 and popup.FRAME_SIZE.x <= view.x * 0.8 and popup.FRAME_SIZE.y <= view.y * 0.8, "no label has a font smaller than 12 and the frame is at most 80% of the viewport")
	var content: Vector2 = popup.FRAME_SIZE - Vector2(popup.CONTENT_MARGIN.x + popup.CONTENT_MARGIN.z, popup.CONTENT_MARGIN.y + popup.CONTENT_MARGIN.w)
	var area := Rect2(Vector2.ZERO, content)
	var halo: float = live.CORE_RADIUS + float(live.GLOW_LAYERS) * live.GLOW_STEP
	var layout_ok: bool = area.encloses(live.ROUND_LABEL_RECT) and area.encloses(live.STATUS_LABEL_RECT) and area.encloses(live.STORY_LABEL_RECT) and area.encloses(live.ECG_RECT)
	layout_ok = layout_ok and live.STORY_LABEL_RECT.position.y >= live.STATUS_LABEL_RECT.end.y and live.STATUS_LABEL_RECT.position.y >= live.TIMELINE_Y + live.DOT_RADIUS
	layout_ok = layout_ok and live.CORE_CENTER.y - halo >= 0.0 and live.TIMELINE_X_FROM - 10.0 >= 0.0 and live.TIMELINE_X_TO + 10.0 <= content.x
	assert_true(layout_ok, "the labels, the heartbeat line, the core and the timeline all sit inside the content area, the hint line under the status line")
	popup.close()
	await _free_play(play)


## ---- Patch 8: the gate rings' AI slip, easier start, popup look -----------
## The easiest task (but not a pushover): eleven scramble moves, a warning before each slip of the
## outer ring (the status line says so, the ring blinks), the first one after
## a grace, then one every SLIP_INTERVAL seconds; the slip never completes the
## alignment and the clock runs only while the popup is open. The popup has
## the stage number (1/3) in its title, a status line and a hint line, fonts
## of 12 or more, and sits within 80% of the viewport. Fourteen checks, always.
func _test_rings_ai_and_ui() -> void:
	var rings: Control = (load(RINGS_SCRIPT_PATH) as GDScript).new()
	root.add_child(rings)
	rings.size = Vector2(416, 180)
	var warned := [0]
	var slips := [0]
	rings.warned.connect(func(): warned[0] += 1)
	rings.slipped.connect(func(): slips[0] += 1)
	var status_label: Label = rings.get_node("StatusLabel")
	# Eleven scramble moves (one more only when a scramble came out solved).
	var sizes_ok: bool = rings.SCRAMBLE_MOVES == 11
	for seed_value in range(1, GATE_SEEDS + 1):
		rings.scramble(seed_value)
		var logged: int = rings.scramble_log.size()
		if logged < rings.SCRAMBLE_MOVES or logged > rings.SCRAMBLE_MOVES + 1:
			sizes_ok = false
	assert_true(sizes_ok, "every start is built from eleven scramble moves")
	# The grace, then the first warning.
	rings.reset(4)
	var fresh_state: Array = [rings.active, rings.slip_left, rings.warning]
	rings.step(rings.SLIP_FIRST_DELAY - 0.1)
	var quiet: Array = [rings.warning, warned[0], slips[0]]
	var start_units: Array = _units(rings)
	rings.step(0.2)
	assert_eq([fresh_state, quiet, rings.warning, warned[0], slips[0], status_label.text, _units(rings) == start_units], [[true, rings.SLIP_FIRST_DELAY + rings.SLIP_WARN_TIME, false], [false, 0, 0], true, 1, 0, rings.SLIP_WARN_TEXT, true], "no warning during the grace; then one warning, the status line says so and nothing has moved yet")
	# The slip: the outer ring moves one key step, the next ring half of it.
	rings.step(rings.SLIP_WARN_TIME)
	var after_units: Array = _units(rings)
	var outer_moved: int = posmod(int(after_units[0]) - int(start_units[0]), rings.UNITS_PER_TURN)
	var next_moved: int = posmod(int(after_units[1]) - int(start_units[1]), rings.UNITS_PER_TURN)
	var step_ok: bool = (outer_moved == rings.KEY_STEP_UNITS or outer_moved == rings.UNITS_PER_TURN - rings.KEY_STEP_UNITS) and next_moved == 0
	assert_eq([slips[0], step_ok, after_units[2] == start_units[2], rings.warning, rings.slip_left, rings.reachable(after_units)], [1, true, true, false, rings.SLIP_INTERVAL, true], "after the warning the AI slides the outer ring one key step and nothing else; the puzzle stays solvable")
	var after_text: String = status_label.text
	rings.step(rings.SLIP_MESSAGE_TIME + 0.1)
	assert_eq([after_text, status_label.text], [rings.SLIP_MESSAGE, rings.STATUS_TEXT % rings.fa_digits(rings.aligned_count())], "the status line tells that the AI slid the ring, then shows how many rings are aligned")
	rings.step(rings.SLIP_INTERVAL - rings.SLIP_WARN_TIME - (rings.SLIP_MESSAGE_TIME + 0.1) - 0.1)
	var before_next: bool = rings.warning
	rings.step(0.2)
	assert_eq([before_next, rings.warning, warned[0]], [false, true, 2], "the next warning comes SLIP_INTERVAL seconds after the slip")
	# The slip never completes the alignment.
	var never_solved := true
	var slips_before: int = slips[0]
	for n in 30:
		rings.locked = false
		_set_units(rings, 2, 6, 6)
		rings.slip_outer()
		if rings.angles[0] == 0 or rings.is_solved() or rings.locked:
			never_solved = false
	assert_eq([never_solved, slips[0] - slips_before], [true, 30], "a slip never lines up a ring that is out of line: it goes the other way")
	# A closed popup and a solved puzzle freeze the clock.
	rings.locked = false
	rings.begin_session()
	var frozen_before: Array = [rings.slip_left, rings.warning, slips[0]]
	rings.active = false
	rings.step(100.0)
	rings.active = true
	rings.locked = true
	rings.step(100.0)
	assert_eq([rings.slip_left, rings.warning, slips[0]], frozen_before, "a closed popup and a solved puzzle do not move the AI's clock")
	rings.locked = false
	rings.step(4.0)
	rings.reset(6)
	assert_eq([rings.slip_left, rings.warning, rings.selected, rings.active], [rings.SLIP_FIRST_DELAY + rings.SLIP_WARN_TIME, false, 0, true], "a new session starts the AI's clock over with the grace")
	rings.queue_free()
	# The popup: title with the stage number, status line, hint line, fonts, frame.
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var panel: Node2D = room.get_node_or_null("Panel")
	if panel == null:
		await _free_play(play)
		return
	play.player.inventory[panel.REQUIRED_ITEM] = 1
	panel.interact()
	var popup: CanvasLayer = panel.popup
	var live: Control = panel.rings
	var live_status: Label = live.get_node("StatusLabel")
	var live_hint: Label = live.get_node("HintLabel")
	assert_eq([panel.POPUP_TITLE.contains("۱/۳"), popup.current_title, live_status.text != "", live_hint.text], [true, panel.POPUP_TITLE, true, live.HINT_TEXT], "the title bar carries the stage number (1/3), with a status line and one hint line")
	var small_fonts := 0
	for label in popup.find_children("*", "Label", true, false):
		if (label as Label).get_theme_font_size("font_size") < 12:
			small_fonts += 1
	var view := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 640)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 360)))
	assert_true(small_fonts == 0 and popup.FRAME_SIZE.x <= view.x * 0.8 and popup.FRAME_SIZE.y <= view.y * 0.8, "no label has a font smaller than 12 and the frame is at most 80% of the viewport")
	var content: Vector2 = popup.FRAME_SIZE - Vector2(popup.CONTENT_MARGIN.x + popup.CONTENT_MARGIN.z, popup.CONTENT_MARGIN.y + popup.CONTENT_MARGIN.w)
	var center := Vector2(content.x * live.CENTER_X_FRACTION, content.y * 0.5 + live.CENTER_Y_OFFSET)
	var outer: float = live.RING_RADII[0]
	var reach_up: float = outer + live.RING_WIDTH * 0.5 + 4.0 + 11.0
	var reach_down: float = outer + (live.RING_WIDTH + 3.0) * 0.5 + live.SHAKE_AMPLITUDE
	var reach_side: float = outer + (live.RING_WIDTH + 3.0) * 0.5 + live.SHAKE_AMPLITUDE
	assert_true(center.y - reach_up >= live.STATUS_HEIGHT and center.y + reach_down <= content.y - live.HINT_HEIGHT and center.x - reach_side >= 0.0 and center.x + reach_side <= content.x, "the rings and the marker sit between the status line and the hint line, inside the content area")
	var running_from: float = live.slip_left
	for i in 3:
		await process_frame
	assert_true(live.slip_left < running_from, "the AI's clock runs while the popup is open")
	popup.close()
	var frozen_at: float = live.slip_left
	for i in 3:
		await process_frame
	assert_eq(live.slip_left, frozen_at, "the AI's clock stands still while the popup is closed")
	panel.interact()
	assert_eq([popup.is_open, live.slip_left, live.warning], [true, live.SLIP_FIRST_DELAY + live.SLIP_WARN_TIME, false], "opening the popup again starts the AI's clock over with the grace")
	popup.close()
	await _free_play(play)


## ---- Patch 9: the rings' second slip, the key hints on every popup ----------
## The width of `text` at font size `size`, in the font the labels use.
func _text_width(text: String, size: int) -> float:
	var font: Font = ThemeDB.fallback_font
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _has_any(text: String, parts: Array) -> bool:
	for part in parts:
		if text.contains(str(part)):
			return true
	return false


func _has_all(text: String, parts: Array) -> bool:
	for part in parts:
		if not text.contains(str(part)):
			return false
	return true


## Every SLIP_EXTRA_EVERY-th slip of the AI moves the middle ring too (with a
## warning for both rings, and never lining up a ring that is out of line); each
## popup has one short hint line that names its main keys; the destiny-board
## hints and the coolant denial name E and Q. Seven checks, always.
func _test_patch9_feel() -> void:
	var rings: Control = (load(RINGS_SCRIPT_PATH) as GDScript).new()
	root.add_child(rings)
	rings.size = Vector2(416, 180)
	var status_label: Label = rings.get_node("StatusLabel")
	rings.reset(4)
	var sequence: Array = []
	var expected: Array = []
	for n in 6:
		rings.slip_count = n
		sequence.append(rings.rings_for_next_slip().size())
		expected.append(2 if (rings.SLIP_EXTRA_EVERY > 0 and (n + 1) % rings.SLIP_EXTRA_EVERY == 0) else 1)
	assert_eq(sequence, expected, "every SLIP_EXTRA_EVERY-th slip moves two rings, the others one")
	rings.reset(4)
	_set_units(rings, 6, 6, 6)
	rings.slip_count = rings.SLIP_EXTRA_EVERY - 1
	rings.slip_left = rings.SLIP_WARN_TIME + 0.1
	var before_units: Array = _units(rings)
	rings.step(0.2)
	var two_warned: bool = rings.warn_rings.size() == 2 and rings.warn_rings[0] == 0 and rings.warn_rings[1] == 1
	assert_eq([rings.warning, two_warned, status_label.text], [true, true, rings.SLIP_WARN_TEXT_TWO], "the warning names two rings, and both blink")
	rings.step(rings.SLIP_WARN_TIME)
	var after_units: Array = _units(rings)
	var diffs: Array = []
	for i in 3:
		diffs.append(posmod(int(after_units[i]) - int(before_units[i]), rings.UNITS_PER_TURN))
	var step_units: int = rings.KEY_STEP_UNITS
	var plus: Array = [step_units, step_units, 0]
	var minus: Array = [rings.UNITS_PER_TURN - step_units, rings.UNITS_PER_TURN - step_units, 0]
	assert_eq([diffs == plus or diffs == minus, status_label.text, rings.reachable(after_units), rings.slip_count], [true, rings.SLIP_MESSAGE_TWO, true, rings.SLIP_EXTRA_EVERY], "the slip moves both rings in one direction, says so, and the puzzle stays solvable")
	var pipes_script: GDScript = load(PIPES_SCRIPT_PATH)
	var beat_script: GDScript = load(BEAT_SCRIPT_PATH)
	var hints: Array = [rings.HINT_TEXT, pipes_script.HINT_TEXT, beat_script.HINT_TEXT]
	var keys_ok: bool = _has_all(hints[0], ["A / D", "W / S"]) and _has_all(hints[1], ["WASD", "Space"]) and _has_all(hints[2], ["Space", "Esc"])
	assert_true(keys_ok, "each hint line names its main keys in Latin letters: A / D and W / S, WASD and Space, Space and Esc")
	var short_ok := true
	var widest := 0.0
	for hint in hints:
		if str(hint).length() > 44:
			short_ok = false
		widest = maxf(widest, _text_width(str(hint), 12))
	assert_true(short_ok and widest > 0.0 and widest <= 416.0, "every hint line is short (at most about 40 letters) and fits one line")
	var legend_gone: bool = not _has_any(FileAccess.get_file_as_string(RINGS_SCRIPT_PATH), ["LEGEND_", "_draw_key_legend"]) and not _has_any(FileAccess.get_file_as_string(PIPES_SCRIPT_PATH), ["KEY_CAPTION", "TURN_ARROW", "_draw_key_caption"]) and not _has_any(FileAccess.get_file_as_string(BEAT_SCRIPT_PATH), ["KEYCAP", "NEXT_DOT", "next_dot", "_draw_keycaps"])
	rings.queue_free()
	# The destiny board names the keys, and so does the coolant denial.
	var play: Node2D = await _new_play()
	var rows: Array = play.mission.get_objectives()
	var coolant: Node2D = play.room.get_node_or_null("CoolantPanel")
	var row_ok: bool = rows.size() == 3
	if row_ok:
		row_ok = str(rows[0]["hint"]).contains("(E)") and str(rows[1]["hint"]).contains("(Q)") and str(rows[1]["hint"]).contains("(E)") and str(rows[2]["hint"]).contains("(E)")
	assert_true(row_ok and coolant != null and coolant.DENIED_TEXT.contains("Q"), "the destiny board hints say E (use) and Q (radar), and the coolant panel's denial says to use the radar (Q)")
	assert_true(legend_gone, "the side legends, the pipes' key caption and turn arrow, and the beat's key caps and ringed next dot are gone: the highlight of the selected ring or cell is all that is drawn")
	await _free_play(play)


## ---- Patch 10: the core temperature is back next to the AI ------------------
## The temperature bar rises while the popup is open and overheats into a
## reshuffle with a message (as before patch 6); each AI turn heats the core a
## little, and an overheat drops the AI's warning and gives the grace back.
## Twelve checks, always.
func _test_pipes_heat() -> void:
	var pipes: Control = (load(PIPES_SCRIPT_PATH) as GDScript).new()
	root.add_child(pipes)
	pipes.size = Vector2(416, 180)
	var heats := [0]
	var turns := [0]
	pipes.overheated.connect(func(): heats[0] += 1)
	pipes.interfered.connect(func(_cell): turns[0] += 1)
	var status_label: Label = pipes.get_node("StatusLabel")
	pipes.reset(5)
	assert_eq([pipes.temperature, pipes.active, pipes.cursor, pipes.locked], [0.0, true, Vector2i(0, 1), false], "reset gives a cold core, an open session and the cursor on the source row")
	pipes.ai_left = 100000.0
	pipes.step(10.0)
	assert_true(is_equal_approx(pipes.temperature, 10.0 * pipes.TEMP_RISE_PER_SECOND), "the core heats TEMP_RISE_PER_SECOND each second")
	var before_rots: Array = pipes.rots.duplicate()
	pipes.step(100.0)
	assert_eq([heats[0], pipes.temperature], [1, 0.0], "a full bar overheats once and cools the core")
	assert_true(pipes.rots != before_rots and not pipes.is_solved(), "overheating reshuffles the grid")
	assert_eq([pipes.overheat_left, status_label.text], [pipes.OVERHEAT_MESSAGE_TIME, pipes.OVERHEAT_MESSAGE], "overheating shows the message on the status line")
	pipes.step(pipes.OVERHEAT_MESSAGE_TIME + 0.1)
	assert_eq([pipes.overheat_left, status_label.text], [0.0, pipes.STATUS_TEXT % [pipes.fa_digits(pipes.valves_filled()), pipes.fa_digits(pipes.temperature_percent())]], "the message goes away by itself and the status line shows the fed valves and the temperature again")
	# build() never demands a change (same seed, same grid), the overheat
	# reshuffle always does: 30 reshuffles, each differs from the grid before.
	var shuffle_rng := RandomNumberGenerator.new()
	shuffle_rng.seed = 3
	var always_differs := true
	for n in 30:
		var previous: Array = pipes.rots.duplicate()
		pipes.scramble_rotations(shuffle_rng, true)
		if pipes.rots == previous or pipes.is_solved():
			always_differs = false
	assert_true(always_differs, "every overheat reshuffle differs from the grid before and is not solved")
	var warm: float = pipes.temperature
	pipes.active = false
	pipes.step(100.0)
	assert_eq([pipes.temperature, heats[0]], [warm, 1], "a closed popup does not heat the core")
	pipes.active = true
	pipes.locked = true
	pipes.step(100.0)
	assert_eq([pipes.temperature, heats[0]], [warm, 1], "a solved grid does not heat the core")
	pipes.reset(6)
	assert_eq(pipes.temperature, 0.0, "reset cools the core")
	# Each AI turn heats the core by AI_HEAT (besides the seconds that passed).
	_pipes_hand_layout(pipes, true)
	pipes.begin_session()
	pipes.temperature = 0.0
	pipes.step(pipes.AI_FIRST_DELAY - 0.1)
	pipes.step(0.2)
	var heat_before: float = pipes.temperature
	var turns_before: int = turns[0]
	pipes.step(pipes.AI_WARN_TIME)
	var expected_heat: float = pipes.AI_HEAT + pipes.TEMP_RISE_PER_SECOND * pipes.AI_WARN_TIME
	assert_true(turns[0] - turns_before == 1 and is_equal_approx(pipes.temperature - heat_before, expected_heat), "an AI turn heats the core by AI_HEAT")
	# An overheat while the AI is warning drops the warning and gives the grace back.
	_pipes_hand_layout(pipes, true)
	pipes.begin_session()
	pipes.temperature = 0.0
	pipes.step(pipes.AI_FIRST_DELAY + 0.1)
	var was_warning: bool = pipes.warn_cell >= 0
	var heats_before: int = heats[0]
	pipes.temperature = pipes.TEMP_MAX - 0.0001
	pipes.step(0.1)
	assert_eq([was_warning, heats[0] - heats_before, pipes.warn_cell, pipes.ai_left, pipes.overheat_left > 0.0], [true, 1, -1, pipes.AI_FIRST_DELAY + pipes.AI_WARN_TIME, true], "an overheat drops the AI's warning and gives its grace back")
	pipes.queue_free()


## ---- Patch 10: the rings are independent -------------------------------------
## Turning a ring moves that ring only, so every ring has to be turned by the
## player: every start has all three rings out of line, no sequence of moves on
## the other rings can line a ring up, the AI's slips never line up a ring that
## is out of line (so never solve the puzzle), and the puzzle stays solvable.
## Five checks, always.
func _test_rings_independent() -> void:
	var rings: Control = (load(RINGS_SCRIPT_PATH) as GDScript).new()
	root.add_child(rings)
	rings.size = Vector2(416, 180)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var all_out_of_line := true
	var all_need_all_rings := true
	var others_never_help := true
	var slips_safe := true
	for seed_value in range(1, GATE_SEEDS + 1):
		rings.scramble(seed_value)
		if rings.aligned_count() != 0 or rings.is_solved():
			all_out_of_line = false
		var touched: Dictionary = {}
		for move in rings.solution_moves():
			touched[move.x] = true
		if touched.size() != rings.RING_COUNT:
			all_need_all_rings = false
		var start_units: Array = _units(rings)
		for k in rings.RING_COUNT:
			rings.locked = false
			_set_units(rings, start_units[0], start_units[1], start_units[2])
			for n in 40:
				var other: int = (k + 1 + rng.randi_range(0, 1)) % rings.RING_COUNT
				rings.rotate_ring(other, 1 if rng.randi_range(0, 1) == 1 else -1)
				if rings.angles[k] != start_units[k] or rings.is_ring_aligned(k) or rings.is_solved():
					others_never_help = false
		rings.locked = false
		_set_units(rings, start_units[0], start_units[1], start_units[2])
		for n in 60:
			var before_aligned: Array = []
			for i in rings.RING_COUNT:
				before_aligned.append(rings.is_ring_aligned(i))
			if n % 2 == 0:
				rings.slip_outer()
			else:
				rings._slip([0, 1])
			if rings.is_solved() or rings.locked or not rings.reachable(_units(rings)):
				slips_safe = false
			for i in rings.RING_COUNT:
				if not before_aligned[i] and rings.is_ring_aligned(i):
					slips_safe = false
	assert_true(all_out_of_line, "every start has all three rings out of line")
	assert_true(all_need_all_rings, "the solution turns each of the three rings at least once")
	assert_true(others_never_help, "turning the other rings never lines a ring up or solves the puzzle")
	assert_true(slips_safe, "no slip, on any start, lines up a ring that is out of line, so none solves the puzzle, and the puzzle stays solvable")
	_set_units(rings, 2, 22, 6)
	var unsafe_both: bool = rings.slip_aligns([0, 1], 1) and rings.slip_aligns([0, 1], -1)
	var outer_alone_ok: bool = rings.slip_aligns([0], -1) and not rings.slip_aligns([0], 1)
	var fallback_ok := true
	for n in 30:
		rings.locked = false
		_set_units(rings, 2, 22, 6)
		rings._slip([0, 1])
		if rings.angles[0] != 4 or rings.angles[1] != 22:
			fallback_ok = false
	assert_true(unsafe_both and outer_alone_ok and fallback_ok, "when moving two rings would line one up, the AI slides the outer ring alone, the safe way")
	rings.queue_free()


## ---- Patch 10: faint minimap dots for the unread crew logs ------------------
## The logs ride on the minimap's towers array after the three tasks (grey, the
## dimmest dot: they have neither is_active nor power_restored); a log that has
## been read is taken out. Three checks, always.
func _test_log_dots() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var hud: CanvasLayer = play.get_node_or_null("HUD")
	var crew_log: Node2D = room.get_node_or_null("CrewLog1")
	var all_there: bool = hud != null and crew_log != null and room.get_node_or_null("CrewLog2") != null and room.get_node_or_null("CrewLog3") != null
	if not all_there:
		await _free_play(play)
		return
	var map: Control = hud.minimap
	var names: Array = []
	var log_states: Array = []
	for tower in map.towers:
		names.append(str(tower.name))
		if str(tower.name).begins_with("CrewLog"):
			log_states.append(map.tower_state(tower))
	assert_eq([names, log_states], [["Panel", "CoolantPanel", "CoreConsole", "CrewLog1", "CrewLog2", "CrewLog3"], [0, 0, 0]], "the unread logs follow the three tasks on the minimap, all grey (the dimmest dot)")
	var log_flags: Array = [crew_log.get("is_active"), crew_log.get("power_restored")]
	assert_eq(log_flags, [null, null], "a log has neither is_active nor power_restored, so it can never turn amber or green")
	crew_log.open_log()
	if crew_log.popup != null:
		crew_log.popup.close()
	var names_after: Array = []
	for tower in map.towers:
		names_after.append(str(tower.name))
	assert_eq(names_after, ["Panel", "CoolantPanel", "CoreConsole", "CrewLog2", "CrewLog3"], "a log that has been read is taken off the minimap")
	await _free_play(play)


## ---- Patch 11: each crew log ends with one practical tip --------------------
const LOG_SCRIPT_PATH := "res://scripts/levels/rooms/communications/log_communications.gd"
## The story part of the three logs: what they said before the tips were added.
const LOG_STORY_TEXTS := [
	"ناهنجاری آروم شده. یه ضربان داره: دو تا نزدیک هم، بعد یه مکث. هوش مرکزی می‌گه داره یه چیزی رو ازش جدا می‌کنه. هر دفعه نزدیک‌تر می‌شیم، ضربانش واضح‌تر می‌شه.",
	"گزارش هوش مرکزی: موضوع داخل سفینه پیدا شد. بیرون نیست، همین‌جاست. نباید به زمین برسه. دارم مسیرها رو می‌بندم.",
	"یه نور شدید بود. بعدش همه‌جا ساکت شد. بقیه... نیستن. ولی هنوز یه ضربان می‌شنوم. خیلی نزدیکه.",
]


## The tip at the end of each log (rings, pipes, beat) is short, in the
## crew's voice, gives nothing of the ending away, and the text fits the
## popup. Seven checks, always.
func _test_log_tips() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var log_script: GDScript = load(LOG_SCRIPT_PATH)
	var popup_script: GDScript = load(POPUP_SCRIPT_PATH)
	var font: Font = ThemeDB.fallback_font
	var tips: Array = []
	var stories_kept := true
	var all_fit := true
	var longest_text := 0
	var longest_tip := 0
	var tip_breaks := 0
	var any_spoiler := false
	var ship_word := false
	for i in 3:
		var full: String = str(room.LOG_TEXTS[i])
		var story: String = str(LOG_STORY_TEXTS[i])
		if not full.begins_with(story):
			stories_kept = false
		var tip: String = full.substr(story.length()).strip_edges()
		tips.append(tip)
		longest_tip = maxi(longest_tip, tip.length())
		longest_text = maxi(longest_text, full.length())
		tip_breaks += tip.count("\n")
		if _has_any(tip, ["زمین", "انسان", "ارسال", "پیام", "موجود"]):
			any_spoiler = true
		if full.contains("کشتی"):
			ship_word = true
		if not log_script.text_fits(full, font, log_script.TEXT_MIN_FONT_SIZE, log_script.TEXT_RECT.size.x, log_script.TEXT_RECT.size.y):
			all_fit = false
	assert_true(stories_kept, "the story part of each log is the same as before: the tip is only added at the end")
	var rings_ok: bool = _has_all(str(tips[0]), ["هر حلقه", "خودش", "چشمک", "بیرونی", "لغزون"])
	var pipes_ok: bool = _has_all(str(tips[1]), ["سه شیر", "دما", "لوله", "قرمز"])
	var beat_ok: bool = _has_all(str(tips[2]), ["ریتم", "تکرار", "دور دوم", "پارازیت", "پنهان", "خودت", "خطا"])
	assert_eq([rings_ok, pipes_ok, beat_ok], [true, true, true], "log 1 tells about the rings, log 2 about the pipes and log 3 about the beat, each with its AI warning")
	assert_eq([any_spoiler, ship_word], [false, false], "the tips give nothing of the ending away, and the word for the ship is always سفینه")
	assert_true(longest_tip <= 200 and tip_breaks == 0, "each tip is one short paragraph (at most about two lines)")
	assert_true(all_fit and longest_text <= 380, "every log text fits the popup's text rect, even at the smaller font size")
	var logs: Array = []
	for i in 3:
		logs.append(room.get_node("CrewLog%d" % (i + 1)))
	var shown_sizes: Array = []
	var expected_sizes: Array = []
	var clipped := true
	var sizes_ok := true
	for i in 3:
		logs[i].open_log()
		var label: Label = logs[i].text_label
		var shown: int = label.get_theme_font_size("font_size")
		shown_sizes.append(shown)
		expected_sizes.append(log_script.fit_font_size(str(room.LOG_TEXTS[i]), label.get_theme_font("font")))
		if not label.clip_text:
			clipped = false
		if shown < log_script.TEXT_MIN_FONT_SIZE or shown > log_script.TEXT_FONT_SIZE:
			sizes_ok = false
		logs[i].popup.close()
	assert_eq([shown_sizes, clipped, sizes_ok], [expected_sizes, true, true], "an open log shows its text at the fitted font size (12 or 13), and the label clips what could still spill")
	var content_w: float = popup_script.FRAME_SIZE.x - popup_script.CONTENT_MARGIN.x - popup_script.CONTENT_MARGIN.z
	var content_h: float = popup_script.FRAME_SIZE.y - popup_script.CONTENT_MARGIN.y - popup_script.CONTENT_MARGIN.w
	var rect: Rect2 = log_script.TEXT_RECT
	var button_top: float = content_h - log_script.BUTTON_HEIGHT - 4.0
	var inside: bool = rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.end.x <= content_w and rect.end.y <= button_top
	var limit := Vector2(640, 360) * 0.8
	assert_true(inside and popup_script.FRAME_SIZE.x <= limit.x and popup_script.FRAME_SIZE.y <= limit.y, "the text rect sits above the close button inside the popup, and the popup is at most 80% of the 640x360 viewport")
	await _free_play(play)


## ---- Patch 11: the destiny board's three pages -------------------------------
const BOARD_SCRIPT_PATH := "res://scripts/levels/rooms/communications/destiny_board_communications.gd"
const MINIMAP_SCRIPT_PATH := "res://scripts/ui/minimap.gd"


## A / D or the arrows turn the board's pages (objectives, controls, room
## status); the status follows the live room; the board always opens on the
## first page; Esc closes it from any page. Nine checks, always.
func _test_board_pages() -> void:
	var play: Node2D = await _new_play()
	var mission: Node = play.mission
	var board: Control = mission.get("_board")
	var player: CharacterBody2D = play.player
	var room: Node2D = play.room
	var header: Label = board.get_node("PageHeader")
	mission._open_board()
	await process_frame
	assert_eq([board.page, header.text], [0, "صفحه ۱ از ۴ — " + str(board.PAGE_TITLES[0])], "the board opens on page 1 of 4 (the objectives) with its header line")
	await _press_key(KEY_D)
	assert_eq([board.page, header.text.begins_with("صفحه ۲ از ۴")], [1, true], "D turns to page 2 of 4 and the header says so")
	var joined := ""
	for row in board._page_rows:
		joined += str(row["text"]) + "\n"
	var keys_ok: bool = _has_all(joined, ["W A S D", "E:", "Q:", "B:", "Esc", "A / D", "W / S", "موس", "WASD", "Space", "کلیک", "خاکستری", "کهربایی", "سبز", "خوانده"])
	assert_true(keys_ok, "the controls page names the game keys, the keys of the three tasks (rings with the mouse, pipes, beat) and the minimap dots")
	var dot_colors: Array = []
	for dot in board._dots:
		dot_colors.append(dot["color"])
	var minimap_script: GDScript = load(MINIMAP_SCRIPT_PATH)
	var same_as_minimap: bool = board.DOT_LOCKED == minimap_script.COLOR_TOWER_OFF and board.DOT_READY == minimap_script.COLOR_TOWER_POWERED and board.DOT_DONE == minimap_script.COLOR_TOWER_ONLINE
	assert_eq([dot_colors, same_as_minimap], [[board.DOT_LOCKED, board.DOT_READY, board.DOT_DONE, board.DOT_LOCKED], true], "the legend dots are grey, amber, green, grey: the minimap's own colours")
	await _press_key(KEY_D)
	var status_rows: Array = board._page_rows
	assert_eq([board.page, str(status_rows[3]["text"]).contains("۰ از ۳"), str(status_rows[5]["text"]).contains("کارت دسترسی"), str(status_rows[0]["text"]).ends_with("قفل"), board._dots.size()], [2, true, true, true, 3], "page 3 at the start: nothing read, the gate panel locked (the card comes first), a dot for each of the three tasks")
	mission._close_board()
	player.inventory[room.get_node("Panel").REQUIRED_ITEM] = 1
	var crew_log: Node2D = room.get_node("CrewLog1")
	crew_log.open_log()
	crew_log.popup.close()
	mission._open_board()
	assert_eq(board.page, 0, "the board always opens on the first page again")
	board.show_page(2)
	var later_rows: Array = board._page_rows
	assert_eq([str(later_rows[0]["text"]).ends_with("آماده"), str(later_rows[3]["text"]).contains("۱ از ۳"), str(later_rows[5]["text"]).begins_with("مقصد بعدی"), str(later_rows[5]["text"]).contains("آماده است")], [true, true, true, true], "with the card and one log read the status page shows the gate panel ready, one log of three and the next destination")
	var pages: Array = []
	board.show_page(0)
	await _press_key(KEY_A)
	pages.append(board.page)
	await _press_key(KEY_RIGHT)
	pages.append(board.page)
	await _press_key(KEY_LEFT)
	pages.append(board.page)
	await _press_key(KEY_D)
	pages.append(board.page)
	assert_eq(pages, [3, 0, 3, 0], "A and the left arrow go back, D and the right arrow go forward, and the four pages wrap round")
	await _press_key(KEY_D)
	await _press_key(KEY_ESCAPE)
	await create_timer(0.1).timeout
	assert_eq([board.visible, player.input_frozen], [false, false], "Esc closes the board from any page and unfreezes the player")
	await _free_play(play)


## The rows of the controls and status pages: the branches of the next
## destination, the words, RTL labels, the layout and the widths. Five
## checks, always.
func _test_board_rows() -> void:
	var board_script: GDScript = load(BOARD_SCRIPT_PATH)
	var board: Control = board_script.new()
	root.add_child(board)
	await process_frame
	var results: Array = [
		board.next_destination({"panel": 1}),
		board.next_destination({"panel": 2, "coolant": 0}),
		board.next_destination({"panel": 2, "coolant": 1}),
		board.next_destination({"panel": 2, "coolant": 2, "console": 1}),
		board.next_destination({"panel": 2, "coolant": 2, "console": 2}),
		board.next_destination({"panel": 2, "coolant": 2, "console": 2, "core_off": true}),
	]
	var branches: Array = [
		str(results[0]).contains("حلقه") and str(results[0]).contains("آماده"),
		str(results[1]).contains("تراشه"),
		str(results[2]).contains("خنک") and str(results[2]).contains("آماده"),
		str(results[3]).contains("کنسول") and str(results[3]).contains("آماده"),
		str(results[4]).contains("هسته"),
		results[5],
	]
	assert_eq(branches, [true, true, true, true, true, "مرکز فرماندهی"], "the next destination follows the order of the room: gate panel, coolant panel, console, core, then the command center")
	var words: Array = [board.core_text({}), board.core_text({"core_armed": true}), board.core_text({"core_armed": true, "core_off": true}), board.state_word(0), board.state_word(1), board.state_word(2)]
	assert_eq(words, ["روشن", "راه باز است", "خاموش", "قفل", "آماده", "تمام"], "the core reads on, way open or off; a task reads locked, ready or done")
	board.open("t", [])
	var labels: Array = board.find_children("*", "Label", true, false)
	var rtl_count := 0
	for label in labels:
		if (label as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl_count += 1
	assert_eq([labels.size() == board.ROW_POOL + 1, rtl_count == labels.size()], [true, true], "the header and every row label of the board are explicit RTL")
	var statuses: Array = [
		{},
		{"panel": 2},
		{"panel": 2, "coolant": 2},
		{"panel": 2, "coolant": 2, "console": 2},
		{"panel": 2, "coolant": 2, "console": 2, "core_off": true},
	]
	var page_sets: Array = [board.controls_rows(), board.difficulty_rows(0), board.difficulty_rows(1), board.difficulty_rows(2)]
	for status in statuses:
		page_sets.append(board.status_rows(status))
	var layout_ok := true
	var widest := 0.0
	var width_limit: float = board.PANEL_SIZE.x - board.SIDE_MARGIN * 2.0 - board.DOT_SPACE
	var bottom_limit: float = board.PANEL_SIZE.y - 44.0
	for rows in page_sets:
		var tops: Array = board.layout_tops(rows)
		if rows.size() > board.ROW_POOL or float(tops[tops.size() - 1]) + board.ROW_HEIGHT > bottom_limit:
			layout_ok = false
		for row in rows:
			widest = maxf(widest, _text_width(str(row["text"]), board.ROW_FONT_SIZE))
	assert_true(layout_ok, "each new page (controls, status, difficulty) has at most ROW_POOL rows and its last row ends above the close button")
	assert_true(widest > 0.0 and widest <= width_limit, "every row of the controls, status and difficulty pages fits one line of the panel")
	board.queue_free()
	await process_frame


## The popup hint lines are down to the two or three main keys (the controls
## page has the rest). Two checks, always.
func _test_patch11_hints() -> void:
	var rings_script: GDScript = load(RINGS_SCRIPT_PATH)
	var pipes_script: GDScript = load(PIPES_SCRIPT_PATH)
	var beat_script: GDScript = load(BEAT_SCRIPT_PATH)
	var hints: Array = [rings_script.HINT_TEXT, pipes_script.HINT_TEXT, beat_script.HINT_TEXT]
	assert_eq(hints, ["A / D: چرخاندن — W / S: حلقه", "WASD: حرکت — Space: چرخاندن", "Space: ضربه — Esc: بستن"], "the three popups keep one very short hint line each")
	var longest := 0
	var widest := 0.0
	for hint in hints:
		longest = maxi(longest, str(hint).length())
		widest = maxf(widest, _text_width(str(hint), 12))
	assert_true(longest <= 30 and widest > 0.0 and widest <= 300.0, "each hint line is at most about 30 letters and fits one line")


## ---- Patch 12: difficulty (easy, normal, hard) --------------------------------
const DIFFICULTY_SCRIPT_PATH := "res://scripts/levels/rooms/communications/difficulty_communications.gd"


## The AI timing, heat, mess and window numbers of the three tasks on the
## current difficulty, in a fixed order: rings (first delay, interval, warn),
## pipes (first delay, interval, warn, rise per second, heat of an AI turn),
## beat (first delay, interval, warn, hide time, the three windows), and the
## number of scramble moves of the rings.
func _difficulty_numbers(rings: Control, pipes: Control, beat: Control, difficulty: RefCounted) -> Array:
	return [
		rings.slip_first_delay(), rings.slip_interval(), rings.slip_warn_time(),
		pipes.ai_first_delay(), pipes.ai_interval(), pipes.ai_warn_time(), pipes.temp_rise_per_second(), pipes.ai_heat(),
		beat.jam_first_delay(), beat.jam_interval(), beat.jam_warn_time(), beat.jam_hide_time(),
		beat.window_of(0), beat.window_of(1), beat.window_of(2),
		float(difficulty.scaled_count(rings.SCRAMBLE_MOVES)),
	]


## True when both lists have the same length and every pair is (nearly) equal.
func _all_close(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	var ok := true
	for i in a.size():
		if not is_equal_approx(float(a[i]), float(b[i])):
			ok = false
	return ok


## The three levels' numbers: normal is exactly the constants of the task
## scripts, easy and hard scale them, a warning never gets shorter than 0.9
## s, and the level is clamped. Four checks, always.
func _test_difficulty_scales() -> void:
	var difficulty: RefCounted = (load(DIFFICULTY_SCRIPT_PATH) as GDScript).new()
	var rings: Control = (load(RINGS_SCRIPT_PATH) as GDScript).new()
	var pipes: Control = (load(PIPES_SCRIPT_PATH) as GDScript).new()
	var beat: Control = (load(BEAT_SCRIPT_PATH) as GDScript).new()
	difficulty.set_level(1)
	var normal: Array = _difficulty_numbers(rings, pipes, beat, difficulty)
	difficulty.set_level(0)
	var easy: Array = _difficulty_numbers(rings, pipes, beat, difficulty)
	difficulty.set_level(2)
	var hard: Array = _difficulty_numbers(rings, pipes, beat, difficulty)
	var constants: Array = [
		rings.SLIP_FIRST_DELAY, rings.SLIP_INTERVAL, rings.SLIP_WARN_TIME,
		pipes.AI_FIRST_DELAY, pipes.AI_INTERVAL, pipes.AI_WARN_TIME, pipes.TEMP_RISE_PER_SECOND, pipes.AI_HEAT,
		beat.JAM_FIRST_DELAY, beat.JAM_INTERVAL, beat.JAM_WARN_TIME, beat.JAM_HIDE_TIME,
		beat.ROUND_WINDOWS[0], beat.ROUND_WINDOWS[1], beat.ROUND_WINDOWS[2],
		float(rings.SCRAMBLE_MOVES),
	]
	assert_eq(normal, constants, "on normal every number is exactly the constant of the task script")
	assert_true(_all_close(easy, [7.5, 12.0, 1.8, 9.0, 22.5, 1.8, 0.0108, 0.036, 9.0, 9.0, 1.5, 1.5, 0.42, 0.384, 0.36, 7.0]), "easy: the AI waits 1.5 times as long, the heat is 0.6 times, the guide hides for 0.6 times as long, the windows are 1.2 times and there are 7 scramble moves")
	assert_true(_all_close(hard, [3.5, 5.6, 0.9, 4.2, 10.5, 0.9, 0.027, 0.09, 4.2, 4.2, 0.9, 3.75, 0.28, 0.256, 0.24, 17.0]), "hard: the AI waits 0.7 times as long (a warning never under 0.9 s), the heat is 1.5 times, the guide hides 1.5 times as long, the windows are 0.8 times and there are 17 scramble moves")
	var ordered := true
	for i in [0, 1, 2, 3, 4, 5, 8, 9, 10, 12, 13, 14]:
		if not (float(easy[i]) >= float(normal[i]) and float(normal[i]) >= float(hard[i])):
			ordered = false
	for i in [6, 7, 11, 15]:
		if not (float(easy[i]) <= float(normal[i]) and float(normal[i]) <= float(hard[i])):
			ordered = false
	difficulty.set_level(-5)
	var low: int = difficulty.get_level()
	difficulty.set_level(9)
	var high: int = difficulty.get_level()
	difficulty.set_level(1)
	assert_eq([ordered, low, high, difficulty.level_name(0), difficulty.level_name(1), difficulty.level_name(2), difficulty.get_level()], [true, 0, 2, "آسان", "عادی", "سخت", 1], "times and windows shrink and heat and mess grow from easy to hard, the level is clamped to 0..2, the names are right, and the level is back on normal")
	rings.free()
	pipes.free()
	beat.free()


## A real session on each level: the AI's first delay, the scramble size and
## the temperature all follow the level, and normal is the constants. Four
## checks, always.
func _test_difficulty_sessions() -> void:
	var difficulty: RefCounted = (load(DIFFICULTY_SCRIPT_PATH) as GDScript).new()
	var rings: Control = (load(RINGS_SCRIPT_PATH) as GDScript).new()
	var pipes: Control = (load(PIPES_SCRIPT_PATH) as GDScript).new()
	var beat: Control = (load(BEAT_SCRIPT_PATH) as GDScript).new()
	root.add_child(rings)
	root.add_child(pipes)
	root.add_child(beat)
	await process_frame
	difficulty.set_level(2)
	rings.reset(4321)
	pipes.reset(4321)
	beat.reset()
	var hard_starts: Array = [rings.slip_left, pipes.ai_left, beat.jam_left]
	var hard_moves: int = rings.scramble_log.size()
	assert_true(_all_close(hard_starts, [4.4, 5.1, 5.1]) and hard_moves >= 17 and hard_moves <= 20, "hard: the AI's first warning comes after 0.7 times the grace, and the rings start with 17 scramble moves (plus up to 3)")
	difficulty.set_level(0)
	rings.reset(4321)
	pipes.reset(4321)
	beat.reset()
	var easy_starts: Array = [rings.slip_left, pipes.ai_left, beat.jam_left]
	var easy_moves: int = rings.scramble_log.size()
	assert_true(_all_close(easy_starts, [9.3, 10.8, 10.5]) and easy_moves >= 7 and easy_moves <= 10, "easy: the grace is 1.5 times as long, and the rings start with 7 scramble moves (plus up to 3)")
	difficulty.set_level(1)
	rings.reset(4321)
	pipes.reset(4321)
	beat.reset()
	var normal_moves: int = rings.scramble_log.size()
	assert_eq([rings.slip_left, pipes.ai_left, beat.jam_left, normal_moves >= rings.SCRAMBLE_MOVES and normal_moves <= rings.SCRAMBLE_MOVES + 3], [rings.SLIP_FIRST_DELAY + rings.SLIP_WARN_TIME, pipes.AI_FIRST_DELAY + pipes.AI_WARN_TIME, beat.JAM_FIRST_DELAY + beat.JAM_WARN_TIME, true], "normal: the sessions start exactly as the constants say")
	var temperatures: Array = []
	for level in [0, 1, 2]:
		difficulty.set_level(level)
		pipes.reset(4321)
		for i in 30:
			pipes.step(0.1)
		temperatures.append(pipes.temperature)
	difficulty.set_level(1)
	assert_true(_all_close(temperatures, [0.0324, 0.054, 0.081]), "after 3 quiet seconds the coolant is at 0.6, 1.0 and 1.5 times the normal temperature (easy, normal, hard)")
	rings.queue_free()
	pipes.queue_free()
	beat.queue_free()
	await process_frame


## The board's difficulty page: the rows mark the picked level, W / S (or the
## arrows) pick one and the mission stores it, the keys do nothing on the other
## pages, and the board shows the stored level when it opens. Four checks,
## always.
func _test_difficulty_page() -> void:
	var play: Node2D = await _new_play()
	var mission: Node = play.mission
	var board: Control = mission.get("_board")
	var difficulty: RefCounted = (load(DIFFICULTY_SCRIPT_PATH) as GDScript).new()
	var header: Label = board.get_node("PageHeader")
	difficulty.set_level(1)
	mission._open_board()
	await process_frame
	board.show_page(3)
	var rows: Array = board._page_rows
	assert_eq([header.text.begins_with("صفحه ۴ از ۴"), rows[2]["dot"] == board.DOT_DONE, rows[1]["dot"] == board.DOT_LOCKED, rows[3]["dot"] == board.DOT_LOCKED, str(rows[4]["text"]).contains("عادی"), board._dots.size()], [true, true, true, true, true, 3], "page 4 lists easy, normal and hard with a green dot on the picked one (normal at the start) and says which one is on")
	await _press_key(KEY_S)
	var hard_rows: Array = board._page_rows
	assert_eq([difficulty.get_level(), board.difficulty, str(hard_rows[4]["text"]).ends_with("سخت"), hard_rows[3]["dot"] == board.DOT_DONE], [2, 2, true, true], "S picks the next level down the list (hard) and the mission stores it")
	await _press_key(KEY_W)
	await _press_key(KEY_UP)
	await _press_key(KEY_W)
	var after_w: int = difficulty.get_level()
	board.show_page(1)
	await _press_key(KEY_S)
	assert_eq([after_w, difficulty.get_level()], [0, 0], "W and the up arrow go up to easy and stop there, and S does nothing on another page")
	mission._close_board()
	difficulty.set_level(2)
	mission._open_board()
	assert_eq([board.page, board.difficulty], [0, 2], "the board opens on its first page and shows the stored level")
	difficulty.set_level(1)
	await _free_play(play)
