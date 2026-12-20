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
## Two pressures, both without a game over (patch 10 puts the core temperature
## back next to the AI):
##
## The core temperature: a bar rises while the popup is open
## (TEMP_RISE_PER_SECOND). When it is full the grid is shuffled again with a
## message and the bar starts from zero.
##
## The AI's interference: while the popup is open, every AI_INTERVAL seconds the
## AI turns ONE piece by a quarter turn, and each turn heats the core by
## AI_HEAT. It warns first: for AI_WARN_TIME seconds the piece blinks red and
## the status line says so. The piece is on the liquid's present path, one
## whose turn makes the liquid retreat; when no such piece exists it is one
## next to the liquid (next to the source while everything is dry), tree
## pieces first. The AI never completes the path: it skips a turn that would
## solve the grid, and it does nothing at all once the grid is solved.
## Balance: the heat of the bar alone would take 1 / TEMP_RISE_PER_SECOND
## seconds; each AI turn takes AI_HEAT / TEMP_RISE_PER_SECOND seconds off
## that, so with the AI at its pace the core is full after about 45 seconds
## (the old bar alone took 40). An overheat reshuffle also gives the player the
## grace back. Both clocks run only while the popup is open (`active`); the AI's
## starts again with a grace of AI_FIRST_DELAY seconds (before the first
## warning) each time the popup is opened.
##
## Layout (inside the popup's 416 x 180 content area): a status line on top
## (the valves that are fed and the temperature, or the AI's warning, or the
## overheat message), the temperature bar under it, the grid, one short hint
## line at the bottom. Fonts are 12 or more.
##
## Controls: arrows / W A S D move the cursor (the popup reports them
## through direction_pressed and the panel calls handle_direction()), Space
## or Enter (ui_accept) turns the selected piece, mouse click selects and
## turns a piece (right click turns it back).

signal completed
signal turned
signal overheated
## The AI starts to warn about a piece (cell index), and then turns it.
signal warned(cell: int)
signal interfered(cell: int)

## Scales the AI's timing, the heat and the mess by the chosen difficulty (patch 12).
const Difficulty := preload("res://scripts/levels/rooms/communications/difficulty_communications.gd")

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

## The AI's interference (seconds). The grace is the time after the popup
## opens before the first warning; the interval is the time between two turns.
## Core temperature (0 .. TEMP_MAX), rising TEMP_RISE_PER_SECOND each second
## while the popup is open; each AI turn adds AI_HEAT.
const TEMP_MAX := 1.0
const TEMP_RISE_PER_SECOND := 0.018
const AI_HEAT := 0.06
const OVERHEAT_MESSAGE := "هسته داغ شد!"
const OVERHEAT_MESSAGE_TIME := 2.0
const AI_FIRST_DELAY := 6.0
const AI_INTERVAL := 15.0
const AI_WARN_TIME := 1.2
const AI_MESSAGE_TIME := 2.0
## Sounds (AudioManager names): the warning, and the turn itself.
const AI_WARN_SOUND := "glitch"
const AI_TURN_SOUND := "zap"
const AI_WARN_TEXT := "هوش مصنوعی… یک لوله را می‌بندد…"
const AI_TURN_TEXT := "هوش مصنوعی یک لوله را چرخاند!"
const STATUS_TEXT := "شیرهای وصل‌شده: %s از ۳ — دما: %s٪"
const HINT_TEXT := "WASD: حرکت — Space: چرخاندن"

# Drawing (pixels inside the popup's content area, 416 x 180).
const CELL := 32.0
const GRID_ORIGIN := Vector2(128, 33)
## The temperature bar, between the status line and the grid.
const BAR_RECT := Rect2(12, 22, 392, 8)
const BAR_BG := Color(0.12, 0.14, 0.18)
const TEMP_COLD := Color(0.3, 0.8, 1.0)
const TEMP_HOT := Color(1.0, 0.3, 0.2)
const PIPE_WIDTH := 8.0
const STUB_LENGTH := 20.0
const END_RADIUS := 7.0
const STATUS_HEIGHT := 20.0
const HINT_HEIGHT := 18.0
const HINT_FONT_SIZE := 12
const STATUS_FONT_SIZE := 14
const CELL_BG := Color(0.1, 0.13, 0.18)
const CELL_BORDER := Color(0.22, 0.28, 0.36)
const PIPE_COLOR := Color(0.38, 0.45, 0.55)
const LIQUID_COLOR := Color(0.3, 0.85, 1.0)
const CURSOR_COLOR := Color(1.0, 0.85, 0.3)
const VALVE_OFF_COLOR := Color(0.75, 0.3, 0.3)
const VALVE_ON_COLOR := Color(0.35, 0.95, 0.5)
const HINT_COLOR := Color(0.65, 0.72, 0.8)
const STATUS_COLOR := Color(0.85, 0.9, 1.0)
const MESSAGE_COLOR := Color(1.0, 0.45, 0.3)
const AI_WARN_FILL := Color(1.0, 0.25, 0.2, 0.4)
const AI_WARN_FILL_DIM := Color(1.0, 0.25, 0.2, 0.12)
const AI_WARN_BORDER := Color(1.0, 0.3, 0.25)

