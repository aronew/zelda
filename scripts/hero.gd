class_name Hero extends CharacterBody3D
## Player controller. Animation is procedural: each state sets joint targets and
## springs chase them, so any action can interrupt any other without popping.
## The rule of the fight: nothing you start holds you. Roll and shield get you out of any swing, and a press is remembered until it can happen.
signal hp_changed(hp: int)
signal died
enum S { MOVE, ATTACK, DODGE, BLOCK, HURT, DEAD, LEAP, FALL, CHARGE, DRINK }
const SPEED := 5.3
const MEMORY := 0.30        # how long a press waits for its turn
const RUSH := 4; const SPIN := 5; const ANSWER := 6
## Each blow: when the edge starts and stops cutting, when your feet are free, reach, harm. 1 to 3 are the combo, then the cut out of a roll, the held spin, and the answer to a blow you slipped or caught.
const BLOWS := {1: [0.05, 0.14, 0.24, 2.05, 1], 2: [0.05, 0.14, 0.24, 2.10, 1], 3: [0.10, 0.22, 0.38, 2.40, 2], RUSH: [0.02, 0.17, 0.26, 2.15, 1], SPIN: [0.07, 0.24, 0.40, 2.80, 3], ANSWER: [0.05, 0.18, 0.32, 2.60, 4]}
var hp := 10                # half hearts
var state := S.MOVE
var t := 0.0                # time in state
var facing := Vector3(0, 0, 1)
var combo := 0
var chain := 0; var chain_t := 0.0      # where the combo stands, and how long it is remembered
var buffer := {}            # action -> time left
var struck := {}
var invuln := 0.0
var hold := 0.0             # a blow bites: you and it stand still for a blink, the world does not
var edge := 0.0             # after a slipped or caught blow: how long the next one is an answer
var slipped := false; var leaned := -9.0; var perfects := 0; var parries := 0
var tired := 0.0            # between two rolls
var full := false           # the held swing is ready
var held := 0.0             # how long the lantern has been held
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
	add_to_group("hero"); hp = Game.hp; safe = global_position; Fray.reset()
	for n in ["Hips", "Torso", "Head", "ArmR", "ArmL", "ForeR", "ForeL", "HandR", "HandL", "LegR", "LegL", "ShinR", "ShinL", "Lantern", "Shield", "SwordTip"]:
		joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO; rest[n] = joints[n].position
	var sh: Node3D = joints.Shield; sh.get_parent().remove_child(sh); joints.Torso.add_child(sh); sh.owner = null
	model.scale = Vector3.ONE * 0.78; mats = Fx.own_materials(model, 0.62)
	cape = Cape.new(); add_child(cape); cape.setup(joints.Torso, mats[0])
	model.rotation.y = atan2(facing.x, facing.z)

func press(a: String) -> void: buffer[a] = MEMORY
func buffered(a: String) -> bool:
	if buffer.get(a, 0.0) > 0.0: buffer[a] = 0.0; return true
	return false

func _unhandled_input(e: InputEvent) -> void:
	for a in ["attack", "dodge", "block"]:
		if e.is_action_pressed(a) and not e.is_echo(): press(a)

func input_dir() -> Vector3:
	var v := Input.get_vector("left", "right", "up", "down") + stick
	return Vector3(v.x, 0, v.y).limit_length(1.0)

func go(s: S) -> void: state = s; t = 0.0

