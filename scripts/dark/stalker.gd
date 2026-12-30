class_name Stalker extends Node3D
## The thing in the dark. It wades in the mist and steps over walls, so it needs no road. It sees light, and only light; close up it feels you move.
## Whatever shines, it strikes. That is all it knows, and all you need to know.
signal struck(p: Vector3)
enum S { GONE, ROAM, NOTICE, GO, STRIKE, SEARCH, GAZE, CHASE, FLEE }
const THIGH := 2.30; const SHANK := 2.52; const SIZE := 1.12; const BITE := 0.85
var state := S.GONE; var t := 0.0; var world: Dark; var hero: Bearer; var dry: Dry
var pos := Vector3.ZERO; var vel := Vector3.ZERO; var face := Vector3(0, 0, 1); var high := 3.4; var goal := Vector3.ZERO; var pace := 0.0
var posts: Array[Vector3] = []; var at := 0; var wait := 0.0; var after := Callable(); var sight := 14.0
var aim := Vector3.ZERO; var kind := ""; var lost := 0.0; var locked := false; var hit := false; var stuck := false; var looks: Array[Vector3] = []; var trail_t := 0.0; var strikes := 0; var call_t := 4.0
var body: Node3D; var head: Node3D; var jaw: Node3D; var neck: Array[Node3D] = []; var legs: Array[Dictionary] = []; var mats: Array[ShaderMaterial] = []
var skull := Vector3.ZERO; var beak := Vector3(0, 0, 1); var skull_to := Vector3.ZERO; var beak_to := Vector3(0, 0, 1); var quick := 6.0; var gape := 0.0; var sunk := 0.0

func setup(w: Dark) -> void:
	world = w; hero = w.hero; dry = w.dry; var m: Node3D = load("res://assets/models/stalker.glb").instantiate(); var parts := {}
	for n in ["Body", "Neck", "Head", "Thigh", "Shank", "Foot"]: parts[n] = m.find_child(n, true, false)
	body = parts.Body; head = parts.Head; jaw = head.find_child("Jaw", true, false)
	for n in [body, head]: n.get_parent().remove_child(n); n.owner = null; add_child(n)
	for i in 9: var n: Node3D = parts.Neck.duplicate(); add_child(n); neck.append(n)
	for s in [-1.0, 1.0]:
		var l := {"side": s, "p": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0, "span": 0.34}
		for n in ["Thigh", "Shank", "Foot"]: l[n] = parts[n].duplicate(); add_child(l[n])
		legs.append(l)
	m.free(); mats = Fx.own_materials(self, 0.42); visible = false

