@tool
class_name TiledWall
extends Node2D
## A wall built by repeating one strip of a painting side by side, with
## openings (doorways) left empty so whatever is behind shows through.
## Origin = top-left corner of the wall.

## The painting the strip is cut from.
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## The strip, in texture pixels. It is repeated horizontally.
@export var source_rect: Rect2 = Rect2(0, 0, 256, 256):
	set(value):
		source_rect = value
		queue_redraw()
## World units per texture pixel.
@export var texture_scale: float = 1.0:
	set(value):
		texture_scale = value
		queue_redraw()
## Width of the wall in world units (the height comes from the strip).
@export var width: float = 512.0:
	set(value):
		width = value
		queue_redraw()
## Openings, in this node's coordinates, that are not painted.
@export var holes: Array[Rect2] = []:
	set(value):
		holes = value
		queue_redraw()


func _draw() -> void:
	if texture == null or source_rect.size.x <= 0.0 or texture_scale <= 0.0:
		return
	var tile := source_rect.size * texture_scale
	var pieces: Array[Rect2] = [Rect2(Vector2.ZERO, Vector2(width, tile.y))]
	for hole in holes:
		var next: Array[Rect2] = []
		for piece in pieces:
			next.append_array(_subtract(piece, hole))
		pieces = next
	for piece in pieces:
		var first := int(floor(piece.position.x / tile.x))
		var last := int(ceil(piece.end.x / tile.x))
		for i in range(first, last):
			var cell := Rect2(Vector2(i * tile.x, 0.0), tile)
			var part := cell.intersection(piece)
			if part.size.x <= 0.0 or part.size.y <= 0.0:
				continue
			var src := Rect2(
				source_rect.position + (part.position - cell.position) / texture_scale,
				part.size / texture_scale)
			draw_texture_rect_region(texture, part, src)


## [param r] minus [param h], as up to four rectangles.
static func _subtract(r: Rect2, h: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cut := r.intersection(h)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		out.append(r)
		return out
	if cut.position.y > r.position.y:
		out.append(Rect2(r.position.x, r.position.y, r.size.x, cut.position.y - r.position.y))
	if cut.end.y < r.end.y:
		out.append(Rect2(r.position.x, cut.end.y, r.size.x, r.end.y - cut.end.y))
	if cut.position.x > r.position.x:
		out.append(Rect2(r.position.x, cut.position.y, cut.position.x - r.position.x, cut.size.y))
	if cut.end.x < r.end.x:
		out.append(Rect2(cut.end.x, cut.position.y, r.end.x - cut.end.x, cut.size.y))
	return out
