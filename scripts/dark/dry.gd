class_name Dry extends Node3D
## Dry leaves. They hide you, they block you, and they carry fire. Fire runs with the wind, slower across it, and never against it.
signal spent(group: String)
enum { FRESH, BURNING, BURNT }
const LAST := {"trail": 1.5, "cover": 3.0, "wall": 2.3}; const MANY := {"trail": 14, "cover": 34, "wall": 48}
var cells: Array[Dictionary] = []; var groups := {}; var burning: Array[int] = []; var sheets := {}      # group -> MultiMesh
var pool: Array[MeshInstance3D] = []; var fires: Array[OmniLight3D] = []; var flame_mesh := QuadMesh.new(); var flame_mat := ShaderMaterial.new(); var count := 0

func setup(list: Array, leaf: Mesh, mat: Material) -> void:
	flame_mesh.size = Vector2(0.74, 1.0); flame_mesh.center_offset = Vector3(0, 0.43, 0); flame_mat.shader = load("res://shaders/wildfire.gdshader")
	for i in list.size(): var c: Array = list[i]; cells.append({"p": Vector3(c[0], 0, c[1]), "r": float(c[2]), "kind": c[3], "group": c[4], "s": FRESH, "t": 0.0, "next": [], "flames": [], "shown": 0}); groups.get_or_add(c[4], []).append(i)
	for i in cells.size():
		for j in cells.size():
			var a := cells[i]; var b := cells[j]; var v: Vector3 = b.p - a.p; var l := v.length(); if i == j or l > 1.24: continue
			var w := v.normalized().dot(Air.DIR); var thick: bool = a.group == b.group and a.kind != "trail"
			if thick: a.next.append([j, l / 1.7])
			elif w > -0.55: a.next.append([j, l / (3.0 if w > 0.3 else 1.8)])
	for g in groups: grow(g, leaf, mat)
	for i in 4: var o := OmniLight3D.new(); o.light_color = Color("#ff8f35"); o.omni_range = 7.5; o.light_energy = 0.0; o.omni_attenuation = 1.1; o.light_specular = 0; add_child(o); fires.append(o)

func grow(g: String, leaf: Mesh, mat: Material) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = leaf; var n := 0
	for i in groups[g]: n += MANY[cells[i].kind]
	mm.instance_count = n; n = 0
	for i in groups[g]:
		var c := cells[i]; var m: int = MANY[c.kind]; c.from = n; c.many = m; c.leaves = []; c.tints = []
		for k in m:
			var a := randf() * TAU; var q := sqrt(randf()) * float(c.r); var o := Vector3(cos(a) * q, 0, sin(a) * q); var up := Vector3(cos(a) * 0.35, 1, sin(a) * 0.35 + 0.35); var size := randf_range(0.20, 0.33)
			match c.kind:
				"trail": o.y = randf_range(0.03, 0.17) * (1.2 - q / c.r)
				"cover": o.y = randf_range(0.25, 1.12) * (1.0 - 0.25 * q / c.r); up.y = 0.8; size = randf_range(0.24, 0.40)
				"wall": o.y = randf_range(0.05, 2.0); up = Vector3(cos(a), 0.6, sin(a) + 0.5); size = randf_range(0.25, 0.40)
			up = (up + Vector3(randf() - 0.5, 0, randf() - 0.5) * 0.7).normalized(); var tip := Vector3(sin(a), -0.55, cos(a)); tip = (tip - up * tip.dot(up)).normalized()
			c.leaves.append(Transform3D(Basis(up.cross(-tip).normalized(), up, -tip).scaled(Vector3.ONE * size), c.p + o)); c.tints.append(Color("#8a4a26").lerp(Color("#d39444"), randf()) if randf() > 0.22 else Color("#5e2f1f"))
		n += m
		if c.kind == "wall":
			var b := StaticBody3D.new(); var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.85, 3, 0.85); s.shape = bx; b.add_child(s); b.position = c.p + Vector3.UP; add_child(b); c.body = b
			var core := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.62, 1.7, 0.62); core.mesh = bm; var dark := StandardMaterial3D.new(); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dark.albedo_color = Color(0.085, 0.065, 0.06); core.material_override = dark; core.position = c.p + Vector3.UP * 0.85; core.rotation.y = randf(); add_child(core); c.core = core
	sheets[g] = mm; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cells[groups[g][0]].kind != "trail" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	for i in groups[g]: whole(cells[i])

func whole(c: Dictionary) -> void:
	c.s = FRESH; c.t = 0.0; c.shown = c.many; var mm: MultiMesh = sheets[c.group]
	for k in c.many: mm.set_instance_transform(c.from + k, c.leaves[k]); mm.set_instance_color(c.from + k, c.tints[k])
	if c.has("body"): c.body.process_mode = Node.PROCESS_MODE_INHERIT; c.body.get_child(0).disabled = false; c.core.visible = true
## Leaves vanish one by one; a few stay behind as black flakes.
func thin(c: Dictionary, left: int) -> void:
	var mm: MultiMesh = sheets[c.group]
	for k in range(left, c.shown):
		var x: Transform3D = c.leaves[k]
		if k % 5 == 0: x.origin.y = randf_range(0.015, 0.04); x.basis = Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * 0.17); mm.set_instance_color(c.from + k, Color(0.075, 0.066, 0.062)); mm.set_instance_transform(c.from + k, x)
		else: mm.set_instance_transform(c.from + k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), x.origin))
	c.shown = mini(c.shown, left)
	if left == 0 and c.has("body"): c.body.get_child(0).set_deferred("disabled", true); c.core.visible = false

