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

signal interacted(node: Node2D)
signal first_read(node: Node2D)

const POPUP_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/popup_communications.tscn")
const CLOSE_TEXT := "بستن"
const TEXT_FONT_SIZE := 13
const TEXT_COLOR := Color(0.85, 0.95, 1.0)
const TEXT_RECT := Rect2(8, 2, 400, 132)
const BUTTON_HALF_WIDTH := 55.0
const BUTTON_HEIGHT := 30.0
## The world is 3x the old room scale: the 16x16 sprite is drawn this much bigger.
const SPRITE_SCALE := 2.0

@export var interact_label: String = "خواندن لاگ خدمه"
## Text the wiring shows in the HUD after `interacted`.
@export var message: String = "لاگ خدمه"
@export var log_title: String = ""
@export_multiline var log_text: String = ""

## True once the log has been opened (it is counted only the first time).
var was_read: bool = false
var popup: CanvasLayer = null
var text_label: Label = null
var close_button: Button = null


func _ready() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite.scale = Vector2.ONE * SPRITE_SCALE


func interact() -> void:
	open_log()


## Opens the popup with the log. False when it is already open.
func open_log() -> bool:
	_ensure_popup()
	if not popup.open(log_title):
		return false
	text_label.text = log_text
	if not was_read:
		was_read = true
		first_read.emit(self)
	interacted.emit(self)
	return true


func set_highlighted(highlighted: bool) -> void:
	modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE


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
