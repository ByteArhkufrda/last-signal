extends Control
## Last Signal — command_center puzzle 3: the emergency message (cc2).
##
## The message is sent by a scared, tired technician who has lost his
## memory. At the top stands his own scrap of memory (a note); under it
## three half-sentences, each with a blank word. Under each sentence lie
## three ways to finish it. Only one of them says what the note says; the
## other two are things a frightened person could say too, but they say
## something else. Choosing a wrong one turns it red (it stays red); the
## right one fills the blank. When all three sentences are right the send
## button wakes up: it has to be HELD (Enter/Space or the mouse button)
## until its bar is full, 1.5 seconds. Letting go early empties the bar.
##
## Always solvable: every row has exactly one right ending (always the
## first entry of ROWS in the data; only the order on screen is random),
## wrong endings never block anything, and the send button works as soon
## as the three right ones are in.
##
## Keyboard: W/S (up/down) pick a sentence or the send button, A/D
## (left/right) move over the three endings, Enter/Space chooses the ending
## under the cursor, and held on the send button sends. The popup reports
## the arrows/WASD through direction_pressed and the panel calls
## handle_direction(); Enter/Space arrive here as ui_accept (this control
## holds the focus). Mouse: click an ending; hold the send button.

signal changed
signal wrong_picked(row: int, slot: int)
signal completed

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")

const ROW_COUNT := 3
const OPTION_COUNT := 3
## Index of the send button in the cursor order (rows are 0..2).
const SEND_STOP := 3
## How long the send button must be held (seconds).
const HOLD_TIME := 1.5
## While the send button is held, a beep sounds this often (seconds).
const HOLD_BEEP_TIME := 0.3
## What a mark in `marks` can be.
const MARK_NONE := 0
const MARK_WRONG := 1
const MARK_RIGHT := 2
## The technician's note: what he still knows, in his own words.
const NOTE_TEXT := "فقط همین‌ها یادمه: هنوز نفس می‌کشیم. کشتی داغون شده. یکی باید بیاد."
## What a blank looks like before it is filled.
const BLANK_TEXT := "···"
## Each row: how the sentence starts and its three endings. The FIRST
## ending is the right one.
const ROWS := [
	{"start": "ما اینجاییم…", "options": ["هنوز زنده‌ایم.", "ولی کسی نمونده.", "فقط من مونده‌م."]},
	{"start": "کشتی…", "options": ["خیلی آسیب دیده.", "سالمه، فقط خاموشه.", "تقریباً سالمه."]},
	{"start": "هر کی هستی…", "options": ["کمک بفرست.", "دنبالمون نیا.", "منتظر بمون."]},
]
const START_TEXT := "جمله‌ها رو کامل کن"
const WRONG_TEXT := "نه… این اونی نیست که یادمه"
const READY_TEXT := "حالا ارسال رو نگه دار"
const NOT_READY_TEXT := "اول جمله‌ها رو درست کن"
const HOLD_TEXT := "نگه دار… نگه دار…"
const SENT_TEXT := "رفت. شنیده می‌شه؟"
const SEND_TEXT := "ارسال — نگه دار"
const HINT_TEXT := "W / S جمله — A / D گزینه — Enter یا Space انتخاب"

# Drawing (pixels inside the popup's content area).
const NOTE_HEIGHT := 18.0
const ROW_X := 10.0
const ROW_TOP := 22.0
const ROW_STEP := 42.0
const SENTENCE_HEIGHT := 18.0
const OPTION_TOP := 19.0
const OPTION_HEIGHT := 20.0
const OPTION_GAP := 6.0
const SEND_TOP := 150.0
const SEND_SIZE := Vector2(220, 24)
const STATUS_TOP := 176.0
const LABEL_HEIGHT := 18.0
const STATUS_FONT_SIZE := 13
const HINT_FONT_SIZE := 11
const NOTE_FONT_SIZE := 11
const SENTENCE_FONT_SIZE := 14
const OPTION_FONT_SIZE := 12
const NOTE_COLOR := Color(1.0, 0.85, 0.5)
const SENTENCE_COLOR := Color(0.9, 0.96, 1.0)
const OPTION_COLOR := Color(0.1, 0.14, 0.2)
const OPTION_WRONG_COLOR := Color(0.6, 0.12, 0.14)
const OPTION_RIGHT_COLOR := Color(0.12, 0.45, 0.22)
const OPTION_BORDER_COLOR := Color(0.3, 0.4, 0.5, 0.8)
const OPTION_TEXT_COLOR := Color(0.9, 0.96, 1.0)
const OPTION_OFF_TEXT_COLOR := Color(0.55, 0.6, 0.66)
const CURSOR_COLOR := Color(0.85, 0.97, 1.0)
const SEND_OFF_COLOR := Color(0.1, 0.13, 0.17)
const SEND_COLOR := Color(0.12, 0.2, 0.3)
const SEND_FILL_COLOR := Color(0.3, 0.7, 0.85)
const SEND_DONE_COLOR := Color(0.2, 0.75, 0.35)
const STATUS_COLOR := Color(0.85, 0.95, 1.0)
const HINT_COLOR := Color(0.65, 0.72, 0.8)

