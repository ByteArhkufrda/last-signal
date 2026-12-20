extends RefCounted
## Last Signal — communications difficulty (patch 12).
##
## Three levels (easy, normal, hard) that multiply the time, temperature and
## disruption constants at the top of the three task scripts. NORMAL multiplies
## everything by exactly 1.0 (and the warning floor below never lifts a
## constant that is already above it), so the normal level is the constants as
## they are written there. The task scripts keep their constants: they ask this
## file for the scaled value (scaled_time, warn_time, heat, scaled_count,
## window) each time a session or a start state is built.
##
## The level is one static value: it lives as long as the game runs (a new
## launch starts on NORMAL), is set from the destiny board's difficulty page
## (mission_communications.gd) and is read when a popup opens (the timers) or a
## task starts fresh (the shuffle). A puzzle that is half done is not shuffled
## again when the level changes. No class_name: task code reaches this file
## through a preload const.
##
## What each scale multiplies:
##   TIME_SCALES    the AI's first delay and its interval (rings, pipes, beat)
##                  and, through warn_time(), the length of its warnings
##   HEAT_SCALES    how fast the coolant temperature rises, and the heat of
##                  each AI turn (pipes)
##   MESS_SCALES    the size of the mess: the rings' scramble moves, and how
##                  long the beat's guide stays hidden
##   WINDOW_SCALES  the beat's timing window of each round (the error margin)
## Pipes has no shuffle constant of its own (its grid is carved from a seed), so
## its disruption is the heat and the AI's rhythm.

const EASY := 0
const NORMAL := 1
const HARD := 2
const COUNT := 3
const NAMES := ["آسان", "عادی", "سخت"]
const TIME_SCALES := [1.5, 1.0, 0.7]
const HEAT_SCALES := [0.6, 1.0, 1.5]
const MESS_SCALES := [0.6, 1.0, 1.5]
const WINDOW_SCALES := [1.2, 1.0, 0.8]
## A warning never gets shorter than this (so the player can still react),
## unless the constant itself is shorter.
const MIN_WARN_TIME := 0.9

static var level: int = NORMAL


static func set_level(value: int) -> void:
	level = clampi(value, 0, COUNT - 1)


static func get_level() -> int:
	return level


static func level_name(value: int) -> String:
	return str(NAMES[clampi(value, 0, COUNT - 1)])


static func time_scale() -> float:
	return float(TIME_SCALES[level])


static func heat_scale() -> float:
	return float(HEAT_SCALES[level])


static func mess_scale() -> float:
	return float(MESS_SCALES[level])


static func window_scale() -> float:
	return float(WINDOW_SCALES[level])


## A delay or an interval of the AI (seconds).
static func scaled_time(base: float) -> float:
	return base * time_scale()


## A warning time (seconds): scaled, but not below MIN_WARN_TIME (and never
## above what it was, on a level that stretches it).
static func warn_time(base: float) -> float:
	var scaled: float = base * time_scale()
	if scaled >= base:
		return scaled
	return minf(base, maxf(scaled, MIN_WARN_TIME))


## A temperature constant (rise per second, heat of an AI turn).
static func heat(base: float) -> float:
	return base * heat_scale()


## A duration that grows with the mess (seconds).
static func scaled_mess(base: float) -> float:
	return base * mess_scale()


## A number of shuffle moves: scaled, rounded, at least 1.
static func scaled_count(base: int) -> int:
	return maxi(1, roundi(float(base) * mess_scale()))


## A timing window of the beat (seconds).
static func window(base: float) -> float:
	return base * window_scale()