func _physics_process(d: float) -> void:
	for k in buffer: buffer[k] -= 0.0 if hold > 0.0 else d
	if hold > 0.0: hold -= d; return
	t += d; invuln -= d; edge -= d; tired -= d; chain_t -= d
	if chain_t <= 0.0: chain = 0
	var dir := Vector3.ZERO if frozen or state == S.DEAD else input_dir(); var target := Vector3.ZERO; var accel := 70.0
	knock = knock.move_toward(Vector3.ZERO, 30.0 * d); lantern(d)
	match state:
		S.MOVE:
			target = dir * SPEED
			if dir.length() > 0.1: facing = Fx.turn(facing, dir, 1.0 - exp(-22.0 * d))
			if push_dir != Vector3.ZERO: target = push_dir * 1.7; facing = push_dir
			free_actions(dir)
		S.ATTACK: target = attack(dir); accel = 38.0
		S.DODGE:
			if dir.length() > 0.3 and t < 0.16: facing = Fx.turn(facing, dir, 1.0 - exp(-5.0 * d))
			target = facing * lerpf(13.0, 5.0, smoothstep(0.02, 0.30, t)); accel = 400.0
			if t > 0.07 and buffered("attack"): start_attack(dir, ANSWER if edge > 0.0 else RUSH)
			elif t > 0.31: tired = 0.10; go(S.MOVE)
		S.BLOCK:
			target = dir * SPEED * 0.45
			var foe := nearest(7.0, -1.0)
			if foe: facing = Fx.turn(facing, foe.global_position - global_position, 1.0 - exp(-16.0 * d))
			elif dir.length() > 0.1: facing = Fx.turn(facing, dir, 1.0 - exp(-12.0 * d))
			if not Input.is_action_pressed("block"): go(S.MOVE)
			free_actions(dir)
		S.CHARGE:                    # hold the swing, let go, and it takes everyone round you
			target = dir * SPEED * 0.5
			if dir.length() > 0.1: facing = Fx.turn(facing, dir, 1.0 - exp(-10.0 * d))
			if t > 0.36 and not full: full = true; Sfx.play("ready", -7, 0.04); Fx.strike(joints.SwordTip.global_position, Vector3.UP, 0.75, Color(1.2, 0.75, 0.3) if burning() else Color("#a4ece4"), 0.24)
			if buffered("dodge"): press("dodge"); free_actions(dir)
			elif buffered("block"): go(S.BLOCK)
			elif not Input.is_action_pressed("attack") and full: start_attack(dir, SPIN)
			elif not Input.is_action_pressed("attack"): go(S.MOVE)
		S.DRINK:
			target = dir * SPEED * 0.25
			if buffer.get("dodge", 0.0) > 0.0 or buffer.get("attack", 0.0) > 0.0 or buffer.get("block", 0.0) > 0.0: go(S.MOVE); free_actions(dir)
			elif not Input.is_action_pressed("lantern"): go(S.MOVE)
			elif t > 0.55: mend()
		S.HURT:
			if t > (0.24 if knock.length() > 5.0 else 0.17): go(S.MOVE)
			elif t > 0.09 and buffer.get("dodge", 0.0) > 0.0 and knock.length() < 6.0: free_actions(dir)
		S.LEAP: leaping(d); return
		S.FALL: falling(d); return
	facing = Vector3(facing.x, 0, facing.z).normalized() if absf(facing.x) + absf(facing.z) > 0.01 else Vector3(0, 0, 1)
	var through := state == S.DODGE or state == S.ATTACK and combo in [RUSH, ANSWER]; collision_mask = collision_mask & ~4 if through else collision_mask | 4      # a roll slips between bodies
	velocity = velocity.move_toward(target, accel * d)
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
	if tired <= 0.0 and buffered("dodge"):
		if dir.length() > 0.1: facing = dir.normalized()
		if Game.leap:
			var land: Variant = Fx.world.landing(global_position, facing)
			if land != null: start_leap(land); return
		go(S.DODGE); invuln = 0.26; slipped = false; Sfx.play("dodge", -5); Fx.dust(global_position, 8, 2.4); get_tree().call_group("litter", "gust", global_position, 1.5, 3.0)
	elif buffered("attack"): start_attack(dir)
	elif Input.is_action_pressed("block") and state == S.MOVE and push_dir == Vector3.ZERO: go(S.BLOCK)

# ------------------------------------------------------------------ the sword
func burning() -> bool: return Game.fuel >= Game.deep() - 0.01          # a full lantern sets the held swing alight
func start_attack(dir: Vector3, kind := 0) -> void:
	if kind == 0: kind = ANSWER if edge > 0.0 else chain + 1
	if dir.length() > 0.1: facing = dir.normalized()
	var foe := target_of(dir, 4.6 if kind == ANSWER else 3.7 if kind == RUSH else 3.3) if kind != SPIN else null
	if foe: facing = foe.global_position - global_position
	facing.y = 0; facing = facing.normalized() if facing.length() > 0.01 else Vector3(0, 0, 1); struck.clear(); combo = kind; full = false; go(S.ATTACK); model.rotation.y = atan2(facing.x, facing.z)
	chain = 0 if kind in [3, SPIN, ANSWER] else mini(chain + 1, 2); chain_t = 1.0
	var gap := maxf(0.0, global_position.distance_to(foe.global_position) - 1.05 - foe.girth) if foe else 0.45      # step in just as far as it takes
	velocity = facing * clampf(sqrt(76.0 * gap), 1.0, 16.0)
	if kind == RUSH: velocity = facing * maxf(velocity.length(), 13.0); invuln = maxf(invuln, 0.10)
	if kind == ANSWER: velocity = facing * maxf(velocity.length(), 9.0); invuln = 0.30; edge = 0.0
	Sfx.play("swing%d" % (3 if kind in [3, SPIN, ANSWER] else 2 if kind == 2 else 1), -3)

