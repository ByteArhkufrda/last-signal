extends Control
## Last Signal — command_center puzzle 3: the emergency message (cc2, rebuilt in cc6).
##
## The message is sent by a scared, tired technician who has lost his
## memory. He believes sending it is the only way out. At the top stands his
## own scrap of memory (a short note); under it three one-line sentences,
## each with a blank and a few ways to finish it:
##   1  "سفینه‌ی ____ آسیب دیده."          three ship names, one right: the
##                              name written on the transmitter (`ship_name`)
##   2  "موقعیت ما: ____"       four coordinate codes, one right: the code the
##                              navigation display shows (`sector_code`)
##   3  "لطفاً تیم نجات رو روی کانال ____ بفرستید."  three channel numbers,
##                              one right: the antenna's channel (`channel`)
## (cc8) The three facts come from the three objects of the room; the
## player has to read them there. Each one has a fixed default (DEFAULT_NAME,
## DEFAULT_CODE, DEFAULT_CHANNEL) for a room without that object.
## Choosing a wrong one turns it red (it stays red); the right one fills the
## blank. A wrong coordinate also says to go and look at the display. When
## all three sentences are right the send button wakes up: it has to be HELD
## (Enter/Space or the mouse button) until its bar is full, 1.5 seconds. It
## takes three tries: the first two are cut off by noise somewhere between
## 40% and 80% of the bar (the bar empties, the next try starts from zero);
## the third one goes through. There is no penalty. Letting go early only
## empties the bar and does not count as a try. While the button is held the
## status line blinks the AI's warning in glitching colours (it only warns;
## going on is the player's own choice).
##
## Always solvable: every row has exactly one right ending (always the first
## entry of its options; only the order on screen is random), the wrong
## coordinates are never equal to the right one, wrong endings never block
## anything, and the send button works as soon as the three right ones are
## in. Without a display, a transmitter or an antenna (a bare room, the full
## level) the matching default is used. The places of the endings change only
## in reset(): moving the cursor, choosing, a wrong or a right ending, never
## move an ending (cc8).
##
## Shown codes (cc8): the coordinate code is shown through STYLE.ltr() (in
## the sentence and in its ending), so its two halves stay in the order of
## `sector_code`, the same as on the navigation display.
##
## Keyboard: W/S (up/down) pick a sentence or the send button, A/D
## (left/right) move over the endings, Enter/Space chooses the ending under
## the cursor, and held on the send button sends. The popup reports the
## arrows/WASD through direction_pressed and the panel calls
## handle_direction(); Enter/Space arrive here as ui_accept (this control
## holds the focus). Mouse: click an ending; hold the send button.
##
## Look and the popup lines (cc6): style_command_center.gd. The hint line
## is the popup's (`popup_hint`); the one status line is this control's.
##
## Sounds (sfx_command_center.gd): moving the cursor click, a right ending
## blip, a wrong one error, holding beep_s every HOLD_BEEP_TIME, a cut try
## glitch, the AI warning blinking glitch (once per WARN_PERIOD at most),
## letting go early click.

signal changed
signal wrong_picked(row: int, slot: int)
## A try was cut off by noise; the number is the try that was cut (0, 1).
signal attempt_cut(attempt: int)
signal completed

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")
const STYLE: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")

