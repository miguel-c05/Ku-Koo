class_name SackDrop
extends Node2D
## Level 1, hanging room: a grain sack hoisted up to the ceiling beam. Its rope
## is tied to the stool's right leg, runs up through the eye of an iron hook,
## along the beam, through a second hook and down to the sack, which sways a
## little. Peck the knot: the rope comes loose, the sack drops onto the crate
## below (the step that was missing on the way to the window) and drags the
## rope up through the hooks, where it stays hanging like a real rope.
## All points are relative to this node.

signal dropped

## The sack: a PlaceholderBlock (starts with solid = false) with its art.
@export var sack: PlaceholderBlock
@export var sack_art: Sprite2D
@export var rope: Line2D
@export var knot: BreakableInteractable
## The knot drawn on the stool leg; it goes when the knot is undone.
@export var knot_art: CanvasItem
@export var thud: AudioStreamPlayer2D

@export_group("Rope")
## Where the rope is tied: the stool's right leg.
@export var tie_point: Vector2 = Vector2(476, -6)
## The eyes of the two hooks the rope runs through.
@export var eye_left: Vector2 = Vector2(476, -262)
@export var eye_right: Vector2 = Vector2(584, -262)
## From the right eye down to the sack's neck.
@export var hang_length: float = 60.0
## A little extra length on each span, so the rope sags slightly.
@export var slack: float = 1.01
@export var rope_gravity: float = 900.0
@export var iterations: int = 12

@export_group("Sack")
## The tied neck of the sack, relative to the sack's top-left corner.
@export var sack_neck: Vector2 = Vector2(16.5, -6.4)
## A slow, small sway while it hangs.
@export var swing_degrees: float = 3.0
@export var swing_period: float = 3.4
## Where the sack's top-left corner ends up (resting on the crate).
@export var landing: Vector2 = Vector2(568, -96)
@export var fall_time: float = 0.42

## The rope is three spans joined at the hooks' eyes, which it is threaded
## through: knot -> left eye, left eye -> right eye, right eye -> sack.
## Each span is its own little Verlet chain. When the sack falls, rope slides
## through the eyes: the sack's span gets longer and the knot's span shorter.
const SPAN_POINTS: Array[int] = [26, 18, 10]

var _p: Array[PackedVector2Array] = []
var _o: Array[PackedVector2Array] = []
var _len: Array[float] = [0.0, 0.0, 0.0]
var _total: float = 0.0
var _tied: bool = true
var _hanging: bool = true
var _t: float = 0.0


func _ready() -> void:
	if knot:
		knot.broken.connect(_on_knot_broken)
	sack.position = eye_right + Vector2(0, hang_length) - sack_neck
	_len = [tie_point.distance_to(eye_left) * slack, eye_left.distance_to(eye_right) * slack, hang_length * slack]
	_total = _len[0] + _len[1] + _len[2]
	var ends := [[tie_point, eye_left], [eye_left, eye_right], [eye_right, _neck()]]
	for i in 3:
		var pts := PackedVector2Array()
		var a: Vector2 = ends[i][0]
		var b: Vector2 = ends[i][1]
		for n in SPAN_POINTS[i]:
			pts.append(a.lerp(b, float(n) / (SPAN_POINTS[i] - 1)))
		_p.append(pts)
		_o.append(pts.duplicate())


func _neck() -> Vector2:
	return sack.position + sack_neck


