extends Node
## Last Signal — wiring for medical_wing (rooms-sync, 2026-12-01).
##
## Standalone-only: the reassembly level owns the single wiring pass
## (O-5) and never uses this file.
##
## The old Phase-8 handlers are gone: the room mission is the NEW GAME
## medbay mission (missions 1-2), which has no puzzles / towers /
## transmit console / pickups — its API is stage / current_text() /
## blur_level / valves_opened, and it owns its own clue notes. What
## this file still does:
## - wire interactables that are NOT the mission's own (the mission
##   already connects its notes' `interacted` signal; wiring them
##   here too would show every clue text twice — the same exclusion
##   level_01.gd makes for MedbayNote, here by ancestry: any
##   interactable descended from the mission node is skipped);
## - push the mission's objective text to the HUD;
## - feed the minimap this room's outline;
## - forward the player's radar pulse to the minimap.

const MapData := preload("res://scripts/levels/rooms/medical_wing/ship_map_data_medical_wing.gd")

var _root: Node2D = null
var _player: CharacterBody2D = null
var _mission: Node = null
var _respawn_point: Vector2 = Vector2.ZERO


## Wire `root` (a standalone room's play root). The launcher passes its
## own root; the room's play script owns the player + mission.
func setup(root: Node2D, player: CharacterBody2D, mission: Node, respawn_point: Vector2) -> void:
	_root = root
	_player = player
	_mission = mission
	_respawn_point = respawn_point
	_wire_interactables()
	_root.set("current_area", MapData.AREA_NAME)
	if _player.has_signal("pulse_emitted"):
		_player.pulse_emitted.connect(_on_pulse_for_minimap)
	call_deferred("_update_objective_hud")
	call_deferred("_setup_minimap")


## The HUD is a child of the play root (added by play_medical_wing.gd
## before the mission), named "HUD". Check that exact node first, then
## the sibling path (a Main scene's HUD), then the group lookup.
## get_first_node_in_group("hud") can return a stale HUD from a
## just-freed scene (queue_free deletes at end of frame, but a
## deferred call can run while it still lingers in the group —
## measured 2026-11-12: the minimap stayed empty in the test suite
## because setup landed on the previous test's HUD).
func _get_hud() -> CanvasLayer:
	var own: Node = _root.get_node_or_null("HUD")
	if own is CanvasLayer:
		return own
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
	# the tree for a frame, and wiring tree-wide double-connects them.
	# Skip anything descended from the mission node: the mission owns
	# its clue notes and already connects their `interacted` signal
	# (to record the clue AND show the text) — wiring them here too
	# would show every clue text twice.
	for node in _root.get_tree().get_nodes_in_group("interactable"):
		if not _root.is_ancestor_of(node):
			continue
		if _mission != null and _mission.is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interacted)


func _on_interacted(node: Node) -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null and node.get("message") != null:
		hud.show_message(str(node.get("message")))


func _play_sound(sound_name: String) -> void:
	var audio: Node = _root.get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)
