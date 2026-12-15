class_name Pigeon
extends CharacterBody2D
## The pigeon (player character).
##
## This script owns only the movement physics: walk, hop, one short air flap
## followed by a slowed fall, and look up/down. The other actions live in
## child components:
##   - [PeckAbility]  (peck, interact)
##   - [CooAbility]   (coo)
##   - [BeakHold]     (carry one object, grip/push/pull)
##
## Presentation never lives here. Visuals and audio listen to [signal action]
## (one-shot events) and read [member state] (continuous state), so the
## placeholder art and sound can be replaced without touching gameplay.
##
## Action names emitted through [signal action]:
##   &"jump", &"flap", &"land", &"step", &"peck", &"peck_hit", &"coo",
##   &"pick_up", &"drop", &"give", &"grab", &"release"

signal action(action_name: StringName)
signal state_changed(new_state: State, old_state: State)
signal facing_changed(new_facing: int)

enum State { IDLE, WALK, AIR, PECK, COO, PUSH, HANG }

@export_group("Walk")
@export var walk_speed: float = 58.0
## Speed ramps up and down linearly (move_toward), so the pigeon has some
## weight: about 0.32 s to full speed and 0.22 s to a stop.
@export var ground_acceleration: float = 180.0
@export var ground_friction: float = 260.0
@export var air_acceleration: float = 420.0
## Distance walked between two &"step" events (footstep sounds, head-bob).
@export var step_distance: float = 12.0
## On: the visuals send &"step" on the walk frames where a foot lands, so the
## sound matches the feet. Off: a step every [member step_distance].
@export var steps_from_animation: bool = true


@export_group("Hop and flap")
@export var jump_velocity: float = -355.0
## Crouch before leaving the ground (seconds). 0 = instant jump.
@export var jump_windup: float = 0.08
@export var flap_velocity: float = -270.0
## Air flaps allowed before landing. 1 = the game's "double jump" flap.
## -1 = unlimited, i.e. real flight (tutorial forest only).
@export var max_air_flaps: int = 1
@export var gravity: float = 980.0
## Extra gravity while falling
@export var fall_gravity_scale: float = 1.5
@export var max_fall_speed: float = 450.0
## After a flap, the fall is slowed (wings spread).
@export var glide_gravity_scale: float = 0.35
@export var glide_max_fall_speed: float = 100.0
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12


@export_group("Push and pull")
@export var push_speed_scale: float = 0.55
## The grip breaks if the gripped object drifts this far from where it was gripped.
@export var grip_break_distance: float = 10.0

@export_group("Crash")
## Seconds lying stunned after a crash landing.
@export var crash_stun_time: float = 1.6
## Seconds of slow, unsteady walking after getting up.
@export var crash_wobble_time: float = 1.5
## Walking speed while wobbly (1 = normal).
@export var crash_wobble_speed: float = 0.45

@export_group("Input")
@export var input_enabled: bool = true
## A/D (and looking) ignored while true; Space still works. Used by scripted
## moments such as the start of Level 2.
@export var walk_locked: bool = false
## While walk_locked, the pigeon moves as if this were the A/D input (-1 to 1).
var forced_move: float = 0.0

## When set, this node drives the pigeon instead of the normal movement
## (e.g. a HangingString while the pigeon hangs by its foot). It must have
## control_pigeon(pigeon, delta).
var external_controller: Node = null

var state: State = State.IDLE
var facing: int = 1
## -1 looking up, +1 looking down (read by the camera).
var look: float = 0.0
var flaps_used: int = 0
var is_crashing: bool = false  ## falling out of control (the string just snapped)
var stun: float = 0.0          ## seconds left lying stunned
var wobble: float = 0.0        ## seconds left of wobbly walking
var is_gliding: bool = false

@onready var hold: BeakHold = $BeakHold
@onready var peck_ability: PeckAbility = $PeckAbility
@onready var coo_ability: CooAbility = $CooAbility
@onready var beak_area: Area2D = $BeakArea

var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _lock_timer: float = 0.0
var _lock_state: State = State.IDLE
var _step_accum: float = 0.0
var _was_on_floor: bool = true
var _beak_area_x: float = 0.0
var _windup: float = 0.0


