shader_type spatial;

// A surface of the district: asphalt, concrete, brick, steel or glass (see
// data/materials/). Cel lighting from cel_light.gdshaderinc, and wear drawn as
// flat shapes cut hard from noise in the world as it stood at rest (see the
// rest_* uniforms below), so a box of any size gets them at the same scale,
// neighbouring boxes join up, and a piece that falls carries them with it. A
// material turns on the shapes it needs:
// - patches: a lighter tone over part of the surface, as worn or washed;
// - courses: brick rows with mortar, a few bricks darker;
// - rust, two-toned, and chips of bare metal through the paint;
// - cracks in the surface, as asphalt has;
// - dirt kicked up low down;
// - glints: two hard diagonal streaks of reflected sky, for glass.
// The `crack` instance uniform draws cracks as a piece is damaged (0 none,
// 1 about to break).

#include "res://shaders/cel_light.gdshaderinc"
#include "res://shaders/wear.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.6);
// The highlight band's strength (cel_shine): 0.5 steel, 0.8 glass.
uniform float shine : hint_range(0.0, 1.0) = 0.15;

uniform float patch_scale = 0.9;
// How much of the surface the lighter tone covers, and how much lighter.
uniform float patch_cover : hint_range(0.0, 1.0) = 0.0;
uniform float patch_lighten = 1.08;

// Brick length and height in metres; zero draws no courses.
uniform vec2 course_size = vec2(0.0);
uniform vec3 mortar : source_color = vec3(0.5);
// How much of the bricks are darker, and by how much.
uniform float dark_bricks : hint_range(0.0, 1.0) = 0.0;

// Rust coverage and chipped paint, as cel_study.py's wear amounts.
uniform float rust : hint_range(0.0, 1.0) = 0.0;
uniform float chips : hint_range(0.0, 1.0) = 0.0;

// Width of the cracks drawn in the surface, zero for none, and their scale.
uniform float crack_lines = 0.0;
uniform float crack_scale = 2.2;

// How high dirt reaches on average, in metres of height at rest (the floor is
// at 0); zero for none.
uniform float dirt_height = 0.0;

// How bright the glints are; zero for none.
uniform float glint : hint_range(0.0, 1.0) = 0.0;

instance uniform float crack = 0.0;

// Where the mesh sat in the world while its piece stood, as the columns and
// origin of a transform (BuildingPiece.rest_frame and pin_wear). The wear is
// drawn from the vertex and normal in this frame, so a falling piece, its
// rubble and its fragments keep their patches, rust, courses and dirt. Unset
// (rest_x zero), the mesh's own frame is used, for scenery that never moves.
instance uniform vec3 rest_x = vec3(0.0);
instance uniform vec3 rest_y = vec3(0.0, 1.0, 0.0);
instance uniform vec3 rest_z = vec3(0.0, 0.0, 1.0);
instance uniform vec3 rest_origin = vec3(0.0);

const vec3 RUST_DARK = vec3(0.0844, 0.0152, 0.0040);
const vec3 RUST_LIGHT = vec3(0.3419, 0.0844, 0.0137);
const vec3 BARE_METAL = vec3(0.3419, 0.3419, 0.3185);
const vec3 GLINT = vec3(0.9, 0.85, 0.75);

varying vec3 rest_position;
varying vec3 rest_normal;

void vertex() {
	mat4 rest = MODEL_MATRIX;
	if (dot(rest_x, rest_x) > 0.0) {
		rest = mat4(vec4(rest_x, 0.0), vec4(rest_y, 0.0), vec4(rest_z, 0.0), vec4(rest_origin, 1.0));
	}
	rest_position = (rest * vec4(VERTEX, 1.0)).xyz;
	rest_normal = normalize((rest * vec4(NORMAL, 0.0)).xyz);
}

// Where a point lies on its face: across (along x or z, whichever the face
// runs along) and up, for courses and glints on walls.
vec2 face_coordinates(vec3 position, vec3 normal) {
	vec3 n = abs(normal);
	if (n.y > n.x && n.y > n.z) {
		return position.xz;
	}
	return vec2(n.x > n.z ? position.z : position.x, position.y);
}

