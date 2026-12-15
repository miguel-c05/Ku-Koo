class_name FollowCamera
extends Camera2D
## Follows the pigeon with a little look-ahead; W / S look up and down.
## Kept outside the pigeon scene so cinematics can take it over later.
##
## Dead zone: small moves (a short shuffle, a hop) don't move the camera.
## Horizontally, once the pigeon walks out of the zone the camera follows it
## normally, look-ahead included, until it stops. Vertically the camera only
## follows past the zone's edge while in the air, and re-centres on landing.
## The camera never travels faster than [member max_catch_up_speed], so
## turning around no longer whips the frame.

@export var target: Node2D
@export var look_ahead: float = 30.0
@export var vertical_bias: float = -30.0
@export var look_distance: float = 70.0
@export var follow_sharpness: float = 2.2
## Vertical follow is softer, so hops don't jolt the frame when the level is
## taller than the screen.
@export var vertical_sharpness: float = 2.0
## Half-size of the dead zone, in world pixels, around the point the camera
## follows (pigeon + look-ahead + bias). Movement inside it is ignored.
@export var dead_zone: Vector2 = Vector2(0.0, 0.0)
## Fastest the camera may travel while catching up, in world pixels per second.
## Must stay above the pigeon's walk speed (and fall speed, vertically).
@export var max_catch_up_speed: Vector2 = Vector2(240.0, 520.0)
## When false the camera stays where it is (for cinematics).
@export var following: bool = true

## The followed point (pigeon + look-ahead + bias, held still inside the dead zone).
var _focus: Vector2
var _tracking_x: bool = false


func _ready() -> void:
	make_current()
	snap_to_target()


## Jumps straight to where the camera would settle on the target (no glide).
func snap_to_target() -> void:
	if target:
		_focus = _follow_point()
		_tracking_x = false
		global_position = _clamp_to_limits(_desired_position())
	reset_smoothing()


func _physics_process(delta: float) -> void:
	if not following or target == null:
		return
	_update_focus()
	var goal := _clamp_to_limits(_desired_position())
	var wx := 1.0 - exp(-follow_sharpness * delta)
	var wy := 1.0 - exp(-vertical_sharpness * delta)
	var step := Vector2(
		(goal.x - global_position.x) * wx,
		(goal.y - global_position.y) * wy)
	step.x = clampf(step.x, -max_catch_up_speed.x * delta, max_catch_up_speed.x * delta)
	step.y = clampf(step.y, -max_catch_up_speed.y * delta, max_catch_up_speed.y * delta)
	global_position += step


func _update_focus() -> void:
	var p := _follow_point()
	var body := target as CharacterBody2D
	var moving := body == null or absf(body.velocity.x) > 5.0
	if absf(p.x - _focus.x) > dead_zone.x:
		_tracking_x = true
	if _tracking_x:
		_focus.x = p.x
		_tracking_x = moving
	var pigeon := target as Pigeon
	if pigeon and pigeon.is_grounded():
		_focus.y = p.y
	else:
		_focus.y = clampf(_focus.y, p.y - dead_zone.y, p.y + dead_zone.y)


## The point the dead zone is measured against: target, look-ahead and bias.
func _follow_point() -> Vector2:
	var p := target.global_position + Vector2(0, vertical_bias)
	var pigeon := target as Pigeon
	if pigeon and absf(pigeon.velocity.x) > 5.0:
		p.x += pigeon.facing * look_ahead
	return p


## Where the camera wants to be: the dead-zone focus plus the W / S look.
func _desired_position() -> Vector2:
	# Keep the follow point inside the room first, then add the W / S look,
	# so looking up still moves the view when the pigeon is on the floor
	# (where the view is already pressed against the bottom of the room).
	var p := _clamp_to_limits(_focus)
	var pigeon := target as Pigeon
	if pigeon:
		p.y += pigeon.look * look_distance
	return p


## Keeps the camera centre where the view stays inside the limits, so it never
## drifts past an edge and lags when the pigeon turns back.
func _clamp_to_limits(p: Vector2) -> Vector2:
	var half := get_viewport_rect().size / zoom * 0.5
	var lo := Vector2(limit_left, limit_top) + half
	var hi := Vector2(limit_right, limit_bottom) - half
	p.x = clampf(p.x, lo.x, hi.x) if lo.x <= hi.x else (limit_left + limit_right) * 0.5
	p.y = clampf(p.y, lo.y, hi.y) if lo.y <= hi.y else (limit_top + limit_bottom) * 0.5
	return p
