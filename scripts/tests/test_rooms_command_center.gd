extends SceneTree
## Command center room, cc1 to cc5: the popup base, puzzle 1 (transmitter
## repair: five cables to five sockets), puzzle 2 (antenna tuning: three
## knobs lay one wave on another on an oscilloscope), puzzle 3 (the emergency message: three
## sentences to finish, then the send button is held), the four room
## objects (transmitter panel, antenna panel, message console, navigation
## display), the forced order of the puzzles, the mission's completion and
## the destiny board; and (cc3) how the four objects look in the world
## (drawn in code, three states, the send effect) and the interaction prompt
## hidden behind a popup; and (cc4) the room's sounds: every event plays the
## right AudioManager sound, once (chime for the first two puzzles, fanfare
## for the last), the hum only while a popup is open, and nothing breaks
## without an AudioManager; and (cc5) the shared popup style, the cable
## puzzle's single input mode (keyboard or mouse) and the antenna's three
## knobs, lock bar and interference.
## Run:
##   godot --headless --path . --script res://scripts/tests/test_rooms_command_center.gd
## Exit 0 = all checks pass.
##
## Parts: (1) placement: the four objects inside the floor polygon, away
## from the walls, the doors, each other and the spawn, and BFS reachability
## over a walkability grid; (2) the cable puzzle alone (layouts, solvability,
## wrong plugs, keyboard, mouse); (2b) the wave puzzle and the message
## puzzle alone; (3) the popup base; (4) the room flow through the real
## wiring (panel, popup, mission, HUD) and the whole chain
## transmitter -> antenna -> message; (4b) the looks, the three states, the
## prompt behind a popup and the send effect (cc3); (4c) the sounds (cc4); (5) the destiny board and
## get_objectives(); (6) the reassembled mode builds none of it; (7) the
## module stays on its own (no other room, no global class_name); (4f) the
## research archive, its logs reader and its three looks (cc7); (4g-4k) the
## code shown the same everywhere, fixed places, the three facts, solvable
## messages and the minimap dots (cc8); (4l) the burnt cable of puzzle 1: it
## burns once after the first full set, the spare plug has to be plugged in
## before the puzzle is solved, input is locked for 0.4 s (cc9).
##
## The assertions are written so that their number is fixed: loops only
## gather a count, which one assertion then checks.

const MapData := preload("res://scripts/levels/rooms/command_center/ship_map_data_command_center.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/play_command_center.tscn")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/command_center.tscn")
const WIRES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wires_command_center.gd")
const WIRES_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/wires_command_center.gd"
const LOOK_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/look_command_center.gd"
const PLAYER_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/player_command_center.gd"
const FX_RING_PATH := "res://scenes/levels/rooms/command_center/fx_ring_command_center.tscn"
const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")
const SFX_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/sfx_command_center.gd"
const PANEL_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/panel_command_center.gd"
const WAVE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wave_command_center.gd")
const COMPOSE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/compose_command_center.gd")
const NAV_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/nav_display_command_center.gd")
const TRANSMITTER_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/transmitter_command_center.gd")
const ANTENNA_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/antenna_command_center.gd")
const WIRING_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wiring_command_center.gd")
const MESSAGE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/message_command_center.gd")
const READER_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/logs_reader_command_center.gd")
const READER_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/logs_reader_command_center.gd"
const ARCHIVE_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/archive_command_center.gd"
const MISSION_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/mission_command_center.gd")
const WAVE_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/wave_command_center.gd"
const STYLE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")
const STYLE_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/style_command_center.gd"
const COMPOSE_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/compose_command_center.gd"
const POPUP_SCENE_PATH := "res://scenes/levels/rooms/command_center/popup_command_center.tscn"
const POPUP_SCRIPT_PATH := "res://scripts/levels/rooms/command_center/popup_command_center.gd"
const PAUSE_MENU_SCENE_PATH := "res://scenes/ui/pause_menu.tscn"
const MODULE_DIRS := ["res://scripts/levels/rooms/command_center/", "res://scenes/levels/rooms/command_center/"]
const NEW_SCRIPTS := [
	"res://scripts/levels/rooms/command_center/popup_command_center.gd",
	"res://scripts/levels/rooms/command_center/wires_command_center.gd",
	"res://scripts/levels/rooms/command_center/transmitter_command_center.gd",
	"res://scripts/levels/rooms/command_center/destiny_board_command_center.gd",
	"res://scripts/levels/rooms/command_center/panel_command_center.gd",
	"res://scripts/levels/rooms/command_center/antenna_command_center.gd",
	"res://scripts/levels/rooms/command_center/message_command_center.gd",
	"res://scripts/levels/rooms/command_center/nav_display_command_center.gd",
	"res://scripts/levels/rooms/command_center/wave_command_center.gd",
	"res://scripts/levels/rooms/command_center/compose_command_center.gd",
	"res://scripts/levels/rooms/command_center/look_command_center.gd",
	"res://scripts/levels/rooms/command_center/sfx_command_center.gd",
	"res://scripts/levels/rooms/command_center/style_command_center.gd",
	"res://scripts/levels/rooms/command_center/archive_command_center.gd",
	"res://scripts/levels/rooms/command_center/logs_reader_command_center.gd",
	"res://scripts/levels/rooms/command_center/antenna_wave_command_center.gd",
]
const SHARED_SCRIPTS := [
	"res://scripts/levels/level_01_reassembled.gd",
	"res://scripts/ui/pause_menu.gd", "res://scripts/ui/hud.gd",
	"res://scripts/characters/player.gd", "res://scripts/systems/mission.gd",
]
const NEW_NAMES := [
	"popup_command_center", "wires_command_center", "transmitter_command_center", "destiny_board_command_center",
	"panel_command_center", "antenna_command_center", "message_command_center", "nav_display_command_center",
	"wave_command_center", "compose_command_center", "look_command_center",
	"sfx_command_center", "style_command_center", "archive_command_center", "logs_reader_command_center",
	"antenna_wave_command_center",
]
## Words the technician's message must never use (office, technical or
## robot talk), checked in the note and in every sentence of the puzzle.
const FORBIDDEN_WORDS := ["درخواست", "امداد", "وضعیت", "بحرانی", "سیستم", "پروتکل", "اضطراری", "سیگنال", "فرکانس", "گزارش", "عملیات"]
## The other rooms' folder names: a reference to any of them from this
## module would be a reference to another room.
const OTHER_ROOMS := ["central_corridor", "communications", "engine_room", "laboratory", "medical_wing", "pilot_cabin"]
## Words that would mean a reference to another room's data (checked in
## the new scripts of this module).
const OTHER_ROOM_WORDS := ["communications", "medical_wing", "laboratory", "level_01", "core_chamber", "central_corridor", "medbay", "engine_room", "pilot_cabin"]

## Spawn (world px): the middle of the hall.
const SPAWN := Vector2(2490, 726)
## A spot just inside each door (the same walk targets test_orion_rooms uses).
const WEST_DOOR_IN := Vector2(2247, 744)
const SOUTH_DOOR_IN := Vector2(2505, 831)
const FLOOR_SIZE := Vector2(907.5, 493.5)
const SAFE_WALL := 40.0
const MIN_APART := 100.0
const GRID_STEP := 6.0
const WALK_MARGIN := 8.0
const WIRES_SIZE := Vector2(496, 220)
const WIRES_SEEDS := 40
const WAVE_SEEDS := 40
const COMPOSE_SEEDS := 40
const MAX_SENTENCE_LENGTH := 40
const POPUP_CONFIRM_TIME := 0.6
const POPUP_ESC := ["ui_cancel", "pause"]
const BOARD_TITLE := "تابلوی سرنوشت — کنترل مرکزی"
const OBJECTIVE_IDS := ["transmitter", "antenna", "emergency_message"]
const OBJECTIVE_TITLES := ["ترمیم فرستنده", "تنظیم آنتن", "ارسال پیام اضطراری"]

var _passed := 0
var _failed := 0


## A stand-in for the AudioManager: it joins group "audio" and writes down
## what it is asked to play and how often the hum is told about a popup.
class FakeAudio extends Node:
	var played: Array = []
	var opened: int = 0
	var closed: int = 0

	func _ready() -> void:
		add_to_group("audio")

	func play(sound_name: String) -> void:
		played.append(sound_name)

	func puzzle_panel_opened() -> void:
		opened += 1

	func puzzle_panel_closed() -> void:
		closed += 1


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
	await _test_spots()
	await _test_reach()
	await _test_wires_layouts()
	await _test_wires_plugging()
	await _test_wires_keyboard()
	await _test_wires_mouse()
	await _test_wires_source()
	await _test_wave()
	await _test_compose()
	await _test_cc2_source()
	await _test_popup()
	await _test_pause_menu()
	await _test_flow()
	await _test_chain()
	await _test_nav_code()
	await _test_looks()
	await _test_states()
	await _test_prompt()
	await _test_cc3_source()
	await _test_sound_setup()
	await _test_sound_events()
	await _test_sound_without_audio()
	await _test_cc4_source()
	await _test_wires_input_mode()
	await _test_wires_look()
	await _test_burnt_cable()
	await _test_burn_sounds()
	await _test_burn_source()
	await _test_wave_knobs()
	await _test_wave_lock()
	await _test_wave_jitter()
	await _test_style()
	await _test_cc5_source()
	await _test_reader()
	await _test_archive()
	await _test_archive_look()
	await _test_cc7_source()
	await _test_shown_code()
	await _test_fixed_places()
	await _test_facts()
	await _test_facts_solvable()
	await _test_minimap_dots()
	await _test_cc8_source()
	await _test_mission()
	await _test_board()
	await _test_reassembled()
	await _test_module()
	print("test_rooms_command_center: %d passed, %d failed" % [_passed, _failed])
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


func _door_distance(p: Vector2) -> float:
	var best := INF
	for door in MapData.DOORS:
		best = minf(best, p.distance_to((door["pos"] as Vector2) * MapData.MAP_SCALE))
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


## True when any entry is null (a missing node). Compared one by one: an
## array literal with null does not equal an array that holds null objects.
func _any_null(nodes: Array) -> bool:
	for n in nodes:
		if n == null:
			return true
	return false


func _count_in_subtree(group: String, scope: Node) -> int:
	var count := 0
	for node in get_nodes_in_group(group):
		if scope.is_ancestor_of(node):
			count += 1
	return count


## ---- Part 1: placement ----------------------------------------------
func _test_layout() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var panel: Node2D = room.get_node_or_null("Transmitter")
	assert_true(panel != null, "the standalone room builds the transmitter panel")
	if panel == null:
		await _free_play(play)
		return
	assert_eq([room.ROOM_KEY, room.AREA_NAME, room.spawn_world()], ["command_center", "کنترل مرکزی", SPAWN], "the room keeps its key, its area name and its spawn")
	assert_eq(room.SPAWN, Vector2(830, 242) * MapData.MAP_SCALE, "the spawn is still (830, 242) x MAP_SCALE")
	var bbox: Rect2 = room.room_bbox()
	assert_true(absf(bbox.size.x - FLOOR_SIZE.x) < 1.0 and absf(bbox.size.y - FLOOR_SIZE.y) < 1.0, "the floor is about 907 x 494 world px")
	assert_eq(panel.position, SPAWN + room.TRANSMITTER_OFFSET, "the panel stands at its offset from the spawn")
	assert_true(bbox.has_point(panel.position), "the panel is inside the room's bounding box")
	assert_eq([_in_floor(panel.position), _in_hole(panel.position)], [true, false], "the panel is inside the floor polygon and not inside a hole")
	assert_true(_wall_distance(panel.position) >= SAFE_WALL, "the panel keeps %d px from every wall" % int(SAFE_WALL))
	assert_true(panel.position.distance_to(SPAWN) >= 60.0, "the panel is not on top of the spawn point")
	assert_true(_door_distance(panel.position) >= MIN_APART, "the panel keeps %d px from both door centres" % int(MIN_APART))
	assert_eq([panel.is_in_group("interactable"), panel.is_in_group("puzzles")], [true, true], "the panel is an interactable and a puzzle")
	assert_eq([_count_in_subtree("interactable", room), _count_in_subtree("puzzles", room)], [5, 3], "the room holds five interactables (three puzzles, the display and the archive) and three puzzles")
	assert_eq(room.get_node("ShipWalls").get_child_count(), MapData.wall_segments().size(), "the walls are untouched (one shape per wall segment)")
	assert_eq(play.get_node_or_null("HUD") != null, true, "the launcher adds the room's own HUD")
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


## Cells reachable from the spawn (breadth-first, four neighbours).
func _reach(grid: Dictionary) -> Dictionary:
	var cells: Dictionary = grid["cells"]
	var seen := {}
	var start: Vector2i = _cell_of(grid, SPAWN)
	var queue: Array = [start]
	seen[start] = true
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not cells.has(n):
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
	var cells: Dictionary = grid["cells"]
	var seen: Dictionary = _reach(grid)
	var panel_spot: Vector2 = SPAWN + room.TRANSMITTER_OFFSET
	assert_true(cells.size() > 1000, "the walkability grid covers the floor")
	assert_true(seen.has(_cell_of(grid, SPAWN)) and cells.has(_cell_of(grid, SPAWN)), "the spawn is a walkable cell")
	assert_eq(seen.has(_cell_of(grid, panel_spot)), true, "the transmitter panel is reachable from the spawn")
	var reachable := 0
	for offset in [room.TRANSMITTER_OFFSET, room.ANTENNA_OFFSET, room.MESSAGE_OFFSET, room.NAV_OFFSET, room.ARCHIVE_OFFSET]:
		if seen.has(_cell_of(grid, SPAWN + offset)):
			reachable += 1
	assert_eq(reachable, 5, "all five objects are reachable from the spawn")
	assert_eq([seen.has(_cell_of(grid, WEST_DOOR_IN)), seen.has(_cell_of(grid, SOUTH_DOOR_IN))], [true, true], "both doors can be reached from the spawn")
	assert_true(seen.size() * 100 >= cells.size() * 99, "the walkable floor is one connected area")
	room.queue_free()
	await process_frame


## The other three objects of the room, placed like the transmitter panel.
func _test_spots() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var nodes: Array = [room.get_node_or_null("Transmitter"), room.get_node_or_null("Antenna"), room.get_node_or_null("Message"), room.get_node_or_null("NavDisplay"), room.get_node_or_null("Archive")]
	assert_eq(_any_null(nodes), false, "the standalone room builds the transmitter, the antenna, the message console, the display and the archive")
	if _any_null(nodes):
		await _free_play(play)
		return
	var offsets: Array = [room.TRANSMITTER_OFFSET, room.ANTENNA_OFFSET, room.MESSAGE_OFFSET, room.NAV_OFFSET, room.ARCHIVE_OFFSET]
	var at_offset := 0
	var inside := 0
	var min_wall := INF
	var min_door := INF
	var min_spawn := INF
	var min_apart := INF
	var in_bbox := 0
	var bbox: Rect2 = room.room_bbox()
	for i in nodes.size():
		var pos: Vector2 = (nodes[i] as Node2D).position
		if pos == SPAWN + (offsets[i] as Vector2):
			at_offset += 1
		if _in_floor(pos) and not _in_hole(pos):
			inside += 1
		if bbox.has_point(pos):
			in_bbox += 1
		min_wall = minf(min_wall, _wall_distance(pos))
		min_door = minf(min_door, _door_distance(pos))
		min_spawn = minf(min_spawn, pos.distance_to(SPAWN))
		for j in range(i + 1, nodes.size()):
			min_apart = minf(min_apart, pos.distance_to((nodes[j] as Node2D).position))
	assert_eq(at_offset, 5, "every object stands at its offset from the spawn")
	assert_eq([inside, in_bbox], [5, 5], "every object is inside the floor polygon (not in a hole) and the room's box")
	assert_true(min_wall >= SAFE_WALL, "every object keeps %d px from every wall" % int(SAFE_WALL))
	assert_true(min_door >= MIN_APART, "every object keeps %d px from both door centres" % int(MIN_APART))
	assert_true(min_spawn >= 60.0, "no object is on top of the spawn point")
	assert_true(min_apart >= MIN_APART, "the objects keep %d px from each other" % int(MIN_APART))
	var antenna: Node2D = nodes[1]
	var message: Node2D = nodes[2]
	var display: Node2D = nodes[3]
	assert_eq([antenna.is_in_group("interactable"), antenna.is_in_group("puzzles"), message.is_in_group("interactable"), message.is_in_group("puzzles"), message.has_signal("signal_sent")], [true, true, true, true, true], "the antenna panel and the message console are interactables and puzzles, the console has signal_sent")
	assert_eq([display.is_in_group("interactable"), display.is_in_group("puzzles")], [true, false], "the display is an interactable but not a puzzle")
	assert_eq([antenna.requires, message.requires, (nodes[0] as Node2D).get("requires") == ""], ["Transmitter", "Antenna", true], "the antenna waits for the transmitter, the message for the antenna, the transmitter for nobody")
	await _free_play(play)


## ---- Part 2: the cable puzzle alone -----------------------------------
func _new_wires() -> Control:
	var wires: Control = WIRES_SCRIPT.new()
	root.add_child(wires)
	wires.size = WIRES_SIZE
	return wires


func _layout_text(wires: Control) -> String:
	return str(wires.plug_colors) + "|" + str(wires.port_colors)


## Plugs every cable into its matching socket, lets the burnt cable burn (cc9)
## and plugs the spare one in: the puzzle is solved afterwards.
func _solve_all(wires: Control) -> void:
	for plug in wires.WIRE_COUNT:
		wires.try_connect(plug, wires.matching_port(plug))
	_burn_through(wires)
	wires.try_connect(wires.burn_plug, wires.matching_port(wires.burn_plug))


## Waits for the burn and for the end of its 0.4 s input lock.
func _burn_through(wires: Control) -> void:
	if wires.burn_state == wires.BURN_WAIT:
		wires.step(wires.BURN_DELAY)
	if wires.burn_left > 0.0:
		wires.step(wires.BURN_LOCK_TIME)


## Plugs all five cables in with try_connect and stops before the burn.
func _fill_five(wires: Control) -> void:
	for plug in wires.WIRE_COUNT:
		wires.try_connect(plug, wires.matching_port(plug))


## A FREE socket row that does not match the cable on `plug`.
func _wrong_port(wires: Control, plug: int) -> int:
	for row in wires.free_ports():
		if wires.port_colors[row] != wires.plug_colors[plug]:
			return row
	return -1


## An untyped copy of an int array (typed and untyped arrays are compared
## through this, never directly).
func _ints(values: Array) -> Array:
	var out: Array = []
	for v in values:
		out.append(v)
	return out


## Moves the socket cursor to `port` with the arrow keys.
func _cursor_to_port(wires: Control, port: int) -> void:
	var guard := 0
	while wires.port_cursor != port and guard < 10:
		wires.handle_direction(Vector2i.DOWN if wires.port_cursor < port else Vector2i.UP)
		guard += 1


