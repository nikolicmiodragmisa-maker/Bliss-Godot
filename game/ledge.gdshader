shader_type spatial;
uniform float edge_x;
uniform bool graybox = false;
varying vec3 world;
varying float upper;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upper = NORMAL.y;
}

void fragment() {
	vec2 width = max(fwidth(world.xz), vec2(0.00001));
	vec2 dist = abs(world.xz - round(world.xz)) / width;
	float line = 1.0 - smoothstep(0.0, 1.0, min(dist.x, dist.y));
	float lip = 1.0 - smoothstep(0.02, 0.06, abs(world.x - edge_x));
	float strata = 0.7 + 0.2 * fract(world.y * 2.0 + sin(world.z * 2.0) * 0.05);
	vec3 rock = vec3(0.13, 0.16, 0.19) * strata;
	vec3 top = vec3(0.125, 0.195, 0.212) * (1.0 + line * 0.20);
	if (graybox) {
		rock = vec3(0.34, 0.37, 0.40);
		top = vec3(0.19, 0.21, 0.23) * (1.0 + line * 0.20);
	}
	ALBEDO = upper > 0.5 ? mix(top, vec3(0.67, 0.55, 0.36), lip) : rock;
	ROUGHNESS = 0.97;
}
