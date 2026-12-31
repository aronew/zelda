class_name Hunter extends Hero
## You, and one sword. Walk, dash, strike.
## A blow puts a small one on its back, the next sends it flying, and whoever it meets goes down too. Held back for a moment, the swing goes all the way round and everything flies at once.
## What is shot at you can be struck back. Blood fills the flask: drink of it and a heart mends, or keep it till it is full.
## Units are game units and seconds. Movement has no run-up: a hit should always be your own mistake.
const RUN := 6.0
const DASH := {dist = 4.5, time = 0.48, free = 0.29, cool = 0.09}      # free: from here on your feet are your own again
const CURVE := [1.0, 0.26, 0.1, 0.666]           # speed at the start, at the bend, at the end, and where the bend is
const FULL := 3                                   # hearts at the beginning
const SAFE := 1.7                                 # after a hit nothing can hurt you for this long
const EDGE := 1.1                                 # how long the long cut waits for you
const CUT := 15                                   # what it does: one light, exactly
const GREAT := 4
## Edge on, edge off, next blow from, feet free from, reach, half the arc in degrees, longest step in, harm.
const STROKES := {1: [0.05, 0.14, 0.20, 0.27, 2.35, 105.0, 1.9, 5.0], 2: [0.05, 0.14, 0.20, 0.27, 2.35, 105.0, 1.9, 5.0], 3: [0.08, 0.20, 0.33, 0.40, 2.75, 180.0, 2.1, 7.0], GREAT: [0.06, 0.22, 0.30, 0.38, 3.30, 180.0, 0.9, 15.0]}
## What a landed blow does to the picture: how long the world stands still (ms), how far the screen jumps along the blow, how many times it swings, for how long, and how much it trembles after that.
const HITS := {"blow": [50, 0.17, 4.0, 0.20, 0.0], "third": [75, 0.28, 5.0, 0.27, 0.0], "last": [95, 0.40, 6.0, 0.38, 0.30], "great": [115, 0.46, 6.0, 0.42, 0.42], "stone": [40, 0.09, 3.0, 0.12, 0.0], "boss": [45, 0.12, 3.0, 0.15, 0.0]}
const WIND := 0.48                                # pressed this long, the next swing is the great one
const FLASK := 90.0
const GULP := 30.0                                # of blood, for one heart
const MENDS := 0.95                               # seconds of standing about
const HOUR := {"time": 3.2, "far": 9.5, "stroke": 0.09, "slow": 0.06, "over": 4.2}      # the red hour, in real seconds
const WARM := Color("#ffe6bd")
enum M { RUN, DASH, CUT, FALL, DOWN, BLOW, HOUR }
signal cut_landed

var hearts := FULL
var mode := M.RUN
var way := Vector3(0, 0, -1)                      # of the dash
var aim := Vector3(0, 0, -1)
var cool := 0.0
var queued := 0.0                                 # a dash pressed a little early is kept
var asked := 0.0                                  # so is a blow
var wind := 0.0                                   # how long the sword has been held back
var guard := 0.0                                  # safe after a hit or a fall
var ready_cut := 0.0
var firm := Vector3.ZERO                          # last good footing
var slide := Vector3.ZERO                         # where the picture still is, when the feet were set somewhere better
var shove := Vector3.ZERO
var step_in := 0.0                                # what is left of the step into a blow
var hot := 0.0                                    # a blow has just been struck: the chest still looks that way
var blood := 0.0
var drinking := 0.0
var auto := false                                 # aim by itself: keys only, or a phone
var thumb := false                                # a phone's sword button is down
var thumb_mend := false
var holding := false                              # something new, up over your head
var hour := {}
# what the board gives you (board.gd)
var reach_more := 1.0
var wind_less := 1.0
var hour_known := false
var thirst := 1.0
var gulp_fast := 1.0
var edge_dash := false                            # the dash itself cuts
var last_stand := false                           # with one heart left every blow is a great one
var follow := false                               # the first blow out of a dash is one too
var quick := 1.0                                  # on foot
var dash_more := 1.0
var dashed := 0.0                                 # how long that first blow still counts as one
var spun := 0.0
var stats := {}
var bot: Object = null                            # a test player writes these instead of the keys
var bot_move := Vector3.ZERO
var bot_aim := Vector3.ZERO
var bot_hold := false
var bot_mend := false
var world_: Node3D

func _ready() -> void:
	super(); hp = hearts; world_ = Fx.world; count_anew()
	joints.Shield.visible = false; joints.Lantern.visible = false; (joints.SwordTip.get_parent() as Node3D).scale = Vector3(1.25, 1.25, 1.22)
	glow.shadow_enabled = not (OS.has_feature("web") and DisplayServer.is_touchscreen_available()); glow.shadow_bias = 0.08; glow.omni_attenuation = 0.9; glow.omni_range = 6.4
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the light is where you are
	collision_mask = 5; firm = global_position; aim = facing
