class_name Hero extends CharacterBody3D
## Player controller. Animation is procedural: each state sets joint targets and
## springs chase them, so any action can interrupt any other without popping.
signal hp_changed(hp: int)
signal died
enum S { MOVE, ATTACK, DODGE, BLOCK, HURT, DEAD, LEAP, FALL }
const SPEED := 4.9
var hp := 10                # half hearts
var state := S.MOVE
var t := 0.0                # time in state
var facing := Vector3(0, 0, 1)
var combo := 0
var buffer := {}            # action -> time left
var struck := {}
var invuln := 0.0
var stride := 0.0
var last_step := 0
var push_dir := Vector3.ZERO
var lantern_up := false
var frozen := false
var knock := Vector3.ZERO
var stick := Vector2.ZERO   # touch stick
var joints := {}
var rest := {}
var want := {}
var mats: Array[ShaderMaterial] = []
var flash := 0.0
var shield_out := 0.0
var safe := Vector3.ZERO    # last firm footing
var from := Vector3.ZERO; var to := Vector3.ZERO; var leaps := 0; var air := 0.0; var sink := 0.0
@onready var model: Node3D = $Model
@onready var glow: OmniLight3D = $LanternLight

var cape: Cape
func _ready() -> void:
	add_to_group("hero"); hp = Game.hp; safe = global_position
	for n in ["Hips", "Torso", "Head", "ArmR", "ArmL", "ForeR", "ForeL", "HandR", "HandL", "LegR", "LegL", "ShinR", "ShinL", "Lantern", "Shield", "SwordTip"]:
		joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO; rest[n] = joints[n].position
	var sh: Node3D = joints.Shield; sh.get_parent().remove_child(sh); joints.Torso.add_child(sh); sh.owner = null
	model.scale = Vector3.ONE * 0.78; mats = Fx.own_materials(model, 0.62)
	cape = Cape.new(); add_child(cape); cape.setup(joints.Torso, mats[0])
	model.rotation.y = atan2(facing.x, facing.z)

func press(a: String) -> void: buffer[a] = 0.18
func buffered(a: String) -> bool:
	if buffer.get(a, 0.0) > 0.0: buffer[a] = 0.0; return true
	return false

func _unhandled_input(e: InputEvent) -> void:
	for a in ["attack", "dodge", "lantern"]:
		if e.is_action_pressed(a) and not e.is_echo(): press(a)

func input_dir() -> Vector3:
	var v := Input.get_vector("left", "right", "up", "down") + stick
	return Vector3(v.x, 0, v.y).limit_length(1.0)

func go(s: S) -> void: state = s; t = 0.0

func _physics_process(d: float) -> void:
	t += d; invuln -= d
	for k in buffer: buffer[k] -= d
	var dir := Vector3.ZERO if frozen or state == S.DEAD else input_dir(); var target := Vector3.ZERO; var accel := 46.0
	knock = knock.move_toward(Vector3.ZERO, 30.0 * d)
	if buffered("lantern") and state != S.DEAD: lantern_up = not lantern_up; Sfx.play("lantern", -4)
	match state:
		S.MOVE:
			target = dir * SPEED
			if dir.length() > 0.1: facing = Fx.turn(facing, dir, 1.0 - exp(-18.0 * d))
			if push_dir != Vector3.ZERO: target = push_dir * 1.7; facing = push_dir
			free_actions(dir)
		S.ATTACK: attack(d, dir); accel = 60.0; target = Vector3.ZERO
		S.DODGE:
			target = facing * lerpf(11.5, 4.0, smoothstep(0.0, 0.30, t)); accel = 400.0
			if t > 0.20 and buffered("attack"): start_attack(dir)
			elif t > 0.32: go(S.MOVE)
		S.BLOCK:
			target = dir * SPEED * 0.42
			var foe := nearest(7.0, -1.0)
			if foe: facing = Fx.turn(facing, foe.global_position - global_position, 1.0 - exp(-12.0 * d))
			elif dir.length() > 0.1: facing = Fx.turn(facing, dir, 1.0 - exp(-12.0 * d))
			if not Input.is_action_pressed("block"): go(S.MOVE)
			free_actions(dir)
		S.HURT:
			if t > 0.26: go(S.MOVE)
		S.LEAP: leaping(d); return
		S.FALL: falling(d); return
	facing = Vector3(facing.x, 0, facing.z).normalized() if absf(facing.x) + absf(facing.z) > 0.01 else Vector3(0, 0, 1)
	velocity = velocity.move_toward(target, accel * d) if state != S.ATTACK else velocity.move_toward(Vector3.ZERO, 26.0 * d)
	var keep := velocity; velocity += knock; velocity.y = 0; move_and_slide(); global_position.y = 0
	velocity = Vector3(keep.x, 0, keep.z) if not is_on_wall() else velocity - knock
	var g: float = Fx.world.ground(global_position)
	if g < 0.16:
		if knock.length() > 2.0 and state == S.HURT:         # a hard hit can throw you off; your own feet never do
			if g < -0.12: tumble(); return
		else: global_position = Fx.world.keep(global_position, 0.16)
	elif g > 0.6 and state == S.MOVE: safe = global_position
	RenderingServer.global_shader_parameter_set("hero_pos", global_position)