func _mouse_button(wires: Control, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	wires._gui_input(ev)


func _mouse_move(wires: Control, pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	wires._gui_input(ev)


func _test_wires_layouts() -> void:
	var wires: Control = _new_wires()
	await process_frame
	var bad := 0
	var unsolved := 0
	var wrong_done := 0
	var seen_layouts := {}
	for seed_value in range(1, WIRES_SEEDS + 1):
		wires.reset(seed_value)
		if not wires.is_valid_layout():
			bad += 1
		seen_layouts[_layout_text(wires)] = true
		var done: Array = []
		wires.completed.connect(func() -> void: done.append(1), CONNECT_ONE_SHOT)
		_solve_all(wires)
		if not wires.is_solved() or not wires.locked or done.size() != 1:
			unsolved += 1
		if wires.is_solved() and wires.links.size() != wires.WIRE_COUNT:
			wrong_done += 1
	assert_eq(bad, 0, "%d seeds: every layout has each colour once per side and never matches on a row" % WIRES_SEEDS)
	assert_eq(unsolved, 0, "%d seeds: plugging each cable into its matching socket always solves the puzzle" % WIRES_SEEDS)
	assert_eq(wrong_done, 0, "a solved puzzle holds exactly five links")
	assert_true(seen_layouts.size() >= 10, "different seeds give different layouts")
	var random_bad := 0
	var random_layouts := {}
	for i in 20:
		wires.reset()
		if not wires.is_valid_layout():
			random_bad += 1
		random_layouts[_layout_text(wires)] = true
	assert_eq(random_bad, 0, "a random layout (seed 0) is valid too")
	assert_true(random_layouts.size() >= 2, "a random layout changes from reset to reset")
	wires.reset(5)
	var first: String = _layout_text(wires)
	wires.reset(5)
	assert_eq(_layout_text(wires), first, "the same seed gives the same layout")
	wires.reset(11)
	assert_eq([wires.links.size(), wires.holding, wires.locked, _ints(wires.free_plugs()), _ints(wires.free_ports())], [0, -1, false, [0, 1, 2, 3, 4], [0, 1, 2, 3, 4]], "a fresh layout has nothing plugged in and nothing in the hand")
	assert_eq(wires.status_text, "۰ از ۵ کابل وصل شد", "the status line counts in Persian digits")
	var distinct_colors := {}
	var distinct_sides := {}
	for id in wires.WIRE_COUNT:
		distinct_colors[wires.WIRE_COLORS[id]] = true
		distinct_sides[wires.WIRE_SIDES[id]] = true
	assert_eq([distinct_colors.size(), distinct_sides.size()], [5, 5], "five colours, each with its own marker shape")
	wires.queue_free()
	await process_frame


func _test_wires_plugging() -> void:
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	var rejected: Array = []
	var connected: Array = []
	wires.rejected.connect(func(plug: int, port: int) -> void: rejected.append([plug, port]))
	wires.connected.connect(func(plug: int, port: int) -> void: connected.append([plug, port]))
	# A wrong socket: the cable springs back, the socket flashes, a message.
	var wrong: int = _wrong_port(wires, 0)
	assert_eq([wires.try_connect(0, wrong), wires.links.size(), wires.holding], [false, 0, -1], "a wrong socket is refused and nothing is kept")
	assert_eq([rejected, wires.reject_port, wires.reject_left], [[[0, wrong]], wrong, wires.REJECT_FLASH_TIME], "a wrong socket sends rejected and flashes red")
	assert_eq(wires.status_text, wires.WRONG_TEXT, "a wrong socket says the colour does not match")
	wires.step(0.3)
	assert_true(absf(wires.reject_left - (wires.REJECT_FLASH_TIME - 0.3)) < 0.001, "the red flash counts down")
	wires.step(0.4)
	assert_eq([wires.reject_left, wires.reject_port], [0.0, -1], "the red flash ends by itself")
	# A matching socket stays.
	var match0: int = wires.matching_port(0)
	assert_eq([wires.try_connect(0, match0), wires.links.size(), wires.links.get(0, -1)], [true, 1, match0], "the matching socket keeps the cable")
	assert_eq([connected, wires.status_text], [[[0, match0]], "۱ از ۵ کابل وصل شد"], "connected is sent and the count goes up")
	assert_eq([wires.try_connect(0, _wrong_port(wires, 0)), wires.try_connect(1, match0), wires.links.size(), rejected.size()], [false, false, 1, 1], "a plugged cable and a taken socket cannot be used again (no red flash for that)")
	assert_eq([wires.pick(0), wires.pick(99), wires.pick(-1), wires.pick(1), wires.holding], [false, false, false, true, 1], "only a free cable can be picked up")
	assert_eq([_ints(wires.free_plugs()), wires.free_ports().has(match0)], [[1, 2, 3, 4], false], "plugged rows leave the free lists")
	assert_eq([wires.try_connect(9, 0), wires.try_connect(2, -1)], [false, false], "rows outside the columns are refused")
	# Solved: locked, one completed, and input is ignored until a reset.
	var done: Array = []
	wires.completed.connect(func() -> void: done.append(1))
	_solve_all(wires)
	assert_eq([wires.is_solved(), wires.locked, done.size(), wires.status_text], [true, true, 1, wires.DONE_TEXT], "five links solve the puzzle once and lock it")
	wires.handle_direction(Vector2i.DOWN)
	wires.activate()
	assert_eq([wires.pick(0), wires.try_connect(0, 0), wires.holding, done.size()], [false, false, -1, 1], "a solved puzzle ignores every further input")
	wires.reset(3)
	assert_eq([wires.locked, wires.links.size(), wires.is_valid_layout()], [false, 0, true], "a reset unlocks it with a fresh valid layout")
	wires.queue_free()
	await process_frame


func _test_wires_keyboard() -> void:
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	var rejected: Array = []
	var done: Array = []
	wires.rejected.connect(func(plug: int, port: int) -> void: rejected.append([plug, port]))
	wires.completed.connect(func() -> void: done.append(1))
	# Cable cursor.
	wires.handle_direction(Vector2i.DOWN)
	wires.handle_direction(Vector2i.DOWN)
	var at_two: int = wires.plug_cursor
	wires.handle_direction(Vector2i.UP)
	assert_eq([at_two, wires.plug_cursor], [2, 1], "up and down move the cable cursor")
	for i in 10:
		wires.handle_direction(Vector2i.UP)
	var top: int = wires.plug_cursor
	for i in 10:
		wires.handle_direction(Vector2i.DOWN)
	assert_eq([top, wires.plug_cursor], [0, 4], "the cursor stops at the first and the last row")
	# Lift, move over the sockets, put back.
	wires.plug_cursor = 2
	wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.holding, wires.port_cursor], [2, 0], "right lifts the cable and starts at the first free socket")
	wires.handle_direction(Vector2i.DOWN)
	var moved: int = wires.port_cursor
	wires.handle_direction(Vector2i.LEFT)
	assert_eq([moved, wires.holding, wires.links.size()], [1, -1, 0], "up and down move the socket cursor, left puts the cable back")
	# A wrong socket by keyboard.
	wires.plug_cursor = 0
	wires.handle_direction(Vector2i.RIGHT)
	_cursor_to_port(wires, _wrong_port(wires, 0))
	wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.links.size(), wires.holding, rejected.size()], [0, -1, 1], "a wrong socket by keyboard springs back and flashes")
	# The cursors skip rows that are taken.
	wires.plug_cursor = 0
	wires.handle_direction(Vector2i.RIGHT)
	_cursor_to_port(wires, wires.matching_port(0))
	wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.links.has(0), wires.plug_cursor], [true, 1], "a plugged cable moves the cursor to the next free cable")
	wires.plug_cursor = 1
	wires.handle_direction(Vector2i.RIGHT)
	_cursor_to_port(wires, wires.matching_port(1))
	wires.handle_direction(Vector2i.RIGHT)
	wires.handle_direction(Vector2i.UP)
	assert_eq([wires.links.keys(), wires.plug_cursor], [[0, 1], 2], "the cursor never goes back onto a plugged cable")
	wires.plug_cursor = 2
	wires.handle_direction(Vector2i.RIGHT)
	var port_rows: Array = []
	for i in 10:
		wires.handle_direction(Vector2i.UP)
	port_rows.append(wires.port_cursor)
	assert_eq([port_rows, wires.free_ports().has(wires.port_cursor)], [[wires.free_ports()[0]], true], "the socket cursor stays on free sockets")
	wires.handle_direction(Vector2i.LEFT)
	# Enter (ui_accept) works the same as right.
	wires.reset(7)
	rejected.clear()
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	wires._gui_input(accept)
	var lifted: int = wires.holding
	wires._gui_input(accept)
	assert_eq([lifted, wires.holding, wires.links.size() + rejected.size()], [0, -1, 1], "Enter lifts the cable and a second Enter plugs it in")
	# A whole puzzle with the keys only.
	wires.reset(9)
	done.clear()
	for plug in wires.WIRE_COUNT:
		wires.plug_cursor = plug
		wires.handle_direction(Vector2i.RIGHT)
		_cursor_to_port(wires, wires.matching_port(plug))
		wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.is_solved(), wires.locked, done.size(), wires.burn_state], [false, false, 0, wires.BURN_WAIT], "five cables plugged by keyboard wait for the burn: not solved yet (cc9)")
	_burn_through(wires)
	wires.handle_direction(Vector2i.RIGHT)
	_cursor_to_port(wires, wires.matching_port(wires.burn_plug))
	wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.is_solved(), wires.locked, done.size()], [true, true, 1], "the whole puzzle can be solved with the keyboard alone, the spare cable included")
	wires.queue_free()
	await process_frame


func _test_wires_mouse() -> void:
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	var rejected: Array = []
	wires.rejected.connect(func(plug: int, port: int) -> void: rejected.append([plug, port]))
	# Press a cable, drag, let go on its socket.
	_mouse_button(wires, wires.plug_pos(2), true)
	assert_eq([wires.holding, wires.plug_cursor], [2, 2], "pressing a cable takes it in the hand")
	_mouse_move(wires, wires.port_pos(wires.matching_port(2)) + Vector2(-30, 0))
	_mouse_button(wires, wires.port_pos(wires.matching_port(2)), false)
	assert_eq([wires.links.get(2, -1), wires.holding], [wires.matching_port(2), -1], "letting go on the matching socket plugs the cable in")
	# Drag to a wrong socket.
	var wrong: int = _wrong_port(wires, 3)
	_mouse_button(wires, wires.plug_pos(3), true)
	_mouse_move(wires, wires.port_pos(wrong))
	_mouse_button(wires, wires.port_pos(wrong), false)
	assert_eq([wires.links.has(3), wires.holding, rejected.size(), wires.reject_port], [false, -1, 1, wrong], "letting go on a wrong socket springs the cable back and flashes it")
	# Let go in the middle of nowhere after a real drag: the cable goes back.
	_mouse_button(wires, wires.plug_pos(3), true)
	_mouse_move(wires, Vector2(250, 190))
	_mouse_button(wires, Vector2(250, 190), false)
	assert_eq([wires.holding, wires.links.size()], [-1, 1], "letting go away from every socket puts the cable back")
	# Click mode: click the cable, then the socket.
	_mouse_button(wires, wires.plug_pos(4), true)
	_mouse_button(wires, wires.plug_pos(4), false)
	var after_click: int = wires.holding
	_mouse_button(wires, wires.port_pos(wires.matching_port(4)), true)
	_mouse_button(wires, wires.port_pos(wires.matching_port(4)), false)
	assert_eq([after_click, wires.links.get(4, -1), wires.holding], [4, wires.matching_port(4), -1], "a click on the cable keeps it in the hand, a click on its socket plugs it in")
	# Click mode: a click on empty space puts it back.
	_mouse_button(wires, wires.plug_pos(3), true)
	_mouse_button(wires, wires.plug_pos(3), false)
	_mouse_button(wires, Vector2(250, 190), true)
	_mouse_button(wires, Vector2(250, 190), false)
	assert_eq([wires.holding, wires.links.size()], [-1, 2], "clicking empty space with a cable in the hand puts it back")
	# A plugged cable cannot be picked up again; a press on nothing does nothing.
	_mouse_button(wires, wires.plug_pos(2), true)
	_mouse_button(wires, wires.plug_pos(2), false)
	_mouse_button(wires, Vector2(250, 190), true)
	_mouse_button(wires, Vector2(250, 190), false)
	assert_eq([wires.holding, wires.links.size()], [-1, 2], "a plugged cable stays plugged and an empty press does nothing")
	# Hit tests.
	assert_eq([wires.plug_at(wires.plug_pos(3)), wires.plug_at(wires.plug_pos(2)), wires.port_at(wires.port_pos(0) + Vector2(40, 0)), wires.plug_at(wires.plug_pos(3) + Vector2(0, 16))], [3, -1, -1, -1], "cable and socket hit tests (plugged rows and far points miss)")
	# The mouse works after the keyboard and the other way round.
	wires.reset(7)
	wires.plug_cursor = 1
	wires.handle_direction(Vector2i.RIGHT)
	_mouse_button(wires, wires.port_pos(wires.matching_port(1)), true)
	assert_eq([wires.links.get(1, -1), wires.holding], [wires.matching_port(1), -1], "a cable lifted with the keys is plugged in with a mouse click")
	# Locked: the mouse is ignored.
	_solve_all(wires)
	_mouse_button(wires, wires.plug_pos(0), true)
	assert_eq([wires.holding, wires.locked], [-1, true], "a solved puzzle ignores the mouse")
	wires.queue_free()
	await process_frame


func _test_wires_source() -> void:
	var wires: Control = _new_wires()
	await process_frame
	# Labels are explicit RTL; constants sit above the first function; no
	# global class_name; nothing shared knows the new scripts.
	var labels: Array = wires.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [1, 1], "the puzzle's one label (the status line) is explicit RTL")
	var src: String = FileAccess.get_file_as_string(WIRES_SCRIPT_PATH)
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const WIRE_COUNT", "const REJECT_FLASH_TIME", "const CLICK_SLOP", "const SHUFFLE_TRIES"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true, true], "the counts, times and tolerances are constants at the top of the file")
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
	assert_eq(leaks, 0, "no shared script references the new files")
	wires.queue_free()
	await process_frame


## ---- Part 2b: the wave puzzle and the message puzzle alone -------------
func _new_wave() -> Control:
	var wave: Control = WAVE_SCRIPT.new()
	root.add_child(wave)
	wave.size = WIRES_SIZE
	return wave


## Moves every knob onto its target with the keyboard only.
func _tune_by_keys(wave: Control) -> void:
	for knob in wave.KNOB_COUNT:
		var guard := 0
		while wave.values[knob] != wave.target[knob] and guard < 20:
			wave.handle_direction(Vector2i.RIGHT if wave.values[knob] < wave.target[knob] else Vector2i.LEFT)
			guard += 1
		if knob < wave.KNOB_COUNT - 1:
			wave.handle_direction(Vector2i.DOWN)


## A known puzzle: target on step 3 of all three knobs, all start on step 0.
func _set_known_wave(wave: Control) -> void:
	wave.reset(7)
	for knob in wave.KNOB_COUNT:
		wave.target[knob] = 3
		wave.values[knob] = 0


func _test_wave() -> void:
	var wave: Control = _new_wave()
	await process_frame
	var bad := 0
	var unsolved := 0
	var seen_targets := {}
	for seed_value in range(1, WAVE_SEEDS + 1):
		wave.reset(seed_value)
		if not wave.is_valid_layout():
			bad += 1
		seen_targets[str(wave.target)] = true
		var done: Array = []
		wave.completed.connect(func() -> void: done.append(1), CONNECT_ONE_SHOT)
		for knob in wave.KNOB_COUNT:
			wave.set_value(knob, wave.target[knob])
		wave.step(wave.LOCK_TIME + 0.3)
		if not wave.is_solved() or not wave.locked or done.size() != 1:
			unsolved += 1
	assert_eq(bad, 0, "%d seeds: every start and target is legal and no knob starts on its target" % WAVE_SEEDS)
	assert_eq(unsolved, 0, "%d seeds: moving each knob onto its target and waiting for the lock bar always solves the puzzle, once" % WAVE_SEEDS)
	assert_true(seen_targets.size() >= 10, "different seeds give different targets")
	wave.reset(5)
	var first: String = str(wave.target) + str(wave.values)
	wave.reset(5)
	assert_eq(str(wave.target) + str(wave.values), first, "the same seed gives the same puzzle")
	var random_bad := 0
	for i in 20:
		wave.reset()
		if not wave.is_valid_layout():
			random_bad += 1
	assert_eq(random_bad, 0, "a random puzzle (seed 0) is valid too")
	assert_eq([wave.KNOB_COUNT, wave.KNOB_LEVELS], [3, [7, 7, 7]], "three knobs of seven steps each")
	# A fresh puzzle.
	wave.reset(7)
	assert_eq([wave.selected, wave.locked, wave.matched_count(), wave.is_solved()], [0, false, 0, false], "a fresh puzzle starts on the first knob, unlocked and matching nothing")
	assert_eq(wave.status_text, "۰ از ۳ دستگیره روی موج هدفه", "the status line counts in Persian digits")
	# Setting a knob: it stops at the ends and sends `changed`.
	_set_known_wave(wave)
	var changes: Array = []
	wave.changed.connect(func() -> void: changes.append(1))
	assert_eq([wave.set_value(0, 99), wave.values[0], wave.set_value(0, -5), wave.values[0]], [true, 6, true, 0], "a step past either end stops at the end")
	assert_eq([wave.set_value(1, 99), wave.values[1], wave.set_value(1, -5), wave.values[1]], [true, 6, true, 0], "the second knob stops at its ends too")
	assert_eq([wave.set_value(3, 0), wave.set_value(-1, 0), wave.nudge(7, 1), changes.size()], [false, false, false, 4], "a knob that does not exist is refused and sends nothing")
	assert_eq([wave.set_value(2, 99), wave.values[2], wave.set_value(2, -5), wave.values[2]], [true, 6, true, 0], "the third knob stops at its ends too")
	# The signal strength follows the distance from the target.
	_set_known_wave(wave)
	assert_eq([wave.distance(), wave.signal_strength()], [9, 1.0 - 9.0 / float(wave.MAX_DISTANCE)], "the strength bar starts at the distance of the start from the target")
	wave.set_value(0, 3)
	assert_true(absf(wave.signal_strength() - (1.0 - 6.0 / float(wave.MAX_DISTANCE))) < 0.0001 and wave.matched_count() == 1, "a knob on its target brings the bar closer")
	wave.set_value(0, 6)
	assert_true(wave.signal_strength() < 1.0 - 6.0 / float(wave.MAX_DISTANCE), "moving it away makes the bar shorter again")
	wave.set_value(0, 3)
	wave.set_value(1, 3)
	wave.set_value(2, 3)
	assert_eq([wave.signal_strength(), wave.is_solved(), wave.locked, wave.status_text], [1.0, true, false, wave.LOCKING_TEXT], "all three on the target: full strength bar, but not locked yet")
	wave.step(wave.LOCK_TIME + 0.3)
	assert_eq([wave.locked, wave.status_text], [true, wave.DONE_TEXT], "the full lock bar locks the puzzle")
	# Keyboard.
	_set_known_wave(wave)
	wave.handle_direction(Vector2i.UP)
	assert_eq(wave.selected, 0, "up on the first knob stays on it")
	wave.handle_direction(Vector2i.RIGHT)
	assert_eq([wave.values[0], wave.values[1], wave.values[2]], [1, 0, 0], "right moves the chosen knob one step up and no other")
	wave.handle_direction(Vector2i.LEFT)
	wave.handle_direction(Vector2i.LEFT)
	assert_eq(wave.values[0], 0, "left moves it back and stops at the first step")
	wave.handle_direction(Vector2i.DOWN)
	assert_eq(wave.selected, 1, "down moves to the second knob")
	wave.handle_direction(Vector2i.RIGHT)
	assert_eq([wave.values[0], wave.values[1], wave.values[2]], [0, 1, 0], "right now moves the second knob")
	wave.handle_direction(Vector2i.DOWN)
	wave.handle_direction(Vector2i.DOWN)
	assert_eq(wave.selected, 2, "down stops at the third knob")
	wave.handle_direction(Vector2i.RIGHT)
	assert_eq([wave.values[0], wave.values[1], wave.values[2]], [0, 1, 1], "right now moves the third knob")
	wave.reset(7)
	var done_keys: Array = []
	wave.completed.connect(func() -> void: done_keys.append(1))
	_tune_by_keys(wave)
	assert_eq([wave.is_solved(), wave.locked, done_keys.size()], [true, false, 0], "tuning with the keyboard alone fills the lock bar but locks nothing yet")
	wave.step(wave.LOCK_TIME + 0.3)
	assert_eq([wave.is_solved(), wave.locked, done_keys.size(), wave.status_text], [true, true, 1, wave.DONE_TEXT], "after the lock bar is full the puzzle is solved once and locked")
	var frozen: String = str(wave.values)
	wave.handle_direction(Vector2i.LEFT)
	wave.handle_direction(Vector2i.UP)
	assert_eq([str(wave.values) == frozen, wave.set_value(0, 0), wave.nudge(0, 1), done_keys.size()], [true, false, false, 1], "a solved puzzle ignores every further input")
	wave.reset(3)
	assert_eq([wave.locked, wave.is_valid_layout(), wave.selected], [false, true, 0], "a reset unlocks it with a fresh valid puzzle")
	# The wave itself.
	var plain: Array[int] = [0, 0, 0]
	var other: Array[int] = [1, 2, 0]
	assert_true(absf(wave.wave_height(plain, 0.25) - wave.AMPLITUDE_STEP) < 0.001 and absf(wave.wave_height(other, 0.125) - 3.0 * wave.AMPLITUDE_STEP) < 0.001, "the wave is as high and as frequent as its frequency and amplitude steps say")
	# Mouse: a press puts the handle there, a drag follows, a release ends it.
	_set_known_wave(wave)
	var hit: Vector2 = wave.step_pos(1, 5)
	assert_eq([wave.knob_at(hit), wave.step_at(1, hit.x), wave.knob_at(Vector2(5, 5)), wave.step_at(0, -500.0), wave.step_at(0, 5000.0)], [1, 5, -1, 0, wave.KNOB_LEVELS[0] - 1], "a point maps to its knob and step, outside the knobs to none, far points to the ends")
	_mouse_button(wave, wave.step_pos(1, 5), true)
	assert_eq([wave.values[1], wave.selected], [5, 1], "a press on a knob puts its handle there and chooses it")
	_mouse_move(wave, wave.step_pos(1, 1))
	assert_eq(wave.values[1], 1, "dragging along the track follows the pointer")
	_mouse_button(wave, wave.step_pos(1, 1), false)
	_mouse_move(wave, wave.step_pos(1, 6))
	assert_eq(wave.values[1], 1, "after the release the pointer no longer moves the knob")
	var untouched: String = str(wave.values)
	_mouse_button(wave, Vector2(5, 5), true)
	assert_eq(str(wave.values) == untouched, true, "a press outside the knobs changes nothing")
	_mouse_button(wave, Vector2(5, 5), false)
	var done_mouse: Array = []
	wave.completed.connect(func() -> void: done_mouse.append(1))
	_mouse_button(wave, wave.step_pos(0, 3), true)
	_mouse_button(wave, wave.step_pos(0, 3), false)
	_mouse_button(wave, wave.step_pos(1, 3), true)
	_mouse_button(wave, wave.step_pos(1, 3), false)
	_mouse_button(wave, wave.step_pos(2, 3), true)
	_mouse_button(wave, wave.step_pos(2, 3), false)
	wave.step(wave.LOCK_TIME + 0.3)
	assert_eq([wave.is_solved(), wave.locked, done_mouse.size()], [true, true, 1], "the mouse alone solves it once")
	# Labels.
	var labels: Array = wave.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [6, 6], "the wave puzzle's labels (three names, strength caption, lock caption, status) are explicit RTL")
	wave.queue_free()
	await process_frame


func _new_compose() -> Control:
	var compose: Control = COMPOSE_SCRIPT.new()
	root.add_child(compose)
	compose.size = WIRES_SIZE
	return compose


## The place of ending `option` (0 = right) in the order of `row`.
func _slot_of(compose: Control, row: int, option: int) -> int:
	return (compose.orders[row] as Array).find(option)


## Chooses the right ending in every row.
func _fill_right(compose: Control) -> void:
	for row in compose.ROW_COUNT:
		compose.choose(row, compose.right_slot(row))


## Sends the message the way the player has to: two tries are cut by noise
## (a 1.5 s hold always reaches the cut), the third goes through.
func _send_all(compose: Control) -> void:
	for i in compose.ATTEMPTS - 1:
		compose.begin_hold()
		compose.step(compose.HOLD_TIME)
	compose.begin_hold()
	compose.step(compose.HOLD_TIME + 0.2)


func _key_event(pressed: bool) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = pressed
	return ev


