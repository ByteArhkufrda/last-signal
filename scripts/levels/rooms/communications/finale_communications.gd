extends CanvasLayer
## Last Signal — communications finale (port step 2).
## Ported from the core_chamber branch; the logic is unchanged.
##
## Plays after the third heartbeat round, once the popup has closed: the
## lights dim (a dark overlay over the room), the camera shakes, and the
## AI's last message is typed out letter by letter, exactly FINAL_MESSAGE.
## It stays up for a moment, the lights come back, and `finished` is
## emitted. The console then reports the puzzle as solved (mission 3/3,
## third gate, core_shutdown).
##
## The game is frozen while it plays (get_tree().paused, this node runs in
## PROCESS_MODE_ALWAYS), the same way the popup base does it, and the
## previous paused state comes back at the end. Like the popup, it
## re-pauses the tree if something un-pauses it (the pause menu's Esc).
##
## Nothing here depends on real time: step(delta) advances everything
## (_process calls it; tests call it directly), and the shake is drawn from
## a seeded generator, so the same steps always give the same result.
##
## Phases: DIM (lights go down, camera shakes) -> TYPE (after TYPE_DELAY the
## message appears, one letter every TYPE_INTERVAL) -> HOLD -> LIGHTS (back
## up) -> DONE.
##
## The finale starts when the popup closes after the third heartbeat round,
## that is right after the last task is solved (not when the console is
## opened). The lights go down in silence. The screen starts to shake only
## when they are all the way down (SHAKE_START seconds after the start), and
## that is the one heavy moment.
##
## Sound (AudioManager names only, patches 4, 5 and 9): nothing at the start;
## JOLT_SOUND at the moment the shake begins, SHAKE_SOUND once, SHAKE_SOUND_DELAY
## seconds after that (the delay keeps the two off the same frame). The last
## letter of the message is the heavy, frightening moment: the AI's own voice
## (MESSAGE_END_SOUND, on the AI bus with its reverb and distortion) at once and
## a crash of static (MESSAGE_END_TAIL_SOUND) MESSAGE_END_TAIL_DELAY seconds
## later. END_SOUND plays when the lights come back (not at the very end: the
## third gate opens with its own hydraulic sound at that moment). Each plays
## once per run. The tree is paused meanwhile; the AudioManager runs in
## PROCESS_MODE_ALWAYS.

signal finished

const LAYER_NUMBER := 20
## Sounds (AudioManager names).
const JOLT_SOUND := "sting"
const SHAKE_SOUND := "zap"
const END_SOUND := "sting"
const SHAKE_SOUND_DELAY := 0.25
const MESSAGE_END_SOUND := "glitch"
const MESSAGE_END_TAIL_SOUND := "noise"
const MESSAGE_END_TAIL_DELAY := 0.3
const PROCESS_PRIORITY := 1000
const FINAL_MESSAGE := "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن."
const DIM_COLOR := Color(0.0, 0.0, 0.04)
const DIM_ALPHA := 0.8
const DIM_TIME := 1.2
const TYPE_DELAY := 0.5
const TYPE_INTERVAL := 0.07
const HOLD_TIME := 2.2
const LIGHTS_TIME := 1.0
## The camera is still while the lights go down; it shakes from SHAKE_START
## seconds after the start (the lights are fully down then) for SHAKE_TIME
## seconds, fading out.
const SHAKE_START := 1.2
const SHAKE_TIME := 3.0
const SHAKE_AMPLITUDE := 3.0
const SHAKE_SEED := 5
const MESSAGE_FONT_SIZE := 16
const MESSAGE_COLOR := Color(0.45, 1.0, 0.75)
const MESSAGE_BG := Color(0.02, 0.05, 0.06, 0.85)
const MESSAGE_RECT_MARGIN := Vector4(24, 0, 24, 40)  # left, top, right, bottom
const MESSAGE_HEIGHT := 44.0
const PHASE_IDLE := 0
const PHASE_DIM := 1
const PHASE_TYPE := 2
const PHASE_HOLD := 3
const PHASE_LIGHTS := 4
const PHASE_DONE := 5

var phase: int = PHASE_IDLE
var running: bool = false
## Letters of FINAL_MESSAGE shown so far.
var typed_count: int = 0
## Current darkness 0 .. DIM_ALPHA (what the overlay shows).
var dim_alpha: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO

var _shake_started: bool = false
var _zap_played: bool = false
var _tail_played: bool = true
var _t: float = 0.0
var _total_time: float = 0.0
var _was_paused: bool = false
var _camera: Camera2D = null
var _camera_base: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _dim: ColorRect = null
var _message: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = PROCESS_PRIORITY
	layer = LAYER_NUMBER
	visible = false
	_build_ui()


