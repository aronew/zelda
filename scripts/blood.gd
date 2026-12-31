class_name Blood extends Node3D
## Blood as ink: a splash along the blade, drops that fly, and stains where they land.
const DROPS := 160
const STAINS := 110
var amount := 1.0                 # 0 turns it off
var drops: Array = []             # [pos, vel, width, colour, stains?]
var next := 0
var made := 0
var flying: MultiMesh
var floor_: MultiMesh
var _splash := preload("res://shaders/blood_splash.gdshader")

func _ready() -> void:
	var bead := SurfaceTool.new(); bead.begin(Mesh.PRIMITIVE_TRIANGLES)       # a teardrop, tail behind, with its ink edge
	for fill in 2:
		var g := 0.0 if fill else 0.42; var ring: Array[Vector3] = []
		for i in 12: var a := TAU * i / 12.0; var x := cos(a); ring.append(Vector3(x * (0.5 if x > 0 else 1.5), sin(a) * 0.5 * (1.0 if x > 0 else 1.0 + x * 0.75), 0.03 * fill) + Vector3(x, sin(a), 0) * g * 0.5)
		for i in 12:
			for v in [Vector3(0, 0, 0.03 * fill), ring[i], ring[(i + 1) % 12]]: bead.set_uv2(Vector2(fill, 0)); bead.set_color(Color.WHITE); bead.add_vertex(v)
	flying = _many(bead.commit(), DROPS, "res://shaders/ink_bit.gdshader"); flying.visible_instance_count = 0
	var q := PlaneMesh.new(); q.size = Vector2(2, 2); floor_ = _many(q, STAINS, "res://shaders/blood_stain.gdshader")
	for i in STAINS: floor_.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -5, 0))); floor_.set_instance_custom_data(i, Color(0, -99, 0.1, 0))

func _many(m: Mesh, n: int, shader: String) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = n
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; var mat := ShaderMaterial.new(); mat.shader = load(shader); i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-30, -8, -30), Vector3(280, 22, 180)); add_child(i); return mm

func hit(p: Vector3, dir: Vector3, power: float) -> void:
	if amount <= 0.0: return
	var side := dir.rotated(Vector3.UP, randf_range(-0.35, 0.35)); splash(p, side + Vector3.UP * 0.25, 1.15 + 0.75 * power)
	if power > 0.6: splash(p, side.rotated(Vector3.UP, 0.8) + Vector3.UP * 0.6, 1.2)
	throw(p, dir, roundi(9 + 15 * power), 5.0 + 3.0 * power)
	stain(p + dir * randf_range(0.35, 0.6), 0.34 + 0.30 * power, dir)

func splash(p: Vector3, along: Vector3, size: float) -> void:
	var cam := get_viewport().get_camera_3d(); var z := cam.global_basis.z; var x := along - z * along.dot(z)
	if x.length() < 0.05: return
	x = x.normalized(); var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.center_offset = Vector3(0.5, 0, 0); m.mesh = q
	var mat := ShaderMaterial.new(); mat.shader = _splash; mat.set_shader_parameter("seed", randf()); mat.set_shader_parameter("life", 0.1); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); m.global_transform = Transform3D(Basis(x * size, z.cross(x) * size, z), p + z * 0.5)
	var t := m.create_tween(); t.tween_method(func(v): mat.set_shader_parameter("life", v), 0.22, 1.0, 0.36); t.tween_callback(m.queue_free)

func throw(p: Vector3, dir: Vector3, n: int, speed: float) -> void:
	for i in roundi(n * amount):
		if drops.size() >= DROPS: return
		var v := dir.rotated(Vector3.UP, randfn(0.0, 0.42)) * randf_range(0.25, 1.1) * speed + Vector3.UP * randf_range(1.2, 4.6)
		drops.append([p, v, randf_range(0.035, 0.095), [Color("#99211f"), Color("#7a181b"), Color("#c23a30")][randi() % 3], randf() < 0.42])

func stain(p: Vector3, size: float, dir := Vector3.ZERO) -> void:
	if amount <= 0.0 or Fx.world.ground(p) < size * 0.45: return      # nothing to land on
	next = (next + 1) % STAINS; made += 1; var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1, size))
	if dir.length() > 0.1: b = Basis(Vector3.UP, -atan2(dir.z, dir.x)) * Basis().scaled(Vector3(size * 1.45, 1, size * 0.85))
	floor_.set_instance_transform(next, Transform3D(b, Vector3(p.x, 0.022 + 0.0002 * next, p.z))); floor_.set_instance_custom_data(next, Color(randf(), Air.t, randf_range(16, 24), size))

func _process(d: float) -> void:
	var z := get_viewport().get_camera_3d().global_basis.z; var i := 0
	while i < drops.size():
		var b: Array = drops[i]; b[1] += (Vector3.DOWN * 15.0 + Air.DIR * Air.at(b[0]) * 4.0) * d; b[0] += b[1] * d
		if b[0].y < 0.03 and (b[0].y > -0.3 and Fx.world.ground(b[0]) > 0.0 or b[0].y < -4.0):
			if b[4] and b[0].y > -1.0: stain(b[0], b[2] * randf_range(1.8, 3.6), Vector3(b[1].x, 0, b[1].z) * 0.3)
			drops.remove_at(i); continue
		var x: Vector3 = b[1] - z * b[1].dot(z); var l := x.length(); x = x / l if l > 0.01 else Vector3.RIGHT; var w: float = b[2]
		flying.set_instance_transform(i, Transform3D(Basis(x * w * (1.0 + minf(l * 0.13, 1.3)), z.cross(x) * w, z), b[0])); flying.set_instance_color(i, b[3]); i += 1
	flying.visible_instance_count = drops.size()
