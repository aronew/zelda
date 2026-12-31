class_name Mock extends Small
## The Mock: a raven that is not one. When the others fly up, it stays and looks at you, and a light comes up behind its ribs.
## It has one attack: it hangs above you, a little behind where you are, and drops, beak first; a ring on the ground shows where. The beak stays in the stone for a good while.
## It asks you never to stand still. In the air nothing reaches it; on the ground, beak in the stone, it is yours.
enum S { PERCH, RISE, HANG, DROP, STUCK, HOP, DEAD }
const FULL := 42.0                 # more than it gives you the first time
const TUNE := {
	"rise": 0.80, "first": 0.75, "high": 3.7, "hang": [0.9, 1.6], "follow": 2.4, "pace": 6.0,
	"drop": 0.92, "fall": 0.17, "lead": 0.10, "wide": 0.95, "stuck": 1.6, "hop": 0.85, "again": [0.5, 1.2] }
static var sitting: Array[ArrayMesh] = []
var state := S.PERCH
var high := 0.0
var spot := Vector3.ZERO
var bird := MeshInstance3D.new()
var peck := 0.0
var pecks := 0
var beat := 0.0                    # of the wings
var fold := 1.0                    # 1 folded away, 0 spread
var dive := 0.0
var landed := false
var omen: MeshInstance3D
var omen_mat: ShaderMaterial

func setup(w: Node3D, at: Vector3, group_: int) -> void:
	settle(w, at, group_, "mock", ["Body", "Light", "Tail", "Neck", "Skull", "Mouth", "Jaw", "WingR", "WingL", "TipR", "TipL", "LegR", "LegL"], 0.28, 0.9); strong(FULL); girth = 0.46; crumbs = [Color("#191718"), Color("#2b292e"), Color("#121212")]; model.visible = false; model.scale = Vector3.ONE * 1.1
	parts = [j.Skull, j.WingR, j.WingL, j.Tail, j.Body]; j.Skull.set_meta("lies", 0.12); j.Body.set_meta("lies", 0.14); for n in ["WingR", "WingL", "Tail"]: j[n].set_meta("flat", true)
	var o := sign_(); omen = o[0]; omen_mat = o[1]
	if sitting.is_empty(): sitting = Crow.draw_frames(Color("#a8ecff"))          # the same bird as all the others, but for the eye
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ink_bit.gdshader"); bird.material_override = m; bird.mesh = sitting[0]; add_child(bird); peck = randf_range(1.0, 3.0)
func go(s: S) -> void: state = s; t = 0.0
func aloft() -> bool: return state == S.HANG or state == S.DROP or state == S.RISE and t > 0.22
func stands() -> bool: return super.stands() and not aloft()
func open() -> bool: return state == S.STUCK
func busy() -> bool: return state == S.DROP
func named() -> String: return S.keys()[state].to_lower()
func doing() -> String: return "drop"

func tick(d: float) -> void:
	if state == S.PERCH: nap(d); return
	if reels(d): return
	t += d; rest_t -= d; var v := to_me(); var l := v.length(); var walk := Vector3.ZERO
	match state:
		S.RISE:
			turn_to(v, 5.0, d); high = TUNE.high * smoothstep(0.08, 1.0, t / TUNE.rise)
			if t > TUNE.rise: go(S.HANG); wait = randf_range(TUNE.hang[0], TUNE.hang[1])
		S.HANG:                    # after you, but never quite there
			var to := v.limit_length(TUNE.pace / TUNE.follow); global_position += to * TUNE.follow * d; high = lerpf(high, TUNE.high + 0.18 * sin(t * 4.0), 1.0 - exp(-6.0 * d)); turn_to(v, 5.0, d); show_omen(global_position, 0.10)
			if t > wait and l < 2.4 and rest_t < 0.0 and world.may_act(): go(S.DROP); landed = false; spot = safe_spot(world.me.global_position + world.me.velocity * TUNE.lead); Sfx.play("mcry", -3, 0.06)
			return
		S.DROP:
			global_position = global_position.lerp(spot, 1.0 - exp(-10.0 * d)); show_omen(spot, 0.15 + 0.85 * t / TUNE.drop); var k := clampf((t - TUNE.drop + TUNE.fall) / TUNE.fall, 0.0, 1.0); high = lerpf(TUNE.high + 0.6 * smoothstep(0.0, 0.40, t), 0.0, k * k)
			if k > 0.0 and not landed: landed = true; Sfx.play("mdrop", -4, 0.06)
			if t > TUNE.drop: land()
			return
		S.STUCK:
			high = 0.0
			if t > limp: go(S.HOP); angry = false; goal = better(3.6, 1.0, 2.2); squash = 0.8; Fx.dust(global_position, 6, 2.0); Sfx.play("mflap", -10, 0.1)
		S.HOP:
			var w := goal - global_position; w.y = 0; turn_to(v, 9.0, d); walk = w.limit_length(1.0) * 2.6
			if t > TUNE.hop: go(S.RISE); rest_t = randf_range(TUNE.again[0], TUNE.again[1]); Sfx.play("mflap", -4, 0.08); Fx.dust(global_position, 8, 3.0); feathers(4)
		S.DEAD: return
	walk_on(walk, d)

