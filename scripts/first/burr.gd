class_name Burr extends Small
## The Burr: a knot of thorns with a boar's skull and one light in the hollow of its back. It passes for a thorn bush; now and then the bush opens its eyes.
## It has one attack: it curls up, spins where it stands, and rolls. Stone turns it like a ball, twice; then it lies open and dizzy.
## It asks where you stand. It bowls over whatever is in its road, its friends too; sparks bend its course; behind you there may be an edge.
enum S { BUSH, RISE, HOLD, TROT, COIL, ROLL, DIZZY, OVER, DEAD }
const FULL := 14.0
const TUNE := {
	"wake": 3.7, "rise": 0.70, "first": 0.25, "hold": [0.25, 0.55], "far": 5.4, "pace": 3.6, "leg": 0.95,
	"coil": 0.78, "lock": 0.56, "roll": 11.5, "slow": 7.5, "reach": 13.5, "bounces": 2, "bend": 0.11,
	"dizzy": 1.55, "again": [0.45, 1.05], "knocks": 8.0, "push": 2.8,
	"over": 8.4 }                 # it goes over an edge only at full speed, or if a spark has just struck it; otherwise it stops at the rim, dizzy
const R := 0.50                    # of the wheel
var state := S.BUSH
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
var high := 0.0
var omen: MeshInstance3D
var omen_mat: ShaderMaterial

func setup(w: Node3D, at: Vector3, group_: int, bait_ := false) -> void:
	settle(w, at, group_, bait_, "burr", ["Bush", "Tell", "Body", "Light", "Skull", "Jaw", "LegFR", "LegFL", "LegBR", "LegBL", "Round"], 0.36, 1.0); hp = FULL; girth = 0.52; crumbs = [Color("#5b4639"), Color("#2f2520"), Color("#74383a")]
	j.Body.visible = false; j.Round.visible = false; j.Tell.visible = false; j.Bush.rotation.y = randf() * TAU; j.Bush.scale = Vector3.ONE * randf_range(1.0, 1.15); model.scale = Vector3.ONE * 1.12
	parts = [j.Skull, j.LegFR, j.LegFL, j.LegBR, j.LegBL, j.Body]; j.Skull.set_meta("lies", 0.14); j.Body.set_meta("lies", 0.20); var o := sign_(); omen = o[0]; omen_mat = o[1]
func go(s: S) -> void: state = s; t = 0.0
func stands() -> bool: return not dead and not bait and not over_edge
func open() -> bool: return state == S.DIZZY
func busy() -> bool: return state in [S.COIL, S.ROLL]
func named() -> String: return S.keys()[state].to_lower()
func doing() -> String: return "roll"

func tick(d: float) -> void:
	t += d; rest_t -= d; shove = shove.move_toward(Vector3.ZERO, 15.0 * d); var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.BUSH: nap(d, l, TUNE.wake); return
		S.RISE:
			turn_to(v, 7.0, d)
			if t > TUNE.rise: go(S.HOLD); wait = 0.2; rest_t = TUNE.first
		S.HOLD:
			turn_to(v, 8.0, d)
			if rest_t < 0.0 and l < 10.5 and world.clear(global_position, world.me.global_position) and sees() and not wary(v.normalized(), l) and world.may_act(): curl()
			elif t > wait: goal = world.road_to(global_position, world.me.global_position) if not world.clear(global_position, world.me.global_position) else better(TUNE.far, 1.0, 3.0); go(S.TROT)
		S.TROT:
			var w := goal - global_position; w.y = 0; turn_to(w, 9.0, d); walk = facing * TUNE.pace * clampf(w.length() * 2.0, 0.3, 1.0)
			if w.length() < 0.25 or t > TUNE.leg or is_on_wall(): go(S.HOLD); wait = randf_range(TUNE.hold[0], TUNE.hold[1])
		S.COIL:
			if t < TUNE.lock: turn_to(v, 10.0, d); road = facing
			show_road(t / TUNE.coil, t > TUNE.lock); puff -= d; flare = maxf(flare, 1.2 * t / TUNE.coil)
			if puff < 0.0 and t > 0.2: puff = 0.09; Fx.dust(global_position - road * 0.4, 3, 2.6)
			if t > TUNE.coil: go(S.ROLL); omen.visible = false; ran = 0.0; bounces = 0; hit.clear(); slipped = false; Sfx.play("broll", -3, 0.06); Fx.dust(global_position, 10, 3.6)
		S.ROLL: roll(d); return
		S.DIZZY:
			if t > limp: felled = false; go(S.HOLD); wait = 0.15; rest_t = randf_range(TUNE.again[0], TUNE.again[1])
		S.OVER: falling(d); return
		S.DEAD: return
	walk_on(walk, d)

