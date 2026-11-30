extends RefCounted
## Lab block — data extracted from the SPLURT BoxStation Research Lab
## (branch room-3-laboratory-splurt @ a31f070; source map
## ~/workspace/SPLURT-tg @ 2b44610b515, BoxStation.dmm crop x161-209,
## y78-129), rearranged 2026-12-01 to fit the Orion map's laboratory
## slot (level_01 AREAS rect, world (1080, 390, 768, 414)).
##
## Source: lab_godot_data.json in ~/workspace/your_files/lab-splurt/work/
## build-out/ — MAP / WALLTYPE / PROPS below are copied VERBATIM by
## scripts (never hand-typed); see
## ~/workspace/your_files/lab-fit-main/work/gen_lab_block_data.py.
## Verification: MAP 52 rows x 49 cols; per-letter cell counts and
## placed-prop counts are asserted by test_lab_block.gd.
##
## SEVENTEEN of the eighteen letter areas are placed on the Orion
## map's laboratory (LAB_PARTS). The eighteenth area (R research)
## is NOT part of this block: it is the wing's corridor spine
## (20x33 bbox, 137 cells, only 25 items, 21% density) — the same
## rule as the medbay corridor (898 cells), which was not placed
## either. Its 25 items are corridor decor (cameras, signs, closets,
## showers, vending machines). The 31 no-area props (cameras, door
## buttons on '.' cells) and the 2 '#' signs are not placed either.
## Mobs (4 monkeys in genetics, 4 slimes + 1 mouse in xenobiology)
## are NOT placed: the assembled level has no mobs, and they are
## gameplay, not map data. Their source cells are recorded in
## lab_godot_data.json for later.
##
## Arrangement (2026-12-01): each part is placed as ONE RIGID unit
## — mirror, rotate 0/90/180/270, reposition (PART_TRANSFORMS) —
## its internal cell layout and props move together, never redrawn.
## Scale 0.45 (cell = 14.4 world px), origin (1080, 390)
## = world position of grid (0, 0). Placed cells: 948;
## union bbox 53x28 grid cells. Every placed cell
## sits inside the laboratory's real walkable shape (rasterized from
## ship_map_data.gd, same rule as test_medbay_clinic.gd).
## Deleted: the R corridor (137 cells, 25 items — above) and nothing
## else. The empty bands — MAP rows 0-2 and 49-51 and cols 47-48
## (zero items; rows 0-1 are bare corridor, row 2 holds 4 mechbay
## cells, rows 49-51 hold 3 xenobiology cells) — are NOT deleted
## as cells: those 7 letter cells move with their pieces (M and Z).
## What the bands lose is their original position: no piece is
## placed where the bands were. Scale note: at the medbay's 0.60
## the slot holds only 712 walkable cells — too small even after
## dropping R (948 cells) — and dropping xenobiology as well would
## gut the lab; a deterministic greedy plus 240 s of randomized
## restarts at 0.50 placed only 8/17 pieces (689 cells). At 0.45
## the slot holds 1251 walkable cells and the search found a full
## connected placement in 6 passes. So the lab is drawn at 0.45
## (14.4 world px per cell), not 0.60: the whole lab, smaller,
## rather than half the lab at medbay scale.
## Both south door gaps stay clear of block walls (DOOR_GAP_CELLS):
## door 1 at world (1251, 789) = grid cols 11-12, door 2 at world
## (1563, 870) = approach cols 33-34.
## Persian part names are the translator's (the user never named the
## lab parts); the medbay used the user's own names.
## Absolute room separation: this file holds data only — no code is
## imported from scripts/levels/rooms/lab/ or
## scenes/levels/rooms/lab/. The wall-junction / merge helpers below
## are re-implemented here (same rules as the source room) so the
## level never touches it. Only sprite art (assets/sprites/lab/) is
## shared. NOTE: this block deliberately puts lab content into
## level_01's laboratory slot — the user's explicit order, which
## overrides the separation rule for this one placement; the
## standalone lab room module itself is untouched.
##
const CELL := 32
## The seventeen placed parts.
const LAB_PARTS := ["A", "B", "C", "D", "E", "F", "G", "K", "L", "M", "O", "S", "T", "U", "V", "Y", "Z"]
## Persian names (translator's — see header).
const PART_NAMES := {"A": "میدان تیر", "B": "رباتیک", "C": "ایست بازرسی", "D": "دفتر مدیر تحقیقات", "E": "آزمایشگاه تجربی", "F": "اتاق انجماد", "G": "ژنتیک", "K": "استراحت", "L": "آزمایشگاه عمومی", "M": "تعمیرگاه مکا", "O": "انبار مهمات", "S": "انبار", "T": "آزمایشگاه تست", "U": "محفظه احتراق", "V": "سرور", "Y": "سلول‌شناسی", "Z": "زیست بیگانه"}
## Source area path per part (from the DMM).
const PART_AREAS := {"A": "/area/station/science/auxlab/firing_range", "B": "/area/station/science/robotics/lab", "C": "/area/station/security/checkpoint/science", "D": "/area/station/command/heads_quarters/rd", "E": "/area/station/science/explab", "F": "/area/station/science/ordnance/freezerchamber", "G": "/area/station/science/genetics", "K": "/area/station/science/breakroom", "L": "/area/station/science/lab", "M": "/area/station/science/robotics/mechbay", "O": "/area/station/science/ordnance", "S": "/area/station/science/ordnance/storage", "T": "/area/station/science/ordnance/testlab", "U": "/area/station/science/ordnance/burnchamber", "V": "/area/station/science/server", "Y": "/area/station/science/cytology", "Z": "/area/station/science/xenobiology"}
## Original MAP bbox of each part, in MAP cells: Rect2i(x0, y0, w, h).
const PART_BBOX := {"A": Rect2i(24, 42, 10, 5), "B": Rect2i(4, 3, 14, 10), "C": Rect2i(12, 15, 6, 4), "D": Rect2i(22, 14, 14, 6), "E": Rect2i(18, 36, 16, 6), "F": Rect2i(23, 24, 4, 3), "G": Rect2i(27, 3, 9, 10), "K": Rect2i(12, 20, 6, 5), "L": Rect2i(21, 6, 6, 8), "M": Rect2i(3, 2, 6, 6), "O": Rect2i(22, 20, 16, 15), "S": Rect2i(21, 28, 7, 7), "T": Rect2i(38, 21, 9, 5), "U": Rect2i(31, 28, 3, 6), "V": Rect2i(5, 15, 7, 4), "Y": Rect2i(13, 30, 4, 7), "Z": Rect2i(3, 20, 15, 30)}
## Per-part rigid transform: [flip_h (bool), rot_cw_90 (0-3),
## tx, ty] — mirror first, then rotate clockwise, then translate
## by (tx, ty) grid cells. (Solution of a rasterized packing search
## over the 53x28 slot grid at scale 0.45; see
## ~/workspace/your_files/lab-fit-main/work/pack_lab2.py.)
const PART_TRANSFORMS := {"A": [false, 1, 5, 10], "B": [true, 2, 8, 6], "C": [true, 0, 41, 9], "D": [false, 0, 9, 16], "E": [false, 2, 0, 20], "F": [true, 2, 33, 5], "G": [true, 3, 29, 7], "K": [false, 1, 48, 13], "L": [false, 2, 0, 12], "M": [false, 1, 16, 20], "O": [false, 0, 33, 1], "S": [false, 0, 46, 6], "T": [true, 1, 24, 3], "U": [false, 2, 10, 10], "V": [true, 1, 21, 9], "Y": [false, 2, 29, 0], "Z": [true, 1, 23, 13]}
## Union bbox of the seventeen transformed parts, in grid cells.
const BLOCK_BOUNDS := Rect2i(0, 0, 53, 28)
## Top-left of the grid in Lab local px (the grid IS the local
## frame now: local px = grid cell * 32).
const BLOCK_LOCAL_ORIGIN := Vector2(0, 0)
## Block size in Lab local px.
const BLOCK_LOCAL_SIZE := Vector2(1696, 896)
## Placement on the Orion map (world px): scale 0.45, origin
## (1080, 390) = world position of grid (0, 0). Block world rect:
## (1080, 390) - (1843.2, 793.2).
## A grid cell is 14.4 world px.
const LAB_SCALE := 0.45
const LAB_ORIGIN := Vector2(1080, 390)

