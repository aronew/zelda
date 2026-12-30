class_name First extends Area
## The first court. Two fights live in it: the small ones under the leaves (one, then two, then three), and the Hart, who is the first boss.
## Nothing is added to the game until what is here is worth doing twice.
static var small := true                     # which of the two; the page and the end of a fight choose
const NEAR := 16.0
const ENTRY := Vector3(17.6, 0, 18.2)        # where a new try begins, already inside
const HEAPS := [[Vector3(18.8, 0, 20.6)], [Vector3(14.6, 0, 17.4), Vector3(18.6, 0, 13.0)], [Vector3(26.6, 0, 13.4), Vector3(31.4, 0, 14.9), Vector3(29.4, 0, 21.0)]]
const ONLY_LEAVES := [Vector3(22.9, 0, 24.0), Vector3(21.8, 0, 15.4), Vector3(25.4, 0, 21.9)]
const BACK := [Vector3(21.0, 0, 24.6), Vector3(19.4, 0, 21.4), Vector3(20.4, 0, 16.2)]      # after a loss, by how many groups are already done
const FAR := Vector3(24.9, -2.5, 6.6)        # where the Hart stands and watches, out in the mist
var foes: Array[Creature] = []                    # everything that can be hit
var wicks: Array[Wick] = []
var cleared := 0
var spat_t := 0.0                            # they do not all spit at once
var last_seen: Node3D
var bolts: Bolts
var it: Hart
var me: Kindler
var fighting := false
var over := false
var won := false
var clock := 0.0
var tries := 0
var wins := 0
var best := INF
var loud := 0.0                              # how much of the drums is heard
var inside_t := 0.0
var lead := Vector3.ZERO
var quiet := false                           # tests talk, players do not hear it
@onready var sun: DirectionalLight3D = $Sun
@onready var env: Environment = $Environment.environment

func _enter_tree() -> void:
	Game.place = "first"; Game.rest = null; Game.entry = ""; Game.leap = false; Game.ember = false; evening = -60.0
	air_mist = Vector3(0.082, 0.100, 0.118); air_night = Vector3(0.070, 0.074, 0.084)
	for n in ["spark1", "spark2", "spark3", "chip", "whisk", "inhale", "stroke", "ouch", "kindle", "loose", "snuff", "paw", "bellow", "waken", "crash", "alight", "scrabble", "plunge", "lastbreath", "drums", "wburst", "wtick1", "wtick2", "wtick3", "wswell", "wspit", "wknock", "wbreak", "whome"]: Sfx.bank[n] = load("res://assets/audio/first/%s.wav" % n)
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

func dress() -> void:
	super(); me = hero as Kindler
	bolts = Bolts.new(); bolts.world = self; add_child(bolts)
	it = Hart.new(); add_child(it); it.setup(self, flat(data.mark.hart)); it.woke.connect(begin_fight); it.fell_dead.connect(on_won); me.cut_landed.connect(func(): loud = maxf(loud, 0.6))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--fight="): small = a.substr(8) != "hart"
	set_out()
	fore.bird_t = 1e9                        # the great raven in front of the picture would hide shots

func begin() -> void:
	Sfx.loop("drums", -60); Sfx.loops.ambience.volume_db = -15
	for a in OS.get_cmdline_user_args(): if a.begins_with("--play="): add_child(load("res://scripts/first/dev_%s.gd" % ("small" if small else "fight")).new())

# ------------------------------------------------------------------ the course of a fight
func rouse() -> void:
	if it.state != Hart.S.SLEEP: return
	it.asleep = false; it.go(Hart.S.WAKE); get_tree().call_group("birds", "scare", it.global_position, 99.0); Sfx.play("flap", -3); Sfx.play("caw", -5); Sfx.play("creak", -4)

## Who is in the room.
func set_out() -> void:
	for w in wicks: w.sweep_up()
	wicks.clear(); foes.clear(); it.reset(true); it.watching = small
	if not small: foes.append(it); return
	it.home = FAR; it.global_position = FAR; it.collision_layer = 0; it.model.visible = true; it.facing = Vector3(-0.35, 0, 1).normalized(); it.model.rotation.y = atan2(it.facing.x, it.facing.z)
	for g in HEAPS.size():
		if g >= cleared: for p: Vector3 in HEAPS[g]: heap(p, g, false)
	for p: Vector3 in ONLY_LEAVES: heap(p, 0, true)
func heap(p: Vector3, g: int, bait: bool) -> void:
	var w := Wick.new(); add_child(w); w.setup(self, p, g, bait); wicks.append(w); foes.append(w); w.fell.connect(one_less)
