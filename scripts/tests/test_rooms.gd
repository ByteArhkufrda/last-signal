extends SceneTree
## Last Signal — headless room tests (2026-11-15).
##
## Run: godot --headless --path . --script res://scripts/tests/test_rooms.gd
## Exit code 0 = all pass, 1 = any failure. No bare assert() (it hangs
## the run). A room whose scene does not exist yet is SKIPPED (its
## branch has not landed), not failed — the split lands room by room.
##
## For every split room this verifies, standalone via its own
## play_<room>.tscn: the floor covers exactly the room's tile rect,
## the floor covers exactly the room's tile rect, the expected nodes
## exist at their exact positions, the wiring sets the area, the
## robot(s) patrol inside the room, a nav path exists from the spawn,
## and — against one assembled level instance — the standalone nav
## grid agrees cell for cell with the full level's grid.
##
## Local-coordinate contract (2026-11-23): every position in
## ROOM_CHECKS is LOCAL — the room's own (0, 0) origin. "offset" is
## the room's station position in tiles; the assembled level must show
## each node at local + offset * 16, and the standalone nav grid cell
## (local) must match the assembled grid cell (local + offset).

const ROOM_SCENES := {
	"command_center": "res://scenes/levels/rooms/command_center/command_center.tscn",
	"medical_wing": "res://scenes/levels/rooms/medical_wing/medical_wing.tscn",
	"laboratory": "res://scenes/levels/rooms/laboratory/laboratory.tscn",
	"engine_room": "res://scenes/levels/rooms/engine_room/engine_room.tscn",
	"communications": "res://scenes/levels/rooms/communications/communications.tscn",
}
## Each room's own standalone launcher (absolute separation: no shared
## launcher file).
const PLAY_SCENES := {
	"command_center": "res://scenes/levels/rooms/command_center/play_command_center.tscn",
	"medical_wing": "res://scenes/levels/rooms/medical_wing/play_medical_wing.tscn",
	"laboratory": "res://scenes/levels/rooms/laboratory/play_laboratory.tscn",
	"engine_room": "res://scenes/levels/rooms/engine_room/play_engine_room.tscn",
	"communications": "res://scenes/levels/rooms/communications/play_communications.tscn",
}
## area, LOCAL tile rect, LOCAL standalone spawn, a walkable LOCAL
## target cell for the nav-path check, expected named nodes with LOCAL
## positions, expected group sizes inside the room, expected children
## of the "Walls_<key>" body (3 per wall rect: shape + visual +
## highlight), and the room's station offset in tiles.
const ROOM_CHECKS := {
	"command_center": {
		"area": "کنترل مرکزی", "tile_rect": Rect2i(0, 0, 40, 23),
		"offset": Vector2i(0, 0),
		"spawn": Vector2(320, 184), "target_cell": Vector2i(10, 10),
		"nodes": {
			"Tower1": Vector2(80, 48), "Tower2": Vector2(320, 48),
			"Tower3": Vector2(480, 320), "TransmitConsole": Vector2(320, 100),
			"BreakerPanel": Vector2(40, 204), "WirePanel": Vector2(600, 204),
			"FuseBox": Vector2(320, 336), "SecurityRobot": Vector2(200, 120),
			"ConsoleA": Vector2(120, 100), "ConsoleB": Vector2(560, 40),
			"Door": Vector2(568, 64), "Crate": Vector2(168, 88),
			"HiddenEnergyCell": Vector2(96, 280), "HiddenBattery": Vector2(560, 320),
			"VisiblePickup": Vector2(120, 320), "HiddenFuse": Vector2(600, 100),
		},
		"towers": 3, "puzzles": 3, "enemies": 1, "wall_children": 12,
	},
	"medical_wing": {
		"area": "بخش پزشکی", "tile_rect": Rect2i(0, 0, 40, 23),
		"offset": Vector2i(40, 0),
		"spawn": Vector2(64, 256), "target_cell": Vector2i(10, 10),
		"nodes": {
			"ScannerRobot": Vector2(260, 120), "MedBedStandard": Vector2(60, 64),
		},
		"towers": 0, "puzzles": 0, "enemies": 1, "wall_children": 18,
	},
	"laboratory": {
		"area": "آزمایشگاه تحقیقاتی", "tile_rect": Rect2i(0, 0, 40, 23),
		"offset": Vector2i(0, 23),
		"spawn": Vector2(320, 32), "target_cell": Vector2i(10, 7),
		"nodes": {"LabRobot": Vector2(200, 192)},
		"towers": 0, "puzzles": 0, "enemies": 1, "wall_children": 18,
	},
	"engine_room": {
		"area": "نیروگاه", "tile_rect": Rect2i(0, 0, 40, 23),
		"offset": Vector2i(40, 23),
		"spawn": Vector2(60, 32), "target_cell": Vector2i(10, 7),
		"nodes": {"PowerScanner": Vector2(360, 152)},
		"towers": 0, "puzzles": 0, "enemies": 1, "wall_children": 21,
	},
	"communications": {
		"area": "محوطه‌ی مخابرات", "tile_rect": Rect2i(0, 0, 40, 12),
		"offset": Vector2i(40, 46),
		"spawn": Vector2(304, 24), "target_cell": Vector2i(15, 4),
		"nodes": {"YardRobot": Vector2(160, 104)},
		"towers": 0, "puzzles": 0, "enemies": 1, "wall_children": 15,
	},
}

