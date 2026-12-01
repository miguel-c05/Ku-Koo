@tool
class_name LaundryLine
extends Node2D
## Washing hung across the lane (house front kit dressing): a sagging line
## with cloths that sway in the wind. Placeholder drawing; on the foreground
## layer it passes in front of the camera and frames the shot.
## Origin = the left end of the line.

@export var length: float = 260.0:
	set(value):
		length = value
		queue_redraw()
@export var sag: float = 14.0
@export var cloths: int = 6
@export var random_seed: int = 5:
	set(value):
		random_seed = value
		queue_redraw()
@export var palette: PackedColorArray = [Color(0.72, 0.7, 0.64), Color(0.55, 0.56, 0.58), Color(0.62, 0.55, 0.46), Color(0.48, 0.46, 0.5), Color(0.66, 0.62, 0.52)]
@export var line_color: Color = Color(0.25, 0.22, 0.2)
@export var wind: float = 1.0

var _t: float = 0.0


func _ready() -> void:
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _line_y(x: float) -> float:
	var u := x / maxf(length, 1.0)
	return sag * 4.0 * u * (1.0 - u)


func _draw() -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var x := length * i / 16.0
		pts.append(Vector2(x, _line_y(x)))
	draw_polyline(pts, line_color, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	for i in cloths:
		var x := (i + 0.5) * length / cloths + rng.randf_range(-8, 8)
		var w := rng.randf_range(18, 34)
		var h := rng.randf_range(20, 44)
		var c: Color = palette[rng.randi() % palette.size()]
		var y := _line_y(x)
		var sway := sin(_t * 1.7 + i * 1.3) * 3.0 * wind
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - w * 0.5, y), Vector2(x + w * 0.5, y),
			Vector2(x + w * 0.5 + sway, y + h), Vector2(x - w * 0.5 + sway * 0.7, y + h * 0.95)]), c)