func _physics_process(delta: float) -> void:
	if _hanging:
		# Sways slowly around the right hook, as if just settling.
		_t += delta
		var angle := deg_to_rad(swing_degrees) * sin(TAU * _t / swing_period)
		var neck := eye_right + Vector2(sin(angle), cos(angle)) * hang_length
		sack.position = neck - sack_neck
		if sack_art:
			sack_art.rotation = -angle
	else:
		# The falling sack pulls rope through the eyes: its span grows,
		# the loose span on the knot's side shrinks by the same amount.
		_len[2] = maxf(_neck().distance_to(eye_right), hang_length) * slack
		_len[0] = maxf(_total - _len[1] - _len[2], 4.0)
	# Knot side: tied at the stool until pecked, then a loose end under the left eye.
	var knot_end: Variant = null
	if _tied:
		knot_end = tie_point
	_simulate_span(0, knot_end, eye_left, delta)
	_simulate_span(1, eye_left, eye_right, delta)
	if _hanging:
		# The sack's weight keeps its rope straight from the hook to the neck,
		# so the whole rope swings with it from the ceiling.
		_straight_span(2, eye_right, _neck())
	else:
		_simulate_span(2, eye_right, _neck(), delta)
	if rope:
		var all := _p[0].duplicate()
		for i in [1, 2]:
			for n in range(1, _p[i].size()):
				all.append(_p[i][n])
		rope.points = all


## Lays a span out straight between two points (a rope pulled taut).
func _straight_span(i: int, start: Vector2, end: Vector2) -> void:
	var pts := _p[i]
	var last := pts.size() - 1
	for n in pts.size():
		pts[n] = start.lerp(end, float(n) / last)
	_p[i] = pts
	_o[i] = pts.duplicate()


## One span: [param start] and [param end] pin its two ends (null = free end).
func _simulate_span(i: int, start: Variant, end: Variant, delta: float) -> void:
	var pts := _p[i]
	var old := _o[i]
	var last := pts.size() - 1
	var seg := _len[i] / float(last)
	for n in pts.size():
		var cur := pts[n]
		var v := (cur - old[n]) * 0.985
		old[n] = cur
		pts[n] = cur + v + Vector2(0, rope_gravity) * delta * delta
	for _k in iterations:
		if start != null:
			pts[0] = start
		if end != null:
			pts[last] = end
		# A rope can go slack but never stretch.
		for n in last:
			var d := pts[n + 1] - pts[n]
			var dist := d.length()
			if dist <= seg:
				continue
			var fix := d * ((dist - seg) / dist)
			var a_pinned := n == 0 and start != null
			var b_pinned := n + 1 == last and end != null
			if a_pinned and not b_pinned:
				pts[n + 1] -= fix
			elif b_pinned and not a_pinned:
				pts[n] += fix
			elif not a_pinned and not b_pinned:
				pts[n] += fix * 0.5
				pts[n + 1] -= fix * 0.5
	if start != null:
		pts[0] = start
	if end != null:
		pts[last] = end
	_p[i] = pts
	_o[i] = old


func _on_knot_broken() -> void:
	if not _tied:
		return
	_tied = false
	# The freed end jumps a little as the tension goes out of it.
	var loose := _o[0]
	loose[0] = _p[0][0] + Vector2(0, 10)
	_o[0] = loose
	if knot_art:
		var fade := create_tween()
		fade.tween_property(knot_art, "modulate:a", 0.0, 0.2)
	_hanging = false
	var fall := create_tween().set_parallel()
	fall.tween_property(sack, "position", landing, fall_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if sack_art:
		fall.tween_property(sack_art, "rotation", 0.0, fall_time)
	await fall.finished
	_land()


func _land() -> void:
	sack.make_solid()
	if thud:
		thud.play()
	CameraShake.kick(get_viewport().get_camera_2d(), 3.0, 0.25)
	if sack_art:
		# Squash from the bottom: re-anchor the art at its base first (same picture).
		var bottom := Vector2(16.5, 28.0)
		var k := sack_art.scale.y
		sack_art.offset = Vector2(sack_art.offset.x, sack_art.offset.y - (bottom.y - sack_art.position.y) / k)
		sack_art.position = bottom
		var base := sack_art.scale
		var squash := create_tween()
		squash.tween_property(sack_art, "scale", Vector2(base.x * 1.12, base.y * 0.86), 0.07)
		squash.tween_property(sack_art, "scale", base, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	dropped.emit()
