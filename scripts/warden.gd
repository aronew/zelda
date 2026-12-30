class_name Warden extends CharacterBody3D
## The Bell Warden. Four attacks, each with its own long tell; it opens up after every one of them.
signal slain
signal woke
enum S { SLEEP, WAKE, WALK, SLAM, SWEEP, TOLL, STOMP, REST, STAGGER, DEAD }
const FULL := 150
var hp := FULL; var dead := false; var girth := 0.75; var state := S.SLEEP; var t := 0.0; var facing := Vector3(1, 0, 0); var home := Vector3.ZERO; var last := S.SLEEP; var beat := 0; var struck := false; var rest_for := 1.0
var knock := Vector3.ZERO; var flash := 0.0; var stride := 0.0; var up := 0.0; var from := Vector3.ZERO; var aim := Vector3.ZERO; var second := false; var asleep := false; var seen := {}
var joints := {}; var want := {}; var rest := {}; var mats: Array[ShaderMaterial] = []; var hero: Hero; var ring: MeshInstance3D
@onready var model: Node3D = $Model

func _ready() -> void:
	add_to_group("beasts"); home = global_position
	for n in ["Body", "Head", "ArmR", "ArmL", "ForeR", "ForeL", "HandR", "HandL", "LegR", "LegL"]: joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO; rest[n] = joints[n].position
	mats = Fx.own_materials(model, 0.62); model.rotation.y = atan2(facing.x, facing.z)

func go(s: S) -> void: state = s; t = 0.0; struck = false; beat = 0; seen[s] = true
func quick() -> float: return 0.82 if second else 1.0

func wake() -> void:
	if state == S.SLEEP: go(S.WAKE); Sfx.play("bell", 0, 0.0); Fx.shake(0.5)

func choose(dist: float) -> void:
	var opts: Array = [S.SWEEP, S.SLAM, S.TOLL] if dist < 3.4 else ([S.SLAM, S.TOLL, S.STOMP] if dist < 5.5 else [S.TOLL, S.STOMP, S.STOMP])
	opts = opts.filter(func(o): return o != last); last = opts[randi() % opts.size()]; go(last)
	if last == S.SLAM: aim = keep_in(global_position + facing * 2.5); ring = Fx.mark(aim, 1.9, 0.86 * quick())
	if last == S.SWEEP: Fx.mark(global_position, 3.3, 0.66 * quick())
	if last in [S.SLAM, S.SWEEP, S.STOMP]: Sfx.play("growl", 1, 0.0); Fx.warn(global_position + Vector3.UP * 2.9)

func keep_in(p: Vector3) -> Vector3: return Fx.world.keep(p, 1.3)

func harm(at: Vector3, r: float, push := 11.0) -> String:
	var v := hero.global_position - at; v.y = 0
	return hero.take_hit(at, 2, push) if v.length() < r else "missed"

func boom(at: Vector3, n: int, speed: float) -> void:
	Sfx.play("slam"); Fx.shake(0.75); Fx.hitstop(50); Fx.dust(at, 22, 4.6); Fx.burst(at + Vector3.UP * 0.2, Color("#786e59"), 14, 7.0, 0.09, Vector3.UP, 60.0, 14.0, 0.7); Air.shock(at); var a0 := randf() * TAU
	for i in n: var a := a0 + TAU * i / n; Shot.fire(at + Vector3(cos(a), 0, sin(a)) * 0.9, Vector3(cos(a), 0, sin(a)), speed)