var passed := 0
var failed := 0
var skipped := 0
var _level: Node2D = null


func _initialize() -> void:
	await run_tests()
	print("Results: %d passed, %d failed, %d skipped" % [passed, failed, skipped])
	quit(1 if failed > 0 else 0)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func assert_true(value: bool, label: String) -> void:
	assert_eq(value, true, label)


func run_tests() -> void:
	await process_frame
	for t in ["test_command_center_standalone", "test_medical_wing_standalone",
			"test_laboratory_standalone", "test_engine_room_standalone",
			"test_communications_standalone", "test_assembled_level_keeps_positions",
			"test_room_play_scene_loads", "test_standalone_room_fixes",
			"test_rooms_are_local", "test_exits_pair_up",
			"test_station_layout_agrees_with_rooms", "test_core_chamber_shell",
			"test_core_chamber_popup"]:
		paused = false
		var v = await call(t)
		if v == true:
			passed += 1
			print("PASS %s" % t)
		else:
			failed += 1
			push_error("FAIL %s: did not return true (runtime error?)" % t)


func _count_in_subtree(group_name: String, ancestor: Node) -> int:
	var n := 0
	for node in get_nodes_in_group(group_name):
		if ancestor.is_ancestor_of(node):
			n += 1
	return n


func _get_level() -> Node2D:
	if _level == null:
		var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
		_level = scene.instantiate()
		root.add_child(_level)
		# No await here: the level builds everything in _ready, which
		# runs synchronously on add_child — and awaiting a frame would
		# let the patrolling robots walk away from their spawn points
		# before the position checks below.
	return _level


func _test_room_standalone(room_key: String) -> bool:
	var check: Dictionary = ROOM_CHECKS[room_key]
	if not ResourceLoader.exists(ROOM_SCENES[room_key]):
		skipped += 1
		print("SKIP %s: scene not split yet" % room_key)
		return true
	var play_scene: PackedScene = load(PLAY_SCENES[room_key])
	var play: Node2D = play_scene.instantiate()
	root.add_child(play)
	# No await: the room builds and wires in _ready (synchronous on
	# add_child), and a frame would let its robot walk off its spawn.
	var room: Node2D = play.room
	var tile_rect: Rect2i = check["tile_rect"]
	# Standalone floor: exactly the room's tile rect, no more, no less.
	var floor_layer: TileMapLayer = room.get_node_or_null("Floor")
	assert_true(floor_layer != null, "%s standalone floor exists" % room_key)
	if floor_layer != null:
		assert_eq(floor_layer.get_used_cells().size(), tile_rect.get_area(), "%s floor covers its tile rect" % room_key)
	# Expected nodes at their exact positions.
	for node_name in (check["nodes"] as Dictionary).keys():
		var node: Node2D = room.get_node_or_null(node_name)
		assert_true(node != null, "%s has %s" % [room_key, node_name])
		if node != null:
			assert_eq(node.global_position, check["nodes"][node_name], "%s %s position" % [room_key, node_name])
	# Code-built walls: one body, 3 children per rect.
	var wall_body: Node = room.get_node_or_null("Walls_" + room_key)
	assert_true(wall_body != null, "%s wall body exists" % room_key)
	if wall_body != null:
		assert_eq(wall_body.get_child_count(), check["wall_children"], "%s wall children" % room_key)
	# Central keeps its .tscn ring + alcove walls.
	if room_key == "command_center":
		assert_true(room.get_node_or_null("Walls") != null, "command_center keeps tscn Walls")
		assert_true(room.get_node_or_null("AlcoveWalls") != null, "command_center keeps AlcoveWalls")
	# Entry zone carries the area name.
	var zone: Area2D = room.get_node_or_null("AreaZone_" + str(check["area"]).replace(" ", ""))
	assert_true(zone != null, "%s zone exists" % room_key)
	if zone != null:
		assert_eq(str(zone.get_meta("area_name")), check["area"], "%s zone meta" % room_key)
	# Wiring: player spawned in the room, area set, groups scoped.
	assert_eq(play.player.global_position, check["spawn"], "%s player spawn" % room_key)
	assert_eq(play.current_area, check["area"], "%s current area" % room_key)
	assert_eq(_count_in_subtree("towers", room), check["towers"], "%s towers in room" % room_key)
	assert_eq(_count_in_subtree("puzzles", room), check["puzzles"], "%s puzzles in room" % room_key)
	assert_eq(_count_in_subtree("enemies", room), check["enemies"], "%s enemies in room" % room_key)
	# Robot patrol stays inside the room.
	for enemy in get_nodes_in_group("enemies"):
		if not room.is_ancestor_of(enemy):
			continue
		for p in enemy.patrol_points:
			assert_true((room.room_rect as Rect2).has_point(p), "%s patrol point in room" % room_key)
	# Nav: a path exists from the spawn cell to a walkable target cell.
	var spawn_cell := Vector2i(int((check["spawn"] as Vector2).x / 16), int((check["spawn"] as Vector2).y / 16))
	var path: Array = play.nav_grid.get_id_path(spawn_cell, check["target_cell"])
	assert_true(path.size() > 0, "%s nav path from spawn" % room_key)
	# Standalone grid agrees with the assembled level's grid, cell for
	# cell: the standalone cell is LOCAL, the assembled cell is the
	# same cell translated by the room's station offset.
	var level: Node2D = _get_level()
	var level_grid: AStarGrid2D = level.get("_nav_grid")
	var offset: Vector2i = check["offset"]
	var mismatch := 0
	for x in range(tile_rect.position.x, tile_rect.end.x):
		for y in range(tile_rect.position.y, tile_rect.end.y):
			if play.nav_grid.is_point_solid(Vector2i(x, y)) != level_grid.is_point_solid(Vector2i(x, y) + offset):
				mismatch += 1
	assert_eq(mismatch, 0, "%s standalone grid matches assembled grid" % room_key)
	play.queue_free()
	await process_frame
	await process_frame
	return true


