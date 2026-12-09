extends Control
## Last Signal — command_center puzzle 2: antenna tuning (cc2).
##
## Two waves are drawn: the target wave (dim amber) and the antenna's own
## wave (bright cyan). Two sliders set the antenna's wave: its frequency
## (how many waves fit in the window) and its amplitude (how tall they
## are), seven steps each. Goal: lay the cyan wave exactly on the amber
## one. A "signal strength" bar shows how close the two sliders are to the
## target. Everything is drawn with _draw (coded shapes, no art).
##
## Always solvable: the target is one of the seven steps of each slider,
## and every slider can reach every step. The start of each slider is never
## its target step, so the puzzle never starts solved. Tuning stops
## (locked) the moment both sliders sit on the target.
##
## Keyboard: W/S (up/down) pick a slider, A/D (left/right) move it one
## step. The popup reports the arrows/WASD through direction_pressed and
## the panel calls handle_direction(). Mouse: press a slider to put its
## handle there, or press and drag along it.

signal changed
signal completed

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")

const KNOB_COUNT := 2
## Number of steps of each slider: frequency (1..7 waves) and amplitude
## (1..7 height steps).
const KNOB_LEVELS := [7, 7]
const KNOB_NAMES := ["فرکانس", "دامنه"]
## Largest possible distance (in steps) between the sliders and the target.
const MAX_DISTANCE := 12
const AMPLITUDE_STEP := 5.0
const WAVE_POINTS := 96
const STRENGTH_TEXT := "قدرت سیگنال"
const DONE_TEXT := "موج‌ها یکی شد"
const HINT_TEXT := "W / S انتخاب — A / D تغییر یک پله — موس: بکش"
const PERSIAN_DIGITS := "۰۱۲۳۴۵۶۷۸۹"

# Drawing (pixels inside the popup's content area).
const PLOT_PAD := 10.0
const PLOT_TOP := 2.0
const PLOT_HEIGHT := 84.0
const STRENGTH_Y := 94.0
const STRENGTH_HEIGHT := 12.0
const ROW_TOP := 128.0
const ROW_STEP := 30.0
const TRACK_X := 30.0
const STEP_WIDTH := 44.0
const BAND_HEIGHT := 26.0
const HANDLE_RADIUS := 9.0
const TICK_HEIGHT := 5.0
const NAME_WIDTH := 140.0
const LABEL_HEIGHT := 20.0
const STATUS_FONT_SIZE := 13
const HINT_FONT_SIZE := 11
const NAME_FONT_SIZE := 13
const PLOT_COLOR := Color(0.06, 0.1, 0.15)
const PLOT_BORDER_COLOR := Color(0.3, 0.4, 0.5, 0.8)
const AXIS_COLOR := Color(0.3, 0.4, 0.5, 0.5)
const TARGET_COLOR := Color(1.0, 0.75, 0.3, 0.6)
const WAVE_COLOR := Color(0.4, 0.9, 1.0)
const DONE_COLOR := Color(0.35, 1.0, 0.5)
const TRACK_COLOR := Color(0.3, 0.4, 0.5)
const STRENGTH_BG_COLOR := Color(0.1, 0.14, 0.2)
const STRENGTH_COLOR := Color(1.0, 0.75, 0.3)
const CURSOR_COLOR := Color(0.85, 0.97, 1.0)
const STATUS_COLOR := Color(0.85, 0.95, 1.0)
const HINT_COLOR := Color(0.65, 0.72, 0.8)

## Step (0 .. KNOB_LEVELS[i] - 1) of each slider and the target's.
var values: Array[int] = [0, 0]
var target: Array[int] = [0, 0]
## The slider the keyboard moves.
var selected: int = 0
## Set when the waves are one: input is ignored until reset().
var locked: bool = false
var status_text: String = ""

