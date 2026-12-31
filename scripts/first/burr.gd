class_name Burr extends Small
## The Burr: a knot of thorns on four short legs, with a boar's skull and one light in the hollow of its back. On its own it trots about with its nose down, digs, scratches itself, and rolls on its back for the pleasure of it.
## It has one attack: it curls up, spins where it stands for a good second while its road is drawn on the ground, and rolls. Stone turns it once, like a ball; then it lies open and dizzy, and so it does when it comes to an edge.
## It asks where you stand. It bowls over whatever is in its road, its friends too. Meet it with the blade while it rolls, and it is on its back.
enum S { FREE, RISE, HOLD, TROT, COIL, ROLL, DIZZY, DEAD }
const FULL := 64.0                 # not quite four rows of three
const TUNE := {
	"rise": 0.95, "first": 0.30, "hold": [0.5, 1.05], "far": 5.4, "pace": 3.0, "leg": 1.15,
	"coil": 0.98, "lock": 0.72, "roll": 10.4, "slow": 6.8, "reach": 12.5, "bounces": 1,
	"dizzy": 1.8, "again": [0.7, 1.4], "knocks": 8.0 }
const R := 0.50                    # of the wheel
var state := S.FREE
var road := Vector3(0, 0, 1)
var ran := 0.0
var bounces := 0
var hit := []                      # whom it has already bowled over on this run
var slipped := false
var puff := 0.0
var spin := 0.0                    # turns of the wheel, and how fast
var spin_v := 0.0
var stride := 0.0
var tilt := Vector2.ZERO
var nod := Vector3(10, 0, 0)
var high := 0.46
var omen: MeshInstance3D
var omen_mat: ShaderMaterial

func setup(w: Node3D, at: Vector3, group_: int) -> void:
	settle(w, at, group_, "burr", ["Body", "Light", "Skull", "Jaw", "LegFR", "LegFL", "LegBR", "LegBL", "Round"], 0.36, 1.0); strong(FULL); girth = 0.52; crumbs = [Color("#5b4639"), Color("#2f2520"), Color("#74383a")]
	j.Round.visible = false; purse = 2; model.scale = Vector3.ONE * 1.12
	parts = [j.Skull, j.LegFR, j.LegFL, j.LegBR, j.LegBL, j.Body]; j.Skull.set_meta("lies", 0.14); j.Body.set_meta("lies", 0.20); var o := sign_(); omen = o[0]; omen_mat = o[1]
func go(s: S) -> void: state = s; t = 0.0
func open() -> bool: return state == S.DIZZY
func busy() -> bool: return state in [S.COIL, S.ROLL]
func named() -> String: return S.keys()[state].to_lower()
func doing() -> String: return "roll"

func deeds() -> Array: return [["dig", 2.1], ["dig", 2.1], ["wallow", 2.5], ["look", 1.2], ["shake", 0.8]]
func gait() -> float: return 2.3
func at_large() -> void: uncurl(); go(S.FREE)
func tick(d: float) -> void:
	if state == S.FREE:
		nap(d); if deed == "dig" and beats(0.24, 0.25, d): Fx.burst(global_position + facing * 0.35 + Vector3.UP * 0.08, Color("#8f8468"), 3, 3.0, 0.06, (Vector3.UP * 0.9 - facing).normalized(), 28.0, 9.0, 0.5); Fx.dust(global_position + facing * 0.3, 1, 1.0); heard("paw", -11.0)
		elif deed == "shake" and beats(9.0, 0.05, d): heard("rustle", -9.0)
		elif deed == "wallow" and beats(0.62, 0.35, d): Fx.dust(global_position, 3, 1.6); heard("scrabble", -12.0)
		return
	if reels(d): return
	t += d; rest_t -= d; var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.RISE:
			turn_to(v, 5.5, d)
			if t > TUNE.rise: go(S.HOLD); wait = 0.4; rest_t = TUNE.first
		S.HOLD:
			turn_to(v, 7.0, d)
			if rest_t < 0.0 and l < 10.5 and world.clear(global_position, world.me.global_position) and sees() and world.may_act(): curl()
			elif t > wait: goal = world.road_to(global_position, world.me.global_position) if not world.clear(global_position, world.me.global_position) else better(TUNE.far, 1.0, 3.0); go(S.TROT)
		S.TROT:
			var w := goal - global_position; w.y = 0; turn_to(w, 8.0, d); walk = facing * TUNE.pace * clampf(w.length() * 2.0, 0.3, 1.0) * smoothstep(0.0, 0.12, t)
			if w.length() < 0.25 or t > TUNE.leg or is_on_wall(): go(S.HOLD); wait = randf_range(TUNE.hold[0], TUNE.hold[1])
		S.COIL:
			if t < TUNE.lock: turn_to(v, 8.0, d); road = facing
			show_road(t / TUNE.coil, t > TUNE.lock); puff -= d; flare = maxf(flare, 1.2 * t / TUNE.coil)
			if puff < 0.0 and t > 0.22: puff = 0.11; Fx.dust(global_position - road * 0.4, 3, 2.2)
			if t > TUNE.coil: go(S.ROLL); omen.visible = false; ran = 0.0; bounces = 0; hit.clear(); slipped = false; Sfx.play("broll", -3, 0.06); Fx.dust(global_position, 10, 3.0)
		S.ROLL: roll(d); return
		S.DIZZY:
			if t > limp:
				go(S.HOLD); wait = 0.35; if angry: up_again()
		S.DEAD: return
	walk_on(walk, d)

