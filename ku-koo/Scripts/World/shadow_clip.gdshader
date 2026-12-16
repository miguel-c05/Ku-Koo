shader_type canvas_item;

// Where the shadow is cut off on each side, from 0 (left edge of the image) to 1 (right edge).
uniform float clip_left : hint_range(0.0, 1.0) = 0.0;
uniform float clip_right : hint_range(0.0, 1.0) = 1.0;
// How soft the cut is, so it fades instead of a hard line.
uniform float feather = 0.04;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float keep = smoothstep(clip_left, clip_left + feather, UV.x)
			* (1.0 - smoothstep(clip_right - feather, clip_right, UV.x));
	COLOR = vec4(c.rgb, c.a * keep);
}