const ROW_COUNT := 3
## The most endings a row can have (the coordinate row has four).
const OPTION_COUNT := 4
const ROW_OPTION_COUNTS := [3, 4, 3]
## The row whose endings are ship names.
const NAME_ROW := 0
## The row whose endings are coordinate codes.
const COORD_ROW := 1
## The row whose endings are channel numbers.
const CHANNEL_ROW := 2
## Index of the send button in the cursor order (rows are 0..2).
const SEND_STOP := 3
## How long the send button must be held for a full bar (seconds).
const HOLD_TIME := 1.5
## While the send button is held, a beep sounds this often (seconds).
const HOLD_BEEP_TIME := 0.3
## Tries needed; the first ATTEMPTS - 1 are cut off at a point between
## CUT_MIN and CUT_MAX of the bar.
const ATTEMPTS := 3
const CUT_MIN := 0.4
const CUT_MAX := 0.8
## The AI warning blinks: in every WARN_PERIOD the first WARN_SHOW_FROM
## seconds show the try number, the rest show the warning (and glitch once).
const WARN_PERIOD := 0.5
const WARN_SHOW_FROM := 0.2
## The warning's colour changes this often (seconds).
const GLITCH_STEP := 0.1
const CUT_FLASH_TIME := 0.5
## step() cuts a long delta into pieces of at most this many seconds.
const MAX_SLICE := 0.1
## What a mark in `marks` can be.
const MARK_NONE := 0
const MARK_WRONG := 1
const MARK_RIGHT := 2
const PERSIAN_DIGITS := "۰۱۲۳۴۵۶۷۸۹"
## The coordinate code used when there is no navigation display.
const DEFAULT_CODE := "۴۷-۱۳"
## The ship name used when there is no transmitter.
const DEFAULT_NAME := "ORION"
## The channel used when there is no antenna.
const DEFAULT_CHANNEL := 5
## The wrong names are the first two of this list that are not the right
## name (so beside ORION they are always ORBIT and ORIEL).
const WRONG_NAME_POOL := ["ORBIT", "ORIEL", "ORION", "OSIRIS"]
## A channel is a number from CHANNEL_MIN to CHANNEL_MAX.
const CHANNEL_MIN := 1
const CHANNEL_MAX := 9
## The technician's note: what he still knows, in his own words (two lines).
const NOTE_TEXT := "فقط یادمه: اسم سفینه رو فرستنده‌ست، مختصات رو نمایشگر ناوبری و کانال رو آنتن."
## What a blank looks like before it is filled.
const BLANK_TEXT := "____"
## Each row: how the sentence starts, what follows the blank, and its
## endings. The FIRST ending is the right one. No row has fixed endings (cc8):
## they are made from the ship name, the display's code and the channel.
const ROWS := [
	{"start": "سفینه‌ی", "tail": " آسیب دیده.", "options": []},
	{"start": "موقعیت ما:", "tail": "", "options": []},
	{"start": "لطفاً تیم نجات رو روی کانال", "tail": " بفرستید.", "options": []},
]
const START_TEXT := "جمله‌ها رو کامل کن"
const WRONG_TEXT := "نه… این اونی نیست که یادمه"
const WRONG_CODE_TEXT := "با نمایشگر ناوبری نمی‌خونه"
const WRONG_NAME_TEXT := "نه… اسم سفینه رو فرستنده‌ست"
const WRONG_CHANNEL_TEXT := "نه… کانال رو آنتنه"
const NOT_READY_TEXT := "اول جمله‌ها رو درست کن"
const READY_HINT := "ارسال رو نگه دار"
const HOLD_TEXT := "نگه دار…"
const CUT_TEXT := "سیگنال قطع شد. دوباره امتحان کن"
const WARN_TEXT := "اگه می‌خوای انسان‌ها در امان بمونن، پیام رو نفرست."
const SENT_TEXT := "رفت. شنیده می‌شه؟"
const SEND_TEXT := "ارسال — نگه دار"
## The one hint line (shown by the popup, not by this control).
const HINT_TEXT := "W / S جمله — A / D گزینه — Enter یا Space انتخاب و نگه‌داشتن — Esc بستن"

