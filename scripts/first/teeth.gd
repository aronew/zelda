class_name Teeth extends Node3D
## Money here. They jump out of whatever had them and lie there, each for itself, so that you see what they are. Come near, and they come to you.
## Their size is the maker's: loved small, "too big" at twice that. What makes them easy to see is not size but white on black: a little light of their own, a spot of ink under each, a glint now and then, and time to look.
const MOST := 60                   # of each kind, lying about at once
const PULL := 3.6                  # from how near they come
const OWN := 0.22                  # how much light of their own they have
const LATE := 7.0                  # what you leave lying comes after you all the same
class One:
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var turn := Vector3.ZERO
	var spin := Vector3.ZERO
	var lies := 1.2                # how long before it can move
	var t := 0.0
	var worth := 1
	var kind := 0
	var to: Node3D                 # somebody else is meant: you are paying
	var down := false
	var home := false
	var big := 1.0
	var wink := 0.0                # when it glints
var all: Array[One] = []
var w: Lowlight
var mm: Array[MultiMesh] = []
var blot: MultiMesh
var glint: MultiMesh
var run := 0                       # how many came in one after the other: each sounds a little higher
var run_t := 0.0

func setup(w_: Lowlight) -> void:
	w = w_; for k in 3: var mesh := (w.things.get_node("Tooth%d" % k) as MeshInstance3D).mesh; whiten(mesh); mm.append(many(mesh, null))
	var flat_ := PlaneMesh.new(); flat_.size = Vector2(2, 2); var star := QuadMesh.new(); star.size = Vector2(2, 2); var ink := ShaderMaterial.new(); ink.shader = load("res://shaders/blot.gdshader"); var shine := ShaderMaterial.new(); shine.shader = load("res://shaders/glint.gdshader")
	blot = many(flat_, ink); glint = many(star, shine)
## The same bone as ever, only that no shade makes it brown or grey. It holds for all of them, in the bowl and where you fell too.
func whiten(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as ShaderMaterial; if not m or m.resource_name != "toon": continue
		m = m.duplicate(); m.set_shader_parameter("lift", 1.0); m.set_shader_parameter("own", OWN); mesh.surface_set_material(i, m)
func many(mesh: Mesh, mat: Material) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = mat != null; m.mesh = mesh; m.instance_count = MOST * (1 if not mat else 3); m.visible_instance_count = 0
	var i := MultiMeshInstance3D.new(); i.multimesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(320, 22, 170)); add_child(i); return m

## One tooth, flat, with its ink: for a tag, or a board. It is the same one that stands beside what you have.
static func flat(s: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var p := FirstHud.tooth(Vector2.ZERO, s * (1.32 if k == 0 else 0.94), 0.2); var i := Geometry2D.triangulate_polygon(p)
		for q in i: st.set_color(Color("#0d0b0a") if k == 0 else Color("#fff6df")); st.add_vertex(Vector3(p[q].x, -p[q].y, 0.004 * k))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var c := StandardMaterial3D.new(); c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; c.vertex_color_use_as_albedo = true; c.vertex_color_is_srgb = true; c.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = c; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m

## n of them out of p. Up to a dozen each is one tooth; many are paid in larger ones.
func burst(p: Vector3, n: int, dir := Vector3.ZERO, hard := 1.0) -> void:
	if n < 1: return
	var pieces := mini(n, 12 + n / 8); var rest := n
	for i in pieces:
		var o := One.new(); o.worth = rest / (pieces - i); rest -= o.worth; o.kind = 1 if o.worth > 1 else randi() % 3; o.big = 1.0 + 0.12 * minf(4.0, o.worth - 1); o.p = p + Vector3(randf_range(-0.15, 0.15), 0.1, randf_range(-0.15, 0.15)); o.wink = randf() * 3.0
		o.v = Vector3(randf_range(1.2, 3.1) * (1 if (i + n) % 2 == 0 else -1), randf_range(4.6, 6.6), randf_range(0.1, 2.9)) * hard + dir * randf_range(0.4, 1.6); o.spin = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)); o.turn = Vector3(randf(), randf(), randf()) * TAU; o.lies = randf_range(1.0, 1.35) + 0.05 * i; all.append(o)
	if n > 3: Sfx.play("teeth", -6, 0.06)
	else: Sfx.play("tooth%d" % randi_range(1, 3), -10, 0.1)
