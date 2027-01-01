class_name Sow extends Small
## The Sow: she digs the graves, and she is not particular about who is dead yet. A bonnet, an apron, a string of other people's teeth, and a belly that only its ribs hold shut. On her own she digs, throws the earth over her shoulder, leans on her spade and sniffs at what she has found.
## She has one attack: she heaves the spade up over her head, holds it there for a good second while a wide piece of the ground before her is marked, and brings it down; the earth flies as far as the mark goes. Then the spade sits fast, and she tugs at it.
## She asks whether you dare to go closer. Whoever backs away stands in the earth. Whoever dashes right through her, as the doorman in Hell has taught him, stands behind her while she tugs.
enum S { FREE, RISE, HOLD, TROT, HEAVE, SLAM, STUCK, DIZZY, DEAD }
const FULL := 128.0                # as much as two of the others: there is a lot of her
const TUNE := {
	"rise": 1.0, "first": 0.35, "hold": [0.45, 0.95], "far": 3.3, "pace": 2.9, "leg": 1.25, "near": 5.4,
	"heave": 1.08, "lock": 0.78, "slam": 0.34, "reach": 6.4, "half": 0.90, "stuck": 1.75, "again": [0.7, 1.3] }
var state := S.FREE
var road := Vector3(0, 0, 1)
var met := false                   # this blow has found you, or you have gone through it
var front := 0.0                   # how far the earth has flown
var puff := 0.0
var stride := 0.0
var omen: MeshInstance3D
var omen_mat: ShaderMaterial
## The picture: where everything is, and softly goes to where it should be. Angles in radians.
var pose := {"tall": 0.84, "tip": Vector3.ZERO, "head": Vector3.ZERO, "jaw": 0.1, "right": Vector3.ZERO, "left": Vector3.ZERO, "spade": Vector3.ZERO, "slide": 0.0}

func setup(w: Node3D, at: Vector3, group_: int) -> void:
	settle(w, at, group_, "sow", ["Body", "Light", "Skull", "Jaw", "ArmR", "ArmL", "LegR", "LegL", "Spade"], 0.55, 1.7); strong(FULL); girth = 0.76; purse = 3; crumbs = [Color("#b08e84"), Color("#5a3a30"), Color("#7a2228")]
	parts = [j.Spade, j.Skull, j.ArmR, j.ArmL, j.LegR, j.LegL, j.Body]; for q in [["Spade", 0.06], ["Skull", 0.30], ["Body", 0.55], ["ArmR", 0.14], ["ArmL", 0.14], ["LegR", 0.16], ["LegL", 0.16]]: j[q[0]].set_meta("lies", q[1])
	var o := sign_(); omen = o[0]; omen_mat = o[1]; omen_mat.set_shader_parameter("fan", TUNE.half)
func go(s: S) -> void: state = s; t = 0.0
func open() -> bool: return state in [S.STUCK, S.DIZZY]
func busy() -> bool: return state in [S.HEAVE, S.SLAM]
func named() -> String: return S.keys()[state].to_lower()
func doing() -> String: return "spade"
func crown() -> Vector3: return (j.Skull as Node3D).global_position + Vector3.UP * 0.95