# Drawing (pixels inside the popup's content area).
const NOTE_HEIGHT := 34.0
const ROW_TOP := 42.0
const ROW_STEP := 40.0
const ROW_HEIGHT := 36.0
## The sentence sits at the right edge, the endings fill the rest.
const SENTENCE_WIDTH := 168.0
const COLUMN_GAP := 8.0
const OPTION_GAP := 5.0
const SEND_TOP := 166.0
const SEND_SIZE := Vector2(220, 26)
const NOTE_FONT_SIZE := 12
const SENTENCE_FONT_SIZE := 13
const OPTION_FONT_SIZE := 12
const SEND_FONT_SIZE := 14
const NOTE_COLOR := Color(1.0, 0.85, 0.5)
const SENTENCE_COLOR := Color(0.9, 0.96, 1.0)
const OPTION_COLOR := Color(0.1, 0.14, 0.2)
const OPTION_WRONG_COLOR := Color(0.6, 0.12, 0.14)
const OPTION_RIGHT_COLOR := Color(0.12, 0.45, 0.22)
const OPTION_BORDER_COLOR := Color(0.3, 0.4, 0.5, 0.8)
const OPTION_TEXT_COLOR := Color(0.9, 0.96, 1.0)
const OPTION_OFF_TEXT_COLOR := Color(0.55, 0.6, 0.66)
const CURSOR_COLOR := Color(0.95, 0.99, 1.0)
const SEND_OFF_COLOR := Color(0.1, 0.13, 0.17)
const SEND_COLOR := Color(0.12, 0.2, 0.3)
const SEND_FILL_COLOR := Color(0.3, 0.7, 0.85)
const SEND_DONE_COLOR := Color(0.2, 0.75, 0.35)
const CUT_COLOR := Color(1.0, 0.25, 0.25)

## For each row: the order of its endings on screen (a permutation of
## 0..n-1, where 0 is the right ending).
var orders: Array = []
## For each row: the mark of each place on screen (MARK_*).
var marks: Array = []
## The coordinate code of the navigation display (the right ending of the
## coordinate row).
var sector_code: String = DEFAULT_CODE
## The ship's name (the right ending of the first row) and the antenna's
## channel (the right ending of the third row).
var ship_name: String = DEFAULT_NAME
var channel: int = DEFAULT_CHANNEL
## The endings of every row of this puzzle (index 0 = the right one).
var option_lists: Array = []
## Row (0..2) or SEND_STOP under the keyboard cursor.
var cursor: int = 0
## For each row: the place the keyboard cursor is on.
var option_cursor: Array[int] = [0, 0, 0]
## Seconds the send button has been held in this try; `holding` says it is
## held now.
var hold_time: float = 0.0
var holding: bool = false
## How many hold beeps have sounded in the current hold.
var hold_beeps: int = 0
## How many tries were cut off so far (the current try is attempt + 1).
var attempt: int = 0
## Where (0.4 .. 0.8 of the bar) each of the first tries is cut off.
var cuts: Array[float] = []
## Red flash left after a cut (seconds).
var cut_flash: float = 0.0
## Time held in the current hold, and how often the AI warning has glitched.
var warn_clock: float = 0.0
var warn_count: int = 0
## True while the status line shows the AI warning.
var warn_visible: bool = false
## Set when the message is sent: input is ignored until reset().
var locked: bool = false
var status_text: String = ""
var status_color: Color = STYLE.TEXT
## The hint line the popup shows for this puzzle (panel_command_center.gd).
var popup_hint: String = HINT_TEXT

var _seed: int = 0
var _warn_was_on: bool = false
var _sentence_labels: Array[Label] = []
var _option_labels: Array = []
var _send_label: Label = null
var _note_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_note_label = STYLE.make_label("NoteLabel", NOTE_FONT_SIZE, NOTE_COLOR)
	_note_label.text = NOTE_TEXT
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note_label)
	for row in ROW_COUNT:
		var sentence: Label = STYLE.make_label("Sentence%d" % row, SENTENCE_FONT_SIZE, SENTENCE_COLOR)
		sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(sentence)
		_sentence_labels.append(sentence)
		var labels: Array = []
		var count: int = ROW_OPTION_COUNTS[row]
		for slot in count:
			var option: Label = STYLE.make_label("Option%d_%d" % [row, slot], OPTION_FONT_SIZE, OPTION_TEXT_COLOR)
			option.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			add_child(option)
			labels.append(option)
		_option_labels.append(labels)
	_send_label = STYLE.make_label("SendLabel", SEND_FONT_SIZE, SENTENCE_COLOR)
	_send_label.text = SEND_TEXT
	add_child(_send_label)
	_status_label = STYLE.add_status_line(self)
	_layout_labels()
	_refresh_rows()
	_set_status(status_text if status_text != "" else START_TEXT, status_color)


