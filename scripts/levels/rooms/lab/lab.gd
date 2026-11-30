extends Node2D
## Last Signal — lab (self-contained room module, 2026-11-30).
##
## Absolute separation: this file shares NOTHING with the other
## rooms. The helpers it needs are all inlined here; its wiring,
## player, mission and robot scenes live as copies in this room's
## own folders. Only sprite/texture art (assets/) is still shared —
## art, not logic. No puzzles: this room has no
## power/analyzer/vault/keycard logic at all — its only gameplay is
## exploring the research lab. There are NO patrol robots here:
## the real wing has none (0 robots in the DMM); the room's
## characters are the 9 source mobs (4 slimes, 4 monkeys, 1 white
## mouse) placed as non-solid decor at their exact SS13 positions.
##
## Layout: the Research Lab wing from SS13 (BoxStation), cut to a
## 49x52 MAP (one cell = 32 px, room 1568x1664). Row 0 of the MAP is
## north. '#' is a metal wall (solid, real SS13 wall art per cell),
## 'X' is void/space (solid, NO visual — the floor sprite already
## paints it near-black, and a metal polygon over it would read as
## wall), '.' is corridor/maintenance/hallway floor and the letters
## are room floors, all walkable: Z xenobiology, R research,
## B robotics lab, M mechbay, L science lab, G genetics,
## O ordnance, S ordnance storage, T testlab, U burnchamber,
## F freezerchamber, E explab, A firing range, Y cytology,
## K breakroom, V server, D RD office, C science checkpoint.
##
## FAITHFUL REBUILD (2026-11-30): every pixel in this room comes
## from the SS13 repo (S.P.L.U.R.T-tg) — nothing is drawn by hand
## and nothing is a lookalike. The floor is one smooth sprite
## (assets/sprites/lab/floor_lab.png), painted tile by tile with
## the SOUTH frame of each cell's real turf icon (turf_map.json +
## turf_icons.json in lab-splurt/work). Walls are per-cell sprites
## from the real wall/reinforced_wall DMIs, chosen by each cell's
## smoothing junction (wall_sheet.png, 37 rows). Every prop sprite
## is the real icon of its SS13 type path (lab_sprites.json in
## lab-splurt/work). Props come from lab_items.json (749 notable
## objects; the 728 in PROPS below are the in-area set placed at
## their exact SS13 positions, plus 31 no-area extras from the crop
## DMM — cameras, door buttons, a secure closet, a labcage display
## case and tables on the 41 no-area tiles).
## Lighting is the station's own: uniform neutral white (1,1,1),
## no ceiling lights, no pools of light — SS13 has no global
## darkness.
##
## OPEN ITEMS — 14 types (21 instances) have no real sprite
## anywhere in the checked-out repo and are OMITTED from the
## visuals (never drawn as substitutes); see
## lab-splurt/work/resolved_missing.md for the per-type evidence:
## flash/handheld x6, nanite_scanner x2, cable_coil x2,
## paper_bin was RESOLVED (see below); still missing:
## food/grown/grass x1, golem_shell x1, stamp/coderbus/closed x1,
## stamp/coderbus/merged x1, posialert x1, bookcase (manuals R&D)
## x1, bookcase (random reference) x1, drain x1, nanites sign x1,
## killingjoke poster x1, gold RD statue x1.
## RESOLVED MANUALLY (2026-11-30, real DMI states): monkey
## (6-bodypart composite, the way the game assembles the mob),
## prox_sensor ("prox"), brain_processor/organic ("mmi_off" from
## assemblies.dmi), folder/white ("folder_white"), hand_labeler
## ("labeler0"), paper_bin ("paper_bin0").
##
## Layer structure: Floor (the Sprite2D named
## "Floor"), Walls_And_Hazards (the StaticBody2D named
## "Walls_lab"), Props_And_Machines (Node2D, non-solid decor).
## Solid props are DIRECT children of the room (StaticBody2D with a
## 32x32 shape, sprite on top), so prop_solid_rects() can feed the
## nav grid exactly like the walls do. No real TileMapLayer:
## the MAP table below IS the tilemap.
##
## Room edges: the MAP is a cut-out of the station, so its border is
## mostly open corridor (107 walkable border cells). There are no
## exits to other rooms (standalone only; LevelData untouched), so
## doorway_gap_rects() returns one outside seal rect per walkable
## border cell and the launcher seals them — the player can stand on
## the edge cells but cannot walk off the room.
##
## Solid rule (Medbay SOLID_PREFIX method, extended): all
## /obj/machinery/ is solid except wall-mounted/tabletop/small
## types (camera, button, holopad, status_display, newscaster,
## digital_clock, air_sensor, airlock_controller/sensor, meter,
## navbeacon, requests_console, fax, pdapainter, keycard_auth,
## cell_charger, recharger, microwave, coffeemaker, shower,
## wall_healer, ecto_sniffer, igniter); computers are solid except
## telescreens/laptops; vending solid except wallmed; structures
## solid only via the allowlist (tables, beds, bodycontainers,
## closets, racks, reagent dispensers except wall-mounted,
## fulltile windows, grilles, railings, filing cabinets, dressers,
## secure safes, tank dispensers/holders, frames, training
## machines, display cases). Items and mobs are never solid.

