class_name Wisp
extends Sprite2D
## Steam or smoke that keeps rising and thinning away (the washing tank in
## the cold morning, a chimney): the sprite drifts up and sideways while it
## fades out, then starts again from the bottom.

@export var rise: float = 40.0
@export var drift: float = 10.0
@export var life: float = 4.0
@export var max_alpha: float = 0.35
## Grows a little as it rises.
@export var grow: float = 0.3

var _t: float = 0.0
var _start: Vector2
var _scale: Vector2


func _ready() -> void:
	_start = position
	_scale = scale
	_t = randf() * life


func _process(delta: float) -> void:
	_t = fmod(_t + delta, life)
	var u := _t / life
	position = _start + Vector2(sin(u * PI * 1.5) * drift, -rise * u)
	scale = _scale * (1.0 + grow * u)
	# Fades in quickly, then thins away.
	modulate.a = max_alpha * minf(u * 5.0, 1.0) * (1.0 - u)
