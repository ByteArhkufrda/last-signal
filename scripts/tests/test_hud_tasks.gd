extends SceneTree
## Last Signal — headless HUD tests for T1 (readability + task list).
##
## Run: godot --headless --path . --script res://scripts/tests/test_hud_tasks.gd
## Exit code 0 = all pass, 1 = any failure. No bare assert() (it hangs
## the run). Own mini harness, copied from test_rooms.gd. Every test
## builds its own standalone HUD from hud.tscn and frees it.
##
## Layout checks use the real 640x360 viewport. Global rects are read
## after two frames, once the shrink-to-fit labels have laid out.

const HudScript := preload("res://scripts/ui/hud.gd")
const HUD_SCENE := "res://scenes/ui/hud.tscn"
const VIEWPORT := Rect2(0, 0, 640, 360)

## Existing nodes: names must stay exactly as they were before T1.
const EXISTING_NODES := ["PromptLabel", "MessageLabel", "ObjectiveLabel", "RadarLabel",
		"PuzzlesLabel", "BatteryBar", "Minimap", "MinimapLabel", "MinimapLegend",
		"InventoryLabel", "HintLabel", "MessageTimer", "HintTimer", "FlashRect"]
## Existing texts: unchanged by T1 (a ZWNJ, U+200C, only inside Persian words).
const EXISTING_TEXTS := {
	"PromptLabel": "E — استفاده از کنسول",
	"ObjectiveLabel": "هدف: وصل کردن برق — پازل‌ها را حل کن (0/3)",
	"RadarLabel": "رادار [Q] آماده است",
	"PuzzlesLabel": "پازل‌های حل‌شده: 0/3",
	"MinimapLabel": "کنترل مرکزی",
	"MinimapLegend": "● تو   ● دکل   ● دشمن (رادار)",
	"InventoryLabel": "وسایل: —",
}
## Every Persian label in the scene is explicitly RTL (text_direction 2),
## so mixed Persian + Latin text ("E", "[Q]") keeps its order.
const RTL_LABELS := ["PromptLabel", "MessageLabel", "ObjectiveLabel", "RadarLabel",
		"PuzzlesLabel", "MinimapLabel", "MinimapLegend", "InventoryLabel", "HintLabel"]
const NEW_NODES := ["TaskPanel", "TaskPanel/TaskList", "TaskPanel/TaskList/Task0",
		"TaskPanel/TaskList/Task1", "TaskPanel/TaskList/Task2",
		"TaskPanel/TaskList/Task3", "TaskPanel/TaskList/Task4"]
const TASK_TITLES := ["بازیابی وضعیت جسمانی", "فعال‌سازی برق اضطراری",
		"دسترسی به آزمایشگاه", "هسته مرکزی", "آخرین سیگنال"]
## What a message must keep clear of (node names under the HUD).
const MESSAGE_BLOCKERS := ["BatteryBar", "Minimap", "MinimapLabel", "MinimapLegend",
		"RadarLabel", "PuzzlesLabel", "ObjectiveLabel", "TaskPanel", "InventoryLabel"]
## Short Persian, the longest Persian message in the game (329 px at 16 px),
## and the longest English one (the consoles still carry English text).
const MESSAGE_SAMPLES := ["باتری کم است!", "فرستنده خاموش است — اول هر 3 دکل را روشن کن.",
		"Console online. Station K-17 systems: offline."]
## The longest area hint in the game (439 px at 14 px).
const LONGEST_HINT := "محوطه‌ی مخابرات — بشقاب‌های ماهواره اینجاست؛ یک ربات امنیتی گشت می‌زند"

var passed := 0
var failed := 0


func _initialize() -> void:
	await run_tests()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func assert_true(value: bool, label: String) -> void:
	assert_eq(value, true, label)


func run_tests() -> void:
	await process_frame
	# The layout checks assume the project's 640x360 viewport.
	if root.get_visible_rect().size != Vector2(640, 360):
		root.size = Vector2i(640, 360)
		await process_frame
	for t in ["test_existing_nodes_and_texts_unchanged", "test_label_backing_and_outline",
			"test_message_never_overlaps_hud", "test_message_and_prompt_visibility",
			"test_task_list_defaults", "test_task_methods_update_marks",
			"test_task_out_of_range_ignored", "test_task_calls_before_ready",
			"test_task_panel_layout"]:
		paused = false
		var v = await call(t)
		if v == true:
			passed += 1
			print("PASS %s" % t)
		else:
			failed += 1
			push_error("FAIL %s: did not return true (runtime error?)" % t)


