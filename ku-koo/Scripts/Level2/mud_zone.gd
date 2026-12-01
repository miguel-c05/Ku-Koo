@tool
class_name MudZone
extends Area2D
## The mud of the lane (level 2, mechanic 2): slows the walk a little and the
## pigeon leaves small footprints that fade. Footsteps and landings sound wet,
## and landing in it (the failed flights, puddles) splashes.
## Origin = top-left of the zone; the zone covers [member size].

@export var size: Vector2 = Vector2(400, 40):
	set(value):
		size = value
		queue_redraw()
@export_range(0.1, 1.0) var speed_scale: float = 0.85
@export var footprint_color: Color = Color(0.16, 0.12, 0.09, 0.55)
@export var footprint_life: float = 6.0
## Puddles splash on every landing; plain mud only on hard ones.
@export var is_puddle: bool = false
@export var step_sound: EventSound
@export var splash_sound: EventSound

var _pigeon: Pigeon
var _base_speed: float
var _prints: Array = []  # [position (local), age, side]
var _side: int = 1


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape, false, Node.INTERNAL_MODE_FRONT)
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	var pigeon := body as Pigeon
	if pigeon == null or _pigeon:
		return
	_pigeon = pigeon
	_base_speed = pigeon.walk_speed
	pigeon.walk_speed = _base_speed * speed_scale
	pigeon.action.connect(_on_action)


func _on_body_exited(body: Node2D) -> void:
	if body != _pigeon:
		return
	_pigeon.walk_speed = _base_speed
	_pigeon.action.disconnect(_on_action)
	_pigeon = null


func _on_action(action_name: StringName) -> void:
	match action_name:
		&"step":
			_side = -_side
			_prints.append([to_local(_pigeon.global_position) + Vector2(_side * 2.0, 0), 0.0, _pigeon.facing])
			if step_sound:
				step_sound.global_position = _pigeon.global_position
				step_sound.play_event()
		&"land":
			if is_puddle:
				splash()


## Mud splash at the pigeon's feet (the failed flights call it too).
## Connect any signal here (a puddle's trigger passes the pigeon).
func splash(where: Variant = null) -> void:
	var at: Vector2
	if where is Vector2:
		at = where
	elif where is Node2D:
		at = (where as Node2D).global_position
	else:
		at = _pigeon.global_position if _pigeon else global_position
	MudSplash.spawn(get_parent(), at)
	if splash_sound:
		splash_sound.global_position = at
		splash_sound.play_event()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _prints.is_empty():
		return
	for p in _prints:
		p[1] += delta
	while not _prints.is_empty() and _prints[0][1] > footprint_life:
		_prints.pop_front()
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.4, 0.3, 0.2, 0.2))
		return
	for p in _prints:
		var a := 1.0 - clampf((p[1] - footprint_life * 0.6) / (footprint_life * 0.4), 0.0, 1.0)
		var c := Color(footprint_color, footprint_color.a * a)
		var pos: Vector2 = p[0] + Vector2(0, -1)
		var f: int = p[2]
		# Three toes forward, one back.
		draw_line(pos, pos + Vector2(3 * f, -1), c, 1.0)
		draw_line(pos, pos + Vector2(3 * f, 1), c, 1.0)
		draw_line(pos, pos + Vector2(2.5 * f, 0), c, 1.0)
		draw_line(pos, pos + Vector2(-1.5 * f, 0), c, 1.0)
