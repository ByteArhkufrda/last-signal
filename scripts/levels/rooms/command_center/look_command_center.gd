extends Node2D
## Last Signal — command_center object look (cc3).
##
## What the four objects of the room look like: drawn with _draw only (no
## picture files). One node, five `kind`s:
##   "transmitter" a panel with a small screen and five round ports in the
##                 colours of the cable puzzle (cables plugged when solved),
##   "antenna"     a console with a mast and a dish,
##   "message"     a small screen with a few keys, the send key in amber,
##   "nav"         the navigation display: a bezel, a dark screen, cold lines,
##   "archive"     (cc7) a small server rack: three drive bays with a light
##                 each and a vent, the research archive.
## The puzzle objects and the archive show their `state`: STATE_LOCKED (dim),
## STATE_READY (normal, amber glow that blinks) or STATE_SOLVED (bright,
## green glow; for the archive "solved" means "all logs read"). The panel base (panel_command_center.gd) calls show_state()
## with the state, the glow colour and the pulse; the nav display has no
## state and only flickers now and then.
##
## Footprint: the panels are about 36 x 30 px around the origin like the old
## 16x16 sprite scaled 2x, the nav display 60 x 40; only the antenna's mast
## and dish reach higher (up to about -40 px). The status light of a puzzle
## object (the panel base's "Light" polygon) sits in LIGHT_RECTS.

const KIND_TRANSMITTER := "transmitter"
const KIND_ANTENNA := "antenna"
const KIND_MESSAGE := "message"
const KIND_NAV := "nav"
const KIND_ARCHIVE := "archive"
const STATE_LOCKED := 0
const STATE_READY := 1
const STATE_SOLVED := 2
const WIRES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/command_center/wires_command_center.gd")

## How dark a locked object is drawn (1.0 = normal).
const LOCKED_DIM := 0.45
const BODY_COLOR := Color(0.16, 0.2, 0.27)
const BODY_EDGE_COLOR := Color(0.38, 0.48, 0.58)
const BODY_DARK_COLOR := Color(0.09, 0.11, 0.15)
const SCREEN_COLOR := Color(0.03, 0.06, 0.09)
const SCREEN_LINE_COLOR := Color(0.35, 0.8, 0.95)
const SHADOW_COLOR := Color(0, 0, 0, 0.3)
const READY_COLOR := Color(1.0, 0.75, 0.25)
const READY_OFF_COLOR := Color(0.3, 0.22, 0.08)
const SOLVED_COLOR := Color(0.3, 1.0, 0.45)
const NAV_FRAME_COLOR := Color(0.45, 0.6, 0.7)
const NAV_LINE_COLOR := Color(0.35, 0.5, 0.6)

# Panel geometry (origin = centre).
const BODY_RECT := Rect2(-18, -14, 36, 30)
const SHADOW_RECT := Rect2(-20, 14, 40, 7)
const SCREEN_RECT := Rect2(-14, -11, 21, 9)
const PORT_Y := 6.0
const PORT_XS := [-12.0, -6.0, 0.0, 6.0, 12.0]
const PORT_RADIUS := 2.6
const CABLE_LENGTH := 7.0
const KEY_SIZE := Vector2(7, 5)
const SEND_KEY_RECT := Rect2(11, 3, 6, 12.5)
# Antenna geometry.
const BASE_RECT := Rect2(-16, -2, 32, 14)
const DISH_CENTER := Vector2(0, -24)
const DISH_RADIUS := 13.0
const FEED_TOP := Vector2(0, -37)
const GLOW_RADIUS := 26.0
const GLOW_CENTER := Vector2(0, -4)
const ANTENNA_GLOW_CENTER := Vector2(0, -18)
## Where the panel base puts the status light of each kind.
const LIGHT_RECTS := {
	"transmitter": Rect2(10, -10, 5, 5),
	"antenna": Rect2(9, 0.5, 5, 5),
	"message": Rect2(10, -10, 5, 5),
	"archive": Rect2(8, -16, 5, 5),
}
# Archive (server rack) geometry.
const ARCHIVE_RECT := Rect2(-14, -18, 28, 34)
const ARCHIVE_SHADOW_RECT := Rect2(-16, 16, 32, 6)
const ARCHIVE_BAY_YS := [-9.0, -1.0, 7.0]
const ARCHIVE_BAY_SIZE := Vector2(18, 6)
const ARCHIVE_VENT_COUNT := 3
# Navigation display geometry.
const NAV_RECT := Rect2(-30, -20, 60, 40)
const NAV_LINE_COUNT := 4
const NAV_FLICKER_PERIOD := 2.4
const NAV_FLICKER_TIME := 0.12

## Which of the four it is (KIND_*), set before the node enters the tree.
var kind: String = KIND_TRANSMITTER
var state: int = STATE_READY
## The colour of the glow around the object; alpha 0 = no glow (locked, or
## the dark half of the ready blink).
var glow_color: Color = Color(0, 0, 0, 0)
## 0.0 .. 1.0: extra glow and arcs (the antenna while it sends).
var pulse: float = 0.0
var time: float = 0.0


