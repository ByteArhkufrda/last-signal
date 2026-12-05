extends SceneTree
## HUD: every label holds Persian text, so each one is explicit RTL
## (text_direction = 2), not "inherited" (3). The three labels on the left
## edge are right-aligned inside their box too, so their text starts from
## the right like the rest of the Persian UI.
## Run: godot --headless --path . --script res://scripts/tests/test_hud_rtl.gd
## Exit 0 = all checks pass.

const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const HUD_PATH := "res://scenes/ui/hud.tscn"
const LABEL_NAMES := [
	"PromptLabel", "MessageLabel", "ObjectiveLabel", "RadarLabel", "PuzzlesLabel",
	"MinimapLabel", "MinimapLegend", "InventoryLabel", "HintLabel",
]
## Labels in the left corners: right-aligned. The others are centred.
const LEFT_EDGE_NAMES := ["RadarLabel", "PuzzlesLabel", "InventoryLabel"]

var _passed := 0
var _failed := 0


func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("PASS: " + label + (" — " + detail if detail != "" else ""))
	else:
		_failed += 1
		print("FAIL: " + label + (" — " + detail if detail != "" else ""))


func assert_true(ok: bool, label: String) -> void:
	_check(ok, label)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	var ok: bool = actual == expected
	_check(ok, label, "" if ok else "got %s, expected %s" % [str(actual), str(expected)])


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	root.add_child(hud)
	await process_frame
	var labels: Array = hud.find_children("*", "Label", true, false)
	assert_eq(labels.size(), LABEL_NAMES.size(), "the HUD has the nine labels")
	var directions: Array = []
	for label_name in LABEL_NAMES:
		var label := hud.get_node_or_null(label_name) as Label
		directions.append(label != null and label.text_direction == Control.TEXT_DIRECTION_RTL)
	assert_eq(directions, [true, true, true, true, true, true, true, true, true], "every named label is explicit RTL")
	var inherited := 0
	for label in labels:
		if (label as Label).text_direction == Control.TEXT_DIRECTION_INHERITED:
			inherited += 1
	assert_eq(inherited, 0, "no label is left on inherited direction")
	var alignments := {}
	for label_name in LABEL_NAMES:
		alignments[label_name] = (hud.get_node(label_name) as Label).horizontal_alignment
	var expected_alignments := {}
	for label_name in LABEL_NAMES:
		var left_edge: bool = LEFT_EDGE_NAMES.has(label_name)
		if left_edge:
			expected_alignments[label_name] = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			expected_alignments[label_name] = HORIZONTAL_ALIGNMENT_CENTER
	assert_eq(alignments, expected_alignments, "the left-edge labels are right-aligned, the others stay centred")
	# Setting text through the HUD's own API keeps the direction.
	hud.set_objective("هدف: آزمایش")
	hud.show_message("پیام آزمایشی")
	hud.set_radar_status("رادار آماده است")
	hud.set_puzzles_solved(1, 3)
	hud.set_inventory_text("وسایل: کارت")
	var kept: Array = []
	for label_name in LABEL_NAMES:
		kept.append((hud.get_node(label_name) as Label).text_direction == Control.TEXT_DIRECTION_RTL)
	assert_eq(kept, [true, true, true, true, true, true, true, true, true], "the direction stays RTL after the HUD sets new text")
	hud.queue_free()
	await process_frame
	# Source check: the scene file itself has no inherited direction left.
	var src: String = FileAccess.get_file_as_string(HUD_PATH)
	assert_eq([src.count("text_direction = 3"), src.count("text_direction = 2")], [0, 9], "hud.tscn holds nine explicit RTL labels and no inherited one")
	print("test_hud_rtl: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