## A few of yours, over to whoever sells.
func pay(to: Node3D, n: int) -> void:
	for i in mini(14, n): var o := One.new(); o.worth = 0; o.kind = i % 3; o.p = w.me.global_position + Vector3(randf_range(-0.2, 0.2), 1.0, 0); o.v = Vector3(randf_range(-2, 2), randf_range(3, 6), randf_range(-1, 1)); o.to = to; o.home = true; o.t = -0.05 * i; all.append(o)
## What is still lying about, all at once: you are going away from here, one way or the other.
func gather() -> void:
	for o in all: if not o.to: w.earn(o.worth)
	all.clear()

func _process(dt: float) -> void:
	if not w or not w.me: return
	run_t -= dt; if run_t <= 0.0: run = 0
	var me := w.me.global_position; var i := 0; var n := [0, 0, 0]; var g := 0; var s := 0; var look := get_viewport().get_camera_3d().global_basis if get_viewport().get_camera_3d() else Basis()
	while i < all.size():
		var o := all[i]; o.t += dt; var aim: Vector3 = (o.to.global_position + Vector3(0, 0.1, 0)) if o.to else me + Vector3(0, 0.9, 0)
		if o.home:
			var v := aim - o.p; o.v = o.v.lerp(v.normalized() * (7.0 + 20.0 * clampf(o.t, 0.0, 0.9)), 1.0 - exp(-8.0 * dt)); o.p += o.v * dt; o.turn += o.spin * dt
			if v.length() < 0.55 + o.v.length() * dt: all[i] = all[-1]; all.pop_back(); got(o); continue
		elif not o.down:
			o.v.y -= 19.0 * dt; o.p += o.v * dt; o.turn += o.spin * dt; var floor_ := w.ground(o.p) > 0.0
			if floor_ and o.p.y < 0.09 and o.v.y < 0.0:
				o.p.y = 0.09; o.v = Vector3(o.v.x * 0.5, -o.v.y * 0.42, o.v.z * 0.5); o.spin *= 0.5; if o.v.y < 1.2: o.down = true; o.turn.x = PI * 0.5
			elif o.p.y < -1.8: o.lies = 0.0; o.down = true
		if not o.home and o.t > o.lies and w.me.hp > 0:
			var l := Vector2(o.p.x - me.x, o.p.z - me.z).length(); if l < PULL or o.p.y < -1.0 or o.t > LATE and l < 20.0 and not w.fighting: o.home = true; o.t = 0.0; o.v = Vector3(o.v.x, 3.0, o.v.z)
		if n[o.kind] < MOST: mm[o.kind].set_instance_transform(n[o.kind], Transform3D(Basis.from_euler(o.turn).scaled(Vector3.ONE * o.big), o.p)); n[o.kind] += 1
		if o.down and not o.home and o.p.y > 0.0 and g < MOST * 3: blot.set_instance_transform(g, Transform3D(Basis(Vector3.UP, o.turn.y).scaled(Vector3(0.30, 1.0, 0.30) * o.big), Vector3(o.p.x, 0.045, o.p.z))); blot.set_instance_color(g, Color(o.wink / 3.0, 0, 0, 0.80 * minf(1.0, o.t * 1.4))); g += 1
		var u := fmod(o.t * 0.62 + o.wink, 1.55)
		if u < 0.30 and not o.home and o.t > 0.25 and s < MOST * 3: var k := sin(u / 0.30 * PI); glint.set_instance_transform(s, Transform3D(look * Basis(Vector3.BACK, u * 2.0) * Basis.from_scale(Vector3.ONE * (0.08 + 0.26 * k)), o.p + look * Vector3(0.05, 0.07, 0.25))); glint.set_instance_color(s, Color(1.0, 0.98, 0.92, k)); s += 1
		i += 1
	for k in 3: mm[k].visible_instance_count = n[k]
	blot.visible_instance_count = g; glint.visible_instance_count = s
func got(o: One) -> void:
	if o.to: Sfx.play("tooth%d" % randi_range(1, 3), -14, 0.1); return
	w.earn(o.worth); run += 1; run_t = 0.7; Sfx.play("tooth%d" % (1 + run % 3), -8, 0.0); (Sfx.pool[(Sfx.next + Sfx.pool.size() - 1) % Sfx.pool.size()] as AudioStreamPlayer).pitch_scale = 0.94 + 0.022 * minf(run, 16)
	Fx.burst(w.me.global_position + Vector3.UP * 0.9, Color("#fff0c8"), 3, 2.0, 0.03, Vector3.UP, 80.0, 2.0, 0.35)
