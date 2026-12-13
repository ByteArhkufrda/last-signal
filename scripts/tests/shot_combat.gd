extends SceneTree
## Staged combat screenshots: laser firing, robot dodging, death
## disassembly. Run like test_combat.gd under Xvfb.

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
	robot.speed = 0.0  # hold position for the staged shots
	player.global_position = Vector2(1560, 1050)
	robot.global_position = Vector2(1560 + 80, 1010)
	var hud: Node = get_first_node_in_group("hud")
	if hud != null and hud.has_method("toggle_minimap"):
		hud.toggle_minimap()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	for i in 30:
		await physics_frame
	# Train the brain a little so adaptation shows on the HUD.
	for shot in 14:
		player.global_position = Vector2(1560, 1050)
		combat.fire_at(robot.global_position + Vector2(0, -4))
		for i in 30:
			await physics_frame
	# Firing shot: bolt mid-flight toward the robot.
	player.global_position = Vector2(1560, 1050)
	robot.global_position = Vector2(1560 + 82, 1006)
	camera.reset_smoothing()
	for i in 12:
		await physics_frame
	robot.global_position = Vector2(1560 + 82, 1006)
	robot.velocity = Vector2.ZERO
	combat.fire_at(robot.global_position + Vector2(0, -4))
	for i in 4:
		await physics_frame
	await _save_shot("/tmp/combat_shot_firing.png")
	# Dodge shot: adapted robot mid-sidestep.
	for i in 20:
		await physics_frame
	robot.global_position = Vector2(1560 + 82, 1006)
	robot.velocity = Vector2.ZERO
	for i in 6:
		await physics_frame
	combat.fire_at(robot.global_position + Vector2(0, -4))
	for i in 8:
		await physics_frame
	await _save_shot("/tmp/combat_shot_dodge.png")
	# Death disassembly: parts flying apart.
	robot.health = 20.0
	robot.global_position = player.global_position + Vector2(80, -20)
	for i in 14:
		await physics_frame
	var guard := 0
	while is_instance_valid(robot) and guard < 30:
		combat.fire_at(robot.global_position + Vector2(0, -4))
		for i in 16:
			await physics_frame
		guard += 1
	for i in 9:
		await physics_frame
	await _save_shot("/tmp/combat_shot_debris.png")
	print("COMBAT SHOTS DONE kills=", combat.kills)
	quit(0)


func _save_shot(path: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
