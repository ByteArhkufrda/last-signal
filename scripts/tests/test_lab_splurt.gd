extends SceneTree
## Last Signal — lab room test (2026-11-30).
##
## Modelled on test_medbay.gd. All counts here are baked-in literals
## computed by gen_lab_godot.py from the real SS13 data (lab_items.json
## + lab_sprites.json + the crop DMM): 759 props (728 in-area notable +
## 31 no-area extras), 260 solid, 9 mobs, 0 robots, 107 seals.
## The room is standalone-only: it is NOT in LevelData and NOT in
## test_rooms.gd (same as the medbay).


## NOTE (2026-11-30, generator fix): this file was first emitted as a GUT
## test, but the repo has NO GUT addon (addons/ holds only godot_ai) and
## test_runner.gd / test_medbay.gd use the SceneTree pattern instead.
## Converted to that pattern: own assert counters + run_tests() loop.
## Test bodies and baked-in counts are unchanged.

var passed := 0
var failed := 0


func _initialize() -> void:
	await run_tests()
	print("Results: %d passed, %d failed, 0 skipped" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func assert_true(value: bool, label: String) -> void:
	assert_eq(value, true, label)


func assert_false(value: bool, label: String) -> void:
	assert_eq(value, false, label)


func assert_not_null(value, label: String) -> void:
	if value != null:
		passed += 1
		print("PASS %s" % label)
	else:
		failed += 1
		push_error("FAIL %s: expected non-null, got null" % label)


func run_tests() -> void:
	await process_frame
	for t in ["test_room_geometry", "test_floor_and_sprites",
			"test_solid_props_on_floor", "test_spawn_is_safe",
			"test_mobs_present", "test_no_robots",
			"test_standalone_has_hud", "test_standalone_has_no_minimap",
			"test_mission_objective",
			"test_bright_lighting", "test_seals_close_borders"]:
		paused = false
		_setup_room()
		await process_frame
		var v = await call(t)
		_teardown_room()
		if v == true:
			passed += 1
			print("PASS %s" % t)
		else:
			failed += 1
			push_error("FAIL %s: did not return true (runtime error?)" % t)


func _setup_room() -> void:
	room = ROOM_SCENE.instantiate()
	room.standalone = true
	root.add_child(room)


func _teardown_room() -> void:
	if room != null:
		room.queue_free()
	room = null

const ROOM_SCRIPT: GDScript = preload("res://scripts/levels/rooms/lab/lab.gd")
const ROOM_SCENE: PackedScene = preload("res://scenes/levels/rooms/lab/lab.tscn")
const PLAY_SCENE: PackedScene = preload("res://scenes/levels/rooms/lab/play_lab.tscn")

## All 403 prop sprites (lab_sprites.json 397 + 6 manually resolved).
const SPRITES := {
		"ai_module_law_core": "res://assets/sprites/lab/ai_module_law_core.png",
		"aicard": "res://assets/sprites/lab/aicard.png",
		"air_sensor_ordnance_burn_chamber": "res://assets/sprites/lab/air_sensor_ordnance_burn_chamber.png",
		"air_sensor_ordnance_freezer_chamber": "res://assets/sprites/lab/air_sensor_ordnance_freezer_chamber.png",
		"airlock_controller_incinerator_ordmix": "res://assets/sprites/lab/airlock_controller_incinerator_ordmix.png",
		"airlock_sensor_incinerator_ordmix": "res://assets/sprites/lab/airlock_sensor_incinerator_ordmix.png",
		"analyzer": "res://assets/sprites/lab/analyzer.png",
		"assembly_igniter": "res://assets/sprites/lab/assembly_igniter.png",
		"assembly_prox_sensor": "res://assets/sprites/lab/assembly_prox_sensor.png",
		"assembly_relic_lavaland": "res://assets/sprites/lab/assembly_relic_lavaland.png",
		"assembly_signaler": "res://assets/sprites/lab/assembly_signaler.png",
		"assembly_timer": "res://assets/sprites/lab/assembly_timer.png",
		"bci_implanter": "res://assets/sprites/lab/bci_implanter.png",
		"beacon": "res://assets/sprites/lab/beacon.png",
		"bed_double": "res://assets/sprites/lab/bed_double.png",
		"bedsheet_rd_double": "res://assets/sprites/lab/bedsheet_rd_double.png",
		"bedsheetbin_empty": "res://assets/sprites/lab/bedsheetbin_empty.png",
		"biopsy_tool": "res://assets/sprites/lab/biopsy_tool.png",
		"bodycontainer_morgue": "res://assets/sprites/lab/bodycontainer_morgue.png",
		"book_manual_wiki_cytology": "res://assets/sprites/lab/book_manual_wiki_cytology.png",
		"book_manual_wiki_ordnance": "res://assets/sprites/lab/book_manual_wiki_ordnance.png",
		"book_manual_wiki_robotics_cyborgs": "res://assets/sprites/lab/book_manual_wiki_robotics_cyborgs.png",
		"book_manual_wiki_security_space_law": "res://assets/sprites/lab/book_manual_wiki_security_space_law.png",
		"book_random": "res://assets/sprites/lab/book_random.png",
		"borg_upgrade_rename": "res://assets/sprites/lab/borg_upgrade_rename.png",
		"brain_processor_organic": "res://assets/sprites/lab/brain_processor_organic.png",
		"button_door": "res://assets/sprites/lab/button_door.png",
		"button_door_directional_east": "res://assets/sprites/lab/button_door_directional_east.png",
		"button_door_directional_north": "res://assets/sprites/lab/button_door_directional_north.png",
		"button_door_directional_south": "res://assets/sprites/lab/button_door_directional_south.png",
		"button_door_directional_west": "res://assets/sprites/lab/button_door_directional_west.png",
		"button_door_incinerator_vent_ordmix": "res://assets/sprites/lab/button_door_incinerator_vent_ordmix.png",
		"button_ignition": "res://assets/sprites/lab/button_ignition.png",
		"button_ignition_incinerator_ordmix": "res://assets/sprites/lab/button_ignition_incinerator_ordmix.png",
		"camera_autoname_directional_east": "res://assets/sprites/lab/camera_autoname_directional_east.png",
		"camera_autoname_directional_south": "res://assets/sprites/lab/camera_autoname_directional_south.png",
		"camera_autoname_directional_west": "res://assets/sprites/lab/camera_autoname_directional_west.png",
		"camera_directional_east": "res://assets/sprites/lab/camera_directional_east.png",
		"camera_directional_north": "res://assets/sprites/lab/camera_directional_north.png",
		"camera_directional_south": "res://assets/sprites/lab/camera_directional_south.png",
		"camera_directional_west": "res://assets/sprites/lab/camera_directional_west.png",
		"cell_charger": "res://assets/sprites/lab/cell_charger.png",
		"chair_comfy": "res://assets/sprites/lab/chair_comfy.png",
		"chair_comfy_black": "res://assets/sprites/lab/chair_comfy_black.png",
		"chair_comfy_brown": "res://assets/sprites/lab/chair_comfy_brown.png",
		"chair_comfy_carp": "res://assets/sprites/lab/chair_comfy_carp.png",
		"chair_office": "res://assets/sprites/lab/chair_office.png",
		"chair_office_light": "res://assets/sprites/lab/chair_office_light.png",
		"chair_sofa_corp": "res://assets/sprites/lab/chair_sofa_corp.png",
		"chair_sofa_corp_corner": "res://assets/sprites/lab/chair_sofa_corp_corner.png",
		"chair_sofa_corp_left": "res://assets/sprites/lab/chair_sofa_corp_left.png",
		"chair_sofa_corp_right": "res://assets/sprites/lab/chair_sofa_corp_right.png",
		"chair_stool_directional_south": "res://assets/sprites/lab/chair_stool_directional_south.png",
		"chair_stool_directional_west": "res://assets/sprites/lab/chair_stool_directional_west.png",
		"chem_master": "res://assets/sprites/lab/chem_master.png",
		"cigbutt": "res://assets/sprites/lab/cigbutt.png",
		"circuitboard_aicore": "res://assets/sprites/lab/circuitboard_aicore.png",
		"circuitboard_machine_autolathe": "res://assets/sprites/lab/circuitboard_machine_autolathe.png",
		"circuitboard_machine_experimentor": "res://assets/sprites/lab/circuitboard_machine_experimentor.png",
		"circuitboard_machine_flatpacker": "res://assets/sprites/lab/circuitboard_machine_flatpacker.png",
		"circuitboard_machine_public_nanite_chamber": "res://assets/sprites/lab/circuitboard_machine_public_nanite_chamber.png",
		"clipboard": "res://assets/sprites/lab/clipboard.png",
		"closet_bombcloset": "res://assets/sprites/lab/closet_bombcloset.png",
		"closet_crate": "res://assets/sprites/lab/closet_crate.png",
		"closet_crate_mod": "res://assets/sprites/lab/closet_crate_mod.png",
		"closet_emcloset": "res://assets/sprites/lab/closet_emcloset.png",
		"closet_firecloset": "res://assets/sprites/lab/closet_firecloset.png",
		"closet_l3closet_scientist": "res://assets/sprites/lab/closet_l3closet_scientist.png",
		"closet_secure_closet_cytology": "res://assets/sprites/lab/closet_secure_closet_cytology.png",
		"closet_secure_closet_personal_cabinet": "res://assets/sprites/lab/closet_secure_closet_personal_cabinet.png",
		"closet_secure_closet_personal_patient": "res://assets/sprites/lab/closet_secure_closet_personal_patient.png",
		"closet_secure_closet_research_director": "res://assets/sprites/lab/closet_secure_closet_research_director.png",
		"closet_secure_closet_security_science": "res://assets/sprites/lab/closet_secure_closet_security_science.png",
		"clothing_accessory_dogtag": "res://assets/sprites/lab/clothing_accessory_dogtag.png",
		"clothing_glasses_science": "res://assets/sprites/lab/clothing_glasses_science.png",
		"clothing_glasses_welding": "res://assets/sprites/lab/clothing_glasses_welding.png",
		"clothing_gloves_latex": "res://assets/sprites/lab/clothing_gloves_latex.png",
		"clothing_head_utility_welding": "res://assets/sprites/lab/clothing_head_utility_welding.png",
		"clothing_mask_gas": "res://assets/sprites/lab/clothing_mask_gas.png",
		"clothing_mask_surgical": "res://assets/sprites/lab/clothing_mask_surgical.png",
		"clothing_shoes_winterboots": "res://assets/sprites/lab/clothing_shoes_winterboots.png",
		"clothing_suit_caution": "res://assets/sprites/lab/clothing_suit_caution.png",
		"clothing_suit_hooded_wintercoat": "res://assets/sprites/lab/clothing_suit_hooded_wintercoat.png",
		"clothing_suit_toggle_lawyer_purple": "res://assets/sprites/lab/clothing_suit_toggle_lawyer_purple.png",
		"coffee_cartridge": "res://assets/sprites/lab/coffee_cartridge.png",
		"coffee_cartridge_decaf": "res://assets/sprites/lab/coffee_cartridge_decaf.png",
		"coffeemaker": "res://assets/sprites/lab/coffeemaker.png",
		"compact_remote": "res://assets/sprites/lab/compact_remote.png",
		"component_printer": "res://assets/sprites/lab/component_printer.png",
		"computer_atmos_control_ordnancemix": "res://assets/sprites/lab/computer_atmos_control_ordnancemix.png",
		"computer_camera_advanced_xenobio": "res://assets/sprites/lab/computer_camera_advanced_xenobio.png",
		"computer_dna_console": "res://assets/sprites/lab/computer_dna_console.png",
		"computer_mech_bay_power_console": "res://assets/sprites/lab/computer_mech_bay_power_console.png",
		"computer_mecha": "res://assets/sprites/lab/computer_mecha.png",
		"computer_mechpad": "res://assets/sprites/lab/computer_mechpad.png",
		"computer_nanite_chamber_control": "res://assets/sprites/lab/computer_nanite_chamber_control.png",
		"computer_nanite_cloud_controller": "res://assets/sprites/lab/computer_nanite_cloud_controller.png",
		"computer_operating": "res://assets/sprites/lab/computer_operating.png",
		"computer_rdconsole": "res://assets/sprites/lab/computer_rdconsole.png",
		"computer_rdservercontrol": "res://assets/sprites/lab/computer_rdservercontrol.png",
		"computer_records_medical_laptop": "res://assets/sprites/lab/computer_records_medical_laptop.png",
		"computer_records_security": "res://assets/sprites/lab/computer_records_security.png",
		"computer_robotics": "res://assets/sprites/lab/computer_robotics.png",
		"computer_security_telescreen_entertainment_directional_south": "res://assets/sprites/lab/computer_security_telescreen_entertainment_directional_south.png",
		"computer_security_telescreen_ordnance_directional_north": "res://assets/sprites/lab/computer_security_telescreen_ordnance_directional_north.png",
		"computer_security_telescreen_rd_directional_east": "res://assets/sprites/lab/computer_security_telescreen_rd_directional_east.png",
		"computer_security_telescreen_research_directional_south": "res://assets/sprites/lab/computer_security_telescreen_research_directional_south.png",
		"computer_security_telescreen_xeno_directional_north": "res://assets/sprites/lab/computer_security_telescreen_xeno_directional_north.png",
		"controller": "res://assets/sprites/lab/controller.png",
		"crowbar": "res://assets/sprites/lab/crowbar.png",
		"crowbar_large": "res://assets/sprites/lab/crowbar_large.png",
		"digital_clock_directional_south": "res://assets/sprites/lab/digital_clock_directional_south.png",
		"dish_drive_bullet": "res://assets/sprites/lab/dish_drive_bullet.png",
		"disk_computer_ordnance": "res://assets/sprites/lab/disk_computer_ordnance.png",
		"disk_holodisk": "res://assets/sprites/lab/disk_holodisk.png",
		"displaycase_labcage": "res://assets/sprites/lab/displaycase_labcage.png",
		"disposal_bin": "res://assets/sprites/lab/disposal_bin.png",
		"disposaloutlet": "res://assets/sprites/lab/disposaloutlet.png",
		"dna_infuser": "res://assets/sprites/lab/dna_infuser.png",
		"dna_scannernew": "res://assets/sprites/lab/dna_scannernew.png",
		"door_airlock_bathroom": "res://assets/sprites/lab/door_airlock_bathroom.png",
		"door_airlock_command": "res://assets/sprites/lab/door_airlock_command.png",
		"door_airlock_command_glass": "res://assets/sprites/lab/door_airlock_command_glass.png",
		"door_airlock_maintenance": "res://assets/sprites/lab/door_airlock_maintenance.png",
		"door_airlock_research": "res://assets/sprites/lab/door_airlock_research.png",
		"door_airlock_research_glass": "res://assets/sprites/lab/door_airlock_research_glass.png",
		"door_airlock_research_glass_incinerator_ordmix_exterior": "res://assets/sprites/lab/door_airlock_research_glass_incinerator_ordmix_exterior.png",
		"door_airlock_research_glass_incinerator_ordmix_interior": "res://assets/sprites/lab/door_airlock_research_glass_incinerator_ordmix_interior.png",
		"door_airlock_security_glass": "res://assets/sprites/lab/door_airlock_security_glass.png",
		"door_firedoor": "res://assets/sprites/lab/door_firedoor.png",
		"door_firedoor_heavy": "res://assets/sprites/lab/door_firedoor_heavy.png",
		"door_poddoor": "res://assets/sprites/lab/door_poddoor.png",
		"door_poddoor_incinerator_ordmix": "res://assets/sprites/lab/door_poddoor_incinerator_ordmix.png",
		"door_poddoor_massdriver_ordnance": "res://assets/sprites/lab/door_poddoor_massdriver_ordnance.png",
		"door_poddoor_preopen": "res://assets/sprites/lab/door_poddoor_preopen.png",
		"door_poddoor_shutters": "res://assets/sprites/lab/door_poddoor_shutters.png",
		"door_poddoor_shutters_preopen": "res://assets/sprites/lab/door_poddoor_shutters_preopen.png",
		"door_window_brigdoor_left_directional_north": "res://assets/sprites/lab/door_window_brigdoor_left_directional_north.png",
		"door_window_brigdoor_left_directional_south": "res://assets/sprites/lab/door_window_brigdoor_left_directional_south.png",
		"door_window_brigdoor_left_directional_west": "res://assets/sprites/lab/door_window_brigdoor_left_directional_west.png",
		"door_window_left_directional_east": "res://assets/sprites/lab/door_window_left_directional_east.png",
		"door_window_left_directional_south": "res://assets/sprites/lab/door_window_left_directional_south.png",
		"door_window_left_directional_west": "res://assets/sprites/lab/door_window_left_directional_west.png",
		"door_window_right_directional_east": "res://assets/sprites/lab/door_window_right_directional_east.png",
		"door_window_right_directional_north": "res://assets/sprites/lab/door_window_right_directional_north.png",
		"door_window_right_directional_south": "res://assets/sprites/lab/door_window_right_directional_south.png",
		"door_window_right_directional_west": "res://assets/sprites/lab/door_window_right_directional_west.png",
		"doppler_array": "res://assets/sprites/lab/doppler_array.png",
		"dresser": "res://assets/sprites/lab/dresser.png",
		"ecto_sniffer": "res://assets/sprites/lab/ecto_sniffer.png",
		"experi_scanner": "res://assets/sprites/lab/experi_scanner.png",
		"extinguisher_cabinet_directional_east": "res://assets/sprites/lab/extinguisher_cabinet_directional_east.png",
		"extinguisher_cabinet_directional_north": "res://assets/sprites/lab/extinguisher_cabinet_directional_north.png",
		"extinguisher_cabinet_directional_west": "res://assets/sprites/lab/extinguisher_cabinet_directional_west.png",
		"extinguisher_mini": "res://assets/sprites/lab/extinguisher_mini.png",
		"fans_tiny": "res://assets/sprites/lab/fans_tiny.png",
		"fax": "res://assets/sprites/lab/fax.png",
		"fax_heads_rd": "res://assets/sprites/lab/fax_heads_rd.png",
		"filingcabinet": "res://assets/sprites/lab/filingcabinet.png",
		"filingcabinet_chestdrawer": "res://assets/sprites/lab/filingcabinet_chestdrawer.png",
		"filingcabinet_chestdrawer_wheeled": "res://assets/sprites/lab/filingcabinet_chestdrawer_wheeled.png",
		"fireaxecabinet_mechremoval_directional_south": "res://assets/sprites/lab/fireaxecabinet_mechremoval_directional_south.png",
		"flesh_shears": "res://assets/sprites/lab/flesh_shears.png",
		"flora_bush_flowers_yw_style_random": "res://assets/sprites/lab/flora_bush_flowers_yw_style_random.png",
		"flora_bush_grassy_style_random": "res://assets/sprites/lab/flora_bush_grassy_style_random.png",
		"flora_bush_jungle_b": "res://assets/sprites/lab/flora_bush_jungle_b.png",
		"flora_bush_sparsegrass_style_random": "res://assets/sprites/lab/flora_bush_sparsegrass_style_random.png",
		"flora_bush_sunny_style_random": "res://assets/sprites/lab/flora_bush_sunny_style_random.png",
		"flora_grass_jungle": "res://assets/sprites/lab/flora_grass_jungle.png",
		"flora_rock_pile_jungle_style_random": "res://assets/sprites/lab/flora_rock_pile_jungle_style_random.png",
		"folder_white": "res://assets/sprites/lab/folder_white.png",
		"food_candy_trash": "res://assets/sprites/lab/food_candy_trash.png",
		"food_cheese_wedge": "res://assets/sprites/lab/food_cheese_wedge.png",
		"food_deadmouse": "res://assets/sprites/lab/food_deadmouse.png",
		"frame_computer": "res://assets/sprites/lab/frame_computer.png",
		"frame_machine_secured": "res://assets/sprites/lab/frame_machine_secured.png",
		"gps_science": "res://assets/sprites/lab/gps_science.png",
		"grille": "res://assets/sprites/lab/grille.png",
		"gun_energy_laser_carbine_practice": "res://assets/sprites/lab/gun_energy_laser_carbine_practice.png",
		"gun_energy_laser_practice": "res://assets/sprites/lab/gun_energy_laser_practice.png",
		"hand_labeler": "res://assets/sprites/lab/hand_labeler.png",
		"healthanalyzer": "res://assets/sprites/lab/healthanalyzer.png",
		"holopad": "res://assets/sprites/lab/holopad.png",
		"holosign_creator_atmos": "res://assets/sprites/lab/holosign_creator_atmos.png",
		"hydroponics_soil": "res://assets/sprites/lab/hydroponics_soil.png",
		"igniter": "res://assets/sprites/lab/igniter.png",
		"igniter_incinerator_ordmix": "res://assets/sprites/lab/igniter_incinerator_ordmix.png",
		"integrated_circuit_loaded_hello_world": "res://assets/sprites/lab/integrated_circuit_loaded_hello_world.png",
		"integrated_circuit_loaded_speech_relay": "res://assets/sprites/lab/integrated_circuit_loaded_speech_relay.png",
		"keycard_auth_wall_mounted_directional_east": "res://assets/sprites/lab/keycard_auth_wall_mounted_directional_east.png",
		"kirbyplants_random": "res://assets/sprites/lab/kirbyplants_random.png",
		"light_directional_east": "res://assets/sprites/lab/light_directional_east.png",
		"light_directional_north": "res://assets/sprites/lab/light_directional_north.png",
		"light_directional_south": "res://assets/sprites/lab/light_directional_south.png",
		"light_directional_west": "res://assets/sprites/lab/light_directional_west.png",
		"light_floor": "res://assets/sprites/lab/light_floor.png",
		"light_small_dim_directional_south": "res://assets/sprites/lab/light_small_dim_directional_south.png",
		"light_small_directional_east": "res://assets/sprites/lab/light_small_directional_east.png",
		"light_small_directional_north": "res://assets/sprites/lab/light_small_directional_north.png",
		"light_small_directional_south": "res://assets/sprites/lab/light_small_directional_south.png",
		"light_small_directional_west": "res://assets/sprites/lab/light_small_directional_west.png",
		"light_switch": "res://assets/sprites/lab/light_switch.png",
		"light_switch_directional_east": "res://assets/sprites/lab/light_switch_directional_east.png",
		"light_switch_directional_south": "res://assets/sprites/lab/light_switch_directional_south.png",
		"light_switch_directional_west": "res://assets/sprites/lab/light_switch_directional_west.png",
		"marker_beacon_indigo": "res://assets/sprites/lab/marker_beacon_indigo.png",
		"marker_beacon_jade": "res://assets/sprites/lab/marker_beacon_jade.png",
		"marker_beacon_purple": "res://assets/sprites/lab/marker_beacon_purple.png",
		"marker_beacon_violet": "res://assets/sprites/lab/marker_beacon_violet.png",
		"mass_driver_ordnance": "res://assets/sprites/lab/mass_driver_ordnance.png",
		"mech_bay_recharge_port": "res://assets/sprites/lab/mech_bay_recharge_port.png",
		"mecha_part_fabricator": "res://assets/sprites/lab/mecha_part_fabricator.png",
		"mechpad": "res://assets/sprites/lab/mechpad.png",
		"meter": "res://assets/sprites/lab/meter.png",
		"meter_layer2": "res://assets/sprites/lab/meter_layer2.png",
		"microscope": "res://assets/sprites/lab/microscope.png",
		"microwave_engineering_cell_included": "res://assets/sprites/lab/microwave_engineering_cell_included.png",
		"mirror": "res://assets/sprites/lab/mirror.png",
		"modular_computer_preset_cargochat_science": "res://assets/sprites/lab/modular_computer_preset_cargochat_science.png",
		"modular_computer_preset_civilian": "res://assets/sprites/lab/modular_computer_preset_civilian.png",
		"modular_computer_preset_id": "res://assets/sprites/lab/modular_computer_preset_id.png",
		"modular_computer_preset_research": "res://assets/sprites/lab/modular_computer_preset_research.png",
		"module_duplicator": "res://assets/sprites/lab/module_duplicator.png",
		"monkey": "res://assets/sprites/lab/monkey.png",
		"monkey_recycler": "res://assets/sprites/lab/monkey_recycler.png",
		"mop": "res://assets/sprites/lab/mop.png",
		"mouse_white": "res://assets/sprites/lab/mouse_white.png",
		"multitool": "res://assets/sprites/lab/multitool.png",
		"nanite_chamber": "res://assets/sprites/lab/nanite_chamber.png",
		"nanite_program_hub": "res://assets/sprites/lab/nanite_program_hub.png",
		"nanite_programmer": "res://assets/sprites/lab/nanite_programmer.png",
		"navbeacon": "res://assets/sprites/lab/navbeacon.png",
		"newscaster_directional_east": "res://assets/sprites/lab/newscaster_directional_east.png",
		"newscaster_directional_north": "res://assets/sprites/lab/newscaster_directional_north.png",
		"newscaster_directional_south": "res://assets/sprites/lab/newscaster_directional_south.png",
		"newscaster_directional_west": "res://assets/sprites/lab/newscaster_directional_west.png",
		"noticeboard_directional_north": "res://assets/sprites/lab/noticeboard_directional_north.png",
		"noticeboard_directional_south": "res://assets/sprites/lab/noticeboard_directional_south.png",
		"noticeboard_rd": "res://assets/sprites/lab/noticeboard_rd.png",
		"pai_card": "res://assets/sprites/lab/pai_card.png",
		"paper": "res://assets/sprites/lab/paper.png",
		"paper_bin": "res://assets/sprites/lab/paper_bin.png",
		"pdapainter_research": "res://assets/sprites/lab/pdapainter_research.png",
		"pen": "res://assets/sprites/lab/pen.png",
		"petri_dish": "res://assets/sprites/lab/petri_dish.png",
		"petri_dish_oldstation": "res://assets/sprites/lab/petri_dish_oldstation.png",
		"petri_dish_random": "res://assets/sprites/lab/petri_dish_random.png",
		"photocopier_prebuilt": "res://assets/sprites/lab/photocopier_prebuilt.png",
		"pipe_dispenser": "res://assets/sprites/lab/pipe_dispenser.png",
		"plasticflaps_kitchen": "res://assets/sprites/lab/plasticflaps_kitchen.png",
		"plasticflaps_opaque": "res://assets/sprites/lab/plasticflaps_opaque.png",
		"portable_atmospherics_canister": "res://assets/sprites/lab/portable_atmospherics_canister.png",
		"portable_atmospherics_canister_bz": "res://assets/sprites/lab/portable_atmospherics_canister_bz.png",
		"portable_atmospherics_canister_carbon_dioxide": "res://assets/sprites/lab/portable_atmospherics_canister_carbon_dioxide.png",
		"portable_atmospherics_canister_nitrogen": "res://assets/sprites/lab/portable_atmospherics_canister_nitrogen.png",
		"portable_atmospherics_canister_nitrous_oxide": "res://assets/sprites/lab/portable_atmospherics_canister_nitrous_oxide.png",
		"portable_atmospherics_canister_oxygen": "res://assets/sprites/lab/portable_atmospherics_canister_oxygen.png",
		"portable_atmospherics_canister_plasma": "res://assets/sprites/lab/portable_atmospherics_canister_plasma.png",
		"portable_atmospherics_pipe_scrubber": "res://assets/sprites/lab/portable_atmospherics_pipe_scrubber.png",
		"portable_atmospherics_pump": "res://assets/sprites/lab/portable_atmospherics_pump.png",
		"portable_atmospherics_scrubber": "res://assets/sprites/lab/portable_atmospherics_scrubber.png",
		"power_shieldwallgen_xenobiologyaccess": "res://assets/sprites/lab/power_shieldwallgen_xenobiologyaccess.png",
		"processor_slime": "res://assets/sprites/lab/processor_slime.png",
		"rack": "res://assets/sprites/lab/rack.png",
		"radio_headset_headset_medsci": "res://assets/sprites/lab/radio_headset_headset_medsci.png",
		"radio_intercom_directional_east": "res://assets/sprites/lab/radio_intercom_directional_east.png",
		"radio_intercom_directional_north": "res://assets/sprites/lab/radio_intercom_directional_north.png",
		"radio_intercom_directional_south": "res://assets/sprites/lab/radio_intercom_directional_south.png",
		"radio_intercom_directional_west": "res://assets/sprites/lab/radio_intercom_directional_west.png",
		"radio_off": "res://assets/sprites/lab/radio_off.png",
		"railing": "res://assets/sprites/lab/railing.png",
		"railing_corner_end": "res://assets/sprites/lab/railing_corner_end.png",
		"railing_corner_end_flip": "res://assets/sprites/lab/railing_corner_end_flip.png",
		"reagent_containers_cup_beaker": "res://assets/sprites/lab/reagent_containers_cup_beaker.png",
		"reagent_containers_cup_beaker_large": "res://assets/sprites/lab/reagent_containers_cup_beaker_large.png",
		"reagent_containers_cup_bottle_nutrient_empty": "res://assets/sprites/lab/reagent_containers_cup_bottle_nutrient_empty.png",
		"reagent_containers_cup_glass_coffee": "res://assets/sprites/lab/reagent_containers_cup_glass_coffee.png",
		"reagent_containers_dropper": "res://assets/sprites/lab/reagent_containers_dropper.png",
		"reagent_containers_hypospray_medipen_deforest_robot_liquid_solder": "res://assets/sprites/lab/reagent_containers_hypospray_medipen_deforest_robot_liquid_solder.png",
		"reagent_containers_medigel_sterilizine": "res://assets/sprites/lab/reagent_containers_medigel_sterilizine.png",
		"reagent_containers_spray_cleaner": "res://assets/sprites/lab/reagent_containers_spray_cleaner.png",
		"reagent_dispensers_fueltank": "res://assets/sprites/lab/reagent_dispensers_fueltank.png",
		"reagent_dispensers_wall_peppertank_directional_south": "res://assets/sprites/lab/reagent_dispensers_wall_peppertank_directional_south.png",
		"reagentgrinder": "res://assets/sprites/lab/reagentgrinder.png",
		"recharge_station": "res://assets/sprites/lab/recharge_station.png",
		"recharger": "res://assets/sprites/lab/recharger.png",
		"requests_console": "res://assets/sprites/lab/requests_console.png",
		"requests_console_directional_east": "res://assets/sprites/lab/requests_console_directional_east.png",
		"requests_console_directional_north": "res://assets/sprites/lab/requests_console_directional_north.png",
		"requests_console_directional_south": "res://assets/sprites/lab/requests_console_directional_south.png",
		"requests_console_directional_west": "res://assets/sprites/lab/requests_console_directional_west.png",
		"research_anomaly_refinery": "res://assets/sprites/lab/research_anomaly_refinery.png",
		"rnd_destructive_analyzer": "res://assets/sprites/lab/rnd_destructive_analyzer.png",
		"rnd_experimentor": "res://assets/sprites/lab/rnd_experimentor.png",
		"rnd_production_circuit_imprinter_department_science": "res://assets/sprites/lab/rnd_production_circuit_imprinter_department_science.png",
		"rnd_production_protolathe_department_science": "res://assets/sprites/lab/rnd_production_protolathe_department_science.png",
		"rnd_server": "res://assets/sprites/lab/rnd_server.png",
		"rnd_server_master": "res://assets/sprites/lab/rnd_server_master.png",
		"robot_suit": "res://assets/sprites/lab/robot_suit.png",
		"screwdriver": "res://assets/sprites/lab/screwdriver.png",
		"secure_safe_directional_south": "res://assets/sprites/lab/secure_safe_directional_south.png",
		"shower_directional_west": "res://assets/sprites/lab/shower_directional_west.png",
		"sign_calendar_directional_north": "res://assets/sprites/lab/sign_calendar_directional_north.png",
		"sign_departments_xenobio_directional_south": "res://assets/sprites/lab/sign_departments_xenobio_directional_south.png",
		"sign_poster_official_random_directional_east": "res://assets/sprites/lab/sign_poster_official_random_directional_east.png",
		"sign_poster_official_random_directional_north": "res://assets/sprites/lab/sign_poster_official_random_directional_north.png",
		"sign_poster_official_random_directional_south": "res://assets/sprites/lab/sign_poster_official_random_directional_south.png",
		"sign_poster_official_random_directional_west": "res://assets/sprites/lab/sign_poster_official_random_directional_west.png",
		"sign_poster_official_safety_report_directional_south": "res://assets/sprites/lab/sign_poster_official_safety_report_directional_south.png",
		"sign_poster_official_science_directional_north": "res://assets/sprites/lab/sign_poster_official_science_directional_north.png",
		"sign_poster_random_directional_east": "res://assets/sprites/lab/sign_poster_random_directional_east.png",
		"sign_warning_biohazard": "res://assets/sprites/lab/sign_warning_biohazard.png",
		"sign_warning_docking_directional_east": "res://assets/sprites/lab/sign_warning_docking_directional_east.png",
		"sign_warning_electric_shock_directional_south": "res://assets/sprites/lab/sign_warning_electric_shock_directional_south.png",
		"sign_warning_fire_directional_east": "res://assets/sprites/lab/sign_warning_fire_directional_east.png",
		"sign_warning_fire_directional_south": "res://assets/sprites/lab/sign_warning_fire_directional_south.png",
		"sign_warning_no_smoking_directional_east": "res://assets/sprites/lab/sign_warning_no_smoking_directional_east.png",
		"sign_warning_no_smoking_directional_north": "res://assets/sprites/lab/sign_warning_no_smoking_directional_north.png",
		"sign_warning_no_smoking_directional_west": "res://assets/sprites/lab/sign_warning_no_smoking_directional_west.png",
		"sign_warning_secure_area_directional_east": "res://assets/sprites/lab/sign_warning_secure_area_directional_east.png",
		"sign_warning_secure_area_directional_north": "res://assets/sprites/lab/sign_warning_secure_area_directional_north.png",
		"sign_warning_secure_area_directional_south": "res://assets/sprites/lab/sign_warning_secure_area_directional_south.png",
		"sign_warning_secure_area_directional_west": "res://assets/sprites/lab/sign_warning_secure_area_directional_west.png",
		"sign_warning_vacuum_external_directional_south": "res://assets/sprites/lab/sign_warning_vacuum_external_directional_south.png",
		"sign_warning_vacuum_external_directional_west": "res://assets/sprites/lab/sign_warning_vacuum_external_directional_west.png",
		"sink_directional_east": "res://assets/sprites/lab/sink_directional_east.png",
		"sink_directional_south": "res://assets/sprites/lab/sink_directional_south.png",
		"sink_directional_west": "res://assets/sprites/lab/sink_directional_west.png",
		"slime": "res://assets/sprites/lab/slime.png",
		"slime_scanner": "res://assets/sprites/lab/slime_scanner.png",
		"smartfridge_extract_preloaded": "res://assets/sprites/lab/smartfridge_extract_preloaded.png",
		"smartfridge_organ": "res://assets/sprites/lab/smartfridge_organ.png",
		"smartfridge_petri_preloaded": "res://assets/sprites/lab/smartfridge_petri_preloaded.png",
		"soap": "res://assets/sprites/lab/soap.png",
		"space_heater": "res://assets/sprites/lab/space_heater.png",
		"stack_sheet_glass_fifty": "res://assets/sprites/lab/stack_sheet_glass_fifty.png",
		"stack_sheet_iron_fifty": "res://assets/sprites/lab/stack_sheet_iron_fifty.png",
		"stack_sheet_mineral_plasma": "res://assets/sprites/lab/stack_sheet_mineral_plasma.png",
		"stack_sheet_mineral_plasma_thirty": "res://assets/sprites/lab/stack_sheet_mineral_plasma_thirty.png",
		"stack_sheet_plasteel_twenty": "res://assets/sprites/lab/stack_sheet_plasteel_twenty.png",
		"stamp_head_rd": "res://assets/sprites/lab/stamp_head_rd.png",
		"status_display_evac_directional_north": "res://assets/sprites/lab/status_display_evac_directional_north.png",
		"status_display_evac_directional_west": "res://assets/sprites/lab/status_display_evac_directional_west.png",
		"stock_parts_micro_laser": "res://assets/sprites/lab/stock_parts_micro_laser.png",
		"stock_parts_power_store_cell_empty": "res://assets/sprites/lab/stock_parts_power_store_cell_empty.png",
		"stock_parts_power_store_cell_high": "res://assets/sprites/lab/stock_parts_power_store_cell_high.png",
		"stock_parts_scanning_module": "res://assets/sprites/lab/stock_parts_scanning_module.png",
		"stock_parts_servo": "res://assets/sprites/lab/stock_parts_servo.png",
		"storage_bag_xeno": "res://assets/sprites/lab/storage_bag_xeno.png",
		"storage_belt_utility": "res://assets/sprites/lab/storage_belt_utility.png",
		"storage_box_bodybags": "res://assets/sprites/lab/storage_box_bodybags.png",
		"storage_box_disks": "res://assets/sprites/lab/storage_box_disks.png",
		"storage_box_disks_nanite": "res://assets/sprites/lab/storage_box_disks_nanite.png",
		"storage_box_gloves": "res://assets/sprites/lab/storage_box_gloves.png",
		"storage_box_monkeycubes": "res://assets/sprites/lab/storage_box_monkeycubes.png",
		"storage_box_petridish": "res://assets/sprites/lab/storage_box_petridish.png",
		"storage_box_stickers_googly": "res://assets/sprites/lab/storage_box_stickers_googly.png",
		"storage_box_swab": "res://assets/sprites/lab/storage_box_swab.png",
		"storage_box_syringes": "res://assets/sprites/lab/storage_box_syringes.png",
		"storage_medkit_regular": "res://assets/sprites/lab/storage_medkit_regular.png",
		"storage_medkit_robotic_repair_preemo_stocked": "res://assets/sprites/lab/storage_medkit_robotic_repair_preemo_stocked.png",
		"storage_medkit_toxin": "res://assets/sprites/lab/storage_medkit_toxin.png",
		"storage_pill_bottle_mutadone": "res://assets/sprites/lab/storage_pill_bottle_mutadone.png",
		"storage_toolbox_electrical": "res://assets/sprites/lab/storage_toolbox_electrical.png",
		"storage_toolbox_mechanical": "res://assets/sprites/lab/storage_toolbox_mechanical.png",
		"suit_storage_unit_rd": "res://assets/sprites/lab/suit_storage_unit_rd.png",
		"swab": "res://assets/sprites/lab/swab.png",
		"table": "res://assets/sprites/lab/table.png",
		"table_glass": "res://assets/sprites/lab/table_glass.png",
		"table_optable": "res://assets/sprites/lab/table_optable.png",
		"table_reinforced": "res://assets/sprites/lab/table_reinforced.png",
		"table_reinforced_rglass": "res://assets/sprites/lab/table_reinforced_rglass.png",
		"table_wood": "res://assets/sprites/lab/table_wood.png",
		"table_wood_fancy_purple": "res://assets/sprites/lab/table_wood_fancy_purple.png",
		"tank_dispenser": "res://assets/sprites/lab/tank_dispenser.png",
		"tank_holder_extinguisher": "res://assets/sprites/lab/tank_holder_extinguisher.png",
		"tank_internals_anesthetic": "res://assets/sprites/lab/tank_internals_anesthetic.png",
		"target_alien": "res://assets/sprites/lab/target_alien.png",
		"target_clown": "res://assets/sprites/lab/target_clown.png",
		"target_syndicate": "res://assets/sprites/lab/target_syndicate.png",
		"tgui_book_manual_infuser": "res://assets/sprites/lab/tgui_book_manual_infuser.png",
		"toilet": "res://assets/sprites/lab/toilet.png",
		"toy_figure_borg": "res://assets/sprites/lab/toy_figure_borg.png",
		"toy_figure_rd": "res://assets/sprites/lab/toy_figure_rd.png",
		"toy_figure_roboticist": "res://assets/sprites/lab/toy_figure_roboticist.png",
		"toy_plush_skyrat_fermis": "res://assets/sprites/lab/toy_plush_skyrat_fermis.png",
		"toy_plush_skyrat_immovable_rod": "res://assets/sprites/lab/toy_plush_skyrat_immovable_rod.png",
		"toy_plush_slimeplushie": "res://assets/sprites/lab/toy_plush_slimeplushie.png",
		"toy_toy_dagger": "res://assets/sprites/lab/toy_toy_dagger.png",
		"training_machine": "res://assets/sprites/lab/training_machine.png",
		"transfer_valve": "res://assets/sprites/lab/transfer_valve.png",
		"trash_raisins": "res://assets/sprites/lab/trash_raisins.png",
		"vatgrower": "res://assets/sprites/lab/vatgrower.png",
		"vending_cigarette": "res://assets/sprites/lab/vending_cigarette.png",
		"vending_coffee": "res://assets/sprites/lab/vending_coffee.png",
		"vending_wallmed_directional_north": "res://assets/sprites/lab/vending_wallmed_directional_north.png",
		"vending_wardrobe_gene_wardrobe": "res://assets/sprites/lab/vending_wardrobe_gene_wardrobe.png",
		"vending_wardrobe_robo_wardrobe": "res://assets/sprites/lab/vending_wardrobe_robo_wardrobe.png",
		"vending_wardrobe_science_wardrobe": "res://assets/sprites/lab/vending_wardrobe_science_wardrobe.png",
		"vending_wardrobe_sec_wardrobe": "res://assets/sprites/lab/vending_wardrobe_sec_wardrobe.png",
		"wall_healer_directional_west": "res://assets/sprites/lab/wall_healer_directional_west.png",
		"window_fulltile": "res://assets/sprites/lab/window_fulltile.png",
		"wrench": "res://assets/sprites/lab/wrench.png",
	}
const PLAYER_SPRITE := "res://assets/sprites/lab/player.png"
const ROBOT_SPRITE := "res://assets/sprites/lab/robot.png"
const FLOOR_SPRITE := "res://assets/sprites/lab/floor_lab.png"
const WALL_SHEET := "res://assets/sprites/lab/wall_sheet.png"
## Non-32x32 sprites (real SS13 icon sizes).
const EXPECTED_SIZES := {
		"bci_implanter": Vector2(32, 64),
		"closet_bombcloset": Vector2(32, 48),
		"closet_crate": Vector2(32, 48),
		"closet_crate_mod": Vector2(32, 48),
		"closet_emcloset": Vector2(32, 48),
		"closet_firecloset": Vector2(32, 48),
		"closet_l3closet_scientist": Vector2(32, 48),
		"closet_secure_closet_cytology": Vector2(32, 48),
		"closet_secure_closet_personal_cabinet": Vector2(32, 48),
		"closet_secure_closet_personal_patient": Vector2(32, 48),
		"closet_secure_closet_research_director": Vector2(32, 48),
		"closet_secure_closet_security_science": Vector2(32, 48),
		"nanite_chamber": Vector2(32, 64),
		"railing": Vector2(32, 48),
		"railing_corner_end": Vector2(32, 48),
		"railing_corner_end_flip": Vector2(32, 48),
		"rnd_experimentor": Vector2(64, 32),
		"table_wood_fancy_purple": Vector2(32, 34),
	}
const MAP_W := 49
const MAP_H := 52
const WALL_CELLS := 955
const HASH_CELLS := 569
const VOID_CELLS := 386
const MERGED_RECTS := 207
const SEAL_COUNT := 107
const PROP_COUNT := 759
const SOLID_COUNT := 260
const SPAWN := Vector2(464, 496)
const SPAWN_CELL := Vector2i(14, 15)
## [key, px, py] of the 9 source mobs, sorted by (py, px).
const MOBS := [
		["monkey", 1072, 400],
		["monkey", 1104, 336],
		["monkey", 1136, 336],
		["monkey", 1136, 368],
		["mouse_white", 464, 1136],
		["slime", 208, 1136],
		["slime", 208, 1328],
		["slime", 208, 1520],
		["slime", 464, 1264],
	]
const DOUBLE_SOLID_CELLS := [Vector2i(16,7), Vector2i(9,11), Vector2i(14,26), Vector2i(16,33), Vector2i(23,38), Vector2i(24,38), Vector2i(25,38), Vector2i(26,38), Vector2i(21,40), Vector2i(23,40)]
const LETTER_COUNTS := {
		"A": 32,
		"B": 84,
		"C": 20,
		"D": 67,
		"E": 86,
		"F": 9,
		"G": 58,
		"K": 30,
		"L": 40,
		"M": 29,
		"O": 94,
		"R": 137,
		"S": 37,
		"T": 36,
		"U": 14,
		"V": 19,
		"Y": 21,
		"Z": 272,
	}
const WALL_JUNCTIONS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 38, 74]
const RWALL_JUNCTIONS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 23, 38, 75, 141]

