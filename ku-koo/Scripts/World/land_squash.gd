class_name LandSquash
extends Node
## Makes something soft give under the pigeon. Add it as a child of the art
## (a sack, a cushion): when the pigeon lands on [member platform], the art
## squashes down a little and springs back. The art's origin should be at its
## bottom, so it squashes into whatever it sits on.

@export var pigeon: Pigeon
## The body the pigeon lands on (the collision of the soft thing).
@export var platform: PhysicsBody2D
## How far it gives: 0.1 = 10% shorter (and a little wider) at the deepest point.
@export_range(0.0, 0.5) var amount: float = 0.1
## A crash landing (the fall from the string) squashes it this much harder.
@export var crash_multiplier: float = 1.8

var _art: Node2D
var _base: Vector2 = Vector2.ONE
var _tween: Tween


func _ready() -> void:
	_art = get_parent() as Node2D
	if _art:
		_base = _art.scale
	if pigeon:
		pigeon.action.connect(_on_action)


func _on_action(action_name: StringName) -> void:
	if _art == null or (action_name != &"land" and action_name != &"crash_land"):
		return
	if not _pigeon_is_on_platform():
		return
	var a := amount * (crash_multiplier if action_name == &"crash_land" else 1.0)
	if _tween:
		_tween.kill()
	_art.scale = _base
	_tween = create_tween()
	_tween.tween_property(_art, "scale", Vector2(_base.x * (1.0 + a * 0.6), _base.y * (1.0 - a)), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_art, "scale", _base, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pigeon_is_on_platform() -> bool:
	for i in pigeon.get_slide_collision_count():
		if pigeon.get_slide_collision(i).get_collider() == platform:
			return true
	return false
