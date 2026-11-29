extends SceneTree
## Diagnostic: screenshot the Orion map with the Medbay clinic block.
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_clinic.gd
## v2 shots (10): 1 new overall + 7 Medbay parts + the 2 ship areas
## whose frames include changed clinic pixels (corridor, pilot
## cabin). Written under NEW names; the v1 photos 01-13 are kept.
## The player is hidden (map photos, not gameplay).

const OUT_DIR := "/home/hatch/workspace/your_files/medbay-orion-map/"

# name, camera centre (world px), zoom
# Centres are the v2 part bounds' centres (scale 0.60, origin
# (1052.4, 1248); grid cell 19.2 world px).
const SHOTS := [
	["15-medbay-overall-v2.png", Vector2(1920, 1080), 0.5],
	["14-medbay-04-surgery.png", Vector2(1158, 1574.4), 6.0],
	["16-medbay-01-lobby-v2.png", Vector2(1254, 1315.2), 6.0],
	["17-medbay-02-central-hall-v2.png", Vector2(1359.6, 1497.6), 2.6],
	["18-medbay-03-treatment-center-v2.png", Vector2(1580.4, 1689.6), 5.8],
	["19-medbay-04-chemistry-v2.png", Vector2(1657.2, 1526.4), 3.6],
	["20-medbay-05-pharmacy-v2.png", Vector2(1350, 1526.4), 6.0],
	["21-medbay-09-morgue-v2.png", Vector2(1475.2, 1517.4), 6.0],
	["22-ship-central-corridor-v2.png", Vector2(1890, 1020), 0.76],
	["23-ship-pilot-cabin-v2.png", Vector2(528, 1059), 1.58],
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
	print("medbay clinic shots saved")
	quit()