func rise() -> void:
	if state != S.BUSH or dead: return
	asleep = false; go(S.RISE); collision_layer = 4; j.Bush.visible = false; j.Tell.visible = false; j.Body.visible = true; wisp.visible = true; pool.visible = true; flare = 1.6; squash = 1.0; high = 0.5; Sfx.play("wburst", -4, 0.08); Sfx.play("bcoil", -4, 0.08)
	Fx.burst(global_position + Vector3.UP * 0.3, Color("#74383a"), 14, 4.6, 0.10, Vector3.UP, 62.0, 7.5, 1.1); Fx.burst(global_position + Vector3.UP * 0.3, Color("#5b4639"), 16, 5.4, 0.05, Vector3.UP, 70.0, 9.0, 0.8); get_tree().call_group("litter", "gust", global_position, 2.2, 3.4)
## A drop close behind you is a trick it often sees through, and walks round instead. Not always.
func wary(dir: Vector3, l: float) -> bool:
	for k in range(1, 7):
		if world.ground(global_position + dir * (l + k * 0.6)) < 0.0:
			if randf() < 0.35: return false
			rest_t = 0.30; wait = 0.0; return true
		if not world.empty(global_position + dir * (l + k * 0.6)): return false
	return false
func curl() -> void: go(S.COIL); road = facing; Sfx.play("bcoil", -1, 0.05); squash = 0.9; spin_v = 0.0
func uncurl() -> void: omen.visible = false; j.Round.visible = false; j.Body.visible = true

## It cannot steer. Stone turns it, and so do your sparks, a little.
func roll(d: float) -> void:
	facing = road; var was := global_position; var fast: float = lerpf(TUNE.roll, TUNE.slow, ran / TUNE.reach) * minf(1.0, 0.45 + t * 6.0); velocity = road * fast; world.brush_by(global_position + road * 0.6, 0.6, road); move_and_slide(); global_position.y = 0; ran += global_position.distance_to(was); puff -= d; spin_v = fast / R
	if puff < 0.0: puff = 0.06; Fx.dust(global_position - road * 0.3, 2, 1.6)
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal(); n.y = 0; n = n.normalized()
		if road.dot(n) < -0.12: bounce(n); break
	if state != S.ROLL: return
	if world.ground(global_position) < 0.12:
		if bounces == 0 and ran < TUNE.over or flash > 0.0: pushed = road * 1.4; tip_over()
		else: global_position = world.keep(global_position, 0.14); dizzy(); shove = Vector3.ZERO; nudged = 0.0
		return
	var me: Kindler = world.me; var c := Geometry3D.get_closest_point_to_segment(me.global_position, was, global_position + road * 0.25); var l := Vector2(me.global_position.x - c.x, me.global_position.z - c.z).length()
	if l < 1.25 and me.mode == Kindler.M.DASH and me.t < 0.30:
		if not slipped: slipped = true; me.slip()
	elif l < 0.72 and world.hits_me(self, global_position - road, 7.0): bounce((global_position - me.global_position).normalized())
	for f: Creature in world.foes:
		if f != self and not f in hit and f is Small and f.near(global_position, was, 0.42): hit.append(f); (f as Small).bowled(road, TUNE.knocks); Sfx.play("bbounce", 0, 0.08); Fx.shake(0.2); if f is Hermit: bounce((global_position - f.global_position).normalized())
	if state == S.ROLL and ran > TUNE.reach: dizzy()
