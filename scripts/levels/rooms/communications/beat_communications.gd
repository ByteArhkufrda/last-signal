extends Control
## Last Signal — communications puzzle 3: core heartbeat (port step 2).
## Ported from the core_chamber branch; the logic is unchanged.
##
## A glowing circle (the core) pulses a rhythm, and a timeline under it
## shows the same rhythm as dots, spaced like the time between the beats.
## The player repeats it with Space / Enter (ui_accept) or the left mouse
## button. Every beat is one quick tap: how long a key is held does not
## matter, only WHEN it is pressed. Like a heartbeat: two close beats, a
## long pause, one beat.
##
## Three rounds with 3, 4 and 5 beats, the pattern more complex each time
## (ROUND_PATTERNS: the time of each beat in seconds after the first one,
## never closer than MIN_BEAT_GAP). A mistake only restarts the same round,
## with a message and the pattern shown again: there is no game over.
##
## On the timeline the pattern's dots stay as a guide while the player
## repeats it, and the player's own taps appear on the same line, green when
## they fall where the pattern wants them, red when not. Each tap also
## lights the core.
##
## The AI's jamming (patch 7; no failure, no countdown): from round two on
## (JAM_FIRST_ROUND) the AI cuts the guide now and then. While the player is
## listening and repeating, a clock runs (jam_left; it runs only while the
## popup is open and it starts over, with the grace JAM_FIRST_DELAY, each time
## the popup opens). When the player is repeating and the clock is down to
## JAM_WARN_TIME, the core flashes red, the status line says "parazit" and
## the AI's warning sound plays; JAM_WARN_TIME seconds later the timeline's
## dots vanish for JAM_HIDE_TIME seconds (the player's taps still show, and
## nothing else changes: the judging does not look at the guide). The next
## jam comes JAM_INTERVAL seconds after the last one. Ending the round
## (cleared or wrong) brings the guide back. The error window is narrower
## round by round (ROUND_WINDOWS).
##
## Layout (inside the popup's 416 x 180 content area): the round label at the
## top left, the core and the timeline, one status line, one hint line at the
## bottom (the story line takes its place for a moment between rounds).
## Fonts are 12 or more.
##
## Story: from the second round a heartbeat line (ECG) runs in the corner
## of the popup, and between the rounds a short sentence appears
## (STORY_LINES). Nothing says it out loud, but the core's rhythm is the
## main character's own pulse.
##
## Judging does not depend on real time: judge() / first_error() take the
## pattern (offsets) and the list of press times (seconds, any origin) and
## answer true / false. Only the spacing between the presses and the FIRST
## press counts: the first press is the player's own start, so when it
## comes does not matter. The live puzzle only records press times with its
## own clock, which step(delta) advances (_process calls it; tests call it
## directly).
##
## Phases: SHOW (the pattern plays) -> INPUT (the player repeats it) ->
## OK (round cleared, the story line shows) -> next round's SHOW, or BAD
## (mistake) -> the same round's SHOW again; after the last round the
## puzzle is DONE and emits `completed` once. Closing the popup resets
## everything (the console calls reset() on a fresh start).

## Sound (AudioManager name) for each accepted tap.
const TAP_SOUND := "blip"

signal completed
signal round_cleared(round_index: int)
signal mistake
## The AI starts to jam: the warning begins / the guide vanishes.
signal jam_warned
signal guide_hidden

