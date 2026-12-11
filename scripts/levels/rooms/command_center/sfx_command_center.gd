extends RefCounted
## Last Signal — command_center sound helper (cc4).
##
## One small, null-safe way for every node of the module (a Control inside a
## popup, a panel, the launcher) to play a sound: it finds the AudioManager
## through group "audio" (the same way the room's wiring and player do) and
## calls play(name). Without an AudioManager (a bare room in a test, a node
## outside the tree) nothing happens and nothing is reported.
##
## Only the sounds the AudioManager already has are used (audio_manager.gd
## is not changed, no sound is made up here). Use it like this:
##   const SFX: GDScript = preload(".../sfx_command_center.gd")
##   SFX.play(self, "click")
##
## Where the room's sounds come from:
##   cables      pick up click, right socket blip, wrong socket error,
##               the burnt cable spark (the spare plug's blip is the
##               ordinary right-socket blip) (cc9)
##   antenna     every step click, the lock bar full beep_s, every
##               interference jolt glitch
##   message     moving the cursor click, right ending blip, wrong ending
##               (a wrong coordinate too) error, holding send beep_s every
##               HOLD_BEEP_TIME, the AI warning blinking glitch (once per
##               WARN_PERIOD), a cut try glitch, letting go early click
##   locked panel error      navigation display glitch
##   send effect a pulse for each ring
##   popups      puzzle_panel_opened / puzzle_panel_closed (the hum)
##   solved      chime, from the room's wiring (not played here)

const AUDIO_GROUP := "audio"
const SOUND_CLICK := "click"
const SOUND_BLIP := "blip"
const SOUND_ERROR := "error"
const SOUND_BEEP := "beep_s"
const SOUND_GLITCH := "glitch"
const SOUND_PULSE := "pulse"
const SOUND_SPARK := "spark"


## The AudioManager of the scene, or null when there is none.
static func audio_of(from: Node) -> Node:
	if from == null or not from.is_inside_tree():
		return null
	return from.get_tree().get_first_node_in_group(AUDIO_GROUP)


## Plays `sound_name` (one of the AudioManager's own names). Does nothing
## without an AudioManager.
static func play(from: Node, sound_name: String) -> void:
	var audio: Node = audio_of(from)
	if audio != null and audio.has_method("play"):
		audio.play(sound_name)


## A puzzle popup opened: the hum of the AudioManager may play.
static func panel_opened(from: Node) -> void:
	var audio: Node = audio_of(from)
	if audio != null and audio.has_method("puzzle_panel_opened"):
		audio.puzzle_panel_opened()


## A puzzle popup closed: the hum pauses when the last one is closed.
static func panel_closed(from: Node) -> void:
	var audio: Node = audio_of(from)
	if audio != null and audio.has_method("puzzle_panel_closed"):
		audio.puzzle_panel_closed()
