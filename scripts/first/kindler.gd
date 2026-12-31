class_name Kindler extends Hero
## You. The lantern throws sparks, the feet do as they are told, and the sword is for the one moment you have earned.
## Units are game units and seconds. Movement has no run-up: a hit should always be your own mistake.
const RUN := 6.0
const DASH := {dist = 4.5, time = 0.48, free = 0.29, cool = 0.09}      # free: from here on your feet are your own again
const CURVE := [1.0, 0.26, 0.1, 0.666]           # speed at the start, at the bend, at the end, and where the bend is
const RELOAD := 0.21
const SPARK_SPEED := 19.0
const FULL := 3
var flames := FULL                                # flames you have; there are more to be found
const SAFE := 2.4                                 # after a hit nothing can hurt you for this long
const EDGE := 1.1                                 # how long the cut waits for you
const CUT := 15                                   # one of its eight lights, exactly
enum M { RUN, DASH, CUT, FALL, DOWN }
signal cut_landed

var mode := M.RUN
var way := Vector3(0, 0, -1)                      # of the dash
var aim := Vector3(0, 0, -1)
var reload := 0.0
var cool := 0.0
var queued := 0.0                                 # a dash pressed a little early is kept
var guard := 0.0                                  # safe after a hit or a fall
var ready_cut := 0.0
var embers := 0
var firm := Vector3.ZERO                          # last good footing
var slide := Vector3.ZERO                         # where the picture still is, when the feet were set somewhere better
var shove := Vector3.ZERO
var kickback := 0.0
var shooting := 0.0
var auto := false                                 # aim by itself: keys only, or a phone
var share := 4                                    # so many lights brought home make one of your flames
var aflame := false                               # what you dash through catches fire
var candle := false                               # every fourth spark is a great one
var mirror := false                               # what you dash through flies back
var holding := false                              # something new, up over your head
var stats := {"hits": 0, "cuts": 0, "sparks": 0, "dashes": 0, "falls": 0, "swings": 0, "by": {}}
var bot: Object = null                            # a test player writes these instead of the keys
var bot_move := Vector3.ZERO
var bot_aim := Vector3.ZERO
var bot_fire := false
var lan: Node3D
var paper: Array[ShaderMaterial] = []
var world_: Node3D

func _ready() -> void:
	super(); hp = flames; world_ = Fx.world
	joints.Shield.visible = false; lan = joints.Lantern; lan.reparent(joints.HandL, false); lan.position = Vector3(0, -0.05, 0); lan.scale = Vector3.ONE * 1.2
	paper.assign(mats.filter(func(m): return m.resource_name == "glow"))
	glow.shadow_enabled = not (OS.has_feature("web") and DisplayServer.is_touchscreen_available()); glow.shadow_bias = 0.08; glow.omni_attenuation = 0.9; glow.omni_range = 6.4
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the light is in your own hand
	collision_mask = 5; firm = global_position; aim = facing

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("dash") and not e.is_echo(): press_dash()
	if e.is_action_pressed("fire") and not e.is_echo() and ready_cut > 0.0: start_cut()
	if e is InputEventMouseMotion or e is InputEventMouseButton: auto = false
	elif e is InputEventKey and e.physical_keycode in [KEY_J, KEY_X]: auto = true

func press_dash() -> void:
	if ready_cut > 0.0 and mode != M.DASH: queued = 0.2
	else: queued = 0.22

# ------------------------------------------------------------------ hands
func want_move() -> Vector3:
	if frozen: return Vector3.ZERO
	return bot_move if bot else input_dir()

func want_fire() -> bool:
	if frozen: return false
	if bot: return bot_fire
	var pad := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	return Input.is_action_pressed("fire") or pad.length() > 0.5 or world_.hud.touch and world_.fighting and world_.nearest(global_position, 13.0) != null

func find_aim() -> void:
	if bot: aim = bot_aim.normalized() if bot_aim.length() > 0.1 else aim; return
	var pad := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if pad.length() > 0.35: aim = Vector3(pad.x, 0, pad.y).normalized(); auto = false; assist(22.0)
	elif auto or world_.hud.touch: var it: Creature = world_.nearest(global_position, 14.0); aim = flat_to(it) if it else facing
	else:
		var cam := get_viewport().get_camera_3d(); var m := get_viewport().get_mouse_position(); var o := cam.project_ray_origin(m); var r := cam.project_ray_normal(m)
		if r.y < -0.05: var at := o + r * ((0.72 - o.y) / r.y); var v := at - global_position; v.y = 0; if v.length() > 0.25: aim = v.normalized()
		assist(9.0)
