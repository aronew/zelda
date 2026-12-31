class_name Field extends Area
## Ground where the small ones live and the lantern throws sparks: who is there, whose turn it is, what you see and hear while it goes on.
## first.gd makes two practice fights of it, lowlight.gd the first area of the world.
const NEAR := 16.0
const NEAR_SMALL := 17.4
static var kinds := {"wick": Wick, "burr": Burr, "mock": Mock, "hermit": Hermit}
var foes: Array[Creature] = []               # everything that can be hit
var pack: Array[Small] = []                  # the small ones, and what only looks like them
var home := 0                                # lights that have come home
var culprit := ""                            # what it was that hit you
var bowls := 0                               # how often one of them was thrown into another
var act_t := 0.0                             # they do not all attack at once
var last_seen: Node3D
var bolts: Bolts
var me: Kindler
var fighting := false
var over := false
var won := false
var clock := 0.0
var tries := 0
var loud := 0.0                              # how much of the drums is heard
var lead := Vector3.ZERO
var calm := NEAR_SMALL                       # how far the camera stands when nothing is up
var light_r := Vector2(0.92, 0.70)           # how far the lit part reaches, in shares of that
var far_dash := true                         # a dash over a drop goes its full length even while you hold the direction
var throw_more := 0                           # a struck body flies further and turns off one more wall
var quiet := false                           # tests talk, players do not hear it
@onready var sun: DirectionalLight3D = $Sun
@onready var env: Environment = $Environment.environment

func _enter_tree() -> void:
	var r := Node3D.new(); r.name = "Room"; add_child(r); evening = -60.0; var i := 0                      # big ground comes in parts
	if ResourceLoader.exists("res://assets/models/%s.glb" % Game.place): r.add_child(load("res://assets/models/%s.glb" % Game.place).instantiate())
	while ResourceLoader.exists("res://assets/models/%s_%d.glb" % [Game.place, i]): r.add_child(load("res://assets/models/%s_%d.glb" % [Game.place, i]).instantiate()); i += 1
	air_mist = Vector3(0.082, 0.100, 0.118); air_night = Vector3(0.070, 0.074, 0.084)
	for n in ["spark1", "spark2", "spark3", "chip", "whisk", "inhale", "stroke", "ouch", "kindle", "loose", "snuff", "paw", "bellow", "waken", "crash", "alight", "scrabble", "plunge", "lastbreath", "drums", "wburst", "wtick1", "wtick2", "wtick3", "wswell", "wspit", "wknock", "wbreak", "whome", "bcoil", "broll", "bbounce", "mflap", "mcry", "mdrop", "mstick", "hgrind", "hsit", "hcrack", "catch", "roar", "loosen", "groan", "whisper", "keepsake", "jar1", "jar2", "burn"]: Sfx.bank[n] = load("res://assets/audio/first/%s.wav" % n)
	super(); dist = NEAR; zoom = NEAR

