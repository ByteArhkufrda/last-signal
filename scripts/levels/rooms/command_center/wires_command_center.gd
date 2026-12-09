extends Control
## Last Signal — command_center puzzle 1: transmitter repair (cc1).
##
## Five coloured cables on the left, five sockets on the right. Goal: plug
## every cable into the socket of its own colour. Everything is drawn with
## _draw (coded shapes, no art). The colour is not the only clue: each
## colour also has its own marker shape (triangle, square, pentagon,
## hexagon, octagon).
##
## Always solvable: the cables and the sockets are two random orders of the
## same five colours, so every cable has exactly one socket of its colour
## (is_valid_layout() checks it). The two orders never agree on a row, so
## no cable starts level with its own socket. A wrong plug-in is not kept:
## the cable springs back and the socket flashes red.
##
## Keyboard: W/S (up/down) pick a cable, Enter or D (right) lifts it, W/S
## pick a socket, Enter or D plugs it in, A (left) puts it back. The popup
## reports the arrows/WASD through direction_pressed and the panel calls
## handle_direction(); Enter arrives here as ui_accept (this control holds
## the focus). Mouse: press a cable, drag it to a socket and let go, or
## click the cable and then the socket.

signal connected(plug: int, port: int)
signal rejected(plug: int, port: int)
signal completed

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")

const WIRE_COUNT := 5
## Colour of each wire id (0..4) and the number of sides of its marker.
const WIRE_COLORS := [
	Color(0.95, 0.3, 0.3), Color(1.0, 0.8, 0.2), Color(0.35, 0.9, 0.45),
	Color(0.3, 0.6, 1.0), Color(0.75, 0.45, 1.0),
]
const WIRE_SIDES := [3, 4, 5, 6, 8]
## Shuffle: how often a new order of the sockets is tried before the
## sockets are simply shifted one row (that always avoids every match).
const SHUFFLE_TRIES := 100
const REJECT_FLASH_TIME := 0.6
## A press and release closer than this (px) is a click, not a drag.
const CLICK_SLOP := 6.0
const WRONG_TEXT := "رنگش نمی‌خوره! یکی دیگه رو امتحان کن"
const DONE_TEXT := "همه‌ی کابل‌ها وصل شد"
const HINT_TEXT := "هر کابل رو به درگاه هم‌رنگش وصل کن\nموس: بکش و رها کن — کیبورد: W / S انتخاب، Enter برداشتن و وصل، A لغو"
const PERSIAN_DIGITS := "۰۱۲۳۴۵۶۷۸۹"

# Drawing (pixels inside the popup's content area).
const PLUG_X := 70.0
const PORT_MARGIN := 70.0
const ROW_TOP := 22.0
const ROW_STEP := 32.0
const MARKER_RADIUS := 10.0
const HIT_RADIUS := 14.0
const HOUSING_PAD := Vector2(26, 18)
const CABLE_WIDTH := 4.0
const CABLE_POINTS := 14
const CURSOR_PAD := 5.0
const STATUS_FONT_SIZE := 13
const HINT_FONT_SIZE := 11
const HOUSING_COLOR := Color(0.1, 0.14, 0.2)
const HOUSING_BORDER_COLOR := Color(0.3, 0.4, 0.5, 0.8)
const CURSOR_COLOR := Color(0.85, 0.97, 1.0)
const REJECT_COLOR := Color(1.0, 0.2, 0.2)
const STATUS_COLOR := Color(0.85, 0.95, 1.0)
const HINT_COLOR := Color(0.65, 0.72, 0.8)

## Wire id (0..4) of the cable on each left row / of the socket on each
## right row.
var plug_colors: Array[int] = [0, 1, 2, 3, 4]
var port_colors: Array[int] = [0, 1, 2, 3, 4]
## Cable row -> socket row, only for the plugs that were accepted.
var links: Dictionary = {}
## Cable row in the hand (-1: none).
var holding: int = -1
var plug_cursor: int = 0
var port_cursor: int = 0
## Set when every cable is in: input is ignored until reset().
var locked: bool = false
var reject_left: float = 0.0
var reject_port: int = -1
var status_text: String = ""