## South door gaps (grid cells): no block wall may land here.
## Door 1 (world (1251, 789)) = cols 11-12; door 2 (world
## (1563, 870)) = approach cols 33-34; rows 27-28 = the bottom
## grid row and the row just south of it.
const DOOR_GAP_CELLS := [Vector2i(11, 27), Vector2i(12, 27), Vector2i(33, 27), Vector2i(34, 27), Vector2i(11, 28), Vector2i(12, 28), Vector2i(33, 28), Vector2i(34, 28)]

## Sprite file per prop key actually used by the seventeen parts
## (348 keys).
const PROP_TEXTURES := {"ai_module_law_core": "res://assets/sprites/lab/ai_module_law_core.png", "aicard": "res://assets/sprites/lab/aicard.png", "air_sensor_ordnance_burn_chamber": "res://assets/sprites/lab/air_sensor_ordnance_burn_chamber.png", "air_sensor_ordnance_freezer_chamber": "res://assets/sprites/lab/air_sensor_ordnance_freezer_chamber.png", "airlock_controller_incinerator_ordmix": "res://assets/sprites/lab/airlock_controller_incinerator_ordmix.png", "airlock_sensor_incinerator_ordmix": "res://assets/sprites/lab/airlock_sensor_incinerator_ordmix.png", "analyzer": "res://assets/sprites/lab/analyzer.png", "assembly_igniter": "res://assets/sprites/lab/assembly_igniter.png", "assembly_prox_sensor": "res://assets/sprites/lab/assembly_prox_sensor.png", "assembly_relic_lavaland": "res://assets/sprites/lab/assembly_relic_lavaland.png", "assembly_signaler": "res://assets/sprites/lab/assembly_signaler.png", "assembly_timer": "res://assets/sprites/lab/assembly_timer.png", "bci_implanter": "res://assets/sprites/lab/bci_implanter.png", "beacon": "res://assets/sprites/lab/beacon.png", "bed_double": "res://assets/sprites/lab/bed_double.png", "bedsheet_rd_double": "res://assets/sprites/lab/bedsheet_rd_double.png", "bedsheetbin_empty": "res://assets/sprites/lab/bedsheetbin_empty.png", "biopsy_tool": "res://assets/sprites/lab/biopsy_tool.png", "bodycontainer_morgue": "res://assets/sprites/lab/bodycontainer_morgue.png", "book_manual_wiki_cytology": "res://assets/sprites/lab/book_manual_wiki_cytology.png", "book_manual_wiki_ordnance": "res://assets/sprites/lab/book_manual_wiki_ordnance.png", "book_manual_wiki_robotics_cyborgs": "res://assets/sprites/lab/book_manual_wiki_robotics_cyborgs.png", "book_manual_wiki_security_space_law": "res://assets/sprites/lab/book_manual_wiki_security_space_law.png", "book_random": "res://assets/sprites/lab/book_random.png", "borg_upgrade_rename": "res://assets/sprites/lab/borg_upgrade_rename.png", "brain_processor_organic": "res://assets/sprites/lab/brain_processor_organic.png", "button_door": "res://assets/sprites/lab/button_door.png", "button_door_directional_east": "res://assets/sprites/lab/button_door_directional_east.png", "button_door_directional_north": "res://assets/sprites/lab/button_door_directional_north.png", "button_door_directional_south": "res://assets/sprites/lab/button_door_directional_south.png", "button_door_directional_west": "res://assets/sprites/lab/button_door_directional_west.png", "button_door_incinerator_vent_ordmix": "res://assets/sprites/lab/button_door_incinerator_vent_ordmix.png", "button_ignition": "res://assets/sprites/lab/button_ignition.png", "button_ignition_incinerator_ordmix": "res://assets/sprites/lab/button_ignition_incinerator_ordmix.png", "camera_autoname_directional_east": "res://assets/sprites/lab/camera_autoname_directional_east.png", "camera_autoname_directional_south": "res://assets/sprites/lab/camera_autoname_directional_south.png", "camera_autoname_directional_west": "res://assets/sprites/lab/camera_autoname_directional_west.png", "camera_directional_east": "res://assets/sprites/lab/camera_directional_east.png", "camera_directional_north": "res://assets/sprites/lab/camera_directional_north.png", "camera_directional_south": "res://assets/sprites/lab/camera_directional_south.png", "camera_directional_west": "res://assets/sprites/lab/camera_directional_west.png", "cell_charger": "res://assets/sprites/lab/cell_charger.png", "chair_comfy": "res://assets/sprites/lab/chair_comfy.png", "chair_comfy_black": "res://assets/sprites/lab/chair_comfy_black.png", "chair_comfy_brown": "res://assets/sprites/lab/chair_comfy_brown.png", "chair_comfy_carp": "res://assets/sprites/lab/chair_comfy_carp.png", "chair_office": "res://assets/sprites/lab/chair_office.png", "chair_office_light": "res://assets/sprites/lab/chair_office_light.png", "chair_sofa_corp": "res://assets/sprites/lab/chair_sofa_corp.png", "chair_sofa_corp_corner": "res://assets/sprites/lab/chair_sofa_corp_corner.png", "chair_sofa_corp_left": "res://assets/sprites/lab/chair_sofa_corp_left.png", "chair_sofa_corp_right": "res://assets/sprites/lab/chair_sofa_corp_right.png", "chair_stool_directional_south": "res://assets/sprites/lab/chair_stool_directional_south.png", "chair_stool_directional_west": "res://assets/sprites/lab/chair_stool_directional_west.png", "chem_master": "res://assets/sprites/lab/chem_master.png", "cigbutt": "res://assets/sprites/lab/cigbutt.png", "circuitboard_aicore": "res://assets/sprites/lab/circuitboard_aicore.png", "circuitboard_machine_autolathe": "res://assets/sprites/lab/circuitboard_machine_autolathe.png", "circuitboard_machine_experimentor": "res://assets/sprites/lab/circuitboard_machine_experimentor.png", "circuitboard_machine_flatpacker": "res://assets/sprites/lab/circuitboard_machine_flatpacker.png", "circuitboard_machine_public_nanite_chamber": "res://assets/sprites/lab/circuitboard_machine_public_nanite_chamber.png", "clipboard": "res://assets/sprites/lab/clipboard.png", "closet_bombcloset": "res://assets/sprites/lab/closet_bombcloset.png", "closet_crate": "res://assets/sprites/lab/closet_crate.png", "closet_crate_mod": "res://assets/sprites/lab/closet_crate_mod.png", "closet_l3closet_scientist": "res://assets/sprites/lab/closet_l3closet_scientist.png", "closet_secure_closet_cytology": "res://assets/sprites/lab/closet_secure_closet_cytology.png", "closet_secure_closet_personal_cabinet": "res://assets/sprites/lab/closet_secure_closet_personal_cabinet.png", "closet_secure_closet_personal_patient": "res://assets/sprites/lab/closet_secure_closet_personal_patient.png", "closet_secure_closet_research_director": "res://assets/sprites/lab/closet_secure_closet_research_director.png", "clothing_accessory_dogtag": "res://assets/sprites/lab/clothing_accessory_dogtag.png", "clothing_glasses_science": "res://assets/sprites/lab/clothing_glasses_science.png", "clothing_glasses_welding": "res://assets/sprites/lab/clothing_glasses_welding.png", "clothing_gloves_latex": "res://assets/sprites/lab/clothing_gloves_latex.png", "clothing_head_utility_welding": "res://assets/sprites/lab/clothing_head_utility_welding.png", "clothing_mask_gas": "res://assets/sprites/lab/clothing_mask_gas.png", "clothing_mask_surgical": "res://assets/sprites/lab/clothing_mask_surgical.png", "clothing_shoes_winterboots": "res://assets/sprites/lab/clothing_shoes_winterboots.png", "clothing_suit_caution": "res://assets/sprites/lab/clothing_suit_caution.png", "clothing_suit_hooded_wintercoat": "res://assets/sprites/lab/clothing_suit_hooded_wintercoat.png", "clothing_suit_toggle_lawyer_purple": "res://assets/sprites/lab/clothing_suit_toggle_lawyer_purple.png", "coffee_cartridge": "res://assets/sprites/lab/coffee_cartridge.png", "coffee_cartridge_decaf": "res://assets/sprites/lab/coffee_cartridge_decaf.png", "coffeemaker": "res://assets/sprites/lab/coffeemaker.png", "compact_remote": "res://assets/sprites/lab/compact_remote.png", "component_printer": "res://assets/sprites/lab/component_printer.png", "computer_atmos_control_ordnancemix": "res://assets/sprites/lab/computer_atmos_control_ordnancemix.png", "computer_camera_advanced_xenobio": "res://assets/sprites/lab/computer_camera_advanced_xenobio.png", "computer_dna_console": "res://assets/sprites/lab/computer_dna_console.png", "computer_mech_bay_power_console": "res://assets/sprites/lab/computer_mech_bay_power_console.png", "computer_mecha": "res://assets/sprites/lab/computer_mecha.png", "computer_mechpad": "res://assets/sprites/lab/computer_mechpad.png", "computer_nanite_chamber_control": "res://assets/sprites/lab/computer_nanite_chamber_control.png", "computer_nanite_cloud_controller": "res://assets/sprites/lab/computer_nanite_cloud_controller.png", "computer_operating": "res://assets/sprites/lab/computer_operating.png", "computer_rdconsole": "res://assets/sprites/lab/computer_rdconsole.png", "computer_rdservercontrol": "res://assets/sprites/lab/computer_rdservercontrol.png", "computer_records_medical_laptop": "res://assets/sprites/lab/computer_records_medical_laptop.png", "computer_records_security": "res://assets/sprites/lab/computer_records_security.png", "computer_robotics": "res://assets/sprites/lab/computer_robotics.png", "computer_security_telescreen_entertainment_directional_south": "res://assets/sprites/lab/computer_security_telescreen_entertainment_directional_south.png", "computer_security_telescreen_ordnance_directional_north": "res://assets/sprites/lab/computer_security_telescreen_ordnance_directional_north.png", "computer_security_telescreen_rd_directional_east": "res://assets/sprites/lab/computer_security_telescreen_rd_directional_east.png", "computer_security_telescreen_research_directional_south": "res://assets/sprites/lab/computer_security_telescreen_research_directional_south.png", "computer_security_telescreen_xeno_directional_north": "res://assets/sprites/lab/computer_security_telescreen_xeno_directional_north.png", "controller": "res://assets/sprites/lab/controller.png", "crowbar": "res://assets/sprites/lab/crowbar.png", "crowbar_large": "res://assets/sprites/lab/crowbar_large.png", "digital_clock_directional_south": "res://assets/sprites/lab/digital_clock_directional_south.png", "dish_drive_bullet": "res://assets/sprites/lab/dish_drive_bullet.png", "disk_computer_ordnance": "res://assets/sprites/lab/disk_computer_ordnance.png", "disk_holodisk": "res://assets/sprites/lab/disk_holodisk.png", "disposal_bin": "res://assets/sprites/lab/disposal_bin.png", "disposaloutlet": "res://assets/sprites/lab/disposaloutlet.png", "dna_infuser": "res://assets/sprites/lab/dna_infuser.png", "dna_scannernew": "res://assets/sprites/lab/dna_scannernew.png", "doppler_array": "res://assets/sprites/lab/doppler_array.png", "dresser": "res://assets/sprites/lab/dresser.png", "ecto_sniffer": "res://assets/sprites/lab/ecto_sniffer.png", "experi_scanner": "res://assets/sprites/lab/experi_scanner.png", "extinguisher_cabinet_directional_east": "res://assets/sprites/lab/extinguisher_cabinet_directional_east.png", "extinguisher_cabinet_directional_north": "res://assets/sprites/lab/extinguisher_cabinet_directional_north.png", "extinguisher_cabinet_directional_west": "res://assets/sprites/lab/extinguisher_cabinet_directional_west.png", "extinguisher_mini": "res://assets/sprites/lab/extinguisher_mini.png", "fans_tiny": "res://assets/sprites/lab/fans_tiny.png", "fax": "res://assets/sprites/lab/fax.png", "fax_heads_rd": "res://assets/sprites/lab/fax_heads_rd.png", "filingcabinet": "res://assets/sprites/lab/filingcabinet.png", "filingcabinet_chestdrawer": "res://assets/sprites/lab/filingcabinet_chestdrawer.png", "filingcabinet_chestdrawer_wheeled": "res://assets/sprites/lab/filingcabinet_chestdrawer_wheeled.png", "fireaxecabinet_mechremoval_directional_south": "res://assets/sprites/lab/fireaxecabinet_mechremoval_directional_south.png", "flesh_shears": "res://assets/sprites/lab/flesh_shears.png", "flora_bush_flowers_yw_style_random": "res://assets/sprites/lab/flora_bush_flowers_yw_style_random.png", "flora_bush_grassy_style_random": "res://assets/sprites/lab/flora_bush_grassy_style_random.png", "flora_bush_jungle_b": "res://assets/sprites/lab/flora_bush_jungle_b.png", "flora_bush_sparsegrass_style_random": "res://assets/sprites/lab/flora_bush_sparsegrass_style_random.png", "flora_bush_sunny_style_random": "res://assets/sprites/lab/flora_bush_sunny_style_random.png", "flora_grass_jungle": "res://assets/sprites/lab/flora_grass_jungle.png", "flora_rock_pile_jungle_style_random": "res://assets/sprites/lab/flora_rock_pile_jungle_style_random.png", "folder_white": "res://assets/sprites/lab/folder_white.png", "food_candy_trash": "res://assets/sprites/lab/food_candy_trash.png", "food_cheese_wedge": "res://assets/sprites/lab/food_cheese_wedge.png", "food_deadmouse": "res://assets/sprites/lab/food_deadmouse.png", "frame_computer": "res://assets/sprites/lab/frame_computer.png", "frame_machine_secured": "res://assets/sprites/lab/frame_machine_secured.png", "gps_science": "res://assets/sprites/lab/gps_science.png", "grille": "res://assets/sprites/lab/grille.png", "gun_energy_laser_carbine_practice": "res://assets/sprites/lab/gun_energy_laser_carbine_practice.png", "gun_energy_laser_practice": "res://assets/sprites/lab/gun_energy_laser_practice.png", "hand_labeler": "res://assets/sprites/lab/hand_labeler.png", "healthanalyzer": "res://assets/sprites/lab/healthanalyzer.png", "holopad": "res://assets/sprites/lab/holopad.png", "holosign_creator_atmos": "res://assets/sprites/lab/holosign_creator_atmos.png", "hydroponics_soil": "res://assets/sprites/lab/hydroponics_soil.png", "igniter": "res://assets/sprites/lab/igniter.png", "igniter_incinerator_ordmix": "res://assets/sprites/lab/igniter_incinerator_ordmix.png", "integrated_circuit_loaded_hello_world": "res://assets/sprites/lab/integrated_circuit_loaded_hello_world.png", "integrated_circuit_loaded_speech_relay": "res://assets/sprites/lab/integrated_circuit_loaded_speech_relay.png", "keycard_auth_wall_mounted_directional_east": "res://assets/sprites/lab/keycard_auth_wall_mounted_directional_east.png", "kirbyplants_random": "res://assets/sprites/lab/kirbyplants_random.png", "marker_beacon_indigo": "res://assets/sprites/lab/marker_beacon_indigo.png", "marker_beacon_jade": "res://assets/sprites/lab/marker_beacon_jade.png", "marker_beacon_purple": "res://assets/sprites/lab/marker_beacon_purple.png", "marker_beacon_violet": "res://assets/sprites/lab/marker_beacon_violet.png", "mass_driver_ordnance": "res://assets/sprites/lab/mass_driver_ordnance.png", "mech_bay_recharge_port": "res://assets/sprites/lab/mech_bay_recharge_port.png", "mecha_part_fabricator": "res://assets/sprites/lab/mecha_part_fabricator.png", "mechpad": "res://assets/sprites/lab/mechpad.png", "meter": "res://assets/sprites/lab/meter.png", "meter_layer2": "res://assets/sprites/lab/meter_layer2.png", "microscope": "res://assets/sprites/lab/microscope.png", "microwave_engineering_cell_included": "res://assets/sprites/lab/microwave_engineering_cell_included.png", "mirror": "res://assets/sprites/lab/mirror.png", "modular_computer_preset_cargochat_science": "res://assets/sprites/lab/modular_computer_preset_cargochat_science.png", "modular_computer_preset_civilian": "res://assets/sprites/lab/modular_computer_preset_civilian.png", "modular_computer_preset_id": "res://assets/sprites/lab/modular_computer_preset_id.png", "modular_computer_preset_research": "res://assets/sprites/lab/modular_computer_preset_research.png", "module_duplicator": "res://assets/sprites/lab/module_duplicator.png", "monkey": "res://assets/sprites/lab/monkey.png", "monkey_recycler": "res://assets/sprites/lab/monkey_recycler.png", "mop": "res://assets/sprites/lab/mop.png", "mouse_white": "res://assets/sprites/lab/mouse_white.png", "multitool": "res://assets/sprites/lab/multitool.png", "nanite_chamber": "res://assets/sprites/lab/nanite_chamber.png", "nanite_program_hub": "res://assets/sprites/lab/nanite_program_hub.png", "nanite_programmer": "res://assets/sprites/lab/nanite_programmer.png", "newscaster_directional_east": "res://assets/sprites/lab/newscaster_directional_east.png", "newscaster_directional_north": "res://assets/sprites/lab/newscaster_directional_north.png", "newscaster_directional_south": "res://assets/sprites/lab/newscaster_directional_south.png", "newscaster_directional_west": "res://assets/sprites/lab/newscaster_directional_west.png", "noticeboard_directional_south": "res://assets/sprites/lab/noticeboard_directional_south.png", "noticeboard_rd": "res://assets/sprites/lab/noticeboard_rd.png", "pai_card": "res://assets/sprites/lab/pai_card.png", "paper": "res://assets/sprites/lab/paper.png", "paper_bin": "res://assets/sprites/lab/paper_bin.png", "pdapainter_research": "res://assets/sprites/lab/pdapainter_research.png", "pen": "res://assets/sprites/lab/pen.png", "petri_dish": "res://assets/sprites/lab/petri_dish.png", "petri_dish_oldstation": "res://assets/sprites/lab/petri_dish_oldstation.png", "petri_dish_random": "res://assets/sprites/lab/petri_dish_random.png", "photocopier_prebuilt": "res://assets/sprites/lab/photocopier_prebuilt.png", "pipe_dispenser": "res://assets/sprites/lab/pipe_dispenser.png", "plasticflaps_kitchen": "res://assets/sprites/lab/plasticflaps_kitchen.png", "portable_atmospherics_canister": "res://assets/sprites/lab/portable_atmospherics_canister.png", "portable_atmospherics_canister_bz": "res://assets/sprites/lab/portable_atmospherics_canister_bz.png", "portable_atmospherics_canister_carbon_dioxide": "res://assets/sprites/lab/portable_atmospherics_canister_carbon_dioxide.png", "portable_atmospherics_canister_nitrogen": "res://assets/sprites/lab/portable_atmospherics_canister_nitrogen.png", "portable_atmospherics_canister_nitrous_oxide": "res://assets/sprites/lab/portable_atmospherics_canister_nitrous_oxide.png", "portable_atmospherics_canister_oxygen": "res://assets/sprites/lab/portable_atmospherics_canister_oxygen.png", "portable_atmospherics_canister_plasma": "res://assets/sprites/lab/portable_atmospherics_canister_plasma.png", "portable_atmospherics_pipe_scrubber": "res://assets/sprites/lab/portable_atmospherics_pipe_scrubber.png", "portable_atmospherics_pump": "res://assets/sprites/lab/portable_atmospherics_pump.png", "portable_atmospherics_scrubber": "res://assets/sprites/lab/portable_atmospherics_scrubber.png", "power_shieldwallgen_xenobiologyaccess": "res://assets/sprites/lab/power_shieldwallgen_xenobiologyaccess.png", "processor_slime": "res://assets/sprites/lab/processor_slime.png", "rack": "res://assets/sprites/lab/rack.png", "radio_headset_headset_medsci": "res://assets/sprites/lab/radio_headset_headset_medsci.png", "radio_intercom_directional_east": "res://assets/sprites/lab/radio_intercom_directional_east.png", "radio_intercom_directional_north": "res://assets/sprites/lab/radio_intercom_directional_north.png", "radio_intercom_directional_south": "res://assets/sprites/lab/radio_intercom_directional_south.png", "radio_intercom_directional_west": "res://assets/sprites/lab/radio_intercom_directional_west.png", "radio_off": "res://assets/sprites/lab/radio_off.png", "railing": "res://assets/sprites/lab/railing.png", "railing_corner_end": "res://assets/sprites/lab/railing_corner_end.png", "railing_corner_end_flip": "res://assets/sprites/lab/railing_corner_end_flip.png", "reagent_containers_cup_beaker": "res://assets/sprites/lab/reagent_containers_cup_beaker.png", "reagent_containers_cup_beaker_large": "res://assets/sprites/lab/reagent_containers_cup_beaker_large.png", "reagent_containers_cup_bottle_nutrient_empty": "res://assets/sprites/lab/reagent_containers_cup_bottle_nutrient_empty.png", "reagent_containers_cup_glass_coffee": "res://assets/sprites/lab/reagent_containers_cup_glass_coffee.png", "reagent_containers_dropper": "res://assets/sprites/lab/reagent_containers_dropper.png", "reagent_containers_hypospray_medipen_deforest_robot_liquid_solder": "res://assets/sprites/lab/reagent_containers_hypospray_medipen_deforest_robot_liquid_solder.png", "reagent_containers_medigel_sterilizine": "res://assets/sprites/lab/reagent_containers_medigel_sterilizine.png", "reagent_containers_spray_cleaner": "res://assets/sprites/lab/reagent_containers_spray_cleaner.png", "reagent_dispensers_fueltank": "res://assets/sprites/lab/reagent_dispensers_fueltank.png", "reagent_dispensers_wall_peppertank_directional_south": "res://assets/sprites/lab/reagent_dispensers_wall_peppertank_directional_south.png", "reagentgrinder": "res://assets/sprites/lab/reagentgrinder.png", "recharge_station": "res://assets/sprites/lab/recharge_station.png", "recharger": "res://assets/sprites/lab/recharger.png", "requests_console": "res://assets/sprites/lab/requests_console.png", "requests_console_directional_east": "res://assets/sprites/lab/requests_console_directional_east.png", "requests_console_directional_north": "res://assets/sprites/lab/requests_console_directional_north.png", "requests_console_directional_south": "res://assets/sprites/lab/requests_console_directional_south.png", "requests_console_directional_west": "res://assets/sprites/lab/requests_console_directional_west.png", "research_anomaly_refinery": "res://assets/sprites/lab/research_anomaly_refinery.png", "rnd_destructive_analyzer": "res://assets/sprites/lab/rnd_destructive_analyzer.png", "rnd_experimentor": "res://assets/sprites/lab/rnd_experimentor.png", "rnd_production_circuit_imprinter_department_science": "res://assets/sprites/lab/rnd_production_circuit_imprinter_department_science.png", "rnd_production_protolathe_department_science": "res://assets/sprites/lab/rnd_production_protolathe_department_science.png", "rnd_server": "res://assets/sprites/lab/rnd_server.png", "rnd_server_master": "res://assets/sprites/lab/rnd_server_master.png", "robot_suit": "res://assets/sprites/lab/robot_suit.png", "screwdriver": "res://assets/sprites/lab/screwdriver.png", "secure_safe_directional_south": "res://assets/sprites/lab/secure_safe_directional_south.png", "shower_directional_west": "res://assets/sprites/lab/shower_directional_west.png", "sign_calendar_directional_north": "res://assets/sprites/lab/sign_calendar_directional_north.png", "sign_departments_xenobio_directional_south": "res://assets/sprites/lab/sign_departments_xenobio_directional_south.png", "sign_poster_official_random_directional_east": "res://assets/sprites/lab/sign_poster_official_random_directional_east.png", "sign_poster_official_random_directional_north": "res://assets/sprites/lab/sign_poster_official_random_directional_north.png", "sign_poster_official_random_directional_south": "res://assets/sprites/lab/sign_poster_official_random_directional_south.png", "sign_poster_official_random_directional_west": "res://assets/sprites/lab/sign_poster_official_random_directional_west.png", "sign_poster_official_safety_report_directional_south": "res://assets/sprites/lab/sign_poster_official_safety_report_directional_south.png", "sign_poster_official_science_directional_north": "res://assets/sprites/lab/sign_poster_official_science_directional_north.png", "sign_poster_random_directional_east": "res://assets/sprites/lab/sign_poster_random_directional_east.png", "sign_warning_docking_directional_east": "res://assets/sprites/lab/sign_warning_docking_directional_east.png", "sign_warning_electric_shock_directional_south": "res://assets/sprites/lab/sign_warning_electric_shock_directional_south.png", "sign_warning_fire_directional_east": "res://assets/sprites/lab/sign_warning_fire_directional_east.png", "sign_warning_fire_directional_south": "res://assets/sprites/lab/sign_warning_fire_directional_south.png", "sign_warning_no_smoking_directional_north": "res://assets/sprites/lab/sign_warning_no_smoking_directional_north.png", "sign_warning_no_smoking_directional_west": "res://assets/sprites/lab/sign_warning_no_smoking_directional_west.png", "sign_warning_secure_area_directional_north": "res://assets/sprites/lab/sign_warning_secure_area_directional_north.png", "sign_warning_secure_area_directional_south": "res://assets/sprites/lab/sign_warning_secure_area_directional_south.png", "sign_warning_secure_area_directional_west": "res://assets/sprites/lab/sign_warning_secure_area_directional_west.png", "sign_warning_vacuum_external_directional_south": "res://assets/sprites/lab/sign_warning_vacuum_external_directional_south.png", "sign_warning_vacuum_external_directional_west": "res://assets/sprites/lab/sign_warning_vacuum_external_directional_west.png", "sink_directional_east": "res://assets/sprites/lab/sink_directional_east.png", "sink_directional_south": "res://assets/sprites/lab/sink_directional_south.png", "sink_directional_west": "res://assets/sprites/lab/sink_directional_west.png", "slime": "res://assets/sprites/lab/slime.png", "slime_scanner": "res://assets/sprites/lab/slime_scanner.png", "smartfridge_extract_preloaded": "res://assets/sprites/lab/smartfridge_extract_preloaded.png", "smartfridge_organ": "res://assets/sprites/lab/smartfridge_organ.png", "smartfridge_petri_preloaded": "res://assets/sprites/lab/smartfridge_petri_preloaded.png", "soap": "res://assets/sprites/lab/soap.png", "space_heater": "res://assets/sprites/lab/space_heater.png", "stack_sheet_glass_fifty": "res://assets/sprites/lab/stack_sheet_glass_fifty.png", "stack_sheet_iron_fifty": "res://assets/sprites/lab/stack_sheet_iron_fifty.png", "stack_sheet_mineral_plasma": "res://assets/sprites/lab/stack_sheet_mineral_plasma.png", "stack_sheet_mineral_plasma_thirty": "res://assets/sprites/lab/stack_sheet_mineral_plasma_thirty.png", "stack_sheet_plasteel_twenty": "res://assets/sprites/lab/stack_sheet_plasteel_twenty.png", "stamp_head_rd": "res://assets/sprites/lab/stamp_head_rd.png", "status_display_evac_directional_north": "res://assets/sprites/lab/status_display_evac_directional_north.png", "stock_parts_micro_laser": "res://assets/sprites/lab/stock_parts_micro_laser.png", "stock_parts_power_store_cell_empty": "res://assets/sprites/lab/stock_parts_power_store_cell_empty.png", "stock_parts_power_store_cell_high": "res://assets/sprites/lab/stock_parts_power_store_cell_high.png", "stock_parts_scanning_module": "res://assets/sprites/lab/stock_parts_scanning_module.png", "stock_parts_servo": "res://assets/sprites/lab/stock_parts_servo.png", "storage_bag_xeno": "res://assets/sprites/lab/storage_bag_xeno.png", "storage_belt_utility": "res://assets/sprites/lab/storage_belt_utility.png", "storage_box_bodybags": "res://assets/sprites/lab/storage_box_bodybags.png", "storage_box_disks": "res://assets/sprites/lab/storage_box_disks.png", "storage_box_disks_nanite": "res://assets/sprites/lab/storage_box_disks_nanite.png", "storage_box_gloves": "res://assets/sprites/lab/storage_box_gloves.png", "storage_box_monkeycubes": "res://assets/sprites/lab/storage_box_monkeycubes.png", "storage_box_petridish": "res://assets/sprites/lab/storage_box_petridish.png", "storage_box_stickers_googly": "res://assets/sprites/lab/storage_box_stickers_googly.png", "storage_box_swab": "res://assets/sprites/lab/storage_box_swab.png", "storage_box_syringes": "res://assets/sprites/lab/storage_box_syringes.png", "storage_medkit_regular": "res://assets/sprites/lab/storage_medkit_regular.png", "storage_medkit_robotic_repair_preemo_stocked": "res://assets/sprites/lab/storage_medkit_robotic_repair_preemo_stocked.png", "storage_medkit_toxin": "res://assets/sprites/lab/storage_medkit_toxin.png", "storage_pill_bottle_mutadone": "res://assets/sprites/lab/storage_pill_bottle_mutadone.png", "storage_toolbox_electrical": "res://assets/sprites/lab/storage_toolbox_electrical.png", "storage_toolbox_mechanical": "res://assets/sprites/lab/storage_toolbox_mechanical.png", "suit_storage_unit_rd": "res://assets/sprites/lab/suit_storage_unit_rd.png", "swab": "res://assets/sprites/lab/swab.png", "table": "res://assets/sprites/lab/table.png", "table_glass": "res://assets/sprites/lab/table_glass.png", "table_optable": "res://assets/sprites/lab/table_optable.png", "table_reinforced": "res://assets/sprites/lab/table_reinforced.png", "table_reinforced_rglass": "res://assets/sprites/lab/table_reinforced_rglass.png", "table_wood": "res://assets/sprites/lab/table_wood.png", "table_wood_fancy_purple": "res://assets/sprites/lab/table_wood_fancy_purple.png", "tank_dispenser": "res://assets/sprites/lab/tank_dispenser.png", "tank_holder_extinguisher": "res://assets/sprites/lab/tank_holder_extinguisher.png", "tank_internals_anesthetic": "res://assets/sprites/lab/tank_internals_anesthetic.png", "target_alien": "res://assets/sprites/lab/target_alien.png", "target_clown": "res://assets/sprites/lab/target_clown.png", "target_syndicate": "res://assets/sprites/lab/target_syndicate.png", "tgui_book_manual_infuser": "res://assets/sprites/lab/tgui_book_manual_infuser.png", "toilet": "res://assets/sprites/lab/toilet.png", "toy_figure_borg": "res://assets/sprites/lab/toy_figure_borg.png", "toy_figure_rd": "res://assets/sprites/lab/toy_figure_rd.png", "toy_figure_roboticist": "res://assets/sprites/lab/toy_figure_roboticist.png", "toy_plush_skyrat_fermis": "res://assets/sprites/lab/toy_plush_skyrat_fermis.png", "toy_plush_skyrat_immovable_rod": "res://assets/sprites/lab/toy_plush_skyrat_immovable_rod.png", "toy_plush_slimeplushie": "res://assets/sprites/lab/toy_plush_slimeplushie.png", "toy_toy_dagger": "res://assets/sprites/lab/toy_toy_dagger.png", "training_machine": "res://assets/sprites/lab/training_machine.png", "transfer_valve": "res://assets/sprites/lab/transfer_valve.png", "trash_raisins": "res://assets/sprites/lab/trash_raisins.png", "vatgrower": "res://assets/sprites/lab/vatgrower.png", "vending_wallmed_directional_north": "res://assets/sprites/lab/vending_wallmed_directional_north.png", "vending_wardrobe_gene_wardrobe": "res://assets/sprites/lab/vending_wardrobe_gene_wardrobe.png", "vending_wardrobe_robo_wardrobe": "res://assets/sprites/lab/vending_wardrobe_robo_wardrobe.png", "vending_wardrobe_science_wardrobe": "res://assets/sprites/lab/vending_wardrobe_science_wardrobe.png", "vending_wardrobe_sec_wardrobe": "res://assets/sprites/lab/vending_wardrobe_sec_wardrobe.png", "window_fulltile": "res://assets/sprites/lab/window_fulltile.png", "wrench": "res://assets/sprites/lab/wrench.png"}

