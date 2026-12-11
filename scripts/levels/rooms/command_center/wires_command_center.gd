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
##
## One input mode at a time (cc5): keyboard or mouse. A keyboard action
## (a direction or Enter) switches to the keyboard mode and remembers where
## the mouse was. The mouse mode starts only with a click or with a real
## move, at least MOUSE_SLOP px away from that remembered place; a mouse
## that stands still (Godot may still send it a motion event now and then)
## or only trembles does nothing. The end of the cable and the white ring
## always come from the same place (cable_end()): the socket cursor in the
## keyboard mode; in the mouse mode the socket under the mouse, or the mouse
## itself when it is on none.
##
## The burnt cable (cc9): the first time all five cables are in, the puzzle
## waits BURN_DELAY and then one cable (`burn_plug`, drawn from the seed in
## shuffle(), so one seed always burns the same one) burns: a spark flies,
## the cable turns black, its plug jumps out of the socket and the socket
## stays empty with a small burn mark. The plug of the same colour is back
## at the start of the cable (the spare). The puzzle is solved only when the
## spare is plugged into that socket: is_solved() and `completed` wait for
## it. No penalty. It happens once per opening (reset() makes it ready
## again). For BURN_LOCK_TIME after the burn all input is ignored, keyboard
## and mouse alike; the input mode and its MOUSE_SLOP are as before.
##
## Look (cc5): the cable sags a little and glows, the plugs and the sockets
## sit in clear housings, a plugged socket glows in its colour, and a short
## spark flies at the socket on a right connection. The one status line
## comes from style_command_center.gd; the hint line is the popup's
## (`popup_hint`).

signal connected(plug: int, port: int)
signal rejected(plug: int, port: int)
## A cable burnt: its row on the left and its socket row on the right (cc9).
signal burned(plug: int, port: int)
signal completed

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")
const STYLE: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")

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
const SPARK_TIME := 0.4
## Seconds from the first time all five cables are in to the burn (cc9).
const BURN_DELAY := 0.6
## Seconds the burn lasts: the black cable, the plug that jumps out and the
## time all input is ignored (cc9).
const BURN_LOCK_TIME := 0.4
## Where the burn is in its steps (cc9): waiting for the first full set of
## cables, counting down BURN_DELAY, burnt (the spare is to be plugged in).
const BURN_IDLE := 0
const BURN_WAIT := 1
const BURN_DONE := 2
## A press and release closer than this (px) is a click, not a drag.
const CLICK_SLOP := 6.0
## The mouse must move this far (px) from where it was at the last keyboard
## action before the mouse takes over from the keyboard.
const MOUSE_SLOP := 6.0
const MODE_KEYBOARD := 0
const MODE_MOUSE := 1
const WRONG_TEXT := "رنگش نمی‌خوره! یکی دیگه رو امتحان کن"
const DONE_TEXT := "همه‌ی کابل‌ها وصل شد"
const BURN_TEXT := "یکی از کابل‌ها سوخت! کابل یدکی رو وصل کن."
## The one hint line (shown by the popup, not by this control).
const HINT_TEXT := "W / S انتخاب — Enter برداشتن و وصل — A لغو — موس: بکش و رها کن — Esc بستن"

