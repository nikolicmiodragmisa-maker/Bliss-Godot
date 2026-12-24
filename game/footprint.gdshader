shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 ink : source_color;
uniform float stroke_px = 1.8;
uniform float fill = 0.0;

void fragment() {
	// The plane spans three radii. Only the ink thickness uses screen pixels.
	float d = length((UV - vec2(0.5)) * 3.0);
	float pixel = max(length(vec2(dFdx(d), dFdy(d))), 0.00001);
	float distance_px = abs(d - 1.0) / pixel;
	float half_line = stroke_px * 0.5;
	float line = 1.0 - smoothstep(half_line - 0.5, half_line + 0.5, distance_px);
	float rim = 1.0 - smoothstep(half_line, half_line + 1.2, distance_px);
	ALBEDO = mix(vec3(0.018, 0.04, 0.05), ink.rgb, max(line, 1.0 - rim));
	ALPHA = max(max(line, rim * 0.65), fill * (1.0 - step(1.0, d)));
}