## Time of each beat in seconds after the first one (which is always 0).
const ROUND_PATTERNS := [
	[0.0, 0.5, 1.6],
	[0.0, 0.5, 1.5, 2.0],
	[0.0, 0.45, 1.25, 1.7, 2.9],
]
## No two beats of a pattern are closer than this (seconds).
const MIN_BEAT_GAP := 0.4
## Error window: how far (seconds) a press may be from its ideal time,
## measured from the first press. TIMING_WINDOW is the widest one (round one);
## ROUND_WINDOWS has the window of each round, narrower round by round.
const TIMING_WINDOW := 0.35
const ROUND_WINDOWS := [0.35, 0.32, 0.30]
## The AI's jamming (seconds). JAM_FIRST_ROUND is the index of the first round
## it jams in (1 = round two). The grace is the time after the popup opens
## before the first warning; the interval is the time from one jam to the
## next. The clock runs while the player listens to and repeats the pattern.
const JAM_FIRST_ROUND := 1
const JAM_FIRST_DELAY := 6.0
const JAM_INTERVAL := 6.0
const JAM_WARN_TIME := 1.0
const JAM_HIDE_TIME := 2.5
## Sound (AudioManager name) of the warning; the hiding itself is silent.
const JAM_WARN_SOUND := "glitch"
const JAM_WARN_TEXT := "پارازیت…"
const JAM_HIDE_TEXT := "راهنما قطع شد…"
const JAM_FLASH_RATE := 6.0
const JAM_COLOR := Color(1.0, 0.3, 0.25)
const HINT_TEXT := "Space / Enter / کلیک چپ: ضربه‌ی سریع — Esc: بستن"
const HINT_COLOR := Color(0.65, 0.72, 0.8)
## The keys that tap, drawn as key caps at the left of the core (Latin text
## only): they light up while the player is repeating, and the next dot of
## the guide is ringed.
const KEYCAP_TEXTS := ["Space", "Enter", "Click"]
const KEYCAP_POS := Vector2(8, 40)
const KEYCAP_SIZE := Vector2(60, 17)
const KEYCAP_STEP := 21.0
const KEYCAP_FONT_SIZE := 12
const KEYCAP_ACTIVE_COLOR := Color(1.0, 0.85, 0.3)
const KEYCAP_IDLE_COLOR := Color(0.35, 0.42, 0.5)
const NEXT_DOT_COLOR := Color(1.0, 0.85, 0.3)
## How long a beat stays lit while the pattern plays.
const PULSE_TIME := 0.15
const START_DELAY := 0.9
const END_PAUSE := 0.6
## No press at all this long after the pattern: it plays again, no penalty.
const IDLE_REPLAY := 6.0
## After the last press, this long without finishing the pattern is a mistake.
const STALL_LIMIT := 2.0
const OK_PAUSE := 0.8
const STORY_TIME := 2.4
const BAD_PAUSE := 1.4
const ECG_FIRST_ROUND := 1
const ECG_SECONDS_PER_BEAT := 0.9
const GLOW_FADE_PER_SECOND := 5.0
const PHASE_IDLE := 0
const PHASE_SHOW := 1
const PHASE_INPUT := 2
const PHASE_OK := 3
const PHASE_BAD := 4
const PHASE_DONE := 5

const STORY_LINES := ["این ریتم... آشناست.", "انگار از درون من می‌آید."]
const SHOW_TEXT := "به ضربان هسته گوش بده"
const INPUT_TEXT := "همین ریتم را با Space یا کلیک بزن (فقط ضربه‌ی سریع)"
const OK_TEXT := "درست بود!"
const BAD_TEXT := "ریتم اشتباه بود. دوباره گوش بده."
const DONE_TEXT := "ریتم هسته هماهنگ شد"
const ROUND_TEXT := "دور %s از %s"
const FA_DIGITS := "۰۱۲۳۴۵۶۷۸۹"

# Drawing (pixels inside the popup's content area).
const CORE_CENTER := Vector2(208, 56)
const CORE_RADIUS := 30.0
const GLOW_LAYERS := 3
const GLOW_STEP := 5.0
const GLOW_ALPHA := 0.35
## The timeline: TIMELINE_SPAN seconds are spread from TIMELINE_X_FROM to
## TIMELINE_X_TO on the line TIMELINE_Y.
const TIMELINE_Y := 112.0
const TIMELINE_X_FROM := 28.0
const TIMELINE_X_TO := 388.0
const TIMELINE_SPAN := 3.2
const DOT_RADIUS := 6.0
const TAP_RADIUS := 4.0
const ECG_RECT := Rect2(296, 0, 120, 44)
const ECG_PERIOD_PX := 60.0
const ECG_STEP_PX := 2.0
const ROUND_FONT_SIZE := 12
const STATUS_FONT_SIZE := 12
const STORY_FONT_SIZE := 14
const ROUND_LABEL_RECT := Rect2(6, 2, 160, 20)
const STATUS_LABEL_RECT := Rect2(0, 132, 416, 22)
const STORY_LABEL_RECT := Rect2(0, 156, 416, 24)
const CORE_DIM_COLOR := Color(0.12, 0.2, 0.3)
const CORE_LIT_COLOR := Color(0.4, 0.95, 1.0)
const CORE_RING_COLOR := Color(0.3, 0.7, 0.9)
const LINE_COLOR := Color(0.25, 0.33, 0.42)
const DOT_GUIDE_COLOR := Color(0.45, 0.6, 0.75)
const DOT_LIT_COLOR := Color(0.4, 0.95, 1.0)
const TAP_OK_COLOR := Color(0.35, 0.95, 0.5)
const TAP_BAD_COLOR := Color(1.0, 0.35, 0.3)
const ECG_BG_COLOR := Color(0.05, 0.08, 0.1)
const ECG_BORDER_COLOR := Color(0.25, 0.35, 0.3)
const ECG_COLOR := Color(0.4, 1.0, 0.55)
const ROUND_COLOR := Color(0.65, 0.72, 0.8)
const STATUS_COLOR := Color(0.85, 0.95, 1.0)
const STORY_COLOR := Color(1.0, 0.8, 0.5)

