class_name Thicket extends Node3D
## Black branches that come up out of the stone and shut a way, or close a ring. When they have gone down again nothing shows where they were.
const DEEP := -2.75
var spots: Array = []            # [where, turned how, how large, which of the four, how late, how tall]
var meshes: Array[MultiMesh] = []
var body := StaticBody3D.new()
var up := 0.0                    # 0 down in the stone, 1 standing
var to := 0.0
var time := 0.6

func setup(list: Array, things: Node3D) -> void:
	spots = list; body.collision_layer = 0; body.collision_mask = 0; add_child(body)
	for k in 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = (things.get_node("Branch%d" % k) as MeshInstance3D).mesh; mm.instance_count = spots.filter(func(s: Array) -> bool: return s[3] == k).size(); meshes.append(mm)
		var i := MultiMeshInstance3D.new(); i.multimesh = mm; add_child(i)
	for s in spots:
		var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.12, 2.6, 0.55); c.shape = b; body.add_child(c); c.transform = Transform3D(Basis(Vector3.UP, s[1]), Vector3(s[0].x, 1.3, s[0].z))
	pose()
func stand(yes: bool, seconds: float) -> void:
	to = 1.0 if yes else 0.0; time = maxf(seconds, 0.001); body.collision_layer = 1 if yes else 0
	if seconds <= 0.0: up = to; pose()
func _process(d: float) -> void:
	if up == to: return
	up = move_toward(up, to, d / time); pose()
func pose() -> void:
	var n := [0, 0, 0, 0]; visible = up > 0.0
	for s in spots:
		var k := clampf(up * 1.7 - s[4] * 0.7, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); var p: Vector3 = s[0]; var shiver := 0.05 * sin(up * 90.0 + p.x * 7.0) * (1.0 - k)
		meshes[s[3]].set_instance_transform(n[s[3]], Transform3D(Basis(Vector3.UP, s[1]) * Basis(Vector3.BACK, shiver) * Basis.from_scale(Vector3(1.0, (0.4 + 0.6 * k) * float(s[5]), 1.0) * float(s[2])), p + Vector3.UP * DEEP * s[5] * (1.0 - k))); n[s[3]] += 1