## For each row: the order of its endings on screen (a permutation of
## 0..2, where 0 is the right ending).
var orders: Array = []
## For each row: the mark of each place on screen (MARK_*).
var marks: Array = []
## Row (0..2) or SEND_STOP under the keyboard cursor.
var cursor: int = 0
## For each row: the place (0..2) the keyboard cursor is on.
var option_cursor: Array[int] = [0, 0, 0]
## Seconds the send button has been held; `holding` says it is held now.
var hold_time: float = 0.0
var holding: bool = false
## How many hold beeps have sounded in the current hold.
var hold_beeps: int = 0
## Set when the message is sent: input is ignored until reset().
var locked: bool = false
var status_text: String = ""

var _sentence_labels: Array[Label] = []
var _option_labels: Array = []
var _send_label: Label = null
var _note_label: Label = null
var _status_label: Label = null
var _hint_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_note_label = _make_label("NoteLabel", NOTE_FONT_SIZE, NOTE_COLOR)
	_note_label.text = NOTE_TEXT
	add_child(_note_label)
	_note_label.anchor_right = 1.0
	_note_label.offset_bottom = NOTE_HEIGHT
	for row in ROW_COUNT:
		var sentence := _make_label("Sentence%d" % row, SENTENCE_FONT_SIZE, SENTENCE_COLOR)
		add_child(sentence)
		sentence.anchor_right = 1.0
		sentence.offset_top = ROW_TOP + ROW_STEP * float(row)
		sentence.offset_bottom = sentence.offset_top + SENTENCE_HEIGHT
		_sentence_labels.append(sentence)
		var labels: Array = []
		for slot in OPTION_COUNT:
			var option := _make_label("Option%d_%d" % [row, slot], OPTION_FONT_SIZE, OPTION_TEXT_COLOR)
			add_child(option)
			labels.append(option)
		_option_labels.append(labels)
	_send_label = _make_label("SendLabel", SENTENCE_FONT_SIZE, SENTENCE_COLOR)
	_send_label.text = SEND_TEXT
	add_child(_send_label)
	_status_label = _make_label("StatusLabel", STATUS_FONT_SIZE, STATUS_COLOR)
	add_child(_status_label)
	_status_label.anchor_right = 1.0
	_status_label.offset_top = STATUS_TOP
	_status_label.offset_bottom = STATUS_TOP + LABEL_HEIGHT
	_hint_label = _make_label("HintLabel", HINT_FONT_SIZE, HINT_COLOR)
	_hint_label.text = HINT_TEXT
	add_child(_hint_label)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_top = -20.0
	_layout_labels()
	_refresh_rows()
	_set_status(status_text if status_text != "" else START_TEXT)


# --- logic (no drawing, no tree needed) -------------------------------

