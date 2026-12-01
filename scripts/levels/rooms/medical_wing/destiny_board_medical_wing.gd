## Last Signal — room-local copy for medical_wing (rooms-sync, 2026-12-01).
## No class_name here: the canonical file declares it, and a second
## declaration would break the whole project. Room code reaches this
## file only through a preload const.
extends Control
## Destiny Board — GENERIC, reusable for any room. A dumb view: it
## holds no mission reference and no room-specific logic or strings.
## The mission passes everything in — the title on open(), the rows
## on open()/refresh() — as data:
##   objectives = Array of {"id": String, "title": String,
##                          "hint": String, "done": bool}
## The lab room builds the identical generic board; the two copies
## must stay interchangeable.
##
## Pattern: medbay_puzzle_ui_medical_wing.gd — same palette, same
## code-drawn style, same Esc handling, no child Controls. The panel
## is 560x330, the same size as the puzzle panels: 8 two-line rows
## fit with the footer and close button visible (a 400-tall panel
## overflows the 640x360 viewport and cuts the 8th row, footer and
## button off). The "بستن (Esc)" button is mouse-clickable (the
## puzzle panels are keyboard-only on purpose; the board is a
## read-only summary, so a click target is safe here).
##
## The viewport is 640x360 (stretch canvas_items), so the 560x330
## panel centres at (40, 15), like the puzzle panels.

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

var _title := ""
var _objectives: Array = []


func panel_rect() -> Rect2:
	var v := get_viewport_rect().size
	var x := maxf(0.0, (v.x - PANEL_SIZE.x) / 2.0)
	var y := maxf(0.0, (v.y - PANEL_SIZE.y) / 2.0)
	return Rect2(x, y, PANEL_SIZE.x, PANEL_SIZE.y)


func _close_rect(pr: Rect2) -> Rect2:
	return Rect2(pr.position + Vector2(pr.size.x - 150.0, pr.size.y - 46.0), Vector2(130, 34))


func objectives() -> Array:
	return _objectives.duplicate()


func open(board_title: String, p_objectives: Array) -> void:
	_title = board_title
	_objectives = p_objectives.duplicate()
	visible = true
	queue_redraw()


func refresh(p_objectives: Array) -> void:
	_objectives = p_objectives.duplicate()
	queue_redraw()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		queue_redraw()


func _font() -> Font:
	return get_theme_default_font()


func _draw() -> void:
	if _objectives.is_empty():
		return
	var f := _font()
	var pr := panel_rect()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(pr, PANEL_BG)
	draw_rect(pr, BORDER, false, 2.0)
	draw_string(f, pr.position + Vector2(20, 30), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
	var y := ROW_TOP
	for obj in _objectives:
		var o: Dictionary = obj
		var done: bool = bool(o.get("done", false))
		var mark := "✓" if done else "○"
		var col: Color = GREEN if done else DIM
		draw_string(f, pr.position + Vector2(20, y), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
		draw_string(f, pr.position + Vector2(48, y), str(o.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT if done else DIM)
		draw_string(f, pr.position + Vector2(48, y + 14), str(o.get("hint", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		y += ROW_STEP
	var br := _close_rect(pr)
	draw_rect(br, Color(0.1, 0.12, 0.2))
	draw_rect(br, BORDER, false, 1.0)
	draw_string(f, br.position + Vector2(18, 23), "بستن (Esc)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT)
	var hint := "B: باز کردن دوباره — Esc: بستن"
	draw_string(f, pr.position + Vector2(20, pr.size.y - 12), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		var code: Key = k.physical_keycode
		if code == KEY_NONE:
			code = k.keycode
		match code:
			KEY_ESCAPE:
				close()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _close_rect(panel_rect()).has_point(mb.position):
				close()
