extends SceneTree
## Communications room audio (job 3): the sounds go through the existing
## AudioManager (group "audio", play(name)) by name only; no audio file and
## no change to audio_manager.gd. The checks use a recording stand-in for the
## AudioManager (it is first in the group), so they read which sound each
## event asks for.
## - ring turn -> click; beat tap -> blip; gate opens -> hydraulic;
## - puzzle solved -> chime (the wiring's own); AI broken-off message -> glitch.
## Finale (patches 4 and 5): the finale starts in silence (the lights go down);
## when the shake begins it plays sting, then zap once; the lights coming back
## play sting; the core's shutdown plays sting (and no chime with it); each
## once. No sound without an AudioManager.
## Coolant puzzle (patch 6): the AI's warning plays glitch, its turn plays zap,
## each once; a skipped turn, a closed popup and a solved grid are silent.
## Core console (patch 7): the AI's warning before it cuts the guide plays one
## glitch (from round two on); cutting the guide, a closed popup and round one
## are silent.
## Patch 9: opening a task is quiet (the banner is a soft beep); the heavy,
## frightening moment is the end of the finale's message (the AI's voice, then a
## crash of static), once.
## Gate rings (patch 8): the AI's warning plays one glitch, its slip one zap
## (and no click); the player's own turns still click; a closed popup is silent.
## Run: godot --headless --path . --script res://scripts/tests/test_audio_communications.gd
## Exit 0 = all checks pass.

const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/play_communications.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/gate_communications.tscn")
const AUDIO_SCRIPT: GDScript = preload("res://scripts/audio/audio_manager.gd")
const RINGS_PATH := "res://scripts/levels/rooms/communications/rings_communications.gd"
const BEAT_PATH := "res://scripts/levels/rooms/communications/beat_communications.gd"
const GLITCH_PATH := "res://scripts/levels/rooms/communications/glitch_communications.gd"
const GATE_PATH := "res://scripts/levels/rooms/communications/gate_communications.gd"
const FINALE_PATH := "res://scripts/levels/rooms/communications/finale_communications.gd"
const ROOM_PATH := "res://scripts/levels/rooms/communications/communications.gd"
const MODULE_DIR := "res://scripts/levels/rooms/communications/"
const PIPES_PATH := "res://scripts/levels/rooms/communications/pipes_communications.gd"
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/communications/communications.tscn")
## The sound names the room asks for; the real AudioManager must know each.
const SOUNDS := {"turn": "click", "tap": "blip", "gate": "hydraulic", "solved": "chime", "glitch": "beep_s"}
## The finale's sounds (all existing AudioManager names).
const FINALE_SOUNDS := {"jolt": "sting", "shake": "zap", "end": "sting", "shutdown": "sting"}
## The heavy, frightening moment at the end of the message (patch 9).
const MESSAGE_END_SOUNDS := ["glitch", "noise"]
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


## How many times `sound_name` is in `played`.
func _count_of(played: Array, sound_name: String) -> int:
	var count := 0
	for entry in played:
		if entry == sound_name:
			count += 1
	return count


## Every sound name the module's scripts ask for by a quoted literal: after
## _play_sound(, in a *_SOUND constant, or in solved_sound.
func _module_sound_names() -> Array:
	var names: Array = []
	for file_name in DirAccess.get_files_at(MODULE_DIR):
		if not file_name.ends_with(".gd"):
			continue
		var src: String = FileAccess.get_file_as_string(MODULE_DIR + file_name)
		for line in src.split("\n"):
			if line.contains("_play_sound(\"") or line.contains("_SOUND := \"") or line.contains("solved_sound: String = \""):
				var literal: String = line.get_slice("\"", 1)
				if literal != "" and not names.has(literal):
					names.append(literal)
	names.sort()
	return names


## The pipe grid's hand-made layout: a trunk along row 1 and a T feeding the
## three valves; with `broken` the piece at (2, 1) is one quarter turn from right.
func _pipes_layout(pipes: Control, broken: bool) -> void:
	for i in pipes.COLS * pipes.ROWS:
		pipes.set_piece(i, 0, 0)
	for c in pipes.COLS:
		pipes.set_piece(pipes.cell_index(c, 1), 0, 1)
	pipes.set_piece(pipes.cell_index(4, 1), 2, 3)
	pipes.set_piece(pipes.cell_index(4, 0), 1, 1)
	pipes.set_piece(pipes.cell_index(4, 2), 2, 1)
	pipes.set_piece(pipes.cell_index(4, 3), 1, 0)
	if broken:
		pipes.set_piece(pipes.cell_index(2, 1), 0, 0)