## A little help: close to it counts as at it.
func assist(degrees: float) -> void:
	var it: Creature = world_.lined(global_position, aim, 14.0); if it and aim.angle_to(flat_to(it)) < deg_to_rad(degrees): aim = aim.slerp(flat_to(it), 0.65).normalized()
func flat_to(n: Node3D) -> Vector3: var v := n.global_position - global_position; v.y = 0; return v.normalized() if v.length() > 0.01 else facing

# ------------------------------------------------------------------ feet
func go_(m: M) -> void: mode = m; t = 0.0

## Share of the dash covered after share u of its time: a burst, then a landing.
static func covered(u: float) -> float:
	var a: float = CURVE[0]; var b: float = CURVE[1]; var c: float = CURVE[2]; var k: float = CURVE[3]; var full := (a + b) * 0.5 * k + (b + c) * 0.5 * (1.0 - k)
	if u < k: return (a * u + (b - a) * u * u / (2.0 * k)) / full
	var w := u - k; return ((a + b) * 0.5 * k + b * w + (c - b) * w * w / (2.0 * (1.0 - k))) / full

func _physics_process(d: float) -> void:
	t += d; reload -= d; cool -= d; queued -= d; guard -= d; ready_cut -= d; shooting -= d; shove = shove.move_toward(Vector3.ZERO, 26.0 * d)
	if mode == M.DOWN: velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * d)); move_and_slide(); global_position = world_.keep(global_position, 0.3); global_position.y = 0.0; return
	var dir := want_move(); find_aim()
	match mode:
		M.RUN:
			velocity = dir * RUN + shove
			if dir.length() > 0.1: facing = dir.normalized()
			if queued > 0.0 and cool <= 0.0 and not frozen: start_dash(dir)
			elif ready_cut > 0.0 and want_fire(): start_cut()
			elif want_fire():
				var down: Small = world_.within_reach(global_position, aim, by_hand())
				if down: swing(down)
				elif reload <= 0.0: spark()
		M.DASH:
			var u0 := clampf((t - d) / DASH.time, 0.0, 1.0); var u1 := clampf(t / DASH.time, 0.0, 1.0); velocity = way * DASH.dist * (covered(u1) - covered(u0)) / d
			world_.dash_over(global_position, way)
			if t < 0.34: for f: Creature in world_.foes: if f.near(global_position, global_position, 0.34): f.bumped(way)
			if ready_cut > 0.0 and t > 0.14 and want_fire(): start_cut()
			elif t >= DASH.time or t >= DASH.free and (dir.length() > 0.3 or queued > 0.0) and not (world_.far_dash and world_.ground(global_position) < 0.30): land()       # over a drop it always goes its full length
		M.CUT:
			var k := clampf(t / 0.07, 0.0, 1.0); global_position = from.lerp(to, k); velocity = Vector3.ZERO
			if k >= 0.5 and not struck.has("it"): struck.it = true; bite_it()
			if t > 0.20 and (dir.length() > 0.2 or queued > 0.0) or t > 0.30: go_(M.RUN); cool = 0.0
		M.FALL:
			sink += 24.0 * d; velocity = velocity.move_toward(Vector3.ZERO, 8.0 * d); global_position += (velocity + Vector3.DOWN * sink) * d
			if t > 0.62: climb()
	if mode in [M.RUN, M.DASH]:
		collision_mask = 1 if mode == M.DASH else 5; velocity.y = 0.0; move_and_slide(); global_position.y = 0.0
		var g: float = world_.ground(global_position)
		if mode == M.RUN and g < 0.16: global_position = world_.keep(global_position, 0.16)      # your own feet never step off
		elif mode == M.RUN and g > 0.5: firm = global_position
	RenderingServer.global_shader_parameter_set("hero_pos", global_position)

func start_dash(dir: Vector3) -> void:
	queued = 0.0; way = dir.normalized() if dir.length() > 0.15 else facing; facing = way; stats.dashes += 1; slipped = false; go_(M.DASH); world_.dash_begins()
	Sfx.play("whisk", -5, 0.08); Fx.dust(global_position, 9, 2.8); get_tree().call_group("litter", "gust", global_position, 1.6, 3.4); streaks()
func streaks() -> void: for i in 3: Fx.trail(global_position, global_position + way * 3.6, i)

