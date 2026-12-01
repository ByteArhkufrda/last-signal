extends RefCounted
## Room-local copy of scripts/systems/lab_puzzles.gd (no class_name).
## Pure puzzle logic verbatim; only the station placement consts at
## the bottom are room-local world positions (see there).
## Last Signal — ORION lab puzzles 1-3: pure puzzle logic.
##
## No scene-tree access: every function here is static and unit-tested
## by scripts/tests/test_lab_puzzles.gd without instantiating the
## level. The mission controller (scripts/systems/lab_puzzles_mission.gd)
## and the first-person panel (scripts/ui/lab_puzzle_ui.gd) both read
## these constants, so the puzzle spec lives in exactly one place —
## the same pattern as MedbayPuzzles for missions 1-2.
##
## THEME: all three puzzles are about the LIGHT the anomaly emitted.
## Chain: light -> colour order -> rhythm -> door. The player slowly
## learns they are "sample zero" themselves.
##
## PUZZLE 1 — "Rebuild the light": optics table, laser emitter, three
## rotating mirrors, colour filters (violet/green/red). The beam must
## reach the sensor passing the filters in order V -> G -> R. Only one
## mirror arrangement does it. The sensor prints the same order.
## PUZZLE 2 — "Three files, one heartbeat": four chips on the wall
## (V/G/R + a fake gray one the AI planted). Each chip holds a sound
## pattern: V = three short beats, G = one long beat, R = two medium
## beats. The player places the chips in the tracker in the colour
## order from puzzle 1. A wrong order is noise; the gray chip is a
## glitch and is rejected. When the rhythm plays, the player's
## wristband pulses with the same rhythm.
## PUZZLE 3 — "The door that knows you": the sample vault (keycard
## inside) has a "heartbeat" touchpad with no guide. The player taps
## the puzzle-2 rhythm on it (three short, one long, two medium).
## The vault opens and the screen writes "Identification: sample
## zero, 100% match". The player takes the keycard.
##
## CHAIN LOCKS: puzzle 2 does not open until puzzle 1 is solved;
## puzzle 3 does not open until puzzle 2 is solved.

## --- The doc's 12-colour palette (panel drawing + station art). ---
## Violet/green/red are used ONLY for light and clues, so the player
## unconsciously connects them to the puzzle.
const PALETTE := {
	"bg_dark": Color(0.051, 0.067, 0.090), # #0d1117
	"metal_dark": Color(0.122, 0.165, 0.216), # #1f2a37
	"metal_light": Color(0.294, 0.357, 0.431), # #4b5b6e
	"cold_white": Color(0.843, 0.890, 0.941), # #d7e3f0
	"violet": Color(0.608, 0.365, 0.898), # #9b5de5
	"green": Color(0.0, 0.961, 0.627), # #00f5a0
	"red": Color(1.0, 0.302, 0.427), # #ff4d6d
	"gray_fake": Color(0.541, 0.561, 0.596), # #8a8f98
	"cyan": Color(0.180, 0.902, 0.965), # #2ee6f6
	"yellow": Color(1.0, 0.820, 0.400), # #ffd166
	"orange": Color(1.0, 0.549, 0.259), # #ff8c42
	"black": Color(0, 0, 0),
}

## Colour letters -> palette keys + Persian names.
const COLOURS := {
	"V": {"palette": "violet", "name": "بنفش"},
	"G": {"palette": "green", "name": "سبز"},
	"R": {"palette": "red", "name": "قرمز"},
	"X": {"palette": "gray_fake", "name": "خاکستری"},
}

## The order the anomaly's light came in (GameState.light_order
## mirrors this; the doc's GameState and this spec agree).
const LIGHT_ORDER: Array[String] = ["V", "G", "R"]

## --- Puzzle 1: beam trace on a 6x4 grid (the doc's code, verbatim
## logic). Start (0,1) heading east; sensor (4,0). Mirrors at
## (2,1) A, (2,3) B, (4,3) C. Filters (2,2)="V", (3,3)="G",
## (4,2)="R" + two decoys (1,0)="G", (5,1)="V" that no beam ever
## reaches. Reflection: "\" -> (dir.y, dir.x), "/" -> (-dir.y, -dir.x).
## Correct arrangement: A="\", B="\", C="/" (each toggled once from
## the initial state). ---
const SIZE := Vector2i(6, 4)
const SENSOR := Vector2i(4, 0)
const MIRROR_CELLS: Array[Vector2i] = [Vector2i(2, 1), Vector2i(2, 3), Vector2i(4, 3)]
const MIRROR_NAMES: Array[String] = ["A", "B", "C"]
const MIRRORS_INITIAL := {Vector2i(2, 1): "/", Vector2i(2, 3): "/", Vector2i(4, 3): "\\"}
const MIRRORS_SOLVED := {Vector2i(2, 1): "\\", Vector2i(2, 3): "\\", Vector2i(4, 3): "/"}
const FILTERS := {
	Vector2i(2, 2): "V", Vector2i(3, 3): "G", Vector2i(4, 2): "R",
	Vector2i(1, 0): "G", Vector2i(5, 1): "V",
}
## The sensor's waiting text (exact doc wording).
const SENSOR_TEXT := "در انتظار بازسازی سیگنال ۰۳:۱۴"