## Tall-sprite Y offsets (copied from the source room's
## SPRITE_Y_OFFSET: 32x64 -> -16, 32x48 -> -8, 32x34 -> -1).
const SPRITE_Y_OFFSET := {"bci_implanter": -16, "closet_bombcloset": -8, "closet_crate": -8, "closet_crate_mod": -8, "closet_emcloset": -8, "closet_firecloset": -8, "closet_l3closet_scientist": -8, "closet_secure_closet_cytology": -8, "closet_secure_closet_personal_cabinet": -8, "closet_secure_closet_personal_patient": -8, "closet_secure_closet_research_director": -8, "closet_secure_closet_security_science": -8, "nanite_chamber": -16, "railing": -8, "railing_corner_end": -8, "railing_corner_end_flip": -8, "table_wood_fancy_purple": -1}

## wall_sheet.png row per (wall kind, junction): the sheet has 37
## rows (copied from the source room's WALL_SHEET_ROWS).
const WALL_SHEET_ROWS := {"r0": 17, "r1": 18, "r2": 19, "r3": 20, "r4": 21, "r5": 22, "r6": 23, "r7": 24, "r8": 25, "r9": 26, "r10": 27, "r11": 28, "r12": 29, "r13": 30, "r14": 31, "r15": 32, "r23": 33, "r38": 34, "r75": 35, "r141": 36, "w0": 0, "w1": 1, "w2": 2, "w3": 3, "w4": 4, "w5": 5, "w6": 6, "w7": 7, "w8": 8, "w9": 9, "w10": 10, "w11": 11, "w12": 12, "w13": 13, "w14": 14, "w38": 15, "w74": 16}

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
	"....#..##...##..##.....#........#...#XXXXXXXXXXXX"
]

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
	"    w  ww   ww  ww     w        r   r            "
]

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
	["disposaloutlet", 528, 1552, false]
]