func leaping(_d: float) -> void:
	var span := 0.30 + 0.055 * from.distance_to(to); var k := clampf(t / span, 0.0, 1.0); air = k
	global_position = from.lerp(to, k) + Vector3.UP * sin(PI * k) * (0.55 + 0.16 * from.distance_to(to)); velocity = (to - from) / span; invuln = 0.12
	RenderingServer.global_shader_parameter_set("hero_pos", global_position)
	if k >= 1.0:
		global_position = to; velocity = facing * SPEED * 0.8; go(S.MOVE); Sfx.play("land", -6); Fx.dust(global_position, 12, 2.8); Fx.shake(0.14); Air.shock(global_position, 0.6)

func tumble() -> void: go(S.FALL); sink = 0.0; velocity += knock; knock = Vector3.ZERO; Sfx.play("fall", -5); buffer.clear()
func falling(d: float) -> void:
	sink += 26.0 * d; velocity = velocity.move_toward(Vector3.ZERO, 6.0 * d); global_position += (velocity + Vector3.DOWN * sink) * d; invuln = 1.0
	if t > 0.75:
		global_position = Fx.world.keep(safe, 0.6); velocity = Vector3.ZERO; model.scale = Vector3.ONE * 0.78; hp = maxi(1, hp - 1); hp_changed.emit(hp); invuln = 1.2; go(S.MOVE); Sfx.play("hurt", -6); Fx.dust(global_position, 10, 2.2); cape.settle()

func start_leap(land: Vector3) -> void:
	from = global_position; from.y = 0; to = land; facing = (to - from).normalized(); model.rotation.y = atan2(facing.x, facing.z); leaps += 1; go(S.LEAP); Sfx.play("leap", -2)
	Fx.dust(from, 12, 3.0); Air.shock(from, 0.5); get_tree().call_group("litter", "gust", from, 2.2, 4.0)
	for i in 3: Fx.trail(from, to, i)

func free_actions(dir: Vector3) -> void:
	if frozen: return
	if buffered("dodge"):
		if dir.length() > 0.1: facing = dir.normalized()
		if Game.leap:
			var land: Variant = Fx.world.landing(global_position, facing)
			if land != null: start_leap(land); return
		go(S.DODGE); invuln = 0.27; Sfx.play("dodge", -5); Fx.dust(global_position, 8, 2.4); get_tree().call_group("litter", "gust", global_position, 1.5, 3.0)
	elif buffered("attack"): start_attack(dir)
	elif Input.is_action_pressed("block") and state == S.MOVE and push_dir == Vector3.ZERO: go(S.BLOCK)

