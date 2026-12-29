extends Node
## Impact language: hit-stop, camera trauma, slashes, sparks, ink splats.
var trauma := 0.0
var stop_until := 0
var world: Node3D
var _slash := preload("res://shaders/slash.gdshader")

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS

func _process(d: float) -> void:
	var real := d / maxf(Engine.time_scale, 0.001)
	trauma = maxf(0.0, trauma - real * 1.9)
	Engine.time_scale = 0.04 if Time.get_ticks_msec() < stop_until else 1.0

func hitstop(ms: int) -> void: stop_until = maxi(stop_until, Time.get_ticks_msec() + ms)
func shake(a: float) -> void: trauma = minf(1.0, trauma + a)

func slash(parent: Node3D, radius: float, a0: float, a1: float, tint: Color, time := 0.24, y := 0.75, width := 0.62, tilt := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 36
	for i in n:
		var q := []
		for k in [i, i + 1]:
			var u: float = float(k) / n; var a := lerpf(a0, a1, u); var dir := Vector3(sin(a), 0, cos(a))
			q.append([dir * (radius - width), Vector2(u, 0)]); q.append([dir * radius, Vector2(u, 1)])
		for j in [0, 1, 3, 0, 3, 2]: st.set_uv(q[j][1]); st.add_vertex(q[j][0])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = _slash; mat.set_shader_parameter("tint", tint); mat.set_shader_parameter("life", 0.0); m.material_override = mat
	parent.add_child(m); m.position.y = y; m.rotation.z = tilt
	if time > 0.0:
		var t := m.create_tween(); t.tween_method(func(v): mat.set_shader_parameter("life", v), 0.05, 1.0, time); t.tween_callback(m.queue_free)
	return m

func burst(pos: Vector3, color: Color, count := 12, speed := 5.0, size := 0.06, dir := Vector3.UP, spread := 80.0, grav := 9.0, life := 0.45) -> void:
	var p := CPUParticles3D.new(); world.add_child(p); p.global_position = pos
	p.one_shot = true; p.explosiveness = 1.0; p.amount = count; p.lifetime = life; p.direction = dir; p.spread = spread
	p.initial_velocity_min = speed * 0.4; p.initial_velocity_max = speed; p.gravity = Vector3(0, -grav, 0)
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.3; p.particle_flag_align_y = true
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	var b := BoxMesh.new(); b.size = Vector3(size, size * 3.0, size * 0.4)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = color; b.material = m; p.mesh = b
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.emitting = true
	p.finished.connect(p.queue_free)

func dust(pos: Vector3, n := 6, s := 1.6) -> void:
	burst(pos + Vector3(0, 0.08, 0), Color("#a0926f"), n, s, 0.05, Vector3.UP, 85.0, 1.5, 0.4)

func splat(pos: Vector3, size := 0.8) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 26; var r := []
	for i in n: r.append(size * (randf_range(0.42, 0.55) if i % 3 else randf_range(0.55, 0.85)))
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n
		for v in [Vector3.ZERO, Vector3(cos(a) * r[i], 0, sin(a) * r[i]), Vector3(cos(b) * r[(i + 1) % n], 0, sin(b) * r[(i + 1) % n])]: st.add_vertex(v)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var mat := StandardMaterial3D.new(); mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color("#2a211d"); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m); m.global_position = Vector3(pos.x, 0.025, pos.z); m.scale = Vector3.ONE * 0.2
	var t := m.create_tween(); t.tween_property(m, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_interval(5.0); t.tween_property(m, "scale", Vector3(0.01, 1, 0.01), 1.2); t.tween_callback(m.queue_free)

## Gives one character its own flashable materials.
static func own_materials(root: Node, lift: float) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []; var map := {}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var s := m.mesh.surface_get_material(i)
			if s is ShaderMaterial and s.resource_name in ["toon", "glow"]:
				if not map.has(s.resource_name):
					map[s.resource_name] = s.duplicate(); map[s.resource_name].set_shader_parameter("lift", lift); out.append(map[s.resource_name])
				m.set_surface_override_material(i, map[s.resource_name])
	return out
