class_name MudSplash
extends Node2D
## Placeholder mud splash (level 2 failed flights, puddles; later the forest
## stream): a few drops thrown up that fall and fade, then the node frees
## itself. Replace with a painted animation when it exists.

@export var color: Color = Color(0.3, 0.23, 0.16, 0.9)
@export var drops: int = 9
@export var life: float = 0.6

var _drops: Array = []  # [pos, vel]
var _age: float = 0.0


static func spawn(parent: Node, at: Vector2, tint: Color = Color(0.3, 0.23, 0.16, 0.9)) -> MudSplash:
	var s := MudSplash.new()
	s.color = tint
	s.z_index = 5
	parent.add_child(s)
	s.global_position = at
	return s


func _ready() -> void:
	for i in drops:
		var a := randf_range(-PI * 0.85, -PI * 0.15)
		_drops.append([Vector2(randf_range(-4, 4), 0), Vector2.from_angle(a) * randf_range(40, 110)])


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	for d in _drops:
		d[1].y += 420.0 * delta
		d[0] += d[1] * delta
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - _age / life
	for d in _drops:
		draw_circle(d[0], 1.4, Color(color, color.a * a))
	draw_rect(Rect2(-8 * (1.0 + _age), -1, 16 * (1.0 + _age), 2), Color(color, color.a * a * 0.6))