func rise() -> void:
	if state != S.FREE or dead: return
	asleep = false; go(S.RISE); collision_layer = 4; flare = 1.5; squash = 0.7; Sfx.play("bcoil", -7, 0.08); Fx.dust(global_position, 8, 1.8)
func curl() -> void: go(S.COIL); road = facing; Sfx.play("bcoil", -1, 0.05); squash = 0.9; spin_v = 0.0
func uncurl() -> void: omen.visible = false; j.Round.visible = false; j.Body.visible = true

## It cannot steer. Stone turns it, and at an edge it digs its feet in.
func roll(d: float) -> void:
	facing = road; var was := global_position; var fast: float = lerpf(TUNE.roll, TUNE.slow, ran / TUNE.reach) * minf(1.0, 0.45 + t * 4.4); velocity = road * fast; world.brush_by(global_position + road * 0.6, 0.6, road); move_and_slide(); global_position.y = 0; ran += global_position.distance_to(was); puff -= d; spin_v = fast / R
	if puff < 0.0: puff = 0.08; Fx.dust(global_position - road * 0.3, 2, 1.6)
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal(); n.y = 0; n = n.normalized()
		if road.dot(n) < -0.12: bounce(n); break
	if state != S.ROLL: return
	if world.ground(global_position) < 0.30: global_position = world.keep(global_position, 0.36); dizzy(TUNE.dizzy + 0.5); shove = Vector3.ZERO; return
	var me: Hunter = world.me; var c := Geometry3D.get_closest_point_to_segment(me.global_position, was, global_position + road * 0.25); var l := Vector2(me.global_position.x - c.x, me.global_position.z - c.z).length()
	if l < 1.25 and me.mode == Hunter.M.DASH and me.t < 0.30:
		if not slipped: slipped = true; me.slip()
	elif l < 0.72 and world.hits_me(self, global_position - road, 7.0): bounce((global_position - me.global_position).normalized())
	for f: Creature in world.foes:
		if f != self and not f in hit and f is Small and f.near(global_position, was, 0.42): hit.append(f); (f as Small).bowled(road, TUNE.knocks); Sfx.play("bbounce", 0, 0.08); Fx.shake(0.2); if f is Hermit: bounce((global_position - f.global_position).normalized())
	if state == S.ROLL and ran > TUNE.reach: dizzy(TUNE.dizzy)
func bounce(n: Vector3) -> void:
	n.y = 0; n = n.normalized(); if n.length() < 0.5: return
	road = road.bounce(n); road.y = 0; road = road.normalized(); bounces += 1; squash = 1.0; Sfx.play("bbounce", 1, 0.08); Fx.shake(0.28); var p := global_position - n * R; Fx.burst(p + Vector3.UP * 0.4, Color("#8f8468"), 9, 4.6, 0.06, n, 65.0, 10.0, 0.5); Fx.burst(p + Vector3.UP * 0.4, Color("#5b4639"), 8, 4.0, 0.05, n, 70.0, 9.0, 0.6); Fx.strike(p + Vector3.UP * 0.5, n, 0.9, Color("#ffe2ad"), 0.12)
	hit.clear(); slipped = false; if bounces > TUNE.bounces: dizzy(TUNE.dizzy)
## Its own doing: it has had its turn, and you have yours.
func dizzy(time: float) -> void: go(S.DIZZY); limp = time; angry = false; rest_t = randf_range(TUNE.again[0], TUNE.again[1]) + time; uncurl(); shove = road * 2.6; squash = 1.0; Sfx.play("wknock", -5, 0.1); Fx.dust(global_position, 10, 2.4)