func _physics_process(d: float) -> void:
	if not hero: hero = get_tree().get_first_node_in_group("hero")
	if asleep or state == S.SLEEP: return
	t += d; knock = knock.move_toward(Vector3.ZERO, 20.0 * d); var v := hero.global_position - global_position; v.y = 0; var dist := v.length(); var to := v / maxf(dist, 0.01); var move := Vector3.ZERO; var turn := 0.0; var q := quick()
	match state:
		S.WAKE:
			turn = 2.0
			if t > 2.0: go(S.WALK); woke.emit()
		S.WALK:
			turn = 4.5; move = to * (2.2 if second else 1.7) if dist > 2.3 else Vector3.ZERO
			if hero.hp > 0 and t > (0.55 if second else 0.95) and facing.dot(to) > 0.7: choose(dist)
		S.SLAM:
			turn = 3.0 if t < 0.35 * q else 0.0
			if t < 0.5 * q and is_instance_valid(ring): aim = keep_in(global_position + facing * 2.5); ring.global_position = Vector3(aim.x, 0.035, aim.z)
			if t > 0.86 * q and not struck: struck = true; boom(aim, 14 if second else 9, 4.6); harm(aim, 1.95)
			if t > 1.05 * q: rest_now(1.25)
		S.SWEEP:
			turn = 3.5 if t < 0.4 * q else 0.0; move = facing * (3.4 if t > 0.5 * q and t < 0.8 * q else 0.0)
			if t > 0.62 * q and not struck:
				struck = true; Sfx.play("swing3", 2, 0.0); Sfx.play("lunge", 0, 0.0); Fx.slash(model, 3.3, -2.3, 2.1, Color("#ff5a45"), 0.36, 0.7, 1.0); get_tree().call_group("litter", "gust", global_position, 3.6, 5.0)
				if dist < 3.35 and facing.dot(to) > -0.35 and harm(global_position, 3.4, 12.0) == "parried": go(S.STAGGER); t = -1.1; Sfx.play("bell", -8, 0.0); return
			if t > 1.0 * q: rest_now(0.95)
		S.TOLL:
			turn = 1.0
			if t > 0.85 * q + beat * 0.46 and beat < (5 if second else 3):
				Sfx.play("bell", -4, 0.03); Fx.shake(0.3); Air.ring = Vector4(global_position.x, global_position.z, 0, 0.8); var n := 16
				for i in n: var a := TAU * (i + 0.5 * (beat % 2)) / n + 0.2; Shot.fire(global_position + Vector3(cos(a), 0, sin(a)) * 1.0, Vector3(cos(a), 0, sin(a)), 3.7 if not second else 4.2)
				beat += 1; for m in mats: m.set_shader_parameter("flash", 0.5)
			if t > 0.85 * q + (5 if second else 3) * 0.46 + 0.25: rest_now(1.3)
		S.STOMP:
			turn = 5.0 if t < 0.5 * q else 0.0
			if t > 0.45 * q and beat == 0: beat = 1; from = global_position; aim = keep_in(hero.global_position + hero.velocity * 0.22); Fx.mark(aim, 2.2, 0.78); Sfx.play("leap", -1, 0.0); Fx.dust(global_position, 14, 3.0)
			if beat == 1:
				var k := clampf((t - 0.45 * q) / 0.78, 0.0, 1.0); up = sin(PI * k) * 3.0; global_position = from.lerp(aim, smoothstep(0.0, 1.0, k))
				if k >= 1.0: beat = 2; up = 0.0; boom(global_position, 12 if second else 8, 4.4); harm(global_position, 2.25)
			if beat == 2 and t > 0.45 * q + 0.78 + 0.25: rest_now(1.15)
		S.REST:
			turn = 0.6
			if t > rest_for * q: go(S.WALK)
		S.STAGGER:
			if t > 0.6: go(S.WALK)
		S.DEAD: return
	if turn > 0.0: facing = Fx.turn(facing, to, 1.0 - exp(-turn * d))
	facing.y = 0
	if state != S.STOMP or beat != 1: velocity = velocity.move_toward(move, 14.0 * d); var kept := velocity; velocity += knock; velocity.y = 0; move_and_slide(); velocity = kept; global_position = keep_in(global_position); global_position.y = 0