## The landing forgives: near an edge you are set on the stone. Only a dash into nothing falls.
func land() -> void:
	cool = DASH.cool; var g: float = world_.ground(global_position)
	if g < 0.30:
		if g > -1.15: var was := global_position; global_position = world_.keep(global_position, 0.38); slide = was - global_position; go_(M.RUN); return
		go_(M.FALL); sink = 0.0; stats.falls += 1; Sfx.play("fall", -8); velocity = way * 3.0; return
	go_(M.RUN)

## A fall costs a moment, never health.
func climb() -> void:
	global_position = world_.keep(firm, 0.7); velocity = Vector3.ZERO; sink = 0.0; guard = maxf(guard, 0.9); go_(M.RUN); cape.settle(); Fx.dust(global_position, 10, 2.2); Sfx.play("land", -8)

# ------------------------------------------------------------------ the lantern
func spark() -> void:
	reload = RELOAD; shooting = 0.45; stats.sparks += 1; var at := global_position + aim * 0.55
	var b: Bolts.Bolt = world_.bolts.add(at, aim * SPARK_SPEED, Bolts.YOURS, 0.12, 0.85, 0.80); kickback = 1.0
	if candle and stats.sparks % 4 == 0 and b: b.great = true; b.harm = 2; b.r = 0.25; kickback = 1.5; Sfx.play("kindle", -7, 0.1)
	Sfx.play("spark%d" % randi_range(1, 3), -9, 0.08); Fx.strike(at + Vector3.UP * 0.8, aim, 0.26, Color("#ffc46a"), 0.07); Fx.kick(-aim, 0.018)

# ------------------------------------------------------------------ the held breath
## A shot reached you. Returns true when it is spent.
func meet(b: Bolts.Bolt, was: Vector3) -> bool:
	var p := global_position; var c := Geometry3D.get_closest_point_to_segment(p, was, b.p); var l := Vector2(p.x - c.x, p.z - c.z).length()
	if mode == M.DASH and t < 0.30:
		if l < 0.62 and not b.seen: b.seen = true; if b.v.normalized().dot(way) < -0.30: slip(); if mirror: turn_back(b)       # into it, not away from it
		return false
	if l > 0.24 + b.r: return false
	return take_hit(b.p - b.v.normalized(), 1, 2.0) == "hit"

## What was thrown at you goes back to somebody, twice as hard.
func turn_back(b: Bolts.Bolt) -> void:
	var it: Creature = world_.lined(global_position, -b.v.normalized(), 14.0); b.v = (flat_to(it) if it else -b.v.normalized()) * maxf(14.0, b.v.length() * 1.5); b.kind = Bolts.YOURS; b.harm = 2; b.r = 0.20; b.life = 1.3; b.age = 0.0; b.p = global_position + Vector3.ZERO; Sfx.play("kindle", 0, 0.08); Fx.strike(global_position + Vector3.UP * 0.8, b.v.normalized(), 0.7, Color("#ffe2ad"), 0.14)

## You went through what was meant for you. The world holds its breath, and the next press is the sword.
func slip() -> void:
	if slipped or frozen: return
	slipped = true; perfects += 1; ready_cut = EDGE; Fx.slow(0.20, 0.62); Sfx.play("inhale", -2, 0.03); world_.hush()
	Fx.burst(global_position + Vector3.UP * 0.8, Color("#ffb45e"), 14, 4.0, 0.035, Vector3.UP, 85.0, 0.0, 0.5)

func start_cut() -> void:
	if mode in [M.CUT, M.FALL, M.DOWN] or ready_cut <= 0.0: return
	ready_cut = 0.0; Fx.slow_left = 0.0; Fx.slow_to = 1.0; Engine.time_scale = 1.0; var hand := auto or bool(world_.hud.touch); var it: Creature = world_.nearest(global_position, 10.5) if hand else world_.lined(global_position, aim, 10.5); var v := it.global_position - global_position if it else aim; v.y = 0
	var on := it != null; var dir := v.normalized() if on else aim; from = global_position; to = from
	for far in ([v.length() + 1.9, v.length() + 1.5, v.length() + 1.1, v.length() - 1.2, v.length() - 1.8, v.length() * 0.5] if on else [5.0, 4.0, 3.0, 2.0, 1.0]):
		var at: Vector3 = from + dir * far
		if far > 0.0 and world_.ground(at) > 0.42 and world_.empty(at): to = at; break
	facing = dir; aim = dir; struck = {"dir": dir, "on": on, "foe": it}; guard = maxf(guard, 0.50); stats.cuts += 1; go_(M.CUT); model.rotation.y = atan2(dir.x, dir.z)
	Sfx.play("stroke", 1, 0.04); Air.shock(from.lerp(to, 0.5), 0.8); get_tree().call_group("litter", "gust", from.lerp(to, 0.5), 3.4, 5.0)
	brush(from - dir * 0.6, from + dir * maxf(from.distance_to(to) + 1.4, v.length() + 1.8 if on else 0.0), 0.95)

