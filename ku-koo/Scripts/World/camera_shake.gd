class_name CameraShake
extends RefCounted
## Short camera jolt for impacts, played on the camera's [member Camera2D.offset]
## so it never fights the follow logic (FollowCamera moves the position).
## A new kick replaces one still running on the same camera.


## Jolts [param camera] towards [param direction] by [param strength] world
## pixels, then settles in a few damped bounces over [param duration] seconds.
static func kick(camera: Camera2D, strength: float, duration: float = 0.22,
		direction: Vector2 = Vector2.DOWN) -> void:
	if camera == null or strength <= 0.01:
		return
	if camera.has_meta(&"camera_shake_tween"):
		var old: Tween = camera.get_meta(&"camera_shake_tween")
		if old and old.is_valid():
			old.kill()
	var tween := camera.create_tween()
	camera.set_meta(&"camera_shake_tween", tween)
	var dir := direction.normalized()
	var side := dir.orthogonal()
	# Hard first hit, then smaller rebounds with a little sideways wobble.
	var steps := 4
	var step_time := duration / float(steps + 1)
	tween.tween_property(camera, "offset", dir * strength, step_time * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in steps:
		var amount := strength * pow(0.45, i + 1) * (-1.0 if i % 2 == 0 else 1.0)
		var wobble := side * strength * 0.25 * pow(0.5, i) * randf_range(-1.0, 1.0)
		tween.tween_property(camera, "offset", dir * amount + wobble, step_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "offset", Vector2.ZERO, step_time * 0.5)