# --- logic (no drawing, no tree needed) -------------------------------

## A new puzzle: every row gets its endings in a random order (the
## coordinate row gets the display's code and three wrong ones), nothing is
## chosen, nothing is held, the tries start again and the two cut points
## are drawn. seed_value 0 = random; the same seed gives the same puzzle.
func reset(seed_value: int = 0) -> void:
	_seed = seed_value
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	orders = []
	marks = []
	option_lists = []
	for row in ROW_COUNT:
		var options: Array = []
		if row == NAME_ROW:
			options.append(ship_name)
			for wrong in wrong_names(ship_name):
				options.append(wrong)
		elif row == COORD_ROW:
			options.append(sector_code)
			for wrong in wrong_codes(sector_code, rng):
				options.append(wrong)
		else:
			options.append(STYLE.fa(channel))
			for wrong in wrong_channels(channel, rng):
				options.append(STYLE.fa(wrong))
		option_lists.append(options)
		orders.append(_random_order(rng, options.size()))
		var row_marks: Array = []
		for slot in options.size():
			row_marks.append(MARK_NONE)
		marks.append(row_marks)
	cuts.clear()
	for i in ATTEMPTS - 1:
		cuts.append(rng.randf_range(CUT_MIN, CUT_MAX))
	option_cursor = [0, 0, 0]
	cursor = 0
	hold_time = 0.0
	holding = false
	hold_beeps = 0
	attempt = 0
	cut_flash = 0.0
	warn_clock = 0.0
	warn_count = 0
	warn_visible = false
	_warn_was_on = false
	locked = false
	_refresh_rows()
	_set_status(START_TEXT, STYLE.TEXT)
	queue_redraw()


## Sets the display's code (an empty text means no display: DEFAULT_CODE).
## A new code gives a fresh puzzle (the coordinate row has to change).
func set_sector_code(code: String) -> void:
	set_facts(ship_name, code, channel)


## Sets the ship's name (an empty text means no transmitter: DEFAULT_NAME).
func set_ship_name(text: String) -> void:
	set_facts(text, sector_code, channel)


## Sets the antenna's channel (a number outside CHANNEL_MIN..CHANNEL_MAX,
## like 0, means no antenna: DEFAULT_CHANNEL).
func set_channel(number: int) -> void:
	set_facts(ship_name, sector_code, number)


## Sets the three facts the message is made from, the way the message console
## reads them from the room: the ship's name, the display's code and the
## antenna's channel. An empty name, an empty code or a channel outside
## CHANNEL_MIN..CHANNEL_MAX means the object is missing: its default is used.
## When any of them changes the puzzle is made again once (a fresh puzzle,
## because a row has to change); when nothing changes nothing moves.
func set_facts(name_text: String, code: String, number: int) -> void:
	var wanted_name: String = name_text if name_text != "" else DEFAULT_NAME
	var wanted_code: String = code if code != "" else DEFAULT_CODE
	var wanted_channel: int = number if number >= CHANNEL_MIN and number <= CHANNEL_MAX else DEFAULT_CHANNEL
	if wanted_name == ship_name and wanted_code == sector_code and wanted_channel == channel:
		return
	ship_name = wanted_name
	sector_code = wanted_code
	channel = wanted_channel
	if orders.size() == ROW_COUNT:
		reset(_seed)