func test_command_center_standalone() -> bool:
	return await _test_room_standalone("command_center")


func test_medical_wing_standalone() -> bool:
	return await _test_room_standalone("medical_wing")


func test_laboratory_standalone() -> bool:
	return await _test_room_standalone("laboratory")


func test_engine_room_standalone() -> bool:
	return await _test_room_standalone("engine_room")


func test_communications_standalone() -> bool:
	return await _test_room_standalone("communications")


## Local-coordinate contract: every room's own rect starts at (0, 0),
## its spawn sits inside it, and every exit it declares is one of its
## doorway gaps (the launcher seals exactly those gaps standalone).
func test_rooms_are_local() -> bool:
	for room_key in ROOM_CHECKS.keys():
		var check: Dictionary = ROOM_CHECKS[room_key]
		var room = load(ROOM_SCENES[room_key]).instantiate()
		root.add_child(room)
		assert_eq(room.room_rect.position, Vector2.ZERO, "%s room_rect starts at (0, 0)" % room_key)
		assert_eq(room.room_tile_rect.position, Vector2i.ZERO, "%s room_tile_rect starts at (0, 0)" % room_key)
		assert_true((room.room_rect as Rect2).has_point(room.spawn_point), "%s spawn is inside its own rect" % room_key)
		assert_eq(room.spawn_point, check["spawn"], "%s spawn is the local spawn" % room_key)
		var gaps: Array[Rect2] = room.doorway_gap_rects()
		for exit in room.exits():
			assert_true((exit["rect"] as Rect2) in gaps, "%s exit %s is a doorway gap" % [room_key, str(exit["id"])])
		room.queue_free()
		await process_frame
		await process_frame
	return true


## Exits pair up: for every exit, the neighbour's matching exit lands
## on the same world rect once both rooms sit at their station offsets.
func test_exits_pair_up() -> bool:
	var world_exits := {}
	for room_key in ROOM_CHECKS.keys():
		var check: Dictionary = ROOM_CHECKS[room_key]
		var offset_px := Vector2(check["offset"]) * 16.0
		var room = load(ROOM_SCENES[room_key]).instantiate()
		root.add_child(room)
		for exit in room.exits():
			var r: Rect2 = exit["rect"]
			world_exits["%s:%s" % [room_key, str(exit["id"])]] = Rect2(r.position + offset_px, r.size)
		room.queue_free()
		await process_frame
		await process_frame
	for room_key in ROOM_CHECKS.keys():
		var room = load(ROOM_SCENES[room_key]).instantiate()
		root.add_child(room)
		for exit in room.exits():
			var target_key := "%s:%s" % [str(exit["target_room"]), str(exit["target_exit"])]
			assert_true(world_exits.has(target_key), "%s exit %s has a target exit" % [room_key, str(exit["id"])])
			if world_exits.has(target_key):
				var offset_px := Vector2((ROOM_CHECKS[room_key] as Dictionary)["offset"]) * 16.0
				var r: Rect2 = exit["rect"]
				assert_eq(Rect2(r.position + offset_px, r.size), world_exits[target_key], "%s exit %s coincides with its pair" % [room_key, str(exit["id"])])
		room.queue_free()
		await process_frame
		await process_frame
	return true