func _ready() -> void:
	# Sounds are heard from where the pigeon is (not the camera centre):
	# the further away, the quieter.
	var ears := AudioListener2D.new()
	add_child(ears)
	ears.make_current()
	_beak_area_x = absf(beak_area.position.x)
	set_facing(facing, true)


func _physics_process(delta: float) -> void:
	if external_controller:
		external_controller.call(&"control_pigeon", self, delta)
		return
	var move_input := 0.0
	if input_enabled and not is_crashing:
		move_input = Input.get_axis(&"move_left", &"move_right")
		look = Input.get_axis(&"look_up", &"look_down")
		if walk_locked:
			move_input = forced_move
			look = 0.0
		if look > 0.0 and is_on_lowest_ground():
			look = 0.0
		if Input.is_action_just_pressed(&"jump"):
			_jump_buffer = jump_buffer_time
		if Input.is_action_just_pressed(&"peck"):
			peck_ability.try_peck()
		if Input.is_action_just_pressed(&"coo"):
			coo_ability.try_coo()
	else:
		look = 0.0

	_lock_timer = maxf(_lock_timer - delta, 0.0)
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	if stun > 0.0:
		stun = maxf(stun - delta, 0.0)
	elif wobble > 0.0:
		wobble = maxf(wobble - delta, 0.0)

	var on_floor := is_on_floor()
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)

	# Pecking and cooing on the ground plant the pigeon for a moment.
	var locked := _lock_timer > 0.0 and on_floor
	if locked:
		move_input = 0.0
	if _windup > 0.0:
		_windup -= delta
		move_input *= 0.3
		if _windup <= 0.0:
			_windup = 0.0
			if on_floor:
				_do_jump()

	_apply_gravity(delta, on_floor)
	if not locked:
		_handle_jump(on_floor)

	if hold.is_grabbing():
		_move_gripping(delta, move_input)
	else:
		_move_free(delta, move_input, on_floor, locked)

	_after_move(delta)


## Plants the pigeon (no walking or jumping on the ground) and shows [param lock_state].
## The string snapped: an uncontrolled fall until it hits something.
func start_crash() -> void:
	is_crashing = true
	_jump_buffer = 0.0
	_windup = 0.0


func lock(duration: float, lock_state: State) -> void:
	_lock_timer = duration
	_lock_state = lock_state
	_update_state(is_grounded())


func set_facing(new_facing: int, force: bool = false) -> void:
	if new_facing == 0 or (new_facing == facing and not force):
		return
	facing = new_facing
	beak_area.position.x = _beak_area_x * facing
	hold.set_facing(facing)
	facing_changed.emit(facing)


## Sets the state from outside (external controllers).
func set_state(new_state: State) -> void:
	if new_state != state:
		var old := state
		state = new_state
		state_changed.emit(new_state, old)


## Puts the pigeon back at a checkpoint, empty-beaked and still.
func respawn_at(at: Vector2) -> void:
	if hold.is_grabbing():
		hold.release()
	if hold.is_carrying():
		hold.drop()
	global_position = at
	velocity = Vector2.ZERO
	flaps_used = 0
	_lock_timer = 0.0
	_jump_buffer = 0.0
	_windup = 0.0
	is_crashing = false
	stun = 0.0
	wobble = 0.0
	set_facing(1)
	_update_state(true)


## --- Hooks overridden by other camera styles (e.g. PigeonTopDown) ----------

## True when standing on something (side view: on the floor).
func is_grounded() -> bool:
	return is_on_floor()

## True when the pigeon stands on a floor tagged "ground_floor":
## the lowest floor of a room, where there is nothing below to look at.
func is_on_lowest_ground() -> bool:
	if not is_on_floor():
		return false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as Node
		if body and body.is_in_group(&"ground_floor") and hit.get_normal().y < -0.7:
			return true
	return false

## Whether [param node] sits at the pigeon's own level (for gripping it).
func same_level_as(node: Node2D, tolerance: float) -> bool:
	return absf(node.global_position.y - global_position.y) <= tolerance


## Where a dropped item is placed, and how it is thrown.
func get_drop_point() -> Vector2:
	return hold.global_position


