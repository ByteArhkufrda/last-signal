extends Control
## Last Signal — command_center puzzle 2: antenna tuning (cc2, rebuilt in cc5).
##
## An oscilloscope: a dark screen with a fine grid, the target wave (dim
## amber) and the antenna's own wave (bright cyan). Three knobs set the
## antenna's wave: frequency (how many waves fit in the window), amplitude
## (how tall they are) and phase (where the wave starts), seven steps each.
## Goal: lay the cyan wave exactly on the amber one. The "signal strength"
## bar shows how close the knobs are to the target. Everything is drawn with
## _draw (coded shapes, no art); the look comes from style_command_center.gd.
##
## Always solvable: the target is one of the seven steps of each knob, and
## every knob can reach every step. No knob starts on its target step, so
## the puzzle never starts solved.
##
## Locking is not instant: when all three knobs sit on the target, the "lock"
## bar fills for LOCK_TIME seconds; when any knob leaves the target, the bar
## drops back to zero. A full bar locks the puzzle (`locked`, `completed`).
##
## Interference: while the puzzle is not locked, about every JITTER_INTERVAL
## seconds one knob is bumped one step. That knob blinks for BLINK_TIME
## seconds before the bump, so the player can see it coming. There is no
## failure and no ending timer: you just tune again. Time only runs while
## the popup is open (step() is driven by _process, and _process skips the
## frames in which the popup it lives in is closed).
##
## Keyboard: W/S (up/down) pick a knob, A/D (left/right) move it one step.
## The popup reports the arrows/WASD through direction_pressed and the panel
## calls handle_direction(). Mouse: press a knob's track to put its handle
## there, or press and drag along it. The hint line is the popup's
## (`popup_hint`).
##
## Sounds (sfx_command_center.gd): every step click, a full lock bar beep_s,
## every bump glitch.

signal changed
signal completed

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")
const STYLE: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")

const KNOB_COUNT := 3
## Number of steps of each knob: frequency (1..7 waves), amplitude (1..7
## height steps) and phase (7 starting points around the circle).
const KNOB_LEVELS := [7, 7, 7]
const KNOB_NAMES := ["فرکانس", "دامنه", "فاز"]
## Largest possible distance (in steps) between the knobs and the target.
const MAX_DISTANCE := 18
const AMPLITUDE_STEP := 5.0
const WAVE_POINTS := 96
## Seconds the lock bar needs to fill while all three knobs are on target.
const LOCK_TIME := 1.5
## Seconds between two bumps, and how long the knob blinks before a bump.
const JITTER_INTERVAL := 4.0
const BLINK_TIME := 0.6
## The blink changes between bright and dim this often.
const BLINK_STEP := 0.1
## step() cuts a long delta into pieces of at most this many seconds.
const MAX_SLICE := 0.1
const STRENGTH_TEXT := "قدرت سیگنال"
const LOCK_CAPTION := "قفل"
const DONE_TEXT := "موج‌ها یکی شد"
const LOCKING_TEXT := "سیگنال داره قفل می‌شه…"
const WARN_TEXT := "پارازیت! یکی از دستگیره‌ها داره می‌پره"
const HINT_TEXT := "W / S انتخاب — A / D یک پله — موس: بکش — Esc بستن"

# Drawing (pixels inside the popup's content area).
const PLOT_TOP := 0.0
const PLOT_HEIGHT := 78.0
const GRID_STEP := 13.0
const STRENGTH_Y := 88.0
const LOCK_Y := 104.0
const BAR_HEIGHT := 10.0
const ROW_TOP := 134.0
const ROW_STEP := 26.0
const TRACK_X := 26.0
const STEP_WIDTH := 44.0
const BAND_HEIGHT := 24.0
const HANDLE_RADIUS := 8.0
const TICK_HEIGHT := 4.0
const NAME_WIDTH := 110.0
const LABEL_HEIGHT := 20.0
const SCREEN_BORDER_COLOR := Color(0.3, 0.9, 1.0, 0.45)
const AXIS_COLOR := Color(0.3, 0.9, 1.0, 0.22)
const TARGET_COLOR := Color(1.0, 0.75, 0.3, 0.5)
const WAVE_COLOR := Color(0.4, 0.95, 1.0)
const TRACK_COLOR := Color(0.3, 0.4, 0.5)
const BAR_BG_COLOR := Color(0.1, 0.14, 0.2)
const CURSOR_COLOR := Color(0.95, 0.99, 1.0)
const WARN_COLOR := Color(1.0, 0.35, 0.25)

