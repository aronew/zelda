shader_type spatial;
// The light a shot throws on the stone right under it: this is where it really is.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
varying flat vec4 q;
void vertex() { q = INSTANCE_CUSTOM; }
void fragment() {
	float r = length(UV - 0.5) * 2.0; float a = 0.30 * step(r, 0.42) + 0.22 * (1.0 - smoothstep(0.42, 1.0, r)); if (a < 0.004) discard;
	ALBEDO = (q.y > 0.5 ? vec3(0.62, 0.30, 0.08) : vec3(0.16, 0.50, 0.66)) * a; ALPHA = 1.0;
}
