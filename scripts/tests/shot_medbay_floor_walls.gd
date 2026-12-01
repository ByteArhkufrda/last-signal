extends SceneTree
## Floor + walls port shots: overall + the same 6 gameplay-zoom shots as
## shot_medbay_zoom.gd (player visible, wake blur cleared), before/after
## the level_01 floor + wall sprite port into medical_wing. Headless
## Godot renders nothing, run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   SHOT_SUFFIX=before DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_floor_walls.gd
## Suffix is read from the env var SHOT_SUFFIX ("after" by default).
## Written under ~/workspace/your_files/medbay-floor-walls/work/renders/.

const OUT_DIR := "/home/hatch/workspace/your_files/medbay-floor-walls/work/renders/"

# name, camera centre (world px), effective zoom, player offset from the
# centre (world px). The 6 part shots reuse shot_medbay_zoom.gd exactly
# (same centres, zooms and player nudges); the overall shot reuses the
# v3 part bounds centre from shot_medbay_props.gd.
const SHOTS := [
	["01-overall", Vector2(1418, 1495), 2.0, Vector2.ZERO],
	["02-surgery", Vector2(1158, 1574.4), 6.0, Vector2(-35, 43)],
	["03-chemistry", Vector2(1657.2, 1526.4), 3.6, Vector2(-80, 0)],
	["04-lobby-cabinet", Vector2(1254, 1315.2), 6.0, Vector2(-60, 27)],
	["05-morgue", Vector2(1475.2, 1517.4), 6.0, Vector2.ZERO],
	["06-treatment", Vector2(1580.4, 1689.6), 5.8, Vector2.ZERO],
	["07-pharmacy", Vector2(1350, 1526.4), 6.0, Vector2.ZERO],
]


func _initialize() -> void:
	var suffix: String = OS.get_environment("SHOT_SUFFIX")
	if suffix == "":
		suffix = "after"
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
		var path: String = OUT_DIR + "%s-%s.png" % [shot[0], suffix]
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		var colours := {}
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				colours[img.get_pixel(x, y).to_html(false)] = true
		print("shot %s: %d distinct colours (sampled), saved %s" % [shot[0], colours.size(), path])
	print("medbay floor+walls shots saved (" + suffix + ")")
	quit()