func count_anew() -> void: stats = {"hits": 0, "cuts": 0, "blows": 0, "greats": 0, "dashes": 0, "falls": 0, "flew": 0, "back": 0, "mends": 0, "hours": 0, "by": {}}

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("dash") and not e.is_echo(): press_dash()
	if e.is_action_pressed("fire") and not e.is_echo(): press_blow()
	if e.is_action_pressed("storm") and not e.is_echo(): start_hour()
	if e is InputEventMouseMotion and e.relative.length() > 1.0 or e is InputEventMouseButton: auto = false
	elif e is InputEventKey and e.physical_keycode in [KEY_J, KEY_X]: auto = true

func press_dash() -> void: queued = 0.22
func press_blow() -> void: asked = 0.24
func presses() -> bool: return asked > 0.0

# ------------------------------------------------------------------ hands
func want_move() -> Vector3:
	if frozen: return Vector3.ZERO
	return bot_move if bot else input_dir()
func holds() -> bool: return not frozen and (bot_hold if bot else thumb or Input.is_action_pressed("fire"))
func wants_mend() -> bool: return not frozen and not world_.at_hand() and (bot_mend if bot else thumb_mend or Input.is_action_pressed("mend"))
func by_hand() -> bool: return auto or bool(world_.hud.touch)          # the hand aims by itself

func find_aim() -> void:
	if bot: aim = bot_aim.normalized() if bot_aim.length() > 0.1 else aim; return
	var pad := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down"); var move := input_dir()
	if pad.length() > 0.35: aim = Vector3(pad.x, 0, pad.y).normalized(); auto = false; padded = 1.0
	elif padded > 0.0 or by_hand():              # no hand on the aim: whoever you walk towards, or whoever is closest
		var it: Creature = world_.meant(global_position, move, 7.0); aim = flat_to(it) if it else move.normalized() if move.length() > 0.2 else facing
	else:
		var cam := get_viewport().get_camera_3d(); var m := get_viewport().get_mouse_position(); var o := cam.project_ray_origin(m); var r := cam.project_ray_normal(m)
		if r.y < -0.05: var at := o + r * ((0.72 - o.y) / r.y); var v := at - global_position; v.y = 0; if v.length() > 0.25: aim = v.normalized()
var padded := 0.0                                 # a stick was the last thing that aimed
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.relative.length() > 1.0: padded = 0.0
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.4: padded = 1.0
func flat_to(n: Node3D) -> Vector3: var v := n.global_position - global_position; v.y = 0; return v.normalized() if v.length() > 0.01 else facing

# ------------------------------------------------------------------ feet
func go_(m: M) -> void: mode = m; t = 0.0

## Share of the dash covered after share u of its time: a burst, then a landing.
static func covered(u: float) -> float:
	var a: float = CURVE[0]; var b: float = CURVE[1]; var c: float = CURVE[2]; var k: float = CURVE[3]; var full_ := (a + b) * 0.5 * k + (b + c) * 0.5 * (1.0 - k)
	if u < k: return (a * u + (b - a) * u * u / (2.0 * k)) / full_
	var w := u - k; return ((a + b) * 0.5 * k + b * w + (c - b) * w * w / (2.0 * (1.0 - k))) / full_

func _physics_process(d: float) -> void:
	t += d; cool -= d; queued -= d; asked -= d; guard -= d; ready_cut -= d; hot -= d; chain_t -= d; dashed -= d; spun -= d; shove = shove.move_toward(Vector3.ZERO, 26.0 * d); if chain_t <= 0.0: chain = 0
	if mode == M.DOWN: velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * d)); move_and_slide(); global_position = world_.keep(global_position, 0.3); global_position.y = 0.0; return
	var dir := want_move(); find_aim(); hold_back(d)
	match mode:
		M.RUN:
			var slow := 0.34 if drink_on(d) else 0.72 if wind > 0.24 else 1.0; velocity = dir * RUN * quick * slow + shove
			if dir.length() > 0.1: facing = dir.normalized()
			if queued > 0.0 and cool <= 0.0 and not frozen: start_dash(dir)
			elif not frozen: act()
		M.BLOW: blow(dir, d)
		M.DASH:
			var u0 := clampf((t - d) / DASH.time, 0.0, 1.0); var u1 := clampf(t / DASH.time, 0.0, 1.0); velocity = way * DASH.dist * dash_more * (covered(u1) - covered(u0)) / d
			world_.dash_over(global_position, way)
			if t < 0.34: for f: Creature in world_.foes: if f.near(global_position, global_position, 0.34): f.bumped(way, edge_dash)
			var over: bool = world_.far_dash and world_.ground(global_position) < 0.30       # over a drop it always goes its full length
			if presses() and t > 0.13 and not over: act()
			if mode == M.DASH and (t >= DASH.time or t >= DASH.free and (dir.length() > 0.3 or queued > 0.0) and not over): land()
		M.CUT:
			var k := clampf(t / 0.07, 0.0, 1.0); global_position = from.lerp(to, k); velocity = Vector3.ZERO
			if k >= 0.5 and not struck.has("it"): struck.it = true; bite_it()
			if t > 0.20 and (dir.length() > 0.2 or queued > 0.0 or presses()) or t > 0.30: go_(M.RUN); cool = 0.0
		M.FALL:
			sink += 24.0 * d; velocity = velocity.move_toward(Vector3.ZERO, 8.0 * d); global_position += (velocity + Vector3.DOWN * sink) * d
			if not gone_in and global_position.y < -1.6 and world_.swallow(global_position): gone_in = true; model.visible = false
			if t > 0.62 + 0.25 * float(gone_in): climb()
		M.HOUR: hour_goes(d / maxf(Engine.time_scale, 0.001))
	if mode in [M.RUN, M.DASH, M.BLOW]:
		collision_mask = 1 if mode == M.DASH else 5; velocity.y = 0.0; move_and_slide(); global_position.y = 0.0
		var g: float = world_.ground(global_position)
		if mode != M.DASH and g < 0.16: global_position = world_.keep(global_position, 0.16); step_in = 0.0      # your own feet never step off
		elif mode == M.RUN and g > 0.5: firm = global_position
	RenderingServer.global_shader_parameter_set("hero_pos", global_position)

