extends RefCounted
## Medbay clinic block — data extracted from the Medbay zip (2026-11-30).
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
## ONLY SIX of the fourteen letter areas are placed on the Orion
## map's clinic (CLINIC_PARTS): lobby, central hall, treatment,
## chemistry, pharmacy, morgue. The other eight areas (A B N O Q S
## V Y) and the corridor are NOT part of this block. Absolute room
## separation: this file holds data only — no code is imported from
## scripts/levels/rooms/medbay/ or scenes/levels/rooms/medbay/.
## The wall-junction / merge helpers below are re-implemented here
## (same rules as the source room) so the level never touches it.

const CELL := 32
## The six placed parts, in the user's numbered order.
const CLINIC_PARTS := ["L", "W", "T", "C", "P", "G"]
## Persian names (the user's own part names).
const PART_NAMES := {"L": "لابی", "W": "تالار مرکزی", "T": "مرکز درمان", "C": "شیمی", "P": "داروخانه", "G": "سردخانه"}
## The user's part numbers (1 lobby, 2 central, 3 treatment,
## 4 chemistry, 5 pharmacy, 9 morgue).
const PART_NUMBERS := {"L": 1, "W": 2, "T": 3, "C": 4, "P": 5, "G": 9}
## Union bbox of the six parts, in MAP cells: cols 18-49, rows 2-24.
const BLOCK_BOUNDS := Rect2i(18, 2, 32, 23)
## Top-left of that bbox in Medbay local px.
const BLOCK_LOCAL_ORIGIN := Vector2(576, 64)
## Block size in Medbay local px: 1024 x 736.
const BLOCK_LOCAL_SIZE := Vector2(1024, 736)
## Placement on the Orion map (world px; verified against
## ship_map_data.gd by a rasterized sweep over scale/origin):
## scale 0.60, origin (1052, 1248) = world position of
## BLOCK_LOCAL_ORIGIN. Block world rect: (1052, 1248) -
## (1666, 1690), 614.4 x 441.6. This placement maximizes
## walkable block cells (372/391 = 95%; the s=0.70 candidate
## scored 347/391). Lobby north opening (MAP row 2, cols 26-30)
## lands at world x 1205.6-1301.6, covering 99.6% of the north
## door gap (1206-1302; 0.4 px sliver at its east edge) with its
## top edge exactly at the door's bottom edge (y 1248); both door
## gaps stay clear of block walls (verified by
## test_medbay_clinic.gd).
const MEDBAY_SCALE := 0.6
const MEDBAY_ORIGIN := Vector2(1052, 1248)

## Sprite file per prop key actually used by the six parts
## (22 keys; full PROPS table uses 42 keys).
const PROP_TEXTURES := {"bed_emerg": "res://assets/sprites/medbay/bed_emerg.png", "chair": "res://assets/sprites/medbay/chair.png", "chair_office": "res://assets/sprites/medbay/chair_office.png", "chem_dispenser": "res://assets/sprites/medbay/chem_dispenser.png", "chem_heater": "res://assets/sprites/medbay/chem_heater.png", "chem_master": "res://assets/sprites/medbay/chem_master.png", "defib_unit": "res://assets/sprites/medbay/defib_unit.png", "iv_drip": "res://assets/sprites/medbay/iv_drip.png", "locker_chem": "res://assets/sprites/medbay/locker_chem.png", "monitor_operating": "res://assets/sprites/medbay/monitor_operating.png", "monitor_vitals": "res://assets/sprites/medbay/monitor_vitals.png", "morgue_container": "res://assets/sprites/medbay/morgue_container.png", "optable": "res://assets/sprites/medbay/optable.png", "reagentgrinder": "res://assets/sprites/medbay/reagentgrinder.png", "shower": "res://assets/sprites/medbay/shower.png", "sink": "res://assets/sprites/medbay/sink.png", "smartfridge": "res://assets/sprites/medbay/smartfridge.png", "smartfridge_organ": "res://assets/sprites/medbay/smartfridge_organ.png", "stasis": "res://assets/sprites/medbay/stasis.png", "table": "res://assets/sprites/medbay/table.png", "table_glass": "res://assets/sprites/medbay/table_glass.png", "table_reinforced": "res://assets/sprites/medbay/table_reinforced.png"}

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

## Map a Medbay-local point to Orion world coordinates.
static func to_world(p: Vector2) -> Vector2:
	return MEDBAY_ORIGIN + (p - BLOCK_LOCAL_ORIGIN) * MEDBAY_SCALE

## Map a Medbay-local rect to Orion world coordinates.
static func to_world_rect(r: Rect2) -> Rect2:
	return Rect2(to_world(r.position), r.size * MEDBAY_SCALE)

## All cells of one letter, as (x, y) cell coords.
static func part_cells(letter: String) -> Array:
	var out: Array = []
	for y in range(41):
		for x in range(53):
			if (MAP[y] as String)[x] == letter:
				out.append(Vector2i(x, y))
	return out

## True if the MAP cell is a solid wall cell ('#').
static func is_wall_cell(cx: int, cy: int) -> bool:
	if cx < 0 or cy < 0 or cx >= 53 or cy >= 41:
		return false
	return (MAP[cy] as String)[cx] == "#"

## '#' cells that border a placed part (the block's own perimeter
## walls). 'X' void cells never border a placed part (verified by
## the extractor), so no void-wall rects are needed.
static func perimeter_wall_cells() -> Array:
	var out: Array = []
	for y in range(41):
		for x in range(53):
			if (MAP[y] as String)[x] != "#":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < 53 and ny < 41 and (MAP[ny] as String)[nx] in CLINIC_PARTS:
					out.append(Vector2i(x, y))
					break
	return out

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
	for y in range(41):
		var x := 0
		while x < 53:
			if in_set.has(Vector2i(x, y)):
				var x0 := x
				while x < 53 and in_set.has(Vector2i(x, y)):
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
## when both adjacent cardinals are walls; only 0-14 occur).
static func wall_junction(cx: int, cy: int) -> int:
	var n := is_wall_cell(cx, cy - 1)
	var s := is_wall_cell(cx, cy + 1)
	var e := is_wall_cell(cx + 1, cy)
	var w := is_wall_cell(cx - 1, cy)
	var j := 0
	if n:
		j |= 1
	if s:
		j |= 2
	if e:
		j |= 4
	if w:
		j |= 8
	if n and e and is_wall_cell(cx + 1, cy - 1):
		j |= 16
	if n and w and is_wall_cell(cx - 1, cy - 1):
		j |= 32
	if s and e and is_wall_cell(cx + 1, cy + 1):
		j |= 64
	if s and w and is_wall_cell(cx - 1, cy + 1):
		j |= 128
	return j

## Wall-sheet row for a wall cell: 0-14 plain wall, 15-29 reinforced.
static func wall_sheet_row(cx: int, cy: int) -> int:
	var j := wall_junction(cx, cy)
	if (WALLTYPE[cy] as String)[cx] == "w":
		return j
	return 15 + j

## PROPS rows whose centre cell is one of the six placed parts.
static func clinic_props() -> Array:
	var out: Array = []
	for row in PROPS:
		var cx: int = int(row[1]) / CELL
		var cy: int = int(row[2]) / CELL
		if (MAP[cy] as String)[cx] in CLINIC_PARTS:
			out.append(row)
	return out
