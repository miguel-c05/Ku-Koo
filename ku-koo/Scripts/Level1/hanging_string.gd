@tool
class_name HangingString
extends Node2D
## The hunter's nail and string (level 1, beats 2-3). Place this node at the
## nail. The pigeon hangs upside down by its foot and swings like a pendulum:
## A / D pump the swing. Pecking near the top of a swing snaps the string and
## the pigeon falls with the swing's momentum. Pecking too low only shakes it.

signal swung        ## first real swing (for the "A / D" prompt)
signal swing_high   ## first time the swing reaches the breaking height
signal missed       ## pecked, but not high enough
signal broken

@export var pigeon: Pigeon
@export var length: float = 120.0:
	set(value):
		length = value
		queue_redraw()
@export var max_angle_degrees: float = 70.0
@export var gravity: float = 980.0
## How much of the stretch the string pulls back each frame (1 = rigid, lower = springier).
@export var rope_stiffness: float = 0.5
## The string never stretches past this (1.08 = 8% longer).
@export var max_stretch: float = 1.08
## Air resistance on the swing (0 = swings forever).
@export var air_drag: float = 0.012
## Sideways jerk on each A / D press.
@export var struggle_kick: float = 1.6
## Weak, uneven push while A / D is held.
@export var struggle_hold: float = 220.0
## How hard each jerk throws the body around the foot.
@export var flail_kick: float = 6.0
## Pecks only snap the string beyond this angle (the top of a swing).
@export var break_angle_degrees: float = 42.0
@export var string_color: Color = Color(0.72, 0.64, 0.48)
@export var creak_sound: EventSound
## When the string snaps, the pigeon is released this far down the string
## from the foot (about the middle of the hanging body), so the standing
## sprite appears where the hanging one was.
@export var release_offset: float = 0.0
## Optional textured rope and knot. Without them the rope is drawn as a plain line.
@export var rope_line: Line2D
@export var knot: Node2D
@export_group("Rope look")
@export var segments: int = 8
## Extra rope length so it can bend (1.0 = taut and straight).
@export var slack: float = 1.0
@export var rope_width: float = 2.0
@export var rope_gravity: float = 600.0
## How many times per frame the rope is pulled back to its length (higher = stiffer).
@export var rope_iterations: int = 8

var angle: float = 0.0
var angular_velocity: float = 0.0
var is_attached: bool = false
var is_broken: bool = false

var _swung_sent: bool = false
var _high_sent: bool = false
var _last_velocity_sign: float = 0.0
var _points: PackedVector2Array      # rope points, relative to the nail
@export var body_lag_stiffness: float = 120.0
@export var body_lag_damping: float = 5.0
var _body_angle: float = 0.0
var _body_angle_vel: float = 0.0
var _foot: Vector2      # where the foot is, relative to the nail
var _foot_old: Vector2  # where it was last frame (its speed, Verlet-style)
var _old_points: PackedVector2Array  # where each point was last frame


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if pigeon:
		attach.call_deferred(pigeon)


func attach(target: Pigeon) -> void:
	pigeon = target
	is_attached = true
	pigeon.external_controller = self
	pigeon.velocity = Vector2.ZERO
	pigeon.set_state(Pigeon.State.HANG)
	_foot = Vector2(sin(angle), cos(angle)) * length
	_foot_old = _foot
	_place_pigeon()
	_body_angle = angle
	_body_angle_vel = 0.0
	_init_rope()
	var tied := pigeon.get_node_or_null(^"FootString")
	if tied:
		tied.visible = false

## Lays the rope out straight from the nail to the foot.
func _init_rope() -> void:
	_points.resize(segments + 1)
	_old_points.resize(segments + 1)
	var foot := Vector2(sin(angle), cos(angle)) * length
	for i in segments + 1:
		var p := foot * (float(i) / segments)
		_points[i] = p
		_old_points[i] = p
		
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_broken or _points.is_empty():
		return
	_simulate_rope(delta)
	if rope_line:
		rope_line.points = _points
	if knot:
		knot.position = _foot
		knot.rotation = -angle
	queue_redraw()


func _simulate_rope(delta: float) -> void:
	var seg_len := maxf(length * slack, _foot.length()) / segments
	# 1. Each free point keeps its own speed and falls a little (Verlet).
	for i in range(1, segments + 1):
		var p := _points[i]
		var v := (p - _old_points[i]) * 0.98
		_old_points[i] = p
		_points[i] = p + v + Vector2(0, rope_gravity) * delta * delta
	# 2. Pull neighbours back so no segment is longer than seg_len.
	for _k in rope_iterations:
		_points[0] = Vector2.ZERO
		_points[segments] = _foot
		for i in segments:
			var d := _points[i + 1] - _points[i]
			var dist := d.length()
			if dist <= seg_len:
				continue
			var fix := d * ((dist - seg_len) / dist)
			if i == 0:
				_points[i + 1] -= fix
			elif i + 1 == segments:
				_points[i] += fix
			else:
				_points[i] += fix * 0.5
				_points[i + 1] -= fix * 0.5

