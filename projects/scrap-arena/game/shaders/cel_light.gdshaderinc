// The light() of the module and surface shaders, shared. It draws two looks,
// chosen by the shader global cel_look that each level sets (see Look):
//
// - cel_look 1, the district: the cel-shaded look of the reference render
//   workspace/2026-12-25_scrap-arena/references/m2-look-wasteland.png, made
//   by projects/scrap-arena/art/studies/cel_study.py ("cel-wasteland"). The
//   sun is cut into three hard bands: the darkest is the albedo times
//   shadow_tint, the brightest the albedo in the sun's colour, the middle one
//   45% of the way between. A hard highlight band shows where the sun
//   reflects, as strong as cel_shine says, and faces seen edge on take a
//   little of the sky's colour.
// - cel_look 0, the M1 arena: the engine's own lighting for a shader without
//   a light() function (Lambert diffuse, Schlick-GGX specular), copied from
//   Godot 4.8's scene_forward_lights_inc.glsl, so a material looks as it did
//   before. Only the specular's energy compensation, which the engine reads
//   from a lookup texture a shader cannot reach, is approximated.
//
// A shader that includes this writes cel_shine in fragment(), and in the cel
// look sets METALLIC and AO to 0: the bands are the whole light, so the
// engine must not darken them by the metallic, nor add ambient light or
// reflections to them. The colours below are linear.

global uniform float cel_look;
// The darkest band, multiplied into the albedo: shadow tinted towards purple.
uniform vec3 shadow_tint = vec3(0.38, 0.26, 0.42);

// How strong the highlight band is, from the including shader's fragment():
// the study's metal amount, 1 for chrome, 0.5 for steel, 0.15 for paint.
varying float cel_shine;

// Where the middle and the brightest band start, as N.L times the shadow. The
// middle one starts where the study's starts. The study's brightest band never
// shows: its sunlit ground and walls are all in the middle band. Here the
// brightest takes only faces turned close to the sun, such as a robot's
// slopes; the ground (N.L 0.76) and walls stay in the middle band, as there.
const float CEL_MIDDLE_FROM = 0.074;
const float CEL_LIT_FROM = 0.8;
// How far the middle band is from the darkest to the brightest.
const float CEL_MIDDLE = 0.45;
// The highlight: the study's glossy reflection of its sun (roughness 0.22,
// so alpha 0.0484) and its uniform sky, cut at 0.55; at most 40% of the way
// to a warm white, times cel_shine.
const float CEL_GLOSS_ALPHA = 0.0484;
const float CEL_GLOSS_SUN = 0.85;
const float CEL_GLOSS_SKY = 0.16;
const float CEL_HIGHLIGHT_FROM = 0.55;
const float CEL_HIGHLIGHT_STRENGTH = 0.4;
const vec3 CEL_HIGHLIGHT = vec3(1.0, 0.98, 0.92);
// Faces seen this close to edge on (N.V at most this: the study's Layer
// Weight facing of 0.72 at blend 0.35) take this share of the sky's colour,
// times their band. Faces that look up (world normal y above CEL_RIM_UP) take
// none: on the ground the study's rim draws a ring round the camera, which
// in the game would move with it.
const float CEL_RIM_FACING = 0.162;
const float CEL_RIM_UP = 0.7;
const float CEL_RIM = 0.25;
const vec3 CEL_RIM_COLOUR = vec3(0.98, 0.72, 0.42);
// A light other than the sun, should one come: one hard step in its colour.
const float CEL_OTHER_LIGHT_FROM = 0.25;

float cel_schlick_fresnel(float u) {
	float m = 1.0 - u;
	float m2 = m * m;
	return m2 * m2 * m;
}

// The study's glossy reflection of the sun, plus its sky, for one point.
float cel_gloss(vec3 normal, vec3 light, vec3 view, float attenuation) {
	vec3 half_vector = normalize(view + light);
	float nl = max(dot(normal, light), 0.0);
	float nv = max(dot(normal, view), 1e-4);
	float nh = max(dot(normal, half_vector), 0.0);
	float a2 = CEL_GLOSS_ALPHA * CEL_GLOSS_ALPHA;
	float d_term = nh * nh * (a2 - 1.0) + 1.0;
	float distribution = a2 / (PI * d_term * d_term);
	float visibility = 0.5 / (nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2) + 1e-5);
	return CEL_GLOSS_SKY + CEL_GLOSS_SUN * distribution * visibility * nl * attenuation;
}