## Map an original MAP cell of one part to its new grid cell
## (mirror, then rotate clockwise, then translate).
static func transform_cell(letter: String, cx: int, cy: int) -> Vector2i:
	var b: Rect2i = PART_BBOX[letter]
	var t: Array = PART_TRANSFORMS[letter]
	var rx: int = cx - b.position.x
	var ry: int = cy - b.position.y
	if t[0]:
		rx = b.size.x - 1 - rx
	var nx: int
	var ny: int
	match int(t[1]):
		0:
			nx = rx
			ny = ry
		1:
			nx = b.size.y - 1 - ry
			ny = rx
		2:
			nx = b.size.x - 1 - rx
			ny = b.size.y - 1 - ry
		_:
			nx = ry
			ny = b.size.x - 1 - rx
	return Vector2i(nx + int(t[2]), ny + int(t[3]))

## Map an original Lab-local point of one part to the new local
## frame (the same rigid transform, in continuous coordinates — so
## a prop moves exactly with its part's cells).
static func transform_point(letter: String, p: Vector2) -> Vector2:
	var b: Rect2i = PART_BBOX[letter]
	var t: Array = PART_TRANSFORMS[letter]
	var w: float = b.size.x * CELL
	var h: float = b.size.y * CELL
	var ox: float = p.x - b.position.x * CELL
	var oy: float = p.y - b.position.y * CELL
	if t[0]:
		ox = w - ox
	var nx: float
	var ny: float
	match int(t[1]):
		0:
			nx = ox
			ny = oy
		1:
			nx = h - oy
			ny = ox
		2:
			nx = w - ox
			ny = h - oy
		_:
			nx = oy
			ny = w - ox
	return Vector2(nx + int(t[2]) * CELL, ny + int(t[3]) * CELL)

