extends Node2D
## Last Signal — Level 01, the "Orion" ship map (traced redesign 2026-11-25,
## gameplay restored 2026-11-30).
##
## The map is the reference floor plan itself, 1:1 (1280 x 720 px):
## - Look: assets/sprites/environment/ship_map.png, a smooth flat-colour
##   render (light walls, one dark floor colour, no pixel-art tiles) of the
##   same polygons the physics uses. It is drawn at 3x resolution and
##   scaled down, so edges stay clean at any zoom.
## - Collision: scripts/levels/ship_map_data.gd holds the walkable
##   outline(s) traced from the image. Each outline becomes a
##   CollisionPolygon2D in SEGMENTS mode on one StaticBody2D (layer 1), so
##   the walls block the player and also rays (radar / line of sight).
## - Doors: eight automatic doors (scenes/interaction/door.tscn) sit in
##   the wall gaps; a sensor opens them for the player.
## Gameplay (restored 2026-11-30 onto the ship map): the three puzzles,
## the three towers, the transmit console, the area consoles, the hidden
## caches, the pickups, the crates and one robot per area live in the
## same-named ship areas — see _build_gameplay_objects and
## placement-map.md. Positions are world pixels, validated against
## ship_map_data.gd (inside the walkable outline, clear of the solid
## islands and the automatic doors). The old tile floor and the manual
## toggle door are gone with the old level by design (flat ship render +
## automatic sensor doors); the tests that asserted on them belong to
## Phase 2, not to this file.

const MapData := preload("res://scripts/levels/ship_map_data.gd")
const DOOR_SCENE: PackedScene = preload("res://scenes/interaction/door.tscn")
const FX_RING_SCENE: PackedScene = preload("res://scenes/effects/fx_ring.tscn")
const SHIP_TEXTURE: Texture2D = preload("res://assets/sprites/environment/ship_map.png")
const SHIP_TEXTURE_SCALE := 3.0  # texture pixels per image pixel
## The map keeps the traced shape but is MAP_SCALE times larger.
const MAP_SCALE := 3.0
const WORLD_SIZE := Vector2(1280, 720) * MAP_SCALE

const CONSOLE_SCENE: PackedScene = preload("res://scenes/interaction/console.tscn")
const SECURITY_SCENE: PackedScene = preload("res://scenes/enemies/security_robot.tscn")
const SCANNER_SCENE: PackedScene = preload("res://scenes/enemies/scanner_robot.tscn")
const BREAKER_SCENE: PackedScene = preload("res://scenes/interaction/breaker_panel.tscn")
const WIRE_SCENE: PackedScene = preload("res://scenes/interaction/wire_panel.tscn")
const FUSEBOX_SCENE: PackedScene = preload("res://scenes/interaction/fuse_box.tscn")
const HIDDEN_SCENE: PackedScene = preload("res://scenes/interaction/hidden_object.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/interaction/pickup.tscn")
const TOWER_SCENE: PackedScene = preload("res://scenes/interaction/tower.tscn")
const CRATE_TEXTURE: Texture2D = preload("res://assets/sprites/props/crate.png")
const DISH_TEXTURE: Texture2D = preload("res://assets/sprites/props/tower_1_satellite.png")
const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/props/control_panel.png")
const FUSEBOX_TEXTURE: Texture2D = preload("res://assets/sprites/props/fuse_box_prop.png")
const RIVET_TEXTURE: Texture2D = preload("res://assets/sprites/props/riveted_panel.png")
const CONSOLE_B_TEXTURE: Texture2D = preload("res://assets/sprites/props/console_b.png")
const HIDDEN_BATTERY_TEXTURE: Texture2D = preload("res://assets/sprites/props/hidden_battery.png")
const FUSE_TEXTURE: Texture2D = preload("res://assets/sprites/medical-wing/fuse_a.png")
const TOWER2_TEXTURE: Texture2D = preload("res://assets/sprites/props/tower_2_radar.png")
const TOWER3_TEXTURE: Texture2D = preload("res://assets/sprites/props/tower_3_beacon.png")

const HUB_NAME := "راهروی مرکزی"
const SPAWN := Vector2(520, 350) * MAP_SCALE
const PUZZLE_TOTAL := 3

## Contextual HUD hints: the stage hint is the standing guide (which key
## to press next); entering a new area shows that area's hint for a few
## seconds, then the stage hint returns (see hud.gd show_area_hint).
## Restored from the old level; the corridor and the pilot cabin are new
## areas, so they get their own lines.
const STAGE_HINTS := {
	0: "با E پازل‌ها را حل کن؛ با Q رادار بزن تا چیزهای مخفی را پیدا کنی",
	1: "دکل‌ها را با E روشن کن — هر 3 دکل",
	2: "به فرستنده برو و با E سیگنال اضطراری را بفرست",
}
const AREA_HINTS := {
	"کنترل مرکزی": "کنترل مرکزی — پازل‌ها، دکل‌ها و فرستنده اینجاست؛ مراقب ربات امنیتی باش",
	"بخش پزشکی": "بخش پزشکی — یک ربات اسکنر اینجا نگهبانی می‌دهد؛ در دیدش نمان",
	"آزمایشگاه تحقیقاتی": "آزمایشگاه — یک ربات امنیتی اینجا گشت می‌زند",
	"نیروگاه": "نیروگاه — یک ربات اسکنر اینجا نگهبانی می‌دهد؛ در دیدش نمان",
	"محوطه‌ی مخابرات": "محوطه‌ی مخابرات — بشقاب‌های ماهواره اینجاست؛ یک ربات امنیتی گشت می‌زند",
	"راهروی مرکزی": "راهروی مرکزی — قلب کشتی؛ از اینجا به همه‌ی بخش‌ها می‌رسی",
	"کابین خلبان": "کابین خلبان — سکوی فرماندهی کشتی",
}

