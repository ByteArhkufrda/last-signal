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
const MedbayPuzzleUI := preload("res://scripts/ui/medbay_puzzle_ui.gd")
const MedbayData := preload("res://scripts/levels/medbay_clinic_data.gd")
const AudioManagerScript := preload("res://scripts/audio/audio_manager.gd")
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
var _audio: Node


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


## Minimal HUD stand-in for prompt / objective / message assertions.
## Only the methods the level, mission and player actually call.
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

	func set_battery(_value: float, _maximum: float) -> void:
		pass

	func set_radar_status(_text: String) -> void:
		pass


func _initialize() -> void:
	_test_puzzle_logic()
	_test_valve_logic()
	_test_blur_logic()
	_test_clue_coverage()
	_test_door_copy_drift()
	_test_panel_wrap_and_slots()
	await _test_scene()
	await _test_no_player_crash()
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


## --- bug fix 4: the medical_wing door copy must stay verbatim ---

func _test_door_copy_drift() -> void:
	var room_door: Script = load("res://scripts/levels/rooms/medical_wing/door_medical_wing.gd")
	var room_text := FileAccess.get_file_as_string("res://scripts/levels/rooms/medical_wing/door_medical_wing.gd")
	var canon_text := FileAccess.get_file_as_string("res://scripts/interaction/door.gd")
	# Strip the room copy's leading header comment lines, then the
	# rest must be byte-identical to door.gd.
	var lines := room_text.split("\n")
	var i := 0
	while i < lines.size() and lines[i].begins_with("##"):
		i += 1
	var body := "\n".join(lines.slice(i))
	_check(body == canon_text, "door copy: room door is verbatim door.gd after its header")
	var prop_names: Array[String] = []
	for p in room_door.get_script_property_list():
		prop_names.append(str(p["name"]))
	_check("locked" in prop_names, "door copy: room door exposes locked")
	var method_names: Array[String] = []
	for m in room_door.get_script_method_list():
		method_names.append(str(m["name"]))
	_check("set_locked" in method_names, "door copy: room door exposes set_locked")
	# Behaviour parity: set_locked on a stubbed door node (the
	# CollisionShape2D + leaves the script's _ready expects).
	var door := StaticBody2D.new()
	door.set_script(room_door)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	door.add_child(col)
	var ll := Polygon2D.new()
	ll.name = "LeafLeft"
	door.add_child(ll)
	var lr := Polygon2D.new()
	lr.name = "LeafRight"
	door.add_child(lr)
	root.add_child(door)
	door.set_locked(true)
	_check(bool(door.get("locked")), "door copy: set_locked(true) locks the room door")
	door.set_locked(false)
	_check(not bool(door.get("locked")), "door copy: set_locked(false) unlocks the room door")
	door.queue_free()


## --- bug fixes 8 + 9: panel text fits (wrap + slot padding) ---