## Starts the finale. `camera` (may be null) is shaken and put back at the
## end. False when it is already running.
func start(camera: Camera2D = null) -> bool:
	if running or not is_inside_tree() or _message == null:
		return false
	running = true
	phase = PHASE_DIM
	_t = 0.0
	_total_time = 0.0
	typed_count = 0
	dim_alpha = 0.0
	shake_offset = Vector2.ZERO
	_rng.seed = SHAKE_SEED
	_camera = camera
	if _camera != null:
		_camera_base = _camera.offset
	var tree := get_tree()
	_was_paused = tree.paused
	tree.paused = true
	_apply()
	visible = true
	_shake_started = false
	_zap_played = false
	_tail_played = true
	return true


## Advances the finale (called from _process; tests call it directly).
func step(delta: float) -> void:
	if not running:
		return
	_t += delta
	_total_time += delta
	var shake_time: float = _total_time - SHAKE_START
	if shake_time >= 0.0 and not _shake_started:
		_shake_started = true
		_play_sound(JOLT_SOUND)
	if _shake_started and not _zap_played and shake_time >= SHAKE_SOUND_DELAY:
		_zap_played = true
		_play_sound(SHAKE_SOUND)
	match phase:
		PHASE_DIM:
			dim_alpha = DIM_ALPHA * clampf(_t / DIM_TIME, 0.0, 1.0)
			if _t >= DIM_TIME + TYPE_DELAY:
				phase = PHASE_TYPE
				_t = 0.0
		PHASE_TYPE:
			typed_count = mini(FINAL_MESSAGE.length(), int(_t / TYPE_INTERVAL))
			if typed_count >= FINAL_MESSAGE.length():
				phase = PHASE_HOLD
				_t = 0.0
				_tail_played = false
				_play_sound(MESSAGE_END_SOUND)
		PHASE_HOLD:
			if not _tail_played and _t >= MESSAGE_END_TAIL_DELAY:
				_tail_played = true
				_play_sound(MESSAGE_END_TAIL_SOUND)
			if _t >= HOLD_TIME:
				phase = PHASE_LIGHTS
				_t = 0.0
				_play_sound(END_SOUND)
		PHASE_LIGHTS:
			dim_alpha = DIM_ALPHA * (1.0 - clampf(_t / LIGHTS_TIME, 0.0, 1.0))
			if _t >= LIGHTS_TIME:
				_finish()
				return
	var strength: float = 0.0
	if shake_time >= 0.0:
		strength = clampf(1.0 - shake_time / SHAKE_TIME, 0.0, 1.0)
	shake_offset = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * SHAKE_AMPLITUDE * strength
	_apply()


func _process(delta: float) -> void:
	if not running:
		return
	if not get_tree().paused:
		get_tree().paused = true
	step(delta)


func _finish() -> void:
	running = false
	phase = PHASE_DONE
	dim_alpha = 0.0
	shake_offset = Vector2.ZERO
	_apply()
	if _camera != null and is_instance_valid(_camera):
		_camera.offset = _camera_base
	_camera = null
	visible = false
	get_tree().paused = _was_paused
	finished.emit()


## Pushes the state onto the overlay, the message and the camera.
func _apply() -> void:
	if _dim == null:
		return
	_dim.color = Color(DIM_COLOR, dim_alpha)
	_message.text = FINAL_MESSAGE
	_message.visible_characters = typed_count
	_message.visible = typed_count > 0
	if _camera != null and is_instance_valid(_camera):
		_camera.offset = _camera_base + shake_offset


func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(DIM_COLOR, 0.0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message = Label.new()
	_message.name = "Message"
	_message.text_direction = Control.TEXT_DIRECTION_RTL
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.add_theme_font_size_override("font_size", MESSAGE_FONT_SIZE)
	_message.add_theme_color_override("font_color", MESSAGE_COLOR)
	var style := StyleBoxFlat.new()
	style.bg_color = MESSAGE_BG
	style.set_corner_radius_all(4)
	_message.add_theme_stylebox_override("normal", style)
	_message.visible = false
	add_child(_message)
	_message.anchor_left = 0.0
	_message.anchor_right = 1.0
	_message.anchor_top = 1.0
	_message.anchor_bottom = 1.0
	_message.offset_left = MESSAGE_RECT_MARGIN.x
	_message.offset_right = -MESSAGE_RECT_MARGIN.z
	_message.offset_bottom = -MESSAGE_RECT_MARGIN.w
	_message.offset_top = -MESSAGE_RECT_MARGIN.w - MESSAGE_HEIGHT


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe:
## without an AudioManager, or outside the tree, nothing happens.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