## The road ends where the first stone or the edge is.
func show_road(k: float, locked: bool) -> void:
	var l := 1.0
	while l < 11.0 and world.ground(global_position + road * l) > 0.05 and (l < 1.1 or world.empty(global_position + road * l)): l += 0.5
	omen.visible = true; omen.global_transform = Transform3D(Basis(Vector3.UP, atan2(road.x, road.z)) * Basis.from_scale(Vector3(0.62, 1, l * 0.5)), global_position + road * (l * 0.5 + 0.4) + Vector3.UP * 0.06)
	omen_mat.set_shader_parameter("lane", 1.0); omen_mat.set_shader_parameter("size", l); omen_mat.set_shader_parameter("life", clampf(k, 0, 1)); omen_mat.set_shader_parameter("set_", float(locked))

## Whoever meets it on the roll with the blade has earned a great blow.
func blow(dir: Vector3, on: Vector3, n: float, great: bool) -> bool: return super(dir, on, n, great or state == S.ROLL)
func bumped(dir: Vector3, sharp := false) -> void: if state != S.ROLL: super(dir, sharp)
func down(_dir: Vector3) -> void: uncurl(); go(S.DIZZY); Fx.dust(global_position, 10, 2.4)
func roused() -> void: go(S.HOLD); wait = 0.8
## Dead, it curls up out of habit: of all of them it goes furthest, and from one to the next.
func flight() -> Array: return [6.5, 2]
func thrown() -> void: j.Round.visible = true; j.Body.visible = false; model.position = Vector3.ZERO
func comes_down() -> void: j.Round.visible = false; j.Body.visible = true
func tumble(d: float) -> void: spin += 34.0 * d; model.rotation = Vector3(0, atan2(husk.dir.x, husk.dir.z), 0); var w: Node3D = j.Round; w.rotation = Vector3(spin, 0, 0); w.scale = Vector3.ONE; w.position.y = 0.55 + 0.16 * absf(sin(husk.t * 10.5))
func rebound(f: Small) -> void:
	if husk.turns < 1 and husk.hit.size() > 3: crash(); return
	var next: Small = null; var l := 6.5
	for o: Creature in world.foes:
		if o is Small and not o in husk.hit and o.stands() and (o as Small).up() and o.global_position.distance_to(global_position) < l and world.clear(global_position, o.global_position): l = o.global_position.distance_to(global_position); next = o as Small
	var v: Vector3 = next.global_position - global_position if next else (husk.dir as Vector3).bounce((global_position - f.global_position).normalized()); v.y = 0; husk.dir = v.normalized(); husk.left = maxf(husk.left * 0.8, 3.0)
func ended() -> void: uncurl(); go(S.DEAD)

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	if not fade(d) or not seen(): return
	var round_ := state == S.ROLL or state == S.COIL and t > 0.17 or not leap.is_empty(); j.Round.visible = round_; j.Body.visible = not round_
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-(28.0 if round_ else 12.0) * d)); var at: Vector3
	if round_:
		if asleep: spin_v = 13.0
		if state == S.COIL: spin_v = 28.0 * smoothstep(0.17, TUNE.coil, t)
		spin += spin_v * d; var w: Node3D = j.Round; w.rotation = Vector3(spin, 0, 0); w.scale = springy() if state == S.COIL else Vector3.ONE * (1.0 + 0.10 * squash); w.position.y = 0.50 + (0.05 * absf(sin(ran * 2.6)) if state == S.ROLL else 0.028 * sin(t * 42.0))
		var cam := get_viewport().get_camera_3d(); at = w.global_position + (cam.global_basis.z * 0.55 if cam else Vector3.ZERO)
	else: shape_(d); at = (j.Light as Node3D).global_position
	var sick := 0.80 + 0.20 * heed if asleep else 1.0 - 0.40 * float(state == S.DIZZY); glow_at(at, (0.52 + 0.20 * flare + 0.02 * sin(Air.t * 8.0)) * sick, (1.3 + 0.5 * flare) * sick)

