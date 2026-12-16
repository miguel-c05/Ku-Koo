class_name LevelFlow
extends Node2D
## Shared flow of a side-view level (the butchery, the ilha...):
##   - Rooms: [LevelRoom]s with the same segment sit side by side and the camera
##     scrolls across them. A [RoomPassage] (an open door, a window) steps the
##     pigeon in, fades to black and brings it out in another segment.
##   - Checkpoint nests: the last one passed is where the pigeon returns.
##   - When the level ends, [method go_to_next_level] fades into the next one.
## Each level script extends this one and adds its own beats.

signal level_completed

@export var pigeon: Pigeon
@export var camera: FollowCamera
@export var partner: PartnerCall
@export var first_nest: CheckpointNest
@export var fade: ColorRect
@export var end_label: Label
## The room the level starts in.
@export var first_room: LevelRoom
@export var passage_fade_time: float = 0.3
## Loaded after the level ends (empty = stay on the end card).
@export_file("*.tscn") var next_level: String = ""
## Seconds the end card stays before the next level loads.
@export var next_level_delay: float = 2.5

var current_nest: CheckpointNest
var current_room: LevelRoom
var is_finished: bool = false

var _busy: bool = false


func _ready() -> void:
	for nest in find_children("*", "CheckpointNest", true, false):
		(nest as CheckpointNest).reached.connect(_on_nest_reached)
	for passage in find_children("*", "RoomPassage", true, false):
		(passage as RoomPassage).pigeon_passed.connect(_on_passage)
	_level_ready()
	if first_room:
		enter_room(first_room)
		_light_rooms(true)
	current_nest = first_nest
	if current_nest:
		current_nest.set_active(true)
	if end_label:
		end_label.modulate.a = 0.0
	_level_started()


## Called before the first room is entered (connect level-specific signals here).
func _level_ready() -> void:
	pass


## Called once everything is set up (play the opening here).
func _level_started() -> void:
	pass


## Called every time the camera is locked to a new segment.
func _on_room_entered(_room: LevelRoom) -> void:
	pass


func get_room_of(node: Node) -> LevelRoom:
	var n := node.get_parent()
	while n and not (n is LevelRoom):
		n = n.get_parent()
	return n as LevelRoom


## The room whose rect contains [param point] (or null).
func get_room_at(point: Vector2) -> LevelRoom:
	for node in find_children("*", "LevelRoom", true, false):
		var r := node as LevelRoom
		if r.get_rect().has_point(point):
			return r
	return null


## Locks the camera to the segment [param room] belongs to (the rooms that
## join up with it).
func enter_room(room: LevelRoom) -> void:
	current_room = room
	_light_rooms()
	if camera:
		var r := get_segment_rect(room.segment)
		camera.limit_left = int(round(r.position.x))
		camera.limit_top = int(round(r.position.y))
		camera.limit_right = int(round(r.end.x))
		camera.limit_bottom = int(round(r.end.y))
		if pigeon:
			camera.snap_to_target()
		else:
			camera.global_position = r.get_center()
			camera.reset_smoothing()
	_on_room_entered(room)


## Horizontal span of all rooms in the segment; vertically only what every
## room's painting covers.
func get_segment_rect(segment: int) -> Rect2:
	var left := INF
	var right := -INF
	var top := -INF
	var bottom := INF
	for node in find_children("*", "LevelRoom", true, false):
		var r := (node as LevelRoom)
		if r.segment != segment:
			continue
		var rect := r.get_rect()
		left = minf(left, rect.position.x)
		right = maxf(right, rect.end.x)
		top = maxf(top, rect.position.y)
		bottom = minf(bottom, rect.end.y)
	return Rect2(left, ceilf(top), right - left, floorf(bottom) - ceilf(top))


func _process(_delta: float) -> void:
	# Keep track of the room the pigeon is in (for checkpoints and debugging).
	if pigeon == null or current_room == null:
		return
	if current_room.get_rect().has_point(pigeon.global_position + Vector2(0, -4)):
		return
	for node in find_children("*", "LevelRoom", true, false):
		var r := node as LevelRoom
		if r.segment == current_room.segment and r.get_rect().has_point(pigeon.global_position + Vector2(0, -4)):
			current_room = r
			_light_rooms()
			return


## Only the room the pigeon is in is lit; every other room sinks into the dark,
## and lights up again when the pigeon comes back. [param instant] skips the fade.
func _light_rooms(instant: bool = false) -> void:
	for node in find_children("*", "LevelRoom", true, false):
		var room := node as LevelRoom
		for child in room.get_children():
			var shade := child as RoomShade
			if shade == null or not shade.follows_pigeon:
				continue
			if instant:
				shade.set_dark(room != current_room)
			elif room == current_room:
				shade.lighten()
			else:
				shade.darken()


func _on_passage(passage: RoomPassage, _who: Pigeon) -> void:
	if _busy or is_finished:
		return
	_busy = true
	pigeon.input_enabled = false
	pigeon.set_physics_process(false)
	var visuals := pigeon.get_node(^"Visuals") as CanvasItem
	# Steps into the opening: walks into the dark.
	var tween := create_tween()
	tween.tween_property(pigeon, "global_position:x", passage.global_position.x, passage_fade_time).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(visuals, "modulate", Color(0.15, 0.15, 0.18), passage_fade_time)
	tween.parallel().tween_property(fade, "modulate:a", 1.0, passage_fade_time).set_delay(passage_fade_time * 0.5)
	await tween.finished
	await get_tree().create_timer(0.15).timeout
	pigeon.respawn_at(passage.entry.global_position)
	pigeon.set_physics_process(true)
	visuals.modulate = Color.WHITE
	var room := get_room_of(passage.entry)
	if room:
		enter_room(room)
	tween = create_tween()
	tween.tween_property(fade, "modulate:a", 0.0, passage_fade_time * 1.4)
	await tween.finished
	pigeon.input_enabled = true
	_busy = false


func _on_nest_reached(nest: CheckpointNest) -> void:
	if nest == current_nest:
		return
	if current_nest:
		current_nest.set_active(false)
	current_nest = nest
	nest.set_active(true)


## Puts the pigeon back at the last nest behind a cut to black.
func return_to_nest(black_time: float = 0.7) -> void:
	if current_nest == null:
		return
	fade.modulate.a = 1.0
	await get_tree().create_timer(black_time).timeout
	pigeon.respawn_at(current_nest.get_spawn_position())
	var room := get_room_of(current_nest)
	if room:
		enter_room(room)
	else:
		camera.snap_to_target()


## After the end card, loads [member next_level] (the fade is already black).
func go_to_next_level() -> void:
	if next_level == "":
		return
	await get_tree().create_timer(next_level_delay).timeout
	get_tree().change_scene_to_file(next_level)