## Rotate a grid direction by one part's transform (mirror, then
## the same clockwise rotation as the cells).
static func _rot_dir(letter: String, d: Vector2i) -> Vector2i:
	var t: Array = PART_TRANSFORMS[letter]
	var dx: int = d.x
	var dy: int = d.y
	if t[0]:
		dx = -dx
	for i in int(t[1]):
		var ndx: int = -dy
		dy = dx
		dx = ndx
	return Vector2i(dx, dy)

## Map a Lab-local point to Orion world coordinates.
static func to_world(p: Vector2) -> Vector2:
	return LAB_ORIGIN + (p - BLOCK_LOCAL_ORIGIN) * LAB_SCALE

## Map a Lab-local rect to Orion world coordinates.
static func to_world_rect(r: Rect2) -> Rect2:
	return Rect2(to_world(r.position), r.size * LAB_SCALE)

## All cells of one letter, as NEW grid coords.
static func part_cells(letter: String) -> Array:
	var out: Array = []
	for y in range(52):
		for x in range(49):
			if (MAP[y] as String)[x] == letter:
				out.append(transform_cell(letter, x, y))
	return out

## Original MAP cell a new grid cell's floor art comes from (the
## floor sprite is cut from floor_lab.png at the ORIGINAL cell,
## so a moved part keeps its own floor art). Built once, cached.
static var _cell_source_cache := {}