# Drawing (pixels inside the popup's content area).
const PLUG_X := 76.0
const PORT_MARGIN := 76.0
const ROW_TOP := 26.0
const ROW_STEP := 34.0
const MARKER_RADIUS := 10.0
const HIT_RADIUS := 15.0
const HOUSING_PAD := Vector2(30, 20)
## One socket (or plug) plate inside a housing.
const PLATE_SIZE := Vector2(44, 26)
const CABLE_WIDTH := 4.0
const CABLE_POINTS := 24
## How far a cable sags (px) at most, and as a share of its length.
const SAG_MAX := 18.0
const SAG_RATIO := 0.12
const CURSOR_PAD := 5.0
const HOUSING_COLOR := Color(0.07, 0.1, 0.15)
const HOUSING_BORDER_COLOR := Color(0.3, 0.4, 0.5, 0.8)
const PLATE_COLOR := Color(0.12, 0.16, 0.22)
const CURSOR_COLOR := Color(0.95, 0.99, 1.0)
const REJECT_COLOR := Color(1.0, 0.2, 0.2)
## The burnt cable and its mark (cc9).
const BURN_CABLE_COLOR := Color(0.04, 0.04, 0.05)
const BURN_EDGE_COLOR := Color(0.45, 0.22, 0.08)
const BURN_SPARK_COLOR := Color(1.0, 0.72, 0.25)
const SCORCH_COLOR := Color(0.02, 0.02, 0.03, 0.85)
const SCORCH_OFFSET := Vector2(13.0, -9.0)
const SCORCH_RADIUS := 5.0
## How far (px) the plug jumps out of its socket, and how far the cut end of
## the burnt cable hangs from it.
const POP_DISTANCE := 34.0
const STUB_LENGTH := 26.0
const BURN_SPARK_RAYS := 12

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
## The short spark at the socket of the last right connection.
var spark_left: float = 0.0
var spark_port: int = -1
## The cable that will burn (a row on the left, drawn from the seed in
## shuffle()) and the socket row it burnt in (-1 until it burns) (cc9).
var burn_plug: int = 0
var burn_port: int = -1
## BURN_IDLE, BURN_WAIT or BURN_DONE.
var burn_state: int = BURN_IDLE
## Seconds left before the burn, and seconds left of the burn itself (the
## input lock).
var burn_wait_left: float = 0.0
var burn_left: float = 0.0
var status_text: String = ""
## MODE_KEYBOARD or MODE_MOUSE: who moves the cable and the ring now.
var input_mode: int = MODE_KEYBOARD
## The hint line the popup shows for this puzzle (panel_command_center.gd).
var popup_hint: String = HINT_TEXT

var _pointer: Vector2 = Vector2.ZERO
var _pointer_known: bool = false
## Where the mouse was at the last keyboard action (the mouse mode starts
## only when it moves MOUSE_SLOP away from here).
var _anchor: Vector2 = Vector2.ZERO
var _anchor_known: bool = false
var _pressing: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _status_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_status_label = STYLE.add_status_line(self)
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
	# After every other draw, so the layouts of a seed are what they were.
	burn_plug = rng.randi_range(0, WIRE_COUNT - 1)
	burn_port = -1
	burn_state = BURN_IDLE
	burn_wait_left = 0.0
	burn_left = 0.0
	links.clear()
	holding = -1
	locked = false
	reject_left = 0.0
	reject_port = -1
	spark_left = 0.0
	spark_port = -1
	plug_cursor = 0
	port_cursor = 0
	input_mode = MODE_KEYBOARD
	_anchor = _pointer
	_anchor_known = _pointer_known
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
	return _is_permutation(plug_colors) and _is_permutation(port_colors) and not _rows_agree() and burn_plug >= 0 and burn_plug < WIRE_COUNT


## Socket row that matches the cable on `plug` (-1 for a bad row).
func matching_port(plug: int) -> int:
	if plug < 0 or plug >= WIRE_COUNT:
		return -1
	for row in WIRE_COUNT:
		if port_colors[row] == plug_colors[plug]:
			return row
	return -1


## Solved only after the burn: all five cables are in again, the spare one
## included (cc9).
func is_solved() -> bool:
	return burn_state == BURN_DONE and links.size() == WIRE_COUNT