func _test_compose() -> void:
	var compose: Control = _new_compose()
	var nav: Node2D = NAV_SCRIPT.new()
	# Many seeds and many display codes: the layout is always legal, the
	# display's code is always the right ending of the position row, the
	# wrong codes are wrong, and the message can always be sent.
	var bad_layouts := 0
	var never_sent := 0
	var code_gaps := 0
	var wrong_gaps := 0
	var shape_gaps := 0
	var zero_gaps := 0
	var places: Array = [{}, {}, {}]
	for seed_value in range(1, COMPOSE_SEEDS + 1):
		var code: String = nav.roll(seed_value)
		compose.set_sector_code(code)
		compose.reset(seed_value)
		if not compose.is_valid_layout():
			bad_layouts += 1
		for row in compose.ROW_COUNT:
			places[row][compose.right_slot(row)] = true
		var options: Array = compose.option_lists[compose.COORD_ROW]
		if options.size() != 4 or str(options[0]) != code:
			code_gaps += 1
		for i in options.size():
			for j in range(i + 1, options.size()):
				if options[i] == options[j]:
					wrong_gaps += 1
		for k in range(1, options.size()):
			var wrong_text: String = str(options[k])
			var diff := 0
			if wrong_text.length() != code.length() or wrong_text.find("-") != code.find("-"):
				shape_gaps += 1
			else:
				for p in code.length():
					if wrong_text[p] != code[p]:
						diff += 1
				if diff < 1 or diff > 2:
					shape_gaps += 1
			if wrong_text.begins_with("۰") or wrong_text.contains("-۰"):
				zero_gaps += 1
		var done: Array = []
		compose.completed.connect(func() -> void: done.append(1), CONNECT_ONE_SHOT)
		_fill_right(compose)
		_send_all(compose)
		if not compose.is_ready() or not compose.locked or done.size() != 1:
			never_sent += 1
	assert_eq([bad_layouts, never_sent], [0, 0], "every seed gives a legal layout and the message can be sent with it")
	assert_eq([code_gaps, wrong_gaps], [0, 0], "the display's code is always the right ending of the position row, with three different wrong codes beside it")
	assert_eq([shape_gaps, zero_gaps], [0, 0], "a wrong code differs from the right one by one digit or by two swapped digits, never starts a number with zero")
	assert_eq([places[0].size() > 1, places[1].size() > 1, places[2].size() > 1], [true, true, true], "the right ending of every row moves around between seeds")
	compose.set_sector_code("")
	compose.reset(7)
	assert_eq([compose.sector_code, compose.option_text(1, 0), compose.is_valid_layout()], [compose.DEFAULT_CODE, compose.DEFAULT_CODE, true], "with no display the message uses its fixed default code and stays solvable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var code_trouble := 0
	for sample in ["۴۷-۱۳", "۱۱-۱۱", "۹۹-۹۸", "۲۰-۰۲", "۱۰-۱۰"]:
		var wrongs: Array[String] = compose.wrong_codes(sample, rng)
		if wrongs.size() != 3 or wrongs.has(sample) or wrongs[0] == wrongs[1] or wrongs[0] == wrongs[2] or wrongs[1] == wrongs[2]:
			code_trouble += 1
	assert_eq(code_trouble, 0, "three different wrong codes are made for any code, even one with repeated digits")
	compose.set_sector_code("۵۵-۲۲")
	assert_eq([compose.option_text(1, 0), compose.rows_done(), compose.is_valid_layout()], ["۵۵-۲۲", 0, true], "a new display code gives a fresh puzzle that holds it")
	assert_eq([compose.HOLD_TIME, compose.ROW_COUNT, compose.ROW_OPTION_COUNTS, compose.ATTEMPTS, compose.CUT_MIN, compose.CUT_MAX], [1.5, 3, [3, 4, 3], 3, 0.4, 0.8], "three sentences (three, four and three endings), a 1.5 s hold, three tries")

	# The sentences, in the order of the story.
	compose.set_sector_code("")
	compose.reset(7)
	assert_eq([compose.rows_done(), compose.is_ready(), compose.cursor, compose.holding, compose.locked, compose.attempt, compose.status_text], [0, false, 0, false, false, 0, compose.START_TEXT], "a fresh puzzle has every blank empty and nothing held")
	assert_eq([compose.row_text(0), compose.row_text(1), compose.row_text(2)], ["سفینه‌ی ____ آسیب دیده.", "موقعیت ما: ____", "لطفاً تیم نجات رو روی کانال ____ بفرستید."], "the blank sentences: the ship's name, the position, the channel")
	assert_eq([compose.option_text(0, 0), compose.option_text(2, 0)], [compose.DEFAULT_NAME, STYLE_SCRIPT.fa(compose.DEFAULT_CHANNEL)], "with no transmitter and no antenna the right endings are the default name and the default channel")
	assert_eq([compose.choose(5, 0), compose.choose(0, 3), compose.choose(0, -1), compose.choose(1, 4)], [false, false, false, false], "rows and places that do not exist are refused")
	var wrong_events: Array = []
	var sent: Array = []
	var cut_events: Array = []
	compose.wrong_picked.connect(func(row: int, slot: int) -> void: wrong_events.append([row, slot]))
	compose.completed.connect(func() -> void: sent.append(1))
	compose.attempt_cut.connect(func(number: int) -> void: cut_events.append(number))
	var wrong_slot: int = _slot_of(compose, 0, 1)
	assert_eq([compose.choose(0, wrong_slot), compose.mark_at(0, wrong_slot), compose.row_done(0), compose.status_text], [false, compose.MARK_WRONG, false, compose.WRONG_NAME_TEXT], "a wrong ending turns red, the sentence stays blank and it says to look at the transmitter")
	assert_eq([wrong_events, compose.choose(0, wrong_slot), wrong_events.size()], [[[0, wrong_slot]], false, 1], "a red ending cannot be chosen again and says nothing twice")
	assert_eq(compose.row_text(0), "سفینه‌ی ____ آسیب دیده.", "a wrong ending never fills the blank")
	var right_slot: int = compose.right_slot(0)
	assert_eq([compose.choose(0, right_slot), compose.mark_at(0, right_slot), compose.row_done(0), compose.rows_done()], [true, compose.MARK_RIGHT, true, 1], "the right ending turns green and closes the sentence")
	assert_eq(compose.row_text(0), "سفینه‌ی ORION آسیب دیده.", "the blank shows the right ending")
	var other_slot: int = _slot_of(compose, 0, 2)
	assert_eq([compose.choose(0, other_slot), compose.mark_at(0, other_slot)], [false, compose.MARK_NONE], "a finished sentence takes no more choices")
	var wrong_code_slot: int = _slot_of(compose, 1, 1)
	assert_eq([compose.choose(1, wrong_code_slot), compose.status_text, compose.row_done(1), compose.mark_at(1, wrong_code_slot)], [false, "با نمایشگر ناوبری نمی‌خونه", false, compose.MARK_WRONG], "a wrong coordinate says it does not match the navigation display")
	assert_eq([compose.is_ready(), compose.begin_hold(), compose.holding, compose.cursor, compose.status_text], [false, false, false, compose.SEND_STOP, compose.NOT_READY_TEXT], "the send button does nothing while a sentence is not right")
	compose.choose(1, compose.right_slot(1))
	compose.choose(2, _slot_of(compose, 2, 1))
	assert_eq(compose.status_text, compose.WRONG_CHANNEL_TEXT, "a wrong channel says to look at the antenna")
	compose.choose(2, compose.right_slot(2))
	assert_eq([compose.is_ready(), compose.status_text, compose.rows_done()], [true, "تلاش ۱ از ۳ — ارسال رو نگه دار", 3], "three right sentences wake the send button and say which try is next (wrong tries on the way do not matter)")

	# The send button: three tries, the first two are cut by noise.
	assert_eq([compose.begin_hold(), compose.holding, compose.status_text], [true, true, "تلاش ۱ از ۳ — نگه دار…"], "the ready send button can be held, the status shows the try")
	compose.step(0.5)
	assert_true(compose.holding and absf(compose.hold_time - 0.5) < 0.001, "the bar fills while the button is held")
	compose.end_hold()
	assert_eq([compose.holding, compose.hold_time, compose.attempt, compose.status_text], [false, 0.0, 0, "تلاش ۱ از ۳ — ارسال رو نگه دار"], "letting go early empties the bar and does not count as a try")
	compose.step(compose.HOLD_TIME * 2.0)
	assert_eq([sent.size(), compose.locked, cut_events.size()], [0, false, 0], "nothing is sent or cut after a release")
	compose.cuts[0] = 0.45
	compose.cuts[1] = 0.45
	compose.begin_hold()
	compose.step(compose.HOLD_TIME)
	assert_eq([compose.attempt, compose.holding, compose.hold_time, compose.status_text, cut_events, sent.size(), compose.locked], [1, false, 0.0, compose.CUT_TEXT, [0], 0, false], "the first try is cut by noise: the bar empties, it says so and nothing is sent")
	assert_eq([compose.begin_hold(), compose.hold_time, compose.attempt_text(), compose.status_text], [true, 0.0, "تلاش ۲ از ۳", "تلاش ۲ از ۳ — نگه دار…"], "the next try starts from zero and shows its number")
	compose.step(compose.HOLD_TIME)
	assert_eq([compose.attempt, cut_events, sent.size(), compose.locked, compose.status_text], [2, [0, 1], 0, false, compose.CUT_TEXT], "the second try is cut too, still without a penalty")
	compose.begin_hold()
	compose.step(compose.HOLD_TIME - 0.1)
	assert_eq([sent.size(), compose.locked, compose.holding, compose.attempt_text()], [0, false, true, "تلاش ۳ از ۳"], "the third try is not cut: an almost full bar has sent nothing yet")
	compose.step(0.3)
	assert_eq([sent.size(), compose.locked, compose.holding, compose.status_text, compose.attempt, cut_events.size()], [1, true, false, compose.SENT_TEXT, 2, 2], "the full bar of the third try sends the message once and locks the puzzle")
	var lines: PackedStringArray = compose.message_text().split("\n")
	var expected := ""
	for row in compose.ROW_COUNT:
		expected += "%s %s%s" % [compose.ROWS[row]["start"], compose.option_text(row, 0), compose.ROWS[row]["tail"]] + ("\n" if row < compose.ROW_COUNT - 1 else "")
	assert_eq([compose.message_text(), lines.size(), lines[0].begins_with("سفینه"), lines[1], lines[2].begins_with("لطفاً")], [expected, 3, true, "موقعیت ما: %s" % compose.option_text(1, 0), true], "the sent message is the three right sentences, one per line: ship, position, request")
	var frozen: String = str(compose.marks) + str(compose.option_cursor)
	compose.handle_direction(Vector2i.RIGHT)
	compose.activate()
	assert_eq([compose.choose(0, 0), compose.begin_hold(), str(compose.marks) + str(compose.option_cursor) == frozen, sent.size()], [false, false, true, 1], "a sent message ignores every further input")

	# The noise cuts at a point between 40% and 80% of the bar.
	var bad_cuts := 0
	var cut_points := {}
	for seed_value in range(1, COMPOSE_SEEDS + 1):
		compose.reset(seed_value)
		_fill_right(compose)
		var drawn: float = compose.cuts[0]
		cut_points[int(drawn * 100.0)] = true
		compose.begin_hold()
		var before := 0.0
		var guard := 0
		while compose.holding and guard < 30:
			before = compose.hold_time
			compose.step(0.1)
			guard += 1
		if compose.attempt != 1 or drawn < compose.CUT_MIN or drawn > compose.CUT_MAX or before / compose.HOLD_TIME >= drawn or (before + 0.1) / compose.HOLD_TIME < drawn - 0.0001:
			bad_cuts += 1
	assert_eq(bad_cuts, 0, "the first try is cut when the bar passes its cut point, and that point is always between 40% and 80%")
	assert_true(cut_points.size() > 1, "the cut point is different from seed to seed")

	# The AI's warning blinks in the status line while the button is held.
	compose.reset(7)
	_fill_right(compose)
	compose.cuts[0] = 0.99
	compose.step(2.0)
	assert_eq([compose.warn_count, compose.warn_visible], [0, false], "nothing blinks while the button is not held")
	compose.begin_hold()
	compose.step(0.35)
	assert_eq([compose.warn_visible, compose.status_text, compose.warn_count, compose.holding], [true, "اگه می‌خوای انسان‌ها در امان بمونن، پیام رو نفرست.", 1, true], "after a moment the AI's warning shows in the status line; holding on is the player's choice")
	assert_true([STYLE_SCRIPT.RED, STYLE_SCRIPT.AMBER, Color.WHITE].has(compose.status_color), "the warning glitches between red, amber and white")
	compose.step(0.25)
	assert_eq([compose.warn_visible, compose.status_text], [false, "تلاش ۱ از ۳ — نگه دار…"], "between two warnings the line shows the try again")
	compose.step(0.15)
	assert_eq([compose.warn_visible, compose.warn_count], [true, 2], "the warning comes back")
	compose.step(0.65)
	assert_eq([compose.warn_count, compose.attempt, compose.holding], [3, 0, true], "the warning blinks once every half second (three times in 1.4 seconds) and is no attempt")
	compose.end_hold()
	assert_eq([compose.warn_visible, compose.status_text], [false, "تلاش ۱ از ۳ — ارسال رو نگه دار"], "letting go stops the warning")

	# The keyboard.
	compose.reset(7)
	compose.cuts[0] = 0.45
	compose.cuts[1] = 0.45
	compose.handle_direction(Vector2i.DOWN)
	assert_eq(compose.cursor, 1, "down moves to the next sentence")
	for i in 5:
		compose.handle_direction(Vector2i.DOWN)
	assert_eq(compose.cursor, compose.SEND_STOP, "down stops on the send button")
	compose.handle_direction(Vector2i.RIGHT)
	compose.handle_direction(Vector2i.LEFT)
	assert_eq(_ints(compose.option_cursor), [0, 0, 0], "left and right do nothing on the send button")
	compose.handle_direction(Vector2i.UP)
	assert_eq(compose.cursor, compose.SEND_STOP - 1, "up leaves the send button")
	compose.cursor = 1
	for i in 6:
		compose.handle_direction(Vector2i.RIGHT)
	assert_eq(compose.option_cursor[1], 3, "the position row has four endings: right stops at the fourth")
	compose.cursor = 0
	compose.handle_direction(Vector2i.UP)
	assert_eq(compose.cursor, 0, "up on the first sentence stays on it")
	compose.handle_direction(Vector2i.RIGHT)
	assert_eq(compose.option_cursor[0], 1, "right moves over to the next ending")
	compose.handle_direction(Vector2i.RIGHT)
	compose.handle_direction(Vector2i.RIGHT)
	assert_eq(compose.option_cursor[0], 2, "right stops at the last ending")
	compose.handle_direction(Vector2i.LEFT)
	assert_eq(compose.option_cursor[0], 1, "left moves back")
	compose.activate()
	assert_eq(compose.mark_at(0, 1) != compose.MARK_NONE, true, "Enter or Space chooses the ending under the cursor")
	for row in compose.ROW_COUNT:
		compose.cursor = row
		compose.option_cursor[row] = compose.right_slot(row)
		compose.activate()
	assert_eq(compose.is_ready(), true, "choosing the right ending with the keyboard in every row wakes the send button")
	compose.cursor = compose.SEND_STOP
	compose._gui_input(_key_event(true))
	assert_eq(compose.holding, true, "Enter or Space pressed on the send button starts holding")
	compose.step(0.4)
	compose._gui_input(_key_event(false))
	assert_eq([compose.holding, compose.hold_time, compose.attempt], [false, 0.0, 0], "the key released lets go")
	for i in compose.ATTEMPTS - 1:
		compose._gui_input(_key_event(true))
		compose.step(compose.HOLD_TIME)
	assert_eq([compose.attempt, compose.locked], [2, false], "the key held twice for the whole time is cut twice")
	compose._gui_input(_key_event(true))
	compose.step(compose.HOLD_TIME + 0.2)
	assert_eq(compose.locked, true, "the key held on the send button for the whole third try sends the message")

	# The mouse.
	compose.reset(7)
	compose.cuts[0] = 0.45
	compose.cuts[1] = 0.45
	assert_eq([compose.option_at(compose.option_rect(1, 2).get_center()), compose.option_at(compose.option_rect(1, 3).get_center()), compose.option_at(Vector2(1, 1))], [Vector2i(1, 2), Vector2i(1, 3), Vector2i(-1, -1)], "a point maps to its ending or to nothing (the position row has four)")
	var wrong_click: int = _slot_of(compose, 0, 1)
	_mouse_button(compose, compose.option_rect(0, wrong_click).get_center(), true)
	_mouse_button(compose, compose.option_rect(0, wrong_click).get_center(), false)
	assert_eq([compose.mark_at(0, wrong_click), compose.cursor, compose.option_cursor[0]], [compose.MARK_WRONG, 0, wrong_click], "a click on a wrong ending turns it red")
	for row in compose.ROW_COUNT:
		_mouse_button(compose, compose.option_rect(row, compose.right_slot(row)).get_center(), true)
		_mouse_button(compose, compose.option_rect(row, compose.right_slot(row)).get_center(), false)
	assert_eq([compose.rows_done(), compose.is_ready()], [3, true], "clicking the right ending in every row wakes the send button")
	_mouse_button(compose, compose.send_rect().get_center(), true)
	compose.step(0.5)
	_mouse_button(compose, Vector2(1, 1), false)
	assert_eq([compose.holding, compose.hold_time, compose.attempt], [false, 0.0, 0], "a mouse release anywhere lets go of the send button")
	for i in compose.ATTEMPTS - 1:
		_mouse_button(compose, compose.send_rect().get_center(), true)
		compose.step(compose.HOLD_TIME)
	assert_eq([compose.attempt, compose.locked], [2, false], "the mouse held twice for the whole time is cut twice")
	_mouse_button(compose, compose.send_rect().get_center(), true)
	compose.step(compose.HOLD_TIME + 0.2)
	assert_eq(compose.locked, true, "the mouse held on the send button for the whole third try sends the message")
	compose.reset(3)
	_mouse_button(compose, compose.send_rect().get_center(), true)
	assert_eq([compose.locked, compose.holding, compose.status_text, compose.is_valid_layout()], [false, false, compose.NOT_READY_TEXT, true], "a reset unlocks it and a click on the send button too early only says so")
	_mouse_button(compose, compose.send_rect().get_center(), false)

	# Words: the technician talks like a person, in short sentences.
	var forbidden_hits := 0
	var longest := 0
	var texts: Array = [compose.NOTE_TEXT]
	for row in compose.ROWS:
		texts.append(str(row["start"]))
		for ending in row["options"]:
			texts.append(str(ending))
			longest = maxi(longest, (str(row["start"]) + " " + str(ending)).length())
	for line in lines:
		longest = maxi(longest, line.length())
	for text in texts:
		for word in FORBIDDEN_WORDS:
			if str(text).contains(word):
				forbidden_hits += 1
	assert_eq(forbidden_hits, 0, "the note and the sentences use no office, technical or robot words")
	assert_true(longest <= MAX_SENTENCE_LENGTH, "every sentence stays short (%d letters at most)" % MAX_SENTENCE_LENGTH)
	assert_eq(compose.NOTE_TEXT, "فقط یادمه: اسم سفینه رو فرستنده‌ست، مختصات رو نمایشگر ناوبری و کانال رو آنتن.", "the technician's note says where each fact is: the name on the transmitter, the coordinates on the display, the channel on the antenna")
	var labels: Array = compose.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [16, 16], "the message puzzle's labels (note, three sentences, ten endings, send, status) are explicit RTL")
	compose.queue_free()
	nav.free()
	await process_frame


## Source rules for the cc2 files: constants above the first function,
## every Label explicit RTL, the three panels built on the base panel.
func _test_cc2_source() -> void:
	var wave_src: String = FileAccess.get_file_as_string(WAVE_SCRIPT_PATH)
	var compose_src: String = FileAccess.get_file_as_string(COMPOSE_SCRIPT_PATH)
	var on_top: Array = []
	for pair in [[wave_src, "const KNOB_LEVELS"], [wave_src, "const AMPLITUDE_STEP"], [wave_src, "const MAX_DISTANCE"], [compose_src, "const HOLD_TIME"], [compose_src, "const ROWS"], [compose_src, "const MARK_WRONG"]]:
		var src: String = pair[0]
		var at: int = src.find(pair[1])
		on_top.append(at >= 0 and at < src.find("\nfunc "))
	assert_eq(on_top, [true, true, true, true, true, true], "the knob steps, the wave sizes, the hold time and the sentences are constants at the top of the files")
	var rtl_gaps := 0
	for script_name in ["panel_command_center", "wave_command_center", "compose_command_center", "style_command_center", "wires_command_center", "popup_command_center"]:
		var text: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/%s.gd" % script_name)
		if text.count("Label.new()") != text.count("text_direction = Control.TEXT_DIRECTION_RTL"):
			rtl_gaps += 1
	assert_eq(rtl_gaps, 0, "in the panel base, the popup, the style and the puzzles each Label made in code is set to explicit RTL")
	var base_users := 0
	for script_path in ["antenna_command_center", "message_command_center", "nav_display_command_center", "archive_command_center"]:
		var text: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/%s.gd" % script_path)
		if text.contains("extends \"res://scripts/levels/rooms/command_center/panel_command_center.gd\""):
			base_users += 1
	assert_eq(base_users, 4, "the antenna panel, the message console, the display and the archive extend the module's own panel base")
	var scene_gaps := 0
	for scene_name in ["antenna", "message", "nav_display", "archive"]:
		var scene_text: String = FileAccess.get_file_as_string("res://scenes/levels/rooms/command_center/%s_command_center.tscn" % scene_name)
		if not scene_text.contains("res://scripts/levels/rooms/command_center/%s_command_center.gd" % scene_name):
			scene_gaps += 1
	assert_eq(scene_gaps, 0, "each new scene points at its own script")


## ---- Part 3: the popup base -----------------------------------------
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


func _walk(player: CharacterBody2D, action: String, frames: int) -> void:
	player.velocity = Vector2.ZERO
	Input.action_press(action)
	for i in frames:
		await physics_frame
	Input.action_release(action)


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
	# a dim that swallows mouse clicks, hidden until opened, a frame that
	# fits the 640x360 screen.
	assert_true(popup.layer > 1, "popup layer is above the HUD")
	assert_eq(popup.process_mode, Node.PROCESS_MODE_ALWAYS, "popup keeps processing while the tree is paused")
	var labels: Array = popup.find_children("*", "Label", true, false)
	var rtl := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
	assert_eq([labels.size(), rtl], [4, 4], "popup title, step, hint and solved labels are explicit RTL")
	assert_eq((popup.find_child("Dim", true, false) as Control).mouse_filter, Control.MOUSE_FILTER_STOP, "popup dim blocks mouse clicks")
	assert_eq(popup.visible, false, "popup starts hidden")
	assert_true(popup.FRAME_SIZE.x <= 640.0 and popup.FRAME_SIZE.y <= 360.0 and popup.FRAME_SIZE.x >= 440.0, "the popup frame fits the 640x360 screen")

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
		if FileAccess.get_file_as_string(script_path).contains("popup_command_center"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the popup")
	assert_eq(FileAccess.get_file_as_string(POPUP_SCRIPT_PATH).contains("KEY_QUOTELEFT"), false, "the popup has no trial key")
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
func _test_flow() -> void:
	# A stray player that comes first in the "player" group, like the ones
	# a cached level leaves behind in a full test run: the panel must still
	# be wired to the player of its own scene.
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var panel: Node2D = room.get_node("Transmitter")
	var hud: CanvasLayer = play.get_node("HUD")
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq([panel.is_solved, panel.popup == null, play.mission.puzzles_solved], [false, true, 0], "the panel starts unsolved with no popup built")
	assert_eq(hud.objective_label.text, play.mission.current_text(), "the HUD shows the mission's objective line")
	assert_eq(play.mission.current_text(), "هدف: ارسال پیام اضطراری (0/3)", "the objective line speaks about the emergency message")

	# E opens the popup with the cables inside.
	player.global_position = panel.global_position + Vector2(0, 30)
	panel.interact()
	var popup: CanvasLayer = panel.popup
	assert_true(popup != null and popup.is_open and paused, "E opens the popup and the game freezes")
	assert_eq(popup.current_title, panel.POPUP_TITLE, "the popup carries the puzzle title")
	var popup_labels: Array = popup.find_children("*", "Label", true, false)
	var popup_rtl := 0
	for l in popup_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			popup_rtl += 1
	assert_eq([popup_labels.size(), popup_rtl], [5, 5], "every label of the open puzzle is explicit RTL")
	var puzzle: Control = panel.wires
	assert_eq(puzzle.get_parent(), popup.content, "the cables live inside the popup content")
	assert_eq([puzzle.is_valid_layout(), puzzle.links.size(), puzzle.is_solved()], [true, 0, false], "the puzzle starts valid, empty and unsolved")
	assert_eq(panel.open_puzzle(), false, "a second open while the popup is open is refused")

	# Closing without solving: nothing counts, the next layout is fresh.
	puzzle.try_connect(0, puzzle.matching_port(0))
	popup.close()
	assert_eq([popup.is_open, paused, puzzle.links.size(), panel.is_solved, play.mission.puzzles_solved], [false, false, 0, false, 0], "an unsolved close unplugs everything and counts nothing")
	panel.interact()
	assert_eq([popup.is_open, puzzle.is_valid_layout()], [true, true], "opening again gives a fresh valid layout")

	# Solve it: nothing is counted until the confirmation ends.
	var solved_signals: Array = []
	panel.solved.connect(func() -> void: solved_signals.append(1))
	_solve_all(puzzle)
	assert_eq([puzzle.is_solved(), popup.is_confirming()], [true, true], "the last cable starts the confirmation")
	assert_eq([panel.is_solved, play.mission.puzzles_solved, solved_signals.size()], [false, 0, 0], "nothing is counted before the confirmation ends")
	popup.step(1.0)
	assert_eq([popup.is_open, panel.is_solved, paused], [false, true, false], "the solved popup closes and the game runs")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved, solved_signals.size()], [1, 1, 1], "the wiring and the mission count one solved puzzle, once")
	assert_eq(play.mission.current_text(), "هدف: ارسال پیام اضطراری (1/3)", "the mission text shows 1/3")
	assert_eq(hud.objective_label.text, play.mission.current_text(), "the HUD objective follows the mission")
	assert_eq(hud.message_label.text, panel.solved_message, "the HUD tells the player the transmitter is fixed")
	assert_true(hud.puzzles_label.text.contains("1/3"), "the HUD counts the solved puzzle")
	assert_eq(panel.get_node("Light").color, panel.LIGHT_ON_COLOR, "the panel's light turns green")
	assert_eq([panel.interact_label, hud.is_in_group("hud")], [panel.SOLVED_LABEL, true], "the solved panel changes its prompt and the HUD is in group hud")
	panel.interact()
	assert_eq([popup.is_open, panel.message, play.mission.puzzles_solved], [false, panel.NAME_TEXT % "ORION", 1], "a solved transmitter reads the ship's name on its body aloud and counts nothing again")
	stray.queue_free()
	await _free_play(play)


