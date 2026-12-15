class_name SpeechBubble
extends CloudText
## Floating text above a character, drifting in and out like a little cloud.
## It stands in for sounds ("ku-kooo", "miau?") so they read with the volume off.

@export var anchor: Vector2 = Vector2(0, -40)
@export var font_size: int = 16
@export var default_duration: float = 1.2

var _say_id: int = 0


func _ready() -> void:
	set_style(font_size)
	base_scale = Vector2(0.5, 0.5)
	appear_time = 0.5
	vanish_time = 1.1
	rise = 6.0


func say(message: String, duration: float = -1.0) -> void:
	if duration < 0.0:
		duration = default_duration
	text = message
	# Centred just above the anchor point.
	reset_size()
	place(anchor - Vector2(0, size.y * base_scale.y * 0.5))
	appear()
	_say_id += 1
	var id := _say_id
	await get_tree().create_timer(duration).timeout
	if id == _say_id:
		vanish()