void light() {
	if (cel_look > 0.5) {
		if (LIGHT_IS_DIRECTIONAL) {
			float sun = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
			float band = sun < CEL_MIDDLE_FROM ? 0.0 : (sun < CEL_LIT_FROM ? CEL_MIDDLE : 1.0);
			vec3 colour = mix(shadow_tint, LIGHT_COLOR / PI, band);
			float highlight = cel_gloss(NORMAL, LIGHT, VIEW, ATTENUATION) >= CEL_HIGHLIGHT_FROM ? CEL_HIGHLIGHT_STRENGTH * cel_shine : 0.0;
			bool looks_up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y > CEL_RIM_UP;
			float rim = dot(NORMAL, VIEW) <= CEL_RIM_FACING && !looks_up ? CEL_RIM * band : 0.0;
			// The engine multiplies DIFFUSE_LIGHT by the albedo, not
			// SPECULAR_LIGHT, so the mixes towards a fixed colour go there.
			DIFFUSE_LIGHT += colour * (1.0 - highlight) * (1.0 - rim);
			SPECULAR_LIGHT += CEL_HIGHLIGHT * highlight * (1.0 - rim) + CEL_RIM_COLOUR * rim;
		} else {
			DIFFUSE_LIGHT += LIGHT_COLOR / PI * step(CEL_OTHER_LIGHT_FROM, max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION);
		}
	} else {
		// The engine's default, for A = 0 (no light size), specular 0.5 and
		// no clearcoat, in its order of operations.
		float n_dot_l = min(dot(NORMAL, LIGHT), 1.0);
		float c_n_dot_v = max(dot(NORMAL, VIEW), 1e-4);
		float c_n_dot_l = max(n_dot_l, 0.0);
		vec3 half_vector = normalize(VIEW + LIGHT);
		float c_l_dot_h = clamp(dot(LIGHT, half_vector), 0.0, 1.0);
		if (METALLIC < 1.0) {
			float diffuse_brdf_n_l = c_n_dot_l * (1.0 / PI);
			DIFFUSE_LIGHT += LIGHT_COLOR * diffuse_brdf_n_l * ATTENUATION;
		}
		if (ROUGHNESS > 0.0) {
			float c_n_dot_h = clamp(dot(NORMAL, half_vector), 0.0, 1.0);
			float alpha_ggx = ROUGHNESS * ROUGHNESS;
			float a = c_n_dot_h * alpha_ggx;
			float k = alpha_ggx / (1.0 - c_n_dot_h * c_n_dot_h + a * a);
			float distribution = k * k * (1.0 / PI);
			float visibility = 0.5 / mix(2.0 * c_n_dot_l * c_n_dot_v, c_n_dot_l + c_n_dot_v, alpha_ggx);
			float c_l_dot_h5 = cel_schlick_fresnel(c_l_dot_h);
			vec3 f0 = mix(vec3(0.16 * 0.5 * 0.5), ALBEDO, vec3(METALLIC));
			float f90 = clamp(dot(f0, vec3(50.0 * 0.33)), METALLIC, 1.0);
			vec3 fresnel = f0 + (f90 - f0) * c_l_dot_h5;
			// The engine's multiscattering compensation, 1 + f0 (1 / E - 1),
			// with E, the directional albedo at f0 = 1, from Karis's analytic
			// fit of the lookup texture: 1 - 0.55 roughness.
			vec3 energy_compensation = 1.0 + f0 * (1.0 / (1.0 - 0.55 * ROUGHNESS) - 1.0);
			vec3 specular_brdf_n_l = energy_compensation * c_n_dot_l * distribution * fresnel * visibility;
			SPECULAR_LIGHT += specular_brdf_n_l * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
		}
	}
}