## The whole chain through the real wiring: transmitter -> antenna ->
## message, the forced order, the HUD, the mission and the display.
func _test_chain() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var hud: CanvasLayer = play.get_node("HUD")
	var mission: Node = play.mission
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var display: Node2D = room.get_node("NavDisplay")
	var completed: Array = []
	var sent: Array = []
	var objectives: Array = []
	var events: Array = []
	mission.mission_completed.connect(func() -> void: completed.append(1))
	mission.objective_completed.connect(func(id: String) -> void: objectives.append(id))
	room.signal_sent.connect(func() -> void: sent.append(1))
	message.solved.connect(func() -> void: events.append("solved"))
	message.signal_sent.connect(func() -> void: events.append("signal_sent"))
	assert_eq([antenna.is_unlocked(), message.is_unlocked(), room.message_sent], [false, false, false], "at the start the antenna and the message console are both shut")
	# The order is forced: nothing but the transmitter opens first.
	antenna.interact()
	assert_eq([antenna.popup == null, antenna.open_puzzle(), antenna.message, hud.message_label.text], [true, false, antenna.LOCKED_TEXT, antenna.LOCKED_TEXT], "the antenna panel says the transmitter comes first and opens nothing")
	message.interact()
	assert_eq([message.popup == null, message.open_puzzle(), message.message, hud.message_label.text], [true, false, message.LOCKED_TEXT, message.LOCKED_TEXT], "the message console says the transmitter is not ready and opens nothing")
	# The display only speaks.
	display.interact()
	var shown_text: String = hud.message_label.text
	assert_eq([shown_text, shown_text.contains(display.AI_MESSAGE), shown_text.contains("پیام را ارسال نکن"), shown_text.contains(display.AI_MESSAGE.substr(display.AI_MESSAGE.length() - 7)), shown_text.ends_with(STYLE_SCRIPT.ltr(display.sector_code))], [display.display_text(), true, true, true, true], "the display shows the AI's last message (do not send it, cut off with [قطع شد]) and the ship's position")
	display.interact()
	assert_eq([hud.message_label.text, mission.puzzles_solved, display.is_in_group("puzzles")], [display.display_text(), 0, false], "the message repeats and the display counts as no puzzle")
	# Puzzle 1.
	transmitter.interact()
	_solve_all(transmitter.wires)
	transmitter.popup.step(1.0)
	assert_eq([transmitter.is_solved, antenna.is_unlocked(), message.is_unlocked(), mission.puzzles_solved], [true, true, false, 1], "the transmitter opens the antenna but not the message console")
	message.interact()
	assert_eq([message.popup == null, message.message], [true, message.LOCKED_TEXT], "the message console stays shut until the antenna is tuned")
	# Puzzle 2.
	antenna.interact()
	var popup: CanvasLayer = antenna.popup
	var wave: Control = antenna.puzzle
	assert_eq([popup != null and popup.is_open, paused, popup.current_title, wave.get_parent() == popup.content], [true, true, antenna.POPUP_TITLE, true], "E opens the antenna popup with the wave puzzle inside and the game freezes")
	var popup_labels: Array = popup.find_children("*", "Label", true, false)
	var popup_rtl := 0
	for l in popup_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			popup_rtl += 1
	assert_eq([popup_labels.size(), popup_rtl], [10, 10], "every label of the open antenna puzzle is explicit RTL")
	popup.direction_pressed.emit(Vector2i.DOWN)
	assert_eq([wave.selected, wave.is_valid_layout()], [1, true], "the popup's arrow keys reach the wave puzzle")
	wave.set_value(0, wave.target[0])
	popup.close()
	assert_eq([popup.is_open, paused, wave.matched_count(), wave.is_valid_layout(), antenna.is_solved, mission.puzzles_solved], [false, false, 0, true, false, 1], "closing the antenna popup unsolved gives a fresh puzzle and counts nothing")
	antenna.interact()
	for knob in wave.KNOB_COUNT:
		wave.set_value(knob, wave.target[knob])
	assert_eq([wave.is_solved(), wave.locked, popup.is_confirming()], [true, false, false], "three knobs on the target only fill the lock bar: no confirmation yet")
	wave.step(wave.LOCK_TIME + 0.3)
	assert_eq([wave.locked, popup.is_confirming(), antenna.is_solved, mission.puzzles_solved], [true, true, false, 1], "the full lock bar starts the confirmation, nothing is counted yet")
	popup.step(1.0)
	assert_eq([popup.is_open, antenna.is_solved, paused, play.wiring.puzzles_solved(), mission.puzzles_solved], [false, true, false, 2, 2], "the confirmed antenna is counted once by the wiring and the mission")
	assert_eq([hud.message_label.text, antenna.solved_message, hud.objective_label.text, antenna.get_node("Light").color, antenna.interact_label], ["آنتن تنظیم شد! حالا پیام رو بفرست.", "آنتن تنظیم شد! حالا پیام رو بفرست.", "هدف: ارسال پیام اضطراری (2/3)", antenna.LIGHT_ON_COLOR, antenna.SOLVED_LABEL], "the HUD tells the antenna is tuned, the light turns green and the prompt changes")
	assert_eq([mission.is_complete, completed.size(), message.is_unlocked()], [false, 0, true], "after two puzzles the mission is not complete and the message console is open")
	antenna.interact()
	assert_eq([antenna.message, popup.is_open, mission.puzzles_solved], [antenna.CHANNEL_TEXT % STYLE_SCRIPT.fa(antenna.channel), false, 2], "a tuned antenna says which channel is on and counts nothing again")
	# Puzzle 3.
	message.interact()
	var message_popup: CanvasLayer = message.popup
	var compose: Control = message.puzzle
	assert_eq([message_popup != null and message_popup.is_open, paused, message_popup.current_title, compose.get_parent() == message_popup.content], [true, true, message.POPUP_TITLE, true], "E opens the message popup with the sentences inside and the game freezes")
	var message_labels: Array = message_popup.find_children("*", "Label", true, false)
	var message_rtl := 0
	for l in message_labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			message_rtl += 1
	assert_eq([message_labels.size(), message_rtl], [20, 20], "every label of the open message puzzle is explicit RTL")
	message_popup.direction_pressed.emit(Vector2i.RIGHT)
	assert_eq(compose.option_cursor[0], 1, "the popup's arrow keys reach the message puzzle")
	compose.choose(0, compose.right_slot(0))
	message_popup.close()
	assert_eq([compose.rows_done(), compose.is_valid_layout(), message.is_solved, mission.puzzles_solved], [0, true, false, 2], "closing the message popup unsolved empties every sentence and counts nothing")
	message.interact()
	assert_eq(compose.begin_hold(), false, "the send button does nothing in a fresh message puzzle")
	_fill_right(compose)
	_send_all(compose)
	assert_eq([compose.locked, message_popup.is_confirming(), message.is_solved, mission.puzzles_solved, completed.size(), sent.size()], [true, true, false, 2, 0, 0], "the right message sent on the third try starts the confirmation, nothing is counted yet")
	message_popup.step(1.0)
	assert_eq([message.is_solved, paused, play.wiring.puzzles_solved(), mission.puzzles_solved, room.message_sent], [true, false, 3, 3, true], "the third puzzle is counted and the room knows the message went out")
	assert_eq([mission.is_complete, mission.current_stage(), completed.size(), sent.size(), objectives], [true, 3, 1, 1, ["puzzles"]], "the mission completes once, the room sends signal_sent once")
	assert_eq(events, ["solved", "signal_sent"], "the console says solved first and signal_sent after it")
	assert_eq([mission.current_text(), hud.objective_label.text, hud.message_label.text], [OBJECTIVE_SENT % 0, OBJECTIVE_SENT % 0, message.solved_message], "the HUD says the message was sent and asks for the archive (0/3)")
	assert_eq(message.solved_message, "پیام ارسال شد! حالا فقط باید منتظر بمونیم.", "the success text is hopeful and plain: it hints at nothing")
	assert_eq([hud.puzzles_label.text.contains("3/3"), message.get_node("Light").color, message.interact_label], [true, message.LIGHT_ON_COLOR, message.SOLVED_LABEL], "the HUD counts three puzzles and the console changes")
	var ticks: Array = []
	for row in mission.get_objectives():
		ticks.append(row["done"])
	assert_eq(ticks, [true, true, true], "the destiny board ticks all three rows")
	message.interact()
	assert_eq([message.message, message_popup.is_open, mission.puzzles_solved, completed.size()], [message.DONE_TEXT, false, 3, 1], "a sent message only says so and counts nothing again")
	assert_eq(_count_in_subtree("win", play), 0, "the room adds no win screen of its own")
	display.interact()
	assert_eq(hud.message_label.text, display.display_text(), "the display still says the same after the message")
	await _free_play(play)


## ---- Part 4e (cc6): the navigation display's code and the message ----------
func _test_nav_code() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var hud: CanvasLayer = play.get_node("HUD")
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var display: Node2D = room.get_node("NavDisplay")
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var code: String = display.sector_code
	var shape_ok: bool = code.length() == 5 and code[2] == "-" and digits.contains(code[0]) and digits.contains(code[1]) and digits.contains(code[3]) and digits.contains(code[4]) and code[0] != "۰" and code[3] != "۰"
	assert_true(shape_ok, "the display has a code like ۴۷-۱۳ (two numbers in Persian digits)")
	var same_seed_gaps := 0
	var seen := {}
	for seed_value in range(1, 21):
		var first: String = display.roll(seed_value)
		if display.roll(seed_value) != first or display.sector_code != first:
			same_seed_gaps += 1
		seen[first] = true
	assert_eq(same_seed_gaps, 0, "the same seed gives the same code")
	assert_true(seen.size() > 1, "different seeds give different codes")
	display.roll(11)
	code = display.sector_code
	# E shows the AI's last message, then the position on its own line.
	display.interact()
	var shown: String = hud.message_label.text
	var shown_lines: PackedStringArray = shown.split("\n")
	assert_eq([shown, shown_lines.size(), shown_lines[0], shown_lines[1], shown_lines[2]], [display.display_text(), 3, "آخرین پیام ثبت‌شده‌ی هوش مصنوعی:", display.AI_MESSAGE, "موقعیت سفینه: %s" % STYLE_SCRIPT.ltr(code)], "E shows the AI's last message and, on its own line, the ship's position")
	display.interact()
	assert_eq([hud.message_label.text, display.is_in_group("puzzles")], [shown, false], "E again shows it again, the display is no puzzle")
	# The message console takes the code from the display.
	_solve_transmitter(transmitter)
	_solve_antenna(antenna)
	assert_eq([message.display_code(), message.NAV_NODE], [code, "NavDisplay"], "the console reads the code of its sibling NavDisplay")
	message.interact()
	var compose: Control = message.puzzle
	assert_eq([compose.sector_code, compose.option_text(1, 0), compose.is_valid_layout()], [code, code, true], "the position row of the message holds the code the display shows")
	var wrong_slot: int = _slot_of(compose, 1, 1)
	compose.choose(1, wrong_slot)
	assert_eq([compose.status_text, compose.option_text(1, 1) != code], ["با نمایشگر ناوبری نمی‌خونه", true], "a wrong position says it does not match the display")
	message.popup.close()
	var old_code: String = display.sector_code
	var new_code: String = display.roll(99)
	if new_code == old_code:
		new_code = display.roll(98)
	message.interact()
	assert_eq([compose.sector_code, compose.option_text(1, 0), compose.is_valid_layout(), new_code != old_code], [new_code, new_code, true, true], "a new display code reaches the message the next time it opens")
	message.popup.close()
	# No display (the full level): the message still has a fixed code.
	var holder := Node2D.new()
	var bare: Node2D = MESSAGE_SCRIPT.new()
	holder.add_child(bare)
	var parentless: Node2D = MESSAGE_SCRIPT.new()
	assert_eq([bare.display_code(), parentless.display_code()], ["", ""], "without a display (or without a parent) the console reports no code")
	parentless.free()
	var fake_nav: Node2D = NAV_SCRIPT.new()
	fake_nav.name = "NavDisplay"
	holder.add_child(fake_nav)
	fake_nav.roll(5)
	assert_eq(bare.display_code(), fake_nav.sector_code, "a sibling called NavDisplay gives its code")
	holder.free()
	await _free_play(play)


## ---- Part 4b (cc3): looks, states, the prompt, the send effect -----------
## The rings the antenna has sent (children made from the fx ring scene).
func _rings_of(node: Node) -> Array:
	var rings: Array = []
	for child in node.get_children():
		if child.scene_file_path == FX_RING_PATH:
			rings.append(child)
	return rings


func _solve_transmitter(panel: Node2D) -> void:
	panel.interact()
	_solve_all(panel.wires)
	panel.popup.step(1.0)


func _solve_antenna(panel: Node2D) -> void:
	panel.interact()
	for knob in panel.puzzle.KNOB_COUNT:
		panel.puzzle.set_value(knob, panel.puzzle.target[knob])
	panel.puzzle.step(panel.puzzle.LOCK_TIME + 0.3)
	panel.popup.step(1.0)


func _solve_message(panel: Node2D) -> void:
	panel.interact()
	_fill_right(panel.puzzle)
	_send_all(panel.puzzle)
	panel.popup.step(1.0)


## Puts every panel at the same moment of its blink and brings it up to date.
func _set_blink(panels: Array, at: float) -> void:
	for panel in panels:
		panel.blink_time = at
		panel.refresh()


## The colours of the status lights, first in the lit half of the blink,
## then in the dark half.
func _light_colors(panels: Array, lights: Array) -> Array:
	var seen: Array = []
	for at in [0.0, 0.75]:
		_set_blink(panels, at)
		for light in lights:
			seen.append(light.color)
	return seen


func _test_looks() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var panels: Array = [room.get_node("Transmitter"), room.get_node("Antenna"), room.get_node("Message"), room.get_node("NavDisplay")]
	var kinds: Array = []
	var labels: Array = []
	var lights: Array = []
	var sprites := 0
	var marked := 0
	for panel in panels:
		kinds.append(panel.get_node("Look").kind)
		labels.append(panel.interact_label)
		lights.append(panel.get_node_or_null("Light") != null)
		sprites += panel.find_children("*", "Sprite2D", true, false).size()
		panel.set_highlighted(true)
		if panel.modulate == panel.HIGHLIGHT_COLOR:
			marked += 1
		panel.set_highlighted(false)
		if panel.modulate == Color.WHITE:
			marked += 1
	assert_eq(kinds, ["transmitter", "antenna", "message", "nav"], "each object draws its own look: transmitter, antenna, message console, display")
	assert_eq(sprites, 0, "the four objects are drawn in code: no sprite is left")
	assert_eq(lights, [true, true, true, false], "the three puzzle objects have a status light, the display has none")
	assert_eq(labels, ["ترمیم فرستنده", "تنظیم آنتن", "ارسال پیام اضطراری", "نمایشگر ناوبری"], "the prompts keep their texts")
	assert_eq(marked, 8, "set_highlighted still marks and unmarks all four objects")
	var look: Node2D = panels[0].get_node("Look")
	assert_eq([look.STATE_LOCKED, look.STATE_READY, look.STATE_SOLVED], [panels[0].STATE_LOCKED, panels[0].STATE_READY, panels[0].STATE_SOLVED], "the look and the panel base use the same three state numbers")
	assert_eq([look.PORT_XS.size(), look.WIRES_SCRIPT.WIRE_COLORS.size(), look.BODY_RECT.size, look.NAV_RECT.size], [5, 5, Vector2(36, 30), Vector2(60, 40)], "five ports in the five cable colours; the panels stay 36 x 30 and the display 60 x 40")
	var antenna_look: Node2D = panels[1].get_node("Look")
	antenna_look.show_state(antenna_look.STATE_SOLVED, Color(0.3, 1.0, 0.45, 1.0), 0.0)
	assert_true(antenna_look.is_queued_for_redraw(), "a new state asks the look for a redraw")
	# Every look in every state: panel updates are paused so that the look
	# keeps the state it is given for the frame it is drawn in.
	var held := 0
	for panel in panels:
		panel.set_process(false)
		var each: Node2D = panel.get_node("Look")
		for st in 3:
			each.show_state(st, Color(1.0, 0.75, 0.25, 1.0), 0.5)
			await process_frame
			if each.state == st:
				held += 1
		panel.set_process(true)
	assert_eq(held, 12, "each of the four looks is drawn in each of the three states")
	await _free_play(play)


func _test_states() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var display: Node2D = room.get_node("NavDisplay")
	var panels: Array = [transmitter, antenna, message]
	var lights: Array = [transmitter.get_node("Light"), antenna.get_node("Light"), message.get_node("Light")]
	var looks: Array = [transmitter.get_node("Look"), antenna.get_node("Look"), message.get_node("Look")]
	var nav_look: Node2D = display.get_node("Look")
	var nav_before: Array = [nav_look.state, nav_look.glow_color, nav_look.pulse]
	var finished: Array = []
	antenna.broadcast_finished.connect(func() -> void: finished.append(1))
	var ready_on: Color = transmitter.LIGHT_READY_COLOR
	var ready_off: Color = transmitter.LIGHT_BLINK_OFF_COLOR
	var red: Color = transmitter.LIGHT_OFF_COLOR
	var green: Color = transmitter.LIGHT_ON_COLOR

	# Locked -> ready -> solved, one puzzle at a time.
	assert_eq([transmitter.get_state(), antenna.get_state(), message.get_state()], [transmitter.STATE_READY, transmitter.STATE_LOCKED, transmitter.STATE_LOCKED], "at the start the transmitter is ready and the antenna and the console are locked")
	assert_eq(_light_colors(panels, lights), [ready_on, red, red, ready_off, red, red], "ready blinks amber, locked is a steady red")
	assert_eq([looks[0].is_lit(), looks[1].is_lit(), looks[2].is_lit()], [false, false, false], "in the dark half of the blink no look glows")
	_set_blink(panels, 0.0)
	assert_eq([looks[0].state, looks[1].state, looks[2].state, looks[0].is_lit(), looks[1].is_lit()], [looks[0].STATE_READY, looks[0].STATE_LOCKED, looks[0].STATE_LOCKED, true, false], "the ready look glows in the lit half, the locked looks never")
	assert_true(looks[1].shade(Color.WHITE).r < 0.5 and looks[0].shade(Color.WHITE) == Color.WHITE, "a locked object is drawn dim and a ready one is not")
	_solve_transmitter(transmitter)
	await process_frame
	assert_eq([transmitter.get_state(), antenna.get_state(), message.get_state()], [transmitter.STATE_SOLVED, transmitter.STATE_READY, transmitter.STATE_LOCKED], "solving the transmitter makes the antenna ready, the console stays locked")
	assert_true([ready_on, ready_off].has(lights[1].color), "the antenna's light blinks by itself the frame after the lock opens")
	assert_eq(_light_colors(panels, lights), [green, ready_on, red, green, ready_off, red], "solved is a steady green, the next one blinks, the last one is red")
	_solve_antenna(antenna)
	assert_eq([transmitter.get_state(), antenna.get_state(), message.get_state()], [transmitter.STATE_SOLVED, transmitter.STATE_SOLVED, transmitter.STATE_READY], "solving the antenna makes the console ready")
	assert_eq(_light_colors(panels, lights), [green, green, ready_on, green, green, ready_off], "two steady greens and the console blinking")
	assert_eq([antenna.is_broadcasting(), antenna.rings_spawned, _rings_of(antenna).size()], [false, 0, 0], "nothing is sent before the message goes out")

	# The message goes out: the send effect.
	_solve_message(message)
	assert_eq([transmitter.get_state(), antenna.get_state(), message.get_state(), message.is_solved], [transmitter.STATE_SOLVED, transmitter.STATE_SOLVED, transmitter.STATE_SOLVED, true], "all three are solved")
	assert_eq(_light_colors(panels, lights), [green, green, green, green, green, green], "all three lights are a steady green")
	assert_eq([antenna.is_broadcasting(), antenna.broadcast_left, antenna.BROADCAST_TIME, antenna.broadcast_done], [true, 3.0, 3.0, false], "the send effect starts when the message goes out and lasts about 3 seconds")
	assert_eq([antenna.rings_spawned, _rings_of(antenna).size()], [1, 1], "the antenna sends its first ring at once")
	antenna.start_broadcast()
	assert_eq([antenna.rings_spawned, _rings_of(antenna).size(), antenna.broadcast_left], [1, 1, 3.0], "starting it again while it runs does nothing")
	var first: Node2D = _rings_of(antenna)[0]
	assert_eq([first.position, first.ring_color, first.max_radius, first.duration], [antenna.RING_ORIGIN, antenna.RING_COLOR, antenna.RING_RADIUS, antenna.RING_DURATION], "the ring is the room's fx ring, over the dish")
	antenna._step_broadcast(0.25)
	assert_true(antenna.pulse > 0.5 and lights[1].color != green and looks[1].pulse == antenna.pulse, "the antenna's light pulses while it sends")
	var max_pulse: float = antenna.pulse
	for i in 11:
		antenna._step_broadcast(0.25)
		max_pulse = maxf(max_pulse, antenna.pulse)
	assert_true(max_pulse > 0.9, "the pulse reaches nearly its full strength")
	assert_eq([antenna.is_broadcasting(), antenna.broadcast_done, antenna.pulse, lights[1].color == green, looks[1].pulse, finished.size()], [false, true, 0.0, true, 0.0, 1], "after about 3 seconds the effect ends once and the light is a steady green again")
	assert_true(antenna.rings_spawned >= 4 and antenna.rings_spawned <= 6, "a ring about every half second: 4 to 6 rings in 3 seconds")
	assert_eq(_rings_of(antenna).size(), antenna.rings_spawned, "every ring that was sent is an fx ring of the antenna")
	assert_eq([_count_in_subtree("win", play), play.is_inside_tree(), room.is_inside_tree(), paused], [0, true, true, false], "the effect adds no win screen and changes no scene")
	assert_eq([nav_look.state, nav_look.glow_color, nav_look.pulse], nav_before, "the display has no state: it looks the same after all three puzzles")
	# A second run, driven by the frames themselves.
	antenna.start_broadcast()
	await process_frame
	await process_frame
	assert_eq([antenna.is_broadcasting(), antenna.broadcast_left < antenna.BROADCAST_TIME, antenna.broadcast_done, antenna.rings_spawned >= 1], [true, true, false, true], "the effect can run again and the frames move it on")
	# A room that is not standalone has no antenna: it still says signal_sent.
	var bare: Node2D = ROOM_SCENE.instantiate()
	root.add_child(bare)
	var bare_sent: Array = []
	bare.signal_sent.connect(func() -> void: bare_sent.append(1))
	bare._on_message_sent()
	assert_eq([bare.message_sent, bare_sent.size(), bare.get_node_or_null("Antenna") == null], [true, 1, true], "a room without an antenna sends signal_sent with no effect")
	bare.queue_free()
	await _free_play(play)


