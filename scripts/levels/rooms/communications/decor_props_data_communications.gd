extends RefCounted
## Last Signal — communications room decor data (D2: props, light, vault).
##
## Every number of the room's second decor pass lives here, so a tuning
## change never touches the builders (props_decor_communications.gd and
## ambient_communications.gd). Positions are offsets from the room's SPAWN
## and name the CENTRE OF A PROP'S VISIBLE PART (its "footprint"), not the
## centre of its picture: the picture of a locker has empty margins, and
## the placement rules below are about what the player sees.
##
## Sprites: only existing art of the shared sprite folder of the lab
## (assets/sprites/lab); nothing new. Chosen for the mood "home of the AI":
## - entrance (still an ordinary station): closet_emcloset and
##   closet_secure_closet_security_science (lockers), chair_office and
##   chair_office_light (chairs), a small lamp and a warning sign;
## - coolant: portable_atmospherics_canister, ..._canister_nitrogen and
##   ..._pump (the tanks and the pump), small lamps;
## - consoles: computer_rdservercontrol, modular_computer_preset_research,
##   computer_records_security, computer_robotics, camera_directional_north
##   (the camera on the wall), button_door_directional_south (the button),
##   a small red lamp;
## - core and vault: brain_processor_organic, circuitboard_aicore,
##   ai_module_law_core and aicard (the parts of the AI core).
##
## Placement rules (checked by test_rooms_communications.gd):
## - floor props: the centre is on the floor, 40 px or more from every
##   wall and from every gate bar, 60 px or more from every game object
##   (spawn, keycard, panels, chip, consoles, logs, core); the visible part
##   is wholly on the floor and does not touch a bar; props never overlap;
## - wall props (lamps, camera, button, sign): the centre sits in the wall
##   band just outside the floor, turned along the wall; 60 px or more from
##   every game object and 20 px or more from a gate bar;
## - vault props: wholly on the floor of the sealed east lobe.
## Nothing here is solid: the decor adds no collision at all.

## Layers (z_index) of the decor; the floor decor of D1 uses -7 .. -4.
const Z_LINE := -4
const Z_PROP := -3
const Z_GLOW := -2

## Where the core stands (the room's own CORE_OFFSET is pinned equal).
const CORE_OFFSET := Vector2(350, 0)

## The sealed lobe at the east end: its floor starts here (offset from
## SPAWN). It is joined to the hall only by a neck about 14 px wide, which
## the player cannot pass; the decor only dresses it.
const VAULT_MIN_X := 440.0

## Distances the placement rules use (px).
const FLOOR_PROP_WALL_GAP := 40.0
const FLOOR_PROP_GATE_GAP := 40.0
const FLOOR_PROP_OBJECT_GAP := 60.0
const WALL_PROP_GATE_GAP := 20.0
const WALL_PROP_MAX_WALL_DIST := 12.0
const VAULT_PROP_WALL_GAP := 30.0
const PROP_SPACING := 2.0

## Prop picture sizes: art px at 2 world px each (the pixel size of the
## floor tiles); the consoles of the middle zone are 1.5 so that the real
## consoles stay the biggest things there; the brain in the vault is 3.
const PROP_SCALE := 2.0
const SMALL_SCALE := 1.5
const BRAIN_SCALE := 3.0

## Sprite table: key -> [picture size in art px, visible part in art px].
const SPRITES := {
	"closet_emcloset": [Vector2(32, 48), Rect2(8, 12, 15, 35)],
	"closet_secure_closet_security_science": [Vector2(32, 48), Rect2(8, 12, 15, 35)],
	"chair_office": [Vector2(32, 32), Rect2(9, 2, 13, 30)],
	"chair_office_light": [Vector2(32, 32), Rect2(9, 2, 13, 30)],
	"portable_atmospherics_canister": [Vector2(32, 32), Rect2(7, 1, 18, 30)],
	"portable_atmospherics_canister_nitrogen": [Vector2(32, 32), Rect2(7, 1, 18, 30)],
	"portable_atmospherics_pump": [Vector2(32, 32), Rect2(7, 6, 18, 23)],
	"computer_rdservercontrol": [Vector2(32, 32), Rect2(2, 1, 28, 28)],
	"modular_computer_preset_research": [Vector2(32, 32), Rect2(2, 1, 28, 28)],
	"computer_records_security": [Vector2(32, 32), Rect2(2, 1, 28, 28)],
	"computer_robotics": [Vector2(32, 32), Rect2(2, 1, 28, 28)],
	"brain_processor_organic": [Vector2(32, 32), Rect2(2, 8, 26, 16)],
	"circuitboard_aicore": [Vector2(32, 32), Rect2(7, 9, 19, 15)],
	"ai_module_law_core": [Vector2(32, 32), Rect2(7, 10, 19, 13)],
	"aicard": [Vector2(32, 32), Rect2(7, 4, 19, 22)],
	"light_small_directional_north": [Vector2(32, 32), Rect2(4, 0, 24, 4)],
	"sign_warning_secure_area_directional_south": [Vector2(32, 32), Rect2(6, 10, 19, 13)],
	"light_small_directional_south": [Vector2(32, 32), Rect2(4, 28, 24, 4)],
	"camera_directional_north": [Vector2(32, 32), Rect2(23, 0, 8, 11)],
	"button_door_directional_south": [Vector2(32, 32), Rect2(11, 11, 10, 9)],
}