func _make_hud() -> CanvasLayer:
	var hud: CanvasLayer = (load(HUD_SCENE) as PackedScene).instantiate()
	root.add_child(hud)
	return hud


func _free_hud(hud: Node) -> void:
	hud.queue_free()
	await process_frame
	await process_frame


## Two frames: a shrink-to-fit label re-measures on a deferred call.
func _settle() -> void:
	await process_frame
	await process_frame


func _rect(hud: Node, node_name: String) -> Rect2:
	return (hud.get_node(node_name) as Control).get_global_rect()


func _rows(hud: Node) -> Array[Label]:
	var rows: Array[Label] = []
	for i in 5:
		rows.append(hud.get_node("TaskPanel/TaskList/Task%d" % i) as Label)
	return rows


## First character of every task row: its mark.
func _marks(hud: Node) -> Array:
	var marks: Array = []
	for row in _rows(hud):
		marks.append(row.text.substr(0, 1))
	return marks


## Row text after "<mark> ": the title.
func _titles(hud: Node) -> Array:
	var titles: Array = []
	for row in _rows(hud):
		titles.append(row.text.substr(2))
	return titles


## "ADPPP" -> the marks for active, done, pending, pending, pending.
func _marks_for(pattern: String) -> Array:
	var marks: Array = []
	for ch in pattern:
		match ch:
			"A":
				marks.append(HudScript.TASK_MARK_ACTIVE)
			"D":
				marks.append(HudScript.TASK_MARK_DONE)
			_:
				marks.append(HudScript.TASK_MARK_PENDING)
	return marks


func test_existing_nodes_and_texts_unchanged() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	for node_name in EXISTING_NODES:
		assert_true(hud.get_node_or_null(node_name) != null, "HUD keeps node %s" % node_name)
	for node_name in NEW_NODES:
		assert_true(hud.get_node_or_null(node_name) != null, "HUD has new node %s" % node_name)
	for node_name in EXISTING_TEXTS.keys():
		assert_eq((hud.get_node(node_name) as Label).text, EXISTING_TEXTS[node_name], "HUD %s text unchanged" % node_name)
	for node_name in RTL_LABELS:
		assert_eq((hud.get_node(node_name) as Label).text_direction, Control.TEXT_DIRECTION_RTL, "HUD %s is explicitly RTL" % node_name)
	for node_name in ["PromptLabel", "MessageLabel", "HintLabel"]:
		assert_true(not (hud.get_node(node_name) as Label).visible, "HUD %s starts hidden" % node_name)
	assert_true((hud.get_node("Minimap") as Control).visible, "HUD minimap starts open")
	await _free_hud(hud)
	return true


## Message, hint and prompt: a dark ~0.55-alpha backing with 4 px padding
## (the label's own "normal" stylebox) and a black outline.
func test_label_backing_and_outline() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	for node_name in ["MessageLabel", "HintLabel", "PromptLabel"]:
		var label: Label = hud.get_node(node_name)
		var box := label.get_theme_stylebox("normal") as StyleBoxFlat
		assert_true(box != null, "%s has a flat backing" % node_name)
		if box != null:
			assert_true(box.bg_color.a >= 0.5 and box.bg_color.a <= 0.6, "%s backing is about 0.55 alpha" % node_name)
			assert_true(box.bg_color.r + box.bg_color.g + box.bg_color.b < 0.1, "%s backing is dark" % node_name)
			var padding := [box.get_content_margin(SIDE_LEFT), box.get_content_margin(SIDE_TOP),
					box.get_content_margin(SIDE_RIGHT), box.get_content_margin(SIDE_BOTTOM)]
			assert_eq(padding, [4.0, 4.0, 4.0, 4.0], "%s backing padding is 4 px" % node_name)
		assert_eq(label.get_theme_color("font_outline_color"), Color(0, 0, 0, 1), "%s outline is black" % node_name)
		assert_true(label.get_theme_constant("outline_size") > 0, "%s has an outline" % node_name)
	await _free_hud(hud)
	return true