var _pressing_knob: int = -1
var _status_label: Label = null
var _hint_label: Label = null
var _strength_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for knob in KNOB_COUNT:
		var name_label := _make_label("Name%d" % knob, NAME_FONT_SIZE, STATUS_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
		name_label.text = KNOB_NAMES[knob]
		add_child(name_label)
		_place_right(name_label, ROW_TOP + ROW_STEP * float(knob) - LABEL_HEIGHT * 0.5)
	_strength_label = _make_label("StrengthLabel", NAME_FONT_SIZE, STATUS_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	_strength_label.text = STRENGTH_TEXT
	add_child(_strength_label)
	_place_right(_strength_label, STRENGTH_Y + STRENGTH_HEIGHT * 0.5 - LABEL_HEIGHT * 0.5)
	_status_label = _make_label("StatusLabel", STATUS_FONT_SIZE, STATUS_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_status_label)
	_status_label.anchor_right = 1.0
	_status_label.offset_top = ROW_TOP + ROW_STEP * float(KNOB_COUNT - 1) + BAND_HEIGHT * 0.5 + 4.0
	_status_label.offset_bottom = _status_label.offset_top + LABEL_HEIGHT
	_hint_label = _make_label("HintLabel", HINT_FONT_SIZE, HINT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.text = HINT_TEXT
	add_child(_hint_label)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_top = -20.0
	_refresh_status()


# --- logic (no drawing, no tree needed) -------------------------------

## A new puzzle: a random target, and a start that differs from the target
## on every slider; nothing is locked. seed_value 0 = random.
func reset(seed_value: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		target[knob] = rng.randi_range(0, levels - 1)
		var start: int = rng.randi_range(0, levels - 2)
		if start >= target[knob]:
			start += 1
		values[knob] = start
	selected = 0
	locked = false
	_pressing_knob = -1
	_refresh_status()
	queue_redraw()


## True when the target and the start are legal steps and no slider starts
## on its target: the puzzle can be solved and is not solved yet.
func is_valid_layout() -> bool:
	if values.size() != KNOB_COUNT or target.size() != KNOB_COUNT:
		return false
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		if target[knob] < 0 or target[knob] >= levels or values[knob] < 0 or values[knob] >= levels:
			return false
	return not is_solved() and matched_count() == 0


## How many sliders sit on the target step.
func matched_count() -> int:
	var count := 0
	for knob in KNOB_COUNT:
		if values[knob] == target[knob]:
			count += 1
	return count


func is_solved() -> bool:
	return matched_count() == KNOB_COUNT


## Total distance (in steps) of the sliders from the target.
func distance() -> int:
	var total := 0
	for knob in KNOB_COUNT:
		total += absi(values[knob] - target[knob])
	return total


## How close the sliders are to the target: 0.0 (far) .. 1.0 (on it).
func signal_strength() -> float:
	return clampf(1.0 - float(distance()) / float(MAX_DISTANCE), 0.0, 1.0)


## Puts slider `knob` on `step` (clamped to the slider). False when ignored
## (locked, or no such slider). Reaching the target with both sliders locks
## the puzzle and emits `completed`.
func set_value(knob: int, step: int) -> bool:
	if locked or knob < 0 or knob >= KNOB_COUNT:
		return false
	var levels: int = KNOB_LEVELS[knob]
	var before: int = values[knob]
	values[knob] = clampi(step, 0, levels - 1)
	changed.emit()
	if is_solved():
		locked = true
		SFX.play(self, SFX.SOUND_BEEP)
		_refresh_status()
		queue_redraw()
		completed.emit()
		return true
	if values[knob] != before:
		SFX.play(self, SFX.SOUND_CLICK)
	_refresh_status()
	queue_redraw()
	return true


## Moves slider `knob` by `delta` steps (stops at the ends).
func nudge(knob: int, delta: int) -> bool:
	if knob < 0 or knob >= KNOB_COUNT:
		return false
	return set_value(knob, values[knob] + delta)


## Keyboard: up/down pick a slider, left/right move it one step.
func handle_direction(direction: Vector2i) -> void:
	if locked:
		return
	if direction == Vector2i.UP:
		selected = maxi(0, selected - 1)
	elif direction == Vector2i.DOWN:
		selected = mini(KNOB_COUNT - 1, selected + 1)
	elif direction == Vector2i.LEFT:
		nudge(selected, -1)
	elif direction == Vector2i.RIGHT:
		nudge(selected, 1)
	queue_redraw()


## Height (px) of a wave with these two slider steps at x = t (0..1 of the
## window), measured upwards from the centre line.
func wave_height(params: Array[int], t: float) -> float:
	var waves: float = float(params[0] + 1)
	var amplitude: float = float(params[1] + 1) * AMPLITUDE_STEP
	return amplitude * sin(TAU * waves * t)


func _fa(value: int) -> String:
	var out := ""
	for ch in str(value):
		out += PERSIAN_DIGITS[int(ch)]
	return out


func _refresh_status() -> void:
	if locked:
		status_text = DONE_TEXT
	else:
		status_text = "%s از %s دستگیره روی موج هدفه" % [_fa(matched_count()), _fa(KNOB_COUNT)]
	if _status_label != null:
		_status_label.text = status_text


# --- mouse -------------------------------------------------------------

## Centre of the handle of slider `knob` on step `step`.
func step_pos(knob: int, step: int) -> Vector2:
	return Vector2(TRACK_X + STEP_WIDTH * float(step), ROW_TOP + ROW_STEP * float(knob))


## Which slider the point is on, or -1 (the row's whole band counts, so a
## drag may leave the line a little).
func knob_at(pos: Vector2) -> int:
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		var left: float = TRACK_X - HANDLE_RADIUS
		var width: float = STEP_WIDTH * float(levels - 1) + HANDLE_RADIUS * 2.0
		var band := Rect2(Vector2(left, ROW_TOP + ROW_STEP * float(knob) - BAND_HEIGHT * 0.5), Vector2(width, BAND_HEIGHT))
		if band.has_point(pos):
			return knob
	return -1


## The step of slider `knob` nearest to x (clamped to the slider's ends).
func step_at(knob: int, x: float) -> int:
	var levels: int = KNOB_LEVELS[knob]
	return clampi(roundi((x - TRACK_X) / STEP_WIDTH), 0, levels - 1)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if not button.pressed:
			_pressing_knob = -1
			return
		if locked:
			return
		var hit: int = knob_at(button.position)
		if hit >= 0:
			_pressing_knob = hit
			selected = hit
			set_value(hit, step_at(hit, button.position.x))
			accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _pressing_knob >= 0 and not locked:
		set_value(_pressing_knob, step_at(_pressing_knob, motion.position.x))
		accept_event()


# --- drawing -----------------------------------------------------------

func _draw() -> void:
	var plot := Rect2(Vector2(PLOT_PAD, PLOT_TOP), Vector2(size.x - PLOT_PAD * 2.0, PLOT_HEIGHT))
	draw_rect(plot, PLOT_COLOR)
	draw_rect(plot, PLOT_BORDER_COLOR, false, 1.0)
	var mid: float = plot.position.y + plot.size.y * 0.5
	draw_line(Vector2(plot.position.x, mid), Vector2(plot.end.x, mid), AXIS_COLOR, 1.0)
	draw_polyline(_wave_points(target, plot), TARGET_COLOR, 4.0, true)
	draw_polyline(_wave_points(values, plot), DONE_COLOR if locked else WAVE_COLOR, 2.0, true)
	var strength_width: float = size.x - NAME_WIDTH - PLOT_PAD * 2.0 - TRACK_X
	var strength_box := Rect2(Vector2(TRACK_X - HANDLE_RADIUS, STRENGTH_Y), Vector2(strength_width, STRENGTH_HEIGHT))
	draw_rect(strength_box, STRENGTH_BG_COLOR)
	draw_rect(Rect2(strength_box.position, Vector2(strength_box.size.x * signal_strength(), strength_box.size.y)), DONE_COLOR if locked else STRENGTH_COLOR)
	draw_rect(strength_box, PLOT_BORDER_COLOR, false, 1.0)
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		var left: Vector2 = step_pos(knob, 0)
		var right: Vector2 = step_pos(knob, levels - 1)
		draw_line(left, right, TRACK_COLOR, 3.0)
		for step in levels:
			var tick: Vector2 = step_pos(knob, step)
			draw_line(tick + Vector2(0, -TICK_HEIGHT), tick + Vector2(0, TICK_HEIGHT), TRACK_COLOR, 2.0)
		var handle: Vector2 = step_pos(knob, values[knob])
		draw_circle(handle, HANDLE_RADIUS, DONE_COLOR if locked else WAVE_COLOR)
		if not locked and knob == selected:
			draw_arc(handle, HANDLE_RADIUS + 4.0, 0.0, TAU, 28, CURSOR_COLOR, 2.0)


func _wave_points(params: Array[int], plot: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var mid: float = plot.position.y + plot.size.y * 0.5
	for i in WAVE_POINTS + 1:
		var t: float = float(i) / float(WAVE_POINTS)
		points.append(Vector2(plot.position.x + plot.size.x * t, mid - wave_height(params, t)))
	return points


## A label that hangs off the right edge (the names, the strength caption).
func _place_right(label: Label, top: float) -> void:
	label.anchor_left = 1.0
	label.anchor_right = 1.0
	label.offset_left = -NAME_WIDTH - PLOT_PAD
	label.offset_right = -PLOT_PAD
	label.offset_top = top
	label.offset_bottom = top + LABEL_HEIGHT


func _make_label(label_name: String, font_size: int, color: Color, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
