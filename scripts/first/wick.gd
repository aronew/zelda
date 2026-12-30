class_name Wick extends Creature
## The Wick: a cage of twigs on three stilts with one stolen light in it. It lies under a heap of leaves until you are close.
## It has one attack: it plants its feet, swallows its light, and spits three shots. The first goes where you are, the next two where you are going, so walking on is wrong and turning or dashing in is right. Then it is spent.
## It stands on stilts: dash through it and it falls over; shoot it near an edge and it goes over that.
enum S { HEAP, RISE, HOLD, SCUTTLE, SWELL, SPIT, SPENT, KNOCKED, OVER, DEAD }
const FULL := 12.0                 # one cut, always
const TUNE := {
	"wake": 3.5, "rise": 0.75, "first": 0.40,
	"hold": [0.18, 0.42], "far": 5.6, "pace": 6.4, "leg": 0.62, "shy": 2.1, "shy_rest": 2.6,
	"swell": 0.66, "lock": 0.10, "shots": 3, "gap": 0.17, "speed": 7.8, "lead": [0.0, 0.55, 1.0], "spent": 0.95, "again": [0.45, 1.05],
	"knocked": 1.35, "push": 3.1 }
const BIG := 1.25                 # how much larger than it was modelled; heights below are the model's own
const THIGH := 0.42
const SHIN := 1.04
const FEET := [0.62, 2 * PI / 3 + 0.62, 4 * PI / 3 + 0.62]           # round the body, from the front
signal woke_up(w: Wick)
signal fell(w: Wick)

var state := S.HEAP
var t := 0.0
var group := 0
var bait := false                  # only leaves
var facing := Vector3(0, 0, 1)
var shove := Vector3.ZERO
var wait := 0.0
var spat := 0                      # shots of this breath already out
var rest_t := 1.0                  # until it may spit again
var shy_t := 0.0
var goal := Vector3.ZERO
var aim := Vector3(0, 0, 1)
var side := 1.0
var sink := 0.0
var nudged := 0.0                  # shoved a moment ago, and in which direction
var pushed := Vector3.ZERO
var delay := 0.0                   # the others of its group rise a moment later
var model: Node3D
var j := {}
var mats: Array[ShaderMaterial] = []
var wisp: MeshInstance3D
var pool: MeshInstance3D
var flare := 0.0
var flash := 0.0
var squash := 0.0
var high := 0.12                   # height of the body, and where it is going
var high_v := 0.0
var lean := Vector2.ZERO           # pitch and roll of the body
var foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var step := [1.0, 1.0, 1.0]        # 1 stands, less is in the air
var look := Vector3.ZERO           # the head jumps from pose to pose, like a bird's
var look_to := Vector3.ZERO
var look_t := 0.0
var scraps: Array[Dictionary] = []

func setup(w: Node3D, at: Vector3, group_: int, bait_ := false) -> void:
	world = w; group = group_; bait = bait_; hp = FULL; girth = 0.48; collision_layer = 0; collision_mask = 1; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; add_to_group("beasts"); global_position = at; facing = Vector3(0, 0, 1).rotated(Vector3.UP, randf_range(-0.8, 0.8)); side = -1.0 if randf() < 0.5 else 1.0
	var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.32; cap.height = 1.3; c.shape = cap; c.position.y = 0.7; add_child(c)
	model = load("res://assets/models/wick.glb").instantiate(); add_child(model)
	for n in ["Body", "Light", "Mantle", "Neck", "Skull", "Mouth", "Beak", "Leg0", "Leg1", "Leg2", "Shin0", "Shin1", "Shin2", "Heap", "Tell"]: j[n] = model.find_child(n, true, false)
	model.scale = Vector3.ONE * BIG; mats = Fx.own_materials(model, 0.50); model.rotation.y = atan2(facing.x, facing.z)
	j.Body.visible = false; j.Tell.visible = not bait; j.Heap.rotation.y = randf() * TAU; j.Heap.scale = Vector3.ONE * randf_range(0.92, 1.12)
	wisp = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 1.0); q.center_offset = Vector3(0, 0.36, 0); wisp.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/wisp.gdshader"); s.set_shader_parameter("tear", 1.0); wisp.material_override = s; wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wisp.top_level = true; add_child(wisp); wisp.set_instance_shader_parameter("seed_", randf() * 9.0); wisp.visible = false
	pool = MeshInstance3D.new(); var f := PlaneMesh.new(); f.size = Vector2(2, 2); pool.mesh = f; var g := ShaderMaterial.new(); g.shader = load("res://shaders/pool.gdshader"); pool.material_override = g; pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pool.top_level = true; add_child(pool); pool.visible = false

