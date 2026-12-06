extends Node2D
## Last Signal — communications room floor and walls (D1).
##
## Standalone only: the room builds it in _ready(); in the reassembled
## level the level owns the visuals. It
## draws (all from this module's own data, with the existing art only):
## - a dark base polygon and the room's floor polygon tiled with
##   floor_tile.png (one polygon per 32 px slab so the tint can follow the
##   mood from the west to the core), a few cracked tiles from
##   floor_atlas.png on whole cells, and turquoise seam lines (red near the
##   core) between the tiles;
## - for every collision wall segment a band of wall_metal.png just outside
##   the floor edge, with a dark cable bundle and a thin coloured cable.
## No collision of any kind: the walls stay the ShipWalls segments of the
## room. The floor covers whatever a wall band overlaps on the inside.
## The flat ship-map crop (z -10) stays underneath.

const MapData := preload("res://scripts/levels/rooms/communications/ship_map_data_communications.gd")
const DecorData := preload("res://scripts/levels/rooms/communications/decor_data_communications.gd")
const LINES_SCRIPT: GDScript = preload("res://scripts/levels/rooms/communications/decor_lines_communications.gd")
const FLOOR_TEXTURE: Texture2D = preload("res://assets/sprites/environment/floor_tile.png")
const CRACK_ATLAS: Texture2D = preload("res://assets/sprites/environment/floor_atlas.png")
const WALL_TEXTURE: Texture2D = preload("res://assets/sprites/environment/wall_metal.png")

## Set by the room before it enters the tree: the progress 0 line.
var spawn_x: float = 0.0

var _floors: Array[PackedVector2Array] = []
var _walls: Array[PackedVector2Array] = []
var _whole_cells: Array = []


func _ready() -> void:
	_floors = MapData.floor_polygons()
	_walls = MapData.wall_segments()
	_build_floor()
	_build_cracks()
	_build_seams()
	_build_walls()


## The room's floor bounding box.
func floor_bbox() -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for poly in _floors:
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
	return Rect2(lo, hi - lo)


func _tile_polygon(poly: PackedVector2Array, color: Color) -> Polygon2D:
	var node := Polygon2D.new()
	node.polygon = poly
	var uvs := PackedVector2Array()
	for p in poly:
		uvs.append(p / DecorData.TEXEL)
	node.uv = uvs
	node.texture = FLOOR_TEXTURE
	node.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.color = color
	node.z_index = DecorData.Z_FLOOR
	return node


func _build_floor() -> void:
	var box: Rect2 = floor_bbox()
	for poly in _floors:
		var base := Polygon2D.new()
		base.name = "FloorBase"
		base.polygon = poly
		base.color = DecorData.FLOOR_BASE_COLOR
		base.z_index = DecorData.Z_FLOOR
		add_child(base)
	var first_slab: int = int(floorf(box.position.x / DecorData.TILE_PX))
	var last_slab: int = int(ceilf(box.end.x / DecorData.TILE_PX))
	var count := 0
	for k in range(first_slab, last_slab):
		var x0: float = k * DecorData.TILE_PX
		var slab := PackedVector2Array([
			Vector2(x0, box.position.y - 1.0), Vector2(x0 + DecorData.TILE_PX, box.position.y - 1.0),
			Vector2(x0 + DecorData.TILE_PX, box.end.y + 1.0), Vector2(x0, box.end.y + 1.0)])
		var tint: Color = DecorData.gradient(DecorData.FLOOR_STOPS, DecorData.progress(x0 + DecorData.TILE_PX * 0.5, spawn_x))
		for poly in _floors:
			for piece in Geometry2D.intersect_polygons(poly, slab):
				if DecorData.polygon_area(piece) < 1.0:
					continue
				var tiles: Polygon2D = _tile_polygon(piece, tint)
				tiles.name = "Floor_%d_%d" % [k, count]
				count += 1
				add_child(tiles)


