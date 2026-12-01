## Last Signal — room-local copy for medical_wing (rooms-sync, 2026-12-01).
## No class_name here: the canonical file declares it, and a second
## declaration would break the whole project. Room code reaches this
## file only through a preload const.
extends Node2D
## NEW GAME, missions 1-2 — a readable clue note in the medbay.
##
## Same interactable interface as console.gd (group "interactable",
## interact_label, interact() emits `interacted`, set_highlighted):
## the player reads it with E. The mission controller connects the
## signal to record the clue as found AND show the text; the level's
## own wiring EXCLUDES MedbayNote nodes on purpose (see
## level_01._wire_interactables) — the notes exist by the time it runs
## (the mission spawns them in its _ready, during add_child), so
## without the exclusion every E-read would show the clue text twice.
## The visual is code-drawn (a small board/terminal rect) — no new art.

signal interacted(note: Node2D)

@export var clue_id: String = ""
@export var interact_label: String = "خواندن"
@export var message: String = ""
@export var board_color: Color = Color(0.85, 0.82, 0.7)

var use_count: int = 0

var _sprite: Polygon2D


func _ready() -> void:
	add_to_group("interactable")
	# A small wall board / terminal plate, drawn in code.
	var bg := Polygon2D.new()
	bg.polygon = PackedVector2Array([Vector2(-14, -10), Vector2(14, -10), Vector2(14, 10), Vector2(-14, 10)])
	bg.color = board_color
	add_child(bg)
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([Vector2(-14, -10), Vector2(14, -10), Vector2(14, -7), Vector2(-14, -7)])
	frame.color = Color(0.2, 0.25, 0.3)
	add_child(frame)
	_sprite = bg


func interact() -> void:
	use_count += 1
	interacted.emit(self)


func set_highlighted(highlighted: bool) -> void:
	if _sprite != null:
		_sprite.modulate = Color(1.5, 1.4, 0.7) if highlighted else Color.WHITE
