shader_type canvas_item;
// Soft blur for foreground props that sit out of focus, close to the camera.
// Runtime only: the texture itself is never changed.

// Blur radius in texels of the source texture.
uniform float radius : hint_range(0.0, 20.0) = 6.0;

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE * radius / 3.0;
	vec4 sum = vec4(0.0);
	float total = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float w = exp(-float(x * x + y * y) / 8.0);
			sum += texture(TEXTURE, UV + vec2(float(x), float(y)) * step_uv) * w;
			total += w;
		}
	}
	COLOR = sum / total * COLOR;
}