## True when the whole tile cell (TILE_PX square) lies on the floor.
func _cell_inside(rect: Rect2) -> bool:
	var square := PackedVector2Array([
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	for poly in _floors:
		var pieces: Array = Geometry2D.intersect_polygons(square, poly)
		if pieces.size() == 1 and absf(DecorData.polygon_area(pieces[0]) - rect.get_area()) < 1.0:
			return true
	return false


func _build_cracks() -> void:
	var box: Rect2 = floor_bbox()
	var atlas := AtlasTexture.new()
	atlas.atlas = CRACK_ATLAS
	atlas.region = DecorData.CRACK_REGION
	var ix0: int = int(floorf(box.position.x / DecorData.TILE_PX))
	var ix1: int = int(ceilf(box.end.x / DecorData.TILE_PX))
	var iy0: int = int(floorf(box.position.y / DecorData.TILE_PX))
	var iy1: int = int(ceilf(box.end.y / DecorData.TILE_PX))
	for ix in range(ix0, ix1):
		for iy in range(iy0, iy1):
			var rect := Rect2(Vector2(ix, iy) * DecorData.TILE_PX, Vector2.ONE * DecorData.TILE_PX)
			if not _cell_inside(rect):
				continue
			_whole_cells.append(Vector2i(ix, iy))
			if not DecorData.is_cracked(ix, iy):
				continue
			var sprite := Sprite2D.new()
			sprite.name = "Crack_%d_%d" % [ix, iy]
			sprite.texture = atlas
			sprite.centered = false
			sprite.position = rect.position
			sprite.scale = Vector2.ONE * DecorData.TEXEL
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.modulate = DecorData.gradient(DecorData.FLOOR_STOPS, DecorData.progress(rect.get_center().x, spawn_x))
			sprite.z_index = DecorData.Z_FLOOR
			add_child(sprite)


## Turquoise seam lines on the tile grid, cut to the floor, in short pieces
## so the colour can follow the mood along x.
func _build_seams() -> void:
	var box: Rect2 = floor_bbox()
	var rows: Array = []
	var x: float = floorf(box.position.x / DecorData.TILE_PX) * DecorData.TILE_PX
	while x <= box.end.x:
		_add_seam_line(rows, Vector2(x, box.position.y - 1.0), Vector2(x, box.end.y + 1.0))
		x += DecorData.TILE_PX
	var y: float = floorf(box.position.y / DecorData.TILE_PX) * DecorData.TILE_PX
	while y <= box.end.y:
		_add_seam_line(rows, Vector2(box.position.x - 1.0, y), Vector2(box.end.x + 1.0, y))
		y += DecorData.TILE_PX
	var layer: Node2D = LINES_SCRIPT.new()
	layer.name = "Seams"
	layer.z_index = DecorData.Z_DETAIL
	layer.lines = rows
	add_child(layer)


func _add_seam_line(rows: Array, a: Vector2, b: Vector2) -> void:
	for poly in _floors:
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), poly):
			if piece.size() < 2:
				continue
			var start: Vector2 = piece[0]
			var finish: Vector2 = piece[piece.size() - 1]
			var length: float = start.distance_to(finish)
			var steps: int = maxi(1, int(ceilf(length / DecorData.SEAM_STEP)))
			for i in steps:
				var p0: Vector2 = start.lerp(finish, float(i) / steps)
				var p1: Vector2 = start.lerp(finish, float(i + 1) / steps)
				var colour: Color = DecorData.gradient(DecorData.SEAM_STOPS, DecorData.progress((p0.x + p1.x) * 0.5, spawn_x))
				rows.append([PackedVector2Array([p0, p1]), colour, DecorData.SEAM_WIDTH])


func _is_floor(p: Vector2) -> bool:
	for poly in _floors:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


## The index of the other wall segment that starts or ends at `p` (-1 when
## `p` is a free end, like the open west side).
func _other_at(p: Vector2, own: int) -> int:
	for i in _walls.size():
		if i == own:
			continue
		var seg: PackedVector2Array = _walls[i]
		if seg[0].distance_to(p) <= DecorData.JOIN_DISTANCE or seg[1].distance_to(p) <= DecorData.JOIN_DISTANCE:
			return i
	return -1


## The direction of wall segment `i` pointing away from the floor (zero for
## a segment shorter than 1 px).
func _outward(i: int) -> Vector2:
	var a: Vector2 = _walls[i][0]
	var b: Vector2 = _walls[i][1]
	var length: float = a.distance_to(b)
	if length < 1.0:
		return Vector2.ZERO
	var dir: Vector2 = (b - a) / length
	var out: Vector2 = Vector2(-dir.y, dir.x)
	if _is_floor((a + b) * 0.5 + out * 2.0):
		out = -out
	return out


func _band(node_name: String, quad: PackedVector2Array, tint_x: float) -> void:
	var band := Polygon2D.new()
	band.name = node_name
	band.polygon = quad
	var uvs := PackedVector2Array()
	for p in quad:
		uvs.append(p / DecorData.TEXEL)
	band.uv = uvs
	band.texture = WALL_TEXTURE
	band.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	band.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	band.color = DecorData.gradient(DecorData.WALL_STOPS, DecorData.progress(tint_x, spawn_x))
	band.z_index = DecorData.Z_WALL
	add_child(band)


## One band per wall segment, a small corner piece at every corner where
## two bands leave a wedge open, and the cables along the bands. The floor
## (drawn above) hides whatever a band or a corner overlaps on the inside.
func _build_walls() -> void:
	var cables: Array = []
	var t: float = DecorData.WALL_THICKNESS
	var outs: Array[Vector2] = []
	for i in _walls.size():
		outs.append(_outward(i))
	for i in _walls.size():
		var out: Vector2 = outs[i]
		if out == Vector2.ZERO:
			continue
		var a: Vector2 = _walls[i][0]
		var b: Vector2 = _walls[i][1]
		var mid: Vector2 = (a + b) * 0.5
		_band("Wall_%d" % i, PackedVector2Array([a, b, b + out * t, a + out * t]), mid.x)
		var progress: float = DecorData.progress(mid.x, spawn_x)
		cables.append([PackedVector2Array([a + out * t * DecorData.CABLE_BUNDLE_OFFSET, b + out * t * DecorData.CABLE_BUNDLE_OFFSET]),
			DecorData.CABLE_BUNDLE_COLOR, DecorData.CABLE_BUNDLE_WIDTH])
		cables.append([PackedVector2Array([a + out * t * DecorData.CABLE_WIRE_OFFSET, b + out * t * DecorData.CABLE_WIRE_OFFSET]),
			DecorData.gradient(DecorData.CABLE_STOPS, progress), DecorData.CABLE_WIRE_WIDTH])
		for corner in [a, b]:
			var j: int = _other_at(corner, i)
			if j < 0 or j < i or outs[j] == Vector2.ZERO:
				continue
			var sum: Vector2 = out + outs[j]
			if sum.length() < 0.01 or out.dot(outs[j]) > 0.999:
				continue
			var cap := PackedVector2Array([corner, corner + out * t, corner + sum.normalized() * t, corner + outs[j] * t])
			_band("Corner_%d_%d" % [i, j], cap, corner.x)
	var layer: Node2D = LINES_SCRIPT.new()
	layer.name = "WallCables"
	layer.z_index = DecorData.Z_CABLE
	layer.lines = cables
	add_child(layer)
