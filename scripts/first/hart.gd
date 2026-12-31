class_name Hart extends Creature
## The Hart. A stag that walks upright and passes for a dead tree until it turns its head.
## Three attacks, and each punishes one habit: the cast (walking on without looking), the leap (standing where you are), the charge (thinking distance is safety).
## Each can be dashed through, and the charge can be spent on a pillar or on the edge. The eight lights in its crown are its strength.
enum S { SLEEP, WAKE, PACE, CAST, CROUCH, ALOFT, LANDED, PAW, CHARGE, SKID, STUCK, TEETER, REEL, OVER, DEAD }
const FULL := 120.0                # eight lights of fifteen
const LIGHTS := 8
const TUNE := {
	"rest": [0.80, 1.20], "rest_low": [0.45, 0.75], "pace": 2.5, "near": 5.6,
	"cast": 0.72, "again": 0.42, "cast_rest": 0.55, "cast_speed": 7.4,
	"crouch": 0.48, "air": 0.78, "land_rest": 0.70, "ring": 10, "ring_speeds": [6.8, 4.3],
	"paw": 0.92, "lock": 0.70, "charge": 15.5, "reach": 15.0, "skid": 0.55, "stuck": 2.4, "teeter": 1.7, "reel": 0.60,
	"fall": 30.0, "gone": 1.15 }
signal woke
signal fell_dead

var state := S.SLEEP
var t := 0.0
var facing := Vector3(0, 0, -1)
var home := Vector3.ZERO
var last := -1                     # the attack before: never the same one twice running
var wait := 1.0
var done := 0                      # steps of the present attack already taken
var volleys := 2
var hops := 1
var spot := Vector3.ZERO           # where a leap comes down
var road := Vector3.FORWARD        # the line of a charge
var ran := 0.0
var trail := 0.0
var jam := 0.0
var side := 1.0
var shove := Vector3.ZERO
var tipping := 0
var sink := 0.0
var high := 0.0
var watching := false              # only looks on, from out in the mist
var angry := false                 # climbed back out of the mist
var omen: MeshInstance3D
var omen_mat: ShaderMaterial
var model: Node3D
var joints := {}
var rest := {}
var want := {}
var mats: Array[ShaderMaterial] = []
var wisps: Array[MeshInstance3D] = []
var flare: Array[float] = []       # how large each light burns above its usual size
var lit := 0
var cold: OmniLight3D
var flash := 0.0
var squash := 0.0
var stride := 0.0
var last_step := 0
var times := {"cast": 0, "leap": 0, "charge": 0, "stuck": 0, "teeter": 0, "over": 0}

func setup(w: Node3D, at: Vector3) -> void:
	world = w; home = at; girth = 0.55; collision_layer = 4; collision_mask = 1; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; add_to_group("beasts")
	var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.46; cap.height = 2.2; c.shape = cap; c.position.y = 1.1; add_child(c)
	model = load("res://assets/models/hart.glb").instantiate(); add_child(model)
	for n in ["Hips", "Chest", "Neck", "Head", "Jaw", "Crown", "ArmR", "ArmL", "ForeR", "ForeL", "ThighR", "ThighL", "ShinR", "ShinL"]: joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO; rest[n] = joints[n].position
	mats = Fx.own_materials(model, 0.50); for m in mats: m.set_shader_parameter("flash_color", Color(1.6, 1.55, 1.45))          # struck he is white too, only not for so long
	var sh: Shader = load("res://shaders/wisp.gdshader")
	for i in LIGHTS:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 1.0); q.center_offset = Vector3(0, 0.40, 0); m.mesh = q; var s := ShaderMaterial.new(); s.shader = sh; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true
		add_child(m); m.set_instance_shader_parameter("seed_", float(i)); m.set_meta("tip", model.find_child("Tip%d" % i, true, false)); wisps.append(m); flare.append(0.0); m.visible = false
	cold = OmniLight3D.new(); cold.light_color = Color("#7fd4f2"); cold.light_specular = 0.0; cold.omni_range = 6.0; cold.omni_attenuation = 1.0; cold.light_energy = 0.0; add_child(cold); cold.position = Vector3(0, 3.0, 0.4)
	omen = MeshInstance3D.new(); var om := PlaneMesh.new(); om.size = Vector2(2, 2); omen.mesh = om; omen_mat = ShaderMaterial.new(); omen_mat.shader = load("res://shaders/omen.gdshader"); omen.material_override = omen_mat; omen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; omen.top_level = true; add_child(omen); omen.visible = false
	reset(true)

