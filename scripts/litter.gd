class_name Litter extends MultiMeshInstance3D
## Fallen leaves that lie still until something rushes past.
var pos: PackedVector3Array; var vel: PackedVector3Array; var rot: PackedVector3Array; var spin: PackedVector3Array; var size: PackedFloat32Array
var awake := {}

func setup(points: Array, leaf: Mesh, mat: Material) -> void:
	add_to_group("litter"); multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.mesh = leaf; multimesh.instance_count = points.size(); material_override = mat
	for i in points.size():
		var p: Vector3 = points[i]; p.y = 0.045; pos.append(p); vel.append(Vector3.ZERO); rot.append(Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))); spin.append(Vector3.ZERO); size.append(randf_range(0.14, 0.23))
		multimesh.set_instance_color(i, Fx.world.leafage[3].lerp(Fx.world.leafage[4], randf())); put(i)

func put(i: int) -> void: multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(rot[i]).scaled(Vector3.ONE * size[i]), pos[i]))

func gust(at: Vector3, radius: float, force: float) -> void:
	for i in pos.size():
		var v := pos[i] - at; v.y = 0; var l := v.length()
		if l < radius: var k := 1.0 - l / radius; vel[i] += (v.normalized() * force * randf_range(0.5, 1.0) + Vector3.UP * randf_range(1.0, 2.2)) * (0.35 + k); spin[i] = Vector3(randf_range(-9, 9), randf_range(-7, 7), randf_range(-9, 9)); awake[i] = true

func _process(d: float) -> void:
	for i in pos.size():
		var g := Air.at(pos[i])
		if g > 0.35 and not awake.has(i) and randf() < d * 1.5: vel[i] = Air.DIR * randf_range(1.0, 2.6) * g + Vector3.UP * randf_range(0.7, 1.9); spin[i] = Vector3(randf_range(-9, 9), randf_range(-7, 7), randf_range(-9, 9)); awake[i] = true
		if not awake.has(i): continue
		vel[i] = vel[i] * exp(-2.0 * d) + (Air.DIR * g * 9.0 + Vector3(sin(pos[i].y * 9.0 + i) * 1.4, -3.4 + g * 1.6, 0)) * d; pos[i] += vel[i] * d; rot[i] += spin[i] * d
		var g_: float = Fx.world.ground(pos[i]) if pos[i].y < 0.05 else 1.0
		if g_ < 0.0 or pos[i].y < -0.1:             # over the drop: sail on down into the mist
			if pos[i].y < -5.0: var m := Air.middle; pos[i] = m + Vector3(randf_range(-13, -3), randf_range(3.0, 5.0), randf_range(-7, 5)); vel[i] = Air.DIR
			put(i); continue
		if pos[i].x > 9.5 and Fx.world is not Area: pos[i] = Vector3(randf_range(-6.5, -4.0), randf_range(2.5, 4.0), randf_range(-5.0, 3.0)); vel[i] = Air.DIR      # blown out on the right, shaken from the tree on the left
		if pos[i].y < 0.045: pos[i].y = 0.045; vel[i] = Vector3.ZERO; rot[i].x = randf_range(-0.2, 0.2); rot[i].z = randf_range(-0.2, 0.2); awake.erase(i)
		put(i)
