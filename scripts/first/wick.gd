class_name Wick extends Small
## The Wick: a cage of twigs on three stilts with one stolen light in it. Asleep it sits folded up on its own legs, the light almost out.
## It has one attack: it plants its feet, swallows its light, leans back and trembles for the better part of a second, and spits three shots one after the other. The first goes where you are, the next two a little ahead of you, so walking on is wrong and turning, dashing in or striking them back is right. Then it is spent, and that is your time.
enum S { NAP, RISE, HOLD, STROLL, SWELL, SPIT, SPENT, KNOCKED, DEAD }
const FULL := 64.0                 # one row and it answers. Rush it, and it strikes you before it is done for
const TUNE := {
	"rise": 0.90, "first": 0.35, "hold": [0.45, 0.95], "far": 5.4, "pace": 4.0, "leg": 0.95,
	"swell": 0.88, "lock": 0.14, "shots": 3, "gap": 0.22, "speed": 7.0, "lead": [0.0, 0.45, 0.90], "spent": 1.35, "again": [0.75, 1.45] }
const BIG := 1.25                 # how much larger than it was modelled; heights below are the model's own
const THIGH := 0.42
const SHIN := 1.04
const FEET := [0.62, 2 * PI / 3 + 0.62, 4 * PI / 3 + 0.62]           # round the body, from the front

var state := S.NAP
var spat := 0                      # shots of this breath already out
var aim := Vector3(0, 0, 1)
var high := 0.27                   # height of the body, and where it is going
var high_v := 0.0
var lean := Vector2.ZERO           # pitch and roll of the body
var foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var step := [1.0, 1.0, 1.0]        # 1 stands, less is in the air
var look := Vector3(40, 0, 14)     # it looks at one thing, and after a while at another
var look_to := Vector3.ZERO
var look_t := 0.0

func setup(w: Node3D, at: Vector3, group_: int) -> void:
	settle(w, at, group_, "wick", ["Body", "Light", "Mantle", "Neck", "Skull", "Mouth", "Beak", "Leg0", "Leg1", "Leg2", "Shin0", "Shin1", "Shin2"], 0.32, 1.3); strong(FULL); girth = 0.48; model.scale = Vector3.ONE * BIG; plant(0.66)
	parts = [j.Skull, j.Leg0, j.Leg1, j.Leg2, j.Mantle, j.Body]; for q in [["Skull", 0.12], ["Mantle", 0.12], ["Body", 0.18], ["Leg0", 0.06], ["Leg1", 0.06], ["Leg2", 0.06]]: j[q[0]].set_meta("lies", q[1])

func go(s: S) -> void: state = s; t = 0.0
func open() -> bool: return state in [S.SPENT, S.KNOCKED]
func busy() -> bool: return state in [S.SWELL, S.SPIT]
func named() -> String: return S.keys()[state].to_lower()

# ------------------------------------------------------------------ what it does
func tick(d: float) -> void:
	if state == S.NAP:
		nap(d); if not leap.is_empty(): plant(0.42)
		return
	if reels(d): return
	t += d; rest_t -= d; var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.RISE:
			turn_to(v, 6.0, d)
			if t > TUNE.rise: go(S.HOLD); wait = 0.35; rest_t = TUNE.first
		S.HOLD:
			turn_to(v, 7.5, d)
			if rest_t < 0.0 and l < 10.5 and world.may_act() and sees(): go(S.SWELL); spat = 0; Sfx.play("wswell", -5, 0.10)
			elif t > wait: goal = better(TUNE.far, 1.0, 3.0); go(S.STROLL)
		S.STROLL:                  # never far: a few steps to a better place, a halt, a look
			var w := goal - global_position; w.y = 0; turn_to(v if w.length() < 0.8 else w, 9.0, d); walk = w.normalized() * TUNE.pace * clampf(w.length() * 2.4, 0.0, 1.0) * smoothstep(0.0, 0.10, t)
			if w.length() < 0.16 or t > TUNE.leg or is_on_wall(): go(S.HOLD); wait = randf_range(TUNE.hold[0], TUNE.hold[1])
		S.SWELL:
			if t < TUNE.swell - TUNE.lock: turn_to(v, 8.0, d); aim = facing
			flare = maxf(flare, 1.8 * smoothstep(0.0, TUNE.swell, t))
			if t > TUNE.swell: go(S.SPIT)
		S.SPIT:
			while spat < TUNE.shots and t > spat * TUNE.gap: spit(TUNE.lead[spat]); spat += 1
			if t > TUNE.gap * TUNE.shots + 0.05: go(S.SPENT); angry = false
		S.SPENT:
			if t > TUNE.spent: go(S.HOLD); wait = 0.25; rest_t = randf_range(TUNE.again[0], TUNE.again[1])
		S.KNOCKED:
			if t > limp: go(S.HOLD); wait = 0.35; up_again()
		S.DEAD: return
	walk_on(walk, d)