## --- Puzzle 2: chips + rhythm. ---
## Beats (seconds) of the full rhythm: three short, one long, two
## medium — the same durations the touchpad classifies in puzzle 3.
const BEATS: Array[float] = [0.15, 0.15, 0.15, 0.8, 0.4, 0.4]
const RHYTHM_GLYPHS := "● ● ● ━ ◆ ◆"
## Chip logs (exact doc text). The gray one is fake (AI-planted):
## its date 03:15 is AFTER the light — the crew member who recorded
## it no longer existed.
const CHIP_LOGS := {
	"V": {
		"title": "بنفش — دکتر نادری، ۰۳:۱۱",
		"text": "«نور اول بنفش بود. سه ضربه‌ی کوتاه، مثل کسی که در می‌زند. فکر کردم دارد سلام می‌کند.»",
		"beats": "● ● ●",
	},
	"G": {
		"title": "سبز — مهندس کامرانی، ۰۳:۱۲",
		"text": "«بعدش یک ضربه‌ی بلند. حسگرها نوشتند \"منبع: داخل سفینه\". گفتم خراب شده‌اند. کاش درست گفته بودم.»",
		"beats": "━",
	},
	"R": {
		"title": "قرمز — فرمانده رادمهر، ۰۳:۱۴",
		"text": "«دو ضربه‌ی آخر. همه‌ی ما یک لحظه ایستادیم. بعد... یکی‌مان لبخند زد. هنوز نمی‌دانم کی.»",
		"beats": "◆ ◆",
	},
	"X": {
		"title": "خاکستری — لاگ ۰۰۰، ۰۳:۱۵",
		"text": "«لاگ ۰۰۰: همه‌چیز عادی است. هیچ ناهنجاری‌ای وجود نداشت. لطفاً این تراشه را کنار بگذارید.»",
		"beats": "—",
	},
}

## --- Puzzle 3: touchpad rhythm. ---
## Press-duration classes: S < 0.25 s, M < 0.6 s, L the rest.
## Target: three short, one long, two medium.
const TARGET: Array[String] = ["S", "S", "S", "L", "M", "M"]
const PRESS_S_MAX := 0.25
const PRESS_M_MAX := 0.6
## The vault screen's identification text (exact doc wording).
const VAULT_TEXT := "شناسایی: نمونه‌ی صفر، تطابق ۱۰۰٪"

## --- AI dialogue (exact doc text, all seven lines). ---
const AI_LINES := {
	"p1_start": "«سیگنال... بازسازی... نکن. دوباره... نکن.»",
	"p1_near": "«آینه‌ها را همان‌طور که بودند رها کن.»",
	"p1_solved": "«چرا می‌خواهی دوباره ببینی‌اش؟ تو که یادت نیست.»",
	"p2_gray": "«این یکی را بگذار. این‌یکی بی‌خطر است.»",
	"p2_rhythm": "«قطعش کن. مچ‌بندت را قطع کن. زود!»",
	"p3_rhythm": "«بازیکن، هر چه فشار بدهی، در تو را بهتر می‌شناسد.»",
	"p3_open": "«دیدی؟ من نمی‌خواستم تو بدانی. بیرون بیا. همان‌جا بمان.»",
}

## --- Placement in the ORION standalone lab (world px, image px x 3.0).
## Room-local copy of scripts/systems/lab_puzzles.gd (no class_name):
## the panel-internal grid (6x4 optics grid, mirrors, filters) is
## unchanged; only the STATION world placement differs from the
## level_01 lab block. Verified with /tmp/verify_lab_placement.py
## (point-in-polygon on ship_map_data_laboratory.gd + BFS from spawn
## on a 4-image-px grid): every station is inside FLOOR_POLYGONS,
## outside HOLE_POLYGONS (hole 4), with a free stand point 45 world
## px away (inside S_RANGE 48) BFS-reachable from spawn (488,199).
## Optics table: west wall, like E in the fitted block.
const OPTICS_POS := Vector2(1125, 600)
## Chips on the wall in a vertical column, tracker east of them.
const CHIP_POSITIONS := {
	"V": Vector2(1680, 510), "G": Vector2(1680, 555),
	"R": Vector2(1680, 600), "X": Vector2(1680, 645),
}
const TRACKER_POS := Vector2(1770, 600)
## Sample vault: against the north-east wall.
const VAULT_POS := Vector2(1770, 450)


