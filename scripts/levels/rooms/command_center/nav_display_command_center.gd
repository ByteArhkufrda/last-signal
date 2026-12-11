extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center navigation display (story object, cc2; cc6).
##
## Not a puzzle: it only speaks. Pressing E shows two things: the last
## message the ship's AI left on this screen before it was shut down (cut
## off at the end; the AI is cold and flat, nothing like the technician's
## message) and, on a line of its own, the ship's position as a coordinate
## code like «۴۷-۱۳». The player can press E again any time.
##
## The code is shown through STYLE.ltr() (cc8): after Persian letters the
## digits would otherwise swap their two halves. `sector_code` itself is
## plain text.
##
## The code is the answer to the second row of the emergency message
## (compose_command_center.gd): the message console reads `sector_code` from
## this node (its sibling named "NavDisplay"). The code is drawn once, when
## the node is made (roll() with a seed gives the same code every time).
## The display is in group "interactable" only: it is not counted as a
## puzzle and it does not depend on the puzzles (cc3: drawn by
## look_command_center.gd, KIND_NAV).

const STYLE: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")

const LABEL_TEXT := "نمایشگر ناوبری"
## Introduces the AI's last message.
const AI_TITLE := "آخرین پیام ثبت‌شده‌ی هوش مصنوعی:"
## The AI's last message: it warns against sending the emergency message
## and is cut off.
const AI_MESSAGE := "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن. [قطع شد]"
## The start of the line with the code (the code follows after a space).
const POSITION_TEXT := "موقعیت سفینه:"
## Each half of the code is a number from CODE_MIN to CODE_MAX.
const CODE_MIN := 10
const CODE_MAX := 99

## The ship's position, e.g. «۴۷-۱۳» (Persian digits).
var sector_code: String = ""


func _init() -> void:
	interact_label = LABEL_TEXT
	has_light = false
	look_kind = LOOK_SCRIPT.KIND_NAV
	roll()


## Draws a new code and returns it. seed_value 0 = random; the same seed
## always gives the same code.
func roll(seed_value: int = 0) -> String:
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	var first: int = rng.randi_range(CODE_MIN, CODE_MAX)
	var second: int = rng.randi_range(CODE_MIN, CODE_MAX)
	sector_code = "%s-%s" % [STYLE.fa(first), STYLE.fa(second)]
	return sector_code


## The text E shows: the AI's last message, then the position on its own
## line.
func display_text() -> String:
	return "%s\n%s\n%s %s" % [AI_TITLE, AI_MESSAGE, POSITION_TEXT, STYLE.ltr(sector_code)]


## Shows the AI's cut-off message and the ship's position.
func interact() -> void:
	_say(display_text())
	SFX.play(self, SFX.SOUND_GLITCH)
