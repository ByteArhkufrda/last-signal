extends SceneTree
## Diagnostic: screenshot the Orion map with the Medbay clinic block.
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_medbay_clinic.gd
## v3 shots (15): 1 new overall + 5 new rooms + re-renders of all
## 9 v2 photos whose frames now show a new room (every v2 frame
## overlaps at least one new room — checked against the v3 world
## bounds; see PROGRESS.md). Written under NEW names; the v1
## photos 01-13 and v2 photos 14-23 are kept untouched (v1 files
## are historical records of the superseded v1 arrangement; the
## live set is v2, now re-rendered as v3).
## The player is hidden (map photos, not gameplay).

const OUT_DIR := "/home/hatch/workspace/your_files/medbay-orion-map/"

# name, camera centre (world px), zoom
# Centres are the v3 part bounds' centres (scale 0.60, origin
# (1052.4, 1248); grid cell 19.2 world px). New rooms: O storage
# x1090.8-1225.2 y1401.6-1497.6, B rest x1398-1494 y1574.4-1708.8,
# A rear x1590-1724.4 y1344-1440, Y cryo x1110-1186.8 y1286.4-1401.6,
# Q psychology x1340.4-1417.2 y1574.4-1670.4.
const SHOTS := [
	["24-medbay-overall-v3.png", Vector2(1920, 1080), 0.5],
	["25-medbay-storage.png", Vector2(1158, 1449.6), 6.0],
	["26-medbay-rest.png", Vector2(1446, 1641.6), 6.0],
	["27-medbay-rear.png", Vector2(1657.2, 1392), 6.0],
	["28-medbay-cryo.png", Vector2(1148.4, 1344), 6.0],
	["29-medbay-psychology.png", Vector2(1378.8, 1622.4), 6.0],
	["30-medbay-04-surgery-v3.png", Vector2(1158, 1574.4), 6.0],
	["31-medbay-01-lobby-v3.png", Vector2(1254, 1315.2), 6.0],
	["32-medbay-02-central-hall-v3.png", Vector2(1359.6, 1497.6), 2.6],
	["33-medbay-03-treatment-center-v3.png", Vector2(1580.4, 1689.6), 5.8],
	["34-medbay-04-chemistry-v3.png", Vector2(1657.2, 1526.4), 3.6],
	["35-medbay-05-pharmacy-v3.png", Vector2(1350, 1526.4), 6.0],
	["36-medbay-09-morgue-v3.png", Vector2(1475.2, 1517.4), 6.0],
	["37-ship-central-corridor-v3.png", Vector2(1890, 1020), 0.76],
	["38-ship-pilot-cabin-v3.png", Vector2(528, 1059), 1.58],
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
