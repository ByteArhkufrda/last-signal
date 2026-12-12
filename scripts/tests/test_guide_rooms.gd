extends SceneTree
## Diagnostic: guide robot in the standalone medical_wing and
## laboratory rooms, answering from each room's own puzzle spec.
##   DISPLAY=:99 godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/test_guide_rooms.gd

func _initialize() -> void:
	await _check_room(
		"res://scenes/levels/rooms/medical_wing/play_medical_wing.tscn",
		"دوز مسکن چقدره؟", "۲۵۰", "/tmp/guide_medical_wing.png")
	await _check_room(
		"res://scenes/levels/rooms/laboratory/play_laboratory.tscn",
		"معمای نور چطور حل می‌شه؟", "بنفش", "/tmp/guide_laboratory.png")
	print("GUIDE ROOMS TEST PASS")
	quit()


func _check_room(scene_path: String, question: String,
		expect: String, shot: String) -> void:
	var play: Node = load(scene_path).instantiate()
	root.add_child(play)
	for i in 40:
		await process_frame
	var robot: Node2D = get_first_node_in_group("guide_robot")
	assert(robot != null, "guide robot missing in " + scene_path)
	var answer: String = robot._answer_for(question)
	print(scene_path.get_file(), " Q: ", question)
	print("  A: ", answer)
	assert(answer.contains(expect),
		"answer missing %s: %s" % [expect, answer])
	# Close the auto-opened destiny board so the robot is visible.
	if play.get("mission") != null and play.mission.has_method("_close_board"):
		play.mission._close_board()
	# Let the robot trail up beside the player for the photo.
	for i in 150:
		await physics_frame
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(shot)
	print("saved " + shot)
	play.queue_free()
	for i in 10:
		await process_frame