func deeds() -> Array: return [["dig", 3.5], ["dig", 3.5], ["lean", 2.8], ["sniff", 2.1], ["look", 1.3]]
func gait() -> float: return 1.55
func at_large() -> void: omen.visible = false; go(S.FREE)
const DIG := 1.75                  # one spadeful
func tick(d: float) -> void:
	if state == S.FREE:
		nap(d)
		if deed == "dig":
			if beats(DIG, 0.42, d): heard("dig", -7.0); Fx.dust(global_position + facing * 1.0, 3, 1.4)
			if beats(DIG, 1.12, d): heard("soil", -13.0); Fx.burst(global_position - facing * 0.2 + Vector3.UP * 1.9, Color("#54434a"), 7, 3.4, 0.09, (Vector3.UP * 0.8 - facing).normalized(), 24.0, 11.0, 0.9)
		elif deed == "sniff" and beats(0.5, 0.2, d): heard("paw", -14.0)
		return
	if reels(d): return
	t += d; rest_t -= d; var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.RISE:
			turn_to(v, 5.0, d)
			if t > TUNE.rise: go(S.HOLD); wait = 0.35; rest_t = TUNE.first
		S.HOLD:
			turn_to(v, 6.0, d)
			if rest_t < 0.0 and l < TUNE.near and sees() and world.may_act(): heave()
			elif t > wait: goal = world.road_to(global_position, world.me.global_position) if not world.clear(global_position, world.me.global_position) else better(TUNE.far, 1.0, 3.2); go(S.TROT)
		S.TROT:
			var w := goal - global_position; w.y = 0; turn_to(w if w.length() > 1.2 else v, 7.0, d); walk = w.normalized() * TUNE.pace * clampf(w.length() * 2.0, 0.3, 1.0) * smoothstep(0.0, 0.16, t)
			if w.length() < 0.25 or t > TUNE.leg or is_on_wall() or rest_t < 0.0 and l < TUNE.near - 1.0 and t > 0.35: go(S.HOLD); wait = randf_range(TUNE.hold[0], TUNE.hold[1])
		S.HEAVE:
			if t < TUNE.lock: turn_to(v, 7.0, d); road = facing
			show_fan(t / TUNE.heave, t > TUNE.lock); flare = maxf(flare, 1.3 * t / TUNE.heave)
			if t > TUNE.heave: go(S.SLAM); met = false; front = 0.0; puff = 0.0; Sfx.play("whisk", -1, 0.06)
		S.SLAM: slam(d)
		S.STUCK:
			if beats_(0.55, 0.45, d): Sfx.play("creak", -13, 0.12); Fx.dust(global_position + road * 1.7, 2, 1.0)
			if t > limp: go(S.HOLD); wait = 0.35; Sfx.play("soil", -10, 0.1); if angry: up_again()
		S.DIZZY:
			if t > limp:
				go(S.HOLD); wait = 0.35; if angry: up_again()
		S.DEAD: return
	walk_on(walk, d)
func beats_(every: float, at: float, d: float) -> bool: return fposmod(t - at, every) < d and t >= at

func rise() -> void:
	if state != S.FREE or dead: return
	asleep = false; go(S.RISE); collision_layer = 4; flare = 1.5; squash = 0.7; Sfx.play("laugh", -9, 0.04); Fx.dust(global_position, 8, 1.8)
func heave() -> void: go(S.HEAVE); road = facing; Sfx.play("wswell", -5, 0.05); squash = 0.6
## Down it comes. What is before her has earth in its face, the near first.
func slam(d: float) -> void:
	var was := front; front = TUNE.reach * smoothstep(0.06, TUNE.slam, t) + 0.4 * float(t > 0.06)
	if was <= 0.0 and front > 0.0:
		omen.visible = false; Fx.shake(0.48); Fx.kick(road, 0.16); Sfx.play("wknock", 2, 0.05); Sfx.play("soil", 0, 0.05); Fx.dust(global_position + road * 1.7, 14, 3.4); world.brush_by(global_position + road * 1.6, 1.3, road); get_tree().call_group("litter", "gust", global_position + road * 2.0, 3.4, 4.0)
	var k := was + 0.35
	while k < front:                                          # the earth, row after row
		for i in 3: var q := global_position + road.rotated(Vector3.UP, randf_range(-1.0, 1.0) * TUNE.half * 0.94) * k; if world.ground(q) > 0.0: Fx.burst(q + Vector3.UP * 0.15, [Color("#54434a"), Color("#3c2f36"), Color("#8f8468")][i], 4, 4.6, 0.10, (Vector3.UP * 1.3 + road).normalized(), 30.0, 12.0, 0.7)
		k += 0.7
	var me: Hunter = world.me; var v := to_me(); var l := v.length()
	if not met and front > 0.0 and l < front + 0.55 and l > was - 1.1 and (road.angle_to(v) < TUNE.half or l < 0.9) and free_to(me.global_position):
		if me.mode == Hunter.M.DASH and me.t < 0.34: met = true; me.slip()
		elif world.hits_me(self, global_position, 8.0): met = true
	if not met and l < 1.9 and me.mode == Hunter.M.DASH and me.t < 0.34 and t < 0.16: met = true; me.slip()          # right through her
	if t > TUNE.slam + 0.06: go(S.STUCK); limp = TUNE.stuck; angry = false; rest_t = TUNE.stuck + randf_range(TUNE.again[0], TUNE.again[1])
func show_fan(k: float, locked: bool) -> void:
	omen.visible = true; omen.global_transform = Transform3D(Basis(Vector3.UP, atan2(road.x, road.z)) * Basis.from_scale(Vector3(TUNE.reach, 1, TUNE.reach)), global_position + Vector3.UP * 0.06)
	omen_mat.set_shader_parameter("size", TUNE.reach); omen_mat.set_shader_parameter("life", clampf(k, 0, 1)); omen_mat.set_shader_parameter("set_", float(locked))

