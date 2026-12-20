extends Control
## Last Signal — room-local copy of scripts/ui/destiny_board.gd
## for communications. Same contract, same rendering and same API as the
## canonical file for the objectives (page 1), plus (patch 11) two more
## pages that only this room has: the controls and the room's status. No
## class_name anywhere — room code reaches this file only through
## a preload const (see mission_communications.gd).
## Last Signal — Destiny Board (generic, reusable).
##
## The board itself contains NO room-specific logic and NO room
## strings. It renders whatever a room's mission passes in through
## the data contract:
##
##   get_objectives() -> Array of {"id": String, "title": String,
##                                  "hint": String, "done": bool}
##
## The room's mission owns the board node and supplies the title +
## the objectives on open/refresh; the board only draws the list,
## ticks done items, and rebuilds on open/refresh. Any room adopts
## it with three steps (see scripts/ui/destiny_board_template.gd):
## 1. copy this script into the room's folder,
## 2. implement get_objectives() on the room's mission/data,
## 3. hook show-on-entry + the B reopen key in the mission.
##
## Style follows scripts/ui/medbay_puzzle_ui.gd (same palette, same
## 560x330 panel, same Esc handling): dim full-screen background,
## centered panel, one row per objective with a "✓" in GREEN when
## done and a "○" in DIM when not, the title at 15 px and the hint
## at 12 px in DIM on a second line, footer hint, and a "بستن"
## button (Esc closes too). The mission freezes the player while the
## board is open, exactly like a puzzle panel.
##
## Pages (patch 11; a fourth one in patch 12): A / D or the left / right arrows
## turn the pages (they wrap round), a header line under the title says "page
## N of 4" and the
## page's name, and the board always opens on the first page:
##   PAGE_OBJECTIVES  the objectives above (drawn as before),
##   PAGE_CONTROLS    the keys of the game and of the three tasks, and what
##                    the dots of the minimap mean,
##   PAGE_STATUS      the state of the three tasks, the crew logs read, the
##                    core, and the next destination.
##   PAGE_DIFFICULTY  (patch 12) the difficulty: W / S or the up / down arrows
##                    pick easy, normal or hard (the board emits
##                    difficulty_chosen; the mission stores it).
## The two new pages are rows of RTL labels (a pool of ROW_POOL labels that
## is reused); a row with a "dot" also gets a coloured dot at its right end.
## The status page is a dumb view too: the mission hands it a Dictionary
## through set_status() (keys: panel, coolant, console = a state of
## state_communications.gd; logs_read, logs_total; core_armed, core_off).

signal closed
## The player picked a difficulty level (0 easy, 1 normal, 2 hard) on its page.
signal difficulty_chosen(level: int)

const BG := Color(0.02, 0.03, 0.06, 0.92)
const PANEL_BG := Color(0.05, 0.08, 0.15)
const BORDER := Color(0.24, 0.78, 0.88)
const GREEN := Color(0.22, 0.85, 0.54)
const DIM := Color(0.55, 0.62, 0.72)
const TEXT := Color(0.9, 0.95, 1.0)
const NEXT_COLOR := Color(1.0, 0.85, 0.3)
## The minimap's dot colours (scripts/ui/minimap.gd COLOR_TOWER_OFF,
## COLOR_TOWER_POWERED and COLOR_TOWER_ONLINE): a test keeps them the same.
const DOT_LOCKED := Color(0.5, 0.5, 0.55)
const DOT_READY := Color(1.0, 0.75, 0.2)
const DOT_DONE := Color(0.2, 1.0, 0.4)
const DOT_OUTLINE := Color(0, 0, 0, 0.8)

const STATE: GDScript = preload("res://scripts/levels/rooms/communications/state_communications.gd")
const DIFFICULTY: GDScript = preload("res://scripts/levels/rooms/communications/difficulty_communications.gd")