func _process(delta: float) -> void:
	if kind == KIND_NAV:
		time += delta
		queue_redraw()


## Sets the state, the glow and the pulse; redraws only when one changed.
func show_state(new_state: int, new_glow: Color, new_pulse: float) -> void:
	if new_state == state and new_glow == glow_color and is_equal_approx(new_pulse, pulse):
		return
	state = new_state
	glow_color = new_glow
	pulse = new_pulse
	queue_redraw()


## True while the glow is on (the lit half of the ready blink, or solved).
func is_lit() -> bool:
	return glow_color.a > 0.0


## The colour as it is drawn in the current state (locked = darker).
func shade(color: Color) -> Color:
	if state != STATE_LOCKED or kind == KIND_NAV:
		return color
	return Color(color.r * LOCKED_DIM, color.g * LOCKED_DIM, color.b * LOCKED_DIM, color.a)


func _draw() -> void:
	if kind == KIND_NAV:
		_draw_nav()
		return
	if kind == KIND_ARCHIVE:
		_draw_archive()
		return
	draw_rect(SHADOW_RECT, SHADOW_COLOR)
	if is_lit():
		var glow := glow_color
		glow.a = 0.1 + 0.25 * pulse
		draw_circle(ANTENNA_GLOW_CENTER if kind == KIND_ANTENNA else GLOW_CENTER, GLOW_RADIUS + 4.0 * pulse, glow)
	if kind == KIND_ANTENNA:
		_draw_antenna()
	elif kind == KIND_MESSAGE:
		_draw_message()
	else:
		_draw_transmitter()


func _draw_body(rect: Rect2) -> void:
	draw_rect(rect, shade(BODY_COLOR))
	draw_rect(rect, shade(BODY_EDGE_COLOR), false, 2.0)
	draw_line(rect.position + Vector2(3, 3), Vector2(rect.end.x - 3.0, rect.position.y + 3.0), shade(BODY_EDGE_COLOR.lightened(0.2)), 1.0)


## Panel with a small waveform screen and five round ports in the colours of
## the cable puzzle: empty sockets until it is repaired, then each one holds
## a short cable and the wave on the screen turns smooth.
func _draw_transmitter() -> void:
	_draw_body(BODY_RECT)
	draw_rect(SCREEN_RECT, shade(SCREEN_COLOR))
	var line_color: Color = SOLVED_COLOR if state == STATE_SOLVED else READY_COLOR
	var points := PackedVector2Array()
	var mid_y: float = SCREEN_RECT.position.y + SCREEN_RECT.size.y * 0.5
	for i in 8:
		var x: float = SCREEN_RECT.position.x + 2.0 + 2.5 * float(i)
		var wobble: float = 0.0
		if state == STATE_SOLVED:
			wobble = 2.5 if i % 2 == 0 else -2.5
		elif i % 3 == 1:
			wobble = -3.0
		points.append(Vector2(x, mid_y + wobble))
	draw_polyline(points, shade(line_color), 1.5)
	var colors: Array = WIRES_SCRIPT.WIRE_COLORS
	for i in PORT_XS.size():
		var center := Vector2(PORT_XS[i], PORT_Y)
		var color: Color = colors[i]
		draw_circle(center, PORT_RADIUS + 1.4, shade(BODY_DARK_COLOR))
		draw_circle(center, PORT_RADIUS, shade(color))
		if state == STATE_SOLVED:
			draw_line(center, center + Vector2(0, CABLE_LENGTH), shade(color), 2.0)


## A console with a mast and a dish: the dish opens upwards, a feed horn
## stands over it and arcs show that the antenna works once it is tuned.
func _draw_antenna() -> void:
	var bowl_bottom := Vector2(0, DISH_CENTER.y + DISH_RADIUS)
	draw_line(Vector2(-6, BASE_RECT.position.y), bowl_bottom + Vector2(-1, 2), shade(BODY_COLOR), 1.5)
	draw_line(Vector2(6, BASE_RECT.position.y), bowl_bottom + Vector2(1, 2), shade(BODY_COLOR), 1.5)
	draw_line(Vector2(0, BASE_RECT.position.y), bowl_bottom, shade(BODY_EDGE_COLOR), 3.0)
	draw_arc(DISH_CENTER, DISH_RADIUS, 0.15 * PI, 0.85 * PI, 16, shade(BODY_EDGE_COLOR.lightened(0.15)), 3.0)
	draw_line(bowl_bottom, FEED_TOP, shade(BODY_EDGE_COLOR), 1.5)
	var tip_color: Color = BODY_EDGE_COLOR
	if state == STATE_SOLVED:
		tip_color = SOLVED_COLOR
	elif state == STATE_READY:
		tip_color = READY_COLOR if is_lit() else READY_OFF_COLOR
	draw_circle(FEED_TOP, 2.5, shade(tip_color))
	if state == STATE_SOLVED:
		for i in 2:
			var radius: float = 6.0 + 5.0 * float(i) + 4.0 * pulse
			var arc_color := SOLVED_COLOR
			arc_color.a = 0.8 - 0.3 * float(i)
			draw_arc(FEED_TOP, radius, -0.8 * PI, -0.2 * PI, 12, arc_color, 1.5)
	_draw_body(BASE_RECT)
	for i in 2:
		draw_rect(Rect2(-10.0 + 8.0 * float(i), 3, 5, 4), shade(SCREEN_COLOR))