func go(s: S) -> void: state = s; t = 0.0
func stands() -> bool: return not dead and not bait and state != S.OVER
func shows() -> bool: return stands() and state != S.HEAP
func open() -> bool: return state in [S.SPENT, S.KNOCKED]
func doing() -> String: return "spit"
func to_me() -> Vector3: var v: Vector3 = world.me.global_position - global_position; v.y = 0; return v
func turn_to(v: Vector3, rate: float, d: float) -> void: if v.length() > 0.05: facing = Fx.turn(facing, v, 1.0 - exp(-rate * d))
func sees() -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, world.me.global_position + Vector3.UP * 0.7, 1); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ------------------------------------------------------------------ what it does
func tick(d: float) -> void:
	t += d; rest_t -= d; shy_t -= d; shove = shove.move_toward(Vector3.ZERO, 15.0 * d); var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.HEAP:
			if delay > 0.0:
				delay -= d
				if delay <= 0.0: rise()
			elif bait and l < 0.85: burst_heap(false); go(S.DEAD); dead = true; visible = false
			elif not bait and l < TUNE.wake: world.stir(self)
			return
		S.RISE:
			turn_to(v, 6.0, d)
			if t > TUNE.rise: go(S.HOLD); wait = 0.25; rest_t = TUNE.first
		S.HOLD:
			turn_to(v, 9.0, d)
			if l < TUNE.shy and shy_t < 0.0: shy_t = TUNE.shy_rest; away(v)
			elif rest_t < 0.0 and l < 10.5 and world.may_spit() and sees(): go(S.SWELL); spat = 0; Sfx.play("wswell", -5, 0.10)
			elif t > wait: around(v, l)
		S.SCUTTLE:
			var w := goal - global_position; w.y = 0; turn_to(v if w.length() < 1.0 else w, 10.0, d); walk = w.normalized() * TUNE.pace * clampf(w.length() * 2.4, 0.25, 1.0)
			if w.length() < 0.16 or t > TUNE.leg or is_on_wall(): go(S.HOLD); wait = randf_range(TUNE.hold[0], TUNE.hold[1])
		S.SWELL:
			if t < TUNE.swell - TUNE.lock: turn_to(v, 9.0, d); aim = facing
			flare = maxf(flare, 1.8 * smoothstep(0.0, TUNE.swell, t))
			if t > TUNE.swell: go(S.SPIT)
		S.SPIT:
			while spat < TUNE.shots and t > spat * TUNE.gap: spit(TUNE.lead[spat]); spat += 1
			if t > TUNE.gap * TUNE.shots + 0.10: go(S.SPENT)
		S.SPENT:
			if t > TUNE.spent: go(S.HOLD); wait = 0.1; rest_t = randf_range(TUNE.again[0], TUNE.again[1])
		S.KNOCKED:
			if t > TUNE.knocked: go(S.HOLD); wait = 0.1; rest_t = maxf(rest_t, 0.7); high_v = 5.0; plant(0.4)
		S.OVER:
			sink += 22.0 * d; global_position += (shove + Vector3.DOWN * sink) * d
			if t > 0.7: finish()
			return
		S.DEAD: return
	velocity = walk + shove; velocity.y = 0; move_and_slide(); global_position.y = 0; var g: float = world.ground(global_position)
	nudged -= d
	if g < 0.30:                    # its own feet keep off the edge; what you do to it is another matter
		if g < 0.02 and nudged > 0.0: tip_over()
		elif nudged <= 0.0: global_position = world.keep(global_position, 0.30)