## The message never overlaps the battery bar, the minimap (open), the
## minimap label/legend, the radar/puzzle labels, the objective, the task
## panel or the inventory — and it stacks above the hint and the prompt.
func test_message_never_overlaps_hud() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	assert_true((hud.get_node("Minimap") as Control).visible, "minimap is open for the overlap checks")
	for sample in MESSAGE_SAMPLES:
		hud.show_message(sample)
		await _settle()
		var msg := _rect(hud, "MessageLabel")
		assert_true((hud.get_node("MessageLabel") as Label).visible, "message is shown: %s" % sample)
		assert_true(msg.size.x > 0.0 and msg.size.y > 0.0, "message has a rect: %s" % sample)
		assert_true(VIEWPORT.encloses(msg), "message stays on screen: %s" % sample)
		for blocker in MESSAGE_BLOCKERS:
			assert_true(not msg.intersects(_rect(hud, blocker)), "message clears %s: %s" % [blocker, sample])
	# With the hint and the prompt up too: three lines stacked, no overlap.
	hud.set_stage_hint(LONGEST_HINT)
	hud.show_prompt("E — استفاده از کنسول")
	hud.show_message(MESSAGE_SAMPLES[1])
	await _settle()
	var message_rect := _rect(hud, "MessageLabel")
	var hint_rect := _rect(hud, "HintLabel")
	var prompt_rect := _rect(hud, "PromptLabel")
	assert_true(not message_rect.intersects(hint_rect), "message clears the hint line")
	assert_true(not message_rect.intersects(prompt_rect), "message clears the prompt")
	assert_true(not hint_rect.intersects(prompt_rect), "hint clears the prompt")
	assert_true(message_rect.end.y <= hint_rect.position.y, "message sits above the hint line")
	assert_true(VIEWPORT.encloses(hint_rect) and VIEWPORT.encloses(prompt_rect), "hint and prompt stay on screen")
	for blocker in MESSAGE_BLOCKERS:
		assert_true(not hint_rect.intersects(_rect(hud, blocker)), "hint clears %s" % blocker)
		assert_true(not prompt_rect.intersects(_rect(hud, blocker)), "prompt clears %s" % blocker)
	await _free_hud(hud)
	return true


## The backing is the label's own stylebox, so it can never outlive the
## text: every show/hide path hides label and backing together.
func test_message_and_prompt_visibility() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	var message := hud.get_node("MessageLabel") as Label
	hud.show_message("باتری کم است!")
	assert_true(message.visible, "show_message shows the message")
	assert_true(not (hud.get_node("MessageTimer") as Timer).is_stopped(), "show_message starts the 3 s timer")
	hud._on_message_timer_timeout()
	assert_true(not message.visible, "the timeout hides the message with its backing")
	hud.show_message("")
	assert_true(not message.visible, "an empty message shows no empty backing box")
	var prompt := hud.get_node("PromptLabel") as Label
	hud.show_prompt("E — استفاده از کنسول")
	assert_true(prompt.visible, "show_prompt shows the prompt")
	hud.hide_prompt()
	assert_true(not prompt.visible, "hide_prompt hides the prompt")
	var hint := hud.get_node("HintLabel") as Label
	hud.set_stage_hint(LONGEST_HINT)
	assert_true(hint.visible, "set_stage_hint shows the hint")
	hud.clear_hint()
	assert_true(not hint.visible, "clear_hint hides the hint")
	await _free_hud(hud)
	return true


func test_task_list_defaults() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	var rows := _rows(hud)
	var radar_font := (hud.get_node("RadarLabel") as Label).get_theme_font("font")
	assert_eq(rows.size(), 5, "task list has 5 rows")
	assert_eq(_marks(hud), _marks_for("APPPP"), "task 0 starts active, the others pending")
	for i in 5:
		assert_true(rows[i].text.ends_with(TASK_TITLES[i]), "task %d shows its title" % i)
		assert_eq(rows[i].text_direction, Control.TEXT_DIRECTION_RTL, "task %d is explicitly RTL" % i)
		assert_true(rows[i].get_theme_font("font") == radar_font, "task %d uses the same font as the other labels" % i)
	assert_eq(HudScript.TASK_MARK_DONE, "✓", "the done mark is the check mark")
	assert_true(HudScript.TASK_MARK_PENDING != HudScript.TASK_MARK_ACTIVE and HudScript.TASK_MARK_ACTIVE != HudScript.TASK_MARK_DONE and HudScript.TASK_MARK_PENDING != HudScript.TASK_MARK_DONE, "the three marks differ")
	await _free_hud(hud)
	return true


