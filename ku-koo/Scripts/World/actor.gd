class_name Actor
extends Node2D
## A person in the town: faceless, painted as shape and posture (style guide),
## so body language does all the acting. Scripted scenes drive it with
## awaitable calls: walk_to, walk_path, say, cough, rattle, look_around.
## Origin = between the feet. Placeholder art is a Sprite2D; for real art,
## swap the texture (or put an AnimatedSprite2D in [member sprite]).

signal arrived

@export var sprite: Node2D
@export var voice: EventSound
@export var speaker_name: String = ""
@export var walk_speed: float = 55.0
## Slow breathing (scale) so a standing person never looks frozen.
@export var breathe_amplitude: float = 0.012
## The texture faces right when not flipped.
@export var faces_right: bool = true

var is_walking: bool = false
var facing: int = 1

var _t: float = 0.0
var _rest: Vector2
var _base_scale: Vector2
var _move_tween: Tween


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
	if is_walking:
		sprite.position.y = _rest.y - absf(sin(_t * 9.0)) * 2.5
		sprite.rotation = sin(_t * 9.0) * 0.03
	else:
		sprite.position.y = lerpf(sprite.position.y, _rest.y, 0.2)
		sprite.rotation = lerpf(sprite.rotation, 0.0, 0.2)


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
	var subs := Subtitles.find(self)
	if subs:
		subs.show_line(pt, en, duration, speaker_name)
	await get_tree().create_timer(duration).timeout


func cough() -> void:
	if voice:
		voice.play_event()
	if sprite == null:
		return
	var tween := create_tween()
	for i in 3:
		tween.tween_property(sprite, "rotation", 0.08 * facing, 0.09)
		tween.tween_property(sprite, "rotation", 0.0, 0.14)


## Shakes in place (rattling a gate, scrubbing laundry).
func rattle(time: float = 0.6, amount: float = 1.5) -> void:
	if sprite == null:
		return
	var tween := create_tween()
	var steps := int(time / 0.06)
	for i in steps:
		tween.tween_property(sprite, "position:x", _rest.x + (amount if i % 2 == 0 else -amount), 0.06)
	tween.tween_property(sprite, "position:x", _rest.x, 0.06)
	await tween.finished


## Turns one way, then the other (patting pockets, hearing the keys).
func look_around() -> void:
	var start := facing
	face(-start)
	await get_tree().create_timer(0.5).timeout
	face(start)
	await get_tree().create_timer(0.5).timeout


## Bends down (picking something up) and comes back up.
func bend() -> void:
	if sprite == null:
		return
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", 0.45 * facing, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.25)
	tween.tween_property(sprite, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	await tween.finished