var room: Node2D = null


func _props_by_key(key: String) -> Array:
	var out: Array = []
	for row in ROOM_SCRIPT.PROPS:
		if row[0] == key:
			out.append(row)
	return out


func _solid_props() -> Array:
	var out: Array = []
	for row in ROOM_SCRIPT.PROPS:
		if row[3]:
			out.append(row)
	return out


func count_sprite_offset(parent: Node, key: String, offset: Vector2) -> int:
	var n := 0
	var tex: Texture2D = load(SPRITES[key])
	for spr in parent.find_children("*", "Sprite2D", true, false):
		if spr.texture == tex and spr.position == offset:
			n += 1
	return n


func test_room_geometry() -> bool:
	assert_eq(ROOM_SCRIPT.MAP.size(), MAP_H, "MAP must have 52 rows")
	for r in ROOM_SCRIPT.MAP:
		assert_eq(r.length(), MAP_W, "every MAP row must be 49 chars")
	var hash_n := 0
	var void_n := 0
	var letter_n: Dictionary = {}
	for r in ROOM_SCRIPT.MAP:
		for ch in r:
			assert_true("#X.ZRBMLGOSTUFEAYKVDC".contains(ch), "MAP has an unknown letter: %s" % ch)
			if ch == "#":
				hash_n += 1
			elif ch == "X":
				void_n += 1
			elif ch != ".":
				letter_n[ch] = int(letter_n.get(ch, 0)) + 1
	assert_eq(hash_n, HASH_CELLS, "wall cells")
	assert_eq(void_n, VOID_CELLS, "void cells")
	assert_eq(hash_n + void_n, WALL_CELLS, "solid cells")
	for ch in LETTER_COUNTS:
		assert_eq(int(letter_n.get(ch, 0)), LETTER_COUNTS[ch], "floor cells for area %s" % ch)
	assert_eq(room.room_rect, Rect2(0, 0, 1568, 1664), "room_rect")
	assert_eq(room.room_tile_rect, Rect2i(0, 0, 98, 104), "room_tile_rect")
	assert_eq(room.room_key, "lab", "room_key")
	assert_eq(room.area_name, "آزمایشگاه تحقیقاتی", "area_name")
	assert_eq(room.spawn_point, SPAWN, "spawn_point")
	assert_eq(room.wall_rects().size(), MERGED_RECTS, "merged wall rects")
	# Every wall cell's junction must have a sheet row (corrected mapping).
	for cy in range(MAP_H):
		for cx in range(MAP_W):
			if ROOM_SCRIPT.MAP[cy][cx] != "#":
				continue
			var j: int = room._wall_junction(cx, cy)
			if ROOM_SCRIPT.WALLTYPE[cy][cx] == "w":
				assert_true(j in WALL_JUNCTIONS, "wall junction %d at (%d,%d) has no sheet row" % [j, cx, cy])
			else:
				assert_true(j in RWALL_JUNCTIONS, "r_wall junction %d at (%d,%d) has no sheet row" % [j, cx, cy])
	# Wall body: one shape per merged rect, plus one sprite per '#' cell.
	var walls: StaticBody2D = room.get_node("Walls_lab")
	var shapes := 0
	var sprites := 0
	for child in walls.get_children():
		if child is CollisionShape2D:
			shapes += 1
		elif child is Sprite2D:
			sprites += 1
	assert_eq(shapes, MERGED_RECTS, "wall body shapes == merged rects")
	assert_eq(sprites, HASH_CELLS, "one wall sprite per '#' cell")
	return true