const TILE_SIZE := 16
const CELL := 32
const WALL_TEXTURE: Texture2D = preload("res://assets/sprites/environment/wall_metal.png")
const FLOOR_LAB_TEXTURE: Texture2D = preload("res://assets/sprites/lab/floor_lab.png")
const WALL_SHEET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/wall_sheet.png")
const AI_MODULE_LAW_CORE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/ai_module_law_core.png")
const AICARD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/aicard.png")
const AIR_SENSOR_ORDNANCE_BURN_CHAMBER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/air_sensor_ordnance_burn_chamber.png")
const AIR_SENSOR_ORDNANCE_FREEZER_CHAMBER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/air_sensor_ordnance_freezer_chamber.png")
const AIRLOCK_CONTROLLER_INCINERATOR_ORDMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/airlock_controller_incinerator_ordmix.png")
const AIRLOCK_SENSOR_INCINERATOR_ORDMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/airlock_sensor_incinerator_ordmix.png")
const ANALYZER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/analyzer.png")
const ASSEMBLY_IGNITER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/assembly_igniter.png")
const ASSEMBLY_PROX_SENSOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/assembly_prox_sensor.png")
const ASSEMBLY_RELIC_LAVALAND_TEXTURE: Texture2D = preload("res://assets/sprites/lab/assembly_relic_lavaland.png")
const ASSEMBLY_SIGNALER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/assembly_signaler.png")
const ASSEMBLY_TIMER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/assembly_timer.png")
const BCI_IMPLANTER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/bci_implanter.png")
const BEACON_TEXTURE: Texture2D = preload("res://assets/sprites/lab/beacon.png")
const BED_DOUBLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/bed_double.png")
const BEDSHEET_RD_DOUBLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/bedsheet_rd_double.png")
const BEDSHEETBIN_EMPTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/bedsheetbin_empty.png")
const BIOPSY_TOOL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/biopsy_tool.png")
const BODYCONTAINER_MORGUE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/bodycontainer_morgue.png")
const BOOK_MANUAL_WIKI_CYTOLOGY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/book_manual_wiki_cytology.png")
const BOOK_MANUAL_WIKI_ORDNANCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/book_manual_wiki_ordnance.png")
const BOOK_MANUAL_WIKI_ROBOTICS_CYBORGS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/book_manual_wiki_robotics_cyborgs.png")
const BOOK_MANUAL_WIKI_SECURITY_SPACE_LAW_TEXTURE: Texture2D = preload("res://assets/sprites/lab/book_manual_wiki_security_space_law.png")
const BOOK_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/book_random.png")
const BORG_UPGRADE_RENAME_TEXTURE: Texture2D = preload("res://assets/sprites/lab/borg_upgrade_rename.png")
const BRAIN_PROCESSOR_ORGANIC_TEXTURE: Texture2D = preload("res://assets/sprites/lab/brain_processor_organic.png")
const BUTTON_DOOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_door.png")
const BUTTON_DOOR_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_door_directional_east.png")
const BUTTON_DOOR_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_door_directional_north.png")
const BUTTON_DOOR_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_door_directional_south.png")
const BUTTON_DOOR_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_door_directional_west.png")
const BUTTON_DOOR_INCINERATOR_VENT_ORDMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_door_incinerator_vent_ordmix.png")
const BUTTON_IGNITION_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_ignition.png")
const BUTTON_IGNITION_INCINERATOR_ORDMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/button_ignition_incinerator_ordmix.png")
const CAMERA_AUTONAME_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_autoname_directional_east.png")
const CAMERA_AUTONAME_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_autoname_directional_south.png")
const CAMERA_AUTONAME_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_autoname_directional_west.png")
const CAMERA_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_directional_east.png")
const CAMERA_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_directional_north.png")
const CAMERA_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_directional_south.png")
const CAMERA_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/camera_directional_west.png")
const CELL_CHARGER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/cell_charger.png")
const CHAIR_COMFY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_comfy.png")
const CHAIR_COMFY_BLACK_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_comfy_black.png")
const CHAIR_COMFY_BROWN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_comfy_brown.png")
const CHAIR_COMFY_CARP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_comfy_carp.png")
const CHAIR_OFFICE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_office.png")
const CHAIR_OFFICE_LIGHT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_office_light.png")
const CHAIR_SOFA_CORP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_sofa_corp.png")
const CHAIR_SOFA_CORP_CORNER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_sofa_corp_corner.png")
const CHAIR_SOFA_CORP_LEFT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_sofa_corp_left.png")
const CHAIR_SOFA_CORP_RIGHT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_sofa_corp_right.png")
const CHAIR_STOOL_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_stool_directional_south.png")
const CHAIR_STOOL_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chair_stool_directional_west.png")
const CHEM_MASTER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/chem_master.png")
const CIGBUTT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/cigbutt.png")
const CIRCUITBOARD_AICORE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/circuitboard_aicore.png")
const CIRCUITBOARD_MACHINE_AUTOLATHE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/circuitboard_machine_autolathe.png")
const CIRCUITBOARD_MACHINE_EXPERIMENTOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/circuitboard_machine_experimentor.png")
const CIRCUITBOARD_MACHINE_FLATPACKER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/circuitboard_machine_flatpacker.png")
const CIRCUITBOARD_MACHINE_PUBLIC_NANITE_CHAMBER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/circuitboard_machine_public_nanite_chamber.png")
const CLIPBOARD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clipboard.png")
const CLOSET_BOMBCLOSET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_bombcloset.png")
const CLOSET_CRATE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_crate.png")
const CLOSET_CRATE_MOD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_crate_mod.png")
const CLOSET_EMCLOSET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_emcloset.png")
const CLOSET_FIRECLOSET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_firecloset.png")
const CLOSET_L3CLOSET_SCIENTIST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_l3closet_scientist.png")
const CLOSET_SECURE_CLOSET_CYTOLOGY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_secure_closet_cytology.png")
const CLOSET_SECURE_CLOSET_PERSONAL_CABINET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_secure_closet_personal_cabinet.png")
const CLOSET_SECURE_CLOSET_PERSONAL_PATIENT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_secure_closet_personal_patient.png")
const CLOSET_SECURE_CLOSET_RESEARCH_DIRECTOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_secure_closet_research_director.png")
const CLOSET_SECURE_CLOSET_SECURITY_SCIENCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/closet_secure_closet_security_science.png")
const CLOTHING_ACCESSORY_DOGTAG_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_accessory_dogtag.png")
const CLOTHING_GLASSES_SCIENCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_glasses_science.png")
const CLOTHING_GLASSES_WELDING_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_glasses_welding.png")
const CLOTHING_GLOVES_LATEX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_gloves_latex.png")
const CLOTHING_HEAD_UTILITY_WELDING_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_head_utility_welding.png")
const CLOTHING_MASK_GAS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_mask_gas.png")
const CLOTHING_MASK_SURGICAL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_mask_surgical.png")
const CLOTHING_SHOES_WINTERBOOTS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_shoes_winterboots.png")
const CLOTHING_SUIT_CAUTION_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_suit_caution.png")
const CLOTHING_SUIT_HOODED_WINTERCOAT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_suit_hooded_wintercoat.png")
const CLOTHING_SUIT_TOGGLE_LAWYER_PURPLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/clothing_suit_toggle_lawyer_purple.png")
const COFFEE_CARTRIDGE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/coffee_cartridge.png")
const COFFEE_CARTRIDGE_DECAF_TEXTURE: Texture2D = preload("res://assets/sprites/lab/coffee_cartridge_decaf.png")
const COFFEEMAKER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/coffeemaker.png")
const COMPACT_REMOTE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/compact_remote.png")
const COMPONENT_PRINTER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/component_printer.png")
const COMPUTER_ATMOS_CONTROL_ORDNANCEMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_atmos_control_ordnancemix.png")
const COMPUTER_CAMERA_ADVANCED_XENOBIO_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_camera_advanced_xenobio.png")
const COMPUTER_DNA_CONSOLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_dna_console.png")
const COMPUTER_MECH_BAY_POWER_CONSOLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_mech_bay_power_console.png")
const COMPUTER_MECHA_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_mecha.png")
const COMPUTER_MECHPAD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_mechpad.png")
const COMPUTER_NANITE_CHAMBER_CONTROL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_nanite_chamber_control.png")
const COMPUTER_NANITE_CLOUD_CONTROLLER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_nanite_cloud_controller.png")
const COMPUTER_OPERATING_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_operating.png")
const COMPUTER_RDCONSOLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_rdconsole.png")
const COMPUTER_RDSERVERCONTROL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_rdservercontrol.png")
const COMPUTER_RECORDS_MEDICAL_LAPTOP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_records_medical_laptop.png")
const COMPUTER_RECORDS_SECURITY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_records_security.png")
const COMPUTER_ROBOTICS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_robotics.png")
const COMPUTER_SECURITY_TELESCREEN_ENTERTAINMENT_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_security_telescreen_entertainment_directional_south.png")
const COMPUTER_SECURITY_TELESCREEN_ORDNANCE_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_security_telescreen_ordnance_directional_north.png")
const COMPUTER_SECURITY_TELESCREEN_RD_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_security_telescreen_rd_directional_east.png")
const COMPUTER_SECURITY_TELESCREEN_RESEARCH_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_security_telescreen_research_directional_south.png")
const COMPUTER_SECURITY_TELESCREEN_XENO_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/computer_security_telescreen_xeno_directional_north.png")
const CONTROLLER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/controller.png")
const CROWBAR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/crowbar.png")
const CROWBAR_LARGE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/crowbar_large.png")
const DIGITAL_CLOCK_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/digital_clock_directional_south.png")
const DISH_DRIVE_BULLET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/dish_drive_bullet.png")
const DISK_COMPUTER_ORDNANCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/disk_computer_ordnance.png")
const DISK_HOLODISK_TEXTURE: Texture2D = preload("res://assets/sprites/lab/disk_holodisk.png")
const DISPLAYCASE_LABCAGE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/displaycase_labcage.png")
const DISPOSAL_BIN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/disposal_bin.png")
const DISPOSALOUTLET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/disposaloutlet.png")
const DNA_INFUSER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/dna_infuser.png")
const DNA_SCANNERNEW_TEXTURE: Texture2D = preload("res://assets/sprites/lab/dna_scannernew.png")
const DOOR_AIRLOCK_BATHROOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_bathroom.png")
const DOOR_AIRLOCK_COMMAND_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_command.png")
const DOOR_AIRLOCK_COMMAND_GLASS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_command_glass.png")
const DOOR_AIRLOCK_MAINTENANCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_maintenance.png")
const DOOR_AIRLOCK_RESEARCH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_research.png")
const DOOR_AIRLOCK_RESEARCH_GLASS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_research_glass.png")
const DOOR_AIRLOCK_RESEARCH_GLASS_INCINERATOR_ORDMIX_EXTERIOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_research_glass_incinerator_ordmix_exterior.png")
const DOOR_AIRLOCK_RESEARCH_GLASS_INCINERATOR_ORDMIX_INTERIOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_research_glass_incinerator_ordmix_interior.png")
const DOOR_AIRLOCK_SECURITY_GLASS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_airlock_security_glass.png")
const DOOR_FIREDOOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_firedoor.png")
const DOOR_FIREDOOR_HEAVY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_firedoor_heavy.png")
const DOOR_PODDOOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_poddoor.png")
const DOOR_PODDOOR_INCINERATOR_ORDMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_poddoor_incinerator_ordmix.png")
const DOOR_PODDOOR_MASSDRIVER_ORDNANCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_poddoor_massdriver_ordnance.png")
const DOOR_PODDOOR_PREOPEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_poddoor_preopen.png")
const DOOR_PODDOOR_SHUTTERS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_poddoor_shutters.png")
const DOOR_PODDOOR_SHUTTERS_PREOPEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_poddoor_shutters_preopen.png")
const DOOR_WINDOW_BRIGDOOR_LEFT_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_brigdoor_left_directional_north.png")
const DOOR_WINDOW_BRIGDOOR_LEFT_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_brigdoor_left_directional_south.png")
const DOOR_WINDOW_BRIGDOOR_LEFT_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_brigdoor_left_directional_west.png")
const DOOR_WINDOW_LEFT_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_left_directional_east.png")
const DOOR_WINDOW_LEFT_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_left_directional_south.png")
const DOOR_WINDOW_LEFT_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_left_directional_west.png")
const DOOR_WINDOW_RIGHT_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_right_directional_east.png")
const DOOR_WINDOW_RIGHT_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_right_directional_north.png")
const DOOR_WINDOW_RIGHT_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_right_directional_south.png")
const DOOR_WINDOW_RIGHT_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/door_window_right_directional_west.png")
const DOPPLER_ARRAY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/doppler_array.png")
const DRESSER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/dresser.png")
const ECTO_SNIFFER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/ecto_sniffer.png")
const EXPERI_SCANNER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/experi_scanner.png")
const EXTINGUISHER_CABINET_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/extinguisher_cabinet_directional_east.png")
const EXTINGUISHER_CABINET_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/extinguisher_cabinet_directional_north.png")
const EXTINGUISHER_CABINET_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/extinguisher_cabinet_directional_west.png")
const EXTINGUISHER_MINI_TEXTURE: Texture2D = preload("res://assets/sprites/lab/extinguisher_mini.png")
const FANS_TINY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/fans_tiny.png")
const FAX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/fax.png")
const FAX_HEADS_RD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/fax_heads_rd.png")
const FILINGCABINET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/filingcabinet.png")
const FILINGCABINET_CHESTDRAWER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/filingcabinet_chestdrawer.png")
const FILINGCABINET_CHESTDRAWER_WHEELED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/filingcabinet_chestdrawer_wheeled.png")
const FIREAXECABINET_MECHREMOVAL_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/fireaxecabinet_mechremoval_directional_south.png")
const FLESH_SHEARS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flesh_shears.png")
const FLORA_BUSH_FLOWERS_YW_STYLE_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_bush_flowers_yw_style_random.png")
const FLORA_BUSH_GRASSY_STYLE_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_bush_grassy_style_random.png")
const FLORA_BUSH_JUNGLE_B_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_bush_jungle_b.png")
const FLORA_BUSH_SPARSEGRASS_STYLE_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_bush_sparsegrass_style_random.png")
const FLORA_BUSH_SUNNY_STYLE_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_bush_sunny_style_random.png")
const FLORA_GRASS_JUNGLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_grass_jungle.png")
const FLORA_ROCK_PILE_JUNGLE_STYLE_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/flora_rock_pile_jungle_style_random.png")
const FOLDER_WHITE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/folder_white.png")
const FOOD_CANDY_TRASH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/food_candy_trash.png")
const FOOD_CHEESE_WEDGE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/food_cheese_wedge.png")
const FOOD_DEADMOUSE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/food_deadmouse.png")
const FRAME_COMPUTER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/frame_computer.png")
const FRAME_MACHINE_SECURED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/frame_machine_secured.png")
const GPS_SCIENCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/gps_science.png")
const GRILLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/grille.png")
const GUN_ENERGY_LASER_CARBINE_PRACTICE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/gun_energy_laser_carbine_practice.png")
const GUN_ENERGY_LASER_PRACTICE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/gun_energy_laser_practice.png")
const HAND_LABELER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/hand_labeler.png")
const HEALTHANALYZER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/healthanalyzer.png")
const HOLOPAD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/holopad.png")
const HOLOSIGN_CREATOR_ATMOS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/holosign_creator_atmos.png")
const HYDROPONICS_SOIL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/hydroponics_soil.png")
const IGNITER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/igniter.png")
const IGNITER_INCINERATOR_ORDMIX_TEXTURE: Texture2D = preload("res://assets/sprites/lab/igniter_incinerator_ordmix.png")
const INTEGRATED_CIRCUIT_LOADED_HELLO_WORLD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/integrated_circuit_loaded_hello_world.png")
const INTEGRATED_CIRCUIT_LOADED_SPEECH_RELAY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/integrated_circuit_loaded_speech_relay.png")
const KEYCARD_AUTH_WALL_MOUNTED_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/keycard_auth_wall_mounted_directional_east.png")
const KIRBYPLANTS_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/kirbyplants_random.png")
const LIGHT_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_directional_east.png")
const LIGHT_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_directional_north.png")
const LIGHT_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_directional_south.png")
const LIGHT_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_directional_west.png")
const LIGHT_FLOOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_floor.png")
const LIGHT_SMALL_DIM_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_small_dim_directional_south.png")
const LIGHT_SMALL_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_small_directional_east.png")
const LIGHT_SMALL_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_small_directional_north.png")
const LIGHT_SMALL_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_small_directional_south.png")
const LIGHT_SMALL_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_small_directional_west.png")
const LIGHT_SWITCH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_switch.png")
const LIGHT_SWITCH_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_switch_directional_east.png")
const LIGHT_SWITCH_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_switch_directional_south.png")
const LIGHT_SWITCH_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/light_switch_directional_west.png")
const MARKER_BEACON_INDIGO_TEXTURE: Texture2D = preload("res://assets/sprites/lab/marker_beacon_indigo.png")
const MARKER_BEACON_JADE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/marker_beacon_jade.png")
const MARKER_BEACON_PURPLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/marker_beacon_purple.png")
const MARKER_BEACON_VIOLET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/marker_beacon_violet.png")
const MASS_DRIVER_ORDNANCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mass_driver_ordnance.png")
const MECH_BAY_RECHARGE_PORT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mech_bay_recharge_port.png")
const MECHA_PART_FABRICATOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mecha_part_fabricator.png")
const MECHPAD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mechpad.png")
const METER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/meter.png")
const METER_LAYER2_TEXTURE: Texture2D = preload("res://assets/sprites/lab/meter_layer2.png")
const MICROSCOPE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/microscope.png")
const MICROWAVE_ENGINEERING_CELL_INCLUDED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/microwave_engineering_cell_included.png")
const MIRROR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mirror.png")
const MODULAR_COMPUTER_PRESET_CARGOCHAT_SCIENCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/modular_computer_preset_cargochat_science.png")
const MODULAR_COMPUTER_PRESET_CIVILIAN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/modular_computer_preset_civilian.png")
const MODULAR_COMPUTER_PRESET_ID_TEXTURE: Texture2D = preload("res://assets/sprites/lab/modular_computer_preset_id.png")
const MODULAR_COMPUTER_PRESET_RESEARCH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/modular_computer_preset_research.png")
const MODULE_DUPLICATOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/module_duplicator.png")
const MONKEY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/monkey.png")
const MONKEY_RECYCLER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/monkey_recycler.png")
const MOP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mop.png")
const MOUSE_WHITE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/mouse_white.png")
const MULTITOOL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/multitool.png")
const NANITE_CHAMBER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/nanite_chamber.png")
const NANITE_PROGRAM_HUB_TEXTURE: Texture2D = preload("res://assets/sprites/lab/nanite_program_hub.png")
const NANITE_PROGRAMMER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/nanite_programmer.png")
const NAVBEACON_TEXTURE: Texture2D = preload("res://assets/sprites/lab/navbeacon.png")
const NEWSCASTER_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/newscaster_directional_east.png")
const NEWSCASTER_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/newscaster_directional_north.png")
const NEWSCASTER_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/newscaster_directional_south.png")
const NEWSCASTER_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/newscaster_directional_west.png")
const NOTICEBOARD_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/noticeboard_directional_north.png")
const NOTICEBOARD_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/noticeboard_directional_south.png")
const NOTICEBOARD_RD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/noticeboard_rd.png")
const PAI_CARD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/pai_card.png")
const PAPER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/paper.png")
const PAPER_BIN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/paper_bin.png")
const PDAPAINTER_RESEARCH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/pdapainter_research.png")
const PEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/pen.png")
const PETRI_DISH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/petri_dish.png")
const PETRI_DISH_OLDSTATION_TEXTURE: Texture2D = preload("res://assets/sprites/lab/petri_dish_oldstation.png")
const PETRI_DISH_RANDOM_TEXTURE: Texture2D = preload("res://assets/sprites/lab/petri_dish_random.png")
const PHOTOCOPIER_PREBUILT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/photocopier_prebuilt.png")
const PIPE_DISPENSER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/pipe_dispenser.png")
const PLASTICFLAPS_KITCHEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/plasticflaps_kitchen.png")
const PLASTICFLAPS_OPAQUE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/plasticflaps_opaque.png")
const PORTABLE_ATMOSPHERICS_CANISTER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister.png")
const PORTABLE_ATMOSPHERICS_CANISTER_BZ_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister_bz.png")
const PORTABLE_ATMOSPHERICS_CANISTER_CARBON_DIOXIDE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister_carbon_dioxide.png")
const PORTABLE_ATMOSPHERICS_CANISTER_NITROGEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister_nitrogen.png")
const PORTABLE_ATMOSPHERICS_CANISTER_NITROUS_OXIDE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister_nitrous_oxide.png")
const PORTABLE_ATMOSPHERICS_CANISTER_OXYGEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister_oxygen.png")
const PORTABLE_ATMOSPHERICS_CANISTER_PLASMA_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_canister_plasma.png")
const PORTABLE_ATMOSPHERICS_PIPE_SCRUBBER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_pipe_scrubber.png")
const PORTABLE_ATMOSPHERICS_PUMP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_pump.png")
const PORTABLE_ATMOSPHERICS_SCRUBBER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/portable_atmospherics_scrubber.png")
const POWER_SHIELDWALLGEN_XENOBIOLOGYACCESS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/power_shieldwallgen_xenobiologyaccess.png")
const PROCESSOR_SLIME_TEXTURE: Texture2D = preload("res://assets/sprites/lab/processor_slime.png")
const RACK_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rack.png")
const RADIO_HEADSET_HEADSET_MEDSCI_TEXTURE: Texture2D = preload("res://assets/sprites/lab/radio_headset_headset_medsci.png")
const RADIO_INTERCOM_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/radio_intercom_directional_east.png")
const RADIO_INTERCOM_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/radio_intercom_directional_north.png")
const RADIO_INTERCOM_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/radio_intercom_directional_south.png")
const RADIO_INTERCOM_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/radio_intercom_directional_west.png")
const RADIO_OFF_TEXTURE: Texture2D = preload("res://assets/sprites/lab/radio_off.png")
const RAILING_TEXTURE: Texture2D = preload("res://assets/sprites/lab/railing.png")
const RAILING_CORNER_END_TEXTURE: Texture2D = preload("res://assets/sprites/lab/railing_corner_end.png")
const RAILING_CORNER_END_FLIP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/railing_corner_end_flip.png")
const REAGENT_CONTAINERS_CUP_BEAKER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_cup_beaker.png")
const REAGENT_CONTAINERS_CUP_BEAKER_LARGE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_cup_beaker_large.png")
const REAGENT_CONTAINERS_CUP_BOTTLE_NUTRIENT_EMPTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_cup_bottle_nutrient_empty.png")
const REAGENT_CONTAINERS_CUP_GLASS_COFFEE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_cup_glass_coffee.png")
const REAGENT_CONTAINERS_DROPPER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_dropper.png")
const REAGENT_CONTAINERS_HYPOSPRAY_MEDIPEN_DEFOREST_ROBOT_LIQUID_SOLDER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_hypospray_medipen_deforest_robot_liquid_solder.png")
const REAGENT_CONTAINERS_MEDIGEL_STERILIZINE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_medigel_sterilizine.png")
const REAGENT_CONTAINERS_SPRAY_CLEANER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_containers_spray_cleaner.png")
const REAGENT_DISPENSERS_FUELTANK_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_dispensers_fueltank.png")
const REAGENT_DISPENSERS_WALL_PEPPERTANK_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagent_dispensers_wall_peppertank_directional_south.png")
const REAGENTGRINDER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/reagentgrinder.png")
const RECHARGE_STATION_TEXTURE: Texture2D = preload("res://assets/sprites/lab/recharge_station.png")
const RECHARGER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/recharger.png")
const REQUESTS_CONSOLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/requests_console.png")
const REQUESTS_CONSOLE_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/requests_console_directional_east.png")
const REQUESTS_CONSOLE_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/requests_console_directional_north.png")
const REQUESTS_CONSOLE_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/requests_console_directional_south.png")
const REQUESTS_CONSOLE_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/requests_console_directional_west.png")
const RESEARCH_ANOMALY_REFINERY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/research_anomaly_refinery.png")
const RND_DESTRUCTIVE_ANALYZER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rnd_destructive_analyzer.png")
const RND_EXPERIMENTOR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rnd_experimentor.png")
const RND_PRODUCTION_CIRCUIT_IMPRINTER_DEPARTMENT_SCIENCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rnd_production_circuit_imprinter_department_science.png")
const RND_PRODUCTION_PROTOLATHE_DEPARTMENT_SCIENCE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rnd_production_protolathe_department_science.png")
const RND_SERVER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rnd_server.png")
const RND_SERVER_MASTER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/rnd_server_master.png")
const ROBOT_SUIT_TEXTURE: Texture2D = preload("res://assets/sprites/lab/robot_suit.png")
const SCREWDRIVER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/screwdriver.png")
const SECURE_SAFE_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/secure_safe_directional_south.png")
const SHOWER_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/shower_directional_west.png")
const SIGN_CALENDAR_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_calendar_directional_north.png")
const SIGN_DEPARTMENTS_XENOBIO_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_departments_xenobio_directional_south.png")
const SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_official_random_directional_east.png")
const SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_official_random_directional_north.png")
const SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_official_random_directional_south.png")
const SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_official_random_directional_west.png")
const SIGN_POSTER_OFFICIAL_SAFETY_REPORT_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_official_safety_report_directional_south.png")
const SIGN_POSTER_OFFICIAL_SCIENCE_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_official_science_directional_north.png")
const SIGN_POSTER_RANDOM_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_poster_random_directional_east.png")
const SIGN_WARNING_BIOHAZARD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_biohazard.png")
const SIGN_WARNING_DOCKING_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_docking_directional_east.png")
const SIGN_WARNING_ELECTRIC_SHOCK_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_electric_shock_directional_south.png")
const SIGN_WARNING_FIRE_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_fire_directional_east.png")
const SIGN_WARNING_FIRE_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_fire_directional_south.png")
const SIGN_WARNING_NO_SMOKING_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_no_smoking_directional_east.png")
const SIGN_WARNING_NO_SMOKING_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_no_smoking_directional_north.png")
const SIGN_WARNING_NO_SMOKING_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_no_smoking_directional_west.png")
const SIGN_WARNING_SECURE_AREA_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_secure_area_directional_east.png")
const SIGN_WARNING_SECURE_AREA_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_secure_area_directional_north.png")
const SIGN_WARNING_SECURE_AREA_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_secure_area_directional_south.png")
const SIGN_WARNING_SECURE_AREA_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_secure_area_directional_west.png")
const SIGN_WARNING_VACUUM_EXTERNAL_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_vacuum_external_directional_south.png")
const SIGN_WARNING_VACUUM_EXTERNAL_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sign_warning_vacuum_external_directional_west.png")
const SINK_DIRECTIONAL_EAST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sink_directional_east.png")
const SINK_DIRECTIONAL_SOUTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sink_directional_south.png")
const SINK_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/sink_directional_west.png")
const SLIME_TEXTURE: Texture2D = preload("res://assets/sprites/lab/slime.png")
const SLIME_SCANNER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/slime_scanner.png")
const SMARTFRIDGE_EXTRACT_PRELOADED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/smartfridge_extract_preloaded.png")
const SMARTFRIDGE_ORGAN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/smartfridge_organ.png")
const SMARTFRIDGE_PETRI_PRELOADED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/smartfridge_petri_preloaded.png")
const SOAP_TEXTURE: Texture2D = preload("res://assets/sprites/lab/soap.png")
const SPACE_HEATER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/space_heater.png")
const STACK_SHEET_GLASS_FIFTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stack_sheet_glass_fifty.png")
const STACK_SHEET_IRON_FIFTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stack_sheet_iron_fifty.png")
const STACK_SHEET_MINERAL_PLASMA_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stack_sheet_mineral_plasma.png")
const STACK_SHEET_MINERAL_PLASMA_THIRTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stack_sheet_mineral_plasma_thirty.png")
const STACK_SHEET_PLASTEEL_TWENTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stack_sheet_plasteel_twenty.png")
const STAMP_HEAD_RD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stamp_head_rd.png")
const STATUS_DISPLAY_EVAC_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/status_display_evac_directional_north.png")
const STATUS_DISPLAY_EVAC_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/status_display_evac_directional_west.png")
const STOCK_PARTS_MICRO_LASER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stock_parts_micro_laser.png")
const STOCK_PARTS_POWER_STORE_CELL_EMPTY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stock_parts_power_store_cell_empty.png")
const STOCK_PARTS_POWER_STORE_CELL_HIGH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stock_parts_power_store_cell_high.png")
const STOCK_PARTS_SCANNING_MODULE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stock_parts_scanning_module.png")
const STOCK_PARTS_SERVO_TEXTURE: Texture2D = preload("res://assets/sprites/lab/stock_parts_servo.png")
const STORAGE_BAG_XENO_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_bag_xeno.png")
const STORAGE_BELT_UTILITY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_belt_utility.png")
const STORAGE_BOX_BODYBAGS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_bodybags.png")
const STORAGE_BOX_DISKS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_disks.png")
const STORAGE_BOX_DISKS_NANITE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_disks_nanite.png")
const STORAGE_BOX_GLOVES_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_gloves.png")
const STORAGE_BOX_MONKEYCUBES_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_monkeycubes.png")
const STORAGE_BOX_PETRIDISH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_petridish.png")
const STORAGE_BOX_STICKERS_GOOGLY_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_stickers_googly.png")
const STORAGE_BOX_SWAB_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_swab.png")
const STORAGE_BOX_SYRINGES_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_box_syringes.png")
const STORAGE_MEDKIT_REGULAR_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_medkit_regular.png")
const STORAGE_MEDKIT_ROBOTIC_REPAIR_PREEMO_STOCKED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_medkit_robotic_repair_preemo_stocked.png")
const STORAGE_MEDKIT_TOXIN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_medkit_toxin.png")
const STORAGE_PILL_BOTTLE_MUTADONE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_pill_bottle_mutadone.png")
const STORAGE_TOOLBOX_ELECTRICAL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_toolbox_electrical.png")
const STORAGE_TOOLBOX_MECHANICAL_TEXTURE: Texture2D = preload("res://assets/sprites/lab/storage_toolbox_mechanical.png")
const SUIT_STORAGE_UNIT_RD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/suit_storage_unit_rd.png")
const SWAB_TEXTURE: Texture2D = preload("res://assets/sprites/lab/swab.png")
const TABLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table.png")
const TABLE_GLASS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table_glass.png")
const TABLE_OPTABLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table_optable.png")
const TABLE_REINFORCED_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table_reinforced.png")
const TABLE_REINFORCED_RGLASS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table_reinforced_rglass.png")
const TABLE_WOOD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table_wood.png")
const TABLE_WOOD_FANCY_PURPLE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/table_wood_fancy_purple.png")
const TANK_DISPENSER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/tank_dispenser.png")
const TANK_HOLDER_EXTINGUISHER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/tank_holder_extinguisher.png")
const TANK_INTERNALS_ANESTHETIC_TEXTURE: Texture2D = preload("res://assets/sprites/lab/tank_internals_anesthetic.png")
const TARGET_ALIEN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/target_alien.png")
const TARGET_CLOWN_TEXTURE: Texture2D = preload("res://assets/sprites/lab/target_clown.png")
const TARGET_SYNDICATE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/target_syndicate.png")
const TGUI_BOOK_MANUAL_INFUSER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/tgui_book_manual_infuser.png")
const TOILET_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toilet.png")
const TOY_FIGURE_BORG_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_figure_borg.png")
const TOY_FIGURE_RD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_figure_rd.png")
const TOY_FIGURE_ROBOTICIST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_figure_roboticist.png")
const TOY_PLUSH_SKYRAT_FERMIS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_plush_skyrat_fermis.png")
const TOY_PLUSH_SKYRAT_IMMOVABLE_ROD_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_plush_skyrat_immovable_rod.png")
const TOY_PLUSH_SLIMEPLUSHIE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_plush_slimeplushie.png")
const TOY_TOY_DAGGER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/toy_toy_dagger.png")
const TRAINING_MACHINE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/training_machine.png")
const TRANSFER_VALVE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/transfer_valve.png")
const TRASH_RAISINS_TEXTURE: Texture2D = preload("res://assets/sprites/lab/trash_raisins.png")
const VATGROWER_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vatgrower.png")
const VENDING_CIGARETTE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_cigarette.png")
const VENDING_COFFEE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_coffee.png")
const VENDING_WALLMED_DIRECTIONAL_NORTH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_wallmed_directional_north.png")
const VENDING_WARDROBE_GENE_WARDROBE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_wardrobe_gene_wardrobe.png")
const VENDING_WARDROBE_ROBO_WARDROBE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_wardrobe_robo_wardrobe.png")
const VENDING_WARDROBE_SCIENCE_WARDROBE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_wardrobe_science_wardrobe.png")
const VENDING_WARDROBE_SEC_WARDROBE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/vending_wardrobe_sec_wardrobe.png")
const WALL_HEALER_DIRECTIONAL_WEST_TEXTURE: Texture2D = preload("res://assets/sprites/lab/wall_healer_directional_west.png")
const WINDOW_FULLTILE_TEXTURE: Texture2D = preload("res://assets/sprites/lab/window_fulltile.png")
const WRENCH_TEXTURE: Texture2D = preload("res://assets/sprites/lab/wrench.png")