func get_drop_velocity() -> Vector2:
	return Vector2(facing * 30.0, -30.0)


## Movement speed used by the visuals (walk animation speed, head-bob).
func get_move_speed() -> float:
	return absf(get_real_velocity().x)


func can_flap() -> bool:
	return max_air_flaps < 0 or flaps_used < max_air_flaps


func _apply_gravity(delta: float, on_floor: bool) -> void:
	if on_floor:
		is_gliding = false
		return
	var g := gravity
	var max_fall := max_fall_speed
	is_gliding = flaps_used > 0 and velocity.y > 0.0 and not is_crashing
	if is_gliding:
		g *= glide_gravity_scale
		max_fall = glide_max_fall_speed
	elif velocity.y > 0.0:
		g *= fall_gravity_scale
	velocity.y = minf(velocity.y + g * delta, max_fall)

func _do_jump() -> void:
	velocity.y = jump_velocity
	_coyote = 0.0
	_jump_buffer = 0.0
	flaps_used = 0
	action.emit(&"jump")

func _handle_jump(on_floor: bool) -> void:
	if _jump_buffer <= 0.0 or _windup > 0.0:
		return
	if hold.is_grabbing():
		hold.release()
	if on_floor and jump_windup > 0.0:
		_windup = jump_windup
		_jump_buffer = 0.0
		action.emit(&"crouch")
	elif on_floor or _coyote > 0.0:
		_do_jump()
	elif can_flap():
		velocity.y = flap_velocity
		flaps_used += 1
		_jump_buffer = 0.0
		action.emit(&"flap")


func _move_free(delta: float, move_input: float, on_floor: bool, locked: bool) -> void:
	if is_crashing:
		move_and_slide()
		return
	var target := move_input * walk_speed * (crash_wobble_speed if wobble > 0.0 else 1.0)
	var accel := ground_acceleration if on_floor else air_acceleration
	if is_zero_approx(move_input) and on_floor:
		accel = ground_friction
	velocity.x = move_toward(velocity.x, target, accel * delta)
	if not locked and not is_zero_approx(move_input):
		set_facing(int(signf(move_input)))
	move_and_slide()


## Push/pull: the gripped object moves first (it may be blocked by a wall),
## then the pigeon follows by the same amount, so both keep their distance.
func _move_gripping(delta: float, move_input: float) -> void:
	var body := hold.grabbed
	var target := move_input * walk_speed * push_speed_scale
	velocity.x = move_toward(velocity.x, target, ground_acceleration * delta)
	var wanted_dx := velocity.x * delta
	var body_dx := body.slide_by(wanted_dx)
	velocity.x = body_dx / delta
	var before := global_position.x
	move_and_slide()
	var moved := global_position.x - before
	if absf(moved - body_dx) > 0.01:
		body.slide_by(moved - body_dx)
	var drift := (body.global_position - global_position) - hold.grab_offset
	if not is_on_floor() or drift.length() > grip_break_distance:
		hold.release()


func _after_move(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		flaps_used = 0
		is_gliding = false
		if is_crashing:
			is_crashing = false
			velocity.x = 0.0
			stun = crash_stun_time
			wobble = crash_wobble_time
			lock(crash_stun_time, State.IDLE)
			action.emit(&"crash_land")
		else:
			velocity.x *= 0.5
			action.emit(&"land")
	var real_vx := absf(get_real_velocity().x)
	# While pushing or pulling there is no walk animation to time the steps,
	# so they go by distance.
	if on_floor and real_vx > 5.0 and (not steps_from_animation or state == State.PUSH):
		_step_accum += real_vx * delta
		if _step_accum >= step_distance:
			_step_accum = 0.0
			action.emit(&"step")
	_was_on_floor = on_floor
	_update_state(on_floor)


func _update_state(on_floor: bool) -> void:
	var new_state: State
	if _lock_timer > 0.0:
		new_state = _lock_state
	elif not on_floor:
		new_state = State.AIR
	elif hold.is_grabbing():
		new_state = State.PUSH
	elif absf(get_real_velocity().x) > 4.0:
		new_state = State.WALK
	else:
		new_state = State.IDLE
	if new_state != state:
		var old := state
		state = new_state
		state_changed.emit(new_state, old)
