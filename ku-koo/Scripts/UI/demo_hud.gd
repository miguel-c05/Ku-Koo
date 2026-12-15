class_name DemoHUD
extends CanvasLayer
## Demo-only overlay: controls legend (F1), pigeon debug line, and a visual
## cue for the partner's call (stands in for the stereo-panned sound).
## Not part of the final game UI, which shows only the painted world.

@export var pigeon: Pigeon
@export var partner: PartnerCall
@export var help_label: Label
@export var status_label: Label
@export var partner_cue: Label
@export var show_status: bool = true
## "ku-koo" drifting in at the screen edge (the side she is on) when she
## answers the pigeon's coo. Not shown for calls a level makes (the opening).
@export var show_partner_cue: bool = true
@export var cue_font_size: int = 48
## Where her answer comes from (Level 1: the entrance window). On screen, the
## "ku-koo" appears there and drifts right to left, out into the room; off
## screen, it appears at the screen edge on that side. Empty = her position.
@export var partner_cue_anchor: Node2D
## How far the "ku-koo" drifts while it shows (screen pixels).
@export var cue_drift: float = 160.0
## Replaces the controls legend when not empty (each demo has its own).
@export_multiline var help_text: String = ""

const STATE_NAMES := {
	Pigeon.State.IDLE: "parado",
	Pigeon.State.WALK: "a andar",
	Pigeon.State.AIR: "no ar",
	Pigeon.State.PECK: "a bicar",
	Pigeon.State.COO: "a arrulhar",
	Pigeon.State.PUSH: "a empurrar/puxar",
	Pigeon.State.HANG: "pendurado",
}

var _cue_tween: Tween
var _cue: CloudText
var _cue_id: int = 0


func _ready() -> void:
	partner_cue.modulate.a = 0.0
	# Developer help and status start hidden; F1 shows them.
	help_label.visible = false
	status_label.visible = false
	if help_text != "":
		help_label.text = help_text
	_cue = CloudText.new()
	add_child(_cue)
	_cue.set_style(cue_font_size)
	_cue.drift = Vector2(8, 5)
	if partner and show_partner_cue:
		partner.answered.connect(_on_partner_called)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_help"):
		help_label.visible = not help_label.visible
		status_label.visible = help_label.visible and show_status
	elif event.is_action_pressed(&"reset_demo"):
		get_tree().reload_current_scene()


func _process(_delta: float) -> void:
	if pigeon == null or not status_label.visible:
		return
	var beak := "vazio"
	if pigeon.hold.is_carrying():
		beak = pigeon.hold.carried.display_name
	elif pigeon.hold.is_grabbing():
		beak = "a agarrar"
	var focus := "-"
	if pigeon.peck_ability.focused:
		focus = pigeon.peck_ability.focused.prompt
	var flaps := "inf" if pigeon.max_air_flaps < 0 else str(pigeon.max_air_flaps - pigeon.flaps_used)
	status_label.text = "Estado: %s   |   Bico: %s   |   Bicar: %s   |   Bater asas: %s" % [
		STATE_NAMES.get(pigeon.state, "?"), beak, focus, flaps]


func _on_partner_called(from_position: Vector2) -> void:
	var origin := partner_cue_anchor.global_position if partner_cue_anchor else from_position
	var screen := get_viewport().get_visible_rect().size
	var screen_pos := get_viewport().get_canvas_transform() * origin
	_cue.text = "ku-koo"
	_cue.reset_size()
	var margin := 60.0 + _cue.size.x * 0.5
	var start := screen_pos
	if not Rect2(Vector2.ZERO, screen).grow(-margin).has_point(screen_pos):
		var on_right := screen_pos.x >= screen.x * 0.5
		start = Vector2(screen.x - margin if on_right else margin, clampf(screen_pos.y, margin, screen.y - margin))
	_cue.place(start)
	_cue.appear()
	# It comes out of where she is: from the right it drifts left, and the other way round.
	var direction := -1.0 if start.x >= screen.x * 0.5 else 1.0
	var drift := create_tween()
	drift.tween_property(_cue, "home:x", _cue.home.x + direction * cue_drift, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cue_id += 1
	var id := _cue_id
	await get_tree().create_timer(2.0).timeout
	if id == _cue_id:
		_cue.vanish()