func test_floor_and_sprites() -> bool:
	assert_eq(SPRITES.size(), 403, "403 prop sprites")
	var floor: Sprite2D = room.get_node("Floor")
	assert_not_null(floor, "Floor sprite exists")
	assert_eq((floor.texture as Texture2D).get_size(), Vector2(1568, 1664), "floor sprite size")
	for key in SPRITES:
		var tex: Texture2D = load(SPRITES[key])
		assert_not_null(tex, "sprite loads: %s" % key)
		var want: Vector2 = EXPECTED_SIZES.get(key, Vector2(32, 32))
		assert_eq(tex.get_size(), want, "sprite size for %s" % key)
	assert_eq(load(PLAYER_SPRITE).get_size(), Vector2(16, 16), "player sprite 16x16")
	assert_eq(load(ROBOT_SPRITE).get_size(), Vector2(16, 16), "robot sprite 16x16")
	assert_eq(load(WALL_SHEET).get_size(), Vector2(32, 1184), "wall sheet 32x1184 (37 rows)")
	return true

func test_solid_props_on_floor() -> bool:
	assert_eq(ROOM_SCRIPT.PROPS.size(), PROP_COUNT, "759 PROPS rows")
	assert_eq(_solid_props().size(), SOLID_COUNT, "260 solid props")
	for row in _solid_props():
		var cx := int(row[1] / 32)
		var cy := int(row[2] / 32)
		var ch: String = ROOM_SCRIPT.MAP[cy][cx]
		assert_true(ch != "#" and ch != "X", "solid prop %s on wall/void at (%d,%d)" % [row[0], cx, cy])
	# Exactly the 10 cells where two solid props share one cell.
	var dbl: Array = []
	for cell in DOUBLE_SOLID_CELLS:
		var n := 0
		for row in _solid_props():
			if Vector2i(int(row[1] / 32), int(row[2] / 32)) == cell:
				n += 1
		assert_eq(n, 2, "cell %s must hold exactly two solid props" % cell)
		dbl.append(cell)
	assert_eq(dbl.size(), 10, "10 double-solid cells")
	# Tall sprites hang above their body center by the recorded offset.
	assert_eq(count_sprite_offset(room, "bci_implanter", Vector2(0, -16)), 1, "64px sprite bci_implanter must hang 16 px above its body center")
	assert_eq(count_sprite_offset(room, "nanite_chamber", Vector2(0, -16)), 1, "64px sprite nanite_chamber must hang 16 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_bombcloset", Vector2(0, -8)), 2, "48px sprite closet_bombcloset must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_crate", Vector2(0, -8)), 3, "48px sprite closet_crate must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_crate_mod", Vector2(0, -8)), 1, "48px sprite closet_crate_mod must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_emcloset", Vector2(0, -8)), 1, "48px sprite closet_emcloset must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_firecloset", Vector2(0, -8)), 2, "48px sprite closet_firecloset must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_l3closet_scientist", Vector2(0, -8)), 3, "48px sprite closet_l3closet_scientist must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_secure_closet_cytology", Vector2(0, -8)), 1, "48px sprite closet_secure_closet_cytology must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_secure_closet_personal_cabinet", Vector2(0, -8)), 1, "48px sprite closet_secure_closet_personal_cabinet must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_secure_closet_personal_patient", Vector2(0, -8)), 1, "48px sprite closet_secure_closet_personal_patient must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_secure_closet_research_director", Vector2(0, -8)), 1, "48px sprite closet_secure_closet_research_director must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "closet_secure_closet_security_science", Vector2(0, -8)), 1, "48px sprite closet_secure_closet_security_science must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "railing", Vector2(0, -8)), 12, "48px sprite railing must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "railing_corner_end", Vector2(0, -8)), 2, "48px sprite railing_corner_end must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "railing_corner_end_flip", Vector2(0, -8)), 2, "48px sprite railing_corner_end_flip must hang 8 px above its body center")
	assert_eq(count_sprite_offset(room, "table_wood_fancy_purple", Vector2(0, -1)), 3, "34px sprite table_wood_fancy_purple must hang 1 px above its body center")
	return true

