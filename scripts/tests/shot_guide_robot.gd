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

	# Free-text typed question: offline rule-based answer.
	robot._choose(5)
	assert(robot.is_asking(), "ask mode did not open")
	await _save_shot("/tmp/guide_robot_ask.png")
	robot._submit_question("دوز مسکن چقدره؟")
	assert(robot._lines[0].contains("۲۵۰"), "typed answer wrong: " + robot._lines[0])
	print("typed answer: ", robot._lines[0])
	guard = 0
	while not robot.is_choosing() and guard < 40:
		robot._advance()
		for i in 5:
			await process_frame
		guard += 1
	assert(robot.is_choosing(), "did not return after typed answer")

	# Live map knowledge: where am I / nearest thing / enemies.
	var where: String = robot._answer_for("کجام؟")
	print("where: ", where)
	assert(where.contains("راهروی مرکزی"), "where answer wrong")
	# Fake a live item east of the player; the robot must find it on
	# the map and report area + direction + distance.
	var fake := Node2D.new()
	fake.name = "FakeCell"
	fake.set_meta("x", 1)
	fake.add_to_group("interactable")
	fake.global_position = player.global_position + Vector2(120, 0)
	fake.set_script(load("res://scripts/interaction/pickup.gd"))
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	fake.add_child(spr)
	main.add_child(fake)
	fake.global_position = player.global_position + Vector2(120, 0)
	var near: String = robot._answer_for("نزدیک‌ترین چیز به من کجاست؟")
	print("nearest: ", near)
	assert(near.contains("قدم") and near.contains("شرق"),
		"nearest answer wrong: " + near)
	var cell: String = robot._answer_for("سلول انرژی کجاست؟")
	print("cell: ", cell)
	assert(cell.contains("سلول"), "cell answer wrong: " + cell)
	fake.queue_free()
	var foes: String = robot._answer_for("دشمن کجاست؟")
	print("enemies: ", foes)
	assert(foes.length() > 10, "enemy answer empty")

	robot._choose(6)
	guard = 0
	while robot.is_dialogue_open() and guard < 40:
		robot._advance()
		for i in 5:
			await process_frame
		guard += 1
	assert(not robot.is_dialogue_open(), "dialogue did not close")
	assert(not player.input_frozen, "player still frozen after dialogue")

	# Follow behaviour: move the player away; the robot must trail
	# after them and settle at a polite distance, not on top of them.
	player.global_position = robot.global_position + Vector2(420, 40)
	for i in 240:
		await physics_frame
	var gap := robot.global_position.distance_to(player.global_position)
	print("follow gap: ", gap)
	assert(gap < 170.0, "robot did not follow, gap=" + str(gap))
	assert(gap > 45.0, "robot crowded the player, gap=" + str(gap))
	await _save_shot("/tmp/guide_robot_follow.png")
	print("GUIDE ROBOT TEST PASS")
	quit()


func _save_shot(path: String) -> void:
	for i in 5:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("saved " + path)