func shape_(d: float) -> void:
	var spd := velocity.length() if state == S.TROT or state == S.FREE else 0.0; stride += spd * d * 4.2; var s := sin(stride); var go_ := clampf(spd / 1.8, 0.0, 1.0); var b: Node3D = j.Body; var tip := Vector2(3.0 * sin(Air.t * 1.6 + group), 0.0); var tall := 0.46; var head := Vector3(4.0 * sin(Air.t * 1.3), 12.0 * sin(Air.t * 0.7 + group), 0); var gape := 6.0; var fold := 0.0
	var dug := 0.0; var over := 0.0
	match state:
		S.FREE:
			match deed:
				"go": tip = Vector2(6.0, 4.0 * s); head = Vector3(20.0 + 7.0 * sin(deed_t * 9.0), 12.0 * sin(deed_t * 3.4), 0); gape = 2.0          # nose to the ground
				"dig": var k := smoothstep(0.0, 0.2, deed_t) * (1.0 - smoothstep(deed_n - 0.25, deed_n, deed_t)); dug = k; tall = 0.46 - 0.08 * k; tip = Vector2(17.0 * k + 3.0 * sin(deed_t * 26.0) * k, 0.0); head = Vector3(30.0 * k, 9.0 * sin(deed_t * 13.0) * k, 0)
				"wallow": var k := smoothstep(0.10, 0.36, deed_t) * (1.0 - smoothstep(deed_n - 0.40, deed_n - 0.12, deed_t)); over = k; tall = 0.46 - 0.10 * k; tip = Vector2(0.0, (168.0 + 26.0 * sin(deed_t * 10.0)) * k); head = Vector3(-24.0 * k, 20.0 * sin(deed_t * 8.0) * k, 0); gape = 24.0 * k
				"shake": tall = 0.50; tip = Vector2(-6.0, 11.0 * sin(deed_t * 38.0) * sin(PI * clampf(deed_t / deed_n, 0.0, 1.0))); head = Vector3(-10.0, 16.0 * sin(deed_t * 38.0 + 1.2), 0)
				"heed": var k := restless(); tall = 0.54 - 0.10 * k; tip = Vector2(-9.0 + 17.0 * k, 3.0 * sin(deed_t * 5.0) * k); head = Vector3(-14.0 + 10.0 * k, 0, 12.0 * (1.0 - k)); gape = 2.0 + 16.0 * k * float(sin(deed_t * 4.0) > 0.3); dug = k * smoothstep(0.1, 0.4, sin(deed_t * 2.1))          # head down, and it paws the ground
				_: head = Vector3(-8.0, 34.0 * signf(sin(deed_t * 5.6 + group)), 0)
		S.RISE: var k := smoothstep(0.10, 0.32, t); var q := sin(PI * smoothstep(0.34, 0.86, t)); tall = lerpf(0.34, 0.50, k); tip = Vector2(10.0 * (1.0 - k) - 12.0 * sin(PI * k), 8.0 * sin(t * 32.0) * q); gape = 26.0 * q; head = Vector3(10.0 - 18.0 * k, 0, 0); fold = 0.6 * (1.0 - k)          # it ducks, comes up, and shakes itself at you
		S.TROT: tip = Vector2(5.0, 4.0 * s); head = Vector3(6.0, 0, 0)
		S.COIL: tall = 0.36; tip = Vector2(24.0, 0); head = Vector3(40, 0, 0)
		S.DIZZY: var k := 1.0 - smoothstep(limp - 0.36, limp, t); tall = 0.46 - 0.10 * k; tip = Vector2(0.0, 168.0 * k); head = Vector3(-20.0 * k + 10.0 * sin(t * 6.0) * k, 24.0 * sin(t * 4.6) * k, 0); gape = 26.0 * k
	if stun > 0.0: tip.x -= 12.0; head.x -= 14.0
	high = lerpf(high, tall, 1.0 - exp(-16.0 * d)); tilt = tilt.lerp(tip, 1.0 - exp(-14.0 * d)); nod = nod.lerp(head, 1.0 - exp(-16.0 * d)); b.position.y = high + 0.05 * absf(s) * go_; b.rotation = Vector3(deg_to_rad(tilt.x), 0, deg_to_rad(tilt.y)); b.scale = springy(); (j.Skull as Node3D).rotation = Vector3(deg_to_rad(nod.x), deg_to_rad(nod.y), deg_to_rad(nod.z)); (j.Jaw as Node3D).rotation.x = deg_to_rad(gape)
	var kick := maxf(over, float(state == S.DIZZY)); var beat_ := t if state == S.DIZZY else deed_t; for i in 4: var g: Node3D = j[["LegFR", "LegBL", "LegFL", "LegBR"][i]]; var front := i % 2 == 0; g.rotation.x = lerpf(lerpf(0.72 * go_ * (s if i < 2 else -s), 0.75 * sin(beat_ * 13.0 + i * 1.7), kick), -1.25 if front else 1.15, fold) + (0.9 * sin(deed_t * 26.0 + PI * float(i == 2)) - 0.35) * dug * float(front)
