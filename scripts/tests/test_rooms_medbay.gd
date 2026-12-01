extends SceneTree
## Rooms-sync — tests for the medical_wing room mission (missions 1-2).
## Run: godot --headless --path . --script res://scripts/tests/test_rooms_medbay.gd
## Exit 0 = all checks pass.
##
## Mirrors scripts/tests/test_medbay_missions.gd (same StubHUD, same
## real S/Esc key flow with Input.action_press + frames, same real
## AudioManager) but drives the STANDALONE room:
## scenes/levels/rooms/medical_wing/play_medical_wing.tscn, whose
## mission is scripts/levels/rooms/medical_wing/medbay_mission_medical_wing.gd
## (always active — the standalone room IS the new game).
## The play script adds its own AudioManager + HUD; the test swaps the
## real HUD for the stub after the first frame (the play root's _ready
## only runs then) and re-applies the mission objective to the stub, so
## prompt / objective / message assertions read the stub.
## The scene half drives the real flow: S opens the panel, a wrong mix
## worsens the blur, the right mix clears it and advances the objective,
## a wrong valve order fails, the right order (low to high pressure)
## opens both doors, and the player walks through the north door.
## The locked-door walk test runs first, at stage 0.

const RoomPuzzles := preload("res://scripts/levels/rooms/medical_wing/medbay_puzzles_medical_wing.gd")
const RoomMission := preload("res://scripts/levels/rooms/medical_wing/medbay_mission_medical_wing.gd")
const RoomPanel := preload("res://scripts/levels/rooms/medical_wing/medbay_puzzle_ui_medical_wing.gd")
const RoomData := preload("res://scripts/levels/rooms/medical_wing/ship_map_data_medical_wing.gd")
const RoomClinicData := preload("res://scripts/levels/rooms/medical_wing/medbay_clinic_data_medical_wing.gd")
const LevelClinicData := preload("res://scripts/levels/medbay_clinic_data.gd")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/medical_wing/play_medical_wing.tscn")

## Room spawn (Orion clinic image (475, 503) x 3.0 — nudged +1 image
## px east 2026-12-01, see medical_wing.gd SPAWN: (474, 503) sits
## inside the clinic perimeter wall rect).
const SPAWN := Vector2(1425, 1509)
## The north door (AutoDoor6): world centre (1254, 1224), collision
## 96x48 (y 1200..1248). The player walks up from just south of it.
const DOOR_POS := Vector2(1254, 1300)
## Correct mix, in order.
const GOOD_MIX: Array = [
	{"compound": "analgesic", "dose": 250},
	{"compound": "antiinflam", "dose": 150},
	{"compound": "neurostab", "dose": 50},
]
## Expected station positions (Orion clinic world px; see the mission
## header for the placement notes). Hardcoded here on purpose: a typo
## in the mission's consts is caught by this independent copy.
const EXPECT_POS := {
	"MedicineCabinet": Vector2(1176, 1284),
	"Clue_board": Vector2(1056, 1410),
	"Clue_label": Vector2(1212, 1338),
	"Clue_log": Vector2(1380, 1470),
	"Valve_rear": Vector2(1755, 1530),
	"Valve_storage": Vector2(1080, 1560),
	"Valve_cryo": Vector2(1290, 1320),
}

var _passed := 0
var _failed := 0
var _play: Node2D
var _mission: Node
var _player: CharacterBody2D
var _audio: Node
var _stub: StubHUD


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


## Minimal HUD stand-in for prompt / objective / message assertions.
## Only the methods the room, mission and player actually call.
class StubHUD extends CanvasLayer:
	var objective_text := ""
	var prompt_text := ""
	var prompt_visible := false
	var message_text := ""
	var message_calls := 0

	func show_prompt(t: String) -> void:
		prompt_text = t
		prompt_visible = true

	func hide_prompt() -> void:
		prompt_visible = false

	func show_message(t: String) -> void:
		message_text = t
		message_calls += 1

	func set_objective(t: String) -> void:
		objective_text = t

	func set_minimap_area(_a: String) -> void:
		pass

	func setup_minimap(_areas: Array, _walls: Array, _player_node: Node2D, _towers: Array, _hidden: Array, _enemies: Array) -> void:
		pass

	func set_minimap_outline(_floors: Array, _holes: Array) -> void:
		pass

	func mark_minimap_enemies(_origin: Vector2, _radius: float) -> void:
		pass

	func flash(_color: Color) -> void:
		pass

	func set_battery(_value: float, _maximum: float) -> void:
		pass

	func set_radar_status(_text: String) -> void:
		pass

	func set_inventory_text(_text: String) -> void:
		pass

	func set_puzzles_solved(_solved: int, _total: int) -> void:
		pass


func _initialize() -> void:
	_test_puzzle_logic()
	_test_valve_logic()
	_test_blur_logic()
	_test_clue_coverage()
	_test_panel_wrap_and_slots()
	await _test_scene()
	await _test_board_ticks()
	_finish()


