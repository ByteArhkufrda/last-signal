extends CanvasLayer
## Last Signal — close-up puzzle popup, shared base (command_center, cc1).
## Room-local copy of the popup base the other rooms use; the logic is
## unchanged. Only the frame is bigger (520x300): the third puzzle puts
## three message rows and the send button in it.
##
## Look (cc5, style_command_center.gd): a title bar (the title in the middle,
## the step number "۱/۳" at the left, a thin rule under it), the content
## area, and one short hint line at the bottom. The panel sets the step
## number (`step_text`) and the hint (`hint_text`); the frame never grows.
##
## The player stands next to a panel and presses E; a full-screen layer
## opens over the game, a puzzle is solved inside it, and it closes again
## (solved, or Esc) back to the same game view. This file is only the
## base: the title, a dark dim, a frame, an empty `content` area where a
## puzzle puts its own widgets, and the open/solve/close flow. No real
## puzzle lives here yet.
##
## API
##   open(title) -> bool   show the popup; false if it is already open
##   close()               close without solving (ignored while confirming)
##   solve() -> bool       a puzzle calls this when it is solved: shows a
##                         short confirmation, emits `solved`, then closes
##   step(delta)           advances the confirmation timer (called from
##                         _process; tests call it directly)
##   signals: solved, closed, direction_pressed(Vector2i), progress_reset
##   keep_progress         false: closing without solving resets `progress`
##                         (and calls _on_progress_reset); true: keeps it
##   step_text             step number shown in the title bar ("" = none)
##   hint_text             the one hint line at the bottom ("" = the default)
##   progress              free Dictionary a puzzle may keep its state in
##   content               empty Control inside the frame for the puzzle
##   Virtual hooks (for a puzzle script that extends this one):
##   _on_open() and _on_progress_reset().
##
## Freezing: while open the popup sets get_tree().paused = true and runs
## itself with process_mode ALWAYS, so the player, the robots, the radar,
## timers and the movement input stop (nothing reads move_*/interact
## while paused). The previous paused state is restored on close.
## Rejected: freezing only the "player" and "enemies" groups with
## process_mode DISABLED, leaving the tree unpaused.
##
## Pause menu: scripts/ui/pause_menu.gd polls the `pause` action (Esc) in
## _process and toggles get_tree().paused: paused -> resume, not paused ->
## open the menu. Esc is also ui_cancel, which closes this popup. With the
## tree paused by the popup, that Esc takes the menu's "resume" branch, so
## the menu never opens (verified by reading the code; tests cover both
## node orders). With the DISABLED approach the tree is NOT paused, so the
## same Esc would make the menu open at the very moment the popup closes,
## and the menu cannot be changed from here. Two guards keep it safe:
##  - process_priority is high, so this node runs after the pause menu in
##    a frame; if anything un-pauses the tree while the popup is open, it
##    re-pauses it in the same frame, before the next physics step;
##  - an Esc close is deferred to the end of the frame (call_deferred),
##    after every _process, so the order of the two nodes cannot matter.
##
## Input: Esc = ui_cancel (no new Input Map action). The keyboard also has
## the move_* actions (arrows + WASD): they are only reported through
## `direction_pressed`; Enter/Space activate the focused button through
## normal Control focus. The mouse works through ordinary Controls (the
## dim blocks clicks from reaching anything behind the popup). Input is
## ignored in the frame the popup opens, so the E that opened it does not
## also act inside it.

signal solved
signal closed
signal progress_reset
signal direction_pressed(direction: Vector2i)

const LAYER_NUMBER := 10
const PROCESS_PRIORITY := 1000
const CONFIRM_TIME := 0.6
const CLOSE_ACTION := "ui_cancel"
const DIRECTION_ACTIONS := {
	"move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT,
	"move_up": Vector2i.UP, "move_down": Vector2i.DOWN,
}
const STYLE: GDScript = preload("res://scripts/levels/rooms/command_center/style_command_center.gd")
const DEFAULT_TITLE := "معما"
const HINT_TEXT := "بستن: Esc"
const SOLVED_TEXT := "حل شد!"
const FRAME_SIZE := Vector2(520, 300)
const DIM_COLOR := Color(0, 0, 0, 0.72)
const FRAME_BG_COLOR := Color(0.07, 0.09, 0.13, 0.97)
const FRAME_BORDER_COLOR := Color(0.3, 0.9, 1.0, 0.85)
const FRAME_GLOW_COLOR := Color(0.3, 0.9, 1.0, 0.22)
const FRAME_GLOW_SIZE := 8
const TITLE_COLOR := Color(0.85, 0.95, 1.0)
const STEP_COLOR := Color(1.0, 0.75, 0.3)
const RULE_COLOR := Color(0.3, 0.9, 1.0, 0.4)
const HINT_COLOR := Color(0.6, 0.68, 0.75)
const SOLVED_COLOR := Color(0.35, 1.0, 0.5)
const SOLVED_BG_COLOR := Color(0.04, 0.16, 0.08, 0.92)
## Font sizes: the same numbers as style_command_center.gd (at least 12).
const TITLE_FONT_SIZE := 20
const STEP_FONT_SIZE := 14
const HINT_FONT_SIZE := 12
const SOLVED_FONT_SIZE := 34
## Title bar: the step number takes STEP_WIDTH at the left; the title keeps
## the same room on the right, so it stays in the middle.
const STEP_WIDTH := 64.0
const RULE_Y := 40.0
const SOLVED_BAND_HEIGHT := 84.0
const CONTENT_MARGIN := Vector4(12, 46, 12, 34)  # left, top, right, bottom

