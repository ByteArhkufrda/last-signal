extends Node2D
## Last Signal — communications room props, lights and the sealed vault (D2).
##
## Standalone only (the room builds it right after the D1 floor decor); in
## the reassembled level the level owns the visuals. Everything comes from
## decor_props_data_communications.gd and existing art; nothing here is
## solid and nothing has collision.
## - props: sprites of the shared lab folder, per zone (see the data file);
## - glows: one soft radial picture made in code (a GradientTexture2D),
##   drawn additively, so they only brighten; some follow the core's two
##   close beats;
## - lines: dark pipes/cables with a lit core on the floor, pipes along the
##   walls of the coolant zone, rings around the core, and a light line on
##   both sides of every gate bar (on the floor only; they dim when the
##   gate opens). A bar's size and collision are the gate's own;
## - steam: a few CPUParticles2D over the tanks;
## - the vault: the east lobe behind the neck gets AI core parts, red
##   lamps and thick cables. The player cannot reach it; no game object
##   stands there.
##
## Shutdown: power_down() (the room calls it on core_shutdown) makes the
## core's heartbeat lights (every glow and line in "beat" mode: the core,
## its lamps, the cables, the ring floor, the vault) calm down and then go
## out (PropsData.SHUTDOWN_*). The red AI parts (brains, boards, law modules
## and cards, around the core and in the vault) turn dark with them. The
## other lamps stay as they are.

const MapData := preload("res://scripts/levels/rooms/communications/ship_map_data_communications.gd")
const DecorData := preload("res://scripts/levels/rooms/communications/decor_data_communications.gd")
const PropsData := preload("res://scripts/levels/rooms/communications/decor_props_data_communications.gd")
const LINES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/decor_lines_communications.gd")
const CORE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/core_communications.gd")

## Every picture the data may name (preloaded, so an export keeps them).
const TEXTURES := {
	"closet_emcloset": preload("res://assets/sprites/lab/closet_emcloset.png"),
	"closet_secure_closet_security_science": preload("res://assets/sprites/lab/closet_secure_closet_security_science.png"),
	"chair_office": preload("res://assets/sprites/lab/chair_office.png"),
	"chair_office_light": preload("res://assets/sprites/lab/chair_office_light.png"),
	"portable_atmospherics_canister": preload("res://assets/sprites/lab/portable_atmospherics_canister.png"),
	"portable_atmospherics_canister_nitrogen": preload("res://assets/sprites/lab/portable_atmospherics_canister_nitrogen.png"),
	"portable_atmospherics_pump": preload("res://assets/sprites/lab/portable_atmospherics_pump.png"),
	"computer_rdservercontrol": preload("res://assets/sprites/lab/computer_rdservercontrol.png"),
	"modular_computer_preset_research": preload("res://assets/sprites/lab/modular_computer_preset_research.png"),
	"computer_records_security": preload("res://assets/sprites/lab/computer_records_security.png"),
	"computer_robotics": preload("res://assets/sprites/lab/computer_robotics.png"),
	"brain_processor_organic": preload("res://assets/sprites/lab/brain_processor_organic.png"),
	"circuitboard_aicore": preload("res://assets/sprites/lab/circuitboard_aicore.png"),
	"ai_module_law_core": preload("res://assets/sprites/lab/ai_module_law_core.png"),
	"aicard": preload("res://assets/sprites/lab/aicard.png"),
	"light_small_directional_north": preload("res://assets/sprites/lab/light_small_directional_north.png"),
	"sign_warning_secure_area_directional_south": preload("res://assets/sprites/lab/sign_warning_secure_area_directional_south.png"),
	"light_small_directional_south": preload("res://assets/sprites/lab/light_small_directional_south.png"),
	"camera_directional_north": preload("res://assets/sprites/lab/camera_directional_north.png"),
	"button_door_directional_south": preload("res://assets/sprites/lab/button_door_directional_south.png"),
}

## Set by the room before it enters the tree.
var spawn: Vector2 = Vector2.ZERO
## The three gate bars' rectangles, in the order of GATE_NODE_NAMES.
var gate_rects: Array = []

