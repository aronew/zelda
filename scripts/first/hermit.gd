class_name Hermit extends Small
## The Hermit: something with six thin legs that lives in a hollow statue, the way a crab lives in a shell. It has taken three lights, and carries them round among the graves. When it sees you it pulls everything in and is a statue for a moment; then it breaks out.
## It has one attack: it holds its lights out and turns, and from each a line of shots goes out, so that the court has as many arms as it has lights. Walk round with them, or dash through one.
## Then it has to sit down, and that is your time. Every light it loses leaves fewer arms, that turn faster. A Burr that rolls into it knocks one loose; a body thrown at it makes it sit.
enum S { FREE, WAKE, WALK, RAISE, TURN, SIT, REEL, DEAD }
const EACH := 32.0                 # for every light
const FULL := 3 * EACH
const THIGH := 0.50
const SHANK := 0.84
const LIFT := 0.52                 # how high the shell is carried
const TUNE := {
	"rise": 1.85, "pace": 1.5, "far": 4.6, "stroll": [0.9, 1.6], "raise": 1.05, "turn": 3.1,
	"every": [0.125, 0.15, 0.165], "step": [13.0, 9.5, 7.5], "speed": 4.8, "sit": 2.35, "reel": 0.80 }
var state := S.FREE
var done := 0
var next := 0.0
var arm := 0.0                     # where the first arm points
var spin := 1.0
var flames: Array[MeshInstance3D] = []
var out := 0.0                     # how far the lights are held out
var high := 0.0
var lean := Vector2.ZERO
var foot: Array[Vector3] = []
var from: Array[Vector3] = []
var step: Array[float] = []

func setup(w: Node3D, at: Vector3, group_: int) -> void:
	var names := ["Shell", "Hood", "Skull", "ArmR", "ArmL", "ForeR", "ForeL", "HandR", "HandL"]; for i in 6: names.append("Leg%d" % i); names.append("Shin%d" % i)
	for i in 7: names.append("Bit%d" % i)
	settle(w, at, group_, "hermit", names, 0.50, 1.8); strong(FULL); lights = 3; purse = 5; wisp.visible = false; girth = 0.62; high = LIFT; crumbs = [Color("#8f8468"), Color("#6f6a60"), Color("#2f2520")]; model.scale = Vector3.ONE * 1.08
	for i in 7: var b: Node3D = j["Bit%d" % i]; b.visible = false; b.set_meta("lies", 0.16); parts.append(b)
	for i in 6: foot.append(at); from.append(at); step.append(1.0)
	for i in 3: flames.append(flame())
	plant(0.7); comes_out(true)
func go(s: S) -> void: state = s; t = 0.0; done = 0
func open() -> bool: return state == S.SIT
func busy() -> bool: return state in [S.RAISE, S.TURN]
func named() -> String: return S.keys()[state].to_lower()
func doing() -> String: return "turn"

func deeds() -> Array: return [["bow", 2.6], ["look", 1.5]]
func gait() -> float: return 1.25
func at_large() -> void: go(S.FREE); lights = 3; comes_out(true)
var inside := false                # legs, arms, head and lights are all in the shell
func comes_out(yes: bool) -> void:
	inside = not yes; for i in 6: j["Leg%d" % i].visible = yes
	for n in ["ArmR", "ArmL", "Skull"]: j[n].visible = yes
	for i in 3: flames[i].visible = yes and i < lights
	pool.visible = yes
