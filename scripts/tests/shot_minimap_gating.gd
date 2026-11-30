extends SceneTree
## Screenshots for area-gated minimap (level01-no-minimap-medlab).
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1280x720x24 &
##   DISPLAY=:99 godot --path . --script res://scripts/tests/shot_minimap_gating.gd
## Six shots under ~/workspace/your_files/level01-minimap/work/renders/:
## level_01 + level_01_reassembled, each with the player in the Medical
## Wing (no minimap), the laboratory (no minimap) and the central
## corridor (minimap visible).

const OUT_DIR := "/home/hatch/workspace/your_files/level01-minimap/work/renders"
const MEDICAL := Vector2(1422, 1509)
const LAB := Vector2(1464, 597)
const CORRIDOR := Vector2(1560, 1050)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _shoot_main()
	await _shoot_reassembled()
	print("minimap gating shots saved")
	quit()


func _shoot_main() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var player: CharacterBody2D = main.get_node("Level01/Player")
	var camera: Camera2D = player.get_node("Camera2D")
	await _place_and_shoot(player, camera, MEDICAL, OUT_DIR + "/level01-medical.png")
	await _place_and_shoot(player, camera, LAB, OUT_DIR + "/level01-laboratory.png")
	await _place_and_shoot(player, camera, CORRIDOR, OUT_DIR + "/level01-corridor.png")
	main.queue_free()
	await process_frame


func _shoot_reassembled() -> void:
	var container := Node.new()
	root.add_child(container)
	var hud: CanvasLayer = load("res://scenes/ui/hud.tscn").instantiate()
	hud.name = "HUD"
	container.add_child(hud)
	var level: Node2D = load("res://scenes/levels/level_01_reassembled.tscn").instantiate()
	container.add_child(level)
	await process_frame
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	await _place_and_shoot(player, camera, MEDICAL, OUT_DIR + "/reassembled-medical.png")
	await _place_and_shoot(player, camera, LAB, OUT_DIR + "/reassembled-laboratory.png")
	await _place_and_shoot(player, camera, CORRIDOR, OUT_DIR + "/reassembled-corridor.png")
	container.queue_free()
	await process_frame


func _place_and_shoot(player: CharacterBody2D, camera: Camera2D, pos: Vector2, path: String) -> void:
	player.global_position = pos
	camera.reset_smoothing()
	for i in 5:
		await physics_frame
	for i in 10:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("saved " + path)
