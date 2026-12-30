shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

// A ball of fire from a blast (scenes/effects/blast.tscn): it gives light
// rather than taking it, so it is unshaded, and it is drawn in the district's
// flat bands: a bright core where it faces the camera, the particle's colour
// around it and a darker rim, with hard edges between them. The glow picks up
// the core. The particle's colour ramp takes it from yellow to soot.

uniform float energy = 1.25;
uniform float core_from : hint_range(0.0, 1.0) = 0.82;
uniform float rim_below : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	float facing = dot(normalize(NORMAL), normalize(VIEW));
	float band = mix(mix(0.55, 1.0, step(rim_below, facing)), 1.5, step(core_from, facing));
	ALBEDO = COLOR.rgb * band * energy;
	ALPHA = COLOR.a;
}
