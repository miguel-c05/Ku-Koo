shader_type canvas_item;
// Colour grade for a whole level, on a full-screen ColorRect in a CanvasLayer
// above the world and below the text. It reads what is already drawn and
// changes its colour, so every sprite, light and sky gets the same mood:
// warm and dark in the butchery, grey and cool in the ilha.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
// 1 = colours as painted, 0 = grey.
uniform float saturation : hint_range(0.0, 1.5) = 1.0;
uniform float contrast : hint_range(0.5, 1.5) = 1.0;
uniform float brightness : hint_range(0.5, 1.5) = 1.0;
// Multiplied over everything (white = no tint).
uniform vec4 tint : source_color = vec4(1.0);
// Darkened corners: strength, and where the darkening starts (0 centre, 1 edge).
uniform float vignette : hint_range(0.0, 1.0) = 0.4;
uniform float vignette_start : hint_range(0.0, 1.0) = 0.45;
uniform vec4 vignette_color : source_color = vec4(0.03, 0.02, 0.02, 1.0);

void fragment() {
	vec3 c = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= tint.rgb * brightness;
	// Distance from the centre, a little wider than tall like the screen.
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.85) * 2.0;
	float v = smoothstep(vignette_start, 1.3, length(d)) * vignette;
	c = mix(c, vignette_color.rgb, v);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
