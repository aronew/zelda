class_name Wick extends Small
## The Wick: a cage of twigs on three stilts with one stolen light in it. It lies under a heap of leaves until you are close.
## It has one attack: it plants its feet, swallows its light, and spits three shots. The first goes where you are, the next two where you are going, so walking on is wrong and turning or dashing in is right. Then it is spent.
## It stands on stilts: dash through it and it falls over; shoot it near an edge and it goes over that.
enum S { HEAP, RISE, HOLD, SCUTTLE, SWELL, SPIT, SPENT, KNOCKED, OVER, DEAD }
const FULL := 12.0                 # one cut, always
const TUNE := {
	"wake": 3.5, "rise": 0.75, "first": 0.40,
	"hold": [0.18, 0.42], "far": 5.6, "pace": 6.4, "leg": 0.62, "shy": 2.1, "shy_rest": 2.6,
	"swell": 0.66, "lock": 0.10, "shots": 3, "gap": 0.17, "speed": 7.8, "lead": [0.0, 0.55, 1.0], "spent": 0.95, "again": [0.45, 1.05],
	"knocked": 2.2, "push": 3.1 }
const BIG := 1.25                 # how much larger than it was modelled; heights below are the model's own
const THIGH := 0.42
const SHIN := 1.04
const FEET := [0.62, 2 * PI / 3 + 0.62, 4 * PI / 3 + 0.62]           # round the body, from the front

var state := S.HEAP
var spat := 0                      # shots of this breath already out
var shy_t := 0.0
var aim := Vector3(0, 0, 1)
var high := 0.12                   # height of the body, and where it is going
var high_v := 0.0
var lean := Vector2.ZERO           # pitch and roll of the body
var foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var step := [1.0, 1.0, 1.0]        # 1 stands, less is in the air
var look := Vector3.ZERO           # the head jumps from pose to pose, like a bird's
var look_to := Vector3.ZERO
var look_t := 0.0

func setup(w: Node3D, at: Vector3, group_: int, bait_ := false) -> void:
	settle(w, at, group_, bait_, "wick", ["Body", "Light", "Mantle", "Neck", "Skull", "Mouth", "Beak", "Leg0", "Leg1", "Leg2", "Shin0", "Shin1", "Shin2", "Heap", "Tell"], 0.32, 1.3); hp = FULL; girth = 0.48; model.scale = Vector3.ONE * BIG
	j.Body.visible = false; j.Tell.visible = not bait; j.Heap.rotation.y = randf() * TAU; j.Heap.scale = Vector3.ONE * randf_range(0.92, 1.12)
	parts = [j.Skull, j.Leg0, j.Leg1, j.Leg2, j.Mantle, j.Body]; for q in [["Skull", 0.12], ["Mantle", 0.12], ["Body", 0.18], ["Leg0", 0.06], ["Leg1", 0.06], ["Leg2", 0.06]]: j[q[0]].set_meta("lies", q[1])

func go(s: S) -> void: state = s; t = 0.0
func stands() -> bool: return not dead and not bait and not over_edge
func open() -> bool: return state in [S.SPENT, S.KNOCKED]
func busy() -> bool: return state in [S.SWELL, S.SPIT]
func named() -> String: return S.keys()[state].to_lower()

# ------------------------------------------------------------------ what it does
func tick(d: float) -> void:
	t += d; rest_t -= d; shy_t -= d; shove = shove.move_toward(Vector3.ZERO, 15.0 * d); var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.HEAP:
			if bait and l < 0.85: burst_heap(false); go(S.DEAD); dead = true; visible = false
			else: nap(d, l, TUNE.wake)
			return
		S.RISE:
			turn_to(v, 6.0, d)
			if t > TUNE.rise: go(S.HOLD); wait = 0.25; rest_t = TUNE.first
		S.HOLD:
			turn_to(v, 9.0, d)
			if l < TUNE.shy and shy_t < 0.0: shy_t = TUNE.shy_rest; away(v)
			elif rest_t < 0.0 and l < 10.5 and world.may_act() and sees(): go(S.SWELL); spat = 0; Sfx.play("wswell", -5, 0.10)
			elif t > wait: around()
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
			if t > TUNE.knocked: felled = false; go(S.HOLD); wait = 0.1; rest_t = maxf(rest_t, 0.7); high_v = 5.0; plant(0.4)
		S.OVER: falling(d); return
		S.DEAD: return
	walk_on(walk, d)

func rise() -> void:
	if state != S.HEAP or dead: return
	asleep = false; go(S.RISE); collision_layer = 4; burst_heap(true); high = 0.10; high_v = 4.4; j.Body.visible = true; wisp.visible = true; pool.visible = true; flare = 1.6; plant(0.62)
