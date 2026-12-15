class_name Level1Butchery
extends LevelFlow
## Flow of level 1, the butchery:
##   - Opening: black, her coo far away. A second coo: the hanging pigeon
##     alone, close up, as if still waking. A third coo: the whole room.
##     Then control starts and the first prompt drifts in.
##   - Checkpoint nests: the last one passed is where the pigeon returns.
##   - Caught by the hunter: sting, cut to black before the grab, back to the
##     nest. After the first catch the "stay in the shadow" prompt appears.
##   - Pushing the shutter open and stepping out ends the level, and the ilha
##     (level 2) loads.
##   - Rooms and passages work as in [LevelFlow]. Hunters only work in the
##     segment the pigeon is in.

## Optional; every Hunter in the level is wired up anyway.
@export var hunter: Hunter
@export var caught_sound: EventSound
@export var shadow_prompt: InstructionPrompt
@export var daylight: CanvasItem
## Where the pigeon steps out (the window), for the closing beat.
@export var exit_point: Node2D
@export var shutter_sprite: Sprite2D
@export var shutter_texture: Texture2D
@export var shutter_hint_texture: Texture2D
## The colour the screen washes to as the pigeon steps outside. Level 2
## starts from the same colour, so the two levels join without a cut.
@export var daylight_color: Color = Color(0.86, 0.87, 0.86)
## Show the "end of level" card (off: Level 2 simply continues).
@export var show_end_card: bool = false

@export_group("Opening")
## The first prompt; hidden until the opening is over.
@export var swing_prompt: InstructionPrompt
@export var black_time: float = 1.2
## Seconds from one of her coos to the next.
@export var koo_gap: float = 3.0
## Camera zoom on the hanging pigeon while it wakes.
@export var close_zoom: float = 8.0
## How far right of the pigeon the close-up is centred, as a share of the
## screen width: the pigeon sits left, the coo drifts in the empty space.
@export_range(0.0, 0.45) var close_offset: float = 0.22
@export var reveal_time: float = 2.6
@export var hold_time: float = 0.6
@export var koo_text: String = "ku-koo..."
@export var koo_font_size: int = 72

@export_group("Hunter sound")
## The chopping is silent while the pigeon hangs, and starts (muffled, faint)
## once it climbs this high above the hanging room floor (the crates).
@export var hear_chop_height: float = 130.0
## Chopping volume from another room (muffled) and in his own room.
@export var far_chop_db: float = -18.0
@export var near_chop_db: float = 0.0
## How fast the volume changes, in dB per second.
@export var chop_fade_speed: float = 24.0

var catches: int = 0
var _chop_heard: bool = false


func _level_ready() -> void:
	for h in get_hunters():
		for sound in [h.chop_sound, h.turn_sound]:
			if sound:
				sound.volume_db = -80.0
				sound.bus = AudioBuses.muffled()
	for h in get_hunters():
		h.caught_pigeon.connect(_on_caught)
	if daylight:
		daylight.modulate.a = 0.0


func _level_started() -> void:
	_play_opening()


