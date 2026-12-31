class_name Weak extends Thing
## A wall that is only just standing. A body flying into it is enough, or one swing with all of you behind it.
var stones: Array[Node3D] = []
var body: StaticBody3D
var loose: Array[Dictionary] = []
var said := false

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); var n: Node3D = w.things.get_node("Weak").duplicate(); add_child(n); if d.way == "x": rotation.y = PI * 0.5
	if w.is_done("broke_" + d.id): over = true; n.queue_free(); return
	for i in 20: var s := n.find_child("Weak%d" % i, true, false) as Node3D; if s: stones.append(s)
	body = w.solid(position, Vector3(4.6, 2.0, 0.8) if d.way == "z" else Vector3(0.8, 2.0, 4.6)); body.set_meta("weak", self)
func away(p: Vector3) -> float:
	var v := p - position; var a := absf(v.x if d.way == "z" else v.z); var b := absf(v.z if d.way == "z" else v.x); return Vector2(maxf(0.0, a - 2.3), maxf(0.0, b - 0.4)).length()
func struck(dir: Vector3, great: bool) -> void:
	if great: hit_by(dir); return
	var p := w.me.global_position + dir * 1.2; Sfx.play("clank", -6, 0.1); Fx.strike(p + Vector3.UP * 0.8, dir, 0.7, Color("#ffe2ad"), 0.12); Fx.burst(p + Vector3.UP * 0.9, Color("#8f8468"), 8, 3.4, 0.07, -dir, 60.0, 12.0, 0.6); Fx.dust(p, 5, 1.8)
	for s in stones: s.rotation.z += randf_range(-0.02, 0.02)
	if not said: said = true; w.hud.tell("Loose stones. Put more behind it, or somebody.", 2.6)
func hit_by(dir: Vector3) -> void:
	if over: return
	over = true; w.mark_done("broke_" + d.id); body.collision_layer = 0; body.queue_free(); Sfx.play("rubble", 2, 0.03); Fx.hitstop(90); Fx.shake(0.8); Fx.kick(dir, 0.3); Air.shock(position, 0.9); get_tree().call_group("birds", "scare", position, 12.0)
	for k in [-1.6, 0.0, 1.6]: var p := position + (Vector3(k, 0, 0) if d.way == "z" else Vector3(0, 0, k)); Fx.dust(p, 14, 4.4); Fx.burst(p + Vector3.UP, Color("#8f8468"), 12, 6.0, 0.09, (dir + Vector3.UP).normalized(), 60.0, 12.0, 0.8)
	for s in stones: s.reparent(w); loose.append({"n": s, "v": dir * randf_range(2.0, 7.5) + Vector3(randf_range(-1.6, 1.6), randf_range(1.5, 6.0), randf_range(-1.6, 1.6)), "s": Vector3(randf_range(-6, 6), randf_range(-4, 4), randf_range(-6, 6)), "up": 0})
func _process(dt: float) -> void:
	for s in loose:
		if s.up > 2: continue
		var n: Node3D = s.n; s.v.y -= 20.0 * dt; n.global_position += s.v * dt; n.rotation += s.s * dt
		if n.global_position.y < 0.12 and w.ground(n.global_position) > 0.0: n.global_position.y = 0.12; s.up += 1; s.v = Vector3(s.v.x * 0.4, absf(s.v.y) * 0.25, s.v.z * 0.4); s.s *= 0.35
		elif n.global_position.y < -7.0: s.up = 9; n.visible = false
