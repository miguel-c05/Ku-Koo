class_name Level2Ilha
extends LevelFlow
## Flow of level 2, the ilha (GDD, Level 2). No danger and no fail states:
## falling only sends the pigeon back to the ground.
##   Part 1, the lane: starts close on the pigeon on the butchery sill, as
##     Level 1 ended; two tries to fly end in crashes in the mud; the
##     broken-wings pose; a zoom-out to the lane. At the washing tank the
##     woman shows how a shutter rope is looped on a hook.
##   Part 2, the keys: the locked-out neighbour at the gate; the camera pans
##     to the keys on the shed roof; clog -> tank -> roof; drop the keys at
##     his feet and he unlocks the gate and goes home up the stairs.
##   Part 3, the window: grab Senhor João's shutter rope, walk it back to the
##     hook on the railing post and loop it on. Light falls into his room.
##   Part 4, his house: through the window, the room, the corridor and the
##     kitchen, up the sink, the pot and the wobbling plates to a high window;
##     the factory roof next door gives way and the level ends.
## Rooms, passages and nests work as in [LevelFlow].

## Segment of the lane (outdoors): the failed flights only happen here.
@export var lane_segment: int = 0
## Segment of Senhor João's house: the partner's coo is muffled there.
@export var house_segment: int = 1

@export_group("Part 1: the lane")
@export var lane_mud: MudZone
@export var fly_prompt: InstructionPrompt
@export var frantic_flaps_sound: EventSound
@export var broken_coo_sound: EventSound
## How many jumps under the open sky fail before the pigeon looks at its wings.
@export var failed_flights: int = 2
@export var woman: Actor
@export var woman_rope: ShutterRope
@export var woman_tank_spot: Node2D
@export var woman_window_spot: Node2D
@export var woman_hook_spot: Node2D
@export var washing_sound: EventSound
@export var demonstration_trigger: TriggerZone
@export var demonstration_focus: Node2D

@export_group("Part 2: the keys")
@export var neighbour: Actor
@export var gate: SwingDoor
@export var gate_trigger: TriggerZone
@export var keys: CarryableItem
@export var keys_glint: Glint
@export var keys_receiver: ItemReceiver
@export var gate_rattle_sound: EventSound
@export var gate_open_sound: EventSound
@export var lock_sound: EventSound
@export var keys_jingle_sound: EventSound
## Points the neighbour walks through, from the gate up the stairs to his door.
@export var neighbour_path: Node2D
## How close to his feet the dropped keys must land.
@export var keys_notice_distance: float = 90.0

@export_group("Part 3: the window")
@export var joao_rope: ShutterRope
@export var joao_at_window: Actor
@export var joao_window_lit: CanvasItem
@export var hook_prompt: InstructionPrompt
@export var window_passage: RoomPassage
@export var room_light: CanvasItem
## Zoom factor while the camera holds wide on Senhor João's moment.
@export var wide_zoom_factor: float = 0.9

@export_group("Part 4: the house")
@export var joao_indoors: Actor
## Seconds after the pigeon comes in before he stirs.
@export var joao_wake_delay: float = 1.2
## Where he lies on the bed, where he sits up on its edge, and where he
## stands at the window (all in his room's own coordinates).
@export var joao_in_bed: Vector2 = Vector2(150, -86)
@export var joao_bedside: Vector2 = Vector2(95, 0)
@export var joao_window_spot: Vector2 = Vector2(78, 0)
## Where the woman's voice comes from while the pigeon is in his room (his
## window: she calls up from the lane).
@export var woman_voice_from: Node2D
@export var kitchen_window: SwingDoor
@export var roof_trigger: TriggerZone
@export var rotten_roof: PlaceholderBlock
@export var roof_art: Node2D
@export var roof_sound: EventSound
## Broken planks (Drive Effects/Roof collapse.png), shown when the roof gives way.
@export var roof_broken: CanvasItem
## Painted close-up of the pigeon looking at its wing (Drive Characters/Pigeon/
## Wingscut/Broken wings.png), faded in over the game during beat 3.
@export var wings_cut_in: CanvasItem

@export_group("Sound")
## Sounds in the lane are heard from the pigeon: full volume close by,
## silent beyond this distance (world px).
@export var sound_reach: float = 650.0
## How quickly they fade with distance (1 = evenly, higher = drops off sooner).
@export var sound_falloff: float = 1.6

