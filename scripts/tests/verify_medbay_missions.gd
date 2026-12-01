extends SceneTree
## LIVE verification of the NEW GAME medbay missions 1-2 (headless + Xvfb).
## Run:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/verify_medbay_missions.gd
## Renders go to ~/workspace/your_files/medbay-debug/work/renders/
## (NOT medbay-missions/ — those are the earlier delivery, untouched).
##
## Drives the real flow: real S presses (Input.action_press
## "move_down"), real E presses ("interact"), real panel keys
## (InputEventKey via parse_input_event), real walking
## (Input.action_press "move_up"). Direct calls are used ONLY to
## set the 3 mix slots (the keyboard dial path is itself checked
## with W/S) and to read the mission's own prompt flag.
## Exit 0 = all checks pass.

const MedbayMission := preload("res://scripts/systems/medbay_mission.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const OUT_DIR := "/home/hatch/workspace/your_files/medbay-debug/work/renders/"

const GOOD_MIX: Array = [
	{"compound": "analgesic", "dose": 250},
	{"compound": "antiinflam", "dose": 150},
	{"compound": "neurostab", "dose": 50},
]
const WRONG_MIX: Array = [
	{"compound": "antiinflam", "dose": 150},
	{"compound": "analgesic", "dose": 250},
	{"compound": "neurostab", "dose": 50},
]
const DOOR_POS := Vector2(1254, 1300)

var _passed := 0
var _failed := 0
var _level: Node2D
var _mission: Node
var _player: CharacterBody2D
var _camera: Camera2D
var _stretch := 1.0


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


func _initialize() -> void:
	MedbayMission.new_game_enabled = true
	# Main scene (Level01 + real HUD + audio), not the bare level:
	# the S prompt is only maintained when a HUD exists, so prompt
	# checks must run with one present.
	var main: Node = MAIN_SCENE.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_level = main.get_node("Level01")
	_mission = _level.get_node("MedbayMissions")
	_player = _level.get_node("Player")
	_camera = _player.get_node("Camera2D")
	_camera.position_smoothing_enabled = false
	_camera.make_current()
	_stretch = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	print("stretch scale: " + str(_stretch))
	_camera.zoom = Vector2.ONE / _stretch  # effective zoom 1.0
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	await _check_wake()
	await _check_door_locked_stage0()
	await _check_s_elsewhere_stage0()
	await _check_clues_via_e()
	await _check_prompt_conflict()
	await _check_pharmacy_flow()
	await _check_s_elsewhere_stage1()
	await _check_valve_flow()
	await _check_door_open_stage2()
	await _check_s_elsewhere_corridor()

	print("verify_medbay_missions: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _snap(p_name: String) -> void:
	for i in 30:
		await process_frame
	var img: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + p_name
	img.save_png(path)
	print("saved " + path)


func _teleport(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	_camera.offset = Vector2.ZERO
	_camera.reset_smoothing()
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
	await _teleport(pos)
	Input.action_press("move_down")
	await physics_frame
	await physics_frame
	Input.action_release("move_down")
	for i in 3:
		await physics_frame


func _press_e_near(pos: Vector2) -> void:
	await _teleport(pos)
	Input.action_press("interact")
	await physics_frame
	await physics_frame
	Input.action_release("interact")
	for i in 3:
		await physics_frame


func _hold_action(action: StringName, frames: int) -> void:
	Input.action_press(action)
	for i in frames:
		await physics_frame
	Input.action_release(action)
	for i in 3:
		await physics_frame


func _panel() -> Control:
	return _mission._panel


func _set_slots(mix: Array) -> void:
	var slots: Array = _mission._rx_state["slots"]
	for i in 3:
		slots[i]["compound"] = str(mix[i]["compound"])
		slots[i]["dose"] = int(mix[i]["dose"])


func _hud() -> CanvasLayer:
	return get_first_node_in_group("hud")


## "" when the HUD prompt is hidden, else its current text.
func _prompt_text() -> String:
	var hud: CanvasLayer = _hud()
	if hud == null:
		return "<no HUD>"
	var label: Label = hud.get("prompt_label")
	if label == null or not label.visible:
		return ""
	return str(label.text)


## True when the HUD is currently showing an S (mission) prompt.
func _s_prompt_shown() -> bool:
	return _prompt_text().begins_with("S")


func _check_wake() -> void:
	_check(_mission.stage == 0, "wake: stage 0")
	_check(is_equal_approx(_mission.blur_level, 0.7), "wake: blur 0.7", str(_mission.blur_level))
	_check(is_equal_approx(_player.get("sway_strength"), 4.2), "wake: sway 4.2", str(_player.get("sway_strength")))
	var wake: Vector2 = MedbayMission.cell_world(Vector2i(27, 22))
	_check(_player.global_position.distance_to(wake) < 2.0, "wake: player in treatment centre", str(_player.global_position))
	_check(_mission.current_text().contains("ساخت دارو"), "wake: objective is mission 1", _mission.current_text())
	# Fix 1: the HUD objective at wake must be the medbay mission-1
	# text — the level's deferred write used to clobber it with the
	# old puzzle objective until the medicine was taken.
	var objective_label: Label = _hud().get("objective_label")
	_check(objective_label != null and str(objective_label.text) == _mission.current_text(), "wake: HUD objective is the medbay mission-1 text", "" if objective_label == null else str(objective_label.text))
	_check(objective_label != null and not str(objective_label.text).contains("وصل کردن برق"), "wake: HUD objective is not the old puzzle text", "" if objective_label == null else str(objective_label.text))
	_check(_mission.get_node_or_null("BlurOverlay") != null, "wake: blur overlay exists")
	_check(_hud() != null, "wake: real HUD present (Main scene)")
	# The destiny board auto-opens at wake and freezes the player:
	# dismiss it now — the wake snapshot must show the blur, and
	# every check below drives the player directly.
	for i in 2:
		await physics_frame
	_mission._close_board()
	await _snap("01-wake-blur.png")


func _check_door_locked_stage0() -> void:
	var door6: Node = _level.get_node("AutoDoor6")
	var door8: Node = _level.get_node("AutoDoor8")
	_check(bool(door6.get("locked")) and bool(door8.get("locked")), "doors: both locked at stage 0")
	_camera.zoom = Vector2.ONE * (2.0 / _stretch)  # effective 2.0 for the door shot
	await _teleport(DOOR_POS)
	_check(not bool(door6.get("is_open")), "door: locked north door does not open in sensor range")
	await _hold_action("move_up", 40)
	_check(_player.global_position.y > 1240.0, "door: locked door blocks walking through", "y=" + str(_player.global_position.y))
	await _snap("00-door-locked-stage0.png")
	_camera.zoom = Vector2.ONE / _stretch


func _check_s_elsewhere_stage0() -> void:
	# Still at the door lobby (stage 0), far from any station: S must
	# NOT open a panel — it must move the player down instead.
	var station: Dictionary = _mission._nearest_station()
	_check(station.is_empty(), "S: no station near the door lobby at stage 0")
	_check(not bool(_mission._s_prompt_visible), "S: no S prompt flag near the door lobby")
	_check(not _s_prompt_shown(), "S: HUD shows no S prompt near the door lobby", "prompt='" + _prompt_text() + "'")
	var y0: float = _player.global_position.y
	await _hold_action("move_down", 10)
	_check(not _panel().visible, "S: S elsewhere does not open a panel (stage 0)")
	_check(_player.global_position.y > y0 + 2.0, "S: S elsewhere moves the player down", "dy=" + str(_player.global_position.y - y0))


func _check_clues_via_e() -> void:
	# Real E path: stand on each note, press E, the clue is recorded.
	for cid in ["board", "label", "log"]:
		var note: Node2D = _mission.get_node("Clue_" + cid)
		await _press_e_near(note.global_position)
		_check(bool(_mission.clues_found[cid]), "clue: E reads the " + cid + " note")
		_check(bool(_mission._rx_state["clues"][cid]), "clue: " + cid + " feeds the prescription panel")
	_check(str(_mission.get_node("Clue_board").get("message")).contains("250"), "clue: board text carries 250")
	_check(str(_mission.get_node("Clue_label").get("message")).contains("150"), "clue: shelf label text carries 150")
	_check(str(_mission.get_node("Clue_log").get("message")).contains("50"), "clue: doctor's log text carries 50")


func _check_prompt_conflict() -> void:
	# Fix 6: midway between the cabinet (15,11) and the shelf label
	# (15,15) — 38.4 px from each — the E prompt must win over S.
	var cabinet: Node2D = _mission.get_node("MedicineCabinet")
	await _teleport(MedbayMission.cell_world(Vector2i(15, 13)))
	_check(_prompt_text() == "E — خواندن برچسب قفسه", "prompt: E prompt wins near both a note and a station", "prompt='" + _prompt_text() + "'")
	# Walking out of station range while standing at the note: after
	# exactly ONE physics frame the E prompt must still be showing
	# (the old code erased it for one frame via the stale flag) — so
	# move directly, with no multi-frame teleport in between.
	var label: Node2D = _mission.get_node("Clue_label")
	_player.global_position = label.global_position
	_player.velocity = Vector2.ZERO
	await physics_frame
	_check(_prompt_text() == "E — خواندن برچسب قفسه", "prompt: E prompt survives leaving station range (no 1-frame flicker)", "prompt='" + _prompt_text() + "'")


func _check_pharmacy_flow() -> void:
	var cabinet: Node2D = _mission.get_node("MedicineCabinet")
	await _teleport(cabinet.global_position)
	_check(not _mission._nearest_station().is_empty(), "cabinet: station found near cabinet")
	_check(str(_mission._nearest_station().get("label", "")).begins_with("S"), "cabinet: prompt label is an S prompt", str(_mission._nearest_station().get("label", "")))
	_check(bool(_mission._s_prompt_visible), "cabinet: S prompt flag visible near cabinet")
	_check(_s_prompt_shown(), "cabinet: HUD shows the S prompt near cabinet", "prompt='" + _prompt_text() + "'")
	_check(_prompt_text() == "S — باز کردن کابینت دارو", "cabinet: HUD prompt text is the cabinet label", "prompt='" + _prompt_text() + "'")
	await _press_s_near(cabinet.global_position)
	_check(_panel().visible, "cabinet: S opens the first-person panel")
	_check(str(_panel().mode) == "prescription", "cabinet: panel is in prescription mode")
	_check(not bool(_mission._s_prompt_visible), "cabinet: S prompt hidden while panel open")
	await _snap("02-pharmacy-panel.png")
	# Keyboard dial path: D selects the dose control, W raises by 50.
	await _press_key(KEY_D)
	await _press_key(KEY_W)
	_check(int(_mission._rx_state["slots"][0]["dose"]) == 50, "cabinet: W raises the dose dial by 50")
	await _press_key(KEY_S)
	_check(int(_mission._rx_state["slots"][0]["dose"]) == 0, "cabinet: S lowers the dose dial by 50 in the panel")
	# Wrong mix first (keyboard Enter on MIX): blur worsens, panel stays.
	for i in 5:
		await _press_key(KEY_D)  # _sel 1 -> 6 (MIX)
	_set_slots(WRONG_MIX)
	await _press_key(KEY_ENTER)
	_check(is_equal_approx(_mission.blur_level, 0.85), "cabinet: failed mix worsens blur 0.7 -> 0.85", str(_mission.blur_level))
	_check(_panel().visible, "cabinet: panel stays open after a failed mix")
	_check(not bool(_mission._rx_state["made"]), "cabinet: wrong mix does not make the medicine")
	_check(str(_mission._rx_state["fail_hint"]) != "", "cabinet: failed mix shows a hint", str(_mission._rx_state["fail_hint"]))
	await _snap("03-pharmacy-fail-hint.png")
	# Fix 3: Esc out and back in — the stale fail hint must be gone.
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "cabinet: Esc closes the panel after a failed mix")
	await _press_s_near(cabinet.global_position)
	_check(_panel().visible, "cabinet: S reopens the panel")
	_check(str(_mission._rx_state["fail_hint"]) == "", "cabinet: reopening clears the stale fail hint")
	# Right mix: Enter makes it, Enter again takes it.
	# (Reopen reset _sel to 0, so re-select MIX first: 6x D, 0 -> 6.)
	for i in 6:
		await _press_key(KEY_D)
	_set_slots(GOOD_MIX)
	await _press_key(KEY_ENTER)
	_check(bool(_mission._rx_state["made"]), "cabinet: correct mix makes the medicine")
	_check(_panel().visible, "cabinet: panel stays open to take the medicine")
	await _press_key(KEY_ENTER)
	_check(not _panel().visible, "cabinet: panel closes after taking the medicine")
	_check(is_equal_approx(_mission.blur_level, 0.0), "cabinet: taking the medicine clears the blur")
	_check(_mission.stage == 1, "cabinet: mission 1 completes -> stage 1")
	_check(is_equal_approx(_player.get("sway_strength"), 0.0), "cabinet: camera sway stops after the medicine")
	_check(_mission.current_text().contains("شیرهای فشار"), "cabinet: objective advances to mission 2")
	var door6: Node = _level.get_node("AutoDoor6")
	_check(bool(door6.get("locked")), "cabinet: doors stay locked after mission 1")


func _check_s_elsewhere_stage1() -> void:
	# At stage 1 the cabinet is no longer a station: S near it must
	# not open anything.
	var cabinet: Node2D = _mission.get_node("MedicineCabinet")
	await _teleport(cabinet.global_position)
	_check(_mission._nearest_station().is_empty(), "S: cabinet is not a station at stage 1")
	_check(not bool(_mission._s_prompt_visible), "S: no S prompt flag near cabinet at stage 1")
	_check(not _s_prompt_shown(), "S: HUD shows no S prompt near cabinet at stage 1", "prompt='" + _prompt_text() + "'")
	var y0: float = _player.global_position.y
	await _hold_action("move_down", 10)
	_check(not _panel().visible, "S: S near cabinet at stage 1 does not open a panel")
	_check(_player.global_position.y > y0 + 2.0, "S: S near cabinet at stage 1 moves the player down", "dy=" + str(_player.global_position.y - y0))


func _open_valve_panel(vid: String) -> void:
	var valve: Node2D = _mission.get_node("Valve_" + vid)
	await _teleport(valve.global_position)
	_check(_s_prompt_shown(), "valve: HUD shows the S prompt near the valve", vid + " prompt='" + _prompt_text() + "'")
	await _press_s_near(valve.global_position)
	_check(_panel().visible, "valve: S opens the panel", vid)
	_check(str(_panel().mode) == "valve", "valve: panel is in valve mode", vid)
	_check(bool(_mission.read_pressures[vid]), "valve: opening the panel records its pressure", vid)


func _check_valve_flow() -> void:
	# Wrong order first: storage before rear fails, valve stays shut.
	await _open_valve_panel("storage")
	await _snap("04-valve-panel.png")
	await _press_key(KEY_ENTER)
	_check(not ("storage" in _mission.valves_opened), "valve: wrong order does not open storage")
	_check(_panel().visible, "valve: panel stays open after a wrong-order attempt")
	_check(str(_mission._valve_states["storage"]["error"]) != "", "valve: wrong order shows the pressure-spike error")
	await _snap("05-valve-wrong-order.png")
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "valve: Esc closes the panel")
	_check(_mission.stage == 1, "valve: stage still 1 after wrong order")
	# Fix 3: reopening the same valve clears the stale error.
	await _open_valve_panel("storage")
	_check(str(_mission._valve_states["storage"]["error"]) == "", "valve: reopening clears the stale error")
	await _press_key(KEY_ESCAPE)
	_check(not _panel().visible, "valve: Esc closes the reopened panel")
	# Correct order: rear -> storage -> cryo.
	await _open_valve_panel("rear")
	await _press_key(KEY_ENTER)
	_check(_mission.valves_opened == ["rear"], "valve: rear opens first", str(_mission.valves_opened))
	_check(bool(_level.get_node("AutoDoor6").get("locked")), "valve: doors stay locked after 1 of 3 valves")
	await _open_valve_panel("storage")
	await _press_key(KEY_ENTER)
	_check(_mission.valves_opened == ["rear", "storage"], "valve: storage opens second", str(_mission.valves_opened))
	await _open_valve_panel("cryo")
	await _snap("06-valve-cryo-panel.png")
	await _press_key(KEY_ENTER)
	_check(_mission.stage == 2, "valve: mission 2 completes -> stage 2")
	_check(not bool(_level.get_node("AutoDoor6").get("locked")) and not bool(_level.get_node("AutoDoor8").get("locked")), "valve: both medbay doors unlock after mission 2")
	_check(_mission.current_text().contains("راهرو"), "valve: objective advances to leaving")


func _check_door_open_stage2() -> void:
	var door6: Node = _level.get_node("AutoDoor6")
	_camera.zoom = Vector2.ONE * (2.0 / _stretch)
	await _teleport(Vector2(1254, 1260))
	for i in 10:
		await physics_frame
	_check(bool(door6.get("is_open")), "door: unlocked north door opens for the player in sensor range")
	await _snap("07-north-door-open.png")
	# Walk through for real: from just south of the door, up into the corridor.
	await _teleport(DOOR_POS)
	for i in 5:
		await physics_frame
	_check(bool(door6.get("is_open")), "door: door opens again for the walkthrough")
	await _hold_action("move_up", 90)
	_check(_player.global_position.y < 1195.0, "door: player walks through the open north door", "y=" + str(_player.global_position.y))
	_camera.zoom = Vector2.ONE / _stretch
	await _snap("08-through-door.png")


func _check_s_elsewhere_corridor() -> void:
	# In the corridor (stage 2), far from any station: S moves down, no panel.
	_check(_mission._nearest_station().is_empty(), "S: no station near the corridor at stage 2")
	_check(not bool(_mission._s_prompt_visible), "S: no S prompt flag in the corridor")
	_check(not _s_prompt_shown(), "S: HUD shows no S prompt in the corridor", "prompt='" + _prompt_text() + "'")
	var y0: float = _player.global_position.y
	await _hold_action("move_down", 10)
	_check(not _panel().visible, "S: S in the corridor does not open a panel")
	_check(_player.global_position.y > y0 + 2.0, "S: S in the corridor moves the player down", "dy=" + str(_player.global_position.y - y0))
