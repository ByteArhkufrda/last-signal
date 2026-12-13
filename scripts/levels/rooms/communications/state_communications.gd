extends RefCounted
## Last Signal — communications task states (patch 2).
##
## What the three task objects of the room (the gate-ring panel, the coolant
## panel and the core console) share: the three states they show and the
## colours of their status light. Only constants and static functions live
## here.
##
##   STATE_LOCKED  it cannot be opened yet: the object is dim and its light
##                 is a steady red,
##   STATE_READY   it can be opened now: the light blinks amber,
##   STATE_SOLVED  done: the light is a steady green.
##
## Each object works out its own state from get_state() (panel_communications
## .gd, coolant_communications.gd, core_console_communications.gd): the order
## of the room is the gate panel (it needs the access card), then the coolant
## panel (it needs the gate panel solved and the regulator chip), then the
## core console (it needs both panels solved). The minimap dots read the
## result through `is_active` (done) and `power_restored` (ready).

const STATE_LOCKED := 0
const STATE_READY := 1
const STATE_SOLVED := 2
## One blink of the ready light takes this long (lit for the first half).
const BLINK_PERIOD := 1.0
## Locked: a steady red light.
const LIGHT_OFF_COLOR := Color(0.85, 0.15, 0.15)
## Ready: the light blinks between these two.
const LIGHT_READY_COLOR := Color(1.0, 0.75, 0.25)
const LIGHT_BLINK_OFF_COLOR := Color(0.3, 0.22, 0.08)
## Solved: a steady green light.
const LIGHT_ON_COLOR := Color(0.2, 0.9, 0.3)
## No glow (locked, or the dark half of the ready blink).
const NO_GLOW := Color(0, 0, 0, 0)


## The state of an object that is `solved`, or can be opened now (`ready`).
static func state_of(solved: bool, ready: bool) -> int:
	if solved:
		return STATE_SOLVED
	if ready:
		return STATE_READY
	return STATE_LOCKED


## True in the lit half of the ready blink.
static func blink_is_on(blink_time: float) -> bool:
	return fmod(blink_time, BLINK_PERIOD) < BLINK_PERIOD * 0.5


## The colour of the status light: steady red, blinking amber, steady green.
static func light_color(state: int, blink_time: float) -> Color:
	if state == STATE_SOLVED:
		return LIGHT_ON_COLOR
	if state == STATE_READY:
		return LIGHT_READY_COLOR if blink_is_on(blink_time) else LIGHT_BLINK_OFF_COLOR
	return LIGHT_OFF_COLOR


## The glow around the object: none when locked or in the dark half of the
## blink, amber (ready) or green (solved) otherwise.
static func glow_color(state: int, blink_time: float) -> Color:
	if state == STATE_SOLVED:
		return LIGHT_ON_COLOR
	if state == STATE_READY and blink_is_on(blink_time):
		return LIGHT_READY_COLOR
	return NO_GLOW