func rise() -> void:
	if state != S.PERCH or dead: return
	asleep = false; bird.visible = false; model.visible = true; collision_layer = 0; flare = 1.6; go(S.RISE); rest_t = TUNE.first; Sfx.play("mflap", -1, 0.05); Sfx.play("mcry", -1, 0.05); feathers(9); get_tree().call_group("litter", "gust", global_position, 2.2, 3.6)
## It comes on its wings, and lands on nobody's mark.
func come(from_: Vector3, _time: float, _rest: float) -> void: global_position = from_; asleep = false; bird.visible = false; model.visible = true; high = TUNE.high + 1.6; go(S.HANG); wait = 2.2; rest_t = 1.4; Sfx.play("mflap", -2, 0.06); Sfx.play("mcry", -4, 0.06)
func feathers(n: int) -> void: Fx.burst(global_position + Vector3.UP * 0.4, Color("#121212"), n, 3.8, 0.10, Vector3.UP, 75.0, 3.0, 1.3)
func show_omen(p: Vector3, k: float) -> void: omen.visible = world.ground(p) > 0.0; omen.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (TUNE.wide + 0.12)), Vector3(p.x, 0.06, p.z)); omen_mat.set_shader_parameter("lane", 0.0); omen_mat.set_shader_parameter("life", clampf(k, 0, 1)); omen_mat.set_shader_parameter("set_", 0.0)
func safe_spot(p: Vector3) -> Vector3:
	p.y = 0; p = world.keep(p, 0.45)
	for r in [0.0, 0.6, 1.2, 1.8]:          # not where a pillar would hide it from you
		for i in 8:
			var q: Vector3 = p + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / 8.0)
			if world.ground(q) > 0.4 and world.empty(q) and world.empty(q + Vector3(0, 0, 1.1)): return q
	return global_position

func land() -> void:
	high = 0.0; global_position = Vector3(spot.x, 0, spot.z); omen.visible = false; go(S.STUCK); limp = TUNE.stuck; squash = 1.0; Sfx.play("mstick", 0, 0.05); Fx.shake(0.34); Fx.dust(global_position, 14, 4.0); feathers(6); Air.ring = Vector4(spot.x, spot.z, 0.0, 0.5); get_tree().call_group("litter", "gust", spot, 2.4, 3.6); Fx.burst(spot + Vector3.UP * 0.1, Color("#8f8468"), 10, 4.4, 0.06, Vector3.UP, 70.0, 11.0, 0.5)
	var l := to_me().length(); var me: Hunter = world.me
	if l < 1.7 and me.mode == Hunter.M.DASH and me.t < 0.30: me.slip()
	elif l < TUNE.wide: world.hits_me(self, global_position, 6.5)

