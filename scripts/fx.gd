extends Node
## Impact language: hit-stop, camera trauma, slashes, sparks, ink splats.
var trauma := 0.0
var stop := 0.0                # seconds of standing still that are left, counted in frames so that tests see what players see
var slow_left := 0.0; var slow_to := 1.0
var kicked := Vector3.ZERO    # the camera flinches along with a blow
var jolt_way := Vector2.RIGHT  # and shakes: along the blow, to and fro, dying away
var jolt_far := 0.0
var jolt_swings := 4.0
var jolt_time := 0.2
var jolt_t := 9.0
var world: Node3D
var blood: Blood
var _slash := preload("res://shaders/slash.gdshader")

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS

func _process(d: float) -> void:
	var real := d / maxf(Engine.time_scale, 0.001)
	trauma = maxf(0.0, trauma - real * 1.9)
	jolt_t += real; stop -= real; slow_left -= real; kicked = kicked.lerp(Vector3.ZERO, 1.0 - exp(-13.0 * real))
	if stop > 0.0: Engine.time_scale = 0.04
	elif slow_left > 0.0: Engine.time_scale = slow_to
	else: Engine.time_scale = 1.0 if slow_to >= 1.0 else minf(1.0, maxf(Engine.time_scale, slow_to) + real * 5.0)
	if Engine.time_scale >= 1.0: slow_to = 1.0

func hitstop(ms: int) -> void: stop = maxf(stop, ms * 0.001)
func shake(a: float) -> void: trauma = minf(1.0, trauma + a)
## The world holds its breath. Kept for the few moments that earn it: a blow slipped, caught or broken.
func slow(to: float, time: float) -> void: slow_to = to; slow_left = maxf(slow_left, time)
func kick(way: Vector3, far: float) -> void: kicked = (kicked + way * far).limit_length(0.5)
## A blow that lands shakes the picture. It jumps the way the blow went and swings back, so many times in so many seconds. far is in units, as wide as the whole picture sees it: 0.17 is a hundredth of its height.
## The strongest one counts, they never add up. It goes on while the world stands still: that is why a stop feels hard and not broken.
func jolt(way: Vector3, far: float, swings := 4.0, time := 0.20) -> void:
	if far < jolt_far * left_of_it(): return
	var v := Vector2(way.x, -way.z * 0.73); jolt_way = v.normalized().rotated(randf_range(-0.4, 0.4)) if v.length() > 0.01 else Vector2.UP; jolt_far = far; jolt_swings = swings; jolt_time = time; jolt_t = 0.0
func left_of_it() -> float: return pow(clampf(1.0 - jolt_t / jolt_time, 0.0, 1.0), 1.4)
## Right and up on the screen.
func jolted() -> Vector3: var v := jolt_way * jolt_far * left_of_it() * cos(PI * jolt_swings * maxf(0.0, jolt_t - 0.016) / jolt_time); return Vector3(v.x, v.y, 0.0)

## A blow that landed, drawn as a star at the place it hit. Red ones are warnings: whoever wears one is about to strike.
func strike(p: Vector3, way: Vector3, size := 1.0, tint := Color("#ffe2ad"), time := 0.17) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * size * 2.0; m.mesh = q; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/strike.gdshader"); s.set_shader_parameter("seed", randf() * 60.0); s.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b)); s.render_priority = 20; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m); m.global_transform = Transform3D(Basis(Vector3.RIGHT, -Stage.CAM_PITCH) * Basis(Vector3.BACK, atan2(-way.z * 0.73, way.x) + randf_range(-0.25, 0.25)), p); var t := m.create_tween(); t.tween_method(func(v: float): s.set_shader_parameter("life", v), 0.0, 1.0, time); t.tween_callback(m.queue_free)
func warn(p: Vector3) -> void: strike(p, Vector3.RIGHT, 0.62, Color(1.25, 0.24, 0.16), 0.26)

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

## Turns one flat direction towards another by share k, always the short way.
static func turn(a: Vector3, b: Vector3, k: float) -> Vector3:
	if absf(b.x) + absf(b.z) < 0.001: return a
	var r := lerp_angle(atan2(a.x, a.z), atan2(b.x, b.z), clampf(k, 0.0, 1.0)); return Vector3(sin(r), 0, cos(r))

## Three ribbons of wind along a leap.
func trail(a: Vector3, b: Vector3, i: int) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var z := world.get_viewport().get_camera_3d().global_basis.z; var side := (b - a).cross(Vector3.UP).normalized() * (i - 1) * 0.42; var h := 0.55 + 0.16 * a.distance_to(b); var pts: Array[Vector3] = []
	for k in 25: var u := k / 24.0; pts.append(a.lerp(b, u) + side * (1.0 - 0.5 * u) + Vector3.UP * (sin(PI * u) * h + 0.45 + 0.12 * sin(u * 9.0 + i * 2.0)))
	for k in 25:
		var s := (pts[mini(k + 1, 24)] - pts[maxi(k - 1, 0)]).cross(z).normalized() * (0.05 if i == 1 else 0.03)
		for q in 2: st.set_uv(Vector2(k / 24.0, q)); st.add_vertex(pts[k] + s * (q * 2 - 1))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/streak.gdshader"); mat.set_shader_parameter("life", 0.0); m.material_override = mat; world.add_child(m)
	var w := m.create_tween(); w.tween_method(func(v): mat.set_shader_parameter("life", v), 0.0, 1.0, 0.55 + 0.08 * i); w.tween_callback(m.queue_free)

## A drawn warning on the floor that fills until the blow lands.
func mark(p: Vector3, radius: float, time: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * radius * 2.0; m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/mark.gdshader"); mat.set_shader_parameter("life", 0.0); m.material_override = mat; world.add_child(m); m.global_position = Vector3(p.x, 0.035, p.z)
	var w := m.create_tween(); w.tween_method(func(v): mat.set_shader_parameter("life", v), 0.0, 1.0, time); w.tween_callback(m.queue_free); return m

## A drawn explosion and what it leaves on the ground.
func blast(p: Vector3, r: float) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * r * 2.35; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/blast.gdshader"); s.set_shader_parameter("seed", randf() * 40.0); s.render_priority = 12; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m); m.global_transform = Transform3D(Basis(Vector3.RIGHT, -Stage.CAM_PITCH), Vector3(p.x, 0.75, p.z)); var t := m.create_tween(); t.tween_method(func(a: float): s.set_shader_parameter("age", a), 0.0, 1.0, 0.52); t.parallel().tween_property(m, "position:y", 1.25, 0.52); t.tween_callback(m.queue_free)
	if world.ground(p) < 0.4: return
	var o := MeshInstance3D.new(); var f := PlaneMesh.new(); f.size = Vector2.ONE * r * 1.9; o.mesh = f; var c := ShaderMaterial.new(); c.shader = load("res://shaders/scorch.gdshader"); c.set_shader_parameter("seed", randf() * 40.0); c.render_priority = -1; o.material_override = c; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(o); o.global_position = Vector3(p.x, 0.018, p.z)
	var u := o.create_tween(); u.tween_interval(24.0); u.tween_method(func(a: float): c.set_shader_parameter("left", a), 1.0, 0.0, 6.0); u.tween_callback(o.queue_free)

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