func start_dash(dir: Vector3) -> void:
	queued = 0.0; drinking = 0.0; way = dir.normalized() if dir.length() > 0.15 else facing; facing = way; stats.dashes += 1; slipped = false; go_(M.DASH); world_.dash_begins()
	Sfx.play("whisk", -5, 0.08); Fx.dust(global_position, 9, 2.8); get_tree().call_group("litter", "gust", global_position, 1.6, 3.4); for i in 3: Fx.trail(global_position, global_position + way * 3.6, i)

## The landing forgives: near an edge you are set on the stone. Only a dash into nothing falls.
func land() -> void:
	cool = DASH.cool; dashed = 0.35; var g: float = world_.ground(global_position)
	if g < 0.30:
		if g > -1.15: var was := global_position; global_position = world_.keep(global_position, 0.38); slide = was - global_position; go_(M.RUN); return
		go_(M.FALL); sink = 0.0; wind = 0.0; full = false; stats.falls += 1; Sfx.play("fall", -8); velocity = way * 3.0; return
	go_(M.RUN)

## A fall costs a moment, never health.
var gone_in := false                              # into fire: for a moment there is nothing of you to see
func climb() -> void:
	if gone_in: gone_in = false; model.visible = true; Fx.burst(world_.keep(firm, 0.7) + Vector3.UP * 0.8, Color("#3a2b28"), 16, 1.5, 0.15, Vector3.UP, 40.0, -1.6, 1.3)
	global_position = world_.keep(firm, 0.7); velocity = Vector3.ZERO; sink = 0.0; guard = maxf(guard, 0.9); go_(M.RUN); cape.settle(); Fx.dust(global_position, 10, 2.2); Sfx.play("land", -8)

# ------------------------------------------------------------------ the sword
## The button is down: the sword goes back. Down long enough, and the next swing is the great one, whenever you let go.
func hold_back(d: float) -> void:
	if mode in [M.CUT, M.FALL, M.HOUR]: wind = 0.0; full = false; return
	if holds():
		wind += d
		if wind >= WIND * wind_less and not full: full = true; Sfx.play("ready", -7, 0.04); Fx.strike(joints.SwordTip.global_position, Vector3.UP, 0.8, Color(1.25, 0.82, 0.36), 0.22)
	elif not full: wind = 0.0

## Whatever your hand wants now that it is free: the long cut, the great swing, or the next blow.
func act() -> void:
	if ready_cut > 0.0 and presses(): start_cut()
	elif full and not holds(): start_blow(GREAT)
	elif presses():
		var spin := follow and spun <= 0.0 and (dashed > 0.0 or mode == M.DASH); if spin: spun = 1.1
		start_blow(GREAT if spin or last_stand and hp == 1 else chain % 3 + 1)

func start_blow(kind: int) -> void:
	asked = 0.0; drinking = 0.0; var b: Array = STROKES[kind]; var it := whom(b[4] * reach_more + b[6]); var dir := flat_to(it) if it else aim; if kind == GREAT: wind = 0.0; full = false; stats.greats += 1
	facing = dir; combo = kind; struck = {"n": 0}; chain = 0 if kind == GREAT else chain + 1; chain_t = 0.62; hot = 0.55; stats.blows += 1; go_(M.BLOW); model.rotation.y = atan2(dir.x, dir.z)
	step_in = clampf(it.global_position.distance_to(global_position) - it.girth - 1.05, 0.0, b[6]) if it else 0.45 if want_move().length() < 0.2 else 0.8         # in just as far as it takes
	Sfx.play("swing%d" % (3 if kind >= 3 else kind), -3 if kind < 3 else -1, 0.08)