func by_hand() -> bool: return auto or bool(world_.hud.touch)          # the hand aims by itself

## It is down and you are beside it: the same press is the sword, and the body goes where you look, or to whoever stands about there.
func swing(it: Small) -> void:
	var v := it.global_position - global_position; v.y = 0; var dir := flat_to(it); from = global_position; to = from
	for far in [v.length() - it.girth - 0.75, v.length() * 0.4]:
		var at: Vector3 = from + dir * far
		if far > 0.05 and world_.ground(at) > 0.42 and world_.empty(at): to = at; break
	var on: Vector3 = world_.way_on(it, dir if by_hand() or v.length() < 0.5 else aim, by_hand()); facing = dir; struck = {"dir": on, "on": true, "foe": it, "swing": true}; guard = maxf(guard, 0.38); stats.swings += 1; reload = 0.30; go_(M.CUT); model.rotation.y = atan2(dir.x, dir.z)
	Sfx.play("stroke", -5, 0.10); var x := dir.cross(Vector3.UP); var p := it.global_position; brush(p + x * 1.5 - dir * 0.7, p - x * 1.5 + dir * 0.2, 0.55)

func bite_it() -> void:
	if not struck.on: return
	if struck.has("swing"): (struck.foe as Small).cut(struck.dir, CUT); rumble(0.6, 0.4, 0.12); Fx.hitstop(80); Fx.shake(0.45); Fx.kick(struck.dir, 0.30); return
	var dir: Vector3 = struck.dir; var first: Creature = struck.foe; first.cut(dir, CUT)
	for f: Creature in world_.foes:                 # and whatever else stood in the way of the brush
		if f != first and f.near(to + dir * 0.8, from, 0.55): f.cut(dir, CUT)
	rumble(0.9, 0.6, 0.18); Fx.hitstop(120); Fx.shake(0.75); Fx.kick(dir, 0.42); world_.panel(); cut_landed.emit()

func rumble(weak: float, strong: float, time: float) -> void: for j in Input.get_connected_joypads(): Input.start_joy_vibration(j, weak, strong, time)

func brush(a: Vector3, b: Vector3, w: float) -> void:
	var cam := get_viewport().get_camera_3d(); var z := cam.global_basis.z; var up := Vector3.UP * 0.85; var x := b - a; x -= z * x.dot(z); var l := x.length()
	if l < 0.1: return
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/brush.gdshader"); s.set_shader_parameter("seed", randf() * 30.0); s.render_priority = 25; m.material_override = s; world_.add_child(m)
	x = x.normalized(); m.global_transform = Transform3D(Basis(x * l, z.cross(x) * w * 2.0, z), (a + b) * 0.5 + up)
	var tw := m.create_tween(); tw.tween_method(func(v: float): s.set_shader_parameter("life", v), 0.0, 1.0, 0.62); tw.tween_callback(m.queue_free)

# ------------------------------------------------------------------ being hit
func take_hit(at: Vector3, dmg: int, push := 5.0) -> String:
	if guard > 0.0 or mode in [M.CUT, M.FALL, M.DOWN] or mode == M.DASH and t < 0.30 or frozen: return "missed"
	var v := global_position - at; v.y = 0; v = v.normalized(); hp = maxi(0, hp - dmg); guard = SAFE; flash = 1.0; shove = v * push; ready_cut = 0.0; stats.hits += 1; var by: String = world_.blame(); stats.by[by] = stats.by.get(by, 0) + 1
	hp_changed.emit(hp); rumble(0.5, 0.9, 0.25); Sfx.play("ouch", 1, 0.04); Fx.hitstop(190); Fx.shake(0.7); Fx.kick(v, 0.35); Fx.blood.hit(global_position + Vector3.UP * 0.8, v, 0.9); Fx.strike(global_position + Vector3.UP * 0.8, v, 1.2, Color(1.25, 0.24, 0.16), 0.22)
	if hp == 0: velocity = v * 7.0; go_(M.DOWN); died.emit()
	return "hit"

