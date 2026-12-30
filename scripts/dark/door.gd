class_name Door extends Node3D
## No handle, no lamp, no ivy. Nothing you carry opens it.
var hits := 0; var parts: Array[Node3D] = []; var homes: Array[Transform3D] = []; var flying: Array[Dictionary] = []; var shape: CollisionShape3D; var wide := 1.0
func setup(p: Vector3, w: float) -> void:
	position = p; wide = w; var m: Node3D = load("res://assets/models/stalker.glb").instantiate(); var d: Node3D = m.find_child("Door", true, false); d.get_parent().remove_child(d); d.owner = null; add_child(d); m.free(); d.scale.x = w / 3.5
	for n in d.get_children(): parts.append(n); homes.append(n.transform)
	var b := StaticBody3D.new(); shape = CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(w + 0.6, 3, 0.5); shape.shape = x; b.add_child(shape); b.position.y = 1.5; add_child(b)
func strike(p: Vector3) -> void:
	if hits >= 2: return
	hits += 1; Sfx.play("smash", 2); Sfx.play("slam", -2); Fx.shake(0.7); Fx.burst(p + Vector3.UP * 1.0, Color("#7d6248"), 26, 7.5, 0.06, Vector3(0, 0.4, -1), 65.0, 12.0, 0.7)
	if hits == 1: bent(p.x - position.x)
	else: burst(p.x - position.x)
func bent(x: float) -> void:
	for i in parts.size():
		var n := parts[i]; var k := clampf(1.0 - absf(n.position.x * wide / 3.5 - x) / 1.6, 0.0, 1.0); if n.name.begins_with("Band"): k = 0.35
		var tw := n.create_tween().set_parallel(); tw.tween_property(n, "position:z", homes[i].origin.z - 0.42 * k, 0.12).set_trans(Tween.TRANS_BACK); tw.tween_property(n, "rotation", Vector3(-0.16 * k, 0.1 * k, (0.13 if i % 2 else -0.10) * k), 0.12)
func burst(x: float) -> void:
	shape.set_deferred("disabled", true); Sfx.play("door", -4); Fx.hitstop(70)
	for n in parts: var k := n.position.x * wide / 3.5 - x; flying.append({"n": n, "v": Vector3(k * 2.2 + randf_range(-1, 1), randf_range(2.5, 6.0), randf_range(-8.5, -4.5)), "w": Vector3(randf_range(-5, -1), randf_range(-3, 3), randf_range(-3, 3)), "rest": randf_range(0.05, 0.16)})
func _physics_process(d: float) -> void:
	for f in flying:
		var n: Node3D = f.n; if f.v == Vector3.ZERO: continue
		f.v.y -= 17.0 * d; n.global_position += f.v * d; n.rotation += f.w * d
		if n.global_position.y < f.rest and f.v.y < 0.0:
			if f.v.length() < 4.0 or f.has("down"): f.v = Vector3.ZERO; n.global_position.y = f.rest; n.rotation = Vector3(-PI / 2, 0, n.rotation.z)
			else: f.down = true; f.v = Vector3(f.v.x * 0.4, 2.2, f.v.z * 0.35); f.w *= 0.4; n.global_position.y = f.rest; Fx.dust(n.global_position, 4, 1.6); Sfx.play("clank", -14, 0.2)
func restore(h: int) -> void:
	hits = h; flying.clear(); shape.set_deferred("disabled", h >= 2)
	for i in parts.size(): parts[i].transform = homes[i]; parts[i].visible = h < 2
	if h == 1: bent(0.0)
