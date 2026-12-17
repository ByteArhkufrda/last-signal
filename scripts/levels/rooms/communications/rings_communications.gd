extends Control
## Last Signal — communications puzzle 1: gate ring alignment (port step 1).
## Ported from the core_chamber branch; the logic is unchanged.
##
## Three concentric rings, each with a gap, drawn with _draw (coded
## shapes, no art). Goal: all three gaps under the marker at the top.
##
## Coupling: turning ring i by one key step (KEY_STEP_UNITS) also turns
## the NEXT ring by half of that step (COUPLING); the innermost ring has
## no next one and turns alone. Angles are whole units of UNIT_DEG, so
## every state is exact (no float drift) and the key step of the next
## ring is a whole number of units.
##
## Always solvable: the start state is built by applying random legal
## moves to the solved state (scramble, SCRAMBLE_MOVES of them: this is the
## easiest of the three tasks); the solution is those moves undone in
## reverse order (solution_moves). The AI's slip is a normal legal move
## too (one key step of the outer ring), so a slipped puzzle is still
## solvable. reachable() checks that independently.
##
## The AI's slip (patches 8 and 9; nothing is ever lost and nothing can
## fail): while the popup is open the AI slides the outer ring one key step,
## the first time SLIP_FIRST_DELAY seconds after the popup opened (the grace)
## plus the warning, then every SLIP_INTERVAL seconds. Every SLIP_EXTRA_EVERY-th
## slip it slides the middle ring (SLIP_EXTRA_RING) too, in the same direction.
## It warns first: for SLIP_WARN_TIME seconds the ring (or both rings) blinks
## and the status line says so. The slip never completes the alignment (it
## takes the other direction when one would) and a locked puzzle is left
## alone. Both rings move by legal moves, so the puzzle stays solvable. Its
## clock runs only while the popup is open (`active`) and starts over each
## time the popup opens.
##
## Layout (inside the popup's 416 x 180 content area): a status line on top
## (how many rings are aligned, or the AI's warning), the rings in the middle,
## one hint line at the bottom. Fonts are 12 or more.
##
## Controls: left/right (A/D) turn the selected ring, up/down (W/S) pick
## a ring: the popup reports them through direction_pressed and the
## panel calls handle_direction(). Mouse: click a ring to select it,
## drag around the centre to turn it (one click per STEP_DEG of drag),
## mouse wheel turns the ring under the cursor.

## Sound (AudioManager name) for each turn of a ring by the player.
const TURN_SOUND := "click"
## Sounds of the AI's slip: its warning, and the slip itself (which has no
## click of its own).
const SLIP_WARN_SOUND := "glitch"
const SLIP_SOUND := "zap"

signal aligned
signal changed
## The AI slid the outer ring / it starts to warn about it.
signal slipped
signal warned

const RING_COUNT := 3
const UNITS_PER_TURN := 24
const UNIT_DEG := 15.0
const KEY_STEP_UNITS := 2
const COUPLING := 0.5
## A ring counts as aligned within this many degrees of the marker.
const TOLERANCE_DEG := 4.0
const SCRAMBLE_MOVES := 11
## The AI's slip (seconds, while open). The grace is the time after the popup
## opens before the first warning; the interval is the time from one slip to
## the next one. SLIP_RING is the ring it moves (0 = the outer one).
const SLIP_FIRST_DELAY := 5.0
const SLIP_INTERVAL := 8.0
const SLIP_WARN_TIME := 1.2
const SLIP_RING := 0
## Every this many slips the AI also slides the SLIP_EXTRA_RING (0 = never).
const SLIP_EXTRA_EVERY := 3
const SLIP_EXTRA_RING := 1
const SHAKE_TIME := 0.35
const SHAKE_AMPLITUDE := 4.0
const SLIP_WARN_TEXT := "هوش مصنوعی… حلقه‌ی بیرونی را می‌لغزاند…"
const SLIP_MESSAGE := "هوش مصنوعی حلقه‌ی بیرونی را لغزاند!"
const SLIP_WARN_TEXT_TWO := "هوش مصنوعی… دو حلقه را می‌لغزاند…"
const SLIP_MESSAGE_TWO := "هوش مصنوعی دو حلقه را لغزاند!"
const SLIP_MESSAGE_TIME := 2.0
const STATUS_TEXT := "حلقه‌های هم‌تراز: %s از ۳"
const HINT_TEXT := "A / D: چرخاندن — W / S: انتخاب حلقه — موس: کلیک، کشیدن، چرخ"
## The keys, written at the right of the rings (Latin text only): which ring is
## selected (the numbered boxes, 1 = outer) and what each key does to it.
const LEGEND_X_OFFSET := 78.0
const LEGEND_FONT_SIZE := 12
const LEGEND_TITLE := "W / S: select"
const LEGEND_RING_NAMES := ["outer", "middle", "inner"]
const LEGEND_TURN_TEXTS := ["A / D: turn", "Arrows also work", "Mouse: drag / wheel"]
const FA_DIGITS := "۰۱۲۳۴۵۶۷۸۹"