static func cell_source(cell: Vector2i) -> Vector2i:
	if _cell_source_cache.is_empty():
		for letter in LAB_PARTS:
			for y in range(52):
				for x in range(49):
					if (MAP[y] as String)[x] == letter:
						_cell_source_cache[transform_cell(letter, x, y)] = Vector2i(x, y)
	return _cell_source_cache[cell]

## '#' cells that border a placed part, in NEW grid coords. A wall
## cell is found from each original part cell's '#' neighbour,
## mapped through that part's transform; a wall that lands on a
## placed floor cell is an internal seam between two touching parts
## and is dropped. If two parts' walls coincide on one cell, the
## first part in LAB_PARTS order wins its WALLTYPE. Door-gap cells
## (DOOR_GAP_CELLS) never become walls.
## Returns a Dictionary: new wall cell -> original wall cell.
## Built once, cached (derived from const data only).
static var _wall_map_cache := {}

static func _transformed_wall_map() -> Dictionary:
	if not _wall_map_cache.is_empty():
		return _wall_map_cache
	var placed := {}
	for letter in LAB_PARTS:
		for c in part_cells(letter):
			placed[c] = true
	var out := {}
	for letter in LAB_PARTS:
		for y in range(52):
			for x in range(49):
				if (MAP[y] as String)[x] != letter:
					continue
				var nc: Vector2i = transform_cell(letter, x, y)
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx < 0 or ny < 0 or nx >= 49 or ny >= 52:
						continue
					if (MAP[ny] as String)[nx] != "#":
						continue
					var rd: Vector2i = _rot_dir(letter, d)
					var nw := Vector2i(nc.x + rd.x, nc.y + rd.y)
					if placed.has(nw):
						continue
					if DOOR_GAP_CELLS.has(nw):
						continue
					if not out.has(nw):
						out[nw] = Vector2i(nx, ny)
	_wall_map_cache = out
	return out

