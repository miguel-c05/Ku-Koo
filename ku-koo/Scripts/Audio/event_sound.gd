class_name EventSound
extends AudioStreamPlayer2D
## A positional sound meant to be triggered from any signal in the editor
## (Node > Signals > connect to play_event). Extra signal arguments are ignored.

@export_range(0.0, 0.5) var pitch_variation: float = 0.05
## Pitch the variation is centred on (below 1 sounds heavier and lower).
@export_range(0.5, 2.0) var base_pitch: float = 1.0


func play_event(_arg1: Variant = null, _arg2: Variant = null) -> void:
	if stream == null:
		return
	pitch_scale = base_pitch + randf_range(-pitch_variation, pitch_variation)
	play()