func _rect_set(rects: Array) -> Dictionary:
	var s := {}
	for r in rects:
		s[r] = true
	return s


## The station layout in LevelData agrees with the rooms: the union of
## the rooms' translated wall rects is AREA_WALL_RECTS minus the two
## south-west-quarter walls no room owns, and the translated prop
## rects are PROP_SOLID_RECTS plus Central's crate (which the global
## list never contained — it lives in command_center's blocked rects).
func test_station_layout_agrees_with_rooms() -> bool:
	var level: Node2D = _get_level()
	var walls := _rect_set(level.get("_instanced_wall_rects_cache"))
	var expected_walls := _rect_set(LevelData.AREA_WALL_RECTS)
	expected_walls.erase(Rect2(0, 736, 16, 192))
	expected_walls.erase(Rect2(0, 920, 640, 16))
	assert_eq(walls.size(), expected_walls.size(), "room wall count agrees with AREA_WALL_RECTS")
	for r in walls.keys():
		assert_true(expected_walls.has(r), "room wall %s is in AREA_WALL_RECTS" % str(r))
	var props := _rect_set(level.get("_instanced_prop_cache"))
	var expected_props := _rect_set(LevelData.PROP_SOLID_RECTS)
	expected_props[Rect2(160, 80, 16, 16)] = true
	assert_eq(props.size(), expected_props.size(), "room prop count agrees with PROP_SOLID_RECTS")
	for r in props.keys():
		assert_true(expected_props.has(r), "room prop %s is in PROP_SOLID_RECTS" % str(r))
	return true


## The assembled level keeps every room's key nodes at their exact
## positions, whether the room is split yet or still built by legacy code.
## Uses a FRESH level instance and checks synchronously (no await):
## the cached level has already run physics frames, and its patrolling
## robots have walked off their spawn points by then.
func test_assembled_level_keeps_positions() -> bool:
	if _level != null:
		_level.queue_free()
		_level = null
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	_level = level
	for room_key in ROOM_CHECKS.keys():
		var check: Dictionary = ROOM_CHECKS[room_key]
		# Assembled, a node sits at its LOCAL position plus the
		# room's station offset in pixels.
		var offset_px := Vector2(check["offset"]) * 16.0
		for node_name in (check["nodes"] as Dictionary).keys():
			var node: Node2D = level.get_node_or_null(node_name)
			assert_true(node != null, "assembled level has %s" % node_name)
			if node != null:
				assert_eq(node.global_position, (check["nodes"][node_name] as Vector2) + offset_px, "assembled %s position" % node_name)
	# No duplicates from the split: one textured wall visual per
	# AREA_WALL_RECTS rect, and exactly 5 area zones.
	var walls: StaticBody2D = level.get_node("AreaWalls")
	var visuals := 0
	for child in walls.get_children():
		if child is Polygon2D and (child as Polygon2D).texture != null:
			visuals += 1
	assert_eq(visuals, LevelData.AREA_WALL_RECTS.size(), "assembled AreaWalls has one textured wall visual per AREA_WALL_RECTS rect")
	var zones := 0
	for child in level.get_children():
		if child is Area2D and child.name.begins_with("AreaZone_"):
			zones += 1
	assert_eq(zones, 5, "assembled level has exactly 5 area zones")
	# All five area zones exist with their area names.
	for area in ["کنترل مرکزی", "بخش پزشکی", "آزمایشگاه تحقیقاتی", "نیروگاه", "محوطه‌ی مخابرات"]:
		var zone: Area2D = level.get_node_or_null("AreaZone_" + area.replace(" ", ""))
		assert_true(zone != null, "assembled zone %s" % area)
	return true