static func perimeter_wall_cells() -> Array:
	return _transformed_wall_map().keys()

## Perimeter wall cells merged into rects (same-char horizontal
## runs, then vertical merges — the same rule as the source
## room's wall_rects(), restricted to the perimeter set).
## Returns local-px rects.
static func perimeter_wall_rects() -> Array[Rect2]:
	var cells: Array = perimeter_wall_cells()
	var in_set := {}
	for c in cells:
		in_set[c] = true
	var runs: Array = []
	# The wall set extends past BLOCK_BOUNDS where a placed part
	# touches the grid edge (its outer wall lands at x=-1, x=53
	# or y=-1); iterate the wall set's own bbox, not the block's.
	var min_x := 0
	var max_x := 0
	var min_y := 0
	var max_y := 0
	for c in cells:
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		min_y = mini(min_y, c.y)
		max_y = maxi(max_y, c.y)
	for y in range(min_y, max_y + 1):
		var x := min_x
		while x <= max_x:
			if in_set.has(Vector2i(x, y)):
				var x0 := x
				while x <= max_x and in_set.has(Vector2i(x, y)):
					x += 1
				runs.append([x0, y, x - x0, 1])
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
				if a[0] == b[0] and a[2] == b[2] and a[1] + a[3] == b[1]:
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

