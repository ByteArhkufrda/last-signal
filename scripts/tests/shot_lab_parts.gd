extends SceneTree
## Diagnostic: screenshots of every part of the Lab (room 3, splurt).
## Headless Godot renders nothing, so run under Xvfb:
##   Xvfb :99 -screen 0 1280x720x24 &
##   DISPLAY=:99 godot --path . --resolution 1280x720 --script res://scripts/tests/shot_lab_parts.gd
## Saves ~/workspace/your_files/lab-splurt/work/renders/NN_<name>.png:
## one overview, one wide shot at spawn, then 2x close-ups centered
## on each area. Focus points are pixel centers computed from the
## lab_summary.json area bboxes (converted: row 0 = north).
## Areas: overview, spawn_wide, breakroom, burnchamber, checkpoint, cytology, explab, firing_range, freezerchamber, genetics, mechbay, ordnance, ordnance_storage, rd_office, research, robotics_lab, science_lab, server, testlab, xenobiology.

const SHOTS := [
	["00_overview", Vector2(784, 832), 0.45],
	["01_spawn_wide", Vector2(464, 496), 1.0],
	["02_breakroom", Vector2(480, 704), 2.0],
	["03_burnchamber", Vector2(1024, 992), 2.0],
	["04_checkpoint", Vector2(480, 544), 2.0],
	["05_cytology", Vector2(480, 1072), 2.0],
	["06_explab", Vector2(832, 1232), 2.0],
	["07_firing_range", Vector2(928, 1424), 2.0],
	["08_freezerchamber", Vector2(784, 816), 2.0],
	["09_genetics", Vector2(1008, 256), 2.0],
	["10_mechbay", Vector2(192, 176), 2.0],
	["11_ordnance", Vector2(960, 864), 2.0],
	["12_ordnance_storage", Vector2(784, 1008), 2.0],
	["13_rd_office", Vector2(928, 560), 2.0],
	["14_research", Vector2(384, 624), 2.0],
	["15_robotics_lab", Vector2(336, 240), 2.0],
	["16_science_lab", Vector2(768, 320), 2.0],
	["17_server", Vector2(256, 544), 2.0],
	["18_testlab", Vector2(1360, 752), 2.0],
	["19_xenobiology", Vector2(336, 1104), 2.0],
]

func _initialize() -> void:
	var play: Node2D = load("res://scenes/levels/rooms/lab/play_lab.tscn").instantiate()
	root.add_child(play)
	for i in 30:
		await process_frame
	var player: CharacterBody2D = play.get_node("Player")
	var camera: Camera2D = player.get_node("Camera2D")
	for shot in SHOTS:
		var player_pos: Vector2 = shot[1]
		var zoom: float = shot[2]
		camera.zoom = Vector2(zoom, zoom)
		player.global_position = player_pos
		camera.reset_smoothing()
		for i in 15:
			await process_frame
		var path: String = "/home/hatch/workspace/your_files/lab-splurt/work/renders/%s.png" % shot[0]
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		print("saved " + path + " player at " + str(player.global_position))
	print("lab part shots saved")
	quit()
