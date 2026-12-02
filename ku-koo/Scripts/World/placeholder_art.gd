@tool
class_name PlaceholderArt
extends Node2D
## Stand-in for art that does not exist yet: a loud magenta checkerboard with
## a label naming the missing asset. Openings in [member holes] stay empty so
## whatever is behind (e.g. through a doorway) shows through.
## Origin = top-left corner (or the centre when [member centered]).
## Delete this node once the real asset is in.

@export var size: Vector2 = Vector2(256, 256):
	set(value):
		size = value
		queue_redraw()
## What is missing, shown in the middle of the placeholder.
@export_multiline var label: String = "PLACEHOLDER":
	set(value):
		label = value
		queue_redraw()
@export var holes: Array[Rect2] = []:
	set(value):
		holes = value
		queue_redraw()
## Draw around the origin instead of from it, so a negative scale.x (an
## actor turning round) mirrors it in place.
@export var centered: bool = false:
	set(value):
		centered = value
		queue_redraw()
@export var cell: float = 24.0
@export var color_a: Color = Color(1.0, 0.0, 1.0)
@export var color_b: Color = Color(0.45, 0.0, 0.45)
@export var font_size: int = 14
## Where the label is centred, in this node's coordinates. (0, 0) = middle.
@export var label_center: Vector2 = Vector2.ZERO:
	set(value):
		label_center = value
		queue_redraw()


var _mirrored: bool = false


func _ready() -> void:
	set_notify_local_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and (scale.x < 0.0) != _mirrored:
		_mirrored = scale.x < 0.0
		queue_redraw()


func _draw() -> void:
	if centered:
		draw_set_transform(-size * 0.5)
	var pieces: Array[Rect2] = [Rect2(Vector2.ZERO, size)]
	for hole in holes:
		var next: Array[Rect2] = []
		for piece in pieces:
			next.append_array(_subtract(piece, hole))
		pieces = next
	for piece in pieces:
		_draw_checker(piece)
	if label != "":
		var font := ThemeDB.fallback_font
		var lines := label.split("\n")
		var center := label_center if label_center != Vector2.ZERO else size * 0.5
		# Keep the text readable when the node is mirrored.
		var sx := -1.0 if scale.x < 0.0 else 1.0
		var origin := -size * 0.5 if centered else Vector2.ZERO
		draw_set_transform(origin + Vector2(center.x, 0), 0.0, Vector2(sx, 1))
		center.x = 0.0
		var y := center.y - (lines.size() - 1) * (font_size + 10) * 0.5
		for line in lines:
			var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var p := Vector2(center.x - w * 0.5, y)
			draw_rect(Rect2(p + Vector2(-6, -font_size - 2), Vector2(w + 12, font_size + 8)), Color(0, 0, 0, 0.8))
			draw_string(font, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
			y += font_size + 10


func _draw_checker(r: Rect2) -> void:
	draw_rect(r, color_b)
	var x0 := int(floor(r.position.x / cell))
	var x1 := int(ceil(r.end.x / cell))
	var y0 := int(floor(r.position.y / cell))
	var y1 := int(ceil(r.end.y / cell))
	for i in range(x0, x1):
		for j in range(y0, y1):
			if (i + j) % 2 == 0:
				var c := Rect2(Vector2(i, j) * cell, Vector2.ONE * cell).intersection(r)
				if c.size.x > 0.0 and c.size.y > 0.0:
					draw_rect(c, color_a)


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
