class_name LightGlow
extends Node
## Makes a light breathe. Add it as a child of any light (a light shaft sprite,
## a lamp glow, a lit patch of floor): the parent's brightness drifts gently
## down and back up, never in a regular rhythm, so the light feels alive
## without being noticed. Optionally its size swells a touch too, which moves
## the soft edge in and out.

## How much dimmer it can get at its lowest (0.1 = down to 90%). Keep it small.
@export_range(0.0, 0.5) var strength: float = 0.1
## How fast it drifts (about one slow breath every few seconds at 1.0).
@export var speed: float = 0.7
## Optional size breathing (0.02 = up to 2% bigger), from the sprite's centre.
@export_range(0.0, 0.1) var swell: float = 0.0

var _target: CanvasItem
var _base_alpha: float = 1.0
var _base_scale: Vector2 = Vector2.ONE
var _t: float = 0.0
var _phase: Vector3


func _ready() -> void:
	_target = get_parent() as CanvasItem
	if _target == null:
		set_process(false)
		return
	_base_alpha = _target.modulate.a
	if _target is Node2D:
		_base_scale = (_target as Node2D).scale
	# Every light starts somewhere different, so they never pulse together.
	_phase = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta * speed
	# Three slow waves at unrelated speeds: the mix never repeats in an obvious way.
	var wave := sin(_t + _phase.x) * 0.5 + sin(_t * 1.73 + _phase.y) * 0.3 + sin(_t * 2.91 + _phase.z) * 0.2
	var amount := 0.5 + 0.5 * wave  # 0..1
	# Only ever dims (never past its set brightness), so nothing gets harsher.
	_target.modulate.a = _base_alpha * (1.0 - strength * amount)
	if swell > 0.0 and _target is Node2D:
		(_target as Node2D).scale = _base_scale * (1.0 + swell * (1.0 - amount))
