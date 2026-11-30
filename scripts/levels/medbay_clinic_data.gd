extends RefCounted
## Medbay clinic block — data extracted from the Medbay zip (2026-11-30),
## rearranged 2026-11-30 (v2: surgery added, protrusion fixed).
##
## Source: the user-forwarded package LastSignal-Medbay.zip
## (md5 a48ce35df7973f827daf9a049668ee8c), file
## scripts/levels/rooms/medbay/medbay.gd — byte-identical to
## origin/room-4-medbay @ 740bfd2. MAP / WALLTYPE / PROPS below are
## copied VERBATIM by scripts (never hand-typed); see
## ~/workspace/your_files/medbay-orion-map/work/extract_medbay.py.
## Verification: MAP 41 rows x 53 cols; per-letter cell counts
## W110 L41 A22 T70 C98 P35 V93 G37 Y21 S22 O30 B23 Q16 N113
## corridor 898, wall 508, void 36; PROPS 195 rows.
##
## TWELVE of the fourteen letter areas are placed on the Orion
## map's clinic (CLINIC_PARTS): lobby, central hall, treatment,
## chemistry, pharmacy, morgue, surgery, storage, rest, rear,
## cryo, psychology. The other two areas (N maintenance, V
## virology) are NOT part of this block: N's MAP bbox is 49x36
## against the 38x27 grid — geometrically impossible in every
## orientation — and V (93 cells) has no solid patch (best overlap
## 77/93). "Maintenance-morgue" is not a distinct room: the DMM
## generator maps both maintenance/medical/central and
## maintenance/medical/morgue to 'N', so it is blocked with N.
## Absolute room separation: this file holds data only — no code is
## imported from scripts/levels/rooms/medbay/ or
## scenes/levels/rooms/medbay/. The wall-junction / merge helpers
## below are re-implemented here (same rules as the source room)
## so the level never touches it.
##
## v2 arrangement (2026-11-30): each part is placed as ONE RIGID
## unit — rotate 0/90/180/270, mirror, reposition (PART_TRANSFORMS)
## — its internal cell layout and props move together, never
## redrawn. Scale stays 0.60 (cell = 19.2 world px). Verified
## against the ship polygons in ship_map_data.gd by a rasterized
## search: 413/413 placed cells walkable (v1: 372/391), 0 cells
## outside the clinic's real walkable shape. Deleted cells: 0 —
## the new rule allows deleting EMPTY protruding cells, but the
## search found a full fit, so nothing was deleted; in particular
## the 3 item-bearing v1 protruding cells (pharmacy (19,4)
## chair_office, (19,5) reagentgrinder; morgue (42,5)
## smartfridge_organ) are all kept, inside the shape now.
##
## RECOVERY (v2 resolution — no room invented): the DMM has NO
## recovery area. gen_medbay_data.py:51 maps
## /area/station/medical/treatment_center -> 'T', and there is no
## /area/station/medical/recovery in medbay_boxstation_crop.dmm or
## medbay_summary.json (the only "recovery" string in either is a
## fireaxe cabinet, /obj/structure/fireaxecabinet/jawsofrecovery).
## The ONLY thing ever called "recovery" is letter T:
## medbay.gd header lines 19 and 125 say "T recovery". T is
## already placed (part #3), so it is relabelled "مرکز درمان
## (ریکاوری)" below — no second room, no duplicate. The user's
## "11" numbering (surgery 4/11, recovery 6/11) most plausibly
## comes from an 11-shot part series (04_surgery, 06_recovery);
## that script (shot_medbay_parts.gd) was NOT found in the zip or
## on origin/room-4-medbay, so the numbering is recorded as the
## user gave it, unverified against that script.
##
## v3 arrangement (2026-11-30): five more parts added as rigid
## units on the same grid (scale 0.60, origin unchanged):
## O storage [false,2,2,8], B rest [true,2,18,17], A rear
## [false,2,28,5], Y cryo [true,3,3,2], Q psychology [true,1,15,17].
## 112 new cells, 36 shared floor edges with the v2 block, 0 cells
## outside the walkable mask, 0 deleted cells (all five fit on
## empty cells only). 525/797 walkable cells used; 272 empty
## walkable cells remain. The brief's "917 walkable" does NOT
## reproduce — the test's own rule (centre-point ray-cast +
## corridor-band exclusion) gives 797 (ray-only 860); 917 is
## recorded as unverified/wrong in PROGRESS.md.
##
## SURGERY (v2, part #4 in the user's 11-list): letter S, 22 cells
## (MAP cols 42-48, rows 10-13). Evidence it is one room:
## medbay.gd header "S surgery"; gen_medbay_data.py lines 60-61
## map BOTH /area/station/medical/surgery and
## /area/station/medical/surgery/fore to 'S' — surgery-fore is the
## eastern part of the same letter region, not a separate room.
## S holds 16 props (11 solid, 5 decor), including 2 operating
## tables (optable) and operating computers (monitor_operating).
## NOTE on numbers: the earlier confirmed 16-part list numbers
## CHEMISTRY 4 (and morgue 9); the user's newer 11-list numbers
## SURGERY 4. The two lists disagree; both 4s are kept below as
## given. They are labels, not unique ids.