func test_spawn_is_safe() -> bool:
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	var player: CharacterBody2D = play.get_node("Player")
	assert_eq(player.position, SPAWN, "player spawns at the checkpoint")
	assert_eq(room.spawn_point, SPAWN, "room spawn_point")
	assert_eq(play.get_tree().get_nodes_in_group("enemies").size(), 0, "no robots in the room")
	var before: Vector2 = player.position
	for i in 120:
		await physics_frame
	assert_true(player.position.distance_to(before) < 5.0, "player stays put with no input")
	play.queue_free()
	return true

func test_mobs_present() -> bool:
	# The 9 source mobs are the room's characters: 4 slimes (xenobiology),
	# 4 monkeys (genetics), 1 white mouse (cytology) — non-solid decor at
	# their exact SS13 positions.
	var mob_rows: Array = []
	for row in ROOM_SCRIPT.PROPS:
		if row[0] in ["monkey", "slime", "mouse_white"]:
			mob_rows.append(row)
			assert_false(bool(row[3]), "mob %s must be non-solid" % row[0])
	assert_eq(mob_rows.size(), 9, "9 mobs in PROPS")
	for want in MOBS:
		var found := false
		for row in mob_rows:
			if row[0] == want[0] and row[1] == want[1] and row[2] == want[2]:
				found = true
		assert_true(found, "mob %s at (%d,%d) missing" % [want[0], want[1], want[2]])
	# And the built room really draws them: one Decor sprite per mob.
	var layer: Node2D = room.get_node("Props_And_Machines")
	for want in MOBS:
		var tex: Texture2D = load(SPRITES[want[0]])
		var n := 0
		for spr in layer.find_children("*", "Sprite2D", true, false):
			if spr.texture == tex and spr.position == Vector2(want[1], want[2]):
				n += 1
		assert_eq(n, 1, "one drawn sprite for mob %s at (%d,%d)" % [want[0], want[1], want[2]])
	return true

