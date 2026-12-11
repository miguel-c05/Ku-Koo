class_name Actor
extends Node2D
## A person in the town: faceless, painted as shape and posture (style guide),
## so body language does all the acting. Scripted scenes drive it with
## awaitable calls: walk_to, walk_path, say, cough, rattle, look_around.
## Origin = between the feet. Placeholder art is a Sprite2D; for real art,
## swap the texture (or put an AnimatedSprite2D in [member sprite]).
## With an AnimatedSprite2D (e.g. AnchoredSprite) the actor plays the
## animations named below when they exist: walk/idle all the time, and the
## others during cough, look_around, bend, rattle and say. Missing ones fall
## back to the old tweened movement.

signal arrived

@export var sprite: Node2D
@export var voice: EventSound
@export var speaker_name: String = ""
@export var walk_speed: float = 55.0
## Slow breathing (scale) so a standing person never looks frozen.
@export var breathe_amplitude: float = 0.012
## The texture faces right when not flipped.
@export var faces_right: bool = true

@export_group("Animations")
@export var idle_animation: StringName = &"idle"
@export var walk_animation: StringName = &"walk"
@export var cough_animation: StringName = &"cough"
@export var look_animation: StringName = &"look"
@export var reach_animation: StringName = &"reach"
@export var rattle_animation: StringName = &"rattle"
@export var say_animation: StringName = &"shout"
@export_group("")

var is_walking: bool = false
var facing: int = 1

var _t: float = 0.0
var _rest: Vector2
var _base_scale: Vector2
var _move_tween: Tween
## One-shot pose playing now (cough, reach...), over walk/idle.
var _pose: StringName = &""
var _pose_id: int = 0


func _ready() -> void:
	if sprite == null:
		sprite = get_node_or_null(^"Sprite2D") as Node2D
	if sprite:
		_rest = sprite.position
		_base_scale = sprite.scale
	_t = randf() * 10.0


func _process(delta: float) -> void:
	if sprite == null:
		return
	_t += delta
	var breathe := 1.0 + sin(_t * 2.1) * breathe_amplitude
	sprite.scale = Vector2(_base_scale.x * (-1.0 if _flipped() else 1.0), _base_scale.y * breathe)
	# A painted walk cycle already has its own bob and sway; adding the
	# placeholder wobble on top makes the head rock back and forth.
	if is_walking and not _has_anim(walk_animation):
		sprite.position.y = _rest.y - absf(sin(_t * 9.0)) * 2.5
		sprite.rotation = sin(_t * 9.0) * 0.03
	else:
		sprite.position.y = lerpf(sprite.position.y, _rest.y, 0.2)
		sprite.rotation = lerpf(sprite.rotation, 0.0, 0.2)
	var anim := sprite as AnimatedSprite2D
	if anim and _pose == &"":
		var want := walk_animation if is_walking and _has_anim(walk_animation) else idle_animation
		if _has_anim(want) and (anim.animation != want or not anim.is_playing()):
			anim.play(want)


func _has_anim(anim: StringName) -> bool:
	var a := sprite as AnimatedSprite2D
	return a != null and anim != &"" and a.sprite_frames != null and a.sprite_frames.has_animation(anim)


## Plays a one-shot animation for [param time] seconds, then back to
## walk/idle. Returns false (and does nothing) if there is no such animation.
func play_pose(anim: StringName, time: float) -> bool:
	if not _has_anim(anim):
		return false
	_pose_id += 1
	var id := _pose_id
	_pose = anim
	(sprite as AnimatedSprite2D).play(anim)
	get_tree().create_timer(time).timeout.connect(func() -> void:
		if _pose_id == id:
			_pose = &"")
	return true


func _flipped() -> bool:
	return (facing < 0) == faces_right


func face(dir: int) -> void:
	if dir != 0:
		facing = signi(dir)


func face_towards(x: float) -> void:
	face(int(signf(x - global_position.x)))


## Walks (or climbs, if [param to] is higher) to a global position.
func walk_to(to: Vector2, speed: float = -1.0) -> void:
	if speed <= 0.0:
		speed = walk_speed
	face_towards(to.x)
	var dist := global_position.distance_to(to)
	if dist < 0.5:
		return
	is_walking = true
	if _move_tween:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "global_position", to, dist / speed)
	await _move_tween.finished
	is_walking = false
	arrived.emit()


func walk_path(points: Array, speed: float = -1.0) -> void:
	for p in points:
		await walk_to(p, speed)


func stop() -> void:
	if _move_tween:
		_move_tween.kill()
	is_walking = false


## Shows a subtitle and waits until it has been read.
func say(pt: String, en: String = "", duration: float = 2.6) -> void:
	play_pose(say_animation, minf(duration, 1.4))
	var subs := Subtitles.find(self)
	if subs:
		subs.show_line(pt, en, duration, speaker_name)
	await get_tree().create_timer(duration).timeout


func cough() -> void:
	if voice:
		voice.play_event()
	if sprite == null or play_pose(cough_animation, 1.0):
		return
	var tween := create_tween()
	for i in 3:
		tween.tween_property(sprite, "rotation", 0.08 * facing, 0.09)
		tween.tween_property(sprite, "rotation", 0.0, 0.14)


## Shakes in place (rattling a gate, scrubbing laundry).
func rattle(time: float = 0.6, amount: float = 1.5) -> void:
	if sprite == null:
		return
	if play_pose(rattle_animation, time):
		await get_tree().create_timer(time).timeout
		return
	var tween := create_tween()
	var steps := int(time / 0.06)
	for i in steps:
		tween.tween_property(sprite, "position:x", _rest.x + (amount if i % 2 == 0 else -amount), 0.06)
	tween.tween_property(sprite, "position:x", _rest.x, 0.06)
	await tween.finished


## Turns one way, then the other (patting pockets, hearing the keys).
func look_around() -> void:
	play_pose(look_animation, 1.0)
	var start := facing
	face(-start)
	await get_tree().create_timer(0.5).timeout
	face(start)
	await get_tree().create_timer(0.5).timeout


## Bends down (picking something up) and comes back up.
func bend() -> void:
	if sprite == null:
		return
	if play_pose(reach_animation, 0.85):
		await get_tree().create_timer(0.85).timeout
		return
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", 0.45 * facing, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.25)
	tween.tween_property(sprite, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	await tween.finished
