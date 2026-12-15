@tool
class_name Hunter
extends Node2D
## The hunter in the workroom, seen from behind through the doorway
## (level 1, beats 8-10). He chops in a loop; every few seconds the chopping
## stops, a beat later he looks over his shoulder for about two seconds, then
## turns back. While he looks, a pigeon standing in a [LightZone] and not in a
## [HidingSpot] is caught.
##
## Art: an AnimatedSprite2D as [member sprite] with animations chop, pause,
## look, turn and reach (Assets/Sprites/Level1/Hunter/hunter_frames.tres).
## "chop" is one swing starting at the impact frame and is restarted on every
## chop, so it stays in sync with the cleaver sound. Its frame durations carry
## the weight: the cleaver stays down after the hit, comes up slowly, hangs at
## the top (anticipation) and falls in a single short frame. On each impact the
## body squashes and sinks a little and the camera gets a jolt that fades with
## the pigeon's distance. Without a sprite, a placeholder is drawn in _draw().

signal phase_changed(phase: Phase)
signal caught_pigeon(pigeon: Pigeon)

enum Phase { CHOP, PAUSE, LOOK, TURN_BACK, REACH }

@export var pigeon: Pigeon
@export var sprite: AnimatedSprite2D
@export var chop_sound: EventSound
@export var turn_sound: EventSound
## Seconds of chopping before each look (random in range).
@export var chop_time: Vector2 = Vector2(2.6, 4.0)
## The warning beat: chopping stops, then he looks.
@export var pause_time: float = 0.6
@export var look_time: float = 2.0
@export var turn_back_time: float = 0.4
## One full swing, impact to impact. Slow enough to read as a heavy cleaver.
@export var chop_interval: float = 0.9
@export_group("Impact")
## Camera jolt on each chop, in world pixels, when the pigeon is close.
@export var impact_shake: float = 1.8
## The jolt fades from full at x pixels from the pigeon to nothing at y.
@export var shake_range: Vector2 = Vector2(350.0, 1100.0)
## Squash on impact (0.05 = 5% shorter, a bit wider), recovers right after.
@export var impact_squash: float = 0.05
## How far the body sinks on impact, in the hunter's local pixels.
@export var impact_sink: float = 4.0
@export_group("Hearing")
## A coo closer than this (pixels) gives the pigeon away: he stops, turns round
## at once and catches it, in the light or in the shadow.
@export var hearing_range: float = 300.0
@export_group("")
@export var active: bool = true
## Light zones this hunter watches (LightZone.zone_group).
@export var zone_group: StringName = &"light_zones"

var phase: Phase = Phase.CHOP

var _timer: float = 3.0
var _chop_timer: float = 0.0
var _arm: float = 0.0  # 0 raised, 1 down (placeholder chop)
var _look: float = 0.0  # 0 back turned, 1 looking over the shoulder
var _reach: float = 0.0
var _base_scale: Vector2 = Vector2.ONE
var _base_position: Vector2 = Vector2.ZERO
var _impact_tween: Tween
var _heard_coo: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_base_scale = scale
	_base_position = position
	_set_phase(Phase.CHOP, randf_range(chop_time.x, chop_time.y))
	# The pigeon sets up its abilities after the hunter is ready.
	_listen_for_coos.call_deferred()


func _listen_for_coos() -> void:
	if pigeon and pigeon.coo_ability:
		pigeon.coo_ability.cooed.connect(_on_pigeon_cooed)


## The pigeon cooed: if he is close enough to hear it, he turns round now.
func _on_pigeon_cooed(origin: Vector2, _radius: float) -> void:
	if not active or phase == Phase.REACH:
		return
	if origin.distance_to(global_position) > hearing_range:
		return
	_heard_coo = true
	if phase != Phase.LOOK:
		# A short stop, then he looks: no full warning beat this time.
		_set_phase(Phase.PAUSE, 0.25)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not active:
		return
	_timer -= delta
	match phase:
		Phase.CHOP:
			_chop_timer -= delta
			if _chop_timer <= 0.0:
				_chop_timer = chop_interval
				_arm = 1.0
				_restart_chop_animation()
				if chop_sound:
					chop_sound.play_event()
				_impact()
			if _timer <= 0.0:
				_set_phase(Phase.PAUSE, pause_time)
		Phase.PAUSE:
			if _timer <= 0.0:
				_set_phase(Phase.LOOK, look_time)
				if turn_sound:
					turn_sound.play_event()
		Phase.LOOK:
			if _heard_coo or is_pigeon_visible():
				_heard_coo = false
				_set_phase(Phase.REACH, 99.0)
				caught_pigeon.emit(pigeon)
			elif _timer <= 0.0:
				_set_phase(Phase.TURN_BACK, turn_back_time)
		Phase.TURN_BACK:
			if _timer <= 0.0:
				_set_phase(Phase.CHOP, randf_range(chop_time.x, chop_time.y))
		Phase.REACH:
			pass


