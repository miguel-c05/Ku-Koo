@tool
class_name IlhaFarLayer
extends Node2D
## Far layer of the ilha (far layer painting, first use): flat grey sky,
## rooftops and chimneys with smoke, and the Torre dos Clérigos on the
## skyline. Put it in a Parallax2D (slowest). Placeholder drawing; replace
## with the long far layer painting, cropped and graded per level.
## Origin = left end, at the skyline's base.

@export var span: float = 2400.0:
	set(value):
		span = value
		queue_redraw()
@export var sky_height: float = 700.0
@export var sky_top: Color = Color(0.56, 0.58, 0.6)
@export var sky_bottom: Color = Color(0.7, 0.7, 0.68)
@export var roof_color: Color = Color(0.4, 0.4, 0.41)
## Where the tower stands along the layer.
@export var tower_x: float = 1500.0:
	set(value):
		tower_x = value
		queue_redraw()
@export var random_seed: int = 21

var _t: float = 0.0
var _chimneys: Array[Vector2] = []


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# Sky.
	var top := -sky_height
	draw_polygon(PackedVector2Array([Vector2(-200, top), Vector2(span + 200, top), Vector2(span + 200, 200), Vector2(-200, 200)]),
		PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	# Torre dos Clérigos: a tall baroque tower with a cupola.
	var tc := roof_color.lightened(0.08)
	var bx := tower_x
	draw_rect(Rect2(bx - 18, -300, 36, 300), tc)
	draw_rect(Rect2(bx - 22, -240, 44, 8), tc.darkened(0.1))
	draw_rect(Rect2(bx - 14, -350, 28, 50), tc)
	draw_rect(Rect2(bx - 10, -385, 20, 35), tc)
	draw_circle(Vector2(bx, -385), 10.0, tc)
	draw_rect(Rect2(bx - 1, -410, 2, 18), tc)
	for k in 4:
		draw_rect(Rect2(bx - 6, -290 + k * 50, 12, 20), tc.darkened(0.18))
	# Rooftops and chimneys.
	_chimneys.clear()
	var x := -200.0
	while x < span + 200.0:
		var w := rng.randf_range(70, 150)
		var h := rng.randf_range(90, 200)
		var c := roof_color.lightened(rng.randf_range(-0.05, 0.03))
		draw_rect(Rect2(x, -h, w, h + 200), c)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -h), Vector2(x + w * 0.5, -h - rng.randf_range(16, 34)), Vector2(x + w + 4, -h)]), c.darkened(0.08))
		if rng.randf() < 0.5:
			var cx := x + rng.randf_range(10, w - 20)
			draw_rect(Rect2(cx, -h - 40, 10, 40), c.darkened(0.15))
			_chimneys.append(Vector2(cx + 5, -h - 40))
		x += w + rng.randf_range(-10, 20)
	# Chimney smoke drifting to the left.
	for i in _chimneys.size():
		var base: Vector2 = _chimneys[i]
		for k in 6:
			var u := fmod(_t * 0.12 + k / 6.0 + i * 0.37, 1.0)
			var p := base + Vector2(-u * 70.0 + sin(u * 6.0 + i) * 6.0, -u * 120.0)
			draw_circle(p, 6.0 + u * 16.0, Color(0.52, 0.52, 0.52, 0.35 * (1.0 - u)))