@export_group("Opening")
## The colour Level 1 ends on; Level 2 fades in from it.
@export var daylight_color: Color = Color(0.86, 0.87, 0.86)
@export var open_fade_time: float = 1.6
## Camera zoom on the sill, looking up at the sky (normal is the camera's own).
@export var opening_zoom: float = 4.6
## Closer once it is down in the mud, for the second try.
@export var try_zoom: float = 6.0
## Closest, on the broken-wings pose.
@export var wings_zoom: float = 8.5
@export var wings_look: float = 22.0
## How far right of the pigeon the shot is centred, as a share of the view.
@export_range(0.0, 0.45) var opening_offset: float = 0.22
## How far above the pigeon the camera looks: at first, once it looks up at
## the sky, while it is in the air, and on the ground.
@export var start_look: float = 50.0
@export var sky_look: float = 95.0
@export var air_look: float = 50.0
@export var ground_look: float = 60.0
@export var camera_sharpness: float = 3.0
@export var look_up_degrees: float = 16.0
@export var look_up_time: float = 2.2
@export var fly_text: String = "double press Space to fly"
@export var fly_font_size: int = 44
## Seconds after the top of the jump to still allow the flap.
@export var flap_window: float = 0.15
## Seconds the flap holds it up before the wings give out.
@export var flap_hold: float = 0.3
@export var wings_hold: float = 2.4
@export var reveal_time: float = 2.6
@export var koo_text: String = "ku-koo..."
@export var koo_font_size: int = 56

var flights_tried: int = 0
var _jumped: bool = false
var _cam_track: bool = false
var _cam_look: float = 0.0
var demonstration_done: bool = false
var gate_seen: bool = false
var keys_returned: bool = false
var shutter_hooked: bool = false
var _joao_up_done: bool = false

var _base_zoom: Vector2
var _shout_cooldown: float = 0.0
var _neighbour_waiting: bool = true
var _woman_washing: bool = true


func _level_ready() -> void:
	_base_zoom = camera.zoom
	AudioBuses.muffled()
	for node in find_children("*", "AudioStreamPlayer2D", true, false):
		var player := node as AudioStreamPlayer2D
		if (partner and player == partner.voice) or pigeon.is_ancestor_of(player):
			continue
		player.max_distance = sound_reach
		player.attenuation = sound_falloff
	# Sr. João starts lying in bed, head on the pillow at the right.
	if joao_indoors:
		joao_indoors.idle_animation = &"lie"
		joao_indoors.position = joao_in_bed
		joao_indoors.face(-1)
	pigeon.action.connect(_on_pigeon_action)
	if demonstration_trigger:
		demonstration_trigger.pigeon_entered.connect(_play_demonstration)
	if gate_trigger:
		gate_trigger.pigeon_entered.connect(_on_reach_gate)
	if keys:
		keys.picked_up.connect(_on_keys_picked_up)
		keys.dropped.connect(_on_keys_dropped)
	if keys_receiver:
		keys_receiver.received.connect(func(_item: CarryableItem) -> void: _neighbour_gets_keys(null))
	if joao_rope:
		joao_rope.gripped.connect(_on_joao_rope_gripped)
		joao_rope.dropped.connect(_on_joao_shutter_dropped)
		joao_rope.hooked.connect(_senhor_joao_moment)
	if roof_trigger:
		roof_trigger.pigeon_entered.connect(_roof_collapse)
	if window_passage:
		window_passage.enabled = false
	if joao_window_lit:
		joao_window_lit.modulate.a = 0.0
	if joao_at_window:
		# Only his voice is used (shouting through the shutter); he is never seen there.
		joao_at_window.visible = false
	if room_light:
		room_light.modulate.a = 0.0


func _level_started() -> void:
	_play_opening()
	_woman_wash_loop()
	_neighbour_wait_loop()


func _physics_process(delta: float) -> void:
	_shout_cooldown = maxf(_shout_cooldown - delta, 0.0)
	if _cam_track:
		_move_camera(1.0 - exp(-camera_sharpness * delta))


# --- Part 1: out, the failed flight, the wings ------------------------------

