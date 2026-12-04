extends Control
## Last Signal — communications puzzle 2: core coolant circuit (port step 2).
## Ported from the core_chamber branch; the logic is unchanged.
##
## A 5x4 grid of pipe pieces (straight, bent, T), drawn with _draw (coded
## shapes, no art). Liquid enters from one source on the left side and has
## to reach the three valves on the right side. A piece only turns: it
## never moves. The path the liquid takes is coloured.
##
## Always solvable: build() first carves a solved TREE (one trunk from the
## source with branches to the three valves; no cell has more than 3
## openings), gives every cell of the tree the piece kind that fits its
## openings, fills the other cells with decoy pieces, and only then turns
## every piece to a random angle. solution_moves() lists the turns that
## undo the scramble (one entry per clockwise quarter turn), and
## solution_turns() counts them.
##
## Connections: a piece has up to four openings (UP, RIGHT, DOWN, LEFT bits).
## Two neighbours are joined only when BOTH open towards each other. The
## source feeds cell (0, SOURCE_ROW) through its LEFT opening; a valve is
## fed when its cell is filled and has its RIGHT opening.
##
## Core temperature: a bar rises while the puzzle is open (TEMP_RISE_PER_SECOND).
## When it is full the grid is shuffled again with a message and the bar
## starts from zero. There is no game over.
##
## Controls: arrows / W A S D move the cursor (the popup reports them
## through direction_pressed and the panel calls handle_direction()), Space
## or Enter (ui_accept) turns the selected piece, mouse click selects and
## turns a piece (right click turns it back).

signal completed
signal overheated
signal turned

const COLS := 5
const ROWS := 4
const SOURCE_ROW := 1
const VALVE_ROWS := [0, 2, 3]
const UP := 1
const RIGHT := 2
const DOWN := 4
const LEFT := 8
const KIND_STRAIGHT := 0
const KIND_BENT := 1
const KIND_TEE := 2
## Openings of each kind at angle 0 (turning clockwise: UP -> RIGHT -> DOWN -> LEFT).
const BASE_MASKS := [5, 3, 11]
const MAX_BUILD_TRIES := 80
const MAX_PATH_CELLS := 9

## Core temperature (0 .. TEMP_MAX), rising TEMP_RISE_PER_SECOND each second.
const TEMP_MAX := 1.0
const TEMP_RISE_PER_SECOND := 0.025
const OVERHEAT_MESSAGE := "هسته داغ شد!"
const OVERHEAT_MESSAGE_TIME := 2.0
const TEMP_TITLE := "دمای هسته"
const HINT_TEXT := "انتخاب: فلش‌ها / WASD\nچرخاندن: Space / Enter\nیا کلیک موس\nهدف: مایع به سه شیر برسد"

# Drawing (pixels inside the popup's content area).
const CELL := 36.0
const GRID_ORIGIN := Vector2(72, 26)
const PIPE_WIDTH := 8.0
const STUB_LENGTH := 20.0
const END_RADIUS := 7.0
const BAR_RECT := Rect2(12, 4, 290, 10)
const HINT_FONT_SIZE := 11
const MESSAGE_FONT_SIZE := 14
const TEMP_FONT_SIZE := 11
const CELL_BG := Color(0.1, 0.13, 0.18)
const CELL_BORDER := Color(0.22, 0.28, 0.36)
const PIPE_COLOR := Color(0.38, 0.45, 0.55)
const LIQUID_COLOR := Color(0.3, 0.85, 1.0)
const CURSOR_COLOR := Color(1.0, 0.85, 0.3)
const VALVE_OFF_COLOR := Color(0.75, 0.3, 0.3)
const VALVE_ON_COLOR := Color(0.35, 0.95, 0.5)
const BAR_BG := Color(0.12, 0.14, 0.18)
const TEMP_COLD := Color(0.3, 0.8, 1.0)
const TEMP_HOT := Color(1.0, 0.3, 0.2)
const HINT_COLOR := Color(0.65, 0.72, 0.8)
const MESSAGE_COLOR := Color(1.0, 0.45, 0.3)
const TEMP_LABEL_COLOR := Color(0.85, 0.9, 1.0)