## Named areas (bounding rects of the rooms, in image pixels). Anything else
## is the central corridor. Tints are unused (transparent).
const AREAS := [
	{"name": "راهروی مرکزی", "rect": Rect2(280, 240, 700, 200), "tint": Color(0, 0, 0, 0)},
	{"name": "آزمایشگاه تحقیقاتی", "rect": Rect2(360, 130, 256, 138), "tint": Color(0, 0, 0, 0)},
	{"name": "کنترل مرکزی", "rect": Rect2(710, 158, 240, 168), "tint": Color(0, 0, 0, 0)},
	{"name": "بخش پزشکی", "rect": Rect2(342, 412, 264, 182), "tint": Color(0, 0, 0, 0)},
	{"name": "نیروگاه", "rect": Rect2(702, 438, 254, 142), "tint": Color(0, 0, 0, 0)},
	{"name": "کابین خلبان", "rect": Rect2(80, 258, 192, 190), "tint": Color(0, 0, 0, 0)},
	{"name": "محوطه‌ی مخابرات", "rect": Rect2(1030, 232, 160, 240), "tint": Color(0, 0, 0, 0)},
]

## Areas where the minimap HUD stays hidden (level01-no-minimap-medlab):
## the Medical Wing and the Research Lab. The radar pulse ring (Q) and
## hidden-object reveal keep working — only the map display is gated,
## and the pulse-to-map enemy feed pauses while gated (see
## _on_pulse_for_minimap).
const MINIMAP_HIDDEN_AREAS := ["بخش پزشکی", "آزمایشگاه تحقیقاتی"]

## Automatic doors, in image pixels (times MAP_SCALE at build): pos = centre,
## rot = 0 for a door in
## a horizontal wall, 90 for a door in a vertical wall.
const DOORS := [
	{"pos": Vector2(704, 248), "rot": 90.0},   # corridor <-> Command Centre
	{"pos": Vector2(417, 263), "rot": 0.0},    # corridor <-> Research Lab (west)
	{"pos": Vector2(521, 290), "rot": 0.0},    # corridor <-> Research Lab
	{"pos": Vector2(835, 322), "rot": 0.0},    # corridor <-> Command Centre
	{"pos": Vector2(279, 345), "rot": 90.0},   # corridor <-> Pilot Cabin
	{"pos": Vector2(418, 408), "rot": 0.0},    # corridor <-> Medical Wing
	{"pos": Vector2(825, 439), "rot": 0.0},    # corridor <-> Engineering Room
	{"pos": Vector2(604, 490), "rot": 90.0},   # corridor <-> Medical Wing (east)
]

## One patrol rectangle per area with a security robot. Each rectangle
## stays inside its area and clear of consoles, panels and solid props.
## Scanners never use these — they stay at their post (see
## _wire_interactables).
const PATROL_RECTS := {
	"کنترل مرکزی": [Vector2(2220, 570), Vector2(2640, 570), Vector2(2640, 640), Vector2(2220, 640)],
	"آزمایشگاه تحقیقاتی": [Vector2(1260, 540), Vector2(1740, 540), Vector2(1740, 720), Vector2(1260, 720)],
	"محوطه‌ی مخابرات": [Vector2(3180, 870), Vector2(3450, 870), Vector2(3450, 1230), Vector2(3180, 1230)],
}
const PATROL_POINTS: Array[Vector2] = [
	Vector2(2220, 570), Vector2(2640, 570), Vector2(2640, 640), Vector2(2220, 640)
]

