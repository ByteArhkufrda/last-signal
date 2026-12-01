extends Node2D
## Room-local copy of scripts/interaction/lab_chip.gd (no class_name).
## Same interactable interface as MedbayNote (group "interactable",
## ORION lab puzzle 2 — a readable data chip on the server-room wall.
##
## Same interactable interface as MedbayNote (group "interactable",
## interact_label, interact() emits `interacted`, set_highlighted):
## the player reads it with E. The mission controller connects the
## signal to record the chip as read, show the log and play that
## chip's sound pattern. The visual is code-drawn (a small 12x10
## chip in the chip's colour — the lab grid is 14.4 px, so the
## medbay note's 28x20 board would overlap its neighbours).

signal interacted(chip: Node2D)

@export var chip_id: String = ""
@export var interact_label: String = "خواندن تراشه"
@export var message: String = ""
@export var board_color: Color = Color(0.6, 0.4, 0.9)

var use_count: int = 0

var _sprite: Polygon2D


func _ready() -> void:
	add_to_group("interactable")
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2(-6, -5), Vector2(6, -5), Vector2(6, 5), Vector2(-6, 5)])
	bg.color = board_color
	add_child(bg)
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([Vector2(-6, -5), Vector2(6, -5), Vector2(6, -2), Vector2(-6, -2)])
	frame.color = Color(0.2, 0.25, 0.3)
	add_child(frame)
	_sprite = bg


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if _sprite != null:
		_sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
