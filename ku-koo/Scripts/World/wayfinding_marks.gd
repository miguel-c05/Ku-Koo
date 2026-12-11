@tool
class_name WayfindingMarks
extends Node2D
## White pigeon droppings and the odd grey feather on sills, ledges and roofs
## on the way forward, left by the town's other pigeons (GDD, Wayfinding
## marks). Part of the painting, not an overlay: used sparingly, only where
## the route is not obvious. Placeholder drawing; one decal set for the game.
## Origin = on the surface, at the left end of [member width].

@export var width: float = 40.0:
	set(value):
		width = value
		queue_redraw()
@export var droppings: int = 4:
	set(value):
		droppings = value
		queue_redraw()
@export var feather: bool = true:
	set(value):
		feather = value
		queue_redraw()
@export var random_seed: int = 3:
	set(value):
		random_seed = value
		queue_redraw()
## Painted feather (Drive Decals/Wayfinding-marks.png), drawn whole at
## [member feather_scale] instead of the drawn placeholder feather.
@export var feather_texture: Texture2D:
	set(value):
		feather_texture = value
		queue_redraw()
@export var feather_scale: float = 0.05:
	set(value):
		feather_scale = value
		queue_redraw()
## Briefly brighter when a light passes (night levels); 0 = off.
@export var glint: float = 0.0


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	for i in droppings:
		var x := rng.randf_range(0.0, width)
		var r := rng.randf_range(1.0, 1.8)
		draw_circle(Vector2(x, -r * 0.4), r, Color(0.93, 0.92, 0.88, 0.95))
		draw_circle(Vector2(x + r * 0.4, -r * 0.5), r * 0.45, Color(0.6, 0.6, 0.58, 0.8))
	if feather:
		var x := rng.randf_range(width * 0.3, width * 0.9)
		if feather_texture:
			var sz := feather_texture.get_size() * feather_scale
			draw_texture_rect(feather_texture, Rect2(Vector2(x - sz.x * 0.5, -sz.y), sz), false)
			return
		var base := Vector2(x, -0.8)
		var tip := base + Vector2(9, -2.5)
		draw_line(base, tip, Color(0.45, 0.45, 0.48), 0.8)
		draw_colored_polygon(PackedVector2Array([base + Vector2(1, 0), tip, base + Vector2(4, -3.2), base + Vector2(2, -2.2)]), Color(0.62, 0.63, 0.66, 0.95))