## The AI's warning and turn in the pipe grid, and what they sound like. Five
## checks, always.
func _test_pipes_ai_sounds() -> void:
	var recorder3: Node = _make_recorder()
	var pipes: Control = (load(PIPES_PATH) as GDScript).new()
	root.add_child(pipes)
	pipes.size = Vector2(416, 180)
	await process_frame
	pipes.set_process(false)
	var turns := [0]
	pipes.interfered.connect(func(_cell): turns[0] += 1)
	_pipes_layout(pipes, true)
	pipes.begin_session()
	pipes.step(pipes.AI_FIRST_DELAY + 0.1)
	assert_eq(recorder3.played, [pipes.AI_WARN_SOUND], "the AI's warning plays one glitch, after the grace")
	pipes.step(0.3)
	pipes.step(pipes.AI_WARN_TIME)
	assert_eq([recorder3.played, turns[0]], [[pipes.AI_WARN_SOUND, pipes.AI_TURN_SOUND], 1], "its turn plays one zap, once")
	recorder3.played.clear()
	_pipes_layout(pipes, true)
	pipes.warn_cell = pipes.cell_index(2, 1)
	pipes.ai_left = 0.01
	pipes.step(0.02)
	assert_eq([recorder3.played, turns[0]], [[], 1], "a turn that would complete the path is skipped, silently")
	pipes.begin_session()
	pipes.active = false
	pipes.step(100.0)
	pipes.active = true
	pipes.locked = true
	pipes.step(100.0)
	assert_eq([recorder3.played, turns[0]], [[], 1], "a closed popup and a solved grid are silent")
	recorder3.queue_free()
	await process_frame
	pipes.locked = false
	pipes.temperature = 0.0
	_pipes_layout(pipes, true)
	pipes.begin_session()
	var tries := 0
	while turns[0] < 2 and tries < 100:
		pipes.step(0.5)
		tries += 1
	assert_eq([get_nodes_in_group("audio").size(), turns[0]], [0, 2], "without an AudioManager the AI still turns a pipe and nothing fails")
	pipes.queue_free()
	await process_frame


## Steps the heartbeat puzzle until it waits for the player.
func _beat_to_input(beat: Control) -> void:
	for i in 2000:
		if beat.phase == beat.PHASE_INPUT:
			return
		beat.step(0.1)