func start_attack(dir: Vector3) -> void:
	combo = combo + 1 if state == S.ATTACK and combo < 3 else 1
	if dir.length() > 0.1: facing = dir.normalized()
	var foe := nearest(3.1, 0.1)             # gentle aim assist
	if foe: facing = (foe.global_position - global_position).normalized()
	facing.y = 0; facing = facing.normalized(); struck.clear(); go(S.ATTACK); model.rotation.y = atan2(facing.x, facing.z)
	var gap := 9.0 if not foe else clampf((global_position.distance_to(foe.global_position) - 1.0) * 6.0, 0.5, 9.0)
	velocity = facing * (gap * (1.15 if combo == 3 else 0.72)); Sfx.play("swing%d" % combo, -3)

func attack(_d: float, dir: Vector3) -> void:
	var hit0 := 0.10 if combo == 3 else 0.055; var hit1 := hit0 + 0.12; var end := 0.44 if combo == 3 else 0.29
	if t >= hit0 and not struck.has("fx"):
		struck.fx = true; var c := Color("#a4ece4")
		if combo == 1: Fx.slash(model, 2.15, -1.75, 1.35, c, 0.24, 0.72, 0.62, 0.10)
		elif combo == 2: Fx.slash(model, 2.2, 1.75, -1.35, c, 0.24, 0.78, 0.64, -0.12)
		else: Fx.slash(model, 2.5, -3.3, 2.4, c, 0.34, 0.66, 0.8)
		get_tree().call_group("litter", "gust", global_position + facing, 1.7, 3.6); get_tree().call_group("cuttable", "cut", global_position, facing, 2.45 if combo == 3 else 2.05, combo == 3)
	if t >= hit0 and t <= hit1:
		for b in get_tree().get_nodes_in_group("beasts"):
			if struck.has(b) or b.dead: continue
			var v: Vector3 = b.global_position - global_position; v.y = 0
			if v.length() - b.girth < (2.25 if combo == 3 else 1.95) and (combo == 3 or facing.dot(v.normalized()) > 0.05):
				struck[b] = true; b.take_hit(v.normalized(), 2 if combo == 3 else 1, combo == 3)
				Fx.hitstop(110 if combo == 3 else 65); Fx.shake(0.5 if combo == 3 else 0.28); velocity *= 0.25
		for s in get_tree().get_nodes_in_group("shots"):
			var v: Vector3 = s.global_position - global_position; v.y = 0
			if s.hostile and v.length() < 2.1 and facing.dot(v.normalized()) > -0.1: s.turn(facing); Fx.hitstop(35)
	if t > hit1:
		if buffered("dodge"): 
			if dir.length() > 0.1: facing = dir.normalized()
			press("dodge"); free_actions(dir)
		elif t > hit1 + 0.03 and combo < 3 and buffered("attack"): start_attack(dir)
		elif t > end or (t > hit1 + 0.09 and dir.length() > 0.3 and combo < 3): go(S.MOVE)

func nearest(r: float, dot: float) -> Node3D:
	var best: Node3D = null
	for b in get_tree().get_nodes_in_group("beasts"):
		var v: Vector3 = b.global_position - global_position
		if not b.dead and v.length() < r and facing.dot(v.normalized()) > dot: r = v.length(); best = b
	return best

## Returns "hit", "blocked", "parried" or "missed".
func take_hit(at: Vector3, dmg: int, push := 9.0) -> String:
	if invuln > 0.0 or state in [S.DEAD, S.LEAP, S.FALL]: return "missed"
	var to_ := at - global_position; to_.y = 0; to_ = to_.normalized()
	if state == S.BLOCK and facing.dot(to_) > 0.2:
		knock = -to_ * push * 0.55; Sfx.play("block"); Fx.burst(global_position + to_ * 0.5 + Vector3.UP * 0.8, Color("#ffd98a"), 12, 6.0, 0.035, to_, 60.0)
		var perfect := t < 0.2; Fx.hitstop(120 if perfect else 40); Fx.shake(0.35); return "parried" if perfect else "blocked"
	hp = maxi(0, hp - dmg); hp_changed.emit(hp); knock = -to_ * push; invuln = 0.9; flash = 1.0; Sfx.play("hurt"); Fx.hitstop(90); Fx.shake(0.6)
	Fx.burst(global_position + Vector3.UP * 0.8, Color("#c8382f"), 10, 4.5, 0.045, -to_, 50.0)
	if hp == 0: go(S.DEAD); died.emit()
	else: go(S.HURT)
	return "hit"