## One of them has noticed you, so the others of its group have too.
func stir(w: Wick) -> void:
	var k := 0
	for o in wicks:
		if o.group == w.group and o.state == Wick.S.HEAP and not o.bait and o.delay <= 0.0: o.delay = 0.01 if o == w else 0.35 + 0.30 * k; k += int(o != w)
	if not fighting: fighting = true; over = false; won = false; tries += int(clock == 0.0); get_tree().call_group("birds", "scare", w.global_position, 6.0); Sfx.play("flap", -10)
func may_spit() -> bool:
	if clock - spat_t < 0.40: return false
	var busy := 0; for o in wicks: busy += int(o.state in [Wick.S.SWELL, Wick.S.SPIT])
	if busy >= 2: return false
	spat_t = clock; return true
func one_less(w: Wick) -> void:
	last_seen = w; var left := wicks.filter(func(o: Wick): return not o.bait and not o.dead)
	if left.is_empty(): on_won(); return
	if left.all(func(o: Wick): return o.asleep): fighting = false; cleared = left[0].group
	for g in HEAPS.size(): if not left.any(func(o: Wick): return o.group <= g): cleared = maxi(cleared, g + 1)

func nearest(p: Vector3, far: float) -> Creature:
	var best: Creature = null; var l := far
	for f in foes:
		if not f.shows(): continue
		var m := f.global_position.distance_to(p) + (3.0 if small and not (f as Wick).sees() else 0.0); if m < l: l = m; best = f
	return best
func lined(p: Vector3, dir: Vector3, far: float) -> Creature:
	var best: Creature = null; var l := INF
	for f in foes:
		var v := f.global_position - p; v.y = 0; if not f.shows() or v.length() > far: continue
		var m := dir.angle_to(v) + 0.05 * v.length(); if m < l: l = m; best = f
	return best
func blame() -> String: return "spit" if small else it.doing()

func begin_fight() -> void: fighting = true; over = false; won = false; clock = 0.0; tries += 1

func on_won() -> void:
	fighting = false; over = true; won = true; wins += 1; best = minf(best, clock); bolts.scatter(); me.guard = 9.0; loud = 0.0
	if small: cleared = 0; Sfx.play("lastbreath", -5, 0.0); Fx.hitstop(220); Fx.slow(0.25, 0.8); Fx.shake(0.5); hud.panel_a = 2.0; watcher_leaves()
	else: Sfx.play("lastbreath", 3, 0.0); Fx.hitstop(320); Fx.slow(0.22, 1.1); Fx.shake(0.9); hud.panel_a = 2.4; Air.shock(it.global_position, 1.4)
	if quiet: report()
	await get_tree().create_timer(2.5).timeout
	Air.gust(1.0); hud.ending = 1
func on_died() -> void:
	fighting = false; over = true; loud = 0.0; me.frozen = true
	if quiet: report()
	await get_tree().create_timer(1.0).timeout
	hud.ending = 2

## While the picture is ink on paper, the dead tree out there has eight lights. Then it is not there.
func watcher_leaves() -> void:
	it.lit = Hart.LIGHTS; await get_tree().create_timer(0.34, true, false, true).timeout
	if small and over: it.lit = 0; it.model.visible = false

## Straight back in: no walk, no waking, the first cast a breath away. Small ones already dealt with stay dealt with.
func again(swap := false) -> void:
	if not over or hud.ending == 0: return
	over = false; hud.ending = 0; await hud.fade_to(1.0, 0.16).finished
	if swap: small = not small; cleared = 0; wins = 0; best = INF
	it.home = flat(data.mark.hart); set_out(); bolts.clear(); won = false; clock = 0.0; spat_t = 0.0
	if small: me.stand_up(BACK[cleared]); me.facing = Vector3(0, 0, -1); fighting = false
	else: me.stand_up(ENTRY); me.facing = Vector3(1, 0, 0); it.reset(false); begin_fight()
	me.aim = me.facing; focus = me.global_position; lead = Vector3.ZERO; hud.fade_to(0.0, 0.22)

func report() -> void:
	if small: var left := wicks.filter(func(o: Wick): return not o.bait and not o.dead); print("FIGHT %s time=%.1f hearts=%d hits=%d cuts=%d sparks=%d dashes=%d falls=%d left=%d cleared=%d" % ["WON" if won else "LOST", clock, me.hp, me.stats.hits, me.stats.cuts, me.stats.sparks, me.stats.dashes, me.stats.falls, left.size(), cleared]); return
	print("FIGHT %s time=%.1f hearts=%d hits=%d by=%s cuts=%d sparks=%d dashes=%d falls=%d its=%s left=%.0f" % ["WON" if won else "LOST", clock, me.hp, me.stats.hits, me.stats.by, me.stats.cuts, me.stats.sparks, me.stats.dashes, me.stats.falls, it.times, it.hp])
func small_left() -> String:
	var n := wicks.filter(func(o: Wick): return not o.bait and not o.dead).size(); return "One light is still out there" if n == 1 else "%s lights are still out there" % ["No", "One", "Two", "Three", "Four", "Five", "Six"][n]
