shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Brush strokes: UV.x-0.5 is the signed half width, UV2 the stroke direction.
varying float wy; varying vec4 fog;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wy = w.y; fog = smoke(w);
	float th = (UV2.x - 0.5) * TAU; float ph = (UV2.y - 0.5) * PI;
	vec3 dir = vec3(cos(ph) * cos(th), sin(ph), cos(ph) * sin(th));
	vec3 p = (MODELVIEW_MATRIX * vec4(tree_bend > 0.0 ? lean(VERTEX) : VERTEX, 1.0)).xyz;
	vec3 t = mat3(MODELVIEW_MATRIX) * dir;
	vec3 v = normalize(-p);
	vec3 side = cross(t, v); float l = length(side);
	VERTEX = p + (l > 0.001 ? side / l : vec3(0.0)) * (UV.x - 0.5) + v * 0.03;
	NORMAL = v;
}
void fragment() { ALBEDO = mix(mix(COLOR.rgb, MIST * 0.93, sunk(wy)), fog.rgb, fog.a); }