# ------------------------------------------------------------------ animation
func _process(d: float) -> void:
	pose(d); flash = maxf(0.0, flash - d * 6.0)
	for m in mats: m.set_shader_parameter("flash", flash)
	model.visible = invuln <= 0.0 or state != S.MOVE or fmod(invuln, 0.12) < 0.08; cape.visible = model.visible
	glow.global_position = joints.Lantern.global_position + Vector3(0, 0.15, 0)
	var f := 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.011) + 0.04 * sin(Time.get_ticks_msec() * 0.027)
	glow.light_energy = lerpf(glow.light_energy, (0.85 if lantern_up else 0.17) * f, 1.0 - exp(-8.0 * d)); glow.omni_range = lerpf(glow.omni_range, 5.0 if lantern_up else 1.7, 1.0 - exp(-8.0 * d))

func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))

func pose(d: float) -> void:
	var now := Time.get_ticks_msec() * 0.001; var spd := Vector2(velocity.x, velocity.z).length(); var run := clampf(spd / SPEED, 0.0, 1.0)
	var rate := 20.0; var bob := 0.0; var drop := 0.0; var spin := 0.0; var shield := 0.0; var br := sin(now * 2.2)
	stride += spd * d * (2.35 if push_dir == Vector3.ZERO else 4.0); var s := sin(stride); var c := cos(stride)
	# base: idle blended with a leaning run
	J("Hips", 4 * run, 9 * s * run); J("Torso", lerpf(3 + br, 20, run), -16 * s * run); J("Head", lerpf(-2 - br, -13, run), 7 * s * run)
	J("LegR", lerpf(-7, -50 * s - 8, run), 0, lerpf(-6, 0, run)); J("LegL", lerpf(4, 50 * s - 8, run), 0, lerpf(6, 0, run))
	J("ShinR", lerpf(8, 40 + 42 * c, run)); J("ShinL", lerpf(6, 40 - 42 * c, run))
	J("ArmR", lerpf(8, 32, run), 0, lerpf(-17, -30, run)); J("ForeR", lerpf(-28, -30, run)); J("HandR", lerpf(32, 28, run), -14)
	J("ArmL", lerpf(4 + br * 2, -42 * s, run), 0, lerpf(14, 16, run)); J("ForeL", lerpf(-22, -70, run)); J("HandL", 0)
	bob = absf(s) * 0.06 * run + br * 0.006; drop = 0.05 * run + 0.02
	if run > 0.4 and int(stride / PI) != last_step: last_step = int(stride / PI); Sfx.play("step%d" % randi_range(1, 3), -13, 0.15); if run > 0.9: Fx.dust(global_position, 2, 0.9)
	if lantern_up and state == S.MOVE: J("ArmL", -96 + br * 2, 18, 6); J("ForeL", -28)
	if push_dir != Vector3.ZERO: J("Torso", 34); J("ArmR", -100, 8); J("ArmL", -100, -8); J("ForeR", -14); J("ForeL", -14); J("HandR", 80); J("Head", -22); drop = 0.12
	match state:
		S.ATTACK:
			var h := 0.10 if combo == 3 else 0.055; var k := clampf((t - h) / 0.09, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); rate = 48.0; drop = 0.13
			J("LegR", 34, 0, -8); J("ShinR", 26); J("LegL", -46, 0, 8); J("ShinL", 48); J("ArmL", 34, 0, 34); J("ForeL", -62)
			if combo == 1: J("Hips", 6, lerpf(-34, 16, k)); J("Torso", 20, lerpf(-42, 26, k)); J("ArmR", -78, lerpf(-88, 12, k)); J("ForeR", lerpf(-60, -8, k)); J("HandR", lerpf(40, 74, k), 0); J("Head", -8, lerpf(40, -30, k))
			elif combo == 2: J("Hips", 6, lerpf(26, -26, k)); J("Torso", 18, lerpf(42, -40, k)); J("ArmR", -80, lerpf(62, -62, k)); J("ForeR", lerpf(-70, -8, k)); J("HandR", 74); J("Head", -8, lerpf(-34, 34, k))
			else: spin = TAU * k; J("Hips", 4); J("Torso", 14, lerpf(-40, 20, k)); J("ArmR", -80, -28); J("ForeR", -4); J("HandR", 80); J("ArmL", -40, 0, 62)
		S.DODGE:
			var k := clampf(t / 0.32, 0.0, 1.0); rate = 40.0; drop = 0.30 * sin(PI * k) + 0.04
			J("Torso", 62); J("Hips", 16); J("Head", 30); J("LegR", -96); J("ShinR", 118); J("LegL", -78); J("ShinL", 112); J("ArmR", 20, 0, -40); J("ArmL", -50, 0, 20); J("ForeL", -90)
			joints.Hips.rotation.x = TAU * (1.0 - pow(1.0 - k, 1.7)); want.Hips = Vector3(TAU, 0, 0) if k < 1.0 else Vector3.ZERO
		S.LEAP:                  # stretched out, cape streaming, legs trailing
			rate = 30.0; drop = -0.05; var u := sin(PI * air); J("Hips", 26 * (1.0 - air) + 6, 0); J("Torso", 34 * (1.0 - air) + 8); J("Head", -26); J("ArmR", 58, 0, -62); J("ArmL", 58, 0, 62); J("ForeR", -18); J("ForeL", -18); J("HandR", 40)
			J("LegR", -64 * u - 6); J("ShinR", 72 * u); J("LegL", 40 * (1.0 - air) - 20 * air); J("ShinL", 46)
		S.FALL: rate = 24.0; J("Torso", -30, 20 * sin(now * 14.0)); J("ArmR", -150, 0, -40 + 30 * sin(now * 21.0)); J("ArmL", -150, 0, 40 + 30 * sin(now * 19.0)); J("LegR", -40 * sin(now * 17.0)); J("LegL", 40 * sin(now * 17.0)); J("ShinR", 50); J("ShinL", 50); model.scale = Vector3.ONE * 0.78 * clampf(1.4 - t * 1.4, 0.05, 1.0)
		S.BLOCK: shield = 1.0; drop += 0.09; J("Torso", 12 + 8 * run, -26); J("ArmL", -72, -22, 0); J("ForeL", -62, -20); J("ArmR", 30, 0, -34); J("Head", -4, 24); J("LegL", -26 - 24 * s * run, 0, 8); J("ShinL", 34); J("LegR", 20 + 24 * s * run, 0, -8); J("ShinR", 22)
		S.HURT: J("Torso", -26, 14); J("Head", -18); J("ArmR", -30, 0, -58); J("ArmL", -30, 0, 58); rate = 34.0
		S.DEAD: J("Torso", 40); J("Head", 34); J("LegR", -86); J("ShinR", 128); J("LegL", -70); J("ShinL", 128); J("ArmR", 6, 0, -12); J("ArmL", 4, 0, 10); drop = 0.36; rate = 7.0
	var q := 1.0 - exp(-rate * d)
	for n in want:
		if n in ["Lantern", "Shield", "SwordTip"] or (n == "Hips" and state == S.DODGE): continue
		var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Hips.position.y = lerpf(joints.Hips.position.y, rest.Hips.y - drop + bob, q)
	joints.Lantern.rotation = Vector3(-joints.Torso.rotation.x * 0.2 + sin(stride + 0.6) * 0.45 * run + sin(now * 2.0) * 0.05, 0, 0.12 + sin(stride * 0.5) * 0.16 * run)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-24.0 * d))
	joints.Hips.rotation.y += spin * (1.0 if state == S.ATTACK else 0.0) if combo == 3 else 0.0
	shield_out = lerpf(shield_out, shield, 1.0 - exp(-26.0 * d))
	joints.Shield.transform = Transform3D(Basis(Vector3.UP, PI).rotated(Vector3.RIGHT, 0.12), Vector3(0.05, -0.02, -0.375)).interpolate_with(Transform3D(Basis(Vector3.UP, 0.42), Vector3(0.14, 0.18, 0.40)), shield_out)
