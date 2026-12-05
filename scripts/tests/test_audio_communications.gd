extends SceneTree
## Communications room audio (job 3): the sounds go through the existing
## AudioManager (group "audio", play(name)) by name only; no audio file and
## no change to audio_manager.gd. The checks use a recording stand-in for the
## AudioManager (it is first in the group), so they read which sound each
## event asks for.
## - ring turn -> click; beat tap -> blip; gate opens -> hydraulic;
## - puzzle solved -> chime (the wiring's own); AI broken-off message -> glitch.
## Run: godot --headless --path . --script res://scripts/tests/test_audio_communications.gd
## Exit 0 = all checks pass.

const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/play_communications.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/gate_communications.tscn")
const AUDIO_SCRIPT: GDScript = preload("res://scripts/audio/audio_manager.gd")
const RINGS_PATH := "res://scripts/levels/rooms/communications/rings_communications.gd"
const BEAT_PATH := "res://scripts/levels/rooms/communications/beat_communications.gd"
const GLITCH_PATH := "res://scripts/levels/rooms/communications/glitch_communications.gd"
const GATE_PATH := "res://scripts/levels/rooms/communications/gate_communications.gd"
## The sound names the room asks for; the real AudioManager must know each.
const SOUNDS := {"turn": "click", "tap": "blip", "gate": "hydraulic", "solved": "chime", "glitch": "glitch"}
const RECORDER_SOURCE := "extends Node\nvar played: Array = []\nfunc play(sound_name: String) -> void:\n\tplayed.append(sound_name)\n"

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


## A stand-in AudioManager that only records the names it is asked to play.
func _make_recorder() -> Node:
	var script := GDScript.new()
	script.source_code = RECORDER_SOURCE
	script.reload()
	var recorder := Node.new()
	recorder.set_script(script)
	recorder.add_to_group("audio")
	root.add_child(recorder)
	return recorder


func _run() -> void:
	await process_frame
	paused = false
	# The real AudioManager knows every sound the room asks for.
	var real: Node = AUDIO_SCRIPT.new()
	root.add_child(real)
	await process_frame
	var known: Array = []
	for key in SOUNDS:
		known.append(real.has_sound(SOUNDS[key]))
	assert_eq(known, [true, true, true, true, true], "the AudioManager has click, blip, hydraulic, chime and glitch")
	real.queue_free()
	await process_frame

	var recorder: Node = _make_recorder()

	# Ring turns.
	var rings: Control = (load(RINGS_PATH) as GDScript).new()
	root.add_child(rings)
	rings.size = Vector2(416, 180)
	rings.scramble(7)
	assert_eq(recorder.played, [], "scrambling the rings makes no sound")
	rings.rotate_ring(0, 1)
	assert_eq(recorder.played, ["click"], "turning a ring plays click")
	rings.rotate_ring(0, 0)
	rings.rotate_ring(9, 1)
	assert_eq(recorder.played, ["click"], "an ignored turn is silent")
	rings.handle_direction(Vector2i.RIGHT)
	rings.handle_direction(Vector2i.DOWN)
	assert_eq(recorder.played, ["click", "click"], "a key turn clicks, picking another ring does not")
	rings.locked = true
	rings.rotate_ring(0, 1)
	assert_eq(recorder.played.size(), 2, "locked rings are silent")
	rings.queue_free()
	recorder.played.clear()

	# Beat taps.
	var beat: Control = (load(BEAT_PATH) as GDScript).new()
	root.add_child(beat)
	beat.size = Vector2(416, 180)
	beat.reset()
	assert_eq(beat.press(), false, "a tap while the pattern is shown is ignored")
	assert_eq(recorder.played, [], "an ignored tap is silent")
	for i in 2000:
		if beat.phase == beat.PHASE_INPUT:
			break
		beat.step(0.1)
	assert_eq(beat.press(), true, "a tap in the input phase counts")
	assert_eq(recorder.played, ["blip"], "an accepted tap plays blip")
	beat.queue_free()
	recorder.played.clear()

	# Gate opening (once).
	var gate: StaticBody2D = GATE_SCENE.instantiate()
	root.add_child(gate)
	await process_frame
	gate.open()
	gate.open()
	assert_eq(recorder.played, ["hydraulic"], "a gate opening plays hydraulic, once")
	gate.queue_free()
	recorder.played.clear()

	# The AI's broken-off message.
	var glitch: CanvasLayer = (load(GLITCH_PATH) as GDScript).new()
	root.add_child(glitch)
	await process_frame
	glitch.show_text("آزمایش… [قطع شد]")
	assert_eq(recorder.played, ["glitch"], "the broken-off message plays glitch")
	glitch.queue_free()
	recorder.played.clear()

	# In the room: a solved puzzle chimes (the wiring), its gate opens, the
	# first opening of a puzzle plays the AI's message.
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	await process_frame
	play.mission._close_board()
	await process_frame
	var manager: Node = play.get_node_or_null("AudioManager")
	assert_true(manager != null and manager.is_in_group("audio"), "the play scene has its AudioManager in group audio")
	if manager != null:
		assert_eq(manager.process_mode, Node.PROCESS_MODE_ALWAYS, "the AudioManager keeps playing while a popup pauses the tree")
	var panel: Node2D = play.room.get_node("Panel")
	play.player.inventory["keycard"] = 1
	panel.interact()
	assert_true(panel.popup != null and panel.popup.is_open, "the gate panel opens its popup")
	assert_true(recorder.played.has("glitch") and not recorder.played.has("chime"), "opening the puzzle plays the AI's message, not the solved chime")
	panel.popup.close()
	recorder.played.clear()
	panel.solved.emit()
	assert_true(recorder.played.has("chime") and recorder.played.has("hydraulic"), "a solved puzzle chimes and its gate opens with hydraulic")
	play.queue_free()
	await process_frame
	recorder.queue_free()
	await process_frame

	# Source check: the sound names are constants at the top of their files.
	var on_top: Array = []
	for pair in [[RINGS_PATH, "const TURN_SOUND"], [BEAT_PATH, "const TAP_SOUND"], [GATE_PATH, "const OPEN_SOUND"], [GLITCH_PATH, "const GLITCH_SOUND"]]:
		var src: String = FileAccess.get_file_as_string(pair[0])
		var at: int = src.find(pair[1])
		on_top.append(at >= 0 and at < src.find("\nfunc "))
	assert_eq(on_top, [true, true, true, true], "the ring, tap, gate and glitch sound names are constants at the top of their files")
	print("test_audio_communications: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