func burst_heap(live: bool) -> void:
	j.Heap.visible = false; j.Tell.visible = false; Sfx.play("wburst", -2 if live else -7, 0.08); get_tree().call_group("litter", "gust", global_position, 2.6, 4.0)
	for i in 3: Fx.burst(global_position + Vector3.UP * 0.25, [Color("#5c2e2d"), Color("#74383a"), Color("#8a4a35")][i], 16 if live else 9, 6.0 if live else 3.6, 0.10, Vector3.UP, 62.0, 7.5, 1.1)

## It never goes far: a quick scuttle to a better place, a halt, a look. The halts are for you.
func around() -> void:
	goal = better(TUNE.far, 1.0, 3.2); go(S.SCUTTLE)
	if goal == global_position: go(S.HOLD); wait = 0.3
func away(v: Vector3) -> void:
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var q: Vector3 = global_position - v.normalized().rotated(Vector3.UP, a) * 2.9; if world.ground(q) > 0.6 and world.empty(q) and world.clear(global_position, q): goal = q; go(S.SCUTTLE); high_v = 2.6; Fx.dust(global_position, 6, 2.4); Sfx.play("wtick1", -3); return

func spit(lead: float) -> void:
	var p: Vector3 = world.me.global_position; var way: Vector3 = p + world.me.velocity * lead * (p.distance_to(global_position) / TUNE.speed) * 0.8 - global_position; way.y = 0; way = aim.slerp(way.normalized(), 1.0) if aim.angle_to(way) < 0.9 else aim.rotated(Vector3.UP, 0.9 * signf(aim.cross(way).y))
	facing = way; world.bolts.add(global_position + way * 0.6, way * TUNE.speed, Bolts.ITS, 0.17, 2.4, 1.35); squash = 0.7; high_v -= 1.2; Sfx.play("wspit", -4, 0.08); Fx.strike(global_position + way * 0.75 + Vector3.UP * 1.3, way, 0.55, Color("#8fe4ff"), 0.10)

# ------------------------------------------------------------------ what is done to it
func take(n: int, dir: Vector3, at: Vector3) -> void:
	if state == S.HEAP: world.stir(self)
	var hard := open() and not felled; lean += Vector2(-9.0, randf_range(-7, 7)); chip(dir, at, hard, TUNE.push); if state == S.RISE: shove *= 0.4
	hurt(n * (2 if hard else 1), dir * 6.5); reel(dir, FULL)

## Stilts. You went right through it.
func bumped(dir: Vector3) -> void:
	if state in [S.HEAP, S.KNOCKED, S.OVER, S.DEAD] or state == S.RISE and t < 0.25: return
	topple(dir); flash = 0.8; squash = 1.0; Sfx.play("wknock", 0, 0.08); Fx.dust(global_position, 10, 3.0); Fx.hitstop(50); Fx.shake(0.18); Fx.strike(global_position + Vector3.UP * 0.6, dir, 0.9, Color("#ffe2ad"), 0.14); world.hud.mark(true); hurt(2.0, dir * 7.0)

func topple(dir: Vector3) -> bool: felled = true; go(S.KNOCKED); shove = dir * 4.2; nudged = 0.6; pushed = dir; squash = 1.0; return true
func tip_over() -> void: go(S.OVER); super()
func ended() -> void: go(S.DEAD)

# ------------------------------------------------------------------ the picture
func plant(out: float) -> void: for k in 3: foot[k] = global_position + spread(k, out); step[k] = 1.0
func spread(k: int, out: float) -> Vector3: return Vector3(0, 0, out * BIG).rotated(Vector3.UP, model.rotation.y + FEET[k])

func _process(d: float) -> void:
	if not fade(d): return
	if state == S.HEAP:            # it breathes. Leaves that are only leaves do not
		if not bait: j.Heap.scale.y = 1.0 + 0.035 * sin(Air.t * 2.1 + group); j.Tell.visible = fmod(Air.t + group * 1.7, 5.0) < 3.8
		return
	body(d); legs(d); head(d)
	var sick := 1.0 - 0.62 * float(state == S.SPENT) * smoothstep(0.0, 0.15, t); var rise_ := smoothstep(0.25, 0.9, t / TUNE.swell) if state == S.SWELL else 1.0 if state == S.SPIT else 0.0
	glow_at((j.Light as Node3D).global_position.lerp((j.Mouth as Node3D).global_position, rise_), (0.50 + 0.20 * flare + 0.02 * sin(Air.t * 11.0)) * sick, (1.25 + 0.6 * flare) * sick)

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
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-16.0 * d)); var b: Node3D = j.Body; b.position.y = high; b.rotation = Vector3(deg_to_rad(lean.x), 0, deg_to_rad(lean.y)); b.scale = springy()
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
		var b: Node3D = j.Body; reach(leg, shin, b.global_transform.affine_inverse() * foot[k] - leg.position, THIGH, SHIN)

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
