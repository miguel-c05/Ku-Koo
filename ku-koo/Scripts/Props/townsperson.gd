class_name Townsperson
extends Node2D
## A background person who turns to look when the pigeon coos.

## Sprite2D or AnimatedSprite2D (the Drive "AdultMan" frames via AnchoredSprite).
@export var sprite: Node2D
@export var bubble: SpeechBubble
@export var voice: EventSound
@export var lines: PackedStringArray = ["Hm?", "Um pombo?", "Coitado..."]

var _line: int = 0


func hear_coo(pigeon: Pigeon = null) -> void:
	if pigeon and sprite:
		# The art faces right; turn towards the pigeon.
		var left := pigeon.global_position.x < global_position.x
		if sprite is AnimatedSprite2D:
			# Mirror with the scale so the feet stay on the origin.
			sprite.scale.x = -absf(sprite.scale.x) if left else absf(sprite.scale.x)
		else:
			sprite.set(&"flip_h", left)
		if sprite is AnimatedSprite2D and (sprite as AnimatedSprite2D).sprite_frames.has_animation(&"look"):
			var anim := sprite as AnimatedSprite2D
			anim.play(&"look")
			get_tree().create_timer(1.5).timeout.connect(func() -> void: anim.play(&"idle"))
	bubble.say(lines[_line % lines.size()], 1.5)
	_line += 1
	if voice:
		voice.play_event()
	var tween := create_tween()
	tween.tween_property(sprite, "position:y", sprite.position.y - 3.0, 0.08)
	tween.tween_property(sprite, "position:y", sprite.position.y, 0.12)
