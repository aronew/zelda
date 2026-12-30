class_name Pumpkins extends Node3D
## The crop on the beds. Solid until something hits it.
var list := []; static var smashed := 0
func setup(rows: Array, props: Node3D) -> void:
	add_to_group("cuttable"); var kinds := [[], [], []]
	for a in rows: kinds[int(a[3])].append(a)
	for k in 3:
		if kinds[k].is_empty(): continue
		var src: MeshInstance3D = props.get_node("Pump%d/PumpMesh%d" % [k, k]); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = src.mesh; mm.instance_count = kinds[k].size()
		for i in kinds[k].size():
			var a: Array = kinds[k][i]; var p := Vector3(a[0], -0.03, a[1]); mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(randf_range(-0.12, 0.12), a[4], randf_range(-0.12, 0.12))).scaled(Vector3.ONE * float(a[2])), p))
			var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = a[2] * 0.85; s.height = 1.6; c.shape = s; b.add_child(c); b.position = p + Vector3.UP * 0.8; add_child(b); list.append([Vector3(a[0], 0, a[1]), float(a[2]), mm, i, b, k])
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; add_child(m)

func cut(at: Vector3, dir: Vector3, r: float, all_round: bool) -> void:
	for x in list.duplicate():
		var v: Vector3 = x[0] - at; v.y = 0
		if v.length() - x[1] * 0.8 > r * 0.92 or not (all_round or dir.dot(v.normalized()) > 0.1): continue
		list.erase(x); smashed += 1; x[2].set_instance_transform(x[3], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -20, 0))); x[4].queue_free(); var c: Color = [Color("#b0602a"), Color("#a9822f"), Color("#9b8f74")][x[5]]; var way := (v.normalized() + Vector3.UP * 0.8).normalized()
		Sfx.play("smash", -5, 0.16); Fx.shake(0.16); Fx.hitstop(28); Fx.burst(x[0] + Vector3.UP * 0.3, c, 16, 6.5, 0.085, way, 60.0, 13.0, 0.7); Fx.burst(x[0] + Vector3.UP * 0.3, c.darkened(0.45), 10, 5.0, 0.07, way, 75.0, 13.0, 0.6); Fx.burst(x[0] + Vector3.UP * 0.35, Color("#e2cf9a"), 7, 5.0, 0.022, way, 70.0, 12.0, 0.7); get_tree().call_group("litter", "gust", x[0], 1.6, 3.0)
		if randf() < 0.14 and Fx.world.has_method("bounty"): Fx.world.bounty(x[0])