const CELL := 32
## The twelve placed parts, in the user's numbered order (the five
## v3 parts carry no number: their numbers in the user's lists are
## unknown, so they are left unnumbered in PART_NUMBERS below).
const CLINIC_PARTS := ["L", "W", "T", "C", "P", "G", "S", "O", "B", "A", "Y", "Q"]
## Persian names (the user's own part names). T carries both names:
## the DMM calls it treatment_center, the room code calls it recovery.
const PART_NAMES := {"L": "لابی", "W": "تالار مرکزی", "T": "مرکز درمان (ریکاوری)", "C": "شیمی", "P": "داروخانه", "G": "سردخانه", "S": "جراحی", "O": "انبار", "B": "استراحت", "A": "عقبی", "Y": "انجمادی", "Q": "روان‌شناسی"}
## The user's part numbers (see the header note: chemistry and
## surgery are BOTH 4 — the 16-part list and the 11-part list
## disagree, and both numbers are kept as given). O, B, A, Y, Q
## have NO number here: their numbers in the user's lists are
## unknown and are not invented.
const PART_NUMBERS := {"L": 1, "W": 2, "T": 3, "C": 4, "P": 5, "G": 9, "S": 4}
## Original MAP bbox of each part, in MAP cells: Rect2i(x0, y0, w, h).
const PART_BBOX := {"L": Rect2i(25, 2, 7, 7), "W": Rect2i(18, 8, 32, 13), "T": Rect2i(27, 12, 11, 8), "C": Rect2i(18, 12, 9, 13), "P": Rect2i(18, 3, 7, 7), "G": Rect2i(41, 3, 8, 6), "S": Rect2i(42, 10, 7, 4), "O": Rect2i(42, 16, 7, 5), "B": Rect2i(45, 22, 5, 7), "A": Rect2i(38, 21, 7, 5), "Y": Rect2i(32, 20, 6, 4), "Q": Rect2i(35, 24, 5, 4)}
## Per-part rigid transform: [flip_h (bool), rot_cw_90 (0-3),
## tx, ty] — mirror first, then rotate clockwise, then translate
## by (tx, ty) grid cells. (v2: solution #0 of a rasterized search
## over this grid at scale 0.60; v3: the five new transforms from
## the verified Job 3 placement plan — see PROGRESS.md.)
const PART_TRANSFORMS := {"L": [false, 0, 7, 0], "W": [true, 0, 0, 7], "T": [false, 2, 22, 19], "C": [false, 1, 25, 10], "P": [false, 3, 12, 11], "G": [true, 0, 18, 11], "S": [true, 0, 2, 15], "O": [false, 2, 2, 8], "B": [true, 2, 18, 17], "A": [false, 2, 28, 5], "Y": [true, 3, 3, 2], "Q": [true, 1, 15, 17]}
## Union bbox of the twelve transformed parts, in grid cells:
## cols 0-37, rows 0-26.
const BLOCK_BOUNDS := Rect2i(0, 0, 38, 27)
## Top-left of the grid in Medbay local px (the grid IS the local
## frame now: local px = grid cell * 32).
const BLOCK_LOCAL_ORIGIN := Vector2(0, 0)
## Block size in Medbay local px: 1216 x 864.
const BLOCK_LOCAL_SIZE := Vector2(1216, 864)
## Placement on the Orion map (world px; verified against
## ship_map_data.gd by a rasterized search): scale 0.60, origin
## (1052.4, 1248) = world position of grid (0, 0). Block world
## rect: (1052.4, 1248) - (1782, 1766.4), 729.6 x 518.4. A grid
## cell is 19.2 world px, so the north door gap (world x1206-1302)
## is exactly grid cols 8-12, and the lobby's top row sits on
## them (100% coverage, top edge y1248 = the door's bottom edge).
## 525/525 placed cells are inside the clinic's real walkable
## shape; both door gaps stay clear of block walls (verified by
## test_medbay_clinic.gd).
const MEDBAY_SCALE := 0.6
const MEDBAY_ORIGIN := Vector2(1052.4, 1248)

