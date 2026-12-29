class_name Cape extends MeshInstance3D
## Verlet cloth cape, redrawn every frame with its own ink outline.
const C := 6
const R := 8
const LEN := 0.092
var anchor: Node3D
var pts: PackedVector3Array
var old: PackedVector3Array
var im := ImmediateMesh.new()
var toon: Material
var ink: Material
var acc := 0.0

func setup(a: Node3D, toon_mat: Material) -> void:
	anchor = a; top_level = true; mesh = im; global_transform = Transform3D.IDENTITY
	toon = toon_mat.duplicate(); toon.shader = preload("res://shaders/toon_twosided.gdshader"); ink = preload("res://shaders/hull_twosided.tres")
	for r in R: for c in C: pts.append(pin(c) + anchor.global_basis.z * -0.05 * r + Vector3.DOWN * LEN * r)
	old = pts.duplicate(); custom_aabb = AABB(Vector3(-20, -12, -20), Vector3(140, 20, 120))

func pin(c: int) -> Vector3:
	var u := float(c) / (C - 1) * 2.0 - 1.0
	return anchor.global_transform * Vector3(u * 0.215, 0.43 - absf(u) * 0.03, -0.135 - (1.0 - u * u) * 0.065)

func _process(d: float) -> void:
	if not anchor: return
	acc = minf(acc + d, 0.05)
	while acc >= 1.0 / 90.0: acc -= 1.0 / 90.0; step(1.0 / 90.0)
	draw()

func step(h: float) -> void:
	var t := Air.t; var org := anchor.global_position; var gale := Air.at(org); var back := -anchor.global_basis.z; back.y = 0; back = back.normalized()
	for i in range(C, pts.size()):
		var r := i / C; var p := pts[i]; var v := (p - old[i]) * 0.965; old[i] = p
		var wind := Vector3(sin(t * 1.7 + r * 0.7 + i) * 1.1, 0, 0.3 * sin(t * 2.3 + i)) + back * 4.2 + Air.DIR * gale * (13.0 + 5.0 * sin(t * 11.0 + r * 1.1))
		pts[i] = p + v.limit_length(0.12) + (Vector3(0, -7.5, 0) + wind) * h * h
	for k in 5:
		for c in C: pts[c] = pin(c)
		for r in range(1, R):
			for c in C:
				var i := r * C + c; link(i - C, i, LEN, r == 1)
				if c: link(i - 1, i, 0.070 + 0.020 * r, false)
		for i in range(C, pts.size()):
			var p := pts[i]; var q := Vector3(p.x - org.x, 0, p.z - org.z); var l := q.length()
			if l < 0.18: q = (q / l if l > 0.01 else back) * 0.18; p.x = org.x + q.x; p.z = org.z + q.z
			p.y = maxf(p.y, 0.04) if org.y > 0.3 else p.y; pts[i] = p

func settle() -> void:            # after the wearer is moved in one step
	for r in R: for c in C: pts[r * C + c] = pin(c) + anchor.global_basis.z * -0.05 * r + Vector3.DOWN * LEN * r
	old = pts.duplicate()

func link(a: int, b: int, rest: float, fixed: bool) -> void:
	var d := pts[b] - pts[a]; var l := maxf(d.length(), 0.0001); var e := d * (l - rest) / l
	if fixed: pts[b] -= e
	else: pts[a] += e * 0.5; pts[b] -= e * 0.5

func edge(r: int, c: int) -> Vector3:      # torn hem
	var p := pts[r * C + c]
	return p if r < R - 1 else p + Vector3.DOWN * (0.05 if c % 2 else -0.03)

func draw() -> void:
	im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, toon)
	for r in R - 1:
		for c in C - 1:
			var q := [edge(r, c), edge(r, c + 1), edge(r + 1, c + 1), edge(r + 1, c)]
			var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[3]).normalized()
			if n.y < 0: n = -n
			im.surface_set_color(Color("#7c3238") if c % 2 == 0 else Color("#64292f"))
			for k in [0, 1, 2, 0, 2, 3]: im.surface_set_normal(n); im.surface_add_vertex(q[k])
	im.surface_end()
	var loop: Array[Vector3] = []
	for c in C: loop.append(edge(0, c))
	for r in range(1, R): loop.append(edge(r, C - 1))
	for c in range(C - 2, -1, -1): loop.append(edge(R - 1, c))
	for r in range(R - 2, 0, -1): loop.append(edge(r, 0))
	var cam := get_viewport().get_camera_3d(); if not cam: return
	var view := cam.global_basis.z; im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, ink); var m := loop.size()
	for i in m: ribbon(loop[i], loop[(i + 1) % m], loop[(i - 1 + m) % m], loop[(i + 2) % m], 0.014, view)
	for c in [2, 4]:
		for r in range(2, R - 1): ribbon(edge(r, c), edge(r + 1, c), edge(r - 1, c), edge(r + 1, c), 0.006 * (r - 1) * 0.5, view)
	im.surface_end()

func ribbon(a: Vector3, b: Vector3, pa: Vector3, nb: Vector3, w: float, view: Vector3) -> void:
	var s1 := (b - pa).cross(view).normalized() * w; var s2 := (nb - a).cross(view).normalized() * w; var o := view * 0.012
	for v in [a - s1, a + s1, b + s2, a - s1, b + s2, b - s2]: im.surface_add_vertex(v + o)
