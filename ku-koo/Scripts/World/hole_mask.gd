@tool
class_name HoleMask
extends Node2D
## Shows its children only outside [member holes]: a see-through doorway in
## an original painting without touching the image file. Put the painting as
## a child; this node draws an invisible mask (clip_children = only children).
## Origin = top-left corner of [member size].

@export var size: Vector2 = Vector2(256, 256):
	set(value):
		size = value
		queue_redraw()
@export var holes: Array[Rect2] = []:
	set(value):
		holes = value
		queue_redraw()


func _init() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY


func _draw() -> void:
	var pieces: Array[Rect2] = [Rect2(Vector2.ZERO, size)]
	for hole in holes:
		var next: Array[Rect2] = []
		for piece in pieces:
			next.append_array(PlaceholderArt._subtract(piece, hole))
		pieces = next
	for piece in pieces:
		draw_rect(piece, Color.WHITE)