## MAP (lab_map.txt, 49 cols x 52 rows, copied verbatim):
## '#' metal wall | 'X' void/space (solid) | '.' corridor floor |
## 'Z' xenobiology | 'R' research | 'B' robotics lab | 'M' mechbay |
## 'L' science lab | 'G' genetics | 'O' ordnance | 'S' ordnance storage |
## 'T' testlab | 'U' burnchamber | 'F' freezerchamber | 'E' explab |
## 'A' firing range | 'Y' cytology | 'K' breakroom | 'V' server |
## 'D' RD office | 'C' science checkpoint. One cell is 32 px.
const MAP := [
	"............................................XXXXX",
	"......................................#.....XXXXX",
	"##.##MMMM#####.............#####.......XXXXXXXXXX",
	".#.M.MMMMBBBB#B.B##R##.....GGGG#.......XXXXXXXXXX",
	".#.#MMMMMBBBB.BBB#RR.R.....GGGG####.###XXXXXXXXXX",
	"##.#MMMMMBBBBBBBB#RRR#.....#.GG#....#.##XXXXXXXXX",
	"#..#MMMMMBBBBBBBB#RRR#LLLLLGGGG####.....XXXXXXXXX",
	"#..#MMMMM#BBBBBBB##R##LLLLL#GGGGGG#.####XXXXXXXXX",
	"...#######BBBBBBB#RRR#LLLLLGGGGGGGG...#XXXXXXXXXX",
	"##.#BBBBBBBBBBBBBBRRR#LLLLL#GGGGG####.#XXXXXXXXXX",
	".#.#BBBB.BBBBBBB.BRRRLLLLLLGGGGGGGGG#.#XXXXXXXXXX",
	".#.#BBBBBB.BBBBBB#RRRLLLLLL#GGGGGGGG#.#XXXXXXXXXX",
	".#.#########BBB###RRR#LLLLL#GGGGGGGG#.###..#XXXXX",
	"##RR#RRRRRRRRRRRRRRRR##LL#L##########......#XXXXX",
	"..RRRRRRRRRRRRRRRRRRR#DDDDDDDD#DDDDD#..#...#XXXXX",
	".#RR####V#####CCCCRRRRDDDDDDDD#DDDDD#..#...#XXXXX",
	"##.##VVVVVV#..CCCCRRRRDDDDDDDDDDDDDD#..#...#XXXXX",
	"#...#VVVVVVVCCCCCCRRRRDDDDDDDDDDDDDD#..#...#XXXXX",
	"....#V.VVVV#CCCCCCRRR#DDDD.DDDDDD#D##......#XXXXX",
	"#..###############RRR#############DD#.##...#XXXXX",
	"#..#ZZZ.ZZZ#KKKKKKRRRR#OOOO.OOOOO####O#########XX",
	"##.#ZZZZZZZ#KKKKKKRRRROOOOOOOOOOOO#OOO#TTTTT.TTXX",
	".#.#ZZZZZZZ#KKKKKKRRRROOOOOOOOOOOOOOOOTTTTTTTTTXX",
	".#.###ZZZ###KKKKKKRRRROOOOOOOOOOOO#OOO#TTTTTTTTXX",
	".#.#ZZZ.ZZZ#KKKKKKRRRR#F#F#OOO#####OOO#TTT#.TT#XX",
	"...#ZZZZZZZ#######RRRR#FFFFOOOOO.O##.##TTT#TTTTXX",
	".#.#ZZZZZZZZZZZZZZRRR##FFF#OOOOOOO#...#########XX",
	"##.ZZZZZZZZZZZZZZZRRR#######OOOOOO#...#....XXXXXX",
	".#.#ZZZZZZZZZZZZZZRRR#SSSSS#OO##U##........XXXXXX",
	"##.#ZZZZZZZZZZZZ.#RRR#SSSSS#OO#UUU#...#....XXXXXX",
	".#.##ZZZ#ZZZ##Y###RRR#SSSSS#OO##U##...#####XXXXXX",
	".#.#ZZZZZZZZZ#YYY#RRRSSSSSSSOO#UUU#...#XXXXXXXXXX",
	".#.#ZZZZZZZZZ#YYY#RRR#SSSSS#OO#UUU#...#XXXXXXXXXX",
	".#.######ZZZ##YYY#RRR#SSSSS#OO#UUU#...#XXXXXXXXXX",
	".#.#ZZZZZZZZ#YYY.#RRR#SSSSS#O.#XXX#...#XXXXXXXXXX",
	".#.#ZZZ.ZZZZ#YYYY#RRR##############.#.#XXXXXXXXXX",
	".#.#.ZZZZZZZ#YYYY#EEE#EEEEEEEEEEEE#.#.###XXXXXXXX",
	".#.#ZZZZZZZZ######EEEEEEEEEEEEEEEE#.#.#.#XXXXXXXX",
	"##.#ZZZ.ZZZZZZZZ.#EEEEEEEEEE..EEEE#.#....XXXXXXXX",
	"...#ZZZZZZZZ.ZZZZ#EEEEEEEEEEEEEEEE#.#....XXXXXXXX",
	"...#ZZZZZZZZZZZZZ#EEEEEEEEEEEEEEEE#.#....XXXXXXXX",
	"...#ZZZ.ZZZZ#######.####.EEEEEEEEE#.###.#XXXXXXXX",
	"...#.ZZZZZZZZZZZ.#..#..###A########.#...#XXXXXXXX",
	"...#ZZZZZZZZ.ZZZZ#..#..#AAAAAAAAAA#.#...###XXXXXX",
	".#.#ZZZ.ZZZZZZZZZ#.....#AAAAAAAAAA#........XXXXXX",
	".#.#ZZZZZZZZ######..####AAAAAAAAAA#.##.####XXXXXX",
	".#.#ZZZZZZZZZZZZ.#..#..###A########.#...#XXXXXXXX",
	"##.#.ZZ.ZZZZ.ZZZZ#..................#...#XXXXXXXX",
	".#.#ZZZZZZZZZZZZZ#..#..##..##...#...#####XXXXXXXX",
	".#.######ZZZ######..####XXXX#...##.##XXXXXXXXXXXX",
	"##..#XXXXX.XXXXX#......##..##...#...#XXXXXXXXXXXX",
	"....#..##...##..##.....#........#...#XXXXXXXXXXXX",
]

## Wall type per cell, from the SS13 turf data (walltype.json):
## 'w' = /turf/closed/wall, 'r' = /turf/closed/wall/r_wall,
## ' ' = not a wall. Picks the wall_sheet.png row for each cell's
## junction sprite (see WALL_SHEET_ROWS: wall rows 0-16, r_wall 17-36).
const WALLTYPE := [
	"                                                 ",
	"                                      w          ",
	"ww ww    rrrrr             rrrrr                 ",
	" w           r   rw wr         r                 ",
	" w w             r             rwww www          ",
	"ww w             r   r     r   r    w ww         ",
	"w  w             r   r         rrrr              ",
	"w  w     w       rr rr     r      r wwww         ",
	"   rwwwwww       w   w                w          ",
	"ww r                 w     r     rrrr w          ",
	" w r                                r w          ",
	" w r             w         r        r w          ",
	" w rrwwwwwww   www   w     r        r www  w     ",
	"ww  r                rr  r rrrrrrrrrr      w     ",
	"                     r        r     r  w   w     ",
	" w  rrrr rrrww                r     r  w   w     ",
	"ww wr      r                        r  w   w     ",
	"r   r                               r  w   w     ",
	"    r      r         r           r rr      w     ",
	"r  rrrrrrrrrwwwwww   rrrrrrrrrrrrr  r rw   w     ",
	"r  r       r          r          rrrr rrrrrrrrr  ",
	"ww r       r                      r   r          ",
	" w r       r                                     ",
	" w rrr   rrr                      r   r          ",
	" w r       w          r r r   wwwwr   r   w   r  ",
	"   r       wwwwwww    r           rr rr   w      ",
	" w r                 wr   r       r   rrrrrrrrr  ",
	"ww                   rrwwwww      r   w          ",
	" w r                 r     w  rr rr              ",
	"rr r             w   r     w  r   r   w          ",
	" r rr   w   ww www   r     w  rr rr   wwwww      ",
	" r r         w   w            r   r   w          ",
	" r r         w   w   r     w  r   r   w          ",
	" r rwwwww   ww   w   r     w  r   r   w          ",
	" r r        w    w   r     w  r   r   w          ",
	" r r        w    w   rrrrrrrrrrrrrr w w          ",
	" r r        w    w   w            r w www        ",
	" r r        wwwwww                r w w w        ",
	"rr r             w                r w            ",
	"   r             w                r w            ",
	"   r             w                r w            ",
	"   r        wwwwwrr rrrr          r www w        ",
	"   r             r  w  rrr rrrrrrrr w   w        ",
	"   r             r  w  r          r w   www      ",
	" w r             r     r          r              ",
	" w r        wwwwwr  wwwr          r ww wwww      ",
	" w r             r  w  rrr rrrrrrrr w   w        ",
	"ww r             r                  w   w        ",
	" w r             r  w  ww  ww   w   wwwww        ",
	" w rrrrrr   rrrrrr  wwww    w   rr rr            ",
	"ww  w           w      ww  ww   r   r            ",
	"    w  ww   ww  ww     w        r   r            ",
]

## wall_sheet.png row per (wall kind, junction): the sheet has 37 rows
## (wall junctions 0-14, 38, 74 -> rows 0-16; r_wall 0-15, 23, 38, 75,
## 141 -> rows 17-36). Junctions use the corrected diagonal mapping
## (NE=16 SE=32 SW=64 NW=128) — see _wall_junction.
const WALL_SHEET_ROWS := {"r0": 17, "r1": 18, "r2": 19, "r3": 20, "r4": 21, "r5": 22, "r6": 23, "r7": 24, "r8": 25, "r9": 26, "r10": 27, "r11": 28, "r12": 29, "r13": 30, "r14": 31, "r15": 32, "r23": 33, "r38": 34, "r75": 35, "r141": 36, "w0": 0, "w1": 1, "w2": 2, "w3": 3, "w4": 4, "w5": 5, "w6": 6, "w7": 7, "w8": 8, "w9": 9, "w10": 10, "w11": 11, "w12": 12, "w13": 13, "w14": 14, "w38": 15, "w74": 16}

## Sprite y-offsets for tall sprites (bottom edge on the cell's bottom
## edge): 32x64 -> -16, 32x48 -> -8, 32x34 -> -1. All other sprites 32x32.
const SPRITE_Y_OFFSET := {"bci_implanter": -16, "closet_bombcloset": -8, "closet_crate": -8, "closet_crate_mod": -8, "closet_emcloset": -8, "closet_firecloset": -8, "closet_l3closet_scientist": -8, "closet_secure_closet_cytology": -8, "closet_secure_closet_personal_cabinet": -8, "closet_secure_closet_personal_patient": -8, "closet_secure_closet_research_director": -8, "closet_secure_closet_security_science": -8, "nanite_chamber": -16, "railing": -8, "railing_corner_end": -8, "railing_corner_end_flip": -8, "table_wood_fancy_purple": -1}

