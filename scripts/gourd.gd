class_name Gourd extends Foe
## A pumpkin that gets up. It waddles at you, lights its own stem and bursts. Hit it first and it rolls away burning: aim it at the others.
enum S { SLEEP, WAKE, WALK, FUSE, ROLL }
const R := 2.25
static var burst_count := 0
var state := S.SLEEP; var body: Node3D; var face: Node3D; var fuse: Node3D; var vines: Array[Node3D] = []; var roll := Vector3.ZERO; var spin := 0.0; var stride := 0.0; var lit := 0.0; var ring: MeshInstance3D; var twitch := randf_range(1.0, 5.0); var hiss := false

func ready_up() -> void:
	girth = 0.15; margin = 0.35; body = model.find_child("GourdBody", true, false); face = body.find_child("Face", true, false); fuse = body.find_child("Fuse", true, false); face.visible = false; fuse.visible = false; body.rotation.y = randf() * TAU
	for n in ["VineFR", "VineFL", "VineBR", "VineBL"]: vines.append(model.find_child(n, true, false)); vines[-1].scale = Vector3.ONE * 0.01
func go(s: S) -> void: state = s; t = 0.0
func wake() -> void: super(); go(S.WAKE); face.visible = true; Sfx.play("growl", -7, 0.3); Fx.dust(global_position, 8, 2.0); facing = Fx.turn(facing, (get_tree().get_first_node_in_group("hero") as Node3D).global_position - global_position, 1.0)

func think(d: float, to: Vector3, dist: float) -> Vector3:
	match state:
		S.SLEEP:
			if not never and dist < 3.4 and hero.hp > 0 and not hero.frozen and Fx.world.clear(global_position, hero.global_position): wake()
		S.WAKE: if t > 0.55: go(S.WALK)
		S.WALK:
			facing = Fx.turn(facing, to, 1.0 - exp(-6.0 * d))
			if dist < 1.75 and hero.hp > 0: light(0.80); Fx.warn(global_position + Vector3.UP * 1.3); return Vector3.ZERO
			if hero.hp <= 0 or dist > 11.0: return Vector3.ZERO
			return (facing * 3.3 + Fray.room(self) * 1.4) * (1.0 if Fx.world.clear(global_position, global_position + facing * 0.9) else 0.0)
		S.FUSE: if t > 0.80: burst()
		S.ROLL:
			roll = roll.move_toward(roll.normalized() * 5.0, 9.0 * d); spin += roll.length() * d * 2.2
			for b in get_tree().get_nodes_in_group("beasts"): if b != self and not b.dead and b.global_position.distance_to(global_position) < 0.95 + b.girth: burst(); return Vector3.ZERO
			if t > 0.72 or (is_on_wall() and t > 0.05): burst(); return Vector3.ZERO
			return roll
	return Vector3.ZERO

func danger(p: Vector3) -> bool: return state == S.FUSE and p.distance_to(global_position) < R + 0.3
func light(time: float) -> void: go(S.FUSE); fuse.visible = true; ring = Fx.mark(global_position, R, time); if not hiss: hiss = true; Sfx.play("fuse", -4, 0.05)

func take_hit(dir: Vector3, _dmg: int, heavy: bool) -> void:
	if state == S.ROLL or dead: return
	if asleep: wake()
	if is_instance_valid(ring): ring.queue_free()
	flash = 1.0; go(S.ROLL); roll = dir.normalized() * (14.0 if heavy else 11.0); face.visible = true; fuse.visible = true; Sfx.play("hit"); Fx.burst(global_position + Vector3.UP * 0.4, Color("#ff9a3c"), 9, 6.0, 0.035, dir, 60.0, 5.0, 0.35)
	if not hiss: hiss = true; Sfx.play("fuse", -4, 0.05)