var round_index: int = 0
var phase: int = PHASE_IDLE
## Press times of the current attempt, in seconds on the puzzle's own clock.
var presses: Array = []
## True while the popup is open: only then time runs.
var active: bool = false
## Set when the last round is cleared: input is ignored until reset().
var locked: bool = false
var glow: float = 0.0
var ecg_phase: float = 0.0
var message: String = ""
var story_text: String = ""
## Seconds until the AI's next jam (see the header); the warning is on at
## JAM_WARN_TIME or less.
var jam_left: float = JAM_FIRST_DELAY + JAM_WARN_TIME
var jam_warning: bool = false
## Seconds the guide is still gone.
var hidden_left: float = 0.0

var _show_time: float = 0.0
var _phase_time: float = 0.0
var _clock: float = 0.0
var _idle: float = 0.0
var _ok_wait: float = 0.0
var _round_label: Label = null
var _status_label: Label = null
var _story_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_round_label = _make_label("RoundLabel", ROUND_FONT_SIZE, ROUND_COLOR, HORIZONTAL_ALIGNMENT_LEFT, ROUND_LABEL_RECT)
	_status_label = _make_label("StatusLabel", STATUS_FONT_SIZE, STATUS_COLOR, HORIZONTAL_ALIGNMENT_CENTER, STATUS_LABEL_RECT)
	_story_label = _make_label("StoryLabel", STORY_FONT_SIZE, STORY_COLOR, HORIZONTAL_ALIGNMENT_CENTER, STORY_LABEL_RECT)
	_refresh_labels()


# --- pure logic (no time, no nodes) ------------------------------------

## Index of the first wrong press, or -1 when `presses` repeat `offsets`.
## `offsets` is the pattern (seconds after its first beat), `presses` the
## times of the player's presses (seconds, any origin). Only the time
## after the FIRST press counts: a press is wrong when it is more than
## TIMING_WINDOW away from where the pattern puts it. With a different
## number of presses the index where they stop agreeing is returned (the
## first missing or extra press).
static func first_error(offsets: Array, presses: Array, window: float = TIMING_WINDOW) -> int:
	if presses.size() != offsets.size():
		return mini(presses.size(), offsets.size())
	if offsets.is_empty():
		return -1
	var first_time: float = float(presses[0])
	for i in offsets.size():
		if absf((float(presses[i]) - first_time) - float(offsets[i])) > window:
			return i
	return -1


## True when `presses` repeat the pattern `offsets`.
static func judge(offsets: Array, presses: Array, window: float = TIMING_WINDOW) -> bool:
	return first_error(offsets, presses, window) == -1


## The error window of round `index` (the last one's for any later round).
static func window_of(index: int) -> float:
	return float(ROUND_WINDOWS[clampi(index, 0, ROUND_WINDOWS.size() - 1)])


## Persian digits of a number.
static func fa_digits(value: int) -> String:
	var text := ""
	for ch in str(value):
		text += FA_DIGITS[int(ch)] if ch >= "0" and ch <= "9" else ch
	return text


## Heartbeat shape: u in 0..1 over one beat, result -1..1 (up is positive).
static func ecg_wave(u: float) -> float:
	if u < 0.12:
		return 0.15 * sin(u / 0.12 * PI)
	if u < 0.2:
		return 0.0
	if u < 0.24:
		return lerpf(0.0, -0.25, (u - 0.2) / 0.04)
	if u < 0.3:
		return lerpf(-0.25, 1.0, (u - 0.24) / 0.06)
	if u < 0.36:
		return lerpf(1.0, -0.4, (u - 0.3) / 0.06)
	if u < 0.4:
		return lerpf(-0.4, 0.0, (u - 0.36) / 0.04)
	if u < 0.6:
		return 0.0
	if u < 0.75:
		return 0.25 * sin((u - 0.6) / 0.15 * PI)
	return 0.0