## Step (0 .. KNOB_LEVELS[i] - 1) of each knob and the target's.
var values: Array[int] = [0, 0, 0]
var target: Array[int] = [0, 0, 0]
## The knob the keyboard moves.
var selected: int = 0
## Set when the lock bar is full: input is ignored until reset().
var locked: bool = false
## 0.0 .. 1.0: how full the lock bar is.
var lock_progress: float = 0.0
## Seconds until the next bump.
var jitter_left: float = JITTER_INTERVAL
## The knob that blinks now (-1: none) and the way its bump will go (-1/+1).
var jitter_knob: int = -1
var jitter_dir: int = 0
var status_text: String = ""
## The hint line the popup shows for this puzzle (panel_command_center.gd).
var popup_hint: String = HINT_TEXT

var _rng := RandomNumberGenerator.new()
var _pressing_knob: int = -1
var _status_label: Label = null
var _strength_label: Label = null
var _lock_label: Label = null
var _name_labels: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for knob in KNOB_COUNT:
		var name_label: Label = STYLE.make_label("Name%d" % knob, STYLE.FONT_BODY, STYLE.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		name_label.text = KNOB_NAMES[knob]
		add_child(name_label)
		_place_right(name_label, ROW_TOP + ROW_STEP * float(knob) - LABEL_HEIGHT * 0.5)
		_name_labels.append(name_label)
	_strength_label = STYLE.make_label("StrengthLabel", STYLE.FONT_BODY, STYLE.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_strength_label.text = STRENGTH_TEXT
	add_child(_strength_label)
	_place_right(_strength_label, STRENGTH_Y + BAR_HEIGHT * 0.5 - LABEL_HEIGHT * 0.5)
	_lock_label = STYLE.make_label("LockLabel", STYLE.FONT_BODY, STYLE.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_lock_label.text = LOCK_CAPTION
	add_child(_lock_label)
	_place_right(_lock_label, LOCK_Y + BAR_HEIGHT * 0.5 - LABEL_HEIGHT * 0.5)
	_status_label = STYLE.add_status_line(self)
	_refresh_status()


# --- logic (no drawing, no tree needed) -------------------------------

## A new puzzle: a random target, and a start that differs from the target
## on every knob; nothing is locked, the lock bar is empty and the first
## bump is JITTER_INTERVAL away. seed_value 0 = random; the same seed gives
## the same target, start and bumps.
func reset(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		target[knob] = _rng.randi_range(0, levels - 1)
		var start: int = _rng.randi_range(0, levels - 2)
		if start >= target[knob]:
			start += 1
		values[knob] = start
	selected = 0
	locked = false
	lock_progress = 0.0
	jitter_left = JITTER_INTERVAL
	jitter_knob = -1
	jitter_dir = 0
	_pressing_knob = -1
	_refresh_status()
	queue_redraw()


## True when the target and the start are legal steps and no knob starts
## on its target: the puzzle can be solved and is not solved yet.
func is_valid_layout() -> bool:
	if values.size() != KNOB_COUNT or target.size() != KNOB_COUNT:
		return false
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		if target[knob] < 0 or target[knob] >= levels or values[knob] < 0 or values[knob] >= levels:
			return false
	return not is_solved() and matched_count() == 0


## How many knobs sit on the target step.
func matched_count() -> int:
	var count := 0
	for knob in KNOB_COUNT:
		if values[knob] == target[knob]:
			count += 1
	return count


## True while all three knobs are on the target (the lock bar fills, or is
## full). Only `locked` means the puzzle is finished.
func is_solved() -> bool:
	return matched_count() == KNOB_COUNT


## Total distance (in steps) of the knobs from the target.
func distance() -> int:
	var total := 0
	for knob in KNOB_COUNT:
		total += absi(values[knob] - target[knob])
	return total


## How close the knobs are to the target: 0.0 (far) .. 1.0 (on it).
func signal_strength() -> float:
	return clampf(1.0 - float(distance()) / float(MAX_DISTANCE), 0.0, 1.0)


## True while a knob blinks (a bump is about to happen).
func is_warning() -> bool:
	return jitter_knob >= 0


## Puts knob `knob` on `step_index` (clamped to the knob). False when ignored
## (locked, or no such knob). A knob that leaves the target empties the lock
## bar at once; the lock itself comes from step(), when the bar is full.
func set_value(knob: int, step_index: int) -> bool:
	if locked or knob < 0 or knob >= KNOB_COUNT:
		return false
	var levels: int = KNOB_LEVELS[knob]
	var before: int = values[knob]
	values[knob] = clampi(step_index, 0, levels - 1)
	changed.emit()
	if values[knob] != before:
		SFX.play(self, SFX.SOUND_CLICK)
	if not is_solved():
		lock_progress = 0.0
	_refresh_status()
	queue_redraw()
	return true


## Moves knob `knob` by `delta` steps (stops at the ends).
func nudge(knob: int, delta: int) -> bool:
	if knob < 0 or knob >= KNOB_COUNT:
		return false
	return set_value(knob, values[knob] + delta)


## Keyboard: up/down pick a knob, left/right move it one step.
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


## Moves time on by `delta` seconds: the lock bar fills while all three
## knobs are on target (and empties otherwise), and the bumps come. A long
## delta is cut into small pieces, so one big step gives the same result as
## many small ones. _process calls it; tests call it directly.
func step(delta: float) -> void:
	var left: float = delta
	while left > 0.0 and not locked:
		var slice: float = minf(left, MAX_SLICE)
		left -= slice
		_advance(slice)
	_refresh_status()
	queue_redraw()


func _process(delta: float) -> void:
	if _host_is_open():
		step(delta)


## False only when this puzzle sits in a popup that is closed (a popup
## layer has `is_open`); a bare widget always runs.
func _host_is_open() -> bool:
	var node: Node = get_parent()
	while node != null:
		if node is CanvasLayer:
			var open_now: Variant = node.get("is_open")
			return open_now == null or open_now == true
		node = node.get_parent()
	return true


func _advance(slice: float) -> void:
	# The lock bar.
	if is_solved():
		lock_progress = minf(1.0, lock_progress + slice / LOCK_TIME)
		if lock_progress >= 1.0:
			_lock()
			return
	else:
		lock_progress = 0.0
	# The bumps: the knob is chosen when the blink starts.
	jitter_left -= slice
	if jitter_knob < 0 and jitter_left <= BLINK_TIME:
		jitter_knob = _rng.randi_range(0, KNOB_COUNT - 1)
		jitter_dir = -1 if _rng.randi_range(0, 1) == 0 else 1
		var levels: int = KNOB_LEVELS[jitter_knob]
		if values[jitter_knob] + jitter_dir < 0 or values[jitter_knob] + jitter_dir >= levels:
			jitter_dir = -jitter_dir
	if jitter_left <= 0.0:
		_bump()


## The bump: the blinking knob moves one step (a glitch sound), and the next
## bump is JITTER_INTERVAL away. A bump that moves a knob off the target
## empties the lock bar.
func _bump() -> void:
	var knob: int = jitter_knob
	var levels: int = KNOB_LEVELS[knob]
	values[knob] = clampi(values[knob] + jitter_dir, 0, levels - 1)
	jitter_knob = -1
	jitter_dir = 0
	jitter_left = JITTER_INTERVAL
	if not is_solved():
		lock_progress = 0.0
	SFX.play(self, SFX.SOUND_GLITCH)
	changed.emit()


func _lock() -> void:
	locked = true
	lock_progress = 1.0
	jitter_knob = -1
	SFX.play(self, SFX.SOUND_BEEP)
	_refresh_status()
	queue_redraw()
	completed.emit()


## Height (px) of a wave with these three knob steps at x = t (0..1 of the
## window), measured upwards from the centre line.
func wave_height(params: Array[int], t: float) -> float:
	var waves: float = float(params[0] + 1)
	var amplitude: float = float(params[1] + 1) * AMPLITUDE_STEP
	var phase: float = TAU * float(params[2]) / float(KNOB_LEVELS[2])
	return amplitude * sin(TAU * waves * t + phase)


func _fa(value: int) -> String:
	return STYLE.fa(value)


func _refresh_status() -> void:
	if locked:
		status_text = DONE_TEXT
	elif is_warning():
		status_text = WARN_TEXT
	elif is_solved():
		status_text = LOCKING_TEXT
	else:
		status_text = "%s از %s دستگیره روی موج هدفه" % [_fa(matched_count()), _fa(KNOB_COUNT)]
	if _status_label != null:
		_status_label.text = status_text
	for knob in _name_labels.size():
		var warn: bool = knob == jitter_knob
		_name_labels[knob].add_theme_color_override("font_color", STYLE.AMBER if warn else STYLE.TEXT)


# --- mouse -------------------------------------------------------------

## Centre of the handle of knob `knob` on step `step_index`.
func step_pos(knob: int, step_index: int) -> Vector2:
	return Vector2(TRACK_X + STEP_WIDTH * float(step_index), ROW_TOP + ROW_STEP * float(knob))


## Which knob the point is on, or -1 (the row's whole band counts, so a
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


## The step of knob `knob` nearest to x (clamped to the knob's ends).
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

## True in the bright half of the blink of the knob that is about to bump.
func blink_is_on() -> bool:
	if jitter_knob < 0:
		return false
	return int((BLINK_TIME - jitter_left) / BLINK_STEP) % 2 == 0


func _draw() -> void:
	var screen := Rect2(Vector2(STYLE.MARGIN, PLOT_TOP), Vector2(size.x - STYLE.MARGIN * 2.0, PLOT_HEIGHT))
	var border: Color = WARN_COLOR if (is_warning() and blink_is_on()) else SCREEN_BORDER_COLOR
	STYLE.rounded_frame(self, screen, STYLE.SCREEN_BG, border, 6, 2)
	var inner: Rect2 = screen.grow(-3.0)
	STYLE.grid(self, inner, GRID_STEP)
	var mid: float = screen.position.y + screen.size.y * 0.5
	draw_line(Vector2(inner.position.x, mid), Vector2(inner.end.x, mid), AXIS_COLOR, 1.0)
	draw_polyline(_wave_points(target, inner), TARGET_COLOR, 3.0, true)
	STYLE.glow_line(self, _wave_points(values, inner), STYLE.GREEN if locked else WAVE_COLOR, 2.0)
	var bar_left: float = STYLE.MARGIN
	var bar_width: float = size.x - STYLE.MARGIN * 2.0 - NAME_WIDTH - STYLE.GAP
	_draw_bar(Rect2(Vector2(bar_left, STRENGTH_Y), Vector2(bar_width, BAR_HEIGHT)), signal_strength(), STYLE.GREEN if locked else STYLE.AMBER)
	_draw_bar(Rect2(Vector2(bar_left, LOCK_Y), Vector2(bar_width, BAR_HEIGHT)), lock_progress, STYLE.GREEN)
	for knob in KNOB_COUNT:
		var levels: int = KNOB_LEVELS[knob]
		var left: Vector2 = step_pos(knob, 0)
		var right: Vector2 = step_pos(knob, levels - 1)
		draw_line(left, right, TRACK_COLOR, 3.0)
		for step_index in levels:
			var tick: Vector2 = step_pos(knob, step_index)
			draw_line(tick + Vector2(0, -TICK_HEIGHT), tick + Vector2(0, TICK_HEIGHT), TRACK_COLOR, 2.0)
		var handle: Vector2 = step_pos(knob, values[knob])
		var handle_color: Color = STYLE.GREEN if locked else WAVE_COLOR
		if knob == jitter_knob:
			handle_color = WARN_COLOR if blink_is_on() else STYLE.AMBER
		STYLE.glow_dot(self, handle, HANDLE_RADIUS, handle_color)
		if not locked and knob == selected:
			draw_arc(handle, HANDLE_RADIUS + 4.0, 0.0, TAU, 28, CURSOR_COLOR, 2.0)


func _draw_bar(rect: Rect2, fraction: float, color: Color) -> void:
	STYLE.rounded_frame(self, rect, BAR_BG_COLOR, STYLE.LINE, 3, 1)
	if fraction > 0.0:
		var fill := Rect2(rect.position, Vector2(rect.size.x * clampf(fraction, 0.0, 1.0), rect.size.y))
		STYLE.rounded_frame(self, fill, color, color, 3, 0)


func _wave_points(params: Array[int], area: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var mid: float = area.position.y + area.size.y * 0.5
	for i in WAVE_POINTS + 1:
		var t: float = float(i) / float(WAVE_POINTS)
		points.append(Vector2(area.position.x + area.size.x * t, mid - wave_height(params, t)))
	return points


## A label that hangs off the right edge (the names, the bar captions).
func _place_right(label: Label, top: float) -> void:
	label.anchor_left = 1.0
	label.anchor_right = 1.0
	label.offset_left = -NAME_WIDTH - STYLE.MARGIN
	label.offset_right = -STYLE.MARGIN
	label.offset_top = top
	label.offset_bottom = top + LABEL_HEIGHT