func test_no_robots() -> bool:
	assert_true(room.patrol_routes_local().is_empty(), "patrol_routes_local is empty")
	assert_true(room.patrol_points_local().is_empty(), "patrol_points_local is empty")
	assert_eq(get_nodes_in_group("enemies").size(), 0, "no enemies in the tree")
	return true

func test_standalone_has_hud() -> bool:
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	var hud: CanvasLayer = play.get_node("HUD")
	assert_not_null(hud, "standalone HUD exists")
	assert_true(hud.visible, "HUD is visible")
	play.queue_free()
	return true

func test_standalone_has_no_minimap() -> bool:
	# Minimap removed from this room only (2026-11-30): the HUD stays
	# (objective, hints, battery), but the map, its area label and its
	# legend are hidden on this room's HUD instance — other rooms and
	# the assembled level keep theirs (see the test_runner minimap
	# tests, which still assert the shared map).
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	var hud: CanvasLayer = play.get_node("HUD")
	assert_not_null(hud, "standalone HUD exists")
	for node_name in ["Minimap", "MinimapLabel", "MinimapLegend"]:
		var node: CanvasItem = hud.get_node_or_null(node_name) as CanvasItem
		assert_not_null(node, "HUD still has %s node" % node_name)
		if node != null:
			assert_false(node.visible, "%s is hidden in the lab" % node_name)
	# The radar itself stays: Q still emits the pulse the ring and the
	# enemy-investigation hook use — only the map display is gone.
	var player: CharacterBody2D = play.get_node("Player")
	assert_true(player.has_signal("pulse_emitted"), "player still emits radar pulses")
	assert_eq(play.wiring.has_method("_setup_minimap"), false, "lab wiring no longer feeds a minimap")
	play.queue_free()
	return true