# --- the puzzle --------------------------------------------------------

## The pattern of round `index` (empty when there is no such round).
func offsets_of(index: int) -> Array:
	return ROUND_PATTERNS[index] if index >= 0 and index < ROUND_PATTERNS.size() else []


## Seconds until the last beat of round `index` has ended.
func demo_length(index: int) -> float:
	var offsets: Array = offsets_of(index)
	if offsets.is_empty():
		return 0.0
	return float(offsets[offsets.size() - 1]) + PULSE_TIME


## Index of the beat of round `index` that is lit `time` seconds after the
## pattern's first beat, or -1 when none is.
func lit_beat(index: int, time: float) -> int:
	var offsets: Array = offsets_of(index)
	for i in offsets.size():
		var start: float = float(offsets[i])
		if time >= start and time < start + PULSE_TIME:
			return i
	return -1


## Whether press number `i` of the current attempt falls where the pattern
## of the current round wants it (measured from the first press).
func press_ok(i: int) -> bool:
	var offsets: Array = offsets_of(round_index)
	if i < 0 or i >= presses.size() or i >= offsets.size():
		return false
	return absf((float(presses[i]) - float(presses[0])) - float(offsets[i])) <= window_of(round_index)


func ecg_visible() -> bool:
	return round_index >= ECG_FIRST_ROUND


## Fresh start: round one, the pattern begins to play.
func reset() -> void:
	locked = false
	round_index = 0
	story_text = ""
	ecg_phase = 0.0
	begin_session()


## Called each time the popup opens: the current round starts again.
func begin_session() -> void:
	active = true
	jam_left = JAM_FIRST_DELAY + JAM_WARN_TIME
	_clear_jam_effect()
	if locked:
		return
	_start_show()


## The AI stops jamming for now: no warning, the guide is back.
func _clear_jam_effect() -> void:
	jam_warning = false
	hidden_left = 0.0


func _start_show() -> void:
	phase = PHASE_SHOW
	_show_time = -START_DELAY
	presses = []
	_idle = 0.0
	glow = 0.0
	story_text = ""
	message = SHOW_TEXT
	_clear_jam_effect()
	_refresh_labels()
	queue_redraw()


func _begin_input() -> void:
	phase = PHASE_INPUT
	presses = []
	_idle = 0.0
	_clock = 0.0
	message = INPUT_TEXT
	_refresh_labels()


## One tap (Space / Enter down, left mouse down). False when ignored. When
## the pattern is complete it is judged at once.
func press() -> bool:
	if not active or locked or phase != PHASE_INPUT:
		return false
	presses.append(_clock)
	glow = 1.0
	_play_sound(TAP_SOUND)
	if presses.size() >= offsets_of(round_index).size():
		_evaluate()
	queue_redraw()
	return true


func _evaluate() -> void:
	if judge(offsets_of(round_index), presses, window_of(round_index)):
		_succeed()
	else:
		_fail()


func _succeed() -> void:
	_clear_jam_effect()
	round_cleared.emit(round_index)
	if round_index >= ROUND_PATTERNS.size() - 1:
		phase = PHASE_DONE
		locked = true
		message = DONE_TEXT
		_refresh_labels()
		completed.emit()
		return
	phase = PHASE_OK
	_phase_time = 0.0
	story_text = str(STORY_LINES[round_index]) if round_index < STORY_LINES.size() else ""
	_ok_wait = OK_PAUSE + (STORY_TIME if story_text != "" else 0.0)
	message = OK_TEXT
	_refresh_labels()


func _fail() -> void:
	_clear_jam_effect()
	phase = PHASE_BAD
	_phase_time = 0.0
	message = BAD_TEXT
	_refresh_labels()
	mistake.emit()


