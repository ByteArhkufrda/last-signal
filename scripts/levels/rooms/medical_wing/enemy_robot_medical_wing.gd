extends CharacterBody2D
## Last Signal — standalone medical_wing copy of enemy robot (combat system, 2026-12-13).
##
## A hostile ship robot with a laser gun of its own. It fights smart:
## - Holds the counter-range from the shared CombatBrain (rushes
##   snipers in a zigzag, keeps away from rushers).
## - Strafes around the player, cutting toward the side the player
##   habitually strafes to.
## - DODGES: reacts to fired bolts after a reaction delay that
##   shrinks as the brain adapts; once the player's fire cadence is
##   predictable it dodges BEFORE the expected shot. Against a
##   player who leads moving targets it fake-outs (stops/reverses)
##   instead of sidestepping into the lead.
## - Attacks with a telegraphed laser bolt (aim line flashes first).
## - On death it breaks apart: robot_debris.gd flies its head, torso,
##   arms, legs, antenna and core in different directions, and it
##   drops an energy cell.
##
## The sprite is the repo's own enemy_robot.png. CombatSystem owns
## the brain, the player's gun and player health; robots only read
## the brain and report nothing back except through it.

## User's red-eye robot sheet sliced 1:1 (2026-12-13): row 0 idle,
## row 1 walk, row 2 attack; cell 112x104, display scale 0.5.
const TEXTURE: Texture2D = preload(
	"res://assets/sprites/enemies/enemy_robot_atlas.png")
const CELL := Vector2(112, 104)
const BASE_SCALE := 0.5
const DEBRIS_SCRIPT: Script = preload(
	"res://scripts/levels/rooms/medical_wing/robot_debris_medical_wing.gd")

var max_health: float = 60.0
var health: float = 60.0
var speed: float = 128.0
## Shared adaptive brain, injected by CombatSystem.
var brain: RefCounted = null
## CombatSystem back-reference (bolt spawning, player damage).
var combat: Node = null

var _sprite: AnimatedSprite2D
var _health_bar: ColorRect
var _health_bg: ColorRect
var _player: Node2D = null
var _strafe_dir: float = 1.0
var _strafe_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _dodge_vel: Vector2 = Vector2.ZERO
var _pending_dodge_at: float = -1.0
var _pending_dodge_dir: Vector2 = Vector2.ZERO
var _attack_timer: float = 0.0
var _telegraph: float = 0.0
var _flash: float = 0.0
var _flinch: float = 0.0
var _recovery: float = 0.0
var _ghost_timer: float = 0.0
var _anim_dir: String = "down"
var _knockback: Vector2 = Vector2.ZERO
var _dead: bool = false
var _rng := RandomNumberGenerator.new()
var _time: float = 0.0
## Test hooks.
var dodges_done: int = 0
var pre_dodges_done: int = 0


func _ready() -> void:
	_rng.randomize()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemies")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.scale = Vector2.ONE * BASE_SCALE
	_sprite.position = Vector2(0, -12)
	_build_sprite_frames()
	_sprite.play("idle_down")
	add_child(_sprite)
	_health_bg = ColorRect.new()
	_health_bg.color = Color(0.08, 0.08, 0.12, 0.8)
	_health_bg.position = Vector2(-17, -42)
	_health_bg.size = Vector2(34, 5)
	add_child(_health_bg)
	_health_bar = ColorRect.new()
	_health_bar.color = Color(0.95, 0.3, 0.25)
	_health_bar.position = Vector2(-16, -41)
	_health_bar.size = Vector2(32, 3)
	add_child(_health_bar)
	_strafe_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_attack_timer = _rng.randf_range(1.2, 2.4)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	_flash = maxf(_flash - delta * 6.0, 0.0)
	_flinch = maxf(_flinch - delta * 6.0, 0.0)
	_recovery = maxf(_recovery - delta, 0.0)
	_sprite.modulate = Color(1, 1, 1).lerp(Color(2.2, 0.6, 0.5), _flash)
	_dodge_cooldown = maxf(_dodge_cooldown - delta, 0.0)
	_maybe_pre_dodge()
	if _pending_dodge_at > 0.0 and _time >= _pending_dodge_at:
		_start_dodge(_pending_dodge_dir)
		_pending_dodge_at = -1.0
	var move := Vector2.ZERO
	if _dodge_timer > 0.0:
		_dodge_timer -= delta
		move = _dodge_vel
	elif _player != null:
		move = _combat_move(delta)
	velocity = move + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	if _player != null:
		_update_attack(delta)
	_update_animation(delta)
	queue_redraw()