## True while all input is ignored: the puzzle is solved, or a cable has
## just burnt (cc9).
func input_blocked() -> bool:
	return locked or burn_left > 0.0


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
	if input_blocked() or plug < 0 or plug >= WIRE_COUNT or links.has(plug):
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
	if input_blocked() or plug < 0 or plug >= WIRE_COUNT or port < 0 or port >= WIRE_COUNT:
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
	spark_port = port
	spark_left = SPARK_TIME
	var free: Array[int] = free_plugs()
	plug_cursor = free[0] if not free.is_empty() else plug
	if links.size() == WIRE_COUNT and burn_state == BURN_IDLE:
		# The first full set: one cable is going to burn (cc9).
		burn_state = BURN_WAIT
		burn_wait_left = BURN_DELAY
		_refresh_status("")
	elif links.size() == WIRE_COUNT:
		# The spare is in: now it is solved.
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
	if input_blocked():
		return
	_enter_keyboard()
	if holding < 0:
		pick(plug_cursor)
	else:
		try_connect(holding, port_cursor)


## Keyboard: up/down move the cursor, right activates, left puts back.
func handle_direction(direction: Vector2i) -> void:
	if input_blocked():
		return
	_enter_keyboard()
	if direction == Vector2i.UP or direction == Vector2i.DOWN:
		var dir: int = -1 if direction == Vector2i.UP else 1
		if holding >= 0:
			port_cursor = _step_free(free_ports(), port_cursor, dir)
		else:
			plug_cursor = _step_free(free_plugs(), plug_cursor, dir)
		queue_redraw()
	elif direction == Vector2i.RIGHT:
		activate()
	elif direction == Vector2i.LEFT:
		drop()


## Advances the red flash and the spark (called from _process; tests call
## it directly).
func step(delta: float) -> void:
	if burn_wait_left > 0.0:
		burn_wait_left = maxf(0.0, burn_wait_left - delta)
		if burn_wait_left == 0.0:
			_burn()
		queue_redraw()
	elif burn_left > 0.0:
		burn_left = maxf(0.0, burn_left - delta)
		queue_redraw()
	if reject_left > 0.0:
		reject_left = maxf(0.0, reject_left - delta)
		if reject_left == 0.0:
			reject_port = -1
		queue_redraw()
	if spark_left > 0.0:
		spark_left = maxf(0.0, spark_left - delta)
		if spark_left == 0.0:
			spark_port = -1
		queue_redraw()


## The burn (cc9): the cable `burn_plug` leaves its socket. The spare plug
## is the plug of the same colour at the start of the cable, free again; the
## cursors wait on it and on the empty socket.
func _burn() -> void:
	burn_state = BURN_DONE
	burn_port = int(links.get(burn_plug, -1))
	links.erase(burn_plug)
	holding = -1
	burn_left = BURN_LOCK_TIME
	plug_cursor = burn_plug
	port_cursor = burn_port if burn_port >= 0 else 0
	spark_left = 0.0
	spark_port = -1
	_refresh_status(BURN_TEXT)
	SFX.play(self, SFX.SOUND_SPARK)
	burned.emit(burn_plug, burn_port)
	queue_redraw()


## True when the burnt cable's socket is still empty (the spare is not in).
func spare_pending() -> bool:
	return burn_state == BURN_DONE and not links.has(burn_plug)


## Where the end of the cable in the hand is, and where the white ring is
## while a cable is in the hand: ONE place for both. Keyboard mode: the
## socket under the socket cursor. Mouse mode: the socket under the mouse,
## or the mouse itself when it is on none.
func cable_end() -> Vector2:
	if input_mode == MODE_KEYBOARD:
		return port_pos(port_cursor)
	var snap: int = port_at(_pointer)
	return port_pos(snap) if snap >= 0 else _pointer


## True when the white ring is drawn (not after the last cable is in; in
## the mouse mode with an empty hand only over a cable under the mouse).
func ring_visible() -> bool:
	if input_blocked():
		return false
	if holding >= 0 or input_mode == MODE_KEYBOARD:
		return true
	return plug_at(_pointer) >= 0


## Centre of the white ring: the cable end while a cable is in the hand,
## else the cable under the cursor (keyboard) or under the mouse (mouse).
func ring_pos() -> Vector2:
	if holding >= 0:
		return cable_end()
	if input_mode == MODE_KEYBOARD:
		return plug_pos(plug_cursor)
	var hover: int = plug_at(_pointer)
	return plug_pos(hover) if hover >= 0 else _pointer