func bind_keys() -> void:
	super()
	if InputMap.has_action("fire"): return
	for a in {"fire": 0, "dash": 0, "again": 0, "other": 0}:
		InputMap.add_action(a, 0.25)
		for k in {"fire": [KEY_J, KEY_X], "dash": [KEY_SPACE, KEY_SHIFT, KEY_K], "again": [KEY_R, KEY_ENTER, KEY_SPACE], "other": [KEY_H]}[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for p in [["fire", MOUSE_BUTTON_LEFT], ["dash", MOUSE_BUTTON_RIGHT]]: var e := InputEventMouseButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)
	for p in [["dash", JOY_BUTTON_A], ["dash", JOY_BUTTON_RIGHT_SHOULDER], ["dash", JOY_BUTTON_LEFT_SHOULDER], ["fire", JOY_BUTTON_X], ["again", JOY_BUTTON_A], ["again", JOY_BUTTON_START], ["other", JOY_BUTTON_Y]]: var e := InputEventJoypadButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)
	for p in [["fire", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["dash", JOY_AXIS_TRIGGER_LEFT, 1.0], ["aim_left", JOY_AXIS_RIGHT_X, -1.0], ["aim_right", JOY_AXIS_RIGHT_X, 1.0], ["aim_up", JOY_AXIS_RIGHT_Y, -1.0], ["aim_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		if not InputMap.has_action(p[0]): InputMap.add_action(p[0], 0.2)
		var e := InputEventJoypadMotion.new(); e.axis = p[1]; e.axis_value = p[2]; InputMap.action_add_event(p[0], e)

## The hero and the shots. Whoever extends this sets out the creatures after it.
func dress() -> void:
	super(); me = hero as Kindler; bolts = Bolts.new(); bolts.world = self; add_child(bolts); me.cut_landed.connect(func(): loud = maxf(loud, 0.6))
	fore.bird_t = 1e9                        # the great raven in front of the picture would hide shots

# ------------------------------------------------------------------ who is there
func lay(kind: String, p: Vector3, g: int, bait: bool) -> Small:
	var w: Small = kinds[kind].new(); add_child(w); w.setup(self, p, g, bait); pack.append(w); foes.append(w); w.fell.connect(one_less); return w
func alive() -> Array: return pack.filter(func(o: Small): return not o.bait and not o.dead)
## One group at a time: the others sleep on while it is up. Which one is first is up to you.
func turn_of(g: int) -> bool: return not alive().any(func(o: Small): return o.group != g and (not o.asleep or o.delay > 0.0))
func someone_down() -> bool: return pack.any(func(o: Small): return o.up() and o.open() and o.stands() and o.global_position.distance_to(me.global_position) < 6.0)
## The one that is down and close enough for the sword.
func within_reach(p: Vector3, dir: Vector3, hand: bool) -> Small:
	var best: Small = null; var l := 9.0
	for o in pack:
		if not o.up() or not o.open() or not o.stands(): continue
		var v := o.global_position - p; v.y = 0; var m := v.length() - o.girth
		if m < 2.1 and m < l and (hand or m < 0.7 or dir.angle_to(v) < 1.15) and ground(p.lerp(o.global_position, 0.5)) > 0.0: l = m; best = o
	return best
## Where a body goes when it is struck: about there, but rather at somebody. Close counts for more than exact.
func way_on(it_: Small, dir: Vector3, hand: bool) -> Vector3:
	var best := dir; var l := INF
	for o in pack:
		if o == it_ or not o.up() or not o.stands(): continue
		var v := o.global_position - it_.global_position; v.y = 0; var a := rad_to_deg(dir.angle_to(v)); if a > (60.0 if hand else 34.0) or v.length() > 13.0 or not clear(it_.global_position, o.global_position): continue
		if a + 3.0 * v.length() < l: l = a + 3.0 * v.length(); best = v.normalized()
	return best
## One of them has noticed you, so the others of its group have too.
func stir(w: Small) -> void:
	var k := 0
	for o in pack:
		if o.group == w.group and o.asleep and not o.bait and o.delay <= 0.0: o.delay = 0.01 if o == w else 0.35 + 0.30 * k; k += int(o != w)
	if not fighting: fighting = true; over = false; won = false; tries += int(clock == 0.0); get_tree().call_group("birds", "scare", w.global_position, 6.0); Sfx.play("flap", -10)
## Two at a time, and not in the same breath.
func may_act() -> bool:
	if clock - act_t < 0.40: return false
	var busy := 0; for o in pack: busy += int(o.busy() and not o.dead)
	if busy >= 2: return false
	act_t = clock; return true
func came_home() -> void: home += 1
func one_less(w: Small) -> void: last_seen = w; home += 1
## Do lights that come home mend you here?
func mends() -> bool: return true
## Something other than a shot has reached you. True when it hurt.
func hits_me(who: Creature, at: Vector3, push: float) -> bool:
	culprit = who.doing(); var r := me.take_hit(at, 1, push) == "hit"; culprit = ""; return r
## From here to there without stepping over a drop. One court is one floor; whoever has more than one says how they hang together.
func road_to(_a: Vector3, b: Vector3) -> Vector3: return b

func nearest(p: Vector3, far: float) -> Creature:
	var best: Creature = null; var l := far
	for f in foes:
		if not f.shows(): continue
		var m := f.global_position.distance_to(p) + (3.0 if f is Small and not (f as Small).sees() else 0.0); if m < l: l = m; best = f
	return best
func lined(p: Vector3, dir: Vector3, far: float) -> Creature:
	var best: Creature = null; var l := INF
	for f in foes:
		var v := f.global_position - p; v.y = 0; if not f.shows() or v.length() > far: continue
		var m := dir.angle_to(v) + 0.05 * v.length(); if m < l: l = m; best = f
	return best
func blame() -> String: return culprit if culprit != "" else "shot"
func hush() -> void: hud.held = 1.0
## What a world with things in it does when something rushes past them. The practice grounds have none.
func brush_by(_p: Vector3, _r: float, _dir: Vector3) -> void: pass
func dash_begins() -> void: pass
func dash_over(_p: Vector3, _way: Vector3) -> void: pass
func stone_hit(_what: Object, _b: Bolts.Bolt) -> void: pass
func burn_up(o: Small) -> void: o.visible = false
func panel() -> void: hud.flash_panel()
func crumbs(p: Vector3) -> void: get_tree().call_group("litter", "gust", p, 4.0, 5.0)
func dropped() -> void: loud = 0.35          # it is gone. Is it?

func beat(d: float) -> void:
	for f in foes: f.tick(d)
	for w in pack: if not w.husk.is_empty(): w.fly(d)
	bolts.tick(d)
	if fighting: clock += d

# ------------------------------------------------------------------ what you see and hear
func lit_round() -> void: RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 0.8, dist * light_r.x, dist * light_r.y)); falling.position = focus + Vector3(-2, 5.0, -1)
## Everyone who is up belongs in the picture.
func track_small(d: float) -> void:
	var p := me.global_position; p.y = 0; var mid := Vector3.ZERO; var n := 0.0; var far := 0.0
	for w in pack:
		if not w.up(): continue
		var v := w.global_position - p; v.y = 0; var k := 1.0 - smoothstep(9.0, 14.0, v.length()); mid += v * k; n += k; far = maxf(far, v.length() * k)
	var pull := me.aim * 1.2 if n < 0.05 else mid / n * 0.36 + me.aim * 0.4; zoom = lerpf(calm, NEAR_SMALL, minf(1.0, n)) + 4.6 * smoothstep(4.0, 11.0, far)
	if me.mode == Kindler.M.CUT or me.ready_cut > 0.0 and Engine.time_scale < 0.5: zoom -= 1.3
	var rate := 3.2
	if won and hud.ending == 0 and is_instance_valid(last_seen): var v := last_seen.global_position - p; v.y = 0; pull = v.limit_length(10.0) * 0.55; zoom = NEAR - 1.4; rate = 5.0
	lead = lead.lerp(pull, 1.0 - exp(-rate * d / maxf(Engine.time_scale, 0.2))); dist = lerpf(dist, zoom, 1.0 - exp(-2.4 * d)); aim_camera(p + lead + Vector3(0, 0, -0.5), dist, d, 7.0)
	lit_round()

## How close it is, for the drums: 0 is quiet.
func danger() -> float:
	var up := 0; for w in pack: up += int(w.up())
	return minf(1.0, 0.40 + 0.18 * up) if up > 0 else 0.0
func _process(d: float) -> void:
	super(d)
	if still or not me: return
	var real := d / maxf(Engine.time_scale, 0.04); var near_ := danger(); loud = move_toward(loud, near_, real * (1.6 if near_ > loud else 0.55)); if over: loud = minf(loud, 0.0)
	var dull := 0.35 if Engine.time_scale < 0.5 and not won else 1.0; Sfx.loops.drums.volume_db = linear_to_db(maxf(0.001, 0.55 * loud * dull))
