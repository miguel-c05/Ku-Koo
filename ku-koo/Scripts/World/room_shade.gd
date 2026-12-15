@tool
class_name RoomShade
extends Node2D
## Darkness over a room the pigeon is not in. Origin = top-left; both side
## edges fade out over [member feather] so it melts into the room next door.
## The level darkens every room except the one the pigeon is in, and lights a
## room up again when the pigeon comes back ([method darken], [method lighten]).

@export var size: Vector2 = Vector2(700, 410):
	set(value):
		size = value
		queue_redraw()
@export var feather: float = 60.0:
	set(value):
		feather = value
		queue_redraw()
## Off: the level leaves this shade alone (a fixed bit of darkness).
@export var follows_pigeon: bool = true
## Off: only the right edge is soft (the left edge is a hard line).
@export var feather_left: bool = true
@export var color: Color = Color(0.0, 0.0, 0.0, 0.88)
@export var fade_time: float = 1.6
## 0 = invisible, 1 = fully dark.
@export_range(0.0, 1.0) var amount: float = 0.0:
	set(value):
		amount = value
		queue_redraw()


var _tween: Tween


func darken(_arg: Variant = null) -> void:
	_fade_to(1.0)


func lighten(_arg: Variant = null) -> void:
	_fade_to(0.0)


## Jumps straight to dark or lit (no fade), e.g. when the level starts.
func set_dark(dark: bool) -> void:
	if _tween:
		_tween.kill()
	amount = 1.0 if dark else 0.0


func _fade_to(target: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "amount", target, fade_time).set_trans(Tween.TRANS_SINE)


func _draw() -> void:
	var c := Color(color, color.a * amount)
	if Engine.is_editor_hint():
		c = Color(color, 0.25)
	var clear := Color(c, 0.0)
	var f := minf(feather, size.x * (0.5 if feather_left else 1.0))
	var fl := f if feather_left else 0.0
	# Soft left edge, solid middle, soft right edge.
	if fl > 0.0:
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(fl, 0), Vector2(fl, size.y), Vector2(0, size.y)]),
			PackedColorArray([clear, c, c, clear]))
	draw_rect(Rect2(Vector2(fl, 0), Vector2(size.x - fl - f, size.y)), c)
	draw_polygon(PackedVector2Array([Vector2(size.x - f, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(size.x - f, size.y)]),
		PackedColorArray([c, clear, clear, c]))
