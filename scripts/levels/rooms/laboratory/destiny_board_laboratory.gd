extends Control
## Generic destiny board (no class_name, room-local like the lab
## puzzle UI). A dumb, reusable renderer: it holds NO room logic
## and NO room strings — the mission passes everything in as data
## (title + objectives) and refreshes it as the room state changes.
## The medical-wing copy is built to the same contract, so the two
## stay interchangeable.
##
## Same pattern as MedbayPuzzleUI / the lab puzzle UI: code-drawn
## in _draw(), same doc palette, centred 560x330 panel (the
## viewport is only 640x360, so nothing taller fits — the footer
## and close button must stay inside it), Esc closes.
##
## API: open(board_title: String, objectives: Array),
## refresh(objectives: Array), close(), signal closed,
## objectives() getter. Each objective is a Dictionary
## {"id": String, "title": String, "hint": String, "done": bool}.

signal closed

const BG := Color(0.02, 0.03, 0.06, 0.92)
const PANEL_BG := Color(0.05, 0.08, 0.15)
const BORDER := Color(0.24, 0.78, 0.88)
const GREEN := Color(0.22, 0.85, 0.54)
const DIM := Color(0.55, 0.62, 0.72)
const TEXT := Color(0.9, 0.95, 1)

const PANEL_SIZE := Vector2(560, 330)
const ROW_TOP := 56.0
const ROW_STEP := 32.0
const HINT := "B: باز کردن دوباره — Esc: بستن"
const CLOSE_LABEL := "بستن (Esc)"

var _board_title := ""
var _objectives: Array = []
var _close_rect := Rect2()


func panel_rect() -> Rect2:
	var v := get_viewport_rect().size
	var x := maxf(0.0, (v.x - PANEL_SIZE.x) / 2.0)
	var y := maxf(0.0, (v.y - PANEL_SIZE.y) / 2.0)
	return Rect2(x, y, PANEL_SIZE.x, PANEL_SIZE.y)


func open(board_title: String, objectives: Array) -> void:
	_board_title = board_title
	_objectives = objectives.duplicate()
	visible = true
	# The close button is mouse-clickable (unlike the puzzle
	# panels, which are keyboard-only on purpose).
	mouse_filter = MOUSE_FILTER_STOP
	queue_redraw()


func refresh(objectives: Array) -> void:
	_objectives = objectives.duplicate()
	if visible:
		queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	closed.emit()


func objectives() -> Array:
	return _objectives.duplicate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		queue_redraw()


func _font() -> Font:
	return get_theme_default_font()


func _draw() -> void:
	var f := _font()
	var pr := panel_rect()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(pr, PANEL_BG)
	draw_rect(pr, BORDER, false, 2.0)
	draw_string(f, pr.position + Vector2(20, 30), _board_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
	# One row per objective: a tick in GREEN when done, an empty
	# circle in DIM while it is still open; the title at 15 px,
	# the hint at 12 px in DIM on a second line under the title
	# (baseline +14).
	var y := ROW_TOP
	for obj in _objectives:
		var o := obj as Dictionary
		var done := bool(o.get("done", false))
		var mark := "✓" if done else "○"
		var mark_color := GREEN if done else DIM
		draw_string(f, pr.position + Vector2(20, y), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, mark_color)
		draw_string(f, pr.position + Vector2(52, y), str(o.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT if done else Color.WHITE)
		draw_string(f, pr.position + Vector2(52, y + 14), str(o.get("hint", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		y += ROW_STEP
	# Code-drawn close button, bottom-right of the panel.
	_close_rect = Rect2(pr.position.x + pr.size.x - 180.0, pr.position.y + pr.size.y - 56.0, 160, 36)
	draw_rect(_close_rect, Color(0.1, 0.12, 0.2))
	draw_rect(_close_rect, BORDER, false, 2.0)
	var label_size := f.get_string_size(CLOSE_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	var label_x := _close_rect.position.x + (_close_rect.size.x - label_size.x) / 2.0
	draw_string(f, Vector2(label_x, _close_rect.position.y + 25), CLOSE_LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	draw_string(f, pr.position + Vector2(20, pr.size.y - 12), HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _close_rect.has_point(mb.position):
			close()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		var code: Key = k.physical_keycode
		if code == KEY_NONE:
			code = k.keycode
		if code == KEY_ESCAPE:
			close()