## The prompt «E — …» must not stay on screen behind an open popup.
func _test_prompt() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	var hud: CanvasLayer = play.get_node("HUD")
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	player.global_position = transmitter.global_position + Vector2(0, 30)
	player._update_interaction()
	assert_eq([hud.prompt_label.visible, hud.prompt_label.text], [true, "E — ترمیم فرستنده"], "next to the panel the prompt shows")
	Input.action_press("interact")
	player._update_interaction()
	Input.action_release("interact")
	assert_eq([transmitter.popup != null and transmitter.popup.is_open, paused, hud.prompt_label.visible], [true, true, false], "E opens the popup and takes the prompt down at once")
	for i in 3:
		await physics_frame
	assert_eq([paused, hud.prompt_label.visible], [true, false], "while the popup is open nothing brings the prompt back")
	transmitter.popup.close()
	for i in 2:
		await physics_frame
	assert_eq([paused, hud.prompt_label.visible, hud.prompt_label.text], [false, true, "E — ترمیم فرستنده"], "when the popup closes the prompt is back")
	# A locked panel opens no popup: the prompt stays.
	player.global_position = antenna.global_position + Vector2(0, 30)
	player._update_interaction()
	Input.action_press("interact")
	player._update_interaction()
	Input.action_release("interact")
	assert_eq([antenna.popup == null, paused, hud.prompt_label.visible, hud.prompt_label.text], [true, false, true, "E — تنظیم آنتن"], "E at a locked panel opens nothing and leaves the prompt alone")
	await _free_play(play)


func _test_cc3_source() -> void:
	var look_src: String = FileAccess.get_file_as_string(LOOK_SCRIPT_PATH)
	var player_src: String = FileAccess.get_file_as_string(PLAYER_SCRIPT_PATH)
	var panel_src: String = FileAccess.get_file_as_string(PANEL_SCRIPT_PATH)
	var transmitter_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/transmitter_command_center.gd")
	assert_eq([look_src.contains("res://assets/"), look_src.contains("preload(\"res://assets"), look_src.contains("Label.new()")], [false, false, false], "the look uses no picture file and makes no label")
	assert_eq(transmitter_src.contains("extends \"res://scripts/levels/rooms/command_center/panel_command_center.gd\""), true, "the transmitter panel now extends the module's panel base too")
	var scene_sprites := 0
	for scene_name in ["transmitter", "antenna", "message", "nav_display"]:
		var scene_text: String = FileAccess.get_file_as_string("res://scenes/levels/rooms/command_center/%s_command_center.tscn" % scene_name)
		if scene_text.contains("Sprite2D") or scene_text.contains("res://assets/"):
			scene_sprites += 1
	assert_eq(scene_sprites, 0, "the four object scenes hold no sprite and no picture")
	assert_eq([player_src.count("hud.hide_prompt()"), panel_src.contains("SPRITE_SCALE")], [2, false], "the player takes the prompt down after E opens a popup; the panel base has no sprite code left")


## ---- Part 4c (cc4): sounds -----------------------------------------------
## How many times `sound_name` is in `played`.
func _count_of(played: Array, sound_name: String) -> int:
	var count := 0
	for entry in played:
		if entry == sound_name:
			count += 1
	return count


## Takes the real AudioManager of a play scene out of group "audio" and puts
## a FakeAudio in its place, so the test sees every sound that is asked for.
func _mock_audio(play: Node) -> Node:
	var real: Node = play.get_node_or_null("AudioManager")
	if real != null:
		real.remove_from_group("audio")
	var fake := FakeAudio.new()
	root.add_child(fake)
	return fake


func _test_sound_setup() -> void:
	var play: Node2D = await _new_play()
	var audio: Node = play.get_node_or_null("AudioManager")
	assert_eq([audio != null, _count_in_subtree("audio", play), audio.is_ambient_playing()], [true, 1, false], "the standalone room has one AudioManager in group audio and its hum is silent at the start")
	assert_eq([audio.get_index() < play.get_node("HUD").get_index(), audio.get_index() < play.mission.get_index(), audio.get_index() < play.wiring.get_index()], [true, true, true], "the AudioManager comes before the HUD, the mission and the wiring")
	var known := 0
	for sound_name in ["click", "blip", "error", "beep_s", "glitch", "pulse", "chime", "spark"]:
		if audio.has_sound(sound_name):
			known += 1
	assert_eq(known, 8, "every sound the room uses is one the AudioManager already has")
	var first_panel: Node2D = play.room.get_node("Transmitter")
	first_panel.interact()
	var hum_open: bool = audio.is_ambient_playing()
	first_panel.popup.close()
	assert_eq([hum_open, audio.is_ambient_playing()], [true, false], "the hum plays while a popup is open and stops when it closes")
	await _free_play(play)
	# A scene that already has an AudioManager keeps it: no second one.
	var other := FakeAudio.new()
	root.add_child(other)
	var again: Node2D = await _new_play()
	assert_eq([again.get_node_or_null("AudioManager") == null, get_nodes_in_group("audio").size()], [true, 1], "when the scene already has an audio node the room adds no second one")
	other.queue_free()
	await _free_play(again)


func _test_sound_events() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var display: Node2D = room.get_node("NavDisplay")
	var fake: Node = _mock_audio(play)

	# A locked panel says error, the display glitches; no popup, no hum.
	antenna.interact()
	message.interact()
	display.interact()
	assert_eq(fake.played, ["error", "error", "glitch"], "a locked panel says error and the display's message glitches")
	assert_eq([fake.opened, fake.closed], [0, 0], "nothing opened a popup")

	# Puzzle 1: the cables.
	fake.played.clear()
	transmitter.interact()
	var wires: Control = transmitter.wires
	assert_eq([fake.opened, fake.played.size()], [1, 0], "opening the popup tells the hum and plays no sound")
	wires.pick(0)
	wires.try_connect(0, _wrong_port(wires, 0))
	wires.pick(1)
	wires.try_connect(1, wires.matching_port(1))
	assert_eq(fake.played, ["click", "error", "click", "blip"], "a cable lifted clicks, a wrong socket errors, a right one blips")
	_solve_all(wires)
	assert_eq([_count_of(fake.played, "click"), _count_of(fake.played, "blip"), _count_of(fake.played, "error"), fake.played.size()], [2, 6, 1, 10], "five right sockets and the spare blip, the burn sparks once and nothing else sounds (cc9)")
	assert_eq(_count_of(fake.played, "spark"), 1, "the burnt cable sparks exactly once")
	transmitter.popup.step(1.0)
	assert_eq([_count_of(fake.played, "chime"), fake.played.size(), fake.closed], [1, 11, 1], "the solved cables chime exactly once and the popup tells the hum it closed")

	# Puzzle 2: the antenna.
	fake.played.clear()
	antenna.interact()
	var wave: Control = antenna.puzzle
	_set_known_wave(wave)
	wave.nudge(0, 1)
	wave.nudge(0, -1)
	wave.nudge(0, -1)
	wave.set_value(0, 3)
	assert_eq([fake.opened, fake.played], [2, ["click", "click", "click"]], "every knob step clicks, a push against the end is silent")
	wave.set_value(1, 3)
	wave.set_value(2, 3)
	assert_eq(fake.played, ["click", "click", "click", "click", "click"], "all three knobs on the target only click: the beep waits for the lock bar")
	wave.step(wave.LOCK_TIME + 0.3)
	assert_eq(fake.played, ["click", "click", "click", "click", "click", "beep_s"], "a full lock bar gives one beep")
	antenna.popup.step(1.0)
	assert_eq([_count_of(fake.played, "chime"), fake.played.size(), fake.closed], [1, 7, 2], "the tuned antenna chimes exactly once")

	# Puzzle 3: the message.
	fake.played.clear()
	message.interact()
	var compose: Control = message.puzzle
	compose.handle_direction(Vector2i.DOWN)
	compose.handle_direction(Vector2i.RIGHT)
	compose.handle_direction(Vector2i.UP)
	compose.handle_direction(Vector2i.UP)
	assert_eq([fake.opened, fake.played], [3, ["click", "click", "click"]], "moving the cursor clicks, a move that goes nowhere is silent")
	fake.played.clear()
	compose.choose(0, _slot_of(compose, 0, 1))
	compose.choose(0, compose.right_slot(0))
	compose.choose(1, _slot_of(compose, 1, 1))
	compose.choose(1, compose.right_slot(1))
	compose.choose(2, compose.right_slot(2))
	assert_eq(fake.played, ["error", "blip", "error", "blip", "blip"], "a wrong ending (a wrong coordinate too) errors, a right one blips")
	fake.played.clear()
	compose.begin_hold()
	compose.step(0.35)
	compose.end_hold()
	assert_eq([_count_of(fake.played, "beep_s"), _count_of(fake.played, "glitch"), _count_of(fake.played, "click"), fake.played.size(), fake.played.back()], [1, 1, 1, 3, "click"], "holding send beeps and the AI warning glitches once, letting go early clicks")
	fake.played.clear()
	compose.cuts[0] = 0.45
	compose.cuts[1] = 0.45
	compose.begin_hold()
	compose.step(compose.HOLD_TIME)
	var cut_beeps: int = _count_of(fake.played, "beep_s")
	assert_eq([cut_beeps >= 1 and cut_beeps <= 2, _count_of(fake.played, "glitch"), fake.played.size() == cut_beeps + 2, fake.played.back(), compose.attempt], [true, 2, true, "glitch", 1], "a cut try beeps, glitches once for the warning and once for the cut")
	compose.begin_hold()
	compose.step(compose.HOLD_TIME)
	fake.played.clear()
	compose.begin_hold()
	compose.step(compose.HOLD_TIME + 0.2)
	assert_eq([compose.locked, _count_of(fake.played, "beep_s") >= 3, _count_of(fake.played, "error"), _count_of(fake.played, "click")], [true, true, 0, 0], "the third try beeps all the way and sends")
	assert_true(_count_of(fake.played, "glitch") <= 3, "the AI warning glitches at most once every half second (three times in 1.5 seconds)")
	message.popup.step(1.0)
	assert_eq([fake.played.slice(fake.played.size() - 2), fake.closed], [["fanfare", "pulse"], 3], "the last puzzle plays the fanfare instead of the chime, then the first ring pulses")

	# The send effect: one pulse for every ring.
	fake.played.clear()
	for i in 12:
		antenna._step_broadcast(0.25)
	assert_eq([_count_of(fake.played, "pulse"), fake.played.size()], [antenna.rings_spawned - 1, antenna.rings_spawned - 1], "every later ring pulses once and nothing else sounds")
	fake.queue_free()
	await _free_play(play)


func _test_sound_without_audio() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var display: Node2D = room.get_node("NavDisplay")
	play.get_node("AudioManager").remove_from_group("audio")
	antenna.interact()
	message.interact()
	display.interact()
	assert_eq([get_first_node_in_group("audio") == null, antenna.popup == null, message.popup == null], [true, true, true], "without an AudioManager a locked panel and the display still work")
	_solve_transmitter(transmitter)
	_solve_antenna(antenna)
	_solve_message(message)
	assert_eq([transmitter.is_solved, antenna.is_solved, message.is_solved, antenna.is_broadcasting()], [true, true, true, true], "without an AudioManager all three puzzles and the send effect run to the end")
	var loose := Node.new()
	SFX.play(loose, "click")
	SFX.play(null, "click")
	SFX.panel_opened(loose)
	SFX.panel_closed(null)
	assert_eq([SFX.audio_of(loose) == null, SFX.audio_of(null) == null], [true, true], "the helper does nothing for a node outside the tree or a missing node")
	loose.free()
	await _free_play(play)


func _test_cc4_source() -> void:
	var sfx_src: String = FileAccess.get_file_as_string(SFX_SCRIPT_PATH)
	var sounds: Dictionary = {}
	for script_name in ["wires", "wave", "compose", "panel", "nav_display", "antenna", "archive", "logs_reader"]:
		var text: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/%s_command_center.gd" % script_name)
		sounds[script_name] = text.count("SFX.play(") + text.count("SFX.panel_")
	assert_eq(sounds, {"wires": 4, "wave": 3, "compose": 7, "panel": 3, "nav_display": 1, "antenna": 1, "archive": 0, "logs_reader": 2}, "each script plays its sounds through the helper at the places the room needs")
	var extra := 0
	for script_name in ["player", "wiring"]:
		var text: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/%s_command_center.gd" % script_name)
		if text.contains("SFX."):
			extra += 1
	assert_eq(extra, 0, "the player and the wiring keep their own sounds and do not use the helper")
	assert_eq([sfx_src.count("static func "), sfx_src.contains("class_name "), sfx_src.contains("res://assets/")], [4, false, false], "the helper is four static functions, no class_name, no sound file")

## ---- Part 4d (cc5): input mode, look, antenna knobs, lock, interference, style ----
## A point on none of the sockets and none of the cables.
const FAR_POINT := Vector2(250, 190)


func _test_wires_input_mode() -> void:
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	assert_eq([wires.input_mode, wires.MODE_KEYBOARD, wires.ring_visible(), wires.ring_pos() == wires.plug_pos(0)], [wires.MODE_KEYBOARD, wires.MODE_KEYBOARD, true, true], "a fresh puzzle starts in the keyboard mode with the ring on the first cable")
	# A click starts the mouse mode (a cable lifted with a click stays in the hand).
	_mouse_button(wires, wires.plug_pos(2), true)
	_mouse_button(wires, wires.plug_pos(2), false)
	assert_eq([wires.input_mode, wires.holding], [wires.MODE_MOUSE, 2], "a click on a cable starts the mouse mode and lifts the cable")
	# Mouse mode: the cable end and the ring are both at the mouse, or snapped to a socket.
	_mouse_move(wires, FAR_POINT)
	assert_eq([wires.cable_end(), wires.ring_pos()], [FAR_POINT, FAR_POINT], "in the mouse mode the cable end and the ring are both at the mouse")
	var near_port: Vector2 = wires.port_pos(1) + Vector2(5, 0)
	_mouse_move(wires, near_port)
	assert_eq([wires.cable_end(), wires.ring_pos()], [wires.port_pos(1), wires.port_pos(1)], "over a socket the cable end and the ring both snap to it")
	# A keyboard action takes over; the cursor starts where the mouse was.
	wires.handle_direction(Vector2i.DOWN)
	assert_eq([wires.input_mode, wires.port_cursor, wires.holding], [wires.MODE_KEYBOARD, 2, 2], "a key switches to the keyboard mode and the socket cursor starts at the socket the mouse was on")
	assert_eq([wires.cable_end(), wires.ring_pos()], [wires.port_pos(2), wires.port_pos(2)], "in the keyboard mode the cable end and the ring are both at the socket cursor")
	# A mouse that stands still or only trembles changes nothing.
	_mouse_move(wires, near_port)
	_mouse_move(wires, near_port + Vector2(3, 2))
	_mouse_move(wires, near_port + Vector2(-2, 4))
	assert_eq([wires.input_mode, wires.cable_end(), wires.ring_pos()], [wires.MODE_KEYBOARD, wires.port_pos(2), wires.port_pos(2)], "a standing or trembling mouse (less than 6 px) does not take the cable back")
	# A real move (at least 6 px) switches to the mouse mode.
	_mouse_move(wires, FAR_POINT)
	assert_eq([wires.input_mode, wires.cable_end(), wires.ring_pos()], [wires.MODE_MOUSE, FAR_POINT, FAR_POINT], "a real mouse move switches to the mouse mode, cable and ring together")
	# Keyboard again: the cable goes back to the cursor and stays there.
	wires.handle_direction(Vector2i.UP)
	assert_eq([wires.input_mode, wires.port_cursor, wires.cable_end(), wires.ring_pos()], [wires.MODE_KEYBOARD, 1, wires.port_pos(1), wires.port_pos(1)], "up moves the socket cursor from where it was and the cable end and the ring follow")
	_mouse_move(wires, FAR_POINT)
	_mouse_move(wires, FAR_POINT + Vector2(2, 1))
	assert_eq([wires.input_mode, wires.cable_end(), wires.ring_pos()], [wires.MODE_KEYBOARD, wires.port_pos(1), wires.port_pos(1)], "after the second key the same standing mouse still does nothing")
	# Enter and left count as keyboard actions too.
	_mouse_move(wires, near_port)
	assert_eq(wires.input_mode, wires.MODE_MOUSE, "a real move starts the mouse mode again")
	wires.handle_direction(Vector2i.LEFT)
	assert_eq([wires.input_mode, wires.holding], [wires.MODE_KEYBOARD, -1], "left puts the cable back and counts as a keyboard action")
	_mouse_button(wires, FAR_POINT, true)
	_mouse_button(wires, FAR_POINT, false)
	assert_eq(wires.input_mode, wires.MODE_MOUSE, "a click starts the mouse mode wherever it lands")
	# Empty hand in the mouse mode: the ring is on the cable under the mouse, or hidden.
	_mouse_move(wires, wires.plug_pos(3))
	assert_eq([wires.ring_visible(), wires.ring_pos()], [true, wires.plug_pos(3)], "with an empty hand the ring sits on the cable under the mouse")
	_mouse_move(wires, FAR_POINT)
	assert_eq(wires.ring_visible(), false, "with an empty hand and the mouse over nothing the ring is hidden")
	# No mouse position known yet: the first motion only sets the reference.
	var fresh: Control = _new_wires()
	await process_frame
	fresh.reset(7)
	fresh.handle_direction(Vector2i.DOWN)
	_mouse_move(fresh, Vector2(300, 100))
	var first_move_mode: int = fresh.input_mode
	_mouse_move(fresh, Vector2(300, 140))
	assert_eq([first_move_mode, fresh.input_mode], [fresh.MODE_KEYBOARD, fresh.MODE_MOUSE], "the first motion after a key is only a reference, the next real move takes over")
	fresh.queue_free()
	# Keys and clicks work together to the end.
	wires.reset(9)
	wires.plug_cursor = 0
	wires.handle_direction(Vector2i.RIGHT)
	_mouse_button(wires, wires.port_pos(wires.matching_port(0)), true)
	assert_eq([wires.links.get(0, -1), wires.input_mode], [wires.matching_port(0), wires.MODE_MOUSE], "a cable lifted with a key is plugged in with a click")
	_solve_all(wires)
	assert_eq([wires.locked, wires.ring_visible()], [true, false], "a finished puzzle shows no ring")
	wires.queue_free()
	await process_frame


func _test_wires_look() -> void:
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	assert_eq([wires.spark_left, wires.spark_port], [0.0, -1], "no spark before a connection")
	wires.try_connect(0, _wrong_port(wires, 0))
	assert_eq(wires.spark_left, 0.0, "a wrong socket makes no spark")
	var port: int = wires.matching_port(0)
	wires.try_connect(0, port)
	assert_eq([wires.spark_left, wires.spark_port], [wires.SPARK_TIME, port], "a right connection makes a spark at its socket")
	wires.step(wires.SPARK_TIME + 0.1)
	assert_eq([wires.spark_left, wires.spark_port], [0.0, -1], "the spark ends by itself")
	assert_eq([wires.popup_hint, wires.popup_hint != ""], [wires.HINT_TEXT, true], "the puzzle gives the popup its one hint line")
	var statuses: Array = wires.find_children("StatusLabel", "Label", true, false)
	assert_eq([statuses.size(), (statuses[0] as Label).text], [1, wires.status_text], "the puzzle has one status line and it shows the status")
	wires.queue_free()
	await process_frame


## ---- Part 4l (cc9): the burnt cable of puzzle 1 -----------------------
## Seeds used to see that the burnt cable differs from seed to seed.
const BURN_SEEDS := 20


## A puzzle with all five cables in and the burn done: the lock still runs.
func _burnt_wires(seed_value: int) -> Control:
	var wires: Control = _new_wires()
	wires.reset(seed_value)
	_fill_five(wires)
	wires.step(wires.BURN_DELAY)
	return wires


