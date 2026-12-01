extends Node
## Last Signal — wiring for laboratory (self-contained copy, 2026-11-30;
## rewritten 2026-12-01 for the ORION lab puzzles).
##
## Standalone-only: the reassembly level owns the single wiring pass
## (O-5) and never uses this file. The old Phase-8 handlers are gone
## with the old mission (no puzzles/towers/consoles/pickups API any
## more): the lab mission owns its own chips, so this wiring SKIPS
## interactables that are descendants of the mission node (the
## level_01 precedent: level_01 explicitly skips MedbayNote because
## the mission already connects the notes' `interacted` signal —
## wiring them here too would show every chip log twice). What stays:
## the minimap setup (room outline), the objective HUD update via
## _mission.current_text(), and the pulse ring
## (_player.pulse_emitted -> hud.mark_minimap_enemies).

const MapData := preload("res://scripts/levels/rooms/laboratory/ship_map_data_laboratory.gd")
const FX_RING_SCENE: PackedScene = preload("res://scenes/levels/rooms/laboratory/fx_ring_laboratory.tscn")

var _root: Node2D = null
var _player: CharacterBody2D = null
var _mission: Node = null
var _respawn_point: Vector2 = Vector2.ZERO
var _puzzles_solved: int = 0


## Wire `root` (a standalone room's play root). The launcher passes its
## own root; the room's play script owns the player + mission.
func setup(root: Node2D, player: CharacterBody2D, mission: Node, respawn_point: Vector2) -> void:
	_root = root
	_player = player
	_mission = mission
	_respawn_point = respawn_point
	_wire_interactables()
	_root.set("current_area", MapData.AREA_NAME)
	_player.pulse_emitted.connect(_on_pulse_for_minimap)
	call_deferred("_update_objective_hud")
	call_deferred("_setup_minimap")


func puzzles_solved() -> int:
	return _puzzles_solved


## The HUD is a sibling of the level under Main. Resolve it by the
## sibling path first: get_first_node_in_group("hud") can return a
## stale HUD from a just-freed scene (queue_free deletes at end of
## frame, but a deferred call can run while it still lingers in the
## group — measured 2026-11-12: the minimap stayed empty in the test
## suite because setup landed on the previous test's HUD). Falls back
## to the group lookup for level-only tests, where there is no Main.
func _get_hud() -> CanvasLayer:
	var parent: Node = _root.get_parent()
	if parent != null:
		var sibling: Node = parent.get_node_or_null("HUD")
		if sibling is CanvasLayer:
			return sibling
	return _root.get_tree().get_first_node_in_group("hud")


func _update_objective_hud() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(_mission.current_text())


## Show the hint for the mission's current stage (the standing guide:
## which key to press next). Null-safe in level-only tests (no HUD).
func _update_stage_hint() -> void:
	# No mission in this version: the standing hint stays hidden.
	pass


## Feed the minimap this room's outline. Null-safe in level-only tests
## (no HUD there).
func _setup_minimap() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud == null:
		return
	var areas: Array = [{"name": MapData.AREA_NAME, "rect": MapData.AREA_RECT, "tint": Color(0, 0, 0, 0)}]
	var no_walls: Array[Rect2] = []
	hud.setup_minimap(areas, no_walls, _player, [], [], [])
	hud.set_minimap_outline(MapData.floor_polygons(), MapData.hole_polygons())
	hud.set_minimap_area(str(_root.get("current_area")))


func _on_pulse_for_minimap(origin: Vector2, radius: float) -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.mark_minimap_enemies(origin, radius)


func _wire_interactables() -> void:
	# Scope to this room's own subtree: a freed level's nodes linger in
	# the tree for a frame, and a revealed hidden object is in BOTH groups
	# ("hidden" + "interactable") — wiring tree-wide double-connects it.
	# The mission's chips are NOT wired here: the mission already
	# connects their `interacted` signal (to record the chip, show
	# the log and play its pattern) — wiring them here too would
	# show every chip log twice (same precedent as MedbayNote in
	# level_01.gd _wire_interactables).
	for node in _root.get_tree().get_nodes_in_group("interactable"):
		if not _root.is_ancestor_of(node):
			continue
		if _mission != null and _mission.is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interacted)
	for node in _root.get_tree().get_nodes_in_group("hidden"):
		if not _root.is_ancestor_of(node):
			continue
		if _mission != null and _mission.is_ancestor_of(node):
			continue
		if node.has_signal("revealed"):
			node.revealed.connect(_on_interacted)


func _on_interacted(node: Node) -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null and node.get("message") != null:
		hud.show_message(str(node.get("message")))


# Phase 9 helpers: sound + one-shot ring effect. Both are null-safe in
# level-only tests, where there is no AudioManager.
func _play_sound(sound_name: String) -> void:
	var audio: Node = _root.get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _spawn_ring(pos: Vector2, color: Color, radius: float) -> void:
	var ring: Node2D = FX_RING_SCENE.instantiate()
	ring.position = pos
	ring.ring_color = color
	ring.max_radius = radius
	_root.add_child(ring)


func _on_player_caught() -> void:
	_player.global_position = _respawn_point
	_player.velocity = Vector2.ZERO
	_play_sound("sting")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.flash(Color(1.0, 0.2, 0.2))
		hud.show_message("ربات امنیتی تو را گرفت! به ورودی برگشتی.")