func reset(asleep_: bool) -> void:
	hp = FULL; dead = false; asleep = asleep_; angry = false; last = -1; shove = Vector3.ZERO; sink = 0.0; high = 0.0; tipping = 0; velocity = Vector3.ZERO; omen.visible = false; model.visible = true; lit = 0; flash = 0.0; squash = 0.0; collision_layer = 4
	global_position = home; facing = Vector3(-0.25, 0, -1).normalized() if asleep else Vector3(0, 0, 1); model.rotation = Vector3(0, atan2(facing.x, facing.z), 0); model.scale = Vector3.ONE; side = -1.0 if randf() < 0.5 else 1.0
	for i in LIGHTS: flare[i] = 0.0
	for k in times: times[k] = 0
	go(S.SLEEP if asleep else S.PACE); wait = 1.0
	if not asleep: lit = LIGHTS

func go(s: S) -> void: state = s; t = 0.0; done = 0
func low() -> bool: return hp <= FULL * 0.5
func stands() -> bool: return not dead and state not in [S.ALOFT, S.OVER]
func open() -> bool: return state in [S.STUCK, S.TEETER]
func doing() -> String:
	if state in [S.PAW, S.CHARGE, S.SKID, S.STUCK]: return "charge"
	if state in [S.CROUCH, S.ALOFT, S.LANDED]: return "leap"
	return "cast" if last == 0 else "leap" if last == 1 else "charge"
func to_me() -> Vector3: var v: Vector3 = world.me.global_position - global_position; v.y = 0; return v
func turn_to(v: Vector3, rate: float, d: float) -> void: if v.length() > 0.05: facing = Fx.turn(facing, v, 1.0 - exp(-rate * d))

# ------------------------------------------------------------------ what it does
func tick(d: float) -> void:
	t += d; shove = shove.move_toward(Vector3.ZERO, 16.0 * d); var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.SLEEP: pass
		S.WAKE:
			if t > 0.55: turn_to(v, 3.2, d)
			var n := clampi(int((t - 0.75) / 0.10), 0, LIGHTS)
			if n > lit: lit = n; flare[n - 1] = 1.6; Sfx.play("kindle", -8, 0.12)
			if t > 0.95 and done == 0: done = 1; Sfx.play("waken", 2, 0.02); Fx.shake(0.45); Air.shock(global_position, 1.2); Air.gust(1.0)
			if t > 2.3: lit = LIGHTS; go(S.PACE); wait = 0.25; woke.emit()
		S.PACE:
			turn_to(v, 7.0, d); var across := Vector3(-v.z, 0, v.x).normalized() * side; var off := clampf((l - TUNE.near) * 0.55, -1.0, 1.0)
			walk = (across * 0.8 + v.normalized() * off).limit_length(1.0) * TUNE.pace * (1.25 if low() else 1.0)
			if world.over: walk = v.normalized() * 1.5 * clampf(l - 1.7, 0.0, 1.0)                       # it comes to look at what is left of you
			if world.ground(global_position + walk.normalized() * 1.1) < 0.35 or is_on_wall() and randf() < 4.0 * d: side = -side; walk *= 0.2
			if t > wait and not world.me.frozen: choose(l)
		S.CAST: cast(v, d)
		S.CROUCH:
			turn_to(v, 9.0, d)
			if t > TUNE.crouch * (0.7 if done_hops() else 1.0): leap_up()
		S.ALOFT:
			if t < 0.30: spot = safe_spot(world.me.global_position + world.me.velocity * 0.22)
			show_omen(spot, 1.65, t / TUNE.air); var k := clampf(t / TUNE.air, 0.0, 1.0); high = sin(PI * minf(k, 1.0)) * 5.5
			if not angry or t > 0.05: global_position = global_position.lerp(spot, 1.0 - exp(-7.0 * d))
			if k >= 1.0: come_down()
		S.LANDED:
			if t > TUNE.land_rest * (0.35 if hops > 0 else 1.0):
				if hops > 0: go(S.CROUCH)
				else: breathe()
		S.PAW:
			if t < TUNE.lock: turn_to(v, 10.0, d); road = facing
			var need: Array = [0.16, 0.46]
			if done < 2 and t > need[done]: done += 1; Sfx.play("paw", -3, 0.06); Fx.dust(global_position + facing * 0.7, 10, 3.0); Fx.shake(0.10)
			if done == 2 and t > TUNE.lock: done = 3; Sfx.play("bellow", 0, 0.05); for i in LIGHTS: flare[i] = 1.1
			show_road(t / TUNE.paw, t > TUNE.lock)
			if t > TUNE.paw: omen.visible = false; go(S.CHARGE); ran = 0.0; trail = 0.0; jam = 0.0; Fx.dust(global_position, 14, 4.0)
		S.CHARGE: charge(d); return
		S.SKID:
			walk = road * 7.0 * maxf(0.0, 1.0 - t / 0.3)
			if t > TUNE.skid: breathe()
		S.STUCK:
			if t > TUNE.stuck: shove = -road * 6.0; Sfx.play("paw", 0); Fx.dust(global_position + road * 0.9, 12, 3.0); go(S.REEL)
		S.TEETER:
			if t > TUNE.teeter: shove = -road * 4.0; go(S.REEL)
		S.REEL:
			if t > TUNE.reel: breathe()
		S.OVER:
			sink += 22.0 * d; global_position += (shove + Vector3.DOWN * sink) * d; high = 0.0
			if done == 0 and t > 0.55: done = 1; hurt_by(TUNE.fall)
			if t > TUNE.gone:
				if hp <= 0.0: finish()
				else: rise()
			return
		S.DEAD: velocity = shove; move_and_slide(); global_position = world.keep(global_position, 0.6); global_position.y = 0; return
	if state == S.ALOFT: return
	velocity = walk + shove; velocity.y = 0; move_and_slide(); global_position.y = 0; var g: float = world.ground(global_position)
	if g < 0.42:
		if shove.length() > 1.5 and g < -0.05 and state != S.PACE: over(shove)                      # knocked off the stone
		elif shove.length() < 1.5 or state == S.PACE: if state != S.TEETER: global_position = world.keep(global_position, 0.42)