func notices(l: float) -> void: super(l); comes_out(false); Sfx.play("hsit", -6.0 - 0.45 * l, 0.05); squash = 0.8; Fx.dust(global_position, 8, 2.4); if l < 8.0: Fx.shake(0.14)
func crown() -> Vector3: return (j.Hood as Node3D).global_position + Vector3.UP * 0.62
func tick(d: float) -> void:
	if state == S.FREE:
		nap(d); if inside and heed < 0.06: comes_out(true); plant(0.5); heard("hgrind", -8.0)
		return
	t += d; rest_t -= d; shove = shove.move_toward(Vector3.ZERO, drag * d); var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.WAKE:
			if done == 0 and t > 0.55: done = 1; Sfx.play("hgrind", -1, 0.03); Fx.dust(global_position, 14, 3.0); Fx.shake(0.25); for i in 6: j["Leg%d" % i].visible = true; plant(0.4)
			if done == 1 and t > 0.98: done = 2; j.ArmR.visible = true; j.ArmL.visible = true; j.Skull.visible = true; Sfx.play("wknock", 0, 0.05); Fx.shake(0.35); Fx.burst(global_position + Vector3.UP * 1.4, crumbs[0], 20, 5.0, 0.09, Vector3.UP, 85.0, 11.0, 0.9); Air.shock(global_position, 0.8)
			for i in 3: if done == 2 + i and t > 1.24 + 0.17 * i: done += 1; flames[i].visible = true; flare = 1.5; Sfx.play("kindle", -6, 0.1); pool.visible = true
			if t > TUNE.rise: go(S.WALK); wait = 0.55; goal = global_position
		S.WALK:
			turn_to(v, 3.0, d); var w := goal - global_position; w.y = 0; walk = w.limit_length(1.0) * TUNE.pace * float(w.length() > 0.15)
			if t > wait and l < 11.0: go(S.RAISE); Sfx.play("wswell", -3, 0.03); spin = 1.0 if facing.cross(world.me.velocity).y >= 0.0 else -1.0
			elif t > wait: goal = world.road_to(global_position, world.me.global_position) if not world.clear(global_position, world.me.global_position) else better(TUNE.far, 1.0, 3.0)
		S.RAISE:
			turn_to(v, 3.0, d); out = smoothstep(0.06, 0.55, t); flare = maxf(flare, 1.1 * out); arm = lerp_angle(arm, atan2(v.x, v.z) + PI / maxi(lights, 1), 1.0 - exp(-5.0 * d))       # you begin between two arms
			if t > TUNE.raise: go(S.TURN); next = 0.0
		S.TURN:
			var i := clampi(lights, 1, 3) - 1; next -= d
			if next <= 0.0 and t < TUNE.turn: next += TUNE.every[i]; done += 1; volley(); arm += deg_to_rad(TUNE.step[i]) * spin
			if t > TUNE.turn: go(S.SIT); Sfx.play("hsit", 0, 0.05); Fx.shake(0.4); Fx.dust(global_position, 16, 3.6); squash = 0.6; get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
		S.SIT:
			out = maxf(0.0, out - d * 3.0)
			if t > TUNE.sit: go(S.WALK); stroll()
		S.REEL:
			out = maxf(0.0, out - d * 3.0)
			if t > TUNE.reel: go(S.WALK); stroll()
		S.DEAD: return
	velocity = walk + shove; velocity.y = 0; move_and_slide(); global_position = world.keep(global_position, 0.55); global_position.y = 0          # too heavy to be pushed over

func stroll() -> void: wait = randf_range(TUNE.stroll[0], TUNE.stroll[1]); goal = better(TUNE.far, 1.0, 2.6)
func rise() -> void:
	if state != S.FREE or dead: return
	comes_out(false); asleep = false; go(S.WAKE); Sfx.play("hgrind", -4, 0.03); Fx.shake(0.2); Fx.burst(global_position + Vector3.UP * 0.2, crumbs[1], 12, 3.0, 0.07, Vector3.UP, 80.0, 9.0, 0.7)
func plant(r: float) -> void: for i in 6: foot[i] = global_position + spread(i, r); step[i] = 1.0
func spread(i: int, r: float) -> Vector3: return Vector3(0, 0, r).rotated(Vector3.UP, model.rotation.y + (i + 0.5) * TAU / 6.0)
func lamp(i: int) -> float: return arm + i * TAU / maxi(lights, 1)

func volley() -> void:
	for i in lights: var w := Vector3(0, 0, 1).rotated(Vector3.UP, lamp(i)); world.bolts.add(global_position + w * 1.15, w * TUNE.speed, Bolts.ITS, 0.17, 2.9, 1.5)
	flare = maxf(flare, 0.8); if done % 2: Sfx.play("wspit", -13, 0.10)

# ------------------------------------------------------------------ what is done to it
func take(n: int, dir: Vector3, at: Vector3) -> void: chip(dir, at, open()); if not open(): stony(); lose(n * (1.5 if open() else 0.6), dir)
func can_be_struck() -> bool: return not dead
## Too heavy to fly. Standing it is stone; sitting, every blow counts.
func blow(dir: Vector3, _on: Vector3, n: float, great: bool) -> bool:
	if asleep: world.stir(self); Sfx.play("clank", -5, 0.1); Fx.burst(global_position + Vector3.UP * 0.8, crumbs[0], 8, 4.0, 0.06, -dir, 60.0, 10.0, 0.5); return false
	var hard := open(); chip(dir, global_position + Vector3.UP * 1.0 - dir * 0.5, hard)
	if hard: Fx.blood.hit(global_position + Vector3.UP * 1.0, dir, 0.7)
	else: stony(); Sfx.play("clank", -8, 0.12); Fx.burst(global_position + Vector3.UP * 0.9 - dir * 0.6, crumbs[0], 6, 4.0, 0.05, -dir, 60.0, 10.0, 0.4)
	lose((20.0 if great else n * 1.5) if hard else 6.0 if great else n * 0.3, dir); return false