func test_room_play_scene_loads() -> bool:
	for room_key in PLAY_SCENES.keys():
		var scene: PackedScene = load(PLAY_SCENES[room_key])
		assert_true(scene != null, "play_%s.tscn loads" % room_key)
		var play: Node2D = scene.instantiate()
		root.add_child(play)
		assert_true(play.room != null, "play_%s builds its room" % room_key)
		assert_eq(play.room.room_key, room_key, "play_%s room key" % room_key)
		play.queue_free()
		await process_frame
		await process_frame
	return true


## Regression tests for the six room bugs found by live debugging
## (2026-11-19): twin players, towers never powering standalone,
## open map edges, caught respawn outside the room, open doorway gaps
## in standalone, and through-wall interaction.
func test_standalone_room_fixes() -> bool:
	# A cached assembled level from the earlier tests would pollute
	# the global "interactable" group — its switches sit at the same
	# coordinates as the room's, and the player would flip the
	# level's panel instead of the room's. Free it first; _get_level()
	# rebuilds a fresh one for the edge checks below.
	if _level != null:
		_level.queue_free()
		_level = null
		await process_frame
		await process_frame
	# Twin players (F): standalone Central has exactly one player
	# and one Mission — the room's own, re-used by the launcher.
	var play_scene: PackedScene = load(PLAY_SCENES["command_center"])
	var play: Node2D = play_scene.instantiate()
	root.add_child(play)
	var players := 0
	for node in get_nodes_in_group("player"):
		if play.is_ancestor_of(node):
			players += 1
	assert_eq(players, 1, "standalone command_center has exactly one player")
	assert_true(play.mission == play.room.get_node("Mission"), "launcher re-uses the room's Mission")
	# Towers power standalone (A): solve all three puzzles and the
	# mission reaches the transmit stage.
	var panel: StaticBody2D = play.room.get_node("BreakerPanel")
	var player: CharacterBody2D = play.player
	for pos in [Vector2(64, 204), Vector2(64, 180), Vector2(64, 228)]:
		player.global_position = pos
		for i in 5:
			await physics_frame
		Input.action_press("interact")
		for i in 3:
			await physics_frame
		Input.action_release("interact")
	assert_true(panel.is_solved, "standalone breaker solves")
	assert_true((play.room.get_node("Tower1") as StaticBody2D).power_restored, "standalone Tower1 powers on")
	var wire: StaticBody2D = play.room.get_node("WirePanel")
	for round in 2:
		for pos in [Vector2(576, 180), Vector2(576, 204), Vector2(576, 228)]:
			player.global_position = pos
			for i in 5:
				await physics_frame
			Input.action_press("interact")
			for i in 3:
				await physics_frame
			Input.action_release("interact")
	assert_true(wire.is_solved, "standalone wire panel solves")
	assert_true((play.room.get_node("Tower2") as StaticBody2D).power_restored, "standalone Tower2 powers on")
	var box: StaticBody2D = play.room.get_node("FuseBox")
	player.add_item("fuse", 1, 0.0)
	player.global_position = Vector2(320, 312)
	for i in 5:
		await physics_frame
	Input.action_press("interact")
	for i in 3:
		await physics_frame
	Input.action_release("interact")
	assert_true(box.is_solved, "standalone fuse box solves with a fuse")
	assert_true((play.room.get_node("Tower3") as StaticBody2D).power_restored, "standalone Tower3 powers on")
	# Powered is not active: each tower needs E once powered (the
	# mission only reaches the transmit stage after all three).
	for tower_pos in [Vector2(80, 80), Vector2(288, 48), Vector2(448, 320)]:
		player.global_position = tower_pos
		for i in 5:
			await physics_frame
		Input.action_press("interact")
		for i in 3:
			await physics_frame
		Input.action_release("interact")
	for tower_name in ["Tower1", "Tower2", "Tower3"]:
		assert_true((play.room.get_node(tower_name) as StaticBody2D).is_active, "standalone %s activates" % tower_name)
	assert_true(play.mission.try_transmit(), "standalone command_center is winnable")
	play.queue_free()
	await process_frame
	await process_frame
	# Doorway seals (D): every room seals its gaps in standalone
	# (3 children per sealed rect: shape + visual + highlight).
	for key in ["command_center", "medical_wing", "laboratory", "engine_room", "communications"]:
		var p: Node2D = load(PLAY_SCENES[key]).instantiate()
		root.add_child(p)
		var rbase = p.room
		var gaps: Array[Rect2] = rbase.doorway_gap_rects()
		var seal: Node = p.room.get_node_or_null("WallsSeal_" + key)
		assert_true(seal != null, "%s doorway seal exists" % key)
		if seal != null:
			assert_eq(seal.get_child_count(), gaps.size() * 3, "%s seal children" % key)
		p.queue_free()
		await process_frame
		await process_frame
	# Caught respawn (C): standalone Medical respawns inside its room.
	var med: Node2D = load(PLAY_SCENES["medical_wing"]).instantiate()
	root.add_child(med)
	var med_wiring = med.wiring
	med_wiring._on_player_caught()
	assert_eq(med.player.global_position, Vector2(64, 256), "caught player respawns at the medical spawn")
	med.queue_free()
	await process_frame
	await process_frame
	# Map edges (B): the two missing outer walls are solid in the
	# assembled grid — north row above Medical, west column of the Lab.
	var level: Node2D = _get_level()
	var grid: AStarGrid2D = level.get("_nav_grid")
	assert_true(grid.is_point_solid(Vector2i(50, 0)), "assembled grid: medical north edge is solid")
	assert_true(grid.is_point_solid(Vector2i(0, 30)), "assembled grid: laboratory west edge is solid")
	# Through-wall interact (E1): the FuseBox is 39 px from the lab
	# side of the divider — in range, but behind a wall.
	var fuse: Node2D = level.get_node("FuseBox")
	var lplayer: CharacterBody2D = level.get_node("Player")
	lplayer.global_position = Vector2(320, 375)
	for i in 5:
		await physics_frame
	assert_true(lplayer.global_position.distance_to(fuse.global_position) < 40.0, "player is within interact range of the fuse box")
	assert_true(lplayer.get("_current_interactable") == null, "fuse box is not interactable through the wall")
	return true


