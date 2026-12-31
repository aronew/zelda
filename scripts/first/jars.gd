class_name Jars extends Node3D
## What people left standing along the walls. Anything that hits a jar breaks it, and in some a little light has been kept.
const CLAY := [Color("#8a6048"), Color("#6f4a3a"), Color("#9a7a58")]
var w: Lowlight
var at: Array[Vector3] = []
var body: Array[StaticBody3D] = []
var slot: Array = []             # [its part of the picture, its place in that]
var grid := {}
var broken := 0

func setup(w_: Lowlight, list: Array) -> void:
	w = w_; var blocks := {}           # drawn in blocks, so that what is off the screen costs nothing
	for i in list.size(): var k := Vector3i(floori(list[i][0] / 14.0), floori(list[i][1] / 14.0), i % 3); blocks.get_or_add(k, []).append(i)
	slot.resize(list.size())
	for k: Vector3i in blocks:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = (w.things.get_node("Jar%d" % k.z) as MeshInstance3D).mesh; mm.instance_count = blocks[k].size(); var m := MultiMeshInstance3D.new(); m.multimesh = mm; add_child(m)
		for n in blocks[k].size(): slot[blocks[k][n]] = [mm, n]
	for i in list.size():
		var p := w.flat(list[i]); at.append(p); var big := randf_range(0.92, 1.18); slot[i][0].set_instance_transform(slot[i][1], Transform3D(Basis(Vector3.UP, randf_range(-0.5, 0.5)).scaled(Vector3.ONE * big), p))
		var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.24 * big; s.height = 1.4; c.shape = s; c.position.y = 0.7; b.add_child(c); b.position = p; b.set_meta("jar", i); add_child(b); body.append(b); grid.get_or_add(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0)), []).append(i)
func whole(i: int) -> bool: return body[i] != null
## Everything within r of p breaks.
func sweep(p: Vector3, r: float, dir: Vector3) -> void:
	var c := Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))
	for x in range(-1, 2): for z in range(-1, 2): for i in grid.get(c + Vector2i(x, z), []): if whole(i) and Vector2(at[i].x - p.x, at[i].z - p.z).length() < r + 0.24: smash(i, dir)
func smash(i: int, dir: Vector3) -> void:
	if not whole(i): return
	body[i].collision_layer = 0; body[i].queue_free(); body[i] = null; slot[i][0].set_instance_transform(slot[i][1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at[i] + Vector3.DOWN * 0.5)); broken += 1
	var p := at[i] + Vector3.UP * 0.35; Sfx.play("jar%d" % randi_range(1, 2), -4, 0.12); Fx.burst(p, CLAY[i % 3], 11, 5.0, 0.085, (Vector3.UP + dir * 0.8).normalized(), 55.0, 12.0, 0.6); Fx.burst(p, Color("#2a1f1a"), 5, 3.6, 0.07, (Vector3.UP + dir * 0.6).normalized(), 60.0, 11.0, 0.5); Fx.dust(at[i], 4, 1.6); Fx.shake(0.10)
	if i % 5 == 0: w.light_home(p)
