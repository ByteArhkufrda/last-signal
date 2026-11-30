extends SceneTree
## NEW GAME, missions 1-2 — tests for the medbay mission controller.
## Run: godot --headless --path . --script res://scripts/tests/test_medbay_missions.gd
## Exit 0 = all checks pass.
##
## Two halves: pure-logic tests on MedbayPuzzles (no scene) and scene
## tests on a live level_01 with MedbayMission.new_game_enabled set.
## The flag is static and process-local — this file runs in its own
## Godot invocation, so nothing leaks into test_runner (which never
## sets the flag and keeps its 359/75 baseline).
##
## The scene half drives the real flow: S opens the panel, a wrong
## mix worsens the blur, the right mix clears it and advances the
## objective, a wrong valve order fails, the right order (low to high
## pressure) opens the north door, and the player walks through it.
## The locked-door walk test runs first, at stage 0.

const MedbayPuzzles := preload("res://scripts/systems/medbay_puzzles.gd")
const MedbayMission := preload("res://scripts/systems/medbay_mission.gd")
const MedbayData := preload("res://scripts/levels/medbay_clinic_data.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")

## The north door (AutoDoor6): world centre (1254, 1224), collision
## 96x48 (y 1200..1248). The player walks up from just south of it.
const DOOR_POS := Vector2(1254, 1300)
## Correct mix, in order.
const GOOD_MIX: Array = [
	{"compound": "analgesic", "dose": 250},
	{"compound": "antiinflam", "dose": 150},
	{"compound": "neurostab", "dose": 50},
]

var _passed := 0
var _failed := 0
var _level: Node2D
var _mission: Node
var _player: CharacterBody2D


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


func _initialize() -> void:
	_test_puzzle_logic()
	_test_valve_logic()
	_test_blur_logic()
	_test_clue_coverage()
	await _test_scene()
	_finish()


