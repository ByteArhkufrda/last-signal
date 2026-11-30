extends SceneTree
## Diagnostic: screenshot the Orion map with the Lab block fitted in.
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_lab_block.gd
## The player is hidden (map photos, not gameplay).
## Lab block: origin (1080, 390), 53x28 grid, cell 14.4 world px,
## world rect (1080, 390)-(1843.2, 793.2), centre (1461.6, 591.6).
## Part centres below are the placed parts' bbox centres (world px),
## from pack_result.json: Z (1620, 678), B (1288.8, 541.2),
## O (1663.2, 505.2), E (1180.8, 714), D (1303.2, 642),
## G (1555.2, 555.6).

const OUT_DIR := "/home/hatch/workspace/your_files/lab-fit-main/work/renders/"

# name, camera centre (world px), effective zoom
const SHOTS := [
	["01-lab-ship-overall.png", Vector2(1920, 1080), 0.5],
	["02-lab-overall.png", Vector2(1461.6, 591.6), 2.0],
	["03-lab-xenobiology.png", Vector2(1620, 678), 6.0],
	["04-lab-robotics.png", Vector2(1288.8, 541.2), 6.0],
	["05-lab-ordnance.png", Vector2(1663.2, 505.2), 6.0],
	["06-lab-explab.png", Vector2(1180.8, 714), 6.0],
	["07-lab-rd-office.png", Vector2(1303.2, 642), 6.0],
	["08-lab-genetics.png", Vector2(1555.2, 555.6), 6.0],
	["09-lab-south-doors.png", Vector2(1407, 800), 2.5],
]


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	player.visible = false
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	# NOTE: the project stretches the 640x360 base viewport to the
	# window (stretch mode canvas_items), which multiplies the
	# camera zoom by window_width / 640. The SHOTS zooms below
	# are EFFECTIVE zooms; divide by the stretch scale here.
	var stretch_scale: float = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	print("stretch scale: " + str(stretch_scale))
	for shot in SHOTS:
		player.global_position = shot[1]
		camera.offset = Vector2.ZERO
		camera.zoom = Vector2.ONE * (float(shot[2]) / stretch_scale)
		camera.reset_smoothing()
		for i in 30:
			await process_frame
		print("shot %s: player %s camera_screen_center %s zoom %s current %s" % [shot[0], str(player.global_position), str(camera.get_screen_center_position()), str(camera.zoom), str(camera.is_current())])
		var path: String = OUT_DIR + shot[0]
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		print("saved " + path)
	print("lab block shots saved")
	quit()