## Whom do you mean? Close counts for more than exact.
func whom(far: float) -> Creature:
	var best: Creature = null; var l := INF; var wide := 180.0 if by_hand() or padded > 0.0 else 40.0
	for f: Creature in world_.foes:
		if not f.shows(): continue
		var v := f.global_position - global_position; v.y = 0; var m := v.length() - f.girth; if m > far: continue
		var a := rad_to_deg(aim.angle_to(v)) if v.length() > 0.05 else 0.0; if a > wide and m > 0.5: continue
		if a + 9.0 * m < l: l = a + 9.0 * m; best = f
	return best

func blow(dir: Vector3, d: float) -> void:
	var b: Array = STROKES[combo]; var go := minf(step_in, 21.0 * d); step_in -= go; velocity = facing * go / d + dir * RUN * (0.42 if t < b[1] else 0.72) + shove
	if t >= b[0] and not struck.has("drawn"): struck.drawn = true; draw_arc_(b)
	if t >= b[0] and t <= b[1]: find_flesh(b)
	if queued > 0.0 and cool <= 0.0: start_dash(dir)              # out of any swing, at any time
	elif t >= b[2] and presses(): act()
	elif t >= b[3]: go_(M.RUN)

func find_flesh(b: Array) -> void:
	var far: float = b[4] * reach_more; var great := combo == GREAT
	for f: Creature in world_.foes.duplicate():
		if struck.has(f) or not f.can_be_struck(): continue
		var v := f.global_position - global_position; v.y = 0; var l := v.length() - f.girth
		if l > far or l > 0.55 and rad_to_deg(facing.angle_to(v)) > b[5]: continue
		struck[f] = true; land_on(f, v.normalized() if v.length() > 0.05 else facing, b[7], great)
	for s: Bolts.Bolt in world_.bolts.all:
		if s.kind != Bolts.ITS or s.v == Vector3.ZERO: continue
		var v := s.p - global_position; v.y = 0; if v.length() < far + 0.35 and (great or v.length() < 0.9 or rad_to_deg(facing.angle_to(v)) < b[5]): turn_back(s)
	world_.sword(global_position, facing, far, b[5], great, struck)

func land_on(f: Creature, v: Vector3, n: float, great: bool) -> void:
	var on := v; if f is Small: on = world_.way_on(f, v if great else aim if not by_hand() else v, by_hand() or great)
	var stone := f is Hermit and not (f as Hermit).open()
	var flew: bool = f.blow(v, on, n, great); drink(9.0 if flew else 3.0); struck.n += 1; if flew: stats.flew += 1
	Fx.strike(global_position + v * minf(1.5, f.global_position.distance_to(global_position) * 0.8) + Vector3.UP * 0.8, v, 1.5 if great else 1.15 if flew else 0.8); rumble(0.4 if flew else 0.2, 0.7 if great else 0.2, 0.10)
	if struck.n > 1: return
	var h: Array = HITS["great" if great else "last" if flew else "boss" if f is Hart else "stone" if stone else "third" if combo == 3 else "blow"]
	Fx.hitstop(h[0]); Fx.jolt(v, h[1], h[2], h[3]); if h[4] > 0.0: Fx.shake(h[4])
	if great or flew: Sfx.play("crunch", -4 if great else -8, 0.1)

func draw_arc_(b: Array) -> void:
	var r: float = b[4] * reach_more
	match combo:
		1: Fx.slash(model, r * 1.17, -1.95, 1.45, WARM, 0.22, 0.95, 0.62, 0.10)
		2: Fx.slash(model, r * 1.19, 1.95, -1.45, WARM, 0.22, 1.00, 0.64, -0.12)
		3: Fx.slash(model, r * 1.17, -3.3, 2.6, WARM, 0.30, 0.95, 0.75)
		GREAT: Fx.slash(model, r * 1.19, -3.4, 2.9, Color("#ffc46a"), 0.36, 1.25, 0.95); Fx.slash(model, r * 0.95, -0.2, 5.8, WARM, 0.36, 1.0, 0.55); Air.shock(global_position, 0.5); Fx.dust(global_position, 12, 3.6)
	get_tree().call_group("litter", "gust", global_position + facing, 1.6 + 0.5 * float(combo >= 3), 3.6 if combo < GREAT else 6.0)

## What was thrown at you goes back to somebody. Struck back it is quicker, and it knocks over whoever it meets.
func turn_back(s: Bolts.Bolt) -> void:
	var to_ := aim; var it: Creature = world_.lined(global_position, aim, 17.0)
	if it and (by_hand() or rad_to_deg(aim.angle_to(flat_to(it))) < 34.0): to_ = flat_to(it)
	s.v = to_ * 21.0; s.kind = Bolts.YOURS; s.harm = 5; s.r = 0.22; s.life = 1.2; s.age = 0.0; s.p = global_position + facing * 0.9; stats.back += 1; drink(2.0); struck.back = struck.get("back", 0) + 1
	if struck.back > 1: s.v = s.v.rotated(Vector3.UP, 0.16 * (struck.back / 2) * (1 if struck.back % 2 else -1)); return
	Fx.hitstop(40); Fx.jolt(to_, 0.10, 3.0, 0.14); Sfx.play("clank", -7, 0.1); Fx.strike(s.p + Vector3.UP * 0.8, to_, 0.95, Color("#ffd58a"), 0.13); world_.returned(s)