## Tints (sprite modulate): cold blue-grey for the ordinary station,
## turquoise for the coolant, red for the AI.
const TINTS := {
	"cold": Color(0.8, 0.92, 1.05),
	"turq": Color(0.55, 1.15, 1.2),
	"red": Color(1.2, 0.7, 0.72),
}

## Light colours (glows, lines, gate lights).
const LIGHT_COLORS := {
	"cold": Color(0.35, 0.6, 1.0),
	"turq": Color(0.1, 0.9, 0.95),
	"red": Color(1.0, 0.15, 0.1),
}

## Prop rows: [id, sprite key, offset of the footprint centre from SPAWN,
## picture scale, tint key, rotation in degrees (wall props follow the wall)].
const FLOOR_PROPS := [
	["Z1Locker1", "closet_emcloset", Vector2(-38, -131), 2.0, "cold", 0.0],
	["Z1Locker2", "closet_secure_closet_security_science", Vector2(-4, -131), 2.0, "cold", 0.0],
	["Z1Locker3", "closet_emcloset", Vector2(-38, 64), 2.0, "cold", 0.0],
	["Z1Chair1", "chair_office", Vector2(-4, -61), 2.0, "cold", 0.0],
	["Z1Chair2", "chair_office_light", Vector2(-10, 176), 2.0, "cold", 0.0],
	["Z2Tank2", "portable_atmospherics_canister", Vector2(127, -91), 2.0, "turq", 0.0],
	["Z2Tank3", "portable_atmospherics_canister_nitrogen", Vector2(127, 94), 2.0, "turq", 0.0],
	["Z2Pump", "portable_atmospherics_pump", Vector2(127, 259), 2.0, "turq", 0.0],
	["Z3Console1", "computer_rdservercontrol", Vector2(231, -246), 1.5, "cold", 0.0],
	["Z3Console2", "modular_computer_preset_research", Vector2(231, -176), 1.5, "cold", 0.0],
	["Z3Console3", "computer_records_security", Vector2(231, 206), 1.5, "cold", 0.0],
	["Z3Console4", "computer_robotics", Vector2(231, 269), 1.5, "cold", 0.0],
	["CoreBrain", "brain_processor_organic", Vector2(350, -66), 2.0, "red", 0.0],
	["CoreBoard", "circuitboard_aicore", Vector2(350, 66), 2.0, "red", 0.0],
	["CoreLaw1", "ai_module_law_core", Vector2(332, -149), 2.0, "red", 0.0],
	["CoreCard1", "aicard", Vector2(369, -111), 2.0, "red", 0.0],
	["CoreLaw2", "ai_module_law_core", Vector2(332, 154), 2.0, "red", 0.0],
	["CoreCard2", "aicard", Vector2(371, 116), 2.0, "red", 0.0],
]