## Props ([sprite key, px, py, solid], 759 placed at their exact
## SS13 positions from lab_items.json (728 in-area notable + 31 no-area
## extras from the crop DMM). Positions are pixel centers.
## Solid props get a 32x32 collision rect at the cell center.
## Sprite sizes are the real SS13 icon sizes: 32x32, except
## bci_implanter and nanite_chamber 32x64 (sprite offset y -16),
## all fourteen 32x48 sprites (closets, crates, railings; offset y -8)
## and the fancy purple table 32x34 (offset y -1).
## OMITTED (no real sprite anywhere — see header): /obj/item/assembly/flash/handheld x6 at (10,7),(10,7),(10,7),(10,7),(10,7),(10,7); /obj/item/food/grown/grass x1 at (16,35); /obj/item/golem_shell x1 at (23,16); /obj/item/nanite_scanner x2 at (18,39),(18,39); /obj/item/stack/cable_coil x2 at (10,7),(28,40); /obj/item/stamp/coderbus/closed x1 at (29,15); /obj/item/stamp/coderbus/merged x1 at (29,15); /obj/machinery/posialert x1 at (12,3); /obj/structure/bookcase/manuals/research_and_development x1 at (23,18); /obj/structure/bookcase/random/reference x1 at (24,18); /obj/structure/drain x1 at (34,19); /obj/structure/sign/departments/nanites/directional/west x1 at (18,34); /obj/structure/sign/poster/contraband/killingjoke/directional/east x1 at (16,4); /obj/structure/statue/gold/rd x1 at (24,16)
const PROPS := [
	["button_door", 144, 112, false],
	["requests_console", 368, 112, false],
	["book_manual_wiki_robotics_cyborgs", 400, 112, false],
	["ecto_sniffer", 400, 112, false],
	["table_glass", 400, 112, true],
	["flora_grass_jungle", 464, 112, false],
	["window_fulltile", 464, 112, true],
	["table_reinforced", 496, 112, true],
	["flora_grass_jungle", 528, 112, false],
	["window_fulltile", 528, 112, true],
	["extinguisher_cabinet_directional_north", 912, 112, false],
	["sink_directional_south", 944, 112, false],
	["vending_wardrobe_gene_wardrobe", 976, 112, true],
	["mech_bay_recharge_port", 144, 144, true],
	["holopad", 208, 144, false],
	["mech_bay_recharge_port", 272, 144, true],
	["railing", 336, 144, true],
	["closet_crate_mod", 400, 144, true],
	["camera_directional_north", 432, 144, false],
	["modular_computer_preset_civilian", 464, 144, true],
	["chair_office_light", 496, 144, false],
	["filingcabinet_chestdrawer", 528, 144, true],
	["camera_directional_north", 592, 144, false],
	["closet_emcloset", 592, 144, true],
	["navbeacon", 688, 144, false],
	["plasticflaps_opaque", 688, 144, false],
	["paper", 880, 144, false],
	["pen", 880, 144, false],
	["table_reinforced", 880, 144, true],
	["chair_stool_directional_west", 912, 144, false],
	["kirbyplants_random", 976, 144, false],
	["stack_sheet_iron_fifty", 528, 176, false],
	["stack_sheet_iron_fifty", 528, 176, false],
	["stack_sheet_iron_fifty", 528, 176, false],
	["stack_sheet_iron_fifty", 528, 176, false],
	["stack_sheet_iron_fifty", 528, 176, false],
	["stack_sheet_iron_fifty", 528, 176, false],
	["table_glass", 528, 176, true],
	["status_display_evac_directional_west", 592, 176, false],
	["closet_firecloset", 592, 176, true],
	["shower_directional_west", 656, 176, false],
	["sign_warning_secure_area_directional_east", 656, 176, false],
	["table_reinforced", 784, 176, true],
	["button_door_directional_west", 912, 176, false],
	["requests_console_directional_east", 976, 176, false],
	["radio_intercom_directional_west", 144, 208, false],
	["computer_mech_bay_power_console", 144, 208, true],
	["crowbar_large", 208, 208, false],
	["storage_toolbox_mechanical", 208, 208, false],
	["table", 208, 208, true],
	["computer_mech_bay_power_console", 272, 208, true],
	["railing", 336, 208, true],
	["clothing_glasses_welding", 432, 208, false],
	["clothing_head_utility_welding", 432, 208, false],
	["stack_sheet_glass_fifty", 432, 208, false],
	["stack_sheet_glass_fifty", 432, 208, false],
	["stock_parts_power_store_cell_high", 432, 208, false],
	["marker_beacon_purple", 432, 208, false],
	["table", 432, 208, true],
	["healthanalyzer", 528, 208, false],
	["healthanalyzer", 528, 208, false],
	["healthanalyzer", 528, 208, false],
	["storage_medkit_regular", 528, 208, false],
	["storage_medkit_regular", 528, 208, false],
	["storage_medkit_regular", 528, 208, false],
	["extinguisher_cabinet_directional_east", 528, 208, false],
	["table_glass", 528, 208, true],
	["closet_firecloset", 592, 208, true],
	["shower_directional_west", 656, 208, false],
	["radio_intercom_directional_west", 720, 208, false],
	["camera_directional_west", 720, 208, false],
	["rnd_production_protolathe_department_science", 720, 208, true],
	["chair_office_light", 784, 208, false],
	["stock_parts_power_store_cell_high", 848, 208, false],
	["cell_charger", 848, 208, false],
	["table_glass", 848, 208, true],
	["computer_dna_console", 912, 208, true],
	["chair_office_light", 944, 208, false],
	["recharge_station", 144, 240, true],
	["camera_directional_south", 208, 240, false],
	["recharge_station", 272, 240, true],
	["stack_sheet_plasteel_twenty", 336, 240, false],
	["table_glass", 336, 240, true],
	["multitool", 432, 240, false],
	["storage_belt_utility", 432, 240, false],
	["storage_belt_utility", 432, 240, false],
	["storage_toolbox_electrical", 432, 240, false],
	["marker_beacon_purple", 432, 240, false],
	["table", 432, 240, true],
	["computer_mechpad", 528, 240, true],
	["railing", 528, 240, true],
	["button_door_directional_west", 720, 240, false],
	["button_door_directional_west", 720, 240, false],
	["rnd_production_circuit_imprinter_department_science", 720, 240, true],
	["chair_stool_directional_west", 752, 240, false],
	["disposal_bin", 848, 240, true],
	["radio_intercom_directional_west", 912, 240, false],
	["dna_scannernew", 912, 240, true],
	["holopad", 976, 240, false],
	["computer_dna_console", 1008, 240, true],
	["dna_scannernew", 1040, 240, true],
	["status_display_evac_directional_north", 1040, 240, false],
	["disposal_bin", 1072, 240, true],
	["assembly_prox_sensor", 336, 272, false],
	["assembly_prox_sensor", 336, 272, false],
	["assembly_prox_sensor", 336, 272, false],
	["assembly_prox_sensor", 336, 272, false],
	["borg_upgrade_rename", 336, 272, false],
	["crowbar", 336, 272, false],
	["reagent_containers_spray_cleaner", 336, 272, false],
	["table_glass", 336, 272, true],
	["robot_suit", 400, 272, false],
	["railing", 432, 272, true],
	["radio_intercom_directional_east", 528, 272, false],
	["mechpad", 528, 272, true],
	["noticeboard_directional_north", 656, 272, false],
	["computer_rdconsole", 720, 272, true],
	["requests_console_directional_west", 720, 272, false],
	["marker_beacon_jade", 720, 272, false],
	["chair_stool_directional_west", 752, 272, false],
	["circuitboard_machine_autolathe", 784, 272, false],
	["frame_machine_secured", 784, 272, true],
	["chair_office_light", 1008, 272, false],
	["bodycontainer_morgue", 144, 304, true],
	["sink_directional_south", 176, 304, false],
	["clipboard", 208, 304, false],
	["paper", 208, 304, false],
	["pen", 208, 304, false],
	["vending_wallmed_directional_north", 208, 304, false],
	["table_glass", 208, 304, true],
	["smartfridge_organ", 240, 304, true],
	["marker_beacon_purple", 240, 304, false],
	["clothing_gloves_latex", 272, 304, false],
	["storage_medkit_robotic_repair_preemo_stocked", 272, 304, false],
	["table_glass", 272, 304, true],
	["reagent_dispensers_fueltank", 304, 304, true],
	["disposal_bin", 336, 304, true],
	["storage_box_stickers_googly", 400, 304, false],
	["mecha_part_fabricator", 400, 304, true],
	["marker_beacon_indigo", 400, 304, false],
	["stock_parts_power_store_cell_high", 432, 304, false],
	["cell_charger", 432, 304, false],
	["table_glass", 432, 304, true],
	["mecha_part_fabricator", 464, 304, true],
	["marker_beacon_indigo", 464, 304, false],
	["clothing_glasses_welding", 528, 304, false],
	["clothing_head_utility_welding", 528, 304, false],
	["multitool", 528, 304, false],
	["table_glass", 528, 304, true],
	["rnd_destructive_analyzer", 720, 304, true],
	["extinguisher_cabinet_directional_west", 720, 304, false],
	["holopad", 784, 304, false],
	["fax", 848, 304, false],
	["table_glass", 848, 304, true],
	["closet_secure_closet_personal_patient", 912, 304, true],
	["kirbyplants_random", 1040, 304, false],
	["brain_processor_organic", 144, 336, false],
	["brain_processor_organic", 144, 336, false],
	["brain_processor_organic", 144, 336, false],
	["clothing_mask_surgical", 144, 336, false],
	["tank_internals_anesthetic", 144, 336, false],
	["rack", 144, 336, true],
	["storage_box_bodybags", 176, 336, false],
	["holopad", 432, 336, false],
	["button_door", 528, 336, false],
	["paper_bin", 560, 336, false],
	["pen", 560, 336, false],
	["table_reinforced", 560, 336, true],
	["frame_computer", 848, 336, true],
	["marker_beacon_jade", 848, 336, false],
	["dna_scannernew", 912, 336, true],
	["flora_bush_jungle_b", 1072, 336, false],
	["monkey", 1104, 336, false],
	["monkey", 1136, 336, false],
	["disposaloutlet", 144, 368, false],
	["healthanalyzer", 208, 368, false],
	["digital_clock_directional_south", 208, 368, false],
	["table_glass", 208, 368, true],
	["radio_intercom_directional_south", 240, 368, false],
	["marker_beacon_purple", 240, 368, false],
	["table_optable", 240, 368, true],
	["computer_operating", 272, 368, true],
	["toy_toy_dagger", 304, 368, false],
	["toy_toy_dagger", 304, 368, false],
	["toy_toy_dagger", 304, 368, false],
	["bedsheetbin_empty", 304, 368, true],
	["fireaxecabinet_mechremoval_directional_south", 304, 368, false],
	["table_reinforced_rglass", 304, 368, true],
	["camera_directional_south", 336, 368, false],
	["clothing_accessory_dogtag", 368, 368, false],
	["reagent_containers_hypospray_medipen_deforest_robot_liquid_solder", 368, 368, false],
	["reagent_containers_medigel_sterilizine", 368, 368, false],
	["table_reinforced_rglass", 368, 368, true],
	["toy_figure_roboticist", 496, 368, false],
	["vending_wardrobe_robo_wardrobe", 496, 368, true],
	["modular_computer_preset_civilian", 528, 368, true],
	["newscaster_directional_east", 848, 368, false],
	["computer_dna_console", 912, 368, true],
	["chair_office_light", 944, 368, false],
	["flora_bush_sunny_style_random", 1104, 368, false],
	["monkey", 1136, 368, false],
	["flora_bush_flowers_yw_style_random", 1136, 368, false],
	["camera_directional_south", 16, 400, false],
	["status_display_evac_directional_west", 592, 400, false],
	["modular_computer_preset_cargochat_science", 720, 400, true],
	["circuitboard_machine_flatpacker", 752, 400, false],
	["frame_machine_secured", 752, 400, true],
	["experi_scanner", 784, 400, false],
	["experi_scanner", 784, 400, false],
	["experi_scanner", 784, 400, false],
	["table_glass", 784, 400, true],
	["stack_sheet_glass_fifty", 816, 400, false],
	["stack_sheet_iron_fifty", 816, 400, false],
	["storage_toolbox_mechanical", 816, 400, false],
	["table_glass", 816, 400, true],
	["flesh_shears", 912, 400, false],
	["folder_white", 912, 400, false],
	["paper_bin", 912, 400, false],
	["pen", 912, 400, false],
	["table", 912, 400, true],
	["storage_box_bodybags", 944, 400, false],
	["storage_box_disks", 944, 400, false],
	["storage_box_monkeycubes", 944, 400, false],
	["storage_box_monkeycubes", 944, 400, false],
	["newscaster_directional_south", 944, 400, false],
	["table", 944, 400, true],
	["clothing_gloves_latex", 976, 400, false],
	["radio_headset_headset_medsci", 976, 400, false],
	["reagent_containers_spray_cleaner", 976, 400, false],
	["storage_pill_bottle_mutadone", 976, 400, false],
	["camera_directional_south", 976, 400, false],
	["table", 976, 400, true],
	["tgui_book_manual_infuser", 1008, 400, false],
	["computer_records_medical_laptop", 1008, 400, false],
	["table", 1008, 400, true],
	["dna_infuser", 1040, 400, true],
	["monkey", 1072, 400, false],
	["flora_bush_flowers_yw_style_random", 1104, 400, false],
	["flora_rock_pile_jungle_style_random", 1136, 400, false],
	["sign_warning_secure_area_directional_east", 112, 432, false],
	["camera_directional_north", 304, 432, false],
	["holopad", 624, 432, false],
	["camera_directional_east", 656, 464, false],
	["modular_computer_preset_research", 720, 464, true],
	["newscaster_directional_west", 720, 464, false],
	["computer_robotics", 752, 464, true],
	["computer_mecha", 784, 464, true],
	["toy_figure_borg", 816, 464, false],
	["filingcabinet_chestdrawer_wheeled", 816, 464, true],
	["camera_directional_north", 880, 464, false],
	["noticeboard_rd", 880, 464, false],
	["requests_console", 912, 464, false],
	["keycard_auth_wall_mounted_directional_east", 944, 464, false],
	["modular_computer_preset_id", 944, 464, true],
	["bedsheet_rd_double", 1008, 464, false],
	["button_door_directional_north", 1008, 464, false],
	["bed_double", 1008, 464, true],
	["sign_calendar_directional_north", 1040, 464, false],
	["dresser", 1072, 464, true],
	["clothing_suit_toggle_lawyer_purple", 1136, 464, false],
	["closet_secure_closet_research_director", 1136, 464, true],
	["camera_directional_east", 112, 496, false],
	["fax_heads_rd", 880, 496, false],
	["table_reinforced_rglass", 880, 496, true],
	["chair_office", 912, 496, false],
	["stamp_head_rd", 944, 496, false],
	["computer_security_telescreen_rd_directional_east", 944, 496, false],
	["pdapainter_research", 944, 496, false],
	["pai_card", 1008, 496, false],
	["toy_plush_skyrat_immovable_rod", 1008, 496, false],
	["table_wood_fancy_purple", 1008, 496, true],
	["chair_comfy_carp", 1072, 496, false],
	["suit_storage_unit_rd", 1136, 496, true],
	["sign_poster_official_random_directional_east", 1136, 496, false],
	["rnd_server_master", 176, 528, true],
	["sign_warning_secure_area_directional_north", 240, 528, false],
	["camera_directional_north", 304, 528, false],
	["holopad", 304, 528, false],
	["button_door_directional_east", 336, 528, false],
	["closet_secure_closet_security_science", 400, 528, true],
	["newscaster_directional_west", 400, 528, false],
	["camera_directional_west", 400, 528, false],
	["button_door", 432, 528, false],
	["radio_off", 496, 528, false],
	["screwdriver", 496, 528, false],
	["table", 496, 528, true],
	["recharger", 528, 528, false],
	["table", 528, 528, true],
	["toy_plush_skyrat_fermis", 784, 528, false],
	["aicard", 880, 528, false],
	["pai_card", 880, 528, false],
	["table_reinforced_rglass", 880, 528, true],
	["paper_bin", 912, 528, false],
	["pen", 912, 528, false],
	["table_reinforced_rglass", 912, 528, true],
	["ai_module_law_core", 944, 528, false],
	["circuitboard_aicore", 944, 528, false],
	["disk_computer_ordnance", 944, 528, false],
	["disk_computer_ordnance", 944, 528, false],
	["table_reinforced_rglass", 944, 528, true],
	["kirbyplants_random", 1008, 528, false],
	["holopad", 1072, 528, false],
	["closet_secure_closet_personal_cabinet", 1136, 528, true],
	["plasticflaps_kitchen", 240, 560, false],
	["chair_office_light", 304, 560, false],
	["paper_bin", 336, 560, false],
	["pen", 336, 560, false],
	["table", 336, 560, true],
	["vending_wardrobe_sec_wardrobe", 400, 560, true],
	["chair_office", 496, 560, false],
	["book_manual_wiki_security_space_law", 528, 560, false],
	["table", 528, 560, true],
	["secure_safe_directional_south", 1072, 560, true],
	["rnd_server", 176, 592, true],
	["camera_directional_east", 208, 592, false],
	["sign_warning_secure_area_directional_south", 240, 592, false],
	["computer_rdservercontrol", 272, 592, true],
	["folder_white", 304, 592, false],
	["table", 304, 592, true],
	["disk_holodisk", 336, 592, false],
	["disk_holodisk", 336, 592, false],
	["disk_holodisk", 336, 592, false],
	["table", 336, 592, true],
	["radio_intercom_directional_west", 400, 592, false],
	["filingcabinet", 400, 592, true],
	["computer_security_telescreen_research_directional_south", 464, 592, false],
	["computer_records_security", 496, 592, true],
	["requests_console", 496, 592, false],
	["paper_bin", 528, 592, false],
	["pen", 528, 592, false],
	["reagent_dispensers_wall_peppertank_directional_south", 528, 592, false],
	["table", 528, 592, true],
	["photocopier_prebuilt", 720, 592, true],
	["kirbyplants_random", 816, 592, false],
	["displaycase_labcage", 848, 592, true],
	["button_door", 848, 592, false],
	["coffee_cartridge", 880, 592, false],
	["coffee_cartridge_decaf", 880, 592, false],
	["toy_figure_rd", 880, 592, false],
	["coffeemaker", 880, 592, false],
	["table_reinforced_rglass", 880, 592, true],
	["chair_office", 912, 592, false],
	["computer_rdconsole", 944, 592, true],
	["disposal_bin", 1008, 592, true],
	["radio_intercom_directional_south", 1040, 592, false],
	["shower_directional_west", 1104, 624, false],
	["mirror", 1136, 624, false],
	["sink_directional_east", 1136, 624, false],
	["toilet", 1136, 624, false],
	["camera_directional_north", 240, 656, false],
	["microwave_engineering_cell_included", 400, 656, false],
	["status_display_evac_directional_north", 400, 656, false],
	["extinguisher_cabinet_directional_west", 400, 656, false],
	["table", 400, 656, true],
	["coffee_cartridge", 432, 656, false],
	["coffee_cartridge", 432, 656, false],
	["coffeemaker", 432, 656, false],
	["newscaster_directional_north", 432, 656, false],
	["table", 432, 656, true],
	["vending_wardrobe_science_wardrobe", 496, 656, true],
	["disposal_bin", 528, 656, true],
	["kirbyplants_random", 688, 656, false],
	["portable_atmospherics_canister", 752, 656, true],
	["extinguisher_cabinet_directional_west", 752, 656, false],
	["disposal_bin", 784, 656, true],
	["sign_poster_official_random_directional_north", 784, 656, false],
	["camera_directional_north", 880, 656, false],
	["sign_poster_official_science_directional_north", 944, 656, false],
	["sign_warning_no_smoking_directional_north", 976, 656, false],
	["requests_console_directional_north", 1008, 656, false],
	["analyzer", 1040, 656, false],
	["holosign_creator_atmos", 1040, 656, false],
	["pipe_dispenser", 1040, 656, false],
	["screwdriver", 1040, 656, false],
	["wrench", 1040, 656, false],
	["table_reinforced", 1040, 656, true],
	["sign_poster_random_directional_east", 1200, 656, false],
	["beacon", 240, 688, false],
	["igniter", 240, 688, false],
	["holopad", 464, 688, false],
	["meter_layer2", 816, 688, false],
	["portable_atmospherics_canister_oxygen", 976, 688, true],
	["portable_atmospherics_canister", 1008, 688, true],
	["book_random", 1136, 688, false],
	["stock_parts_power_store_cell_empty", 1136, 688, false],
	["sign_warning_secure_area_directional_west", 1136, 688, false],
	["table_wood", 1136, 688, true],
	["portable_atmospherics_canister_nitrogen", 1264, 688, true],
	["sign_warning_no_smoking_directional_west", 1264, 688, false],
	["radio_intercom_directional_north", 1392, 688, false],
	["research_anomaly_refinery", 1392, 688, true],
	["camera_directional_north", 1424, 688, false],
	["computer_security_telescreen_ordnance_directional_north", 1456, 688, false],
	["doppler_array", 1456, 688, true],
	["chair_sofa_corp_left", 400, 720, false],
	["table_wood_fancy_purple", 432, 720, true],
	["chair_sofa_corp_right", 464, 720, false],
	["chair_comfy", 528, 720, false],
	["flora_grass_jungle", 560, 720, false],
	["flora_grass_jungle", 560, 720, false],
	["window_fulltile", 560, 720, true],
	["disposaloutlet", 272, 752, false],
	["chair_sofa_corp", 400, 752, false],
	["marker_beacon_purple", 432, 752, false],
	["table_wood_fancy_purple", 432, 752, true],
	["chair_sofa_corp", 464, 752, false],
	["pen", 528, 752, false],
	["reagent_containers_cup_glass_coffee", 528, 752, false],
	["table", 528, 752, true],
	["flora_grass_jungle", 560, 752, false],
	["window_fulltile", 560, 752, true],
	["holopad", 880, 752, false],
	["book_manual_wiki_ordnance", 1040, 752, false],
	["storage_medkit_toxin", 1040, 752, false],
	["table_reinforced", 1040, 752, true],
	["closet_bombcloset", 1072, 752, true],
	["sign_poster_official_random_directional_south", 1072, 752, false],
	["cigbutt", 1136, 752, false],
	["food_candy_trash", 1136, 752, false],
	["assembly_igniter", 1264, 752, false],
	["assembly_igniter", 1264, 752, false],
	["assembly_igniter", 1264, 752, false],
	["assembly_igniter", 1264, 752, false],
	["table_reinforced", 1264, 752, true],
	["power_shieldwallgen_xenobiologyaccess", 144, 784, true],
	["power_shieldwallgen_xenobiologyaccess", 336, 784, true],
	["chair_sofa_corp_corner", 400, 784, false],
	["radio_intercom_directional_south", 432, 784, false],
	["chair_sofa_corp", 432, 784, false],
	["chair_sofa_corp_corner", 464, 784, false],
	["camera_autoname_directional_south", 496, 784, false],
	["computer_security_telescreen_entertainment_directional_south", 496, 784, false],
	["requests_console_directional_south", 528, 784, false],
	["chair_comfy", 528, 784, false],
	["flora_grass_jungle", 560, 784, false],
	["window_fulltile", 560, 784, true],
	["vending_coffee", 688, 784, true],
	["modular_computer_preset_civilian", 880, 784, true],
	["extinguisher_cabinet_directional_east", 944, 784, false],
	["camera_directional_south", 1136, 784, false],
	["chair_comfy_brown", 1136, 784, false],
	["sign_poster_official_random_directional_west", 1136, 784, false],
	["reagent_containers_cup_bottle_nutrient_empty", 1200, 784, false],
	["trash_raisins", 1200, 784, false],
	["transfer_valve", 1264, 784, false],
	["transfer_valve", 1264, 784, false],
	["transfer_valve", 1264, 784, false],
	["transfer_valve", 1264, 784, false],
	["transfer_valve", 1264, 784, false],
	["transfer_valve", 1264, 784, false],
	["table_reinforced", 1264, 784, true],
	["chair_stool_directional_south", 1296, 784, false],
	["tank_dispenser", 1328, 784, true],
	["button_ignition", 176, 816, false],
	["table_reinforced", 176, 816, true],
	["table_reinforced", 208, 816, true],
	["disposal_bin", 272, 816, true],
	["portable_atmospherics_canister_bz", 304, 816, true],
	["wrench", 336, 816, false],
	["wall_healer_directional_west", 592, 816, false],
	["vending_cigarette", 688, 816, true],
	["air_sensor_ordnance_freezer_chamber", 784, 816, false],
	["portable_atmospherics_canister_oxygen", 1008, 816, true],
	["camera_directional_north", 1040, 816, false],
	["portable_atmospherics_canister", 1072, 816, true],
	["assembly_prox_sensor", 1264, 816, false],
	["assembly_prox_sensor", 1264, 816, false],
	["assembly_prox_sensor", 1264, 816, false],
	["assembly_prox_sensor", 1264, 816, false],
	["table_reinforced", 1264, 816, true],
	["assembly_signaler", 1296, 816, false],
	["assembly_signaler", 1296, 816, false],
	["assembly_signaler", 1296, 816, false],
	["assembly_signaler", 1296, 816, false],
	["table_reinforced", 1296, 816, true],
	["assembly_timer", 1328, 816, false],
	["assembly_timer", 1328, 816, false],
	["assembly_timer", 1328, 816, false],
	["assembly_timer", 1328, 816, false],
	["table_reinforced", 1328, 816, true],
	["mass_driver_ordnance", 1392, 816, true],
	["sign_warning_vacuum_external_directional_south", 1424, 816, false],
	["fans_tiny", 1488, 816, false],
	["computer_security_telescreen_xeno_directional_north", 208, 848, false],
	["monkey_recycler", 368, 848, true],
	["chem_master", 400, 848, true],
	["reagent_containers_cup_beaker", 432, 848, false],
	["reagent_containers_cup_beaker_large", 432, 848, false],
	["reagent_containers_dropper", 432, 848, false],
	["stack_sheet_mineral_plasma_thirty", 432, 848, false],
	["table_glass", 432, 848, true],
	["reagentgrinder", 464, 848, true],
	["table_glass", 464, 848, true],
	["toy_plush_slimeplushie", 496, 848, false],
	["closet_l3closet_scientist", 496, 848, true],
	["closet_l3closet_scientist", 528, 848, true],
	["noticeboard_directional_south", 752, 848, false],
	["sign_warning_no_smoking_directional_west", 752, 848, false],
	["sign_poster_official_safety_report_directional_south", 784, 848, false],
	["radio_intercom_directional_south", 816, 848, false],
	["sign_poster_official_random_directional_south", 848, 848, false],
	["computer_atmos_control_ordnancemix", 880, 848, true],
	["meter", 1008, 880, false],
	["meter", 1072, 880, false],
	["sign_warning_fire_directional_east", 1072, 880, false],
	["sign_warning_biohazard", 112, 912, false],
	["chair_comfy_black", 176, 912, false],
	["reagent_containers_cup_beaker", 208, 912, false],
	["storage_box_monkeycubes", 208, 912, false],
	["storage_box_monkeycubes", 208, 912, false],
	["table_glass", 208, 912, true],
	["chair_comfy_black", 240, 912, false],
	["holopad", 336, 912, false],
	["space_heater", 528, 912, true],
	["sign_departments_xenobio_directional_south", 560, 912, false],
	["extinguisher_cabinet_directional_east", 656, 912, false],
	["portable_atmospherics_canister_plasma", 720, 912, true],
	["portable_atmospherics_canister_plasma", 752, 912, true],
	["portable_atmospherics_canister_carbon_dioxide", 784, 912, true],
	["sign_warning_no_smoking_directional_north", 784, 912, false],
	["portable_atmospherics_canister_nitrous_oxide", 816, 912, true],
	["portable_atmospherics_canister_nitrogen", 848, 912, true],
	["airlock_controller_incinerator_ordmix", 1040, 912, false],
	["button_door_incinerator_vent_ordmix", 1040, 912, false],
	["button_ignition_incinerator_ordmix", 1040, 912, false],
	["disposal_bin", 144, 944, true],
	["computer_camera_advanced_xenobio", 176, 944, true],
	["processor_slime", 208, 944, true],
	["computer_camera_advanced_xenobio", 240, 944, true],
	["radio_intercom_directional_south", 272, 944, false],
	["smartfridge_extract_preloaded", 272, 944, true],
	["assembly_igniter", 400, 944, false],
	["assembly_igniter", 400, 944, false],
	["slime_scanner", 400, 944, false],
	["table_reinforced", 400, 944, true],
	["extinguisher_mini", 432, 944, false],
	["storage_box_monkeycubes", 432, 944, false],
	["table_reinforced", 432, 944, true],
	["clothing_glasses_science", 496, 944, false],
	["clothing_gloves_latex", 496, 944, false],
	["table_reinforced", 496, 944, true],
	["camera_directional_east", 528, 944, false],
	["camera_directional_east", 656, 944, false],
	["portable_atmospherics_canister_plasma", 720, 944, true],
	["portable_atmospherics_canister_plasma", 752, 944, true],
	["portable_atmospherics_canister_carbon_dioxide", 784, 944, true],
	["portable_atmospherics_canister_nitrous_oxide", 816, 944, true],
	["portable_atmospherics_canister_nitrogen", 848, 944, true],
	["extinguisher_cabinet_directional_east", 848, 944, false],
	["extinguisher_cabinet_directional_east", 944, 944, false],
	["airlock_sensor_incinerator_ordmix", 1008, 944, false],
	["sign_warning_fire_directional_south", 1008, 944, false],
	["sign_warning_fire_directional_south", 1072, 944, false],
	["camera_autoname_directional_east", 368, 976, false],
	["sign_warning_secure_area_directional_east", 656, 976, false],
	["camera_autoname_directional_west", 144, 1008, false],
	["grille", 144, 1008, true],
	["food_cheese_wedge", 496, 1008, false],
	["soap", 496, 1008, false],
	["storage_box_gloves", 496, 1008, false],
	["storage_box_petridish", 496, 1008, false],
	["storage_box_swab", 496, 1008, false],
	["closet_secure_closet_cytology", 496, 1008, true],
	["radio_intercom_directional_north", 528, 1008, false],
	["smartfridge_petri_preloaded", 528, 1008, true],
	["air_sensor_ordnance_burn_chamber", 1040, 1008, false],
	["grille", 144, 1040, true],
	["plasticflaps_kitchen", 272, 1040, false],
	["clothing_shoes_winterboots", 400, 1040, false],
	["clothing_shoes_winterboots", 400, 1040, false],
	["clothing_suit_hooded_wintercoat", 400, 1040, false],
	["clothing_suit_hooded_wintercoat", 400, 1040, false],
	["table", 400, 1040, true],
	["chair_office", 496, 1040, false],
	["petri_dish_oldstation", 528, 1040, false],
	["petri_dish_random", 528, 1040, false],
	["newscaster_directional_east", 528, 1040, false],
	["microscope", 528, 1040, false],
	["table", 528, 1040, true],
	["portable_atmospherics_pump", 912, 1040, true],
	["sign_warning_secure_area_directional_west", 912, 1040, false],
	["portable_atmospherics_scrubber", 944, 1040, true],
	["sign_warning_vacuum_external_directional_west", 1008, 1040, false],
	["igniter_incinerator_ordmix", 1040, 1040, false],
	["sink_directional_east", 304, 1072, false],
	["radio_intercom_directional_east", 368, 1072, false],
	["biopsy_tool", 496, 1072, false],
	["book_manual_wiki_cytology", 496, 1072, false],
	["folder_white", 496, 1072, false],
	["hand_labeler", 496, 1072, false],
	["petri_dish", 496, 1072, false],
	["swab", 496, 1072, false],
	["table", 496, 1072, true],
	["food_deadmouse", 528, 1072, false],
	["storage_box_syringes", 528, 1072, false],
	["reagentgrinder", 528, 1072, true],
	["table", 528, 1072, true],
	["extinguisher_cabinet_directional_west", 720, 1072, false],
	["portable_atmospherics_pump", 912, 1072, true],
	["portable_atmospherics_scrubber", 944, 1072, true],
	["disposaloutlet", 144, 1104, false],
	["disposal_bin", 272, 1104, true],
	["holopad", 496, 1104, false],
	["camera_directional_east", 528, 1104, false],
	["sign_warning_no_smoking_directional_east", 656, 1104, false],
	["camera_autoname_directional_south", 752, 1104, false],
	["radio_intercom_directional_east", 848, 1104, false],
	["portable_atmospherics_pipe_scrubber", 848, 1104, true],
	["portable_atmospherics_pump", 912, 1104, true],
	["portable_atmospherics_scrubber", 944, 1104, true],
	["camera_directional_south", 944, 1104, false],
	["marker_beacon_violet", 176, 1136, false],
	["slime", 208, 1136, false],
	["flora_bush_grassy_style_random", 432, 1136, false],
	["mouse_white", 464, 1136, false],
	["swab", 528, 1136, false],
	["rack", 528, 1136, true],
	["camera_directional_west", 144, 1168, false],
	["table_reinforced", 272, 1168, true],
	["vatgrower", 432, 1168, true],
	["flora_bush_sparsegrass_style_random", 496, 1168, false],
	["hydroponics_soil", 528, 1168, true],
	["filingcabinet_chestdrawer", 720, 1168, true],
	["hand_labeler", 752, 1168, false],
	["storage_toolbox_mechanical", 752, 1168, false],
	["requests_console", 752, 1168, false],
	["table", 752, 1168, true],
	["stock_parts_power_store_cell_high", 784, 1168, false],
	["stock_parts_power_store_cell_high", 784, 1168, false],
	["cell_charger", 784, 1168, false],
	["table", 784, 1168, true],
	["gps_science", 816, 1168, false],
	["gps_science", 816, 1168, false],
	["table", 816, 1168, true],
	["button_door", 848, 1168, false],
	["table", 848, 1168, true],
	["training_machine", 912, 1168, true],
	["disposaloutlet", 144, 1200, false],
	["disposal_bin", 272, 1200, true],
	["closet_l3closet_scientist", 592, 1200, true],
	["extinguisher_cabinet_directional_west", 592, 1200, false],
	["closet_bombcloset", 912, 1200, true],
	["marker_beacon_violet", 176, 1232, false],
	["table_reinforced", 400, 1232, true],
	["camera_directional_east", 528, 1232, false],
	["circuitboard_machine_public_nanite_chamber", 592, 1232, false],
	["circuitboard_machine_public_nanite_chamber", 592, 1232, false],
	["table", 592, 1232, true],
	["beacon", 656, 1232, false],
	["computer_nanite_chamber_control", 688, 1232, true],
	["railing", 688, 1232, true],
	["railing", 688, 1232, true],
	["nanite_chamber", 720, 1232, true],
	["railing_corner_end", 720, 1232, true],
	["railing_corner_end_flip", 720, 1232, true],
	["storage_box_disks_nanite", 752, 1232, false],
	["railing", 752, 1232, true],
	["table", 752, 1232, true],
	["component_printer", 784, 1232, true],
	["railing", 784, 1232, true],
	["bci_implanter", 816, 1232, true],
	["railing", 816, 1232, true],
	["module_duplicator", 848, 1232, true],
	["railing", 848, 1232, true],
	["rnd_experimentor", 1008, 1232, true],
	["camera_directional_east", 1072, 1232, false],
	["table_reinforced", 272, 1264, true],
	["slime", 464, 1264, false],
	["marker_beacon_violet", 496, 1264, false],
	["disk_holodisk", 592, 1264, false],
	["table", 592, 1264, true],
	["railing_corner_end", 688, 1264, true],
	["holopad", 752, 1264, false],
	["railing_corner_end_flip", 752, 1264, true],
	["chair_office", 816, 1264, false],
	["integrated_circuit_loaded_hello_world", 912, 1264, false],
	["integrated_circuit_loaded_speech_relay", 912, 1264, false],
	["rack", 912, 1264, true],
	["disposaloutlet", 144, 1296, false],
	["disposal_bin", 272, 1296, true],
	["sink_directional_west", 368, 1296, false],
	["disposal_bin", 400, 1296, true],
	["disposaloutlet", 528, 1296, false],
	["clothing_mask_gas", 592, 1296, false],
	["clothing_mask_gas", 592, 1296, false],
	["clothing_mask_gas", 592, 1296, false],
	["rack", 592, 1296, true],
	["disposal_bin", 656, 1296, true],
	["computer_nanite_cloud_controller", 688, 1296, true],
	["railing", 688, 1296, true],
	["nanite_programmer", 720, 1296, true],
	["nanite_program_hub", 752, 1296, true],
	["railing", 752, 1296, true],
	["circuitboard_machine_experimentor", 912, 1296, false],
	["stack_sheet_glass_fifty", 912, 1296, false],
	["stack_sheet_iron_fifty", 912, 1296, false],
	["stack_sheet_mineral_plasma", 912, 1296, false],
	["stock_parts_micro_laser", 912, 1296, false],
	["stock_parts_micro_laser", 912, 1296, false],
	["stock_parts_scanning_module", 912, 1296, false],
	["stock_parts_servo", 912, 1296, false],
	["stock_parts_servo", 912, 1296, false],
	["closet_crate", 912, 1296, true],
	["marker_beacon_violet", 176, 1328, false],
	["slime", 208, 1328, false],
	["sign_warning_docking_directional_east", 368, 1328, false],
	["table", 784, 1328, true],
	["camera_directional_south", 784, 1328, false],
	["compact_remote", 816, 1328, false],
	["compact_remote", 816, 1328, false],
	["controller", 816, 1328, false],
	["rack", 816, 1328, true],
	["assembly_relic_lavaland", 912, 1328, false],
	["closet_crate", 912, 1328, true],
	["camera_directional_west", 144, 1360, false],
	["table_reinforced", 272, 1360, true],
	["slime_scanner", 400, 1360, false],
	["table_reinforced", 400, 1360, true],
	["camera_directional_east", 528, 1360, false],
	["disposaloutlet", 144, 1392, false],
	["disposal_bin", 272, 1392, true],
	["marker_beacon_violet", 496, 1392, false],
	["tank_holder_extinguisher", 784, 1392, true],
	["gun_energy_laser_practice", 880, 1392, false],
	["gun_energy_laser_practice", 880, 1392, false],
	["table", 880, 1392, true],
	["camera_directional_east", 1072, 1392, false],
	["marker_beacon_violet", 176, 1424, false],
	["disposal_bin", 400, 1424, true],
	["disposaloutlet", 528, 1424, false],
	["camera_directional_west", 784, 1424, false],
	["target_alien", 1040, 1424, false],
	["training_machine", 1040, 1424, true],
	["table_reinforced", 272, 1456, true],
	["extinguisher_mini", 304, 1456, false],
	["sink_directional_east", 304, 1456, false],
	["clothing_suit_caution", 336, 1456, false],
	["mop", 336, 1456, false],
	["dish_drive_bullet", 784, 1456, true],
	["target_clown", 816, 1456, false],
	["target_syndicate", 816, 1456, false],
	["closet_crate", 816, 1456, true],
	["gun_energy_laser_carbine_practice", 880, 1456, false],
	["button_door_directional_south", 880, 1456, false],
	["recharger", 880, 1456, false],
	["table", 880, 1456, true],
	["disposaloutlet", 144, 1488, false],
	["disposal_bin", 272, 1488, true],
	["table_reinforced", 400, 1488, true],
	["camera_directional_east", 528, 1488, false],
	["camera_directional_west", 144, 1520, false],
	["marker_beacon_violet", 176, 1520, false],
	["slime", 208, 1520, false],
	["marker_beacon_violet", 496, 1520, false],
	["storage_bag_xeno", 272, 1552, false],
	["table_reinforced", 272, 1552, true],
	["sign_warning_electric_shock_directional_south", 336, 1552, false],
	["disposal_bin", 400, 1552, true],
	["disposaloutlet", 528, 1552, false],
]

