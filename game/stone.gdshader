shader_type spatial;

// Dressed stone. Keep the silhouette flush with the collision box.
uniform float courses = 3.0;
uniform bool graybox = false;
varying vec3 side;

void vertex() {
	side = abs(NORMAL);
}

void fragment() {
	bool top = side.y > 0.5;
	vec2 face = fract(UV * vec2(3.0, 2.0));
	vec2 tile = top ? vec2(1.0, courses) : vec2(side.x > 0.5 ? courses : 1.0, 7.0);
	vec2 block = face * tile;
	float tone = fract(dot(floor(block), vec2(0.37, 0.62)));
	vec2 seam = min(fract(block), 1.0 - fract(block)) / max(fwidth(block), vec2(0.0001));
	float edge = min(seam.x, seam.y);
	float bevel = smoothstep(0.25, 1.55, edge) + 0.18 * (1.0 - smoothstep(1.5, 2.6, edge));
	float grain = fract(52.982 * fract(dot(floor(face * tile * vec2(50, 60)), vec2(0.0671, 0.00584))));
	vec3 stone = mix(vec3(0.33, 0.32, 0.29), vec3(0.41, 0.39, 0.35), tone);
	float light = top ? 1.18 : mix(1.05, 0.56, face.y);
	float band = smoothstep(0.03, 0.08, min(face.x, 1.0 - face.x));
	ALBEDO = graybox ? vec3(0.34, 0.37, 0.40) : stone * mix(0.36, 1.0, bevel) * light * (0.95 + 0.1 * grain) * (1.12 - 0.12 * band);
	ROUGHNESS = 0.92;
}
