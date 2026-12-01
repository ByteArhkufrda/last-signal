extends SceneTree
## Diagnostic: screenshot the standalone medical_wing room, before/after
## the clinic props port. Headless Godot renders nothing, run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_props.gd
## The player is hidden (map photos, not gameplay). Suffix is read
## from the env var SHOT_SUFFIX ("after" by default, "before" for
## the pre-port room — render that with the props change stashed).
## Written under ~/workspace/your_files/medbay-props-port/work/renders/.

const OUT_DIR := "/home/hatch/workspace/your_files/medbay-props-port/work/renders/"

# name, camera centre (world px), effective zoom
# Centres reuse the v3 part bounds from shot_medbay_clinic.gd
# (same global world frame as level_01).
const SHOTS := [
	["01-overall", Vector2(1418, 1495), 2.0],
	["02-surgery", Vector2(1158, 1574.4), 6.0],
	["03-chemistry", Vector2(1657.2, 1526.4), 3.6],
	["04-lobby-cabinet", Vector2(1254, 1315.2), 6.0],
	["05-morgue", Vector2(1475.2, 1517.4), 6.0],
	["06-treatment", Vector2(1580.4, 1689.6), 5.8],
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
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for shot in SHOTS:
		player.global_position = shot[1]
		camera.offset = Vector2.ZERO
		camera.zoom = Vector2.ONE * (float(shot[2]) / stretch_scale)
		camera.reset_smoothing()
		for i in 30:
			await process_frame
		var path: String = OUT_DIR + "%s-%s.png" % [shot[0], suffix]
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		# Distinct-colour count: a furnished clinic has far more
		# colours than the flat atlas-crop shell.
		var colours := {}
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				colours[img.get_pixel(x, y).to_html(false)] = true
		print("shot %s: %d distinct colours (sampled), saved %s" % [shot[0], colours.size(), path])
	print("medbay props shots saved (" + suffix + ")")
	quit()
