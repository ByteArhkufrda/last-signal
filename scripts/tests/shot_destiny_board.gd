extends SceneTree
## Destiny Board renders on the connected level_01: the medbay board
## at wake (fresh + mission 1 driven done) and the lab board on
## entry (fresh + puzzle 1 solved). Headless Godot renders nothing,
## run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_destiny_board.gd
## Written under ~/workspace/your_files/destiny-board/work/renders/.

const MedbayMission := preload("res://scripts/systems/medbay_mission.gd")
const LabMission := preload("res://scripts/systems/lab_puzzles_mission.gd")
const LabPuzzles := preload("res://scripts/systems/lab_puzzles.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/level_01.tscn")
const OUT_DIR := "/home/hatch/workspace/your_files/destiny-board/work/renders/"


func _initialize() -> void:
	MedbayMission.new_game_enabled = true
	var level: Node2D = LEVEL_SCENE.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	var stretch_scale: float = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	# Effective zoom 2.0 on screen (the board itself is screen-space;
	# the zoom only frames the dimmed world behind it).
	camera.zoom = Vector2.ONE * (2.0 / stretch_scale)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var medbay: Node = level.get_node("MedbayMissions")
	var lab: Node = level.get_node("LabPuzzles")
	# The wake blur (0.7) would haze the backdrop: clear it for the
	# photos, as the zoom shots do.
	medbay._set_blur(0.0)
	for i in 30:
		await process_frame
	# 1. Medbay board fresh: auto-opened at wake, all objectives undone.
	_shot("level01-medbay-board-fresh.png")
	# 2. Medbay board after mission 1: state driven by direct
	# assignment, board refreshed live while open.
	medbay.clues_found["board"] = true
	medbay.clues_found["label"] = true
	medbay.clues_found["log"] = true
	medbay._rx_state["made"] = true
	medbay._rx_state["taken"] = true
	medbay.stage = 1
	medbay._refresh_board()
	for i in 10:
		await process_frame
	_shot("level01-medbay-board-mission1-done.png")
	# 3. Lab board fresh: dismiss the medbay board (as a player
	# would), walk into the lab — entry opens the lab board.
	medbay._close_board()
	player.global_position = LabMission.cell_world(LabPuzzles.OPTICS_CELL) + Vector2(48, 0)
	player.velocity = Vector2.ZERO
	camera.reset_smoothing()
	for i in 30:
		await process_frame
	_shot("level01-lab-board-fresh.png")
	# 4. Lab board after puzzle 1: solve(1) fires puzzle_solved and
	# the open board refreshes live.
	var gs: Node = root.get_node("GameState")
	gs.solve(1)
	for i in 10:
		await process_frame
	_shot("level01-lab-board-puzzle1-done.png")
	MedbayMission.new_game_enabled = false
	gs.reset_all()
	print("destiny board level_01 shots saved")
	quit()


func _shot(file_name: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_DIR + file_name)
	print("shot saved " + OUT_DIR + file_name)