func rise() -> void:
	if state != S.HEAP or dead: return
	asleep = false; go(S.RISE); collision_layer = 4; burst_heap(true); high = 0.10; high_v = 4.4; j.Body.visible = true; wisp.visible = true; pool.visible = true; flare = 1.6; plant(0.62); woke_up.emit(self)
func burst_heap(live: bool) -> void:
	j.Heap.visible = false; j.Tell.visible = false; Sfx.play("wburst", -2 if live else -7, 0.08); get_tree().call_group("litter", "gust", global_position, 2.6, 4.0)
	for i in 3: Fx.burst(global_position + Vector3.UP * 0.25, [Color("#5c2e2d"), Color("#74383a"), Color("#8a4a35")][i], 16 if live else 9, 6.0 if live else 3.6, 0.10, Vector3.UP, 62.0, 7.5, 1.1)

## It never goes far: a quick scuttle to a better place, a halt, a look. The halts are for you.
func around(v: Vector3, l: float) -> void:
	var best := -1e9; var at := global_position; if randf() < 0.3: side = -side
	for i in 12:
		var q: Vector3 = global_position + Vector3(0, 0, randf_range(1.0, 3.2)).rotated(Vector3.UP, randf() * TAU); if world.ground(q) < 0.75 or not world.empty(q) or not world.clear(global_position, q): continue
		var w: Vector3 = world.me.global_position - q; w.y = 0; var score := -absf(w.length() - TUNE.far) - 0.5 * absf(l - TUNE.far) * float(w.length() > l and l > TUNE.far)
		if w.length() < 3.0: score -= 4.0
		for f: Creature in world.foes: if f != self and f.shows(): score -= maxf(0.0, 2.8 - f.global_position.distance_to(q)) * 1.5
		score += 0.7 * signf(v.cross(q - global_position).y) * side + randf() * 0.8
		if score > best: best = score; at = q
	goal = at; go(S.SCUTTLE)
	if at == global_position: go(S.HOLD); wait = 0.3
func away(v: Vector3) -> void:
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var q: Vector3 = global_position - v.normalized().rotated(Vector3.UP, a) * 2.9; if world.ground(q) > 0.6 and world.empty(q) and world.clear(global_position, q): goal = q; go(S.SCUTTLE); high_v = 2.6; Fx.dust(global_position, 6, 2.4); Sfx.play("wtick1", -3); return

func spit(lead: float) -> void:
	var p: Vector3 = world.me.global_position; var way: Vector3 = p + world.me.velocity * lead * (p.distance_to(global_position) / TUNE.speed) * 0.8 - global_position; way.y = 0; way = aim.slerp(way.normalized(), 1.0) if aim.angle_to(way) < 0.9 else aim.rotated(Vector3.UP, 0.9 * signf(aim.cross(way).y))
	facing = way; world.bolts.add(global_position + way * 0.6, way * TUNE.speed, Bolts.ITS, 0.17, 2.4, 1.35); squash = 0.7; high_v -= 1.2; Sfx.play("wspit", -4, 0.08); Fx.strike(global_position + way * 0.75 + Vector3.UP * 1.3, way, 0.55, Color("#8fe4ff"), 0.10)

# ------------------------------------------------------------------ what is done to it
func take(n: int, dir: Vector3, at: Vector3) -> void:
	if state == S.HEAP: world.stir(self)
	var hard := open(); hp -= n * (2 if hard else 1); flash = maxf(flash, 0.8); squash = maxf(squash, 0.5); lean += Vector2(-9.0, randf_range(-7, 7)); shove = (shove + dir * TUNE.push).limit_length(4.8); if state == S.RISE: shove *= 0.4
	nudged = 0.40; pushed = dir
	Sfx.play("chip", -6 if not hard else -2, 0.12); Fx.strike(at, dir, 0.50 if not hard else 0.8, Color("#ffe2ad"), 0.12); Fx.blood.throw(at, dir, 2, 4.0); Fx.burst(at, Color("#74383a"), 2, 3.0, 0.07, dir, 50.0, 4.0, 0.7); world.hud.mark(hard)
	if hp <= 0.0: shove = dir * 6.5; finish()