var _pointer: Vector2 = Vector2.ZERO
var _use_pointer: bool = false
var _pressing: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _status_label: Label = null
var _hint_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_status_label = _make_label("StatusLabel", STATUS_FONT_SIZE, STATUS_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_status_label)
	_status_label.anchor_right = 1.0
	_status_label.anchor_top = 0.0
	_status_label.anchor_bottom = 0.0
	_status_label.offset_left = 0.0
	_status_label.offset_right = 0.0
	_status_label.offset_top = ROW_TOP + ROW_STEP * (WIRE_COUNT - 1) + MARKER_RADIUS + 6.0
	_status_label.offset_bottom = _status_label.offset_top + 20.0
	_hint_label = _make_label("HintLabel", HINT_FONT_SIZE, HINT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.text = HINT_TEXT
	add_child(_hint_label)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = 0.0
	_hint_label.offset_top = -32.0
	_hint_label.offset_right = 0.0
	_hint_label.offset_bottom = 0.0
	_refresh_status("")


# --- logic (no drawing, no tree needed) -------------------------------

## A new layout: the cables and the sockets each get a random order of the
## five colours, never matching on the same row; nothing is plugged in.
## seed_value 0 = random.
func shuffle(seed_value: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	plug_colors = _random_order(rng)
	port_colors = _random_order(rng)
	var tries := 0
	while _rows_agree() and tries < SHUFFLE_TRIES:
		port_colors = _random_order(rng)
		tries += 1
	if _rows_agree():
		port_colors = _rotated(plug_colors, 1)
	links.clear()
	holding = -1
	locked = false
	reject_left = 0.0
	reject_port = -1
	plug_cursor = 0
	port_cursor = 0
	_use_pointer = false
	_pressing = false
	_refresh_status("")
	queue_redraw()


## Fresh start (same as shuffle).
func reset(seed_value: int = 0) -> void:
	shuffle(seed_value)


## True when both columns hold each colour exactly once and no row has the
## same colour on both sides: every cable has exactly one matching socket,
## so the puzzle can always be solved.
func is_valid_layout() -> bool:
	return _is_permutation(plug_colors) and _is_permutation(port_colors) and not _rows_agree()


## Socket row that matches the cable on `plug` (-1 for a bad row).
func matching_port(plug: int) -> int:
	if plug < 0 or plug >= WIRE_COUNT:
		return -1
	for row in WIRE_COUNT:
		if port_colors[row] == plug_colors[plug]:
			return row
	return -1


func is_solved() -> bool:
	return links.size() == WIRE_COUNT


## Cable rows that are still free (not plugged in), top to bottom.
func free_plugs() -> Array[int]:
	var rows: Array[int] = []
	for row in WIRE_COUNT:
		if not links.has(row):
			rows.append(row)
	return rows


## Socket rows that are still free, top to bottom.
func free_ports() -> Array[int]:
	var used: Array = links.values()
	var rows: Array[int] = []
	for row in WIRE_COUNT:
		if not used.has(row):
			rows.append(row)
	return rows


## Takes the cable on `plug` in the hand. False when ignored.
func pick(plug: int) -> bool:
	if locked or plug < 0 or plug >= WIRE_COUNT or links.has(plug):
		return false
	holding = plug
	plug_cursor = plug
	var free: Array[int] = free_ports()
	port_cursor = free[0] if not free.is_empty() else 0
	SFX.play(self, SFX.SOUND_CLICK)
	queue_redraw()
	return true


## Puts the cable in the hand back.
func drop() -> void:
	holding = -1
	queue_redraw()


## Plugs the cable of row `plug` into socket row `port`. True when the
## colours match (the cable stays), false otherwise (it springs back; a
## wrong colour also flashes the socket and says so). The hand is empty
## afterwards either way.
func try_connect(plug: int, port: int) -> bool:
	holding = -1
	if locked or plug < 0 or plug >= WIRE_COUNT or port < 0 or port >= WIRE_COUNT:
		queue_redraw()
		return false
	if links.has(plug) or links.values().has(port):
		queue_redraw()
		return false
	if plug_colors[plug] != port_colors[port]:
		reject_port = port
		reject_left = REJECT_FLASH_TIME
		_refresh_status(WRONG_TEXT)
		SFX.play(self, SFX.SOUND_ERROR)
		rejected.emit(plug, port)
		queue_redraw()
		return false
	links[plug] = port
	var free: Array[int] = free_plugs()
	plug_cursor = free[0] if not free.is_empty() else plug
	if links.size() == WIRE_COUNT:
		locked = true
		_refresh_status(DONE_TEXT)
	else:
		_refresh_status("")
	SFX.play(self, SFX.SOUND_BLIP)
	connected.emit(plug, port)
	if locked:
		completed.emit()
	queue_redraw()
	return true


## Enter / D: lift the cable under the cursor, or plug the one in the hand
## into the socket under the cursor.
func activate() -> void:
	if locked:
		return
	_use_pointer = false
	if holding < 0:
		pick(plug_cursor)
	else:
		try_connect(holding, port_cursor)


## Keyboard: up/down move the cursor, right activates, left puts back.
func handle_direction(direction: Vector2i) -> void:
	if locked:
		return
	if direction == Vector2i.UP or direction == Vector2i.DOWN:
		var dir: int = -1 if direction == Vector2i.UP else 1
		_use_pointer = false
		if holding >= 0:
			port_cursor = _step_free(free_ports(), port_cursor, dir)
		else:
			plug_cursor = _step_free(free_plugs(), plug_cursor, dir)
		queue_redraw()
	elif direction == Vector2i.RIGHT:
		activate()
	elif direction == Vector2i.LEFT:
		drop()


## Advances the red flash (called from _process; tests call it directly).
func step(delta: float) -> void:
	if reject_left > 0.0:
		reject_left = maxf(0.0, reject_left - delta)
		if reject_left == 0.0:
			reject_port = -1
		queue_redraw()


func _process(delta: float) -> void:
	step(delta)


func _is_permutation(order: Array[int]) -> bool:
	if order.size() != WIRE_COUNT:
		return false
	for id in WIRE_COUNT:
		if not order.has(id):
			return false
	return true


func _rows_agree() -> bool:
	for row in WIRE_COUNT:
		if plug_colors[row] == port_colors[row]:
			return true
	return false


func _random_order(rng: RandomNumberGenerator) -> Array[int]:
	var order: Array[int] = []
	for id in WIRE_COUNT:
		order.append(id)
	for i in range(WIRE_COUNT - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	return order


func _rotated(order: Array[int], by: int) -> Array[int]:
	var out: Array[int] = []
	for row in WIRE_COUNT:
		out.append(order[posmod(row + by, WIRE_COUNT)])
	return out


## The free row nearest to `current` in direction `dir` (-1 up, +1 down);
## stays where it is when there is none.
func _step_free(free: Array[int], current: int, dir: int) -> int:
	var row: int = current + dir
	while row >= 0 and row < WIRE_COUNT:
		if free.has(row):
			return row
		row += dir
	if free.has(current) or free.is_empty():
		return current
	return free[0]


func _fa(value: int) -> String:
	var out := ""
	for ch in str(value):
		out += PERSIAN_DIGITS[int(ch)]
	return out


func _refresh_status(extra: String) -> void:
	if extra != "":
		status_text = extra
	else:
		status_text = "%s از %s کابل وصل شد" % [_fa(links.size()), _fa(WIRE_COUNT)]
	if _status_label != null:
		_status_label.text = status_text


# --- mouse -------------------------------------------------------------

func plug_pos(row: int) -> Vector2:
	return Vector2(PLUG_X, ROW_TOP + ROW_STEP * float(row))


func port_pos(row: int) -> Vector2:
	return Vector2(size.x - PORT_MARGIN, ROW_TOP + ROW_STEP * float(row))


## Cable row under `pos` (not plugged in yet), or -1.
func plug_at(pos: Vector2) -> int:
	for row in WIRE_COUNT:
		if not links.has(row) and pos.distance_to(plug_pos(row)) <= HIT_RADIUS:
			return row
	return -1


## Free socket row under `pos`, or -1.
func port_at(pos: Vector2) -> int:
	var used: Array = links.values()
	for row in WIRE_COUNT:
		if not used.has(row) and pos.distance_to(port_pos(row)) <= HIT_RADIUS:
			return row
	return -1


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			_on_left_button(button)
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_pointer = motion.position
		if holding >= 0:
			_use_pointer = true
			queue_redraw()
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		activate()
		accept_event()


func _on_left_button(button: InputEventMouseButton) -> void:
	_pointer = button.position
	if locked:
		return
	if button.pressed:
		_pressing = true
		_press_pos = button.position
		if holding >= 0:
			# A cable is already in the hand (click mode): this press
			# plugs it in, or puts it back when it is not on a socket.
			_pressing = false
			var target: int = port_at(button.position)
			if target >= 0:
				try_connect(holding, target)
			else:
				drop()
			accept_event()
			return
		var hit: int = plug_at(button.position)
		if hit >= 0 and pick(hit):
			_use_pointer = true
			accept_event()
		return
	if not _pressing:
		return
	_pressing = false
	if holding < 0:
		return
	var port_hit: int = port_at(button.position)
	if port_hit >= 0:
		try_connect(holding, port_hit)
	elif button.position.distance_to(_press_pos) > CLICK_SLOP:
		drop()
	accept_event()


# --- drawing -----------------------------------------------------------

func _draw() -> void:
	var span: float = ROW_STEP * float(WIRE_COUNT - 1)
	for x in [PLUG_X, size.x - PORT_MARGIN]:
		var box := Rect2(Vector2(x - HOUSING_PAD.x, ROW_TOP - HOUSING_PAD.y), Vector2(HOUSING_PAD.x * 2.0, span + HOUSING_PAD.y * 2.0))
		draw_rect(box, HOUSING_COLOR)
		draw_rect(box, HOUSING_BORDER_COLOR, false, 1.0)
	for plug in links:
		var done_port: int = links[plug]
		_draw_cable(plug_pos(plug), port_pos(done_port), WIRE_COLORS[plug_colors[plug]], 1.0)
	if holding >= 0:
		var hand: Vector2 = _pointer if _use_pointer else port_pos(port_cursor)
		_draw_cable(plug_pos(holding), hand, WIRE_COLORS[plug_colors[holding]], 0.7)
	var used: Array = links.values()
	for row in WIRE_COUNT:
		var plug_color: Color = WIRE_COLORS[plug_colors[row]]
		_draw_marker(plug_pos(row), WIRE_SIDES[plug_colors[row]], plug_color, true)
		var port_color: Color = WIRE_COLORS[port_colors[row]]
		_draw_marker(port_pos(row), WIRE_SIDES[port_colors[row]], port_color, used.has(row))
	if reject_left > 0.0 and reject_port >= 0:
		var c: Vector2 = port_pos(reject_port)
		var r: float = MARKER_RADIUS + 3.0
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), REJECT_COLOR, 3.0)
		draw_line(c + Vector2(-r, r), c + Vector2(r, -r), REJECT_COLOR, 3.0)
	if not locked:
		var at: Vector2 = plug_pos(plug_cursor) if holding < 0 else port_pos(port_cursor)
		draw_arc(at, MARKER_RADIUS + CURSOR_PAD, 0.0, TAU, 28, CURSOR_COLOR, 2.0)


## An S-shaped cable from `a` to `b`.
func _draw_cable(a: Vector2, b: Vector2, color: Color, alpha: float) -> void:
	var points := PackedVector2Array()
	for i in CABLE_POINTS + 1:
		var t: float = float(i) / float(CABLE_POINTS)
		var s: float = smoothstep(0.0, 1.0, t)
		points.append(Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, s)))
	var tint := Color(color.r, color.g, color.b, alpha)
	draw_polyline(points, tint, CABLE_WIDTH, true)


## A regular polygon marker, filled or only outlined.
func _draw_marker(center: Vector2, sides: int, color: Color, filled: bool) -> void:
	var points := PackedVector2Array()
	for i in sides:
		var angle: float = -PI * 0.5 + TAU * float(i) / float(sides)
		points.append(center + Vector2(cos(angle), sin(angle)) * MARKER_RADIUS)
	if filled:
		draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		draw_polyline(points, color, 2.0)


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