func burst() -> void:
	if dead: return
	dead = true; collision_layer = 0; burst_count += 1; slain.emit(); var at := global_position; Sfx.play("burst", 0, 0.08); Sfx.play("smash", -6); Fx.hitstop(45); Fray.spill(at, 2); Fx.shake(0.62); Air.shock(at, 1.2); get_tree().call_group("cuttable", "cut", at, Vector3.FORWARD, R, true); if is_instance_valid(ring): ring.queue_free()
	for k in [[Color("#ff9a3c"), 26, 9.0, 0.075, 0.5], [Color("#b0602a"), 20, 7.5, 0.10, 0.75], [Color("#4a2c1c"), 12, 6.0, 0.09, 0.8], [Color("#ffe0a0"), 14, 11.0, 0.03, 0.3]]: Fx.burst(at + Vector3.UP * 0.4, k[0], k[1], k[2], k[3], Vector3.UP, 85.0, 9.0, k[4])
	Fx.blast(at, R)
	for i in 4:                                # what is left burns out on its own
		var a := TAU * i / 4.0 + randf() * 1.2; var o := Vector3(cos(a), 0, sin(a)) * randf_range(0.7, 1.7)
		if Fx.world.ground(at + o) > 0.1: var f: MeshInstance3D = Fx.world.flame(at + o, 1.0); f.scale = Vector3.ONE * 0.02; var w := f.create_tween(); w.tween_interval(0.22); w.tween_property(f, "scale", Vector3.ONE * randf_range(0.5, 0.95), 0.15); w.tween_property(f, "scale", Vector3.ONE * 0.02, randf_range(0.5, 1.3)); w.tween_callback(f.queue_free)
	var l: OmniLight3D = Fx.world.lamp(at + Vector3.UP, Color("#ff9a3c"), 6.5, 2.4); var q := l.create_tween(); q.tween_property(l, "light_energy", 0.0, 0.45); q.tween_callback(l.queue_free)
	for b in get_tree().get_nodes_in_group("beasts"):
		var v: Vector3 = b.global_position - at; v.y = 0
		if b != self and not b.dead and v.length() < R + b.girth: b.take_hit(v.normalized() if v.length() > 0.05 else facing, 4, true)
	var h := hero.global_position - at; h.y = 0
	if h.length() < R * 0.92: hero.take_hit(at, 2, 11.0)
	queue_free()

func _process(d: float) -> void:
	if falling or not body: return
	flash = maxf(0.0, flash - d * 7.0); var up := 0.0; var now := Air.t; lit = move_toward(lit, 1.0 if state in [S.FUSE, S.ROLL] else 0.0, d * 5.0)
	match state:
		S.SLEEP:                               # it cannot quite keep still
			twitch -= d; body.rotation.z = 0.07 * sin(now * 46.0) * float(twitch < 0.28 and not never); if twitch < 0.0: twitch = randf_range(2.5, 6.0)
			return
		S.WAKE: up = 0.20 + 0.55 * sin(PI * clampf(t / 0.42, 0.0, 1.0)) * float(t < 0.42)
		S.WALK: stride += d * 11.0; up = 0.18 + absf(sin(stride)) * 0.10; body.rotation.z = sin(stride) * 0.17
		S.FUSE: up = 0.10; body.rotation.z = 0.05 * sin(now * 60.0)
		S.ROLL: up = 0.12 + 0.35 * sin(PI * clampf(t / 0.5, 0.0, 1.0)); body.basis = Basis(Vector3.UP.cross(roll).normalized() if roll.length() > 0.1 else Vector3.RIGHT, spin) * Basis(Vector3.UP, atan2(facing.x, facing.z))
	body.position.y = lerpf(body.position.y, up, 1.0 - exp(-22.0 * d))
	if state != S.ROLL: body.rotation.y = lerp_angle(body.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-14.0 * d))
	var swell := 1.0 + (0.26 * t / 0.8 + 0.05 * sin(now * 44.0) if state == S.FUSE else 0.0); body.scale = Vector3.ONE * lerpf(body.scale.x, swell, 1.0 - exp(-16.0 * d))
	for i in vines.size():
		var v := vines[i]; v.scale = v.scale.lerp(Vector3.ONE * (0.01 if state == S.ROLL else 1.0), 1.0 - exp(-12.0 * d)); v.position.y = lerpf(v.position.y, 0.20 + up * 0.45, 1.0 - exp(-20.0 * d)); v.rotation.z = 0.35 * maxf(0.0, sin(stride + (PI if i in [1, 2] else 0.0))) * float(state == S.WALK)
	for m in mats: m.set_shader_parameter("flash", maxf(flash, lit * (0.10 + 0.22 * maxf(0.0, sin(now * (18.0 + 30.0 * minf(t, 1.0))))))); m.set_shader_parameter("power", 1.0 + 1.6 * lit)