func go(s: S) -> void: state = s; t = 0.0
func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
func dist(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func say(n: String, db: float, vary := 0.06) -> void: Sfx.play(n, db - clampf((dist(pos, hero.global_position) - 6.0) * 0.8, 0.0, 16.0), vary)

func vanish() -> void: go(S.GONE); visible = false; vel = Vector3.ZERO; posts = []; after = Callable()
## It comes up out of the mist at p and walks these posts until something shines.
func arrive(p: Vector3, walk: Array, deep := true) -> void:
	pos = p; posts.assign(walk); at = 0; wait = 0.0; vel = Vector3.ZERO; sunk = 1.0 if deep else 0.0; visible = true; high = 1.0 if deep else 3.4; face = flat(posts[0] - p).normalized() if dist(posts[0], p) > 0.3 else Vector3(0, 0, 1); stuck = false; kind = ""
	for l in legs: l.p = foot_at(pos + right() * l.side * 0.55); l.t = 1.0
	skull = pos + Vector3.UP * high + face * 1.5; go(S.ROAM); limbs(1.0)
func right() -> Vector3: return Vector3(face.z, 0, -face.x)
func foot_at(p: Vector3) -> Vector3: return Vector3(p.x, 0.0 if world.ground(p) > 0.05 else -2.5, p.z)

## What it can tell from here: the strongest light first, then what moves under its beak.
func sees() -> bool:
	var h := hero.global_position; var far := dist(pos, h); if hero.state == Hero.S.DEAD: return false
	if hero.lantern_up: return far < sight
	var close := minf(dist(skull, h), far + 0.8)
	if hero.under: return hero.noise > 0.85 and close < 4.0
	return close < (2.5 if hero.velocity.length() > 1.2 else 1.5) or far < 8.5 and lit(h)
func sense() -> String:
	if sees(): aim = hero.global_position; return "you"
	var q := ""; var best := 24.0
	for p: Post in get_tree().get_nodes_in_group("posts"): if p.lit and dist(pos, p.position) < best: best = dist(pos, p.position); aim = p.position; q = "lamp"
	if q == "" and dry.burning:
		var f := dry.nearest(pos)
		if dist(pos, f) < 22.0: aim = f; q = "fire"
	return q
func lit(h: Vector3) -> bool:
	if dry.near(h) < 2.0: return true
	return get_tree().get_nodes_in_group("posts").any(func(p): return p.lit and dist(p.position, h) < 2.6)

## Where it likes to stand to reach p: beyond it or beside it as the camera sees it, so that it never hides you with its own back.
func stand(p: Vector3, far: float) -> Vector3:
	var v := flat(pos - p); v = v.normalized() if v.length() > 0.2 else Vector3(0, 0, -1)
	if world.at_door(p): v = Vector3(1.0 if v.x > 0.0 else -1.0, 0, 0.55)
	elif v.z > -0.25: v = Vector3((1.0 if v.x > 0.0 else -1.0) * maxf(absf(v.x), 0.75), 0, -0.25)
	return p + v.normalized() * far
func notice(k: String) -> void: kind = k; go(S.NOTICE); say("hiss" if k == "you" else "beak", 1.0 if k == "you" else -3.0); if k == "you": Fx.shake(0.12)
func _physics_process(d: float) -> void:
	if state == S.GONE: return
	t += d; quick = 6.0; gape = 0.0; pace = 0.0; var top := 3.4; var k := ""; var ahead := pos + face * 1.9; var idle := Air.t
	skull_to = ahead + Vector3.UP * (top + 1.15 + 0.10 * sin(idle * 1.7)); beak_to = (face + Vector3(0, -0.35, 0)).normalized()
	match state:
		S.ROAM:
			k = sense(); goal = posts[at] if posts else pos; pace = 2.7; call_t -= d
			var sweep := sin(idle * 0.9) * 0.9; skull_to = pos + face.rotated(Vector3.UP, sweep) * 2.3 + Vector3.UP * (3.3 + 0.5 * sin(idle * 0.63)); beak_to = (face.rotated(Vector3.UP, sweep * 1.4) + Vector3(0, -0.55, 0)).normalized()
			if call_t < 0.0: call_t = randf_range(5.0, 9.0); say("coo", -7.0)
			if k != "": notice(k)
			elif posts and dist(pos, goal) < 0.7:
				wait += d; pace = 0.0
				if wait > 1.3: wait = 0.0; at += 1
				if at >= posts.size(): at = 0; if after.is_valid(): var f := after; after = Callable(); f.call()
		S.NOTICE:
			k = sense(); if k != "": kind = k
			quick = 13.0; skull_to = pos + flat(aim - pos).normalized() * 1.2 + Vector3.UP * (top + 1.7); beak_to = aimed(aim); turn(aim, d, 6.0); gape = 0.5 if kind == "you" else 0.1
			if t > (0.62 if kind == "you" else 0.95): lost = 0.0; go(S.GO)
		S.GO:
			k = sense()
			if k != "": kind = k; lost = 0.0
			else: lost += d
			goal = stand(aim, 3.0); pace = 5.7 if kind == "you" else 3.7; quick = 9.0; skull_to = pos + flat(aim - pos).normalized() * 2.2 + Vector3.UP * (top + 0.3); beak_to = aimed(aim); gape = 0.35 if kind == "you" else 0.0
			var near := dist(pos, aim)
			if kind == "fire" and near < 4.2: go(S.GAZE)
			elif kind != "fire" and near < 3.8 and (dist(pos, goal) < 0.9 or t > 2.6):
				if lost > 0.25: search()
				else: strike()
			elif t > 7.0: search()
		S.STRIKE: striking(d)
		S.SEARCH:
			top = 2.7; k = sense(); var p := looks[0] if looks else aim; goal = stand(p, 2.4); pace = 2.4 if dist(pos, goal) > 0.5 else 0.0; quick = 4.5
			var a := idle * 1.9; skull_to = p + Vector3(sin(a) * 0.55, 1.75 + 0.18 * sin(idle * 2.7), cos(a * 0.8) * 0.4) - flat(p - pos).normalized() * 0.9; beak_to = (flat(p - skull).normalized() * 0.55 + Vector3(0, -0.8, 0)).normalized(); turn(p, d, 3.0); trail_t += d
			if fmod(trail_t, 0.85) < d: say("beak", -10.0, 0.2)
			if k == "you" or k != "" and t > 1.2: notice(k)
			elif trail_t > 1.5 and dist(pos, p) < 3.4 or trail_t > 4.0:
				trail_t = 0.0; looks.pop_front()
				if looks.is_empty(): go(S.ROAM); wait = 0.0; say("moan", -6.0)
		S.GAZE:
			k = sense(); quick = 5.0; var far := dist(pos, aim); goal = stand(aim, 3.8); pace = 3.0 if dist(pos, goal) > 0.8 else 0.0
			if far < 2.7: goal = pos + flat(pos - aim).normalized() * 3.0; pace = 2.6
			skull_to = pos + flat(aim - pos).normalized() * 2.0 + Vector3.UP * (2.9 + 0.35 * sin(idle * 1.3)); beak_to = aimed(aim); turn(aim, d, 4.0)
			if k == "you" or k == "lamp": notice(k)
			elif k == "": aim = pos + face * 2.5; search(1)
		S.CHASE: chasing(d)
		S.FLEE:
			goal = pos + Vector3(1, 0, -0.16) * 9.0; pace = 6.2; quick = 9.0; gape = 1.0; top = lerpf(3.9, -4.5, smoothstep(2.2, 5.6, t)); skull_to = pos - face * 0.2 + Vector3.UP * (top + 1.9 + 0.3 * sin(idle * 19.0)); beak_to = (face * 0.5 + Vector3(0, 0.8, 0)).normalized()
			if t > 6.0: vanish(); return
	walk(d, top); limbs(d)

func aimed(p: Vector3) -> Vector3: return (p + Vector3.UP * 0.6 - skull).normalized()
func turn(p: Vector3, d: float, speed: float) -> void: var v := flat(p - pos); if v.length() > 0.2: face = Fx.turn(face, v.normalized(), 1.0 - exp(-speed * d))

func search(n := 3) -> void:
	go(S.SEARCH); trail_t = 0.0; looks = [aim]; var p := aim; var heaps: Array[Vector3] = []      # then it noses the leaves nearest to where it lost you
	for g in dry.groups:
		var c: Dictionary = dry.cells[dry.groups[g][0]]
		if c.kind == "cover" and c.s == Dry.FRESH and dist(c.p, p) < 9.0: heaps.append(c.p)
	heaps.sort_custom(func(a, b): return dist(a, p) < dist(b, p))
	for h in heaps: if looks.size() < n: looks.append(h)

func strike() -> void: go(S.STRIKE); locked = false; hit = false; stuck = false; say("moan", -9.0, 0.2)
const LOCK := 0.34; const FALL := 0.80
## Draw back, choose the spot, and then there is no taking it back.
func striking(d: float) -> void:
	var way := flat(aim - pos).normalized()
	if t < LOCK:
		if sees() and dist(pos, hero.global_position) < 5.0: aim = hero.global_position; kind = "you"
		turn(aim, d, 9.0)
	elif not locked:
		locked = true; say("beak", 3.0); first = aim
		if world.at_door(aim): aim.z = world.door.position.z + 0.45          # what stands before the door takes the blow with it
	if t < FALL: quick = 11.0; skull_to = pos - way * 0.5 + Vector3.UP * (4.9 + 0.5 * smoothstep(LOCK, FALL, t)); beak_to = aimed(aim); gape = 0.7
	elif t < FALL + 0.09 or not hit:
		quick = 60.0; beak_to = (way * 0.55 + Vector3(0, -0.85, 0)).normalized(); skull_to = aim + Vector3.UP * 0.12 - beak_to * 1.95
		if t > FALL + 0.07 and not hit: land(way)
	else:
		var hold := 1.15 if stuck else 0.34; quick = 40.0; beak_to = (way * 0.55 + Vector3(0, -0.85, 0)).normalized(); skull_to = aim + Vector3.UP * 0.12 - beak_to * 1.95
		if stuck: skull_to += right() * sin(t * 31.0) * 0.10
		if t > FALL + hold + 0.1: quick = 5.0; skull_to = pos + way * 1.7 + Vector3.UP * 3.6; beak_to = aimed(aim)
		if t > FALL + hold + 0.55:
			var k := sense()
			if k == "you": kind = k; lost = 0.0; go(S.GO)
			else: search()

func land(_way: Vector3) -> void:
	hit = true; strikes += 1; say("stab", 3.0); Fx.shake(0.55); Fx.dust(aim, 14, 4.0); Air.ring = Vector4(aim.x, aim.z, 0.0, 1.0); struck.emit(aim)
	if hero.state != Hero.S.DEAD and minf(dist(hero.global_position, aim), dist(hero.global_position, first)) < BITE: hero.snuff(pos)
	for p: Post in get_tree().get_nodes_in_group("posts"): if dist(p.position, aim) < 1.3: p.strike(pos)

## On the long bridge it no longer needs a light. It keeps beside you and stabs at where you just were.
var first := Vector3.INF; var beat_t := 0.0; var chase_z := 4.6
func chasing(d: float) -> void:
	var h := hero.global_position; beat_t += d; goal = Vector3(maxf(h.x + 1.6, 14.0), 0, chase_z); pace = clampf(3.6 + (pos.x - goal.x) * 1.1, 0.0, 7.5) if hero.state != Hero.S.DEAD else 0.0; quick = 8.0; skull_to = pos + flat(h - pos).normalized() * 1.7 + Vector3.UP * 3.7; beak_to = aimed(h); gape = 0.4; var reach := dist(pos, h) < 6.4
	if beat_t < 0.75 or not reach and beat_t < 0.95: beat_t = minf(beat_t, 0.90); locked = false; hit = false; return
	if beat_t < 1.20: skull_to += Vector3.UP * 0.9; aim = h; quick = 11.0; return
	if not locked: locked = true; first = aim; say("beak", 3.0); if dry.near(aim) < 1.5: beat_t = -0.6; say("hiss", 0.0); return      # it will not put its face in the fire
	if beat_t < 1.58: skull_to += Vector3.UP * 1.1; gape = 0.8; return
	var way := flat(aim - pos).normalized(); beak_to = (way * 0.6 + Vector3(0, -0.8, 0)).normalized(); skull_to = aim + Vector3.UP * 0.12 - beak_to * 1.95; quick = 60.0
	if beat_t > 1.66 and not hit: land(way)
	if beat_t > 1.92: beat_t = 0.0

func walk(d: float, top: float) -> void:
	var v := flat(goal - pos); var want := v.normalized() * minf(pace, v.length() * 3.0) if pace > 0.0 else Vector3.ZERO; vel = vel.lerp(want, 1.0 - exp(-3.6 * d)); pos += vel * d
	if vel.length() > 0.8 and state not in [S.STRIKE, S.SEARCH, S.GAZE, S.NOTICE, S.CHASE]: face = Fx.turn(face, vel.normalized(), 1.0 - exp(-3.5 * d))
	elif state == S.CHASE: face = Fx.turn(face, (Vector3(-1, 0, 0) + flat(hero.global_position - pos).normalized() * 0.7).normalized(), 1.0 - exp(-4.0 * d))
	sunk = move_toward(sunk, 0.0, d * 0.55); var ground := top - (1.05 if world.ground(pos) < 0.05 else 0.0) - 3.6 * smoothstep(0.0, 1.0, sunk); high = lerpf(high, ground, 1.0 - exp(-3.2 * d))
	for l in legs:
		var home := foot_at(pos + right() * l.side * 0.62 + vel * 0.30); var other: Dictionary = legs[1] if l == legs[0] else legs[0]
		if l.t >= 1.0:
			var off: float = dist(home, l.p)
			if off > (0.95 if vel.length() > 0.5 else 0.45) and other.t > (0.62 if vel.length() > 4.0 else 0.99): l.from = l.p; l.to = home; l.t = 0.0; l.span = clampf(1.25 / maxf(vel.length(), 1.0), 0.22, 0.46)
		else:
			l.t += d / l.span; l.to = l.to.lerp(home, 1.0 - exp(-8.0 * d)); var u := clampf(l.t, 0.0, 1.0); l.p = l.from.lerp(l.to, smoothstep(0.0, 1.0, u)) + Vector3.UP * sin(PI * u) * (0.75 + 0.6 * float(l.from.y != l.to.y))
			if l.t >= 1.0:
				l.p = foot_at(l.to); say("thud", -1.0 if l.p.y > -1.0 else -8.0, 0.12); Fx.shake(clampf(0.26 - dist(l.p, hero.global_position) * 0.022, 0.0, 0.24))
				if l.p.y > -1.0: Fx.dust(l.p, 6, 2.2); Air.ring = Vector4(l.p.x, l.p.z, 0.0, 0.5)

static func bone(n: Node3D, a: Vector3, b: Vector3, out: Vector3, long: float) -> void:          # hangs down -y from a to b
	var y := (a - b); var l := y.length(); y /= maxf(l, 0.001); var x := out.cross(y).normalized(); if x.length() < 0.5: x = Vector3.RIGHT
	n.global_transform = Transform3D(Basis(x, y * (l / long), x.cross(y).normalized()), a)

func limbs(d: float) -> void:
	var run := clampf(vel.length() / 5.0, 0.0, 1.0); var sway := 0.0
	for l in legs: if l.t < 1.0: sway += l.side * sin(PI * l.t)
	var lift := 0.0
	for l in legs: if l.t < 1.0: lift = maxf(lift, sin(PI * l.t))
	var tilt := 0.22 * run + (0.42 if state == S.SEARCH else 0.0) + (0.30 if state in [S.STRIKE, S.CHASE] and hit else 0.0); var r := right(); var up := (Vector3.UP + r * sway * 0.07).normalized(); var side := up.cross(face).normalized()
	var want := Basis(side, up, side.cross(up).normalized()) * Basis(Vector3.RIGHT, tilt); body.global_basis = Basis(body.global_basis.orthonormalized().get_rotation_quaternion().slerp(want.orthonormalized().get_rotation_quaternion(), 1.0 - exp(-7.0 * d))).scaled(Vector3.ONE * SIZE)
	body.global_position = pos + Vector3.UP * (high + 0.12 * lift + 0.05 * sin(Air.t * 1.8)) + r * sway * 0.10; var b := body.global_transform
	for l in legs:
		var hip: Vector3 = b * Vector3(l.side * 0.36, -0.06, -0.10); var foot: Vector3 = l.p + Vector3.UP * 0.10; var v := foot - hip; var L := minf(v.length(), THIGH + SHANK - 0.03); var n := v.normalized(); foot = hip + n * L
		var a := (THIGH * THIGH - SHANK * SHANK + L * L) / (2.0 * L); var h := sqrt(maxf(0.0, THIGH * THIGH - a * a)); var back: Vector3 = -face + r * l.side * 0.30; back = (back - n * back.dot(n)).normalized(); var knee: Vector3 = hip + n * a + back * h
		bone(l.Thigh, hip, knee, -back, THIGH); bone(l.Shank, knee, foot, -back, SHANK); l.Foot.global_transform = Transform3D(Basis(r, Vector3.UP, face) * Basis(Vector3.RIGHT, 0.9 * sin(PI * clampf(l.t, 0.0, 1.0))), foot - Vector3.UP * 0.10)
	var root := b * Vector3(0, 0.12, 0.98); var kk := 1.0 - exp(-quick * d); skull = skull.lerp(skull_to, kk); beak = (beak.lerp(beak_to, 1.0 - exp(-quick * 1.2 * d))).normalized()
	if skull.distance_to(root) > 4.4: skull = root + (skull - root).normalized() * 4.4
	var nape := skull - beak * 0.22; var slack := clampf(1.0 - nape.distance_to(root) / 3.6, 0.0, 1.0); var c1 := root + (b.basis.z.normalized() * 0.9 + Vector3.UP * 0.25) * (0.9 + slack * 1.3); var c2 := nape - beak * (0.7 + slack) + Vector3.UP * (0.5 + 1.1 * slack); var prev := root; var n := neck.size()
	for i in n:
		var u := float(i + 1) / n; var q := root.bezier_interpolate(c1, c2, nape, u); var y := q - prev; var l := y.length(); y = y.normalized() if l > 0.001 else Vector3.UP; var x := r - y * r.dot(y); x = x.normalized() if x.length() > 0.1 else Vector3.RIGHT; var g := lerpf(1.35, 0.92, u) * SIZE
		neck[i].global_transform = Transform3D(Basis(x * g, y * maxf(l / 0.47, 0.25), x.cross(y) * g), prev); prev = q
	var z := beak; var hx := Vector3.UP.cross(z); hx = hx.normalized() if hx.length() > 0.05 else r
	head.global_transform = Transform3D(Basis(hx, z.cross(hx), z).scaled_local(Vector3.ONE * SIZE * 1.12), skull); jaw.rotation.x = lerpf(jaw.rotation.x, 0.10 + gape * 0.55, 1.0 - exp(-16.0 * d))