func _test_burnt_cable() -> void:
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	var burned: Array = []
	var done: Array = []
	wires.burned.connect(func(plug: int, port: int) -> void: burned.append([plug, port]))
	wires.completed.connect(func() -> void: done.append(1))
	assert_eq([wires.burn_state, wires.burn_left, wires.burn_port, wires.burn_plug >= 0 and wires.burn_plug < wires.WIRE_COUNT], [wires.BURN_IDLE, 0.0, -1, true], "a fresh puzzle has not burnt and has chosen one of the five cables")
	# Four cables: nothing burns, however long we wait.
	for plug in 4:
		wires.try_connect(plug, wires.matching_port(plug))
	wires.step(5.0)
	assert_eq([wires.burn_state, burned.size(), wires.links.size(), wires.is_solved()], [wires.BURN_IDLE, 0, 4, false], "four cables never burn anything")
	# The fifth starts the wait: still not solved, no lock, the normal count.
	wires.try_connect(4, wires.matching_port(4))
	assert_eq([wires.burn_state, wires.is_solved(), wires.locked, done.size(), wires.status_text], [wires.BURN_WAIT, false, false, 0, "۵ از ۵ کابل وصل شد"], "five cables are not the end: the puzzle waits and is not solved or locked")
	var plug_of_burn: int = wires.burn_plug
	var color_of_burn: int = wires.plug_colors[plug_of_burn]
	wires.step(0.5)
	assert_eq([wires.burn_state, wires.links.size(), burned.size()], [wires.BURN_WAIT, 5, 0], "half a second after the fifth cable nothing has burnt yet")
	wires.step(0.2)
	var port_of_burn: int = wires.matching_port(plug_of_burn)
	assert_eq([wires.burn_state, burned, wires.burn_port, wires.links.has(plug_of_burn), wires.links.size()], [wires.BURN_DONE, [[plug_of_burn, port_of_burn]], port_of_burn, false, 4], "0.6 s after the fifth cable one cable burns and leaves its socket empty")
	assert_eq([wires.port_colors[wires.burn_port], color_of_burn, _ints(wires.free_plugs()), _ints(wires.free_ports())], [color_of_burn, color_of_burn, [plug_of_burn], [port_of_burn]], "the spare plug has the colour of the burnt cable and is free again, the socket is free")
	assert_eq([wires.is_solved(), wires.locked, done.size(), wires.status_text, wires.spare_pending()], [false, false, 0, wires.BURN_TEXT, true], "after the burn the puzzle is not solved and says one cable burnt and a spare is to be plugged in")
	assert_eq([wires.plug_cursor, wires.port_cursor, wires.holding], [plug_of_burn, port_of_burn, -1], "the cursors wait on the spare plug and the burnt socket")
	assert_eq([wires.burn_left, wires.BURN_LOCK_TIME, wires.BURN_DELAY], [0.4, 0.4, 0.6], "the burn lasts 0.4 s and came 0.6 s after the fifth cable")
	assert_eq(wires.status_text, "یکی از کابل‌ها سوخت! کابل یدکی رو وصل کن.", "the status line says it in plain Persian")
	# The 0.4 s input lock: nothing is taken, nothing moves.
	var cursor_before: Array = [wires.plug_cursor, wires.port_cursor]
	assert_eq([wires.input_blocked(), wires.pick(plug_of_burn), wires.try_connect(plug_of_burn, port_of_burn), wires.ring_visible()], [true, false, false, false], "during the burn pick and try_connect are refused and no ring shows")
	wires.activate()
	wires.handle_direction(Vector2i.RIGHT)
	wires.handle_direction(Vector2i.UP)
	_mouse_button(wires, wires.plug_pos(plug_of_burn), true)
	_mouse_button(wires, wires.plug_pos(plug_of_burn), false)
	assert_eq([wires.holding, wires.links.size(), [wires.plug_cursor, wires.port_cursor]], [-1, 4, cursor_before], "during the burn the keys and the mouse do nothing")
	wires.step(0.3)
	assert_eq([wires.input_blocked(), wires.pick(plug_of_burn)], [true, false], "0.3 s into the burn the input is still locked")
	wires.step(0.2)
	assert_eq([wires.burn_left, wires.input_blocked()], [0.0, false], "after 0.4 s the lock is over")
	# Not solved by waiting; the burn happens once only.
	wires.step(10.0)
	assert_eq([burned.size(), wires.is_solved(), wires.links.size()], [1, false, 4], "waiting never burns a second cable and never solves the puzzle")
	# The spare: lift and plug it in with the keyboard (the cursor is already on it).
	wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.holding, wires.port_cursor], [plug_of_burn, port_of_burn], "right lifts the spare plug and the socket cursor is on the burnt socket")
	wires.handle_direction(Vector2i.RIGHT)
	assert_eq([wires.is_solved(), wires.locked, done.size(), wires.status_text, wires.links.size()], [true, true, 1, wires.DONE_TEXT, 5], "plugging the spare in solves the puzzle, once, and says it is done")
	wires.step(10.0)
	assert_eq([burned.size(), done.size()], [1, 1], "a solved puzzle burns and completes nothing more")
	# reset arms the burn again.
	wires.reset(7)
	assert_eq([wires.burn_state, wires.burn_left, wires.burn_wait_left, wires.burn_port, wires.locked, wires.is_solved(), wires.links.size()], [wires.BURN_IDLE, 0.0, 0.0, -1, false, false, 0], "reset makes the burn ready again")
	_fill_five(wires)
	wires.step(wires.BURN_DELAY)
	assert_eq([burned.size(), wires.burn_plug, wires.links.size()], [2, plug_of_burn, 4], "the same seed burns the same cable again after a reset")
	wires.queue_free()
	await process_frame

	# A fixed seed fixes the burnt cable; seeds differ.
	var first_plugs: Array = []
	var second_plugs: Array = []
	var fixed_bad := 0
	var distinct := {}
	var out_of_range := 0
	var wrong_colour := 0
	for seed_value in range(1, BURN_SEEDS + 1):
		var a: Control = _burnt_wires(seed_value)
		var b: Control = _burnt_wires(seed_value)
		first_plugs.append(a.burn_plug)
		second_plugs.append(b.burn_plug)
		if a.burn_plug != b.burn_plug or a.plug_colors[a.burn_plug] != b.plug_colors[b.burn_plug] or a.burn_port != b.burn_port:
			fixed_bad += 1
		if a.burn_plug < 0 or a.burn_plug >= a.WIRE_COUNT or a.burn_state != a.BURN_DONE or a.burn_port < 0:
			out_of_range += 1
		elif a.port_colors[a.burn_port] != a.plug_colors[a.burn_plug]:
			wrong_colour += 1
		distinct[a.burn_plug] = true
		a.queue_free()
		b.queue_free()
	assert_eq([fixed_bad, first_plugs == second_plugs], [0, true], "%d seeds: the same seed burns the same colour twice" % BURN_SEEDS)
	assert_eq([out_of_range, wrong_colour], [0, 0], "%d seeds: the burnt cable is always one of the five and its socket matches" % BURN_SEEDS)
	assert_true(distinct.size() >= 3, "different seeds burn different cables")
	await process_frame

	# Layouts of a seed did not change: the burn is drawn after everything else.
	var plain: Control = _new_wires()
	await process_frame
	plain.reset(11)
	var layout_a: String = _layout_text(plain)
	plain.reset(11)
	assert_eq([_layout_text(plain) == layout_a, plain.is_valid_layout()], [true, true], "a seed still gives one layout")
	plain.queue_free()

	# The spare with the mouse: click the plug, click the socket.
	var m: Control = _burnt_wires(9)
	await process_frame
	var spare: int = m.burn_plug
	var socket: int = m.burn_port
	_mouse_button(m, m.plug_pos(spare), true)
	_mouse_button(m, m.plug_pos(spare), false)
	assert_eq([m.holding, m.links.size()], [-1, 4], "a click during the 0.4 s lock does not lift the spare")
	m.step(m.BURN_LOCK_TIME)
	_mouse_button(m, m.plug_pos(spare), true)
	_mouse_button(m, m.plug_pos(spare), false)
	assert_eq([m.holding, m.input_mode], [spare, m.MODE_MOUSE], "after the lock a click lifts the spare plug")
	_mouse_button(m, m.port_pos(socket), true)
	_mouse_button(m, m.port_pos(socket), false)
	assert_eq([m.links.get(spare, -1), m.is_solved(), m.locked], [socket, true, true], "a click on the burnt socket plugs the spare in and solves the puzzle")
	m.queue_free()
	# The spare with a drag.
	var d: Control = _burnt_wires(9)
	await process_frame
	d.step(d.BURN_LOCK_TIME)
	_mouse_button(d, d.plug_pos(d.burn_plug), true)
	_mouse_move(d, d.port_pos(d.burn_port) + Vector2(-30, 0))
	_mouse_button(d, d.port_pos(d.burn_port), false)
	assert_eq([d.is_solved(), d.links.size()], [true, 5], "dragging the spare onto the burnt socket solves the puzzle")
	d.queue_free()
	await process_frame

	# A cable that was plugged in cannot be taken out: only the spare is free.
	var k: Control = _burnt_wires(5)
	await process_frame
	k.step(k.BURN_LOCK_TIME)
	var other: int = (k.burn_plug + 1) % k.WIRE_COUNT
	assert_eq([k.pick(other), k.pick(k.burn_plug), k.holding], [false, true, k.burn_plug], "only the spare plug can be lifted after the burn")
	assert_eq([k.try_connect(k.burn_plug, k.burn_port), k.is_solved()], [true, true], "the spare goes into the burnt socket")
	k.queue_free()
	await process_frame


func _test_burn_sounds() -> void:
	var fake := FakeAudio.new()
	root.add_child(fake)
	var wires: Control = _new_wires()
	await process_frame
	wires.reset(7)
	_fill_five(wires)
	assert_eq(fake.played, ["blip", "blip", "blip", "blip", "blip"], "five right sockets blip and the wait is silent")
	wires.step(wires.BURN_DELAY)
	assert_eq(fake.played.slice(5), ["spark"], "the burn plays the AudioManager's spark, once")
	wires.step(wires.BURN_LOCK_TIME)
	wires.step(5.0)
	assert_eq(_count_of(fake.played, "spark"), 1, "the spark is not repeated")
	fake.played.clear()
	wires.pick(wires.burn_plug)
	wires.try_connect(wires.burn_plug, wires.burn_port)
	assert_eq(fake.played, ["click", "blip"], "lifting the spare clicks and plugging it in blips like any other cable")
	assert_eq([SFX.SOUND_SPARK, SFX.SOUND_BLIP], ["spark", "blip"], "the helper names the two sounds")
	# During the lock nothing sounds.
	fake.played.clear()
	wires.reset(7)
	_fill_five(wires)
	wires.step(wires.BURN_DELAY)
	fake.played.clear()
	wires.pick(wires.burn_plug)
	wires.try_connect(wires.burn_plug, wires.burn_port)
	assert_eq(fake.played, [], "input during the 0.4 s lock makes no sound")
	wires.queue_free()
	fake.queue_free()
	await process_frame


func _test_burn_source() -> void:
	var src: String = FileAccess.get_file_as_string(WIRES_SCRIPT_PATH)
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const BURN_DELAY", "const BURN_LOCK_TIME", "const BURN_TEXT", "const BURN_IDLE", "const BURN_CABLE_COLOR", "const POP_DISTANCE"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true, true, true, true], "the burn's times, text and look are constants at the top of the file")
	assert_eq([src.count("SFX.play("), src.count("SFX.SOUND_SPARK"), src.contains("class_name ")], [4, 1, false], "the puzzle plays four sounds through the helper, one of them the spark")
	var drawn := 0
	for needle in ["func _draw_burnt", "draw_circle(socket + SCORCH_OFFSET"]:
		if src.contains(needle):
			drawn += 1
	assert_eq(drawn, 2, "the burn and its mark are drawn in code")
	var wires: Control = _new_wires()
	await process_frame
	var labels: Array = wires.find_children("*", "Label", true, false)
	assert_eq(labels.size(), 1, "the burn adds no second label: the one status line says it")
	wires.queue_free()
	await process_frame


func _test_wave_knobs() -> void:
	var wave: Control = _new_wave()
	await process_frame
	var seen: Array = [{}, {}, {}]
	var unsolvable := 0
	var on_start := 0
	for seed_value in range(1, WAVE_SEEDS + 1):
		wave.reset(seed_value)
		for knob in 3:
			seen[knob][wave.target[knob]] = true
			if wave.values[knob] == wave.target[knob]:
				on_start += 1
		_tune_by_keys(wave)
		if wave.matched_count() != 3:
			unsolvable += 1
	assert_eq([on_start, unsolvable], [0, 0], "%d seeds: no knob starts on its target and the keys can always reach all three" % WAVE_SEEDS)
	assert_true(seen[0].size() >= 4 and seen[1].size() >= 4 and seen[2].size() >= 4, "every one of the three knobs gets different targets over the seeds")
	wave.reset(5)
	var again: String = str(wave.target) + str(wave.values)
	wave.reset(5)
	assert_eq(str(wave.target) + str(wave.values), again, "the same seed gives the same three targets and starts")
	# The phase knob shifts the wave without changing its height or count.
	var base: Array[int] = [2, 3, 0]
	var shifted: Array[int] = [2, 3, 2]
	var same := true
	for i in 10:
		if absf(wave.wave_height(base, float(i) / 10.0) - wave.wave_height(shifted, float(i) / 10.0)) > 0.001:
			same = false
	assert_eq(same, false, "a different phase step draws a different wave")
	var phase_zero: Array[int] = [0, 0, 0]
	var phase_one: Array[int] = [0, 0, 1]
	assert_true(absf(wave.wave_height(phase_zero, 0.0)) < 0.001 and absf(wave.wave_height(phase_one, 0.0)) > 0.5, "at the start of the window phase zero is on the centre line and phase one is not")
	assert_eq([wave.KNOB_NAMES.size(), wave.KNOB_NAMES[2]], [3, "فاز"], "the third knob is the phase")
	# Mouse on the third knob.
	_set_known_wave(wave)
	_mouse_button(wave, wave.step_pos(2, 4), true)
	_mouse_button(wave, wave.step_pos(2, 4), false)
	assert_eq([wave.values[2], wave.selected], [4, 2], "a press on the third knob sets its step")
	wave.queue_free()
	await process_frame


func _test_wave_lock() -> void:
	var wave: Control = _new_wave()
	await process_frame
	var fake := FakeAudio.new()
	root.add_child(fake)
	_set_known_wave(wave)
	var done: Array = []
	wave.completed.connect(func() -> void: done.append(1))
	for knob in 3:
		wave.set_value(knob, 3)
	assert_eq([wave.is_solved(), wave.locked, wave.lock_progress, done.size()], [true, false, 0.0, 0], "three knobs on the target do not lock at once, the lock bar starts empty")
	wave.step(0.75)
	assert_true(absf(wave.lock_progress - 0.5) < 0.02 and not wave.locked, "after half of LOCK_TIME the bar is half full")
	# A knob that leaves the target empties the bar at once.
	wave.set_value(0, 2)
	assert_eq([wave.lock_progress, wave.locked, wave.matched_count()], [0.0, false, 2], "moving a knob off the target empties the lock bar")
	wave.set_value(0, 3)
	wave.step(0.6)
	assert_true(wave.lock_progress > 0.35 and wave.lock_progress < 0.45, "the bar fills again from zero")
	# A knob that leaves the target without set_value (a bump) empties it in the next step.
	wave.values[1] = 2
	wave.step(0.1)
	assert_eq([wave.lock_progress, wave.locked], [0.0, false], "the next step also empties the bar when a knob is off the target")
	wave.values[1] = 3
	wave.jitter_left = wave.JITTER_INTERVAL
	fake.played.clear()
	wave.step(wave.LOCK_TIME - 0.5)
	assert_true(wave.lock_progress > 0.6 and not wave.locked and fake.played.is_empty(), "before LOCK_TIME the bar is not full, nothing is locked and the beep has not played")
	wave.step(0.7)
	assert_eq([wave.locked, wave.lock_progress, done.size(), wave.status_text, fake.played], [true, 1.0, 1, wave.DONE_TEXT, ["beep_s"]], "a full bar locks the puzzle once with one beep")
	wave.step(10.0)
	assert_eq([done.size(), wave.set_value(0, 0), wave.jitter_knob], [1, false, -1], "a locked puzzle does nothing more: no input, no bumps")
	wave.reset(7)
	assert_eq([wave.locked, wave.lock_progress, wave.jitter_left, wave.jitter_knob], [false, 0.0, wave.JITTER_INTERVAL, -1], "a reset empties the lock bar and restarts the bump clock")
	fake.queue_free()
	wave.queue_free()
	await process_frame


## Seed 7 bump: the knob that blinks and its direction at the moment the blink starts.
func _warn_of(wave: Control) -> Array:
	_set_known_wave(wave)
	wave.step(wave.JITTER_INTERVAL - wave.BLINK_TIME + 0.1)
	return [wave.jitter_knob, wave.jitter_dir]


func _test_wave_jitter() -> void:
	var wave: Control = _new_wave()
	await process_frame
	var fake := FakeAudio.new()
	root.add_child(fake)
	_set_known_wave(wave)
	wave.step(3.3)
	assert_eq([wave.is_warning(), wave.jitter_knob, wave.status_text == wave.WARN_TEXT], [false, -1, false], "before the last 0.6 s nothing blinks")
	wave.step(0.2)
	var knob: int = wave.jitter_knob
	var dir: int = wave.jitter_dir
	assert_eq([wave.is_warning(), knob >= 0 and knob < 3, dir, wave.status_text], [true, true, 1, wave.WARN_TEXT], "0.6 s before the bump one knob blinks (a knob on step 0 can only go up) and the status warns")
	assert_eq([wave.values[0], wave.values[1], wave.values[2], fake.played.size()], [0, 0, 0, 0], "the blink moves nothing and makes no sound")
	wave.step(0.45)
	assert_eq([wave.jitter_knob, wave.values[knob], wave.is_warning()], [knob, 0, true], "the knob keeps blinking until the bump")
	wave.step(0.2)
	assert_eq([wave.values[knob], wave.is_warning(), wave.jitter_knob, wave.jitter_left > 3.0, fake.played], [1, false, -1, true, ["glitch"]], "then that knob moves one step with a glitch and the next bump is about 4 s away")
	var others := 0
	for other in 3:
		if other != knob and wave.values[other] != 0:
			others += 1
	assert_eq(others, 0, "a bump moves one knob only")
	# Same seed and time, same bump.
	var first: Array = _warn_of(wave)
	var second: Array = _warn_of(wave)
	assert_eq([first, second == first], [first, true], "the same seed gives the same knob and direction")
	# A bump is only a nudge: it never stops the puzzle (no failure, no ending).
	_set_known_wave(wave)
	wave.step(20.0)
	assert_eq([wave.locked, wave.jitter_left > 0.0 and wave.jitter_left <= wave.JITTER_INTERVAL], [false, true], "twenty seconds of bumps never end or fail the puzzle")
	# A bump during the lock bar empties it.
	_set_known_wave(wave)
	for k in 3:
		wave.set_value(k, 3)
	wave.step(0.5)
	wave.jitter_left = 0.35
	wave.step(0.5)
	assert_eq([wave.locked, wave.lock_progress, wave.matched_count()], [false, 0.0, 2], "a bump that lands during the lock bar breaks it and empties it")
	# Time only runs while the popup is open.
	fake.queue_free()
	wave.queue_free()
	await process_frame
	var play: Node2D = await _new_play()
	var antenna: Node2D = play.room.get_node("Antenna")
	antenna._ensure_popup()
	var puzzle: Control = antenna.puzzle
	puzzle.reset(7)
	var closed_before: float = puzzle.jitter_left
	puzzle._process(1.0)
	assert_eq([antenna.popup.is_open, puzzle.jitter_left], [false, closed_before], "while the popup is closed the puzzle's clock does not run")
	antenna.popup.open("آزمایش")
	puzzle._process(1.0)
	assert_true(puzzle.jitter_left < closed_before - 0.9, "while the popup is open the clock runs")
	antenna.popup.close()
	puzzle._process(1.0)
	assert_true(puzzle.jitter_left > closed_before - 0.5, "closing the popup stops the clock (and the unsolved close starts a fresh puzzle)")
	await _free_play(play)


func _test_style() -> void:
	# The shared style: fonts, spacing and the helpers.
	assert_eq([STYLE_SCRIPT.fa(12), STYLE_SCRIPT.fa(0), STYLE_SCRIPT.fa(305)], ["۱۲", "۰", "۳۰۵"], "the style writes numbers in Persian digits")
	var made: Label = STYLE_SCRIPT.make_label("X", 8, Color.WHITE)
	assert_eq([made.get_theme_font_size("font_size"), made.text_direction == Control.TEXT_DIRECTION_RTL, made.mouse_filter == Control.MOUSE_FILTER_IGNORE], [12, true, true], "a style label is never smaller than 12, explicit RTL, and ignores the mouse")
	made.free()
	assert_eq([STYLE_SCRIPT.status_rect(Vector2(496, 220)), STYLE_SCRIPT.MARGIN], [Rect2(0, 200, 496, 20), 16.0], "the status line is the bottom 20 px of the content area, the margin is 16")
	var work: Rect2 = STYLE_SCRIPT.work_rect(Vector2(496, 220))
	assert_true(work.position.x == 16.0 and work.end.x == 480.0 and work.end.y <= 200.0, "the free area keeps the margin and stays above the status line")
	var fonts: Array = [STYLE_SCRIPT.FONT_TITLE, STYLE_SCRIPT.FONT_STATUS, STYLE_SCRIPT.FONT_BODY, STYLE_SCRIPT.FONT_HINT, STYLE_SCRIPT.FONT_SOLVED]
	var small := 0
	for size_value in fonts:
		if size_value < STYLE_SCRIPT.FONT_MIN:
			small += 1
	assert_eq([small, STYLE_SCRIPT.FONT_MIN], [0, 12], "every font size of the style is at least 12")
	# The popup layout.
	var popup: CanvasLayer = _new_popup()
	root.add_child(popup)
	await process_frame
	popup.step_text = "۱/۳"
	popup.hint_text = "راهنمای آزمایشی"
	assert_eq(popup.open("عنوان"), true, "the styled popup opens")
	var title: Label = popup.find_child("TitleLabel", true, false)
	var step_label: Label = popup.find_child("StepLabel", true, false)
	var hint: Label = popup.find_child("HintLabel", true, false)
	var rule: Control = popup.find_child("TitleRule", true, false)
	var content: Control = popup.content
	var banner: Label = popup.find_child("SolvedLabel", true, false)
	assert_eq([title.text, step_label.text, step_label.visible, hint.text], ["عنوان", "۱/۳", true, "راهنمای آزمایشی"], "the title bar shows the title and the step number, the bottom shows the hint")
	assert_eq(popup.FRAME_SIZE, Vector2(520, 300), "the popup frame keeps its size")
	var frame_h: float = popup.FRAME_SIZE.y
	var bar_ok: bool = title.offset_bottom <= rule.offset_top and rule.offset_top < content.offset_top
	var bottom_ok: bool = frame_h + content.offset_bottom <= frame_h + hint.offset_top and hint.offset_bottom <= 0.0
	assert_eq([bar_ok, bottom_ok], [true, true], "title bar, rule, content, hint line are stacked top to bottom without overlap")
	var margins: Array = [rule.offset_left, -rule.offset_right, hint.offset_left, -hint.offset_right, step_label.offset_left]
	var wrong_margin := 0
	for m in margins:
		if m != STYLE_SCRIPT.MARGIN:
			wrong_margin += 1
	assert_eq(wrong_margin, 0, "the rule, the hint and the step number keep the 16 px margin")
	assert_true(step_label.offset_right <= title.offset_left and -title.offset_right >= STYLE_SCRIPT.MARGIN, "the step number and the title do not overlap")
	var small_labels := 0
	for l in popup.find_children("*", "Label", true, false):
		if (l as Label).get_theme_font_size("font_size") < 12:
			small_labels += 1
	assert_eq(small_labels, 0, "no label of the popup is smaller than 12")
	popup.hint_text = ""
	popup.step_text = ""
	assert_eq([hint.text, step_label.visible], [popup.HINT_TEXT, false], "an empty hint shows the default and an empty step number hides the label")
	assert_eq(banner.visible, false, "the solved banner is hidden until a puzzle is solved")
	popup.solve()
	assert_eq([banner.visible, banner.text, banner.offset_left, -banner.offset_right], [true, popup.SOLVED_TEXT, STYLE_SCRIPT.MARGIN, STYLE_SCRIPT.MARGIN], "the solved banner shows the same text inside the margins")
	popup.step(1.0)
	assert_eq([popup.is_open, popup.is_solved, banner.visible], [false, true, false], "the popup flow (solve, confirm, close) is unchanged")
	popup.queue_free()
	await process_frame
	# Each puzzle popup gets its step number and its hint from its panel.
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	for panel in [transmitter, antenna, message]:
		panel._ensure_popup()
	assert_eq([transmitter.popup.step_text, antenna.popup.step_text, message.popup.step_text], ["۱/۳", "۲/۳", "۳/۳"], "the three popups count the steps ۱/۳, ۲/۳, ۳/۳")
	assert_eq([transmitter.popup.hint_text, antenna.popup.hint_text, message.popup.hint_text], [transmitter.wires.popup_hint, antenna.puzzle.popup_hint, message.puzzle.popup_hint], "the three popups show their puzzle's hint")
	var status_lines := 0
	for pair in [[transmitter.wires, "StatusLabel"], [antenna.puzzle, "StatusLabel"], [message.puzzle, "StatusLabel"]]:
		var found: Array = (pair[0] as Control).find_children(pair[1], "Label", true, false)
		if found.size() == 1 and (found[0] as Label).anchor_top == 1.0 and (found[0] as Label).offset_top == -STYLE_SCRIPT.STATUS_HEIGHT:
			status_lines += 1
	assert_eq(status_lines, 3, "the cable, antenna and message puzzles each have exactly one status line at the fixed place")
	var hints_in_puzzles := 0
	for puzzle_node in [transmitter.wires, antenna.puzzle, message.puzzle]:
		if (puzzle_node as Control).find_child("HintLabel", true, false) != null:
			hints_in_puzzles += 1
	assert_eq(hints_in_puzzles, 0, "the hint line belongs to the popup: the puzzles have none of their own")
	await _free_play(play)


func _test_cc5_source() -> void:
	var style_src: String = FileAccess.get_file_as_string(STYLE_SCRIPT_PATH)
	assert_eq([style_src.contains("class_name "), style_src.contains("\nvar "), style_src.contains("res://assets/"), style_src.count("static func ") >= 7], [false, false, false, true], "the style is constants and static helpers only: no class_name, no variables, no picture file")
	var users := 0
	for script_name in ["popup", "wires", "wave", "compose", "nav_display"]:
		var text: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/%s_command_center.gd" % script_name)
		if text.contains("style_command_center.gd"):
			users += 1
	assert_eq(users, 5, "the popup, the three puzzles and the display use the shared style")
	var wave_src: String = FileAccess.get_file_as_string(WAVE_SCRIPT_PATH)
	var wires_src: String = FileAccess.get_file_as_string(WIRES_SCRIPT_PATH)
	var on_top: Array = []
	for pair in [[wave_src, "const LOCK_TIME"], [wave_src, "const JITTER_INTERVAL"], [wave_src, "const BLINK_TIME"], [wires_src, "const MOUSE_SLOP"], [wires_src, "const SPARK_TIME"]]:
		var src: String = pair[0]
		var at: int = src.find(pair[1])
		on_top.append(at >= 0 and at < src.find("\nfunc "))
	assert_eq(on_top, [true, true, true, true, true], "the lock time, the bump times and the mouse tolerance are constants at the top of the files")


