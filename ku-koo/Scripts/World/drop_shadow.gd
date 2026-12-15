@tool
class_name DropShadow
extends Sprite2D
## Cast shadow of the parent Sprite2D on whatever stands behind it.
## A copy of the parent's own texture, tinted black, made see-through and
## offset; drawn behind the parent. The image file is never touched.
## Add it as a child of the sprite that casts the shadow.

## Offset of the shadow in world pixels (light from the upper left by default).
@export var shadow_offset: Vector2 = Vector2(6, 5):
	set(value):
		shadow_offset = value
		_sync()
## How dark the shadow is (0 = none, 1 = solid black).
@export_range(0.0, 1.0) var opacity: float = 0.3:
	set(value):
		opacity = value
		_sync()


func _ready() -> void:
	show_behind_parent = true
	_sync()


func _process(_delta: float) -> void:
	# In the editor, follow changes to the parent sprite live.
	if Engine.is_editor_hint():
		_sync()
	else:
		set_process(false)


func _sync() -> void:
	var source := get_parent() as Sprite2D
	if source == null or not is_inside_tree():
		return
	texture = source.texture
	centered = source.centered
	offset = source.offset
	flip_h = source.flip_h
	flip_v = source.flip_v
	hframes = source.hframes
	vframes = source.vframes
	frame = source.frame
	region_enabled = source.region_enabled
	region_rect = source.region_rect
	self_modulate = Color(0, 0, 0, opacity)
	# shadow_offset is in world pixels: undo the parent's scale and rotation.
	var t := source.get_global_transform()
	position = t.affine_inverse().basis_xform(shadow_offset)