func hush() -> void: hud.held = 1.0
func panel() -> void: hud.flash_panel()
func crumbs(p: Vector3) -> void: get_tree().call_group("litter", "gust", p, 4.0, 5.0)
func dropped() -> void: loud = 0.35          # it is gone. Is it?

func _physics_process(d: float) -> void:
	if not me or still or not it: return
	for f in foes: f.tick(d)
	bolts.tick(d)
	if fighting: clock += d
	if not small and it.state == Hart.S.SLEEP:
		var l := me.global_position.distance_to(it.global_position); inside_t += d if me.global_position.z < 25.5 else 0.0
		if l < 5.6 or inside_t > 9.0: rouse()
	if over and Input.is_action_just_pressed("again"): again()
	elif over and Input.is_action_just_pressed("other"): again(true)

# ------------------------------------------------------------------ what you see
func track(d: float) -> void:
	if not me or not it: super(d); return
	if small: track_small(d); return
	var p := me.global_position; p.y = 0; var v := it.global_position - p; v.y = 0; var awake := it.state != Hart.S.SLEEP and not (it.dead and (it.t > 2.6 or not it.model.visible)); var c := 1.0 - smoothstep(10.0, 17.0, v.length()) if awake else 0.0
	var pull := me.aim * 1.1 if not awake else v.limit_length(9.0) * 0.36 * c; lead = lead.lerp(pull, 1.0 - exp(-3.2 * d)); zoom = NEAR + 3.4 * c * smoothstep(4.0, 10.0, v.length())
	if it.state != Hart.S.WAKE and me.mode == Kindler.M.CUT or me.ready_cut > 0.0 and Engine.time_scale < 0.5: zoom -= 1.3
	if won and it.model.visible: lead = lead.lerp((v.limit_length(12.0) * 0.92 + Vector3(0, 0, 0.9)), 1.0 - exp(-7.0 * d / maxf(Engine.time_scale, 0.2))); zoom = NEAR - 1.6                # look what you did
	if it.state == Hart.S.WAKE: lead = lead.lerp(v * 0.56 + Vector3(0, 0, -1.3), 1.0 - exp(-4.0 * d)); zoom = NEAR - 0.6 + maxf(0.0, v.length() - 5.0) * 0.95
	dist = lerpf(dist, zoom, 1.0 - exp(-2.4 * d)); aim_camera(p + lead + Vector3(0, 0, -0.5), dist, d, 7.0)
	RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 0.8, dist * 0.92, dist * 0.70)); falling.position = focus + Vector3(-2, 5.0, -1)

## Everyone who is up belongs in the picture.
func track_small(d: float) -> void:
	var p := me.global_position; p.y = 0; var mid := Vector3.ZERO; var n := 0.0; var far := 0.0
	for w in wicks:
		if not w.shows(): continue
		var v := w.global_position - p; v.y = 0; var k := 1.0 - smoothstep(9.0, 14.0, v.length()); mid += v * k; n += k; far = maxf(far, v.length() * k)
	var pull := me.aim * 1.2 if n < 0.05 else mid / n * 0.36 + me.aim * 0.4; zoom = NEAR + 3.0 * smoothstep(4.0, 10.0, far)
	if me.mode == Kindler.M.CUT or me.ready_cut > 0.0 and Engine.time_scale < 0.5: zoom -= 1.3
	var rate := 3.2
	if won and hud.ending == 0 and is_instance_valid(last_seen): var v := last_seen.global_position - p; v.y = 0; pull = v.limit_length(10.0) * 0.55; zoom = NEAR - 1.4; rate = 5.0
	lead = lead.lerp(pull, 1.0 - exp(-rate * d / maxf(Engine.time_scale, 0.2))); dist = lerpf(dist, zoom, 1.0 - exp(-2.4 * d)); aim_camera(p + lead + Vector3(0, 0, -0.5), dist, d, 7.0)
	RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 0.8, dist * 0.92, dist * 0.70)); falling.position = focus + Vector3(-2, 5.0, -1)

func _process(d: float) -> void:
	super(d)
	if still or not me: return
	var real := d / maxf(Engine.time_scale, 0.04); var danger := 1.0 if fighting or it.state == Hart.S.WAKE and it.t > 1.0 else 0.0
	if small: var up := 0; for w in wicks: up += int(w.shows()); danger = minf(1.0, 0.40 + 0.18 * up) if up > 0 else 0.0
	loud = move_toward(loud, danger, real * (1.6 if danger > loud else 0.55)); if over: loud = minf(loud, 0.0)
	var dull := 0.35 if Engine.time_scale < 0.5 and not won else 1.0; Sfx.loops.drums.volume_db = linear_to_db(maxf(0.001, 0.55 * loud * dull)); Sfx.loops.drums.pitch_scale = 1.0 + 0.05 * float(it.low() and fighting)