func cut(dir: Vector3, n: int) -> void:
	if not stands() or dead: return
	if state == S.HEAP: rise()
	hp -= n; flash = 1.3; shove = dir * 11.0; Fx.blood.hit(global_position + Vector3.UP * 0.8, dir, 1.2); Fx.blood.stain(global_position + dir * 0.6, 0.8, dir); Sfx.play("wet", -4); world.hud.mark(true); finish()

## Stilts. You went right through it.
func bumped(dir: Vector3) -> void:
	if state in [S.HEAP, S.KNOCKED, S.OVER, S.DEAD] or state == S.RISE and t < 0.25: return
	go(S.KNOCKED); shove = dir * 4.2; nudged = 0.6; pushed = dir; flash = 0.8; squash = 1.0; Sfx.play("wknock", 0, 0.08); Fx.dust(global_position, 10, 3.0); Fx.hitstop(50); Fx.shake(0.18); Fx.strike(global_position + Vector3.UP * 0.6, dir, 0.9, Color("#ffe2ad"), 0.14); hp -= 2.0; world.hud.mark(true)
	if hp <= 0.0: shove = dir * 7.0; finish()

func tip_over() -> void: go(S.OVER); sink = -2.5; shove = pushed * 3.4; collision_layer = 0; Sfx.play("wknock", -3, 0.1); Sfx.play("plunge", -9, 0.2)

## It comes apart: that is all it was. The light it took goes back where it belongs.
func finish() -> void:
	if dead: return
	var fell_ := state == S.OVER; dead = true; hp = 0.0; collision_layer = 0; wisp.visible = false; pool.visible = false; go(S.DEAD); velocity = Vector3.ZERO
	var p := global_position + Vector3.UP * (1.0 if not fell_ else 0.0); if not fell_: Sfx.play("wbreak", 0, 0.08); Fx.shake(0.32); Fx.hitstop(70); Fx.blood.stain(global_position + shove * 0.08, 0.7, shove.normalized()); get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
	for i in 3: Fx.burst(p, [Color("#5c2e2d"), Color("#74383a"), Color("#191517")][i], 14, 5.5, 0.095, (Vector3.UP + shove.normalized() * 0.7).normalized(), 55.0, 6.0, 1.2)
	if fell_: visible = false
	else: fall_apart()
	homing(p); fell.emit(self)

func fall_apart() -> void:
	var parts: Array = [j.Skull, j.Leg0, j.Leg1, j.Leg2, j.Mantle, j.Body]
	for n: Node3D in parts:
		var at := n.global_transform; n.reparent(world, false); n.global_transform = at
		scraps.append({"n": n, "v": shove * randf_range(0.45, 1.0) + Vector3(randf_range(-2.2, 2.2), randf_range(2.6, 5.6), randf_range(-2.2, 2.2)), "s": Vector3(randf_range(-9, 9), randf_range(-7, 7), randf_range(-9, 9)), "y": {j.Skull: 0.12, j.Mantle: 0.12, j.Body: 0.18}.get(n, 0.06), "up": 0})
func sweep_up() -> void:
	for s in scraps: if is_instance_valid(s.n): s.n.queue_free()
	scraps.clear(); queue_free()

