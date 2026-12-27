shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

// A puff of dust or smoke from ImpactEffects (scenes/effects/dust.tscn and
// dust_cloud.tscn): a round particle in its colour, lit by
// cel_light.gdshaderinc, so in the district it takes the hard bands of the
// sun and its shadow, with no soft gradient across it, and in the M1 arena it
// is lit as M1 draws. It is see-through, as much as the particle's alpha
// says (its colour ramp fades it out). Its material draws before the other
// see-through ones (render priority -1 in the scenes), so an enemy's
// telegraph or a spark in or behind the dust still shows over it; solid
// things, shots included, it veils.
// Being drawn after the outline pass, it has no outline of its own.

#include "res://shaders/cel_light.gdshaderinc"

// How opaque a puff is at most.
uniform float opacity : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * opacity;
	ROUGHNESS = 1.0;
	cel_shine = 0.0;
	if (cel_look > 0.5) {
		METALLIC = 0.0;
		AO = 0.0;
	}
}
