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
## Rope texture (a horizontal strip), drawn along the rope like the Level 1
## ropes. Empty: a plain line in [member color].
@export var rope_texture: Texture2D
## Rope thickness when textured.
@export var rope_width: float = 2.4
## Knot drawn at the rope's free end, at the shutter, and on the hook.
@export var rope_knot: Texture2D
@export var knot_height: float = 8.0
@export_group("Rope feel")
## The free length behaves like a real rope (as in Level 1): it sags and swings.
@export var rope_points: int = 14
## How much longer the rope is than the straight line (1 = taut).
@export var rope_slack: float = 1.06
@export var rope_gravity: float = 700.0
@export_range(0.9, 1.0) var rope_damping: float = 0.985
@export_group("")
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
var _pts: PackedVector2Array = PackedVector2Array()
var _prev: PackedVector2Array = PackedVector2Array()
var _floor_y: float = 0.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_start = position
	_floor_y = global_position.y + 1.0
	collision_layer = 0
	collision_mask = 0
	if shutter:
		_shutter_closed = shutter.position
	if hook:
		var dx := hook.global_position.x - global_position.x
		_dir = int(signf(dx)) if not is_zero_approx(dx) else -1
		pull_distance = absf(dx)


func _process(delta: float) -> void:
	_simulate(minf(delta, 1.0 / 30.0))
	queue_redraw()


## Where the rope's free end is: in the beak / on the floor, or on the hook.
func _free_end() -> Vector2:
	if is_hooked and hook:
		return hook.global_position
	return global_position


func _simulate(delta: float) -> void:
	if pulley == null:
		return
	var a := _free_end()
	var b := pulley.global_position
	var n := maxi(rope_points, 3)
	if _pts.size() != n:
		_pts.resize(n)
		_prev.resize(n)
		for i in n:
			_pts[i] = a.lerp(b, float(i) / (n - 1))
			_prev[i] = _pts[i]
	var seg := a.distance_to(b) * rope_slack / (n - 1)
	for i in range(1, n - 1):
		var p := _pts[i]
		var v := (p - _prev[i]) * rope_damping
		_prev[i] = p
		_pts[i] = p + v + Vector2(0, rope_gravity * delta * delta)
	for _k in 14:
		_pts[0] = a
		_pts[n - 1] = b
		for i in n - 1:
			var d := _pts[i + 1] - _pts[i]
			var dist := d.length()
			if dist < 0.0001:
				continue
			var fix := d * (1.0 - seg / dist) * 0.5
			if i > 0:
				_pts[i] += fix
			if i + 1 < n - 1:
				_pts[i + 1] -= fix
		for i in range(1, n - 1):
			_pts[i].y = minf(_pts[i].y, _floor_y)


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
	var u := 0.0
	if _pts.size() >= 2:
		for i in _pts.size() - 1:
			u = _rope(to_local(_pts[i]), to_local(_pts[i + 1]), u)
	else:
		u = _rope(to_local(_free_end()), p, u)
	if shutter:
		# The other end of the rope holds the shutter's top edge, tied on.
		var top := to_local(shutter.global_position + Vector2(0, shutter_top_offset))
		_rope(p, Vector2(p.x, top.y), u)
		_knot(Vector2(p.x, top.y))
	_knot(to_local(_free_end()))


func _knot(at: Vector2) -> void:
	if rope_knot == null:
		draw_circle(at, 2.0, color.darkened(0.2))
		return
	var size := rope_knot.get_size()
	var h := knot_height
	var w := h * size.x / size.y
	draw_texture_rect(rope_knot, Rect2(at - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), false)


## One straight piece of rope, textured if there is a texture. [param u] is
## how far along the texture the piece starts; returns where it ends, so the
## pieces join up.
func _rope(a: Vector2, b: Vector2, u: float = 0.0) -> float:
	if rope_texture == null:
		draw_line(a, b, color, width)
		return u
	var along := b - a
	var length := along.length()
	if length < 0.01:
		return u
	var n := along.orthogonal().normalized() * rope_width * 0.5
	var tex := rope_texture.get_size()
	var u2 := u + length / (tex.x * rope_width / tex.y)
	draw_colored_polygon(PackedVector2Array([a + n, b + n, b - n, a - n]), Color.WHITE,
		PackedVector2Array([Vector2(u, 0), Vector2(u2, 0), Vector2(u2, 1), Vector2(u, 1)]), rope_texture)
	return u2