## Advances the timers (called from _process; tests call it directly).
func step(delta: float) -> void:
	if not active:
		return
	ecg_phase = fposmod(ecg_phase + delta / ECG_SECONDS_PER_BEAT, 1.0)
	_step_jam(delta)
	match phase:
		PHASE_SHOW:
			_show_time += delta
			if lit_beat(round_index, _show_time) >= 0:
				glow = 1.0
			else:
				glow = maxf(0.0, glow - delta * GLOW_FADE_PER_SECOND)
			if _show_time >= demo_length(round_index) + END_PAUSE:
				_begin_input()
		PHASE_INPUT:
			_clock += delta
			glow = maxf(0.0, glow - delta * GLOW_FADE_PER_SECOND)
			if presses.is_empty():
				_idle += delta
				if _idle >= IDLE_REPLAY:
					_start_show()
			elif _clock - float(presses[presses.size() - 1]) > STALL_LIMIT:
				_fail()
		PHASE_OK:
			_phase_time += delta
			glow = maxf(0.0, glow - delta * GLOW_FADE_PER_SECOND)
			if _phase_time >= _ok_wait:
				round_index += 1
				_start_show()
		PHASE_BAD:
			_phase_time += delta
			glow = maxf(0.0, glow - delta * GLOW_FADE_PER_SECOND)
			if _phase_time >= BAD_PAUSE:
				_start_show()
	queue_redraw()


func _process(delta: float) -> void:
	step(delta)


## The AI's jamming clock (see the header). It runs while the player listens
## to or repeats the pattern of a round from JAM_FIRST_ROUND on; the warning
## and the hiding happen only while the player is repeating.
func _step_jam(delta: float) -> void:
	if hidden_left > 0.0:
		hidden_left = maxf(0.0, hidden_left - delta)
		if hidden_left == 0.0:
			_refresh_labels()
	if locked or round_index < JAM_FIRST_ROUND:
		return
	if phase != PHASE_SHOW and phase != PHASE_INPUT:
		return
	jam_left -= delta
	if phase == PHASE_INPUT and not jam_warning and hidden_left <= 0.0 and jam_left <= JAM_WARN_TIME:
		jam_warning = true
		jam_left = JAM_WARN_TIME
		_play_sound(JAM_WARN_SOUND)
		jam_warned.emit()
		_refresh_labels()
	if jam_warning and jam_left <= 0.0:
		jam_warning = false
		hidden_left = JAM_HIDE_TIME
		jam_left = JAM_INTERVAL
		guide_hidden.emit()
		_refresh_labels()


## The index of the dot the player has to tap next (ringed on the timeline),
## or -1 when there is none to show (not repeating, the guide is cut, or all
## the dots are done).
func next_dot() -> int:
	if phase != PHASE_INPUT or not guide_visible():
		return -1
	if presses.size() >= offsets_of(round_index).size():
		return -1
	return presses.size()


## True while the timeline shows the pattern's dots (not while the AI has
## cut the guide).
func guide_visible() -> bool:
	return not (phase == PHASE_INPUT and hidden_left > 0.0)


## The status line: the AI's warning, then the note that the guide is gone,
## otherwise the puzzle's own message.
func status_text() -> String:
	if jam_warning:
		return JAM_WARN_TEXT
	if hidden_left > 0.0 and phase == PHASE_INPUT:
		return JAM_HIDE_TEXT
	return message


# --- input -------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				press()
			accept_event()
		return
	if event.is_action("ui_accept"):
		if event.is_pressed() and not event.is_echo():
			press()
		accept_event()


# --- drawing -----------------------------------------------------------

## X of a time (seconds after the first beat) on the timeline.
func timeline_x(seconds: float) -> float:
	return TIMELINE_X_FROM + (TIMELINE_X_TO - TIMELINE_X_FROM) * seconds / TIMELINE_SPAN


func _refresh_labels() -> void:
	if _round_label == null:
		return
	_round_label.text = ROUND_TEXT % [fa_digits(round_index + 1), fa_digits(ROUND_PATTERNS.size())]
	_status_label.text = status_text()
	_status_label.add_theme_color_override("font_color", JAM_COLOR if (jam_warning or (hidden_left > 0.0 and phase == PHASE_INPUT)) else STATUS_COLOR)
	# The bottom line is the hint; the story line takes its place for a moment.
	_story_label.text = story_text if story_text != "" else HINT_TEXT
	_story_label.add_theme_color_override("font_color", STORY_COLOR if story_text != "" else HINT_COLOR)


