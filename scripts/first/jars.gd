class_name Jars extends Node3D
## What people left standing along the walls. Anything that hits a jar breaks it, and in one out of eight somebody has kept a tooth. The first you ever break has two, so that you see in peace what they are.
const CLAY := [Color("#8a6048"), Color("#6f4a3a"), Color("#9a7a58")]
var w: Lowlight
var at: Array[Vector3] = []
var body: Array[StaticBody3D] = []
var slot: Array = []             # [its part of the picture, its place in that]
var grid := {}
var broken := 0
var size: Array[float] = []
var paid := {}                   # these have given what they had

func setup(w_: Lowlight, list: Array) -> void:
	w = w_; var blocks := {}           # drawn in blocks, so that what is off the screen costs nothing
	for i in list.size(): var k := Vector3i(floori(list[i][0] / 14.0), floori(list[i][1] / 14.0), i % 3); blocks.get_or_add(k, []).append(i)
	slot.resize(list.size())
	for k: Vector3i in blocks:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = (w.things.get_node("Jar%d" % k.z) as MeshInstance3D).mesh; mm.instance_count = blocks[k].size(); var m := MultiMeshInstance3D.new(); m.multimesh = mm; add_child(m)
		for n in blocks[k].size(): slot[blocks[k][n]] = [mm, n]
	for i in list.size():
		var p := w.flat(list[i]); at.append(p); size.append(randf_range(0.92, 1.18)); body.append(null); stand(i); grid.get_or_add(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0)), []).append(i)
func whole(i: int) -> bool: return body[i] != null
func stand(i: int) -> void:
	slot[i][0].set_instance_transform(slot[i][1], Transform3D(Basis(Vector3.UP, randf_range(-0.5, 0.5)).scaled(Vector3.ONE * size[i]), at[i]))
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.24 * size[i]; s.height = 1.4; c.shape = s; c.position.y = 0.7; b.add_child(c); b.position = at[i]; b.set_meta("jar", i); add_child(b); body[i] = b
## You have rested, and somebody has tidied up. What was in them is gone all the same.
func mend(from: Vector3) -> void: for i in at.size(): if not whole(i) and at[i].distance_to(from) > 13.0: stand(i)
## Everything within r of p breaks; with a sword only what lies on that side.
func sweep(p: Vector3, r: float, dir: Vector3, arc := 180.0) -> void:
	var c := Vector2i(floori(p.x / 2.0), floori(p.z / 2.0)); var n := ceili(r / 2.0)
	for x in range(-n, n + 1): for z in range(-n, n + 1): for i in grid.get(c + Vector2i(x, z), []):
		if not whole(i): continue
		var v := Vector3(at[i].x - p.x, 0, at[i].z - p.z); if v.length() < r + 0.24 and (arc >= 180.0 or v.length() < 0.7 or rad_to_deg(dir.angle_to(v)) < arc): smash(i, dir if arc >= 180.0 else (dir + v.normalized()).normalized())
func smash(i: int, dir: Vector3) -> void:
	if not whole(i): return
	body[i].collision_layer = 0; body[i].queue_free(); body[i] = null; slot[i][0].set_instance_transform(slot[i][1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at[i] + Vector3.DOWN * 0.5)); broken += 1
	var p := at[i] + Vector3.UP * 0.35; Sfx.play("jar%d" % randi_range(1, 2), -4, 0.12); Fx.burst(p, CLAY[i % 3], 11, 5.0, 0.085, (Vector3.UP + dir * 0.8).normalized(), 55.0, 12.0, 0.6); Fx.burst(p, Color("#2a1f1a"), 5, 3.6, 0.07, (Vector3.UP + dir * 0.6).normalized(), 60.0, 11.0, 0.5); Fx.dust(at[i], 4, 1.6); Fx.shake(0.10)
	if not w.is_done("first_jar"): w.mark_done("first_jar"); paid[i] = true; w.teeth.burst(p, 2)
	elif i % 8 == 0 and not paid.has(i): paid[i] = true; w.teeth.burst(p, 1)
