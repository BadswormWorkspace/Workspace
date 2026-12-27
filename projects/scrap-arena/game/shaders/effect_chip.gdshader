shader_type spatial;
render_mode cull_disabled, depth_draw_always;

// A chip of brick or concrete, or a shard of glass, from ImpactEffects
// (scenes/effects/chips.tscn and shards.tscn): a small solid in the
// particle's colour, lit by cel_light.gdshaderinc, so in the district it is
// one flat band at a time, with a hard highlight as strong as shine as it
// turns to the sun, and in the M1 arena it is lit as M1 draws. Chips and
// shards draw in flat colours with no outline: they are drawn among the
// see-through materials, after the outline pass, since at their size an
// outline would leave only a dark speck. They write depth all the same, so
// they hide each other as solids do. Their material draws with the dust, before
// the other see-through ones (render priority -1 in the scenes).

#include "res://shaders/cel_light.gdshaderinc"

// The highlight band's strength (cel_shine): 0.15 for brick and concrete,
// 0.8 for glass, as their surfaces have it.
uniform float shine : hint_range(0.0, 1.0) = 0.15;
// How opaque they are: 1 for chips, a little less for glass.
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = opacity;
	ROUGHNESS = 0.8;
	cel_shine = 0.0;
	if (cel_look > 0.5) {
		cel_shine = shine;
		METALLIC = 0.0;
		AO = 0.0;
	}
}
