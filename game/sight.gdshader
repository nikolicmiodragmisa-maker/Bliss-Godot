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
uniform vec3 wall_back[4];
uniform float wall_top;
uniform float eye_y;
uniform vec2 slopes;
uniform vec3 levels;
uniform vec3 shelf;
uniform vec3 gold : source_color = vec3(1.0, 0.77, 0.40);
uniform vec3 ember : source_color = vec3(1.0, 0.43, 0.20);
uniform vec3 red : source_color = vec3(1.0, 0.25, 0.22);
varying vec2 ground;
varying vec2 from_apex;
varying vec2 origin_xy;

void vertex() {
	ground = VERTEX.xz;
	from_apex = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz;
	origin_xy = MODEL_MATRIX[3].xy;
}

// Positive when a ray to this part of a standing or crouching unit
// clears every box plane. Sample on the actual floor under this decal.
float clearance(float target_y, float radius, float sides) {
	float height = target_y - eye_y;
	float gap = min(slopes.x * radius - height, slopes.y * radius + height);
	if (shelf.x > 0.0 && abs(from_apex.x) > 0.00001) {
		float t = (shelf.y - origin_xy.x) / from_apex.x;
		if (t > 0.0 && t < 1.0) {
			gap = min(gap, mix(eye_y, target_y, t) - shelf.x - margin);
		}
	}
	if (has_wall && min(eye_y, target_y) <= wall_top) {
		float end_t = target_y > wall_top ? (wall_top - eye_y) / max(height, 0.000001) : 1.0;
		vec3 p = vec3(from_apex, 1.0 / max(end_t, 0.000001));
		float bound = max(sides, max(dot(wall_planes[2], p), dot(wall_planes[3], p)));
		if (eye_y > wall_top) {
			p.z = -height / max(eye_y - wall_top, 0.000001);
			bound = max(bound, max(max(dot(wall_back[0], p), dot(wall_back[1], p)),
				max(dot(wall_back[2], p), dot(wall_back[3], p))));
		}
		gap = min(gap, bound - margin);
	}
	return gap;
}

void fragment() {
	// One decal for both sectors. The exact same side edges clip both fills.
	float radius = length(ground);
	float side = -ground.y * edge.y - abs(ground.x) * edge.x;
	float inset = min(reach - radius, side) + margin;
	float floor_y = max(origin_xy.y - 0.001, 0.0);
	float sides = max(dot(wall_planes[0].xy, from_apex), dot(wall_planes[1].xy, from_apex));
	float head = clearance(floor_y + levels.x, radius, sides);
	float chest = clearance(floor_y + levels.y, radius, sides);
	float knees = clearance(floor_y + levels.z, radius, sides);
	inset = min(inset, max(head, max(chest, knees)));
	if (shelf.x > 0.0) {
		float across = (origin_xy.x + from_apex.x - shelf.y) * shelf.z;
		inset = min(inset, floor_y > 0.01 ? across : -across);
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