## True when every row has all its endings once (the right one among them),
## the coordinate row holds the display's code, nothing is marked yet and
## the cut points are legal: the message can always be finished.
func is_valid_layout() -> bool:
	if orders.size() != ROW_COUNT or marks.size() != ROW_COUNT or option_lists.size() != ROW_COUNT:
		return false
	for row in ROW_COUNT:
		var order: Array = orders[row]
		var count: int = ROW_OPTION_COUNTS[row]
		if order.size() != count or (option_lists[row] as Array).size() != count:
			return false
		for option in count:
			if not order.has(option):
				return false
	if str((option_lists[NAME_ROW] as Array)[0]) != ship_name:
		return false
	if str((option_lists[COORD_ROW] as Array)[0]) != sector_code:
		return false
	if str((option_lists[CHANNEL_ROW] as Array)[0]) != STYLE.fa(channel):
		return false
	var wrong_names_ok: Array = (option_lists[NAME_ROW] as Array).duplicate()
	var wrong_channels_ok: Array = (option_lists[CHANNEL_ROW] as Array).duplicate()
	for pair in [wrong_names_ok, wrong_channels_ok]:
		for i in (pair as Array).size():
			for j in range(i + 1, (pair as Array).size()):
				if pair[i] == pair[j]:
					return false
	if cuts.size() != ATTEMPTS - 1:
		return false
	for cut_at in cuts:
		if cut_at < CUT_MIN or cut_at > CUT_MAX:
			return false
	return rows_done() == 0


## The two wrong ship names beside `name_text`: the first two of
## WRONG_NAME_POOL that are not the right one (always two, never the right
## name, never the same twice).
func wrong_names(name_text: String) -> Array[String]:
	var picked: Array[String] = []
	for candidate in WRONG_NAME_POOL:
		if picked.size() < 2 and str(candidate) != name_text:
			picked.append(str(candidate))
	return picked


## Two different wrong channels beside `right` (numbers from CHANNEL_MIN to
## CHANNEL_MAX, never `right`).
func wrong_channels(right: int, rng: RandomNumberGenerator) -> Array[int]:
	var pool: Array[int] = []
	for number in range(CHANNEL_MIN, CHANNEL_MAX + 1):
		if number != right:
			pool.append(number)
	for i in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var picked: Array[int] = []
	for number in pool:
		if picked.size() < 2:
			picked.append(number)
	return picked


## Three wrong coordinate codes for `code`: one with two digits swapped (when
## it has two different ones) and the others with one digit changed. None
## is ever equal to `code` or to another. Codes that would start a number
## with a zero are avoided when possible.
func wrong_codes(code: String, rng: RandomNumberGenerator) -> Array[String]:
	var spots: Array[int] = []
	for i in code.length():
		if PERSIAN_DIGITS.contains(code[i]):
			spots.append(i)
	var swaps: Array[String] = []
	var changes: Array[String] = []
	for a in spots.size():
		for b in range(a + 1, spots.size()):
			var swapped: String = _swap_chars(code, spots[a], spots[b])
			if swapped != code and not swaps.has(swapped):
				swaps.append(swapped)
		for digit in PERSIAN_DIGITS:
			var edited: String = code.substr(0, spots[a]) + digit + code.substr(spots[a] + 1)
			if edited != code and not changes.has(edited):
				changes.append(edited)
	_shuffle_texts(swaps, rng)
	_shuffle_texts(changes, rng)
	var picked: Array[String] = []
	for pass_number in 2:
		var plain_only: bool = pass_number == 0
		if picked.is_empty():
			for candidate in swaps:
				if picked.size() < 1 and (not plain_only or _plain(candidate)):
					picked.append(candidate)
		for candidate in changes:
			if picked.size() < 3 and not picked.has(candidate) and (not plain_only or _plain(candidate)):
				picked.append(candidate)
		if picked.size() >= 3:
			break
	return picked


## The text of ending number `option` (0 = the right one) of row `row`.
func option_text(row: int, option: int) -> String:
	return str((option_lists[row] as Array)[option])


## The text on screen at place `slot` of row `row`.
func slot_text(row: int, slot: int) -> String:
	return option_text(row, int((orders[row] as Array)[slot]))


## What a label shows for ending `option` of row `row`: the coordinate code
## goes through STYLE.ltr() so its halves keep their order (cc8); the other
## endings are shown as they are.
func shown_option_text(row: int, option: int) -> String:
	var text: String = option_text(row, option)
	return STYLE.ltr(text) if row == COORD_ROW else text


