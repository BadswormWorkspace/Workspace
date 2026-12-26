shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;

// The district's outlines, in one pass over the whole screen: a quad that
// covers the view (see Look.add_outlines) finds edges in what the opaque pass
// drew, where the depth jumps or the normal turns, and draws them dark brown.
// It works on whatever is on screen, so robots, buildings, fragments and
// debris all get lines, and a cube the module shader hides leaves none.
// Lines further away fade into the haze as the surfaces do.

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normal_roughness : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform vec3 line_colour : source_color = vec3(0.11, 0.06, 0.04);
// How far the samples are from the pixel, in pixels at 900 rows: lines are
// about twice as wide.
uniform float line_width = 1.0;
// A depth jump of this share of the distance makes an edge.
uniform float depth_threshold = 0.08;
// Normals turned by more than this (1 - cos of the angle) make an edge.
uniform float normal_threshold = 0.35;
// The haze, as the environment's depth fog has it.
uniform vec3 haze_colour : source_color = vec3(0.93, 0.70, 0.48);
uniform float haze_begin = 15.0;
uniform float haze_end = 100.0;
uniform float haze_amount = 0.6;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// The distance from the camera of what was drawn at a point of the screen,
// from its depth; the sky, where nothing was drawn, has depth 0.
float view_distance(float depth, vec2 uv, mat4 inv_projection) {
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}

vec3 view_normal(vec2 uv) {
	return normalize(textureLod(normal_roughness, uv, 0.0).xyz * 2.0 - 1.0);
}

void fragment() {
	vec2 step_uv = line_width * max(1.0, VIEWPORT_SIZE.y / 900.0) / VIEWPORT_SIZE;
	vec2 offsets[4] = { vec2(step_uv.x, 0.0), vec2(-step_uv.x, 0.0), vec2(0.0, step_uv.y), vec2(0.0, -step_uv.y) };
	float centre_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	float centre = view_distance(centre_depth, SCREEN_UV, INV_PROJECTION_MATRIX);
	bool centre_drawn = centre_depth > 0.0;
	vec3 normal = centre_drawn ? view_normal(SCREEN_UV) : vec3(0.0, 0.0, 1.0);
	float d[4];
	float nearest = centre;
	float turn = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + offsets[i];
		float depth = textureLod(depth_texture, uv, 0.0).r;
		d[i] = view_distance(depth, uv, INV_PROJECTION_MATRIX);
		nearest = min(nearest, d[i]);
		// The sky has no normal to turn; only its depth edge counts.
		if (centre_drawn && depth > 0.0) {
			turn = max(turn, 1.0 - dot(normal, view_normal(uv)));
		}
	}
	// The second difference of the distance along each axis: near zero
	// across a flat face, even one seen at a slant, and large where one thing
	// passes in front of another.
	float jump = max(abs(d[0] + d[1] - 2.0 * centre), abs(d[2] + d[3] - 2.0 * centre));
	float edge = jump > depth_threshold * nearest || turn > normal_threshold ? 1.0 : 0.0;
	float haze = smoothstep(haze_begin, haze_end, nearest) * haze_amount;
	ALBEDO = mix(line_colour, haze_colour, haze);
	ALPHA = edge;
}