func _process(delta: float) -> void:
	var looking := phase == Phase.LOOK or phase == Phase.REACH
	_look = move_toward(_look, 1.0 if looking else 0.0, delta * 5.0)
	_reach = move_toward(_reach, 1.0 if phase == Phase.REACH else 0.0, delta * 3.0)
	_arm = move_toward(_arm, 0.0, delta * 3.5)
	queue_redraw()


## True while he looks round and the pigeon is in the light, not hidden.
func is_pigeon_visible() -> bool:
	if pigeon == null:
		return false
	for spot in get_tree().get_nodes_in_group(&"hiding_spots"):
		if (spot as HidingSpot).contains(pigeon):
			return false
	for zone in get_tree().get_nodes_in_group(zone_group):
		if (zone as LightZone).contains(pigeon):
			return true
	return false


## After a catch: turn back to the block and start chopping again.
func resume(_arg: Variant = null) -> void:
	_heard_coo = false
	_set_phase(Phase.TURN_BACK, turn_back_time + 0.6)


func _set_phase(new_phase: Phase, duration: float) -> void:
	phase = new_phase
	_timer = duration
	if sprite and sprite.sprite_frames:
		var anim: StringName = [&"chop", &"pause", &"look", &"turn", &"reach"][new_phase]
		if sprite.sprite_frames.has_animation(anim):
			sprite.speed_scale = 1.0
			sprite.play(anim)
	phase_changed.emit(new_phase)


## The weight of the blow: squash and sink, then a camera jolt.
func _impact() -> void:
	if _impact_tween and _impact_tween.is_valid():
		_impact_tween.kill()
	scale = _base_scale * Vector2(1.0 + impact_squash * 0.5, 1.0 - impact_squash)
	position = _base_position + Vector2(0.0, impact_sink) * _base_scale
	_impact_tween = create_tween().set_parallel()
	_impact_tween.tween_property(self, "scale", _base_scale, 0.22) \
		.set_delay(0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_impact_tween.tween_property(self, "position", _base_position, 0.25) \
		.set_delay(0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if pigeon == null or impact_shake <= 0.0:
		return
	var distance := pigeon.global_position.distance_to(global_position)
	var near := 1.0 - clampf(inverse_lerp(shake_range.x, shake_range.y, distance), 0.0, 1.0)
	CameraShake.kick(get_viewport().get_camera_2d(), impact_shake * near, 0.24)


func _restart_chop_animation() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(&"chop"):
		return
	# Stretch one swing to fill the chop interval.
	var frames := sprite.sprite_frames
	var length := 0.0
	for i in frames.get_frame_count(&"chop"):
		length += frames.get_frame_duration(&"chop", i)
	length /= maxf(frames.get_animation_speed(&"chop"), 0.001)
	sprite.speed_scale = length / maxf(chop_interval, 0.05)
	sprite.stop()
	sprite.play(&"chop")


func _draw() -> void:
	if sprite and sprite.sprite_frames:
		return
	var coat := Color(0.25, 0.2, 0.18)
	var skin := Color(0.62, 0.48, 0.4)
	var red := Color(0.68, 0.12, 0.1)
	# Body from behind (origin = feet).
	draw_rect(Rect2(-26, -150, 52, 120), coat)
	draw_rect(Rect2(-22, -30, 18, 30), coat.darkened(0.3))
	draw_rect(Rect2(4, -30, 18, 30), coat.darkened(0.3))
	# Head turns towards the viewer when he looks.
	var head := Vector2(lerpf(0.0, -8.0, _look), -166)
	draw_circle(head, 16, skin.darkened(0.35 * (1.0 - _look)))
	if _look > 0.4:
		draw_circle(head + Vector2(-6, -2), 2.2, Color(0.08, 0.06, 0.05))
		draw_circle(head + Vector2(3, -2), 2.2, Color(0.08, 0.06, 0.05))
	# Red peaked hat.
	draw_colored_polygon(PackedVector2Array([head + Vector2(-18, -6), head + Vector2(18, -6), head + Vector2(2, -34)]), red)
	draw_rect(Rect2(head + Vector2(-20, -8), Vector2(40, 5)), red.darkened(0.2))
	# Arm: chopping on the block (right), or reaching out (left) when he catches.
	var shoulder := Vector2(20, -135)
	var hand := shoulder.lerp(Vector2(46, -78), _arm * 0.6 + 0.4)
	if _reach > 0.0:
		hand = hand.lerp(Vector2(-90, -40), _reach)
	draw_line(shoulder, hand, coat.lightened(0.1), 9.0)
	draw_circle(hand, 6, skin)
	if _reach < 0.5:
		draw_line(hand, hand + Vector2(14, -10), Color(0.7, 0.72, 0.75), 4.0)  # cleaver
