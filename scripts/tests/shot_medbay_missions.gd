extends SceneTree
## Renders for the NEW GAME missions 1-2 (medical wing).
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_missions.gd
## Shots (written to ~/workspace/your_files/medbay-missions/work/renders/):
##   00-wake-blur.png        — the player wakes dizzy (blur 0.7 + sway)
##   01-pharmacy-closeup.png — the first-person prescription panel
##   02-valve-closeup.png    — a first-person valve panel (cryo, 4.1 bar)
##   03-north-door-open.png  — the north door open after mission 2
## The S presses are real input (the controller's _physics_process
## opens the panel); the mix/valve activations call the panel
## directly (the key path is already covered by
## test_medbay_missions.gd).

const MedbayMission := preload("res://scripts/systems/medbay_mission.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")
const OUT_DIR := "/home/hatch/workspace/your_files/medbay-missions/work/renders/"

const GOOD_MIX: Array = [
	{"compound": "analgesic", "dose": 250},
	{"compound": "antiinflam", "dose": 150},
	{"compound": "neurostab", "dose": 50},
]

var _level: Node2D
var _mission: Node
var _player: CharacterBody2D


func _initialize() -> void:
	MedbayMission.new_game_enabled = true
	_level = LEVEL_SCENE.instantiate()
	root.add_child(_level)
	await process_frame
	await process_frame
	_mission = _level.get_node("MedbayMissions")
	_player = _level.get_node("Player")
	var camera: Camera2D = _player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	# The project stretches the 640x360 base viewport to the window
	# (stretch mode canvas_items), which multiplies the camera zoom
	# by window_width / 640 = 3. The zooms below are EFFECTIVE
	# zooms; divide by the stretch scale here.
	var stretch_scale: float = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	print("stretch scale: " + str(stretch_scale))
	camera.zoom = Vector2.ONE / stretch_scale  # effective zoom 1.0
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _shot_wake(camera)
	await _shot_pharmacy()
	await _shot_valve()
	await _shot_door(camera, stretch_scale)
	print("medbay mission shots saved")
	quit()


func _snap(name: String) -> void:
	for i in 30:
		await process_frame
	var img: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + name
	img.save_png(path)
	print("saved " + path)


func _press_s_near(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	for i in 3:
		await physics_frame
	Input.action_press("move_down")
	await physics_frame
	await physics_frame
	Input.action_release("move_down")
	for i in 3:
		await physics_frame


func _panel() -> Control:
	return _mission._panel


func _set_slots(mix: Array) -> void:
	var slots: Array = _mission._rx_state["slots"]
	for i in 3:
		slots[i]["compound"] = str(mix[i]["compound"])
		slots[i]["dose"] = int(mix[i]["dose"])


func _shot_wake(camera: Camera2D) -> void:
	# The player is already at the wake position (treatment centre);
	# the blur overlay is on (0.7) and the camera sways.
	camera.offset = Vector2.ZERO
	camera.reset_smoothing()
	print("wake: blur=", _mission.blur_level, " sway=", _player.get("sway_strength"))
	await _snap("00-wake-blur.png")


func _shot_pharmacy() -> void:
	# Read all three clues first, so the panel shows the recovered
	# doses instead of "؟؟؟" (the clue mechanic, as the player
	# would see it after exploring the pharmacy).
	for cid in ["board", "label", "log"]:
		_mission._on_note_interacted(_mission.get_node("Clue_" + cid))
	var cabinet: Node2D = _mission.get_node("MedicineCabinet")
	await _press_s_near(cabinet.global_position)
	print("pharmacy panel visible: ", _panel().visible, " mode: ", _panel().mode)
	await _snap("01-pharmacy-closeup.png")
	# Complete mission 1 through the open panel: mix, then take.
	_set_slots(GOOD_MIX)
	_panel()._activate(6)
	_panel()._activate(6)
	print("after medicine: stage=", _mission.stage, " blur=", _mission.blur_level)


func _shot_valve() -> void:
	# Open rear and storage first (records their pressures), then
	# cryo last — its panel lists all three gauges + the 4.1 bar
	# needle, the most informative valve shot.
	for vid in ["rear", "storage"]:
		var valve: Node2D = _mission.get_node("Valve_" + vid)
		await _press_s_near(valve.global_position)
		_panel().close()
		for i in 3:
			await physics_frame
	var cryo: Node2D = _mission.get_node("Valve_cryo")
	await _press_s_near(cryo.global_position)
	print("valve panel visible: ", _panel().visible, " mode: ", _panel().mode)
	await _snap("02-valve-closeup.png")
	_panel().close()
	for i in 3:
		await physics_frame
	# Complete mission 2 through the panels, in the right order.
	for vid in ["rear", "storage", "cryo"]:
		var valve2: Node2D = _mission.get_node("Valve_" + vid)
		await _press_s_near(valve2.global_position)
		_panel()._activate(0)
		for i in 3:
			await physics_frame
	print("after valves: stage=", _mission.stage, " opened=", _mission.valves_opened)


func _shot_door(camera: Camera2D, stretch_scale: float) -> void:
	# Stand just south of the north door — (1254, 1260) is inside
	# the door sensor (y 1128..1320), so it opens; (1254, 1350)
	# is outside the sensor and the door stays shut. Zoomed in
	# (effective 2.0) so the slid-apart leaves and the corridor
	# beyond the open doorway are clearly visible.
	_player.global_position = Vector2(1254, 1260)
	_player.velocity = Vector2.ZERO
	camera.zoom = Vector2.ONE * (2.0 / stretch_scale)
	camera.offset = Vector2.ZERO
	camera.reset_smoothing()
	for i in 10:
		await physics_frame
	var door6: Node = _level.get_node("AutoDoor6")
	print("door open: ", door6.get("is_open"), " locked: ", door6.get("locked"))
	await _snap("03-north-door-open.png")
