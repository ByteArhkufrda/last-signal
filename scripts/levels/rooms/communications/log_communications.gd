extends Node2D
## Last Signal — communications crew log (port step 3).
## Ported from the core_chamber branch; the logic is unchanged.
##
## A readable log on the floor of the room: E opens the shared popup base
## with the log's title and its few lines of Persian text, and a "close"
## button (Esc also closes). It is only story: it gives no clue and needs
## no solving. Reading a log for the first time emits `first_read` (the
## room counts it); reading it again never counts twice.
##
## Same interactable interface as the other props: group "interactable",
## interact_label / interact() / set_highlighted(), and an `interacted`
## signal with `message` for the wiring's HUD message. The title and text
## are set by the room (communications.gd keeps the texts).
##
## Patch 11: the end of each log carries one practical tip for the task of
## its zone, in the crew's own voice (the story part is unchanged and says
## nothing of the ending). The text must stay inside its rect: it is shown
## at TEXT_FONT_SIZE, or at TEXT_MIN_FONT_SIZE when it would not fit at the
## larger size (fit_font_size), and the label clips whatever is left over.

signal interacted(node: Node2D)
signal first_read(node: Node2D)

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/popup_communications.tscn")
const CLOSE_TEXT := "بستن"
const TEXT_FONT_SIZE := 13
## The smaller size the text falls back to when it does not fit at TEXT_FONT_SIZE.
const TEXT_MIN_FONT_SIZE := 12
const TEXT_COLOR := Color(0.85, 0.95, 1.0)
## Inside the popup's 416 x 180 content area, above the close button (which
## starts at y = 146).
const TEXT_RECT := Rect2(8, 2, 400, 140)
const BUTTON_HALF_WIDTH := 55.0
const BUTTON_HEIGHT := 30.0
## The look (patch 2): a small datapad drawn with _draw, bright while unread
## and dimmer once read; no picture. About 22 x 28 px around the origin.
const PAD_RECT := Rect2(-9, -12, 18, 24)
const PAD_SCREEN_RECT := Rect2(-7, -10, 14, 16)
const PAD_SHADOW_RECT := Rect2(-11, 11, 22, 4)
const PAD_BUTTON_CENTER := Vector2(0, 9.2)
const PAD_LINE_FROM_X := -5.0
const PAD_LINE_TOP := -8.0
const PAD_LINE_STEP := 3.5
const PAD_LINE_LENGTHS := [10.0, 7.0, 10.0, 4.0]
const PAD_READ_DIM := 0.45
const PAD_BODY_COLOR := Color(0.12, 0.17, 0.2)
const PAD_EDGE_COLOR := Color(0.35, 0.6, 0.55)
const PAD_SCREEN_COLOR := Color(0.03, 0.08, 0.08)
const PAD_LINE_COLOR := Color(0.6, 1.0, 0.8)
const PAD_SHADOW_COLOR := Color(0, 0, 0, 0.3)

@export var interact_label: String = "خواندن لاگ خدمه"
## Text the wiring shows in the HUD after `interacted`.
@export var message: String = "لاگ خدمه"
@export var log_title: String = ""
@export_multiline var log_text: String = ""

## True once the log has been opened (it is counted only the first time).
var was_read: bool = false
## How many times the datapad asked to be drawn again (the tests read it).
var redraw_count: int = 0
var popup: CanvasLayer = null
var text_label: Label = null
var close_button: Button = null


func interact() -> void:
	open_log()


## Opens the popup with the log. False when it is already open.
func open_log() -> bool:
	_ensure_popup()
	if not popup.open(log_title):
		return false
	text_label.text = log_text
	text_label.add_theme_font_size_override("font_size", fit_font_size(log_text, text_label.get_theme_font("font")))
	if not was_read:
		was_read = true
		_request_redraw()
		first_read.emit(self)
	interacted.emit(self)
	return true


func set_highlighted(highlighted: bool) -> void:
	modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE


## The colour of the text lines on the datapad's screen: bright while the log
## is unread, dimmer once it is read. Pure helper.
static func pad_line_color(read: bool) -> Color:
	if not read:
		return PAD_LINE_COLOR
	return Color(PAD_LINE_COLOR.r * PAD_READ_DIM, PAD_LINE_COLOR.g * PAD_READ_DIM, PAD_LINE_COLOR.b * PAD_READ_DIM, 1.0)


## True when `text` fits `width` x `height` in `font` at `font_size` (wrapped
## at `width`). Without a font there is nothing to measure: true. Pure helper.
static func text_fits(text: String, font: Font, font_size: int, width: float, height: float) -> bool:
	if font == null:
		return true
	var measured: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size)
	return measured.y <= height


## The font size the log's text is shown at: TEXT_FONT_SIZE, or
## TEXT_MIN_FONT_SIZE when it does not fit TEXT_RECT at the larger size.
static func fit_font_size(text: String, font: Font) -> int:
	if text_fits(text, font, TEXT_FONT_SIZE, TEXT_RECT.size.x, TEXT_RECT.size.y):
		return TEXT_FONT_SIZE
	return TEXT_MIN_FONT_SIZE


func _request_redraw() -> void:
	redraw_count += 1
	queue_redraw()


func _draw() -> void:
	draw_rect(PAD_SHADOW_RECT, PAD_SHADOW_COLOR)
	draw_rect(PAD_RECT, PAD_BODY_COLOR)
	draw_rect(PAD_RECT, PAD_EDGE_COLOR, false, 1.5)
	draw_rect(PAD_SCREEN_RECT, PAD_SCREEN_COLOR)
	var line_color: Color = pad_line_color(was_read)
	for i in PAD_LINE_LENGTHS.size():
		var y: float = PAD_LINE_TOP + PAD_LINE_STEP * float(i)
		draw_line(Vector2(PAD_LINE_FROM_X, y), Vector2(PAD_LINE_FROM_X + float(PAD_LINE_LENGTHS[i]), y), line_color, 1.0)
	draw_circle(PAD_BUTTON_CENTER, 1.4, PAD_EDGE_COLOR)


func _ensure_popup() -> void:
	if popup != null:
		return
	popup = POPUP_SCENE.instantiate()
	add_child(popup)
	text_label = Label.new()
	text_label.name = "LogText"
	text_label.text_direction = Control.TEXT_DIRECTION_RTL
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.clip_text = true
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	text_label.add_theme_color_override("font_color", TEXT_COLOR)
	popup.content.add_child(text_label)
	text_label.position = TEXT_RECT.position
	text_label.size = TEXT_RECT.size
	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = CLOSE_TEXT
	close_button.text_direction = Control.TEXT_DIRECTION_RTL
	popup.content.add_child(close_button)
	close_button.anchor_left = 0.5
	close_button.anchor_right = 0.5
	close_button.anchor_top = 1.0
	close_button.anchor_bottom = 1.0
	close_button.offset_left = -BUTTON_HALF_WIDTH
	close_button.offset_right = BUTTON_HALF_WIDTH
	close_button.offset_top = -BUTTON_HEIGHT - 4.0
	close_button.offset_bottom = -4.0
	close_button.pressed.connect(func() -> void: popup.close())