func breathe() -> void: var r: Array = TUNE.rest_low if low() else TUNE.rest; go(S.PACE); wait = randf_range(r[0], r[1]); if randf() < 0.4: side = -side
func done_hops() -> bool: return last == 1 and hops < (2 if low() else 1)

func choose(l: float) -> void:
	var weight := [1.0, 1.0, 1.0]
	if l > 7.5: weight = [0.6, 1.3, 1.5]
	if l < 3.2: weight = [0.7, 1.6, 0.7]
	if last >= 0: weight[last] = 0.0
	var pick := 0
	if last >= 0:
		var r: float = randf() * (weight[0] + weight[1] + weight[2]); while pick < 2 and r > weight[pick]: r -= weight[pick]; pick += 1
		if weight[pick] == 0.0: pick = (pick + 1) % 3
	last = pick
	match pick:                       # the first move is always the cast, so that every fight opens with the same sentence
		0: go(S.CAST); volleys = 3 if low() else 2; times.cast += 1
		1: go(S.CROUCH); hops = 2 if low() else 1; times.leap += 1
		2: go(S.PAW); road = facing; times.charge += 1

## The crown takes light, one bough after another; as many lights flare as shots will come. Then the second hand fills the holes of the first.
const FANS := [[-19.0, 0.0, 19.0], [-28.5, -9.5, 9.5, 28.5], [-38.0, -19.0, 0.0, 19.0, 38.0]]
func cast(v: Vector3, d: float) -> void:
	var tell: float = TUNE.cast; if t < tell - 0.08: turn_to(v, 6.0, d)
	for i in 3: if t > 0.16 + 0.15 * i and done == i: done = i + 1; flare[(i * 3 + 1) % LIGHTS] = 2.4; Sfx.play("kindle", -5 + i, 0.03)
	for n in volleys:
		if done == 3 + n and t > tell + TUNE.again * n:
			done += 1; if n == 0: road = facing
			loose(road, FANS[n], TUNE.cast_speed)
	if t > tell + TUNE.again * (volleys - 1) + TUNE.cast_rest: breathe()

func loose(dir: Vector3, fan: Array, speed: float) -> void:
	Sfx.play("loose", -2, 0.05); squash = 0.5; var at := global_position + dir * 0.75
	for a: float in fan: var w: Vector3 = dir.rotated(Vector3.UP, deg_to_rad(a)); world.bolts.add(at + w * 0.3, w * speed, Bolts.ITS, 0.18, 3.4, 2.3)
	Fx.strike(at + Vector3.UP * 2.2, dir, 0.9, Color("#8fe4ff"), 0.14)