## Whom do you mean? Whoever you push towards; without a push, whoever is closest, behind you too.
func target_of(dir: Vector3, r: float) -> Node3D:
	var best: Node3D = null; var low := 99.0; var push := dir.length() > 0.25; var way := dir.normalized() if push else facing
	for b in get_tree().get_nodes_in_group("beasts"):
		if b.dead or b.get("aloft"): continue
		var v: Vector3 = b.global_position - global_position; v.y = 0; var l: float = v.length() - b.girth; var c := way.dot(v.normalized())
		if l > r or push and c < 0.42: continue
		var score: float = l - c * (1.6 if push else 0.7)
		if score < low: low = score; best = b
	return best

## One frame of a swing. Returns where the feet want to go.
func attack(dir: Vector3) -> Vector3:
	var b: Array = BLOWS[combo]
	if t >= b[0] and not struck.has("fx"): struck.fx = true; sweep(b)
	if t >= b[0] and t <= b[1]:
		for f in get_tree().get_nodes_in_group("beasts"):
			if struck.has(f) or f.dead or f.get("aloft"): continue
			var v: Vector3 = f.global_position - global_position; v.y = 0
			if v.length() - f.girth < b[3] and (combo in [3, SPIN] or v.length() < 0.7 or facing.dot(v.normalized()) > 0.0): struck[f] = true; bite(f, v)
		for s in get_tree().get_nodes_in_group("shots"):
			var v: Vector3 = s.global_position - global_position; v.y = 0
			if s.hostile and v.length() < 2.2 and (combo == SPIN or facing.dot(v.normalized()) > -0.1):          # two go back where they came from, the rest only break
				struck.turned = struck.get("turned", 0) + 1
				if struck.turned <= 2: s.turn(facing); Fx.hitstop(24); drink(0.06)
				else: s.pop()
	if buffer.get("dodge", 0.0) > 0.0: tired = 0.0; free_actions(dir); return Vector3.ZERO          # out of any swing, at any time
	if buffered("block") or t > b[1] and Input.is_action_pressed("block") and buffer.get("attack", 0.0) <= 0.0: go(S.BLOCK); return Vector3.ZERO
	if t > b[1]:
		if buffered("attack"): start_attack(dir)
		elif t > b[2]: full = false; go(S.CHARGE if Input.is_action_pressed("attack") and not frozen else S.MOVE)
		elif t > b[1] + 0.03 and dir.length() > 0.3 and combo not in [3, SPIN] and not Input.is_action_pressed("attack"): go(S.MOVE)
	return dir * SPEED * (0.25 if t < b[1] else 0.65)

func bite(f: Node3D, v: Vector3) -> void:
	var way := v.normalized() if v.length() > 0.05 else facing; var heavy := combo in [3, SPIN, ANSWER]; var n: int = BLOWS[combo][4]
	if combo == 3 and Game.has("edge"): n += 1
	if combo == 3 and Game.ember: n += 1
	if Game.has("last") and hp <= 2: n *= 2
	var at := global_position + v * 0.72 + Vector3.UP * 0.75; f.take_hit(way, n, heavy); drink(0.075 * n + (0.12 if f.dead else 0.0))
	Fx.strike(at, way, 1.35 if heavy else 0.85); Fx.kick(way, 0.26 if heavy else 0.10); Fx.shake(0.34 if heavy else 0.13); velocity *= 0.35; hold = 0.045
	if heavy: Fx.hitstop({3: 45, SPIN: 60, ANSWER: 85}[combo]); if combo != 3: Sfx.play("crunch", -5, 0.1)