## A keyboard action: the keyboard takes over, and the mouse position is
## remembered so a mouse that stays put (or only trembles) does not take it
## back. When the mouse had the hand, the cursor starts where the mouse was.
func _enter_keyboard() -> void:
	if input_mode == MODE_MOUSE and _pointer_known:
		if holding >= 0:
			var under_port: int = port_at(_pointer)
			if under_port >= 0:
				port_cursor = under_port
		else:
			var under_plug: int = plug_at(_pointer)
			if under_plug >= 0:
				plug_cursor = under_plug
	input_mode = MODE_KEYBOARD
	_anchor = _pointer
	_anchor_known = _pointer_known
	queue_redraw()


## A click or a real move: the mouse takes over.
func _enter_mouse() -> void:
	if input_mode != MODE_MOUSE:
		input_mode = MODE_MOUSE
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
	return STYLE.fa(value)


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
		_on_motion(motion.position)
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		activate()
		accept_event()


## A mouse move. In the keyboard mode it only counts when the mouse is at
## least MOUSE_SLOP away from where it was at the last keyboard action.
func _on_motion(position_now: Vector2) -> void:
	_pointer = position_now
	_pointer_known = true
	if input_mode == MODE_KEYBOARD:
		if not _anchor_known:
			# Nothing to compare with yet: this is the reference.
			_anchor = position_now
			_anchor_known = true
			return
		if position_now.distance_to(_anchor) < MOUSE_SLOP:
			return
		_enter_mouse()
	queue_redraw()


func _on_left_button(button: InputEventMouseButton) -> void:
	_pointer = button.position
	_pointer_known = true
	_enter_mouse()
	if input_blocked():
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
		STYLE.rounded_frame(self, box, HOUSING_COLOR, HOUSING_BORDER_COLOR, 6, 2)
	var used: Array = links.values()
	for row in WIRE_COUNT:
		var plug_rect := Rect2(plug_pos(row) - PLATE_SIZE * 0.5, PLATE_SIZE)
		STYLE.rounded_frame(self, plug_rect, PLATE_COLOR, STYLE.LINE, 4, 1)
		var port_rect := Rect2(port_pos(row) - PLATE_SIZE * 0.5, PLATE_SIZE)
		var port_tint: Color = WIRE_COLORS[port_colors[row]]
		if used.has(row):
			# A plugged socket glows in the colour of its cable.
			STYLE.glow_dot(self, port_pos(row), MARKER_RADIUS + 3.0, Color(port_tint.r, port_tint.g, port_tint.b, 0.55))
			STYLE.rounded_frame(self, port_rect, PLATE_COLOR, port_tint, 4, 2)
		else:
			STYLE.rounded_frame(self, port_rect, PLATE_COLOR, STYLE.LINE, 4, 1)
	for plug in links:
		var done_port: int = links[plug]
		_draw_cable(plug_pos(plug), port_pos(done_port), WIRE_COLORS[plug_colors[plug]], 1.0)
	if burn_state == BURN_DONE and burn_port >= 0:
		_draw_burnt()
	if holding >= 0:
		_draw_cable(plug_pos(holding), cable_end(), WIRE_COLORS[plug_colors[holding]], 0.8)
	for row in WIRE_COUNT:
		var plug_color: Color = WIRE_COLORS[plug_colors[row]]
		_draw_marker(plug_pos(row), WIRE_SIDES[plug_colors[row]], plug_color, true)
		var port_color: Color = WIRE_COLORS[port_colors[row]]
		_draw_marker(port_pos(row), WIRE_SIDES[port_colors[row]], port_color, used.has(row))
	if spark_left > 0.0 and spark_port >= 0:
		_draw_spark(port_pos(spark_port), 1.0 - spark_left / SPARK_TIME)
	if reject_left > 0.0 and reject_port >= 0:
		var c: Vector2 = port_pos(reject_port)
		var r: float = MARKER_RADIUS + 3.0
		draw_line(c + Vector2(-r, -r), c + Vector2(r, r), REJECT_COLOR, 3.0)
		draw_line(c + Vector2(-r, r), c + Vector2(r, -r), REJECT_COLOR, 3.0)
	if ring_visible():
		draw_arc(ring_pos(), MARKER_RADIUS + CURSOR_PAD, 0.0, TAU, 28, CURSOR_COLOR, 2.0)


