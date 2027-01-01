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

// For a track: how far its links have run, from -1, half a link back, to 1,
// half a link on. CUSTOM0 is how far each vertex goes in half a link on, and
// how much its normal turns about the axles; CUSTOM1 how far it goes back, and
// which link it is on, from 1. Both are zero off the links (TrackLoop).
uniform float tread : hint_range(-1.0, 1.0) = 0.0;
uniform vec3 tread_axle = vec3(1.0, 0.0, 0.0);
// How many whole links it has run, and which share of the links is worn
// lighter: one in tread_mark_every, none at 0.
uniform float tread_links = 0.0;
uniform float tread_mark_every = 0.0;

const vec3 SOOT = vec3(0.022, 0.018, 0.016);
// The metal of a worn link.
const vec3 WORN_LINK = vec3(0.30, 0.27, 0.23);

varying vec3 tint;
varying vec3 world_position;
varying vec3 model_position;
varying float worn_link;

void vertex() {
	vec4 state = texelFetch(cube_state, ivec2(int(UV2.x), 0), 0);
	tint = state.rgb;
	if (tread != 0.0) {
		VERTEX += (tread > 0.0 ? CUSTOM0.xyz : CUSTOM1.xyz) * abs(tread);
		float turn = CUSTOM0.w * tread;
		NORMAL = NORMAL * cos(turn) + cross(tread_axle, NORMAL) * sin(turn)
			+ tread_axle * dot(tread_axle, NORMAL) * (1.0 - cos(turn));
	}
	worn_link = 0.0;
	if (tread_mark_every > 0.0 && CUSTOM1.w > 0.5) {
		worn_link = mod(round(CUSTOM1.w - tread_links), tread_mark_every) < 0.5 ? 1.0 : 0.0;
	}
	if (state.a < 0.5) {
		VERTEX = vec3(0.0);
	}
	model_position = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = mix(albedo.rgb, WORN_LINK, step(0.5, worn_link)) * tint;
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
