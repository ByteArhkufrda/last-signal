extends CanvasLayer
## Last Signal — core_chamber corrupted AI message (step 6 of 6).
##
## A short banner at the top of the screen for the AI's "broken" message:
## some of its characters are unreadable (# % ~). Each puzzle shows its own
## message the first time it opens. The popup dims the world and hides
## bubbles and the HUD, so the banner lives on its own layer above the
## popup, runs in PROCESS_MODE_ALWAYS and flickers a little while it shows.
##
## Nothing depends on real time: step(delta) advances it (_process calls it;
## tests call it directly), and the flicker is a fixed pattern.

const LAYER_NUMBER := 11
const SHOW_TIME := 3.2
const FLICKER_RATE := 6.0
const FLICKER_LOW_ALPHA := 0.35
## Characters the corrupted messages use in place of lost letters.
const GARBLE_CHARS := "#%~"
const FONT_SIZE := 14
const TEXT_COLOR := Color(1.0, 0.55, 0.4)
const BG_COLOR := Color(0.08, 0.02, 0.02, 0.88)
const MARGIN_TOP := 14.0
const HEIGHT := 32.0
const MARGIN_SIDE := 40.0

var running: bool = false
var text: String = ""
## How many messages were shown over the banner's life.
var show_count: int = 0

var _time: float = 0.0
var _label: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER_NUMBER
	visible = false
	_label = Label.new()
	_label.name = "GlitchLabel"
	_label.text_direction = Control.TEXT_DIRECTION_RTL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", TEXT_COLOR)
	var style := StyleBoxFlat.new()
	style.bg_color = BG_COLOR
	style.set_corner_radius_all(4)
	_label.add_theme_stylebox_override("normal", style)
	add_child(_label)
	_label.anchor_right = 1.0
	_label.offset_left = MARGIN_SIDE
	_label.offset_right = -MARGIN_SIDE
	_label.offset_top = MARGIN_TOP
	_label.offset_bottom = MARGIN_TOP + HEIGHT


## Shows `message` for SHOW_TIME seconds.
func show_text(message: String) -> void:
	text = message
	_time = 0.0
	running = true
	show_count += 1
	_label.text = message
	_label.modulate.a = 1.0
	visible = true


## Advances the banner (called from _process; tests call it directly).
func step(delta: float) -> void:
	if not running:
		return
	_time += delta
	if _time >= SHOW_TIME:
		running = false
		visible = false
		return
	var dim: bool = int(_time * FLICKER_RATE) % 3 == 2
	_label.modulate.a = FLICKER_LOW_ALPHA if dim else 1.0


func _process(delta: float) -> void:
	step(delta)
