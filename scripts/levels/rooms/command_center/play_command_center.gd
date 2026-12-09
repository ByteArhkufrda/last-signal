extends Node2D
## Last Signal — standalone launcher for command_center (self-contained copy, 2026-11-30).
##
## Play this room as its own game:
##   godot --path . scenes/levels/rooms/command_center/play_command_center.tscn
## (add --headless to load and wire it without a window.)
## The room sits at its true global position; the camera is limited to
## the room's floor bbox. The room's own player + HUD + mission + wiring are
## added here; the room itself never spawns them.

const PLAYER_SCENE: PackedScene = preload("res://scenes/levels/rooms/command_center/player_command_center.tscn")
const MISSION_SCRIPT: Script = preload("res://scripts/levels/rooms/command_center/mission_command_center.gd")
const WIRING_SCRIPT: Script = preload("res://scripts/levels/rooms/command_center/wiring_command_center.gd")
const AUDIO_SCRIPT: Script = preload("res://scripts/audio/audio_manager.gd")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const ROOM_SCENE := "res://scenes/levels/rooms/command_center/command_center.tscn"

## Area the player is currently in (test hook + HUD naming).
var current_area: String = ""
## Solved-puzzle count, mirrored here by the wiring (same test hook as
## the full level's _puzzles_solved).
var _puzzles_solved: int = 0
var room: Node2D = null
var player: CharacterBody2D = null
var mission: Node = null
var wiring = null


func _ready() -> void:
	room = load(ROOM_SCENE).instantiate()
	room.standalone = true
	add_child(room)
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	add_child(player)
	player.position = room.spawn_world()
	# The AudioManager comes before the HUD, the mission and the wiring: the
	# popups and the wiring look for group "audio" when they play a sound.
	# The AudioManager joins the group in its own _ready. A scene that
	# already has one keeps it: there is never a second one. The hum is not
	# started here: like in the lab it plays only while a puzzle popup is
	# open (puzzle_panel_opened / puzzle_panel_closed).
	if get_tree().get_first_node_in_group("audio") == null:
		var audio: Node = AUDIO_SCRIPT.new()
		audio.name = "AudioManager"
		add_child(audio)
	# The HUD comes BEFORE the mission and the wiring: messages, the
	# objective line and the interaction prompt need it. Its scene root is
	# in group "hud".
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	hud.name = "HUD"
	add_child(hud)
	mission = MISSION_SCRIPT.new()
	mission.name = "Mission"
	add_child(mission)
	var bbox: Rect2 = room.room_bbox()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = int(bbox.position.x)
	camera.limit_top = int(bbox.position.y)
	camera.limit_right = int(bbox.end.x)
	camera.limit_bottom = int(bbox.end.y)
	wiring = WIRING_SCRIPT.new()
	add_child(wiring)
	wiring.setup(self, player, mission, room.spawn_world())