# ------------------------------------------------------------------ the held breath
## A shot reached you. Returns true when it is spent.
func meet(b: Bolts.Bolt, was: Vector3) -> bool:
	if mode == M.HOUR: return false
	var p := global_position; var c := Geometry3D.get_closest_point_to_segment(p, was, b.p); var l := Vector2(p.x - c.x, p.z - c.z).length()
	if mode == M.DASH and t < 0.30:
		if l < 0.62 and not b.seen: b.seen = true; if b.v.normalized().dot(way) < -0.30: slip()       # into it, not away from it
		return false
	if l > 0.24 + b.r: return false
	return take_hit(b.p - b.v.normalized(), 1, 2.0) == "hit"

## You went through what was meant for you. The world holds its breath, and the next press is the long cut.
func slip() -> void:
	if slipped or frozen: return
	slipped = true; perfects += 1; ready_cut = EDGE; asked = 0.0; drink(8.0); Sfx.play("inhale", -2, 0.03); world_.hush()
	if world_.foes.any(func(f: Creature) -> bool: return f is Hart and f.here() and f.shows()): Fx.slow(0.20, 0.62)
	else: Fx.slow(0.25, 0.32)                          # with the small ones it is over in a wink: they come often, and must never seem to wade
	Fx.burst(global_position + Vector3.UP * 0.8, Color("#ffb45e"), 14, 4.0, 0.035, Vector3.UP, 85.0, 0.0, 0.5)

func start_cut() -> void:
	if mode in [M.CUT, M.FALL, M.DOWN, M.HOUR] or ready_cut <= 0.0: return
	ready_cut = 0.0; asked = 0.0; wind = 0.0; full = false; Fx.slow_left = 0.0; Fx.slow_to = 1.0; Engine.time_scale = 1.0; var it: Creature = world_.nearest(global_position, 10.5) if by_hand() else world_.lined(global_position, aim, 10.5); var v := it.global_position - global_position if it else aim; v.y = 0
	var on := it != null; var dir := v.normalized() if on else aim; from = global_position; to = from
	for far in ([v.length() + 1.9, v.length() + 1.5, v.length() + 1.1, v.length() - 1.2, v.length() - 1.8, v.length() * 0.5] if on else [5.0, 4.0, 3.0, 2.0, 1.0]):
		var at: Vector3 = from + dir * far
		if far > 0.0 and world_.ground(at) > 0.42 and world_.empty(at): to = at; break
	facing = dir; aim = dir; struck = {"dir": dir, "on": on, "foe": it}; guard = maxf(guard, 0.50); stats.cuts += 1; hot = 0.6; go_(M.CUT); model.rotation.y = atan2(dir.x, dir.z)
	Sfx.play("stroke", 1, 0.04); Air.shock(from.lerp(to, 0.5), 0.8); get_tree().call_group("litter", "gust", from.lerp(to, 0.5), 3.4, 5.0)
	brush(from - dir * 0.6, from + dir * maxf(from.distance_to(to) + 1.4, v.length() + 1.8 if on else 0.0), 0.95)

func bite_it() -> void:
	var hit_: bool = world_.cut_things(from, to, struck.dir)
	if not struck.on: if hit_: Fx.hitstop(90); Fx.shake(0.5)
	if not struck.on: return
	var dir: Vector3 = struck.dir; var first: Creature = struck.foe; if is_instance_valid(first): first.cut(dir, CUT); drink(9.0)
	for f: Creature in world_.foes.duplicate():     # and whatever else stood in the way of the brush
		if f != first and f.near(to + dir * 0.8, from, 0.55): f.cut(dir, CUT)
	rumble(0.9, 0.6, 0.18); Fx.hitstop(120); Fx.shake(0.75); Fx.jolt(dir, 0.50, 6.0, 0.42); world_.panel(); cut_landed.emit()

func rumble(weak: float, strong: float, time: float) -> void: for j in Input.get_connected_joypads(): Input.start_joy_vibration(j, weak, strong, time)

func brush(a: Vector3, b: Vector3, w: float, time := 0.62) -> void:
	var cam := get_viewport().get_camera_3d(); var z := cam.global_basis.z; var up := Vector3.UP * 0.85; var x := b - a; x -= z * x.dot(z); var l := x.length()
	if l < 0.1: return
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/brush.gdshader"); s.set_shader_parameter("seed", randf() * 30.0); s.render_priority = 25; m.material_override = s; world_.add_child(m)
	x = x.normalized(); m.global_transform = Transform3D(Basis(x * l, z.cross(x) * w * 2.0, z), (a + b) * 0.5 + up)
	var tw := m.create_tween(); tw.tween_method(func(v: float): s.set_shader_parameter("life", v), 0.0, 1.0, time); tw.tween_callback(m.queue_free)

