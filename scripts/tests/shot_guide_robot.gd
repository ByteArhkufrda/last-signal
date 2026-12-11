extends SceneTree
## Diagnostic + smoke test: guide robot NPC and its dialogue box.
## Run under Xvfb (headless Godot renders nothing):
##   Xvfb :99 -screen 0 1280x720x24 &
##   DISPLAY=:99 godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/shot_guide_robot.gd
## Saves /tmp/guide_robot_spawn.png and /tmp/guide_robot_dialogue.png,
## prints GUIDE ROBOT TEST PASS on success.

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame

	var robot: Node2D = get_first_node_in_group("guide_robot")
	var player: CharacterBody2D = get_first_node_in_group("player")
	assert(robot != null, "guide robot missing")
	assert(player != null, "player missing")
	print("robot at ", robot.global_position, " player at ", player.global_position)
	await _save_shot("/tmp/guide_robot_spawn.png")

	# Walk-up range: teleport next to the robot, let interaction update.
	player.global_position = robot.global_position + Vector2(-30, 6)
	for i in 10:
		await physics_frame
	print("current_interactable=", player.current_interactable())
	assert(player.current_interactable() == robot, "robot not the interact target")

	robot.interact()
	assert(robot.is_dialogue_open(), "dialogue did not open")
	assert(player.input_frozen, "player not frozen during dialogue")
	for i in 110:
		await process_frame
	await _save_shot("/tmp/guide_robot_dialogue.png")

	# Greeting -> question list -> ask Q1 -> answer -> back to list ->
	# goodbye -> closed. (Advance guard is 250 ms after opening.)
	var guard := 0
	while not robot.is_choosing() and guard < 40:
		robot._advance()
		for i in 5:
			await process_frame
		guard += 1
	assert(robot.is_choosing(), "question list did not open")
	await _save_shot("/tmp/guide_robot_choices.png")

	robot._choose(0)
	assert(not robot.is_choosing(), "answer did not start")
	guard = 0
	while not robot.is_choosing() and guard < 40:
		robot._advance()
		for i in 5:
			await process_frame
		guard += 1
	assert(robot.is_choosing(), "did not return to question list")

	robot._choose(5)
	guard = 0
	while robot.is_dialogue_open() and guard < 40:
		robot._advance()
		for i in 5:
			await process_frame
		guard += 1
	assert(not robot.is_dialogue_open(), "dialogue did not close")
	assert(not player.input_frozen, "player still frozen after dialogue")
	print("GUIDE ROBOT TEST PASS")
	quit()


func _save_shot(path: String) -> void:
	for i in 5:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("saved " + path)
