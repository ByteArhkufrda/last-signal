## Last Signal — room-local copy for medical_wing (rooms-sync, 2026-12-01).
## No class_name here: the canonical file declares it, and a second
## declaration would break the whole project. Room code reaches this
## file only through a preload const.
## Last Signal — NEW GAME, missions 1-2: pure puzzle logic.
##
## No scene-tree access: every function here is static and unit-tested
## by scripts/tests/test_medbay_missions.gd without instantiating the
## level. The mission controller (scripts/systems/medbay_mission.gd)
## and the first-person panel (scripts/ui/medbay_puzzle_ui.gd) both
## read these constants, so the puzzle spec lives in exactly one place.
##
## MISSION 1 — make the medicine from the faded prescription.
## The prescription (shown in the cabinet panel) lists 3 compounds in
## order with their doses smudged ("؟؟؟"). Each smudged dose is
## recoverable from EXACTLY ONE in-room clue:
##   - dosage board (pharmacy wall) -> مسکن 250 mg
##   - shelf label (pharmacy shelf) -> ضدالتهاب 150 mg
##   - doctor's log (treatment-centre terminal) -> تثبیت‌کننده‌ی عصبی 50 mg
## The order itself is printed on the prescription (and repeated in the
## doctor's log); only the DOSES are smudged. A mix is right only when
## every slot holds the right compound AND the right dose.
##
## MISSION 2 — open the pressure valves in order.
## Three valves, each with a pressure gauge. The correct opening order
## is ascending pressure (read the gauges by visiting each valve).
## Opening out of order causes a pressure spike and resets that valve.

## Prescription, in order: {id, name, dose_mg}.
const COMPOUNDS: Array = [
	{"id": "analgesic", "name": "مسکن", "dose": 250},
	{"id": "antiinflam", "name": "ضدالتهاب", "dose": 150},
	{"id": "neurostab", "name": "تثبیت‌کننده‌ی عصبی", "dose": 50},
]

## Dose dial: 0..500 mg in 50 mg steps (W/S in the panel).
const DOSE_MIN := 0
const DOSE_MAX := 500
const DOSE_STEP := 50

## Clues: id -> {title, text, compound_id}. The text states the dose.
const CLUES := {
	"board": {
		"title": "تابلوی دوز",
		"compound": "analgesic",
		"text": "تابلوی دوز داروخانه — مسکن: 250 میلی‌گرم (بیشتر از این خطرناک است).",
	},
	"label": {
		"title": "برچسب قفسه",
		"compound": "antiinflam",
		"text": "برچسب قفسه — ضدالتهاب: 150 میلی‌گرم.",
	},
	"log": {
		"title": "لاگ دکتر",
		"compound": "neurostab",
		"text": "لاگ دکتر — «بیمار گیج و سردرد دارد. تثبیت‌کننده‌ی عصبی: 50 میلی‌گرم. ترتیب مهم است: اول مسکن، بعد ضدالتهاب، آخر تثبیت‌کننده.»",
	},
}

## Valves: id -> {name, room (Persian), pressure_bar}.
## Correct order is ascending pressure: rear (1.2) -> storage (2.8) ->
## cryo (4.1).
const VALVES := {
	"rear": {"name": "شیر عقبی", "room": "عقبی", "pressure": 1.2},
	"storage": {"name": "شیر انبار", "room": "انبار", "pressure": 2.8},
	"cryo": {"name": "شیر انجمادی", "room": "انجمادی", "pressure": 4.1},
}

## Blur: a failed mix makes the dizziness worse by this much (0..1).
const BLUR_FAILURE_STEP := 0.15
## Blur at wake-up (dizzy, headache) and after taking the medicine.
const BLUR_WAKE := 0.7
const BLUR_CLEAR := 0.0


## True when every slot holds the prescription's compound AND dose.
## slots: Array of {"compound": String, "dose": int} (3 entries).
static func check_mix(slots: Array) -> bool:
	if slots.size() != COMPOUNDS.size():
		return false
	for i in COMPOUNDS.size():
		var want: Dictionary = COMPOUNDS[i]
		var got: Dictionary = slots[i]
		if str(got.get("compound", "")) != str(want["id"]):
			return false
		if int(got.get("dose", -1)) != int(want["dose"]):
			return false
	return true


## Hint for a failed mix: names the FIRST wrong slot and whether the
## compound or the dose is wrong. Never reveals the correct value.
static func mix_hint(slots: Array) -> String:
	## The first wrong slot, named (compound or dose) without
	## revealing the right value, or "" when the mix is right.
	for i in COMPOUNDS.size():
		if i >= slots.size():
			return "تعداد ترکیب‌ها کامل نیست."
		var slot: Dictionary = slots[i]
		var want: Dictionary = COMPOUNDS[i]
		var got: String = str(slot.get("compound", ""))
		if got != str(want["id"]):
			return "جای ترکیب %d اشتباه است — ترتیب نسخه را ببین." % (i + 1)
		if int(slot.get("dose", -1)) != int(want["dose"]):
			return "دوز ترکیب %d اشتباه است — سرنخ‌ها را دوباره بخوان." % (i + 1)
	return ""


## Valve ids in the correct opening order (ascending pressure).
static func valve_order() -> Array:
	var ids: Array = VALVES.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(VALVES[a]["pressure"]) < float(VALVES[b]["pressure"]))
	return ids


## Try to open a valve. opened: Array of already-open valve ids.
## Returns {"ok": bool, "reason": String, "expected": String}.
## reason: "ok" | "already" | "wrong_order".
static func valve_try_open(opened: Array, valve_id: String) -> Dictionary:
	if valve_id in opened:
		return {"ok": false, "reason": "already", "expected": ""}
	var order: Array = valve_order()
	for want in order:
		if not (want in opened):
			if valve_id == want:
				return {"ok": true, "reason": "ok", "expected": ""}
			return {"ok": false, "reason": "wrong_order", "expected": str(want)}
	return {"ok": false, "reason": "already", "expected": ""}


## Blur after one failed mix (clamped to 1.0).
static func blur_after_failure(level: float) -> float:
	return minf(level + BLUR_FAILURE_STEP, 1.0)