## Sprite file per prop key actually used by the twelve parts
## (30 keys; full PROPS table uses 42 keys).
const PROP_TEXTURES := {"bed_emerg": "res://assets/sprites/medbay/bed_emerg.png", "chair": "res://assets/sprites/medbay/chair.png", "chair_office": "res://assets/sprites/medbay/chair_office.png", "chem_dispenser": "res://assets/sprites/medbay/chem_dispenser.png", "chem_heater": "res://assets/sprites/medbay/chem_heater.png", "chem_master": "res://assets/sprites/medbay/chem_master.png", "cryo_cell": "res://assets/sprites/medbay/cryo_cell.png", "defib_unit": "res://assets/sprites/medbay/defib_unit.png", "iv_drip": "res://assets/sprites/medbay/iv_drip.png", "locker_blue": "res://assets/sprites/medbay/locker_blue.png", "locker_cabinet": "res://assets/sprites/medbay/locker_cabinet.png", "locker_chem": "res://assets/sprites/medbay/locker_chem.png", "locker_paramed": "res://assets/sprites/medbay/locker_paramed.png", "locker_secure": "res://assets/sprites/medbay/locker_secure.png", "monitor_operating": "res://assets/sprites/medbay/monitor_operating.png", "monitor_vitals": "res://assets/sprites/medbay/monitor_vitals.png", "morgue_container": "res://assets/sprites/medbay/morgue_container.png", "optable": "res://assets/sprites/medbay/optable.png", "reagentgrinder": "res://assets/sprites/medbay/reagentgrinder.png", "shower": "res://assets/sprites/medbay/shower.png", "sink": "res://assets/sprites/medbay/sink.png", "smartfridge": "res://assets/sprites/medbay/smartfridge.png", "smartfridge_organ": "res://assets/sprites/medbay/smartfridge_organ.png", "sofa": "res://assets/sprites/medbay/sofa.png", "sofa_right": "res://assets/sprites/medbay/sofa_right.png", "stasis": "res://assets/sprites/medbay/stasis.png", "table": "res://assets/sprites/medbay/table.png", "table_glass": "res://assets/sprites/medbay/table_glass.png", "table_reinforced": "res://assets/sprites/medbay/table_reinforced.png", "toilet": "res://assets/sprites/medbay/toilet.png"}