## Medical Wing pack (2026-11-15): 83 sprites from the pixel-art atlas
## (CC0) + hand-drawn tiles, copied to res://assets/sprites/medical-wing/.
## Only the Medical Wing uses them; the other areas keep the old look.
## Medical Wing prop textures, loaded on demand by _med_texture().
## Keys are the pack sprite keys (see assets/sprites/medical-wing/).
const MED_PROP_PATHS := {
	"bed_standard": "res://assets/sprites/medical-wing/bed_standard.png",
	"bed_empty": "res://assets/sprites/medical-wing/bed_empty.png",
	"bed_disorganized": "res://assets/sprites/medical-wing/bed_disorganized.png",
	"bedside_table": "res://assets/sprites/medical-wing/bedside_table.png",
	"exam_bed": "res://assets/sprites/medical-wing/exam_bed.png",
	"stretcher": "res://assets/sprites/medical-wing/stretcher.png",
	"desk_doctor": "res://assets/sprites/medical-wing/desk_doctor.png",
	"cabinet_storage": "res://assets/sprites/medical-wing/cabinet_storage.png",
	"cabinet_medicine": "res://assets/sprites/medical-wing/cabinet_medicine.png",
	"cabinet_open": "res://assets/sprites/medical-wing/cabinet_open.png",
	"cabinet_closed": "res://assets/sprites/medical-wing/cabinet_closed.png",
	"cabinet_worn": "res://assets/sprites/medical-wing/cabinet_worn.png",
	"shelf_medicine": "res://assets/sprites/medical-wing/shelf_medicine.png",
	"monitor_vitals": "res://assets/sprites/medical-wing/monitor_vitals.png",
	"monitor_heart": "res://assets/sprites/medical-wing/monitor_heart.png",
	"oxygen_cylinder": "res://assets/sprites/medical-wing/oxygen_cylinder.png",
	"oxygen_unit": "res://assets/sprites/medical-wing/oxygen_unit.png",
	"iv_stand": "res://assets/sprites/medical-wing/iv_stand.png",
	"infusion_pump": "res://assets/sprites/medical-wing/infusion_pump.png",
	"exam_lamp": "res://assets/sprites/medical-wing/exam_lamp.png",
	"defibrillator": "res://assets/sprites/medical-wing/defibrillator.png",
	"waste_bin": "res://assets/sprites/medical-wing/waste_bin.png",
	"trolley": "res://assets/sprites/medical-wing/trolley.png",
	"cart_emergency": "res://assets/sprites/medical-wing/cart_emergency.png",
	"chair_rolling": "res://assets/sprites/medical-wing/chair_rolling.png",
	"chair_office": "res://assets/sprites/medical-wing/chair_office.png",
	"side_table": "res://assets/sprites/medical-wing/side_table.png",
	"supply_boxes": "res://assets/sprites/medical-wing/supply_boxes.png",
	"clock_wall": "res://assets/sprites/medical-wing/clock_wall.png",
	"wall_access_panel": "res://assets/sprites/medical-wing/wall_access_panel.png",
	"window_small": "res://assets/sprites/medical-wing/window_small.png",
	"window_observation": "res://assets/sprites/medical-wing/window_observation.png",
	"wall_cabinet_section": "res://assets/sprites/medical-wing/wall_cabinet_section.png",
	"wall_corner_inner": "res://assets/sprites/medical-wing/wall_corner_inner.png",
	"wall_corner_outer": "res://assets/sprites/medical-wing/wall_corner_outer.png",
	"grille_vent": "res://assets/sprites/medical-wing/grille_vent.png",
	"panel_wall_small": "res://assets/sprites/medical-wing/panel_wall_small.png",
	"sign_warning": "res://assets/sprites/medical-wing/sign_warning.png",
	"fusebox_closed": "res://assets/sprites/medical-wing/fusebox_closed.png",
	"indicator_emergency": "res://assets/sprites/medical-wing/indicator_emergency.png",
	"light_ceiling": "res://assets/sprites/medical-wing/light_ceiling.png",
	"light_green": "res://assets/sprites/medical-wing/light_green.png",
	"light_red": "res://assets/sprites/medical-wing/light_red.png",
	"light_blue": "res://assets/sprites/medical-wing/light_blue.png",
	"light_flicker": "res://assets/sprites/medical-wing/light_flicker.png",
	"light_damaged": "res://assets/sprites/medical-wing/light_damaged.png",
	"documents": "res://assets/sprites/medical-wing/documents.png",
	"bottles_medicine": "res://assets/sprites/medical-wing/bottles_medicine.png",
	"packages_medicine": "res://assets/sprites/medical-wing/packages_medicine.png",
	"gloves": "res://assets/sprites/medical-wing/gloves.png",
	"bandages": "res://assets/sprites/medical-wing/bandages.png",
	"syringes": "res://assets/sprites/medical-wing/syringes.png",
	"tray_instruments": "res://assets/sprites/medical-wing/tray_instruments.png",
	"paper_scattered": "res://assets/sprites/medical-wing/paper_scattered.png",
	"chair_fallen": "res://assets/sprites/medical-wing/chair_fallen.png",
	"dust": "res://assets/sprites/medical-wing/dust.png",
	"steam": "res://assets/sprites/medical-wing/steam.png",
	"spark": "res://assets/sprites/medical-wing/spark.png",
	"flashlight": "res://assets/sprites/medical-wing/flashlight.png",
	"note_doctor": "res://assets/sprites/medical-wing/note_doctor.png",
}

## Nav grid: 16 px cells over the whole 3840 x 2160 world, mirroring the
## robot's own cell math (security_robot.gd divides world coords by 16).
const NAV_CELL := 16
const NAV_COLS := 240  # 3840 / 16
const NAV_ROWS := 135  # 2160 / 16

var _puzzles_solved: int = 0
var _nav_grid: AStarGrid2D = null
## Cache for the medical prop textures (see _med_texture()).
var _med_tex: Dictionary = {}
## Solid prop rects (crates + medical furniture), for the nav grid.
var _prop_solid_rects: Array[Rect2] = []
## Area the player is currently in (test hook + HUD naming).
var current_area: String = HUB_NAME

@onready var player: CharacterBody2D = $Player
@onready var mission: Node = $Mission


func _ready() -> void:
	_build_ship_visual()
	_build_walls()
	_build_doors()
	_build_gameplay_objects()
	_build_nav_grid()
	_apply_camera_limits()
	_wire_interactables()
	current_area = _area_name_at(player.global_position)
	player.pulse_emitted.connect(_on_pulse_for_minimap)
	# Deferred: the HUD's @onready vars are not assigned yet when this
	# level readies (siblings ready in tree order).
	call_deferred("_update_objective_hud")
	call_deferred("_update_stage_hint")
	call_deferred("_setup_minimap")


## The HUD is a sibling of this level under Main. Resolve it by the
## sibling path first: get_first_node_in_group("hud") can return a
## stale HUD from a just-freed scene (queue_free deletes at end of
## frame, but a deferred call can run while it still lingers in the
## group — measured 2026-11-12: the minimap stayed empty in the test
## suite because setup landed on the previous test's HUD). Falls back
## to the group lookup for level-only tests, where there is no Main.
func _get_hud() -> CanvasLayer:
	var parent: Node = get_parent()
	if parent != null:
		var sibling: Node = parent.get_node_or_null("HUD")
		if sibling is CanvasLayer:
			return sibling
	return get_tree().get_first_node_in_group("hud")


func _update_objective_hud() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(mission.current_text())


## Show the hint for the mission's current stage (the standing guide:
## which key to press next). Null-safe in level-only tests (no HUD).
func _update_stage_hint() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud == null:
		return
	var stage: int = mission.current_stage()
	if STAGE_HINTS.has(stage):
		hud.set_stage_hint(str(STAGE_HINTS[stage]))
	elif stage >= 3:
		hud.clear_hint()