func bumped(dir: Vector3, sharp := false) -> void: if state != S.SLAM: super(dir, sharp)
func down(_dir: Vector3) -> void: omen.visible = false; go(S.DIZZY); Fx.dust(global_position, 14, 3.0); Fx.shake(0.25); Sfx.play("wknock", -3, 0.1)
func roused() -> void: omen.visible = false; go(S.HOLD); wait = 0.8
func flight() -> Array: return [3.6, 1]                      # there is a lot of her
func thrown() -> void: model.position = Vector3.ZERO
func ended() -> void: omen.visible = false; go(S.DEAD)

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	if not fade(d) or not seen(): return
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-11.0 * d)); shape_(d)
	var sick := 0.80 + 0.20 * heed if asleep else 1.0 - 0.35 * float(open()); var cam := get_viewport().get_camera_3d(); glow_at((j.Light as Node3D).global_position + (cam.global_basis.z * 0.20 if cam else Vector3.ZERO), (0.62 + 0.24 * flare + 0.02 * sin(Air.t * 8.0)) * sick, (1.7 + 0.6 * flare) * sick)
func shape_(d: float) -> void:
	var spd := velocity.length() if state == S.TROT or state == S.FREE else 0.0; stride += spd * d * 3.1; var s := sin(stride); var g := clampf(spd / 1.6, 0.0, 1.0); var br := sin(Air.t * 1.9 + group)
	var tall := 0.84 + 0.012 * br; var tip := Vector3(0.05 + 0.02 * br, 0, 0.0); var head := Vector3(0.06, 0.25 * sin(Air.t * 0.7 + group), 0); var jaw := 0.10; var fast := 13.0
	# over the shoulder: so she carries it
	var right := Vector3(-1.05, 0.15, 0); var left := Vector3(0.05, 0, 0.16); var spade := Vector3(2.62, 0, 0.10); var slide := 0.25
	match state:
		S.FREE:
			match deed:
				"go": tip = Vector3(0.10, 0, 0.09 * s); tall += 0.03 * absf(s); left.x = 0.4 * s; head = Vector3(0.16 + 0.05 * sin(deed_t * 5.0), 0.20 * sin(deed_t * 2.2), -0.06 * s)
				"dig":
					var u := fposmod(deed_t, DIG) / DIG; var last := deed_t > deed_n - 0.3; var drive := smoothstep(0.06, 0.24, u) * (1.0 - smoothstep(0.42, 0.56, u)); var up := smoothstep(0.44, 0.64, u) * (1.0 - smoothstep(0.84, 1.0, u)); if last: drive = 0.0; up = 0.0
					tip = Vector3(0.20 + 0.30 * drive - 0.28 * up, 0.25 * up, 0); tall = 0.84 - 0.10 * drive; right = Vector3(-0.85 + 0.25 * drive - 1.5 * up, 0.25, 0); left = Vector3(-0.80 + 0.25 * drive - 1.5 * up, -0.75, 0); spade = Vector3(-0.42 - 3.0 * up, 0, 0); slide = 0.62 - 0.55 * drive + 0.1 * up; head = Vector3(0.36 * (1.0 - up), 0.4 * up, 0); fast = 17.0
				"lean": tip = Vector3(0.20, 0, 0.05); right = Vector3(-1.28, 0.34, 0); left = Vector3(-1.28, -0.62, 0); spade = Vector3(0.05, 0, 0); slide = 0.72; head = Vector3(0.30 + 0.03 * br, 0.15, 0.10); jaw = 0.10 + 0.40 * smoothstep(0.9, 1.3, deed_t) * (1.0 - smoothstep(1.9, 2.3, deed_t))          # a yawn
				"sniff": tip = Vector3(0.52, 0, 0); tall = 0.74; head = Vector3(0.42 + 0.06 * sin(deed_t * 17.0), 0.35 * sin(deed_t * 2.6), 0); left = Vector3(-0.3, 0, 0.1)
				"heed": var k := restless(); head = Vector3(-0.16 + 0.1 * k, 0, 0.16 * (1.0 - k)); tip = Vector3(-0.06 + 0.16 * k, 0, 0.05 * sin(deed_t * 6.0) * k); jaw = 0.10 + 0.30 * k * float(sin(deed_t * 4.0) > 0.2)
				_: head = Vector3(-0.08, 0.6 * signf(sin(deed_t * 4.6 + group)), 0)
		S.RISE: var q := sin(PI * smoothstep(0.20, 0.90, t)); tip = Vector3(-0.22 * q, 0, 0.05 * sin(t * 34.0) * q); head = Vector3(-0.34 * q, 0, 0.06 * sin(t * 30.0) * q); jaw = 0.1 + 0.55 * q; left = Vector3(-0.3 * q, 0, 0.3 + 0.5 * q); tall = 0.84 + 0.05 * q          # she laughs at you, belly and all
		S.HOLD: head = Vector3(0.12, 0, 0); tip = Vector3(0.10, 0, 0.02 * sin(t * 5.0))
		S.TROT: tip = Vector3(0.14, 0, 0.13 * s); tall += 0.05 * absf(s); left.x = 0.55 * s; head = Vector3(0.08, 0, -0.09 * s)
		S.HEAVE:
			var k := smoothstep(0.0, 0.42, t); var q := smoothstep(0.70, 1.0, t / TUNE.heave); tip = Vector3(0.26 * sin(PI * minf(1.0, t / 0.3)) - 0.34 * k, 0.012 * sin(t * 60.0) * q, 0.0); tall = 0.84 + 0.08 * k; right = Vector3(-2.75 * k - 0.6 * (1.0 - k), 0.16, 0); left = Vector3(-2.75 * k - 0.6 * (1.0 - k), -0.42, 0); spade = Vector3(-0.42 - 3.35 * k, 0, 0); slide = 0.30; head = Vector3(-0.22 * k, 0, 0); jaw = 0.1 + 0.30 * k; fast = 18.0
		S.SLAM, S.STUCK:
			var free_ := smoothstep(limp - 0.30, limp, t) if state == S.STUCK else 0.0; var tug := sin(maxf(0.0, t - 0.45) * TAU / 0.55) * (1.0 - free_) if state == S.STUCK and t > 0.45 else 0.0; tip = Vector3(0.66 - 0.20 * maxf(0.0, tug) - 0.5 * free_, 0.0, 0.07 * tug); tall = 0.70 + 0.05 * maxf(0.0, tug) + 0.1 * free_; right = Vector3(-1.05 - 0.10 * tug, 0.20, 0); left = Vector3(-1.05 - 0.10 * tug, -0.60, 0); spade = Vector3(-1.62, 0, 0); slide = 0.05; head = Vector3(-0.10 + 0.2 * tug, 0.25 * tug, 0); jaw = 0.2 + 0.2 * maxf(0.0, tug); fast = 34.0 if state == S.SLAM else 14.0
		S.DIZZY: var k := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(limp - 0.40, limp, t)); tip = Vector3(-1.42 * k, 0, 0.06 * sin(t * 7.0) * k); tall = lerpf(0.84, 0.66, k); right = Vector3(-1.2 + 0.5 * sin(t * 8.0), 0, -0.8 * k); left = Vector3(-1.2 - 0.5 * sin(t * 8.0), 0, 0.8 * k); head = Vector3(0.3 * k, 0.3 * sin(t * 5.0) * k, 0); jaw = 0.35; fast = 20.0
	if stun > 0.0: tip.x -= 0.24; head.x -= 0.22
	var e := 1.0 - exp(-fast * d); for q in [["tall", tall], ["tip", tip], ["head", head], ["jaw", jaw], ["right", right], ["left", left], ["spade", spade], ["slide", slide]]: pose[q[0]] = lerp(pose[q[0]], q[1], e)
	var b: Node3D = j.Body; b.position.y = pose.tall; b.rotation = pose.tip; b.scale = springy(); (j.Skull as Node3D).rotation = pose.head; (j.Jaw as Node3D).rotation.x = pose.jaw; (j.ArmR as Node3D).rotation = pose.right; (j.ArmL as Node3D).rotation = pose.left
	var h: Node3D = j.Spade; h.basis = (j.ArmR as Node3D).basis.inverse() * Basis.from_euler(pose.spade); h.position = Vector3(-0.07, -0.86, 0.24) + h.basis.y * pose.slide
	var kick := float(state == S.DIZZY); for i in 2: (j[["LegR", "LegL"][i]] as Node3D).rotation = Vector3(0.55 * g * (s if i == 0 else -s) + kick * (-1.1 + 0.5 * sin(t * 11.0 + i * 2.4)), 0, 0)
