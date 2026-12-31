shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
varying float y; varying vec4 fog;
void vertex() { if (tree_bend > 0.0) VERTEX += lean(VERTEX) - VERTEX; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; y = w.y; fog = smoke(w); }
void fragment() { ALBEDO = mix(mix(INK, MIST, sunk(y)), fog.rgb, fog.a); }
