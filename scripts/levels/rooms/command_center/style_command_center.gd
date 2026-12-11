extends RefCounted
## Last Signal — command_center shared popup style (cc5).
##
## One place for what the three puzzle popups have in common, so they look
## like one family: the colours, the font sizes, the spacing, the fixed
## layout inside the popup frame, and a few small drawing helpers. Only
## constants and static functions live here (nothing is instantiated).
##
## Layout of the popup frame (FRAME 520x300, never made bigger: the screen
## is 640x360):
##   top      title bar: the puzzle title in the middle, the step number
##            ("۱/۳") at the left, a thin rule under it
##   middle   the content area of the puzzle (margin MARGIN on each side
##            inside it, so nothing touches the frame)
##   bottom   exactly one status line (inside the content area, at its
##            bottom) and exactly one short hint line (the popup's own)
## Every font is at least FONT_MIN (12). Use it like this:
##   const STYLE: GDScript = preload(".../style_command_center.gd")
##   STYLE.glow_line(self, points, STYLE.ACCENT, 2.0)   # inside _draw()

# --- colours -----------------------------------------------------------
const BG := Color(0.05, 0.07, 0.1)
const PANEL_BG := Color(0.07, 0.09, 0.13, 0.97)
const SCREEN_BG := Color(0.03, 0.06, 0.08)
const ACCENT := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.3)
const GREEN := Color(0.35, 1.0, 0.5)
const RED := Color(1.0, 0.25, 0.25)
const TEXT := Color(0.85, 0.95, 1.0)
const DIM_TEXT := Color(0.6, 0.68, 0.75)
const LINE := Color(0.3, 0.4, 0.5, 0.8)
const GRID := Color(0.3, 0.9, 1.0, 0.1)

# --- font sizes (never below FONT_MIN) ---------------------------------
const FONT_MIN := 12
## The marks ltr() puts around a text: left-to-right embedding start and
## "pop directional formatting" (cc8).
const LTR_START := "\u202a"
const LTR_END := "\u202c"
const FONT_TITLE := 20
const FONT_STATUS := 14
const FONT_BODY := 13
const FONT_HINT := 12
const FONT_SOLVED := 34

# --- spacing and the fixed layout (pixels) -----------------------------
## The margin around everything inside a frame or a content area.
const MARGIN := 16.0
const GAP := 8.0
const TITLE_BAR_HEIGHT := 38.0
const STATUS_HEIGHT := 20.0
const HINT_HEIGHT := 22.0
const FRAME_RADIUS := 8
## Glow of a line: how many times wider the soft passes are, and how
## see-through they are.
const GLOW_WIDTHS := [4.0, 2.2]
const GLOW_ALPHAS := [0.12, 0.28]


## "۱۲" for 12 (Persian digits).
static func fa(value: int) -> String:
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var out := ""
	for ch in str(absi(value)):
		out += digits[int(ch)]
	return ("-" if value < 0 else "") + out


## Forces left-to-right order for `text` (a code like «۴۷-۱۳») inside a
## right-to-left label (cc8). Without it, digits that follow Persian letters
## are numbers of their own and the two halves of "۴۷-۱۳" are shown swapped
## ("۱۳-۴۷"); on their own (a label with nothing but the code) they are not.
## The marks are an embedding (LRE ... PDF): they have no width and no glyph.
## The code itself stays what it was: only what is shown is wrapped, so
## compare with strip_ltr() when a shown text has to be read back.
static func ltr(text: String) -> String:
	return LTR_START + text + LTR_END


## `text` without the marks ltr() puts around it.
static func strip_ltr(text: String) -> String:
	return text.replace(LTR_START, "").replace(LTR_END, "")


## A label with an explicit right-to-left text direction that never takes
## the mouse. Every Persian label of the module is made like this.
static func make_label(label_name: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", maxi(font_size, FONT_MIN))
	label.add_theme_color_override("font_color", color)
	return label


## The one status line of a puzzle: a centered label at the bottom of its
## content area (STATUS_HEIGHT tall, full width). Returns it.
static func add_status_line(parent: Control) -> Label:
	var label: Label = make_label("StatusLabel", FONT_STATUS, TEXT)
	parent.add_child(label)
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = 0.0
	label.offset_right = 0.0
	label.offset_top = -STATUS_HEIGHT
	label.offset_bottom = 0.0
	return label


## The rectangle of the status line inside a content area of `size`.
static func status_rect(size: Vector2) -> Rect2:
	return Rect2(Vector2(0.0, size.y - STATUS_HEIGHT), Vector2(size.x, STATUS_HEIGHT))


## The free area of a content area above the status line, with MARGIN on
## the left and right and none on top (the puzzle starts at the title rule).
static func work_rect(size: Vector2) -> Rect2:
	return Rect2(Vector2(MARGIN, 0.0), Vector2(size.x - MARGIN * 2.0, size.y - STATUS_HEIGHT - GAP))


## A rounded box with a border. Call it from _draw().
static func rounded_frame(canvas: CanvasItem, rect: Rect2, fill: Color, border: Color, radius: int = 6, border_width: int = 1) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	canvas.draw_style_box(box, rect)


## A fine grid inside `rect` (lines every `spacing` px). Call from _draw().
static func grid(canvas: CanvasItem, rect: Rect2, spacing: float, color: Color = GRID) -> void:
	var x: float = rect.position.x + spacing
	while x < rect.end.x:
		canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), color, 1.0)
		x += spacing
	var y: float = rect.position.y + spacing
	while y < rect.end.y:
		canvas.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), color, 1.0)
		y += spacing


## A line with a soft glow: two wider, see-through passes under the core.
static func glow_line(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 2:
		return
	for i in GLOW_WIDTHS.size():
		var soft := Color(color.r, color.g, color.b, color.a * GLOW_ALPHAS[i])
		canvas.draw_polyline(points, soft, width * GLOW_WIDTHS[i], true)
	canvas.draw_polyline(points, color, width, true)


## A soft round glow (three discs) around `center`.
static func glow_dot(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_circle(center, radius * 1.8, Color(color.r, color.g, color.b, color.a * 0.10))
	canvas.draw_circle(center, radius * 1.35, Color(color.r, color.g, color.b, color.a * 0.2))
	canvas.draw_circle(center, radius, color)
