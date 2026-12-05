extends SceneTree
## Floor snapshot — build tool (NOT a test).
## Dumps the runtime floor state (ShipMap sprite + per-cell floor sprites)
## of level_01, the reassembled level, and all 7 standalone rooms to JSON,
## so a bake can be verified cell-for-cell against the code-built baseline.
## Run: godot --headless --path . --script res://scripts/tests/snapshot_floor.gd -- --out=/tmp/floor_before.json
## Exit 0 = snapshot written.

const ROOMS := ["central_corridor", "command_center", "communications",
	"engine_room", "laboratory", "medical_wing", "pilot_cabin"]


func _initialize() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if out == "":
		push_error("snapshot_floor: --out=<path> required")
		quit(1)
		return
	await _run(out)
	quit(0)


func _run(out: String) -> void:
	var data := {}
	# --- level_01 (full _ready: ship, walls, medbay, lab, doors). ---
	var level: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	data["level_01"] = _snap_level(level)
	# --- reassembled level (rooms flattened, own ShipMap). ---
	var reasm: Node2D = load("res://scenes/levels/level_01_reassembled.tscn").instantiate()
	root.add_child(reasm)
	await process_frame
	await process_frame
	data["reassembled"] = _snap_level(reasm)
	# --- standalone rooms (direct instance, standalone = true). ---
	var rooms := {}
	for key in ROOMS:
		var room: Node2D = load("res://scenes/levels/rooms/%s/%s.tscn" % [key, key]).instantiate()
		room.set("standalone", true)
		root.add_child(room)
		await process_frame
		await process_frame
		rooms[key] = _snap_room(room)
	data["rooms"] = rooms
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	print("snapshot_floor: wrote " + out)


func _snap_level(level: Node) -> Dictionary:
	var d := {}
	var ship: Node = level.get_node_or_null("ShipMap")
	d["ShipMap"] = _snap_sprite(ship) if ship != null else null
	d["MedbayFloor"] = _snap_floor_layer(level.get_node_or_null("MedbayClinic/MedbayFloor"))
	d["LabFloor"] = _snap_floor_layer(level.get_node_or_null("LabBlock/LabFloor"))
	return d


func _snap_room(room: Node) -> Dictionary:
	var d := {}
	var ship: Node = room.get_node_or_null("ShipMap")
	d["ShipMap"] = _snap_sprite(ship) if ship != null else null
	d["MedbayFloor"] = _snap_floor_layer(room.get_node_or_null("MedbayFloor"))
	d["LabFloor"] = _snap_floor_layer(room.get_node_or_null("LabBlock/LabFloor"))
	return d


func _snap_floor_layer(layer: Node) -> Variant:
	if layer == null:
		return null
	var cells := []
	for spr in layer.get_children():
		if spr is Sprite2D:
			var rec := _snap_sprite(spr)
			rec["name"] = spr.name
			cells.append(rec)
	cells.sort_custom(func(a, b): return String(a["name"]) < String(b["name"]))
	return {"count": cells.size(), "z_index": layer.z_index, "cells": cells}


func _snap_sprite(spr: Node) -> Dictionary:
	var d := {"position": [spr.position.x, spr.position.y],
		"scale": [spr.scale.x, spr.scale.y],
		"z_index": spr.z_index,
		"centered": (spr as Sprite2D).centered,
		"texture_filter": (spr as Sprite2D).texture_filter}
	var tex: Texture2D = (spr as Sprite2D).texture
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		d["atlas"] = (at.atlas as Texture2D).resource_path
		d["region"] = [at.region.position.x, at.region.position.y, at.region.size.x, at.region.size.y]
	elif tex != null:
		d["texture"] = tex.resource_path
	else:
		d["texture"] = null
	return d
