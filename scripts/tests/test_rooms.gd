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
			"test_core_chamber_popup", "test_core_chamber_rings", "test_core_chamber_pipes",
			"test_core_chamber_beat", "test_core_chamber_logs"]:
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
const CORE_GD_FILES := 22
const CORE_TSCN_FILES := 15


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
	assert_eq(_count_in_subtree("puzzles", room), 3, "core_chamber puzzles in room (the gate panel, the coolant panel and the core console)")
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
	assert_eq([consoles, own_consoles], [8, 8], "core_chamber console, keycard, the two panels, the core console and the three crew logs are its own copies (the hidden chip joins when revealed)")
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
## the backtick trial tool, and that nothing shared knows the popup.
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

	# Backtick trial tool (standalone launcher only): opens a popup with one
	# RTL button; the click solves it and it closes. The key is matched by
	# its physical position, so the event below has no keycode (as with a
	# Persian layout); F9 does nothing any more.
	var f9 := InputEventKey.new()
	f9.keycode = KEY_F9
	f9.physical_keycode = KEY_F9
	f9.pressed = true
	assert_eq(play.test_popup, null, "no trial popup before the backtick key")
	play._unhandled_input(f9)
	assert_eq(play.test_popup, null, "F9 no longer opens the trial popup")
	var tick := InputEventKey.new()
	tick.physical_keycode = KEY_QUOTELEFT
	tick.pressed = true
	play._unhandled_input(tick)
	var trial: CanvasLayer = play.test_popup
	assert_true(trial != null and trial.is_open, "the backtick key opens the trial popup")
	var button: Button = null
	if trial != null:
		button = trial.content.get_child(0) as Button
	assert_true(button != null, "the trial popup has a solve button")
	assert_eq(play.open_test_popup(), false, "opening the trial popup while it is open does nothing")
	if button != null:
		assert_eq(button.text_direction, Control.TEXT_DIRECTION_RTL, "the trial button is explicit RTL")
		button.pressed.emit()
	assert_eq(trial.is_confirming(), true, "clicking the button starts the confirmation")
	trial.step(1.0)
	assert_eq([trial.is_open, trial.is_solved, paused], [false, true, false], "the trial popup solves on click and closes")

	# Nothing shared knows the popup; the backtick key exists only in the launcher.
	var leaks := 0
	for script_path in POPUP_SHARED_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("popup_core_chamber"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the popup")
	var popup_has_tick: bool = FileAccess.get_file_as_string(POPUP_SCRIPT_PATH).contains("KEY_QUOTELEFT")
	var play_text: String = FileAccess.get_file_as_string(PLAY_SCRIPT_PATH)
	assert_eq([popup_has_tick, play_text.contains("KEY_QUOTELEFT"), play_text.contains("KEY_F9")], [false, true, false], "the backtick key lives only in the standalone launcher and F9 is gone")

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


## core_chamber gate-ring puzzle (mission 4, step 3 of 6). Outside
## ROOM_CHECKS like the other core_chamber tests. Part 1 is the pure
## logic of the rings (coupling, wrap, solvability, the AI slip, keys and
## mouse); part 2 is the room: the card requirement, the popup flow, the
## gate opening and the mission count, through the real wiring.
const RINGS_SCRIPT_PATH := "res://scripts/levels/rooms/core_chamber/rings_core_chamber.gd"
const GATE_NEW_SCRIPTS := [
	"res://scripts/levels/rooms/core_chamber/rings_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/panel_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/keycard_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/gate_core_chamber.gd",
]
const GATE_SEEDS := 40
const GATE_DENIED_TEXT := "کارت دسترسی لازم است"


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


func test_core_chamber_rings() -> bool:
	# ---- Part 1: the rings alone -------------------------------------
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
	for script_path in GATE_NEW_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("class_name"):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in POPUP_SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		if text.contains("rings_core_chamber") or text.contains("panel_core_chamber") or text.contains("gate_core_chamber") or text.contains("keycard_core_chamber"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the new puzzle files")
	rings.queue_free()

	# ---- Part 2: the room ---------------------------------------------
	# A stray player that comes first in the "player" group, like the ones
	# a cached level leaves behind in the full test run: the panel must
	# still use the player of its own scene.
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = (load(CORE_PLAY_SCENE) as PackedScene).instantiate()
	root.add_child(play)
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	# The robot would catch the player during the walking checks.
	room.get_node("CoreRobot").process_mode = Node.PROCESS_MODE_DISABLED
	var panel: Node2D = room.get_node("Panel")
	var keycard: Node2D = room.get_node("Keycard")
	var gate: StaticBody2D = room.get_node("Gate")
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq([panel.is_in_group("interactable"), panel.is_in_group("puzzles"), keycard.is_in_group("interactable")], [true, true, true], "panel and keycard are interactable, the panel is a puzzle")
	assert_eq([gate.collision_layer, gate.is_open], [1, false], "the gate starts closed on collision layer 1")
	var gate_cell := Vector2i(int(gate.position.x / 16.0), int(gate.position.y / 16.0))
	assert_eq([room.wall_rects().has(gate.gate_rect()), play.nav_grid.is_point_solid(gate_cell)], [false, false], "the gate is outside wall_rects() and the nav grid")

	# Closed gate blocks the player.
	player.global_position = Vector2(548, 100)
	player.velocity = Vector2.ZERO
	Input.action_press("move_right")
	for i in 20:
		await physics_frame
	Input.action_release("move_right")
	assert_true(player.global_position.x < gate.gate_rect().position.x, "the closed gate stops the player")

	# No card: the panel only says so.
	assert_eq(panel.DENIED_TEXT, GATE_DENIED_TEXT, "the denial text")
	var denied_count := [0]
	panel.denied.connect(func(): denied_count[0] += 1)
	panel.interact()
	var bubble: Label = panel.get_node("Bubble")
	assert_eq(denied_count[0], 1, "without the card the panel emits denied")
	assert_eq(panel.popup, null, "without the card no popup opens")
	assert_eq(panel.message, GATE_DENIED_TEXT, "the HUD message is the denial text")
	assert_eq(bubble.text, GATE_DENIED_TEXT, "the bubble shows the denial text")
	assert_eq(bubble.visible, get_nodes_in_group("hud").is_empty(), "the bubble shows only when there is no HUD")
	assert_eq(bubble.text_direction, Control.TEXT_DIRECTION_RTL, "the bubble is explicit RTL")

	# Pick the card up through the real wiring.
	assert_eq(player.ITEM_DISPLAY.get("keycard", ""), "کارت دسترسی", "the inventory knows the card's name")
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
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved, play._puzzles_solved], [1, 1, 1], "the wiring and the mission count one solved puzzle")
	assert_true(play.mission.current_text().contains("1/3"), "the mission text shows 1/3")
	assert_eq([gate.is_open, gate.collision_layer], [true, 0], "solving opens the gate and removes its collision")
	panel.interact()
	assert_eq([popup.is_open, panel.message], [false, panel.DONE_TEXT], "a solved panel only says the gate is open")

	# Open gate lets the player through.
	player.global_position = Vector2(548, 100)
	player.velocity = Vector2.ZERO
	Input.action_press("move_right")
	for i in 40:
		await physics_frame
	Input.action_release("move_right")
	assert_true(player.global_position.x > gate.gate_rect().end.x + 6.0, "the player walks through the open gate")
	stray.queue_free()
	play.queue_free()
	await process_frame
	await process_frame
	return true


