@tool
class_name AnchoredSprite
extends AnimatedSprite2D
## Plays character frames exactly as painted (full-canvas PNGs from the Drive,
## where the figure sits at a different place on each canvas). For every frame
## it moves [member offset] so the figure's feet land on this node's origin.
## The feet points live in the SpriteFrames' "anchors" metadata (texture path
## -> pixel), measured by tools/reanchor_frames.py; the images are untouched.
## Walk cycles are anchored on the head (feet move during a step, so anchoring
## each frame on its feet made the body jump back and forth); other poses use
## one anchor per animation, so painted motion (leaning, lunging) is kept.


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
	var fallback := Vector2(tex.get_width() * 0.5, tex.get_height())
	# "anim:path" wins over "path" when one texture needs a different anchor in another animation.
	var feet: Vector2 = anchors.get(String(animation) + ":" + tex.resource_path, anchors.get(tex.resource_path, fallback))
	offset = -feet


## True if the frames have an animation called [param anim].
func has_anim(anim: StringName) -> bool:
	return anim != &"" and sprite_frames != null and sprite_frames.has_animation(anim)