## A small screen with text lines and a row of keys; the amber key on the
## right is "send" (it blinks while the console is ready).
func _draw_message() -> void:
	_draw_body(BODY_RECT)
	draw_rect(SCREEN_RECT, shade(SCREEN_COLOR))
	var line_color: Color = SOLVED_COLOR if state == STATE_SOLVED else SCREEN_LINE_COLOR
	for i in 3:
		var y: float = SCREEN_RECT.position.y + 2.0 + 2.5 * float(i)
		draw_line(Vector2(SCREEN_RECT.position.x + 3.0, y), Vector2(SCREEN_RECT.end.x - 3.0 - 4.0 * float(i), y), shade(line_color), 1.0)
	for row in 2:
		for col in 3:
			var key := Rect2(Vector2(-16.0 + 9.0 * float(col), 3.0 + 6.5 * float(row)), KEY_SIZE)
			draw_rect(key, shade(BODY_EDGE_COLOR))
	var send_color: Color = SOLVED_COLOR if state == STATE_SOLVED else READY_COLOR
	if state == STATE_READY and not is_lit():
		send_color = READY_OFF_COLOR
	draw_rect(SEND_KEY_RECT, shade(send_color))


## A small server rack: a tall body, three drive bays that each have a
## light (dark when locked, blinking amber when ready, green once every log
## is read) and a vent at the bottom.
func _draw_archive() -> void:
	draw_rect(ARCHIVE_SHADOW_RECT, SHADOW_COLOR)
	if is_lit():
		var glow := glow_color
		glow.a = 0.1 + 0.25 * pulse
		draw_circle(GLOW_CENTER, GLOW_RADIUS, glow)
	_draw_body(ARCHIVE_RECT)
	var lamp: Color = BODY_EDGE_COLOR
	if state == STATE_SOLVED:
		lamp = SOLVED_COLOR
	elif state == STATE_READY:
		lamp = READY_COLOR if is_lit() else READY_OFF_COLOR
	for i in ARCHIVE_BAY_YS.size():
		var bay := Rect2(Vector2(-11.0, ARCHIVE_BAY_YS[i]), ARCHIVE_BAY_SIZE)
		draw_rect(bay, shade(SCREEN_COLOR))
		draw_rect(bay, shade(BODY_EDGE_COLOR), false, 1.0)
		draw_circle(Vector2(8.5, ARCHIVE_BAY_YS[i] + 3.0), 1.5, shade(lamp))
	for i in ARCHIVE_VENT_COUNT:
		var y: float = 11.0 + 1.5 * float(i)
		draw_line(Vector2(-9, y), Vector2(9, y), shade(BODY_DARK_COLOR), 1.0)


## The navigation display: a bezel, a dark screen, cold lines that end in a
## broken one, and a faint flicker every few seconds.
func _draw_nav() -> void:
	draw_rect(Rect2(NAV_RECT.position + Vector2(-2, NAV_RECT.size.y), Vector2(NAV_RECT.size.x + 4.0, 6)), SHADOW_COLOR)
	draw_rect(NAV_RECT, BODY_DARK_COLOR)
	draw_rect(NAV_RECT, NAV_FRAME_COLOR, false, 2.0)
	var screen := NAV_RECT.grow(-4.0)
	var flicker: float = 1.0
	if fmod(time, NAV_FLICKER_PERIOD) > NAV_FLICKER_PERIOD - NAV_FLICKER_TIME:
		flicker = 0.4
	draw_rect(screen, Color(SCREEN_COLOR.r, SCREEN_COLOR.g, SCREEN_COLOR.b + 0.03 * flicker))
	var step: float = screen.size.y / float(NAV_LINE_COUNT + 1)
	var line_color := NAV_LINE_COLOR
	line_color.a = 0.6 * flicker
	for i in NAV_LINE_COUNT:
		var y: float = screen.position.y + step * float(i + 1)
		if i == NAV_LINE_COUNT - 1:
			# The last line is cut off.
			draw_line(Vector2(screen.position.x + 4, y), Vector2(screen.position.x + 22, y), line_color, 2.0)
			draw_line(Vector2(screen.position.x + 28, y), Vector2(screen.position.x + 32, y), line_color, 2.0)
		else:
			draw_line(Vector2(screen.position.x + 4, y), Vector2(screen.end.x - 4.0 - 7.0 * float(i), y), line_color, 2.0)
	var dot := SCREEN_LINE_COLOR
	dot.a = 0.8 * flicker
	draw_circle(Vector2(screen.end.x - 6, screen.position.y + 5), 1.5, dot)