func sweep(b: Array) -> void:
	var c := Color("#ffb45e") if Game.ember and combo == 3 else Color("#a4ece4")
	match combo:
		1: Fx.slash(model, 2.15, -1.75, 1.35, c, 0.22, 0.72, 0.62, 0.10)
		2: Fx.slash(model, 2.2, 1.75, -1.35, c, 0.22, 0.78, 0.64, -0.12)
		3: Fx.slash(model, 2.5, -3.3, 2.4, c, 0.32, 0.66, 0.8)
		RUSH: Fx.slash(model, 2.5, -0.95, 0.95, c, 0.24, 0.62, 1.0); Fx.dust(global_position, 8, 2.4)
		ANSWER: Fx.slash(model, 2.75, -1.9, 1.6, Color("#fff0c8"), 0.34, 0.78, 1.1, 0.16); Fx.slash(model, 2.4, 1.5, -1.8, Color("#a4ece4"), 0.28, 0.62, 0.6, -0.14)
		SPIN:
			if burning(): Game.fuel -= 1.0; Fray.burst(global_position, 3.3, 2); Fx.hitstop(50)
			Fx.slash(model, 2.95, -3.4, 2.9, Color("#ffb45e") if Game.ember else c, 0.36, 0.62, 0.95); Fx.slash(model, 2.4, -0.2, 5.8, c, 0.36, 0.9, 0.6); Air.shock(global_position, 0.4)
	get_tree().call_group("litter", "gust", global_position + facing, 1.7, 3.6); get_tree().call_group("cuttable", "cut", global_position, facing, b[3] + 0.05, combo in [3, SPIN])

# ------------------------------------------------------------------ the lantern
func drink(n: float) -> void: Game.drink(n)
## A tap raises or lowers it. Held, it gives back what it drank.
func lantern(d: float) -> void:
	if state == S.DEAD: return
	if buffered("lantern"): lantern_up = not lantern_up; Sfx.play("lantern", -4)
	if Input.is_action_pressed("lantern") and not frozen:
		held += d
		if held > 0.18 and state == S.MOVE and Game.fuel >= 1.0 and hp < Game.max_hp: go(S.DRINK); Sfx.play("lantern", -8)
	else:
		if held > 0.0 and held <= 0.22 and state != S.DRINK and not frozen:
			if Fx.world.kindled(): Fx.world.feed()
			else: press("lantern")
		held = 0.0
func mend() -> void:
	Game.fuel -= 1.0; hp = mini(Game.max_hp, hp + 2); Game.hp = hp; Fx.world.hud.set_hp(hp); Sfx.play("heal", -6); Fx.burst(global_position + Vector3.UP * 0.9, Color("#ffb45e"), 18, 3.4, 0.035, Vector3.UP, 80.0, -2.0, 0.8); Air.shock(global_position, 0.3); t = 0.0
	if Game.fuel < 1.0 or hp >= Game.max_hp: go(S.MOVE)

func nearest(r: float, dot: float) -> Node3D:
	var best: Node3D = null
	for b in get_tree().get_nodes_in_group("beasts"):
		var v: Vector3 = b.global_position - global_position
		if not b.dead and v.length() < r and facing.dot(v.normalized()) > dot: r = v.length(); best = b
	return best

## You rolled through a blow. Time leans back, and the next swing is an answer.
func slip() -> void:
	if slipped: return
	slipped = true; perfects += 1; edge = 1.3; drink(0.25)
	if Air.t - leaned > 2.2: leaned = Air.t; Fx.slow(0.30, 0.26)
	else: Fx.hitstop(40)
	Sfx.play("ready", -6, 0.05); Fx.strike(global_position + Vector3.UP * 0.8, facing, 1.3, Color("#a4ece4"), 0.26)
	if Game.has("step"): Fray.burst(global_position, 2.4, 3)