var _time: float = 0.0
var _floors: Array[PackedVector2Array] = []
var _glow_texture: GradientTexture2D = null
var _add_material: CanvasItemMaterial = null
## [Sprite2D, strength, mode]
var _glows: Array = []
## [Node2D, mode]
var _pulsing_lines: Array = []
## [Node2D, gate node name]
var _gate_lights: Array = []
## [Sprite2D, its own tint]: the red AI parts that go dark at the shutdown.
var _ai_parts: Array = []
## Seconds since the core's shutdown; negative while the core is alive.
var _shutdown_since: float = -1.0


func _ready() -> void:
	_floors = MapData.floor_polygons()
	_make_light_resources()
	_build_props(PropsData.FLOOR_PROPS)
	_build_props(PropsData.WALL_PROPS)
	_build_props(PropsData.VAULT_PROPS)
	_build_floor_lines()
	_build_pipes()
	_build_rings()
	_build_glows()
	_build_steam()
	_build_gate_lights()
	step(0.0)


func _process(delta: float) -> void:
	step(delta)


## The core shut down: the beat lights calm down and go out. Safe to call twice.
func power_down() -> void:
	if _shutdown_since < 0.0:
		_shutdown_since = 0.0


func is_powered_down() -> bool:
	return _shutdown_since >= 0.0


## Moves the animated light by `delta` seconds (the tests call it directly).
func step(delta: float) -> void:
	_time += delta
	if _shutdown_since >= 0.0:
		_shutdown_since += delta
	var calm: float = PropsData.shutdown_calm(_shutdown_since)
	var fade: float = PropsData.shutdown_fade(_shutdown_since)
	var beat: float = CORE_SCRIPT.pulse_at(_time) * calm
	for row in _glows:
		var sprite: Sprite2D = row[0]
		var glow_mode: String = String(row[2])
		var glow_value: float = PropsData.glow_level(glow_mode, _time, beat)
		if glow_mode == "beat":
			glow_value *= fade
		sprite.modulate.a = float(row[1]) * glow_value
	for row in _pulsing_lines:
		var line_node: Node2D = row[0]
		var line_mode: String = String(row[1])
		var line_value: float = PropsData.glow_level(line_mode, _time, beat)
		if line_mode == "beat":
			line_value *= fade
		line_node.modulate.a = line_value
	for row in _ai_parts:
		var part: Sprite2D = row[0]
		part.modulate = (row[1] as Color).lerp(PropsData.SHUTDOWN_DARK_TINT, 1.0 - fade)
	for row in _gate_lights:
		var light: Node2D = row[0]
		var target: float = PropsData.glow_level(PropsData.GATE_LIGHT_MODE, _time, beat)
		if _gate_is_open(String(row[1])):
			target = PropsData.GATE_LIGHT_OPEN_LEVEL
		light.modulate.a = move_toward(light.modulate.a, target, delta * PropsData.GATE_LIGHT_FADE_SPEED)


func _gate_is_open(gate_name: String) -> bool:
	var parent: Node = get_parent()
	if parent == null:
		return false
	var gate: Node = parent.get_node_or_null(NodePath(gate_name))
	if gate == null:
		return false
	var value: Variant = gate.get("is_open")
	return value == true


func _make_light_resources() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, PropsData.GLOW_MID_STOP, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, PropsData.GLOW_MID_ALPHA), Color(1, 1, 1, 0)])
	_glow_texture = GradientTexture2D.new()
	_glow_texture.gradient = gradient
	_glow_texture.fill = GradientTexture2D.FILL_RADIAL
	_glow_texture.fill_from = Vector2(0.5, 0.5)
	_glow_texture.fill_to = Vector2(1.0, 0.5)
	_glow_texture.width = PropsData.GLOW_TEXTURE_SIZE
	_glow_texture.height = PropsData.GLOW_TEXTURE_SIZE
	_add_material = CanvasItemMaterial.new()
	_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


func _build_props(rows: Array) -> void:
	for row in rows:
		var key: String = row[1]
		var offset: Vector2 = row[2]
		var scale_value: float = row[3]
		var rot: float = row[5]
		var sprite := Sprite2D.new()
		sprite.name = String(row[0])
		sprite.texture = TEXTURES[key]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2.ONE * scale_value
		sprite.rotation_degrees = rot
		sprite.position = PropsData.sprite_position(key, spawn + offset, scale_value, rot)
		sprite.modulate = PropsData.TINTS[String(row[4])]
		sprite.z_index = PropsData.Z_PROP
		add_child(sprite)
		if String(row[4]) == "red" and PropsData.SHUTDOWN_DARK_SPRITES.has(key):
			_ai_parts.append([sprite, sprite.modulate])