## Feed the minimap its static layout + live node refs. Null-safe in
## level-only tests (no HUD there). Scoped to this level's subtree so a
## freed level's nodes can't leak in. AREAS are image pixels; the minimap
## maps world pixels, so the rects are scaled here.
func _setup_minimap() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud == null:
		return
	var minimap_areas: Array = []
	for area in AREAS:
		var r: Rect2 = area["rect"]
		minimap_areas.append({"name": area["name"],
			"rect": Rect2(r.position * MAP_SCALE, r.size * MAP_SCALE),
			"tint": area["tint"]})
	var tower_nodes: Array = []
	var hidden_nodes: Array = []
	var enemy_nodes: Array = []
	for node in get_tree().get_nodes_in_group("towers"):
		if is_ancestor_of(node):
			tower_nodes.append(node)
	for node in get_tree().get_nodes_in_group("hidden"):
		if is_ancestor_of(node):
			hidden_nodes.append(node)
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_ancestor_of(node):
			enemy_nodes.append(node)
	var no_walls: Array[Rect2] = []
	hud.setup_minimap(minimap_areas, no_walls, player, tower_nodes, hidden_nodes, enemy_nodes)
	hud.set_minimap_outline(MapData.polygons(false), MapData.polygons(true))
	hud.set_minimap_area(current_area)
	_apply_minimap_area_gate()


## Hide the minimap while the player is in a gated area (Medical Wing /
## Research Lab), show it everywhere else. Called at setup and on every
## area change; null-safe in level-only tests (no HUD there).
func _apply_minimap_area_gate() -> void:
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_minimap_area_allowed(not MINIMAP_HIDDEN_AREAS.has(current_area))


func _on_pulse_for_minimap(origin: Vector2, radius: float) -> void:
	# While gated the pulse still fires (ring + hidden reveal + enemy
	# investigation are untouched) but no enemy is marked on the map.
	if MINIMAP_HIDDEN_AREAS.has(current_area):
		return
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.mark_minimap_enemies(origin, radius)


## The flat-colour ship render, drawn behind everything (3x texture
## scaled down, linear filtering: smooth edges, no pixel pattern).
func _build_ship_visual() -> void:
	var sprite := Sprite2D.new()
	sprite.name = "ShipMap"
	sprite.texture = SHIP_TEXTURE
	sprite.centered = false
	sprite.scale = Vector2.ONE * MAP_SCALE / SHIP_TEXTURE_SCALE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = -10
	add_child(sprite)


## Walls = the traced floor outlines (the walkable outline and the
## solid islands inside it) as segment shapes on one static body.
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "ShipWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for holes in [false, true]:
		for poly in MapData.polygons(holes):
			var shape := CollisionPolygon2D.new()
			shape.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
			shape.polygon = poly
			body.add_child(shape)


func _build_doors() -> void:
	var index := 1
	for door_data in DOORS:
		var door: StaticBody2D = DOOR_SCENE.instantiate()
		door.name = "AutoDoor%d" % index
		door.position = (door_data["pos"] as Vector2) * MAP_SCALE
		door.scale = Vector2.ONE * MAP_SCALE
		door.rotation_degrees = float(door_data["rot"])
		add_child(door)
		index += 1


## Gameplay objects, restored from the old level onto the ship map.
## All positions are world pixels (see the header + placement-map.md).
## Scene instances get their old names, so the tests and the wiring find
## them; the wiring itself is group-based (_wire_interactables), so a
## re-added instance is picked up automatically.
func _build_gameplay_objects() -> void:
	_build_robots()
	_build_towers_and_consoles()
	_build_puzzles()
	_build_pickups()
	_build_area_props()
	_build_medical_props()


## One robot per area: SecurityRobot (Central Control), ScannerRobot
## (Medical Wing), LabRobot (Research Laboratory), PowerScanner (Power
## Station), YardRobot (Communication Yard).
func _build_robots() -> void:
	var security: CharacterBody2D = SECURITY_SCENE.instantiate()
	security.name = "SecurityRobot"
	security.position = Vector2(2220, 570)
	add_child(security)
	var scanner: CharacterBody2D = SCANNER_SCENE.instantiate()
	scanner.name = "ScannerRobot"
	scanner.position = Vector2(1500, 1600)
	add_child(scanner)
	var lab: CharacterBody2D = SECURITY_SCENE.instantiate()
	lab.name = "LabRobot"
	lab.position = Vector2(1260, 540)
	add_child(lab)
	var power: CharacterBody2D = SCANNER_SCENE.instantiate()
	power.name = "PowerScanner"
	power.position = Vector2(2400, 1500)
	add_child(power)
	var yard: CharacterBody2D = SECURITY_SCENE.instantiate()
	yard.name = "YardRobot"
	yard.position = Vector2(3180, 870)
	add_child(yard)


