extends SceneTree
## Destiny board renders for the standalone laboratory room — the
## board open on entry (all objectives open) and after puzzle 1 is
## solved (first row ticked). Headless Godot renders nothing, run
## under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_destiny_board_lab.gd
## Written under ~/workspace/your_files/destiny-board-simple/work/renders/.

const OUT_DIR := "/home/hatch/workspace/your_files/destiny-board-simple/work/renders/"


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/levels/rooms/laboratory/play_laboratory.tscn")
	var play: Node2D = scene.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	var player: CharacterBody2D = play.player
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	# The board opens once on room entry: all three rows open.
	for i in 30:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_DIR + "lab-board-fresh.png")
	print("shot lab-board-fresh saved")
	# Puzzle 1 solved, then the board reopened: the first row ticks.
	var gs: Node = root.get_node("GameState")
	gs.reset_all()
	if play.mission != null and play.mission.has_method("_close_board"):
		play.mission._close_board()
	gs.solve(1)
	if play.mission != null and play.mission.has_method("_open_board"):
		play.mission._open_board()
	for i in 10:
		await process_frame
	var img2: Image = root.get_texture().get_image()
	img2.save_png(OUT_DIR + "lab-board-puzzle1-done.png")
	print("shot lab-board-puzzle1-done saved")
	quit()
