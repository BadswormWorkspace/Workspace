shader_type spatial;

// One module of a robot, all its cubes in one mesh. Each vertex carries its
// cube's index in UV2.x; the cube's colour multiplier and whether it still
// stands are read from one texel of cube_state, so damage changes a texel and
// never the mesh. A cube that is gone collapses to a point.

uniform vec4 albedo : source_color = vec4(1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D cube_state : filter_nearest, repeat_disable;

varying vec3 tint;

void vertex() {
	vec4 state = texelFetch(cube_state, ivec2(int(UV2.x), 0), 0);
	tint = state.rgb;
	if (state.a < 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = albedo.rgb * tint;
	METALLIC = metallic;
	ROUGHNESS = roughness;
}