## Step number in the title bar, for example "۱/۳" ("" hides it). The panel
## sets it.
var step_text: String = "":
	set(value):
		step_text = value
		_show_step()
## The hint line at the bottom. "" (or never set) shows HINT_TEXT. The panel
## sets it from its puzzle.
var hint_text: String = HINT_TEXT:
	set(value):
		hint_text = value
		_show_hint()

## false: closing without solving resets `progress`; true: keeps it.
@export var keep_progress: bool = false
## Seconds the "solved" confirmation stays up before the popup closes.
@export var confirm_time: float = CONFIRM_TIME

var is_open: bool = false
## True once solve() finished its confirmation in the current session.
var is_solved: bool = false
var current_title: String = ""
## Free state bag for a puzzle (cleared on an unsolved close unless
## keep_progress is true).
var progress: Dictionary = {}
## Empty area inside the frame: a puzzle adds its own widgets here.
var content: Control = null

var _root: Control = null
var _title_label: Label = null
var _step_label: Label = null
var _hint_label: Label = null
var _confirm_label: Label = null
var _confirming: bool = false
var _confirm_left: float = 0.0
var _closing: bool = false
var _was_paused: bool = false
var _open_frame: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = PROCESS_PRIORITY
	layer = LAYER_NUMBER
	visible = false
	_build_ui()


## Shows the popup and freezes the game. Returns false (and changes
## nothing) when it is already open or not in the tree yet.
func open(title: String = DEFAULT_TITLE) -> bool:
	if is_open or _closing or not is_inside_tree() or _title_label == null:
		return false
	is_open = true
	is_solved = false
	_confirming = false
	_closing = false
	current_title = title
	_title_label.text = title
	_confirm_label.visible = false
	_open_frame = Engine.get_process_frames()
	var tree := get_tree()
	_was_paused = tree.paused
	tree.paused = true
	_stop_players()
	visible = true
	_focus_first_control()
	_on_open()
	return true


## Closes without solving. Ignored while the solved confirmation shows.
func close() -> void:
	if not is_open or _confirming:
		return
	_close_now()


## A puzzle calls this when it is solved. Starts the confirmation; after
## confirm_time seconds `solved` is emitted and the popup closes by itself.
func solve() -> bool:
	if not is_open or _confirming or _closing:
		return false
	_confirming = true
	_confirm_left = confirm_time
	_confirm_label.visible = true
	return true


func is_confirming() -> bool:
	return _confirming


## Advances the confirmation timer. _process calls it every frame (also
## while the tree is paused); tests call it directly for exact timing.
func step(delta: float) -> void:
	if not _confirming:
		return
	_confirm_left -= delta
	if _confirm_left > 0.0:
		return
	_confirming = false
	_confirm_label.visible = false
	is_solved = true
	solved.emit()
	_close_now()


## Clears `progress`, lets a puzzle script reset its widgets, and tells
## listeners. Called automatically on an unsolved close when
## keep_progress is false.
func reset_progress() -> void:
	progress.clear()
	_on_progress_reset()
	progress_reset.emit()


## Hook: called at the end of open(). A puzzle script may override it.
func _on_open() -> void:
	pass


## Hook: called by reset_progress(). A puzzle script may override it.
func _on_progress_reset() -> void:
	pass


func _process(delta: float) -> void:
	if not is_open:
		return
	if not _closing and not get_tree().paused:
		get_tree().paused = true
	if not _closing and not _confirming and Engine.get_process_frames() > _open_frame:
		_poll_input()
	step(delta)


func _poll_input() -> void:
	if Input.is_action_just_pressed(CLOSE_ACTION):
		_request_close()
		return
	for action in DIRECTION_ACTIONS:
		if Input.is_action_just_pressed(action):
			direction_pressed.emit(DIRECTION_ACTIONS[action])


## Esc: close at the end of the frame, after every node's _process
## (including the pause menu's), so the two can never fight.
func _request_close() -> void:
	if not is_open or _closing or _confirming:
		return
	_closing = true
	call_deferred("_close_now")


func _close_now() -> void:
	if not is_open:
		return
	is_open = false
	_closing = false
	_confirming = false
	visible = false
	_confirm_label.visible = false
	get_tree().paused = _was_paused
	if not is_solved and not keep_progress:
		reset_progress()
	closed.emit()


## Zero the player's leftover velocity so it does not slide on resume.
func _stop_players() -> void:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as CharacterBody2D
		if body != null:
			body.velocity = Vector2.ZERO


func _focus_first_control() -> void:
	var target: Control = _first_focusable(content)
	if target != null:
		target.grab_focus()