# ------------------------------------------------------------------ blood
func drink(n: float) -> void:
	var was := int(blood / GULP); blood = minf(FLASK, blood + n * thirst)
	if int(blood / GULP) > was: Sfx.play("gulp", -9 + 2 * int(blood / GULP), 0.03); world_.hud.gulp = 1.0
## Held down, it mends one heart after another. Anything else you do puts the flask away again.
func drink_on(d: float) -> bool:
	if not wants_mend() or blood < GULP or hp >= hearts or guard > SAFE - 0.35: drinking = 0.0; return false
	if drinking == 0.0: Sfx.play("draught", -6, 0.05)
	drinking += d
	if drinking >= MENDS * gulp_fast:
		drinking = 0.0; blood -= GULP; hp += 1; stats.mends += 1; hp_changed.emit(hp); world_.hud.hurt = 0.0; Sfx.play("heal", -6, 0.04); Fx.burst(global_position + Vector3.UP * 0.9, Color("#b5352f"), 18, 3.6, 0.04, Vector3.UP, 85.0, -1.0, 0.7); Air.shock(global_position, 0.3)
	return true

# ------------------------------------------------------------------ the red hour
## The flask is full and you spill all of it. The world stands still, and every press is a stroke through whatever is in the way. Then it moves again.
func start_hour() -> void:
	if not hour_known or blood < FLASK or frozen or mode in [M.CUT, M.FALL, M.DOWN, M.HOUR]: return
	blood = 0.0; drinking = 0.0; ready_cut = 0.0; asked = 0.0; stats.hours += 1; go_(M.HOUR); velocity = Vector3.ZERO; hour = {"left": HOUR.time, "hit": {}, "k": 1.0, "n": 0}; guard = 9.0
	Fx.slow(HOUR.slow, HOUR.time + 1.0); Sfx.play("inhale", 2, 0.0); Sfx.play("roar", -3, 0.02); world_.hud.hour = 1.0; world_.panel()
func hour_goes(real: float) -> void:
	hour.left -= real; velocity = Vector3.ZERO
	if hour.k < 1.0:
		hour.k = minf(1.0, hour.k + real / HOUR.stroke); global_position = (hour.a as Vector3).lerp(hour.b, hour.k); return
	if asked > 0.0 and hour.left > 0.05: hour_stroke()
	elif hour.left <= 0.0: hour_ends()
func hour_stroke() -> void:
	asked = 0.0; var a := global_position; var b := a
	if by_hand() or padded > 0.0:                  # it finds whoever has had the fewest
		var best: Creature = null; var l := INF
		for f: Creature in world_.foes: if f.here() and f.global_position.distance_to(a) < HOUR.far: var m: float = 20.0 * hour.hit.get(f, 0) + f.global_position.distance_to(a); if m < l: l = m; best = f
		if best: aim = flat_to(best)
	var last := 0.0; var s := 0.0
	while s < HOUR.far:                             # as far as there is ground, and over drops that are not too wide
		s += 0.25; var q := a + aim * s
		if not world_.empty(q): break
		if world_.ground(q) > 0.42: last = s
		elif s - last > HOUR.over: break
	b = a + aim * last; hour.a = a; hour.b = b; hour.k = 0.0; hour.n += 1; facing = aim; model.rotation.y = atan2(aim.x, aim.z); struck = {}
	for f: Creature in world_.foes:
		if not f.here(): continue
		var c := Geometry3D.get_closest_point_to_segment(f.global_position, a, b + aim * 1.2)
		if Vector2(f.global_position.x - c.x, f.global_position.z - c.z).length() < f.girth + 0.95: hour.hit[f] = hour.hit.get(f, 0) + 1; Fx.strike(f.global_position + Vector3.UP * 0.9, aim, 1.2, Color(1.25, 0.24, 0.16), 0.02)
	brush(a - aim * 0.8, b + aim * 1.4, 0.8, 0.10); Sfx.play("stroke", -1, 0.12); Fx.shake(0.25)
func hour_ends() -> void:
	Fx.slow_left = 0.0; Fx.slow_to = 1.0; Engine.time_scale = 1.0; guard = 0.7; asked = 0.0; go_(M.RUN); world_.hud.hour = 0.0; var n := 0
	for f: Creature in hour.hit:
		if not is_instance_valid(f) or f.dead: continue
		n += 1; var v := f.global_position - global_position; v.y = 0; v = v.normalized() if v.length() > 0.1 else facing; f.hour(v, hour.hit[f])
	if n > 0: Fx.hitstop(190); Fx.shake(0.9); Fx.jolt(facing, 0.55, 7.0, 0.50); world_.panel(); Sfx.play("crunch", 1, 0.03); Sfx.play("wet", 0, 0.05); rumble(1.0, 1.0, 0.3)