const WALL_PROPS := [
	["Z1Lamp", "light_small_directional_north", Vector2(40, -269), 2.0, "red", 0.0],
	["Z1Sign", "sign_warning_secure_area_directional_south", Vector2(40, 302), 2.0, "cold", 0.0],
	["Z2LampN", "light_small_directional_north", Vector2(122, -301), 2.0, "turq", -50.2],
	["Z2LampS", "light_small_directional_south", Vector2(123, 325), 2.0, "turq", 47.9],
	["Z3Camera", "camera_directional_north", Vector2(216, -327), 2.0, "cold", 23.4],
	["Z3LampN", "light_small_directional_north", Vector2(254, -309), 2.0, "red", 23.4],
	["Z3Button", "button_door_directional_south", Vector2(233, 341), 2.0, "cold", -13.0],
	["CoreLampN", "light_small_directional_north", Vector2(348, -268), 2.0, "red", 23.4],
	["CoreLampS", "light_small_directional_south", Vector2(349, 293), 2.0, "red", -31.0],
	["VaultLampN", "light_small_directional_north", Vector2(492, -126), 2.0, "red", 23.2],
	["VaultLampS", "light_small_directional_south", Vector2(516, 138), 2.0, "red", -22.4],
]

const VAULT_PROPS := [
	["VaultBrain", "brain_processor_organic", Vector2(512, 12), 3.0, "red", 0.0],
	["VaultCard1", "aicard", Vector2(468, 68), 2.0, "red", 0.0],
	["VaultCard2", "aicard", Vector2(548, 68), 2.0, "red", 0.0],
	["VaultLaw1", "ai_module_law_core", Vector2(468, -46), 2.0, "red", 0.0],
	["VaultLaw2", "ai_module_law_core", Vector2(548, -46), 2.0, "red", 0.0],
	["VaultBoard1", "circuitboard_aicore", Vector2(508, -64), 2.0, "red", 0.0],
	["VaultBoard2", "circuitboard_aicore", Vector2(508, 90), 2.0, "red", 0.0],
]

## Glow rows: [id, offset, radius px, light colour key, mode, strength].
## Modes: "static", "slow" (a calm swell), "flicker" (the emergency lamp),
## "beat" (the core's two close beats, then a pause). Glows are additive,
## so they only brighten.
const GLOWS := [
	["Z1Lamp", Vector2(40, -255), 80.0, "red", "flicker", 0.6],
	["Z2Coolant", Vector2(127, -6), 70.0, "turq", "slow", 0.35],
	["Z2Tank2", Vector2(127, -91), 56.0, "turq", "slow", 0.3],
	["Z2Tank3", Vector2(127, 94), 56.0, "turq", "slow", 0.3],
	["Z2Pump", Vector2(127, 259), 56.0, "turq", "slow", 0.3],
	["Z2LampN", Vector2(134, -291), 60.0, "turq", "slow", 0.45],
	["Z2LampS", Vector2(135, 314), 60.0, "turq", "slow", 0.45],
	["Z3Console1", Vector2(231, -246), 44.0, "cold", "static", 0.3],
	["Z3Console2", Vector2(231, -176), 44.0, "cold", "static", 0.3],
	["Z3Console3", Vector2(231, 206), 44.0, "cold", "static", 0.3],
	["Z3Console4", Vector2(231, 269), 44.0, "cold", "static", 0.3],
	["Z3Lamp", Vector2(248, -294), 70.0, "red", "slow", 0.5],
	["CoreLampN", Vector2(342, -253), 70.0, "red", "beat", 0.5],
	["CoreLampS", Vector2(341, 279), 70.0, "red", "beat", 0.5],
	["Core", Vector2(350, 0), 110.0, "red", "beat", 0.55],
	["VaultBrain", Vector2(512, 12), 130.0, "red", "beat", 0.6],
	["VaultLampN", Vector2(486, -111), 70.0, "red", "beat", 0.5],
	["VaultLampS", Vector2(510, 123), 70.0, "red", "beat", 0.5],
]

## Steam emitters: [id, offset of the top of a tank / the pump].
const STEAM := [
	["Z2Steam1", Vector2(127, -118)],
	["Z2Steam2", Vector2(127, 66)],
	["Z2Steam3", Vector2(127, 238)],
]