func _draw() -> void:
	for k in range(GLOW_LAYERS, 0, -1):
		var halo := Color(CORE_LIT_COLOR, glow * GLOW_ALPHA / float(k))
		draw_circle(CORE_CENTER, CORE_RADIUS + float(k) * GLOW_STEP, halo)
	var core_color: Color = CORE_DIM_COLOR.lerp(CORE_LIT_COLOR, glow)
	var ring_color: Color = CORE_RING_COLOR
	if jam_warning:
		# The AI is about to cut the guide: the core flashes red.
		var flash_on: bool = int(maxf(jam_left, 0.0) * JAM_FLASH_RATE) % 2 == 0
		core_color = core_color.lerp(JAM_COLOR, 0.8 if flash_on else 0.3)
		ring_color = JAM_COLOR
	draw_circle(CORE_CENTER, CORE_RADIUS, core_color)
	draw_arc(CORE_CENTER, CORE_RADIUS, 0.0, TAU, 48, ring_color, 2.0)
	# Timeline: the pattern's dots (the lit one while it plays), then the
	# player's taps on the same line.
	var offsets: Array = offsets_of(round_index)
	draw_line(Vector2(TIMELINE_X_FROM - 10.0, TIMELINE_Y), Vector2(TIMELINE_X_TO + 10.0, TIMELINE_Y), LINE_COLOR, 2.0)
	var lit: int = lit_beat(round_index, _show_time) if phase == PHASE_SHOW else -1
	var show_guide: bool = guide_visible()
	for i in offsets.size():
		if not show_guide:
			break
		var at := Vector2(timeline_x(float(offsets[i])), TIMELINE_Y)
		if i == lit:
			draw_circle(at, DOT_RADIUS, DOT_LIT_COLOR)
		else:
			draw_arc(at, DOT_RADIUS, 0.0, TAU, 20, DOT_GUIDE_COLOR, 2.0)
	# The next dot to tap is ringed while the player is repeating.
	var next_index: int = next_dot()
	if next_index >= 0:
		var next_at := Vector2(timeline_x(float(offsets[next_index])), TIMELINE_Y)
		draw_arc(next_at, DOT_RADIUS + 4.0, 0.0, TAU, 24, NEXT_DOT_COLOR, 2.0)
	_draw_keycaps()
	if phase == PHASE_INPUT or phase == PHASE_BAD or phase == PHASE_OK or phase == PHASE_DONE:
		for i in presses.size():
			var seconds: float = float(presses[i]) - float(presses[0])
			var tap_color: Color = TAP_OK_COLOR if press_ok(i) else TAP_BAD_COLOR
			draw_circle(Vector2(timeline_x(seconds), TIMELINE_Y), TAP_RADIUS, tap_color)
	if ecg_visible():
		draw_rect(ECG_RECT, ECG_BG_COLOR)
		draw_rect(ECG_RECT, ECG_BORDER_COLOR, false, 1.0)
		var points := PackedVector2Array()
		var base_y: float = ECG_RECT.position.y + ECG_RECT.size.y * 0.6
		var amplitude: float = ECG_RECT.size.y * 0.45
		for s in int(ECG_RECT.size.x / ECG_STEP_PX) + 1:
			var x: float = float(s) * ECG_STEP_PX
			var u: float = fposmod(x / ECG_PERIOD_PX + ecg_phase, 1.0)
			points.append(Vector2(ECG_RECT.position.x + x, base_y - ecg_wave(u) * amplitude))
		draw_polyline(points, ECG_COLOR, 1.5)


## The keys that tap, as key caps (Latin text): amber while the player is
## repeating the pattern, grey otherwise.
func _draw_keycaps() -> void:
	var font: Font = ThemeDB.fallback_font
	var color: Color = KEYCAP_ACTIVE_COLOR if phase == PHASE_INPUT else KEYCAP_IDLE_COLOR
	for i in KEYCAP_TEXTS.size():
		var cap := Rect2(KEYCAP_POS + Vector2(0, KEYCAP_STEP * float(i)), KEYCAP_SIZE)
		draw_rect(cap, Color(0.04, 0.06, 0.09, 0.8))
		draw_rect(cap, color, false, 1.5)
		draw_string(font, cap.position + Vector2(0, 13), str(KEYCAP_TEXTS[i]), HORIZONTAL_ALIGNMENT_CENTER, KEYCAP_SIZE.x, KEYCAP_FONT_SIZE, color)


func _make_label(label_name: String, font_size: int, color: Color, align: HorizontalAlignment, rect: Rect2) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.position = rect.position
	label.size = rect.size
	add_child(label)
	return label


## Plays `sound_name` through the AudioManager (group "audio"). Null-safe:
## without an AudioManager, or outside the tree, nothing happens.
func _play_sound(sound_name: String) -> void:
	if not is_inside_tree():
		return
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
