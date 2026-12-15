class_name TextureCycle
extends Sprite2D
## Plays a few painted frames on a plain Sprite2D, over and over (the dust
## drifting in a light shaft, a flickering pool of light). The frames come
## from the artist's animated PNGs, split into separate images.

@export var frames: Array[Texture2D] = []
@export var fps: float = 2.0
## Starts on a random frame so two of them never beat together.
@export var start_random: bool = true

var _t: float = 0.0
var _i: int = 0


func _ready() -> void:
	if frames.is_empty():
		return
	if start_random:
		_i = randi() % frames.size()
	texture = frames[_i]


func _process(delta: float) -> void:
	if frames.size() < 2 or fps <= 0.0:
		return
	_t += delta
	if _t >= 1.0 / fps:
		_t = 0.0
		_i = (_i + 1) % frames.size()
		texture = frames[_i]
