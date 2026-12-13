extends SceneTree
## Staged media for multi-direction movement + arm swing + held gun
## + aligned laser (2026-12-14): diagonal walk GIF frames, laser
## firing still, enemy telegraph still. Run like test_anim_multidir.

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var player: CharacterBody2D = get_first_node_in_group("player")
	var combat: Node2D = main.find_child("CombatSystem", true, false)
	var enemies := get_nodes_in_group("enemies")
	var robot: CharacterBody2D = enemies[0]
	for i in range(1, enemies.size()):
		enemies[i].queue_free()
	robot.max_health = 100000.0
	robot.health = 100000.0
	var guide: Node2D = get_first_node_in_group("guide_robot")
	if guide != null:
		guide.set_physics_process(false)
		guide.global_position = Vector2(300, 300)
	var hud: Node = get_first_node_in_group("hud")
	if hud != null and hud.has_method("toggle_minimap"):
		hud.toggle_minimap()
	var camera: Camera2D = player.get_node("Camera2D")

	# Diagonal walk toward lower-right, gun aimed at the robot,
	# firing on cadence: capture GIF frames.
	player.global_position = Vector2(1580, 960)
	robot.global_position = Vector2(1580 + 230, 960 + 120)
	robot.speed = 0.0
	camera.reset_smoothing()
	for i in 10:
		await physics_frame
	Input.action_press("move_right")
	Input.action_press("move_down")
	for f in 40:
		for i in 3:
			await physics_frame
			player.set_aim_point(robot.global_position + Vector2(0, -4))
		if f % 5 == 2:
			combat.fire_at(robot.global_position + Vector2(0, -4))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(
			"/tmp/anim_gif_%02d.png" % f)
	Input.action_release("move_right")
	Input.action_release("move_down")

	# Laser still: bolt mid-flight exactly on the muzzle->robot line.
	player.global_position = Vector2(1620, 1000)
	player.velocity = Vector2.ZERO
	robot.global_position = Vector2(1620 + 150, 1000 - 20)
	robot.set_physics_process(false)
	camera.reset_smoothing()
	for i in 16:
		await physics_frame
		player.set_aim_point(robot.global_position + Vector2(0, -4))
	combat.fire_at(robot.global_position + Vector2(0, -4))
	for i in 3:
		await physics_frame
	await _save_shot("/tmp/anim_laser_still.png")

	# Enemy telegraph still: robot in frame, cannon raised, dashed
	# telegraph line from its muzzle to the player.
	robot.speed = 0.0
	robot.set_physics_process(true)
	robot.global_position = player.global_position + Vector2(140, -30)
	for i in 12:
		await physics_frame
		player.set_aim_point(robot.global_position + Vector2(0, -4))
	robot._telegraph = 0.30
	robot._update_animation(0.0)
	for i in 2:
		await physics_frame
	await _save_shot("/tmp/anim_enemy_still.png")
	print("ANIM SHOTS DONE")
	quit(0)


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("shot saved: ", path)
