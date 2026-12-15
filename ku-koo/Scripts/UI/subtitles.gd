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

## Size of the lines that come out of a speaker (see [method show_line_from]).
@export var speech_font_size: int = 34
@export var speech_width: float = 640.0

var _label: Label
var _tween: Tween
var _speech: Label
var _speech_tween: Tween
var _anchor: Node2D
var _anchor_offset: Vector2
var _rise: float = 0.0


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
	_speech = Label.new()
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech.add_theme_font_size_override(&"font_size", speech_font_size)
	_speech.add_theme_color_override(&"font_color", Color(1, 1, 1))
	_speech.add_theme_constant_override(&"outline_size", 10)
	_speech.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.03, 0.85))
	_speech.size = Vector2(speech_width, speech_font_size * 3.0)
	_speech.modulate.a = 0.0
	add_child(_speech)


func _process(_delta: float) -> void:
	if _anchor == null or not is_instance_valid(_anchor) or _speech.modulate.a <= 0.0:
		return
	# Above the speaker's head (or the window they call from), on screen.
	var view := get_viewport().get_visible_rect().size
	var at := _anchor.get_global_transform_with_canvas() * _anchor_offset
	var pos := at - Vector2(_speech.size.x * 0.5, _speech.size.y - _rise)
	var margin := 24.0
	pos.x = clampf(pos.x, margin, view.x - _speech.size.x - margin)
	pos.y = clampf(pos.y, margin, view.y - _speech.size.y - margin)
	_speech.position = pos


## Shows one line coming out of [param anchor] ([param offset] in world units
## from it, e.g. above the head), drifting up like the other text.
func show_line_from(pt: String, en: String, duration: float, anchor: Node2D, offset: Vector2 = Vector2.ZERO) -> void:
	_speech.text = en if language == "en" and en != "" else pt
	_anchor = anchor
	_anchor_offset = offset
	if _speech_tween:
		_speech_tween.kill()
	_rise = 10.0
	_speech_tween = create_tween()
	_speech_tween.tween_property(_speech, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_speech_tween.parallel().tween_property(self, "_rise", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_speech_tween.tween_interval(maxf(duration - 1.2, 0.3))
	_speech_tween.tween_property(_speech, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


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
	# Drifts up into place like the other text, then thins away.
	var base_top := -bottom_margin - font_size * 3.0
	_label.offset_top = base_top + 8.0
	_label.offset_bottom = -bottom_margin + 8.0
	_tween = create_tween()
	_tween.tween_property(_label, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_label, "offset_top", base_top, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_label, "offset_bottom", -bottom_margin, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(maxf(duration - 1.3, 0.3))
	_tween.tween_property(_label, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