## --- Animation (user sheet, 2026-12-13) -------------------------
## idle/walk by facing, attack anticipation->strike->recovery,
## dodge lean+stretch with ghost trail, hit flinch squash,
## idle breathing, walk stride matched to speed.
func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	# Row 0 idle: front 0-1, side-left 2, side-right 3, back 4-5.
	_add_anim(frames, "idle_down", 0, [0, 1], 2.2)
	_add_anim(frames, "idle_left", 0, [2], 1.0)
	_add_anim(frames, "idle_right", 0, [3], 1.0)
	_add_anim(frames, "idle_up", 0, [4, 5], 2.2)
	# Row 1 walk: front 0-1, right 2-3, back 4-5, left 6-7.
	_add_anim(frames, "walk_down", 1, [0, 1], 7.0)
	_add_anim(frames, "walk_right", 1, [2, 3], 7.0)
	_add_anim(frames, "walk_up", 1, [4, 5], 7.0)
	_add_anim(frames, "walk_left", 1, [6, 7], 7.0)
	# Row 2 attack: front 0-2, side 3-4 (faces right), back 5-6.
	_add_anim(frames, "attack_down", 2, [0, 1, 2], 9.0)
	_add_anim(frames, "attack_side", 2, [3, 4], 9.0)
	_add_anim(frames, "attack_up", 2, [5, 6], 9.0)
	_sprite.sprite_frames = frames


func _add_anim(frames: SpriteFrames, name: String, row: int,
		cols: Array, fps: float) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name, fps)
	frames.set_animation_loop(name, not name.begins_with("attack"))
	for c in cols:
		var tex := AtlasTexture.new()
		tex.atlas = TEXTURE
		tex.region = Rect2(c * CELL.x, row * CELL.y, CELL.x, CELL.y)
		frames.add_frame(name, tex)


func _attack_anim() -> String:
	if _anim_dir == "up":
		return "attack_up"
	if _anim_dir == "down":
		return "attack_down"
	return "attack_side"


func _update_animation(delta: float) -> void:
	if _player != null:
		var d := _player.global_position - global_position
		_anim_dir = ("right" if d.x > 0 else "left") if absf(d.x) >= absf(d.y) \
			else ("down" if d.y > 0 else "up")
	_sprite.flip_h = _anim_dir == "left" and _sprite.animation == "attack_side"
	var moving := velocity.length() > 18.0
	if _telegraph > 0.0:
		pass  # anticipation frame held by _update_attack
	elif _recovery > 0.0:
		# Recovery: settle on the attack's last frame, then release.
		if _sprite.animation != _attack_anim():
			_sprite.play(_attack_anim())
		var last := _sprite.sprite_frames.get_frame_count(_attack_anim()) - 1
		_sprite.set_frame_and_progress(last, 0.0)
		_sprite.pause()
	else:
		var anim := ("walk_" if moving else "idle_") + _anim_dir
		if _sprite.animation != anim or not _sprite.is_playing():
			_sprite.play(anim)
		_sprite.speed_scale = clampf(velocity.length() / speed, 0.6, 1.5) \
			if moving else 1.0
	# Dodge dash: lean into the dash, stretch, leave ghost frames.
	if _dodge_timer > 0.0:
		_sprite.rotation = clampf(_dodge_vel.x * 0.00045, -0.32, 0.32)
		_sprite.scale = Vector2(BASE_SCALE * 1.14, BASE_SCALE * 0.9)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_spawn_ghost()
	else:
		_sprite.rotation = lerpf(_sprite.rotation, 0.0, minf(delta * 14.0, 1.0))
		var breath := sin(_time * 2.0) * (0.0 if moving else 0.012)
		var squash := _flinch * 0.16
		_sprite.scale = Vector2(BASE_SCALE * (1.0 + squash - breath),
			BASE_SCALE * (1.0 - squash + breath))
		_sprite.position.y = -12.0 + (sin(_time * 11.0) * 1.1 if moving
			else sin(_time * 2.0) * 0.7)


