extends CanvasLayer
## Last Signal — communications room ambient light and screen-edge shadow (D2).
##
## Standalone only. One CanvasLayer, below the HUD (same layer number, and
## the room is earlier in the tree), with two full-screen rectangles that
## never take the mouse:
## - the wash: a very soft additive colour whose strength swells with the
##   core's rhythm (two close beats, then a pause: core_communications.gd's
##   pulse_at) and whose colour follows how far the player has come
##   (blue-grey at the entrance, turquoise, then red at the core). One
##   colour change per frame: that is all the cost;
## - the vignette: the screen edge darkens (a tiny shader, written here as
##   code: no resource file).
## The beat is read from its own clock, which starts with the room like the
## core's own; it stops while the tree is paused, as the core does.
## Shutdown: power_down() (the room calls it on core_shutdown) makes the beat
## calm down and then the wash fade to nothing (PropsData.SHUTDOWN_*); the
## vignette stays.

const DecorData := preload("res://scripts/levels/rooms/communications/decor_data_communications.gd")
const PropsData := preload("res://scripts/levels/rooms/communications/decor_props_data_communications.gd")
const CORE_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/core_communications.gd")

const VIGNETTE_CODE := """shader_type canvas_item;
uniform vec4 tint = vec4(0.0, 0.01, 0.03, 1.0);
uniform float strength = 0.6;
uniform float inner = 0.55;
uniform float outer = 1.2;
void fragment() {
	float d = length((UV - vec2(0.5)) * 2.0);
	float v = smoothstep(inner, outer, d);
	COLOR = vec4(tint.rgb, v * strength);
}
"""

## Set by the room before it enters the tree: the progress 0 line.
var spawn_x: float = 0.0

var wash: ColorRect = null
var vignette: ColorRect = null

var _time: float = 0.0
var _progress: float = 0.0
## Seconds since the core's shutdown; negative while the core is alive.
var _shutdown_since: float = -1.0


func _ready() -> void:
	layer = PropsData.AMBIENT_LAYER
	vignette = _full_rect("Vignette")
	var shader := Shader.new()
	shader.code = VIGNETTE_CODE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	shader_material.set_shader_parameter("tint", PropsData.VIGNETTE_COLOR)
	shader_material.set_shader_parameter("strength", PropsData.VIGNETTE_STRENGTH)
	shader_material.set_shader_parameter("inner", PropsData.VIGNETTE_INNER)
	shader_material.set_shader_parameter("outer", PropsData.VIGNETTE_OUTER)
	vignette.material = shader_material
	wash = _full_rect("Wash")
	var add_material := CanvasItemMaterial.new()
	add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	wash.material = add_material
	step(0.0)


func _process(delta: float) -> void:
	step(delta)


## The core shut down: the wash calms and fades out. Safe to call twice.
func power_down() -> void:
	if _shutdown_since < 0.0:
		_shutdown_since = 0.0


func is_powered_down() -> bool:
	return _shutdown_since >= 0.0


## Advances the clock and recolours the wash (the tests call it directly).
func step(delta: float) -> void:
	_time += delta
	if _shutdown_since >= 0.0:
		_shutdown_since += delta
	var target: float = _player_progress()
	_progress = move_toward(_progress, target, delta * PropsData.AMBIENT_FOLLOW_SPEED)
	if wash != null:
		var color: Color = colour_at(_progress)
		color.a = alpha_at(_time, _shutdown_since)
		wash.color = color


## The wash strength at time t: a faint floor, plus the core's rhythm.
## `since` is the seconds after the core's shutdown (negative: alive): the
## rhythm calms down first, then the whole wash fades out.
static func alpha_at(seconds: float, since: float = -1.0) -> float:
	var pulse: float = CORE_SCRIPT.pulse_at(seconds) * PropsData.shutdown_calm(since)
	return (PropsData.AMBIENT_BASE_ALPHA + PropsData.AMBIENT_PULSE_ALPHA * pulse) * PropsData.shutdown_fade(since)


## The wash colour for a progress of 0 (entrance) .. 1 (core).
static func colour_at(progress_value: float) -> Color:
	return DecorData.gradient(PropsData.AMBIENT_STOPS, progress_value)


func progress_now() -> float:
	return _progress


func _player_progress() -> float:
	if not is_inside_tree():
		return 0.0
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null or not (player is Node2D):
		return 0.0
	return DecorData.progress((player as Node2D).global_position.x, spawn_x)


func _full_rect(rect_name: String) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = rect_name
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	return rect