## A light that was taken comes home.
func gather() -> void: kickback = 1.6; glow.light_energy += 1.6; Sfx.play("whome", -4, 0.08); Fx.burst(lan.global_position, Color("#ffc46a"), 8, 2.4, 0.03, Vector3.UP, 80.0, -1.0, 0.5); warm_up()
## What comes home mends you: four lights, one flame. Not in the Hart's court.
func warm_up() -> void:
	if not world_.mends() or hp <= 0 or hp >= flames: return
	embers += 1; if embers < share: return
	embers = 0; hp += 1; hp_changed.emit(hp); world_.hud.hurt = 0.0; Sfx.play("kindle", -3, 0.05); Fx.burst(lan.global_position, Color("#ffb45e"), 16, 3.4, 0.04, Vector3.UP, 85.0, -1.0, 0.7)

func stand_up(p: Vector3) -> void:
	global_position = p; firm = p; velocity = Vector3.ZERO; shove = Vector3.ZERO; slide = Vector3.ZERO; hp = flames; embers = 0; guard = 0.0; ready_cut = 0.0; queued = 0.0; reload = 0.0; cool = 0.0; flash = 0.0; sink = 0.0; frozen = false; go_(M.RUN); hp_changed.emit(hp); cape.settle()
	stats = {"hits": 0, "cuts": 0, "sparks": 0, "dashes": 0, "falls": 0, "swings": 0, "by": {}}

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	pose(d); flash = maxf(0.0, flash - d * 5.0); kickback = maxf(0.0, kickback - d * 9.0); slide = slide.lerp(Vector3.ZERO, 1.0 - exp(-18.0 * d)); model.position = Vector3(slide.x, 0, slide.z)
	var warm := ready_cut > 0.0 and mode != M.CUT; var blink := guard > 0.0 and mode == M.RUN and guard < SAFE - 0.05 and int(guard / 0.11) % 2 == 0
	for m in mats:
		if m in paper: continue
		m.set_shader_parameter("flash_color", Color("#ffb04a") if warm or mode == M.DASH else Color(1.0, 0.95, 0.88)); m.set_shader_parameter("flash", maxf(flash, 0.55 if blink else 0.30 + 0.12 * sin(Time.get_ticks_msec() * 0.03) if warm else 0.22 if mode == M.DASH else 0.0))
	glow.global_position = lan.global_position + Vector3(0, 0.12, 0) + facing * 0.1; var now := Air.t; var f := 1.0 + 0.05 * sin(now * 11.0) + 0.04 * sin(now * 27.0)
	for m in paper: m.set_shader_parameter("power", (1.35 + 0.9 * kickback) * float(mode != M.DOWN))
	glow.light_energy = lerpf(glow.light_energy, (0.0 if mode == M.DOWN else 1.9 if warm else 0.95 + 0.28 * kickback) * f, 1.0 - exp(-16.0 * d))