## Steps the puzzle by `seconds` in small chunks, with the player "present"
## (the idle replay never fires).
func _beat_wait(beat: Control, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		var chunk: float = minf(0.25, left)
		beat._idle = 0.0
		beat.step(chunk)
		left -= chunk


## The AI's jam in the heartbeat puzzle, and what it sounds like. Five checks,
## always.
func _test_beat_jam_sounds() -> void:
	var recorder4: Node = _make_recorder()
	var beat: Control = (load(BEAT_PATH) as GDScript).new()
	root.add_child(beat)
	beat.size = Vector2(416, 180)
	await process_frame
	beat.set_process(false)
	var hid := [0]
	beat.guide_hidden.connect(func(): hid[0] += 1)
	beat.reset()
	_beat_to_input(beat)
	_beat_wait(beat, 20.0)
	assert_eq([recorder4.played, hid[0]], [[], 0], "round one is never jammed, so it is silent")
	beat.reset()
	beat.round_index = 1
	beat.begin_session()
	_beat_to_input(beat)
	beat.jam_left = beat.JAM_WARN_TIME + 1.0
	_beat_wait(beat, 1.05)
	assert_eq([recorder4.played, beat.jam_warning], [[beat.JAM_WARN_SOUND], true], "the AI's warning plays one glitch")
	_beat_wait(beat, beat.JAM_WARN_TIME + 0.01)
	assert_eq([recorder4.played, beat.hidden_left > 0.0, hid[0]], [[beat.JAM_WARN_SOUND], true, 1], "cutting the guide is silent, one warning and one glitch only")
	recorder4.played.clear()
	beat.active = false
	beat.step(100.0)
	beat.active = true
	assert_eq(recorder4.played, [], "a closed popup is silent")
	recorder4.queue_free()
	await process_frame
	beat.jam_left = 100.0
	_beat_wait(beat, beat.JAM_HIDE_TIME + 0.05)
	beat.jam_left = beat.JAM_WARN_TIME + 0.5
	_beat_wait(beat, 0.6 + beat.JAM_WARN_TIME + 0.05)
	assert_eq([get_nodes_in_group("audio").size(), hid[0]], [0, 2], "without an AudioManager the AI still jams the guide and nothing fails")
	beat.queue_free()
	await process_frame


## The AI's warning and slip in the gate rings, and what they sound like. Five
## checks, always.
func _test_rings_ai_sounds() -> void:
	var recorder5: Node = _make_recorder()
	var rings: Control = (load(RINGS_PATH) as GDScript).new()
	root.add_child(rings)
	rings.size = Vector2(416, 180)
	await process_frame
	rings.set_process(false)
	var slips := [0]
	rings.slipped.connect(func(): slips[0] += 1)
	rings.reset(5)
	rings.step(rings.SLIP_FIRST_DELAY + 0.1)
	assert_eq([recorder5.played, rings.warning], [[rings.SLIP_WARN_SOUND], true], "the AI's warning plays one glitch, after the grace")
	rings.step(0.3)
	rings.step(rings.SLIP_WARN_TIME)
	assert_eq([recorder5.played, slips[0]], [[rings.SLIP_WARN_SOUND, rings.SLIP_SOUND], 1], "its slip plays one zap and no click")
	recorder5.played.clear()
	rings.rotate_ring(0, 1)
	assert_eq(recorder5.played, [rings.TURN_SOUND], "the player's own turn still clicks")
	recorder5.played.clear()
	rings.begin_session()
	rings.active = false
	rings.step(100.0)
	rings.active = true
	rings.locked = true
	rings.step(100.0)
	assert_eq([recorder5.played, slips[0]], [[], 1], "a closed popup and a solved puzzle are silent")
	recorder5.queue_free()
	await process_frame
	rings.locked = false
	rings.begin_session()
	var tries := 0
	while slips[0] < 2 and tries < 100:
		rings.step(0.5)
		tries += 1
	assert_eq([get_nodes_in_group("audio").size(), slips[0]], [0, 2], "without an AudioManager the AI still slides the ring and nothing fails")
	rings.queue_free()
	await process_frame


## The end of the finale's message: the AI's voice and a crash of static, once,
## and never at the start of the finale. The banner of a task is soft. Three
## checks, always.
func _test_message_end_sounds() -> void:
	var recorder6: Node = _make_recorder()
	var finale: CanvasLayer = (load(FINALE_PATH) as GDScript).new()
	root.add_child(finale)
	await process_frame
	finale.start()
	var guard := 0
	while finale.phase != finale.PHASE_HOLD and guard < 4000:
		finale.step(0.05)
		guard += 1
	var before_tail: Array = recorder6.played.duplicate()
	var heavy_before_end: bool = before_tail.has(MESSAGE_END_SOUNDS[1])
	finale.step(finale.MESSAGE_END_TAIL_DELAY + 0.05)
	assert_eq([before_tail.back(), heavy_before_end, recorder6.played.back()], [MESSAGE_END_SOUNDS[0], false, MESSAGE_END_SOUNDS[1]], "the last letter plays the AI's voice at once and the crash of static a moment later, not earlier")
	while finale.running and guard < 8000:
		finale.step(0.05)
		guard += 1
	assert_eq([_count_of(recorder6.played, MESSAGE_END_SOUNDS[0]), _count_of(recorder6.played, MESSAGE_END_SOUNDS[1]), recorder6.played.find(MESSAGE_END_SOUNDS[0]) > recorder6.played.find("zap")], [1, 1, true], "each of the two plays once, after the shake")
	var glitch_script: GDScript = load(GLITCH_PATH)
	assert_eq([glitch_script.GLITCH_SOUND, MESSAGE_END_SOUNDS.has(glitch_script.GLITCH_SOUND)], [SOUNDS["glitch"], false], "the banner shown when a task opens is a soft beep, not the heavy sounds")
	finale.queue_free()
	recorder6.queue_free()
	await process_frame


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
	var known_finale: Array = []
	for key in FINALE_SOUNDS:
		known_finale.append(real.has_sound(FINALE_SOUNDS[key]))
	assert_eq(known_finale, [true, true, true, true], "the AudioManager has the finale's sounds (sting and zap)")
	var unknown: Array = []
	var module_names: Array = _module_sound_names()
	for sound_name in module_names:
		if not real.has_sound(sound_name):
			unknown.append(sound_name)
	assert_true(unknown.is_empty() and module_names.has("sting") and module_names.has("zap"), "every sound name the module asks for already exists in the AudioManager (no new name)")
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
	assert_eq(recorder.played, [SOUNDS["glitch"]], "the broken-off message plays its soft beep")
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
	assert_true(recorder.played.has(SOUNDS["glitch"]) and not recorder.played.has("chime") and not recorder.played.has("glitch") and not recorder.played.has("sting") and not recorder.played.has("zap"), "opening the puzzle plays the AI's message as a soft beep: no chime and nothing heavy")
	panel.popup.close()
	recorder.played.clear()
	panel.solved.emit()
	assert_true(recorder.played.has("chime") and recorder.played.has("hydraulic"), "a solved puzzle chimes and its gate opens with hydraulic")
	play.queue_free()
	await process_frame
	recorder.queue_free()
	await process_frame

	# ---- Patch 4: the finale and the core's shutdown -----------------------
	var recorder2: Node = _make_recorder()
	var finale: CanvasLayer = (load(FINALE_PATH) as GDScript).new()
	root.add_child(finale)
	await process_frame
	var started: bool = finale.start()
	var started_again: bool = finale.start()
	assert_eq([started, started_again, recorder2.played], [true, false, []], "the finale starts in silence; starting it again while it runs is silent too")
	var snapshots: Array = []
	finale.step(0.5)
	finale.step(0.69)
	snapshots.append(recorder2.played.duplicate())
	finale.step(0.02)
	snapshots.append(recorder2.played.duplicate())
	finale.step(0.1)
	snapshots.append(recorder2.played.duplicate())
	finale.step(0.2)
	snapshots.append(recorder2.played.duplicate())
	assert_eq(snapshots, [[], ["sting"], ["sting"], ["sting", "zap"]], "the lights go down in silence; the shake begins with a sting and a zap follows once")
	var guard := 0
	while finale.phase != finale.PHASE_LIGHTS and guard < 4000:
		finale.step(0.05)
		guard += 1
	assert_eq([finale.phase == finale.PHASE_LIGHTS, recorder2.played], [true, ["sting", "zap", "glitch", "noise", "sting"]], "the end of the message plays the AI's voice and a crash of static, then the lights coming back play the end sting, each once")
	while finale.running and guard < 8000:
		finale.step(0.05)
		guard += 1
	finale.step(1.0)
	assert_eq([finale.phase == finale.PHASE_DONE, finale.running, paused, recorder2.played], [true, false, false, ["sting", "zap", "glitch", "noise", "sting"]], "the finale ends without a further sound and plays nothing afterwards")
	finale.queue_free()
	recorder2.played.clear()
	# In the room: a solved puzzle chimes once, the core's shutdown is one sting.
	var play2: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play2)
	await process_frame
	await process_frame
	play2.mission._close_board()
	await process_frame
	var room2: Node2D = play2.room
	var panel2: Node2D = room2.get_node("Panel")
	panel2.is_solved = true
	panel2.solved.emit()
	assert_eq([_count_of(recorder2.played, "chime"), _count_of(recorder2.played, "hydraulic")], [1, 1], "a solved puzzle plays one chime and its gate one hydraulic")
	recorder2.played.clear()
	var console2: Node2D = room2.get_node("CoreConsole")
	var core2: Node2D = room2.get_node("Core")
	console2.is_solved = true
	core2.arm()
	play2.player.global_position = core2.global_position
	await physics_frame
	await physics_frame
	assert_eq([_count_of(recorder2.played, "sting"), _count_of(recorder2.played, "chime"), _count_of(recorder2.played, "fanfare"), console2.is_completed], [1, 0, 0, true], "the core's shutdown plays one sting and no chime with it")
	play2.player.global_position = core2.global_position + Vector2(200, 0)
	await physics_frame
	play2.player.global_position = core2.global_position
	await physics_frame
	await physics_frame
	room2._on_core_touched(console2)
	assert_eq(_count_of(recorder2.played, "sting"), 1, "touching the core again, or sending the touch again, is silent")
	play2.queue_free()
	await process_frame
	recorder2.queue_free()
	await process_frame
	# Without an AudioManager nothing happens and nothing fails.
	var silent_finale: CanvasLayer = (load(FINALE_PATH) as GDScript).new()
	root.add_child(silent_finale)
	await process_frame
	var no_audio: int = get_nodes_in_group("audio").size()
	silent_finale.start()
	var silent_guard := 0
	while silent_finale.running and silent_guard < 8000:
		silent_finale.step(0.05)
		silent_guard += 1
	assert_eq([no_audio, silent_finale.phase == silent_finale.PHASE_DONE, paused], [0, true, false], "the finale runs to its end without an AudioManager")
	silent_finale.queue_free()
	var bare_room: Node2D = ROOM_SCENE.instantiate()
	bare_room.standalone = true
	root.add_child(bare_room)
	await process_frame
	var shutdowns: Array = []
	bare_room.core_shutdown.connect(func() -> void: shutdowns.append(1))
	bare_room._on_core_touched(bare_room.get_node("CoreConsole"))
	assert_eq([get_nodes_in_group("audio").size(), shutdowns.size()], [0, 1], "the core's shutdown without an AudioManager still reports once, silently")
	bare_room.queue_free()
	await process_frame
	# Source check: the finale's and the shutdown's sound names are constants at the top of their files.
	var finale_on_top: Array = []
	for pair in [[FINALE_PATH, "const JOLT_SOUND"], [FINALE_PATH, "const SHAKE_SOUND"], [FINALE_PATH, "const END_SOUND"], [ROOM_PATH, "const SHUTDOWN_SOUND"]]:
		var finale_src: String = FileAccess.get_file_as_string(pair[0])
		var finale_at: int = finale_src.find(pair[1])
		finale_on_top.append(finale_at >= 0 and finale_at < finale_src.find("\nfunc "))
	assert_eq(finale_on_top, [true, true, true, true], "the finale and shutdown sound names are constants at the top of their files")
	# Source check: the sound names are constants at the top of their files.
	var on_top: Array = []
	for pair in [[RINGS_PATH, "const TURN_SOUND"], [BEAT_PATH, "const TAP_SOUND"], [GATE_PATH, "const OPEN_SOUND"], [GLITCH_PATH, "const GLITCH_SOUND"]]:
		var src: String = FileAccess.get_file_as_string(pair[0])
		var at: int = src.find(pair[1])
		on_top.append(at >= 0 and at < src.find("\nfunc "))
	assert_eq(on_top, [true, true, true, true], "the ring, tap, gate and glitch sound names are constants at the top of their files")
	var pipes_before: int = _passed + _failed
	await _test_pipes_ai_sounds()
	var pipes_ran: int = _passed + _failed - pipes_before
	if pipes_ran != 5:
		_check(false, "_test_pipes_ai_sounds ran all its checks", "ran %d, expected 5" % pipes_ran)
	var beat_before: int = _passed + _failed
	await _test_beat_jam_sounds()
	var beat_ran: int = _passed + _failed - beat_before
	if beat_ran != 5:
		_check(false, "_test_beat_jam_sounds ran all its checks", "ran %d, expected 5" % beat_ran)
	var rings_before: int = _passed + _failed
	await _test_rings_ai_sounds()
	var rings_ran: int = _passed + _failed - rings_before
	if rings_ran != 5:
		_check(false, "_test_rings_ai_sounds ran all its checks", "ran %d, expected 5" % rings_ran)
	var end_before: int = _passed + _failed
	await _test_message_end_sounds()
	var end_ran: int = _passed + _failed - end_before
	if end_ran != 3:
		_check(false, "_test_message_end_sounds ran all its checks", "ran %d, expected 3" % end_ran)
	print("test_audio_communications: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