## core_chamber coolant-circuit puzzle (mission 4, step 4 of 6). Outside
## ROOM_CHECKS like the other core_chamber tests. Part 1 is the pure logic
## of the pipe grid (connections, solvability, temperature, keys, mouse);
## part 2 is the room: the hidden chip and the radar, the chip requirement,
## the popup flow, the second gate and the mission count, through the real
## wiring.
const PIPES_SCRIPT_PATH := "res://scripts/levels/rooms/core_chamber/pipes_core_chamber.gd"
const PIPES_NEW_SCRIPTS := [
	"res://scripts/levels/rooms/core_chamber/pipes_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/coolant_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/chip_core_chamber.gd",
]
const PIPES_RADAR_SCENE := "res://scenes/levels/rooms/core_chamber/radar_pulse_core_chamber.tscn"
const PIPES_SEEDS := 40
const PIPES_DENIED_TEXT := "تراشه‌ی تنظیم‌کننده لازم است"
const PIPES_CHIP_NAME := "تراشه‌ی خنک‌کننده"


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


func test_core_chamber_pipes() -> bool:
	# ---- Part 1: the pipe grid alone ---------------------------------
	var pipes: Control = (load(PIPES_SCRIPT_PATH) as GDScript).new()
	root.add_child(pipes)
	pipes.size = Vector2(416, 180)
	var done_count := [0]
	var heat_count := [0]
	pipes.completed.connect(func(): done_count[0] += 1)
	pipes.overheated.connect(func(): heat_count[0] += 1)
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

	# Core temperature: rises while open, overheats into a reshuffle with a
	# message, stops when closed or solved, and starts cold on reset.
	pipes.reset(5)
	assert_eq([pipes.temperature, pipes.active, pipes.cursor, pipes.locked], [0.0, true, Vector2i(0, 1), false], "reset gives a cold core, an open session and the cursor on the source row")
	pipes.step(10.0)
	assert_true(is_equal_approx(pipes.temperature, 10.0 * pipes.TEMP_RISE_PER_SECOND), "the core heats TEMP_RISE_PER_SECOND each second")
	var before_rots: Array = pipes.rots.duplicate()
	pipes.step(100.0)
	assert_eq([heat_count[0], pipes.temperature], [1, 0.0], "a full bar overheats once and cools the core")
	assert_true(pipes.rots != before_rots and not pipes.is_solved(), "overheating reshuffles the grid")
	var message_label: Label = pipes.get_node("MessageLabel")
	assert_eq([pipes.message_left, message_label.visible, message_label.text], [pipes.OVERHEAT_MESSAGE_TIME, true, pipes.OVERHEAT_MESSAGE], "overheating shows the message")
	pipes.step(pipes.OVERHEAT_MESSAGE_TIME + 0.1)
	assert_eq([message_label.visible, pipes.message_left], [false, 0.0], "the message goes away by itself")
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
	assert_eq([pipes.temperature, heat_count[0]], [warm, 1], "a closed popup does not heat the core")
	pipes.active = true
	pipes.locked = true
	pipes.step(100.0)
	assert_eq([pipes.temperature, heat_count[0]], [warm, 1], "a solved grid does not heat the core")
	pipes.reset(6)
	assert_eq(pipes.temperature, 0.0, "reset cools the core")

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
	assert_eq([labels.size(), rtl], [3, 3], "the pipe grid's labels are explicit RTL")
	var src: String = FileAccess.get_file_as_string(PIPES_SCRIPT_PATH)
	var first_func: int = src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const TEMP_RISE_PER_SECOND", "const TEMP_MAX", "const OVERHEAT_MESSAGE"]:
		var at: int = src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	assert_eq(on_top, [true, true, true], "temperature constants are at the top of the file")
	var class_names := 0
	for script_path in PIPES_NEW_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("class_name"):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in POPUP_SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		if text.contains("pipes_core_chamber") or text.contains("coolant_core_chamber") or text.contains("chip_core_chamber"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the new puzzle files")
	pipes.queue_free()

	# ---- Part 2: the room ---------------------------------------------
	# A stray player first in the "player" group, like the ones a cached
	# level leaves behind: the panel must use the player of its own scene.
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = (load(CORE_PLAY_SCENE) as PackedScene).instantiate()
	root.add_child(play)
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	# The robot would catch the player during the walking checks.
	room.get_node("CoreRobot").process_mode = Node.PROCESS_MODE_DISABLED
	var coolant: Node2D = room.get_node("CoolantPanel")
	var chip: Node2D = room.get_node("CoolantChip")
	var gate1: StaticBody2D = room.get_node("Gate")
	var gate2: StaticBody2D = room.get_node("Gate2")
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq([coolant.is_in_group("interactable"), coolant.is_in_group("puzzles"), chip.is_in_group("hidden")], [true, true, true], "the panel is an interactable puzzle and the chip a hidden object")
	assert_eq([chip.is_in_group("interactable"), chip.visible, chip.is_revealed], [false, false, false], "the chip starts hidden and out of reach")
	assert_eq([gate2.collision_layer, gate2.is_open, gate2.gate_rect() != gate1.gate_rect()], [1, false, true], "the second gate starts closed on collision layer 1, away from the first")
	var gate_cell := Vector2i(int(gate2.position.x / 16.0), int(gate2.position.y / 16.0))
	assert_eq([room.wall_rects().has(gate2.gate_rect()), play.nav_grid.is_point_solid(gate_cell)], [false, false], "the second gate is outside wall_rects() and the nav grid")

	# Closed second gate blocks the player.
	player.global_position = Vector2(88, 100)
	player.velocity = Vector2.ZERO
	Input.action_press("move_left")
	for i in 20:
		await physics_frame
	Input.action_release("move_left")
	assert_true(player.global_position.x > gate2.gate_rect().end.x, "the closed second gate stops the player")

	# No chip: the panel only says so.
	assert_eq(coolant.DENIED_TEXT, PIPES_DENIED_TEXT, "the denial text")
	var denied_count := [0]
	coolant.denied.connect(func(): denied_count[0] += 1)
	coolant.interact()
	var bubble: Label = coolant.get_node("Bubble")
	assert_eq([denied_count[0], coolant.popup], [1, null], "without the chip the panel emits denied and opens nothing")
	assert_eq([coolant.message, bubble.text], [PIPES_DENIED_TEXT, PIPES_DENIED_TEXT], "the HUD message and the bubble show the denial text")
	assert_eq([bubble.visible, bubble.text_direction], [get_nodes_in_group("hud").is_empty(), Control.TEXT_DIRECTION_RTL], "the bubble shows only without a HUD and is explicit RTL")

	# The chip: a radar pulse (Q) reveals it, picking it up fills the inventory.
	player.global_position = Vector2(452, 150)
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
	assert_eq([popup_labels.size(), popup_rtl], [6, 6], "every label of the open puzzle is explicit RTL")
	var grid: Control = coolant.pipes
	assert_eq(grid.get_parent(), popup.content, "the pipe grid lives inside the popup content")
	assert_eq([grid.active, grid.is_solved(), grid.temperature], [true, false, 0.0], "the grid starts active, unsolved and cold")

	# Closing without solving: nothing opens, the core is cold again next time.
	grid.step(10.0)
	popup.close()
	assert_eq([popup.is_open, grid.active, paused], [false, false, false], "closing stops the heating and unfreezes the game")
	assert_eq([gate2.is_open, play.mission.puzzles_solved, coolant.is_solved, coolant._fresh_needed], [false, 0, false, true], "an unsolved close opens nothing and asks for a fresh puzzle")
	coolant.interact()
	assert_eq([popup.is_open, grid.temperature, coolant._fresh_needed], [true, 0.0, false], "opening again gives a new puzzle and a cold core")

	# Puzzle 1 counted first (simulated: its own test solves it for real),
	# then solve this one with the keys' own path: cursor + ui_accept.
	room.get_node("Panel").solved.emit()
	assert_eq([play.mission.puzzles_solved, gate1.is_open], [1, true], "the first puzzle counts and opens the first gate")
	var solution: Array = grid.solution_moves()
	for i in solution:
		grid.cursor = Vector2i(grid.col_of(i), grid.row_of(i))
		_pipes_accept(grid)
	assert_true(grid.is_solved() and popup.is_confirming(), "the listed turns solve the grid and start the confirmation")
	assert_eq([gate2.is_open, play.mission.puzzles_solved], [false, 1], "nothing opens before the confirmation ends")
	popup.step(1.0)
	assert_eq([popup.is_open, coolant.is_solved, paused], [false, true, false], "the solved popup closes and the game runs")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved, play._puzzles_solved], [2, 2, 2], "the wiring and the mission count two solved puzzles")
	assert_true(play.mission.current_text().contains("2/3"), "the mission text shows 2/3")
	assert_eq([gate2.is_open, gate2.collision_layer, gate1.is_open], [true, 0, true], "solving opens the second gate and leaves the first one open")
	coolant.interact()
	assert_eq([popup.is_open, coolant.message], [false, coolant.DONE_TEXT], "a solved panel only says it is active")

	# Open second gate lets the player through.
	player.global_position = Vector2(88, 100)
	player.velocity = Vector2.ZERO
	Input.action_press("move_left")
	for i in 40:
		await physics_frame
	Input.action_release("move_left")
	assert_true(player.global_position.x < gate2.gate_rect().position.x, "the player walks through the open second gate")
	stray.queue_free()
	play.queue_free()
	await process_frame
	await process_frame
	return true


