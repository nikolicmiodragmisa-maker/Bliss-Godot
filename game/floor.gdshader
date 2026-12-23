shader_type spatial;

// One-metre guides provide a speed reference on otherwise empty ground.
varying vec2 metres;
void vertex() {
	metres = VERTEX.xz;
}

void fragment() {
	vec2 width = max(fwidth(metres), vec2(0.00001));
	vec2 pixels = abs(metres - round(metres)) / width;
	float line = 1.0 - smoothstep(0.0, 1.0, min(pixels.x, pixels.y));
	float edge = smoothstep(0.18, 0.86, length(SCREEN_UV - 0.5));
	vec3 slate = mix(vec3(0.105, 0.147, 0.165), vec3(0.055, 0.079, 0.098), edge);
	ALBEDO = slate * (1.0 + 0.19 * line);
	ROUGHNESS = 1.0;
}