const PANEL_SIZE := Vector2(560, 330)
const FOOTER := "A / D: عوض کردن صفحه — B: باز کردن دوباره — Esc: بستن"
## The objectives page: this room has 3 two-line rows. The first row is at
## +80 (the header line of the pages is above it), step 32 (title 15 px,
## hint 12 px at +14), footer at -12.
const ROW_STEP := 32.0
const ROW_TOP := 80.0

const PAGE_OBJECTIVES := 0
const PAGE_CONTROLS := 1
const PAGE_STATUS := 2
const PAGE_DIFFICULTY := 3
const PAGE_COUNT := 4
const PAGE_TITLES := ["هدف‌های فعلی", "کنترل‌ها", "وضعیت اتاق", "سختی"]
const HEADER_TEXT := "صفحه %s از %s — %s"
## Layout of the two new pages (pixels from the panel's top-left corner): the
## header line, then the rows from BODY_TOP down; a row with "gap" starts
## ROW_GAP lower. The close button starts at y = 286, below the last row.
const SIDE_MARGIN := 20.0
const HEADER_TOP := 36.0
const HEADER_HEIGHT := 20.0
const HEADER_FONT_SIZE := 13
const BODY_TOP := 64.0
const ROW_HEIGHT := 19.0
const ROW_GAP := 8.0
const ROW_FONT_SIZE := 13
const ROW_POOL := 10
const DOT_RADIUS := 5.0
const DOT_SPACE := 22.0

var _title := ""
var _objectives: Array = []
var _close_button: Button
## The page on show (PAGE_OBJECTIVES .. PAGE_STATUS).
var page: int = PAGE_OBJECTIVES
var _status: Dictionary = {}
## The difficulty level shown as picked on its page (the mission sets it
## before the board opens; see set_difficulty()).
var difficulty: int = 1
var _header_label: Label = null
var _row_labels: Array[Label] = []
## The rows of the page on show and the dots to draw for them.
var _page_rows: Array = []
var _dots: Array = []


func _ready() -> void:
	_close_button = Button.new()
	_close_button.text = "بستن (Esc)"
	_close_button.pressed.connect(close)
	add_child(_close_button)
	_build_page_widgets()