func rise() -> void:
	if state != S.NAP or dead: return
	asleep = false; go(S.RISE); collision_layer = 4; flare = 1.5; squash = 0.5; Sfx.play("creak", -9, 0.12); Fx.dust(global_position, 6, 1.6)

func spit(lead: float) -> void:
	var p: Vector3 = world.me.global_position; var way: Vector3 = p + world.me.velocity * lead * (p.distance_to(global_position) / TUNE.speed) * 0.8 - global_position; way.y = 0; way = aim.slerp(way.normalized(), 1.0) if aim.angle_to(way) < 0.9 else aim.rotated(Vector3.UP, 0.9 * signf(aim.cross(way).y))
	facing = way; world.bolts.add(global_position + way * 0.6, way * TUNE.speed, Bolts.ITS, 0.17, 2.6, 1.35); squash = 0.8; high_v -= 1.1; Sfx.play("wspit", -4, 0.08); Fx.strike(global_position + way * 0.75 + Vector3.UP * 1.3, way, 0.55, Color("#8fe4ff"), 0.10)

# ------------------------------------------------------------------ what is done to it
func down(_dir: Vector3) -> void: go(S.KNOCKED)
func roused() -> void: go(S.HOLD); wait = 0.8
func in_air() -> void: plant(0.42)
func ended() -> void: go(S.DEAD)

# ------------------------------------------------------------------ the picture
func plant(out: float) -> void: for k in 3: foot[k] = global_position + spread(k, out); step[k] = 1.0
func spread(k: int, out: float) -> Vector3: return Vector3(0, 0, out * BIG).rotated(Vector3.UP, model.rotation.y + FEET[k])

func _process(d: float) -> void:
	if not fade(d) or not seen(): return
	body(d); legs(d); head(d)
	var sick := 1.0 - 0.55 * float(state == S.SPENT) * smoothstep(0.0, 0.18, t); if asleep: sick = 0.34 + 0.50 * heed
	var rise_ := smoothstep(0.25, 0.9, t / TUNE.swell) if state == S.SWELL else 1.0 if state == S.SPIT else 0.0
	glow_at((j.Light as Node3D).global_position.lerp((j.Mouth as Node3D).global_position, rise_), (0.52 + 0.20 * flare + 0.02 * sin(Air.t * 8.0)) * sick, (1.25 + 0.6 * flare) * sick)

func body(d: float) -> void:
	var tall := 0.80; var tip := Vector2(4.0, 0.0); var k := 0.0
	match state:
		S.NAP: k = smoothstep(0.06, 0.40, heed); tall = 0.27 + 0.012 * sin(Air.t * 1.5 + group) + 0.10 * k; tip = Vector2(20.0 - 18.0 * k, 0.0)
		S.RISE: k = smoothstep(0.04, 0.34, t); tall = lerpf(0.37, 0.80, k); tip = Vector2(2.0 + 12.0 * sin(PI * k), 7.0 * sin(t * 17.0) * smoothstep(0.30, 0.42, t) * (1.0 - smoothstep(0.55, 0.80, t)))          # up in one go, and then it shakes its twigs straight
		S.HOLD: tall = 0.80 + 0.02 * sin(Air.t * 2.6 + group)
		S.STROLL: tall = 0.73; tip = Vector2(12.0, 0.0)
		S.SWELL: k = smoothstep(0.0, 0.32, t); tall = 0.80 + 0.17 * k; tip = Vector2(-22.0 * k + 1.4 * sin(t * 50.0) * k, 0.0)
		S.SPIT: tall = 0.71; tip = Vector2(23.0, 0.0)
		S.SPENT: k = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(TUNE.spent - 0.32, TUNE.spent, t)); tall = 0.80 - 0.28 * k + 0.03 * k * sin(t * 9.0); tip = Vector2(4.0 + 18.0 * k, 5.0 * sin(t * 5.0) * k)
		S.KNOCKED: k = 1.0 - smoothstep(limp - 0.34, limp, t); tall = 0.80 - 0.56 * k; tip = Vector2(-104.0 * k, 9.0 * sin(t * 12.0) * k)
	high_v += ((tall - high) * 165.0 - high_v * 16.5) * d; high = clampf(high + high_v * d, 0.05, 1.25); lean = lean.lerp(tip, 1.0 - exp(-(18.0 if state in [S.SPIT, S.KNOCKED] else 11.0) * d))
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-15.0 * d)); var b: Node3D = j.Body; b.position.y = high; b.rotation = Vector3(deg_to_rad(lean.x), 0, deg_to_rad(lean.y)); b.scale = springy()
	(j.Mantle as Node3D).rotation.x = deg_to_rad(-6.0 * sin(Air.t * 2.1 + group) + (16.0 if state == S.SWELL else -10.0 * float(state == S.SPENT)))

