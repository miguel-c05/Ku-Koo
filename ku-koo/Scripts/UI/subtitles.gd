class_name Subtitles
extends CanvasLayer
## Subtitles for every spoken line (GDD, In-game interface): bottom centre, in
## the instruction lettering, white with a soft dark edge so they read over
## any background. People speak Portuguese; [member language] picks the text
## shown ("pt" or "en", set later from Options). Sized for the 1920 x 1080
## base resolution.

@export_enum("pt", "en") var language: String = "pt"
@export var font_size: int = 40
## Distance from the bottom of the screen.
@export var bottom_margin: float = 90.0

var _label: Label
var _tween: Tween


func _ready() -> void:
	add_to_group(&"subtitles")
	layer = 20
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override(&"font_size", font_size)
	_label.add_theme_color_override(&"font_color", Color(1, 1, 1))
	_label.add_theme_constant_override(&"outline_size", 12)
	_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.03, 0.85))
	_label.anchor_left = 0.15
	_label.anchor_right = 0.85
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_top = -bottom_margin - font_size * 3.0
	_label.offset_bottom = -bottom_margin
	_label.modulate.a = 0.0
	add_child(_label)


## The subtitles node of the current scene, if any.
static func find(from: Node) -> Subtitles:
	return from.get_tree().get_first_node_in_group(&"subtitles") as Subtitles


## Shows one line for [param duration] seconds. [param speaker] is optional
## ("Sr. João"), shown before the line.
func show_line(pt: String, en: String = "", duration: float = 2.6, speaker: String = "") -> void:
	var text := en if language == "en" and en != "" else pt
	if speaker != "":
		text = "%s: %s" % [speaker, text]
	_label.text = text
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(maxf(duration - 0.5, 0.2))
	_tween.tween_property(_label, "modulate:a", 0.0, 0.35)
