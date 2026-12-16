extends Node2D
## Main menu: a living street. On the left the pigeon pecks at the cobbles,
## on the right the title and the buttons. The camera drifts slowly, and now
## and then the partner's coo is heard far away and the pigeon answers.

const CREAM := Color(1.0, 0.95, 0.84)

## The level Play starts.
@export_file("*.tscn") var first_level: String = "res://Scenes/Level1/level_1_butchery_v2.tscn"

@export_group("Street")
## How far (pixels) and how fast the camera drifts, for the slow parallax.
@export var drift_amount: Vector2 = Vector2(16.0, 4.0)
@export var drift_speed: float = 0.05
## Seconds between the pigeon's bursts of pecking at the ground.
@export var peck_every: Vector2 = Vector2(0.6, 1.8)
## How many pecks in a row each time (min, max), like a pigeon feeding.
@export var pecks_in_a_row: Vector2i = Vector2i(1, 3)
## Peck speed (1 = the in-game peck, which is quick).
@export var peck_speed: float = 0.6
## On Play the pigeon walks off to the right: speed (pixels a second) and
## how long before the level loads (the fade to black takes the last 1.4 s).
@export var walk_off_speed: float = 260.0
@export var walk_off_time: float = 2.4

@export_group("Partner")
## Seconds between the partner's far-away coos.
@export var partner_every: Vector2 = Vector2(12.0, 20.0)
@export var first_partner_call: float = 4.0
## How often the pigeon answers her (0 to 1).
@export_range(0.0, 1.0) var answer_chance: float = 0.7

@export_group("Text")
@export var title_size: int = 150
@export var subtitle_size: int = 44
@export var button_size: int = 50
@export var panel_text_size: int = 30
## The credits, one line each. Empty lines leave a gap.
@export_multiline var credits_text: String = "Ku-Koo: after a bird's call\n\nNarrative and level design\nArt\nDevelopment and sound\n\nAfter Henrique Pousão, Natureza-morta com Pombo, 1876\nMuseu Nacional de Soares dos Reis, Porto\n\nJogos Digitais · Mestrado em Multimédia · FEUP"
## The controls shown in Options: key, then what it does.
@export var controls: PackedStringArray = [
	"A / D", "walk",
	"W / S", "look up and down, swing while hanging",
	"Space", "jump, press again in the air to flap",
	"E", "peck, grab, push and pull",
	"Q", "coo",
	"F11", "fullscreen",
]

@onready var camera: Camera2D = $Camera
@onready var pigeon: AnimatedSprite2D = $Street/Pigeon
@onready var partner_voice: AudioStreamPlayer = $PartnerVoice
@onready var pigeon_voice: AudioStreamPlayer = $PigeonVoice
@onready var click: AudioStreamPlayer = $Click
@onready var menu: Control = $UI/Menu
@onready var buttons: VBoxContainer = $UI/Menu/Column/Buttons
@onready var mark: TextureRect = $UI/Mark
@onready var options_panel: Control = $UI/Options
@onready var credits_panel: Control = $UI/Credits
@onready var fade: ColorRect = $UI/Fade

var _t: float = 0.0
var _home: Vector2
var _answer_pending: bool = false
var _leaving: bool = false


func _ready() -> void:
	_home = camera.position
	partner_voice.bus = AudioBuses.far()
	_build_text()
	_connect_buttons()
	# Continue waits for the save system (checkpoint nests).
	$UI/Menu/Column/Buttons/Continue.visible = false
	# A browser tab can't be closed by the game.
	$UI/Menu/Column/Buttons/Exit.visible = not OS.has_feature("web")
	options_panel.visible = false
	credits_panel.visible = false
	# Open like a blink, as every level does.
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	$UI/Menu/Column/Buttons/Play.grab_focus()
	_pigeon_life()
	_partner_calls()


func _process(delta: float) -> void:
	# Slow drift: the layers behind move less than the street (Parallax2D).
	_t += delta * drift_speed * TAU
	camera.position = _home + Vector2(sin(_t) * drift_amount.x, sin(_t * 0.7) * drift_amount.y)
	if mark.visible:
		_place_mark()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and (options_panel.visible or credits_panel.visible):
		_show_menu()
		get_viewport().set_input_as_handled()


# --- The pigeon and its partner -----------------------------------------

func _pigeon_life() -> void:
	while is_inside_tree() and not _leaving:
		pigeon.play(&"idle")
		await get_tree().create_timer(randf_range(peck_every.x, peck_every.y)).timeout
		if not is_inside_tree() or _leaving:
			return
		if _answer_pending:
			_answer_pending = false
			pigeon.play(&"coo")
			pigeon_voice.pitch_scale = randf_range(0.95, 1.05)
			pigeon_voice.play()
			await pigeon.animation_finished
		else:
			pigeon.speed_scale = peck_speed
			for _i in randi_range(pecks_in_a_row.x, pecks_in_a_row.y):
				pigeon.play(&"peck")
				await pigeon.animation_finished
				if not is_inside_tree() or _leaving:
					return
			pigeon.speed_scale = 1.0