## core_chamber core heartbeat and finale (mission 4, step 5 of 6). Outside
## ROOM_CHECKS like the other core_chamber tests. Part 1 is the puzzle alone
## (the judge on made-up presses, the rounds, mistakes, input); part 2 is
## the room: the locked console, the popup flow, the finale, the third gate,
## the mission count and the core_shutdown signal, through the real wiring.
const BEAT_SCRIPT_PATH := "res://scripts/levels/rooms/core_chamber/beat_core_chamber.gd"
const BEAT_NEW_SCRIPTS := [
	"res://scripts/levels/rooms/core_chamber/beat_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/core_console_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/finale_core_chamber.gd",
]
const BEAT_LOCKED_TEXT := "هسته قفل است"
const BEAT_FINAL_MESSAGE := "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن."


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


func test_core_chamber_beat() -> bool:
	# ---- Part 1: the puzzle alone ------------------------------------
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
	for script_path in BEAT_NEW_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("class_name"):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in POPUP_SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		if text.contains("beat_core_chamber") or text.contains("core_console_core_chamber") or text.contains("finale_core_chamber"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the new puzzle files")
	beat.queue_free()

	# ---- Part 2: the room ---------------------------------------------
	# A stray player first in the "player" group, like the ones a cached
	# level leaves behind: the console must use the player of its own scene.
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = (load(CORE_PLAY_SCENE) as PackedScene).instantiate()
	root.add_child(play)
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	# The robot would catch the player during the walking checks.
	room.get_node("CoreRobot").process_mode = Node.PROCESS_MODE_DISABLED
	var console: Node2D = room.get_node("CoreConsole")
	var gate_panel: Node2D = room.get_node("Panel")
	var coolant: Node2D = room.get_node("CoolantPanel")
	var gate3: StaticBody2D = room.get_node("Gate3")
	var shutdown_count := [0]
	room.core_shutdown.connect(func(): shutdown_count[0] += 1)
	assert_true(get_first_node_in_group("player") != player, "another player comes first in the group")
	assert_eq([console.is_in_group("interactable"), console.is_in_group("puzzles"), _count_in_subtree("puzzles", room)], [true, true, 3], "the core console is an interactable puzzle, the third of the room")
	assert_true((room.room_rect as Rect2).get_center().distance_to(console.position) <= 16.0, "the core console stands in the middle of the room")
	assert_eq([gate3.collision_layer, gate3.is_open, gate3.gate_rect()], [1, false, room.GATE3_RECT], "the third gate starts closed on collision layer 1")
	var gate_cell := Vector2i(int(gate3.position.x / 16.0), int(gate3.position.y / 16.0))
	assert_eq([room.wall_rects().has(gate3.gate_rect()), play.nav_grid.is_point_solid(gate_cell)], [false, false], "the third gate is outside wall_rects() and the nav grid")

	# Closed third gate blocks the player (it stands in front of the north exit).
	player.global_position = Vector2(304, 40)
	player.velocity = Vector2.ZERO
	Input.action_press("move_up")
	for i in 30:
		await physics_frame
	Input.action_release("move_up")
	assert_true(player.global_position.y > gate3.gate_rect().end.y, "the closed third gate stops the player")

	# Locked: until both earlier puzzles are solved the core only says so.
	var denied_count := [0]
	console.denied.connect(func(): denied_count[0] += 1)
	console.interact()
	var bubble: Label = console.get_node("Bubble")
	assert_eq([denied_count[0], console.popup], [1, null], "with no puzzle solved the console emits denied and opens nothing")
	assert_eq([console.message, bubble.text], [BEAT_LOCKED_TEXT, BEAT_LOCKED_TEXT], "the HUD message and the bubble show that the core is locked")
	assert_eq([bubble.visible, bubble.text_direction], [get_nodes_in_group("hud").is_empty(), Control.TEXT_DIRECTION_RTL], "the bubble shows only without a HUD and is explicit RTL")
	# Puzzle 2 alone is not enough (simulated: their own tests solve them for real).
	coolant.is_solved = true
	coolant.solved.emit()
	console.interact()
	assert_eq([denied_count[0], console.popup, play.mission.puzzles_solved], [2, null, 1], "one solved puzzle still leaves the core locked")
	gate_panel.is_solved = true
	gate_panel.solved.emit()
	assert_eq([console.is_unlocked(), play.mission.puzzles_solved], [true, 2], "both earlier puzzles solved unlock the core")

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
	assert_eq([gate3.is_open, play.mission.puzzles_solved, console.is_solved, console.finale, console._fresh_needed], [false, 2, false, null, true], "an unsolved close opens nothing and asks for a fresh puzzle")
	console.interact()
	assert_eq([popup.is_open, puzzle.round_index, puzzle.presses.size(), console._fresh_needed], [true, 0, 0, false], "opening again starts from round one")

	# The three rounds, for real. Nothing happens until the confirmation ends.
	for r in 3:
		assert_eq(puzzle.round_index, r, "round %d is the one being played" % (r + 1))
		_beat_clear_round(puzzle)
		if r < 2:
			puzzle.step(puzzle.OK_PAUSE + puzzle.STORY_TIME + 0.01)
	assert_true(puzzle.locked and popup.is_confirming(), "the third round starts the confirmation")
	assert_eq([gate3.is_open, play.mission.puzzles_solved, console.is_solved, console.finale], [false, 2, false, null], "nothing opens before the confirmation ends")
	var cam_base: Vector2 = player.camera.offset
	popup.step(1.0)
	var finale: CanvasLayer = console.finale
	assert_true(finale != null and finale.running, "when the popup closes the finale starts")
	assert_eq([popup.is_open, paused, console.finale_running()], [false, true, true], "the game stays frozen while the finale plays")
	assert_eq([gate3.is_open, play.mission.puzzles_solved, console.is_solved, shutdown_count[0]], [false, 2, false, 0], "the mission, the gate and the shutdown wait for the end of the finale")
	assert_eq(finale.start(null), false, "a running finale cannot be started again")
	assert_eq(finale.FINAL_MESSAGE, BEAT_FINAL_MESSAGE, "the finale's message is exactly the AI's last sentence")

	# The finale: lights dim, the camera shakes, the message is typed out.
	finale.step(finale.DIM_TIME * 0.5)
	assert_true(is_equal_approx(finale.dim_alpha, finale.DIM_ALPHA * 0.5) and finale.visible, "the lights go down gradually")
	assert_true(finale.shake_offset != Vector2.ZERO and player.camera.offset == cam_base + finale.shake_offset, "the camera shakes")
	var message: Label = finale.get_node("Message")
	assert_eq([finale.typed_count, message.visible], [0, false], "no letter is typed while the lights are still going down")
	finale.step(finale.DIM_TIME * 0.5 + finale.TYPE_DELAY + 0.01)
	assert_eq([finale.phase == finale.PHASE_TYPE, finale.dim_alpha], [true, finale.DIM_ALPHA], "then the message starts, in the dark")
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

	# After the finale: solved, third gate open, mission 3/3, core_shutdown.
	assert_eq([finale.running, finale.visible, paused, player.camera.offset], [false, false, false, cam_base], "the finale ends: the game runs again and the camera is back")
	assert_eq([console.is_solved, console.finale_running(), shutdown_count[0]], [true, false, 1], "the console is solved and core_shutdown was sent once")
	assert_eq([gate3.is_open, gate3.collision_layer], [true, 0], "the third gate opens and loses its collision")
	assert_eq([play.wiring.puzzles_solved(), play.mission.puzzles_solved, play._puzzles_solved], [3, 3, 3], "the wiring and the mission count three solved puzzles")
	assert_eq(play.mission.current_stage(), 1, "three puzzles solved moves the mission on to the towers")
	console.interact()
	assert_eq([popup.is_open, console.message], [false, console.DONE_TEXT], "a solved console only says the core is off")

	# The open third gate has no collision left (checked directly, like the second gate).
	assert_eq([gate3.is_open, gate3.collision_layer, gate3.gate_rect()], [true, 0, room.GATE3_RECT], "the open third gate has no collision left and stays where it was")
	stray.queue_free()
	play.queue_free()
	await process_frame
	await process_frame
	return true


## core_chamber crew logs, corrupted AI messages and the beacon prop
## (mission 4, step 6 of 6). Outside ROOM_CHECKS like the other core_chamber
## tests: the three logs (content, popup, RTL, counted once), the three
## corrupted messages (one per puzzle, first open only) and the prop.
const LOGS_NEW_SCRIPTS := [
	"res://scripts/levels/rooms/core_chamber/log_core_chamber.gd",
	"res://scripts/levels/rooms/core_chamber/glitch_core_chamber.gd",
]
const LOGS_BEACON_PATH := "res://assets/sprites/props/tower_3_beacon.png"
const LOGS_OLD_PROP_PATH := "res://assets/sprites/props/tower_1_satellite.png"
const LOGS_PROP_POS := Vector2(510, 84)


func test_core_chamber_logs() -> bool:
	var stray := CharacterBody2D.new()
	stray.add_to_group("player")
	root.add_child(stray)
	var play: Node2D = (load(CORE_PLAY_SCENE) as PackedScene).instantiate()
	root.add_child(play)
	var room: Node2D = play.room
	var player: CharacterBody2D = play.player
	room.get_node("CoreRobot").process_mode = Node.PROCESS_MODE_DISABLED
	var logs: Array = []
	for i in 3:
		logs.append(room.get_node("CrewLog%d" % (i + 1)))
	var read_counts: Array = []
	room.crew_log_read.connect(func(count): read_counts.append(count))

	# Content: 3-4 Persian lines each, story only, no clue to solve anything.
	assert_eq([room.LOG_TEXTS.size(), room.LOG_TITLES.size(), room.LOG_POSITIONS.size()], [3, 3, 3], "three logs, each with a title, a text and a place")
	var lines_ok := true
	var prefix_ok := true
	var spoiler_free := true
	var distinct := {}
	for text in room.LOG_TEXTS:
		var line_count: int = str(text).split("\n").size()
		if line_count < 3 or line_count > 4:
			lines_ok = false
		if str(text).begins_with("می ") or str(text).contains(" می "):
			prefix_ok = false
		if str(text).contains("بدن") or str(text).contains("پیام را ارسال نکن"):
			spoiler_free = false
		distinct[str(text)] = true
	assert_eq([lines_ok, prefix_ok, spoiler_free, distinct.size()], [true, true, true, 3], "every log has 3-4 lines, uses no plain-space می prefix, gives nothing away, and the logs differ")
	assert_eq([room.LOG_TEXTS[0].contains("نزدیک") and room.LOG_TEXTS[0].contains("مکث"), room.LOG_TEXTS[1].contains("نباید به زمین برسد"), room.LOG_TEXTS[2].contains("ضربان")], [true, true, true], "the logs follow the story: the rhythm, the AI's report, the last message")
	var groups_ok := true
	var apart_ok := true
	for crew_log in logs:
		if not crew_log.is_in_group("interactable") or crew_log.is_in_group("puzzles") or crew_log.is_in_group("hidden"):
			groups_ok = false
		if not (room.room_rect as Rect2).has_point(crew_log.position):
			apart_ok = false
		if crew_log.position.distance_to(room.CHIP_POS) < player.INTERACT_RANGE:
			apart_ok = false
		for other in get_nodes_in_group("interactable"):
			if other != crew_log and room.is_ancestor_of(other) and (other as Node2D).position.distance_to(crew_log.position) < player.INTERACT_RANGE:
				apart_ok = false
	assert_eq([groups_ok, apart_ok], [true, true], "the logs are interactable (not puzzles or hidden objects), inside the room and out of reach of every other interactable")
	assert_eq(room.logs_read, 0, "no log is read at the start")

	# Reading: the popup opens with the title and the text, explicit RTL.
	logs[0].interact()
	var popup: CanvasLayer = logs[0].popup
	assert_true(popup != null and popup.is_open and paused, "E opens the log in the popup and the game freezes")
	assert_eq([popup.current_title, logs[0].text_label.text], [room.LOG_TITLES[0], room.LOG_TEXTS[0]], "the popup shows the log's title and text")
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
		assert_eq(logs[i].popup.current_title, room.LOG_TITLES[i], "log %d opens with its own title" % (i + 1))
		logs[i].popup.close()
	assert_eq([room.logs_read, read_counts], [3, [1, 2, 3]], "each of the three logs is counted once, in order")
	assert_eq([play.mission.puzzles_solved, play.wiring.puzzles_solved()], [0, 0], "reading logs solves nothing")

	# Corrupted AI messages: one per puzzle, only the first time it opens.
	var gate_panel: Node2D = room.get_node("Panel")
	var coolant: Node2D = room.get_node("CoolantPanel")
	var console: Node2D = room.get_node("CoreConsole")
	player.inventory["keycard"] = 1
	player.inventory["coolant_chip"] = 1
	var puzzles: Array = [gate_panel, coolant, console]
	var glitch_texts: Array = []
	var shown_ok := true
	var once_ok := true
	var garbled_ok := true
	var rtl_ok := true
	for puzzle in puzzles:
		var before_shown: bool = puzzle.glitch_shown
		puzzle.interact()
		if before_shown or not puzzle.popup.is_open or not puzzle.glitch_shown or not puzzle.glitch.running:
			shown_ok = false
		if puzzle.glitch.text != puzzle.GLITCH_TEXT or puzzle.message != puzzle.GLITCH_TEXT:
			shown_ok = false
		if puzzle.glitch.layer <= puzzle.popup.layer:
			shown_ok = false
		var garbled := false
		for ch in puzzle.glitch.GARBLE_CHARS:
			if puzzle.GLITCH_TEXT.contains(ch):
				garbled = true
		if not garbled:
			garbled_ok = false
		var banner_labels: Array = puzzle.glitch.find_children("*", "Label", true, false)
		if banner_labels.size() != 1 or (banner_labels[0] as Label).text_direction != Control.TEXT_DIRECTION_RTL:
			rtl_ok = false
		glitch_texts.append(puzzle.GLITCH_TEXT)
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
	assert_eq([shown_ok, rtl_ok], [true, true], "each puzzle shows its corrupted message above the popup, in an explicit RTL banner")
	assert_eq([once_ok, garbled_ok], [true, true], "the message comes only the first time a puzzle opens, and has unreadable characters")
	var texts_differ := {}
	for text in glitch_texts:
		texts_differ[text] = true
	assert_eq(texts_differ.size(), 3, "the three puzzles have three different messages")

	# The satellite prop is replaced by an existing, more fitting one.
	var prop_texture: Texture2D = null
	var prop_count := 0
	for child in room.get_children():
		if child is StaticBody2D and (child as Node2D).position == LOGS_PROP_POS:
			prop_count += 1
			prop_texture = (child.get_child(0) as Sprite2D).texture
	assert_eq([prop_count, prop_texture.resource_path if prop_texture != null else ""], [1, LOGS_BEACON_PATH], "the prop at the east is the beacon, not the satellite dish")
	var room_src: String = FileAccess.get_file_as_string("res://scripts/levels/rooms/core_chamber/core_chamber.gd")
	assert_true(not room_src.contains(LOGS_OLD_PROP_PATH), "the room no longer mentions the satellite dish sprite")

	# Source checks: constants at the top, no global class names, no leaks.
	var first_func: int = room_src.find("\nfunc ")
	var on_top: Array = []
	for const_name in ["const LOG_POSITIONS", "const LOG_TITLES", "const LOG_TEXTS"]:
		var at: int = room_src.find(const_name)
		on_top.append(at >= 0 and at < first_func)
	for script_path in ["res://scripts/levels/rooms/core_chamber/panel_core_chamber.gd", "res://scripts/levels/rooms/core_chamber/coolant_core_chamber.gd", "res://scripts/levels/rooms/core_chamber/core_console_core_chamber.gd"]:
		var src: String = FileAccess.get_file_as_string(script_path)
		var at: int = src.find("const GLITCH_TEXT")
		on_top.append(at >= 0 and at < src.find("\nfunc "))
	assert_eq(on_top, [true, true, true, true, true, true], "the log texts and the corrupted messages are constants at the top of their files")
	var class_names := 0
	for script_path in LOGS_NEW_SCRIPTS:
		if FileAccess.get_file_as_string(script_path).contains("class_name"):
			class_names += 1
	assert_eq(class_names, 0, "the new scripts declare no global class_name")
	var leaks := 0
	for script_path in POPUP_SHARED_SCRIPTS:
		var text: String = FileAccess.get_file_as_string(script_path)
		if text.contains("log_core_chamber") or text.contains("glitch_core_chamber"):
			leaks += 1
	assert_eq(leaks, 0, "no shared script references the new files")
	stray.queue_free()
	play.queue_free()
	await process_frame
	await process_frame
	return true
