class_name ForegroundParallax
extends Node2D
## Something very close to the camera (a post between rooms): it slides past
## faster than the rooms behind it. Place it where it should be when the camera
## is centred on it; [member factor] > 1 moves it faster than the world.

@export var factor: Vector2 = Vector2(1.35, 1.1)

var _home: Vector2


func _ready() -> void:
	_home = global_position


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	global_position = c + (_home - c) * factor