func _play_opening() -> void:
	pigeon.input_enabled = false
	camera.following = false
	var normal_zoom := camera.zoom
	fade.modulate.a = 1.0
	await _wait(black_time)

	# 1. Black. Far away, she calls.
	await _koo(Vector2(0.72, 0.44))

	# 2. Waking: only the pigeon, upside down, close up, alone in the dark.
	var dark := _show_only_pigeon()
	_frame_close_up()
	create_tween().tween_property(fade, "modulate:a", 0.0, koo_gap * 0.7)
	await _koo(Vector2(0.7, 0.5))

	# 3. Awake: back to black, then out to the whole room.
	var to_black := create_tween()
	to_black.tween_property(fade, "modulate:a", 1.0, 0.6)
	await to_black.finished
	_show_room(dark)
	var start_pos := camera.global_position
	var start_zoom := camera.zoom
	camera.zoom = normal_zoom
	camera.snap_to_target()
	var end_pos := camera.global_position
	camera.zoom = start_zoom
	camera.global_position = start_pos
	var reveal := create_tween().set_parallel()
	reveal.tween_property(fade, "modulate:a", 0.0, reveal_time)
	reveal.tween_property(camera, "zoom", normal_zoom, reveal_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(camera, "global_position", end_pos, reveal_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _koo(Vector2(0.74, 0.4))
	await _wait(hold_time)
	camera.following = true
	pigeon.input_enabled = true
	if swing_prompt:
		swing_prompt.activate()


## One of her calls: the sound, and the words drifting in like smoke.
func _koo(screen_point: Vector2) -> void:
	if partner:
		partner.call_out()
	var words := CloudText.new()
	words.text = koo_text
	fade.get_parent().add_child(words)
	words.set_style(koo_font_size)
	words.drift = Vector2(10, 6)
	words.place(get_viewport().get_visible_rect().size * screen_point)
	words.appear()
	await _wait(koo_gap * 0.6)
	words.vanish()
	await _wait(koo_gap * 0.4)
	get_tree().create_timer(2.0).timeout.connect(words.queue_free)


## Frames the hanging pigeon close up, on the left of the screen.
func _frame_close_up() -> void:
	var view := get_viewport().get_visible_rect().size
	camera.zoom = Vector2(close_zoom, close_zoom)
	# The body hangs below the foot (the pigeon's origin is the foot).
	var body := pigeon.global_position + Vector2(0, 14)
	camera.global_position = body + Vector2(view.x / close_zoom * close_offset, 0)


## Hides the room behind a black sheet; only the pigeon and its string show.
func _show_only_pigeon() -> ColorRect:
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.position = Vector2(-4000, -4000)
	dark.size = Vector2(8000, 8000)
	dark.z_index = 55
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	pigeon.z_index = 60
	for string in find_children("*", "HangingString", true, false):
		(string as Node2D).z_index = 61
	return dark


func _show_room(dark: ColorRect) -> void:
	dark.queue_free()
	pigeon.z_index = 0
	for string in find_children("*", "HangingString", true, false):
		(string as Node2D).z_index = 1


func _physics_process(delta: float) -> void:
	_update_chop_sound(delta)


func _update_chop_sound(delta: float) -> void:
	if pigeon == null:
		return
	if not _chop_heard and pigeon.state != Pigeon.State.HANG and pigeon.is_on_floor() \
			and pigeon.global_position.y < -hear_chop_height:
		_chop_heard = true
	for h in get_hunters():
		var same_room := current_room != null and current_room == get_room_of(h)
		var target := -80.0
		if same_room:
			target = near_chop_db
		elif _chop_heard:
			target = far_chop_db
		for sound in [h.chop_sound, h.turn_sound]:
			if sound == null:
				continue
			sound.bus = &"Master" if same_room else AudioBuses.muffled()
			sound.volume_db = move_toward(sound.volume_db, target, chop_fade_speed * delta)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func get_hunters() -> Array[Hunter]:
	var list: Array[Hunter] = []
	for node in find_children("*", "Hunter", true, false):
		list.append(node as Hunter)
	return list


## Wakes only the hunters in the segment the pigeon is in.
func _on_room_entered(room: LevelRoom) -> void:
	for h in get_hunters():
		var hr := get_room_of(h)
		h.active = hr != null and hr.segment == room.segment and not is_finished


func _on_caught(_who: Pigeon) -> void:
	if _busy or is_finished:
		return
	_busy = true
	catches += 1
	pigeon.input_enabled = false
	if caught_sound:
		caught_sound.play_event()
	await get_tree().create_timer(0.35).timeout
	# Cut to black before the grab.
	fade.modulate.a = 1.0
	await get_tree().create_timer(0.7).timeout
	pigeon.respawn_at(current_nest.get_spawn_position())
	var room := get_room_of(current_nest)
	if room:
		enter_room(room)
	else:
		camera.snap_to_target()
	for h in get_hunters():
		h.resume()
	if catches == 1:
		if shadow_prompt:
			shadow_prompt.activate()
		for prompt in get_tree().get_nodes_in_group(&"shadow_prompt"):
			(prompt as InstructionPrompt).activate()
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 0.0, 0.6)
	await tween.finished
	pigeon.input_enabled = true
	_busy = false


## Shutter pushed open: grey daylight pours in.
func open_window(_arg: Variant = null) -> void:
	if daylight:
		create_tween().tween_property(daylight, "modulate:a", 1.0, 1.2)
	if shutter_sprite:
		# Swings open on its hinge (left edge).
		shutter_sprite.texture = shutter_texture if shutter_texture else shutter_sprite.texture
		create_tween().tween_property(shutter_sprite, "scale:x", shutter_sprite.scale.x * 0.12, 0.6).set_trans(Tween.TRANS_SINE)


## Highlight the shutter while the beak is on it (the sparkly variant).
func shutter_hint(focused: bool) -> void:
	if shutter_sprite and shutter_hint_texture and shutter_texture:
		shutter_sprite.texture = shutter_hint_texture if focused else shutter_texture


## The pigeon steps out of the window.
func finish(_arg: Variant = null) -> void:
	if is_finished:
		return
	is_finished = true
	pigeon.input_enabled = false
	pigeon.set_physics_process(false)
	for h in get_hunters():
		h.active = false
	var tween := create_tween()
	pigeon.set_facing(1)
	fade.color = daylight_color
	if exit_point:
		# Walks out to the right, through the window into the daylight.
		tween.tween_interval(0.3)
		tween.tween_property(pigeon, "global_position", exit_point.global_position, 0.9).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(fade, "modulate:a", 1.0, 1.4).set_delay(0.3)
	else:
		tween.tween_property(fade, "modulate:a", 1.0, 1.4)
	if show_end_card:
		end_label.position.y += 10.0
		tween.tween_property(end_label, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(end_label, "position:y", end_label.position.y - 10.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	level_completed.emit()
	await tween.finished
	go_to_next_level()