## Solid prop rects, filled in by _build_props() during _ready
## (the launcher reads them after add_child, so they are ready).
var _prop_solid_rects: Array[Rect2] = []


## Last Signal — Lab room (lab), split out 2026-11-30.
## Layout from lab_map.txt; room is 1568x1664, spawn Vector2(464, 496)
## at the science checkpoint door (MAP cell (14, 15), 'C' floor).

func _ready() -> void:
	room_key = "lab"
	area_name = "آزمایشگاه تحقیقاتی"
	room_rect = Rect2(0, 0, 1568, 1664)
	room_tile_rect = Rect2i(0, 0, 98, 104)
	area_hint = "آزمایشگاه تحقیقاتی — Research Lab؛ اینجا را بگرد"
	spawn_point = Vector2(464, 496)
	tint_color = Color(0.6, 0.85, 1.0, 0.05)
	_build_floor_if_standalone()
	_build_wall_rects(wall_rects())
	_build_tint()
	_build_zone()
	_build_lighting_if_standalone()
	_build_props()


## The MAP's wall cells ('#' and 'X') merged into rects (32 px
## cells; same-char runs merge horizontally, then vertically).
func wall_rects() -> Array[Rect2]:
	var runs: Array = []
	for y in range(52):
		var row: String = MAP[y]
		var x := 0
		while x < 49:
			var ch: String = row[x]
			if ch == "#" or ch == "X":
				var x0 := x
				while x < 49 and row[x] == ch:
					x += 1
				runs.append([x0, y, x - x0, 1, ch])
			else:
				x += 1
	var merged := true
	while merged:
		merged = false
		for i in range(runs.size()):
			var done := false
			for j in range(i + 1, runs.size()):
				var a: Array = runs[i]
				var b: Array = runs[j]
				if a[0] == b[0] and a[2] == b[2] and a[4] == b[4] and a[1] + a[3] == b[1]:
					a[3] += b[3]
					runs.remove_at(j)
					merged = true
					done = true
					break
			if done:
				break
	var out: Array[Rect2] = []
	for r in runs:
		out.append(Rect2(r[0] * CELL, r[1] * CELL, r[2] * CELL, r[3] * CELL))
	return out


func blocked_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = wall_rects()
	rects.append_array(prop_solid_rects())
	return rects


func prop_solid_rects() -> Array[Rect2]:
	return _prop_solid_rects


