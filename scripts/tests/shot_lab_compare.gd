extends SceneTree
## Diagnostic: same lab framing in main level vs standalone room.
##   DISPLAY=:99 godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/shot_lab_compare.gd

func _initialize() -> void:
	await _shot("res://scenes/main.tscn", "/tmp/lab_main_fit.png")
	await _shot("res://scenes/levels/rooms/laboratory/play_laboratory.tscn",
		"/tmp/lab_standalone_fit.png")
	print("LAB COMPARE SHOTS DONE")
	quit()


func _shot(scene_path: String, out: String) -> void:
	var play: Node = load(scene_path).instantiate()
	root.add_child(play)
	for i in 40:
		await process_frame
	var mission: Node = play.get_node_or_null("LabPuzzles")
	if mission == null:
		mission = play.get_node_or_null("Mission")
	if mission != null and mission.has_method("_close_board"):
		mission._close_board()
	var hud: Node = play.get_node_or_null("HUD")
	if hud != null:
		hud.visible = false
	var player: Node2D = get_first_node_in_group("player")
	player.global_position = Vector2(1461.6, 591.6)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = -100000
	camera.limit_top = -100000
	camera.limit_right = 100000
	camera.limit_bottom = 100000
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(0.78, 0.78)
	camera.reset_smoothing()
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("saved " + out)
	play.queue_free()
	for i in 10:
		await process_frame