## Floor lines (pipes and cables), each drawn dark with a lit core:
## [id, points as offsets, dark width, core width, light colour key, mode].
const FLOOR_LINES := [
	["CoolantMain", [Vector2(127, -238), Vector2(127, 272)], 8.0, 3.0, "turq", "slow"],
	["ConsoleTrunk", [Vector2(231, -264), Vector2(231, 284)], 6.0, 2.0, "cold", "static"],
	["CoreCable_CoreBrain", [Vector2(350, -30), Vector2(350, -66)], 6.0, 2.0, "red", "beat"],
	["CoreCable_CoreBoard", [Vector2(350, 30), Vector2(350, 66)], 6.0, 2.0, "red", "beat"],
	["CoreCable_CoreLaw1", [Vector2(346, -30), Vector2(332, -149)], 6.0, 2.0, "red", "beat"],
	["CoreCable_CoreCard1", [Vector2(355, -30), Vector2(369, -111)], 6.0, 2.0, "red", "beat"],
	["CoreCable_CoreLaw2", [Vector2(347, 30), Vector2(332, 154)], 6.0, 2.0, "red", "beat"],
	["CoreCable_CoreCard2", [Vector2(355, 30), Vector2(371, 116)], 6.0, 2.0, "red", "beat"],
	["VaultCable_VaultLaw1", [Vector2(512, 12), Vector2(468, -46)], 7.0, 3.0, "red", "beat"],
	["VaultCable_VaultLaw2", [Vector2(512, 12), Vector2(548, -46)], 7.0, 3.0, "red", "beat"],
	["VaultCable_VaultCard1", [Vector2(512, 12), Vector2(468, 68)], 7.0, 3.0, "red", "beat"],
	["VaultCable_VaultCard2", [Vector2(512, 12), Vector2(548, 68)], 7.0, 3.0, "red", "beat"],
	["VaultCable_VaultBoard1", [Vector2(512, 12), Vector2(508, -64)], 7.0, 3.0, "red", "beat"],
	["VaultCable_VaultBoard2", [Vector2(512, 12), Vector2(508, 90)], 7.0, 3.0, "red", "beat"],
	["VaultFeed", [Vector2(472, 12), Vector2(440, 12)], 9.0, 4.0, "red", "beat"],
]

## Steam: coded particles rising from the tanks and the pump.
const STEAM_AMOUNT := 12
const STEAM_LIFETIME := 2.2
const STEAM_SPEED_MIN := 10.0
const STEAM_SPEED_MAX := 18.0
const STEAM_SIZE_MIN := 3.0
const STEAM_SIZE_MAX := 6.0
const STEAM_SPREAD := 35.0
const STEAM_RADIUS := 6.0
const STEAM_COLOR := Color(0.75, 0.95, 1.0, 0.35)

## Wall pipes of the coolant zone: along every wall segment whose middle
## lies in this range of x (offsets from SPAWN), in the outer part of the
## wall band; a dark pipe with a turquoise core.
const PIPE_RANGE := Vector2(86.0, 172.0)
const PIPE_BAND_FRACTION := 0.85
const PIPE_DARK_WIDTH := 7.0
const PIPE_CORE_WIDTH := 3.0
const PIPE_DARK_COLOR := Color(0.04, 0.06, 0.08)
const PIPE_MODE := "slow"
const PIPE_COLOR_KEY := "turq"
const PIPE_MIN_SEGMENT := 8.0

## The dark body and the lit core of every floor line.
const CABLE_DARK_COLOR := Color(0.04, 0.05, 0.07)
const CABLE_CORE_ALPHA := 0.85

## Floor rings around the core (a ring floor): radii in px, the number of
## short ticks between the two rings, and their colour.
const RING_RADII := [38.0, 52.0]
const RING_TICKS := 16
const RING_POINTS := 48
const RING_WIDTH := 2.0
const RING_ALPHA := 0.75
const RING_COLOR_KEY := "red"

## Light lines beside the gate bars: a thin sharp line and a wide faint
## one on each side of a bar, on the floor only; they dim when the gate
## opens.
const GATE_NODE_NAMES := ["Gate", "Gate2", "Gate3"]
const GATE_LIGHT_COLOR_KEYS := ["turq", "turq", "red"]
const GATE_LIGHT_GAP := 6.0
const GATE_LIGHT_END_INSET := 8.0
const GATE_LIGHT_WIDTH := 2.0
const GATE_LIGHT_WIDE_WIDTH := 7.0
const GATE_LIGHT_WIDE_ALPHA := 0.2
const GATE_LIGHT_OPEN_LEVEL := 0.15
const GATE_LIGHT_FADE_SPEED := 2.0
const GATE_LIGHT_MODE := "slow"

## Glow picture: one soft radial picture made in code and shared.
const GLOW_TEXTURE_SIZE := 128
const GLOW_MID_ALPHA := 0.3
const GLOW_MID_STOP := 0.45

