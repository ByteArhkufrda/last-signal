extends SceneTree
## Destiny Board renders for the standalone medical_wing room: the
## board open on entry (all rows undone) and with mission 1 driven
## done by direct assignment. Headless Godot renders nothing, run
## under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_destiny_board_medbay.gd
## Written under ~/workspace/your_files/destiny-board/work/renders/.

const OUT_DIR := "/home/hatch/workspace/your_files/destiny-board/work/renders/"


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/levels/rooms/medical_wing/play_medical_wing.tscn")
	var play: Node2D = scene.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	var mission: Node = play.mission
	var player: CharacterBody2D = play.player
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	# Clear the wake blur so the board reads cleanly (blur 0.0),
	# not the dizzy wake state (0.7).
	if mission != null and mission.has_method("_set_blur"):
		mission._set_blur(0.0)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	# Shot 1: the board as it opens on room entry — all rows ○.
	for i in 30:
		await process_frame
	var img1: Image = root.get_texture().get_image()
	img1.save_png(OUT_DIR + "medbay-board-fresh.png")
	print("shot medbay-board-fresh saved")
	# Shot 2: mission 1 driven done by direct assignment (all clues,
	# medicine made + taken, stage 1), then the board reopened.
	mission.clues_found["board"] = true
	mission.clues_found["label"] = true
	mission.clues_found["log"] = true
	mission._rx_state["made"] = true
	mission._rx_state["taken"] = true
	mission.stage = 1
	mission._open_board()
	for i in 30:
		await process_frame
	var img2: Image = root.get_texture().get_image()
	img2.save_png(OUT_DIR + "medbay-board-mission1-done.png")
	print("shot medbay-board-mission1-done saved")
	print("destiny board shots saved")
	quit()