func pose(d: float) -> void:
	var now := Air.t; var flat := Vector2(velocity.x, velocity.z); var spd := flat.length(); var run := clampf(spd / RUN, 0.0, 1.0); var br := sin(now * 2.4); var rate := 26.0; var drop := 0.0; var bob := 0.0
	# legs go where you walk, the chest looks where you aim: walking backwards the stride turns round
	var look := atan2(aim.x, aim.z); var walk := atan2(facing.x, facing.z); var fight := shooting > 0.0 or ready_cut > 0.0; var twist := 0.0; var back := 1.0; var yaw := walk
	if fight and mode == M.RUN:
		if run < 0.1: yaw = look
		else:
			var a := wrapf(walk - look, -PI, PI)
			if absf(a) > 1.85: yaw = walk + PI; back = -1.0
		twist = clampf(rad_to_deg(wrapf(look - yaw, -PI, PI)), -95.0, 95.0)
	if mode == M.RUN: stride += spd * d * 2.25 * back
	var s := sin(stride); var c := cos(stride) * back
	J("Hips", 4 * run * back, 8 * s * run + twist * 0.22); J("Torso", lerpf(4 + br, 15 * back, run), -12 * s * run + twist * 0.50); J("Head", lerpf(-2 - br, -10 * back, run), 5 * s * run + twist * 0.26)
	J("LegR", lerpf(-7, -52 * s - 8, run), -twist * 0.2, -5); J("LegL", lerpf(4, 52 * s - 8, run), -twist * 0.2, 5); J("ShinR", lerpf(8, 40 + 42 * c, run)); J("ShinL", lerpf(6, 40 - 42 * c, run))
	J("ArmR", lerpf(10, 34, run), 0, lerpf(-16, -30, run)); J("ForeR", lerpf(-26, -26, run)); J("HandR", 30, -14)                # the blade trails
	J("ArmL", lerpf(-18 + br * 2, -30 - 12 * s, run), 0, 14); J("ForeL", lerpf(-36, -44, run)); J("HandL", 0)
	if fight: J("ArmL", -92 + 26 * kickback, 4, 4); J("ForeL", -10 - 34 * kickback)
	drop = 0.02 + 0.05 * run; bob = absf(s) * 0.055 * run + br * 0.006
	if mode == M.RUN and run > 0.4 and int(stride / PI) != last_step: last_step = int(stride / PI); Sfx.play("step%d" % randi_range(1, 3), -15, 0.15); Fx.dust(global_position, 2, 0.9)
	model.scale = Vector3.ONE * 0.78
	match mode:
		M.DASH:                       # low, one leg reaching, everything loose streaming behind
			var u := clampf(t / DASH.time, 0.0, 1.0); var k := 1.0 - smoothstep(0.45, 1.0, u); rate = 46.0; drop = 0.24 * k + 0.03; yaw = walk
			J("Hips", 26 * k); J("Torso", 34 * k + 8); J("Head", -34 * k); J("LegR", -88 * k); J("ShinR", 62 * k + 8); J("LegL", 62 * k); J("ShinL", 34 * k + 8); J("ArmR", 62 * k, 0, -44); J("ForeR", -12); J("HandR", 22); J("ArmL", 44 * k, 0, 48); J("ForeL", -20)
			var st := 1.0 + 0.28 * k * sin(minf(u * 5.0, 1.0) * PI * 0.5); model.scale = Vector3(0.78 / sqrt(st), 0.78 / sqrt(st), 0.78 * st)
		M.CUT:                        # already past it
			rate = 60.0; drop = 0.24; yaw = walk; J("Hips", 10, 20); J("Torso", 26, 46); J("Head", -14, -50); J("ArmR", -70, 74, -10); J("ForeR", -6); J("HandR", 78); J("ArmL", 40, 0, 54); J("ForeL", -40); J("LegR", -70, 0, -8); J("ShinR", 66); J("LegL", 52, 0, 8); J("ShinL", 26)
		M.FALL: J("Torso", -26, 18 * sin(now * 14.0)); J("ArmR", -150, 0, -40 + 30 * sin(now * 21.0)); J("ArmL", -150, 0, 40 + 30 * sin(now * 19.0)); J("LegR", -40 * sin(now * 17.0)); J("LegL", 40 * sin(now * 17.0)); J("ShinR", 50); J("ShinL", 50); model.scale = Vector3.ONE * 0.78 * clampf(1.3 - t * 1.6, 0.05, 1.0)
		M.DOWN: rate = 12.0; drop = 0.52; J("Torso", 58, 20); J("Head", 30); J("LegR", -80); J("ShinR", 120); J("LegL", -30); J("ShinL", 70); J("ArmR", -40, 0, -50); J("ArmL", -20, 0, 60)
	if holding: J("Hips", 0); J("Torso", -8); J("Head", -16); J("ArmR", -168, 0, -12); J("ForeR", -14); J("HandR", 20); J("ArmL", -168, 0, 12); J("ForeL", -14)
	elif mode == M.RUN and guard > SAFE - 0.28 and guard < SAFE + 0.1: J("Torso", -22, 14); J("Head", -16); J("ArmR", -30, 0, -58); J("ArmL", -30, 0, 58)
	var q := 1.0 - exp(-rate * d)
	for n in want:
		if n in ["Lantern", "Shield", "SwordTip"]: continue
		var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Hips.position.y = lerpf(joints.Hips.position.y, rest.Hips.y - drop + bob, q); model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-(40.0 if mode != M.RUN else 24.0) * d))
	lan.global_basis = Basis(Vector3.UP, model.rotation.y) * Basis(Vector3.RIGHT, 0.10 * sin(now * 1.9) - 0.5 * kickback) * Basis(Vector3.BACK, 0.18 * s * run) * Basis.from_scale(Vector3.ONE * 0.94)