func _spawn_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.sprite_frames.get_frame_texture(
		_sprite.animation, _sprite.frame)
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ghost.scale = _sprite.scale
	ghost.flip_h = _sprite.flip_h
	ghost.rotation = _sprite.rotation
	ghost.modulate = Color(0.45, 0.9, 1.0, 0.38)
	ghost.z_index = -1
	get_parent().add_child(ghost)
	ghost.global_position = global_position + _sprite.position
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.26)
	tween.tween_callback(ghost.queue_free)


## Test hooks.
func current_animation() -> String:
	return _sprite.animation


func is_attacking() -> bool:
	return _telegraph > 0.0 or _recovery > 0.0


func _combat_move(delta: float) -> Vector2:
	var to_player := _player.global_position - global_position
	var dist := to_player.length()
	if dist > 560.0:
		return Vector2.ZERO  # idle until the player comes close
	var dir := to_player.normalized()
	var want_range := 210.0
	if brain != null:
		want_range = brain.counter_range()
	var radial := Vector2.ZERO
	if dist > want_range + 26.0:
		radial = dir
	elif dist < want_range - 26.0:
		radial = -dir
	# Strafe orbit; adapted robots cut toward the player's habit side.
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = _rng.randf_range(0.9, 1.8)
		if brain != null and brain.adaptation_level() > 0.3 \
				and absf(brain.strafe_bias) > 0.25:
			_strafe_dir = signf(brain.strafe_bias)
		elif _rng.randf() < 0.4:
			_strafe_dir = -_strafe_dir
	var side := Vector2(-dir.y, dir.x) * _strafe_dir
	var move := (radial * 1.0 + side * 0.72)
	# Zigzag while closing on a long-range player: harder to lead.
	if brain != null and dist > want_range + 90.0 \
			and brain.adaptation_level() > 0.3:
		move += side * sin(_time * 7.0) * 0.85
	if move.length() > 0.01:
		move = move.normalized() * speed
	return move


func _update_attack(delta: float) -> void:
	var dist := global_position.distance_to(_player.global_position)
	if _telegraph > 0.0:
		_telegraph -= delta
		if _telegraph <= 0.0 and combat != null:
			# Strike: jump to the attack's impact frame.
			_sprite.play(_attack_anim())
			_sprite.set_frame_and_progress(1, 0.0)
			_recovery = 0.38
			combat.spawn_enemy_bolt(global_position + Vector2(0, -8),
				_player.global_position + Vector2(0, -4))
			_attack_timer = _rng.randf_range(1.5, 2.3) \
				* (1.0 - 0.25 * (brain.adaptation_level() if brain else 0.0))
		return
	_attack_timer -= delta
	if _attack_timer <= 0.0 and dist < 430.0 and dist > 60.0:
		_telegraph = 0.45  # aim line flashes; player can move away
		# Anticipation: hold the wind-up frame while telegraphing.
		_sprite.play(_attack_anim())
		_sprite.set_frame_and_progress(0, 0.0)
		_sprite.pause()
		_play_sound("laser_tick")