func _build_glows() -> void:
	for row in PropsData.GLOWS:
		var offset: Vector2 = row[1]
		var radius: float = row[2]
		var color: Color = PropsData.LIGHT_COLORS[String(row[3])]
		var sprite := Sprite2D.new()
		sprite.name = "Glow_" + String(row[0])
		sprite.texture = _glow_texture
		sprite.material = _add_material
		sprite.scale = Vector2.ONE * (radius / (float(PropsData.GLOW_TEXTURE_SIZE) * 0.5))
		sprite.position = spawn + offset
		sprite.modulate = Color(color.r, color.g, color.b, 0.0)
		sprite.z_index = PropsData.Z_GLOW
		add_child(sprite)
		_glows.append([sprite, float(row[5]), String(row[4])])


## A dark body with a lit core: two nodes so only the core pulses.
func _add_lines(node_name: String, rows_dark: Array, rows_core: Array, mode: String) -> void:
	var body: Node2D = LINES_SCRIPT.new()
	body.name = node_name + "_Body"
	body.lines = rows_dark
	body.z_index = PropsData.Z_LINE
	add_child(body)
	var core: Node2D = LINES_SCRIPT.new()
	core.name = node_name
	core.lines = rows_core
	core.z_index = PropsData.Z_LINE
	add_child(core)
	_pulsing_lines.append([core, mode])


func _build_floor_lines() -> void:
	for row in PropsData.FLOOR_LINES:
		var points := PackedVector2Array()
		for p in row[1]:
			points.append(spawn + (p as Vector2))
		var color: Color = PropsData.LIGHT_COLORS[String(row[4])]
		color.a = PropsData.CABLE_CORE_ALPHA
		_add_lines("Line_" + String(row[0]), [[points, PropsData.CABLE_DARK_COLOR, float(row[2])]], [[points, color, float(row[3])]], String(row[5]))


## Pipes along the walls of the coolant zone, in the outer part of the band.
func _build_pipes() -> void:
	var dark_rows: Array = []
	var core_rows: Array = []
	var color: Color = PropsData.LIGHT_COLORS[PropsData.PIPE_COLOR_KEY]
	color.a = PropsData.CABLE_CORE_ALPHA
	for seg in MapData.wall_segments():
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var offset_x: float = (a.x + b.x) * 0.5 - spawn.x
		if offset_x < PropsData.PIPE_RANGE.x or offset_x > PropsData.PIPE_RANGE.y:
			continue
		if a.distance_to(b) < PropsData.PIPE_MIN_SEGMENT:
			continue
		var out: Vector2 = _outward(a, b)
		if out == Vector2.ZERO:
			continue
		var shift: Vector2 = out * DecorData.WALL_THICKNESS * PropsData.PIPE_BAND_FRACTION
		var points := PackedVector2Array([a + shift, b + shift])
		dark_rows.append([points, PropsData.PIPE_DARK_COLOR, PropsData.PIPE_DARK_WIDTH])
		core_rows.append([points, color, PropsData.PIPE_CORE_WIDTH])
	_add_lines("Pipes", dark_rows, core_rows, PropsData.PIPE_MODE)


## The ring floor around the core: two circles joined by short ticks.
func _build_rings() -> void:
	var centre: Vector2 = spawn + PropsData.CORE_OFFSET
	var color: Color = PropsData.LIGHT_COLORS[PropsData.RING_COLOR_KEY]
	color.a = PropsData.RING_ALPHA
	var rows: Array = []
	var radii: Array = PropsData.RING_RADII
	for radius in radii:
		var points := PackedVector2Array()
		for i in range(PropsData.RING_POINTS + 1):
			var angle: float = TAU * float(i) / float(PropsData.RING_POINTS)
			points.append(centre + Vector2(cos(angle), sin(angle)) * float(radius))
		rows.append([points, color, PropsData.RING_WIDTH])
	var inner: float = radii[0]
	var outer: float = radii[radii.size() - 1]
	for i in range(PropsData.RING_TICKS):
		var angle2: float = TAU * float(i) / float(PropsData.RING_TICKS)
		var dir := Vector2(cos(angle2), sin(angle2))
		rows.append([PackedVector2Array([centre + dir * inner, centre + dir * outer]), color, PropsData.RING_WIDTH])
	var node: Node2D = LINES_SCRIPT.new()
	node.name = "CoreRings"
	node.lines = rows
	node.z_index = PropsData.Z_LINE
	add_child(node)
	_pulsing_lines.append([node, "beat"])


