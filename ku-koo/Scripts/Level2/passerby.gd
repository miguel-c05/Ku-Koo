class_name Passerby
extends Actor
## A neighbour walking the lane on the middle layer (level 2, mechanic 3).
## Walks between two points, steps around the pigeon or shoos it, never
## catches it. Turns and murmurs when the pigeon coos (child CooListener).

@export var pigeon: Pigeon
@export var left_x: float = 0.0
@export var right_x: float = 400.0
@export var pause_time: Vector2 = Vector2(1.0, 3.0)
@export var shoo_distance: float = 46.0
@export var shoo_lines: PackedStringArray = ["Xô!", "Sai daí!"]
@export var murmurs: PackedStringArray = ["Hm?", "Um pombo...", "Coitado."]
@export var bubble: SpeechBubble

var _shoo_cooldown: float = 0.0
var _paused: bool = false


func _ready() -> void:
	super()
	_patrol()


func _physics_process(delta: float) -> void:
	_shoo_cooldown = maxf(_shoo_cooldown - delta, 0.0)
	if pigeon == null or _shoo_cooldown > 0.0 or not is_walking:
		return
	var d := pigeon.global_position - global_position
	if absf(d.x) < shoo_distance and absf(d.y) < 40.0 and signf(d.x) == float(facing):
		_shoo()


func _patrol() -> void:
	while is_inside_tree():
		var target := right_x if global_position.x < (left_x + right_x) * 0.5 else left_x
		await walk_to(Vector2(target, global_position.y))
		await get_tree().create_timer(randf_range(pause_time.x, pause_time.y)).timeout
		while _paused:
			await get_tree().create_timer(0.3).timeout


## Stops, shoos the pigeon and steps around it.
func _shoo() -> void:
	_shoo_cooldown = 6.0
	_paused = true
	var target := global_position.x
	stop()
	if bubble:
		bubble.say(shoo_lines[randi() % shoo_lines.size()], 1.2)
	await rattle(0.3, 1.0)
	# Steps around: carries on to the far side of the pigeon.
	if pigeon:
		target = pigeon.global_position.x + facing * 30.0
	await walk_to(Vector2(clampf(target, left_x, right_x), global_position.y))
	_paused = false
	_patrol()


func hear_coo(who: Pigeon = null) -> void:
	if who:
		face_towards(who.global_position.x)
	if bubble:
		bubble.say(murmurs[randi() % murmurs.size()], 1.4)