## Beats 1-3, the opening. Level 1 ended washing to daylight as the pigeon
## stepped out of the window; Level 2 starts from that same colour, close on
## the pigeon on the butchery sill. It looks up at the sky and the prompt
## to fly appears. Two tries: jump, flap, the camera rises with it, the wings
## give out and it crashes into the mud. Then the broken-wings pose, and the
## same slow zoom-out as Level 1. Only Space works until the zoom-out.
func _play_opening() -> void:
	pigeon.input_enabled = false
	pigeon.walk_locked = true
	pigeon.forced_move = 0.0
	pigeon.max_air_flaps = 1
	pigeon.set_facing(1, true)
	camera.following = false
	camera.zoom = Vector2(opening_zoom, opening_zoom)
	fade.color = daylight_color
	fade.modulate.a = 1.0
	_cam_look = start_look
	_cam_track = true
	_move_camera(1.0)
	var open := create_tween()
	open.tween_property(fade, "modulate:a", 0.0, open_fade_time).set_trans(Tween.TRANS_SINE)
	await _wait(open_fade_time * 0.6)

	# It looks up at the sky; the camera drifts up with its gaze.
	var visuals := pigeon.get_node(^"Visuals") as Node2D
	var look := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look.tween_property(visuals, "rotation", deg_to_rad(-look_up_degrees) * pigeon.facing, look_up_time)
	look.tween_property(self, "_cam_look", sky_look, look_up_time)
	await look.finished
	fade.color = Color(0, 0, 0)

	for _try in failed_flights:
		await _try_to_fly()
	await _look_at_wings()


