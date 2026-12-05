extends Node2D
## Last Signal — communications room: a layer of plain coloured lines.
##
## `lines` holds [PackedVector2Array points, Color color, float width]
## rows; the node only draws them (the floor seams and the wall cables of
## floor_decor_communications.gd). Drawn once: CanvasItem caches it.

var lines: Array = []


func _draw() -> void:
	for row in lines:
		draw_polyline(row[0], row[1], row[2])
