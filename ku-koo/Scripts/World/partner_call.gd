class_name PartnerCall
extends Node2D
## The partner's coo. Placed at "home"; she is never seen in town, only heard.
## Answers the pigeon's coo; levels can also make her call on cue (the
## opening). The AudioStreamPlayer2D pans it in stereo and makes it louder as
## the pigeon gets closer.

signal called(from_position: Vector2)
## She called back because she heard the pigeon coo.
signal answered(from_position: Vector2)

@export var voice: AudioStreamPlayer2D
@export var listener: CooListener
## Off: she only calls when a level asks her to, or to answer the pigeon.
## On: she also calls by herself every few seconds (the old demo loop).
@export var auto_calls: bool = false
## Random seconds between spontaneous calls (only with auto_calls).
@export var call_interval: Vector2 = Vector2(9.0, 14.0)
@export var first_call_delay: float = 1.5
## She is far away: her coo goes through the "Far" bus (muffled, with an echo).
@export var sounds_far: bool = true

var _timer: Timer


func _ready() -> void:
	if voice and sounds_far:
		voice.bus = AudioBuses.far()
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timer)
	if listener:
		listener.heard.connect(_on_heard)
	if auto_calls:
		_timer.start(first_call_delay)


func call_out() -> void:
	if voice:
		voice.play()
	called.emit(global_position)


func _on_timer() -> void:
	call_out()
	_timer.start(randf_range(call_interval.x, call_interval.y))


func _on_heard(_pigeon: Pigeon) -> void:
	call_out()
	answered.emit(global_position)
	if auto_calls:
		_timer.start(randf_range(call_interval.x, call_interval.y))