func leap_up() -> void:
	hops -= 1; spot = safe_spot(world.me.global_position); go(S.ALOFT); collision_layer = 0; Sfx.play("leap", -1, 0.05); Fx.dust(global_position, 14, 3.6); Air.shock(global_position, 0.6)
## Somewhere it can stand, as near as possible to where you are.
func safe_spot(p: Vector3) -> Vector3:
	p.y = 0; p = world.keep(p, 0.75)
	for r in [0.0, 0.7, 1.4, 2.1]:
		for i in 8: var q: Vector3 = p + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / 8.0); if world.ground(q) > 0.6 and world.empty(q): return q
	return home
func come_down() -> void:
	high = 0.0; angry = false; omen.visible = false; collision_layer = 4; go(S.LANDED); squash = 1.0; Sfx.play("alight", 1, 0.04); Fx.shake(0.55); Fx.dust(global_position, 20, 5.0); Air.shock(global_position, 1.0)
	var n: int = TUNE.ring; var turn := randf() * TAU
	for k in TUNE.ring_speeds.size():
		for i in n: var w: Vector3 = Vector3(0, 0, 1).rotated(Vector3.UP, turn + (i + 0.5 * k) * TAU / n); world.bolts.add(global_position + w * 0.6, w * TUNE.ring_speeds[k], Bolts.ITS, 0.17, 2.6, 0.72)
	if to_me().length() < 1.45: world.me.take_hit(global_position, 1, 8.0)

## It cannot steer and it cannot stop.
func charge(d: float) -> void:
	facing = road; var was := global_position; velocity = road * TUNE.charge * minf(1.0, 0.35 + t * 5.0); var ahead := global_position + road * 0.95
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, ahead + Vector3.UP * 0.6, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() and jam > 0.08: hit = {"position": ahead}      # its shoulder caught what its nose missed
	if hit:
		go(S.STUCK); times.stuck += 1; velocity = Vector3.ZERO; squash = 1.0; Sfx.play("crash", 3, 0.04); Fx.shake(0.9); Fx.kick(road, 0.4); Fx.hitstop(70); var p: Vector3 = hit.position; Fx.burst(p + Vector3.UP * 0.8, Color("#8f8468"), 18, 6.0, 0.08, -road, 70.0, 12.0, 0.6); Fx.dust(p, 16, 4.0); Fx.strike(p + Vector3.UP * 1.0, -road, 1.7); Air.shock(p, 1.0); world.crumbs(p); return
	if world.ground(global_position + road * 0.42) < 0.10:
		go(S.TEETER); times.teeter += 1; tipping = 0; velocity = Vector3.ZERO; Sfx.play("scrabble", 0, 0.04); Fx.dust(global_position + road * 0.4, 14, 3.0); return
	move_and_slide(); global_position.y = 0; var step := global_position.distance_to(was); ran += step; trail += step; jam = jam + d if step < TUNE.charge * d * 0.4 and t > 0.12 else 0.0
	if low() and trail > 1.7:                                   # wounded, it sheds light as it runs
		trail = 0.0; for s: float in [-1.0, 1.0]: var w: Vector3 = Vector3(-road.z, 0, road.x) * s; world.bolts.add(global_position + w * 0.5, w * 3.0, Bolts.ITS, 0.17, 2.6)
	var me: Hunter = world.me; var c := Geometry3D.get_closest_point_to_segment(me.global_position, was, global_position + road * 0.5); var l := Vector2(me.global_position.x - c.x, me.global_position.z - c.z).length()
	if l < 1.35 and me.mode == Hunter.M.DASH and me.t < 0.30: me.slip()
	elif l < 0.88: me.take_hit(global_position - road, 1, 9.0)
	if ran > TUNE.reach: go(S.SKID)

func show_omen(p: Vector3, r: float, k: float) -> void:
	omen.visible = true; omen.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(p.x, 0.06, p.z)); omen_mat.set_shader_parameter("lane", 0.0); omen_mat.set_shader_parameter("life", clampf(k, 0, 1)); omen_mat.set_shader_parameter("set_", 0.0)