func _partner_calls() -> void:
	await get_tree().create_timer(first_partner_call).timeout
	while is_inside_tree() and not _leaving:
		partner_voice.play()
		if randf() < answer_chance:
			_answer_pending = true
		await get_tree().create_timer(randf_range(partner_every.x, partner_every.y)).timeout


# --- Text and buttons ------------------------------------------------------

## The same soft lettering as the in-game cloud text.
func _cloud_style(c: Control, size: int, alpha: float = 1.0) -> void:
	c.add_theme_font_size_override(&"font_size", size)
	c.add_theme_color_override(&"font_color", Color(CREAM, alpha))
	c.add_theme_constant_override(&"outline_size", maxi(4, size / 5))
	c.add_theme_color_override(&"font_outline_color", Color(0.08, 0.06, 0.05, 0.4))
	c.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	c.add_theme_constant_override(&"shadow_outline_size", maxi(8, size / 2))
	c.add_theme_constant_override(&"shadow_offset_x", 0)
	c.add_theme_constant_override(&"shadow_offset_y", 0)


func _button_style(b: Button, size: int) -> void:
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override(&"font_size", size)
	for s in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	# Dim when resting, full cream when chosen.
	b.add_theme_color_override(&"font_color", Color(CREAM, 0.55))
	for s in [&"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(s, CREAM)
	b.add_theme_constant_override(&"outline_size", maxi(4, size / 5))
	b.add_theme_color_override(&"font_outline_color", Color(0.08, 0.06, 0.05, 0.45))
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(_on_focus)


func _build_text() -> void:
	_cloud_style($UI/Menu/Column/Title, title_size)
	_cloud_style($UI/Menu/Column/Subtitle, subtitle_size, 0.85)
	for b in buttons.get_children():
		_button_style(b, button_size)
	# Options: the list of controls.
	_cloud_style($UI/Options/Column/Heading, 80)
	_cloud_style($UI/Options/Column/Sub, 40, 0.85)
	var grid: GridContainer = $UI/Options/Column/Controls
	for i in range(0, controls.size() - 1, 2):
		var key := Label.new()
		key.text = controls[i]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_cloud_style(key, panel_text_size)
		var what := Label.new()
		what.text = controls[i + 1]
		_cloud_style(what, panel_text_size, 0.8)
		grid.add_child(key)
		grid.add_child(what)
	_button_style($UI/Options/Column/Back, button_size)
	# Credits.
	_cloud_style($UI/Credits/Column/Heading, 80)
	var body: Label = $UI/Credits/Column/Body
	body.text = credits_text
	_cloud_style(body, panel_text_size, 0.85)
	_button_style($UI/Credits/Column/Back, button_size)


func _connect_buttons() -> void:
	$UI/Menu/Column/Buttons/Play.pressed.connect(_on_play)
	$UI/Menu/Column/Buttons/Options.pressed.connect(_show_panel.bind(options_panel))
	$UI/Menu/Column/Buttons/Credits.pressed.connect(_show_panel.bind(credits_panel))
	$UI/Menu/Column/Buttons/Exit.pressed.connect(_on_exit)
	$UI/Options/Column/Back.pressed.connect(_show_menu)
	$UI/Credits/Column/Back.pressed.connect(_show_menu)


func _on_focus() -> void:
	mark.visible = true
	_place_mark()
	# No tick for the first focus when the menu opens.
	if not _leaving and _t > 0.0:
		click.play()


## The little feather sits to the left of the chosen button.
func _place_mark() -> void:
	var b := get_viewport().gui_get_focus_owner() as Button
	if b == null or not b.is_visible_in_tree():
		mark.visible = false
		return
	mark.global_position = b.global_position + Vector2(-mark.size.x - 18.0, (b.size.y - mark.size.y) * 0.5)


func _show_panel(panel: Control) -> void:
	menu.visible = false
	panel.visible = true
	panel.get_node("Column/Back").grab_focus()


func _show_menu() -> void:
	options_panel.visible = false
	credits_panel.visible = false
	menu.visible = true
	$UI/Menu/Column/Buttons/Play.grab_focus()


func _on_play() -> void:
	if _leaving:
		return
	_leaving = true
	mark.visible = false
	for b in buttons.get_children():
		b.disabled = true
	# The title and buttons fade away, then the pigeon sets off to the
	# right (home is always to the right) and the screen blinks to black.
	create_tween().tween_property(menu, "modulate:a", 0.0, 0.5)
	pigeon.speed_scale = 1.0
	pigeon.play(&"walk")
	var walk := create_tween()
	walk.tween_property(pigeon, "position:x", pigeon.position.x + walk_off_speed * walk_off_time, walk_off_time)
	var tw := create_tween().set_parallel()
	tw.tween_property(fade, "color:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_delay(walk_off_time - 1.4)
	tw.tween_property(partner_voice, "volume_db", -40.0, 1.4).set_delay(walk_off_time - 1.4)
	await tw.finished
	get_tree().change_scene_to_file(first_level)


func _on_exit() -> void:
	get_tree().quit()