func _build_steam() -> void:
	for row in PropsData.STEAM:
		var offset: Vector2 = row[1]
		var steam := CPUParticles2D.new()
		steam.name = String(row[0])
		steam.position = spawn + offset
		steam.amount = PropsData.STEAM_AMOUNT
		steam.lifetime = PropsData.STEAM_LIFETIME
		steam.preprocess = PropsData.STEAM_LIFETIME
		steam.local_coords = false
		steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		steam.emission_sphere_radius = PropsData.STEAM_RADIUS
		steam.direction = Vector2(0, -1)
		steam.spread = PropsData.STEAM_SPREAD
		steam.gravity = Vector2.ZERO
		steam.initial_velocity_min = PropsData.STEAM_SPEED_MIN
		steam.initial_velocity_max = PropsData.STEAM_SPEED_MAX
		steam.scale_amount_min = PropsData.STEAM_SIZE_MIN
		steam.scale_amount_max = PropsData.STEAM_SIZE_MAX
		steam.color = PropsData.STEAM_COLOR
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		steam.color_ramp = ramp
		steam.z_index = PropsData.Z_GLOW
		steam.emitting = true
		add_child(steam)


## A sharp line and a wide faint one on both sides of every bar, cut to the
## floor (the bars reach into the walls; the light stays on the floor).
func _build_gate_lights() -> void:
	for i in range(gate_rects.size()):
		var rect: Rect2 = gate_rects[i]
		var color: Color = PropsData.LIGHT_COLORS[String(PropsData.GATE_LIGHT_COLOR_KEYS[i])]
		var wide_color := Color(color.r, color.g, color.b, PropsData.GATE_LIGHT_WIDE_ALPHA)
		var sharp_color := Color(color.r, color.g, color.b, 0.9)
		var wide_rows: Array = []
		var sharp_rows: Array = []
		for side in [-1.0, 1.0]:
			var x: float = rect.get_center().x + float(side) * (rect.size.x * 0.5 + PropsData.GATE_LIGHT_GAP)
			var line := PackedVector2Array([Vector2(x, rect.position.y), Vector2(x, rect.end.y)])
			for piece in _floor_pieces(line):
				var first: Vector2 = piece[0]
				var last: Vector2 = piece[piece.size() - 1]
				var length: float = first.distance_to(last)
				if length <= PropsData.GATE_LIGHT_END_INSET * 2.0 + 1.0:
					continue
				var dir: Vector2 = (last - first) / length
				var cut := PackedVector2Array([first + dir * PropsData.GATE_LIGHT_END_INSET, last - dir * PropsData.GATE_LIGHT_END_INSET])
				wide_rows.append([cut, wide_color, PropsData.GATE_LIGHT_WIDE_WIDTH])
				sharp_rows.append([cut, sharp_color, PropsData.GATE_LIGHT_WIDTH])
		var node: Node2D = LINES_SCRIPT.new()
		node.name = "GateLight%d" % (i + 1)
		node.lines = wide_rows + sharp_rows
		node.z_index = PropsData.Z_LINE
		add_child(node)
		_gate_lights.append([node, String(PropsData.GATE_NODE_NAMES[i])])


func _floor_pieces(line: PackedVector2Array) -> Array:
	var out: Array = []
	for poly in _floors:
		for piece in Geometry2D.intersect_polyline_with_polygon(line, poly):
			if piece.size() >= 2:
				out.append(piece)
	return out


func _is_floor(p: Vector2) -> bool:
	for poly in _floors:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


func _outward(a: Vector2, b: Vector2) -> Vector2:
	var length: float = a.distance_to(b)
	if length < 1.0:
		return Vector2.ZERO
	var dir: Vector2 = (b - a) / length
	var out: Vector2 = Vector2(-dir.y, dir.x)
	if _is_floor((a + b) * 0.5 + out * 2.0):
		out = -out
	return out
