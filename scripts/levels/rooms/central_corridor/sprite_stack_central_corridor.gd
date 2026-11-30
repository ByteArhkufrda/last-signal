extends Node2D
## Last Signal — sprite-stacked character renderer, central_corridor copy (2026-11-30).
## Verbatim copy of scripts/characters/sprite_stack.gd (room separation rule).
##
## danielwh2/sprite-stacking: the astronaut is a horizontal strip of flat
## top-down slices (ground slice left, helmet slice right), carved from the
## front/side/back views of the user's sheet plus a drawn top view
## (assets/sprites/characters/astronaut_stack.png, 32 slices of 21x18).
## Every frame the same loop runs, bottom to top: rotate the slice by
## `turn`, squash it vertically for the camera pitch, lift it 1 px.
## One sheet gives every heading in crisp pixels — the character turns
## smoothly toward its movement direction instead of snapping between
## four drawn poses (the old AnimatedSprite2D system).
##
## The sheet's front points down (+y), so the heading for a velocity v is
## turn = atan2(v.y, v.x) - PI/2 (see player.gd _heading_angle).
## The stack is centred vertically on this node's origin so the player
## origin stays the character's visual centre, as with the old 16x16
## sprite; the ground contact (feet) sits ~22 px below the origin.

@export var sheet: Texture2D
@export var slices := 32
@export var turn := 0.0:
	set(v):
		turn = v
		queue_redraw()
@export_range(0.1, 1.0) var squash := 0.75
@export var spacing := 1.0


func _ready() -> void:
	assert(sheet != null, "sprite_stack: sheet is null")
	assert(slices > 0, "sprite_stack: slices must be > 0")
	assert(sheet.get_width() % slices == 0,
		"sprite_stack: sheet width %d must divide evenly by slices %d"
		% [sheet.get_width(), slices])


func _draw() -> void:
	if sheet == null:
		return
	var w := float(sheet.get_width()) / slices
	var h := float(sheet.get_height())
	var rect := Rect2(-floorf(w / 2.0), -floorf(h / 2.0), w, h)
	var spin := Transform2D(turn, Vector2.ZERO)
	# Centre the stack on the node origin: the top slice's centre sits
	# (slices-1)*spacing above the ground slice's centre, so shifting the
	# whole stack down by half that span centres it. (The slice half-height
	# h*squash/2 cancels: it extends equally above the top slice and below
	# the ground slice.)
	var center_y := float(slices - 1) * spacing * 0.5
	for z in slices:
		var lift := Transform2D(Vector2(1, 0), Vector2(0, squash),
			Vector2(0, -roundf(z * spacing) + center_y))
		draw_set_transform_matrix(lift * spin)
		draw_texture_rect_region(sheet, rect, Rect2(z * w, 0, w, h))
