shader_type spatial;
// The cold light a small creature throws on the stone around its feet.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
void fragment() { float r = length(UV - 0.5) * 2.0; float a = 0.10 * step(r, 0.55) + 0.13 * (1.0 - smoothstep(0.30, 1.0, r)); if (a < 0.004) discard; ALBEDO = vec3(0.20, 0.52, 0.66) * a; ALPHA = 1.0; }