func bounce(n: Vector3) -> void:
	n.y = 0; n = n.normalized(); if n.length() < 0.5: return
	road = road.bounce(n); road.y = 0; road = road.normalized(); bounces += 1; squash = 1.0; Sfx.play("bbounce", 1, 0.08); Fx.shake(0.28); var p := global_position - n * R; Fx.burst(p + Vector3.UP * 0.4, Color("#8f8468"), 9, 4.6, 0.06, n, 65.0, 10.0, 0.5); Fx.burst(p + Vector3.UP * 0.4, Color("#5b4639"), 8, 4.0, 0.05, n, 70.0, 9.0, 0.6); Fx.strike(p + Vector3.UP * 0.5, n, 0.9, Color("#ffe2ad"), 0.12)
	hit.clear(); slipped = false; if bounces > TUNE.bounces: dizzy()
func dizzy() -> void: go(S.DIZZY); limp = TUNE.dizzy; felled = false; uncurl(); shove = road * 3.0; pushed = road; nudged = 0.3; squash = 1.0; Sfx.play("wknock", -5, 0.1); Fx.dust(global_position, 10, 2.6)

## The road ends where the first stone or the edge is.
func show_road(k: float, locked: bool) -> void:
	var l := 1.0
	while l < 11.0 and world.ground(global_position + road * l) > 0.05 and (l < 1.1 or world.empty(global_position + road * l)): l += 0.5
	omen.visible = true; omen.global_transform = Transform3D(Basis(Vector3.UP, atan2(road.x, road.z)) * Basis.from_scale(Vector3(0.62, 1, l * 0.5)), global_position + road * (l * 0.5 + 0.4) + Vector3.UP * 0.06)
	omen_mat.set_shader_parameter("lane", 1.0); omen_mat.set_shader_parameter("size", l); omen_mat.set_shader_parameter("life", clampf(k, 0, 1)); omen_mat.set_shader_parameter("set_", float(locked))

func take(n: int, dir: Vector3, at: Vector3) -> void:
	if state == S.BUSH: world.stir(self)
	var hard := open() and not felled; var fast := state == S.ROLL; chip(dir, at, hard, 0.0 if fast else TUNE.push); if fast: road = (road + dir * TUNE.bend).normalized()
	if state == S.RISE: shove *= 0.4
	hurt(n * (2 if hard else 1), dir * 6.5); reel(dir, FULL)
## Dashed through while it stands: on its back.
func bumped(dir: Vector3) -> void:
	if state in [S.BUSH, S.ROLL, S.DIZZY, S.OVER, S.DEAD] or state == S.RISE and t < 0.25: return
	topple(dir); flash = 0.8; Fx.hitstop(50); Fx.shake(0.18); Fx.strike(global_position + Vector3.UP * 0.5, dir, 0.9, Color("#ffe2ad"), 0.14); world.hud.mark(true); hurt(2.0, dir * 7.0)
func topple(dir: Vector3) -> bool:
	if state == S.ROLL: return false
	road = dir; dizzy(); felled = true; limp = 2.2; shove = dir * 4.2; pushed = dir; nudged = 0.6; return true
## Struck, it curls up out of habit: the best thing in the room to throw. It goes from one to the next.
func flight() -> Array: return [19.0, 2]
func thrown() -> void: j.Round.visible = true; j.Body.visible = false; j.Bush.visible = false; model.position = Vector3.ZERO
func comes_down() -> void: j.Round.visible = false; j.Body.visible = true
func tumble(d: float) -> void: spin += 46.0 * d; model.rotation = Vector3(0, atan2(husk.dir.x, husk.dir.z), 0); var w: Node3D = j.Round; w.rotation = Vector3(spin, 0, 0); w.scale = Vector3.ONE; w.position.y = 0.55 + 0.16 * absf(sin(husk.t * 13.0))
func rebound(f: Small) -> void:
	if husk.turns < 1 and husk.hit.size() > 3: crash(); return
	var next: Small = null; var l := 7.5
	for o: Creature in world.foes:
		if o is Small and not o in husk.hit and o.stands() and (o as Small).up() and o.global_position.distance_to(global_position) < l and world.clear(global_position, o.global_position): l = o.global_position.distance_to(global_position); next = o as Small
	var v: Vector3 = next.global_position - global_position if next else (husk.dir as Vector3).bounce((global_position - f.global_position).normalized()); v.y = 0; husk.dir = v.normalized(); husk.left = maxf(husk.left * 0.8, 5.0)