# ------------------------------------------------------------------ being hit
func take_hit(at: Vector3, dmg: int, push := 5.0) -> String:
	if guard > 0.0 or mode in [M.CUT, M.FALL, M.DOWN, M.HOUR] or mode == M.DASH and t < 0.30 or frozen: return "missed"
	var v := global_position - at; v.y = 0; v = v.normalized(); hp = maxi(0, hp - dmg); guard = SAFE; flash = 1.0; shove = v * push; ready_cut = 0.0; wind = 0.0; full = false; drinking = 0.0; stats.hits += 1; var by: String = world_.blame(); stats.by[by] = stats.by.get(by, 0) + 1; if mode == M.BLOW: go_(M.RUN)
	hp_changed.emit(hp); rumble(0.5, 0.9, 0.25); Sfx.play("ouch", 1, 0.04); Fx.hitstop(190); Fx.shake(0.7); Fx.kick(v, 0.35); Fx.blood.hit(global_position + Vector3.UP * 0.8, v, 0.9); Fx.strike(global_position + Vector3.UP * 0.8, v, 1.2, Color(1.25, 0.24, 0.16), 0.22)
	if hp == 0: velocity = v * 7.0; go_(M.DOWN); died.emit()
	else: world_.wounded(v)
	return "hit"

func stand_up(p: Vector3) -> void:
	global_position = p; firm = p; velocity = Vector3.ZERO; shove = Vector3.ZERO; slide = Vector3.ZERO; hp = hearts; guard = 0.0; ready_cut = 0.0; queued = 0.0; asked = 0.0; wind = 0.0; full = false; chain = 0; cool = 0.0; flash = 0.0; sink = 0.0; drinking = 0.0; step_in = 0.0; frozen = false; go_(M.RUN); hp_changed.emit(hp); cape.settle(); count_anew()

# ------------------------------------------------------------------ the picture
func _process(d: float) -> void:
	pose(d); flash = maxf(0.0, flash - d * 5.0); slide = slide.lerp(Vector3.ZERO, 1.0 - exp(-18.0 * d)); model.position = Vector3(slide.x, 0, slide.z)
	var warm := (ready_cut > 0.0 or full) and mode != M.CUT or mode == M.HOUR; var blink := guard > 0.0 and mode in [M.RUN, M.BLOW] and guard < SAFE - 0.05 and int(guard / 0.11) % 2 == 0
	for m in mats:
		m.set_shader_parameter("flash_color", Color("#ffb04a") if warm or mode == M.DASH else Color("#d2453a") if drinking > 0.0 else Color(1.0, 0.95, 0.88)); m.set_shader_parameter("flash", maxf(flash, 0.55 if blink else 0.26 + 0.12 * sin(Time.get_ticks_msec() * 0.03) if warm else 0.22 if mode == M.DASH else 0.34 * drinking / MENDS))
	glow.global_position = global_position + Vector3(slide.x, 0.88, slide.z) + facing * 0.28; var now := Air.t; var f := 1.0 + 0.04 * sin(now * 7.0) + 0.02 * sin(now * 17.0)
	glow.light_energy = lerpf(glow.light_energy, (0.0 if mode == M.DOWN else 1.9 if warm else 0.95) * f, 1.0 - exp(-16.0 * d))