## The three towers (north row of Central Control), the two station
## consoles, and the transmit console. Tower 1/2/3 keep their old
## sprites and Persian names.
func _build_towers_and_consoles() -> void:
	var tower1: StaticBody2D = TOWER_SCENE.instantiate()
	tower1.name = "Tower1"
	tower1.position = Vector2(2190, 610)
	tower1.tower_name = "دکل 1"
	tower1.interact_label = "روشن کردن دکل 1"
	add_child(tower1)
	var tower2: StaticBody2D = TOWER_SCENE.instantiate()
	tower2.name = "Tower2"
	tower2.position = Vector2(2460, 610)
	tower2.sprite_texture = TOWER2_TEXTURE
	tower2.tower_name = "دکل 2"
	tower2.interact_label = "روشن کردن دکل 2"
	add_child(tower2)
	var tower3: StaticBody2D = TOWER_SCENE.instantiate()
	tower3.name = "Tower3"
	tower3.position = Vector2(2760, 610)
	tower3.sprite_texture = TOWER3_TEXTURE
	tower3.tower_name = "دکل 3"
	tower3.interact_label = "روشن کردن دکل 3"
	add_child(tower3)
	var console_a: Node2D = CONSOLE_SCENE.instantiate()
	console_a.name = "ConsoleA"
	console_a.position = Vector2(2190, 690)
	console_a.message = "گزارش ایستگاه: ترتیب کلیدها 2، بعد 1، بعد 3 است."
	add_child(console_a)
	var console_b: Node2D = CONSOLE_SCENE.instantiate()
	console_b.name = "ConsoleB"
	console_b.position = Vector2(2760, 690)
	console_b.sprite_texture = CONSOLE_B_TEXTURE
	console_b.message = "یادداشت سیم‌کشی: هر سه ترمینال باید سبز باشند. سیم‌ها به هم وصل‌اند — عوض کردن یکی، بعدی را هم عوض می‌کند."
	add_child(console_b)
	var transmit: Node2D = CONSOLE_SCENE.instantiate()
	transmit.name = "TransmitConsole"
	transmit.position = Vector2(2460, 690)
	transmit.message = "فرستنده‌ی اضطراری — هر 3 دکل را روشن کن، بعد سیگنال را بفرست."
	transmit.is_transmit_console = true
	add_child(transmit)


## The three electrical puzzles. Each names the tower it powers
## (breaker → Tower 1, wire panel → Tower 2, fuse box → Tower 3) — the
## same mapping the old level had; the panel scripts carry the same
## defaults, set here explicitly so the mapping lives in the level.
func _build_puzzles() -> void:
	var breaker: StaticBody2D = BREAKER_SCENE.instantiate()
	breaker.name = "BreakerPanel"
	breaker.position = Vector2(2160, 705)
	breaker.powers_tower = "Tower1"
	add_child(breaker)
	var wire: StaticBody2D = WIRE_SCENE.instantiate()
	wire.name = "WirePanel"
	wire.position = Vector2(2805, 705)
	wire.powers_tower = "Tower2"
	add_child(wire)
	var fusebox: StaticBody2D = FUSEBOX_SCENE.instantiate()
	fusebox.name = "FuseBox"
	fusebox.position = Vector2(2460, 750)
	fusebox.powers_tower = "Tower3"
	add_child(fusebox)


## Hidden caches (revealed by radar) + the one visible pickup.
func _build_pickups() -> void:
	var cell: Node2D = HIDDEN_SCENE.instantiate()
	cell.name = "HiddenEnergyCell"
	cell.position = Vector2(2200, 760)
	cell.message = "رادار یک سلول انرژی مخفی را پیدا کرد!"
	add_child(cell)
	var battery: Node2D = HIDDEN_SCENE.instantiate()
	battery.name = "HiddenBattery"
	battery.position = Vector2(1740, 450)
	battery.message = "رادار یک باتری مخفی را پیدا کرد!"
	battery.sprite_texture = HIDDEN_BATTERY_TEXTURE
	battery.item_id = "battery"
	battery.display_name = "باتری"
	battery.interact_label = "برداشتن باتری"
	add_child(battery)
	var fuse: Node2D = HIDDEN_SCENE.instantiate()
	fuse.name = "HiddenFuse"
	fuse.position = Vector2(2700, 660)
	fuse.message = "رادار یک فیوز مخفی را پیدا کرد!"
	fuse.sprite_texture = FUSE_TEXTURE
	fuse.item_id = "fuse"
	fuse.display_name = "فیوز"
	fuse.interact_label = "برداشتن فیوز"
	fuse.battery_restore = 0.0
	add_child(fuse)
	var pickup: Node2D = PICKUP_SCENE.instantiate()
	pickup.name = "VisiblePickup"
	pickup.position = Vector2(2280, 750)
	add_child(pickup)


## Area consoles (interactable logs), solid crates and decorative atlas
## sprites. Consoles are added before wiring, so the level's signal
## wiring picks them up like the .tscn ones.
func _build_area_props() -> void:
	_add_area_console(Vector2(1200, 1350), "گزارش پزشکی: بعد از تمرین شیوع بیماری، این بخش بسته شد. آذوقه کم است.", "monitor_vitals", "MedConsole")
	_add_area_console(Vector2(1500, 450), "یادداشت‌های تحقیقاتی: برای آرایه‌ی سیگنال باید هر 3 دکل روشن باشند.", "", "LabConsole")
	_add_area_console(Vector2(2280, 1410), "گزارش ژنراتور: کلیدها دکل 1 را تغذیه می‌کنند، سیم‌کشی دکل 2 را، و فیوز دکل 3 را.", "", "PowerConsole")
	_add_area_console(Vector2(3240, 1320), "گزارش محوطه: آرایه‌ی بشقاب به ماهواره‌ی رله اشاره می‌کند. بدون دکل‌ها سیگنالی نیست.", "", "YardConsole")
	_add_prop(CRATE_TEXTURE, Vector2(2370, 720), Vector2(16, 16), "Crate")
	_add_prop(CRATE_TEXTURE, Vector2(1600, 700), Vector2(16, 16), "CrateLab")
	_add_prop(CRATE_TEXTURE, Vector2(2300, 1600), Vector2(16, 16), "CratePower")
	_add_decor(DISH_TEXTURE, Vector2(3450, 1320), "Dish")
	_add_decor(PANEL_TEXTURE, Vector2(1560, 960), "DecorPanel")
	_add_decor(FUSEBOX_TEXTURE, Vector2(2600, 1620), "DecorFusebox")
	_add_decor(RIVET_TEXTURE, Vector2(2300, 520), "DecorRivet")