## Three feet that stay where they stand until the body has gone too far from them. Two-bone reach in the plane of each leg.
func legs(d: float) -> void:
	var on_back := state == S.KNOCKED and t < limp - 0.30; var up := 0; for k in 3: up += int(step[k] < 1.0)
	var out: float = {S.NAP: 0.66, S.SWELL: 0.74, S.SPIT: 0.74, S.SPENT: 0.70, S.RISE: 0.64}.get(state, 0.56); var fast := velocity.length()
	for k in 3:
		var leg: Node3D = j["Leg%d" % k]; var shin: Node3D = j["Shin%d" % k]
		if on_back:                # paddling
			var w := t * 14.0 + k * 2.1; leg.rotation = Vector3(-0.5 + 0.55 * sin(w), FEET[k], 0); shin.rotation = Vector3(0.7 + 0.8 * cos(w * 1.1), 0, 0); foot[k] = global_position + spread(k, 0.5); step[k] = 1.0; continue
		var home := global_position + spread(k, out) + velocity * 0.11
		if step[k] >= 1.0:
			if home.distance_to(foot[k]) > (0.25 if fast < 0.5 else 0.38) and up < 2: step[k] = 0.0; from[k] = foot[k]; up += 1
		if step[k] < 1.0:
			step[k] = minf(1.0, step[k] + d / (0.16 if fast < 1.0 else 0.115)); var u: float = step[k]; foot[k] = from[k].lerp(home, smoothstep(0.0, 1.0, u)); foot[k].y = 0.26 * sin(PI * u)
			if u >= 1.0: foot[k].y = 0.0; Sfx.play("wtick%d" % randi_range(1, 3), -17 if fast > 1.0 else -22, 0.18)
		var b: Node3D = j.Body; reach(leg, shin, b.global_transform.affine_inverse() * foot[k] - leg.position, THIGH, SHIN)

func head(d: float) -> void:
	look_t -= d; var calm := state in [S.HOLD, S.RISE, S.STROLL]
	if look_t < 0.0: look_t = randf_range(0.5, 1.5); look_to = Vector3(randf_range(-8, 8), randf_range(-20, 20), randf_range(-24, 24)) if calm else Vector3.ZERO
	var to := look_to; var gape := 4.0 + 4.0 * sin(Air.t * 2.5)
	match state:
		S.NAP: var k := smoothstep(0.05, 0.12, heed); to = Vector3(40.0 - 46.0 * k, 0, 14.0 - 32.0 * k); gape = 2.0          # its chin on its chest; then it looks up at you, the head on one side
		S.SWELL: var k := smoothstep(0.0, 0.36, t); to = Vector3(-34.0 * k, 0, 2.4 * sin(t * 44.0)); gape = 10.0 * k
		S.SPIT: to = Vector3(6, 0, 0); gape = 42.0
		S.SPENT: to = Vector3(34 + 6.0 * sin(t * 9.0), 8.0 * sin(t * 3.4), 14); gape = 24.0 + 8.0 * sin(t * 9.0)
		S.KNOCKED: to = Vector3(-30, 24.0 * sin(t * 10.0), 0); gape = 34.0
	look = look.lerp(to, 1.0 - exp(-(16.0 if calm else 11.0 if asleep else 26.0 if state == S.SPIT else 13.0) * d)); (j.Neck as Node3D).rotation = Vector3(deg_to_rad(look.x * 0.4 + 6.0), deg_to_rad(look.y * 0.5), 0); (j.Skull as Node3D).rotation = Vector3(deg_to_rad(look.x * 0.6 + 4.0), deg_to_rad(look.y * 0.5), deg_to_rad(look.z)); (j.Beak as Node3D).rotation.x = deg_to_rad(gape)