## It opens up after an attack. Once it is angry it sometimes strikes a second time first.
func rest_now(s: float) -> void:
	if second and not chained and randf() < 0.45: chained = true; facing = Fx.turn(facing, hero.global_position - global_position, 0.8); choose(hero.global_position.distance_to(global_position)); return
	chained = false; rest_for = s * 0.85; go(S.REST)
var chained := false
func danger(p: Vector3) -> bool: return state in [S.SLAM, S.STOMP] and t > 0.6 * quick() and p.distance_to(aim) < 2.4 or state == S.SWEEP and t > 0.45 * quick() and t < 0.75 and p.distance_to(global_position) < 3.6

func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	if state in [S.SLEEP, S.WAKE]: Sfx.play("block", -6); return
	if state == S.STAGGER: dmg *= 2
	hp -= dmg; flash = 0.8; knock = dir * (1.6 if heavy else 0.7); var p := global_position + Vector3.UP * 1.1 - dir * 0.7; Sfx.play("hit", -1, 0.1); Sfx.play("block", -14, 0.15)
	Fx.burst(p, Color("#8d8268"), 9 if heavy else 5, 6.0, 0.07, -dir + Vector3.UP * 0.5, 55.0, 13.0, 0.5); Fx.burst(p, Color("#ffb04a"), 8, 7.0, 0.03, -dir, 70.0, 4.0, 0.25)
	if hp <= 0: die()
	elif not second and hp <= FULL / 2: second = true; go(S.STAGGER); Sfx.play("bell"); Fx.hitstop(160); Fx.shake(0.8); Air.shock(global_position)

func die() -> void:
	dead = true; go(S.DEAD); collision_layer = 0; Fx.hitstop(200); Fx.slow(0.25, 0.9); Fray.spill(global_position, 40); Fx.shake(1.0); Sfx.play("kill", 2); Sfx.play("bell", 2, 0.0); slain.emit(); get_tree().call_group("shots", "pop")
	var w := create_tween(); w.tween_interval(1.5); w.tween_callback(func(): boom(global_position, 0, 0.0); Fx.burst(global_position + Vector3.UP * 0.8, Color("#786e59"), 40, 8.0, 0.14, Vector3.UP, 80.0, 14.0, 1.1); Fx.burst(global_position + Vector3.UP * 0.8, Color("#ff9a3c"), 26, 5.0, 0.04, Vector3.UP, 80.0, -2.0, 1.3))
	w.tween_property(model, "scale", Vector3(1.25, 0.03, 1.25), 0.16); w.tween_callback(queue_free)