# Drawing (pixels inside the popup's content area, 416 x 180).
const RING_RADII := [56.0, 40.0, 24.0]
const RING_WIDTH := 8.0
const GAP_DEG := 36.0
const ARC_POINTS := 48
const CENTER_X_FRACTION := 0.5
const CENTER_Y_OFFSET := 6.0
const HIT_PAD := 8.0
const STATUS_HEIGHT := 20.0
const HINT_HEIGHT := 18.0
const HINT_FONT_SIZE := 12
const STATUS_FONT_SIZE := 14
const RING_COLOR := Color(0.38, 0.5, 0.62)
const RING_SELECTED_COLOR := Color(0.55, 0.9, 1.0)
const RING_ALIGNED_COLOR := Color(0.4, 0.95, 0.55)
const GUIDE_COLOR := Color(0.55, 0.9, 1.0, 0.25)
const MARKER_COLOR := Color(1.0, 0.85, 0.3)
const HINT_COLOR := Color(0.65, 0.72, 0.8)
const STATUS_COLOR := Color(0.85, 0.9, 1.0)
const SLIP_COLOR := Color(1.0, 0.6, 0.3)
const WARN_FLASH_RATE := 6.0

## Gap position of each ring, in units of UNIT_DEG clockwise from the
## marker (0 = on the marker). Index 0 is the outer ring.
var angles: Array[int] = [0, 0, 0]
var selected: int = 0
## True while the popup is open: only then the AI's clock runs.
var active: bool = false
## Set when the puzzle is aligned: input is ignored until reset().
var locked: bool = false
var shake_left: float = 0.0
## The scramble that built the current start state: Vector2i(ring, dir).
var scramble_log: Array[Vector2i] = []

## Seconds until the AI's next slip (counted down only while `active`); the
## warning is on at SLIP_WARN_TIME or less.
var slip_left: float = SLIP_FIRST_DELAY + SLIP_WARN_TIME
## True while the AI is warning (the ring or rings it is about to slide blink).
var warning: bool = false
## The rings the AI is warning about (ring indexes), and how many slips it
## has made since the popup opened.
var warn_rings: Array[int] = []
var slip_count: int = 0