## No patrol robots: the real wing has none (0 robots in the DMM).
## The room's characters are the 9 source mobs, placed as non-solid
## decor PROPS. The wiring's robot loop finds no enemies, and
## _DEFAULT_PATROL's spawn-twice is unreachable with 0 robots.
func patrol_routes_local() -> Array:
	return []


## First route (back-compat). Empty: there are no robots.
func patrol_points_local() -> Array[Vector2]:
	return []


## No exits: the room is standalone-only and LevelData is untouched,
## so there is nowhere to exit to. The open border cells are sealed
## by the launcher instead (see doorway_gap_rects).
func exits() -> Array[Dictionary]:
	return []


## Room key, e.g. "command_center". Also the wall-body suffix.
var room_key: String = ""
## Area name as in LevelData.AREAS, e.g. "کنترل مرکزی".
var area_name: String = ""
## Pixel rect of the area, in LOCAL coordinates: position is (0, 0).
var room_rect: Rect2 = Rect2()
## Tile rect of the area, in LOCAL coordinates: position is (0, 0).
var room_tile_rect: Rect2i = Rect2i()
## The room's position in the station map, in tiles. Set by the
## assembler (level_01.gd) or the standalone launcher (room_play.gd)
## BEFORE add_child. Standalone it is still the station offset, for
## the tests that compare the standalone grid with the assembled one.
var tile_offset: Vector2i = Vector2i.ZERO
## Where this room node actually sits, in pixels. The assembler sets
## it to tile_offset * TILE_SIZE (and room.position to match); the
## standalone launcher leaves it at (0, 0), so local == global there.
var map_offset: Vector2 = Vector2.ZERO
## HUD hint shown on entering the area.
var area_hint: String = ""
## Where the player spawns when the room is played standalone.
var spawn_point: Vector2 = Vector2.ZERO
## Floor tint (Color(0,0,0,0) = no tint).
var tint_color: Color = Color(0, 0, 0, 0)
## Set by the launcher for standalone play.
var standalone: bool = false


## This room's pixel rect in STATION (world) coordinates.
func world_rect() -> Rect2:
	return Rect2(room_rect.position + map_offset, room_rect.size)

## A local rect translated to station (world) coordinates.
func to_world_rect(r: Rect2) -> Rect2:
	return Rect2(r.position + map_offset, r.size)

## A local point translated to station (world) coordinates.
func to_world_point(p: Vector2) -> Vector2:
	return p + map_offset

func _wall_texture_for(r: Rect2) -> Texture2D:
	return wall_texture_for_local(r)

## Border seals the standalone launcher closes with walls: one rect
## just OUTSIDE the room per walkable border cell (computed from
## the MAP, so the list never drifts from it). There are no exits,
## so every rect here is a seal, not a doorway.
func doorway_gap_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for cx in range(49):
		for cy in [0, 51]:
			if MAP[cy][cx] != "#" and MAP[cy][cx] != "X":
				var y := -CELL if cy == 0 else 52 * CELL
				out.append(Rect2(cx * CELL, y, CELL, CELL))
	for cy in range(52):
		for cx in [0, 48]:
			if MAP[cy][cx] != "#" and MAP[cy][cx] != "X":
				var x := -CELL if cx == 0 else 49 * CELL
				out.append(Rect2(x, cy * CELL, CELL, CELL))
	return out

## Build the room's code-built walls as one StaticBody2D named
## "Walls_<room_key>". Each wall cell gets one Sprite2D cut from
## wall_sheet.png — the real SS13 wall/reinforced_wall icon for
## that cell's smoothing junction (see _wall_junction and
## WALLTYPE). Coordinates are LOCAL; the assembler translates them
## to world coordinates when it flattens the room into the level.
## 'X' (void) rects get collision but NO visual: the floor sprite
## already paints them near-black, and a wall sprite over them
## would read as a wall where there is only space.
func _build_wall_rects(rects: Array[Rect2], body_name: String = "") -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = body_name if body_name != "" else "Walls_" + room_key
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for r in rects:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(r.size.x, r.size.y)
		shape.shape = rect
		shape.position = r.get_center()
		body.add_child(shape)
		# One real SS13 wall sprite per '#' cell in this rect
		# (junction from the MAP neighbours, type from WALLTYPE).
		var x0 := int(r.position.x / CELL)
		var y0 := int(r.position.y / CELL)
		var w := int(r.size.x / CELL)
		var h := int(r.size.y / CELL)
		for cy in range(y0, y0 + h):
			for cx in range(x0, x0 + w):
				# Seal rects sit OUTSIDE the MAP (the launcher closes
				# the open borders with them): they get collision
				# only, no wall sprite — guard the MAP lookup.
				if cx < 0 or cy < 0 or cx >= 49 or cy >= 52:
					continue
				if MAP[cy][cx] != "#":
					continue
				var j := _wall_junction(cx, cy)
				var kind := (WALLTYPE[cy] as String)[cx]
				var row: int = WALL_SHEET_ROWS[kind + str(j)]
				var tex := AtlasTexture.new()
				tex.atlas = WALL_SHEET_TEXTURE
				tex.region = Rect2(0, row * CELL, CELL, CELL)
				var spr := Sprite2D.new()
				spr.texture = tex
				spr.position = Vector2(cx * CELL + CELL / 2, cy * CELL + CELL / 2)
				body.add_child(spr)
	return body


## SS13 wall smoothing junction for a wall cell: cardinal bits
## N=1 S=2 E=4 W=8, plus a diagonal bit (NE=16 SE=32 SW=64 NW=128)
## only when both adjacent cardinals are walls too. This is the
## CORRECTED mapping (the template room's had SE/SW/NW permuted — see
## EXTRACTION_NOTES.md §1): in this MAP wall junctions 0-14, 38,
## 74 occur and r_wall junctions 0-15, 23, 38, 75, 141 — 37 rows
## in wall_sheet.png (see WALL_SHEET_ROWS).
func _wall_junction(cx: int, cy: int) -> int:
	var n := _is_wall_cell(cx, cy - 1)
	var s := _is_wall_cell(cx, cy + 1)
	var e := _is_wall_cell(cx + 1, cy)
	var w := _is_wall_cell(cx - 1, cy)
	var j := 0
	if n:
		j |= 1
	if s:
		j |= 2
	if e:
		j |= 4
	if w:
		j |= 8
	if n and e and _is_wall_cell(cx + 1, cy - 1):
		j |= 16
	if s and e and _is_wall_cell(cx + 1, cy + 1):
		j |= 32
	if s and w and _is_wall_cell(cx - 1, cy + 1):
		j |= 64
	if n and w and _is_wall_cell(cx - 1, cy - 1):
		j |= 128
	return j


func _is_wall_cell(cx: int, cy: int) -> bool:
	if cx < 0 or cy < 0 or cx >= 49 or cy >= 52:
		return false
	return (MAP[cy] as String)[cx] == "#"

## Area floor tint polygon (skipped when the tint is transparent).
func _build_tint() -> void:
	if tint_color.a <= 0.0:
		return
	var r: Rect2 = room_rect
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		r.position, r.position + Vector2(r.size.x, 0),
		r.position + r.size, r.position + Vector2(0, r.size.y)])
	poly.color = tint_color
	add_child(poly)

## Entry zone for the area. It only carries the area name as metadata;
## the assembler / launcher connects body_entered to the wiring.
func _build_zone() -> void:
	var r: Rect2 = room_rect
	var zone := Area2D.new()
	zone.name = "AreaZone_" + area_name.replace(" ", "")
	zone.set_meta("area_name", area_name)
	zone.collision_layer = 0
	zone.collision_mask = 1
	zone.monitoring = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	zone.add_child(shape)
	add_child(zone)

## Standalone only: one smooth floor sprite for the whole room
## (1568x1664, painted from the MAP — no tile grid). The assembled
## level keeps the shared TileMap floor; this room builds nothing
## there. Named "Floor" (direct child): test_rooms.gd checks the
## standalone floor by that name and type. No space backdrop: the
## floor sprite covers the whole room, void cells included.
func _build_floor_if_standalone() -> void:
	if not standalone:
		return
	var floor_sprite := Sprite2D.new()
	floor_sprite.name = "Floor"
	floor_sprite.texture = FLOOR_LAB_TEXTURE
	floor_sprite.position = room_rect.get_center()
	add_child(floor_sprite)
	# Bottom of the draw order: the floor is added after the room's
	# .tscn children exist, and an opaque floor would paint over
	# anything added before it. Everything else _ready adds draws
	# over the floor.
	move_child(floor_sprite, 1)

## Standalone only: the station's own lighting — uniform neutral
## white (1,1,1), no ceiling lights, no pools of light. SS13 has
## no global darkness, so there is nothing to fake with
## PointLight2D. Gated on standalone on purpose: the room is
## flattened into the assembled level, and a CanvasModulate there
## would re-tint the whole station.
func _build_lighting_if_standalone() -> void:
	if not standalone:
		return
	var mod := CanvasModulate.new()
	mod.name = "AmbientBright"
	mod.color = Color(1, 1, 1)
	add_child(mod)


## Props from the PROPS table. Solid props are direct children
## (StaticBody2D, 32x32 collision at the cell center, sprite on
## top) and feed _prop_solid_rects for the nav grid; non-solid
## decor lives under the Props_And_Machines layer. Tall sprites
## (32x64, 32x48, 32x34) hang above the body center — their bottom
## edge lands on the cell's bottom edge while the collision rect
## stays 32x32 at the center (see SPRITE_Y_OFFSET).
func _build_props() -> void:
	var layer := Node2D.new()
	layer.name = "Props_And_Machines"
	add_child(layer)
	for i in range(PROPS.size()):
		var row: Array = PROPS[i]
		var key: String = row[0]
		var pos := Vector2(row[1], row[2])
		var solid: bool = row[3]
		var tex: Texture2D = _texture_for_key(key)
		if solid:
			var body := StaticBody2D.new()
			body.name = "Prop_%s_%d" % [key, i]
			body.position = pos
			body.collision_layer = 1
			body.collision_mask = 0
			var sprite := Sprite2D.new()
			sprite.texture = tex
			# Tall sprite: bottom edge on the cell's bottom edge
			# (see SPRITE_Y_OFFSET: 32x64 -> -16, 32x48 -> -8, 32x34 -> -1).
			sprite.position = Vector2(0, SPRITE_Y_OFFSET.get(key, 0))
			body.add_child(sprite)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(CELL, CELL)
			shape.shape = rect
			body.add_child(shape)
			add_child(body)
			_prop_solid_rects.append(Rect2(pos - Vector2(CELL, CELL) / 2, Vector2(CELL, CELL)))
		else:
			var sprite2 := Sprite2D.new()
			sprite2.name = "Decor_%s_%d" % [key, i]
			sprite2.texture = tex
			sprite2.position = pos
			layer.add_child(sprite2)


