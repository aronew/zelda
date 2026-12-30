class_name First extends Area
## The first court: one room, one enemy. Nothing is added to the game until this is worth doing twice.
const NEAR := 16.0
const ENTRY := Vector3(17.6, 0, 18.2)        # where a new try begins, already inside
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
	for n in ["spark1", "spark2", "spark3", "chip", "whisk", "inhale", "stroke", "ouch", "kindle", "loose", "snuff", "paw", "bellow", "waken", "crash", "alight", "scrabble", "plunge", "lastbreath", "drums"]: Sfx.bank[n] = load("res://assets/audio/first/%s.wav" % n)
	super(); dist = NEAR; zoom = NEAR

func bind_keys() -> void:
	super()
	if InputMap.has_action("fire"): return
	for a in {"fire": [KEY_J, KEY_X], "dash": [KEY_SPACE, KEY_SHIFT, KEY_K], "again": [KEY_R, KEY_ENTER, KEY_SPACE]}:
		InputMap.add_action(a, 0.25)
		for k in {"fire": [KEY_J, KEY_X], "dash": [KEY_SPACE, KEY_SHIFT, KEY_K], "again": [KEY_R, KEY_ENTER, KEY_SPACE]}[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for p in [["fire", MOUSE_BUTTON_LEFT], ["dash", MOUSE_BUTTON_RIGHT]]: var e := InputEventMouseButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)
	for p in [["dash", JOY_BUTTON_A], ["dash", JOY_BUTTON_RIGHT_SHOULDER], ["dash", JOY_BUTTON_LEFT_SHOULDER], ["fire", JOY_BUTTON_X], ["again", JOY_BUTTON_A], ["again", JOY_BUTTON_START]]: var e := InputEventJoypadButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)
	for p in [["fire", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["dash", JOY_AXIS_TRIGGER_LEFT, 1.0], ["aim_left", JOY_AXIS_RIGHT_X, -1.0], ["aim_right", JOY_AXIS_RIGHT_X, 1.0], ["aim_up", JOY_AXIS_RIGHT_Y, -1.0], ["aim_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		if not InputMap.has_action(p[0]): InputMap.add_action(p[0], 0.2)
		var e := InputEventJoypadMotion.new(); e.axis = p[1]; e.axis_value = p[2]; InputMap.action_add_event(p[0], e)

func dress() -> void:
	super(); me = hero as Kindler
	bolts = Bolts.new(); bolts.world = self; add_child(bolts)
	it = Hart.new(); add_child(it); it.setup(self, flat(data.mark.hart)); it.woke.connect(begin_fight); it.fell_dead.connect(on_won); me.cut_landed.connect(func(): loud = maxf(loud, 0.6))
	fore.bird_t = 1e9                        # the great raven in front of the picture would hide shots

func begin() -> void:
	Sfx.loop("drums", -60); Sfx.loops.ambience.volume_db = -15
	for a in OS.get_cmdline_user_args(): if a.begins_with("--play="): add_child(load("res://scripts/first/dev_fight.gd").new())

# ------------------------------------------------------------------ the course of a fight
func rouse() -> void:
	if it.state != Hart.S.SLEEP: return
	it.asleep = false; it.go(Hart.S.WAKE); get_tree().call_group("birds", "scare", it.global_position, 99.0); Sfx.play("flap", -3); Sfx.play("caw", -5); Sfx.play("creak", -4)
func begin_fight() -> void: fighting = true; over = false; won = false; clock = 0.0; tries += 1

func on_won() -> void:
	fighting = false; over = true; won = true; wins += 1; best = minf(best, clock); bolts.scatter(); me.guard = 9.0; loud = 0.0; Sfx.play("lastbreath", 3, 0.0); Fx.hitstop(320); Fx.slow(0.22, 1.1); Fx.shake(0.9); hud.panel_a = 2.4; Air.shock(it.global_position, 1.4)
	if quiet: report()
	await get_tree().create_timer(2.5).timeout
	Air.gust(1.0); hud.ending = 1
func on_died() -> void:
	fighting = false; over = true; loud = 0.0; me.frozen = true
	if quiet: report()
	await get_tree().create_timer(1.0).timeout
	hud.ending = 2

## Straight back in: no walk, no waking, the first cast a breath away.
func again() -> void:
	if not over or hud.ending == 0: return
	over = false; hud.ending = 0; await hud.fade_to(1.0, 0.16).finished
	bolts.clear(); me.stand_up(ENTRY); me.facing = Vector3(1, 0, 0); me.aim = me.facing; it.home = flat(data.mark.hart); it.reset(false); focus = me.global_position; begin_fight(); hud.fade_to(0.0, 0.22)

func report() -> void: print("FIGHT %s time=%.1f hearts=%d hits=%d by=%s cuts=%d sparks=%d dashes=%d falls=%d its=%s left=%.0f" % ["WON" if won else "LOST", clock, me.hp, me.stats.hits, me.stats.by, me.stats.cuts, me.stats.sparks, me.stats.dashes, me.stats.falls, it.times, it.hp])
func hush() -> void: hud.held = 1.0
func panel() -> void: hud.flash_panel()
func crumbs(p: Vector3) -> void: get_tree().call_group("litter", "gust", p, 4.0, 5.0)
func dropped() -> void: loud = 0.35          # it is gone. Is it?

func _physics_process(d: float) -> void:
	if not me or still or not it: return
	it.tick(d); bolts.tick(d)
	if fighting: clock += d
	if it.state == Hart.S.SLEEP:
		var l := me.global_position.distance_to(it.global_position); inside_t += d if me.global_position.z < 25.5 else 0.0
		if l < 5.6 or inside_t > 9.0: rouse()
	if over and Input.is_action_just_pressed("again"): again()

# ------------------------------------------------------------------ what you see
func track(d: float) -> void:
	if not me or not it: super(d); return
	var p := me.global_position; p.y = 0; var v := it.global_position - p; v.y = 0; var awake := it.state != Hart.S.SLEEP and not (it.dead and (it.t > 2.6 or not it.model.visible)); var c := 1.0 - smoothstep(10.0, 17.0, v.length()) if awake else 0.0
	var pull := me.aim * 1.1 if not awake else v.limit_length(9.0) * 0.36 * c; lead = lead.lerp(pull, 1.0 - exp(-3.2 * d)); zoom = NEAR + 3.4 * c * smoothstep(4.0, 10.0, v.length())
	if it.state != Hart.S.WAKE and me.mode == Kindler.M.CUT or me.ready_cut > 0.0 and Engine.time_scale < 0.5: zoom -= 1.3
	if won and it.model.visible: lead = lead.lerp((v.limit_length(12.0) * 0.92 + Vector3(0, 0, 0.9)), 1.0 - exp(-7.0 * d / maxf(Engine.time_scale, 0.2))); zoom = NEAR - 1.6                # look what you did
	if it.state == Hart.S.WAKE: lead = lead.lerp(v * 0.56 + Vector3(0, 0, -1.3), 1.0 - exp(-4.0 * d)); zoom = NEAR - 0.6 + maxf(0.0, v.length() - 5.0) * 0.95
	dist = lerpf(dist, zoom, 1.0 - exp(-2.4 * d)); aim_camera(p + lead + Vector3(0, 0, -0.5), dist, d, 7.0)
	RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 0.8, dist * 0.92, dist * 0.70)); falling.position = focus + Vector3(-2, 5.0, -1)

func _process(d: float) -> void:
	super(d)
	if still or not me: return
	var real := d / maxf(Engine.time_scale, 0.04); var danger := 1.0 if fighting or it.state == Hart.S.WAKE and it.t > 1.0 else 0.0
	loud = move_toward(loud, danger, real * (1.6 if danger > loud else 0.55)); if over: loud = minf(loud, 0.0)
	var dull := 0.35 if Engine.time_scale < 0.5 and not won else 1.0; Sfx.loops.drums.volume_db = linear_to_db(maxf(0.001, 0.55 * loud * dull)); Sfx.loops.drums.pitch_scale = 1.0 + 0.05 * float(it.low() and fighting)