## One failed flight: waits for the jump, lets the second press flap, then
## the wings give out and it crashes into the mud.
func _try_to_fly() -> void:
	var words := _cloud(fly_text, fly_font_size, Vector2(0.5, 0.2))
	_jumped = false
	pigeon.input_enabled = true
	while not _jumped:
		await get_tree().physics_frame
	words.vanish()
	get_tree().create_timer(2.0).timeout.connect(words.queue_free)
	var visuals := pigeon.get_node(^"Visuals") as Node2D
	create_tween().tween_property(visuals, "rotation", 0.0, 0.15)
	pigeon.forced_move = 1.0
	_cam_look = air_look
	if frantic_flaps_sound:
		frantic_flaps_sound.play_event()

	# The second press flaps; without it, the try ends at the top of the jump.
	var apex_wait := 0.0
	while pigeon.flaps_used == 0 and apex_wait < flap_window:
		if pigeon.velocity.y >= 0.0:
			apex_wait += get_physics_process_delta_time()
		await get_tree().physics_frame
	if pigeon.flaps_used > 0:
		await _wait(flap_hold)

	# The wings give out.
	pigeon.input_enabled = false
	pigeon.start_crash()
	pigeon.velocity.y = maxf(pigeon.velocity.y, 40.0)
	await _wait_until_landed()
	flights_tried += 1
	pigeon.forced_move = 0.0
	if lane_mud:
		lane_mud.splash(pigeon.global_position)
	_cam_look = ground_look
	create_tween().tween_property(camera, "zoom", Vector2(try_zoom, try_zoom), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(pigeon.crash_stun_time)


## Beat 3: the broken-wings pose, a small broken coo; then the zoom-out and
## the partner's coo, far to the right.
func _look_at_wings() -> void:
	pigeon.input_enabled = false
	var visuals := pigeon.get_node(^"Visuals") as PigeonVisuals
	visuals.hold_pose(&"broken_wings")
	var close := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	close.tween_property(camera, "zoom", Vector2(wings_zoom, wings_zoom), 0.9)
	close.tween_property(self, "_cam_look", wings_look, 0.9)
	if broken_coo_sound:
		broken_coo_sound.play_event()
	await _wait(wings_hold)
	visuals.hold_pose(&"")

	# Out to the lane, the same way Level 1 opens out to the room.
	_cam_track = false
	var start_pos := camera.global_position
	var start_zoom := camera.zoom
	camera.zoom = _base_zoom
	camera.snap_to_target()
	var end_pos := camera.global_position
	camera.zoom = start_zoom
	camera.global_position = start_pos
	var reveal := create_tween().set_parallel()
	reveal.tween_property(camera, "zoom", _base_zoom, reveal_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(camera, "global_position", end_pos, reveal_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await reveal.finished

	# Her call, far away to the right.
	if partner:
		partner.call_out()
	var words := _cloud(koo_text, koo_font_size, Vector2(0.84, 0.36))
	camera.following = true
	pigeon.walk_locked = false
	pigeon.input_enabled = true
	await _wait(2.2)
	words.vanish()
	get_tree().create_timer(2.0).timeout.connect(words.queue_free)


## Cloud-style words on the screen (the same look as every prompt).
func _cloud(text: String, font_size: int, screen_point: Vector2) -> CloudText:
	var words := CloudText.new()
	words.text = text
	fade.get_parent().add_child(words)
	words.set_style(font_size)
	words.drift = Vector2(10, 6)
	words.place(get_viewport().get_visible_rect().size * screen_point)
	words.appear()
	return words


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Keeps the opening shot on the pigeon: it sits low and left, the sky above.
func _move_camera(weight: float) -> void:
	var view := get_viewport().get_visible_rect().size / camera.zoom
	var goal := pigeon.global_position + Vector2(view.x * opening_offset, -_cam_look)
	# Never show below the ground.
	goal.y = minf(goal.y, camera.limit_bottom - view.y * 0.5)
	camera.global_position = camera.global_position.lerp(goal, weight)


func _wait_until_landed() -> void:
	await get_tree().physics_frame
	while not pigeon.is_on_floor():
		await get_tree().physics_frame


func _on_pigeon_action(action_name: StringName) -> void:
	if action_name == &"jump":
		_jumped = true


## Beat 5: the woman finishes washing, walks to her window, pulls the rope,
## the shutter rises and she loops the rope on the hook. The camera holds on
## her until the rope is on the hook. Her shutter stays open.
func _play_demonstration(_who: Pigeon = null) -> void:
	if demonstration_done or woman == null or woman_rope == null:
		return
	demonstration_done = true
	pigeon.input_enabled = false
	camera.following = false
	var focus := demonstration_focus.global_position if demonstration_focus else woman.global_position
	var tween := create_tween()
	tween.tween_property(camera, "global_position", focus, 0.9).set_trans(Tween.TRANS_SINE)
	_woman_washing = false
	await get_tree().create_timer(1.0).timeout
	await woman.walk_to(woman_window_spot.global_position)
	await get_tree().create_timer(0.4).timeout
	var pull_time := 2.2
	woman.play_pose(&"pull", pull_time)
	woman.walk_to(woman_hook_spot.global_position, woman_window_spot.global_position.distance_to(woman_hook_spot.global_position) / pull_time)
	await woman_rope.pull_to_hook(pull_time)
	await woman.bend()
	await get_tree().create_timer(0.6).timeout
	tween = create_tween()
	tween.tween_property(camera, "global_position", pigeon.global_position + Vector2(0, camera.vertical_bias), 0.7).set_trans(Tween.TRANS_SINE)
	await tween.finished
	camera.following = true
	pigeon.input_enabled = true
	await woman.walk_to(woman_tank_spot.global_position)
	_woman_washing = true
	_woman_wash_loop()


func _woman_wash_loop() -> void:
	if woman == null:
		return
	woman.face(1)
	while _woman_washing and is_inside_tree():
		if washing_sound:
			washing_sound.play_event()
		await woman.rattle(1.2, 1.2)
		if not _woman_washing:
			return
		await get_tree().create_timer(randf_range(0.6, 1.6)).timeout


# --- Part 2: the keys --------------------------------------------------------

func _neighbour_wait_loop() -> void:
	while _neighbour_waiting and is_inside_tree() and neighbour:
		await get_tree().create_timer(randf_range(3.0, 5.0)).timeout
		if not _neighbour_waiting:
			return
		match randi() % 3:
			0:
				neighbour.face(1)
				if gate_rattle_sound:
					gate_rattle_sound.play_event()
				await neighbour.rattle(0.6, 2.0)
			1:
				await neighbour.look_around()
			2:
				neighbour.cough()


## Beat 6: the neighbour at the barred gate; the camera pans to the keys
## glinting on the shed roof, then back.
func _on_reach_gate(_who: Pigeon = null) -> void:
	if gate_seen or keys_returned:
		return
	gate_seen = true
	neighbour.face(-1)
	neighbour.say("Onde é que eu pus as chaves?", "Where did I put my keys?", 3.0)
	if keys == null or keys.is_carried:
		return
	pigeon.input_enabled = false
	camera.following = false
	await get_tree().create_timer(0.8).timeout
	var tween := create_tween()
	tween.tween_property(camera, "global_position", keys.global_position + Vector2(0, 20), 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.3)
	tween.tween_property(camera, "global_position", pigeon.global_position + Vector2(0, camera.vertical_bias), 0.9).set_trans(Tween.TRANS_SINE)
	await tween.finished
	camera.following = true
	pigeon.input_enabled = true


## Beat 9: the keys jingle and the neighbour looks around.
func _on_keys_picked_up() -> void:
	if keys_glint:
		keys_glint.active = false
	if keys_jingle_sound:
		keys_jingle_sound.play_event()
	if keys_receiver:
		keys_receiver.enabled = true
	if not keys_returned and neighbour:
		neighbour.look_around()


func _on_keys_dropped() -> void:
	if keys_returned:
		return
	await get_tree().create_timer(0.8).timeout
	if keys_returned or not is_instance_valid(keys) or keys.is_carried:
		return
	var d := keys.global_position - neighbour.global_position
	if absf(d.x) <= keys_notice_distance and absf(d.y) <= 40.0:
		_neighbour_gets_keys(keys)


## Beat 10: he picks them up, unlocks the gate (it stays open), climbs the
## stairs coughing and goes into his house on the balcony.
func _neighbour_gets_keys(item: CarryableItem) -> void:
	if keys_returned:
		return
	keys_returned = true
	_neighbour_waiting = false
	if keys_receiver:
		keys_receiver.enabled = false
	if item:
		item.get_node(^"Pickup").set(&"enabled", false)
		await neighbour.walk_to(Vector2(item.global_position.x, neighbour.global_position.y))
		await neighbour.bend()
		item.consume()
	neighbour.say("Ah! Aqui estão!", "Ah! Here they are!", 2.2)
	await get_tree().create_timer(1.6).timeout
	await neighbour.walk_to(Vector2(gate.global_position.x - 22.0, neighbour.global_position.y))
	neighbour.face(1)
	if lock_sound:
		lock_sound.play_event()
	await get_tree().create_timer(0.7).timeout
	gate.open()
	if gate_open_sound:
		gate_open_sound.play_event()
	await get_tree().create_timer(0.9).timeout
	var points: Array = []
	if neighbour_path:
		for child in neighbour_path.get_children():
			points.append((child as Node2D).global_position)
	for i in points.size():
		await neighbour.walk_to(points[i], 42.0)
		if i == 1:
			neighbour.cough()
	var tween := create_tween()
	tween.tween_property(neighbour, "modulate:a", 0.0, 0.6)
	await tween.finished
	neighbour.visible = false


# --- Part 3: Senhor João's window -------------------------------------------

## Beat 12: grabbing the rope jerks the shutter up; coughing and a shout.
func _on_joao_rope_gripped() -> void:
	if shutter_hooked:
		return
	_joao_shout()


## Letting go drops the shutter with a bang and another shout. After two
## drops the hook prompt appears.
func _on_joao_shutter_dropped(times: int) -> void:
	_joao_shout(true)
	if times >= 2 and hook_prompt:
		hook_prompt.activate()


func _joao_shout(force: bool = false) -> void:
	if joao_at_window == null or (_shout_cooldown > 0.0 and not force):
		return
	_shout_cooldown = 2.5
	joao_at_window.cough()
	joao_at_window.say("Xô! Vai-te embora!", "Shoo! Go away!", 2.0)


## Beats 13-14: the rope is on the hook, light falls into the room. Senhor
## João sits up, gets up, breathes in and walks to the window; the woman calls
## up from the tank. The player keeps control; the camera holds wide.
func _senhor_joao_moment() -> void:
	if shutter_hooked:
		return
	shutter_hooked = true
	if hook_prompt:
		hook_prompt.complete()
	if window_passage:
		window_passage.enable()
	if room_light:
		create_tween().tween_property(room_light, "modulate:a", 1.0, 1.5)
	if joao_window_lit:
		create_tween().tween_property(joao_window_lit, "modulate:a", 1.0, 1.2)


## Beat 14, once the pigeon is inside his room: Sr. João coughs, sits up,
## gets out of bed and walks to the window; a deep breath; the woman calls
## up from the tank and he answers. The player keeps control.
func _joao_gets_up() -> void:
	_joao_up_done = true
	# No coo reactions while he gets up and talks.
	joao_indoors.react_to_coo = false
	var room := joao_indoors.get_parent() as Node2D
	await get_tree().create_timer(joao_wake_delay).timeout
	joao_indoors.cough()
	await get_tree().create_timer(1.4).timeout
	# Sits up on the edge of the bed (feet on the floor), then stands.
	joao_indoors.position = joao_bedside
	joao_indoors.idle_animation = &"idle"
	joao_indoors.play_pose(&"get_up", 2.8)
	await get_tree().create_timer(2.8).timeout
	# A few steps to the window, and he looks out of it (left).
	await joao_indoors.walk_to(room.to_global(joao_window_spot), joao_indoors.walk_speed * 0.5)
	joao_indoors.face(-1)
	# A deep breath of the fresh air.
	var breath := create_tween()
	breath.tween_property(joao_indoors, "scale", Vector2(1.03, 1.05), 1.0).set_trans(Tween.TRANS_SINE)
	breath.tween_property(joao_indoors, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_SINE)
	await breath.finished
	if woman:
		await woman.say("Então, Sr. João, está melhor?", "So, Senhor João, feeling better?", 3.0, woman_voice_from)
	await joao_indoors.say("Melhor, sim.", "Better, yes.", 2.4)
	# Up and well again: from now on he turns to look at a coo.
	joao_indoors.coo_turns = true
	joao_indoors.coo_coughs = false
	joao_indoors.coo_lines = PackedStringArray(["Obrigado, pombo.", "Thank you, pigeon."])
	joao_indoors.react_to_coo = true


# --- Part 4: the house and the roof -----------------------------------------

func _on_room_entered(room: LevelRoom) -> void:
	if partner == null or partner.voice == null:
		return
	# Her coo is clearer outdoors than in the butchery, muffled again inside.
	var indoors := room.segment == house_segment
	if joao_indoors and room == joao_indoors.get_parent() and shutter_hooked and not _joao_up_done:
		_joao_gets_up()
	partner.voice.bus = AudioBuses.muffled() if indoors else AudioBuses.far()
	if camera and _base_zoom != Vector2.ZERO and indoors:
		camera.zoom = _base_zoom


## Kitchen window pushed open (beat 17).
func open_kitchen_window(_arg: Variant = null) -> void:
	if kitchen_window:
		kitchen_window.open()


## Beat 17: the rotten roof cracks and gives way; the pigeon falls into the
## dark and the level ends (the factory begins).
func _roof_collapse(_who: Pigeon = null) -> void:
	if is_finished:
		return
	is_finished = true
	pigeon.input_enabled = false
	if roof_sound:
		roof_sound.play_event()
	camera.following = false
	var shake := create_tween()
	for i in 8:
		shake.tween_property(camera, "offset", Vector2(randf_range(-3, 3), randf_range(-3, 3)), 0.05)
	shake.tween_property(camera, "offset", Vector2.ZERO, 0.05)
	await get_tree().create_timer(0.5).timeout
	if rotten_roof:
		rotten_roof.set_solid(false)
	if roof_broken:
		roof_broken.visible = true
	if roof_art:
		var fall := create_tween()
		fall.tween_property(roof_art, "position:y", roof_art.position.y + 220.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.parallel().tween_property(roof_art, "rotation", 0.25, 0.8)
		fall.parallel().tween_property(roof_art, "modulate:a", 0.0, 0.8)
	for i in 3:
		MudSplash.spawn(self, pigeon.global_position + Vector2(randf_range(-30, 30), -4), Color(0.5, 0.47, 0.42, 0.8))
	await get_tree().create_timer(0.45).timeout
	fade.color = Color(0, 0, 0)
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.8)
	if end_label:
		end_label.add_theme_color_override(&"font_color", Color(0.85, 0.82, 0.78))
		end_label.position.y += 10.0
		tween.tween_property(end_label, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(end_label, "position:y", end_label.position.y - 10.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	level_completed.emit()
	go_to_next_level()
