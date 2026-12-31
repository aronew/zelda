class_name Friend extends Node3D
## A raven you let out. It keeps near you and comes down to peck when you stand about. In a fight it drops on one of them now and then and knocks it over.
## And it cannot keep a secret: when something you have not seen lies close by, it flies there and shouts until you come and look.
enum S { FLY, SIT, DIVE, SHOW }
const TUNE := {"first": 2.4, "again": 12.0, "tell": 15.0, "quiet": 14.0, "dive": 0.34, "reach": 9.0, "hurt": 2}
var w: Lowlight
var n := 0
var state := S.FLY
var t := 0.0
var cool := 3.0
var idle := 0.0
var vel := Vector3.ZERO
var from := Vector3.ZERO
var prey: Small
var spot := Vector3.ZERO
var face := 1.0
var pecks := 0
var hint := Vector3.ZERO           # what it wants to show you
var hush := 5.0                    # not again before this has passed
var call_t := 0.0
var body := MeshInstance3D.new()

func setup(w_: Lowlight, n_: int, at: Vector3) -> void:
	w = w_; n = n_; position = at; cool = TUNE.first + 2.2 * n; if Crow.frames.is_empty(): Crow.frames = Crow.draw_frames()
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ink_bit.gdshader"); body.material_override = m; body.mesh = Crow.frames[2]; add_child(body)
func go(s: S) -> void: state = s; t = 0.0
func beside() -> Vector3: var me := w.me; var wide := 1.9 if not w.fighting else 3.6; var a := 2.4 + n * TAU / 3.0 + (Air.t * 0.5 if w.fighting else 0.0); return me.global_position + Vector3(cos(a) * wide - me.facing.x * 0.8, 1.9 + 0.3 * n + 0.8 * float(w.fighting) + 0.14 * sin(Air.t * 3.0 + n * 2.0), sin(a) * wide * 0.75 - me.facing.z * 0.5)
func _process(d: float) -> void:
	var me := w.me; if not me: return
	var p := me.global_position; t += d; idle = 0.0 if me.velocity.length() > 0.6 or w.fighting or me.frozen else idle + d; cool -= d * float(w.fighting)
	match state:
		S.FLY:
			var to := beside(); if idle > 1.4 + 0.5 * n and spot != Vector3.ZERO: to = spot
			vel += ((to - position) * 16.0 - vel * 6.2) * d; position += vel * d; if absf(vel.x) > 0.5: face = signf(vel.x)
			body.mesh = Crow.frames[Crow.FLAP[int(Air.t * (13.0 if vel.length() > 3.0 else 9.0) + n * 2) % Crow.FLAP.size()]]
			if position.distance_to(p) > 24.0: position = beside() + Vector3(-9, 3, 0)
			if idle > 1.2 and spot == Vector3.ZERO: spot = perch(p)
			if idle <= 0.0: spot = Vector3.ZERO
			if spot != Vector3.ZERO and idle > 1.6 and position.distance_to(spot) < 0.25: go(S.SIT); position = spot; vel = Vector3.ZERO; body.mesh = Crow.frames[0]; pecks = 0
			if w.fighting and cool < 0.0 and me.hp > 0: hunt(p)
			hush -= d
			if hush < 0.0 and not w.fighting and me.hp > 0:
				hush = 1.2; var q := w.secret_near(p, TUNE.tell); if q != Vector3.INF: hint = q; call_t = 0.5; go(S.SHOW); Sfx.play("flap", -8, 0.1); Sfx.play("caw", -7, 0.08)
		S.SHOW:                                              # over there!
			var to := hint + Vector3(0.7 * sin(Air.t * 2.2), 1.75 + 0.2 * sin(Air.t * 4.0), 0.5 * cos(Air.t * 2.2)); vel += ((to - position).limit_length(5.0) * 9.0 - vel * 4.6) * d; position += vel * d; if absf(vel.x) > 0.5: face = signf(vel.x)
			body.mesh = Crow.frames[Crow.FLAP[int(Air.t * 11.0) % Crow.FLAP.size()]]; call_t -= d
			if call_t < 0.0 and position.distance_to(to) < 2.0: call_t = randf_range(1.7, 2.8); Sfx.play("caw", -6.0 - 0.3 * position.distance_to(p), 0.08); if w.at_ease() and not w.hud.talk.on(): w.hud.talk.say(body, ["Kraa!"], true, 0.25, 1.5)
			if w.fighting or t > 13.0 or w.secret_near(hint, 0.5) == Vector3.INF or p.distance_to(hint) > 24.0: hush = TUNE.quiet if t < 13.0 else 40.0; go(S.FLY)
		S.SIT:
			if w.fighting or position.distance_to(p) > 3.4: go(S.FLY); spot = Vector3.ZERO; vel = Vector3(0, 4.5, 0); Sfx.play("flap", -16, 0.2)
			elif t > 0.16: t = randf_range(-0.9, 0.0) if pecks <= 0 else 0.0; pecks = randi_range(2, 5) if pecks <= 0 else pecks - 1; body.mesh = Crow.frames[pecks % 2]; if randf() < 0.12: face = -face
		S.DIVE:
			if not is_instance_valid(prey) or not prey.stands(): go(S.FLY); return
			var k := clampf(t / TUNE.dive, 0.0, 1.0); var to := prey.global_position + Vector3.UP * 0.7; position = from.lerp(to, k * k) + Vector3.UP * sin(PI * k) * 0.9; face = signf(to.x - from.x + 0.01); body.mesh = Crow.frames[3 if k < 0.5 else 5]
			if k >= 1.0:
				var v := prey.global_position - from; v.y = 0; v = v.normalized(); prey.take(TUNE.hurt, v, position); if not prey.dead and not prey.open(): prey.topple(v)
				Sfx.play("caw", -3, 0.08); Sfx.play("wknock", -3, 0.1); Fx.strike(position, v, 0.9, Color("#ffe2ad"), 0.15); Fx.burst(position, Color("#121212"), 7, 3.6, 0.06, Vector3.UP, 80.0, 3.0, 0.9); cool = TUNE.again; vel = Vector3(-v.x * 3.0, 7.0, -v.z * 2.0); go(S.FLY)
	var tilt := clampf(vel.y * 0.10, -0.5, 0.6) if state in [S.FLY, S.SHOW] else -0.7 if state == S.DIVE else 0.0
	body.global_basis = get_viewport().get_camera_3d().global_basis * Basis(Vector3.BACK, tilt * face) * Basis.from_scale(Vector3(face, 1, 1) * 1.12)
func hunt(p: Vector3) -> void:
	var best: Small = null; var l: float = TUNE.reach
	for o in w.pack: if o.up() and o.stands() and not o.open() and o.global_position.distance_to(p) < l: l = o.global_position.distance_to(p); best = o
	if best: prey = best; from = position; go(S.DIVE); Sfx.play("flap", -7, 0.1)
	else: cool = 0.5
func perch(p: Vector3) -> Vector3:
	for i in 8: var q := p + Vector3(randf_range(1.0, 2.2), 0, 0).rotated(Vector3.UP, randf() * TAU); if w.ground(q) > 0.5 and w.empty(q): return q
	return Vector3.ZERO
