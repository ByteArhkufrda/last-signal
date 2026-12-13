extends SceneTree
## Multi-direction movement + arm swing + held gun + aligned laser
## test and screenshots (2026-12-14).
##   Xvfb :99 -screen 0 1280x720x24 &
##   DISPLAY=:99 godot --path . --resolution 1280x720 \
##     --script res://scripts/tests/test_anim_multidir.gd
## Prints measured numbers and ANIM MULTIDIR TEST PASS on success.

var _fails: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok: ", label)
	else:
		_fails.append(label)
		print("  FAIL: ", label)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var player: CharacterBody2D = get_first_node_in_group("player")
	var combat: Node2D = main.find_child("CombatSystem", true, false)
	_check(player != null and combat != null, "player/combat present")
	var enemies := get_nodes_in_group("enemies")
	var robot: CharacterBody2D = enemies[0]
	for i in range(1, enemies.size()):
		enemies[i].queue_free()
	robot.max_health = 100000.0
	robot.health = 100000.0
	var hud: Node = get_first_node_in_group("hud")
	if hud != null and hud.has_method("toggle_minimap"):
		hud.toggle_minimap()
	var camera: Camera2D = player.get_node("Camera2D")
	var guide: Node2D = get_first_node_in_group("guide_robot")
	if guide != null:
		guide.set_physics_process(false)
		guide.global_position = Vector2(300, 300)

	# --- 1. 8-way sectors + hysteresis (pure helpers) ---
	print("sectors:")
	var dirs := {
		"right": Vector2.RIGHT, "down_right": Vector2(1, 1),
		"down": Vector2.DOWN, "down_left": Vector2(-1, 1),
		"left": Vector2.LEFT, "up_left": Vector2(-1, -1),
		"up": Vector2.UP, "up_right": Vector2(1, -1)}
	for name in dirs:
		var got: String = player.sector8(dirs[name])
		_check(got == name, "sector8 %s -> %s" % [name, got])
	# Diagonal speed equals cardinal speed (normalized input).
	var diag: Vector2 = player.compute_target_velocity(
		Vector2(1, 1).normalized(), player.speed)
	_check(absf(diag.length() - player.speed) < 0.01,
		"diagonal speed %.2f == cardinal %.2f" % [diag.length(), player.speed])
	# Hysteresis: heading just past 45deg boundary keeps old facing;
	# well past it switches. No flicker oscillating around boundary.
	var just_past := Vector2.from_angle(PI / 4.0 + 0.05)
	var well_past := Vector2.from_angle(PI / 4.0 + 0.30)
	_check(player.facing_with_hysteresis("right", just_past) == "right",
		"hysteresis holds right at boundary+0.05rad")
	_check(player.facing_with_hysteresis("right", well_past) == "down",
		"hysteresis switches at boundary+0.30rad")
	var facing := "right"
	var flips := 0
	for i in 60:
		var v := Vector2.from_angle(PI / 4.0 + (0.06 if i % 2 == 0 else -0.06))
		var nf: String = player.facing_with_hysteresis(facing, v)
		if nf != facing:
			flips += 1
		facing = nf
	_check(flips == 0, "no flicker oscillating at boundary (flips=%d)" % flips)

	# --- 2. Live 8-way movement: velocity + facing + arm swing ---
	print("live movement:")
	player.global_position = Vector2(1700, 1050)
	robot.global_position = Vector2(1700, 1450)
	camera.reset_smoothing()
	var phase_before: float = player.arm_swing_phase()
	for name in dirs:
		player.global_position = Vector2(1700, 1050)
		player.velocity = Vector2.ZERO
		Input.action_press("move_right" if dirs[name].x > 0 else "move_left") \
			if dirs[name].x != 0 else null
		if dirs[name].y != 0:
			Input.action_press("move_down" if dirs[name].y > 0 else "move_up")
		for i in 24:
			await physics_frame
		var v: Vector2 = player.velocity
		print("  %s vel=%s speed=%.1f sector=%s facing=%s anim=%s" % [
			name, v, v.length(), player.move_sector,
			player.facing_direction, player.current_animation()])
		_check(player.move_sector == name, "move_sector %s" % name)
		_check(absf(v.length() - player.speed) < 25.0,
			"speed near full moving %s" % name)
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(a)
		for i in 10:
			await physics_frame
	_check(player.arm_swing_phase() > phase_before + 1.0,
		"arm swing phase advanced %.2f -> %.2f" % [
			phase_before, player.arm_swing_phase()])

	# Diagonal walk screenshot with gun aimed ahead-right.
	player.global_position = Vector2(1620, 1000)
	player.set_aim_point(player.global_position + Vector2(260, 90))
	robot.global_position = Vector2(1620 + 300, 1450)
	camera.reset_smoothing()
	Input.action_press("move_right")
	Input.action_press("move_down")
	for i in 26:
		await physics_frame
		player.set_aim_point(player.global_position + Vector2(260, 90))
	await _save_shot("/tmp/anim_diagonal_walk.png")
	Input.action_release("move_right")
	Input.action_release("move_down")
	for i in 12:
		await physics_frame

	# --- 3. Gun socket follows hand; laser aligned in 8 directions ---
	print("laser alignment (origin=muzzle, through aim point):")
	player.global_position = Vector2(1700, 1050)
	player.velocity = Vector2.ZERO
	robot.global_position = Vector2(1700, 1450)
	camera.reset_smoothing()
	for i in 10:
		await physics_frame
	for name in dirs:
		var aim: Vector2 = player.global_position + dirs[name].normalized() * 300.0
		player.set_aim_point(aim)
		for i in 20:  # wait out fire interval
			await physics_frame
		var fired: bool = combat.fire_at(aim)
		_check(fired, "fired %s" % name)
		var origin: Vector2 = combat.last_shot_origin
		var dir: Vector2 = combat.last_shot_dir
		var muzzle: Vector2 = player.gun_muzzle_global()
		var hand: Vector2 = player.gun_hand_global()
		var angle_err := rad_to_deg(absf(angle_difference(
			dir.angle(), (aim - origin).angle())))
		var gun_err := rad_to_deg(absf(angle_difference(
			player.aim_direction().angle(), dir.angle())))
		print("  %s origin-muzzle=%.3fpx angle_err=%.4fdeg gun_err=%.4fdeg hand-muzzle=%.2fpx" % [
			name, origin.distance_to(muzzle), angle_err, gun_err,
			hand.distance_to(muzzle)])
		_check(origin.distance_to(muzzle) < 1.5,
			"origin == muzzle %s" % name)
		_check(angle_err < 0.01, "bolt through crosshair %s" % name)
		_check(gun_err < 0.01, "gun aligned with bolt %s" % name)
		_check(absf(hand.distance_to(muzzle) - 17.0) < 0.6,
			"muzzle at barrel tip %s" % name)
		if name == "right":
			for i in 3:
				await physics_frame
			await _save_shot("/tmp/anim_laser_aligned.png")

	# Hit registers on the line: robot dead ahead, impact near robot.
	robot.global_position = player.global_position + Vector2(240, 0)
	robot.speed = 0.0
	robot.set_physics_process(false)  # hold still: no dodge/knockback
	var hits_before: int = combat.shots_hit
	for i in 20:
		await physics_frame
	combat.fire_at(robot.global_position + Vector2(0, -4))
	for i in 40:
		await physics_frame
	print("  impact=%s robot=%s dist=%.1f" % [combat.last_impact_pos,
		robot.global_position,
		combat.last_impact_pos.distance_to(robot.global_position)])
	_check(combat.shots_hit > hits_before, "aligned shot hit robot")
	_check(combat.last_impact_pos.distance_to(
		robot.global_position + Vector2(0, -4)) < 20.0,
		"impact spark at hit point")

	robot.set_physics_process(true)

	# --- 4. Enemy: strafe/attack facing, cannon muzzle, telegraph ---
	print("enemy:")
	robot.speed = 128.0
	robot.global_position = player.global_position + Vector2(190, -40)
	var ephase: float = robot.arm_swing_phase()
	var saw_attack := false
	var enemy_shot_checked := false
	for i in 60 * 6:
		await physics_frame
		player.global_position = Vector2(1700, 1050)
		if robot.is_attacking() and not saw_attack:
			saw_attack = true
			await _save_shot("/tmp/anim_enemy_attack.png")
		if combat.last_enemy_shot_origin != Vector2.ZERO \
				and not enemy_shot_checked:
			enemy_shot_checked = true
			var o: Vector2 = combat.last_enemy_shot_origin
			var d: Vector2 = combat.last_enemy_shot_dir
			var t: Vector2 = combat.last_enemy_shot_target
			var eerr := rad_to_deg(absf(angle_difference(
				d.angle(), (t - o).angle())))
			print("  enemy bolt origin=%s cannon_muzzle=%s angle_err=%.4fdeg" % [
				o, robot.cannon_muzzle_global(), eerr])
			_check(eerr < 0.01, "enemy bolt along telegraph line")
	print("  enemy sector=%s facing=%s phase %.2f -> %.2f dodges=%d" % [
		robot.move_sector, robot.facing_direction(), ephase,
		robot.arm_swing_phase(), robot.dodges_done])
	_check(robot.arm_swing_phase() > ephase + 0.5,
		"enemy arm swing phase advanced")
	_check(saw_attack, "enemy telegraphed/attacked")
	_check(enemy_shot_checked, "enemy bolt fired from cannon")

	if _fails.is_empty():
		print("ANIM MULTIDIR TEST PASS")
	else:
		print("ANIM MULTIDIR TEST FAIL: ", _fails)
	quit(0 if _fails.is_empty() else 1)


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("shot saved: ", path)
