class_name Litter extends MultiMeshInstance3D
## Fallen leaves that lie still until something rushes past.
var pos: PackedVector3Array; var vel: PackedVector3Array; var rot: PackedVector3Array; var spin: PackedVector3Array; var size: PackedFloat32Array
var awake := {}

func setup(points: Array, leaf: Mesh, mat: Material) -> void:
	add_to_group("litter"); multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.mesh = leaf; multimesh.instance_count = points.size(); material_override = mat
	for i in points.size():
		var p: Vector3 = points[i]; p.y = 0.045; pos.append(p); vel.append(Vector3.ZERO); rot.append(Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))); spin.append(Vector3.ZERO); size.append(randf_range(0.14, 0.23))
		multimesh.set_instance_color(i, Color("#652d30").lerp(Color("#7d3b3a"), randf())); put(i)

func put(i: int) -> void: multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(rot[i]).scaled(Vector3.ONE * size[i]), pos[i]))

func gust(at: Vector3, radius: float, force: float) -> void:
	for i in pos.size():
		var v := pos[i] - at; v.y = 0; var l := v.length()
		if l < radius: var k := 1.0 - l / radius; vel[i] += (v.normalized() * force * randf_range(0.5, 1.0) + Vector3.UP * randf_range(1.0, 2.2)) * (0.35 + k); spin[i] = Vector3(randf_range(-9, 9), randf_range(-7, 7), randf_range(-9, 9)); awake[i] = true

func _process(d: float) -> void:
	for i in awake.keys():
		vel[i] = vel[i] * exp(-2.4 * d) + Vector3(sin(pos[i].y * 9.0 + i) * 1.4, -3.4, 0) * d; pos[i] += vel[i] * d; rot[i] += spin[i] * d
		if pos[i].y < 0.045: pos[i].y = 0.045; vel[i] = Vector3.ZERO; rot[i].x = randf_range(-0.2, 0.2); rot[i].z = randf_range(-0.2, 0.2); awake.erase(i)
		put(i)
