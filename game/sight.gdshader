shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float reach;
uniform float near_reach;
uniform float front;
uniform vec2 edge;
uniform float margin;
uniform bool detected;
uniform float strength = 1.0;
uniform bool has_wall = false;
uniform vec3 wall_planes[4];
uniform vec3 gold : source_color = vec3(1.0, 0.77, 0.40);
uniform vec3 ember : source_color = vec3(1.0, 0.43, 0.20);
uniform vec3 red : source_color = vec3(1.0, 0.25, 0.22);
varying vec2 ground;
varying vec2 from_apex;

void vertex() {
	ground = VERTEX.xz;
	from_apex = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz;
}

void fragment() {
	// One decal for both sectors. The exact same side edges clip both fills.
	float radius = length(ground);
	float side = -ground.y * edge.y - abs(ground.x) * edge.x;
	float inset = min(reach - radius, side) + margin;
	if (has_wall) {
		// The same observer-relative half-planes as the sensor. Clip the
		// outline, stripes and both alert colours together as the gaze turns.
		vec3 p = vec3(from_apex, 1.0);
		float sides = max(dot(wall_planes[0], p), dot(wall_planes[1], p));
		float faces = max(dot(wall_planes[2], p), dot(wall_planes[3], p));
		inset = min(inset, max(sides, faces) - margin);
	}
	float pixels = inset / max(fwidth(inset), 0.00001);
	float coverage = smoothstep(-0.5, 0.5, pixels);
	float rim = 1.0 - smoothstep(0.8, 1.8, pixels);
	float depth = clamp(radius / reach, 0.0, 1.0);

	// Ground-space hatching stays fixed during camera moves. Smooth both
	// stripe edges in screen pixels and keep the outer outline continuous.
	float radial_pixel = max(fwidth(radius), 0.00001);
	float split = (radius - near_reach) / radial_pixel;
	float far_zone = smoothstep(-0.5, 0.5, split);
	float divider = 1.0 - smoothstep(0.4, 1.35, abs(split));
	float stripe = dot(ground, vec2(0.707107, 0.707107)) / 0.34;
	float aa = 0.5 * fwidth(stripe);
	float hatch = 1.0 - smoothstep(0.12 - aa, 0.12 + aa, abs(fract(stripe) - 0.5));

	float advance = (front - radius) / radial_pixel;
	float active = smoothstep(-0.5, 0.5, advance);
	float lip = (1.0 - smoothstep(0.6, 1.6, abs(advance))) * step(0.00001, front);
	vec3 inner = detected ? red : ember;
	vec3 fill = mix(gold, inner, active);
	float opacity = mix(mix(0.23, 0.11, depth), 0.38, active);
	float edge_ink = max(rim, divider);
	float striped = mix(0.05, 0.29, hatch) + active * 0.21;
	opacity = mix(opacity, striped, far_zone);
	// A confirmed target turns both zones and every outline red. Keep
	// the hatching legible so the player can still read the two ranges.
	ALBEDO = detected ? red : mix(mix(fill, gold, edge_ink), mix(inner, vec3(1.0, 0.83, 0.54), 0.40), lip);
	if (detected) {
		opacity = mix(0.45, 0.34 + 0.28 * hatch, far_zone);
	}
	ALPHA = strength * coverage * mix(opacity, 0.97, max(edge_ink, lip));
}
