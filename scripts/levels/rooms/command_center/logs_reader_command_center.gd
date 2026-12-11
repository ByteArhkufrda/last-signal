extends Control
## Last Signal — command_center research logs reader (cc7).
##
## The popup content of the archive terminal (archive_command_center.gd).
## It shows one of three research logs at a time: the log's English title,
## its text (at most six lines), and, under log 3 only, a separate line of
## warnings in the warning colour. The player flips between the logs with
## A / D (or left / right) or by clicking the two arrows; a log counts as
## "seen" the moment it is shown. When all three were seen the status line
## says so and `all_read` is emitted once.
##
## The logs only nudge: they say that something was wrong with the
## anomaly and with one member of the team, and never say who.
##
## It is not a puzzle: `completed` exists only because the panel base wants
## it and is never emitted, so the popup never closes by itself; the player
## leaves with Esc.
##
## Look: style_command_center.gd (a screen with the log, one status line at
## the bottom; the hint line is the popup's, `popup_hint`). The log text keeps
## the minimum font size (12) so six lines always fit; the two English
## labels (the title and the warning line) are explicit left-to-right, every
## Persian label is explicit right-to-left.
##
## Sounds (sfx_command_center.gd): flipping to another log click, the
## warning line of log 3 showing glitch.

signal completed
## The view went to another log (index 0..2).
signal index_changed(index: int)
## A log was seen for the first time; `count` logs have been seen so far.
signal log_seen(count: int)
## All three logs have been seen (emitted once).
signal all_read

const SFX: GDScript = preload("res://scripts/levels/rooms/command_center/sfx_command_center.gd")
const STYLE: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")

const LOG_COUNT := 3
## The logs, in order. "warning" is shown on a line of its own under the
## text ("" = none). The texts are the team's, word for word.
const LOGS := [
	{
		"title": "ORION – Research Log 003 · Day 07 – Unusual Readings",
		"text": "ناهنجاری فقط یک منبع انرژی ثابت نیست؛ ساختار انرژی‌اش در حال تغییر است. در یکی از آزمایش‌ها ارتباطات سفینه چند ثانیه دچار اختلال شد. یکی از اعضای تیم متوجه شد سیگنال‌های ناهنجاری شباهت عجیبی به الگوهای ارتباطی دارند. احتمال می‌دهم با پدیده‌ای پیچیده‌تر از یک ناهنجاری طبیعی روبه‌رو باشیم.",
		"warning": "",
	},
	{
		"title": "ORION – Research Log 004 · Day 09 – The Response",
		"text": "هر بار که سفینه یک پالس اسکن می‌فرستاد، ناهنجاری هم واکنشی مشابه نشان می‌داد. انگار به حضور ما واکنش نشان می‌داد. هوش مصنوعی سفینه چند هشدار درباره‌ی افزایش سطح انرژی صادر کرده است. دستور داده‌ام فاصله‌ی سفینه از ناهنجاری حفظ شود، ولی بخشی از تیم می‌خواهد نزدیک‌تر شویم.",
		"warning": "",
	},
	{
		"title": "ORION – Research Log 005 · Day 10 – Final Observation",
		"text": "در آخرین آزمایش، نمایشگرهای بخش فرماندهی داده‌های نامفهوم نشان دادند و ارتباطات برای لحظاتی قطع شد. ناهنجاری یک پالس انرژی شدید به سمت سفینه فرستاد که مستقیم به یکی از اعضای تیم خورد. بعد از آن رفتارش به‌شدت تغییر کرد و اسکن‌های پزشکی تغییرات غیرعادی در فعالیت مغزی‌اش نشان دادند. او دیگر مثل قبل رفتار نمی‌کند.",
		"warning": "[WARNING: ENERGY LEVEL CRITICAL] [LIFE SUPPORT SYSTEM FAILURE] [SIGNAL LOST] [RECORDING TERMINATED]",
	},
]
const MAX_LINES := 6
const ALL_READ_TEXT := "همه‌ی لاگ‌ها رو خوندی."
## "لاگ‌های دیده‌شده: ۱ از ۳" (the number follows).
const SEEN_TEXT := "لاگ‌های دیده‌شده:"
const HINT_TEXT := "A / D یا فلش‌ها: لاگ قبلی و بعدی — Esc بستن"

