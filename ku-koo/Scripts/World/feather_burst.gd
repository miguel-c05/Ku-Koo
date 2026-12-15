class_name FeatherBurst
extends Node2D
## A few grey feathers knocked loose by a hard landing: they pop up, then
## rock from side to side as they drift down and fade, like real feathers.
## Frees itself when the last feather is gone.

const FEATHER_PATH := "res://Assets/Sprites/Pigeon/feather.png"

## How many feathers, how big (scale of feather.png) and how long they last.
@export var count: int = 6
@export var feather_scale: float = 0.05
@export var life: Vector2 = Vector2(1.4, 2.4)
## Speed of the first pop, and how hard they fall afterwards.
@export var pop_speed: Vector2 = Vector2(45.0, 95.0)
@export var fall_gravity: float = 60.0
@export var max_fall: float = 22.0

var _feathers: Array = []  # each: {sprite, vel, age, life, phase, spin}


## Drops a burst at [param at] (global position) under [param parent].
static func spawn(parent: Node, at: Vector2, amount: int = 6) -> FeatherBurst:
	var b := FeatherBurst.new()
	b.count = amount
	b.z_index = 20
	parent.add_child(b)
	b.global_position = at
	return b


func _ready() -> void:
	var tex: Texture2D = load(FEATHER_PATH) if ResourceLoader.exists(FEATHER_PATH) else null
	if tex == null:
		queue_free()
		return
	for _i in count:
		var s := Sprite2D.new()
		s.texture = tex
		var k := feather_scale * randf_range(0.7, 1.15)
		s.scale = Vector2(k * (1 if randf() < 0.5 else -1), k)
		s.rotation = randf_range(-PI, PI)
		s.modulate = Color(randf_range(0.8, 1.0), randf_range(0.8, 1.0), randf_range(0.85, 1.0), 1.0)
		add_child(s)
		s.position = Vector2(randf_range(-6, 6), -6)
		var a := randf_range(-PI * 0.9, -PI * 0.1)  # upwards fan
		_feathers.append({
			"sprite": s,
			"vel": Vector2.from_angle(a) * randf_range(pop_speed.x, pop_speed.y),
			"age": 0.0,
			"life": randf_range(life.x, life.y),
			"phase": randf() * TAU,
			"spin": randf_range(-6.0, 6.0),
			"landed": false,
		})


func _process(delta: float) -> void:
	var alive := 0
	for f in _feathers:
		f.age += delta
		var s: Sprite2D = f.sprite
		if f.age >= f.life:
			s.visible = false
			continue
		alive += 1
		# Fade out over the last third of its life.
		s.modulate.a = clampf((f.life - f.age) / (f.life * 0.35), 0.0, 1.0)
		if f.landed:
			continue
		# Air drag kills the pop quickly, then a slow capped fall.
		f.vel.x = lerpf(f.vel.x, 0.0, 3.0 * delta)
		f.vel.y = minf(f.vel.y + fall_gravity * delta * 3.0, max_fall)
		# Side-to-side rocking once it is falling.
		var rock := sin(f.age * 4.0 + f.phase)
		var sway := rock * 14.0 * clampf(f.age * 2.0, 0.0, 1.0)
		s.position += Vector2(f.vel.x + sway, f.vel.y) * delta
		f.spin = lerpf(f.spin, 0.0, 2.0 * delta)
		s.rotation += f.spin * delta + rock * 0.6 * delta
		# Settles on the ground: the burst's origin is the pigeon's feet.
		if s.position.y >= 0.0 and f.age > 0.1:
			s.position.y = 0.0
			f.landed = true
	if alive == 0:
		queue_free()