## Returns "hit", "blocked", "parried" or "missed".
func take_hit(at: Vector3, dmg: int, push := 9.0) -> String:
	if state == S.DODGE and t < 0.26 and not frozen: slip(); return "missed"
	if invuln > 0.0 or state in [S.DEAD, S.LEAP, S.FALL]: return "missed"
	var to_ := at - global_position; to_.y = 0; to_ = to_.normalized()
	if state == S.BLOCK and facing.dot(to_) > 0.1:
		var perfect := t < 0.22; Fx.burst(global_position + to_ * 0.5 + Vector3.UP * 0.8, Color("#ffd98a"), 20 if perfect else 10, 7.0, 0.035, to_, 60.0)
		if perfect:
			parries += 1; edge = 1.3; drink(0.35); knock = -to_ * 2.0; Sfx.play("ready", -4, 0.04); Sfx.play("clank", -4, 0.05); Fx.strike(global_position + to_ * 0.7 + Vector3.UP * 0.8, to_, 1.6); Fx.hitstop(70); Fx.slow(0.30, 0.28); Fx.kick(to_, 0.2); Fx.shake(0.3)
			if Game.has("thorn"): for b in Fray.near(global_position, 2.9): b.take_hit((b.global_position - global_position).normalized(), 3, true)
			return "parried"
		knock = -to_ * push * 0.55; Sfx.play("block"); Fx.kick(-to_, 0.12); Fx.shake(0.25); return "blocked"
	hp = maxi(0, hp - dmg); hp_changed.emit(hp); knock = -to_ * push; invuln = 0.8; flash = 1.0; edge = 0.0; chain = 0; Sfx.play("hurt"); Fx.hitstop(80); Fx.kick(-to_, 0.3); Fx.shake(0.55); Fray.breather(0.45)
	Fx.burst(global_position + Vector3.UP * 0.8, Color("#c8382f"), 10, 4.5, 0.045, -to_, 50.0)
	if hp == 0: go(S.DEAD); died.emit()
	else: go(S.HURT)
	return "hit"