func _texture_for_key(key: String) -> Texture2D:
	match key:
		"ai_module_law_core":
			return AI_MODULE_LAW_CORE_TEXTURE
		"aicard":
			return AICARD_TEXTURE
		"air_sensor_ordnance_burn_chamber":
			return AIR_SENSOR_ORDNANCE_BURN_CHAMBER_TEXTURE
		"air_sensor_ordnance_freezer_chamber":
			return AIR_SENSOR_ORDNANCE_FREEZER_CHAMBER_TEXTURE
		"airlock_controller_incinerator_ordmix":
			return AIRLOCK_CONTROLLER_INCINERATOR_ORDMIX_TEXTURE
		"airlock_sensor_incinerator_ordmix":
			return AIRLOCK_SENSOR_INCINERATOR_ORDMIX_TEXTURE
		"analyzer":
			return ANALYZER_TEXTURE
		"assembly_igniter":
			return ASSEMBLY_IGNITER_TEXTURE
		"assembly_prox_sensor":
			return ASSEMBLY_PROX_SENSOR_TEXTURE
		"assembly_relic_lavaland":
			return ASSEMBLY_RELIC_LAVALAND_TEXTURE
		"assembly_signaler":
			return ASSEMBLY_SIGNALER_TEXTURE
		"assembly_timer":
			return ASSEMBLY_TIMER_TEXTURE
		"bci_implanter":
			return BCI_IMPLANTER_TEXTURE
		"beacon":
			return BEACON_TEXTURE
		"bed_double":
			return BED_DOUBLE_TEXTURE
		"bedsheet_rd_double":
			return BEDSHEET_RD_DOUBLE_TEXTURE
		"bedsheetbin_empty":
			return BEDSHEETBIN_EMPTY_TEXTURE
		"biopsy_tool":
			return BIOPSY_TOOL_TEXTURE
		"bodycontainer_morgue":
			return BODYCONTAINER_MORGUE_TEXTURE
		"book_manual_wiki_cytology":
			return BOOK_MANUAL_WIKI_CYTOLOGY_TEXTURE
		"book_manual_wiki_ordnance":
			return BOOK_MANUAL_WIKI_ORDNANCE_TEXTURE
		"book_manual_wiki_robotics_cyborgs":
			return BOOK_MANUAL_WIKI_ROBOTICS_CYBORGS_TEXTURE
		"book_manual_wiki_security_space_law":
			return BOOK_MANUAL_WIKI_SECURITY_SPACE_LAW_TEXTURE
		"book_random":
			return BOOK_RANDOM_TEXTURE
		"borg_upgrade_rename":
			return BORG_UPGRADE_RENAME_TEXTURE
		"brain_processor_organic":
			return BRAIN_PROCESSOR_ORGANIC_TEXTURE
		"button_door":
			return BUTTON_DOOR_TEXTURE
		"button_door_directional_east":
			return BUTTON_DOOR_DIRECTIONAL_EAST_TEXTURE
		"button_door_directional_north":
			return BUTTON_DOOR_DIRECTIONAL_NORTH_TEXTURE
		"button_door_directional_south":
			return BUTTON_DOOR_DIRECTIONAL_SOUTH_TEXTURE
		"button_door_directional_west":
			return BUTTON_DOOR_DIRECTIONAL_WEST_TEXTURE
		"button_door_incinerator_vent_ordmix":
			return BUTTON_DOOR_INCINERATOR_VENT_ORDMIX_TEXTURE
		"button_ignition":
			return BUTTON_IGNITION_TEXTURE
		"button_ignition_incinerator_ordmix":
			return BUTTON_IGNITION_INCINERATOR_ORDMIX_TEXTURE
		"camera_autoname_directional_east":
			return CAMERA_AUTONAME_DIRECTIONAL_EAST_TEXTURE
		"camera_autoname_directional_south":
			return CAMERA_AUTONAME_DIRECTIONAL_SOUTH_TEXTURE
		"camera_autoname_directional_west":
			return CAMERA_AUTONAME_DIRECTIONAL_WEST_TEXTURE
		"camera_directional_east":
			return CAMERA_DIRECTIONAL_EAST_TEXTURE
		"camera_directional_north":
			return CAMERA_DIRECTIONAL_NORTH_TEXTURE
		"camera_directional_south":
			return CAMERA_DIRECTIONAL_SOUTH_TEXTURE
		"camera_directional_west":
			return CAMERA_DIRECTIONAL_WEST_TEXTURE
		"cell_charger":
			return CELL_CHARGER_TEXTURE
		"chair_comfy":
			return CHAIR_COMFY_TEXTURE
		"chair_comfy_black":
			return CHAIR_COMFY_BLACK_TEXTURE
		"chair_comfy_brown":
			return CHAIR_COMFY_BROWN_TEXTURE
		"chair_comfy_carp":
			return CHAIR_COMFY_CARP_TEXTURE
		"chair_office":
			return CHAIR_OFFICE_TEXTURE
		"chair_office_light":
			return CHAIR_OFFICE_LIGHT_TEXTURE
		"chair_sofa_corp":
			return CHAIR_SOFA_CORP_TEXTURE
		"chair_sofa_corp_corner":
			return CHAIR_SOFA_CORP_CORNER_TEXTURE
		"chair_sofa_corp_left":
			return CHAIR_SOFA_CORP_LEFT_TEXTURE
		"chair_sofa_corp_right":
			return CHAIR_SOFA_CORP_RIGHT_TEXTURE
		"chair_stool_directional_south":
			return CHAIR_STOOL_DIRECTIONAL_SOUTH_TEXTURE
		"chair_stool_directional_west":
			return CHAIR_STOOL_DIRECTIONAL_WEST_TEXTURE
		"chem_master":
			return CHEM_MASTER_TEXTURE
		"cigbutt":
			return CIGBUTT_TEXTURE
		"circuitboard_aicore":
			return CIRCUITBOARD_AICORE_TEXTURE
		"circuitboard_machine_autolathe":
			return CIRCUITBOARD_MACHINE_AUTOLATHE_TEXTURE
		"circuitboard_machine_experimentor":
			return CIRCUITBOARD_MACHINE_EXPERIMENTOR_TEXTURE
		"circuitboard_machine_flatpacker":
			return CIRCUITBOARD_MACHINE_FLATPACKER_TEXTURE
		"circuitboard_machine_public_nanite_chamber":
			return CIRCUITBOARD_MACHINE_PUBLIC_NANITE_CHAMBER_TEXTURE
		"clipboard":
			return CLIPBOARD_TEXTURE
		"closet_bombcloset":
			return CLOSET_BOMBCLOSET_TEXTURE
		"closet_crate":
			return CLOSET_CRATE_TEXTURE
		"closet_crate_mod":
			return CLOSET_CRATE_MOD_TEXTURE
		"closet_emcloset":
			return CLOSET_EMCLOSET_TEXTURE
		"closet_firecloset":
			return CLOSET_FIRECLOSET_TEXTURE
		"closet_l3closet_scientist":
			return CLOSET_L3CLOSET_SCIENTIST_TEXTURE
		"closet_secure_closet_cytology":
			return CLOSET_SECURE_CLOSET_CYTOLOGY_TEXTURE
		"closet_secure_closet_personal_cabinet":
			return CLOSET_SECURE_CLOSET_PERSONAL_CABINET_TEXTURE
		"closet_secure_closet_personal_patient":
			return CLOSET_SECURE_CLOSET_PERSONAL_PATIENT_TEXTURE
		"closet_secure_closet_research_director":
			return CLOSET_SECURE_CLOSET_RESEARCH_DIRECTOR_TEXTURE
		"closet_secure_closet_security_science":
			return CLOSET_SECURE_CLOSET_SECURITY_SCIENCE_TEXTURE
		"clothing_accessory_dogtag":
			return CLOTHING_ACCESSORY_DOGTAG_TEXTURE
		"clothing_glasses_science":
			return CLOTHING_GLASSES_SCIENCE_TEXTURE
		"clothing_glasses_welding":
			return CLOTHING_GLASSES_WELDING_TEXTURE
		"clothing_gloves_latex":
			return CLOTHING_GLOVES_LATEX_TEXTURE
		"clothing_head_utility_welding":
			return CLOTHING_HEAD_UTILITY_WELDING_TEXTURE
		"clothing_mask_gas":
			return CLOTHING_MASK_GAS_TEXTURE
		"clothing_mask_surgical":
			return CLOTHING_MASK_SURGICAL_TEXTURE
		"clothing_shoes_winterboots":
			return CLOTHING_SHOES_WINTERBOOTS_TEXTURE
		"clothing_suit_caution":
			return CLOTHING_SUIT_CAUTION_TEXTURE
		"clothing_suit_hooded_wintercoat":
			return CLOTHING_SUIT_HOODED_WINTERCOAT_TEXTURE
		"clothing_suit_toggle_lawyer_purple":
			return CLOTHING_SUIT_TOGGLE_LAWYER_PURPLE_TEXTURE
		"coffee_cartridge":
			return COFFEE_CARTRIDGE_TEXTURE
		"coffee_cartridge_decaf":
			return COFFEE_CARTRIDGE_DECAF_TEXTURE
		"coffeemaker":
			return COFFEEMAKER_TEXTURE
		"compact_remote":
			return COMPACT_REMOTE_TEXTURE
		"component_printer":
			return COMPONENT_PRINTER_TEXTURE
		"computer_atmos_control_ordnancemix":
			return COMPUTER_ATMOS_CONTROL_ORDNANCEMIX_TEXTURE
		"computer_camera_advanced_xenobio":
			return COMPUTER_CAMERA_ADVANCED_XENOBIO_TEXTURE
		"computer_dna_console":
			return COMPUTER_DNA_CONSOLE_TEXTURE
		"computer_mech_bay_power_console":
			return COMPUTER_MECH_BAY_POWER_CONSOLE_TEXTURE
		"computer_mecha":
			return COMPUTER_MECHA_TEXTURE
		"computer_mechpad":
			return COMPUTER_MECHPAD_TEXTURE
		"computer_nanite_chamber_control":
			return COMPUTER_NANITE_CHAMBER_CONTROL_TEXTURE
		"computer_nanite_cloud_controller":
			return COMPUTER_NANITE_CLOUD_CONTROLLER_TEXTURE
		"computer_operating":
			return COMPUTER_OPERATING_TEXTURE
		"computer_rdconsole":
			return COMPUTER_RDCONSOLE_TEXTURE
		"computer_rdservercontrol":
			return COMPUTER_RDSERVERCONTROL_TEXTURE
		"computer_records_medical_laptop":
			return COMPUTER_RECORDS_MEDICAL_LAPTOP_TEXTURE
		"computer_records_security":
			return COMPUTER_RECORDS_SECURITY_TEXTURE
		"computer_robotics":
			return COMPUTER_ROBOTICS_TEXTURE
		"computer_security_telescreen_entertainment_directional_south":
			return COMPUTER_SECURITY_TELESCREEN_ENTERTAINMENT_DIRECTIONAL_SOUTH_TEXTURE
		"computer_security_telescreen_ordnance_directional_north":
			return COMPUTER_SECURITY_TELESCREEN_ORDNANCE_DIRECTIONAL_NORTH_TEXTURE
		"computer_security_telescreen_rd_directional_east":
			return COMPUTER_SECURITY_TELESCREEN_RD_DIRECTIONAL_EAST_TEXTURE
		"computer_security_telescreen_research_directional_south":
			return COMPUTER_SECURITY_TELESCREEN_RESEARCH_DIRECTIONAL_SOUTH_TEXTURE
		"computer_security_telescreen_xeno_directional_north":
			return COMPUTER_SECURITY_TELESCREEN_XENO_DIRECTIONAL_NORTH_TEXTURE
		"controller":
			return CONTROLLER_TEXTURE
		"crowbar":
			return CROWBAR_TEXTURE
		"crowbar_large":
			return CROWBAR_LARGE_TEXTURE
		"digital_clock_directional_south":
			return DIGITAL_CLOCK_DIRECTIONAL_SOUTH_TEXTURE
		"dish_drive_bullet":
			return DISH_DRIVE_BULLET_TEXTURE
		"disk_computer_ordnance":
			return DISK_COMPUTER_ORDNANCE_TEXTURE
		"disk_holodisk":
			return DISK_HOLODISK_TEXTURE
		"displaycase_labcage":
			return DISPLAYCASE_LABCAGE_TEXTURE
		"disposal_bin":
			return DISPOSAL_BIN_TEXTURE
		"disposaloutlet":
			return DISPOSALOUTLET_TEXTURE
		"dna_infuser":
			return DNA_INFUSER_TEXTURE
		"dna_scannernew":
			return DNA_SCANNERNEW_TEXTURE
		"door_airlock_bathroom":
			return DOOR_AIRLOCK_BATHROOM_TEXTURE
		"door_airlock_command":
			return DOOR_AIRLOCK_COMMAND_TEXTURE
		"door_airlock_command_glass":
			return DOOR_AIRLOCK_COMMAND_GLASS_TEXTURE
		"door_airlock_maintenance":
			return DOOR_AIRLOCK_MAINTENANCE_TEXTURE
		"door_airlock_research":
			return DOOR_AIRLOCK_RESEARCH_TEXTURE
		"door_airlock_research_glass":
			return DOOR_AIRLOCK_RESEARCH_GLASS_TEXTURE
		"door_airlock_research_glass_incinerator_ordmix_exterior":
			return DOOR_AIRLOCK_RESEARCH_GLASS_INCINERATOR_ORDMIX_EXTERIOR_TEXTURE
		"door_airlock_research_glass_incinerator_ordmix_interior":
			return DOOR_AIRLOCK_RESEARCH_GLASS_INCINERATOR_ORDMIX_INTERIOR_TEXTURE
		"door_airlock_security_glass":
			return DOOR_AIRLOCK_SECURITY_GLASS_TEXTURE
		"door_firedoor":
			return DOOR_FIREDOOR_TEXTURE
		"door_firedoor_heavy":
			return DOOR_FIREDOOR_HEAVY_TEXTURE
		"door_poddoor":
			return DOOR_PODDOOR_TEXTURE
		"door_poddoor_incinerator_ordmix":
			return DOOR_PODDOOR_INCINERATOR_ORDMIX_TEXTURE
		"door_poddoor_massdriver_ordnance":
			return DOOR_PODDOOR_MASSDRIVER_ORDNANCE_TEXTURE
		"door_poddoor_preopen":
			return DOOR_PODDOOR_PREOPEN_TEXTURE
		"door_poddoor_shutters":
			return DOOR_PODDOOR_SHUTTERS_TEXTURE
		"door_poddoor_shutters_preopen":
			return DOOR_PODDOOR_SHUTTERS_PREOPEN_TEXTURE
		"door_window_brigdoor_left_directional_north":
			return DOOR_WINDOW_BRIGDOOR_LEFT_DIRECTIONAL_NORTH_TEXTURE
		"door_window_brigdoor_left_directional_south":
			return DOOR_WINDOW_BRIGDOOR_LEFT_DIRECTIONAL_SOUTH_TEXTURE
		"door_window_brigdoor_left_directional_west":
			return DOOR_WINDOW_BRIGDOOR_LEFT_DIRECTIONAL_WEST_TEXTURE
		"door_window_left_directional_east":
			return DOOR_WINDOW_LEFT_DIRECTIONAL_EAST_TEXTURE
		"door_window_left_directional_south":
			return DOOR_WINDOW_LEFT_DIRECTIONAL_SOUTH_TEXTURE
		"door_window_left_directional_west":
			return DOOR_WINDOW_LEFT_DIRECTIONAL_WEST_TEXTURE
		"door_window_right_directional_east":
			return DOOR_WINDOW_RIGHT_DIRECTIONAL_EAST_TEXTURE
		"door_window_right_directional_north":
			return DOOR_WINDOW_RIGHT_DIRECTIONAL_NORTH_TEXTURE
		"door_window_right_directional_south":
			return DOOR_WINDOW_RIGHT_DIRECTIONAL_SOUTH_TEXTURE
		"door_window_right_directional_west":
			return DOOR_WINDOW_RIGHT_DIRECTIONAL_WEST_TEXTURE
		"doppler_array":
			return DOPPLER_ARRAY_TEXTURE
		"dresser":
			return DRESSER_TEXTURE
		"ecto_sniffer":
			return ECTO_SNIFFER_TEXTURE
		"experi_scanner":
			return EXPERI_SCANNER_TEXTURE
		"extinguisher_cabinet_directional_east":
			return EXTINGUISHER_CABINET_DIRECTIONAL_EAST_TEXTURE
		"extinguisher_cabinet_directional_north":
			return EXTINGUISHER_CABINET_DIRECTIONAL_NORTH_TEXTURE
		"extinguisher_cabinet_directional_west":
			return EXTINGUISHER_CABINET_DIRECTIONAL_WEST_TEXTURE
		"extinguisher_mini":
			return EXTINGUISHER_MINI_TEXTURE
		"fans_tiny":
			return FANS_TINY_TEXTURE
		"fax":
			return FAX_TEXTURE
		"fax_heads_rd":
			return FAX_HEADS_RD_TEXTURE
		"filingcabinet":
			return FILINGCABINET_TEXTURE
		"filingcabinet_chestdrawer":
			return FILINGCABINET_CHESTDRAWER_TEXTURE
		"filingcabinet_chestdrawer_wheeled":
			return FILINGCABINET_CHESTDRAWER_WHEELED_TEXTURE
		"fireaxecabinet_mechremoval_directional_south":
			return FIREAXECABINET_MECHREMOVAL_DIRECTIONAL_SOUTH_TEXTURE
		"flesh_shears":
			return FLESH_SHEARS_TEXTURE
		"flora_bush_flowers_yw_style_random":
			return FLORA_BUSH_FLOWERS_YW_STYLE_RANDOM_TEXTURE
		"flora_bush_grassy_style_random":
			return FLORA_BUSH_GRASSY_STYLE_RANDOM_TEXTURE
		"flora_bush_jungle_b":
			return FLORA_BUSH_JUNGLE_B_TEXTURE
		"flora_bush_sparsegrass_style_random":
			return FLORA_BUSH_SPARSEGRASS_STYLE_RANDOM_TEXTURE
		"flora_bush_sunny_style_random":
			return FLORA_BUSH_SUNNY_STYLE_RANDOM_TEXTURE
		"flora_grass_jungle":
			return FLORA_GRASS_JUNGLE_TEXTURE
		"flora_rock_pile_jungle_style_random":
			return FLORA_ROCK_PILE_JUNGLE_STYLE_RANDOM_TEXTURE
		"folder_white":
			return FOLDER_WHITE_TEXTURE
		"food_candy_trash":
			return FOOD_CANDY_TRASH_TEXTURE
		"food_cheese_wedge":
			return FOOD_CHEESE_WEDGE_TEXTURE
		"food_deadmouse":
			return FOOD_DEADMOUSE_TEXTURE
		"frame_computer":
			return FRAME_COMPUTER_TEXTURE
		"frame_machine_secured":
			return FRAME_MACHINE_SECURED_TEXTURE
		"gps_science":
			return GPS_SCIENCE_TEXTURE
		"grille":
			return GRILLE_TEXTURE
		"gun_energy_laser_carbine_practice":
			return GUN_ENERGY_LASER_CARBINE_PRACTICE_TEXTURE
		"gun_energy_laser_practice":
			return GUN_ENERGY_LASER_PRACTICE_TEXTURE
		"hand_labeler":
			return HAND_LABELER_TEXTURE
		"healthanalyzer":
			return HEALTHANALYZER_TEXTURE
		"holopad":
			return HOLOPAD_TEXTURE
		"holosign_creator_atmos":
			return HOLOSIGN_CREATOR_ATMOS_TEXTURE
		"hydroponics_soil":
			return HYDROPONICS_SOIL_TEXTURE
		"igniter":
			return IGNITER_TEXTURE
		"igniter_incinerator_ordmix":
			return IGNITER_INCINERATOR_ORDMIX_TEXTURE
		"integrated_circuit_loaded_hello_world":
			return INTEGRATED_CIRCUIT_LOADED_HELLO_WORLD_TEXTURE
		"integrated_circuit_loaded_speech_relay":
			return INTEGRATED_CIRCUIT_LOADED_SPEECH_RELAY_TEXTURE
		"keycard_auth_wall_mounted_directional_east":
			return KEYCARD_AUTH_WALL_MOUNTED_DIRECTIONAL_EAST_TEXTURE
		"kirbyplants_random":
			return KIRBYPLANTS_RANDOM_TEXTURE
		"light_directional_east":
			return LIGHT_DIRECTIONAL_EAST_TEXTURE
		"light_directional_north":
			return LIGHT_DIRECTIONAL_NORTH_TEXTURE
		"light_directional_south":
			return LIGHT_DIRECTIONAL_SOUTH_TEXTURE
		"light_directional_west":
			return LIGHT_DIRECTIONAL_WEST_TEXTURE
		"light_floor":
			return LIGHT_FLOOR_TEXTURE
		"light_small_dim_directional_south":
			return LIGHT_SMALL_DIM_DIRECTIONAL_SOUTH_TEXTURE
		"light_small_directional_east":
			return LIGHT_SMALL_DIRECTIONAL_EAST_TEXTURE
		"light_small_directional_north":
			return LIGHT_SMALL_DIRECTIONAL_NORTH_TEXTURE
		"light_small_directional_south":
			return LIGHT_SMALL_DIRECTIONAL_SOUTH_TEXTURE
		"light_small_directional_west":
			return LIGHT_SMALL_DIRECTIONAL_WEST_TEXTURE
		"light_switch":
			return LIGHT_SWITCH_TEXTURE
		"light_switch_directional_east":
			return LIGHT_SWITCH_DIRECTIONAL_EAST_TEXTURE
		"light_switch_directional_south":
			return LIGHT_SWITCH_DIRECTIONAL_SOUTH_TEXTURE
		"light_switch_directional_west":
			return LIGHT_SWITCH_DIRECTIONAL_WEST_TEXTURE
		"marker_beacon_indigo":
			return MARKER_BEACON_INDIGO_TEXTURE
		"marker_beacon_jade":
			return MARKER_BEACON_JADE_TEXTURE
		"marker_beacon_purple":
			return MARKER_BEACON_PURPLE_TEXTURE
		"marker_beacon_violet":
			return MARKER_BEACON_VIOLET_TEXTURE
		"mass_driver_ordnance":
			return MASS_DRIVER_ORDNANCE_TEXTURE
		"mech_bay_recharge_port":
			return MECH_BAY_RECHARGE_PORT_TEXTURE
		"mecha_part_fabricator":
			return MECHA_PART_FABRICATOR_TEXTURE
		"mechpad":
			return MECHPAD_TEXTURE
		"meter":
			return METER_TEXTURE
		"meter_layer2":
			return METER_LAYER2_TEXTURE
		"microscope":
			return MICROSCOPE_TEXTURE
		"microwave_engineering_cell_included":
			return MICROWAVE_ENGINEERING_CELL_INCLUDED_TEXTURE
		"mirror":
			return MIRROR_TEXTURE
		"modular_computer_preset_cargochat_science":
			return MODULAR_COMPUTER_PRESET_CARGOCHAT_SCIENCE_TEXTURE
		"modular_computer_preset_civilian":
			return MODULAR_COMPUTER_PRESET_CIVILIAN_TEXTURE
		"modular_computer_preset_id":
			return MODULAR_COMPUTER_PRESET_ID_TEXTURE
		"modular_computer_preset_research":
			return MODULAR_COMPUTER_PRESET_RESEARCH_TEXTURE
		"module_duplicator":
			return MODULE_DUPLICATOR_TEXTURE
		"monkey":
			return MONKEY_TEXTURE
		"monkey_recycler":
			return MONKEY_RECYCLER_TEXTURE
		"mop":
			return MOP_TEXTURE
		"mouse_white":
			return MOUSE_WHITE_TEXTURE
		"multitool":
			return MULTITOOL_TEXTURE
		"nanite_chamber":
			return NANITE_CHAMBER_TEXTURE
		"nanite_program_hub":
			return NANITE_PROGRAM_HUB_TEXTURE
		"nanite_programmer":
			return NANITE_PROGRAMMER_TEXTURE
		"navbeacon":
			return NAVBEACON_TEXTURE
		"newscaster_directional_east":
			return NEWSCASTER_DIRECTIONAL_EAST_TEXTURE
		"newscaster_directional_north":
			return NEWSCASTER_DIRECTIONAL_NORTH_TEXTURE
		"newscaster_directional_south":
			return NEWSCASTER_DIRECTIONAL_SOUTH_TEXTURE
		"newscaster_directional_west":
			return NEWSCASTER_DIRECTIONAL_WEST_TEXTURE
		"noticeboard_directional_north":
			return NOTICEBOARD_DIRECTIONAL_NORTH_TEXTURE
		"noticeboard_directional_south":
			return NOTICEBOARD_DIRECTIONAL_SOUTH_TEXTURE
		"noticeboard_rd":
			return NOTICEBOARD_RD_TEXTURE
		"pai_card":
			return PAI_CARD_TEXTURE
		"paper":
			return PAPER_TEXTURE
		"paper_bin":
			return PAPER_BIN_TEXTURE
		"pdapainter_research":
			return PDAPAINTER_RESEARCH_TEXTURE
		"pen":
			return PEN_TEXTURE
		"petri_dish":
			return PETRI_DISH_TEXTURE
		"petri_dish_oldstation":
			return PETRI_DISH_OLDSTATION_TEXTURE
		"petri_dish_random":
			return PETRI_DISH_RANDOM_TEXTURE
		"photocopier_prebuilt":
			return PHOTOCOPIER_PREBUILT_TEXTURE
		"pipe_dispenser":
			return PIPE_DISPENSER_TEXTURE
		"plasticflaps_kitchen":
			return PLASTICFLAPS_KITCHEN_TEXTURE
		"plasticflaps_opaque":
			return PLASTICFLAPS_OPAQUE_TEXTURE
		"portable_atmospherics_canister":
			return PORTABLE_ATMOSPHERICS_CANISTER_TEXTURE
		"portable_atmospherics_canister_bz":
			return PORTABLE_ATMOSPHERICS_CANISTER_BZ_TEXTURE
		"portable_atmospherics_canister_carbon_dioxide":
			return PORTABLE_ATMOSPHERICS_CANISTER_CARBON_DIOXIDE_TEXTURE
		"portable_atmospherics_canister_nitrogen":
			return PORTABLE_ATMOSPHERICS_CANISTER_NITROGEN_TEXTURE
		"portable_atmospherics_canister_nitrous_oxide":
			return PORTABLE_ATMOSPHERICS_CANISTER_NITROUS_OXIDE_TEXTURE
		"portable_atmospherics_canister_oxygen":
			return PORTABLE_ATMOSPHERICS_CANISTER_OXYGEN_TEXTURE
		"portable_atmospherics_canister_plasma":
			return PORTABLE_ATMOSPHERICS_CANISTER_PLASMA_TEXTURE
		"portable_atmospherics_pipe_scrubber":
			return PORTABLE_ATMOSPHERICS_PIPE_SCRUBBER_TEXTURE
		"portable_atmospherics_pump":
			return PORTABLE_ATMOSPHERICS_PUMP_TEXTURE
		"portable_atmospherics_scrubber":
			return PORTABLE_ATMOSPHERICS_SCRUBBER_TEXTURE
		"power_shieldwallgen_xenobiologyaccess":
			return POWER_SHIELDWALLGEN_XENOBIOLOGYACCESS_TEXTURE
		"processor_slime":
			return PROCESSOR_SLIME_TEXTURE
		"rack":
			return RACK_TEXTURE
		"radio_headset_headset_medsci":
			return RADIO_HEADSET_HEADSET_MEDSCI_TEXTURE
		"radio_intercom_directional_east":
			return RADIO_INTERCOM_DIRECTIONAL_EAST_TEXTURE
		"radio_intercom_directional_north":
			return RADIO_INTERCOM_DIRECTIONAL_NORTH_TEXTURE
		"radio_intercom_directional_south":
			return RADIO_INTERCOM_DIRECTIONAL_SOUTH_TEXTURE
		"radio_intercom_directional_west":
			return RADIO_INTERCOM_DIRECTIONAL_WEST_TEXTURE
		"radio_off":
			return RADIO_OFF_TEXTURE
		"railing":
			return RAILING_TEXTURE
		"railing_corner_end":
			return RAILING_CORNER_END_TEXTURE
		"railing_corner_end_flip":
			return RAILING_CORNER_END_FLIP_TEXTURE
		"reagent_containers_cup_beaker":
			return REAGENT_CONTAINERS_CUP_BEAKER_TEXTURE
		"reagent_containers_cup_beaker_large":
			return REAGENT_CONTAINERS_CUP_BEAKER_LARGE_TEXTURE
		"reagent_containers_cup_bottle_nutrient_empty":
			return REAGENT_CONTAINERS_CUP_BOTTLE_NUTRIENT_EMPTY_TEXTURE
		"reagent_containers_cup_glass_coffee":
			return REAGENT_CONTAINERS_CUP_GLASS_COFFEE_TEXTURE
		"reagent_containers_dropper":
			return REAGENT_CONTAINERS_DROPPER_TEXTURE
		"reagent_containers_hypospray_medipen_deforest_robot_liquid_solder":
			return REAGENT_CONTAINERS_HYPOSPRAY_MEDIPEN_DEFOREST_ROBOT_LIQUID_SOLDER_TEXTURE
		"reagent_containers_medigel_sterilizine":
			return REAGENT_CONTAINERS_MEDIGEL_STERILIZINE_TEXTURE
		"reagent_containers_spray_cleaner":
			return REAGENT_CONTAINERS_SPRAY_CLEANER_TEXTURE
		"reagent_dispensers_fueltank":
			return REAGENT_DISPENSERS_FUELTANK_TEXTURE
		"reagent_dispensers_wall_peppertank_directional_south":
			return REAGENT_DISPENSERS_WALL_PEPPERTANK_DIRECTIONAL_SOUTH_TEXTURE
		"reagentgrinder":
			return REAGENTGRINDER_TEXTURE
		"recharge_station":
			return RECHARGE_STATION_TEXTURE
		"recharger":
			return RECHARGER_TEXTURE
		"requests_console":
			return REQUESTS_CONSOLE_TEXTURE
		"requests_console_directional_east":
			return REQUESTS_CONSOLE_DIRECTIONAL_EAST_TEXTURE
		"requests_console_directional_north":
			return REQUESTS_CONSOLE_DIRECTIONAL_NORTH_TEXTURE
		"requests_console_directional_south":
			return REQUESTS_CONSOLE_DIRECTIONAL_SOUTH_TEXTURE
		"requests_console_directional_west":
			return REQUESTS_CONSOLE_DIRECTIONAL_WEST_TEXTURE
		"research_anomaly_refinery":
			return RESEARCH_ANOMALY_REFINERY_TEXTURE
		"rnd_destructive_analyzer":
			return RND_DESTRUCTIVE_ANALYZER_TEXTURE
		"rnd_experimentor":
			return RND_EXPERIMENTOR_TEXTURE
		"rnd_production_circuit_imprinter_department_science":
			return RND_PRODUCTION_CIRCUIT_IMPRINTER_DEPARTMENT_SCIENCE_TEXTURE
		"rnd_production_protolathe_department_science":
			return RND_PRODUCTION_PROTOLATHE_DEPARTMENT_SCIENCE_TEXTURE
		"rnd_server":
			return RND_SERVER_TEXTURE
		"rnd_server_master":
			return RND_SERVER_MASTER_TEXTURE
		"robot_suit":
			return ROBOT_SUIT_TEXTURE
		"screwdriver":
			return SCREWDRIVER_TEXTURE
		"secure_safe_directional_south":
			return SECURE_SAFE_DIRECTIONAL_SOUTH_TEXTURE
		"shower_directional_west":
			return SHOWER_DIRECTIONAL_WEST_TEXTURE
		"sign_calendar_directional_north":
			return SIGN_CALENDAR_DIRECTIONAL_NORTH_TEXTURE
		"sign_departments_xenobio_directional_south":
			return SIGN_DEPARTMENTS_XENOBIO_DIRECTIONAL_SOUTH_TEXTURE
		"sign_poster_official_random_directional_east":
			return SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_EAST_TEXTURE
		"sign_poster_official_random_directional_north":
			return SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_NORTH_TEXTURE
		"sign_poster_official_random_directional_south":
			return SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_SOUTH_TEXTURE
		"sign_poster_official_random_directional_west":
			return SIGN_POSTER_OFFICIAL_RANDOM_DIRECTIONAL_WEST_TEXTURE
		"sign_poster_official_safety_report_directional_south":
			return SIGN_POSTER_OFFICIAL_SAFETY_REPORT_DIRECTIONAL_SOUTH_TEXTURE
		"sign_poster_official_science_directional_north":
			return SIGN_POSTER_OFFICIAL_SCIENCE_DIRECTIONAL_NORTH_TEXTURE
		"sign_poster_random_directional_east":
			return SIGN_POSTER_RANDOM_DIRECTIONAL_EAST_TEXTURE
		"sign_warning_biohazard":
			return SIGN_WARNING_BIOHAZARD_TEXTURE
		"sign_warning_docking_directional_east":
			return SIGN_WARNING_DOCKING_DIRECTIONAL_EAST_TEXTURE
		"sign_warning_electric_shock_directional_south":
			return SIGN_WARNING_ELECTRIC_SHOCK_DIRECTIONAL_SOUTH_TEXTURE
		"sign_warning_fire_directional_east":
			return SIGN_WARNING_FIRE_DIRECTIONAL_EAST_TEXTURE
		"sign_warning_fire_directional_south":
			return SIGN_WARNING_FIRE_DIRECTIONAL_SOUTH_TEXTURE
		"sign_warning_no_smoking_directional_east":
			return SIGN_WARNING_NO_SMOKING_DIRECTIONAL_EAST_TEXTURE
		"sign_warning_no_smoking_directional_north":
			return SIGN_WARNING_NO_SMOKING_DIRECTIONAL_NORTH_TEXTURE
		"sign_warning_no_smoking_directional_west":
			return SIGN_WARNING_NO_SMOKING_DIRECTIONAL_WEST_TEXTURE
		"sign_warning_secure_area_directional_east":
			return SIGN_WARNING_SECURE_AREA_DIRECTIONAL_EAST_TEXTURE
		"sign_warning_secure_area_directional_north":
			return SIGN_WARNING_SECURE_AREA_DIRECTIONAL_NORTH_TEXTURE
		"sign_warning_secure_area_directional_south":
			return SIGN_WARNING_SECURE_AREA_DIRECTIONAL_SOUTH_TEXTURE
		"sign_warning_secure_area_directional_west":
			return SIGN_WARNING_SECURE_AREA_DIRECTIONAL_WEST_TEXTURE
		"sign_warning_vacuum_external_directional_south":
			return SIGN_WARNING_VACUUM_EXTERNAL_DIRECTIONAL_SOUTH_TEXTURE
		"sign_warning_vacuum_external_directional_west":
			return SIGN_WARNING_VACUUM_EXTERNAL_DIRECTIONAL_WEST_TEXTURE
		"sink_directional_east":
			return SINK_DIRECTIONAL_EAST_TEXTURE
		"sink_directional_south":
			return SINK_DIRECTIONAL_SOUTH_TEXTURE
		"sink_directional_west":
			return SINK_DIRECTIONAL_WEST_TEXTURE
		"slime":
			return SLIME_TEXTURE
		"slime_scanner":
			return SLIME_SCANNER_TEXTURE
		"smartfridge_extract_preloaded":
			return SMARTFRIDGE_EXTRACT_PRELOADED_TEXTURE
		"smartfridge_organ":
			return SMARTFRIDGE_ORGAN_TEXTURE
		"smartfridge_petri_preloaded":
			return SMARTFRIDGE_PETRI_PRELOADED_TEXTURE
		"soap":
			return SOAP_TEXTURE
		"space_heater":
			return SPACE_HEATER_TEXTURE
		"stack_sheet_glass_fifty":
			return STACK_SHEET_GLASS_FIFTY_TEXTURE
		"stack_sheet_iron_fifty":
			return STACK_SHEET_IRON_FIFTY_TEXTURE
		"stack_sheet_mineral_plasma":
			return STACK_SHEET_MINERAL_PLASMA_TEXTURE
		"stack_sheet_mineral_plasma_thirty":
			return STACK_SHEET_MINERAL_PLASMA_THIRTY_TEXTURE
		"stack_sheet_plasteel_twenty":
			return STACK_SHEET_PLASTEEL_TWENTY_TEXTURE
		"stamp_head_rd":
			return STAMP_HEAD_RD_TEXTURE
		"status_display_evac_directional_north":
			return STATUS_DISPLAY_EVAC_DIRECTIONAL_NORTH_TEXTURE
		"status_display_evac_directional_west":
			return STATUS_DISPLAY_EVAC_DIRECTIONAL_WEST_TEXTURE
		"stock_parts_micro_laser":
			return STOCK_PARTS_MICRO_LASER_TEXTURE
		"stock_parts_power_store_cell_empty":
			return STOCK_PARTS_POWER_STORE_CELL_EMPTY_TEXTURE
		"stock_parts_power_store_cell_high":
			return STOCK_PARTS_POWER_STORE_CELL_HIGH_TEXTURE
		"stock_parts_scanning_module":
			return STOCK_PARTS_SCANNING_MODULE_TEXTURE
		"stock_parts_servo":
			return STOCK_PARTS_SERVO_TEXTURE
		"storage_bag_xeno":
			return STORAGE_BAG_XENO_TEXTURE
		"storage_belt_utility":
			return STORAGE_BELT_UTILITY_TEXTURE
		"storage_box_bodybags":
			return STORAGE_BOX_BODYBAGS_TEXTURE
		"storage_box_disks":
			return STORAGE_BOX_DISKS_TEXTURE
		"storage_box_disks_nanite":
			return STORAGE_BOX_DISKS_NANITE_TEXTURE
		"storage_box_gloves":
			return STORAGE_BOX_GLOVES_TEXTURE
		"storage_box_monkeycubes":
			return STORAGE_BOX_MONKEYCUBES_TEXTURE
		"storage_box_petridish":
			return STORAGE_BOX_PETRIDISH_TEXTURE
		"storage_box_stickers_googly":
			return STORAGE_BOX_STICKERS_GOOGLY_TEXTURE
		"storage_box_swab":
			return STORAGE_BOX_SWAB_TEXTURE
		"storage_box_syringes":
			return STORAGE_BOX_SYRINGES_TEXTURE
		"storage_medkit_regular":
			return STORAGE_MEDKIT_REGULAR_TEXTURE
		"storage_medkit_robotic_repair_preemo_stocked":
			return STORAGE_MEDKIT_ROBOTIC_REPAIR_PREEMO_STOCKED_TEXTURE
		"storage_medkit_toxin":
			return STORAGE_MEDKIT_TOXIN_TEXTURE
		"storage_pill_bottle_mutadone":
			return STORAGE_PILL_BOTTLE_MUTADONE_TEXTURE
		"storage_toolbox_electrical":
			return STORAGE_TOOLBOX_ELECTRICAL_TEXTURE
		"storage_toolbox_mechanical":
			return STORAGE_TOOLBOX_MECHANICAL_TEXTURE
		"suit_storage_unit_rd":
			return SUIT_STORAGE_UNIT_RD_TEXTURE
		"swab":
			return SWAB_TEXTURE
		"table":
			return TABLE_TEXTURE
		"table_glass":
			return TABLE_GLASS_TEXTURE
		"table_optable":
			return TABLE_OPTABLE_TEXTURE
		"table_reinforced":
			return TABLE_REINFORCED_TEXTURE
		"table_reinforced_rglass":
			return TABLE_REINFORCED_RGLASS_TEXTURE
		"table_wood":
			return TABLE_WOOD_TEXTURE
		"table_wood_fancy_purple":
			return TABLE_WOOD_FANCY_PURPLE_TEXTURE
		"tank_dispenser":
			return TANK_DISPENSER_TEXTURE
		"tank_holder_extinguisher":
			return TANK_HOLDER_EXTINGUISHER_TEXTURE
		"tank_internals_anesthetic":
			return TANK_INTERNALS_ANESTHETIC_TEXTURE
		"target_alien":
			return TARGET_ALIEN_TEXTURE
		"target_clown":
			return TARGET_CLOWN_TEXTURE
		"target_syndicate":
			return TARGET_SYNDICATE_TEXTURE
		"tgui_book_manual_infuser":
			return TGUI_BOOK_MANUAL_INFUSER_TEXTURE
		"toilet":
			return TOILET_TEXTURE
		"toy_figure_borg":
			return TOY_FIGURE_BORG_TEXTURE
		"toy_figure_rd":
			return TOY_FIGURE_RD_TEXTURE
		"toy_figure_roboticist":
			return TOY_FIGURE_ROBOTICIST_TEXTURE
		"toy_plush_skyrat_fermis":
			return TOY_PLUSH_SKYRAT_FERMIS_TEXTURE
		"toy_plush_skyrat_immovable_rod":
			return TOY_PLUSH_SKYRAT_IMMOVABLE_ROD_TEXTURE
		"toy_plush_slimeplushie":
			return TOY_PLUSH_SLIMEPLUSHIE_TEXTURE
		"toy_toy_dagger":
			return TOY_TOY_DAGGER_TEXTURE
		"training_machine":
			return TRAINING_MACHINE_TEXTURE
		"transfer_valve":
			return TRANSFER_VALVE_TEXTURE
		"trash_raisins":
			return TRASH_RAISINS_TEXTURE
		"vatgrower":
			return VATGROWER_TEXTURE
		"vending_cigarette":
			return VENDING_CIGARETTE_TEXTURE
		"vending_coffee":
			return VENDING_COFFEE_TEXTURE
		"vending_wallmed_directional_north":
			return VENDING_WALLMED_DIRECTIONAL_NORTH_TEXTURE
		"vending_wardrobe_gene_wardrobe":
			return VENDING_WARDROBE_GENE_WARDROBE_TEXTURE
		"vending_wardrobe_robo_wardrobe":
			return VENDING_WARDROBE_ROBO_WARDROBE_TEXTURE
		"vending_wardrobe_science_wardrobe":
			return VENDING_WARDROBE_SCIENCE_WARDROBE_TEXTURE
		"vending_wardrobe_sec_wardrobe":
			return VENDING_WARDROBE_SEC_WARDROBE_TEXTURE
		"wall_healer_directional_west":
			return WALL_HEALER_DIRECTIONAL_WEST_TEXTURE
		"window_fulltile":
			return WINDOW_FULLTILE_TEXTURE
		"wrench":
			return WRENCH_TEXTURE
		_:
			return WALL_TEXTURE