func flame(p: Vector3, size: float) -> MeshInstance3D:
	var f: MeshInstance3D = pool.pop_back() if pool else null
	if not f: f = MeshInstance3D.new(); f.mesh = flame_mesh; f.material_override = flame_mat; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)
	f.visible = true; f.position = p; f.scale = Vector3.ONE * 0.01; f.set_meta("size", size); return f
func catch_fire(i: int) -> void:
	var c := cells[i]; if c.s != FRESH: return
	c.s = BURNING; c.t = 0.0; burning.append(i); count += 1; var o := func(r: float) -> Vector3: return c.p + Vector3(randf_range(-r, r), 0.0, randf_range(-r, r) + 0.15)
	match c.kind:
		"trail": c.flames = [flame(o.call(0.12), randf_range(0.75, 1.05))]
		"cover": c.flames = [flame(o.call(0.2) + Vector3.UP * 0.25, randf_range(1.2, 1.8))]
		"wall": c.flames = [flame(o.call(0.2), randf_range(1.5, 1.9)), flame(o.call(0.25) + Vector3.UP * 0.9, randf_range(1.3, 1.8))]
	if count % 3 == 0: Fx.burst(c.p + Vector3.UP * 0.4, Color("#ff9a45"), 5, 2.6, 0.035, Vector3.UP + Air.DIR, 45.0, -2.0, 1.0)
	if count % 5 == 1: Sfx.play("burn", -9 if c.kind == "trail" else -4, 0.15)
## Hold a flame to them at p.
func light(p: Vector3, r: float) -> void:
	for i in cells.size(): if cells[i].s == FRESH and p.distance_to(cells[i].p) < r + float(cells[i].r) * 0.5: catch_fire(i)

func _process(d: float) -> void:
	for i: int in burning.duplicate():
		var c := cells[i]; c.t += d; var last: float = LAST[c.kind]; var u: float = c.t / last; thin(c, maxi(0, int(c.many * (1.0 - u))))
		for n in c.next: if c.t >= n[1] and cells[n[0]].s == FRESH: catch_fire(n[0])
		for f: MeshInstance3D in c.flames: f.scale = Vector3.ONE * float(f.get_meta("size")) * clampf(c.t / 0.18, 0.05, 1.0) * clampf((last - c.t) / 0.5, 0.05, 1.0)
		if c.t >= last:
			out(i)
			if gone(c.group): spent.emit(c.group)
	# four lights follow the fire, however long it is
	var by := burning.duplicate(); by.sort_custom(func(a, b): return cells[a].p.x + cells[a].p.z * 0.3 < cells[b].p.x + cells[b].p.z * 0.3)
	for k in 4:
		var o := fires[k]; var a := by.size() * k / 4; var b := by.size() * (k + 1) / 4
		if b <= a: o.light_energy = maxf(0.0, o.light_energy - d * 4.0); continue
		var m := Vector3.ZERO
		for q in range(a, b): m += cells[by[q]].p
		m = m / (b - a) + Vector3(0, 1.1, 0.4); if o.light_energy < 0.05: o.position = m
		o.position = o.position.lerp(m, 1.0 - exp(-7.0 * d)); o.light_energy = lerpf(o.light_energy, minf(1.5, 0.62 + 0.16 * (b - a)) * (1.0 + 0.08 * sin(Air.t * 23.0 + k * 2.0)), 1.0 - exp(-8.0 * d))
func out(i: int) -> void:
	var c := cells[i]; c.s = BURNT; burning.erase(i)
	for f: MeshInstance3D in c.flames: f.visible = false; pool.append(f)
	c.flames = []

## How far the nearest flame is.
func near(p: Vector3) -> float:
	var l := 99.0
	for i in burning: l = minf(l, p.distance_to(cells[i].p))
	return l
func nearest(p: Vector3) -> Vector3:
	var l := 99.0; var q := p
	for i in burning: if p.distance_to(cells[i].p) < l: l = p.distance_to(cells[i].p); q = cells[i].p
	return q
## Are there leaves over your head here? Only while they have not caught.
func covers(p: Vector3) -> bool:
	for c in cells: if c.kind == "cover" and c.s == FRESH and Vector2(p.x - c.p.x, p.z - c.p.z).length() < 0.52: return true
	return false
func gone(g: String) -> bool: return groups[g].all(func(i): return cells[i].s == BURNT)

## What a fire will have eaten once it is done, so that nothing half burnt is ever kept.
func save() -> Array:
	var s := cells.map(func(c): return c.s); var todo: Array = burning.duplicate()
	while todo:
		var i: int = todo.pop_back(); s[i] = BURNT
		for n in cells[i].next: if s[n[0]] == FRESH: s[n[0]] = BURNT; todo.append(n[0])
	return s
func restore(s: Array) -> void:
	for i in burning.duplicate(): out(i)
	for i in cells.size():
		if s[i] == FRESH: whole(cells[i])
		else: cells[i].shown = cells[i].many; thin(cells[i], 0); cells[i].s = BURNT