func tip_over() -> void: go(S.OVER); uncurl(); super()
func ended() -> void: uncurl(); go(S.DEAD)

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	if not fade(d): return
	if state == S.BUSH:            # two eyes, open for a while, then not
		j.Tell.visible = not bait and fmod(Air.t + group * 1.3, 4.2) < 2.6 and fmod(Air.t, 1.9) > 0.12; j.Bush.rotation.x = 0.03 * sin(Air.t * 1.3 + group); return
	var round_ := state == S.ROLL or state == S.COIL and t > 0.16; j.Round.visible = round_; j.Body.visible = not round_
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-(30.0 if round_ else 13.0) * d)); var at: Vector3
	if round_:
		if state == S.COIL: spin_v = 34.0 * smoothstep(0.16, TUNE.coil, t)
		spin += spin_v * d; var w: Node3D = j.Round; w.rotation = Vector3(spin, 0, 0); w.scale = springy() if state == S.COIL else Vector3.ONE * (1.0 + 0.10 * squash); w.position.y = 0.50 + (0.05 * absf(sin(ran * 2.6)) if state == S.ROLL else 0.03 * sin(t * 50.0))
		var cam := get_viewport().get_camera_3d(); at = w.global_position + (cam.global_basis.z * 0.55 if cam else Vector3.ZERO)
	else: shape_(d); at = (j.Light as Node3D).global_position
	var sick := 1.0 - 0.45 * float(state == S.DIZZY); glow_at(at, (0.50 + 0.20 * flare + 0.02 * sin(Air.t * 11.0)) * sick, (1.3 + 0.5 * flare) * sick)

func shape_(d: float) -> void:
	var spd := velocity.length() if state == S.TROT else 0.0; stride += spd * d * 4.2; var s := sin(stride); var go_ := clampf(spd / 2.0, 0.0, 1.0); var b: Node3D = j.Body; var tip := Vector2(3.0 * sin(Air.t * 2.2 + group), 0.0); var tall := 0.46; var nod := Vector3(4.0 * sin(Air.t * 1.7), 14.0 * sin(Air.t * 0.9 + group), 0); var gape := 6.0
	match state:
		S.RISE: var k := 1.0 - smoothstep(0.1, 0.6, t); tall = 0.46 + 0.10 * k; tip = Vector2(-16.0 * k, 9.0 * sin(t * 42.0) * k); gape = 34.0 * k; nod = Vector3(-24.0 * k, 0, 0)
		S.TROT: tip = Vector2(6.0, 5.0 * s); nod = Vector3(6.0, 0, 0)
		S.COIL: tall = 0.36; tip = Vector2(24.0, 0); nod = Vector3(40, 0, 0)
		S.DIZZY: var k := 1.0 - smoothstep(0.80, 1.0, t / limp); tall = 0.46 - 0.10 * k; tip = Vector2(0.0, 168.0 * k); nod = Vector3(-20.0 * k + 10.0 * sin(t * 6.0) * k, 24.0 * sin(t * 5.0) * k, 0); gape = 26.0 * k
		S.OVER: tip = Vector2(-300.0 * t, 60.0 * t)
	high = lerpf(high, tall, 1.0 - exp(-16.0 * d)); tilt = tilt.lerp(tip, 1.0 - exp(-14.0 * d)); b.position.y = high + 0.05 * absf(s) * go_; b.rotation = Vector3(deg_to_rad(tilt.x), 0, deg_to_rad(tilt.y)); b.scale = springy(); (j.Skull as Node3D).rotation = Vector3(deg_to_rad(nod.x), deg_to_rad(nod.y), 0); (j.Jaw as Node3D).rotation.x = deg_to_rad(gape)
	var kick := float(state in [S.DIZZY, S.OVER]); for i in 4: var g: Node3D = j[["LegFR", "LegBL", "LegFL", "LegBR"][i]]; g.rotation.x = lerpf(0.75 * go_ * (s if i < 2 else -s), 0.8 * sin(t * 17.0 + i * 1.7), kick)