## Beam trace: colours the beam passes, in order, until it hits the
## sensor (returns the seen list) or leaves the grid / runs out of
## steps (returns []). The doc's code, kept verbatim.
## Walk the beam from (0,1) east. Returns the filters passed, in
## order, when the beam reaches the sensor — and ALSO when it dies
## (out of bounds or after 30 steps): the partial list is what the
## panel shows as feedback and what is_near_miss() needs.
## Deviation from the doc's sketch (one line): the doc's trace
## returns [] when the beam is lost, which would make "near the
## answer" undetectable — the AI event could never fire. The solve
## check is unaffected: only the solved state returns ["V","G","R"]
## (passing R means the sensor is next — nothing stands between
## (4,2) and (4,0)).
static func trace(mirrors: Dictionary) -> Array[String]:
	var pos := Vector2i(0, 1)
	var dir := Vector2i(1, 0)
	var seen: Array[String] = []
	for _i in 30:
		pos += dir
		if pos.x < 0 or pos.y < 0 or pos.x >= SIZE.x or pos.y >= SIZE.y:
			return seen
		if pos == SENSOR:
			return seen
		if FILTERS.has(pos):
			seen.append(str(FILTERS[pos]))
		if mirrors.has(pos):
			dir = Vector2i(dir.y, dir.x) if str(mirrors[pos]) == "\\" else Vector2i(-dir.y, -dir.x)
	return seen


## Same walk as trace(), but returns the visited cells (start cell
## first, sensor last when reached). When the beam dies, the
## partial path is returned (not []): the panel draws the beam up
## to where it dies, so the player sees how far it got.
## (First version returned [] on loss — the beam was invisible
## except on the solved state.)
static func trace_path(mirrors: Dictionary) -> Array[Vector2i]:
	var pos := Vector2i(0, 1)
	var dir := Vector2i(1, 0)
	var path: Array[Vector2i] = [pos]
	for _i in 30:
		pos += dir
		if pos.x < 0 or pos.y < 0 or pos.x >= SIZE.x or pos.y >= SIZE.y:
			return path
		path.append(pos)
		if pos == SENSOR:
			return path
		if mirrors.has(pos):
			dir = Vector2i(dir.y, dir.x) if str(mirrors[pos]) == "\\" else Vector2i(-dir.y, -dir.x)
	return path


## Flip one mirror ("/" <-> "\\"). Mutates the passed Dictionary.
static func toggle_mirror(mirrors: Dictionary, cell: Vector2i) -> void:
	if mirrors.has(cell):
		mirrors[cell] = "\\" if str(mirrors[cell]) == "/" else "/"


## True when the beam reaches the sensor with V -> G -> R.
static func is_solved(mirrors: Dictionary) -> bool:
	return trace(mirrors) == LIGHT_ORDER


## "Near the answer": the beam passed V then G but died before the
## sensor (exactly one mirror wrong — C). The AI event (lights cut
## + one mirror scrambled) fires on this, once per run. Verified by
## enumerating all 8 mirror states in the tests: only the solved
## state reaches the sensor, and only (\, \, \) gives ["V", "G"].
static func is_near_miss(mirrors: Dictionary) -> bool:
	return trace(mirrors) == ["V", "G"]


## Try to place a chip in the tracker. slots: Array[String] of chips
## placed so far (mutated). Returns {"ok": bool, "reason": String,
## "solved": bool}. reason: "ok" | "glitch" (gray chip, rejected,
## not added) | "wrong" (third chip completes a wrong order — slots
## cleared) | "solved" | "full" (defensive; never reached via UI).
static func chip_try(slots: Array, chip_id: String) -> Dictionary:
	if chip_id == "X":
		return {"ok": false, "reason": "glitch", "solved": false}
	if slots.size() >= 3:
		return {"ok": false, "reason": "full", "solved": false}
	slots.append(chip_id)
	if slots.size() == 3:
		if slots == LIGHT_ORDER:
			return {"ok": true, "reason": "solved", "solved": true}
		slots.clear()
		return {"ok": false, "reason": "wrong", "solved": false}
	return {"ok": true, "reason": "ok", "solved": false}


## Classify a touchpad press by its duration (seconds).
## S < 0.25, M < 0.6, L the rest (boundaries belong to the longer class).
static func classify_press(d: float) -> String:
	if d < PRESS_S_MAX:
		return "S"
	if d < PRESS_M_MAX:
		return "M"
	return "L"


## True when the tapped pattern is the puzzle-2 rhythm.
static func rhythm_matches(got: Array) -> bool:
	return got == TARGET


## Chain lock: "" when the puzzle may open, else the locked message.
## solved: Dictionary {1: bool, 2: bool, 3: bool} (GameState.solved).
## (The lock wordings are the only texts the doc does not give
## verbatim — it specifies the lock behaviour, not the words.)
static func lock_message(puzzle_id: int, solved: Dictionary) -> String:
	if puzzle_id == 2 and not bool(solved.get(1, false)):
		return "دستگاه ردیاب قفل است — اول سیگنال نور را بازسازی کن."
	if puzzle_id == 3 and not bool(solved.get(2, false)):
		return "صفحه‌ی لمسی قفل است — اول ریتم تراشه‌ها را کامل کن."
	return ""


## Colour of a letter, from the palette.
static func colour_of(letter: String) -> Color:
	var key: String = str((COLOURS.get(letter, {}) as Dictionary).get("palette", "cold_white"))
	return PALETTE.get(key, Color.WHITE)


## Persian name of a colour letter.
static func colour_name(letter: String) -> String:
	return str((COLOURS.get(letter, {}) as Dictionary).get("name", "—"))
