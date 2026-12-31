class_name Teeth extends Node3D
## Money here. They burst out of whatever had them, lie about for a moment, and then they come to you, over drops too.
const MOST := 90                   # of each kind, in the air at once
const PULL := 17.0                 # from how far away
class One:
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var turn := Vector3.ZERO
	var spin := Vector3.ZERO
	var lies := 0.35               # how long before it moves
	var t := 0.0
	var worth := 1
	var kind := 0
	var to: Node3D                 # somebody else is meant: you are paying
	var down := false
	var home := false
	var big := 1.0
var all: Array[One] = []
var w: Lowlight
var mm: Array[MultiMesh] = []
var run := 0                       # how many came in one after the other: each sounds a little higher
var run_t := 0.0

func setup(w_: Lowlight) -> void:
	w = w_
	for k in 3:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = (w.things.get_node("Tooth%d" % k) as MeshInstance3D).mesh; m.instance_count = MOST; m.visible_instance_count = 0; mm.append(m)
		var i := MultiMeshInstance3D.new(); i.multimesh = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(320, 22, 170)); add_child(i)

## n of them out of p. Many are paid in larger ones.
func burst(p: Vector3, n: int, dir := Vector3.ZERO, hard := 1.0) -> void:
	if n < 1: return
	var pieces := mini(n, 9 + n / 8); var rest := n
	for i in pieces:
		var o := One.new(); o.worth = rest / (pieces - i); rest -= o.worth; o.kind = 1 if o.worth > 1 else randi() % 3; o.big = 1.0 + 0.12 * minf(4.0, o.worth - 1); o.p = p + Vector3(randf_range(-0.15, 0.15), 0.1, randf_range(-0.15, 0.15))
		o.v = Vector3(randf_range(-2.6, 2.6), randf_range(4.2, 7.6), randf_range(-1.6, 2.4)) * hard + dir * randf_range(0.5, 2.6); o.spin = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)); o.turn = Vector3(randf(), randf(), randf()) * TAU; o.lies = randf_range(0.30, 0.55) + 0.02 * i; all.append(o)
	if n > 5: Sfx.play("teeth", -6, 0.06)
## A few of yours, over to whoever sells.
func pay(to: Node3D, n: int) -> void:
	for i in mini(12, n): var o := One.new(); o.worth = 0; o.kind = i % 3; o.p = w.me.global_position + Vector3(randf_range(-0.2, 0.2), 1.0, 0); o.v = Vector3(randf_range(-2, 2), randf_range(3, 6), randf_range(-1, 1)); o.to = to; o.home = true; o.t = -0.03 * i; all.append(o)
## What is still lying about, all at once: you are going away from here, one way or the other.
func gather() -> void:
	for o in all: if not o.to: w.earn(o.worth)
	all.clear()

func _process(dt: float) -> void:
	if not w or not w.me: return
	run_t -= dt; if run_t <= 0.0: run = 0
	var me := w.me.global_position; var i := 0; var n := [0, 0, 0]
	while i < all.size():
		var o := all[i]; o.t += dt; var aim: Vector3 = (o.to.global_position + Vector3(0, 1.3, 0)) if o.to else me + Vector3(0, 0.9, 0)
		if o.home:
			var v := aim - o.p; o.v = o.v.lerp(v.normalized() * (9.0 + 26.0 * clampf(o.t, 0.0, 0.8)), 1.0 - exp(-9.0 * dt)); o.p += o.v * dt; o.turn += o.spin * dt
			if v.length() < 0.55 + o.v.length() * dt: all[i] = all[-1]; all.pop_back(); got(o); continue
		elif not o.down:
			o.v.y -= 21.0 * dt; o.p += o.v * dt; o.turn += o.spin * dt; var floor_ := w.ground(o.p) > 0.0
			if floor_ and o.p.y < 0.09 and o.v.y < 0.0:
				o.p.y = 0.09; o.v = Vector3(o.v.x * 0.5, -o.v.y * 0.42, o.v.z * 0.5); o.spin *= 0.5; if o.v.y < 1.2: o.down = true; o.turn.x = PI * 0.5
			elif o.p.y < -1.8: o.lies = 0.0; o.down = true
		if not o.home and o.t > o.lies + 0.25 and w.me.hp > 0 and o.p.distance_to(me) < PULL: o.home = true; o.t = 0.0; o.v = Vector3(o.v.x, 3.4, o.v.z)
		if n[o.kind] < MOST: mm[o.kind].set_instance_transform(n[o.kind], Transform3D(Basis.from_euler(o.turn).scaled(Vector3.ONE * o.big), o.p)); n[o.kind] += 1
		i += 1
	for k in 3: mm[k].visible_instance_count = n[k]
func got(o: One) -> void:
	if o.to: Sfx.play("tooth%d" % randi_range(1, 3), -14, 0.1); return
	w.earn(o.worth); run += 1; run_t = 0.7; Sfx.play("tooth%d" % (1 + run % 3), -9, 0.0); (Sfx.pool[(Sfx.next + Sfx.pool.size() - 1) % Sfx.pool.size()] as AudioStreamPlayer).pitch_scale = 0.94 + 0.022 * minf(run, 16)