func _first_focusable(node: Node) -> Control:
	for child in node.get_children():
		var c := child as Control
		if c != null and c.visible and c.focus_mode != Control.FOCUS_NONE:
			return c
		var deeper: Control = _first_focusable(child)
		if deeper != null:
			return deeper
	return null


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Dark dim: also swallows every click so nothing behind the popup
	# can be reached with the mouse.
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = DIM_COLOR
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Frame, centered: rounded, with a soft glow.
	var frame := Panel.new()
	frame.name = "Frame"
	var style := StyleBoxFlat.new()
	style.bg_color = FRAME_BG_COLOR
	style.border_color = FRAME_BORDER_COLOR
	style.set_border_width_all(2)
	style.set_corner_radius_all(STYLE.FRAME_RADIUS)
	style.shadow_color = FRAME_GLOW_COLOR
	style.shadow_size = FRAME_GLOW_SIZE
	frame.add_theme_stylebox_override("panel", style)
	_root.add_child(frame)
	frame.anchor_left = 0.5
	frame.anchor_top = 0.5
	frame.anchor_right = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -FRAME_SIZE.x / 2.0
	frame.offset_top = -FRAME_SIZE.y / 2.0
	frame.offset_right = FRAME_SIZE.x / 2.0
	frame.offset_bottom = FRAME_SIZE.y / 2.0
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	# Title bar: the title in the middle, the step number at the left.
	_title_label = _make_label("TitleLabel", TITLE_FONT_SIZE, TITLE_COLOR)
	frame.add_child(_title_label)
	_title_label.anchor_right = 1.0
	_title_label.offset_left = STYLE.MARGIN + STEP_WIDTH
	_title_label.offset_top = 4.0
	_title_label.offset_right = -(STYLE.MARGIN + STEP_WIDTH)
	_title_label.offset_bottom = STYLE.TITLE_BAR_HEIGHT
	_step_label = _make_label("StepLabel", STEP_FONT_SIZE, STEP_COLOR)
	_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	frame.add_child(_step_label)
	_step_label.offset_left = STYLE.MARGIN
	_step_label.offset_top = 4.0
	_step_label.offset_right = STYLE.MARGIN + STEP_WIDTH
	_step_label.offset_bottom = STYLE.TITLE_BAR_HEIGHT
	var rule := ColorRect.new()
	rule.name = "TitleRule"
	rule.color = RULE_COLOR
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rule)
	rule.anchor_right = 1.0
	rule.offset_left = STYLE.MARGIN
	rule.offset_right = -STYLE.MARGIN
	rule.offset_top = RULE_Y
	rule.offset_bottom = RULE_Y + 1.0
	# Content area for the puzzle.
	content = Control.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(content)
	content.anchor_right = 1.0
	content.anchor_bottom = 1.0
	content.offset_left = CONTENT_MARGIN.x
	content.offset_top = CONTENT_MARGIN.y
	content.offset_right = -CONTENT_MARGIN.z
	content.offset_bottom = -CONTENT_MARGIN.w
	# The one hint line (bottom): how to play and how to leave.
	_hint_label = _make_label("HintLabel", HINT_FONT_SIZE, HINT_COLOR)
	frame.add_child(_hint_label)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = STYLE.MARGIN
	_hint_label.offset_top = -(STYLE.HINT_HEIGHT + 6.0)
	_hint_label.offset_right = -STYLE.MARGIN
	_hint_label.offset_bottom = -6.0
	# Solved confirmation: a banner across the middle of the frame.
	_confirm_label = _make_label("SolvedLabel", SOLVED_FONT_SIZE, SOLVED_COLOR)
	_confirm_label.text = SOLVED_TEXT
	_confirm_label.visible = false
	var banner := StyleBoxFlat.new()
	banner.bg_color = SOLVED_BG_COLOR
	banner.border_color = SOLVED_COLOR
	banner.set_border_width_all(2)
	banner.set_corner_radius_all(STYLE.FRAME_RADIUS)
	_confirm_label.add_theme_stylebox_override("normal", banner)
	frame.add_child(_confirm_label)
	_confirm_label.anchor_left = 0.0
	_confirm_label.anchor_right = 1.0
	_confirm_label.anchor_top = 0.5
	_confirm_label.anchor_bottom = 0.5
	_confirm_label.offset_left = STYLE.MARGIN
	_confirm_label.offset_right = -STYLE.MARGIN
	_confirm_label.offset_top = -SOLVED_BAND_HEIGHT * 0.5
	_confirm_label.offset_bottom = SOLVED_BAND_HEIGHT * 0.5
	_show_step()
	_show_hint()


func _show_step() -> void:
	if _step_label == null:
		return
	_step_label.text = step_text
	_step_label.visible = step_text != ""


func _show_hint() -> void:
	if _hint_label == null:
		return
	_hint_label.text = hint_text if hint_text != "" else HINT_TEXT


## A centered label with an explicit right-to-left text direction.
func _make_label(label_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text_direction = Control.TEXT_DIRECTION_RTL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
