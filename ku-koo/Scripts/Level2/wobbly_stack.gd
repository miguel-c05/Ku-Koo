@tool
class_name WobblyStack
extends PlaceholderBlock
## The top of the stack of plates in Senhor João's kitchen (level 2,
## mechanic 11): a one-way ledge that wobbles while the pigeon stands on it,
## more and more; standing still on it too long tips the pigeon off.
## The art in [member visual] rocks with it.

signal tipped

@export var visual: Node2D
## Seconds the pigeon can stay on it.
@export var tip_time: float = 1.4
@export var max_wobble_degrees: float = 9.0
@export var tip_velocity: Vector2 = Vector2(-150, -90)
@export var wobble_sound: EventSound

@export var pigeon: Pigeon

var _on_time: float = 0.0
var _t: float = 0.0
var _sound_cooldown: float = 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	_sound_cooldown = maxf(_sound_cooldown - delta, 0.0)
	if pigeon == null:
		return
	var standing := _is_standing_on(pigeon)
	if standing:
		_on_time += delta
		if _sound_cooldown <= 0.0 and wobble_sound:
			wobble_sound.play_event()
			_sound_cooldown = 0.5
		if _on_time >= tip_time:
			_tip()
	else:
		_on_time = maxf(_on_time - delta * 2.0, 0.0)
	if visual:
		var k := clampf(_on_time / tip_time, 0.0, 1.0)
		visual.rotation = deg_to_rad(sin(_t * (10.0 + 10.0 * k)) * max_wobble_degrees * (0.15 + 0.85 * k) * (1.0 if standing or _on_time > 0.0 else 0.0))


func _is_standing_on(p: Pigeon) -> bool:
	if not p.is_on_floor():
		return false
	var local := p.global_position - global_position
	return local.x >= -6.0 and local.x <= size.x + 6.0 and absf(local.y) <= 3.0


func _tip() -> void:
	_on_time = 0.0
	set_solid(false)
	# Thrown off backwards.
	pigeon.velocity = Vector2(tip_velocity.x * pigeon.facing, tip_velocity.y)
	tipped.emit()
	if wobble_sound:
		wobble_sound.play_event()
	await get_tree().create_timer(0.35).timeout
	set_solid(true)