## Medical Wing furnishing (pack sprites, 2026-11-15). Solid props get
## a physics body + a _prop_solid_rects entry (nav grid); wall decor and
## small floor clutter are plain sprites. Nothing solid is placed in
## either doorway approach, in the entry corridor, or on the scanner's
## line of sight south of its post (x 1480-1520, y 1600-1764).
func _build_medical_props() -> void:
	# Ward rows along the north edge: beds, exam beds, monitors.
	_add_prop(_med_texture("bed_standard"), Vector2(1130, 1330), Vector2(32, 16), "MedBedStandard")
	_add_prop(_med_texture("bed_empty"), Vector2(1250, 1330), Vector2(32, 16), "MedBedEmpty")
	_add_prop(_med_texture("exam_bed"), Vector2(1130, 1420), Vector2(32, 16), "MedExamBed")
	_add_prop(_med_texture("bed_disorganized"), Vector2(1250, 1420), Vector2(32, 16), "MedBedDisorganized")
	_add_prop(_med_texture("bedside_table"), Vector2(1190, 1330), Vector2(16, 16), "MedBedsideTable")
	_add_prop(_med_texture("monitor_heart"), Vector2(1190, 1390), Vector2(16, 16), "MedMonitorHeart")
	_add_prop(_med_texture("defibrillator"), Vector2(1190, 1300), Vector2(16, 16), "MedDefibrillator")
	# West column: cabinets, oxygen, IV.
	_add_prop(_med_texture("cabinet_open"), Vector2(1060, 1360), Vector2(16, 16), "MedCabinetOpen")
	_add_prop(_med_texture("cabinet_closed"), Vector2(1060, 1420), Vector2(16, 16), "MedCabinetClosed")
	_add_prop(_med_texture("oxygen_cylinder"), Vector2(1060, 1480), Vector2(16, 16), "MedOxygen")
	_add_prop(_med_texture("iv_stand"), Vector2(1060, 1540), Vector2(16, 16), "MedIvStand")
	_add_prop(_med_texture("cabinet_storage"), Vector2(1190, 1660), Vector2(16, 16), "MedCabinetStorage")
	_add_prop(_med_texture("cabinet_medicine"), Vector2(1190, 1600), Vector2(16, 16), "MedCabinetMedicine")
	# Center: lamp, chairs, infusion pump, side table.
	_add_prop(_med_texture("exam_lamp"), Vector2(1190, 1360), Vector2(16, 16), "MedExamLamp")
	_add_prop(_med_texture("chair_rolling"), Vector2(1130, 1390), Vector2(16, 16), "MedChairRolling")
	_add_prop(_med_texture("infusion_pump"), Vector2(1190, 1480), Vector2(16, 16), "MedInfusionPump")
	_add_prop(_med_texture("side_table"), Vector2(1250, 1480), Vector2(16, 16), "MedSideTable")
	_add_prop(_med_texture("chair_office"), Vector2(1250, 1390), Vector2(16, 16), "MedChairOffice")
	# East side: stretcher, doctor's desk, trolley, cart, shelf, boxes.
	_add_prop(_med_texture("stretcher"), Vector2(1130, 1510), Vector2(32, 16), "MedStretcher")
	_add_prop(_med_texture("desk_doctor"), Vector2(1250, 1510), Vector2(32, 16), "MedDeskDoctor")
	_add_prop(_med_texture("trolley"), Vector2(1130, 1480), Vector2(16, 16), "MedTrolley")
	_add_prop(_med_texture("cart_emergency"), Vector2(1250, 1540), Vector2(16, 16), "MedCartEmergency")
	_add_prop(_med_texture("shelf_medicine"), Vector2(1190, 1540), Vector2(16, 16), "MedShelfMedicine")
	_add_prop(_med_texture("oxygen_unit"), Vector2(1250, 1600), Vector2(16, 16), "MedOxygenUnit")
	_add_prop(_med_texture("supply_boxes"), Vector2(1130, 1600), Vector2(16, 16), "MedSupplyBoxes")
	_add_prop(_med_texture("waste_bin"), Vector2(1250, 1660), Vector2(16, 16), "MedWasteBin")
	_add_prop(_med_texture("cabinet_worn"), Vector2(1310, 1660), Vector2(16, 16), "MedCabinetWorn")
	# Wall decor: west wall, south edge, east wall.
	_add_med_decor("clock_wall", Vector2(1080, 1340), "MedClock")
	_add_med_decor("wall_access_panel", Vector2(1040, 1360), "MedAccessPanel")
	_add_med_decor("window_small", Vector2(1040, 1440), "MedWindowSmall")
	_add_med_decor("grille_vent", Vector2(1040, 1520), "MedGrilleVent")
	_add_med_decor("panel_wall_small", Vector2(1120, 1560), "MedWallPanel")
	_add_med_decor("sign_warning", Vector2(1120, 1620), "MedWarningSign")
	_add_med_decor("window_observation", Vector2(1400, 1700), "MedWindowObservation")
	_add_med_decor("wall_cabinet_section", Vector2(1500, 1700), "MedWallCabinet")
	_add_med_decor("wall_corner_inner", Vector2(1100, 1600), "MedCornerSW")
	_add_med_decor("wall_corner_outer", Vector2(1700, 1640), "MedCornerSE")
	_add_med_decor("fusebox_closed", Vector2(1800, 1280), "MedFusebox")
	_add_med_decor("indicator_emergency", Vector2(1760, 1440), "MedIndicator")
	# Lights: ceiling fixtures + small indicators.
	_add_med_decor("light_ceiling", Vector2(1150, 1280), "MedLightCeilingA")
	_add_med_decor("light_ceiling", Vector2(1600, 1700), "MedLightCeilingB")
	_add_med_decor("light_green", Vector2(1160, 1340), "MedLightGreen")
	_add_med_decor("light_blue", Vector2(1180, 1280), "MedLightBlue")
	_add_med_decor("light_red", Vector2(1680, 1680), "MedLightRed")
	_add_med_decor("light_flicker", Vector2(1600, 1600), "MedLightFlicker")
	_add_med_decor("light_damaged", Vector2(1700, 1500), "MedLightDamaged")
	# Small floor clutter: supplies, papers, storytelling details.
	_add_med_decor("documents", Vector2(1150, 1450), "MedDocuments")
	_add_med_decor("bottles_medicine", Vector2(1250, 1500), "MedBottles")
	_add_med_decor("packages_medicine", Vector2(1400, 1500), "MedPackages")
	_add_med_decor("gloves", Vector2(1150, 1650), "MedGloves")
	_add_med_decor("bandages", Vector2(1250, 1650), "MedBandages")
	_add_med_decor("syringes", Vector2(1350, 1650), "MedSyringes")
	_add_med_decor("tray_instruments", Vector2(1450, 1650), "MedTray")
	_add_med_decor("paper_scattered", Vector2(1150, 1550), "MedPapers")
	_add_med_decor("chair_fallen", Vector2(1400, 1550), "MedChairFallen")
	_add_med_decor("dust", Vector2(1200, 1640), "MedDust")
	_add_med_decor("steam", Vector2(1600, 1500), "MedSteam")
	_add_med_decor("spark", Vector2(1600, 1400), "MedSpark")
	# The doctor's desk: flashlight + handwritten note on its surface.
	_add_med_decor("flashlight", Vector2(1240, 1506), "MedFlashlight")
	_add_med_decor("note_doctor", Vector2(1258, 1514), "MedNoteDoctor")