func stony() -> void: flash = 0.32; jerk_v = Vector3.ZERO           # a blow on stone: a glimmer, and it does not budge
func bumped(_dir: Vector3, _sharp := false) -> void: pass
## A Burr on the roll knocks a light loose. A body thrown at it makes it sit down.
func bowled(dir: Vector3, _n: float) -> void:
	if dead: return
	if asleep: world.stir(self); return
	jolted(dir, 1); lose(EACH, dir)
	if not dead and state in [S.WALK, S.RAISE, S.TURN]: go(S.SIT); squash = 0.8; Sfx.play("hsit", 1, 0.05)
func lose(n: float, dir: Vector3) -> void:
	hp -= n; var left := ceili(maxf(hp, 0.0) / EACH)
	if hp <= 0.0: shove = dir * 5.0; flames[0].visible = false; lights = 1; finish(); return
	while lights > left:
		lights -= 1; var f := flames[lights]; f.visible = false; Fx.burst(f.global_position, Color("#9fe6fa"), 12, 3.4, 0.035, Vector3.UP, 85.0, 1.0, 0.5); Sfx.play("snuff", -4, 0.1); world.paid(f.global_position, 1); Sfx.play("hcrack", 0, 0.06); Fx.shake(0.45); Fx.burst(global_position + Vector3.UP * 1.3, crumbs[0], 16, 5.4, 0.09, (Vector3.UP + dir).normalized(), 60.0, 11.0, 0.8)
		if state != S.WAKE: go(S.REEL); shove = dir * 4.5; squash = 1.0