func _test_panel_wrap_and_slots() -> void:
	var ui := MedbayPuzzleUI.new()
	root.add_child(ui)
	var f := ui._font()
	# Fix 8: the valve error at 15 px is 583 px wide — wider than the
	# 520 px panel interior — so it must wrap, and every wrapped
	# line must fit.
	var err := "جهش فشار! ترتیب اشتباه است — شیر ریست شد. فشارها را از کم به زیاد باز کن."
	_check(f.get_string_size(err, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 520.0, "wrap: valve error is wider than the panel interior unwrapped", str(f.get_string_size(err, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x))
	var lines := ui._wrap_text(f, err, 15, 520.0)
	_check(lines.size() >= 2, "wrap: valve error wraps to 2+ lines", str(lines))
	var all_fit := true
	for ln in lines:
		if f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 520.0:
			all_fit = false
	_check(all_fit, "wrap: every wrapped error line fits the panel interior")
	_check(" ".join(lines) == err, "wrap: wrapping preserves the error text")
	# The panel actually draws the error at 13 px (two 15 px lines
	# cannot fit vertically between the button and the hint bar), so
	# the real error must fit on ONE line at 13 px: 506 <= 520.
	_check(f.get_string_size(err, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= 520.0, "wrap: valve error fits on one line at the drawn 13 px", str(f.get_string_size(err, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x))
	# The same wrap path covers the prescription fail hint.
	var hint := "ترکیب اشتباه است — ترتیب داروها درست نیست؛ اول مسکن، بعد ضدالتهاب، آخر تثبیت‌کننده‌ی عصبی را بگذار."
	var hint_lines := ui._wrap_text(f, hint, 15, 520.0)
	var hint_fit := true
	for ln in hint_lines:
		if f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 520.0:
			hint_fit = false
	_check(hint_fit, "wrap: a long fail hint also wraps inside the panel")
	# Fix 9: the longest compound name at 15 px leaves padding inside
	# its 160 px slot box (text starts at +10, so it must be <= 150
	# to stay inside; at 15 px the longest name is 143, leaving 7 px
	# — at 16 px it was 152 and ran 2 px past the box edge).
	for c in MedbayPuzzles.COMPOUNDS:
		var w := f.get_string_size(str(c["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_check(w <= 150.0, "slot: compound name fits its box at 15 px with padding", str(c["name"]) + " " + str(w))
	ui.queue_free()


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
	# A real AudioManager (the level has none; the main scene owns
	# it in the game). The ambient hum must be silent at wake —
	# it only plays while a puzzle panel is open.
	_audio = AudioManagerScript.new()
	_audio.name = "TestAudioManager"
	root.add_child(_audio)
	await create_timer(0.5).timeout
	_check(not _audio.is_ambient_playing(), "ambient: silent at wake — only while solving")
	_check(is_equal_approx(_mission.blur_level, 0.7), "scene: blur starts at 0.7 (wake)", str(_mission.blur_level))
	var wake: Vector2 = MedbayMission.cell_world(Vector2i(27, 22))
	_check(_player.global_position.distance_to(wake) < 2.0, "scene: player wakes in the treatment centre", str(_player.global_position))
	var door6: Node = _level.get_node("AutoDoor6")
	var door8: Node = _level.get_node("AutoDoor8")
	_check(bool(door6.get("locked")) and bool(door8.get("locked")), "scene: both medbay doors locked at wake")
	_check(_mission.current_text().contains("ساخت دارو"), "scene: objective is mission 1 at wake", _mission.current_text())
	_check(_mission.get_node_or_null("BlurOverlay") != null, "scene: blur overlay exists")
	_check(is_equal_approx(_player.get("sway_strength"), 4.2), "scene: camera sway on at wake", str(_player.get("sway_strength")))
	await _test_destiny_board()
	await _test_hud_wiring()
	_test_station_placement()
	_test_clue_read()
	await _test_door_blocked(door6)
	await _test_cabinet_flow(door6, door8)
	await _test_valve_flow(door6, door8)
	await _test_door_walkthrough(door6)
	_level.queue_free()


func _test_destiny_board() -> void:
	# The board auto-opens once on wake: the player wakes inside the medbay.
	for i in 3:
		await physics_frame
	var board: Control = _mission.get("_board")
	_check(board != null, "board: mission builds the destiny board")
	_check(board.visible, "board: auto-opens on wake in the medbay")
	_check(bool(_player.get("input_frozen")), "board: player frozen while the board is open")
	var rows: Array = _mission.get_objectives()
	_check(rows.size() == 8, "board: medbay has 8 objectives", str(rows.size()))
	var ids: Array = []
	for r in rows:
		ids.append(str((r as Dictionary).get("id", "")))
	_check(ids == ["clue_board", "clue_label", "clue_log", "drug_made", "drug_taken", "valve_rear", "valve_storage", "valve_cryo"], "board: objective ids in order", str(ids))
	var all_undone := true
	for r in rows:
		if bool((r as Dictionary).get("done", true)):
			all_undone = false
	_check(all_undone, "board: all objectives undone at wake")
	_check(board.board_title() == "تابلوی سرنوشت — بخش پزشکی", "board: medbay title", board.board_title())
	_check(board.objectives().size() == 8, "board: board holds the 8 rows")
	# Layout budget (regression: the 8th row's hint once overlapped the
	# footer because _draw added the panel offset twice). Panel-relative:
	# last hint baseline must stay clear of the footer baseline.
	var last_hint: float = board.ROW_TOP + 7.0 * board.ROW_STEP + 14.0
	var footer_base: float = board.PANEL_SIZE.y - 12.0
	_check(footer_base - last_hint >= 16.0, "board: 8th hint clears the footer", str(footer_base - last_hint))
	# Ticks flip on state driven by direct assignment — restored after,
	# so the cabinet/valve flows below start from a fresh mission.
	_mission.clues_found["board"] = true
	_mission._rx_state["made"] = true
	_mission._rx_state["taken"] = true
	_mission.valves_opened.append("rear")
	_mission._refresh_board()
	rows = _mission.get_objectives()
	_check(bool(rows[0]["done"]) and bool(rows[3]["done"]) and bool(rows[4]["done"]) and bool(rows[5]["done"]), "board: ticks flip on direct state assignment")
	_check(bool(board.objectives()[0]["done"]), "board: open board refreshes live")
	_mission.clues_found["board"] = false
	_mission._rx_state["made"] = false
	_mission._rx_state["taken"] = false
	_mission.valves_opened.clear()
	_mission._refresh_board()
	# B reopens after dismiss; Esc and the close button dismiss.
	_mission._close_board()
	_check(not board.visible and not bool(_mission.get("_board_open")), "board: close hides it")
	_check(not bool(_player.get("input_frozen")), "board: player unfrozen after close")
	Input.action_press("destiny_board")
	await physics_frame
	await physics_frame
	Input.action_release("destiny_board")
	_check(board.visible, "board: B reopens after dismiss")
	await _press_key(KEY_ESCAPE)
	_check(not board.visible, "board: Esc closes it")
	Input.action_press("destiny_board")
	await physics_frame
	await physics_frame
	Input.action_release("destiny_board")
	_check(board.visible, "board: B reopens again for the button test")
	var btn: Button = board.get("_close_button")
	btn.pressed.emit()
	_check(not board.visible, "board: close button closes it")


func _test_hud_wiring() -> void:
	# Bug fixes 1, 2, 6 — all need a HUD present. The stub is a
	# sibling named "HUD" (the level's lookup) in group "hud" (the
	# player/mission lookup); it is freed before the cabinet flow.
	var stub := StubHUD.new()
	stub.name = "HUD"
	root.add_child(stub)
	stub.add_to_group("hud")
	# Fix 1: the level's deferred objective write must use the medbay
	# mission-1 text, not the old puzzle text.
	_level._update_objective_hud()
	_check(stub.objective_text == _mission.current_text(), "hud: objective at wake is the medbay mission-1 text", stub.objective_text)
	_check(stub.objective_text.contains("ساخت دارو"), "hud: objective at wake names making the medicine", stub.objective_text)
	_check(not stub.objective_text.contains("وصل کردن برق"), "hud: objective at wake is not the old puzzle text", stub.objective_text)
	# Fix 2: a clue note's signal has exactly one connection (the
	# mission's) and one E-read shows the message exactly once.
	var board: Node2D = _mission.get_node("Clue_board")
	var conns := board.get_signal_connection_list("interacted")
	_check(conns.size() == 1, "clues: note signal has exactly one connection", str(conns.size()))
	if conns.size() == 1:
		_check(conns[0]["callable"].get_object() == _mission, "clues: the one connection is the mission's")
	var calls_before := stub.message_calls
	board.interact()
	_check(stub.message_calls == calls_before + 1, "clues: one E-read shows the message exactly once", str(stub.message_calls - calls_before))
	# Fix 6: midway between the cabinet (15,11) and the shelf label
	# (15,15) — 38.4 px from each — the E prompt must win over S.
	_player.global_position = MedbayMission.cell_world(Vector2i(15, 13))
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	_check(stub.prompt_visible and stub.prompt_text == "E — خواندن برچسب قفسه", "prompt: E prompt wins near both a note and a station", stub.prompt_text)
	# Walking out of station range while standing at the note: after
	# exactly ONE physics frame the E prompt must still be showing
	# (the old code erased it for one frame via the stale
	# _s_prompt_visible flag).
	_player.global_position = _mission.get_node("Clue_label").global_position
	_player.velocity = Vector2.ZERO
	await physics_frame
	_check(stub.prompt_visible and stub.prompt_text == "E — خواندن برچسب قفسه", "prompt: E prompt survives leaving station range (no 1-frame flicker)", stub.prompt_text)
	stub.queue_free()
	await process_frame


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
	# Fix 3: Esc out and back in — the stale fail hint must be gone.
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "cabinet: Esc closes the panel after a failed mix")
	_check(not _audio.is_ambient_playing(), "ambient: hum pauses when the panel closes (Esc)")
	await _press_s_near(cabinet.global_position)
	_check(_panel().visible, "cabinet: S reopens the panel")
	_check(_audio.is_ambient_playing(), "ambient: hum resumes when the panel reopens")
	_check(str(_mission._rx_state["fail_hint"]) == "", "cabinet: reopening clears the stale fail hint")
	# Right mix: made, then Enter again takes it — blur clears, stage 1.
	# (Reopen reset _sel to 0, so re-select MIX first: 6x D, 0 -> 6.)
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
	# Fix 3: reopening the same valve clears the stale error.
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


## --- bug fix 5: mission with the flag on but no Player ---
## must stay dormant, not crash on the wake-up dereference.

func _test_no_player_crash() -> void:
	MedbayMission.new_game_enabled = true
	var bare := Node2D.new()
	root.add_child(bare)
	var m := MedbayMission.new()
	bare.add_child(m)
	await process_frame
	_check(not bool(m.get("_active")), "no-player: mission stays dormant without a Player")
	_check(m.stage == 0, "no-player: mission stays at stage 0 without a Player")
	bare.queue_free()
	await process_frame