func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))
func _process(d: float) -> void:
	var now := Air.t; var spd := velocity.length(); stride += spd * d * 1.7; var s := sin(stride); var g := clampf(spd / 1.6, 0, 1); var rate := 9.0; var y := 0.0; var eyes := 1.0; var q := quick(); var br := sin(now * 1.6)
	J("Body", 8 + 2 * br + 4 * g, 7 * s * g, 3 * s * g); J("Head", 4 - 2 * br, -6 * s * g); J("ArmR", -14 - 10 * s * g, 0, -14); J("ForeR", -34); J("HandR", 66); J("ArmL", 6 + 22 * s * g, 0, 16); J("ForeL", -30 + 4 * br); J("LegR", -26 * s * g, 0, -4); J("LegL", 26 * s * g, 0, 4); y = absf(s) * 0.06 * g
	match state:
		S.SLEEP: J("Body", 40); J("Head", 34); J("ArmR", -62, 10, -8); J("ForeR", -20); J("HandR", 100); J("ArmL", -20, 0, 8); J("ForeL", -50); J("LegR", -58); J("LegL", 40); y = -0.42; eyes = 0.0; rate = 60.0
		S.WAKE: eyes = clampf(t * 1.2, 0, 2.2); rate = 3.2; if t > 1.1: J("Body", -16); J("Head", -22, 14 * sin(now * 22.0) * maxf(0.0, 1.6 - t)); J("ArmR", -30, 0, -50); J("ArmL", -30, 0, 60)
		S.SLAM:
			if t < 0.72 * q: J("Body", -20); J("Head", -10); J("ArmR", -168, 18, -8); J("ForeR", -34); J("HandR", 30); J("ArmL", -160, -26, 8); J("ForeL", -40); eyes = 2.4; rate = 11.0; J("LegL", -14); J("LegR", 18)
			else: J("Body", 42); J("Head", -24); J("ArmR", -66, 12); J("ForeR", -6); J("HandR", 48); J("ArmL", -64, -20); J("ForeL", -10); rate = 42.0; y = -0.14; J("LegL", -40); J("LegR", 30)
		S.SWEEP:
			var k := clampf((t - 0.56 * q) / 0.2, 0, 1)
			if t < 0.56 * q: J("Body", 10, -62); J("ArmR", -72, -78, -10); J("ForeR", -12); J("HandR", 74); J("Head", 0, 50); J("ArmL", -40, 0, 30); eyes = 2.2; rate = 10.0
			else: J("Body", 16, lerpf(-62, 74, k)); J("ArmR", -80, lerpf(-70, 40, k)); J("ForeR", -4); J("HandR", 82); J("Head", 0, lerpf(50, -50, k)); J("ArmL", 30, 0, 50); rate = 40.0
			J("LegL", -30); J("LegR", 24); y = -0.08
		S.TOLL: J("Body", 26 + 10 * sin(t * 14.0) * float(t > 0.8)); J("Head", -10 + 26 * sin(t * 13.6) * float(t > 0.8 * q)); J("ArmR", -40, 0, -12); J("ForeR", -30); J("HandR", 92); J("ArmL", -36, 0, 12); J("ForeL", -50); J("LegR", -64); J("LegL", 38); y = -0.40; eyes = 2.6; rate = 14.0
		S.STOMP:
			if beat == 0: J("Body", 30); J("LegR", -40); J("LegL", -30); y = -0.34; J("ArmL", 40, 0, 30); J("ArmR", 30, 0, -30); eyes = 2.2
			elif beat == 1: J("Body", -10); J("ArmR", -130, 0, -20); J("ArmL", -120, 0, 40); J("LegR", -50); J("LegL", -20); rate = 16.0
			else: J("Body", 40); J("LegR", -46); J("LegL", 30); y = -0.3; rate = 34.0
		S.REST: J("Body", 34 + 4 * sin(now * 5.0)); J("Head", 24); J("ArmR", -52); J("ForeR", -8); J("HandR", 66); J("ArmL", 12, 0, 12); y = -0.14; eyes = 0.45; rate = 7.0
		S.STAGGER: J("Body", -24, 18 * sin(now * 9.0)); J("Head", -30, 20); J("ArmR", 10, 0, -60); J("ArmL", 0, 0, 70); eyes = 0.3; rate = 16.0
		S.DEAD: J("Body", 62, 10); J("Head", 40); J("ArmR", -20, 0, -30); J("ArmL", -10, 0, 30); J("LegR", -70); J("LegL", 46); y = -0.52; eyes = maxf(0.0, 1.0 - t) * 2.0 * absf(sin(now * 30.0)); rate = 3.5
	var e := 1.0 - exp(-rate * d)
	for n in want: var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, e), lerp_angle(r.y, want[n].y, e), lerp_angle(r.z, want[n].z, e))
	joints.Body.position.y = lerpf(joints.Body.position.y, rest.Body.y + y, e)
	for n in ["LegR", "LegL"]: joints[n].position.y = lerpf(joints[n].position.y, rest[n].y + y * 0.7, e)
	model.position.y = up; model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-12.0 * d)); flash = maxf(0.0, flash - d * 7.0)
	for m in mats: m.set_shader_parameter("flash", flash); m.set_shader_parameter("power", eyes)