func test_mission_objective() -> bool:
	var mission: Node = load("res://scripts/levels/rooms/lab/mission_lab.gd").new()
	assert_eq(mission.current_text(), "آزمایشگاه را بگرد", "mission objective")
	assert_eq(mission.current_stage(), 0, "single stage")
	return true

func test_bright_lighting() -> bool:
	var mod: CanvasModulate = room.get_node("AmbientBright")
	assert_not_null(mod, "AmbientBright exists")
	assert_eq(mod.color, Color(1, 1, 1), "uniform neutral lighting (1,1,1)")
	assert_eq(room.find_children("*", "PointLight2D", true, false).size(), 0, "no PointLight2D")
	return true

func test_seals_close_borders() -> bool:
	var seal: Array[Rect2] = room.doorway_gap_rects()
	assert_eq(seal.size(), SEAL_COUNT, "107 open border cells get a seal each")
	# The seal body is built by the launcher, not the room itself: the
	# launcher adds it as a child of the ROOM (room._build_wall_rects),
	# so look it up via play.room, not via play (medbay does the same).
	var play: Node2D = PLAY_SCENE.instantiate()
	root.add_child(play)
	await process_frame
	var play_room: Node2D = play.room
	var seal_body: StaticBody2D = play_room.get_node_or_null("WallsSeal_lab")
	assert_not_null(seal_body, "seal body exists in the launcher")
	if seal_body != null:
		var shapes := 0
		for child in seal_body.get_children():
			if child is CollisionShape2D:
				shapes += 1
		assert_eq(shapes, SEAL_COUNT, "one seal shape per open border cell")
	play.queue_free()
	return true