func homing(p: Vector3) -> void:
	var m := MeshInstance3D.new(); m.mesh = wisp.mesh; var s: ShaderMaterial = wisp.material_override.duplicate(); s.set_shader_parameter("warm", 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(m); m.global_position = p; m.scale = Vector3.ONE * 0.6
	var bow := Vector3(randf_range(-1.6, 1.6), randf_range(1.6, 2.6), randf_range(-1.0, 1.0)); var me: Kindler = world.me; var tw := m.create_tween(); tw.tween_interval(0.12)
	tw.tween_method(func(k: float): m.global_position = p.lerp(me.lan.global_position, k * k) + bow * sin(PI * k) * (1.0 - 0.3 * k); m.scale = Vector3.ONE * (0.6 - 0.25 * k), 0.0, 1.0, 0.70); tw.tween_callback(func(): me.gather(); m.queue_free())

# ------------------------------------------------------------------ the picture
func plant(out: float) -> void: for k in 3: foot[k] = global_position + spread(k, out); step[k] = 1.0
func spread(k: int, out: float) -> Vector3: return Vector3(0, 0, out * BIG).rotated(Vector3.UP, model.rotation.y + FEET[k])

func _process(d: float) -> void:
	if not world: return
	for s in scraps: drop(s, d)
	if dead: return
	flash = maxf(0.0, flash - d * 6.0); squash = maxf(0.0, squash - d * 6.5); flare = maxf(0.0, flare - d * 2.4); for m in mats: m.set_shader_parameter("flash", minf(flash, 1.0))
	if state == S.HEAP:            # it breathes. Leaves that are only leaves do not
		if not bait: j.Heap.scale.y = 1.0 + 0.035 * sin(Air.t * 2.1 + group); j.Tell.visible = fmod(Air.t + group * 1.7, 5.0) < 3.8
		return
	body(d); legs(d); head(d)
	var sick := 1.0 - 0.62 * float(state == S.SPENT) * smoothstep(0.0, 0.15, t); var rise_ := smoothstep(0.25, 0.9, t / TUNE.swell) if state == S.SWELL else 1.0 if state == S.SPIT else 0.0
	wisp.global_position = (j.Light as Node3D).global_position.lerp((j.Mouth as Node3D).global_position, rise_) - Vector3.UP * 0.16; wisp.scale = Vector3.ONE * (0.50 + 0.20 * flare + 0.02 * sin(Air.t * 11.0)) * sick
	var g: float = world.ground(global_position); pool.visible = g > 0.0; pool.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.25 + 0.6 * flare) * sick), Vector3(wisp.global_position.x, 0.05, wisp.global_position.z))

func body(d: float) -> void:
	var tall := 0.80; var tip := Vector2(4.0, 0.0); var k := 0.0
	match state:
		S.HOLD: tall = 0.80 + 0.02 * sin(Air.t * 3.1 + group)
		S.SCUTTLE: tall = 0.70; tip = Vector2(15.0, 0.0)
		S.SWELL: k = smoothstep(0.0, 0.35, t); tall = 0.80 + 0.17 * k; tip = Vector2(-20.0 * k + 1.5 * sin(t * 60.0) * k, 0.0)
		S.SPIT: tall = 0.70; tip = Vector2(24.0, 0.0)
		S.SPENT: k = 1.0 - smoothstep(0.75, 1.0, t / TUNE.spent); tall = 0.80 - 0.24 * k; tip = Vector2(4.0 + 16.0 * k, 5.0 * sin(t * 7.0) * k)
		S.KNOCKED: k = 1.0 - smoothstep(0.82, 1.0, t / TUNE.knocked); tall = 0.80 - 0.56 * k; tip = Vector2(-104.0 * k, 9.0 * sin(t * 17.0) * k)
		S.OVER: tall = 0.7; tip = Vector2(-60.0 - 200.0 * t, 40.0 * t)
	high_v += ((tall - high) * 190.0 - high_v * 17.0) * d; high = clampf(high + high_v * d, 0.05, 1.25); lean = lean.lerp(tip, 1.0 - exp(-(16.0 if state in [S.SPIT, S.KNOCKED] else 11.0) * d))
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-16.0 * d)); var b: Node3D = j.Body; b.position.y = high; b.rotation = Vector3(deg_to_rad(lean.x), 0, deg_to_rad(lean.y)); var sq := 0.22 * squash * sin(squash * 5.0 + 0.6); b.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
	(j.Mantle as Node3D).rotation.x = deg_to_rad(-6.0 * sin(Air.t * 2.3 + group) + (16.0 if state == S.SWELL else -10.0 * float(state == S.SPENT)))