# Drawing (pixels inside the popup's content area).
const SCREEN_HEIGHT := 170.0
const TITLE_TOP := 5.0
const TITLE_HEIGHT := 20.0
const BODY_TOP := 28.0
const BODY_HEIGHT := 106.0
const WARNING_TOP := 136.0
const WARNING_HEIGHT := 32.0
const TEXT_MARGIN := 14.0
const NAV_TOP := 174.0
const NAV_SIZE := Vector2(56, 24)
## The arrows stand this far from the middle (their inner edges).
const NAV_OFFSET := 54.0
const DOT_STEP := 22.0
const DOT_RADIUS := 4.0
const TITLE_FONT_SIZE := 13
const BODY_FONT_SIZE := 12
const WARNING_FONT_SIZE := 12
const SCREEN_COLOR := Color(0.03, 0.06, 0.08)
const SCREEN_BORDER_COLOR := Color(0.3, 0.4, 0.5, 0.8)
const TITLE_COLOR := Color(0.3, 0.9, 1.0)
const BODY_COLOR := Color(0.85, 0.95, 1.0)
const WARNING_COLOR := Color(1.0, 0.25, 0.25)
const ARROW_COLOR := Color(0.12, 0.2, 0.3)
const ARROW_OFF_COLOR := Color(0.08, 0.1, 0.13)
const ARROW_EDGE_COLOR := Color(0.3, 0.9, 1.0, 0.8)
const ARROW_OFF_EDGE_COLOR := Color(0.3, 0.4, 0.5, 0.5)
const DOT_SEEN_COLOR := Color(0.35, 1.0, 0.5)
const DOT_UNSEEN_COLOR := Color(0.3, 0.4, 0.5)
const DOT_NOW_COLOR := Color(0.95, 0.99, 1.0)

## The log on screen (0..2).
var index: int = 0
## For each log: has it been shown yet?
var seen: Array[bool] = [false, false, false]
var status_text: String = ""
var status_color: Color = STYLE.TEXT
## True while the warning line of the log on screen is shown.
var warning_visible: bool = false
## The hint line the popup shows for this puzzle (panel_command_center.gd).
var popup_hint: String = HINT_TEXT

var _all_announced: bool = false
var _title_label: Label = null
var _body_label: Label = null
var _warning_label: Label = null
var _status_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_title_label = STYLE.make_label("TitleLabel", TITLE_FONT_SIZE, TITLE_COLOR)
	_title_label.text_direction = Control.TEXT_DIRECTION_LTR
	add_child(_title_label)
	_body_label = STYLE.make_label("BodyLabel", BODY_FONT_SIZE, BODY_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	_body_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_body_label)
	_warning_label = STYLE.make_label("WarningLabel", WARNING_FONT_SIZE, WARNING_COLOR)
	_warning_label.text_direction = Control.TEXT_DIRECTION_LTR
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_warning_label)
	_status_label = STYLE.add_status_line(self)
	_layout_labels()
	_refresh()


# --- logic (no drawing, no tree needed) -------------------------------

## Back to the first log. The logs that were seen stay seen (clear_seen
## = true forgets them too: a fresh archive).
func reset(clear_seen: bool = false) -> void:
	index = 0
	if clear_seen:
		for i in LOG_COUNT:
			seen[i] = false
		_all_announced = false
	_refresh()
	index_changed.emit(index)


## Marks the log on screen as seen (the first time it also says so) and
## plays the warning's glitch when this log has a warning line. The archive
## calls it every time the popup opens; go() calls it for every log shown.
## Returns true when this log was seen for the first time.
func show_current() -> bool:
	var first: bool = not seen[index]
	if first:
		seen[index] = true
	if str(LOGS[index]["warning"]) != "":
		SFX.play(self, SFX.SOUND_GLITCH)
	_refresh()
	if first:
		log_seen.emit(seen_count())
		if is_all_read() and not _all_announced:
			_all_announced = true
			all_read.emit()
	return first


## Moves to the previous (-1) or next (+1) log and shows it. False (and
## silent) at either end.
func go(step_by: int) -> bool:
	var target: int = index + step_by
	if step_by == 0 or target < 0 or target >= LOG_COUNT:
		return false
	index = target
	SFX.play(self, SFX.SOUND_CLICK)
	show_current()
	index_changed.emit(index)
	return true