## Navigation grid for a tile region. Verbatim logic from level_01.gd
## _build_nav_grid, parameterized: walls are solid but NOT inflated
## (the 32 px doorways would close); props are inflated by one cell
## (a 12x14 body following a cell-center path passes within 1 px of a
## 16x16 obstacle's corner and gets stuck sliding on it — measured
## 2026-11-12).
static func build_nav_grid(tile_rect: Rect2i, blocked: Array[Rect2], inflatable: Array[Rect2]) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = tile_rect
	grid.cell_size = Vector2(TILE_SIZE, TILE_SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(tile_rect.position.x, tile_rect.end.x):
		for y in range(tile_rect.position.y, tile_rect.end.y):
			var cell := Rect2(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE, TILE_SIZE)
			for r in blocked:
				if cell.intersects(r):
					grid.set_point_solid(Vector2i(x, y), true)
					break
	for r in inflatable:
		var min_cell := Vector2i(int(r.position.x / TILE_SIZE) - 1, int(r.position.y / TILE_SIZE) - 1)
		var max_cell := Vector2i(int(r.end.x / TILE_SIZE) + 1, int(r.end.y / TILE_SIZE) + 1)
		for cx in range(min_cell.x, max_cell.x):
			for cy in range(min_cell.y, max_cell.y):
				if tile_rect.has_point(Vector2i(cx, cy)):
					grid.set_point_solid(Vector2i(cx, cy), true)
	return grid

## Wall texture for a code-built wall rect, in LOCAL coordinates.
## '#' is the metal wall; 'X' is void and gets no visual at all
## (null) — the floor sprite already paints it near-black.
## Seal rects (outside the MAP) fall through to metal.
func wall_texture_for_local(r: Rect2) -> Texture2D:
	var cx := clampi(int(r.position.x / CELL), 0, 48)
	var cy := clampi(int(r.position.y / CELL), 0, 51)
	var ch: String = MAP[cy][cx]
	if ch == "X":
		return null
	return WALL_TEXTURE
