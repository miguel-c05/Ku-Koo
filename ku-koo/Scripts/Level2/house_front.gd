@tool
class_name HouseFront
extends Node2D
## One house of the lane, built from the House Fronts kit (Walls + Tiles; all
## kit pieces share the same 413 px canvas, so accessories added as children
## at (0, 0) land in place). Origin = top-left of the canvas; the node's scale
## is the art scale. The roof is seated on the wall automatically: the bottom
## of the roof's solid eave goes [member eave_overlap] pixels below the top of
## the wall, centred on it, so no roof ever floats. Images are not modified;
## their solid outline is measured at load time.

@export var wall_texture: Texture2D:
	set(value):
		wall_texture = value
		_rebuild()
@export var roof_texture: Texture2D:
	set(value):
		roof_texture = value
		_rebuild()
## How far (canvas pixels) the eave comes down over the top of the wall.
@export var eave_overlap: float = 6.0:
	set(value):
		eave_overlap = value
		_rebuild()
## Manual correction on top of the automatic seat (canvas pixels).
@export var roof_nudge: Vector2 = Vector2.ZERO:
	set(value):
		roof_nudge = value
		_rebuild()

## texture path -> Rect2 of its solid (mostly opaque) area.
static var _solid_cache: Dictionary = {}


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var wall := get_node_or_null(^"Wall") as Sprite2D
	var roof := get_node_or_null(^"Roof") as Sprite2D
	if wall == null or roof == null:
		return
	wall.texture = wall_texture
	roof.texture = roof_texture
	wall.position = Vector2.ZERO
	if wall_texture == null or roof_texture == null:
		return
	var w := solid_rect(wall_texture)
	var r := solid_rect(roof_texture)
	roof.position = Vector2(
		w.get_center().x - r.get_center().x,
		w.position.y + eave_overlap - r.end.y) + roof_nudge


## Bounding box of the rows and columns that are substantially opaque, so stray
## faint pixels on the canvas do not count.
static func solid_rect(texture: Texture2D) -> Rect2:
	var key := texture.resource_path
	if key != "" and _solid_cache.has(key):
		return _solid_cache[key]
	var image := texture.get_image()
	if image == null:
		return Rect2(Vector2.ZERO, texture.get_size())
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var w := image.get_width()
	var h := image.get_height()
	var data := image.get_data()
	var row_count := PackedInt32Array()
	row_count.resize(h)
	var col_count := PackedInt32Array()
	col_count.resize(w)
	var i := 3
	for y in h:
		for x in w:
			if data[i] > 128:
				row_count[y] += 1
				col_count[x] += 1
			i += 4
	var top := 0
	var bottom := h - 1
	var left := 0
	var right := w - 1
	while top < h - 1 and row_count[top] <= w * 0.3:
		top += 1
	while bottom > top and row_count[bottom] <= w * 0.3:
		bottom -= 1
	while left < w - 1 and col_count[left] <= h * 0.02:
		left += 1
	while right > left and col_count[right] <= h * 0.02:
		right -= 1
	var rect := Rect2(left, top, right - left + 1, bottom - top + 1)
	if key != "":
		_solid_cache[key] = rect
	return rect
