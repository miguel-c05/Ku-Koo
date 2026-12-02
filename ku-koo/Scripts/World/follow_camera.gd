class_name FollowCamera
extends Camera2D
## Follows the pigeon with a little look-ahead; W / S look up and down.
## Kept outside the pigeon scene so cinematics can take it over later.

@export var target: Node2D
@export var look_ahead: float = 30.0
@export var vertical_bias: float = -30.0
@export var look_distance: float = 70.0
@export var follow_sharpness: float = 6.0
## Vertical follow is softer, so hops don't jolt the frame when the level is
## taller than the screen.
@export var vertical_sharpness: float = 3.0
## When false the camera stays where it is (for cinematics).
@export var following: bool = true


func _ready() -> void:
	make_current()
	snap_to_target()


## Jumps straight to where the camera would settle on the target (no glide).
func snap_to_target() -> void:
	if target:
		global_position = _clamp_to_limits(_desired_position())
	reset_smoothing()


func _physics_process(delta: float) -> void:
	if not following or target == null:
		return
	var goal := _clamp_to_limits(_desired_position())
	var wx := 1.0 - exp(-follow_sharpness * delta)
	var wy := 1.0 - exp(-vertical_sharpness * delta)
	global_position = Vector2(
		lerpf(global_position.x, goal.x, wx),
		lerpf(global_position.y, goal.y, wy))


func _desired_position() -> Vector2:
	var p := target.global_position + Vector2(0, vertical_bias)
	var pigeon := target as Pigeon
	if pigeon:
		p.x += pigeon.facing * look_ahead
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
