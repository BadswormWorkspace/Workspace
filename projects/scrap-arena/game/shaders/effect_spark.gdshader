shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// A spark from ImpactEffects (scenes/effects/sparks.tscn): a bright streak in
// the particle's colour, as bright as energy says, so the glow picks it up.
// It gives light rather than taking it, so it is unshaded in both looks, the
// haze does not dim it, and it is added to what is behind it, so it has no
// outline; the colour ramp dims it to nothing as it dies.

uniform float energy = 4.0;

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.a * energy;
}
