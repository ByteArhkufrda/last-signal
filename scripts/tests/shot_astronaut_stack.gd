extends SceneTree
## Diagnostic: screenshot the astronaut sprite stack in the clinic,
## one shot per heading. Run under Xvfb:
##   Xvfb :99 -screen 0 1920x1080x24 &
##   DISPLAY=:99 godot --path . --resolution 1920x1080 \
##     --script res://scripts/tests/shot_astronaut_stack.gd
## The player is placed at the mission wake cell (treatment centre,
## open floor); the mission is dormant (no menu), so nothing moves it.
## The stack turn is set directly; with no input the player is idle,
## so _update_stack_turn does not override it.

const OUT_DIR := "/home/hatch/workspace/your_files/astronaut-player/work/renders/"
const MedbayMission := preload("res://scripts/systems/medbay_mission.gd")

# name, turn (radians): down=0, right=-PI/2, up=-PI, left=+PI/2,
# diagonal up-right=-3PI/4
const SHOTS := [
	["stack-down.png", 0.0],
	["stack-right.png", -PI / 2.0],
	["stack-up.png", -PI],
	["stack-left.png", PI / 2.0],
	["stack-diagonal-up-right.png", -3.0 * PI / 4.0],
]


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/levels/level_01.tscn")
	var level: Node2D = scene.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var player: CharacterBody2D = level.get_node("Player")
	var stack: Node2D = player.get_node("Stack")
	player.global_position = MedbayMission.cell_world(Vector2i(27, 22))
	player.velocity = Vector2.ZERO
	var camera: Camera2D = player.get_node("Camera2D")
	camera.position_smoothing_enabled = false
	camera.make_current()
	var stretch_scale: float = DisplayServer.window_get_size().x / float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	print("stretch scale: " + str(stretch_scale))
	for shot in SHOTS:
		# Settle first (the teleport from spawn spikes the real velocity
		# and would drag the turn), then set the turn and capture.
		player.global_position = MedbayMission.cell_world(Vector2i(27, 22))
		camera.offset = Vector2.ZERO
		camera.zoom = Vector2.ONE * (6.0 / stretch_scale)
		camera.reset_smoothing()
		for i in 30:
			await process_frame
		stack.turn = float(shot[1])
		for i in 2:
			await process_frame
		print("shot %s: player %s turn %.3f" % [shot[0], str(player.global_position), stack.turn])
		var path: String = OUT_DIR + shot[0]
		var img: Image = root.get_texture().get_image()
		img.save_png(path)
		print("saved " + path)
	print("astronaut stack shots saved")
	quit()
