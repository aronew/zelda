class_name Wheat extends Node3D
## A standing crop. A slash mows it, a burst flattens it, and beasts give themselves away by the furrow they leave.
var blocks := {}; var grid := {}; var mat := ShaderMaterial.new(); static var cut_ever := 0

func clump() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5
	var quad := func(a: Vector3, b: Vector3, wa: float, wb: float, c: Color, fill: float, ua: float, ub: float, z: float):
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		for v in [[a, -wa, ua], [a, wa, ua], [b, wb, ub], [a, -wa, ua], [b, wb, ub], [b, -wb, ub]]: st.set_uv(Vector2(0.5, v[2])); st.set_uv2(Vector2(fill, 0)); st.set_normal(Vector3.UP); st.set_color(c); st.add_vertex(v[0] + n * v[1] + Vector3(0, 0, z))
	for i in 7:
		var x := (i - 3) * 0.085 + r.randf_range(-0.03, 0.03); var z := r.randf_range(-0.18, 0.18); var h := r.randf_range(0.66, 0.98); var lean := r.randf_range(-0.10, 0.20); var c := Color(1, 1, 1) * r.randf_range(0.82, 1.12); c.a = 1
		var a := Vector3(x, 0, z); var b := Vector3(x + lean * 0.35, h * 0.55, z); var e := Vector3(x + lean, h, z); var tip := e + Vector3(lean * 0.55 + 0.03, 0.17, 0)
		quad.call(a, b, 0.026, 0.024, c, 0.0, 0.0, 0.55, 0.0); quad.call(b, e, 0.024, 0.020, c, 0.0, 0.55, 0.85, 0.0); quad.call(a, b, 0.014, 0.012, c, 1.0, 0.0, 0.55, 0.012); quad.call(b, e, 0.012, 0.010, c, 1.0, 0.55, 0.85, 0.012)
		if i % 7 != 2: var m := e.lerp(tip, 0.45); quad.call(e.lerp(tip, -0.18), m, 0.016, 0.062, c, 0.0, 0.86, 0.93, 0.004); quad.call(m, e.lerp(tip, 1.25), 0.062, 0.006, c, 0.0, 0.93, 1.0, 0.004); quad.call(e.lerp(tip, 0.0), m, 0.012, 0.042, c, 1.0, 0.86, 0.93, 0.016); quad.call(m, e.lerp(tip, 1.05), 0.042, 0.004, c * 1.1, 1.0, 0.93, 1.0, 0.016)
	return st.commit()

func setup(list: Array) -> void:
	add_to_group("cuttable"); mat.shader = load("res://shaders/wheat.gdshader"); var mesh := clump(); var parts := {}
	for a in list: parts.get_or_add(Vector2i(floori(a[0] / 9.0), floori(a[1] / 9.0)), []).append(a)
	for k in parts:
		var l: Array = parts[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = l.size()
		for i in l.size():
			var p := Vector3(l[i][0], 0, l[i][1]); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf_range(-0.35, 0.35)).scaled(Vector3(1, randf_range(0.84, 1.10), 1)), p)); var t := randf(); mm.set_instance_color(i, Color("#8f6c30").lerp(Color("#b98f45"), t) if t > 0.18 else Color("#6f5529")); mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
			grid.get_or_add(Vector2i(floori(p.x), floori(p.z)), []).append([p, mm, i, false])
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1.0; add_child(m)

## Mows what lies within r of a point, in front of it or all round.
func cut(at: Vector3, dir: Vector3, r: float, all_round: bool) -> void:
	var n := 0; var c := Vector3.ZERO
	for x in range(floori(at.x - r), floori(at.x + r) + 1):
		for z in range(floori(at.z - r), floori(at.z + r) + 1):
			for g in grid.get(Vector2i(x, z), []):
				if g[3]: continue
				var v: Vector3 = g[0] - at; v.y = 0
				if v.length() < r and (all_round or v.length() < 0.5 or dir.dot(v.normalized()) > 0.15): g[3] = true; g[1].set_instance_custom_data(g[2], Color(1, 0, 0, 0)); n += 1; c += g[0]
	if n == 0: return
	cut_ever += n; c /= n; Sfx.play("reap", -5, 0.12); Fx.burst(c + Vector3.UP * 0.5, Color("#b98f45"), mini(6 + n * 2, 30), 4.6, 0.035, dir + Vector3.UP * 0.7, 55.0, 7.0, 0.75); Fx.burst(c + Vector3.UP * 0.4, Color("#6f5529"), mini(4 + n, 16), 3.2, 0.03, Vector3.UP, 70.0, 6.0, 0.6)
	if randf() < 0.05 * n and Fx.world.has_method("bounty"): Fx.world.bounty(c)

func _process(_d: float) -> void:
	var l := PackedVector4Array()
	for b in get_tree().get_nodes_in_group("beasts"):
		if l.size() < 6 and b.global_position.distance_to(Air.middle) < 14.0: l.append(Vector4(b.global_position.x, b.global_position.z, 0.85, 0))
	while l.size() < 6: l.append(Vector4.ZERO)
	mat.set_shader_parameter("movers", l)
