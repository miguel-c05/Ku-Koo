@tool
class_name CloudText
extends Label
## Soft text that drifts like smoke: it swells in out of nothing, floats
## gently while it is needed, then rises and thins away. Used for the
## opening's "ku-koo" and for every in-world instruction prompt.

@export var appear_time: float = 1.4
@export var vanish_time: float = 1.8
## How far it wanders while it floats (pixels, before scaling) and how fast.
@export var drift: Vector2 = Vector2(3.0, 2.0)
@export var drift_speed: float = 0.6
## How far it rises while appearing and while vanishing.
@export var rise: float = 8.0

## The point it floats around (top-left of the text).
var home: Vector2 = Vector2.ZERO
## The scale it sits at when fully shown (prompts use 0.5 for crisp text).
var base_scale: Vector2 = Vector2.ONE

var _t: float = 0.0
var _rise: float = 0.0
var _puff: float = 1.0
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not Engine.is_editor_hint():
		modulate.a = 0.0


## Soft cream lettering with a blurry dark halo instead of a hard outline.
func set_style(font_size: int) -> void:
	add_theme_font_size_override(&"font_size", font_size)
	add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.84))
	add_theme_constant_override(&"outline_size", maxi(4, font_size / 4))
	add_theme_color_override(&"font_outline_color", Color(0.08, 0.06, 0.05, 0.35))
	add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	add_theme_constant_override(&"shadow_outline_size", maxi(8, font_size / 2))
	add_theme_constant_override(&"shadow_offset_x", 0)
	add_theme_constant_override(&"shadow_offset_y", 0)


## Centres the text on [param at] (in the parent's space).
func place(at: Vector2) -> void:
	reset_size()
	home = at - size * base_scale * 0.5
	_apply()


func appear() -> void:
	_restart()
	_rise = rise
	_puff = 0.9
	_tween.tween_property(self, "modulate:a", 1.0, appear_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "_rise", 0.0, appear_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "_puff", 1.0, appear_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func vanish() -> void:
	_restart()
	_tween.tween_property(self, "modulate:a", 0.0, vanish_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "_rise", -rise, vanish_time).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(self, "_puff", 1.08, vanish_time).set_trans(Tween.TRANS_SINE)


func _restart() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or modulate.a <= 0.001:
		return
	_t += delta * drift_speed
	_apply()


func _apply() -> void:
	scale = base_scale * _puff
	# Grow from the middle, not from the top-left corner.
	var grow := size * base_scale * (_puff - 1.0) * 0.5
	position = home - grow + Vector2(sin(_t * 1.3) * drift.x, cos(_t) * drift.y - _rise) * base_scale