func pose(d: float) -> void:
	var now := Air.t; var flat := Vector2(velocity.x, velocity.z); var spd := flat.length(); var run := clampf(spd / RUN, 0.0, 1.0); var br := sin(now * 2.4); var rate := 26.0; var drop := 0.0; var bob := 0.0; var spin := 0.0
	# legs go where you walk, the chest looks where you strike: walking backwards the stride turns round
	var look := atan2(aim.x, aim.z); var walk := atan2(facing.x, facing.z); var held_back := wind > 0.24 and mode == M.RUN; var fight := hot > 0.0 or ready_cut > 0.0 or held_back; var twist := 0.0; var back := 1.0; var yaw := walk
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
	J("ArmL", lerpf(2 + br * 2, 44 * s, run), 0, lerpf(12, 18, run)); J("ForeL", lerpf(-20, -62, run)); J("HandL", 0)
	drop = 0.02 + 0.05 * run; bob = absf(s) * 0.055 * run + br * 0.006
	if mode == M.RUN and run > 0.4 and int(stride / PI) != last_step: last_step = int(stride / PI); Sfx.play("step%d" % randi_range(1, 3), -15, 0.15); Fx.dust(global_position, 2, 0.9)
	model.scale = Vector3.ONE * 0.78
	if held_back:                     # wound up behind the hip, blade low, waiting
		var u := clampf(wind / (WIND * wind_less), 0.0, 1.0); var q2 := 1.5 * sin(now * 46.0) * float(full); drop += 0.08 * u; J("Torso", 18 + q2, twist * 0.5 - 52 * u); J("Head", -8, twist * 0.26 + 48 * u); J("ArmR", 6 - 46 * u, -52 * u, -34); J("ForeR", -30); J("HandR", 78, q2); J("ArmL", -46, 0, 26); J("ForeL", -58)
	match mode:
		M.BLOW:
			var h: float = STROKES[combo][0]; var k := clampf((t - h) / 0.09, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); rate = 52.0; drop = 0.13; yaw = walk; var u := run * float(t > STROKES[combo][1])
			J("LegR", lerpf(34, -40 * s, u), 0, -8); J("ShinR", 26); J("LegL", lerpf(-46, 40 * s, u), 0, 8); J("ShinL", 48); J("ArmL", 34, 0, 34); J("ForeL", -62)
			if combo == 1: J("Hips", 6, lerpf(-34, 18, k)); J("Torso", 20, lerpf(-46, 30, k)); J("ArmR", -78, lerpf(-88, 14, k)); J("ForeR", lerpf(-60, -8, k)); J("HandR", lerpf(40, 74, k), 0); J("Head", -8, lerpf(40, -30, k))
			elif combo == 2: J("Hips", 6, lerpf(28, -26, k)); J("Torso", 18, lerpf(46, -42, k)); J("ArmR", -80, lerpf(62, -62, k)); J("ForeR", lerpf(-70, -8, k)); J("HandR", 74); J("Head", -8, lerpf(-34, 34, k))
			else: spin = TAU * k * (1.0 if combo == 3 else 2.0); J("Hips", 4); J("Torso", 14, lerpf(-40, 20, k)); J("ArmR", -80, -28); J("ForeR", -4); J("HandR", 80); J("ArmL", -40, 0, 62)
		M.DASH:                       # low, one leg reaching, everything loose streaming behind
			var u := clampf(t / DASH.time, 0.0, 1.0); var k := 1.0 - smoothstep(0.45, 1.0, u); rate = 46.0; drop = 0.24 * k + 0.03; yaw = walk
			J("Hips", 26 * k); J("Torso", 34 * k + 8); J("Head", -34 * k); J("LegR", -88 * k); J("ShinR", 62 * k + 8); J("LegL", 62 * k); J("ShinL", 34 * k + 8); J("ArmR", 62 * k, 0, -44); J("ForeR", -12); J("HandR", 22); J("ArmL", 44 * k, 0, 48); J("ForeL", -20)
			var st := 1.0 + 0.28 * k * sin(minf(u * 5.0, 1.0) * PI * 0.5); model.scale = Vector3(0.78 / sqrt(st), 0.78 / sqrt(st), 0.78 * st)
		M.CUT, M.HOUR:                # already past it
			rate = 60.0; drop = 0.24; yaw = walk; J("Hips", 10, 20); J("Torso", 26, 46); J("Head", -14, -50); J("ArmR", -70, 74, -10); J("ForeR", -6); J("HandR", 78); J("ArmL", 40, 0, 54); J("ForeL", -40); J("LegR", -70, 0, -8); J("ShinR", 66); J("LegL", 52, 0, 8); J("ShinL", 26)
			if mode == M.HOUR and hour.get("n", 0) == 0: J("Torso", -8, -30); J("ArmR", -150, -20, -20); J("HandR", 40); J("Head", -10, 20)
		M.FALL: J("Torso", -26, 18 * sin(now * 14.0)); J("ArmR", -150, 0, -40 + 30 * sin(now * 21.0)); J("ArmL", -150, 0, 40 + 30 * sin(now * 19.0)); J("LegR", -40 * sin(now * 17.0)); J("LegL", 40 * sin(now * 17.0)); J("ShinR", 50); J("ShinL", 50); model.scale = Vector3.ONE * 0.78 * clampf(1.3 - t * 1.6, 0.05, 1.0)
		M.DOWN: rate = 12.0; drop = 0.52; J("Torso", 58, 20); J("Head", 30); J("LegR", -80); J("ShinR", 120); J("LegL", -30); J("ShinL", 70); J("ArmR", -40, 0, -50); J("ArmL", -20, 0, 60)
	if holding: J("Hips", 0); J("Torso", -8); J("Head", -16); J("ArmR", -168, 0, -12); J("ForeR", -14); J("HandR", 20); J("ArmL", -168, 0, 12); J("ForeL", -14)
	elif drinking > 0.0: J("Torso", -10 + 2 * sin(now * 9.0)); J("Head", -22, 6); J("ArmL", -128, 26, -10); J("ForeL", -78, 20); drop += 0.03
	elif mode == M.RUN and guard > SAFE - 0.28 and guard < SAFE + 0.1: J("Torso", -22, 14); J("Head", -16); J("ArmR", -30, 0, -58); J("ArmL", -30, 0, 58)
	if mode == M.HOUR: d = d / maxf(Engine.time_scale, 0.02)
	var q := 1.0 - exp(-rate * d)
	for n in want:
		if n in ["Lantern", "Shield", "SwordTip"]: continue
		var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Hips.position.y = lerpf(joints.Hips.position.y, rest.Hips.y - drop + bob, q); model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-(40.0 if mode != M.RUN else 24.0) * d)); joints.Hips.rotation.y += spin
