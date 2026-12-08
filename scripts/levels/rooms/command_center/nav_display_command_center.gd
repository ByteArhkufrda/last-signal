extends "res://scripts/levels/rooms/command_center/panel_command_center.gd"
## Last Signal — command_center navigation display (story object, cc2).
##
## Not a puzzle: it only speaks. Pressing E shows the message the ship's AI
## left on this screen before it was shut down, cut off at the end. The AI
## is cold and flat, nothing like the technician's message. The display is
## in group "interactable" only: it is not counted as a puzzle and it does
## not depend on the puzzles.

const SCREEN_RECT := Rect2(-30, -20, 60, 40)
const FRAME_COLOR := Color(0.45, 0.6, 0.7, 0.9)
const SCREEN_COLOR := Color(0.03, 0.06, 0.09)
const LINE_COLOR := Color(0.35, 0.5, 0.6, 0.55)
const LINE_COUNT := 4
const LABEL_TEXT := "نمایشگر ناوبری"
## The AI's last message: it warns against sending the emergency message
## and is cut off.
const AI_MESSAGE := "اگر می‌خواهی انسان‌ها در امان بمانند، پیام را ارسال نکن. [قطع شد]"


func _init() -> void:
	interact_label = LABEL_TEXT
	has_light = false


## Shows the AI's cut-off message.
func interact() -> void:
	_say(AI_MESSAGE)


func _draw() -> void:
	draw_rect(SCREEN_RECT, SCREEN_COLOR)
	draw_rect(SCREEN_RECT, FRAME_COLOR, false, 2.0)
	var step: float = SCREEN_RECT.size.y / float(LINE_COUNT + 1)
	for i in LINE_COUNT:
		var y: float = SCREEN_RECT.position.y + step * float(i + 1)
		draw_line(Vector2(SCREEN_RECT.position.x + 8.0, y), Vector2(SCREEN_RECT.end.x - 8.0 - 6.0 * float(i), y), LINE_COLOR, 2.0)