## The burn (cc9): for BURN_LOCK_TIME the old cable is black with sparks along
## it and its plug jumps out of the socket; afterwards only the cut end of the
## cable hangs from the empty socket. The small burn mark stays for good.
func _draw_burnt() -> void:
	var socket: Vector2 = port_pos(burn_port)
	if burn_left > 0.0:
		var progress: float = 1.0 - burn_left / BURN_LOCK_TIME
		_draw_cable(plug_pos(burn_plug), socket, BURN_CABLE_COLOR, 1.0)
		for i in BURN_SPARK_RAYS:
			var angle: float = TAU * float(i) / float(BURN_SPARK_RAYS) + progress * 3.0
			var dir := Vector2(cos(angle), sin(angle))
			var near: float = MARKER_RADIUS + 1.0 + progress * 8.0
			draw_line(socket + dir * near, socket + dir * (near + 8.0 * (1.0 - progress) + 2.0), Color(BURN_SPARK_COLOR.r, BURN_SPARK_COLOR.g, BURN_SPARK_COLOR.b, 1.0 - progress), 2.0)
		var jump := Vector2(POP_DISTANCE * progress, -POP_DISTANCE * 1.4 * progress + POP_DISTANCE * 1.2 * progress * progress)
		var color: Color = WIRE_COLORS[port_colors[burn_port]]
		_draw_marker(socket + jump, WIRE_SIDES[port_colors[burn_port]], Color(color.r, color.g, color.b, 1.0 - progress), true)
	else:
		var tip: Vector2 = socket + Vector2(-STUB_LENGTH, 10.0)
		var stub := PackedVector2Array([socket + Vector2(-PLATE_SIZE.x * 0.5, 0.0), socket + Vector2(-PLATE_SIZE.x * 0.5 - STUB_LENGTH * 0.5, 7.0), tip])
		draw_polyline(stub, BURN_EDGE_COLOR, CABLE_WIDTH + 2.0)
		draw_polyline(stub, BURN_CABLE_COLOR, CABLE_WIDTH)
	draw_circle(socket + SCORCH_OFFSET, SCORCH_RADIUS, SCORCH_COLOR)
	draw_circle(socket + SCORCH_OFFSET + Vector2(-4.0, 3.0), SCORCH_RADIUS * 0.6, SCORCH_COLOR)


## A cable from `a` to `b` that sags a little (a parabola hanging down), with
## a soft glow.
func _draw_cable(a: Vector2, b: Vector2, color: Color, alpha: float) -> void:
	var sag: float = minf(SAG_MAX, a.distance_to(b) * SAG_RATIO)
	var points := PackedVector2Array()
	for i in CABLE_POINTS + 1:
		var t: float = float(i) / float(CABLE_POINTS)
		points.append(Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t) + sag * 4.0 * t * (1.0 - t)))
	STYLE.glow_line(self, points, Color(color.r, color.g, color.b, alpha), CABLE_WIDTH)


## The spark of a right connection: short rays that fly out and fade
## (`progress` 0.0 .. 1.0 over SPARK_TIME).
func _draw_spark(center: Vector2, progress: float) -> void:
	var fade: float = 1.0 - progress
	var inner: float = MARKER_RADIUS + 2.0 + progress * 6.0
	var outer: float = inner + 6.0 * fade + 2.0
	for i in 8:
		var angle: float = TAU * float(i) / 8.0 + 0.2
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * inner, center + dir * outer, Color(1.0, 1.0, 0.85, fade), 2.0)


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
