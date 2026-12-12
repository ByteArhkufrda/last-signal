extends SceneTree
## Diagnostic: screenshot the STANDALONE laboratory room
## (play_laboratory.tscn) the way the player sees it.
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1280x720x24 &
##   DISPLAY=:99 SHOT_OUT_DIR=/tmp/lab-standalone SHOT_TAG=before \
##     godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/shot_lab_standalone.gd
## Also prints the LabBlock child counts (floor / walls / props) and
## whether the room spawn or puzzle stand points sit inside a
## LabWalls collision rect (the medbay port had to nudge its spawn
## 1 px for exactly this reason).
## Lab block: origin (1080, 390), 53x28 grid, cell 14.4 world px,
## world rect (1080, 390)-(1843.2, 793.2), centre (1461.6, 591.6).

const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/play_laboratory.tscn")

const SHOTS := [
	["lab-standalone-%s-wide.png", Vector2(1461.6, 591.6), 1.0],
	["lab-standalone-%s-close.png", Vector2(1180.8, 714), 2.0],
]

## Puzzle stand points from test_rooms_lab.gd (world px).
const STANDS := {
	"spawn": Vector2(1464, 672),
	"optics": Vector2(1170, 600),
	"chip_V": Vector2(1635, 510), "chip_G": Vector2(1635, 555),
	"chip_R": Vector2(1635, 600), "chip_X": Vector2(1635, 645),
	"tracker": Vector2(1725, 600),
	"vault": Vector2(1770, 495),
}


func _out_dir() -> String:
	var d: String = OS.get_environment("SHOT_OUT_DIR")
	if d == "":
		d = "/tmp/lab-standalone/"
	if not d.ends_with("/"):
		d += "/"
	return d


func _tag() -> String:
	var t: String = OS.get_environment("SHOT_TAG")
	return t if t != "" else "shot"


func _initialize() -> void:
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	for i in 30:
		await process_frame
	var room: Node2D = play.get_node_or_null("Laboratory")
	if room == null:
		print("shot_lab_standalone: FAIL room node missing")
		quit(1)
		return
	# The Destiny Board opens once on room entry and covers the
	# viewport: dismiss it first (same trick as shot_lab_gameplay.gd
	# and test_orion_rooms.gd), or every shot is just the board.
	var mission: Node = play.get_node_or_null("Mission")
	if mission != null and mission.has_method("_close_board"):
		mission._close_board()
	for i in 10:
		await process_frame
	var block: Node = room.get_node_or_null("LabBlock")
	if block == null:
		print("LabBlock: MISSING (standalone lab has no lab block yet)")
	else:
		var floor_n: Node = block.get_node_or_null("LabFloor")
		var walls_n: Node = block.get_node_or_null("LabWalls")
		var props_n: Node = block.get_node_or_null("LabProps")
		var solid := 0
		var decor := 0
		if props_n != null:
			decor = props_n.get_child_count()
		if block != null:
			for c in block.get_children():
				if c is StaticBody2D and c.name.begins_with("Prop_"):
					solid += 1
		print("LabBlock children: floor=%s walls=%s decor=%s solid=%s block_children=%d" % [
			str(floor_n.get_child_count()) if floor_n != null else "MISSING",
			str(walls_n.get_child_count()) if walls_n != null else "MISSING",
			str(decor), str(solid), block.get_child_count()])
		if walls_n != null:
			for key in STANDS:
				var p: Vector2 = STANDS[key]
				var inside := false
				for shape_node in walls_n.get_children():
					if shape_node is CollisionShape2D:
						var rect_shape: RectangleShape2D = shape_node.shape as RectangleShape2D
						if rect_shape != null:
							var r := Rect2(shape_node.position - rect_shape.size / 2.0, rect_shape.size)
							if r.has_point(p):
								inside = true
				print("stand check %s %s inside LabWalls rect: %s" % [key, str(p), str(inside)])
	var player: CharacterBody2D = play.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	var stretch_scale: float = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	print("stretch scale: " + str(stretch_scale))
	var out_dir: String = _out_dir()
	var tag: String = _tag()
	for shot in SHOTS:
		player.global_position = shot[1]
		camera.offset = Vector2.ZERO
		camera.zoom = Vector2.ONE * (float(shot[2]) / stretch_scale)
		camera.reset_smoothing()
		for i in 30:
			await process_frame
		print("shot %s: player %s camera_screen_center %s zoom %s current %s" % [shot[0] % tag, str(player.global_position), str(camera.get_screen_center_position()), str(camera.zoom), str(camera.is_current())])
		var path: String = out_dir + (shot[0] % tag)
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		print("saved " + path)
	print("standalone lab shots saved")
	quit()
