shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform float reach;
uniform vec2 near_limits;
uniform float front;
uniform vec2 edge;
uniform float margin;
uniform bool detected;
uniform float strength = 1.0;
uniform int wall_count = 0;
uniform vec3 wall_planes[8];
uniform vec3 wall_back[8];
uniform float wall_top;
uniform float eye_y;
uniform vec2 slopes;
uniform vec3 levels;
uniform vec3 other_levels;
uniform bool paired;
uniform vec3 low_levels;
uniform vec3 other_low_levels;
uniform bool show_low_cover;
uniform vec2 low;
uniform vec2 limited;
uniform float arc_spacing = 0.4;
uniform float arc_width = 0.095;
uniform float dot_pitch = 0.22;
uniform bool partial_dots = true;
// World-space convex faces. The same vertices supply the visible and
// physical solids. Two independent intervals, one per test obstacle.
uniform vec4 faces[48];
uniform int column_faces;
uniform int rock_faces;
uniform vec3 shelf;
uniform vec3 gold : source_color = vec3(1.0, 0.77, 0.40);
uniform vec3 ember : source_color = vec3(1.0, 0.43, 0.20);
uniform vec3 red : source_color = vec3(1.0, 0.25, 0.22);
varying vec2 ground;
varying vec2 from_apex;
varying vec3 apex;

void vertex() {
	ground = VERTEX.xz;
	from_apex = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz;
	apex = MODEL_MATRIX[3].xyz;
}

bool obstructed(vec3 start, vec3 delta, int first, int count) {
	float lo = 0.0;
	float hi = 1.0;
	for (int i = 0; i < count; i++) {
		vec4 plane = faces[first + i];
		float a = dot(plane.xyz, start) - plane.w;
		float b = dot(plane.xyz, delta);
		if (abs(b) < 0.000001) {
			if (a > 0.0) { return false; }
		} else {
			float t = -a / b;
			if (b < 0.0) { lo = max(lo, t); }
			else { hi = min(hi, t); }
			if (lo > hi) { return false; }
		}
	}
	return true;
}

// Positive when a ray to this part of a standing or crouching unit
// clears every box plane. Sample on the actual floor under this decal.
float clearance(float target_y, float radius, vec2 sides) {
	float height = target_y - eye_y;
	float gap = min(slopes.x * radius - height, slopes.y * radius + height);
	if (shelf.x > 0.0 && abs(from_apex.x) > 0.00001) {
		float t = (shelf.y - apex.x) / from_apex.x;
		if (t > 0.0 && t < 1.0) {
			gap = min(gap, mix(eye_y, target_y, t) - shelf.x - margin);
		}
	}
	if (wall_count > 0 && min(eye_y, target_y) <= wall_top) {
		float end_t = target_y > wall_top ? (wall_top - eye_y) / max(height, 0.000001) : 1.0;
		for (int i = 0; i < wall_count; i++) {
			int k = 4 * i;
			vec3 p = vec3(from_apex, 1.0 / max(end_t, 0.000001));
			float bound = max(sides[i], max(dot(wall_planes[k+2], p), dot(wall_planes[k+3], p)));
			if (eye_y > wall_top) {
				p.z = -height / max(eye_y - wall_top, 0.000001);
				bound = max(bound, max(max(dot(wall_back[k], p), dot(wall_back[k+1], p)),
					max(dot(wall_back[k+2], p), dot(wall_back[k+3], p))));
			}
			gap = min(gap, bound - margin);
		}
	}
	if (gap > 0.0 && (column_faces + rock_faces) > 0) {
		vec3 start = vec3(apex.x, eye_y, apex.z);
		vec3 delta = vec3(from_apex.x, height, from_apex.y);
		if (column_faces > 0 && obstructed(start, delta, 0, column_faces)) { return -1.0; }
		if (rock_faces > 0 && obstructed(start, delta, column_faces, rock_faces)) { return -1.0; }
	}
	return gap;
}

float exposure(vec3 body, float floor_y, float radius, vec2 sides) {
	float head = clearance(floor_y + body.x, radius, sides);
	float chest = clearance(floor_y + body.y, radius, sides);
	float legs = clearance(floor_y + body.z, radius, sides);
	return max(head, max(chest, legs));
}