func _add_area_console(pos: Vector2, message: String, texture_key: String = "", console_name: String = "") -> void:
	var console: Node2D = CONSOLE_SCENE.instantiate()
	if console_name != "":
		console.name = console_name
	console.position = pos
	console.message = message
	if texture_key != "":
		console.sprite_texture = _med_texture(texture_key)
	add_child(console)


func _add_prop(texture: Texture2D, pos: Vector2, size: Vector2 = Vector2(16, 16), prop_name: String = "") -> void:
	var body := StaticBody2D.new()
	if prop_name != "":
		body.name = prop_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.texture = texture
	body.add_child(sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
	_prop_solid_rects.append(Rect2(pos - size / 2.0, size))


## A named, non-solid medical decor sprite (pack texture by key).
func _add_med_decor(key: String, pos: Vector2, node_name: String) -> void:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = _med_texture(key)
	sprite.position = pos
	add_child(sprite)


func _add_decor(texture: Texture2D, pos: Vector2, node_name: String = "") -> void:
	var sprite := Sprite2D.new()
	if node_name != "":
		sprite.name = node_name
	sprite.texture = texture
	sprite.position = pos
	add_child(sprite)


## Cached loader for the medical prop textures (MED_PROP_PATHS).
func _med_texture(key: String) -> Texture2D:
	if not _med_tex.has(key):
		_med_tex[key] = load(MED_PROP_PATHS[key])
	return _med_tex[key]


## Nav grid for the robots (security_robot.gd pathfinding): 16 px cells
## over the whole world. A cell is solid when its centre is outside the
## walkable outline, inside a solid island, or inside a solid prop
## (crates + medical furniture, inflated by one cell — a 12x14 body
## whose centre follows a cell-centre path passes within 1 px of a
## 16x16 obstacle's corner and gets stuck sliding on it; measured
## 2026-11-12). Towers, panels and consoles are NOT in the grid — the
## old level didn't list them either, and move_and_slide handles the
## physical contact. The automatic doors are NOT in the grid either:
## they open for robots, so a static grid cannot own them.
func _build_nav_grid() -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, NAV_COLS, NAV_ROWS)
	grid.cell_size = Vector2(NAV_CELL, NAV_CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var floor_polys: Array[PackedVector2Array] = MapData.polygons(false)
	var hole_polys: Array[PackedVector2Array] = MapData.polygons(true)
	for x in NAV_COLS:
		for y in NAV_ROWS:
			var center := Vector2(x * NAV_CELL + NAV_CELL / 2.0, y * NAV_CELL + NAV_CELL / 2.0)
			var walkable := false
			for poly in floor_polys:
				if Geometry2D.is_point_in_polygon(center, poly):
					walkable = true
					break
			if walkable:
				for poly in hole_polys:
					if Geometry2D.is_point_in_polygon(center, poly):
						walkable = false
						break
			if walkable:
				for r in _prop_solid_rects:
					if r.grow(NAV_CELL).has_point(center):
						walkable = false
						break
			if not walkable:
				grid.set_point_solid(Vector2i(x, y), true)
	_nav_grid = grid


func _area_name_at(pos: Vector2) -> String:
	for area in AREAS:
		var scaled := Rect2((area["rect"] as Rect2).position * MAP_SCALE, (area["rect"] as Rect2).size * MAP_SCALE)
		if area["name"] != HUB_NAME and scaled.has_point(pos):
			return str(area["name"])
	return HUB_NAME


func _physics_process(_delta: float) -> void:
	# Corridor/room naming without extra zones: re-check the player's area
	# and announce changes.
	var area := _area_name_at(player.global_position)
	if area != current_area:
		current_area = area
		var hud: CanvasLayer = _get_hud()
		if hud != null:
			hud.show_message(area)
			hud.set_minimap_area(area)
			_apply_minimap_area_gate()
			if AREA_HINTS.has(area):
				hud.show_area_hint(str(AREA_HINTS[area]))


func _apply_camera_limits() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_SIZE.x)
	camera.limit_bottom = int(WORLD_SIZE.y)