## What the label at place `slot` of row `row` shows.
func shown_slot_text(row: int, slot: int) -> String:
	return shown_option_text(row, int((orders[row] as Array)[slot]))


## Place of the right ending of `row` on screen.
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
	var middle: String = option_text(row, 0) if row_done(row) else BLANK_TEXT
	return "%s %s%s" % [str(ROWS[row]["start"]), middle, str(ROWS[row]["tail"])]


## The sentence of `row` as its label shows it (the coordinate code through
## STYLE.ltr()).
func shown_row_text(row: int) -> String:
	var middle: String = shown_option_text(row, 0) if row_done(row) else BLANK_TEXT
	return "%s %s%s" % [str(ROWS[row]["start"]), middle, str(ROWS[row]["tail"])]


## All three sentences as one message, one per line.
func message_text() -> String:
	var text := ""
	for row in ROW_COUNT:
		text += "%s %s%s" % [str(ROWS[row]["start"]), option_text(row, 0), str(ROWS[row]["tail"])]
		text += "\n" if row < ROW_COUNT - 1 else ""
	return text


## "تلاش ۱ از ۳": the try the player is on.
func attempt_text() -> String:
	return "تلاش %s از %s" % [STYLE.fa(attempt + 1), STYLE.fa(ATTEMPTS)]


## Chooses place `slot` of row `row`. True when it is the right ending;
## false for a wrong one (it turns red and stays red) and for everything
## that is ignored (locked, a finished row, a place already chosen).
func choose(row: int, slot: int) -> bool:
	if locked or row < 0 or row >= ROW_COUNT or slot < 0 or slot >= ROW_OPTION_COUNTS[row]:
		return false
	if row_done(row) or mark_at(row, slot) != MARK_NONE:
		return false
	var right: bool = int((orders[row] as Array)[slot]) == 0
	var row_marks: Array = marks[row]
	row_marks[slot] = MARK_RIGHT if right else MARK_WRONG
	option_cursor[row] = slot
	if holding:
		_stop_hold()
	_refresh_rows()
	changed.emit()
	if right:
		SFX.play(self, SFX.SOUND_BLIP)
		_set_status(ready_text() if is_ready() else START_TEXT, STYLE.TEXT)
	else:
		SFX.play(self, SFX.SOUND_ERROR)
		_set_status(wrong_text_for(row), STYLE.TEXT)
		wrong_picked.emit(row, slot)
	queue_redraw()
	return right


## What a wrong ending of `row` says: every fact points at the object it
## comes from.
func wrong_text_for(row: int) -> String:
	if row == NAME_ROW:
		return WRONG_NAME_TEXT
	if row == COORD_ROW:
		return WRONG_CODE_TEXT
	return WRONG_CHANNEL_TEXT


## The status line while the send button is ready: the try and what to do.
func ready_text() -> String:
	return "%s — %s" % [attempt_text(), READY_HINT]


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
		option_cursor[cursor] = mini(ROW_OPTION_COUNTS[cursor] - 1, option_cursor[cursor] + 1)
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


## Starts holding the send button (a new try from zero). False (with a word
## about it) while a sentence is still wrong or blank, or when the puzzle is
## locked.
func begin_hold() -> bool:
	if locked:
		return false
	cursor = SEND_STOP
	if not is_ready():
		_set_status(NOT_READY_TEXT, STYLE.TEXT)
		queue_redraw()
		return false
	holding = true
	hold_time = 0.0
	hold_beeps = 0
	warn_clock = 0.0
	warn_visible = false
	_warn_was_on = false
	_set_status("%s — %s" % [attempt_text(), HOLD_TEXT], STYLE.TEXT)
	queue_redraw()
	return true


## Lets go of the send button: the bar empties. The try is not counted.
func end_hold() -> void:
	if not holding:
		return
	_stop_hold()
	SFX.play(self, SFX.SOUND_CLICK)
	_set_status(ready_text(), STYLE.TEXT)
	queue_redraw()