const MAP := [
	".....#........#......................................",
	".....#........#......................................",
	"######........#...########LLLLL###################N##",
	"..............#...P..PP.PLLLLLLL#....#...#GG#GGGG#N..",
	".#####........#....PPPPPPLLLLLLL.....#...#GGGGGG.#N#.",
	"...#.##.......#...PPPPPPPLLLLLLL.........#G.GGGG##N#.",
	"...#..##.####.#...#PPPPPPLLLLLL.#....#...#GGGGGG#NN#.",
	"...#........#.#...#PPPPP#LLLLLLL#....#####GGGGGG#NN#.",
	"...#......#.#.#...#PPPP.##WW#.LL#WWWWWWWWGGGGGGGGNN##",
	".###......#.#.#...##PP.P#WWW##W##WWWWWWWW#########N#.",
	"...##########.#...WWWWWWWWWWWWWWWWWWWWWWW#SSSSSSS#N#.",
	"....#X#.......#...WWWWWWWWW.WWWWWWWWW#WWW#SSSSSSS#N#.",
	"....#X#...........##CC###CC###TTTTT###WWW#SSSSSS.#N##",
	"....#X#.......#...#.CCCCCCC#TTTTTTTTT#WWW##S###S##..#",
	"...##.#.......#...CCCCCCCCC#TTTTTTTTTTWWWWWWWWWWWW...",
	"..##..#########...CCCCCCCCCTTTTTTTTTTTWWWWWWWWWWW#..#",
	"..................CCCCCCCCC.TTTTTTTTTTWWW#OOOOOO##.##",
	"..................CCCCCCCCCTTTTTTTTTTTWWW#OOOOOO#...#",
	"..................#CCCCCCCC#TTT.TTTTT#WWW#OOOOOOO...#",
	"..#####.#####N#...#CCCCCCCC#TTT#TTT###WWW#OOOOOO#..##",
	"..#........NNN#####CCCCCCCC.....YYY.YYWWW#OO.OOO#..#.",
	"..#.......##NNNNNNNCCCCCCCC.....YYYYY#AAA#########.#.",
	"..#.......#NNNNNNN#CCCCCCCC.....YYYYYYAAAAAAA#.BB#.#.",
	"..######N##NNNNNNN#CCCCCCCC#...#YYYYY#AAAAAAABBBB#.##",
	"..NNNNNNNNNNNNNNNN#C##C##C############Q##.AA##BBB#.#.",
	"..########NNNNNNNNNNNNNNNNNNNNNNNN#QQQQQ#AAA#BBBBB.#.",
	"...#.....#####N##################N#QQQQQ##V##BBBB#.#.",
	"...#.....#..............#XXXXXXX#N#QQQQQ#VV.##B###...",
	"...#.....#...............X#####X#N#######VVV#BBBB#.#.",
	".........#...............X#...#XNNN#V.VV#VVV######.#.",
	".........................X....#XNNN#VVVV##V##VVVV#.##",
	".........................X#...#XNNN#VVV##.VVVVVVV#.#.",
	".........#...............X#####X#N##VVVVVVVV#VVVV#.#.",
	"...###...#...............X#...#X#NN#####VVVV.VVVV#.##",
	"...#.....................X....#XNNNNNN#VVVVVVVVVV#.#.",
	"...#.....#...............X#...#X####NN#VVVVVVVVVV#.#.",
	"...#...#####...#.........X#####XNNNNNN#VVVVVVVVVV#.#.",
	"..###.##...#...#.........X#...#X#NN##N#VVVVVVVVVV#.#.",
	".......#...#...#.........X....#X#.....##VV########.#.",
	"...........#...#.........X#...#X...#...####...#....#.",
	"..#........#...#.........X#####X...#......#...#....#.",
]

const WALLTYPE := [
	"     r        r                                      ",
	"     r        r                                      ",
	"rrrrrr        r   wwwwwwww     wwwwwwwwwwwwwwwwwww ww",
	"              r                 w    w   w  w    w   ",
	" rrrrr        r                      w   w       w w ",
	"   r rr       r                          w      ww w ",
	"   r  rr rrrr r   w             w    w   w      w  w ",
	"   r        w w   w     w       w    wwwww      w  w ",
	"   r      w w w   w     ww  w   w                  rw",
	" rrr      w w w   ww    w   ww ww        wwwwwwwww r ",
	"   rrrrrrrrrr r                          w       w r ",
	"    w w       r                      w   w       w r ",
	"    w w           rr  rrr  www     www   w       w rr",
	"    w w       r   r        r         w   ww www ww  r",
	"   ww w       r            r                         ",
	"  ww  rrrrrrrrr                                  w  r",
	"                                         w      ww wr",
	"                                         w      r   r",
	"                  r        r         w   w          r",
	"  wwwww wwwww w   r        r   r   www   w      r  rr",
	"  w           wwwwr                      w      r  r ",
	"  w       ww                         w   wwwwwwwww r ",
	"  w       w       r                          w   w r ",
	"  wwwwww ww       r        r   r     w           w rr",
	"                  r rr rr rrrrrrwwwwww ww   ww   w r ",
	"  wrrrrrrr                        w     w   w      r ",
	"   r     rrrrr rrrrrrrrrrwwwwwwww w     ww ww    w r ",
	"   r     w              r       w w     r   rw www   ",
	"   r     w                rrrrr w wrrrrrr   r    w r ",
	"         w                r   r    r    r   rrrrrr r ",
	"                              r    r    rr rr    r rr",
	"                          r   r    r   wr        r r ",
	"         w                rrrrr w wr        r    r r ",
	"   rww   w                r   r w  rrrrw         r rw",
	"   r                          r       r          r r ",
	"   r     w                r   r wwww  r          r r ",
	"   r   rrrrr   w          rrrrr       r          r r ",
	"  wrr rr   r   w          r   r w  ww r          r r ",
	"       w   r   w              r w     rr  rrrrrrrr r ",
	"           r   w          r   r    w   rrrr   w    r ",
	"  w        r   w          rrrrr    w      w   w    r ",
]

