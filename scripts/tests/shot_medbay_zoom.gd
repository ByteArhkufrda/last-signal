extends SceneTree
## Zoom photos of the standalone medical_wing room at real gameplay zoom
## (effective 2.0), player visible, wake blur cleared — one shot per
## clinic part. Headless Godot renders nothing, run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_zoom.gd
## Written under ~/workspace/your_files/medbay-zoom/work/renders/.

const OUT_DIR := "/home/hatch/workspace/your_files/medbay-zoom/work/renders/"

# name, camera centre (world px), effective zoom, player offset from the
# centre (world px). The player must stand on open floor: the part
# centres themselves graze solid props (surgery/lobby tables), and the
# chemistry centre sits under the HUD, so those three get a nudge.
const SHOTS := [
	["zoom-surgery", Vector2(1158, 1574.4), 6.0, Vector2(-35, 43)],
	["zoom-chemistry", Vector2(1657.2, 1526.4), 3.6, Vector2(-80, 0)],
	["zoom-lobby-cabinet", Vector2(1254, 1315.2), 6.0, Vector2(-60, 27)],
	["zoom-morgue", Vector2(1475.2, 1517.4), 6.0, Vector2.ZERO],
	["zoom-treatment", Vector2(1580.4, 1689.6), 5.8, Vector2.ZERO],
	["zoom-pharmacy", Vector2(1350, 1526.4), 6.0, Vector2.ZERO],
]


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/levels/rooms/medical_wing/play_medical_wing.tscn")
	var play: Node2D = scene.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	var player: CharacterBody2D = play.player
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	# Clear the wake blur so the photos show the clinic as it looks
	# after the medicine (blur 0.0), not the dizzy wake state (0.7).
	if play.mission != null and play.mission.has_method("_set_blur"):
		play.mission._set_blur(0.0)
	# NOTE: the project stretches the 640x360 base viewport to the
	# window (stretch mode canvas_items), which multiplies the
	# camera zoom by window_width / 640. Divide by the stretch
	# scale here so EFFECTIVE_ZOOM is the zoom on screen.
	var stretch_scale: float = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	print("stretch scale: " + str(stretch_scale))
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for shot in SHOTS:
		player.global_position = shot[1] + shot[3]
		camera.offset = Vector2.ZERO
		camera.zoom = Vector2.ONE * (float(shot[2]) / stretch_scale)
		camera.reset_smoothing()
		for i in 30:
			await process_frame
		var path: String = OUT_DIR + "%s.png" % shot[0]
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		print("shot %s saved %s" % [shot[0], path])
	print("medbay zoom shots saved")
	quit()