func _test_mission() -> void:
	var m: Node = MISSION_SCRIPT.new()
	root.add_child(m)
	await process_frame
	var done: Array = []
	var ids: Array = []
	m.mission_completed.connect(func() -> void: done.append(1))
	m.objective_completed.connect(func(id: String) -> void: ids.append(id))
	m.on_puzzle_solved()
	m.on_puzzle_solved()
	assert_eq([m.puzzles_solved, m.is_complete, m.current_stage(), done.size(), ids], [2, false, 0, 0, []], "two solved puzzles do not complete the mission")
	assert_eq(m.current_text(), "هدف: ارسال پیام اضطراری (2/3)", "the objective line counts the puzzles")
	m.on_puzzle_solved()
	assert_eq([m.puzzles_solved, m.is_complete, m.current_stage(), done.size(), ids], [3, true, 3, 1, ["puzzles"]], "the third solved puzzle completes the mission at once")
	assert_eq(m.current_text(), OBJECTIVE_SENT % 0, "the objective line says the message was sent and asks for the archive")
	m.on_log_seen(1)
	m.on_log_seen(1)
	assert_eq([m.logs_read, m.current_text(), m.is_complete, done.size()], [1, OBJECTIVE_SENT % 1, true, 1], "a seen log raises the counter (never twice for the same count) and completes nothing again")
	m.on_log_seen(0)
	m.on_log_seen(9)
	assert_eq([m.logs_read, m.current_text(), done.size(), ids], [3, OBJECTIVE_ALL_READ, 1, ["puzzles"]], "the counter never goes down or past three; all read changes only the objective line")
	m.on_puzzle_solved()
	m.on_tower_activated()
	assert_eq([done.size(), ids.size(), m.try_transmit(), m.is_complete], [1, 1, false, true], "nothing completes twice and the old transmit console does nothing here")
	m.queue_free()
	await process_frame


## ---- Part 4f (cc7): the research archive and its logs reader --------------
## The team's three logs, word for word (title, text), and the warning line
## under the third.
const LOG_TITLES := ["ORION – Research Log 003 · Day 07 – Unusual Readings", "ORION – Research Log 004 · Day 09 – The Response", "ORION – Research Log 005 · Day 10 – Final Observation"]
const LOG_TEXTS := ["ناهنجاری فقط یک منبع انرژی ثابت نیست؛ ساختار انرژی‌اش در حال تغییر است. در یکی از آزمایش‌ها ارتباطات سفینه چند ثانیه دچار اختلال شد. یکی از اعضای تیم متوجه شد سیگنال‌های ناهنجاری شباهت عجیبی به الگوهای ارتباطی دارند. احتمال می‌دهم با پدیده‌ای پیچیده‌تر از یک ناهنجاری طبیعی روبه‌رو باشیم.", "هر بار که سفینه یک پالس اسکن می‌فرستاد، ناهنجاری هم واکنشی مشابه نشان می‌داد. انگار به حضور ما واکنش نشان می‌داد. هوش مصنوعی سفینه چند هشدار درباره‌ی افزایش سطح انرژی صادر کرده است. دستور داده‌ام فاصله‌ی سفینه از ناهنجاری حفظ شود، ولی بخشی از تیم می‌خواهد نزدیک‌تر شویم.", "در آخرین آزمایش، نمایشگرهای بخش فرماندهی داده‌های نامفهوم نشان دادند و ارتباطات برای لحظاتی قطع شد. ناهنجاری یک پالس انرژی شدید به سمت سفینه فرستاد که مستقیم به یکی از اعضای تیم خورد. بعد از آن رفتارش به‌شدت تغییر کرد و اسکن‌های پزشکی تغییرات غیرعادی در فعالیت مغزی‌اش نشان دادند. او دیگر مثل قبل رفتار نمی‌کند."]
const LOG_WARNING := "[WARNING: ENERGY LEVEL CRITICAL] [LIFE SUPPORT SYSTEM FAILURE] [SIGNAL LOST] [RECORDING TERMINATED]"
const OBJECTIVE_SENT := "پیام ارسال شد. آرشیو تحقیقاتی رو بخون (%d/3)"
const OBJECTIVE_ALL_READ := "همه‌ی لاگ‌ها رو خوندی."


func _new_reader() -> Control:
	var reader: Control = READER_SCRIPT.new()
	root.add_child(reader)
	reader.size = WIRES_SIZE
	return reader


## The reader alone: the three logs, flipping, "seen", the warning line.
func _test_reader() -> void:
	var reader: Control = _new_reader()
	var titles: Array = []
	var texts: Array = []
	var warnings: Array = []
	for entry in reader.LOGS:
		titles.append(entry["title"])
		texts.append(entry["text"])
		warnings.append(entry["warning"])
	assert_eq([titles, texts], [LOG_TITLES, LOG_TEXTS], "the three logs have the team's titles and texts, word for word")
	assert_eq([warnings, reader.LOG_COUNT], [["", "", LOG_WARNING], 3], "only the third log has the warning line")
	var seen_events: Array = []
	var read_events: Array = []
	var index_events: Array = []
	var completed_events: Array = []
	reader.log_seen.connect(func(count: int) -> void: seen_events.append(count))
	reader.all_read.connect(func() -> void: read_events.append(1))
	reader.index_changed.connect(func(at: int) -> void: index_events.append(at))
	reader.completed.connect(func() -> void: completed_events.append(1))
	assert_eq([reader.index, reader.seen_count(), reader.is_all_read(), reader.step_label(), reader.status_text, reader.warning_visible], [0, 0, false, "۱/۳", "لاگ‌های دیده‌شده: ۰ از ۳", false], "a fresh reader stands on log 1 with nothing seen")
	assert_eq([reader.show_current(), reader.show_current(), reader.seen_count(), seen_events, reader.status_text], [true, false, 1, [1], "لاگ‌های دیده‌شده: ۱ از ۳"], "a log counts as seen the first time it is shown, not again")
	assert_eq([reader.go(-1), reader.go(0), reader.index], [false, false, 0], "going back from the first log does nothing")
	assert_eq([reader.go(1), reader.index, reader.step_label(), reader.current_title(), seen_events, index_events], [true, 1, "۲/۳", LOG_TITLES[1], [1, 2], [1]], "next shows log 2, counts it and says the view moved")
	reader.handle_direction(Vector2i.LEFT)
	reader.handle_direction(Vector2i.UP)
	reader.handle_direction(Vector2i.DOWN)
	assert_eq([reader.index, seen_events], [0, [1, 2]], "left goes back (a seen log is not counted again), up and down do nothing")
	reader.handle_direction(Vector2i.RIGHT)
	assert_eq([reader.index, reader.warning_visible, reader.is_all_read()], [1, false, false], "right goes forward; log 2 has no warning line")
	reader.handle_direction(Vector2i.RIGHT)
	assert_eq([reader.index, reader.go(1), reader.index, reader.warning_visible, reader.current_warning()], [2, false, 2, true, LOG_WARNING], "the last log has no next one and shows its warning line")
	assert_eq([reader.seen_count(), seen_events, read_events.size(), reader.is_all_read(), reader.status_text, reader.status_color], [3, [1, 2, 3], 1, true, OBJECTIVE_ALL_READ, STYLE_SCRIPT.GREEN], "all three seen: said once, the status line turns green and says so")
	reader.go(-1)
	reader.go(1)
	assert_eq([seen_events.size(), read_events.size(), completed_events.size()], [3, 1, 0], "flipping again counts nothing twice and the reader never completes by itself")
	var body: Label = reader.find_child("BodyLabel", true, false)
	var warning_label: Label = reader.find_child("WarningLabel", true, false)
	var title_label: Label = reader.find_child("TitleLabel", true, false)
	var status_label: Label = reader.find_child("StatusLabel", true, false)
	assert_eq([title_label.text, body.text, warning_label.text, warning_label.visible, status_label.text], [LOG_TITLES[2], LOG_TEXTS[2], LOG_WARNING, true, OBJECTIVE_ALL_READ], "the labels show the log on screen")
	reader.go(-1)
	assert_eq([warning_label.visible, warning_label.text, body.text], [false, "", LOG_TEXTS[1]], "the warning line hides again on the other logs")
	reader.reset()
	assert_eq([reader.index, reader.seen_count(), reader.is_all_read(), index_events.back()], [0, 3, true, 0], "a reset goes back to log 1 and keeps what was seen")
	reader.reset(true)
	assert_eq([reader.index, reader.seen_count(), reader.is_all_read(), reader.status_text], [0, 0, false, "لاگ‌های دیده‌شده: ۰ از ۳"], "a full reset forgets what was seen")
	reader.show_current()
	reader.go(1)
	reader.go(1)
	assert_eq([seen_events.size(), read_events.size()], [6, 2], "after a full reset the logs count again")
	# Mouse: the two arrows.
	reader.reset(true)
	assert_eq([reader.prev_rect().intersects(reader.next_rect()), reader.screen_rect().intersects(reader.prev_rect()), Rect2(Vector2.ZERO, reader.size).encloses(reader.prev_rect()), Rect2(Vector2.ZERO, reader.size).encloses(reader.next_rect())], [false, false, true, true], "the arrows are apart, under the screen and inside the area")
	_mouse_button(reader, reader.next_rect().get_center(), true)
	_mouse_button(reader, reader.next_rect().get_center(), false)
	assert_eq(reader.index, 1, "a click on the right arrow shows the next log")
	_mouse_button(reader, reader.prev_rect().get_center(), true)
	assert_eq(reader.index, 0, "a click on the left arrow shows the previous log")
	_mouse_button(reader, Vector2(2, 2), true)
	_mouse_button(reader, reader.prev_rect().get_center(), true)
	assert_eq(reader.index, 0, "a click elsewhere or on a dead arrow does nothing")
	# Look: the text fits, the fonts keep the minimum, one status line.
	var fits := 0
	var too_small := 0
	for i in reader.LOG_COUNT:
		reader.index = i
		reader._refresh()
		if reader.body_line_count() <= reader.MAX_LINES:
			fits += 1
	for l in reader.find_children("*", "Label", true, false):
		if (l as Label).get_theme_font_size("font_size") < STYLE_SCRIPT.FONT_MIN:
			too_small += 1
	assert_eq([fits, too_small], [3, 0], "each log takes at most six lines and every font is at least 12")
	var labels: Array = reader.find_children("*", "Label", true, false)
	var rtl := 0
	var ltr := 0
	for l in labels:
		if (l as Label).text_direction == Control.TEXT_DIRECTION_RTL:
			rtl += 1
		elif (l as Label).text_direction == Control.TEXT_DIRECTION_LTR:
			ltr += 1
	assert_eq([labels.size(), rtl, ltr], [4, 2, 2], "four labels: the Persian log and status line are explicit RTL, the two English lines explicit LTR")
	assert_eq([status_label.anchor_top == 1.0, status_label.offset_top == -STYLE_SCRIPT.STATUS_HEIGHT, reader.find_children("StatusLabel", "Label", true, false).size()], [true, true, 1], "one status line at the fixed place")
	reader.queue_free()
	await process_frame


## The archive terminal in the room: locked until the message is sent, the
## counter in the HUD, the three states, the whole chain.
func _test_archive() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var hud: CanvasLayer = play.get_node("HUD")
	var mission: Node = play.mission
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var archive: Node2D = room.get_node("Archive")
	var fake: Node = _mock_audio(play)
	var completed: Array = []
	var objectives: Array = []
	var seen_events: Array = []
	var read_events: Array = []
	mission.mission_completed.connect(func() -> void: completed.append(1))
	mission.objective_completed.connect(func(id: String) -> void: objectives.append(id))
	archive.log_seen.connect(func(count: int) -> void: seen_events.append(count))
	archive.logs_read.connect(func() -> void: read_events.append(1))
	var ready_on: Color = archive.LIGHT_READY_COLOR
	var ready_off: Color = archive.LIGHT_BLINK_OFF_COLOR
	assert_eq([archive.name, archive.position, archive.is_in_group("interactable"), archive.is_in_group("puzzles"), archive.requires, archive.is_read, archive.has_signal("logs_read")], ["Archive", SPAWN + room.ARCHIVE_OFFSET, true, false, "Message", false, true], "the archive is an interactable but not a puzzle, it waits for the message and has the signal logs_read")
	assert_eq([archive.get_state(), archive.get_node("Light").color, archive.get_node("Look").kind], [archive.STATE_LOCKED, archive.LIGHT_OFF_COLOR, "archive"], "at the start the archive is locked: a steady red light")
	# Locked until the message is sent: E only says so.
	archive.interact()
	assert_eq([archive.popup == null, archive.message, hud.message_label.text, fake.played, fake.opened], [true, "پایگاه داده قفله. اول پیام اضطراری رو بفرست.", archive.LOCKED_TEXT, ["error"], 0], "E at the locked archive says the database is locked, plays the error sound and opens nothing")
	_solve_transmitter(transmitter)
	_solve_antenna(antenna)
	archive.interact()
	assert_eq([archive.popup == null, archive.get_state(), mission.current_text()], [true, archive.STATE_LOCKED, "هدف: ارسال پیام اضطراری (2/3)"], "the transmitter and the antenna do not open the archive; the objective is still the message")
	# The message goes out: the archive wakes up.
	_solve_message(message)
	assert_eq([mission.is_complete, completed, objectives, mission.puzzles_solved, mission.logs_read], [true, [1], ["puzzles"], 3, 0], "the third puzzle completes the mission once, as before")
	assert_eq([archive.get_state(), mission.current_text(), hud.objective_label.text], [archive.STATE_READY, OBJECTIVE_SENT % 0, OBJECTIVE_SENT % 0], "after the message the archive is ready and the HUD asks for the logs (0/3)")
	assert_eq(_light_colors([archive], [archive.get_node("Light")]), [ready_on, ready_off], "the ready archive blinks amber")
	# Reading.
	fake.played.clear()
	var opened_before: int = fake.opened
	archive.interact()
	var reader: Control = archive.puzzle
	var popup: CanvasLayer = archive.popup
	assert_eq([popup.is_open, popup.current_title, popup.step_text, popup.hint_text, reader.index, seen_events, fake.opened], [true, "آرشیو تحقیقاتی", "۱/۳", reader.HINT_TEXT, 0, [1], opened_before + 1], "E opens the popup on log 1 (seen), the title bar says ۱/۳")
	assert_eq([hud.objective_label.text, mission.logs_read, fake.played], [OBJECTIVE_SENT % 1, 1, []], "the HUD counts the first log; opening makes no sound")
	popup.direction_pressed.emit(Vector2i.RIGHT)
	assert_eq([reader.index, popup.step_text, seen_events, hud.objective_label.text, fake.played], [1, "۲/۳", [1, 2], OBJECTIVE_SENT % 2, ["click"]], "right shows log 2: the title bar follows, the counter goes up, a click")
	popup.direction_pressed.emit(Vector2i.LEFT)
	popup.direction_pressed.emit(Vector2i.LEFT)
	assert_eq([reader.index, popup.step_text, seen_events, mission.logs_read, fake.played], [0, "۱/۳", [1, 2], 2, ["click", "click"]], "left goes back (a seen log counts nothing new); at the first log it is silent")
	popup.direction_pressed.emit(Vector2i.RIGHT)
	popup.direction_pressed.emit(Vector2i.RIGHT)
	assert_eq([reader.index, popup.step_text, fake.played], [2, "۳/۳", ["click", "click", "click", "click", "glitch"]], "log 3 shows its warning line with one glitch")
	assert_eq([archive.is_read, read_events.size(), seen_events, archive.logs_seen(), mission.logs_read, reader.status_text], [true, 1, [1, 2, 3], 3, 3, OBJECTIVE_ALL_READ], "all three seen: logs_read once, the counter is 3, the status line says so")
	assert_eq([hud.objective_label.text, mission.current_text(), popup.is_open, popup.is_confirming(), archive.is_solved], [OBJECTIVE_ALL_READ, OBJECTIVE_ALL_READ, true, false, false], "the HUD says all logs are read; the popup stays open and the archive is no solved puzzle")
	archive.refresh()
	assert_eq([archive.get_state(), archive.get_node("Light").color, archive.get_node("Look").state, archive.interact_label], [archive.STATE_SOLVED, archive.LIGHT_ON_COLOR, archive.STATE_SOLVED, archive.SOLVED_LABEL], "the light is a steady green")
	assert_eq([mission.puzzles_solved, mission.is_complete, completed.size(), objectives, mission.get_objectives().size(), hud.puzzles_label.text.contains("3/3")], [3, true, 1, ["puzzles"], 3, true], "the archive changes no count: three puzzles, one completion, three board rows")
	var rows_done := 0
	for row in mission.get_objectives():
		if row["done"]:
			rows_done += 1
	assert_eq([rows_done, _count_in_subtree("puzzles", room)], [3, 3], "the board still ticks its three rows and the room still has three puzzles")
	# Closing and reading again.
	popup.close()
	assert_eq([popup.is_open, reader.index, reader.seen_count(), archive.is_read, paused], [false, 0, 3, true, false], "closing goes back to log 1 and keeps what was read")
	fake.played.clear()
	archive.interact()
	assert_eq([popup.is_open, reader.index, seen_events.size(), read_events.size(), fake.opened, fake.played], [true, 0, 3, 1, opened_before + 2, []], "E opens it again for re-reading; nothing is counted twice")
	_mouse_button(reader, reader.next_rect().get_center(), true)
	assert_eq([reader.index, popup.step_text, fake.played], [1, "۲/۳", ["click"]], "a click on the right arrow in the real popup shows the next log")
	popup.close()
	assert_eq(hud.objective_label.text, OBJECTIVE_ALL_READ, "the HUD keeps saying all logs are read")
	fake.queue_free()
	await _free_play(play)


## The archive's three looks: locked, ready, all read.
func _test_archive_look() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var message: Node2D = room.get_node("Message")
	var archive: Node2D = room.get_node("Archive")
	var look: Node2D = archive.get_node("Look")
	var light: Polygon2D = archive.get_node("Light")
	var panels: Array = [archive]
	var lights: Array = [light]
	var ready_on: Color = archive.LIGHT_READY_COLOR
	var ready_off: Color = archive.LIGHT_BLINK_OFF_COLOR
	assert_eq([look.kind, archive.interact_label, archive.find_children("*", "Sprite2D", true, false).size(), look.ARCHIVE_RECT.size, look.ARCHIVE_BAY_YS.size()], ["archive", "آرشیو تحقیقاتی", 0, Vector2(28, 34), 3], "the archive is a small server rack drawn in code (28 x 34, three bays)")
	assert_true(look.ARCHIVE_RECT.encloses(look.LIGHT_RECTS["archive"]), "the status light sits on the rack")
	assert_eq([archive.get_state(), look.state, light.color], [archive.STATE_LOCKED, look.STATE_LOCKED, archive.LIGHT_OFF_COLOR], "locked: dim, a steady red light")
	assert_true(look.shade(Color.WHITE).r < 0.5, "a locked archive is drawn dim")
	message.is_solved = true
	assert_eq(_light_colors(panels, lights), [ready_on, ready_off], "ready: the light blinks amber")
	_set_blink(panels, 0.0)
	assert_eq([archive.get_state(), look.state, look.is_lit(), look.shade(Color.WHITE)], [archive.STATE_READY, look.STATE_READY, true, Color.WHITE], "ready: normal brightness and an amber glow in the lit half")
	archive.is_read = true
	_set_blink(panels, 0.75)
	assert_eq([archive.get_state(), look.state, light.color, look.glow_color], [archive.STATE_SOLVED, look.STATE_SOLVED, archive.LIGHT_ON_COLOR, archive.LIGHT_ON_COLOR], "all logs read: a steady green light and a green glow")
	var held := 0
	archive.set_process(false)
	for st in 3:
		look.show_state(st, Color(1.0, 0.75, 0.25, 1.0), 0.5)
		await process_frame
		if look.state == st:
			held += 1
	archive.set_process(true)
	assert_eq(held, 3, "the archive is drawn in each of the three states")
	await _free_play(play)


func _test_cc7_source() -> void:
	var reader_src: String = FileAccess.get_file_as_string(READER_SCRIPT_PATH)
	var archive_src: String = FileAccess.get_file_as_string(ARCHIVE_SCRIPT_PATH)
	var scene_text: String = FileAccess.get_file_as_string("res://scenes/levels/rooms/command_center/archive_command_center.tscn")
	assert_eq([archive_src.contains("extends \"res://scripts/levels/rooms/command_center/panel_command_center.gd\""), scene_text.contains("res://scripts/levels/rooms/command_center/archive_command_center.gd"), scene_text.contains("\"interactable\""), scene_text.contains("\"puzzles\""), scene_text.contains("Sprite2D") or scene_text.contains("res://assets/")], [true, true, true, false, false], "the archive extends the module's panel base, its scene points at its script, is an interactable, no puzzle, no sprite")
	assert_eq([reader_src.contains("style_command_center.gd"), reader_src.contains("res://assets/"), reader_src.contains("class_name "), archive_src.contains("class_name ")], [true, false, false, false], "the reader uses the shared style; neither file uses a picture or a class_name")
	var on_top: Array = []
	for const_name in ["const LOGS", "const MAX_LINES", "const BODY_FONT_SIZE"]:
		var at: int = reader_src.find(const_name)
		on_top.append(at >= 0 and at < reader_src.find("\nfunc "))
	assert_eq(on_top, [true, true, true], "the logs and the sizes are constants at the top of the reader")
	assert_eq([READER_SCRIPT.TITLE_FONT_SIZE >= 12, READER_SCRIPT.BODY_FONT_SIZE >= 12, READER_SCRIPT.WARNING_FONT_SIZE >= 12], [true, true, true], "the reader's fonts are at least 12")
	var wiring_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/wiring_command_center.gd")
	assert_eq([wiring_src.contains("log_seen"), wiring_src.contains("on_log_seen")], [true, true], "the wiring passes the archive's count on to the mission")


## ---- Part 4g (cc8): the code looks the same everywhere ---------------------
## What a snapshot of the places is: the order of the endings, the boxes and
## the texts the ten ending labels show.
func _places_snapshot(compose: Control) -> String:
	var text: String = str(compose.orders)
	for row in compose.ROW_COUNT:
		for slot in compose.ROW_OPTION_COUNTS[row]:
			text += "|%s|%s" % [compose.option_rect(row, slot), (compose.get_node("Option%d_%d" % [row, slot]) as Label).text]
	return text


