class_name FootString
extends Node2D
## The piece of the hunter's red string still tied to the pigeon's foot.
## A short Verlet rope: tied at the foot, it trails, swings and drags on the floor.

@export var pigeon: Pigeon
@export var length: float = 22.0
@export var segments: int = 6
@export var width: float = 2.0
@export var color: Color = Color("8c1c13")
@export var gravity: float = 600.0
## Where the knot sits relative to the pigeon's origin (x flips with facing).
@export var knot_offset: Vector2 = Vector2(-1, 2)
## How far the drawn feet sink below the collision line (matches the sprite offset).
@export var floor_sink: float = 3.0
@export var line: Line2D
@export var knot: Node2D

var _points: PackedVector2Array
var _old_points: PackedVector2Array
var _floor_y: float = INF


func _ready() -> void:
	top_level = true
	reset()


## Lays the string out hanging straight down from the knot.
func reset() -> void:
	_points.resize(segments + 1)
	_old_points.resize(segments + 1)
	var knot := _knot()
	for i in segments + 1:
		var p := knot + Vector2(0, length * float(i) / segments)
		_points[i] = p
		_old_points[i] = p


func _knot() -> Vector2:
	return pigeon.global_position + Vector2(knot_offset.x * pigeon.facing, knot_offset.y)


func _physics_process(delta: float) -> void:
	if not visible or pigeon == null:
		return
	_floor_y = pigeon.global_position.y + floor_sink if pigeon.is_on_floor() else INF
	var seg_len := length / segments
	for i in range(1, segments + 1):
		var p := _points[i]
		var v := (p - _old_points[i]) * 0.96
		_old_points[i] = p
		_points[i] = p + v + Vector2(0, gravity) * delta * delta
	for _k in 6:
		_points[0] = _knot()
		for i in segments:
			var d := _points[i + 1] - _points[i]
			var dist := d.length()
			if dist <= seg_len:
				continue
			var fix := d * ((dist - seg_len) / dist)
			if i == 0:
				_points[i + 1] -= fix
			else:
				_points[i] += fix * 0.5
				_points[i + 1] -= fix * 0.5
		# The floor: the string lies on it and drags, instead of falling through.
		for i in range(1, segments + 1):
			if _points[i].y > _floor_y:
				_points[i] = Vector2(_points[i].x, _floor_y)
				_old_points[i].x = lerpf(_old_points[i].x, _points[i].x, 0.5)
	if line:
		line.points = _points
	if knot:
		knot.position = _points[0]
		var dir := _points[1] - _points[0]
		knot.rotation = dir.angle() - PI / 2.0
	queue_redraw()


func _draw() -> void:
	if line:
		return
	if _points.size() > 1:
		draw_polyline(_points, color, width, true)