## A new puzzle: every row gets its endings in a random order, nothing is
## chosen, nothing is held. seed_value 0 = random.
func reset(seed_value: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	orders = []
	marks = []
	for row in ROW_COUNT:
		orders.append(_random_order(rng))
		marks.append([MARK_NONE, MARK_NONE, MARK_NONE])
	option_cursor = [0, 0, 0]
	cursor = 0
	hold_time = 0.0
	holding = false
	locked = false
	_refresh_rows()
	_set_status(START_TEXT)
	queue_redraw()


## True when every row has its three endings once (the right one among
## them) and nothing is marked yet: the message can always be finished.
func is_valid_layout() -> bool:
	if orders.size() != ROW_COUNT or marks.size() != ROW_COUNT:
		return false
	for row in ROW_COUNT:
		var order: Array = orders[row]
		if order.size() != OPTION_COUNT:
			return false
		for option in OPTION_COUNT:
			if not order.has(option):
				return false
	return rows_done() == 0


## The text of ending number `option` (0 = the right one) of row `row`.
func option_text(row: int, option: int) -> String:
	return str((ROWS[row]["options"] as Array)[option])


## The text on screen at place `slot` of row `row`.
func slot_text(row: int, slot: int) -> String:
	return option_text(row, int((orders[row] as Array)[slot]))


## Place (0..2) of the right ending of `row` on screen.
func right_slot(row: int) -> int:
	return (orders[row] as Array).find(0)


func mark_at(row: int, slot: int) -> int:
	return int((marks[row] as Array)[slot])


## True when the right ending of `row` has been chosen.
func row_done(row: int) -> bool:
	if row < 0 or row >= ROW_COUNT or marks.size() != ROW_COUNT:
		return false
	return (marks[row] as Array).has(MARK_RIGHT)


## How many sentences are right.
func rows_done() -> int:
	var count := 0
	for row in ROW_COUNT:
		if row_done(row):
			count += 1
	return count


## True when all three sentences are right: the send button works.
func is_ready() -> bool:
	return rows_done() == ROW_COUNT


## The sentence of `row` as it reads now: the right ending once chosen,
## else the blank.
func row_text(row: int) -> String:
	var ending: String = option_text(row, 0) if row_done(row) else BLANK_TEXT
	return "%s %s" % [str(ROWS[row]["start"]), ending]


## All three sentences as one message, one per line.
func message_text() -> String:
	var text := ""
	for row in ROW_COUNT:
		text += row_text(row) + ("\n" if row < ROW_COUNT - 1 else "")
	return text


## Chooses place `slot` of row `row`. True when it is the right ending;
## false for a wrong one (it turns red and stays red) and for everything
## that is ignored (locked, a finished row, a place already chosen).
func choose(row: int, slot: int) -> bool:
	if locked or row < 0 or row >= ROW_COUNT or slot < 0 or slot >= OPTION_COUNT:
		return false
	if row_done(row) or mark_at(row, slot) != MARK_NONE:
		return false
	var right: bool = int((orders[row] as Array)[slot]) == 0
	var row_marks: Array = marks[row]
	row_marks[slot] = MARK_RIGHT if right else MARK_WRONG
	option_cursor[row] = slot
	if holding:
		holding = false
		hold_time = 0.0
	_refresh_rows()
	changed.emit()
	if right:
		SFX.play(self, SFX.SOUND_BLIP)
		_set_status(READY_TEXT if is_ready() else START_TEXT)
	else:
		SFX.play(self, SFX.SOUND_ERROR)
		_set_status(WRONG_TEXT)
		wrong_picked.emit(row, slot)
	queue_redraw()
	return right


## Keyboard: up/down move the cursor, left/right move over the endings.
func handle_direction(direction: Vector2i) -> void:
	if locked:
		return
	var before: Array = [cursor, option_cursor[0], option_cursor[1], option_cursor[2]]
	if direction == Vector2i.UP:
		cursor = maxi(0, cursor - 1)
	elif direction == Vector2i.DOWN:
		cursor = mini(SEND_STOP, cursor + 1)
	elif direction == Vector2i.LEFT and cursor < SEND_STOP:
		option_cursor[cursor] = maxi(0, option_cursor[cursor] - 1)
	elif direction == Vector2i.RIGHT and cursor < SEND_STOP:
		option_cursor[cursor] = mini(OPTION_COUNT - 1, option_cursor[cursor] + 1)
	if before != [cursor, option_cursor[0], option_cursor[1], option_cursor[2]]:
		SFX.play(self, SFX.SOUND_CLICK)
	queue_redraw()


## Enter/Space pressed: on a sentence it chooses the ending under the
## cursor, on the send button it starts holding.
func activate() -> void:
	if locked:
		return
	if cursor < SEND_STOP:
		choose(cursor, option_cursor[cursor])
	else:
		begin_hold()


## Enter/Space released.
func release() -> void:
	end_hold()


## Starts holding the send button. False (with a word about it) while a
## sentence is still wrong or blank, or when the puzzle is locked.
func begin_hold() -> bool:
	if locked:
		return false
	cursor = SEND_STOP
	if not is_ready():
		_set_status(NOT_READY_TEXT)
		queue_redraw()
		return false
	holding = true
	hold_time = 0.0
	hold_beeps = 0
	_set_status(HOLD_TEXT)
	queue_redraw()
	return true


## Lets go of the send button: the bar empties.
func end_hold() -> void:
	if not holding:
		return
	holding = false
	hold_time = 0.0
	hold_beeps = 0
	SFX.play(self, SFX.SOUND_CLICK)
	_set_status(READY_TEXT)
	queue_redraw()


## Advances the hold (called from _process; tests call it directly).
func step(delta: float) -> void:
	if holding and not locked:
		hold_time += delta
		if hold_time >= HOLD_TIME:
			_finish_send()
		else:
			while hold_beeps < int(hold_time / HOLD_BEEP_TIME):
				hold_beeps += 1
				SFX.play(self, SFX.SOUND_BEEP)
		queue_redraw()


func _process(delta: float) -> void:
	step(delta)


## The bar is full: the message goes out.
func _finish_send() -> void:
	holding = false
	hold_time = HOLD_TIME
	locked = true
	_set_status(SENT_TEXT)
	queue_redraw()
	completed.emit()


func _refresh_rows() -> void:
	if _sentence_labels.size() != ROW_COUNT or orders.size() != ROW_COUNT:
		return
	for row in ROW_COUNT:
		_sentence_labels[row].text = row_text(row)
		for slot in OPTION_COUNT:
			var label: Label = _option_labels[row][slot]
			label.text = slot_text(row, slot)
			var off: bool = mark_at(row, slot) == MARK_NONE and row_done(row)
			label.add_theme_color_override("font_color", OPTION_OFF_TEXT_COLOR if off else OPTION_TEXT_COLOR)


func _set_status(text: String) -> void:
	status_text = text
	if _status_label != null:
		_status_label.text = text


func _random_order(rng: RandomNumberGenerator) -> Array:
	var order: Array = []
	for option in OPTION_COUNT:
		order.append(option)
	for i in range(OPTION_COUNT - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	return order


# --- layout and mouse --------------------------------------------------

func option_rect(row: int, slot: int) -> Rect2:
	var width: float = (size.x - ROW_X * 2.0 - OPTION_GAP * float(OPTION_COUNT - 1)) / float(OPTION_COUNT)
	var left: float = ROW_X + (width + OPTION_GAP) * float(slot)
	return Rect2(Vector2(left, ROW_TOP + ROW_STEP * float(row) + OPTION_TOP), Vector2(width, OPTION_HEIGHT))


func send_rect() -> Rect2:
	return Rect2(Vector2((size.x - SEND_SIZE.x) * 0.5, SEND_TOP), SEND_SIZE)


## Puts every option label and the send label on its box (the boxes depend
## on the size of the control, so this runs again when it changes).
func _layout_labels() -> void:
	if _option_labels.size() != ROW_COUNT or _send_label == null:
		return
	for row in ROW_COUNT:
		for slot in OPTION_COUNT:
			var rect: Rect2 = option_rect(row, slot)
			var label: Label = _option_labels[row][slot]
			label.position = rect.position
			label.size = rect.size
	var send: Rect2 = send_rect()
	_send_label.position = send.position
	_send_label.size = send.size


## (row, place) of the ending under `pos`, or Vector2i(-1, -1).
func option_at(pos: Vector2) -> Vector2i:
	for row in ROW_COUNT:
		for slot in OPTION_COUNT:
			if option_rect(row, slot).has_point(pos):
				return Vector2i(row, slot)
	return Vector2i(-1, -1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_labels()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if not button.pressed:
			end_hold()
			return
		if locked:
			return
		var hit: Vector2i = option_at(button.position)
		if hit.x >= 0:
			cursor = hit.x
			option_cursor[hit.x] = hit.y
			choose(hit.x, hit.y)
			accept_event()
		elif send_rect().has_point(button.position):
			begin_hold()
			accept_event()
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		activate()
		accept_event()
	elif event.is_action_released("ui_accept"):
		release()
		accept_event()


# --- drawing -----------------------------------------------------------

func _draw() -> void:
	for row in ROW_COUNT:
		for slot in OPTION_COUNT:
			var rect: Rect2 = option_rect(row, slot)
			var mark: int = mark_at(row, slot) if marks.size() == ROW_COUNT else MARK_NONE
			var fill: Color = OPTION_COLOR
			if mark == MARK_WRONG:
				fill = OPTION_WRONG_COLOR
			elif mark == MARK_RIGHT:
				fill = OPTION_RIGHT_COLOR
			draw_rect(rect, fill)
			var under_cursor: bool = not locked and cursor == row and option_cursor[row] == slot
			draw_rect(rect, CURSOR_COLOR if under_cursor else OPTION_BORDER_COLOR, false, 2.0 if under_cursor else 1.0)
	var send: Rect2 = send_rect()
	var ready_now: bool = is_ready() if marks.size() == ROW_COUNT else false
	draw_rect(send, SEND_DONE_COLOR if locked else (SEND_COLOR if ready_now else SEND_OFF_COLOR))
	if (holding or locked) and ready_now:
		var fill_width: float = send.size.x * clampf(hold_time / HOLD_TIME, 0.0, 1.0)
		draw_rect(Rect2(send.position, Vector2(fill_width, send.size.y)), SEND_DONE_COLOR if locked else SEND_FILL_COLOR)
	var on_send: bool = not locked and cursor == SEND_STOP
	draw_rect(send, CURSOR_COLOR if on_send else OPTION_BORDER_COLOR, false, 2.0 if on_send else 1.0)


func _make_label(label_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