## core_chamber shell (mission 4, step 1 of 6). Deliberately NOT in
## ROOM_CHECKS: the room is not part of the assembled level yet, so the
## assembled-level and exit-pairing tests must not see it. Checks the room
## standalone via its own play scene, that every script it runs is its own
## copy, and that its two folders reference nothing outside themselves
## (shared art under res://assets/ is the only allowed outside reference).
const CORE_ROOM_SCENE := "res://scenes/levels/rooms/core_chamber/core_chamber.tscn"
const CORE_PLAY_SCENE := "res://scenes/levels/rooms/core_chamber/play_core_chamber.tscn"
const CORE_SCRIPT_DIR := "res://scripts/levels/rooms/core_chamber"
const CORE_SCENE_DIR := "res://scenes/levels/rooms/core_chamber"
const CORE_AREA := "هسته‌ی مرکزی"
const CORE_TILE_RECT := Rect2i(0, 0, 40, 12)
const CORE_SPAWN := Vector2(304, 24)
const CORE_ROBOT_POS := Vector2(160, 104)
const CORE_TARGET_CELL := Vector2i(15, 4)
const CORE_WALL_CHILDREN := 15
const CORE_GD_FILES := 10
const CORE_TSCN_FILES := 8


## True when `obj`'s script is one of core_chamber's own scripts.
func _script_is_core(obj: Object) -> bool:
	var s: Script = obj.get_script() as Script
	return s != null and s.resource_path.begins_with(CORE_SCRIPT_DIR + "/")