## A / D or left / right: the previous or the next log.
func handle_direction(direction: Vector2i) -> void:
	if direction == Vector2i.LEFT:
		go(-1)
	elif direction == Vector2i.RIGHT:
		go(1)


func seen_count() -> int:
	var count := 0
	for was_seen in seen:
		if was_seen:
			count += 1
	return count


func is_all_read() -> bool:
	return seen_count() >= LOG_COUNT


## The number the popup's title bar shows, for example "۲/۳".
func step_label() -> String:
	return "%s/%s" % [STYLE.fa(index + 1), STYLE.fa(LOG_COUNT)]


func current_title() -> String:
	return str(LOGS[index]["title"])


func current_text() -> String:
	return str(LOGS[index]["text"])


func current_warning() -> String:
	return str(LOGS[index]["warning"])


## The status line: all logs read, or how many have been seen.
func status_for_now() -> String:
	if is_all_read():
		return ALL_READ_TEXT
	return "%s %s از %s" % [SEEN_TEXT, STYLE.fa(seen_count()), STYLE.fa(LOG_COUNT)]


## How many lines the log text takes at the current size (0 before the
## control is in the tree).
func body_line_count() -> int:
	if _body_label == null:
		return 0
	return _body_label.get_line_count()


func _refresh() -> void:
	warning_visible = current_warning() != "" and seen[index]
	status_text = status_for_now()
	status_color = STYLE.GREEN if is_all_read() else STYLE.TEXT
	if _title_label != null:
		_title_label.text = current_title()
		_body_label.text = current_text()
		_warning_label.text = current_warning()
		_warning_label.visible = warning_visible
		_status_label.text = status_text
		_status_label.add_theme_color_override("font_color", status_color)
	queue_redraw()


# --- layout and drawing ------------------------------------------------

func screen_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(size.x, SCREEN_HEIGHT))


func prev_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 - NAV_OFFSET - NAV_SIZE.x, NAV_TOP), NAV_SIZE)


func next_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 + NAV_OFFSET, NAV_TOP), NAV_SIZE)


func dot_center(log_index: int) -> Vector2:
	return Vector2(size.x * 0.5 + DOT_STEP * float(log_index - 1), NAV_TOP + NAV_SIZE.y * 0.5)


func _layout_labels() -> void:
	if _title_label == null:
		return
	var width: float = size.x - TEXT_MARGIN * 2.0
	_title_label.position = Vector2(TEXT_MARGIN, TITLE_TOP)
	_title_label.size = Vector2(width, TITLE_HEIGHT)
	_body_label.position = Vector2(TEXT_MARGIN, BODY_TOP)
	_body_label.size = Vector2(width, BODY_HEIGHT)
	_warning_label.position = Vector2(TEXT_MARGIN, WARNING_TOP)
	_warning_label.size = Vector2(width, WARNING_HEIGHT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_labels()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	if prev_rect().has_point(button.position):
		go(-1)
		accept_event()
	elif next_rect().has_point(button.position):
		go(1)
		accept_event()


func _draw() -> void:
	STYLE.rounded_frame(self, screen_rect(), SCREEN_COLOR, SCREEN_BORDER_COLOR, 6, 1)
	for step_by in [-1, 1]:
		var rect: Rect2 = prev_rect() if step_by < 0 else next_rect()
		var target: int = index + step_by
		var enabled: bool = target >= 0 and target < LOG_COUNT
		STYLE.rounded_frame(self, rect, ARROW_COLOR if enabled else ARROW_OFF_COLOR, ARROW_EDGE_COLOR if enabled else ARROW_OFF_EDGE_COLOR, 5, 1)
		var middle: Vector2 = rect.get_center()
		var tip: float = 6.0 * float(step_by)
		var points := PackedVector2Array([middle + Vector2(tip, 0.0), middle + Vector2(-tip, -7.0), middle + Vector2(-tip, 7.0)])
		draw_colored_polygon(points, STYLE.TEXT if enabled else STYLE.DIM_TEXT)
	for i in LOG_COUNT:
		var color: Color = DOT_SEEN_COLOR if seen[i] else DOT_UNSEEN_COLOR
		draw_circle(dot_center(i), DOT_RADIUS, color)
		if i == index:
			draw_arc(dot_center(i), DOT_RADIUS + 3.0, 0.0, TAU, 20, DOT_NOW_COLOR, 1.5)