func ended() -> void: go(S.DEAD); j.Shell.visible = false; for i in 6: j["Leg%d" % i].visible = false; Sfx.play("hcrack", 1, 0.05); Fx.shake(0.4)

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	if not fade(d) or not seen(): return
	var tall := LIFT; var tip := Vector2.ZERO; var hood := Vector2.ZERO; var up := 0.0; var gait := velocity.length()
	match state:
		S.FREE:
			if inside: var k := restless() * smoothstep(0.2, 0.5, sin(deed_t * 2.3)); tall = 0.05 * k; tip = Vector2(2.2 * sin(deed_t * 37.0) * k, 2.6 * sin(deed_t * 31.0) * k); hood = Vector2(-6.0 * heed - 9.0 * k, 0)          # something shifts about in there
			else:
				match deed:
					"bow": var k := smoothstep(0.1, 0.8, deed_t) * (1.0 - smoothstep(deed_n - 0.7, deed_n - 0.05, deed_t)); tall = LIFT - 0.16 * k; tip = Vector2(17.0 * k, 0); hood = Vector2(24.0 * k + 3.0 * sin(deed_t * 5.0) * k, 0); up = -0.35 * k
					"go": tall = LIFT + 0.04 * sin(deed_t * 7.0); tip = Vector2(4.0, 6.0 * sin(deed_t * 3.5)); hood = Vector2(4.0, 12.0 * sin(deed_t * 1.8)); up = 0.05 + 0.10 * sin(deed_t * 3.5)
					_: tall = LIFT + 0.05; hood = Vector2(-6.0, 38.0 * signf(sin(deed_t * 3.4 + group))); up = 0.25
		S.WAKE: tall = LIFT * smoothstep(0.55, 0.98, t); tip = Vector2(2.8 * sin(t * 33.0) * float(t < 1.1), 4.0 * sin(t * 5.6)); hood = Vector2(-22.0 * smoothstep(0.08, 0.40, t) * (1.0 - smoothstep(1.40, 1.70, t)), 20.0 * sin(t * 4.8) * float(t < 1.3)); up = 0.6 * smoothstep(0.98, 1.35, t)
		S.WALK: tall = LIFT + 0.03 * sin(Air.t * 3.0); tip = Vector2(4.0, 5.0 * sin(Air.t * 5.0) * float(gait > 0.3)); hood = Vector2(6.0, 10.0 * sin(Air.t * 1.5)); up = 0.15
		S.RAISE: tall = LIFT + 0.12 * out; tip = Vector2(-8.0 * out, 0); hood = Vector2(-16.0 * out, 0); up = out
		S.TURN: tall = LIFT + 0.10 + 0.03 * sin(t * 15.0); tip = Vector2(5.0 * sin(t * 7.0), 5.0 * cos(t * 7.0)); hood = Vector2(-18.0, 20.0 * sin(t * 3.8)); up = 1.0
		S.SIT: var k := 1.0 - smoothstep(TUNE.sit - 0.40, TUNE.sit, t); tall = LIFT * (1.0 - k); tip = Vector2(7.0 * k, 3.0 * sin(t * 4.4) * k); hood = Vector2(30.0 * k + 4.0 * sin(t * 8.0) * k, 6.0 * sin(t * 4.0)); up = -0.5 * k
		S.REEL: var k := 1.0 - smoothstep(0.3, 1.0, t / TUNE.reel); tall = LIFT - 0.20 * k; tip = Vector2(-18.0 * k, 11.0 * sin(t * 18.0) * k); hood = Vector2(-26.0 * k, 20.0 * k); up = 0.5 * k
	high = lerpf(high, tall, 1.0 - exp(-(24.0 if state == S.SIT and t < 0.3 else 11.0) * d)); lean = lean.lerp(tip, 1.0 - exp(-14.0 * d)); model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-6.0 * d))
	var s: Node3D = j.Shell; s.position.y = high; s.rotation = Vector3(deg_to_rad(lean.x), 0, deg_to_rad(lean.y)); s.scale = Vector3.ONE.lerp(springy(), 0.5); var h: Node3D = j.Hood; var q := 1.0 - exp(-12.0 * d); h.rotation = h.rotation.lerp(Vector3(deg_to_rad(hood.x), deg_to_rad(hood.y), 0), q)
	for a: Array in [["R", -1.0], ["L", 1.0]]: var w: Node3D = j["Arm" + a[0]]; var f: Node3D = j["Fore" + a[0]]; w.rotation = w.rotation.lerp(Vector3(0, deg_to_rad(10.0 * sin(Air.t * 2.0)), deg_to_rad(lerpf(-46.0, 34.0, clampf(up, -0.5, 1.0) * 0.67 + 0.33)) * a[1]), q); f.rotation = f.rotation.lerp(Vector3(0, deg_to_rad(-22.0) * a[1], deg_to_rad(lerpf(64.0, 26.0, maxf(up, 0.0))) * a[1]), q)
	legs(d); lamps(d)

func legs(d: float) -> void:
	var up := 0; for i in 6: up += int(step[i] < 1.0)
	var r := 0.98 if state == S.SIT else 0.80
	for i in 6:
		var home := global_position + spread(i, r) + velocity * 0.12; var leg: Node3D = j["Leg%d" % i]
		if step[i] >= 1.0 and home.distance_to(foot[i]) > 0.26 and up < 3: step[i] = 0.0; from[i] = foot[i]; up += 1
		if step[i] < 1.0:
			step[i] = minf(1.0, step[i] + d / 0.18); foot[i] = from[i].lerp(home, step[i]); foot[i].y = 0.20 * sin(PI * step[i])
			if step[i] >= 1.0: foot[i].y = 0.0; Sfx.play("wtick%d" % randi_range(1, 3), -18, 0.18)
		leg.position.y = maxf(0.16, high - 0.02); reach(leg, j["Shin%d" % i], model.global_transform.affine_inverse() * foot[i] - leg.position, THIGH, SHANK)

## The lights: one in each hand and one over the hood, until they are held out. Then they are where the arms begin.
func lamps(d: float) -> void:
	var rest: Array = [(j.HandR as Node3D).global_position, (j.HandL as Node3D).global_position, (j.Hood as Node3D).global_position + Vector3.UP * 0.72]
	for i in 3:
		if i >= lights or not flames[i].visible: continue
		var held := global_position + Vector3(0, 1.55, 1.05).rotated(Vector3.UP, lamp(i)); var f := flames[i]; var to: Vector3 = rest[i].lerp(held, out); f.global_position = f.global_position.lerp(to, 1.0 - exp(-26.0 * d)) if f.global_position.distance_to(to) < 3.0 else to; f.scale = Vector3.ONE * (0.52 + 0.22 * flare + 0.02 * sin(Air.t * 11.0 + i)) * (0.62 if open() else 1.0)
	pool.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.7 + 0.8 * flare)), Vector3(global_position.x, 0.05, global_position.z))