func _wire_interactables() -> void:
	# Scope to this level's own subtree: a freed level's nodes linger in
	# the tree for a frame, and a revealed hidden object is in BOTH groups
	# ("hidden" + "interactable") — wiring tree-wide double-connects it.
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interacted)
		if node.has_signal("collected"):
			node.collected.connect(_on_item_collected)
	for node in get_tree().get_nodes_in_group("hidden"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("revealed"):
			node.revealed.connect(_on_interacted)
		if node.has_signal("collected"):
			node.collected.connect(_on_item_collected)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_ancestor_of(enemy):
			continue
		enemy.player = player
		enemy.nav_grid = _nav_grid
		if enemy.is_in_group("scanners"):
			# The scanner stays at its post; it never patrols.
			var post_points: Array[Vector2] = [enemy.global_position]
			enemy.patrol_points = post_points
		else:
			# One robot per area: patrol the rectangle of the area the
			# robot spawns in, never Central's loop by default. The
			# dict holds plain Arrays, but patrol_points is typed
			# Array[Vector2] — assigning a plain Array aborts the
			# whole wiring function (measured 2026-11-12: pulse,
			# puzzles and towers all stopped working), so convert
			# with assign() first.
			var area_name: String = _area_name_at(enemy.global_position)
			if PATROL_RECTS.has(area_name):
				var points: Array[Vector2] = []
				points.assign(PATROL_RECTS[area_name])
				enemy.patrol_points = points
			else:
				enemy.patrol_points = PATROL_POINTS
		player.pulse_emitted.connect(enemy.investigate)
		enemy.player_caught.connect(_on_player_caught)
	for puzzle in get_tree().get_nodes_in_group("puzzles"):
		if not is_ancestor_of(puzzle):
			continue
		if puzzle.has_signal("solved"):
			puzzle.solved.connect(_on_puzzle_solved.bind(puzzle))
	for tower in get_tree().get_nodes_in_group("towers"):
		if not is_ancestor_of(tower):
			continue
		if tower.has_signal("activated"):
			tower.activated.connect(_on_tower_activated)


func _on_puzzle_solved(puzzle: Node) -> void:
	_puzzles_solved += 1
	mission.on_puzzle_solved()
	var tower_name: String = str(puzzle.get("powers_tower"))
	var tower: StaticBody2D = get_node_or_null(tower_name)
	if tower != null:
		tower.power_restored = true
	_play_sound("chime")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_puzzles_solved(_puzzles_solved, PUZZLE_TOTAL)
		hud.set_objective(mission.current_text())
		var display: String = tower.tower_name if tower != null else tower_name
		hud.show_message("پازل حل شد! برق %s وصل شد." % display)
	_update_stage_hint()


func _on_tower_activated(tower: Node) -> void:
	mission.on_tower_activated()
	_play_sound("tower")
	_spawn_ring(tower.global_position, Color(0.3, 0.9, 1.0), 48.0)
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.set_objective(mission.current_text())
		hud.show_message("%s روشن شد! (%d/3 دکل)" % [tower.tower_name, mission.towers_active])
	_update_stage_hint()


func _on_interacted(node: Node) -> void:
	if node.get("is_transmit_console") == true:
		_on_transmit_console()
		return
	var hud: CanvasLayer = _get_hud()
	if hud != null and node.get("message") != null:
		hud.show_message(str(node.get("message")))


func _on_transmit_console() -> void:
	var hud: CanvasLayer = _get_hud()
	if mission.try_transmit():
		_play_sound("fanfare")
		var console: Node2D = get_node_or_null("TransmitConsole")
		if console != null:
			_spawn_ring(console.global_position, Color(0.3, 1.0, 0.4), 64.0)
		if hud != null:
			hud.flash(Color(0.3, 1.0, 0.4))
			hud.set_objective(mission.current_text())
			hud.clear_hint()
			hud.show_message("مأموریت کامل شد — سیگنال اضطراری فرستاده شد!")
		# Phase 10: the win screen pauses the game and offers Play Again
		# / Main Menu. Null-safe in level-only tests (no win screen there).
		var win: CanvasLayer = get_tree().get_first_node_in_group("win")
		if win != null:
			win.show_win()
	elif hud != null:
		hud.show_message("فرستنده خاموش است — اول هر 3 دکل را روشن کن.")


# Phase 9 helpers: sound + one-shot ring effect. Both are null-safe in
# level-only tests, where there is no AudioManager.
func _play_sound(sound_name: String) -> void:
	var audio: Node = get_tree().get_first_node_in_group("audio")
	if audio != null:
		audio.play(sound_name)


func _spawn_ring(pos: Vector2, color: Color, radius: float) -> void:
	var ring: Node2D = FX_RING_SCENE.instantiate()
	ring.position = pos
	ring.ring_color = color
	ring.max_radius = radius
	add_child(ring)


func _on_item_collected(pickup: Node) -> void:
	player.add_item(pickup.item_id, pickup.amount, pickup.battery_restore)
	_play_sound("blip")
	_spawn_ring(pickup.global_position, Color(1.0, 0.85, 0.3), 24.0)
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		if pickup.battery_restore > 0.0:
			hud.show_message("%s برداشته شد (+%d باتری)." % [pickup.display_name, int(pickup.battery_restore)])
		else:
			hud.show_message("%s برداشته شد." % pickup.display_name)


func _on_player_caught() -> void:
	player.global_position = SPAWN
	player.velocity = Vector2.ZERO
	_play_sound("sting")
	var hud: CanvasLayer = _get_hud()
	if hud != null:
		hud.flash(Color(1.0, 0.2, 0.2))
		hud.show_message("ربات امنیتی تو را گرفت! به ورودی برگشتی.")
