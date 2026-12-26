// Wear drawn as flat shapes, shared by the module and surface shaders: value
// noise with no texture, cut hard into patches, as cel_study.py cuts Blender's
// noise with constant colour ramps. Values are in 0..1 with a mean of 0.5.

// Dirt kicked up low down: the study's colour (sRGB 0.42, 0.34, 0.24, here
// linear), how far it covers what it reaches, and the height its ragged top
// edge reaches with the noise at its mean.
const vec3 WEAR_DIRT = vec3(0.147, 0.0953, 0.0467);
const float WEAR_DIRT_COVER = 0.55;

float wear_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float wear_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float n000 = wear_hash(cell);
	float n100 = wear_hash(cell + vec3(1.0, 0.0, 0.0));
	float n010 = wear_hash(cell + vec3(0.0, 1.0, 0.0));
	float n110 = wear_hash(cell + vec3(1.0, 1.0, 0.0));
	float n001 = wear_hash(cell + vec3(0.0, 0.0, 1.0));
	float n101 = wear_hash(cell + vec3(1.0, 0.0, 1.0));
	float n011 = wear_hash(cell + vec3(0.0, 1.0, 1.0));
	float n111 = wear_hash(cell + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y),
		mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y), u.z);
}

// Octaves of noise, each twice as fine and `roughness` times as strong.
float wear_fbm(vec3 p, int octaves, float roughness) {
	float total = 0.0;
	float weight = 1.0;
	float weights = 0.0;
	for (int i = 0; i < octaves; i++) {
		total += wear_noise(p) * weight;
		weights += weight;
		weight *= roughness;
		p = p * 2.03 + vec3(17.1, 5.3, 11.7);
	}
	return total / weights;
}

// 1 where value is above threshold, 0 below, with an edge one pixel wide so
// the shapes stay hard without crawling.
float wear_cut(float value, float threshold) {
	float edge = max(fwidth(value) * 0.5, 1e-4);
	return smoothstep(threshold - edge, threshold + edge, value);
}

// 1 on the dirt low down, 0 above: below `height` (the world height of the
// point plus noise on the shape, with its mean taken out).
float wear_dirt(float world_height, vec3 shape_position, float height) {
	float edge = world_height + wear_fbm(shape_position * 3.0, 2, 0.5) - 0.5;
	return 1.0 - wear_cut(edge, height);
}