void fragment() {
	vec3 p = rest_position;
	vec3 colour = albedo;
	if (patch_cover > 0.0) {
		float lighter = wear_cut(wear_fbm(p * patch_scale, 5, 0.6), 1.0 - patch_cover);
		colour = mix(colour, min(colour * patch_lighten + 0.004, vec3(1.0)), lighter);
	}
	vec2 face = face_coordinates(p, rest_normal);
	bool wall = abs(rest_normal.y) < 0.7;
	// Derivatives are taken before the branch on wall, which differs from
	// pixel to pixel.
	if (course_size.x > 0.0) {
		// Rows of bricks, every other one shifted by half a brick, with
		// mortar 3 cm wide. Faded out where a brick is only a few pixels,
		// so the joints do not crawl in the distance.
		vec2 brick = face / course_size;
		vec2 blur = fwidth(brick);
		if (wall) {
			brick.x += mod(floor(brick.y), 2.0) * 0.5;
			vec2 within = fract(brick);
			vec2 half_joint = vec2(0.015) / course_size;
			vec2 joint = 1.0 - smoothstep(half_joint - blur * 0.5, half_joint + blur * 0.5, min(within, 1.0 - within));
			float visible = 1.0 - smoothstep(0.15, 0.35, max(blur.x, blur.y));
			float side = abs(rest_normal.x) > abs(rest_normal.z) ? 1.0 : 2.0;
			float dark = step(1.0 - dark_bricks, wear_hash(vec3(floor(brick), side)));
			colour = mix(colour, colour * 0.78, dark * visible);
			colour = mix(colour, mortar, max(joint.x, joint.y) * visible);
		}
	}
	if (rust > 0.0) {
		float patches = wear_cut(wear_fbm(p * 2.4, 6, 0.6), 0.66 - rust * 0.2);
		vec3 rust_colour = mix(RUST_DARK, RUST_LIGHT, wear_cut(wear_fbm(p * 9.0, 4, 0.5), 0.5));
		colour = mix(colour, rust_colour, patches);
	}
	if (chips > 0.0) {
		float fade = 1.0 - smoothstep(0.25, 0.5, length(fwidth(p * 16.0)));
		float chip = wear_cut(wear_fbm(p * 16.0, 4, 0.7), 0.72 - chips * 0.06);
		colour = mix(colour, BARE_METAL, chip * fade);
	}
	if (crack_lines > 0.0) {
		float line = abs(wear_fbm(p * crack_scale, 6, 0.5) - 0.48);
		colour = mix(colour, colour * 0.5, 1.0 - wear_cut(line, crack_lines));
	}
	if (dirt_height > 0.0) {
		colour = mix(colour, WEAR_DIRT, wear_dirt(p.y, p, dirt_height) * WEAR_DIRT_COVER);
	}
	if (glint > 0.0) {
		// A wide and a narrow streak every 1.6 m along the diagonal.
		float along = (face.x + face.y * 0.8) / 1.6;
		float edge = max(fwidth(along), 1e-4);
		if (wall) {
			float streak = fract(along);
			float on = smoothstep(0.12 - edge, 0.12 + edge, streak) - smoothstep(0.3 - edge, 0.3 + edge, streak)
				+ smoothstep(0.38 - edge, 0.38 + edge, streak) - smoothstep(0.44 - edge, 0.44 + edge, streak);
			colour = mix(colour, GLINT, on * glint);
		}
	}
	if (crack > 0.0) {
		float line = abs(wear_fbm(p * 1.6 + vec3(3.7), 5, 0.55) - 0.5);
		colour = mix(colour, colour * 0.3, 1.0 - wear_cut(line, crack * 0.035));
	}
	ALBEDO = colour;
	ROUGHNESS = 0.8;
	cel_shine = 0.0;
	if (cel_look > 0.5) {
		cel_shine = shine;
		METALLIC = 0.0;
		AO = 0.0;
	}
}