void fragment() {
	// One decal for both sectors. The exact same side edges clip both fills.
	float radius = length(ground);
	float side = -ground.y * edge.y - abs(ground.x) * edge.x;
	float inset = min(reach - radius, side) + margin;
	float floor_y = max(apex.y - 0.001, 0.0);
	vec2 sides = vec2(0.0);
	for (int i = 0; i < wall_count; i++) {
		sides[i] = max(dot(wall_planes[i*4].xy, from_apex), dot(wall_planes[i*4+1].xy, from_apex));
	}
	// A sightline is a planning aid. Posture never shortens the painted
	// reach. A real wall, crest, pillar or rock can still interrupt it.
	float a = exposure(levels, floor_y, radius, sides);
	float b = paired ? exposure(other_levels, floor_y, radius, sides) : a;
	float standing = max(a, b);
	float near_reach = max(near_limits.x, near_limits.y);
	bool near_a = radius <= near_limits.x + margin;
	bool near_b = radius <= near_limits.y + margin;
	bool near_field = near_a || near_b;
	bool sample_low = (show_low_cover && near_field) || (paired && partial_dots && (low.x + low.y > 0.0));
	float ca = sample_low ? exposure(low_levels, floor_y, radius, sides) : a;
	float cb = (sample_low && paired) ? exposure(other_low_levels, floor_y, radius, sides) : ca;
	bool risk_a = low.x > 0.5 ? (ca >= 0.0 && (near_a || limited.x < 0.5)) : a >= 0.0;
	bool risk_b = low.y > 0.5 ? (cb >= 0.0 && (near_b || limited.y < 0.5)) : b >= 0.0;
	// A different size alone moves the common boundary without a band of dots.
	bool same_cover = (ca >= 0.0) == (cb >= 0.0);
	bool between_limits = near_a != near_b && same_cover && low.x == limited.x && low.y == limited.y;
	bool partial = paired && partial_dots && (((a >= 0.0) != (b >= 0.0)) || (!between_limits && risk_a != risk_b));
	// Each member must clear their own obstacle AND be within their own range.
	bool cover_arcs = show_low_cover && near_field && !(near_a && ca >= 0.0) && !(near_b && cb >= 0.0);
	inset = min(inset, standing);
	if (shelf.x > 0.0) {
		float across = (apex.x + from_apex.x - shelf.y) * shelf.z;
		inset = min(inset, floor_y > 0.01 ? across : -across);
	}
	float pixels = inset / max(fwidth(inset), 0.00001);
	float coverage = smoothstep(-0.5, 0.5, pixels);
	float rim = 1.0 - smoothstep(0.8, 1.8, pixels);
	float depth = clamp(radius / reach, 0.0, 1.0);

	// No far-zone underpaint, divider, side rim or enclosing terminal arc.
	// Each complete pitch ends in a gap, even at a non-default range.
	float radial_pixel = max(fwidth(radius), 0.00001);
	float split = (radius - near_reach) / radial_pixel;
	float far_zone = cover_arcs ? 1.0 : smoothstep(-0.5, 0.5, split);
	float span = reach - near_reach;
	float count = max(1.0, floor(span / arc_spacing + 0.5));
	// Even a fully solid open sector can have arcs behind low cover.
	float pitch = span >= arc_spacing * 0.5 ? span / count : arc_spacing;
	float arc = abs(fract((radius - near_reach) / pitch) - 0.5) * pitch;
	float half_line = min(0.34 * pitch, arc_width * 0.5);
	float aa = radial_pixel * 0.55;
	float band = 1.0 - smoothstep(half_line - aa, half_line + aa, arc);

	float advance = (front - radius) / radial_pixel;
	float active = smoothstep(-0.5, 0.5, advance);
	float lip = (1.0 - smoothstep(0.6, 1.6, abs(advance))) * step(0.00001, front);
	vec3 inner = detected ? red : ember;
	vec3 fill = mix(gold, inner, active);
	vec3 highlight = mix(inner, vec3(1.0, 0.83, 0.54), 0.40);
	float near_opacity = detected ? 0.45 : mix(mix(0.23, 0.11, depth), 0.38, active);
	near_opacity = mix(near_opacity, 0.97, max(rim, lip));
	float far_opacity = band * (detected ? 0.80 : mix(0.48, 0.78, active));
	if (!detected) { far_opacity = max(far_opacity, lip * (1.0 - smoothstep(-2.0, 0.0, (front - reach) / radial_pixel))); }
	float opacity = mix(near_opacity, far_opacity, far_zone);
	// Dot rows follow the arcs. The near pattern is fixed to the floor.
	float ang = atan(ground.x, max(-ground.y, 0.00001));
	float row = (floor((radius - near_reach) / pitch) + 0.5) * pitch + near_reach;
	float u = fract(ang * row / dot_pitch + 0.5) - 0.5;
	float point = length(fract(from_apex / dot_pitch + 0.5) - 0.5) * dot_pitch;
	float soft = min(0.12 * dot_pitch, radial_pixel * 0.55);
	float dots = 1.0 - smoothstep(0.22 * dot_pitch - soft, 0.22 * dot_pitch + soft, point);
	float dotted_band = 1.0 - smoothstep(0.22 * dot_pitch - soft, 0.22 * dot_pitch + soft, length(vec2(u * dot_pitch, arc)));
	if (partial) {
		// Bright beads identify mixed risk without cutting gaps into
		// the underlying arcs or suppressing the acquisition front.
		// A dot in the solid part must not bleed across the antialiased
		// transition into the first gap between arcs.
		float accent = near_field && !cover_arcs ? dots * 0.83 : smoothstep(0.15, 0.90, band) * dotted_band * 0.99;
		opacity = max(opacity, accent);
	}
	vec3 ink = mix(fill, gold, rim * (1.0 - far_zone));
	ALBEDO = detected ? red : mix(ink, highlight, lip);
	ALPHA = strength * coverage * opacity;
}