func _finish() -> void:
	print("test_medbay_missions: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## --- pure logic: the prescription puzzle ---

func _test_puzzle_logic() -> void:
	_check(MedbayPuzzles.check_mix(GOOD_MIX), "prescription: correct order + doses mix")
	var wrong_order: Array = [
		{"compound": "antiinflam", "dose": 150},
		{"compound": "analgesic", "dose": 250},
		{"compound": "neurostab", "dose": 50},
	]
	_check(not MedbayPuzzles.check_mix(wrong_order), "prescription: wrong order fails")
	var wrong_dose: Array = [
		{"compound": "analgesic", "dose": 300},
		{"compound": "antiinflam", "dose": 150},
		{"compound": "neurostab", "dose": 50},
	]
	_check(not MedbayPuzzles.check_mix(wrong_dose), "prescription: wrong dose (300) fails")
	var wrong_last: Array = [
		{"compound": "analgesic", "dose": 250},
		{"compound": "antiinflam", "dose": 150},
		{"compound": "neurostab", "dose": 100},
	]
	_check(not MedbayPuzzles.check_mix(wrong_last), "prescription: wrong 3rd dose fails")
	var empty_slot: Array = [
		{"compound": "analgesic", "dose": 250},
		{"compound": "", "dose": 0},
		{"compound": "neurostab", "dose": 50},
	]
	_check(not MedbayPuzzles.check_mix(empty_slot), "prescription: empty slot fails")
	_check(not MedbayPuzzles.check_mix([]), "prescription: empty mix fails")
	var short_mix: Array = [
		{"compound": "analgesic", "dose": 250},
		{"compound": "antiinflam", "dose": 150},
	]
	_check(not MedbayPuzzles.check_mix(short_mix), "prescription: 2 slots fail")
	# Hints: name the first wrong slot, never leak a correct dose.
	var h1: String = MedbayPuzzles.mix_hint(wrong_order)
	_check(h1 != "" and "ترتیب" in h1, "prescription: wrong-order hint names the order", h1)
	_check("50" not in h1, "prescription: hint leaks no dose number", h1)
	var h2: String = MedbayPuzzles.mix_hint(wrong_dose)
	_check(h2 != "" and "دوز" in h2, "prescription: wrong-dose hint names the dose", h2)
	_check("50" not in h2, "prescription: dose hint leaks no dose number", h2)
	_check(MedbayPuzzles.mix_hint(GOOD_MIX) == "", "prescription: correct mix has no hint")
	# Every dose is reachable on the 0..500 dial in steps of 50.
	for c in MedbayPuzzles.COMPOUNDS:
		_check(int(c["dose"]) % MedbayPuzzles.DOSE_STEP == 0 and int(c["dose"]) >= MedbayPuzzles.DOSE_MIN and int(c["dose"]) <= MedbayPuzzles.DOSE_MAX, "prescription: dose dial-reachable", str(c["id"]) + " " + str(c["dose"]))


## --- pure logic: the pressure valves ---

func _test_valve_logic() -> void:
	_check(MedbayPuzzles.valve_order() == ["rear", "storage", "cryo"], "valves: order is rear -> storage -> cryo (low to high)")
	var pressures: Array = []
	for vid in MedbayPuzzles.valve_order():
		pressures.append(float(MedbayPuzzles.VALVES[vid]["pressure"]))
	_check(pressures[0] < pressures[1] and pressures[1] < pressures[2], "valves: pressures strictly ascending", str(pressures))
	for vid in MedbayPuzzles.valve_order():
		_check(float(MedbayPuzzles.VALVES[vid]["pressure"]) > 0.0 and float(MedbayPuzzles.VALVES[vid]["pressure"]) <= 5.0, "valves: pressure in gauge range", vid)
	var opened: Array = []
	var r1: Dictionary = MedbayPuzzles.valve_try_open(opened, "rear")
	_check(bool(r1["ok"]), "valves: rear opens first")
	opened.append("rear")
	_check(not bool(MedbayPuzzles.valve_try_open(opened, "rear")["ok"]), "valves: reopening rear fails")
	_check(str(MedbayPuzzles.valve_try_open(opened, "rear")["reason"]) == "already", "valves: reopen reason is 'already'")
	var r2: Dictionary = MedbayPuzzles.valve_try_open(opened, "cryo")
	_check(not bool(r2["ok"]) and str(r2["expected"]) == "storage", "valves: cryo before storage fails, expects storage")
	var r3: Dictionary = MedbayPuzzles.valve_try_open(opened, "storage")
	_check(bool(r3["ok"]), "valves: storage opens second")
	opened.append("storage")
	_check(bool(MedbayPuzzles.valve_try_open(opened, "cryo")["ok"]), "valves: cryo opens last")
	_check(not bool(MedbayPuzzles.valve_try_open([], "storage")["ok"]), "valves: storage first fails")
	_check(str(MedbayPuzzles.valve_try_open([], "storage")["expected"]) == "rear", "valves: storage first expects rear")
	_check(not bool(MedbayPuzzles.valve_try_open([], "nope")["ok"]), "valves: unknown valve fails")


## --- pure logic: the blur state ---

func _test_blur_logic() -> void:
	_check(is_equal_approx(MedbayPuzzles.blur_after_failure(0.7), 0.85), "blur: failure 0.7 -> 0.85")
	_check(is_equal_approx(MedbayPuzzles.blur_after_failure(0.95), 1.0), "blur: failure clamps at 1.0")
	_check(is_equal_approx(MedbayPuzzles.blur_after_failure(0.0), 0.15), "blur: failure 0.0 -> 0.15")
	_check(is_equal_approx(MedbayPuzzles.BLUR_WAKE, 0.7), "blur: wake level is 0.7")
	_check(is_equal_approx(MedbayPuzzles.BLUR_CLEAR, 0.0), "blur: clear level is 0.0")


## --- pure logic: every smudged number is recoverable from exactly
## one in-room clue, and the printed order matches the log. ---

func _test_clue_coverage() -> void:
	for c in MedbayPuzzles.COMPOUNDS:
		var found := 0
		for cid in MedbayPuzzles.CLUES.keys():
			if str(MedbayPuzzles.CLUES[cid]["compound"]) == str(c["id"]):
				found += 1
		_check(found == 1, "clues: exactly one clue per compound", str(c["id"]))
	for cid in MedbayPuzzles.CLUES.keys():
		var clue: Dictionary = MedbayPuzzles.CLUES[cid]
		var known := false
		for c in MedbayPuzzles.COMPOUNDS:
			if str(c["id"]) == str(clue["compound"]):
				known = true
		_check(known, "clues: clue points at a known compound", cid)
	_check(MedbayPuzzles.CLUES.keys().size() == 3, "clues: exactly 3 clues")
	var log_text: String = str(MedbayPuzzles.CLUES["log"]["text"])
	# The order sentence (the dose sentence mentions neurostab first).
	_check(log_text.contains("اول مسکن، بعد ضدالتهاب، آخر تثبیت‌کننده"), "clues: doctor's log repeats the prescription order")


## --- scene: the live flow ---

func _test_scene() -> void:
	MedbayMission.new_game_enabled = true
	_level = LEVEL_SCENE.instantiate()
	root.add_child(_level)
	await process_frame
	await process_frame
	_mission = _level.get_node("MedbayMissions")
	_player = _level.get_node("Player")
	_check(_mission != null, "scene: mission controller exists")
	_check(_mission.stage == 0, "scene: mission starts at stage 0")
	_check(is_equal_approx(_mission.blur_level, 0.7), "scene: blur starts at 0.7 (wake)", str(_mission.blur_level))
	var wake: Vector2 = MedbayMission.cell_world(Vector2i(27, 22))
	_check(_player.global_position.distance_to(wake) < 2.0, "scene: player wakes in the treatment centre", str(_player.global_position))
	var door6: Node = _level.get_node("AutoDoor6")
	var door8: Node = _level.get_node("AutoDoor8")
	_check(bool(door6.get("locked")) and bool(door8.get("locked")), "scene: both medbay doors locked at wake")
	_check(_mission.current_text().contains("ساخت دارو"), "scene: objective is mission 1 at wake", _mission.current_text())
	_check(_mission.get_node_or_null("BlurOverlay") != null, "scene: blur overlay exists")
	_check(is_equal_approx(_player.get("sway_strength"), 4.2), "scene: camera sway on at wake", str(_player.get("sway_strength")))
	_test_station_placement()
	_test_clue_read()
	await _test_door_blocked(door6)
	await _test_cabinet_flow(door6, door8)
	await _test_valve_flow(door6, door8)
	await _test_door_walkthrough(door6)
	_level.queue_free()


func _solid_prop_cells() -> Dictionary:
	var out := {}
	for row in MedbayData.clinic_props():
		if not bool(row[3]):
			continue
		var cell := Vector2i(int(row[1]) / MedbayData.CELL, int(row[2]) / MedbayData.CELL)
		out[MedbayData.transform_cell(MedbayData.prop_part(row), cell.x, cell.y)] = true
	return out


func _test_station_placement() -> void:
	# Every station cell must be a floor cell of its own part, not a
	# perimeter wall and not a solid prop's centre cell.
	var walls := {}
	for c in MedbayData.perimeter_wall_cells():
		walls[c] = true
	var solids := _solid_prop_cells()
	var checks := {
		"MedicineCabinet": [Vector2i(15, 11), "P"],
		"Clue_board": [Vector2i(12, 17), "P"],
		"Clue_label": [Vector2i(15, 15), "P"],
		"Clue_log": [Vector2i(26, 22), "T"],
		"Valve_rear": [Vector2i(34, 9), "A"],
		"Valve_storage": [Vector2i(2, 10), "O"],
		"Valve_cryo": [Vector2i(6, 6), "Y"],
	}
	for node_name in checks.keys():
		var cell: Vector2i = checks[node_name][0]
		var part: String = checks[node_name][1]
		var node: Node2D = _mission.get_node_or_null(node_name)
		_check(node != null, "placement: station exists", node_name)
		if node == null:
			continue
		var expect: Vector2 = MedbayMission.cell_world(cell)
		_check(node.global_position.distance_to(expect) < 1.0, "placement: station at its cell", node_name + " " + str(node.global_position))
		_check(cell in MedbayData.part_cells(part), "placement: cell is a floor cell of " + part, node_name)
		_check(not walls.has(cell), "placement: cell is not a perimeter wall", node_name)
		_check(not solids.has(cell), "placement: cell is not a solid prop", node_name)


func _test_clue_read() -> void:
	var board: Node2D = _mission.get_node("Clue_board")
	_check(str(board.get("clue_id")) == "board", "clues: board note has clue_id board")
	_check(str(board.get("message")).contains("250"), "clues: board text carries the analgesic dose")
	_mission._on_note_interacted(board)
	_check(bool(_mission.clues_found["board"]), "clues: reading the board records it")
	_check(bool(_mission._rx_state["clues"]["board"]), "clues: board feeds the prescription panel")
	var log_note: Node2D = _mission.get_node("Clue_log")
	_check(str(log_note.get("message")).contains("50"), "clues: doctor's log carries the neurostab dose")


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


func _press_s_near(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_down")
	await physics_frame
	await physics_frame
	Input.action_release("move_down")


func _panel() -> Control:
	return _mission._panel


func _set_slots(mix: Array) -> void:
	var slots: Array = _mission._rx_state["slots"]
	for i in 3:
		slots[i]["compound"] = str(mix[i]["compound"])
		slots[i]["dose"] = int(mix[i]["dose"])


func _test_door_blocked(door6: Node) -> void:
	# Stage 0: the locked north door blocks the player walking up.
	_player.global_position = DOOR_POS
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	_check(not bool(door6.get("is_open")), "door: locked door does not open for the player in sensor range")
	Input.action_press("move_up")
	for i in 40:
		await physics_frame
	Input.action_release("move_up")
	_check(_player.global_position.y > 1240.0, "door: locked door blocks walking through", "y=" + str(_player.global_position.y))


func _test_cabinet_flow(door6: Node, door8: Node) -> void:
	var cabinet: Node2D = _mission.get_node("MedicineCabinet")
	await _press_s_near(cabinet.global_position)
	_check(_panel().visible, "cabinet: S opens the first-person panel")
	_check(str(_panel().mode) == "prescription", "cabinet: panel is in prescription mode")
	# The keyboard path: D selects the dose dial, W raises it by 50.
	await _press_key(KEY_D)
	await _press_key(KEY_W)
	_check(int(_mission._rx_state["slots"][0]["dose"]) == 50, "cabinet: W raises the dose dial by 50")
	await _press_key(KEY_S)
	_check(int(_mission._rx_state["slots"][0]["dose"]) == 0, "cabinet: S lowers the dose dial by 50")
	# Wrong mix first: the blur gets WORSE and the panel stays open.
	for i in 5:
		await _press_key(KEY_D)  # _sel 1 -> 6 (MIX)
	_set_slots([
		{"compound": "antiinflam", "dose": 150},
		{"compound": "analgesic", "dose": 250},
		{"compound": "neurostab", "dose": 50},
	])
	await _press_key(KEY_ENTER)
	_check(is_equal_approx(_mission.blur_level, 0.85), "cabinet: failed mix worsens the blur 0.7 -> 0.85", str(_mission.blur_level))
	_check(_panel().visible, "cabinet: panel stays open after a failed mix")
	_check(not bool(_mission._rx_state["made"]), "cabinet: wrong mix does not make the medicine")
	# Right mix: made, then Enter again takes it — blur clears, stage 1.
	_set_slots(GOOD_MIX)
	await _press_key(KEY_ENTER)
	_check(bool(_mission._rx_state["made"]), "cabinet: correct mix makes the medicine")
	_check(_panel().visible, "cabinet: panel stays open to take the medicine")
	await _press_key(KEY_ENTER)
	_check(not _panel().visible, "cabinet: panel closes after taking the medicine")
	_check(is_equal_approx(_mission.blur_level, 0.0), "cabinet: taking the medicine clears the blur")
	_check(_mission.stage == 1, "cabinet: mission 1 completes -> stage 1")
	_check(is_equal_approx(_player.get("sway_strength"), 0.0), "cabinet: camera sway stops after the medicine")
	_check(_mission.current_text().contains("شیرهای فشار"), "cabinet: objective advances to mission 2", _mission.current_text())
	_check(bool(door6.get("locked")) and bool(door8.get("locked")), "cabinet: doors stay locked after mission 1")


func _open_valve_panel(vid: String) -> void:
	var valve: Node2D = _mission.get_node("Valve_" + vid)
	await _press_s_near(valve.global_position)
	_check(_panel().visible, "valve: S opens the panel", vid)
	_check(str(_panel().mode) == "valve", "valve: panel is in valve mode", vid)
	_check(bool(_mission.read_pressures[vid]), "valve: opening the panel records its pressure", vid)


func _test_valve_flow(door6: Node, door8: Node) -> void:
	# Wrong order first: storage before rear fails and resets.
	await _open_valve_panel("storage")
	await _press_key(KEY_ENTER)
	_check(not ("storage" in _mission.valves_opened), "valve: wrong order does not open storage")
	_check(_panel().visible, "valve: panel stays open after a wrong-order attempt")
	_check(str(_mission._valve_states["storage"]["error"]) != "", "valve: wrong order shows the pressure-spike error")
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "valve: Esc closes the panel")
	# Correct order: rear -> storage -> cryo.
	await _open_valve_panel("rear")
	await _press_key(KEY_ENTER)
	_check(_mission.valves_opened == ["rear"], "valve: rear opens first", str(_mission.valves_opened))
	_check(bool(door6.get("locked")), "valve: doors stay locked after 1 of 3 valves")
	await _open_valve_panel("storage")
	await _press_key(KEY_ENTER)
	_check(_mission.valves_opened == ["rear", "storage"], "valve: storage opens second", str(_mission.valves_opened))
	_check(bool(door6.get("locked")), "valve: doors stay locked after 2 of 3 valves")
	await _open_valve_panel("cryo")
	await _press_key(KEY_ENTER)
	_check(_mission.stage == 2, "valve: mission 2 completes -> stage 2")
	_check(not bool(door6.get("locked")) and not bool(door8.get("locked")), "valve: both medbay doors unlock after mission 2")
	_check(_mission.current_text().contains("راهرو"), "valve: objective advances to leaving", _mission.current_text())


func _test_door_walkthrough(door6: Node) -> void:
	# Stage 2: the player walks up through the open north door into
	# the central corridor (past the door's north edge, y 1200).
	_player.global_position = DOOR_POS
	_player.velocity = Vector2.ZERO
	# The sensor registers the teleported body on frame 2 and the
	# door opens on frame 3 (same as test_runner's test_door_toggle,
	# which awaits 5 frames).
	for i in 5:
		await physics_frame
	_check(bool(door6.get("is_open")), "door: unlocked door opens for the player in sensor range")
	Input.action_press("move_up")
	for i in 90:
		await physics_frame
	Input.action_release("move_up")
	_check(_player.global_position.y < 1195.0, "door: player walks through the open north door", "y=" + str(_player.global_position.y))