## Each call changes only its own row.
func test_task_methods_update_marks() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	hud.set_task_done(0)
	assert_eq(_marks(hud), _marks_for("DPPPP"), "set_task_done(0) ticks task 0")
	hud.set_task_active(1)
	assert_eq(_marks(hud), _marks_for("DAPPP"), "set_task_active(1) activates task 1")
	hud.set_task_done(1)
	assert_eq(_marks(hud), _marks_for("DDPPP"), "set_task_done(1) ticks task 1")
	hud.set_task_active(2)
	assert_eq(_marks(hud), _marks_for("DDAPP"), "set_task_active(2) activates task 2")
	hud.set_task_done(4)
	assert_eq(_marks(hud), _marks_for("DDAPD"), "set_task_done(4) ticks the last task, nothing else moves")
	hud.set_task_done(1)
	assert_eq(_marks(hud), _marks_for("DDAPD"), "ticking a done task again changes nothing")
	hud.set_task_active(0)
	assert_eq(_marks(hud), _marks_for("ADAPD"), "a done task can be made active again, only its own row moves")
	assert_eq(_titles(hud), TASK_TITLES, "the titles survive every state change")
	var rows := _rows(hud)
	assert_eq(rows[0].get_theme_color("font_color"), HudScript.TASK_COLOR_ACTIVE, "an active row uses the active color")
	assert_eq(rows[1].get_theme_color("font_color"), HudScript.TASK_COLOR_DONE, "a done row uses the done color")
	assert_eq(rows[3].get_theme_color("font_color"), HudScript.TASK_COLOR_PENDING, "a pending row uses the pending color")
	await _free_hud(hud)
	return true


func test_task_out_of_range_ignored() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	var before: Array = []
	for row in _rows(hud):
		before.append(row.text)
	for bad in [-1, 5, 6, 99, -100]:
		hud.set_task_active(bad)
		hud.set_task_done(bad)
	var after: Array = []
	for row in _rows(hud):
		after.append(row.text)
	assert_eq(after, before, "out-of-range task indexes change nothing")
	hud.set_task_done(4)
	assert_eq(_marks(hud), _marks_for("APPPD"), "the list still works after ignored calls")
	await _free_hud(hud)
	return true


## The level's _ready runs before the HUD's, so a task call can arrive
## while the rows do not exist yet: it must not crash and must be kept.
func test_task_calls_before_ready() -> bool:
	var hud: CanvasLayer = (load(HUD_SCENE) as PackedScene).instantiate()
	hud.set_task_done(2)
	hud.set_task_active(3)
	hud.set_task_done(99)
	root.add_child(hud)
	await _settle()
	assert_eq(_marks(hud), _marks_for("APDAP"), "task calls made before _ready are kept and painted")
	await _free_hud(hud)
	return true


## The task panel sits in a free spot: clear of every other HUD element
## (message, hint and prompt shown), on screen, dark, mouse-transparent.
func test_task_panel_layout() -> bool:
	var hud: CanvasLayer = _make_hud()
	await _settle()
	hud.set_stage_hint(LONGEST_HINT)
	hud.show_prompt("E — استفاده از کنسول")
	hud.show_message(MESSAGE_SAMPLES[1])
	await _settle()
	var panel := _rect(hud, "TaskPanel")
	assert_true(VIEWPORT.encloses(panel), "task panel is on screen")
	for node_name in ["BatteryBar", "Minimap", "MinimapLabel", "MinimapLegend", "RadarLabel",
			"PuzzlesLabel", "ObjectiveLabel", "InventoryLabel", "MessageLabel", "HintLabel", "PromptLabel"]:
		assert_true(not panel.intersects(_rect(hud, node_name)), "task panel clears %s" % node_name)
	var panel_node := hud.get_node("TaskPanel") as PanelContainer
	var box := panel_node.get_theme_stylebox("panel") as StyleBoxFlat
	assert_true(box != null, "task panel has a flat dark backing")
	if box != null:
		assert_true(box.bg_color.a >= 0.5 and box.bg_color.a <= 0.6, "task panel backing is about 0.55 alpha")
	assert_eq(panel_node.mouse_filter, Control.MOUSE_FILTER_IGNORE, "task panel ignores the mouse")
	await _free_hud(hud)
	return true