func show_road(k: float, locked: bool) -> void:
	var l := 1.0                       # it ends where the charge will: at the stone, or at the edge
	while l < 12.0 and world.ground(global_position + road * l) > 0.05 and (l < 1.2 or world.empty(global_position + road * l)): l += 0.5
	omen.visible = true; omen.global_transform = Transform3D(Basis(Vector3.UP, atan2(road.x, road.z)) * Basis.from_scale(Vector3(0.95, 1, l * 0.5)), global_position + road * (l * 0.5 + 0.5) + Vector3.UP * 0.06)
	omen_mat.set_shader_parameter("lane", 1.0); omen_mat.set_shader_parameter("size", l); omen_mat.set_shader_parameter("life", clampf(k, 0, 1)); omen_mat.set_shader_parameter("set_", float(locked))

# ------------------------------------------------------------------ what is done to it
## Its hide is thick: a tap does about what a spark of the old lantern did, so that the fight is as long as it was. It does not stop for one either, only for the long cut.
const HIDE := {"tap": 0.18, "great": 0.26, "back": 0.5}
func can_be_struck() -> bool: return stands() and not watching
func shows() -> bool: return stands() and not watching
func take(_n: int, dir: Vector3, at: Vector3) -> void:
	if watching: return
	if state == S.SLEEP: world.rouse()
	bitten(HIDE.back, dir, at)
func blow(dir: Vector3, _on: Vector3, n: float, great: bool) -> bool:
	if state == S.SLEEP: world.rouse()
	bitten(n * (HIDE.great if great else HIDE.tap), dir, global_position + Vector3.UP * 1.1 - dir * 0.4); Fx.blood.hit(global_position + Vector3.UP * 1.1, dir, 1.1 if great else 0.6); return false
func bitten(n: float, dir: Vector3, at: Vector3) -> void:
	var hard := open(); if state == S.TEETER: tipping += 1; if tipping >= 3 or n > 5.0: over(road * 3.0)
	hurt_by(n * (2.0 if hard else 1.0)); flash = maxf(flash, 0.75); squash = maxf(squash, 0.35); if state in [S.PACE, S.REEL, S.LANDED]: shove += dir * 0.9
	Sfx.play("chip", -6 if not hard else -2, 0.1); Fx.strike(at, dir, 0.55 if not hard else 0.85, Color("#ffe2ad"), 0.12); Fx.blood.throw(at, dir, 3, 4.5); if randf() < 0.3: Fx.blood.stain(at + dir * 0.8, 0.26, dir)
	world.hud.mark(hard)
func hour(dir: Vector3, n: int) -> void: cut(dir, mini(n, 5) * 6)

func cut(dir: Vector3, n: int) -> void:
	if not stands() or dead: return
	if state == S.SLEEP: world.rouse()
	var was := state; hurt_by(n * (2 if open() else 1)); flash = 1.3; squash = 1.0; omen.visible = false; Fx.blood.hit(global_position + Vector3.UP * 1.2, dir, 1.6); Fx.blood.stain(global_position + dir, 1.0, dir); Sfx.play("wet", -2); world.hud.mark(true)
	if hp <= 0.0: return
	if was == S.TEETER: over(road * 4.5); return
	go(S.REEL); shove = dir * 8.0; Fx.dust(global_position, 10, 3.0)

func hurt_by(n: float) -> void:
	if dead: return
	hp = maxf(0.0, hp - n); var left := ceili(hp / FULL * LIGHTS)
	while lit > left and state != S.WAKE:
		lit -= 1; var w := wisps[lit]; Fx.burst(w.global_position, Color("#8fdcf2"), 8, 2.6, 0.035, Vector3.UP, 80.0, -1.0, 0.6); Sfx.play("snuff", -5, 0.1)
	if hp <= 0.0 and state != S.OVER: finish()

func over(push: Vector3) -> void:
	go(S.OVER); times.over += 1; sink = -2.0; shove = push.limit_length(5.0); if shove.length() < 2.0: shove = road * 3.0
	collision_layer = 0; omen.visible = false; Sfx.play("plunge", 2, 0.03); Fx.shake(0.3); world.dropped()
## It is not done with you: up out of the mist, and down where you stand.
func rise() -> void: angry = true; sink = 0.0; last = 1; hops = 0; spot = safe_spot(world.me.global_position); global_position = Vector3(spot.x, 0, spot.z); go(S.ALOFT); Sfx.play("bellow", 2, 0.05)