func _test_shown_code() -> void:
	var compose: Control = _new_compose()
	var nav: Node2D = NAV_SCRIPT.new()
	var wrapped: String = STYLE_SCRIPT.ltr("۴۷-۱۳")
	assert_eq([STYLE_SCRIPT.LTR_START.unicode_at(0), STYLE_SCRIPT.LTR_END.unicode_at(0), wrapped.length(), wrapped.begins_with(STYLE_SCRIPT.LTR_START), wrapped.ends_with(STYLE_SCRIPT.LTR_END), STYLE_SCRIPT.strip_ltr(wrapped), STYLE_SCRIPT.strip_ltr("abc")], [0x202A, 0x202C, 7, true, true, "۴۷-۱۳", "abc"], "ltr() wraps a text in a left-to-right embedding (two marks with no width) and strip_ltr() takes them off again")
	var plain_gaps := 0
	var option_gaps := 0
	var nav_gaps := 0
	var sentence_gaps := 0
	var other_gaps := 0
	for seed_value in range(1, COMPOSE_SEEDS + 1):
		var code: String = nav.roll(seed_value)
		compose.set_sector_code(code)
		compose.reset(seed_value)
		if code.contains(STYLE_SCRIPT.LTR_START) or code.contains(STYLE_SCRIPT.LTR_END) or compose.sector_code != code or nav.sector_code != code or compose.option_text(1, 0) != code:
			plain_gaps += 1
		for slot in 4:
			if (compose.get_node("Option1_%d" % slot) as Label).text != STYLE_SCRIPT.ltr(compose.slot_text(1, slot)):
				option_gaps += 1
		var right_label: Label = compose.get_node("Option1_%d" % compose.right_slot(1))
		if not nav.display_text().ends_with(right_label.text) or STYLE_SCRIPT.strip_ltr(right_label.text) != code:
			nav_gaps += 1
		compose.choose(1, compose.right_slot(1))
		if (compose.get_node("Sentence1") as Label).text != "موقعیت ما: " + STYLE_SCRIPT.ltr(code):
			sentence_gaps += 1
		for row in [0, 2]:
			for slot in 3:
				if (compose.get_node("Option%d_%d" % [row, slot]) as Label).text != compose.slot_text(row, slot):
					other_gaps += 1
	assert_eq([plain_gaps, option_gaps], [0, 0], "sector_code stays plain text; every ending of the position row shows it through ltr()")
	assert_eq([nav_gaps, sentence_gaps, other_gaps], [0, 0, 0], "the right ending and the navigation display show the code with the same marks, the filled sentence too; the other rows are shown as they are")
	var nav_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/nav_display_command_center.gd")
	var compose_src: String = FileAccess.get_file_as_string(COMPOSE_SCRIPT_PATH)
	assert_eq([nav_src.contains("STYLE.ltr(sector_code)"), compose_src.contains("STYLE.ltr(text) if row == COORD_ROW")], [true, true], "both places use the one helper from the style file")
	compose.queue_free()
	nav.free()
	await process_frame


## ---- Part 4h (cc8): the endings never move except in reset() ---------------
func _test_fixed_places() -> void:
	var compose: Control = _new_compose()
	var moved := 0
	var same_seed_gaps := 0
	var differ := 0
	for seed_value in range(1, 13):
		compose.reset(seed_value)
		var before: String = _places_snapshot(compose)
		var orders_before: String = str(compose.orders)
		# The keyboard cursor over every row and ending.
		for step in 14:
			for direction in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]:
				compose.handle_direction(direction)
		if _places_snapshot(compose) != before:
			moved += 1
		# A wrong ending in every row, then the right ones in the first two.
		for row in compose.ROW_COUNT:
			compose.choose(row, _slot_of(compose, row, 1))
		if _places_snapshot(compose) != before:
			moved += 1
		compose.choose(0, compose.right_slot(0))
		compose.choose(1, compose.right_slot(1))
		for step in 8:
			for direction in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.DOWN]:
				compose.handle_direction(direction)
		if _places_snapshot(compose) != before:
			moved += 1
		# The mouse on the last row, then the send button.
		_mouse_button(compose, compose.option_rect(2, _slot_of(compose, 2, 2)).get_center(), true)
		_mouse_button(compose, compose.option_rect(2, _slot_of(compose, 2, 2)).get_center(), false)
		_mouse_button(compose, compose.option_rect(2, compose.right_slot(2)).get_center(), true)
		_mouse_button(compose, compose.option_rect(2, compose.right_slot(2)).get_center(), false)
		compose.begin_hold()
		compose.step(0.3)
		compose.end_hold()
		if _places_snapshot(compose) != before:
			moved += 1
		_send_all(compose)
		if _places_snapshot(compose) != before or not compose.locked:
			moved += 1
		# Only reset() puts them in a new order: the same seed gives the same one.
		compose.reset(seed_value)
		if _places_snapshot(compose) != before:
			same_seed_gaps += 1
		compose.reset(seed_value + 100)
		if str(compose.orders) != orders_before:
			differ += 1
	assert_eq(moved, 0, "moving the cursor, choosing wrong or right endings, clicking, holding and sending never move an ending or change a box")
	assert_eq(same_seed_gaps, 0, "reset() with the same seed puts every ending back at the same place")
	assert_true(differ > 0, "reset() with another seed can put the endings in another order")
	# The three facts: unchanged facts change nothing, new ones make a fresh puzzle.
	compose.set_facts("", "", 0)
	compose.reset(5)
	compose.choose(0, compose.right_slot(0))
	var snapshot: String = _places_snapshot(compose)
	compose.set_facts("", "", 0)
	compose.set_facts(compose.DEFAULT_NAME, compose.DEFAULT_CODE, compose.DEFAULT_CHANNEL)
	assert_eq([_places_snapshot(compose) == snapshot, compose.rows_done(), compose.mark_at(0, compose.right_slot(0))], [true, 1, compose.MARK_RIGHT], "giving the facts it already has changes nothing: no reset, the right ending stays chosen")
	compose.set_facts("ORBIT", "۱۲-۳۴", 7)
	assert_eq([compose.ship_name, compose.sector_code, compose.channel, compose.rows_done(), compose.is_valid_layout(), compose.option_text(0, 0), compose.option_text(1, 0), compose.option_text(2, 0)], ["ORBIT", "۱۲-۳۴", 7, 0, true, "ORBIT", "۱۲-۳۴", "۷"], "new facts make a fresh valid puzzle that holds them")
	compose.set_facts("", "", 10)
	assert_eq([compose.ship_name, compose.sector_code, compose.channel, compose.is_valid_layout()], [compose.DEFAULT_NAME, compose.DEFAULT_CODE, compose.DEFAULT_CHANNEL, true], "a missing name, a missing code and a channel outside 1..9 mean the objects are missing: the defaults are used")
	compose.set_channel(0)
	compose.set_ship_name("")
	assert_eq([compose.channel, compose.ship_name, compose.is_valid_layout()], [compose.DEFAULT_CHANNEL, compose.DEFAULT_NAME, true], "an empty name and channel 0 give the defaults too")
	compose.queue_free()
	await process_frame


## ---- Part 4i (cc8): the facts come from the three objects ------------------
func _test_facts() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var hud: CanvasLayer = play.get_node("HUD")
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	# The antenna's channel: a number from 1 to 9, the same seed the same one.
	var range_gaps := 0
	var seed_gaps := 0
	var seen := {}
	for seed_value in range(1, 41):
		var first: int = antenna.roll_channel(seed_value)
		if first < antenna.CHANNEL_MIN or first > antenna.CHANNEL_MAX:
			range_gaps += 1
		if antenna.roll_channel(seed_value) != first or antenna.channel != first:
			seed_gaps += 1
		seen[first] = true
	assert_eq([range_gaps, seed_gaps, seen.size() > 1, antenna.CHANNEL_MIN, antenna.CHANNEL_MAX], [0, 0, true, 1, 9], "the channel is a number from 1 to 9, the same seed gives the same channel, other seeds give other ones")
	var channel: int = antenna.roll_channel(13)
	var channel_text: String = "کانال %s" % STYLE_SCRIPT.fa(channel)
	assert_eq([transmitter.ship_name, transmitter.SHIP_NAME, antenna.channel], ["ORION", "ORION", channel], "the transmitter carries the name ORION and the antenna its channel")
	# The transmitter: after the repair every E reads the name on its body.
	_solve_transmitter(transmitter)
	transmitter.interact()
	var first_said: String = hud.message_label.text
	hud.message_label.text = ""
	transmitter.interact()
	assert_eq([first_said, hud.message_label.text], ["روی بدنه‌ی فرستنده نوشته: ORION", "روی بدنه‌ی فرستنده نوشته: ORION"], "a repaired transmitter says what is written on its body, every time")
	# The antenna's popup shows the channel in its one status line.
	antenna.interact()
	var wave: Control = antenna.puzzle
	var status: Label = wave.get_node("StatusLabel")
	assert_eq([wave.channel, status.text.ends_with(channel_text), status.text.begins_with(wave.status_text), wave.status_text.contains("کانال")], [channel, true, true, false], "the antenna popup's status line ends with the channel; the wave's own status text is untouched")
	wave.set_value(0, wave.target[0])
	assert_eq([status.text.ends_with(channel_text), status.text.begins_with(wave.status_text)], [true, true], "the channel stays in the status line while the knobs are tuned")
	antenna.popup.close()
	antenna.interact()
	assert_eq([status.text.ends_with(channel_text), antenna.puzzle == wave], [true, true], "a fresh puzzle after an unsolved close still shows the channel")
	var changed_seed := 21
	while antenna.roll_channel(changed_seed) == channel:
		changed_seed += 1
	var new_channel: int = antenna.channel
	assert_eq([status.text.ends_with("کانال %s" % STYLE_SCRIPT.fa(new_channel)), wave.channel], [true, new_channel], "a new channel reaches an open popup at once")
	for knob in wave.KNOB_COUNT:
		wave.set_value(knob, wave.target[knob])
	wave.step(wave.LOCK_TIME + 0.3)
	antenna.popup.step(1.0)
	antenna.interact()
	var tuned_first: String = hud.message_label.text
	hud.message_label.text = ""
	antenna.interact()
	assert_eq([antenna.is_solved, tuned_first, hud.message_label.text], [true, "کانال %s فعال شد" % STYLE_SCRIPT.fa(new_channel), "کانال %s فعال شد" % STYLE_SCRIPT.fa(new_channel)], "a tuned antenna says which channel is on, every time")
	# The message console reads both from its siblings.
	assert_eq([message.transmitter_name(), message.antenna_channel(), message.TRANSMITTER_NODE, message.ANTENNA_NODE], ["ORION", new_channel, "Transmitter", "Antenna"], "the console reads the name of its sibling Transmitter and the channel of its sibling Antenna")
	message.interact()
	var compose: Control = message.puzzle
	var channel_options: Array = compose.option_lists[2]
	var distinct := {}
	for option in channel_options:
		distinct[str(option)] = true
	assert_eq([compose.ship_name, compose.channel, compose.option_text(0, 0), compose.option_text(2, 0), compose.is_valid_layout()], ["ORION", new_channel, "ORION", STYLE_SCRIPT.fa(new_channel), true], "the message holds the transmitter's name and the antenna's channel as its right endings")
	assert_eq([compose.option_text(0, 1), compose.option_text(0, 2), channel_options.size(), distinct.size(), channel_options.slice(1).has(channel_options[0])], ["ORBIT", "ORIEL", 3, 3, false], "the two wrong names are ORBIT and ORIEL; the three channels are different and one is right")
	message.popup.close()
	var changed_again := 77
	while antenna.roll_channel(changed_again) == new_channel:
		changed_again += 1
	message.interact()
	assert_eq([compose.channel, compose.option_text(2, 0), compose.is_valid_layout()], [antenna.channel, STYLE_SCRIPT.fa(antenna.channel), true], "a new channel reaches the message the next time it opens")
	message.popup.close()
	# Missing objects (the full level): the console reports nothing and the
	# message uses its own fixed facts; the objects' own values are read.
	var holder := Node2D.new()
	var bare: Node2D = MESSAGE_SCRIPT.new()
	holder.add_child(bare)
	var parentless: Node2D = MESSAGE_SCRIPT.new()
	assert_eq([bare.transmitter_name(), bare.antenna_channel(), parentless.transmitter_name(), parentless.antenna_channel()], ["", 0, "", 0], "without a transmitter and an antenna (or without a parent) the console reports no name and no channel")
	parentless.free()
	var fake_transmitter: Node2D = TRANSMITTER_SCRIPT.new()
	fake_transmitter.name = "Transmitter"
	fake_transmitter.ship_name = "ORBIT"
	var fake_antenna: Node2D = ANTENNA_SCRIPT.new()
	fake_antenna.name = "Antenna"
	holder.add_child(fake_transmitter)
	holder.add_child(fake_antenna)
	fake_antenna.roll_channel(5)
	assert_eq([bare.transmitter_name(), bare.antenna_channel()], ["ORBIT", fake_antenna.channel], "siblings with those names give their name and channel")
	holder.free()
	await _free_play(play)


## ---- Part 4j (cc8): any name, code and channel gives a message that can be sent
func _test_facts_solvable() -> void:
	var compose: Control = _new_compose()
	var nav: Node2D = NAV_SCRIPT.new()
	var names: Array = ["ORION", "ORBIT", "ORIEL", "OSIRIS"]
	var persian_digits := "۱۲۳۴۵۶۷۸۹"
	var bad_layouts := 0
	var never_sent := 0
	var name_gaps := 0
	var channel_gaps := 0
	var rights := {}
	for seed_value in range(1, COMPOSE_SEEDS + 1):
		for number in range(1, 10):
			var ship: String = names[(seed_value + number) % names.size()]
			compose.set_facts(ship, nav.roll(seed_value + number), number)
			compose.reset(seed_value * 10 + number)
			if not compose.is_valid_layout():
				bad_layouts += 1
			var name_options: Array = compose.option_lists[0]
			if name_options.size() != 3 or str(name_options[0]) != ship or name_options.slice(1).has(ship) or name_options[1] == name_options[2]:
				name_gaps += 1
			var channel_options: Array = compose.option_lists[2]
			var digits := {}
			for option in channel_options:
				if str(option).length() != 1 or not persian_digits.contains(str(option)):
					channel_gaps += 1
				digits[str(option)] = true
			if digits.size() != 3 or str(channel_options[0]) != STYLE_SCRIPT.fa(number):
				channel_gaps += 1
			rights[compose.right_slot(2)] = true
			_fill_right(compose)
			_send_all(compose)
			if not compose.is_ready() or not compose.locked:
				never_sent += 1
	assert_eq([bad_layouts, never_sent], [0, 0], "every seed, name and channel gives a legal layout and a message that can be sent")
	assert_eq([name_gaps, channel_gaps], [0, 0], "three different names with the right one first; three different single-digit channels with the right one first")
	assert_true(rights.size() > 1, "the right channel moves around between seeds")
	compose.queue_free()
	nav.free()
	await process_frame


## ---- Part 4k (cc8): the minimap dots of the four tasks --------------------
func _dot_colors(map: Control) -> Array:
	var colors: Array = []
	for tower in map.towers:
		match map.tower_state(tower):
			2:
				colors.append(map.COLOR_TOWER_ONLINE)
			1:
				colors.append(map.COLOR_TOWER_POWERED)
			_:
				colors.append(map.COLOR_TOWER_OFF)
	return colors


func _test_minimap_dots() -> void:
	var play: Node2D = await _new_play()
	var room: Node2D = play.room
	var hud: CanvasLayer = play.get_node("HUD")
	var map: Control = hud.minimap
	var transmitter: Node2D = room.get_node("Transmitter")
	var antenna: Node2D = room.get_node("Antenna")
	var message: Node2D = room.get_node("Message")
	var archive: Node2D = room.get_node("Archive")
	var display: Node2D = room.get_node("NavDisplay")
	var names: Array = []
	for tower in map.towers:
		names.append(str(tower.name))
	assert_eq([names, map.towers.has(display)], [["Transmitter", "Antenna", "Message", "Archive"], false], "the minimap gets the four task objects, in this order, and not the navigation display")
	var green: Color = map.COLOR_TOWER_ONLINE
	var amber: Color = map.COLOR_TOWER_POWERED
	var grey: Color = map.COLOR_TOWER_OFF
	assert_eq(_dot_colors(map), [amber, grey, grey, grey], "at the start only the transmitter is its turn: amber; the others are locked: grey")
	assert_eq([transmitter.is_active, transmitter.power_restored, antenna.is_active, antenna.power_restored, display.is_active, display.power_restored], [false, true, false, false, false, true], "the dot properties follow get_state(): ready = power_restored, locked = neither")
	_solve_transmitter(transmitter)
	assert_eq([_dot_colors(map), transmitter.is_active, transmitter.power_restored], [[green, amber, grey, grey], true, false], "after the transmitter: green, amber, grey, grey (done = is_active, not power_restored)")
	_solve_antenna(antenna)
	assert_eq(_dot_colors(map), [green, green, amber, grey], "after the antenna: green, green, amber, grey")
	_solve_message(message)
	assert_eq(_dot_colors(map), [green, green, green, amber], "after the message: the archive is amber")
	archive.interact()
	archive.popup.direction_pressed.emit(Vector2i.RIGHT)
	assert_eq(_dot_colors(map), [green, green, green, amber], "one or two logs read: the archive is still amber")
	archive.popup.direction_pressed.emit(Vector2i.RIGHT)
	assert_eq([_dot_colors(map), archive.is_read, archive.is_active, archive.power_restored], [[green, green, green, green], true, true, false], "all three logs read: every dot is green")
	archive.popup.close()
	assert_eq([_dot_colors(map), message.is_solved, archive.is_solved], [[green, green, green, green], true, false], "closing the archive changes no dot (the archive itself is never solved, only read)")
	# A room without those objects gives the minimap no dots.
	var empty_root := Node2D.new()
	root.add_child(empty_root)
	var lone: Node = WIRING_SCRIPT.new()
	lone._root = empty_root
	assert_eq([lone.task_dot_nodes().size(), lone.TASK_DOT_NAMES], [0, ["Transmitter", "Antenna", "Message", "Archive"]], "with none of the four objects in the room the list stays empty")
	lone.free()
	empty_root.queue_free()
	await _free_play(play)


## Source rules for cc8: the dot properties are computed, not kept; the wave
## and the wires are as they were; the shared minimap files are not touched.
func _test_cc8_source() -> void:
	var panel_src: String = FileAccess.get_file_as_string(PANEL_SCRIPT_PATH)
	var wave_src: String = FileAccess.get_file_as_string(WAVE_SCRIPT_PATH)
	var wires_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/wires_command_center.gd")
	var wiring_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/command_center/wiring_command_center.gd")
	assert_eq([panel_src.count("is_active ="), panel_src.count("power_restored ="), panel_src.contains("return get_state() == STATE_SOLVED"), panel_src.contains("return get_state() == STATE_READY")], [0, 0, true, true], "is_active and power_restored are worked out from get_state() when read; nothing sets them")
	assert_eq([wave_src.contains("channel"), wires_src.contains("channel"), wave_src.contains("ship_name"), wires_src.contains("ship_name")], [false, false, false, false], "the wave and the wires files know nothing of the new facts")
	assert_eq([wiring_src.contains("hud.setup_minimap(areas, no_walls, _player, task_dot_nodes(), [], [])"), wiring_src.contains("NavDisplay")], [true, false], "the wiring gives the minimap the task nodes and never the display")
	var shared_leaks := 0
	for shared_path in ["res://scripts/ui/minimap.gd", "res://scripts/ui/hud.gd", "res://scenes/ui/hud.tscn"]:
		var shared_text: String = FileAccess.get_file_as_string(shared_path)
		for new_name in NEW_NAMES:
			if shared_text.contains(new_name):
				shared_leaks += 1
	assert_eq(shared_leaks, 0, "the shared minimap and HUD files do not refer to the module")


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
	assert_eq(board.board_title(), BOARD_TITLE, "the board title names the room")
	assert_eq(board.PANEL_SIZE, Vector2(560, 330), "the panel fits the 640x360 viewport")
	# (b) get_objectives(): the contract rows, three objectives.
	var rows: Array = mission.get_objectives()
	assert_eq(rows.size(), 3, "three objectives")
	var ids: Array = []
	var titles: Array = []
	var dones: Array = []
	var hints_ok := 0
	for row in rows:
		ids.append(row["id"])
		titles.append(row["title"])
		dones.append(row["done"])
		var hint: String = str(row["hint"])
		if hint != "" and not hint.contains("چپ") and not hint.contains("راست"):
			hints_ok += 1
	assert_eq(ids, OBJECTIVE_IDS, "the objective ids are transmitter, antenna and emergency_message")
	assert_eq(titles, OBJECTIVE_TITLES, "the objectives are the transmitter repair, the antenna tuning and the emergency message")
	assert_eq(dones, [false, false, false], "none is done on entry")
	assert_eq(hints_ok, 3, "every hint says what to do, not how to solve it")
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
	var panel: Node2D = play.room.get_node("Transmitter")
	panel.solved.emit()
	var after: Array = mission.get_objectives()
	assert_eq([after[0]["done"], mission.get("_done")], [true, {"Transmitter": true}], "solving the panel ticks the first objective")
	assert_eq([after[1]["done"], after[2]["done"]], [false, false], "the other two stay open")
	mission._open_board()
	assert_eq(board.objectives()[0]["done"], true, "the open board shows the tick")
	mission._close_board()
	# (f) B does nothing while a puzzle popup is open (the tree is paused).
	var popup: CanvasLayer = _new_popup()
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
	for node_name in ["Transmitter", "Antenna", "Message", "NavDisplay", "Archive"]:
		absent.append(room.get_node_or_null(node_name) == null)
	assert_eq([room.standalone, absent], [false, [true, true, true, true, true]], "in the reassembled level the room builds no puzzle objects, no display and no archive")
	assert_eq(get_nodes_in_group("puzzles").size(), 0, "no puzzle node leaks into the group")
	room.queue_free()
	await process_frame


## ---- Part 7: the module stays on its own ----------------------------------
## Every .gd and .tscn file of the module (both folders).
func _module_files() -> Array:
	var files: Array = []
	for dir_path in MODULE_DIRS:
		for file_name in DirAccess.get_files_at(dir_path):
			if file_name.ends_with(".gd") or file_name.ends_with(".tscn"):
				files.append(dir_path + file_name)
	return files


func _test_module() -> void:
	var files: Array = _module_files()
	assert_true(files.size() >= 20, "the module's files are found (%d)" % files.size())
	var other_refs := 0
	var class_names := 0
	var missing_assets := 0
	for path in files:
		var text: String = FileAccess.get_file_as_string(path)
		for other in OTHER_ROOMS:
			if text.contains("rooms/" + other + "/"):
				other_refs += 1
		if path.ends_with(".gd") and _declares_class_name(path):
			class_names += 1
		var at: int = text.find("res://assets/")
		while at >= 0:
			var stop: int = at
			while stop < text.length() and text[stop] != "\"" and text[stop] != "'" and text[stop] != "\n" and text[stop] != "\r":
				stop += 1
			var asset_path: String = text.substr(at, stop - at)
			if not FileAccess.file_exists(asset_path) and not ResourceLoader.exists(asset_path):
				missing_assets += 1
			at = text.find("res://assets/", stop)
	var ship_word := 0
	for path in files:
		if FileAccess.get_file_as_string(path).contains("کشتی"):
			ship_word += 1
	assert_eq(ship_word, 0, "no text of the module says «کشتی»: the ship is always «سفینه»")
	assert_eq(other_refs, 0, "no file of the module refers to another room's folder")
	assert_eq(class_names, 0, "no script of the module declares a global class_name")
	assert_eq(missing_assets, 0, "every asset the module uses already exists")
	var word_hits := 0
	var zwnj_misplaced := 0
	for script_path in NEW_SCRIPTS:
		var src: String = FileAccess.get_file_as_string(script_path)
		for word in OTHER_ROOM_WORDS:
			if src.contains(word):
				word_hits += 1
		for i in src.length():
			if src.unicode_at(i) == 0x200C:
				var before: int = src.unicode_at(i - 1) if i > 0 else 0x20
				var next: int = src.unicode_at(i + 1) if i + 1 < src.length() else 0x20
				if before < 0x0600 or before > 0x06FF or next < 0x0600 or next > 0x06FF:
					zwnj_misplaced += 1
	assert_eq(word_hits, 0, "the new scripts never name another room")
	assert_eq(zwnj_misplaced, 0, "the half-space only stands between Persian letters")
	var missing_scripts := 0
	for script_path in NEW_SCRIPTS:
		if load(script_path) == null:
			missing_scripts += 1
	assert_eq(missing_scripts, 0, "all the new scripts load")