## Knocked out of the stone it lies there longer; with its wings open it is off again.
func down(_dir: Vector3) -> void: go(S.STUCK); high = 0.0; omen.visible = false; feathers(6)
func ended() -> void: omen.visible = false; feathers(14); go(S.DEAD)

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	if not fade(d): return
	if not seen(): return
	if state == S.PERCH: perch(d); return
	var fly := aloft(); beat += d * (13.0 if state == S.RISE else 8.5 if state == S.HANG else 16.0 if state == S.STUCK else 9.0); var b := sin(beat); var open_ := 0.0; var tip := 0.0; var neck := Vector2(8.0, 16.0 * sin(Air.t * 1.3)); var gape := 5.0; var flap := 0.0; var bend := 0.0
	match state:
		S.RISE: open_ = smoothstep(0.0, 0.15, t); flap = 52.0 * b; bend = 26.0 * cos(beat); tip = -28.0; gape = 30.0
		S.HANG: open_ = 1.0; flap = 30.0 * b + 8.0; bend = 22.0 * cos(beat); tip = -14.0; neck = Vector2(48.0, 0)
		S.DROP:
			var k := smoothstep(0.0, 0.22, t); var f := smoothstep(TUNE.drop - TUNE.fall - 0.05, TUNE.drop - 0.04, t); open_ = 1.0 - f; flap = lerpf(20.0, 62.0, k); bend = 10.0; tip = lerpf(-24.0, 78.0, f); neck = Vector2(lerpf(50.0, 12.0, f), 0); gape = 34.0 * (1.0 - f)
		S.STUCK: var k := 1.0 - smoothstep(limp - 0.22, limp, t); open_ = 1.0; flap = 34.0 + 26.0 * b * (0.4 + 0.6 * absf(sin(t * 3.0))); bend = 20.0 * cos(beat); tip = 62.0 * k + 4.0 * sin(t * 23.0) * k; neck = Vector2(16.0, 7.0 * sin(t * 19.0)); gape = 0.0
		S.HOP: open_ = 0.25; flap = 20.0 * b; tip = -6.0; neck = Vector2(6.0, 19.0 * sin(t * 7.5)); gape = 18.0
	dive = lerpf(dive, tip, 1.0 - exp(-(40.0 if state == S.DROP or state == S.STUCK else 12.0) * d)); fold = lerpf(fold, 1.0 - open_, 1.0 - exp(-20.0 * d)); model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-12.0 * d)); var hop := 0.20 * absf(sin(t * 9.0)) if state == S.HOP else 0.0
	model.position.y = high + hop; var body: Node3D = j.Body; body.rotation.x = deg_to_rad(dive); body.position.y = 0.52 + 0.06 * b * float(fly); body.scale = springy(); (j.Neck as Node3D).rotation = Vector3(deg_to_rad(neck.x * 0.5), deg_to_rad(neck.y), 0); (j.Skull as Node3D).rotation.x = deg_to_rad(neck.x * 0.5); (j.Jaw as Node3D).rotation.x = deg_to_rad(gape); (j.Tail as Node3D).rotation = Vector3(deg_to_rad(-8.0 + 10.0 * b * float(fly)), 0, 0)
	for s: Array in [["R", -1.0], ["L", 1.0]]:      # folded: back along the body. Spread: up and down
		var w: Node3D = j["Wing" + s[0]]; var h: Node3D = j["Tip" + s[0]]; w.rotation = Vector3(0, deg_to_rad(-72.0 * fold) * -s[1], deg_to_rad(flap * (1.0 - fold) - 14.0 * fold) * s[1]); h.rotation = Vector3(0, deg_to_rad(-26.0 * fold) * -s[1], deg_to_rad(bend * (1.0 - fold)) * s[1]); (j["Leg" + s[0]] as Node3D).rotation.x = deg_to_rad(58.0 if fly else -dive * 0.8)
	glow_at((j.Light as Node3D).global_position, (0.44 + 0.18 * flare + 0.02 * sin(Air.t * 11.0)) * (0.7 if open() else 1.0), (1.1 + 0.4 * flare) * clampf(1.0 - high * 0.2, 0.2, 1.0))
## One raven among others, until it has noticed you: then it does not fly up like them. It sits very still, looks, and something lights up in it.
func perch(d: float) -> void:
	var cam := get_viewport().get_camera_3d(); if not cam: return
	var k := smoothstep(0.08, 0.9, heed); bird.global_basis = cam.global_basis * Basis().scaled(Vector3(side * (1.0 + 0.10 * k), 1.0 + 0.16 * k, 1) * 1.45); peck -= d; glow_at(global_position + Vector3.UP * 0.62 + cam.global_basis.z * 0.4, 0.34 * k, 1.0 * k); wisp.visible = k > 0.02; pool.visible = k > 0.02
	if heed > 0.06: bird.mesh = sitting[0]; side = -1.0 if world.me.global_position.x < global_position.x else 1.0; pecks = 0; peck = 0.6; return
	if peck < 0.0:
		if pecks > 0: pecks -= 1; bird.mesh = sitting[pecks % 2]; peck = 0.13
		elif randf() < 0.6: pecks = randi_range(1, 3) * 2; peck = randf_range(0.8, 2.4)
		else: side = -side; peck = randf_range(1.0, 3.0)