## A label with an explicit right-to-left text direction (clipped to its
## rect: a long line can never spill out of the panel).
func _make_label(label_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _build_page_widgets() -> void:
	_header_label = _make_label("PageHeader", HEADER_FONT_SIZE, DIM)
	add_child(_header_label)
	for i in ROW_POOL:
		var row_label: Label = _make_label("Row%d" % i, ROW_FONT_SIZE, TEXT)
		row_label.visible = false
		add_child(row_label)
		_row_labels.append(row_label)


func panel_rect() -> Rect2:
	var v := get_viewport_rect().size
	var x := maxf(0.0, (v.x - PANEL_SIZE.x) / 2.0)
	var y := maxf(0.0, (v.y - PANEL_SIZE.y) / 2.0)
	return Rect2(x, y, PANEL_SIZE.x, PANEL_SIZE.y)


func open(board_title: String, objectives: Array) -> void:
	_title = board_title
	_objectives = objectives.duplicate()
	page = PAGE_OBJECTIVES
	visible = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_place_close_button()
	_apply_page()
	queue_redraw()


## Rebuild the rows from fresh state. Only redraws while visible —
## the mission calls this on every state change, open or not.
func refresh(objectives: Array) -> void:
	_objectives = objectives.duplicate()
	if visible:
		queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func board_title() -> String:
	return _title


func objectives() -> Array:
	return _objectives.duplicate()


## The status page's data (see the header). The mission calls this before
## open() and on every state change; the page is rebuilt when it is visible.
func set_status(status: Dictionary) -> void:
	_status = status.duplicate()
	if visible:
		_apply_page()


func room_status() -> Dictionary:
	return _status.duplicate()


## Shows `level` as the picked difficulty without telling anyone (the mission
## hands the stored level in before the board opens).
func set_difficulty(level: int) -> void:
	difficulty = clampi(level, 0, DIFFICULTY.COUNT - 1)
	if visible:
		_apply_page()


## The player picks `level`: it is shown, and difficulty_chosen is emitted
## when it differs from the one picked before.
func choose_difficulty(level: int) -> void:
	var picked: int = clampi(level, 0, DIFFICULTY.COUNT - 1)
	var changed: bool = picked != difficulty
	difficulty = picked
	if visible:
		_apply_page()
	if changed:
		difficulty_chosen.emit(picked)


## One level up (-1) or down (+1) the list; it stops at the ends.
func move_difficulty(step: int) -> void:
	choose_difficulty(difficulty + step)


## Shows page `index`; it wraps round (-1 is the last page, PAGE_COUNT the first).
func show_page(index: int) -> void:
	page = posmod(index, PAGE_COUNT)
	_apply_page()


func next_page() -> void:
	show_page(page + 1)


func prev_page() -> void:
	show_page(page - 1)


## A number in Persian digits (the same helper as the room's popups have).
static func fa_digits(n: int) -> String:
	var out := ""
	for ch in str(n):
		out += ch if ch == "-" else String.chr(0x06F0 + int(ch))
	return out


## The word for a task state: locked, ready or done.
static func state_word(state: int) -> String:
	if state == STATE.STATE_SOLVED:
		return "تمام"
	if state == STATE.STATE_READY:
		return "آماده"
	return "قفل"


## The minimap's dot colour for a task state.
static func state_dot(state: int) -> Color:
	if state == STATE.STATE_SOLVED:
		return DOT_DONE
	if state == STATE.STATE_READY:
		return DOT_READY
	return DOT_LOCKED


## The core's line: still on, the way to it open, or shut down.
static func core_text(status: Dictionary) -> String:
	if bool(status.get("core_off", false)):
		return "خاموش"
	if bool(status.get("core_armed", false)):
		return "راه باز است"
	return "روشن"


## The next place to go, from the task states in the order of the room (the
## gate panel, the coolant panel, the core console), then the core.
static func next_destination(status: Dictionary) -> String:
	var panel: int = int(status.get("panel", STATE.STATE_LOCKED))
	var coolant: int = int(status.get("coolant", STATE.STATE_LOCKED))
	var console: int = int(status.get("console", STATE.STATE_LOCKED))
	if panel != STATE.STATE_SOLVED:
		if panel == STATE.STATE_READY:
			return "پنل حلقه‌ی دروازه: آماده است"
		return "پنل حلقه‌ی دروازه: اول کارت دسترسی را بردار"
	if coolant != STATE.STATE_SOLVED:
		if coolant == STATE.STATE_READY:
			return "پنل خنک‌کننده: آماده است"
		return "پنل خنک‌کننده: اول تراشه را پیدا کن (رادار Q)"
	if console != STATE.STATE_SOLVED:
		if console == STATE.STATE_READY:
			return "کنسول هسته: آماده است"
		return "کنسول هسته: اول دو پنل دیگر را حل کن"
	if not bool(status.get("core_off", false)):
		return "هسته: راه باز است، به آن نزدیک شو"
	return "مرکز فرماندهی"


## The rows of the controls page: {"text", optional "gap", "dot", "color"}.
static func controls_rows() -> Array:
	return [
		{"text": "W A S D: حرکت — E: استفاده یا برداشتن"},
		{"text": "Q: رادار — B: تخته — Esc: بستن"},
		{"text": "حلقه‌ها: A / D چرخاندن — W / S انتخاب حلقه — موس: کلیک و کشیدن", "gap": true},
		{"text": "لوله‌ها: WASD انتخاب — Space یا کلیک: چرخاندن"},
		{"text": "ضرب‌آهنگ: Space یا کلیک: ضربه"},
		{"text": "نقطه‌های مینی‌مپ:", "gap": true, "color": DIM},
		{"text": "خاکستری: تسک قفل است", "dot": DOT_LOCKED},
		{"text": "کهربایی: تسک آماده است", "dot": DOT_READY},
		{"text": "سبز: تسک انجام شد", "dot": DOT_DONE},
		{"text": "خاکستری: لاگ خوانده‌نشده (بعد از خواندن محو می‌شود)", "dot": DOT_LOCKED},
	]


## The rows of the status page for `status` (an empty one reads as "nothing
## done yet": everything locked, no log read).
static func status_rows(status: Dictionary) -> Array:
	var panel: int = int(status.get("panel", STATE.STATE_LOCKED))
	var coolant: int = int(status.get("coolant", STATE.STATE_LOCKED))
	var console: int = int(status.get("console", STATE.STATE_LOCKED))
	var read: int = int(status.get("logs_read", 0))
	var total: int = int(status.get("logs_total", 0))
	return [
		{"text": "پنل حلقه‌ی دروازه: %s" % state_word(panel), "dot": state_dot(panel)},
		{"text": "پنل خنک‌کننده: %s" % state_word(coolant), "dot": state_dot(coolant)},
		{"text": "کنسول هسته: %s" % state_word(console), "dot": state_dot(console)},
		{"text": "لاگ‌های خوانده‌شده: %s از %s" % [fa_digits(read), fa_digits(total)], "gap": true},
		{"text": "هسته: %s" % core_text(status)},
		{"text": "مقصد بعدی — %s" % next_destination(status), "gap": true, "color": NEXT_COLOR},
	]


## The rows of the difficulty page: the three levels (a green dot and bright
## text on the picked one), what the picked one is, and when it takes effect.
static func difficulty_rows(selected: int) -> Array:
	var texts: Array = [
		"آسان — AI کندتر، دما کندتر، پنجره‌ی ضرب‌آهنگ بازتر",
		"عادی — همان حالت پیش‌فرض بازی",
		"سخت — AI تندتر، دما سریع‌تر، پنجره‌ی ضرب‌آهنگ تنگ‌تر",
	]
	var rows: Array = [{"text": "W / S یا فلش بالا و پایین: انتخاب سختی", "color": DIM}]
	for i in texts.size():
		var picked: bool = i == selected
		rows.append({
			"text": str(texts[i]),
			"gap": i == 0,
			"dot": DOT_DONE if picked else DOT_LOCKED,
			"color": TEXT if picked else DIM,
		})
	rows.append({"text": "سختی فعلی: %s" % DIFFICULTY.level_name(selected), "gap": true, "color": NEXT_COLOR})
	rows.append({"text": "زمان و دما از دفعه‌ی بعدی که تسک را باز می‌کنی عوض می‌شود", "color": DIM})
	rows.append({"text": "به‌هم‌ریختگی اولیه فقط برای تسکی که تازه شروع می‌شود", "color": DIM})
	return rows


## The rows of page `index` (none for the objectives page: it is drawn).
static func page_rows(index: int, status: Dictionary, selected: int) -> Array:
	match index:
		PAGE_CONTROLS:
			return controls_rows()
		PAGE_STATUS:
			return status_rows(status)
		PAGE_DIFFICULTY:
			return difficulty_rows(selected)
	return []


## The top of each row (pixels from the panel's top): ROW_HEIGHT apart, and
## ROW_GAP more before a row that has "gap".
static func layout_tops(rows: Array) -> Array:
	var tops: Array = []
	var y: float = BODY_TOP
	for i in rows.size():
		if i > 0 and bool((rows[i] as Dictionary).get("gap", false)):
			y += ROW_GAP
		tops.append(y)
		y += ROW_HEIGHT
	return tops


## Puts the header line and the rows of the page on show in place.
func _apply_page() -> void:
	if _header_label == null:
		return
	var pr := panel_rect()
	_header_label.text = HEADER_TEXT % [fa_digits(page + 1), fa_digits(PAGE_COUNT), PAGE_TITLES[page]]
	_header_label.position = pr.position + Vector2(SIDE_MARGIN, HEADER_TOP)
	_header_label.size = Vector2(pr.size.x - SIDE_MARGIN * 2.0, HEADER_HEIGHT)
	_page_rows = page_rows(page, _status, difficulty)
	var tops: Array = layout_tops(_page_rows)
	_dots.clear()
	for i in ROW_POOL:
		var row_label: Label = _row_labels[i]
		if i >= _page_rows.size():
			row_label.visible = false
			continue
		var row: Dictionary = _page_rows[i]
		var dot: Variant = row.get("dot")
		var color: Variant = row.get("color")
		var text_color: Color = TEXT
		if color is Color:
			text_color = color
		var indent: float = 0.0
		if dot is Color:
			indent = DOT_SPACE
		var top: float = float(tops[i])
		row_label.text = str(row.get("text", ""))
		row_label.add_theme_color_override("font_color", text_color)
		row_label.position = pr.position + Vector2(SIDE_MARGIN, top)
		row_label.size = Vector2(pr.size.x - SIDE_MARGIN * 2.0 - indent, ROW_HEIGHT)
		row_label.visible = true
		if dot is Color:
			var center: Vector2 = pr.position + Vector2(pr.size.x - SIDE_MARGIN - DOT_RADIUS, top + ROW_HEIGHT * 0.5)
			_dots.append({"center": center, "color": dot})
	queue_redraw()


func _place_close_button() -> void:
	if _close_button == null:
		return
	var pr := panel_rect()
	_close_button.position = pr.position + Vector2(pr.size.x - 120.0, pr.size.y - 44.0)
	_close_button.size = Vector2(100.0, 28.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		_place_close_button()
		queue_redraw()
	if what == NOTIFICATION_RESIZED and visible:
		_place_close_button()
		_apply_page()
		queue_redraw()


func _font() -> Font:
	return get_theme_default_font()


func _draw() -> void:
	if not visible:
		return
	var f := _font()
	var pr := panel_rect()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(pr, PANEL_BG)
	draw_rect(pr, BORDER, false, 2.0)
	draw_string(f, pr.position + Vector2(20, 30), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
	if page == PAGE_OBJECTIVES:
		var y := ROW_TOP
		for row in _objectives:
			var r := row as Dictionary
			var done := bool(r.get("done", false))
			var title := str(r.get("title", ""))
			var hint := str(r.get("hint", ""))
			var mark := "✓" if done else "○"
			var color := GREEN if done else DIM
			draw_string(f, pr.position + Vector2(20, y), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
			draw_string(f, pr.position + Vector2(52, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT if done else DIM)
			if hint != "":
				draw_string(f, pr.position + Vector2(52, y + 14), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
			y += ROW_STEP
	else:
		for dot in _dots:
			var d := dot as Dictionary
			draw_circle(d["center"], DOT_RADIUS, d["color"])
			draw_arc(d["center"], DOT_RADIUS, 0.0, TAU, 16, DOT_OUTLINE, 1.0)
	draw_string(f, pr.position + Vector2(20, pr.size.y - 12), FOOTER, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		# Same as the puzzle panels (medbay_puzzle_ui.gd): read the
		# physical keycode — test helpers and real keyboards set
		# physical_keycode, and keycode alone is KEY_NONE there.
		var code: Key = k.physical_keycode
		if code == KEY_NONE:
			code = k.keycode
		match code:
			KEY_ESCAPE:
				close()
			KEY_A, KEY_LEFT:
				prev_page()
				get_viewport().set_input_as_handled()
			KEY_D, KEY_RIGHT:
				next_page()
				get_viewport().set_input_as_handled()
			KEY_W, KEY_UP:
				if page == PAGE_DIFFICULTY:
					move_difficulty(-1)
					get_viewport().set_input_as_handled()
			KEY_S, KEY_DOWN:
				if page == PAGE_DIFFICULTY:
					move_difficulty(1)
					get_viewport().set_input_as_handled()