## SS13 wall smoothing junction for a wall cell (the SOURCE room's
## rule: cardinal bits N=1 S=2 E=4 W=8, diagonal bits NE=16 SE=32
## SW=64 NW=128, a diagonal bit only when both adjacent cardinals
## are walls) — computed on the TRANSFORMED wall layout, not the
## original MAP.
static func wall_junction(cx: int, cy: int) -> int:
	var walls: Dictionary = _transformed_wall_map()
	var n: bool = walls.has(Vector2i(cx, cy - 1))
	var s: bool = walls.has(Vector2i(cx, cy + 1))
	var e: bool = walls.has(Vector2i(cx + 1, cy))
	var w: bool = walls.has(Vector2i(cx - 1, cy))
	var j := 0
	if n:
		j |= 1
	if s:
		j |= 2
	if e:
		j |= 4
	if w:
		j |= 8
	if n and e and walls.has(Vector2i(cx + 1, cy - 1)):
		j |= 16
	if s and e and walls.has(Vector2i(cx + 1, cy + 1)):
		j |= 32
	if s and w and walls.has(Vector2i(cx - 1, cy + 1)):
		j |= 64
	if n and w and walls.has(Vector2i(cx - 1, cy - 1)):
		j |= 128
	return j

## Wall-sheet row for a wall cell. The plain/reinforced kind comes
## from the ORIGINAL wall cell's WALLTYPE char (see
## _transformed_wall_map). Falls back to the cardinal-only junction
## (and then to row 14) when a rearranged junction has no art —
## the source sheet only draws junctions 0-14, 38, 74 (plain) and
## 0-15, 23, 38, 75, 141 (reinforced).
static func wall_sheet_row(cx: int, cy: int) -> int:
	var j: int = wall_junction(cx, cy)
	var orig: Vector2i = _transformed_wall_map()[Vector2i(cx, cy)]
	var kind: String = (WALLTYPE[orig.y] as String)[orig.x]
	var key: String = kind + str(j)
	if WALL_SHEET_ROWS.has(key):
		return WALL_SHEET_ROWS[key]
	var card: String = kind + str(j & 15)
	if WALL_SHEET_ROWS.has(card):
		return WALL_SHEET_ROWS[card]
	return WALL_SHEET_ROWS["w14"] if kind == "w" else WALL_SHEET_ROWS["r14"]

## PROPS rows whose centre cell is one of the seventeen placed parts.
static func lab_props() -> Array:
	var out: Array = []
	for row in PROPS:
		var cx: int = int(row[1]) / CELL
		var cy: int = int(row[2]) / CELL
		if (MAP[cy] as String)[cx] in LAB_PARTS:
			out.append(row)
	return out

## PROPS rows whose centre cell is one part.
static func part_props(letter: String) -> Array:
	var out: Array = []
	for row in PROPS:
		var cx: int = int(row[1]) / CELL
		var cy: int = int(row[2]) / CELL
		if (MAP[cy] as String)[cx] == letter:
			out.append(row)
	return out

## The part letter a PROPS row belongs to (by its centre cell).
static func prop_part(row: Array) -> String:
	var cx: int = int(row[1]) / CELL
	var cy: int = int(row[2]) / CELL
	return (MAP[cy] as String)[cx]