const PROPS := [
	["chair_comfy", 304, 16, false],
	["chair_comfy", 368, 16, false],
	["table", 144, 48, true],
	["chair", 240, 48, false],
	["chair_shuttle", 272, 112, false],
	["chem_heater", 720, 112, true],
	["table", 816, 112, true],
	["chair", 848, 112, false],
	["chair", 880, 112, false],
	["table_glass", 1136, 112, true],
	["bed_double", 1296, 112, true],
	["table_reinforced", 1360, 112, true],
	["monitor_operating", 1392, 112, true],
	["morgue_container", 1488, 112, true],
	["morgue_container", 1520, 112, true],
	["morgue_container", 1552, 112, true],
	["chair_office_dark", 240, 144, false],
	["table_reinforced", 592, 144, true],
	["chair_office", 624, 144, false],
	["chair_office", 752, 144, false],
	["table_reinforced", 784, 144, true],
	["chair_office", 1104, 144, false],
	["table_glass", 1136, 144, true],
	["chair_office", 1168, 144, false],
	["chair_comfy_teal", 1232, 144, false],
	["optable", 1360, 144, true],
	["table_reinforced", 1424, 144, true],
	["reagentgrinder", 624, 176, true],
	["chem_dispenser", 752, 176, true],
	["smartfridge", 784, 176, true],
	["smartfridge_organ", 1360, 176, true],
	["bed_double", 144, 208, true],
	["locker_chem", 624, 208, true],
	["table_reinforced", 912, 208, true],
	["table_reinforced", 944, 208, true],
	["table_reinforced", 976, 208, true],
	["table_reinforced", 1008, 208, true],
	["locker_cmo", 1296, 208, true],
	["sink", 368, 240, false],
	["chem_heater", 752, 240, true],
	["table_reinforced", 912, 240, true],
	["chair_office", 944, 240, false],
	["chair_office", 1008, 240, false],
	["iv_drip", 1360, 240, false],
	["bed_emerg", 1360, 240, true],
	["morgue_container", 1424, 240, true],
	["morgue_container", 1456, 240, true],
	["morgue_container", 1488, 240, true],
	["morgue_container", 1520, 240, true],
	["chair_comfy", 176, 272, false],
	["toilet", 368, 272, false],
	["chem_master", 688, 272, true],
	["chair_office", 720, 272, false],
	["chem_dispenser", 752, 272, true],
	["table_glass", 1072, 272, true],
	["locker_cap", 272, 304, true],
	["shower", 368, 304, false],
	["smartfridge", 688, 304, true],
	["table_reinforced", 720, 304, true],
	["iv_drip", 816, 304, false],
	["sink", 1072, 304, false],
	["morgue_container", 1680, 304, true],
	["iv_drip", 1296, 336, false],
	["monitor_operating", 1360, 336, true],
	["monitor_vitals", 1360, 336, true],
	["defib_unit", 1392, 336, false],
	["optable", 1392, 336, true],
	["locker_blue", 1424, 336, true],
	["locker_blue", 1488, 336, true],
	["optable", 1520, 336, true],
	["defib_unit", 1520, 336, false],
	["monitor_operating", 1552, 336, true],
	["monitor_vitals", 1552, 336, true],
	["table", 112, 368, true],
	["table", 240, 368, true],
	["table", 272, 368, true],
	["table_glass", 1360, 368, true],
	["iv_drip", 1424, 368, false],
	["iv_drip", 1488, 368, false],
	["table_glass", 1552, 368, true],
	["table", 112, 400, true],
	["chair_stool", 272, 400, false],
	["sink", 1360, 400, false],
	["smartfridge_organ", 1456, 400, true],
	["table_glass", 688, 432, true],
	["chem_master", 784, 432, true],
	["chem_dispenser", 816, 432, true],
	["chem_heater", 848, 432, true],
	["monitor_vitals", 912, 432, true],
	["table_glass", 912, 432, true],
	["defib_unit", 944, 432, false],
	["stasis", 944, 432, true],
	["iv_drip", 976, 432, false],
	["iv_drip", 1104, 432, false],
	["defib_unit", 1136, 432, false],
	["stasis", 1136, 432, true],
	["monitor_vitals", 1168, 432, true],
	["table_glass", 1168, 432, true],
	["table_glass", 1296, 432, true],
	["chair_office", 816, 464, false],
	["table_glass", 912, 464, true],
	["table_glass", 1168, 464, true],
	["table_glass", 784, 496, true],
	["table_glass", 816, 496, true],
	["table_glass", 848, 496, true],
	["reagentgrinder", 848, 496, true],
	["smartfridge", 880, 496, true],
	["shower", 1008, 496, false],
	["shower", 1072, 496, false],
	["chair_office", 848, 528, false],
	["table_reinforced", 880, 528, true],
	["table_glass", 1168, 560, true],
	["locker_paramed", 1360, 560, true],
	["table_reinforced", 1424, 560, true],
	["table", 1520, 560, true],
	["iv_drip", 976, 592, false],
	["iv_drip", 1104, 592, false],
	["defib_unit", 1136, 592, false],
	["table_glass", 1168, 592, true],
	["locker_blue", 1360, 592, true],
	["table_glass", 1360, 624, true],
	["table_glass", 1520, 624, true],
	["table_reinforced", 912, 656, true],
	["table_reinforced", 944, 656, true],
	["locker_blue", 976, 656, true],
	["cryo_cell", 1104, 656, true],
	["cryo_cell", 1168, 656, true],
	["table_glass", 1360, 656, true],
	["table_glass", 1520, 656, true],
	["chair_stool", 144, 688, false],
	["table", 112, 720, true],
	["table", 144, 720, true],
	["table_reinforced", 912, 720, true],
	["chair_office", 944, 720, false],
	["table", 1392, 720, true],
	["table", 1424, 720, true],
	["table_glass", 1520, 720, true],
	["table_glass", 1552, 720, true],
	["table_reinforced", 912, 752, true],
	["locker_secure", 1040, 752, true],
	["table_glass", 1552, 752, true],
	["sofa_right", 1168, 816, false],
	["sofa", 1200, 816, false],
	["sofa", 1520, 848, false],
	["sofa_right", 1552, 848, false],
	["chair_office", 1168, 880, false],
	["locker_cabinet", 1264, 880, true],
	["shower", 1328, 912, false],
	["toilet", 1456, 912, false],
	["sink", 1520, 912, false],
	["shower", 1552, 912, false],
	["chair_stool", 1104, 944, false],
	["bed", 1264, 944, true],
	["sink", 1328, 944, false],
	["table", 1104, 976, true],
	["table", 1168, 976, true],
	["chair_stool", 1200, 976, false],
	["table_reinforced", 112, 1008, true],
	["chair", 144, 1008, false],
	["chair_office_dark", 240, 1008, false],
	["table", 336, 1008, true],
	["chair_stool", 1104, 1008, false],
	["table", 1168, 1008, true],
	["table", 144, 1040, true],
	["table", 176, 1040, true],
	["table", 336, 1040, true],
	["table", 1168, 1040, true],
	["reagentgrinder", 1168, 1040, true],
	["table", 336, 1072, true],
	["sink", 1296, 1072, false],
	["smartfridge", 1264, 1104, true],
	["chair_stool", 1328, 1104, false],
	["chair_stool", 1200, 1136, false],
	["table", 1360, 1136, true],
	["table_glass", 1264, 1168, true],
	["chair_office", 1328, 1168, false],
	["bed", 1456, 1168, true],
	["bed", 1552, 1168, true],
	["locker_eng_secure", 304, 1200, true],
	["shower", 400, 1200, false],
	["locker_atmos", 464, 1200, true],
	["table_glass", 1264, 1200, true],
	["locker_atmos", 464, 1232, true],
	["table", 528, 1232, true],
	["locker_med", 1328, 1232, true],
	["table_reinforced", 80, 1264, true],
	["chair", 112, 1264, false],
	["chair_office_dark", 304, 1264, false],
	["shower", 400, 1264, false],
	["locker_atmos", 464, 1264, true],
	["table", 528, 1264, true],
	["table", 208, 1296, true],
	["table", 272, 1296, true],
	["table", 304, 1296, true],
	["table", 336, 1296, true],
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

## Map an original Medbay-local point of one part to the new local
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

## Map a Medbay-local point to Orion world coordinates.
static func to_world(p: Vector2) -> Vector2:
	return MEDBAY_ORIGIN + (p - BLOCK_LOCAL_ORIGIN) * MEDBAY_SCALE

## Map a Medbay-local rect to Orion world coordinates.
static func to_world_rect(r: Rect2) -> Rect2:
	return Rect2(to_world(r.position), r.size * MEDBAY_SCALE)

## All cells of one letter, as NEW grid coords.
static func part_cells(letter: String) -> Array:
	var out: Array = []
	for y in range(41):
		for x in range(53):
			if (MAP[y] as String)[x] == letter:
				out.append(transform_cell(letter, x, y))
	return out

## Original MAP cell a new grid cell's floor art comes from (the
## floor sprite is cut from floor_medbay.png at the ORIGINAL cell,
## so a moved part keeps its own floor art). Built once, cached.
static var _cell_source_cache := {}

static func cell_source(cell: Vector2i) -> Vector2i:
	if _cell_source_cache.is_empty():
		for letter in CLINIC_PARTS:
			for y in range(41):
				for x in range(53):
					if (MAP[y] as String)[x] == letter:
						_cell_source_cache[transform_cell(letter, x, y)] = Vector2i(x, y)
	return _cell_source_cache[cell]

## '#' cells that border a placed part, in NEW grid coords. A wall
## cell is found from each original part cell's '#' neighbour,
## mapped through that part's transform; a wall that lands on a
## placed floor cell is an internal seam between two touching parts
## and is dropped. If two parts' walls coincide on one cell, the
## first part in CLINIC_PARTS order wins its WALLTYPE (only 3 cells
## differ: the G-C seam at grid (25,12), (25,13), (25,15), where
## chemistry's reinforced 'r' beats the morgue's plain 'w').
## Returns a Dictionary: new wall cell -> original wall cell.
## Built once, cached (derived from const data only).
static var _wall_map_cache := {}

static func _transformed_wall_map() -> Dictionary:
	if not _wall_map_cache.is_empty():
		return _wall_map_cache
	var placed := {}
	for letter in CLINIC_PARTS:
		for c in part_cells(letter):
			placed[c] = true
	var out := {}
	for letter in CLINIC_PARTS:
		for y in range(41):
			for x in range(53):
				if (MAP[y] as String)[x] != letter:
					continue
				var nc: Vector2i = transform_cell(letter, x, y)
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx < 0 or ny < 0 or nx >= 53 or ny >= 41:
						continue
					if (MAP[ny] as String)[nx] != "#":
						continue
					var rd: Vector2i = _rot_dir(letter, d)
					var nw := Vector2i(nc.x + rd.x, nc.y + rd.y)
					if placed.has(nw):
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
	for y in range(BLOCK_BOUNDS.end.y):
		var x := 0
		while x < BLOCK_BOUNDS.end.x:
			if in_set.has(Vector2i(x, y)):
				var x0 := x
				while x < BLOCK_BOUNDS.end.x and in_set.has(Vector2i(x, y)):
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

## SS13 wall smoothing junction for a wall cell (same rule as the
## source room: cardinal bits N=1 S=2 E=4 W=8, diagonal bits only
## when both adjacent cardinals are walls; only 0-14 occur) —
## computed on the TRANSFORMED wall layout, not the original MAP.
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
	if n and w and walls.has(Vector2i(cx - 1, cy - 1)):
		j |= 32
	if s and e and walls.has(Vector2i(cx + 1, cy + 1)):
		j |= 64
	if s and w and walls.has(Vector2i(cx - 1, cy + 1)):
		j |= 128
	return j

## Wall-sheet row for a wall cell: 0-14 plain wall, 15-29 reinforced.
## The plain/reinforced kind comes from the ORIGINAL wall cell's
## WALLTYPE char (see _transformed_wall_map).
static func wall_sheet_row(cx: int, cy: int) -> int:
	var j: int = wall_junction(cx, cy)
	var orig: Vector2i = _transformed_wall_map()[Vector2i(cx, cy)]
	if (WALLTYPE[orig.y] as String)[orig.x] == "w":
		return j
	return 15 + j

## PROPS rows whose centre cell is one of the twelve placed parts.
static func clinic_props() -> Array:
	var out: Array = []
	for row in PROPS:
		var cx: int = int(row[1]) / CELL
		var cy: int = int(row[2]) / CELL
		if (MAP[cy] as String)[cx] in CLINIC_PARTS:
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
