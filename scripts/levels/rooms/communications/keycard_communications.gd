extends Node2D
## Last Signal — communications keycard pickup (port step 1).
##
## Simulates the access card of the gate panel: a card lying in the room.
## Later it is replaced by the laboratory keycard that comes from a
## teammate's inventory; the panel only asks the player's inventory for
## REQUIRED_ITEM, so nothing else changes then.
##
## Same pickup contract as the other rooms' pickups: group "interactable",
## interact_label / interact() / set_highlighted(), signal `collected`
## (the wiring adds item_id to the inventory); frees itself on pickup.
## Drawn with _draw (a small coded card), no art.

signal collected(pickup: Node2D)

const CARD_SIZE := Vector2(12, 8)
## The world is 3x the old room scale: the card is drawn this much bigger.
const CARD_SCALE := 2.0
const CARD_COLOR := Color(0.95, 0.8, 0.25)
const STRIPE_COLOR := Color(0.25, 0.2, 0.1)
const CHIP_COLOR := Color(0.75, 0.55, 0.1)

@export var item_id: String = "keycard"
@export var display_name: String = "کارت دسترسی"
@export var interact_label: String = "برداشتن کارت دسترسی"
@export var amount: int = 1
@export var battery_restore: float = 0.0

var highlighted: bool = false


func interact() -> void:
	collected.emit(self)
	queue_free()


func set_highlighted(value: bool) -> void:
	highlighted = value
	modulate = Color(1.5, 1.4, 0.7) if value else Color.WHITE
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * CARD_SCALE)
	var r := Rect2(-CARD_SIZE * 0.5, CARD_SIZE)
	draw_rect(r, CARD_COLOR)
	draw_rect(r, STRIPE_COLOR, false, 1.0)
	draw_rect(Rect2(r.position + Vector2(1, 2), Vector2(CARD_SIZE.x - 2, 1.5)), STRIPE_COLOR)
	draw_rect(Rect2(r.position + Vector2(2, 5), Vector2(3, 2)), CHIP_COLOR)
