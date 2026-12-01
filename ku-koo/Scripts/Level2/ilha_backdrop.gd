@tool
class_name IlhaBackdrop
extends Node2D
## Background layer of the ilha (house front kit, first use): a row of tiny
## workers' houses with doors, windows and shutters, one front with blue and
## white tiles (the Porto easter egg). No outlines, as the style guide asks
## of background layers. Placeholder drawing; replace with the painted house
## front kit. Origin = left end, at ground level.

@export var span: float = 2400.0:
	set(value):
		span = value
		queue_redraw()
@export var height: float = 360.0:
	set(value):
		height = value
		queue_redraw()
@export var random_seed: int = 11:
	set(value):
		random_seed = value
		queue_redraw()
## Index of the house that gets the tiles.
@export var tiled_house: int = 4:
	set(value):
		tiled_house = value
		queue_redraw()
## Spans (x from, x to) left plain: something else is painted there.
@export var gaps: Array[Vector2] = []:
	set(value):
		gaps = value
		queue_redraw()
@export var wall_colors: PackedColorArray = [Color(0.42, 0.39, 0.35), Color(0.36, 0.34, 0.31), Color(0.45, 0.41, 0.33), Color(0.33, 0.32, 0.31)]
@export var shutter_colors: PackedColorArray = [Color(0.27, 0.33, 0.3), Color(0.3, 0.32, 0.38), Color(0.36, 0.28, 0.22)]


func _in_gap(x0: float, x1: float) -> bool:
	for g in gaps:
		if x1 > g.x and x0 < g.y:
			return true
	return false


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var x := 0.0
	var i := 0
	while x < span:
		var w := rng.randf_range(150, 230)
		var h := height * rng.randf_range(0.86, 1.0)
		var wall: Color = wall_colors[rng.randi() % wall_colors.size()]
		if not _in_gap(x, x + w):
			draw_rect(Rect2(x, -h, w, h), wall)
			# Soot and damp at the foot of the wall.
			draw_rect(Rect2(x, -40, w, 40), wall.darkened(0.25))
			# Mud-coloured plinth.
			draw_rect(Rect2(x, -14, w, 14), Color(0.25, 0.2, 0.16))
			if i == tiled_house:
				_draw_tiles(Rect2(x + 6, -h + 20, w - 12, h - 60))
			# Door.
			var dx := x + rng.randf_range(16, w - 60)
			draw_rect(Rect2(dx, -110, 42, 110), Color(0.2, 0.16, 0.13))
			draw_rect(Rect2(dx + 4, -106, 34, 102), Color(0.28, 0.22, 0.17))
			# Upstairs windows with shutters.
			var wy := -h + rng.randf_range(40, 70)
			var wx := x + 18.0
			while wx < x + w - 50.0:
				if absf(wx - dx) > 30.0 or wy < -150.0:
					var sc: Color = shutter_colors[rng.randi() % shutter_colors.size()]
					draw_rect(Rect2(wx, wy, 34, 52), Color(0.12, 0.11, 0.11))
					if rng.randf() < 0.6:
						draw_rect(Rect2(wx - 10, wy, 10, 52), sc)
						draw_rect(Rect2(wx + 34, wy, 10, 52), sc)
					else:
						draw_rect(Rect2(wx, wy, 34, 52), sc)
					draw_rect(Rect2(wx - 4, wy + 52, 42, 5), wall.lightened(0.15))
				wx += rng.randf_range(60, 90)
			# Roof edge.
			draw_rect(Rect2(x - 4, -h - 10, w + 8, 12), Color(0.3, 0.22, 0.18))
		x += w
		i += 1


func _draw_tiles(r: Rect2) -> void:
	draw_rect(r, Color(0.78, 0.8, 0.82))
	var s := 9.0
	var yy := r.position.y
	var row := 0
	while yy < r.end.y - s:
		var xx := r.position.x
		var col := 0
		while xx < r.end.x - s:
			var c := Color(0.22, 0.32, 0.55) if (row + col) % 2 == 0 else Color(0.62, 0.68, 0.76)
			draw_rect(Rect2(xx + 1, yy + 1, s - 2, s - 2), c)
			xx += s
			col += 1
		yy += s
		row += 1