## Three feet that stay where they stand until the body has gone too far from them. Two-bone reach in the plane of each leg.
func legs(d: float) -> void:
	var on_back := state in [S.KNOCKED, S.OVER]; var up := 0; for k in 3: up += int(step[k] < 1.0)
	var out: float = {S.SWELL: 0.74, S.SPIT: 0.74, S.SPENT: 0.70, S.RISE: 0.64}.get(state, 0.56); var fast := velocity.length()
	for k in 3:
		var leg: Node3D = j["Leg%d" % k]; var shin: Node3D = j["Shin%d" % k]
		if on_back:                # flailing
			var w := t * 19.0 + k * 2.1; leg.rotation = Vector3(-0.5 + 0.55 * sin(w), FEET[k], 0); shin.rotation = Vector3(0.7 + 0.8 * cos(w * 1.1), 0, 0); foot[k] = global_position + spread(k, 0.5); step[k] = 1.0; continue
		var home := global_position + spread(k, out) + velocity * 0.10
		if step[k] >= 1.0:
			if home.distance_to(foot[k]) > (0.24 if fast < 0.5 else 0.36) and up < 2: step[k] = 0.0; from[k] = foot[k]; up += 1
		if step[k] < 1.0:
			step[k] = minf(1.0, step[k] + d / (0.13 if fast < 1.0 else 0.085)); var u: float = step[k]; foot[k] = from[k].lerp(home, u); foot[k].y = 0.24 * sin(PI * u)
			if u >= 1.0: foot[k].y = 0.0; Sfx.play("wtick%d" % randi_range(1, 3), -17 if fast > 1.0 else -22, 0.18)
		var b: Node3D = j.Body; var v: Vector3 = b.global_transform.affine_inverse() * foot[k] - leg.position; var h := maxf(0.05, Vector2(v.x, v.z).length()); var far := clampf(sqrt(h * h + v.y * v.y), SHIN - THIGH + 0.03, SHIN + THIGH - 0.02)
		var rise_ := atan2(v.y, h) + acos(clampf((THIGH * THIGH + far * far - SHIN * SHIN) / (2.0 * THIGH * far), -1.0, 1.0)); var at := Vector2(cos(atan2(v.y, h)), sin(atan2(v.y, h))) * far - Vector2(cos(rise_), sin(rise_)) * THIGH
		leg.rotation = Vector3(-rise_, atan2(v.x, v.z), 0); shin.rotation = Vector3(rise_ - PI * 0.5 - atan2(at.y, at.x), 0, 0)

func head(d: float) -> void:
	look_t -= d; var calm := state in [S.HOLD, S.RISE, S.SCUTTLE]
	if look_t < 0.0: look_t = randf_range(0.16, 0.55); look_to = Vector3(randf_range(-10, 10), randf_range(-24, 24), randf_range(-30, 30)) if calm else Vector3.ZERO
	var to := look_to; var gape := 4.0 + 4.0 * sin(Air.t * 3.0)
	match state:
		S.SWELL: var k := smoothstep(0.0, 0.4, t); to = Vector3(-34.0 * k, 0, 3.0 * sin(t * 55.0)); gape = 10.0 * k
		S.SPIT: to = Vector3(6, 0, 0); gape = 42.0
		S.SPENT: to = Vector3(34, 8.0 * sin(t * 4.0), 14); gape = 24.0
		S.KNOCKED: to = Vector3(-30, 26.0 * sin(t * 15.0), 0); gape = 34.0
	look = look.lerp(to, 1.0 - exp(-(30.0 if calm or state == S.SPIT else 14.0) * d)); (j.Neck as Node3D).rotation = Vector3(deg_to_rad(look.x * 0.4 + 6.0), deg_to_rad(look.y * 0.5), 0); (j.Skull as Node3D).rotation = Vector3(deg_to_rad(look.x * 0.6 + 4.0), deg_to_rad(look.y * 0.5), deg_to_rad(look.z)); (j.Beak as Node3D).rotation.x = deg_to_rad(gape)

func drop(s: Dictionary, d: float) -> void:
	if s.up > 2 or not is_instance_valid(s.n): return
	var n: Node3D = s.n; s.v.y -= 19.0 * d; n.global_position += s.v * d; n.rotation += s.s * d; var g: float = world.ground(n.global_position)
	if n.global_position.y < s.y and g > 0.0:
		n.global_position.y = s.y; s.up += 1; s.v = Vector3(s.v.x * 0.45, absf(s.v.y) * 0.30, s.v.z * 0.45); s.s *= 0.4
		if s.up > 2: n.rotation.x = snappedf(n.rotation.x, PI) + randf_range(-0.2, 0.2)
	elif n.global_position.y < -7.0: s.up = 9; n.visible = false
