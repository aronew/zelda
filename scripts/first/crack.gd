class_name Crack extends MeshInstance3D
## The ground has split, and far below something red is burning. Beside every grindstone there is one: that is the way home.
func setup(_w: Lowlight, size: float, seed_: int) -> void:
	var q := PlaneMesh.new(); q.size = Vector2(2.2, 1.3) * size * 0.78; mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/crack.gdshader"); s.set_shader_parameter("seed", float(seed_ % 97) + 0.5); s.render_priority = 2; material_override = s; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