## Piece kind and angle (0..3 clockwise quarter turns) of each cell,
## index = row * COLS + col.
var kinds: Array[int] = []
var rots: Array[int] = []
## Openings the carved tree needs at each cell (0 = decoy cell).
var tree_masks: Array[int] = []
var cursor: Vector2i = Vector2i(0, SOURCE_ROW)
## Core temperature (0 .. TEMP_MAX).
var temperature: float = 0.0
## Seconds the overheat message stays on the status line.
var overheat_left: float = 0.0
## Seconds until the AI's next turn (counted down only while `active`); at
## AI_WARN_TIME or less the warning is on.
var ai_left: float = AI_FIRST_DELAY + AI_WARN_TIME
## The piece the AI is warning about (blinking red), or -1.
var warn_cell: int = -1
## True while the popup is open: only then the AI's clock runs.
var active: bool = false
## Set when the puzzle is solved: input is ignored until reset().
var locked: bool = false
## Seconds the "the AI turned a pipe" line stays on the status line.
var message_left: float = 0.0

var _rng := RandomNumberGenerator.new()
var _hint_label: Label = null
var _status_label: Label = null


func _init() -> void:
	for i in COLS * ROWS:
		kinds.append(KIND_STRAIGHT)
		rots.append(0)
		tree_masks.append(0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_rng.randomize()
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
	_update_status()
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


# --- session: the AI's interference ------------------------------------

## Fresh start: new puzzle, cold core, the cursor on the source row, the AI's
## clock at its grace.
func reset(seed_value: int = 0) -> void:
	locked = false
	temperature = 0.0
	overheat_left = 0.0
	cursor = Vector2i(0, SOURCE_ROW)
	build(seed_value)
	begin_session()


## Called each time the popup opens: the AI's clock starts again, with the
## grace before its first warning, and nothing is left from the last session.
func begin_session() -> void:
	active = true
	ai_left = ai_first_delay() + ai_warn_time()
	warn_cell = -1
	message_left = 0.0
	overheat_left = 0.0
	_update_status()
	queue_redraw()


## The AI's timing and the heat on the current difficulty (patch 12): the
## constants above, scaled by difficulty_communications.gd (on normal they are
## the constants).
func ai_first_delay() -> float:
	return Difficulty.scaled_time(AI_FIRST_DELAY)


func ai_interval() -> float:
	return Difficulty.scaled_time(AI_INTERVAL)


func ai_warn_time() -> float:
	return Difficulty.warn_time(AI_WARN_TIME)


func temp_rise_per_second() -> float:
	return Difficulty.heat(TEMP_RISE_PER_SECOND)


func ai_heat() -> float:
	return Difficulty.heat(AI_HEAT)


## Advances the timers (called from _process; tests call it directly).
func step(delta: float) -> void:
	if message_left > 0.0:
		message_left = maxf(0.0, message_left - delta)
	if overheat_left > 0.0:
		overheat_left = maxf(0.0, overheat_left - delta)
	if active and not locked:
		temperature = minf(TEMP_MAX, temperature + temp_rise_per_second() * delta)
		_step_ai(delta)
		if temperature >= TEMP_MAX:
			overheat()
		queue_redraw()
	_update_status()


## The core got too hot: shuffle the grid again, cool down, say so. The AI's
## warning is dropped and its clock gets the grace back.
func overheat() -> void:
	if locked:
		return
	temperature = 0.0
	warn_cell = -1
	ai_left = ai_first_delay() + ai_warn_time()
	scramble_rotations(_rng, true)
	overheat_left = OVERHEAT_MESSAGE_TIME
	overheated.emit()
	_update_status()
	queue_redraw()


func _process(delta: float) -> void:
	step(delta)


func _step_ai(delta: float) -> void:
	ai_left -= delta
	if warn_cell < 0 and ai_left <= ai_warn_time():
		var target: int = pick_ai_target(_rng)
		if target < 0:
			ai_left = ai_interval()
			return
		warn_cell = target
		_play_sound(AI_WARN_SOUND)
		warned.emit(target)
	if warn_cell >= 0:
		queue_redraw()
		if ai_left <= 0.0:
			_ai_turn()


## The AI turns the piece it warned about, unless the grid got solved in the
## meantime or this very turn would solve it: it never completes the path.
func _ai_turn() -> void:
	var cell: int = warn_cell
	warn_cell = -1
	ai_left = ai_interval()
	queue_redraw()
	if locked or cell < 0 or would_solve(cell):
		return
	rots[cell] = posmod(rots[cell] + 1, 4)
	temperature = minf(TEMP_MAX, temperature + ai_heat())
	message_left = AI_MESSAGE_TIME
	_play_sound(AI_TURN_SOUND)
	interfered.emit(cell)


## The piece the AI picks (a cell index), or -1 when there is none. First
## choice: a piece the liquid has reached whose quarter turn makes the liquid
## retreat. Otherwise a piece next to the liquid (next to the source while
## everything is dry), tree pieces first. A piece whose turn would solve the
## grid is never picked.
func pick_ai_target(rng: RandomNumberGenerator) -> int:
	var filled: Array[bool] = fill_cells()
	var wet: int = _count_true(filled)
	var hurting: Array[int] = []
	for i in COLS * ROWS:
		if filled[i] and _fill_after_turn(i) < wet and not would_solve(i):
			hurting.append(i)
	if not hurting.is_empty():
		return hurting[rng.randi_range(0, hurting.size() - 1)]
	var seeds: Array[int] = []
	if wet > 0:
		for i in COLS * ROWS:
			if filled[i]:
				seeds.append(i)
	else:
		seeds.append(cell_index(0, SOURCE_ROW))
	var near: Array[int] = []
	var preferred: Array[int] = []
	if wet == 0 and not would_solve(seeds[0]):
		near.append(seeds[0])
		if tree_masks[seeds[0]] != 0:
			preferred.append(seeds[0])
	for i in seeds:
		for bit in [UP, RIGHT, DOWN, LEFT]:
			var off: Vector2i = direction_offset(bit)
			var nc: int = col_of(i) + off.x
			var nr: int = row_of(i) + off.y
			if nc < 0 or nc >= COLS or nr < 0 or nr >= ROWS:
				continue
			var j: int = cell_index(nc, nr)
			if filled[j] or near.has(j) or would_solve(j):
				continue
			near.append(j)
			if tree_masks[j] != 0:
				preferred.append(j)
	var pool: Array[int] = preferred if not preferred.is_empty() else near
	if pool.is_empty():
		return -1
	return pool[rng.randi_range(0, pool.size() - 1)]


## True when one more quarter turn of piece i would solve the grid.
func would_solve(i: int) -> bool:
	rots[i] = posmod(rots[i] + 1, 4)
	var solved_now: bool = is_solved()
	rots[i] = posmod(rots[i] - 1, 4)
	return solved_now


## How many cells the liquid would fill after one quarter turn of piece i.
func _fill_after_turn(i: int) -> int:
	rots[i] = posmod(rots[i] + 1, 4)
	var count: int = _count_true(fill_cells())
	rots[i] = posmod(rots[i] - 1, 4)
	return count


func _count_true(flags: Array[bool]) -> int:
	var n := 0
	for flag in flags:
		if flag:
			n += 1
	return n


## The status line: the AI's warning, then the note that it turned a pipe,
## otherwise how many valves are fed.
func status_text() -> String:
	if warn_cell >= 0:
		return AI_WARN_TEXT
	if overheat_left > 0.0:
		return OVERHEAT_MESSAGE
	if message_left > 0.0:
		return AI_TURN_TEXT
	return STATUS_TEXT % [fa_digits(valves_filled()), fa_digits(temperature_percent())]


## The core temperature as a whole percent (0 .. 100).
func temperature_percent() -> int:
	return int(round(clampf(temperature / TEMP_MAX, 0.0, 1.0) * 100.0))


## `n` written with Persian digits.
static func fa_digits(n: int) -> String:
	var out := ""
	for ch in str(n):
		out += ch if ch == "-" else String.chr(0x06F0 + int(ch))
	return out


func _update_status() -> void:
	if _status_label == null:
		return
	var text: String = status_text()
	if _status_label.text == text:
		return
	_status_label.text = text
	var color: Color = MESSAGE_COLOR if (warn_cell >= 0 or message_left > 0.0 or overheat_left > 0.0) else STATUS_COLOR
	_status_label.add_theme_color_override("font_color", color)


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _check_solved() -> void:
	if not locked and is_solved():
		locked = true
		warn_cell = -1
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
	# The AI's warning: the piece it is about to turn blinks red.
	if warn_cell >= 0:
		var wc: Vector2 = cell_center(col_of(warn_cell), row_of(warn_cell))
		var warn_rect := Rect2(wc - Vector2(CELL, CELL) * 0.5 + Vector2(1, 1), Vector2(CELL - 2, CELL - 2))
		var flash_on: bool = int(maxf(ai_left, 0.0) * 6.0) % 2 == 0
		draw_rect(warn_rect, AI_WARN_FILL if flash_on else AI_WARN_FILL_DIM)
		draw_rect(warn_rect, AI_WARN_BORDER, false, 2.0)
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