## Glow modes (see glow_level()).
const FLICKER_RATE_A := 5.3
const FLICKER_RATE_B := 13.1
const SLOW_RATE := 1.4
const BEAT_FLOOR := 0.35

## Ambient light: a very soft red/turquoise wash over the whole screen that
## swells with the core's two close beats; its colour follows how far the
## player has come (blue-grey -> turquoise -> red). Additive, one layer.
const AMBIENT_LAYER := 1
const AMBIENT_BASE_ALPHA := 0.012
const AMBIENT_PULSE_ALPHA := 0.05
const AMBIENT_FOLLOW_SPEED := 0.8
const AMBIENT_STOPS := [
	[0.0, Color(0.35, 0.5, 0.75)],
	[0.4, Color(0.1, 0.75, 0.8)],
	[0.75, Color(0.7, 0.3, 0.35)],
	[1.0, Color(0.95, 0.1, 0.1)],
]

## Shutdown: when the player touches the core the room's heartbeat lights
## (the ambient wash and every light in "beat" mode) first calm down (the
## swell shrinks to nothing in SHUTDOWN_CALM_TIME seconds), then fade out
## completely in SHUTDOWN_FADE_TIME seconds. Other lamps (slow, flicker,
## static) are station lights, not the AI's pulse: they stay as they are.
const SHUTDOWN_CALM_TIME := 1.5
const SHUTDOWN_FADE_TIME := 3.0
## The red AI parts (brains, boards, law modules, cards) around the core and
## in the vault turn this dark, as the lights fade out. The core's dead
## casing (core_communications.gd) is the same cold dark.
const SHUTDOWN_DARK_SPRITES := ["brain_processor_organic", "circuitboard_aicore", "ai_module_law_core", "aicard"]
const SHUTDOWN_DARK_TINT := Color(0.2, 0.21, 0.25)

## Vignette: the dark edge of the screen (one full-screen rectangle with a
## small shader written in the builder).
const VIGNETTE_STRENGTH := 0.6
const VIGNETTE_INNER := 0.55
const VIGNETTE_OUTER := 1.2
const VIGNETTE_COLOR := Color(0.0, 0.01, 0.03)


## The picture of a sprite sits so that the CENTRE OF ITS VISIBLE PART is
## on `anchor` (turned by `rot_deg` around that point).
static func sprite_position(sprite_key: String, anchor: Vector2, scale: float, rot_deg: float) -> Vector2:
	var meta: Array = SPRITES[sprite_key]
	var size: Vector2 = meta[0]
	var foot: Rect2 = meta[1]
	var rel: Vector2 = (foot.position + foot.size * 0.5 - size * 0.5) * scale
	return anchor - rel.rotated(deg_to_rad(rot_deg))


## The visible part of a prop whose footprint centre is `anchor` (not
## turned): used by the placement rules.
static func foot_rect(sprite_key: String, anchor: Vector2, scale: float) -> Rect2:
	var meta: Array = SPRITES[sprite_key]
	var foot: Rect2 = meta[1]
	var size: Vector2 = foot.size * scale
	return Rect2(anchor - size * 0.5, size)


## How bright a glow is at time t (0..1); `beat` is the core's pulse.
static func glow_level(mode: String, t: float, beat: float) -> float:
	match mode:
		"flicker":
			return clampf(0.75 + 0.2 * sin(t * FLICKER_RATE_A) + 0.15 * sin(t * FLICKER_RATE_B), 0.3, 1.0)
		"slow":
			return 0.7 + 0.3 * sin(t * SLOW_RATE)
		"beat":
			return BEAT_FLOOR + (1.0 - BEAT_FLOOR) * clampf(beat, 0.0, 1.0)
	return 1.0


## How much of the heartbeat is left `since` seconds after the shutdown:
## 1 (all of it) before the shutdown (since < 0), down to 0 once calm.
static func shutdown_calm(since: float) -> float:
	if since < 0.0:
		return 1.0
	return 1.0 - clampf(since / SHUTDOWN_CALM_TIME, 0.0, 1.0)


## How much of the heartbeat lights is left `since` seconds after the
## shutdown: 1 until the beat has calmed, then down to 0 (off).
static func shutdown_fade(since: float) -> float:
	if since < 0.0:
		return 1.0
	return 1.0 - clampf((since - SHUTDOWN_CALM_TIME) / SHUTDOWN_FADE_TIME, 0.0, 1.0)
