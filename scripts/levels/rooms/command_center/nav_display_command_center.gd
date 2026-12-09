extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center navigation display (story object, cc2).
##
## Not a puzzle: it only speaks. Pressing E shows the message the ship's AI
## left on this screen before it was shut down, cut off at the end. The AI
## is cold and flat, nothing like the technician's message. The display is
## in group "interactable" only: it is not counted as a puzzle and it does
## not depend on the puzzles. It has no state: the screen is always the same
## (cc3: drawn by look_command_center.gd, KIND_NAV).

const LABEL_TEXT := "نمایشگر ناوبری"
## The AI's last message: it warns against sending the emergency message
## and is cut off.
const AI_MESSAGE := "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن. [قطع شد]"


func _init() -> void:
	interact_label = LABEL_TEXT
	has_light = false
	look_kind = LOOK_SCRIPT.KIND_NAV


## Shows the AI's cut-off message.
func interact() -> void:
	_say(AI_MESSAGE)
	SFX.play(self, SFX.SOUND_GLITCH)