func _draw() -> void:
	if _telegraph > 0.0 and _player != null:
		# Readable telegraph: dashed pulsing aim line + target ring
		# that tightens as the shot approaches.
		var target := to_local(_player.global_position + Vector2(0, -4))
		var from := Vector2(0, -14)
		var k := 1.0 - _telegraph / 0.45
		var alpha := 0.35 + 0.55 * k
		var segs := 14
		for i in segs:
			if i % 2 == 0:
				var a := from.lerp(target, float(i) / segs)
				var b := from.lerp(target, float(i + 1) / segs)
				draw_line(a, b, Color(1, 0.2, 0.15, alpha), 1.6 + k * 1.6)
		draw_arc(target, lerpf(16.0, 7.0, k), 0, TAU, 24,
			Color(1, 0.25, 0.18, alpha), 2.0)


## Called by CombatSystem the moment the player fires at/near us.
func on_player_fired(aim_point: Vector2) -> void:
	if _dead or _dodge_timer > 0.0 or _dodge_cooldown > 0.0:
		return
	if brain == null or _rng.randf() > brain.dodge_chance():
		return
	_pending_dodge_at = _time + brain.reaction_delay()
	_pending_dodge_dir = _choose_dodge_dir(aim_point)


## The learned dodge: before the predicted shot, not after it.
func _maybe_pre_dodge() -> void:
	if brain == null or _dead or _dodge_timer > 0.0 \
			or _dodge_cooldown > 0.0 or _pending_dodge_at > 0.0:
		return
	var predicted: float = brain.predicted_next_shot()
	if predicted < 0.0:
		return
	var now: float = combat.now() if combat != null else _time
	# Brain timestamps are wall-clock; convert the wait into our clock.
	var wait := predicted - now
	if wait > 0.02 and wait < 0.42 and _player != null \
			and global_position.distance_to(_player.global_position) < 520.0:
		_pending_dodge_at = _time + maxf(wait - 0.16, 0.01)
		_pending_dodge_dir = _choose_dodge_dir(
			_player.global_position + Vector2(0, -4))
		pre_dodges_done += 1


func _choose_dodge_dir(_aim_point: Vector2) -> Vector2:
	if _player == null:
		return Vector2.RIGHT
	var to_player := (_player.global_position - global_position).normalized()
	var side := Vector2(-to_player.y, to_player.x)
	if brain != null and brain.player_leads_targets() \
			and velocity.length() > 40.0:
		# Fake-out: the player aims where we WILL be, so stop/reverse
		# instead of sidestepping into the lead.
		return -velocity.normalized()
	# Sidestep perpendicular to the shot line; adapted robots pick
	# the side away from the player's strafe habit.
	var sign_pick := _strafe_dir
	if brain != null and absf(brain.strafe_bias) > 0.25:
		sign_pick = -signf(brain.strafe_bias)
	elif _rng.randf() < 0.5:
		sign_pick = -sign_pick
	return side * sign_pick


func _start_dodge(dir: Vector2) -> void:
	if _dead or dir == Vector2.ZERO:
		return
	_dodge_timer = 0.28
	var boost: float = 1.0 + 0.35 * (brain.adaptation_level() if brain else 0.0)
	_dodge_vel = dir.normalized() * 540.0 * boost
	_dodge_cooldown = brain.dodge_cooldown() if brain else 1.2
	dodges_done += 1
	_play_sound("spark")


func take_damage(amount: float, from_pos: Vector2) -> void:
	if _dead:
		return
	health -= amount
	_flash = 1.0
	_flinch = 1.0
	_knockback += (global_position - from_pos).normalized() * 190.0
	_health_bar.size.x = 32.0 * clampf(health / max_health, 0.0, 1.0)
	if health <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	var debris: Node2D = DEBRIS_SCRIPT.new()
	debris.name = "RobotDebris"
	get_parent().add_child(debris)
	debris.global_position = global_position
	if combat != null:
		combat.on_robot_killed(self)
	_play_sound("zap")
	queue_free()


func is_dead() -> bool:
	return _dead


func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play"):
		audio.play(sound_name)