func finish() -> void:
	if dead: return
	var fell := state == S.OVER; dead = true; hp = 0.0; lit = 0; omen.visible = false; collision_layer = 0; var dir := -to_me().normalized()
	for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]:            # it falls where it can be seen: onto open floor, not behind a pillar
		var w: Vector3 = dir.rotated(Vector3.UP, turn); var p := global_position + w * 2.2
		if world.ground(p) > 0.9 and world.empty(p) and world.empty(global_position + w * 1.3) and world.empty(p + Vector3(0, 0, 1.2)) and world.empty(p + Vector3(0, 0, 2.4)): dir = w; break
	go(S.DEAD); shove = dir * 7.0; facing = -dir
	for i in 3: Fx.burst(global_position + Vector3.UP * (0.8 + 0.7 * i), Color("#7d3b3a") if i != 1 else Color("#191517"), 22, 6.5 - i, 0.075, Vector3.UP, 80.0, 3.5, 1.6)
	if fell: model.visible = false; global_position = Vector3(global_position.x, -9, global_position.z)
	fell_dead.emit()

# ------------------------------------------------------------------ the picture
func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))
func _process(d: float) -> void:
	if not world or not joints.has("Hips"): return
	pose(d); flash = maxf(0.0, flash - d * 6.0); squash = maxf(0.0, squash - d * 6.0); for m in mats: m.set_shader_parameter("flash", minf(flash, 1.0))
	var sq := 0.18 * squash * sin(squash * 5.0 + 0.6); model.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq); model.position.y = high; model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-18.0 * d))
	var sum := 0.0
	for i in LIGHTS:
		flare[i] = maxf(0.0, flare[i] - d * 2.6); var w := wisps[i]; w.visible = i < lit and model.visible; w.global_position = (w.get_meta("tip") as Node3D).global_position; w.scale = Vector3.ONE * (0.40 + 0.34 * flare[i] + 0.03 * sin(Air.t * 9.0 + i * 2.0)); if w.visible: sum += 0.5 + 0.5 * flare[i]
	cold.light_color = Color("#ffb868") if dead else Color("#7fd4f2")               # when its lights are out, yours reaches it
	cold.light_energy = lerpf(cold.light_energy, 0.9 * smoothstep(0.3, 1.0, t) if dead else 0.16 * sum, 1.0 - exp(-(4.0 if dead else 10.0) * d)); cold.position.y = 2.6 + high