# ------------------------------------------------------------------ animation
func _process(d: float) -> void:
	if hold <= 0.0: pose(d)
	flash = maxf(0.0, flash - d * 6.0); var shine := 0.13 + 0.10 * sin(Air.t * 30.0) if edge > 0.0 or full and state == S.CHARGE else 0.0
	for m in mats: m.set_shader_parameter("flash", maxf(flash, shine))
	model.visible = invuln <= 0.0 or state not in [S.MOVE, S.CHARGE] or fmod(invuln, 0.12) < 0.08; cape.visible = model.visible
	glow.global_position = joints.Lantern.global_position + Vector3(0, 0.15, 0)
	var f := 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.011) + 0.04 * sin(Time.get_ticks_msec() * 0.027)
	glow.light_energy = lerpf(glow.light_energy, (0.85 if lantern_up or state == S.DRINK else 0.17 + 0.09 * Game.fuel) * f, 1.0 - exp(-8.0 * d)); glow.omni_range = lerpf(glow.omni_range, 5.0 if lantern_up else 1.7, 1.0 - exp(-8.0 * d))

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
			var h: float = BLOWS[combo][0]; var k := clampf((t - h) / 0.09, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); rate = 48.0; drop = 0.13
			J("LegR", 34, 0, -8); J("ShinR", 26); J("LegL", -46, 0, 8); J("ShinL", 48); J("ArmL", 34, 0, 34); J("ForeL", -62)
			if combo in [1, RUSH, ANSWER]: J("Hips", 6, lerpf(-34, 16, k)); J("Torso", 20, lerpf(-42, 26, k)); J("ArmR", -78, lerpf(-88, 12, k)); J("ForeR", lerpf(-60, -8, k)); J("HandR", lerpf(40, 74, k), 0); J("Head", -8, lerpf(40, -30, k))
			elif combo == 2: J("Hips", 6, lerpf(26, -26, k)); J("Torso", 18, lerpf(42, -40, k)); J("ArmR", -80, lerpf(62, -62, k)); J("ForeR", lerpf(-70, -8, k)); J("HandR", 74); J("Head", -8, lerpf(-34, 34, k))
			else: spin = TAU * k * (1.0 if combo == 3 else 2.0); J("Hips", 4); J("Torso", 14, lerpf(-40, 20, k)); J("ArmR", -80, -28); J("ForeR", -4); J("HandR", 80); J("ArmL", -40, 0, 62)
		S.DODGE:
			var k := clampf(t / 0.31, 0.0, 1.0); rate = 40.0; drop = 0.30 * sin(PI * k) + 0.04
			J("Torso", 62); J("Hips", 16); J("Head", 30); J("LegR", -96); J("ShinR", 118); J("LegL", -78); J("ShinL", 112); J("ArmR", 20, 0, -40); J("ArmL", -50, 0, 20); J("ForeL", -90)
			joints.Hips.rotation.x = TAU * (1.0 - pow(1.0 - k, 1.7)); want.Hips = Vector3(TAU, 0, 0) if k < 1.0 else Vector3.ZERO
		S.LEAP:                  # stretched out, cape streaming, legs trailing
			rate = 30.0; drop = -0.05; var u := sin(PI * air); J("Hips", 26 * (1.0 - air) + 6, 0); J("Torso", 34 * (1.0 - air) + 8); J("Head", -26); J("ArmR", 58, 0, -62); J("ArmL", 58, 0, 62); J("ForeR", -18); J("ForeL", -18); J("HandR", 40)
			J("LegR", -64 * u - 6); J("ShinR", 72 * u); J("LegL", 40 * (1.0 - air) - 20 * air); J("ShinL", 46)
		S.FALL: rate = 24.0; J("Torso", -30, 20 * sin(now * 14.0)); J("ArmR", -150, 0, -40 + 30 * sin(now * 21.0)); J("ArmL", -150, 0, 40 + 30 * sin(now * 19.0)); J("LegR", -40 * sin(now * 17.0)); J("LegL", 40 * sin(now * 17.0)); J("ShinR", 50); J("ShinL", 50); model.scale = Vector3.ONE * 0.78 * clampf(1.4 - t * 1.4, 0.05, 1.0)
		S.BLOCK: shield = 1.0; drop += 0.09; J("Torso", 12 + 8 * run, -26); J("ArmL", -72, -22, 0); J("ForeL", -62, -20); J("ArmR", 30, 0, -34); J("Head", -4, 24); J("LegL", -26 - 24 * s * run, 0, 8); J("ShinL", 34); J("LegR", 20 + 24 * s * run, 0, -8); J("ShinR", 22)
		S.CHARGE:                # wound up behind the hip, blade low, waiting
			var u := clampf(t / 0.36, 0.0, 1.0); var q2 := 1.5 * sin(now * 46.0) * float(full); rate = 26.0; drop += 0.10 * u; J("Hips", 6, -30 * u); J("Torso", 20 + q2, -50 * u); J("Head", -8, 62 * u); J("ArmR", 6 - 46 * u, -52 * u, -34); J("ForeR", -30); J("HandR", 78, q2); J("ArmL", -46, 0, 26); J("ForeL", -58)
			J("LegR", 26 + 20 * s * run, 0, -8); J("ShinR", 28); J("LegL", -30 - 20 * s * run, 0, 8); J("ShinL", 40)
		S.DRINK: rate = 22.0; J("Torso", -6 + 2 * sin(now * 9.0)); J("Head", 8, 10); J("ArmL", -118, 30, -6); J("ForeL", -58, 20); J("ArmR", 16, 0, -26); drop += 0.04
		S.HURT: J("Torso", -26, 14); J("Head", -18); J("ArmR", -30, 0, -58); J("ArmL", -30, 0, 58); rate = 34.0
		S.DEAD: J("Torso", 40); J("Head", 34); J("LegR", -86); J("ShinR", 128); J("LegL", -70); J("ShinL", 128); J("ArmR", 6, 0, -12); J("ArmL", 4, 0, 10); drop = 0.36; rate = 7.0
	var q := 1.0 - exp(-rate * d)
	for n in want:
		if n in ["Lantern", "Shield", "SwordTip"] or (n == "Hips" and state == S.DODGE): continue
		var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Hips.position.y = lerpf(joints.Hips.position.y, rest.Hips.y - drop + bob, q)
	joints.Lantern.rotation = Vector3(-joints.Torso.rotation.x * 0.2 + sin(stride + 0.6) * 0.45 * run + sin(now * 2.0) * 0.05, 0, 0.12 + sin(stride * 0.5) * 0.16 * run)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-24.0 * d))
	joints.Hips.rotation.y += spin * (1.0 if state == S.ATTACK else 0.0) if combo in [3, SPIN] else 0.0
	shield_out = lerpf(shield_out, shield, 1.0 - exp(-26.0 * d))
	joints.Shield.transform = Transform3D(Basis(Vector3.UP, PI).rotated(Vector3.RIGHT, 0.12), Vector3(0.05, -0.02, -0.375)).interpolate_with(Transform3D(Basis(Vector3.UP, 0.42), Vector3(0.14, 0.18, 0.40)), shield_out)
