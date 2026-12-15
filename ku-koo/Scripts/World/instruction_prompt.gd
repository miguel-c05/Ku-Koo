@tool
class_name InstructionPrompt
extends Area2D
## In-world instruction ("A / D  to walk"). Appears when the pigeon enters the
## zone the first time the action is needed and fades once it is done; never
## shown again, except prompts marked [member show_every_time] (the coo).
## Placeholder lettering: a Label; later a hand-lettered sprite.

@export_multiline var text: String = "":
	set(value):
		text = value
		if _label:
			_label.text = value
			_label.place(label_offset)
## The [signal Pigeon.action] that completes it (&"jump", &"peck", &"coo"...).
@export var completed_by: StringName = &""
@export var show_every_time: bool = false
## Inactive prompts stay hidden until activate() (e.g. "stay in the shadow"
## only after the first catch).
@export var active: bool = true
## For prompts with no single completing action: done once the pigeon walks out of the zone.
@export var complete_on_exit: bool = false
@export var zone_size: Vector2 = Vector2(120, 80):
	set(value):
		zone_size = value
		queue_redraw()
## Where the text sits, relative to the zone's origin (bottom centre).
@export var label_offset: Vector2 = Vector2(0, -60)
@export var font_size: int = 18

var _label: CloudText
var _done: bool = false
var _pigeon: Pigeon
var _tween: Tween


func _ready() -> void:
	_label = CloudText.new()
	_label.text = text
	_label.set_style(font_size)
	_label.base_scale = Vector2(0.5, 0.5)
	add_child(_label, false, Node.INTERNAL_MODE_FRONT)
	_label.place(label_offset)
	if Engine.is_editor_hint():
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = zone_size
	shape.shape = rect
	shape.position = Vector2(0, -zone_size.y * 0.5)
	add_child(shape, false, Node.INTERNAL_MODE_FRONT)
	collision_layer = 0
	collision_mask = 2  # pigeon layer
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	var pigeon := body as Pigeon
	if pigeon == null or not active or (_done and not show_every_time):
		return
	_pigeon = pigeon
	if not pigeon.action.is_connected(_on_action):
		pigeon.action.connect(_on_action)
	_fade(1.0)


func _on_body_exited(body: Node2D) -> void:
	if body != _pigeon:
		return
	_fade(0.0)
	if complete_on_exit:
		_done = true
	if _pigeon.action.is_connected(_on_action):
		_pigeon.action.disconnect(_on_action)
	_pigeon = null


## Starts showing the prompt (connect any signal here).
func activate(_arg: Variant = null) -> void:
	active = true
	for body in get_overlapping_bodies():
		_on_body_entered(body)


## Marks the prompt as done and fades it (connect any signal here).
func complete(_arg: Variant = null) -> void:
	_done = true
	_fade(0.0, 0.8)


func _on_action(action_name: StringName) -> void:
	if completed_by != &"" and action_name == completed_by:
		_done = true
		_fade(0.0, 0.8)


## Drifts in like smoke when shown, thins away when no longer needed.
func _fade(to: float, _duration: float = 0.35) -> void:
	if to > 0.0:
		_label.appear()
	else:
		_label.vanish()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2(-zone_size.x * 0.5, -zone_size.y), zone_size), Color(1, 0.9, 0.4, 0.15))
