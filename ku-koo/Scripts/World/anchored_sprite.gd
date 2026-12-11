@tool
class_name AnchoredSprite
extends AnimatedSprite2D
## Plays character frames exactly as painted (full-canvas PNGs from the Drive,
## where the figure sits at a different place on each canvas). For every frame
## it moves [member offset] so the figure's feet land on this node's origin.
## The feet points live in the SpriteFrames' "anchors" metadata (texture path
## -> pixel), measured once by a script; the images themselves are untouched.


func _ready() -> void:
	centered = false
	if not frame_changed.is_connected(_reanchor):
		frame_changed.connect(_reanchor)
	if not animation_changed.is_connected(_reanchor):
		animation_changed.connect(_reanchor)
	if not sprite_frames_changed.is_connected(_reanchor):
		sprite_frames_changed.connect(_reanchor)
	_reanchor()
	if not Engine.is_editor_hint() and autoplay == &"":
		play(animation)


func _reanchor() -> void:
	if sprite_frames == null or not sprite_frames.has_animation(animation):
		return
	if sprite_frames.get_frame_count(animation) <= frame:
		return
	var tex := sprite_frames.get_frame_texture(animation, frame)
	if tex == null:
		return
	var anchors: Dictionary = sprite_frames.get_meta(&"anchors", {})
	var feet: Vector2 = anchors.get(tex.resource_path, Vector2(tex.get_width() * 0.5, tex.get_height()))
	offset = -feet


## True if the frames have an animation called [param anim].
func has_anim(anim: StringName) -> bool:
	return anim != &"" and sprite_frames != null and sprite_frames.has_animation(anim)
