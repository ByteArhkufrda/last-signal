extends SceneTree
## Diagnostic: screenshot the Orion map with the Medbay clinic block.
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_clinic.gd
## 13 shots: 1 overall + 6 Medbay parts + 6 other ship areas.
## The player is hidden (map photos, not gameplay).

const OUT_DIR := "/home/hatch/workspace/your_files/medbay-orion-map/"

# name, camera centre (world px), zoom
const SHOTS := [
	["01-overall-orion-map-medbay-clinic.png", Vector2(1920, 1080), 0.5],
	["02-medbay-01-lobby.png", Vector2(1253.5, 1315), 6.0],
	["03-medbay-02-central-hall.png", Vector2(1359, 1488), 2.6],
	["04-medbay-03-treatment-center.png", Vector2(1330.5, 1517), 5.8],
	["05-medbay-04-chemistry.png", Vector2(1138.5, 1565), 3.6],
	["06-medbay-05-pharmacy.png", Vector2(1119, 1334.5), 6.0],
	["07-medbay-09-morgue.png", Vector2(1570.5, 1324.5), 6.0],
	["08-ship-central-corridor.png", Vector2(1890, 1020), 0.76],
	["09-ship-research-lab.png", Vector2(1464, 597), 2.08],
	["10-ship-command-centre.png", Vector2(2490, 726), 1.79],
	["11-ship-engineering.png", Vector2(2487, 1527), 2.1],
	["12-ship-pilot-cabin.png", Vector2(528, 1059), 1.58],
	["13-ship-comms.png", Vector2(3330, 1056), 1.25],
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