## Advances the hold and the red flash (called from _process; tests call it
## directly).
func step(delta: float) -> void:
	if cut_flash > 0.0:
		cut_flash = maxf(0.0, cut_flash - delta)
		queue_redraw()
	var left: float = delta
	while left > 0.0 and holding and not locked:
		var slice: float = minf(left, MAX_SLICE)
		left -= slice
		_advance_hold(slice)
	if holding:
		queue_redraw()


func _process(delta: float) -> void:
	step(delta)


func _advance_hold(slice: float) -> void:
	hold_time += slice
	warn_clock += slice
	if attempt < ATTEMPTS - 1 and hold_time / HOLD_TIME >= cuts[attempt]:
		_cut()
		return
	if hold_time >= HOLD_TIME:
		_finish_send()
		return
	while hold_beeps < int(hold_time / HOLD_BEEP_TIME):
		hold_beeps += 1
		SFX.play(self, SFX.SOUND_BEEP)
	_update_warning()


## The AI warning blinks in the status line: first the try number, then the
## warning in a glitching colour (one glitch sound each time it comes back).
func _update_warning() -> void:
	var on: bool = fmod(warn_clock, WARN_PERIOD) >= WARN_SHOW_FROM
	if on and not _warn_was_on:
		warn_count += 1
		SFX.play(self, SFX.SOUND_GLITCH)
	_warn_was_on = on
	warn_visible = on
	if on:
		var colors: Array = [STYLE.RED, STYLE.AMBER, Color.WHITE]
		_set_status(WARN_TEXT, colors[int(warn_clock / GLITCH_STEP) % 3])
	else:
		_set_status("%s — %s" % [attempt_text(), HOLD_TEXT], STYLE.TEXT)


## Noise cuts the try off: the bar empties and the next try starts from zero.
func _cut() -> void:
	var cut_number: int = attempt
	attempt += 1
	_stop_hold()
	cut_flash = CUT_FLASH_TIME
	SFX.play(self, SFX.SOUND_GLITCH)
	_set_status(CUT_TEXT, STYLE.RED)
	attempt_cut.emit(cut_number)
	queue_redraw()


## The bar is full on the last try: the message goes out.
func _finish_send() -> void:
	holding = false
	hold_time = HOLD_TIME
	warn_visible = false
	locked = true
	_set_status(SENT_TEXT, STYLE.GREEN)
	queue_redraw()
	completed.emit()


func _stop_hold() -> void:
	holding = false
	hold_time = 0.0
	hold_beeps = 0
	warn_clock = 0.0
	warn_visible = false
	_warn_was_on = false


func _refresh_rows() -> void:
	if _sentence_labels.size() != ROW_COUNT or orders.size() != ROW_COUNT:
		return
	for row in ROW_COUNT:
		_sentence_labels[row].text = shown_row_text(row)
		for slot in ROW_OPTION_COUNTS[row]:
			var label: Label = _option_labels[row][slot]
			label.text = shown_slot_text(row, slot)
			var off: bool = mark_at(row, slot) == MARK_NONE and row_done(row)
			label.add_theme_color_override("font_color", OPTION_OFF_TEXT_COLOR if off else OPTION_TEXT_COLOR)


func _set_status(text: String, color: Color) -> void:
	status_text = text
	status_color = color
	if _status_label != null:
		_status_label.text = text
		_status_label.add_theme_color_override("font_color", color)