var _slip_message_left: float = 0.0
var _message_two: bool = false
var _slip_rng := RandomNumberGenerator.new()
var _drag_ring: int = -1
var _drag_last_deg: float = 0.0
var _drag_accum_deg: float = 0.0
var _hint_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_slip_rng.randomize()
	_status_label = _make_label("StatusLabel", STATUS_FONT_SIZE, STATUS_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_status_label)
	_status_label.anchor_right = 1.0
	_status_label.offset_left = 0.0
	_status_label.offset_top = 0.0
	_status_label.offset_right = 0.0
	_status_label.offset_bottom = STATUS_HEIGHT
	_hint_label = _make_label("HintLabel", HINT_FONT_SIZE, HINT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.text = HINT_TEXT
	add_child(_hint_label)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = 0.0
	_hint_label.offset_top = -HINT_HEIGHT
	_hint_label.offset_right = 0.0
	_hint_label.offset_bottom = 0.0
	_update_status()


# --- logic (no drawing, no tree needed) -------------------------------

## Angle of ring i in degrees, wrapped to (-180, 180].
func angle_deg(i: int) -> float:
	var d: float = float(angles[i]) * UNIT_DEG
	d = fposmod(d, 360.0)
	return d - 360.0 if d > 180.0 else d


func is_ring_aligned(i: int) -> bool:
	return absf(angle_deg(i)) <= TOLERANCE_DEG


func is_solved() -> bool:
	for i in RING_COUNT:
		if not is_ring_aligned(i):
			return false
	return true


## One legal move: ring i by `dir` key steps (+1 clockwise, -1 counter-
## clockwise); the next ring (if any) turns by COUPLING of that.
## Returns false when ignored (locked or bad ring).
func rotate_ring(i: int, dir: int) -> bool:
	if locked or i < 0 or i >= RING_COUNT or dir == 0:
		return false
	_apply_move(i, dir)
	_play_sound(TURN_SOUND)
	changed.emit()
	_check_aligned()
	_update_status()
	queue_redraw()
	return true


func select_ring(i: int) -> void:
	selected = clampi(i, 0, RING_COUNT - 1)
	queue_redraw()


## Keyboard: left/right turn the selected ring, up/down pick a ring.
func handle_direction(direction: Vector2i) -> void:
	if locked:
		return
	if direction == Vector2i.LEFT:
		rotate_ring(selected, -1)
	elif direction == Vector2i.RIGHT:
		rotate_ring(selected, 1)
	elif direction == Vector2i.UP:
		select_ring(selected - 1)
	elif direction == Vector2i.DOWN:
		select_ring(selected + 1)


## Build a new start state: random legal moves from the solved state,
## never already solved. seed_value 0 = random.
func scramble(seed_value: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	angles = [0, 0, 0]
	scramble_log.clear()
	locked = false
	for n in SCRAMBLE_MOVES:
		var ring: int = rng.randi_range(0, RING_COUNT - 1)
		var dir: int = 1 if rng.randi_range(0, 1) == 1 else -1
		_apply_move(ring, dir)
		scramble_log.append(Vector2i(ring, dir))
	if is_solved():
		_apply_move(0, 1)
		scramble_log.append(Vector2i(0, 1))
	_update_status()
	queue_redraw()


## The moves that undo scramble_log (valid for the untouched start state).
func solution_moves() -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	for n in range(scramble_log.size() - 1, -1, -1):
		moves.append(Vector2i(scramble_log[n].x, -scramble_log[n].y))
	return moves


## Whether `units` (one int per ring) can be turned into the solved state
## with legal moves: exhaustive over the move counts, tiny search.
static func reachable(units: Array) -> bool:
	var half: int = int(KEY_STEP_UNITS * COUPLING)
	for a in UNITS_PER_TURN:
		if posmod(KEY_STEP_UNITS * a - int(units[0]), UNITS_PER_TURN) != 0:
			continue
		for b in UNITS_PER_TURN:
			if posmod(half * a + KEY_STEP_UNITS * b - int(units[1]), UNITS_PER_TURN) != 0:
				continue
			for c in UNITS_PER_TURN:
				if posmod(half * b + KEY_STEP_UNITS * c - int(units[2]), UNITS_PER_TURN) == 0:
					return true
	return false


## Fresh start: new scramble, first ring selected, timers rewound.
func reset(seed_value: int = 0) -> void:
	locked = false
	selected = 0
	scramble(seed_value)
	begin_session()


## Called each time the popup opens: the AI's clock starts over with the
## grace, and no warning or message is left.
func begin_session() -> void:
	active = true
	slip_left = SLIP_FIRST_DELAY + SLIP_WARN_TIME
	warning = false
	warn_rings = []
	slip_count = 0
	_slip_message_left = 0.0
	_update_status()
	queue_redraw()


## The AI slides the outer ring one key step (a normal legal move, with its
## own sound instead of a click). See _slip().
func slip_outer() -> void:
	_slip([SLIP_RING])


## The rings the next slip will move: the outer one, plus the middle one on
## every SLIP_EXTRA_EVERY-th slip.
func rings_for_next_slip() -> Array[int]:
	var targets: Array[int] = [SLIP_RING]
	if SLIP_EXTRA_EVERY > 0 and (slip_count + 1) % SLIP_EXTRA_EVERY == 0:
		targets.append(SLIP_EXTRA_RING)
	return targets


## Slides every ring of `targets` one key step in one direction. It never
## completes the alignment: when the chosen direction would, it takes the
## other one; when both would, nothing moves.
func _slip(targets: Array) -> void:
	if locked:
		return
	var dir: int = 1 if _slip_rng.randi_range(0, 1) == 1 else -1
	if would_solve(targets, dir):
		dir = -dir
	if would_solve(targets, dir):
		return
	for ring in targets:
		_apply_move(int(ring), dir)
	slip_count += 1
	_play_sound(SLIP_SOUND)
	changed.emit()
	shake_left = SHAKE_TIME
	_slip_message_left = SLIP_MESSAGE_TIME
	_message_two = targets.size() > 1
	_update_status()
	queue_redraw()
	slipped.emit()


## True when moving every ring of `targets` by `dir` key steps would align all
## three gaps.
func would_solve(targets: Array, dir: int) -> bool:
	var saved: Array[int] = angles.duplicate()
	for ring in targets:
		_apply_move(int(ring), dir)
	var solved_now: bool = is_solved()
	angles = saved
	return solved_now


## How many rings are under the marker now.
func aligned_count() -> int:
	var n := 0
	for i in RING_COUNT:
		if is_ring_aligned(i):
			n += 1
	return n


## `value` written with Persian digits.
static func fa_digits(value: int) -> String:
	var text := ""
	for ch in str(value):
		text += FA_DIGITS[int(ch)] if ch >= "0" and ch <= "9" else ch
	return text


## The status line: the AI's warning, then the note that it slid the ring,
## otherwise how many rings are aligned.
func status_text() -> String:
	if warning:
		return SLIP_WARN_TEXT_TWO if warn_rings.size() > 1 else SLIP_WARN_TEXT
	if _slip_message_left > 0.0:
		return SLIP_MESSAGE_TWO if _message_two else SLIP_MESSAGE
	return STATUS_TEXT % fa_digits(aligned_count())


func _update_status() -> void:
	if _status_label == null:
		return
	var text: String = status_text()
	if _status_label.text == text:
		return
	_status_label.text = text
	var color: Color = SLIP_COLOR if (warning or _slip_message_left > 0.0) else STATUS_COLOR
	_status_label.add_theme_color_override("font_color", color)


## Advances the timers (called from _process; tests call it directly).
func step(delta: float) -> void:
	if shake_left > 0.0:
		shake_left = maxf(0.0, shake_left - delta)
		queue_redraw()
	if _slip_message_left > 0.0:
		_slip_message_left = maxf(0.0, _slip_message_left - delta)
	if active and not locked:
		slip_left -= delta
		if not warning and slip_left <= SLIP_WARN_TIME:
			warning = true
			warn_rings = rings_for_next_slip()
			slip_left = minf(slip_left, SLIP_WARN_TIME)
			_play_sound(SLIP_WARN_SOUND)
			warned.emit()
		if warning:
			queue_redraw()
			if slip_left <= 0.0:
				warning = false
				slip_left = SLIP_INTERVAL
				_slip(warn_rings)
				warn_rings = []
	_update_status()


func _process(delta: float) -> void:
	step(delta)


func _apply_move(i: int, dir: int) -> void:
	angles[i] = posmod(angles[i] + dir * KEY_STEP_UNITS, UNITS_PER_TURN)
	if i + 1 < RING_COUNT:
		var half: int = int(KEY_STEP_UNITS * COUPLING)
		angles[i + 1] = posmod(angles[i + 1] + dir * half, UNITS_PER_TURN)


func _check_aligned() -> void:
	if not locked and is_solved():
		locked = true
		warning = false
		aligned.emit()


# --- mouse ------------------------------------------------------------

func ring_center() -> Vector2:
	return Vector2(size.x * CENTER_X_FRACTION, size.y * 0.5 + CENTER_Y_OFFSET)


## Ring under `pos` (the nearest ring band), or -1.
func ring_at(pos: Vector2) -> int:
	var d: float = pos.distance_to(ring_center())
	var best: int = -1
	var best_gap: float = RING_WIDTH * 0.5 + HIT_PAD
	for i in RING_COUNT:
		var gap: float = absf(d - float(RING_RADII[i]))
		if gap <= best_gap:
			best_gap = gap
			best = i
	return best


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		_on_mouse_button(button)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _drag_ring >= 0 and not locked:
		var now_deg: float = _pointer_deg(motion.position)
		_drag_accum_deg += wrapf(now_deg - _drag_last_deg, -180.0, 180.0)
		_drag_last_deg = now_deg
		var step_deg: float = KEY_STEP_UNITS * UNIT_DEG
		while _drag_accum_deg >= step_deg:
			rotate_ring(_drag_ring, 1)
			_drag_accum_deg -= step_deg
		while _drag_accum_deg <= -step_deg:
			rotate_ring(_drag_ring, -1)
			_drag_accum_deg += step_deg


func _on_mouse_button(button: InputEventMouseButton) -> void:
	if button.button_index == MOUSE_BUTTON_LEFT:
		if not button.pressed:
			_drag_ring = -1
			return
		var hit: int = ring_at(button.position)
		if hit >= 0 and not locked:
			select_ring(hit)
			_drag_ring = hit
			_drag_last_deg = _pointer_deg(button.position)
			_drag_accum_deg = 0.0
			accept_event()
	elif button.pressed and (button.button_index == MOUSE_BUTTON_WHEEL_DOWN or button.button_index == MOUSE_BUTTON_WHEEL_UP):
		var target: int = ring_at(button.position)
		if target < 0:
			target = selected
		select_ring(target)
		rotate_ring(target, 1 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()


## Clockwise angle (degrees) of a local point around the ring centre.
func _pointer_deg(pos: Vector2) -> float:
	var v: Vector2 = pos - ring_center()
	return rad_to_deg(atan2(v.y, v.x))


# --- drawing ----------------------------------------------------------

func _draw() -> void:
	var marker_pos: Vector2 = ring_center()
	var c: Vector2 = marker_pos
	if shake_left > 0.0:
		c += Vector2(sin(shake_left * 90.0), cos(shake_left * 70.0)) * SHAKE_AMPLITUDE * (shake_left / SHAKE_TIME)
	var outer: float = RING_RADII[0]
	draw_line(c + Vector2(0, -(outer + RING_WIDTH)), c, GUIDE_COLOR, 1.0)
	var half_gap: float = deg_to_rad(GAP_DEG * 0.5)
	for i in RING_COUNT:
		var center_angle: float = -PI * 0.5 + deg_to_rad(float(angles[i]) * UNIT_DEG)
		var color: Color = RING_COLOR
		var width: float = RING_WIDTH
		if is_ring_aligned(i):
			color = RING_ALIGNED_COLOR
		if i == selected:
			color = color.lerp(RING_SELECTED_COLOR, 0.6) if not is_ring_aligned(i) else RING_ALIGNED_COLOR
			width += 3.0
		if warning and warn_rings.has(i) and int(maxf(slip_left, 0.0) * WARN_FLASH_RATE) % 2 == 0:
			color = SLIP_COLOR
		draw_arc(c, RING_RADII[i], center_angle + half_gap, center_angle - half_gap + TAU, ARC_POINTS, color, width)
	var apex: Vector2 = marker_pos + Vector2(0, -(outer + RING_WIDTH * 0.5 + 4.0))
	draw_colored_polygon(PackedVector2Array([apex, apex + Vector2(-7, -11), apex + Vector2(7, -11)]), MARKER_COLOR)
	_draw_key_legend()


## The key legend at the right of the rings: the three numbered ring boxes
## (the selected one is lit), then what A / D, the arrows and the mouse do.
func _draw_key_legend() -> void:
	var font: Font = ThemeDB.fallback_font
	var c: Vector2 = ring_center()
	var x: float = c.x + LEGEND_X_OFFSET
	draw_string(font, Vector2(x, c.y - 52.0), LEGEND_TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, LEGEND_FONT_SIZE, HINT_COLOR)
	for i in RING_COUNT:
		var box := Rect2(Vector2(x, c.y - 46.0 + 19.0 * float(i)), Vector2(24, 16))
		var lit: bool = i == selected
		draw_rect(box, RING_SELECTED_COLOR if lit else Color(0.04, 0.06, 0.09, 0.8))
		draw_rect(box, RING_SELECTED_COLOR if lit else RING_COLOR, false, 1.5)
		draw_string(font, box.position + Vector2(0, 12), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, LEGEND_FONT_SIZE, Color(0.02, 0.04, 0.06) if lit else HINT_COLOR)
		draw_string(font, box.position + Vector2(30, 12), str(LEGEND_RING_NAMES[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, LEGEND_FONT_SIZE, RING_SELECTED_COLOR if lit else HINT_COLOR)
	for i in LEGEND_TURN_TEXTS.size():
		draw_string(font, Vector2(x, c.y + 26.0 + 16.0 * float(i)), str(LEGEND_TURN_TEXTS[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, LEGEND_FONT_SIZE, MARKER_COLOR if i == 0 else HINT_COLOR)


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


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe:
## without an AudioManager, or outside the tree, nothing happens.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
