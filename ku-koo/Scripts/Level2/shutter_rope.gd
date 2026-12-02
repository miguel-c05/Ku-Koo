@tool
class_name ShutterRope
extends PushableBody
## A shutter raised by a rope over a pulley (level 2: the woman's window and
## Senhor João's; reused later for the factory hatch). Origin = the rope's
## free end. The pigeon grips it with a peck (child GrabInteractable):
##   - Gripping jerks the shutter up a little.
##   - Walking away from the window while holding it keeps the shutter up,
##     since the rope runs over the pulley.
##   - Letting go drops the shutter with a bang ([signal dropped]).
##   - Letting go (pecking) at the hook loops the rope on it: the shutter
##     stays open ([signal hooked]).
## The woman's window uses [method pull_to_hook] instead (scripted).

signal gripped
signal dropped(times: int)
signal hooked

## The shutter art; it rises by [member rise_height] when fully open.
@export var shutter: Node2D
## Distance from the shutter node's origin down to the visible top edge of its
## art (the original shutter image has empty canvas above the slats).
@export var shutter_top_offset: float = 0.0
@export var pulley: Node2D
## Where the rope is looped on (a hook on the wall or the railing post).
## Its distance from the rope's end sets how far the rope can be pulled.
@export var hook: Node2D
@export var rise_height: float = 100.0
## How far the shutter jerks up the moment the rope is gripped (0..1).
@export_range(0.0, 1.0) var grip_lift: float = 0.18
## How close to the hook the rope's end must be to loop it on.
@export var hook_reach: float = 16.0
## Fallback when there is no hook.
@export var pull_distance: float = 120.0
@export var color: Color = Color(0.72, 0.6, 0.42)
@export var width: float = 1.6
@export var bang_sound: EventSound
@export var squeak_sound: EventSound

## 0 closed, 1 fully open.
var openness: float = 0.0:
	set(value):
		openness = clampf(value, 0.0, 1.0)
		_apply_openness()
var is_hooked: bool = false
var drops: int = 0

var _start: Vector2
var _shutter_closed: Vector2
var _dir: int = -1
var _tween: Tween


func _ready() -> void:
	_start = position
	collision_layer = 0
	collision_mask = 0
	if shutter:
		_shutter_closed = shutter.position
	if hook:
		var dx := hook.global_position.x - global_position.x
		_dir = int(signf(dx)) if not is_zero_approx(dx) else -1
		pull_distance = absf(dx)


func _process(_delta: float) -> void:
	queue_redraw()


func _physics_process(_delta: float) -> void:
	pass  # hangs from the pulley; no gravity


func get_offset() -> float:
	return (position.x - _start.x) * _dir


func slide_by(dx: float) -> float:
	if is_hooked:
		return 0.0
	var offset := get_offset()
	var new_offset := clampf(offset + dx * _dir, 0.0, pull_distance)
	var applied := (new_offset - offset) * _dir
	position.x += applied
	openness = grip_lift + (1.0 - grip_lift) * (new_offset / maxf(pull_distance, 1.0))
	return applied


func on_grabbed(pigeon: Pigeon) -> void:
	super(pigeon)
	if _tween:
		_tween.kill()
	if squeak_sound:
		squeak_sound.play_event()
	var tween := create_tween()
	tween.tween_property(self, "openness", maxf(openness, grip_lift), 0.12).set_trans(Tween.TRANS_BACK)
	gripped.emit()


func on_released(pigeon: Pigeon) -> void:
	super(pigeon)
	if get_offset() >= pull_distance - hook_reach and hook:
		hook_now()
	else:
		drop_shutter()


## Loops the rope on the hook; the shutter stays open for good.
func hook_now() -> void:
	if is_hooked:
		return
	is_hooked = true
	if hook:
		position.x = _start.x + pull_distance * _dir
	openness = 1.0
	for child in get_children():
		if child is Interactable:
			(child as Interactable).enabled = false
	if squeak_sound:
		squeak_sound.play_event()
	hooked.emit()


## Let go: the rope runs back over the pulley and the shutter falls.
func drop_shutter() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel()
	_tween.tween_property(self, "position", _start, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "openness", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _tween.finished
	if openness <= 0.01 and get_offset() < 1.0:
		drops += 1
		if bang_sound:
			bang_sound.play_event()
		dropped.emit(drops)


## Scripted pull (the woman shows how it is done): the rope's end walks to the
## hook over [param duration] seconds and is looped on it.
func pull_to_hook(duration: float = 2.0) -> void:
	if squeak_sound:
		squeak_sound.play_event()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(o: float) -> void:
		position.x = _start.x + o * _dir
		openness = o / maxf(pull_distance, 1.0), 0.0, pull_distance, duration).set_trans(Tween.TRANS_SINE)
	await _tween.finished
	hook_now()


func _apply_openness() -> void:
	if shutter and is_node_ready():
		shutter.position = _shutter_closed + Vector2(0, -rise_height * openness)


func _draw() -> void:
	if pulley == null:
		draw_circle(Vector2.ZERO, 2.5, color.darkened(0.2))
		return
	var p := to_local(pulley.global_position)
	draw_line(Vector2.ZERO, p, color, width)
	if shutter:
		# The other end of the rope holds the shutter's top edge.
		var top := to_local(shutter.global_position + Vector2(0, shutter_top_offset))
		draw_line(p, Vector2(p.x, top.y), color, width)
	draw_circle(Vector2.ZERO, 2.5, color.darkened(0.2))
