extends Node2D
## Last Signal — communications hidden regulator chip (port step 2).
## Ported from the core_chamber branch; the logic is unchanged.
##
## A hidden pickup: invisible and outside the group "interactable" until a
## radar pulse (Q) reveals it; from then on E collects it like a normal
## pickup. The room's own radar pulse reveals nodes of the group "hidden"
## by calling reveal() (distance + line of sight), the wiring connects
## `revealed` to the HUD message and `collected` to the inventory.
##
## Same contract as the other rooms' hidden objects (group "hidden",
## is_revealed, reveal(), signals revealed / collected, item_id,
## display_name, amount, battery_restore); the shape is drawn with _draw,
## so no art is needed.

signal revealed(obj: Node2D)
signal collected(pickup: Node2D)

const CHIP_SIZE := Vector2(12, 12)
const PIN_LENGTH := 3.0
## The world is 3x the old room scale: the chip is drawn this much bigger.
const CHIP_SCALE := 2.0
const BODY_COLOR := Color(0.12, 0.35, 0.3)
const BODY_EDGE_COLOR := Color(0.4, 0.9, 0.8)
const PIN_COLOR := Color(0.85, 0.75, 0.3)
const DOT_COLOR := Color(0.4, 0.9, 0.8)

@export var item_id: String = "coolant_chip"
@export var display_name: String = "تراشه‌ی خنک‌کننده"
@export var interact_label: String = "برداشتن تراشه‌ی خنک‌کننده"
@export var message: String = "تراشه‌ی تنظیم‌کننده پیدا شد!"
@export var amount: int = 1
@export var battery_restore: float = 0.0

var is_revealed: bool = false
var highlighted: bool = false


func _ready() -> void:
	visible = false


func reveal() -> void:
	if is_revealed:
		return
	is_revealed = true
	visible = true
	add_to_group("interactable")
	revealed.emit(self)


func interact() -> void:
	collected.emit(self)
	queue_free()


func set_highlighted(value: bool) -> void:
	highlighted = value
	modulate = Color(1.5, 1.4, 0.7) if value else Color.WHITE
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * CHIP_SCALE)
	var half: Vector2 = CHIP_SIZE * 0.5
	for n in 3:
		var y: float = -half.y + 2.5 + float(n) * 3.5
		draw_line(Vector2(-half.x - PIN_LENGTH, y), Vector2(-half.x, y), PIN_COLOR, 1.5)
		draw_line(Vector2(half.x, y), Vector2(half.x + PIN_LENGTH, y), PIN_COLOR, 1.5)
	var body := Rect2(-half, CHIP_SIZE)
	draw_rect(body, BODY_COLOR)
	draw_rect(body, BODY_EDGE_COLOR, false, 1.0)
	draw_circle(Vector2(-half.x + 3.0, -half.y + 3.0), 1.2, DOT_COLOR)
