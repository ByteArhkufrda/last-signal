extends SceneTree
## Floor bake — build tool (NOT a test). One-off; safe to re-run.
## Bakes the runtime-built floor visuals into their .tscn files, using
## Godot itself so the saved data is byte-identical to what the code
## built: instantiate each scene WITHOUT adding it to the tree (so
## _ready never runs), call only the floor-building functions, prune
## everything that is not floor, set scene ownership, pack and save.
## After this runs, the matching .gd floor builders must be removed
## (see the branch's .gd edits) or the floor would be built twice.
## Run: godot --headless --path . --script res://scripts/tests/bake_floor.gd
## Exit 0 = all scenes baked and saved.

const ROOM_SCENES := {
	"central_corridor": "res://scenes/levels/rooms/central_corridor/central_corridor.tscn",
	"command_center": "res://scenes/levels/rooms/command_center/command_center.tscn",
	"communications": "res://scenes/levels/rooms/communications/communications.tscn",
	"engine_room": "res://scenes/levels/rooms/engine_room/engine_room.tscn",
	"laboratory": "res://scenes/levels/rooms/laboratory/laboratory.tscn",
	"medical_wing": "res://scenes/levels/rooms/medical_wing/medical_wing.tscn",
	"pilot_cabin": "res://scenes/levels/rooms/pilot_cabin/pilot_cabin.tscn",
}


func _initialize() -> void:
	_bake_level_01()
	_bake_reassembled()
	for key in ROOM_SCENES.keys():
		_bake_room(key, ROOM_SCENES[key])
	print("bake_floor: all scenes baked")
	quit(0)


func _bake_level_01() -> void:
	var path := "res://scenes/levels/level_01.tscn"
	var level: Node2D = load(path).instantiate()
	_assert_not_baked(level, "level_01")
	# Build floor only (walls/props are built too, then pruned below).
	# NOTE: _build_walls() is NOT called here — ShipWalls stays code-built.
	level._build_ship_visual()
	level._build_medbay()
	level._build_lab()
	# Prune everything that is not floor.
	_prune_children(level.get_node("MedbayClinic"), ["MedbayFloor"])
	_prune_children(level.get_node("LabBlock"), ["LabFloor"])
	_set_owner_recursive(level.get_node("ShipMap"), level)
	_set_owner_recursive(level.get_node("MedbayClinic"), level)
	_set_owner_recursive(level.get_node("LabBlock"), level)
	_save(level, path)
	print("bake_floor: level_01 baked (ShipMap + MedbayFloor + LabFloor)")


func _bake_reassembled() -> void:
	var path := "res://scenes/levels/level_01_reassembled.tscn"
	var level: Node2D = load(path).instantiate()
	_assert_not_baked(level, "level_01_reassembled")
	# Only floor visual here: the reassembled level never built the
	# medbay/lab blocks; its rooms contribute collision only.
	level._build_ship_visual()
	_set_owner_recursive(level.get_node("ShipMap"), level)
	_save(level, path)
	print("bake_floor: level_01_reassembled baked (ShipMap)")


func _bake_room(key: String, path: String) -> void:
	var room: Node2D = load(path).instantiate()
	_assert_not_baked(room, key)
	room.set("standalone", true)
	room._build_ship_visual()
	if key == "laboratory":
		room._build_lab_floor_walls()
		_prune_children(room.get_node("LabBlock"), ["LabFloor"])
		_set_owner_recursive(room.get_node("LabBlock"), room)
	elif key == "medical_wing":
		room._build_clinic_floor_walls()
		room.get_node("MedbayClinicWalls").free()
		_set_owner_recursive(room.get_node("MedbayFloor"), room)
	_set_owner_recursive(room.get_node("ShipMap"), room)
	_save(room, path)
	print("bake_floor: room %s baked" % key)


## Refuse to bake twice: a scene that already has a baked ShipMap
## would gain a duplicate one (Godot auto-renames the second to
## ShipMap@2), silently corrupting the scene.
func _assert_not_baked(root: Node, label: String) -> void:
	if root.get_node_or_null("ShipMap") != null:
		push_error("bake_floor: %s already has a baked ShipMap — refusing to double-bake" % label)
		quit(1)


## Free every direct child of `parent` except the named keepers.
func _prune_children(parent: Node, keep: Array) -> void:
	for ch in parent.get_children():
		if not keep.has(String(ch.name)):
			ch.free()


## Scene ownership is what PackedScene.pack() saves: set it on the
## node and every descendant (runtime-built nodes have owner == null).
func _set_owner_recursive(node: Node, owner: Node) -> void:
	node.owner = owner
	for ch in node.get_children():
		_set_owner_recursive(ch, owner)


func _save(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("bake_floor: pack failed for %s: %s" % [path, err])
		quit(1)
		return
	err = ResourceSaver.save(packed, path)
	if err != OK:
		push_error("bake_floor: save failed for %s: %s" % [path, err])
		quit(1)