func _finish() -> void:
	print("test_rooms_medbay: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## --- pure logic on the ROOM puzzles copy (copy-drift guard) ---

func _test_puzzle_logic() -> void:
	_check(RoomPuzzles.check_mix(GOOD_MIX), "room puzzles: correct order + doses mix")
	var wrong_order: Array = [
		{"compound": "antiinflam", "dose": 150},
		{"compound": "analgesic", "dose": 250},
		{"compound": "neurostab", "dose": 50},
	]
	_check(not RoomPuzzles.check_mix(wrong_order), "room puzzles: wrong order fails")
	var wrong_dose: Array = [
		{"compound": "analgesic", "dose": 300},
		{"compound": "antiinflam", "dose": 150},
		{"compound": "neurostab", "dose": 50},
	]
	_check(not RoomPuzzles.check_mix(wrong_dose), "room puzzles: wrong dose (300) fails")
	_check(not RoomPuzzles.check_mix([]), "room puzzles: empty mix fails")
	var h1: String = RoomPuzzles.mix_hint(wrong_order)
	_check(h1 != "" and "ترتیب" in h1, "room puzzles: wrong-order hint names the order", h1)
	_check("50" not in h1, "room puzzles: hint leaks no dose number", h1)
	_check(RoomPuzzles.mix_hint(GOOD_MIX) == "", "room puzzles: correct mix has no hint")
	for c in RoomPuzzles.COMPOUNDS:
		_check(int(c["dose"]) % RoomPuzzles.DOSE_STEP == 0 and int(c["dose"]) >= RoomPuzzles.DOSE_MIN and int(c["dose"]) <= RoomPuzzles.DOSE_MAX, "room puzzles: dose dial-reachable", str(c["id"]) + " " + str(c["dose"]))


func _test_valve_logic() -> void:
	_check(RoomPuzzles.valve_order() == ["rear", "storage", "cryo"], "room valves: order is rear -> storage -> cryo (low to high)")
	var pressures: Array = []
	for vid in RoomPuzzles.valve_order():
		pressures.append(float(RoomPuzzles.VALVES[vid]["pressure"]))
	_check(pressures[0] < pressures[1] and pressures[1] < pressures[2], "room valves: pressures strictly ascending", str(pressures))
	var opened: Array = []
	_check(bool(RoomPuzzles.valve_try_open(opened, "rear")["ok"]), "room valves: rear opens first")
	opened.append("rear")
	_check(not bool(RoomPuzzles.valve_try_open(opened, "rear")["ok"]), "room valves: reopening rear fails")
	_check(str(RoomPuzzles.valve_try_open(opened, "cryo")["expected"]) == "storage", "room valves: cryo before storage fails, expects storage")
	_check(bool(RoomPuzzles.valve_try_open(opened, "storage")["ok"]), "room valves: storage opens second")
	_check(not bool(RoomPuzzles.valve_try_open([], "storage")["ok"]), "room valves: storage first fails")
	_check(not bool(RoomPuzzles.valve_try_open([], "nope")["ok"]), "room valves: unknown valve fails")


func _test_blur_logic() -> void:
	_check(is_equal_approx(RoomPuzzles.blur_after_failure(0.7), 0.85), "room blur: failure 0.7 -> 0.85")
	_check(is_equal_approx(RoomPuzzles.blur_after_failure(0.95), 1.0), "room blur: failure clamps at 1.0")
	_check(is_equal_approx(RoomPuzzles.BLUR_WAKE, 0.7), "room blur: wake level is 0.7")
	_check(is_equal_approx(RoomPuzzles.BLUR_CLEAR, 0.0), "room blur: clear level is 0.0")


func _test_clue_coverage() -> void:
	for c in RoomPuzzles.COMPOUNDS:
		var found := 0
		for cid in RoomPuzzles.CLUES.keys():
			if str(RoomPuzzles.CLUES[cid]["compound"]) == str(c["id"]):
				found += 1
		_check(found == 1, "room clues: exactly one clue per compound", str(c["id"]))
	_check(RoomPuzzles.CLUES.keys().size() == 3, "room clues: exactly 3 clues")
	var log_text: String = str(RoomPuzzles.CLUES["log"]["text"])
	_check(log_text.contains("اول مسکن، بعد ضدالتهاب، آخر تثبیت‌کننده"), "room clues: doctor's log repeats the prescription order")


func _test_panel_wrap_and_slots() -> void:
	var ui := RoomPanel.new()
	root.add_child(ui)
	var f := ui._font()
	var err := "جهش فشار! ترتیب اشتباه است — شیر ریست شد. فشارها را از کم به زیاد باز کن."
	var lines := ui._wrap_text(f, err, 15, 520.0)
	_check(lines.size() >= 2, "room wrap: valve error wraps to 2+ lines", str(lines))
	var all_fit := true
	for ln in lines:
		if f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 520.0:
			all_fit = false
	_check(all_fit, "room wrap: every wrapped error line fits the panel interior")
	_check(f.get_string_size(err, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= 520.0, "room wrap: valve error fits on one line at the drawn 13 px", str(f.get_string_size(err, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x))
	for c in RoomPuzzles.COMPOUNDS:
		var w := f.get_string_size(str(c["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_check(w <= 150.0, "room slot: compound name fits its box at 15 px with padding", str(c["name"]) + " " + str(w))
	ui.queue_free()


## --- scene: the live flow in the standalone room ---

func _test_scene() -> void:
	_play = PLAY_SCENE.instantiate()
	root.add_child(_play)
	# The play root's _ready only runs on the first frame, so the
	# HUD child does not exist synchronously after add_child — wait
	# one frame, then swap. The mission's deferred objective write
	# already landed on the real HUD by then, so re-apply it to the
	# stub explicitly (the wiring's deferred write did the same).
	await process_frame
	var real_hud: Node = _play.get_node("HUD")
	real_hud.remove_from_group("hud")
	real_hud.queue_free()
	_stub = StubHUD.new()
	_stub.name = "HUD"
	_play.add_child(_stub)
	_stub.add_to_group("hud")
	await process_frame
	await process_frame
	_mission = _play.mission
	_player = _play.player
	_audio = _play.audio
	_mission._apply_objective()
	_check(_mission != null, "scene: room mission exists")
	_check(_mission != null and _mission.get_script() == RoomMission, "scene: mission is the room copy, not the old Phase 8 one")
	_check(bool(_mission.get("_active")), "scene: room mission is active at wake (no flag gate)")
	_check(_mission.stage == 0, "scene: mission starts at stage 0")
	_check(_player.global_position.distance_to(SPAWN) < 1.0, "scene: player stays at spawn (mission never repositions)", str(_player.global_position))
	_check(is_equal_approx(_mission.blur_level, 0.7), "scene: blur starts at 0.7 (wake)", str(_mission.blur_level))
	_check(is_equal_approx(_player.get("sway_strength"), 4.2), "scene: camera sway on at wake", str(_player.get("sway_strength")))
	_check(_mission.current_text().contains("ساخت دارو"), "scene: objective is mission 1 at wake", _mission.current_text())
	_check(_stub.objective_text == _mission.current_text(), "hud: objective at wake is the medbay mission-1 text", _stub.objective_text)
	_check(str(_play.get("current_area")) == "بخش پزشکی", "hud: play root area is بخش پزشکی", str(_play.get("current_area")))
	_check(str(_play.room.get("current_area")) == "بخش پزشکی", "hud: room area is بخش پزشکی", str(_play.room.get("current_area")))
	_check(_mission.get_node_or_null("BlurOverlay") != null, "scene: blur overlay exists")
	var doors := []
	for node in get_nodes_in_group("doors"):
		if _play.is_ancestor_of(node):
			doors.append(node)
	_check(doors.size() == 2, "scene: exactly 2 doors under the play root", str(doors.size()))
	var door6: Node = _play.room.get_node("AutoDoor6")
	var door8: Node = _play.room.get_node("AutoDoor8")
	_check(door6 != null and door8 != null, "scene: both room doors exist")
	_check(bool(door6.get("locked")) and bool(door8.get("locked")), "scene: both medbay doors locked at wake")
	# The Destiny Board opens on room entry and freezes the player;
	# the entry checks run with it open, then it is closed again so
	# the walk tests below run unfrozen.
	await _test_board_entry()
	await create_timer(0.5).timeout
	_check(not _audio.is_ambient_playing(), "ambient: silent at wake — only while solving")
	_test_station_placement()
	_test_reachability()
	await _test_props()
	_test_clue_read()
	await _test_hud_wiring()
	await _test_door_blocked(door6)
	await _test_cabinet_flow(door6, door8)
	await _test_valve_flow(door6, door8)
	await _test_door_walkthrough(door6)
	await _test_door_return(door6)
	_play.queue_free()


## --- Destiny Board ---

func _board() -> Control:
	return _mission.get("_board")


func _press_b() -> void:
	Input.action_press("destiny_board")
	await physics_frame
	await physics_frame
	Input.action_release("destiny_board")


func _test_board_entry() -> void:
	# (a) the board appears on room entry, and freezes the player.
	_check(_board() != null, "board: mission built the Destiny Board")
	_check(_board() != null and _board().visible, "board: appears on room entry")
	_check(bool(_mission.get("_board_open")), "board: board_open flag set on entry")
	_check(bool(_player.get("input_frozen")), "board: player frozen while the board is open")
	# (b) get_objectives(): exactly the 8 contract rows, in order,
	# with the right ids/titles, all done=false fresh.
	var objs: Array = _mission.get_objectives()
	_check(objs.size() == 8, "board: get_objectives() has exactly 8 rows", str(objs.size()))
	var expect: Array = [
		{"id": "clue_board", "title": "تابلوی دوز"},
		{"id": "clue_label", "title": "برچسب قفسه"},
		{"id": "clue_log", "title": "لاگ دکتر"},
		{"id": "drug_made", "title": "ساخت دارو"},
		{"id": "drug_taken", "title": "خوردن دارو"},
		{"id": "valve_rear", "title": "شیر عقب"},
		{"id": "valve_storage", "title": "شیر انبار"},
		{"id": "valve_cryo", "title": "شیر انجمادی"},
	]
	var rows_ok := objs.size() == 8
	var all_undone := true
	for i in objs.size():
		if str(objs[i]["id"]) != str(expect[i]["id"]) or str(objs[i]["title"]) != str(expect[i]["title"]):
			rows_ok = false
		if bool(objs[i]["done"]):
			all_undone = false
	_check(rows_ok, "board: fresh rows are the 8 expected ids/titles in order")
	_check(all_undone, "board: fresh rows are all undone")
	# The board itself holds the same rows it was opened with.
	var held: Array = _board().objectives()
	_check(held.size() == 8 and str(held[0]["id"]) == "clue_board" and str(held[7]["id"]) == "valve_cryo", "board: opened board holds the 8 contract rows")
	# (e) Esc closes it and unfreezes the player.
	await _press_key(KEY_ESCAPE)
	_check(not _board().visible, "board: Esc closes it")
	_check(not bool(_mission.get("_board_open")), "board: board_open flag cleared on Esc")
	_check(not bool(_player.get("input_frozen")), "board: player unfrozen after Esc close")
	# (d) B reopens it with fresh objectives.
	await _press_b()
	_check(_board().visible, "board: B reopens it after dismiss")
	_check(bool(_player.get("input_frozen")), "board: player frozen again on B reopen")
	# B again closes it, so the walk tests below run unfrozen.
	await _press_b()
	_check(not _board().visible, "board: B again closes it")
	_check(not bool(_player.get("input_frozen")), "board: player unfrozen after B close")


func _test_board_ticks() -> void:
	# (c) in a fresh room instance, so driving the state by direct
	# assignment cannot pollute the main scene flow above.
	var play2: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play2)
	await process_frame
	await process_frame
	await process_frame
	var mission2: Node = play2.mission
	var board2: Control = mission2.get("_board")
	_check(board2 != null, "board ticks: second room instance built the board")
	_check(board2 != null and board2.visible, "board ticks: board open on entry in a fresh room")
	# Close it, drive mission 1 done by direct assignment, reopen
	# with B — every row must flip to done.
	await _press_key(KEY_ESCAPE)
	_check(not board2.visible, "board ticks: Esc closes it in the fresh room")
	mission2.clues_found["board"] = true
	mission2.clues_found["label"] = true
	mission2.clues_found["log"] = true
	mission2._rx_state["made"] = true
	mission2._rx_state["taken"] = true
	mission2.valves_opened = ["rear", "storage", "cryo"]
	mission2.stage = 1
	Input.action_press("destiny_board")
	await physics_frame
	await physics_frame
	Input.action_release("destiny_board")
	_check(board2.visible, "board ticks: B reopens it after driving state")
	var rows: Array = board2.objectives()
	_check(rows.size() == 8, "board ticks: reopened board still has 8 rows", str(rows.size()))
	var all_done := rows.size() == 8
	for r in rows:
		if not bool(r["done"]):
			all_done = false
	_check(all_done, "board ticks: all 8 rows ticked after driving state")
	# Partial state, refreshed live while open: only the rear valve.
	mission2.valves_opened = ["rear"]
	mission2._refresh_board()
	var rows2: Array = board2.objectives()
	_check(rows2.size() == 8 and bool(rows2[5]["done"]) and not bool(rows2[6]["done"]) and not bool(rows2[7]["done"]), "board ticks: live refresh flips only the rear valve row")
	play2.queue_free()
	await process_frame


func _test_station_placement() -> void:
	for node_name in EXPECT_POS.keys():
		var node: Node2D = _mission.get_node_or_null(node_name)
		_check(node != null, "placement: station exists", node_name)
		if node == null:
			continue
		var expect: Vector2 = EXPECT_POS[node_name]
		_check(node.global_position.distance_to(expect) < 1.0, "placement: station at its world position", node_name + " " + str(node.global_position))


func _on_floor(p: Vector2, floors: Array, holes: Array) -> bool:
	var inside := false
	for f in floors:
		if Geometry2D.is_point_in_polygon(p, f):
			inside = true
	if not inside:
		return false
	for h in holes:
		if Geometry2D.is_point_in_polygon(p, h):
			return false
	return true


## BFS from spawn on the same 6-px grid, walkable = floor minus
## holes minus `blocked` cells (extra blocked cells, e.g. solid
## prop rects). Returns the reached set; the caller asserts on it.
func _bfs_from_spawn(blocked: Dictionary) -> Dictionary:
	var floors: Array = RoomData.floor_polygons()
	var holes: Array = RoomData.hole_polygons()
	var bbox: Rect2 = _play.room.room_bbox()
	var step := 6.0
	var gw := int(bbox.size.x / step) + 1
	var gh := int(bbox.size.y / step) + 1
	var walkable := {}
	for gy in gh:
		for gx in gw:
			var p := Vector2(bbox.position.x + gx * step, bbox.position.y + gy * step)
			if _on_floor(p, floors, holes) and not blocked.has(Vector2i(gx, gy)):
				walkable[Vector2i(gx, gy)] = true
	var spawn_cell := Vector2i(int((SPAWN.x - bbox.position.x) / step), int((SPAWN.y - bbox.position.y) / step))
	var seen := {}
	var queue: Array[Vector2i] = []
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := spawn_cell + Vector2i(dx, dy)
			if walkable.has(c) and not seen.has(c):
				seen[c] = true
				queue.append(c)
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cur + d
			if walkable.has(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return {"seen": seen, "bbox": bbox, "step": step, "walkable_spawn": walkable.has(spawn_cell)}


func _test_reachability() -> void:
	# BFS on a 6-world-px grid over the room bbox, walkable = inside
	# the floor polygon(s) and outside the hole polygon(s) (the room's
	# own data, same test as the offline /tmp/placement_medbay.py).
	var floors: Array = RoomData.floor_polygons()
	var holes: Array = RoomData.hole_polygons()
	var res: Dictionary = _bfs_from_spawn({})
	var seen: Dictionary = res["seen"]
	var bbox: Rect2 = res["bbox"]
	var step: float = res["step"]
	_check(bool(res["walkable_spawn"]), "reach: spawn cell is walkable floor")
	_check(seen.size() > 1000, "reach: BFS covers the room from spawn", str(seen.size()) + " cells")
	for node_name in EXPECT_POS.keys():
		var node: Node2D = _mission.get_node_or_null(node_name)
		if node == null:
			continue
		var pos: Vector2 = node.global_position
		_check(_on_floor(pos, floors, holes), "reach: station is on floor, outside the hole", node_name)
		var cell := Vector2i(int((pos.x - bbox.position.x) / step), int((pos.y - bbox.position.y) / step))
		var near := false
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				if seen.has(cell + Vector2i(dx, dy)):
					near = true
		_check(near, "reach: station has a reachable stand cell within S range (48 px)", node_name)


## --- clinic props port (2026-12-01) ---

const NORTH_DOOR_RECT := Rect2(1206, 1200, 96, 48)  # world px
const EAST_DOOR_RECT := Rect2(1788, 1422, 48, 96)  # world px
## Solid prop collision rect, world px (32 * 0.6, centred on the prop).
const PROP_HALF := 9.6
## Walk-into-prop test: solid table_glass (1753.2, 1507.2), clear
## 115 px approach from the west along row 13 (8 floor cells, no
## wall in the row). The player must stop at its west face (prop
## west face 1743.6, player half-width 6 -> stop x ~1737.6).
## A pass-through would carry it on to the locked east door
## (stop x ~1782), so 1760 discriminates.
## MOVED 2026-12-01: the old target was the table_reinforced at
## (1273.2, 1334.4) approached from the south — that approach now
## crosses the clinic perimeter wall (11, 6) ported the same day,
## so the player stops at the wall (~1388.4) before ever reaching
## the prop and the old bounds (1330/1370) can no longer pass.
## The wall approach itself is now _test_walk_into_wall().
const WALK_PROP_POS := Vector2(1753.2, 1507.2)
const WALK_PROP_START := Vector2(1638.0, 1507.2)
## Walk-into-wall test: perimeter wall cell (11, 6) at
## (1273.2, 1372.8), clear 5-cell approach from the south. The
## player must stop at the wall's south face (rect bottom 1382.4,
## player half-height 6 -> stop y ~1388.4). A room WITHOUT the
## wall rects would walk on to the solid table_reinforced at
## (1273.2, 1334.4) (stop y ~1350), so 1370 discriminates.
const WALK_WALL_POS := Vector2(1273.2, 1372.8)
const WALK_WALL_START := Vector2(1273.2, 1468.8)
## Floor-walkable test: same row as the prop approach — a short
## east walk from the prop approach start. 20 frames at 200 px/s,
## accel 1500 -> ~53 px over open floor, well short of the prop.
const WALK_FLOOR_START := Vector2(1638.0, 1507.2)
## Floor + wall port counts (level_01, test_medbay_clinic):
## 525 per-cell floor sprites, 97 perimeter wall cells, 58 merged
## wall collision rects.
const FLOOR_CELLS := 525
const WALL_CELLS := 97
const WALL_RECTS := 58
## Walk-through-decor test: chair (1215.6, 1276.8) — a decor prop
## with NO solid prop stacked on its cell and a clear corridor north
## to the locked north door. The player must pass its centre; a
## decor prop WITH collision would stop it at y ~= 1292.4 (body top
## on the rect bottom), so 1280 discriminates.
const WALK_DECOR_POS := Vector2(1215.6, 1276.8)
const WALK_DECOR_START := Vector2(1215.6, 1336.8)


func _solid_prop_positions() -> Array:
	var out: Array = []
	for ch in _play.room.get_children():
		if (ch.name as String).begins_with("Prop_") and ch is StaticBody2D:
			out.append((ch as Node2D).global_position)
	return out


func _test_props() -> void:
	# Drift guard: the room-local copy still matches the level original.
	_check(RoomClinicData.MAP == LevelClinicData.MAP, "props: room clinic MAP matches level_01 original")
	_check(RoomClinicData.PROPS == LevelClinicData.PROPS, "props: room clinic PROPS matches level_01 original")
	_check(RoomClinicData.PART_TRANSFORMS == LevelClinicData.PART_TRANSFORMS, "props: room clinic PART_TRANSFORMS matches level_01 original")
	_check(RoomClinicData.clinic_props().size() == 111, "props: room clinic data yields 111 props", str(RoomClinicData.clinic_props().size()))
	# Live counts: 76 solid bodies (Prop_*) + 35 decor sprites
	# under MedbayProps = 111, same as level_01 (test_medbay_clinic).
	var solid := 0
	for ch in _play.room.get_children():
		if (ch.name as String).begins_with("Prop_"):
			solid += 1
			_check(ch is StaticBody2D, "props: solid prop is a StaticBody2D", ch.name)
	_check(solid == 76, "props: solid props = 76", str(solid))
	var props_layer: Node2D = _play.room.get_node_or_null("MedbayProps")
	_check(props_layer != null, "props: MedbayProps layer exists")
	var decor := 0
	if props_layer != null:
		decor = props_layer.get_child_count()
		for spr in props_layer.get_children():
			_check(spr is Sprite2D and (spr as Sprite2D).texture != null, "props: decor sprite has a texture", spr.name)
	_check(decor == 35, "props: decor props = 35", str(decor))
	_check(solid + decor == 111, "props: total placed props = 111", str(solid + decor))
	# Placement: every prop centre on clinic floor (not on walls,
	# doors, or mission stations); every solid prop sprite textured
	# and inside the room bbox.
	var floors: Array = RoomData.floor_polygons()
	var holes: Array = RoomData.hole_polygons()
	var bbox: Rect2 = _play.room.room_bbox()
	var all_on_floor := true
	var all_textured := true
	var all_in_bbox := true
	for ch in _play.room.get_children():
		if (ch.name as String).begins_with("Prop_"):
			var p: Vector2 = (ch as Node2D).global_position
			if not _on_floor(p, floors, holes):
				all_on_floor = false
				print("  prop off floor: " + ch.name + " at " + str(p))
			var spr: Sprite2D = (ch as Node2D).get_node_or_null("Sprite2D")
			if spr == null:
				for sub in (ch as Node2D).get_children():
					if sub is Sprite2D:
						spr = sub
			if spr == null or spr.texture == null or (spr.texture as Texture2D).get_width() <= 0:
				all_textured = false
				print("  solid prop without texture: " + ch.name)
			if not bbox.has_point(p):
				all_in_bbox = false
	if props_layer != null:
		for spr in props_layer.get_children():
			var p2: Vector2 = (spr as Node2D).global_position
			if not _on_floor(p2, floors, holes):
				all_on_floor = false
				print("  decor off floor: " + spr.name + " at " + str(p2))
			if not bbox.has_point(p2):
				all_in_bbox = false
	_check(all_on_floor, "props: every prop centre is on room floor")
	_check(all_textured, "props: every solid prop has a real sprite texture")
	_check(all_in_bbox, "props: every prop is inside the room bbox")
	# No solid prop rect covers a station point or touches a door rect.
	var solid_pos: Array = _solid_prop_positions()
	var station_clear := true
	for node_name in EXPECT_POS.keys():
		var sp: Vector2 = EXPECT_POS[node_name]
		for p in solid_pos:
			if absf(p.x - sp.x) <= PROP_HALF and absf(p.y - sp.y) <= PROP_HALF:
				station_clear = false
				print("  solid prop covers station " + node_name + ": " + str(p))
	_check(station_clear, "props: no solid prop rect covers a station point")
	var door_clear := true
	for p in solid_pos:
		var r := Rect2(p.x - PROP_HALF, p.y - PROP_HALF, PROP_HALF * 2.0, PROP_HALF * 2.0)
		if r.intersects(NORTH_DOOR_RECT) or r.intersects(EAST_DOOR_RECT):
			door_clear = false
			print("  solid prop touches a door rect: " + str(p))
	_check(door_clear, "props: no solid prop rect touches a door rect")
	# BFS with solid props as blocked cells: all 7 stations must
	# still have a reachable stand cell within S range (48 px), and
	# the reachable area must shrink (props actually block cells).
	var res0: Dictionary = _bfs_from_spawn({})
	var blocked := {}
	var bbox2: Rect2 = res0["bbox"]
	var step: float = res0["step"]
	var gw := int(bbox2.size.x / step) + 1
	var gh := int(bbox2.size.y / step) + 1
	for gy in gh:
		for gx in gw:
			var p := Vector2(bbox2.position.x + gx * step, bbox2.position.y + gy * step)
			for sp in solid_pos:
				if absf(p.x - sp.x) <= PROP_HALF and absf(p.y - sp.y) <= PROP_HALF:
					blocked[Vector2i(gx, gy)] = true
					break
	var res: Dictionary = _bfs_from_spawn(blocked)
	var seen: Dictionary = res["seen"]
	_check(seen.size() > 1000, "props: BFS still covers the room from spawn", str(seen.size()) + " cells")
	_check(seen.size() < (res0["seen"] as Dictionary).size(), "props: BFS area shrinks with props blocking cells", "%d vs %d" % [seen.size(), (res0["seen"] as Dictionary).size()])
	for node_name in EXPECT_POS.keys():
		var node: Node2D = _mission.get_node_or_null(node_name)
		if node == null:
			continue
		var pos: Vector2 = node.global_position
		var cell := Vector2i(int((pos.x - bbox2.position.x) / step), int((pos.y - bbox2.position.y) / step))
		var near := false
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				if seen.has(cell + Vector2i(dx, dy)):
					near = true
		_check(near, "props: station still has a reachable stand cell within 48 px", node_name)
	await _test_floor_walls()
	await _test_walk_into_prop()
	await _test_walk_through_decor()
	_player.global_position = SPAWN
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame


func _test_floor_walls() -> void:
	# Drift guard: the room-local wall data still matches level_01.
	var room_walls: Array = RoomClinicData.perimeter_wall_cells()
	var level_walls: Array = LevelClinicData.perimeter_wall_cells()
	_check(room_walls.size() == WALL_CELLS, "floor/walls: room wall cells = 97", str(room_walls.size()))
	_check(level_walls.size() == WALL_CELLS, "floor/walls: level wall cells = 97", str(level_walls.size()))
	var room_wall_set := {}
	for c in room_walls:
		room_wall_set[c] = true
	var walls_match := true
	for c in level_walls:
		if not room_wall_set.has(c):
			walls_match = false
	_check(walls_match, "floor/walls: room wall cells match level_01 exactly")
	var rows_match := true
	for c in room_walls:
		if RoomClinicData.wall_sheet_row(c.x, c.y) != LevelClinicData.wall_sheet_row(c.x, c.y):
			rows_match = false
	_check(rows_match, "floor/walls: wall_sheet_row matches level_01 on all 97 cells")
	_check(RoomClinicData.perimeter_wall_rects().size() == WALL_RECTS, "floor/walls: merged wall rects = 58", str(RoomClinicData.perimeter_wall_rects().size()))
	# Live counts: 525 floor sprites on MedbayFloor (z -5), 97 wall
	# sprites + 58 collision shapes on MedbayClinicWalls (z -1).
	var floor_layer: Node2D = _play.room.get_node_or_null("MedbayFloor")
	_check(floor_layer != null, "floor/walls: MedbayFloor layer exists")
	_check(floor_layer != null and floor_layer.z_index == -5, "floor/walls: floor layer at z -5")
	var floor_n := 0
	if floor_layer != null:
		floor_n = floor_layer.get_child_count()
	_check(floor_n == FLOOR_CELLS, "floor/walls: floor sprites = 525", str(floor_n))
	var walls_body: StaticBody2D = _play.room.get_node_or_null("MedbayClinicWalls")
	_check(walls_body != null, "floor/walls: MedbayClinicWalls body exists")
	_check(walls_body != null and walls_body.z_index == -1, "floor/walls: walls body at z -1")
	var wall_spr := 0
	var wall_shapes := 0
	if walls_body != null:
		for ch in walls_body.get_children():
			if ch is Sprite2D:
				wall_spr += 1
			elif ch is CollisionShape2D:
				wall_shapes += 1
	_check(wall_spr == WALL_CELLS, "floor/walls: wall sprites = 97", str(wall_spr))
	_check(wall_shapes == WALL_RECTS, "floor/walls: wall collision shapes = 58", str(wall_shapes))
	# Every floor sprite: textured, on a clinic floor cell, at the
	# cell's world centre, inside the room bbox.
	var bbox: Rect2 = _play.room.room_bbox()
	var floor_set := {}
	for letter in RoomClinicData.CLINIC_PARTS:
		for c in RoomClinicData.part_cells(letter):
			floor_set[c] = true
	var all_floor_ok := true
	if floor_layer != null:
		for spr in floor_layer.get_children():
			if not (spr is Sprite2D):
				all_floor_ok = false
				print("  floor child is not a sprite: " + spr.name)
				continue
			var s2: Sprite2D = spr
			if s2.texture == null:
				all_floor_ok = false
				print("  floor sprite without texture: " + s2.name)
				continue
			var parts: PackedStringArray = (s2.name as String).split("_")
			if parts.size() != 4 or parts[0] != "Cell":
				all_floor_ok = false
				print("  floor sprite bad name: " + s2.name)
				continue
			var cell := Vector2i(int(parts[2]), int(parts[3]))
			if not floor_set.has(cell):
				all_floor_ok = false
				print("  floor sprite not on a clinic cell: " + s2.name)
			var expect: Vector2 = RoomClinicData.to_world(Vector2(cell.x * RoomClinicData.CELL + RoomClinicData.CELL / 2, cell.y * RoomClinicData.CELL + RoomClinicData.CELL / 2))
			if (s2 as Node2D).global_position.distance_to(expect) > 0.01:
				all_floor_ok = false
				print("  floor sprite off centre: " + s2.name)
			if not bbox.has_point((s2 as Node2D).global_position):
				all_floor_ok = false
				print("  floor sprite outside room bbox: " + s2.name)
	_check(all_floor_ok, "floor/walls: every floor sprite textured + on a clinic floor cell + centred")
	# Every wall sprite: textured, on a perimeter wall cell, at the
	# cell's world centre, with a valid sheet row (0-14 plain,
	# 15-29 reinforced).
	var all_wall_ok := true
	if walls_body != null:
		for ch in walls_body.get_children():
			if not (ch is Sprite2D):
				continue
			var s3: Sprite2D = ch
			if s3.texture == null:
				all_wall_ok = false
				print("  wall sprite without texture: " + s3.name)
				continue
			var wparts: PackedStringArray = (s3.name as String).split("_")
			if wparts.size() != 3 or wparts[0] != "Wall":
				all_wall_ok = false
				print("  wall sprite bad name: " + s3.name)
				continue
			var wcell := Vector2i(int(wparts[1]), int(wparts[2]))
			if not room_wall_set.has(wcell):
				all_wall_ok = false
				print("  wall sprite not on a perimeter wall cell: " + s3.name)
			var wexpect: Vector2 = RoomClinicData.to_world(Vector2(wcell.x * RoomClinicData.CELL + RoomClinicData.CELL / 2, wcell.y * RoomClinicData.CELL + RoomClinicData.CELL / 2))
			if (s3 as Node2D).global_position.distance_to(wexpect) > 0.01:
				all_wall_ok = false
				print("  wall sprite off centre: " + s3.name)
			var wrow: int = RoomClinicData.wall_sheet_row(wcell.x, wcell.y)
			if wrow < 0 or wrow > 29:
				all_wall_ok = false
				print("  wall sprite bad sheet row: " + s3.name + " row " + str(wrow))
	_check(all_wall_ok, "floor/walls: every wall sprite textured + on a perimeter wall cell + centred")
	# Real movement: floor walkable + solid wall stops the player.
	await _test_walk_on_floor()
	await _test_walk_into_wall()


func _test_walk_on_floor() -> void:
	# Real movement: walk east over open floor cells (row 13).
	_player.global_position = WALK_FLOOR_START
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_right")
	for i in 20:
		await physics_frame
	Input.action_release("move_right")
	var x: float = _player.global_position.x
	var y: float = _player.global_position.y
	_check(x > 1660.0, "floor/walls: walking east moves over floor cells", "x=" + str(x))
	_check(x < 1730.0, "floor/walls: short floor walk stays clear of the prop", "x=" + str(x))
	_check(absf(y - WALK_FLOOR_START.y) < 12.0, "floor/walls: floor walk stays on its row", "y=" + str(y))


func _test_walk_into_wall() -> void:
	# Real movement: walk north into the clinic perimeter wall.
	_player.global_position = WALK_WALL_START
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_up")
	for i in 150:
		await physics_frame
	Input.action_release("move_up")
	var y: float = _player.global_position.y
	var x: float = _player.global_position.x
	_check(y > 1370.0, "floor/walls: walking north stops at the clinic wall (no pass-through)", "y=" + str(y))
	_check(y < 1420.0, "floor/walls: walking north actually reaches the clinic wall", "y=" + str(y))
	_check(absf(x - WALK_WALL_START.x) < 12.0, "floor/walls: walking north stays centred on the wall", "x=" + str(x))


func _test_walk_into_prop() -> void:
	# Real movement: walk east into the solid table_glass.
	# (Moved 2026-12-01: the old north approach to the
	# table_reinforced at (1273.2, 1334.4) now crosses the clinic
	# perimeter wall (11, 6) — the player stops at the wall before
	# reaching the prop. The new target is approached from the west
	# along row 13; a pass-through would carry the player on to the
	# locked east door, stop x ~1782, so 1760 discriminates.)
	_player.global_position = WALK_PROP_START
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_right")
	for i in 150:
		await physics_frame
	Input.action_release("move_right")
	var x: float = _player.global_position.x
	var y: float = _player.global_position.y
	_check(x < 1760.0, "props: walking east stops at the solid prop (no pass-through)", "x=" + str(x))
	_check(x > 1720.0, "props: walking east actually reaches the solid prop", "x=" + str(x))
	_check(absf(y - WALK_PROP_START.y) < 12.0, "props: walking east stays centred on the prop", "y=" + str(y))


func _test_walk_through_decor() -> void:
	# Real movement: walk north through the decor defib_unit.
	# Decor has no collision, so the player must pass its centre.
	_player.global_position = WALK_DECOR_START
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_up")
	for i in 120:
		await physics_frame
	Input.action_release("move_up")
	var y: float = _player.global_position.y
	# Pass-through must end well north of the chair centre (1276.8):
	# a decor prop WITH collision would stop the player at y ~= 1292.4
	# (body top on the rect bottom), so 1280 discriminates. The
	# player then runs on into the locked north door (stop y ~1254).
	_check(y < 1280.0, "props: walking north passes through the decor prop", "y=" + str(y))


func _test_clue_read() -> void:
	var board: Node2D = _mission.get_node("Clue_board")
	_check(str(board.get("clue_id")) == "board", "clues: board note has clue_id board")
	_check(str(board.get("message")).contains("250"), "clues: board text carries the analgesic dose")
	_mission._on_note_interacted(board)
	_check(bool(_mission.clues_found["board"]), "clues: reading the board records it")
	_check(bool(_mission._rx_state["clues"]["board"]), "clues: board feeds the prescription panel")
	var log_note: Node2D = _mission.get_node("Clue_log")
	_check(str(log_note.get("message")).contains("50"), "clues: doctor's log carries the neurostab dose")


func _test_hud_wiring() -> void:
	# The mission's deferred objective write landed on the stub.
	_check(_stub.objective_text == _mission.current_text(), "hud: deferred objective write reached the stub", _stub.objective_text)
	# A clue note's signal has exactly one connection (the mission's)
	# and one E-read shows the message exactly once.
	var board: Node2D = _mission.get_node("Clue_board")
	var conns := board.get_signal_connection_list("interacted")
	_check(conns.size() == 1, "clues: note signal has exactly one connection", str(conns.size()))
	if conns.size() == 1:
		_check(conns[0]["callable"].get_object() == _mission, "clues: the one connection is the mission's")
	var calls_before := _stub.message_calls
	board.interact()
	_check(_stub.message_calls == calls_before + 1, "clues: one E-read shows the message exactly once", str(_stub.message_calls - calls_before))
	# Midway between the cabinet (1176,1284) and the shelf label
	# (1212,1338) — 32.5 px from each, inside both E (40) and S (48)
	# ranges — the E prompt must win over S.
	_player.global_position = Vector2(1194, 1311)
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	_check(_stub.prompt_visible and _stub.prompt_text == "E — خواندن برچسب قفسه", "prompt: E prompt wins near both a note and a station", _stub.prompt_text)
	# Walking out of station range while standing at the note: after
	# exactly ONE physics frame the E prompt must still be showing
	# (the old code erased it for one frame via the stale
	# _s_prompt_visible flag).
	_player.global_position = _mission.get_node("Clue_label").global_position
	_player.velocity = Vector2.ZERO
	await physics_frame
	_check(_stub.prompt_visible and _stub.prompt_text == "E — خواندن برچسب قفسه", "prompt: E prompt survives leaving station range (no 1-frame flicker)", _stub.prompt_text)
	# Back to spawn for the flows below.
	_player.global_position = SPAWN
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame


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
	_check(_audio.is_ambient_playing(), "ambient: hum plays while the cabinet panel is open")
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
	# Esc out and back in — the stale fail hint must be gone.
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "cabinet: Esc closes the panel after a failed mix")
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses when the panel closes (Esc)")
	await _press_s_near(cabinet.global_position)
	_check(_panel().visible, "cabinet: S reopens the panel")
	_check(_audio.is_ambient_playing(), "ambient: hum resumes when the panel reopens")
	_check(str(_mission._rx_state["fail_hint"]) == "", "cabinet: reopening clears the stale fail hint")
	# Right mix: made, then Enter again takes it — blur clears, stage 1.
	for i in 6:
		await _press_key(KEY_D)
	_set_slots(GOOD_MIX)
	await _press_key(KEY_ENTER)
	_check(bool(_mission._rx_state["made"]), "cabinet: correct mix makes the medicine")
	_check(_panel().visible, "cabinet: panel stays open to take the medicine")
	await _press_key(KEY_ENTER)
	_check(not _panel().visible, "cabinet: panel closes after taking the medicine")
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses after the medicine (panel closed)")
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
	_check(_audio.is_ambient_playing(), "ambient: hum plays while the valve panel is open", vid)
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
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses when the valve panel closes (Esc)")
	# Reopening the same valve clears the stale error.
	await _open_valve_panel("storage")
	_check(str(_mission._valve_states["storage"]["error"]) == "", "valve: reopening clears the stale error")
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "valve: Esc closes the reopened panel")
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses when the reopened panel closes")
	# Correct order: rear -> storage -> cryo.
	await _open_valve_panel("rear")
	await _press_key(KEY_ENTER)
	_check(_mission.valves_opened == ["rear"], "valve: rear opens first", str(_mission.valves_opened))
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses after the valve solve (panel closed)")
	_check(bool(door6.get("locked")), "valve: doors stay locked after 1 of 3 valves")
	await _open_valve_panel("storage")
	await _press_key(KEY_ENTER)
	_check(_mission.valves_opened == ["rear", "storage"], "valve: storage opens second", str(_mission.valves_opened))
	_check(bool(door6.get("locked")), "valve: doors stay locked after 2 of 3 valves")
	await _open_valve_panel("cryo")
	await _press_key(KEY_ENTER)
	_check(_mission.stage == 2, "valve: mission 2 completes -> stage 2")
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses after the last valve (panel closed)")
	_check(not bool(door6.get("locked")) and not bool(door8.get("locked")), "valve: both medbay doors unlock after mission 2")
	_check(_mission.current_text().contains("راهرو"), "valve: objective advances to leaving", _mission.current_text())


func _test_door_walkthrough(door6: Node) -> void:
	# Stage 2: the player walks up through the open north door
	# (past the door's north edge, y 1200).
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


func _test_door_return(door6: Node) -> void:
	# The north door opens onto empty space (no corridor in the
	# standalone room), but it is not a one-way trap: walking back
	# south, the sensor reopens the door and the player gets back
	# inside the room. (120 frames: the player starts the return
	# still drifting north from the outward walk, so 90 frames
	# leaves it only ~2 px past the 1260 line — too tight.)
	Input.action_press("move_down")
	for i in 120:
		await physics_frame
	Input.action_release("move_down")
	_check(_player.global_position.y > 1280.0, "door: player walks back south through the north door", "y=" + str(_player.global_position.y))
	_check(bool(door6.get("is_open")), "door: north door reopens for the returning player")