func pose(d: float) -> void:
	var now := Air.t; var spd := Vector2(velocity.x, velocity.z).length() if state in [S.PACE, S.CHARGE, S.SKID] else 0.0; var run := clampf(spd / 6.0, 0.0, 1.0); var go_ := clampf(spd / 2.0, 0.0, 1.0); var br := sin(now * 1.7); var rate := 11.0; var drop := 0.0; var tip := 0.0
	stride += spd * d * (1.55 if state != S.CHARGE else 1.15); var s := sin(stride); var c := cos(stride); var l := 34.0 * go_
	if go_ > 0.4 and int(stride / PI) != last_step: last_step = int(stride / PI); Sfx.play("paw", -20 if state == S.PACE else -9, 0.1); if state == S.CHARGE: Fx.dust(global_position, 5, 2.2); Fx.shake(0.06)
	# standing: hunched, heavy in front, never quite still
	J("Hips", 6, 6 * s * go_); J("Chest", 16 + 2 * br, -8 * s * go_); J("Neck", 14 - 2 * br, 8 * sin(now * 0.6)); J("Head", -24 + 3 * br, 6 * sin(now * 0.6)); J("Jaw", 3 + 2 * br); J("Crown", 0)
	J("ArmR", 12 + 18 * s * go_, 0, -12 + br); J("ArmL", 12 - 18 * s * go_, 0, 12 - br); J("ForeR", -26); J("ForeL", -26)
	J("ThighR", -20 - l * s, 0, -5); J("ThighL", -20 + l * s, 0, 5); J("ShinR", 32 + l * 0.7 * maxf(0, c)); J("ShinL", 32 - l * 0.7 * minf(0, c))
	if state == S.PACE and world.over: rate = 4.0; J("Chest", 34); J("Neck", 40, 6 * sin(now * 0.9)); J("Head", 6 + 3 * br, 8 * sin(now * 0.6))
	match state:
		S.SLEEP: rate = 6.0; J("Hips", 0); J("Chest", 4 + 0.6 * br); J("Neck", 30); J("Head", 18); J("Jaw", 0); J("ArmR", 4, 0, -5); J("ArmL", 4, 0, 5); J("ForeR", -4); J("ForeL", -4); J("ThighR", -4); J("ThighL", -4); J("ShinR", 6); J("ShinL", 6)
		S.WAKE:
			var k := smoothstep(0.0, 0.8, t); rate = 7.0
			if t < 0.95: J("Chest", 8); J("Neck", 30 - 34 * k, 24 * sin(t * 9.0) * (1 - k)); J("Head", 18 - 30 * k, 30 * k)
			elif t < 1.75: rate = 18.0; J("Chest", -14, 3 * sin(t * 40.0)); J("Neck", -22); J("Head", -26, 5 * sin(t * 33.0)); J("Jaw", 32); J("ArmR", -24, 0, -72); J("ArmL", -24, 0, 72); J("ForeR", -30); J("ForeL", -30)
		S.CAST:
			var up := smoothstep(0.0, 0.45, t); var out := t > TUNE.cast; rate = 15.0 if not out else 34.0
			if not out: J("Chest", 16 - 34 * up); J("Neck", 14 - 38 * up); J("Head", -24 - 6 * up, 3 * sin(t * 50.0) * up); J("ArmR", 12 - 40 * up, 0, -12 - 74 * up); J("ArmL", 12 - 40 * up, 0, 12 + 74 * up); J("ForeR", -26 - 34 * up); J("ForeL", -26 - 34 * up); J("Jaw", 16 * up)
			else:
				var k := fmod(t - TUNE.cast, TUNE.again) / TUNE.again if t < TUNE.cast + TUNE.again * volleys else 1.0; var w := 1.0 - smoothstep(0.3, 0.9, k)
				J("Chest", 16 + 26 * w); J("Neck", 14 + 24 * w); J("Head", -24 + 10 * w); J("ArmR", -60 * w, 0, -30); J("ArmL", -60 * w, 0, 30); J("ForeR", -8); J("ForeL", -8); J("Jaw", 26 * w)
		S.CROUCH: var k := smoothstep(0.0, 0.3, t); rate = 16.0; drop = 0.46 * k; J("Hips", 24 * k); J("Chest", 16 + 20 * k); J("Head", -24 - 26 * k); J("ThighR", -20 - 62 * k, 0, -14); J("ThighL", -20 - 62 * k, 0, 14); J("ShinR", 32 + 72 * k); J("ShinL", 32 + 72 * k); J("ArmR", 46 * k, 0, -40 * k); J("ArmL", 46 * k, 0, 40 * k)
		S.ALOFT:
			var k := clampf(t / TUNE.air, 0, 1); rate = 14.0
			if k < 0.5: J("Chest", -6); J("Head", -30); J("ArmR", 40, 0, -30); J("ArmL", 40, 0, 30); J("ThighR", 24); J("ThighL", 6); J("ShinR", 24); J("ShinL", 40)
			else: J("Chest", 30); J("Neck", 24); J("Head", -30); J("ArmR", -120, 0, -44); J("ArmL", -120, 0, 44); J("ThighR", -70, 0, -12); J("ThighL", -58, 0, 12); J("ShinR", 74); J("ShinL", 60)
		S.LANDED: var k := 1.0 - smoothstep(0.12, 0.6, t); rate = 26.0 if t < 0.15 else 9.0; drop = 0.52 * k; J("Hips", 20 * k); J("Chest", 16 + 14 * k); J("Neck", 14 - 8 * k); J("Head", -24 - 14 * k); J("ThighR", -20 - 66 * k, 0, -22 * k); J("ThighL", -20 - 66 * k, 0, 22 * k); J("ShinR", 32 + 76 * k); J("ShinL", 32 + 76 * k); J("ArmR", -40 * k, 0, -50 * k); J("ArmL", -40 * k, 0, 50 * k)
		S.PAW:                       # head down, one hoof tearing at the stone: once, twice, and then
			var k := smoothstep(0.0, 0.25, t); var p := sin(clampf((t - 0.05) / 0.30, 0, 1) * PI) + sin(clampf((t - 0.36) / 0.30, 0, 1) * PI); rate = 20.0; drop = 0.24 * k; J("Hips", 22 * k); J("Chest", 16 + 16 * k); J("Neck", 14 + 4 * k); J("Head", -24 + 34 * k); J("ArmR", -34 * k, 0, -34); J("ArmL", 50 * k, 0, 34); J("ForeR", -40)
			J("ThighR", -30 - 44 * p + 26 * k, 0, -6); J("ShinR", 32 + 40 * p); J("ThighL", -44 * k, 0, 8); J("ShinL", 32 + 30 * k); if t > TUNE.lock: drop += 0.08
		S.CHARGE: rate = 26.0; drop = 0.20; var g := 52.0; J("Hips", 26); J("Chest", 34, -5 * s); J("Neck", 18); J("Head", 10); J("ArmR", 58 + 12 * s, 0, -26); J("ArmL", 58 - 12 * s, 0, 26); J("ForeR", -14); J("ForeL", -14); J("ThighR", -40 - g * s, 0, -4); J("ThighL", -40 + g * s, 0, 4); J("ShinR", 46 + 40 * maxf(0, c)); J("ShinL", 46 - 40 * minf(0, c))
		S.SKID: var k := 1.0 - smoothstep(0.2, 0.5, t); rate = 16.0; J("Hips", 20 - 34 * k); J("Chest", 20 - 20 * k); J("ThighR", -20 - 40 * k); J("ThighL", -20 - 26 * k); J("ArmR", -30 * k, 0, -12 - 50 * k); J("ArmL", -30 * k, 0, 12 + 50 * k)
		S.STUCK:                     # the crown is in the stone and will not come out
			var w := sin(t * 23.0) * (0.35 + 0.65 * absf(sin(t * 2.6))); rate = 30.0; drop = 0.18; J("Hips", 26, 7 * w); J("Chest", 34, 9 * w); J("Neck", 20, 5 * w); J("Head", 14, 4 * w); J("Jaw", 14 + 10 * absf(w)); J("ArmR", -104 + 8 * w, 0, -20); J("ArmL", -104 - 8 * w, 0, 20); J("ForeR", -36); J("ForeL", -36); J("ThighR", 22 + 8 * w, 0, -8); J("ThighL", -54 - 8 * w, 0, 8); J("ShinR", 20); J("ShinL", 50)
		S.TEETER:                    # everything goes round, and it leans out further than it should
			var w := t * 15.0; rate = 26.0; tip = 16.0 + 9.0 * sin(t * 5.2); J("Hips", 8 + 8 * sin(t * 5.2)); J("Chest", -6 - 14 * sin(t * 5.2)); J("Neck", -10); J("Head", -24, 14 * sin(t * 7.0)); J("Jaw", 24); J("ArmR", rad_to_deg(-w), 0, -46); J("ArmL", rad_to_deg(-w + PI), 0, 46); J("ForeR", -10); J("ForeL", -10); J("ThighR", 10 + 18 * sin(t * 11.0), 0, -8); J("ThighL", -34); J("ShinR", 30); J("ShinL", 24)
		S.REEL: var k := 1.0 - smoothstep(0.25, 0.6, t); rate = 24.0; J("Hips", 6 - 14 * k); J("Chest", 16 - 46 * k, 22 * k); J("Neck", 14 - 34 * k); J("Head", -24 - 14 * k, -26 * k); J("Jaw", 30 * k); J("ArmR", -40 * k, 0, -12 - 62 * k); J("ArmL", -40 * k, 0, 12 + 62 * k); J("ThighR", 8 * k - 20); J("ThighL", -20 - 34 * k)
		S.OVER: rate = 18.0; tip = minf(t * 150.0, 160.0); J("ArmR", -130 + 40 * sin(t * 22.0), 0, -50); J("ArmL", -130 - 40 * sin(t * 22.0), 0, 50); J("ThighR", -50 * sin(t * 15.0)); J("ThighL", 50 * sin(t * 15.0)); J("Jaw", 34); J("Neck", -20)
		S.DEAD: var k := smoothstep(0.0, 0.55, t); rate = 14.0; tip = -86.0 * k; J("Chest", -8); J("Neck", -20); J("Head", -30, 30); J("Jaw", 20); J("ArmR", -20, 0, -80); J("ArmL", -30, 0, 88); J("ForeR", -20); J("ForeL", -30); J("ThighR", -20, 0, -12); J("ThighL", -48, 0, 16); J("ShinR", 24); J("ShinL", 70)
	if watching: rate = 3.0; J("Hips", 0); J("Chest", 3 + br); J("Neck", -4, 7 * sin(now * 0.31)); J("Head", -8, 9 * sin(now * 0.31)); J("ArmR", 2, 0, -7); J("ArmL", 2, 0, 7)
	var q := 1.0 - exp(-rate * d)
	for n in want:
		var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Hips.position.y = lerpf(joints.Hips.position.y, rest.Hips.y - drop + 0.05 * absf(s) * go_, q); model.rotation.x = lerp_angle(model.rotation.x, deg_to_rad(tip), 1.0 - exp(-12.0 * d))