func test_core_chamber_shell() -> bool:
	assert_true(ResourceLoader.exists(CORE_ROOM_SCENE), "core_chamber room scene exists")
	assert_true(ResourceLoader.exists(CORE_PLAY_SCENE), "core_chamber play scene exists")
	var play: Node2D = (load(CORE_PLAY_SCENE) as PackedScene).instantiate()
	root.add_child(play)
	# No await: the room builds and wires in _ready (synchronous on
	# add_child), and a frame would let its robot walk off its spawn.
	var room: Node2D = play.room
	assert_eq(room.room_key, "core_chamber", "core_chamber room key")
	assert_eq(room.area_name, CORE_AREA, "core_chamber area name")
	# Standalone floor covers exactly the room's tile rect.
	var floor_layer: TileMapLayer = room.get_node_or_null("Floor")
	assert_true(floor_layer != null, "core_chamber standalone floor exists")
	if floor_layer != null:
		assert_eq(floor_layer.get_used_cells().size(), CORE_TILE_RECT.get_area(), "core_chamber floor covers its tile rect")
	# Its own robot, at the inherited local position.
	var robot: Node2D = room.get_node_or_null("CoreRobot")
	assert_true(robot != null, "core_chamber has CoreRobot")
	if robot != null:
		assert_eq(robot.global_position, CORE_ROBOT_POS, "core_chamber CoreRobot position")
	# Walls, entry zone (named after the area), spawn, area.
	var wall_body: Node = room.get_node_or_null("Walls_core_chamber")
	assert_true(wall_body != null, "core_chamber wall body exists")
	if wall_body != null:
		assert_eq(wall_body.get_child_count(), CORE_WALL_CHILDREN, "core_chamber wall children")
	var zone: Area2D = room.get_node_or_null("AreaZone_" + CORE_AREA.replace(" ", ""))
	assert_true(zone != null, "core_chamber zone exists")
	if zone != null:
		assert_eq(str(zone.get_meta("area_name")), CORE_AREA, "core_chamber zone meta")
	assert_eq(play.player.global_position, CORE_SPAWN, "core_chamber player spawn")
	assert_eq(play.current_area, CORE_AREA, "core_chamber current area")
	assert_eq(_count_in_subtree("towers", room), 0, "core_chamber towers in room")
	assert_eq(_count_in_subtree("puzzles", room), 0, "core_chamber puzzles in room")
	assert_eq(_count_in_subtree("enemies", room), 1, "core_chamber enemies in room")
	# Robot patrol stays inside the room; a nav path exists from the spawn.
	for enemy in get_nodes_in_group("enemies"):
		if not room.is_ancestor_of(enemy):
			continue
		for p in enemy.patrol_points:
			assert_true((room.room_rect as Rect2).has_point(p), "core_chamber patrol point in room")
	var spawn_cell := Vector2i(int(CORE_SPAWN.x / 16), int(CORE_SPAWN.y / 16))
	var path: Array = play.nav_grid.get_id_path(spawn_cell, CORE_TARGET_CELL)
	assert_true(path.size() > 0, "core_chamber nav path from spawn")
	# Doorway seal and the exit contract (copied, unchanged).
	var gaps: Array[Rect2] = room.doorway_gap_rects()
	var seal: Node = room.get_node_or_null("WallsSeal_core_chamber")
	assert_true(seal != null, "core_chamber doorway seal exists")
	if seal != null:
		assert_eq(seal.get_child_count(), gaps.size() * 3, "core_chamber seal children")
	var exits: Array[Dictionary] = room.exits()
	assert_eq(exits.size(), 1, "core_chamber exit count")
	assert_true(exits.size() == 1 and (exits[0]["rect"] as Rect2) in gaps, "core_chamber exit is a doorway gap")
	# Every system the room runs is its own copy.
	var consoles := 0
	var own_consoles := 0
	for node in get_nodes_in_group("interactable"):
		if room.is_ancestor_of(node):
			consoles += 1
			if _script_is_core(node):
				own_consoles += 1
	assert_eq([consoles, own_consoles], [1, 1], "core_chamber console is its own copy")
	var enemies := 0
	var own_enemies := 0
	for node in get_nodes_in_group("enemies"):
		if room.is_ancestor_of(node):
			enemies += 1
			if _script_is_core(node):
				own_enemies += 1
	assert_eq([enemies, own_enemies], [1, 1], "core_chamber robot is its own copy")
	assert_true(_script_is_core(play.player), "core_chamber player is its own copy")
	assert_true(_script_is_core(play.wiring), "core_chamber wiring is its own copy")
	assert_true(_script_is_core(play.mission), "core_chamber mission is its own copy")
	# Folder scan: file counts, no reference outside the two folders
	# (except res://assets/ art), no leftover name of the source room.
	var gd_files := 0
	var tscn_files := 0
	var stray_refs := 0
	var old_name_files := 0
	for dir in [CORE_SCRIPT_DIR, CORE_SCENE_DIR]:
		for file_name in DirAccess.get_files_at(dir):
			var ext: String = file_name.get_extension()
			if ext != "gd" and ext != "tscn":
				continue
			if ext == "gd":
				gd_files += 1
			else:
				tscn_files += 1
			var content: String = FileAccess.get_file_as_string(dir + "/" + file_name)
			if content.to_lower().contains("communications"):
				old_name_files += 1
			for line in content.split("\n"):
				var start := 0
				while true:
					var i: int = line.find("res://", start)
					if i < 0:
						break
					var ref: String = line.substr(i)
					if not (ref.begins_with("res://assets/") or ref.begins_with(CORE_SCRIPT_DIR + "/") or ref.begins_with(CORE_SCENE_DIR + "/")):
						stray_refs += 1
					start = i + 6
	assert_eq(gd_files, CORE_GD_FILES, "core_chamber script file count")
	assert_eq(tscn_files, CORE_TSCN_FILES, "core_chamber scene file count")
	assert_eq(stray_refs, 0, "core_chamber references nothing outside its folders")
	assert_eq(old_name_files, 0, "core_chamber files do not mention the source room")
	play.queue_free()
	await process_frame
	await process_frame
	return true