func get_foot_position() -> Vector2:
	return global_position + _foot

## Moves the foot one step: its own speed, gravity and the struggle. Then the
## string pulls it back, but only partly, so the string gives and recovers.
func _step_foot(force: Vector2, delta: float) -> void:
	var v := (_foot - _foot_old) * (1.0 - air_drag)
	_foot_old = _foot
	_foot += v + force * delta * delta
	var dist := _foot.length()
	if dist > length:
		var target := maxf(length, dist - (dist - length) * rope_stiffness)
		target = minf(target, length * max_stretch)
		_foot *= target / dist
	angle = atan2(_foot.x, _foot.y)
	var max_angle := deg_to_rad(max_angle_degrees)
	if absf(angle) > max_angle:
		angle = signf(angle) * max_angle
		_foot = Vector2(sin(angle), cos(angle)) * _foot.length()
		_foot_old = _foot
	var tangent := Vector2(cos(angle), -sin(angle))
	angular_velocity = v.dot(tangent) / maxf(_foot.length(), 1.0) / delta

## Called by the pigeon every physics frame while it hangs.
func control_pigeon(p: Pigeon, delta: float) -> void:
	var force := Vector2(0, gravity)
	if p.input_enabled:
		var input := Input.get_axis(&"move_left", &"move_right")
		if not is_zero_approx(input):
			p.set_facing(int(signf(input)))
			# Holding: a weak, uneven push, like a tired bird wriggling.
			force.x += input * struggle_hold * randf_range(0.4, 1.3)
		var kick := 0.0
		if Input.is_action_just_pressed(&"move_right"):
			kick = 1.0
		elif Input.is_action_just_pressed(&"move_left"):
			kick = -1.0
		if kick != 0.0:
			# Each press is a sudden jerk: shove the foot and throw the body.
			_foot_old.x -= kick * struggle_kick * randf_range(0.7, 1.3)
			_body_angle_vel -= kick * flail_kick * randf_range(0.6, 1.4)
	_step_foot(force, delta)

	var amplitude := absf(angle)
	if not _swung_sent and amplitude > deg_to_rad(15.0):
		_swung_sent = true
		p.action.emit(&"swing")
		swung.emit()
	if not _high_sent and amplitude >= deg_to_rad(break_angle_degrees):
		_high_sent = true
		swing_high.emit()
	# Rope creak at the turning points.
	var s := signf(angular_velocity)
	if s != 0.0 and s != _last_velocity_sign and amplitude > deg_to_rad(10.0) and creak_sound:
		creak_sound.play_event()
	if s != 0.0:
		_last_velocity_sign = s
	# The body chases the swing angle like a spring, so it lags and overshoots.
	var pull := (angle - _body_angle) * body_lag_stiffness - _body_angle_vel * body_lag_damping
	_body_angle_vel += pull * delta
	_body_angle += _body_angle_vel * delta
	_place_pigeon()
	queue_redraw()

	if p.input_enabled and Input.is_action_just_pressed(&"peck"):
		p.action.emit(&"peck")
		if amplitude >= deg_to_rad(break_angle_degrees):
			_break(p)
		else:
			missed.emit()


func _place_pigeon() -> void:
	pigeon.global_position = get_foot_position()
	# Hanging by the foot: the body points away from the nail. A dedicated hang
	# sprite is already drawn upside down; the standing sprite is flipped over.
	var visuals := pigeon.get_node(^"Visuals") as Node2D
	var upside_down: bool = visuals.has_method(&"has_hang_sprite") and visuals.call(&"has_hang_sprite")
	visuals.rotation = -_body_angle if upside_down else PI - _body_angle


func _break(p: Pigeon) -> void:
	is_attached = false
	is_broken = true
	var tangent := Vector2(cos(angle), -sin(angle))
	p.velocity = tangent * angular_velocity * length
	p.external_controller = null
	if release_offset > 0.0:
		p.global_position = get_foot_position() + Vector2(sin(angle), cos(angle)) * release_offset
	p.set_state(Pigeon.State.AIR)
	p.start_crash()
	var visuals := p.get_node(^"Visuals") as Node2D
	var tween := p.create_tween()
	tween.tween_property(visuals, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var tied := p.get_node_or_null(^"FootString") as FootString
	if tied:
		tied.reset()
		tied.visible = true
	if rope_line:
		rope_line.points = PackedVector2Array([Vector2.ZERO, Vector2(0, 6)])
	if knot:
		knot.visible = false
	p.action.emit(&"string_break")
	broken.emit()
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 2.5, Color(0.55, 0.55, 0.58))  # the nail
	if rope_line:
		return
	if is_broken:
		draw_line(Vector2.ZERO, Vector2(0, 10), string_color, rope_width)
		return
	if _points.size() > 1:
		draw_polyline(_points, string_color, rope_width, true)
	else:
		# In the editor (no simulation yet): a straight preview.
		draw_line(Vector2.ZERO, Vector2(sin(angle), cos(angle)) * length, string_color, rope_width)
