extends Node2D
## Last Signal — standalone medical_wing copy of robot death disassembly (2026-12-13).
##
## When an enemy robot dies it does not just vanish: it breaks into
## its parts — antenna, head, torso, both arms, legs and the glowing
## core — cut from the repo's own enemy_robot.png sprite, and the
## parts fly apart with velocity, spin, gravity, a floor bounce and
## a fade-out. Sparks burst at the moment of breakup.
##
## Spawned by enemy_robot.gd at the death position; self-frees after
## LIFE seconds. parts_separated() is the test hook: mean distance of
## the parts from the death point, which must grow after spawning.

## Parts are cut from the user's red-eye robot sheet (idle-front
## cell of enemy_robot_atlas.png), so the wreck matches the robot.
const TEXTURE: Texture2D = preload(
	"res://assets/sprites/enemies/enemy_robot_atlas.png")
const LIFE := 2.6
const GRAVITY := 620.0
const PART_SCALE := 0.5

## Sprite regions (x, y, w, h in the 16x16 sheet) + launch direction.
const PART_DEFS := [
	{"name": "head", "region": Rect2(38, 4, 36, 30), "dir": Vector2(-0.5, -1.0), "power": 230.0},
	{"name": "torso", "region": Rect2(34, 34, 44, 34), "dir": Vector2(0.15, -0.35), "power": 130.0},
	{"name": "arm_left", "region": Rect2(10, 30, 24, 44), "dir": Vector2(-1.0, -0.45), "power": 250.0},
	{"name": "arm_right", "region": Rect2(78, 30, 24, 44), "dir": Vector2(1.0, -0.45), "power": 250.0},
	{"name": "legs", "region": Rect2(30, 68, 52, 32), "dir": Vector2(0.45, 0.25), "power": 160.0},
	{"name": "shoulder_plate", "region": Rect2(40, 26, 32, 16), "dir": Vector2(0.3, -1.0), "power": 270.0},
]

var _parts: Array[Dictionary] = []
var _age: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	z_index = 6
	for def in PART_DEFS:
		var atlas := AtlasTexture.new()
		atlas.atlas = TEXTURE
		atlas.region = def["region"]
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.scale = Vector2.ONE * PART_SCALE
		# Start each part where it sat on the body.
		var region: Rect2 = def["region"]
		sprite.position = (region.get_center() - Vector2(56, 76)) * PART_SCALE
		add_child(sprite)
		var vel: Vector2 = (def["dir"] as Vector2).normalized() \
			* float(def["power"]) * _rng.randf_range(0.8, 1.25)
		_parts.append({
			"sprite": sprite, "vel": vel,
			"spin": _rng.randf_range(-9.0, 9.0),
			"floor_y": sprite.position.y + _rng.randf_range(14.0, 34.0),
			"bounced": false,
		})
	# The core: a glowing polygon that pops out and pulses as it falls.
	var core := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		pts.append(Vector2(cos(a), sin(a)) * 7.0)
	core.polygon = pts
	core.color = Color(1.0, 0.45, 0.2)
	add_child(core)
	_parts.append({
		"sprite": core, "vel": Vector2(_rng.randf_range(-60, 60), -300),
		"spin": 6.0, "floor_y": 26.0, "bounced": false,
	})
	_burst_sparks()


func _burst_sparks() -> void:
	var sparks := CPUParticles2D.new()
	sparks.amount = 42
	sparks.lifetime = 0.7
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.direction = Vector2(0, -1)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 90.0
	sparks.initial_velocity_max = 320.0
	sparks.gravity = Vector2(0, 480)
	sparks.scale_amount_min = 1.5
	sparks.scale_amount_max = 3.0
	sparks.color = Color(1.0, 0.72, 0.25)
	add_child(sparks)
	sparks.emitting = true
	# Flash ring.
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 26.0)
	ring.polygon = pts
	ring.color = Color(1.0, 0.8, 0.4, 0.16)
	add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 1.9, 0.35)
	tween.tween_property(ring, "modulate:a", 0.0, 0.35)


func _physics_process(delta: float) -> void:
	_age += delta
	for part in _parts:
		var sprite: Node2D = part["sprite"]
		var vel: Vector2 = part["vel"]
		vel.y += GRAVITY * delta
		sprite.position += vel * delta
		sprite.rotation += float(part["spin"]) * delta
		# Floor bounce: parts land, bounce once weakly, then settle.
		if sprite.position.y > float(part["floor_y"]) and vel.y > 0.0:
			sprite.position.y = float(part["floor_y"])
			if not bool(part["bounced"]) and vel.y > 90.0:
				vel.y = -vel.y * 0.38
				vel.x *= 0.6
				part["spin"] = float(part["spin"]) * 0.4
				part["bounced"] = true
			else:
				vel = Vector2(vel.x * 0.8, 0.0)
				part["spin"] = float(part["spin"]) * 0.7
		part["vel"] = vel
	# Core glow pulses and cools as the wreck settles.
	for part in _parts:
		if part["sprite"] is Polygon2D:
			var core: Polygon2D = part["sprite"]
			var pulse := 1.0 + sin(_age * 14.0) * 0.18
			core.scale = Vector2.ONE * pulse
			core.color = Color(1.0, 0.45, 0.2).lerp(
				Color(0.45, 0.12, 0.08), clampf(_age / LIFE, 0.0, 1.0))
	if _age > LIFE - 0.7:
		modulate.a = clampf((LIFE - _age) / 0.7, 0.0, 1.0)
	if _age >= LIFE:
		queue_free()


## Test hook: how far the parts have flown from the death point.
func parts_separated() -> float:
	if _parts.is_empty():
		return 0.0
	var total := 0.0
	for part in _parts:
		total += (part["sprite"] as Node2D).position.length()
	return total / float(_parts.size())


func part_count() -> int:
	return _parts.size()