func _random_order(rng: RandomNumberGenerator, count: int) -> Array:
	var order: Array = []
	for option in count:
		order.append(option)
	for i in range(count - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	return order


func _shuffle_texts(items: Array[String], rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = items[i]
		items[i] = items[j]
		items[j] = tmp


func _swap_chars(text: String, a: int, b: int) -> String:
	var chars: Array = []
	for i in text.length():
		chars.append(text[i])
	var tmp: String = chars[a]
	chars[a] = chars[b]
	chars[b] = tmp
	return "".join(chars)


## True when no number of the code starts with a zero.
func _plain(code: String) -> bool:
	return not code.begins_with("۰") and not code.contains("-۰")


# --- layout and mouse --------------------------------------------------

func option_rect(row: int, slot: int) -> Rect2:
	var count: int = ROW_OPTION_COUNTS[row]
	var column: float = size.x - STYLE.MARGIN * 2.0 - SENTENCE_WIDTH - COLUMN_GAP
	var width: float = (column - OPTION_GAP * float(count - 1)) / float(count)
	var left: float = STYLE.MARGIN + (width + OPTION_GAP) * float(slot)
	return Rect2(Vector2(left, ROW_TOP + ROW_STEP * float(row)), Vector2(width, ROW_HEIGHT))


func sentence_rect(row: int) -> Rect2:
	return Rect2(Vector2(size.x - STYLE.MARGIN - SENTENCE_WIDTH, ROW_TOP + ROW_STEP * float(row)), Vector2(SENTENCE_WIDTH, ROW_HEIGHT))


func send_rect() -> Rect2:
	return Rect2(Vector2((size.x - SEND_SIZE.x) * 0.5, SEND_TOP), SEND_SIZE)


func note_rect() -> Rect2:
	return Rect2(Vector2(STYLE.MARGIN, 0.0), Vector2(size.x - STYLE.MARGIN * 2.0, NOTE_HEIGHT))


## Puts every label on its box (the boxes depend on the size of the control,
## so this runs again when it changes).
func _layout_labels() -> void:
	if _option_labels.size() != ROW_COUNT or _send_label == null:
		return
	var note: Rect2 = note_rect()
	_note_label.position = note.position
	_note_label.size = note.size
	for row in ROW_COUNT:
		var sentence: Rect2 = sentence_rect(row)
		_sentence_labels[row].position = sentence.position
		_sentence_labels[row].size = sentence.size
		for slot in ROW_OPTION_COUNTS[row]:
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
		for slot in ROW_OPTION_COUNTS[row]:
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
		for slot in ROW_OPTION_COUNTS[row]:
			var rect: Rect2 = option_rect(row, slot)
			var mark: int = mark_at(row, slot) if marks.size() == ROW_COUNT else MARK_NONE
			var fill: Color = OPTION_COLOR
			if mark == MARK_WRONG:
				fill = OPTION_WRONG_COLOR
			elif mark == MARK_RIGHT:
				fill = OPTION_RIGHT_COLOR
			var under_cursor: bool = not locked and cursor == row and option_cursor[row] == slot
			STYLE.rounded_frame(self, rect, fill, CURSOR_COLOR if under_cursor else OPTION_BORDER_COLOR, 4, 2 if under_cursor else 1)
	var send: Rect2 = send_rect()
	var ready_now: bool = is_ready() if marks.size() == ROW_COUNT else false
	var send_fill: Color = SEND_DONE_COLOR if locked else (SEND_COLOR if ready_now else SEND_OFF_COLOR)
	var on_send: bool = not locked and cursor == SEND_STOP
	STYLE.rounded_frame(self, send, send_fill, CURSOR_COLOR if on_send else OPTION_BORDER_COLOR, 5, 2 if on_send else 1)
	if (holding or locked) and ready_now:
		var fill_width: float = send.size.x * clampf(hold_time / HOLD_TIME, 0.0, 1.0)
		if fill_width > 2.0:
			var bar := Rect2(send.position + Vector2(1, 1), Vector2(fill_width - 2.0, send.size.y - 2.0))
			STYLE.rounded_frame(self, bar, SEND_DONE_COLOR if locked else SEND_FILL_COLOR, SEND_DONE_COLOR if locked else SEND_FILL_COLOR, 4, 0)
	if cut_flash > 0.0:
		# Noise: a few red bars across the button while the cut fades.
		var fade: float = cut_flash / CUT_FLASH_TIME
		for i in 7:
			var x: float = send.position.x + send.size.x * float((i * 37) % 100) / 100.0
			draw_rect(Rect2(Vector2(x, send.position.y), Vector2(3.0, send.size.y)), Color(CUT_COLOR.r, CUT_COLOR.g, CUT_COLOR.b, 0.8 * fade))
