@tool
class_name Glint
extends Node2D
## A small sparkle that draws the eye (the keys on the shed roof; later the
## wayfinding glint at night). Twinkles every [member interval] seconds.
## Placeholder drawing.

@export var interval: float = 1.6
@export var size: float = 7.0
@export var color: Color = Color(1.0, 0.97, 0.8)
## Painted glint (Drive Effects/Glint.png). When set, it is drawn whole,
## centred and scaled by [member texture_scale], fading in and out; the
## drawn lines are only the fallback.
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
@export var texture_scale: float = 0.02:
	set(value):
		texture_scale = value
		queue_redraw()
@export var active: bool = true:
	set(value):
		active = value
		queue_redraw()

var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var phase := fmod(_t, interval) / interval
	var k := maxf(0.0, sin(phase * PI * 2.0)) if phase < 0.5 else 0.0
	if Engine.is_editor_hint():
		k = 0.8
	if k <= 0.01:
		return
	if texture:
		var sz := texture.get_size() * texture_scale * (0.6 + 0.4 * k)
		draw_texture_rect(texture, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, k))
		return
	var s := size * k
	var c := Color(color, k)
	draw_line(Vector2(-s, 0), Vector2(s, 0), c, 1.2)
	draw_line(Vector2(0, -s), Vector2(0, s), c, 1.2)
	draw_line(Vector2(-s, -s) * 0.4, Vector2(s, s) * 0.4, c, 0.8)
	draw_line(Vector2(-s, s) * 0.4, Vector2(s, -s) * 0.4, c, 0.8)
	draw_circle(Vector2.ZERO, 1.2 * k + 0.4, c)