## core_chamber popup base (mission 4, step 2 of 6). Like the shell test,
## deliberately outside ROOM_CHECKS. Covers: open + freeze, Esc + closed,
## solved + auto close, no second open while open, keep_progress, no
## clash with the real pause menu (both node orders), direction input,
## the F9 trial tool, and that nothing shared knows the popup.
const POPUP_SCENE_PATH := "res://scenes/levels/rooms/core_chamber/popup_core_chamber.tscn"
const POPUP_SCRIPT_PATH := "res://scripts/levels/rooms/core_chamber/popup_core_chamber.gd"
const PLAY_SCRIPT_PATH := "res://scripts/levels/rooms/core_chamber/play_core_chamber.gd"
const PAUSE_MENU_SCENE_PATH := "res://scenes/ui/pause_menu.tscn"
const POPUP_SHARED_SCRIPTS := [
	"res://scripts/levels/level_01.gd", "res://scripts/levels/level_wiring.gd",
	"res://scripts/ui/pause_menu.gd", "res://scripts/ui/hud.gd",
	"res://scripts/characters/player.gd",
]
const POPUP_CONFIRM_TIME := 0.6
const POPUP_ESC := ["ui_cancel", "pause"]


## Holds the actions for a few frames like a real key press (same pattern
## as the pause-menu tests), then releases them.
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


func test_core_chamber_popup() -> bool:
	var play: Node2D = (load(CORE_PLAY_SCENE) as PackedScene).instantiate()
	root.add_child(play)
	var player: CharacterBody2D = play.player
	var robot: Node2D = play.room.get_node("CoreRobot")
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

	# Open: shown, tree paused, player and robot frozen, movement locked,
	# a second open() refused while it is open.
	assert_eq(paused, false, "tree runs before the popup opens")
	assert_eq(popup.open("عنوان آزمایشی"), true, "open() succeeds")
	await process_frame
	assert_eq([popup.is_open, popup.visible, paused], [true, true, true], "open shows the popup and pauses the tree")
	assert_eq(popup.current_title, "عنوان آزمایشی", "open sets the title")
	assert_eq([popup.can_process(), player.can_process(), robot.can_process()], [true, false, false], "popup runs while player and robot are frozen")
	var player_before: Vector2 = player.global_position
	var robot_before: Vector2 = robot.global_position
	Input.action_press("move_right")
	for i in 4:
		await physics_frame
	Input.action_release("move_right")
	assert_eq([player.global_position, robot.global_position], [player_before, robot_before], "player and robot do not move while the popup is open")
	assert_eq(popup.open("دوباره"), false, "open() while open is refused")
	assert_eq(popup.current_title, "عنوان آزمایشی", "a refused open keeps the title")

	# Esc: closes without solving, emits closed only, game runs again.
	await _hold_actions(POPUP_ESC)
	assert_eq([popup.is_open, popup.visible, paused], [false, false, false], "Esc closes the popup and resumes the tree")
	assert_eq(events, ["closed"], "Esc emits closed and not solved")
	assert_eq([player.can_process(), robot.can_process()], [true, true], "player and robot run again after closing")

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

	# F9 trial tool (standalone launcher only): opens a popup with one
	# RTL button; the click solves it and it closes.
	var f9 := InputEventKey.new()
	f9.keycode = KEY_F9
	f9.pressed = true
	assert_eq(play.test_popup, null, "no trial popup before F9")
	play._unhandled_input(f9)
	var trial: CanvasLayer = play.test_popup
	assert_true(trial != null and trial.is_open, "F9 opens the trial popup")
	var button: Button = null
	if trial != null:
		button = trial.content.get_child(0) as Button
	assert_true(button != null, "the trial popup has a solve button")
	assert_eq(play.open_test_popup(), false, "F9 while the trial popup is open does nothing")
	if button != null:
		assert_eq(button.text_direction, Control.TEXT_DIRECTION_RTL, "the trial button is explicit RTL")
		button.pressed.emit()
	assert_eq(trial.is_confirming(), true, "clicking the button starts the confirmation")
	trial.step(1.0)
	assert_eq([trial.is_open, trial.is_solved, paused], [false, true, false], "the trial popup solves on click and closes")

	# Nothing shared knows the popup; F9 exists only in the launcher.
	var leaks := 0
	for script_path in POPUP_SHARED_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("popup_core_chamber"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the popup")
	var popup_has_f9: bool = FileAccess.get_file_as_string(POPUP_SCRIPT_PATH).contains("KEY_F9")
	var play_has_f9: bool = FileAccess.get_file_as_string(PLAY_SCRIPT_PATH).contains("KEY_F9")
	assert_eq([popup_has_f9, play_has_f9], [false, true], "F9 lives only in the standalone launcher")

	popup.queue_free()
	play.queue_free()
	await process_frame
	await process_frame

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
	return true