## Piece kind and angle (0..3 clockwise quarter turns) of each cell,
## index = row * COLS + col.
var kinds: Array[int] = []
var rots: Array[int] = []
## Openings the carved tree needs at each cell (0 = decoy cell).
var tree_masks: Array[int] = []
var cursor: Vector2i = Vector2i(0, SOURCE_ROW)
var temperature: float = 0.0
## True while the popup is open: only then the core heats up.
var active: bool = false
## Set when the puzzle is solved: input is ignored until reset().
var locked: bool = false
var message_left: float = 0.0

var _rng := RandomNumberGenerator.new()
var _hint_label: Label = null
var _temp_label: Label = null
var _message_label: Label = null


func _init() -> void:
	for i in COLS * ROWS:
		kinds.append(KIND_STRAIGHT)
		rots.append(0)
		tree_masks.append(0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_rng.randomize()
	_hint_label = _make_label("HintLabel", HINT_FONT_SIZE, HINT_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint_label.text = HINT_TEXT
	add_child(_hint_label)
	_hint_label.anchor_left = 0.7
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 0.1
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = 0.0
	_hint_label.offset_top = 0.0
	_hint_label.offset_right = 0.0
	_hint_label.offset_bottom = 0.0
	_temp_label = _make_label("TempLabel", TEMP_FONT_SIZE, TEMP_LABEL_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	_temp_label.text = TEMP_TITLE
	add_child(_temp_label)
	_temp_label.anchor_left = 0.74
	_temp_label.anchor_right = 1.0
	_temp_label.offset_left = 0.0
	_temp_label.offset_top = 0.0
	_temp_label.offset_right = 0.0
	_temp_label.offset_bottom = 18.0
	_message_label = _make_label("MessageLabel", MESSAGE_FONT_SIZE, MESSAGE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_message_label.text = OVERHEAT_MESSAGE
	_message_label.visible = false
	add_child(_message_label)
	_message_label.anchor_top = 1.0
	_message_label.anchor_right = 1.0
	_message_label.anchor_bottom = 1.0
	_message_label.offset_left = 0.0
	_message_label.offset_top = -22.0
	_message_label.offset_right = 0.0
	_message_label.offset_bottom = 0.0


# --- pieces and connections (no drawing, no tree needed) ---------------

## `mask` turned `turns` clockwise quarter turns.
static func rotate_mask(mask: int, turns: int) -> int:
	var m: int = mask
	for n in posmod(turns, 4):
		m = ((m << 1) | (m >> 3)) & 15
	return m


static func opposite(direction_bit: int) -> int:
	return rotate_mask(direction_bit, 2)


static func bit_count(mask: int) -> int:
	var n := 0
	for bit in [UP, RIGHT, DOWN, LEFT]:
		if mask & bit != 0:
			n += 1
	return n


## The piece kind whose openings can form `mask` (2 or 3 openings).
static func kind_for_mask(mask: int) -> int:
	if bit_count(mask) == 3:
		return KIND_TEE
	if mask == (UP | DOWN) or mask == (LEFT | RIGHT):
		return KIND_STRAIGHT
	return KIND_BENT


static func cell_index(col: int, row: int) -> int:
	return row * COLS + col


static func col_of(i: int) -> int:
	return i % COLS


static func row_of(i: int) -> int:
	return int(float(i) / float(COLS))


static func direction_offset(direction_bit: int) -> Vector2i:
	match direction_bit:
		UP:
			return Vector2i(0, -1)
		RIGHT:
			return Vector2i(1, 0)
		DOWN:
			return Vector2i(0, 1)
	return Vector2i(-1, 0)


func piece_mask(i: int) -> int:
	return rotate_mask(BASE_MASKS[kinds[i]], rots[i])


## Test and build helper: put a piece of `kind` at angle `rot` in cell i.
func set_piece(i: int, kind: int, rot: int) -> void:
	kinds[i] = kind
	rots[i] = posmod(rot, 4)
	queue_redraw()


## Which cells the liquid fills: a flood from the source through joined
## openings. Empty when the source cell does not open to the left.
func fill_cells() -> Array[bool]:
	var filled: Array[bool] = []
	filled.resize(COLS * ROWS)
	filled.fill(false)
	var start: int = cell_index(0, SOURCE_ROW)
	if piece_mask(start) & LEFT == 0:
		return filled
	var queue: Array[int] = [start]
	filled[start] = true
	while not queue.is_empty():
		var i: int = queue.pop_back()
		var col: int = col_of(i)
		var row: int = row_of(i)
		var mask: int = piece_mask(i)
		for bit in [UP, RIGHT, DOWN, LEFT]:
			if mask & bit == 0:
				continue
			var step_to: Vector2i = direction_offset(bit)
			var nc: int = col + step_to.x
			var nr: int = row + step_to.y
			if nc < 0 or nc >= COLS or nr < 0 or nr >= ROWS:
				continue
			var j: int = cell_index(nc, nr)
			if filled[j] or piece_mask(j) & opposite(bit) == 0:
				continue
			filled[j] = true
			queue.append(j)
	return filled


## How many of the valves are fed right now.
func valves_filled() -> int:
	var filled: Array[bool] = fill_cells()
	var n := 0
	for r in VALVE_ROWS:
		var i: int = cell_index(COLS - 1, r)
		if filled[i] and piece_mask(i) & RIGHT != 0:
			n += 1
	return n


func is_solved() -> bool:
	return valves_filled() == VALVE_ROWS.size()


## Turns cell i by `count` clockwise quarter turns (a normal player move).
## Returns false when ignored (locked or bad cell).
func rotate_cell(i: int, count: int = 1) -> bool:
	if locked or i < 0 or i >= COLS * ROWS or count == 0:
		return false
	rots[i] = posmod(rots[i] + count, 4)
	turned.emit()
	_check_solved()
	queue_redraw()
	return true


func rotate_selected() -> bool:
	return rotate_cell(cell_index(cursor.x, cursor.y), 1)


## Keyboard: the arrows / WASD move the cursor over the grid (clamped).
func handle_direction(direction: Vector2i) -> void:
	if locked:
		return
	cursor = Vector2i(clampi(cursor.x + direction.x, 0, COLS - 1), clampi(cursor.y + direction.y, 0, ROWS - 1))
	queue_redraw()


# --- building: solved tree, decoys, scramble ---------------------------

## Builds a new puzzle: a carved solved tree, decoys, a random scramble
## that is never already solved. seed_value 0 = random.
func build(seed_value: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	var masks: Array[int] = []
	for attempt in MAX_BUILD_TRIES:
		masks = _carve_tree(rng)
		if not masks.is_empty():
			break
	if masks.is_empty():
		# Never seen in 4000 simulated builds; keep the old puzzle then.
		push_error("pipes: could not carve a solved tree")
		return
	for i in COLS * ROWS:
		tree_masks[i] = masks[i]
		if masks[i] != 0:
			kinds[i] = kind_for_mask(masks[i])
		else:
			kinds[i] = rng.randi_range(KIND_STRAIGHT, KIND_TEE)
	locked = false
	scramble_rotations(rng)


## Turns every piece to a random angle, never already solved. With
## require_change (the overheat reshuffle) the result also differs from the
## current angles; a fresh build() leaves it off, so the same seed always
## gives the same grid.
func scramble_rotations(rng: RandomNumberGenerator, require_change: bool = false) -> void:
	var before: Array[int] = rots.duplicate()
	for attempt in 40:
		for i in COLS * ROWS:
			rots[i] = rng.randi_range(0, 3)
		if (not require_change or rots != before) and not is_solved():
			break
	if require_change and rots == before:
		# Practically unreachable: force a difference.
		rots[0] = posmod(rots[0] + 1, 4)
	if is_solved():
		# Practically unreachable: break the first tree piece.
		for i in COLS * ROWS:
			if tree_masks[i] != 0:
				rots[i] = posmod(rots[i] + 1, 4)
				if not is_solved():
					break
	queue_redraw()


## A solved tree as one opening mask per cell, or [] when this try fails.
func _carve_tree(rng: RandomNumberGenerator) -> Array[int]:
	var masks: Array[int] = []
	masks.resize(COLS * ROWS)
	masks.fill(0)
	var in_tree: Array[bool] = []
	in_tree.resize(COLS * ROWS)
	in_tree.fill(false)
	var source: int = cell_index(0, SOURCE_ROW)
	masks[source] = LEFT
	in_tree[source] = true
	var valves: Array[int] = []
	for r in VALVE_ROWS:
		valves.append(cell_index(COLS - 1, r))
	var order: Array[int] = valves.duplicate()
	_shuffle(order, rng)
	for v in order:
		masks[v] |= RIGHT
		var path: Array[int] = []
		var seen: Array[bool] = []
		seen.resize(COLS * ROWS)
		seen.fill(false)
		if not _find_path(v, masks, in_tree, valves, seen, path, rng):
			return []
		# path = [v, ..., last free cell, junction in the tree]
		for n in range(path.size() - 1):
			var a: int = path[n]
			var b: int = path[n + 1]
			var bit: int = _bit_towards(a, b)
			masks[a] |= bit
			masks[b] |= opposite(bit)
			in_tree[a] = true
	return masks


## Random depth-first walk from valve cell `c` over free cells until it
## touches a tree cell that still has a spare opening (at most 3 in all).
func _find_path(c: int, masks: Array[int], in_tree: Array[bool], valves: Array[int], seen: Array[bool], path: Array[int], rng: RandomNumberGenerator) -> bool:
	seen[c] = true
	path.append(c)
	var bits: Array[int] = [UP, RIGHT, DOWN, LEFT]
	_shuffle(bits, rng)
	var col: int = col_of(c)
	var row: int = row_of(c)
	for bit in bits:
		var off: Vector2i = direction_offset(bit)
		var nc: int = col + off.x
		var nr: int = row + off.y
		if nc < 0 or nc >= COLS or nr < 0 or nr >= ROWS:
			continue
		var j: int = cell_index(nc, nr)
		if in_tree[j]:
			if bit_count(masks[j]) <= 2:
				path.append(j)
				return true
			continue
		if seen[j] or valves.has(j) or path.size() >= MAX_PATH_CELLS:
			continue
		if _find_path(j, masks, in_tree, valves, seen, path, rng):
			return true
	path.pop_back()
	return false


func _bit_towards(from_cell: int, to_cell: int) -> int:
	var d := Vector2i(col_of(to_cell) - col_of(from_cell), row_of(to_cell) - row_of(from_cell))
	for bit in [UP, RIGHT, DOWN, LEFT]:
		if direction_offset(bit) == d:
			return bit
	return 0


func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for n in range(items.size() - 1, 0, -1):
		var k: int = rng.randi_range(0, n)
		var tmp: Variant = items[n]
		items[n] = items[k]
		items[k] = tmp


## One entry per clockwise quarter turn (a cell index) that solves the
## puzzle by turning only the tree's cells to where they need to be.
func solution_moves() -> Array[int]:
	var moves: Array[int] = []
	for i in COLS * ROWS:
		if tree_masks[i] == 0:
			continue
		var best: int = 4
		for r in 4:
			if rotate_mask(BASE_MASKS[kinds[i]], r) == tree_masks[i]:
				best = mini(best, posmod(r - rots[i], 4))
		for n in best:
			moves.append(i)
	return moves


func solution_turns() -> int:
	return solution_moves().size()


# --- session: temperature, overheating ---------------------------------

## Fresh start: new puzzle, cold core, cursor on the source row.
func reset(seed_value: int = 0) -> void:
	locked = false
	temperature = 0.0
	message_left = 0.0
	if _message_label != null:
		_message_label.visible = false
	cursor = Vector2i(0, SOURCE_ROW)
	build(seed_value)
	begin_session()


## Called each time the popup opens.
func begin_session() -> void:
	active = true
	queue_redraw()


## The core got too hot: shuffle the grid again, cool down, say so.
func overheat() -> void:
	if locked:
		return
	temperature = 0.0
	scramble_rotations(_rng, true)
	message_left = OVERHEAT_MESSAGE_TIME
	if _message_label != null:
		_message_label.visible = true
	overheated.emit()


## Advances the timers (called from _process; tests call it directly).
func step(delta: float) -> void:
	if message_left > 0.0:
		message_left = maxf(0.0, message_left - delta)
		if message_left == 0.0 and _message_label != null:
			_message_label.visible = false
	if not active or locked:
		return
	temperature = minf(TEMP_MAX, temperature + TEMP_RISE_PER_SECOND * delta)
	queue_redraw()
	if temperature >= TEMP_MAX:
		overheat()


func _process(delta: float) -> void:
	step(delta)


func _check_solved() -> void:
	if not locked and is_solved():
		locked = true
		completed.emit()


# --- input -------------------------------------------------------------

## Cell under a local point, or (-1, -1).
func cell_at(pos: Vector2) -> Vector2i:
	var rel: Vector2 = pos - GRID_ORIGIN
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	var col: int = int(rel.x / CELL)
	var row: int = int(rel.y / CELL)
	if col >= COLS or row >= ROWS:
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func cell_center(col: int, row: int) -> Vector2:
	return GRID_ORIGIN + Vector2((float(col) + 0.5) * CELL, (float(row) + 0.5) * CELL)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		var hit: Vector2i = cell_at(button.position)
		if hit.x >= 0 and not locked:
			cursor = hit
			if button.button_index == MOUSE_BUTTON_LEFT:
				rotate_cell(cell_index(hit.x, hit.y), 1)
				accept_event()
			elif button.button_index == MOUSE_BUTTON_RIGHT:
				rotate_cell(cell_index(hit.x, hit.y), 3)
				accept_event()
			queue_redraw()
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		rotate_selected()
		accept_event()


# --- drawing -----------------------------------------------------------

func _draw() -> void:
	draw_rect(BAR_RECT, BAR_BG)
	var heat: float = clampf(temperature / TEMP_MAX, 0.0, 1.0)
	draw_rect(Rect2(BAR_RECT.position, Vector2(BAR_RECT.size.x * heat, BAR_RECT.size.y)), TEMP_COLD.lerp(TEMP_HOT, heat))
	var filled: Array[bool] = fill_cells()
	for row in ROWS:
		for col in COLS:
			var i: int = cell_index(col, row)
			var center: Vector2 = cell_center(col, row)
			var cell_rect := Rect2(center - Vector2(CELL, CELL) * 0.5, Vector2(CELL, CELL))
			draw_rect(cell_rect, CELL_BG)
			draw_rect(cell_rect, CELL_BORDER, false, 1.0)
			var color: Color = LIQUID_COLOR if filled[i] else PIPE_COLOR
			var mask: int = piece_mask(i)
			for bit in [UP, RIGHT, DOWN, LEFT]:
				if mask & bit != 0:
					var off: Vector2i = direction_offset(bit)
					draw_line(center, center + Vector2(off) * (CELL * 0.5), color, PIPE_WIDTH)
			draw_circle(center, PIPE_WIDTH * 0.5, color)
	# Source on the left, valves on the right.
	var source_center: Vector2 = cell_center(0, SOURCE_ROW)
	var source_edge: Vector2 = source_center - Vector2(CELL * 0.5, 0)
	draw_line(source_edge, source_edge - Vector2(STUB_LENGTH, 0), LIQUID_COLOR, PIPE_WIDTH)
	draw_circle(source_edge - Vector2(STUB_LENGTH, 0), END_RADIUS, LIQUID_COLOR)
	for r in VALVE_ROWS:
		var vi: int = cell_index(COLS - 1, r)
		var on: bool = filled[vi] and piece_mask(vi) & RIGHT != 0
		var vcolor: Color = VALVE_ON_COLOR if on else VALVE_OFF_COLOR
		var edge: Vector2 = cell_center(COLS - 1, r) + Vector2(CELL * 0.5, 0)
		draw_line(edge, edge + Vector2(STUB_LENGTH, 0), vcolor, PIPE_WIDTH)
		draw_circle(edge + Vector2(STUB_LENGTH, 0), END_RADIUS, vcolor)
	# Cursor.
	var cc: Vector2 = cell_center(cursor.x, cursor.y)
	draw_rect(Rect2(cc - Vector2(CELL, CELL) * 0.5 + Vector2(1, 1), Vector2(CELL - 2, CELL - 2)), CURSOR_COLOR, false, 2.0)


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
