extends SceneTree
## Diagnostic: single lab shot with explicit render sync.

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
	player.global_position = Vector2(1464, 597)
	camera.offset = Vector2.ZERO
	camera.zoom = Vector2(2.08, 2.08)
	camera.reset_smoothing()
	for i in 10:
		await process_frame
		await RenderingServer.frame_post_draw
	print("lab: centre " + str(camera.get_screen_center_position()) + " zoom " + str(camera.zoom))
	var img1: Image = root.get_texture().get_image()
	img1.save_png("/tmp/lab_test_a.png")
	print("saved /tmp/lab_test_a.png")
	for i in 60:
		await process_frame
		await RenderingServer.frame_post_draw
	var img2: Image = root.get_texture().get_image()
	img2.save_png("/tmp/lab_test_b.png")
	print("saved /tmp/lab_test_b.png")
	quit()
