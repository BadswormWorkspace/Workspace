shader_type spatial;

// One module of a robot, all its cubes in one mesh. Each vertex carries its
// cube's index in UV2.x; the cube's colour multiplier and whether it still
// stands are read from one texel of cube_state, so damage changes a texel and
// never the mesh. A cube that is gone collapses to a point, so nothing of it
// is drawn, and the outline pass sees what is behind it.
//
// The light comes from cel_light.gdshaderinc: in the M1 arena (cel_look 0) it
// is drawn as it always was; in the district (cel_look 1) cel shaded, with a
// flat band of dirt low down as strong as grime_amount.

#include "res://shaders/cel_light.gdshaderinc"
#include "res://shaders/wear.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D cube_state : filter_nearest, repeat_disable;
// How much the dirt low on the robot covers its colour (ModuleType.grime).
uniform float grime_amount : hint_range(0.0, 1.0) = 0.0;
// How high the dirt reaches, on average, in metres of world height: above
// the floor, which is at 0 in both levels.
uniform float grime_height = 0.6;
// How much soot covers it: 0 on a robot that works, more on the wreck of a
// destroyed one (ModuleView.burn).
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
// How much a flat colour of its own covers it, whatever the light: an enemy
// about to charge (ModuleView.light_up).
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform vec4 lit_color : source_color = vec4(1.0);

const vec3 SOOT = vec3(0.022, 0.018, 0.016);

varying vec3 tint;
varying vec3 world_position;
varying vec3 model_position;

void vertex() {
	vec4 state = texelFetch(cube_state, ivec2(int(UV2.x), 0), 0);
	tint = state.rgb;
	if (state.a < 0.5) {
		VERTEX = vec3(0.0);
	}
	model_position = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = albedo.rgb * tint;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	cel_shine = 0.0;
	if (cel_look > 0.5) {
		// The dirt's ragged edge follows the model, so it stays put on it as
		// the robot moves; its height is above the floor.
		float dirt = grime_amount > 0.0 ? wear_dirt(world_position.y, model_position, grime_height) : 0.0;
		ALBEDO = mix(ALBEDO, WEAR_DIRT * tint, dirt * grime_amount);
		cel_shine = max(metallic, 0.15);
		METALLIC = 0.0;
		AO = 0.0;
	}
	ALBEDO = mix(ALBEDO, SOOT, burnt);
	cel_shine *= 1.0 - burnt;
	ALBEDO *= 1.0 - lit;
	cel_shine *= 1.0 - lit;
	EMISSION = lit_color.rgb * lit;
}
