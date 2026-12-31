class_name First extends Field
## Two fights, each on ground of its own. The small ones lie about in the wide court, in five groups; the Hart, who is the first boss, has the court with the crack.
## Nothing is added to the game until what is here is worth doing twice.
static var small := true                     # which of the two; the page and the end of a fight choose
static var asked := false
static var straight := false                 # from the one fight into the other: no walk in
const ENTRY := Vector3(17.6, 0, 18.2)        # where a new try against the Hart begins, already inside
## The first time through: a new kind comes alone or with one you know, then they mix. After a win the kinds are dealt anew.
const COURSE := [["burr"], ["wick", "mock"], ["wick", "wick", "burr"], ["mock", "burr", "wick"], ["hermit", "burr", "wick"]]
const DEAL := [2, 3, 3, 4, 4]                # how many of whom, when they are dealt: fuller than the first time. More bodies are more to throw
const SPOTS := [[Vector3(25.0, 0, 48.2), Vector3(28.8, 0, 46.8)], [Vector3(17.0, 0, 44.6), Vector3(20.0, 0, 41.0), Vector3(19.6, 0, 46.8)], [Vector3(32.4, 0, 48.6), Vector3(30.6, 0, 43.8), Vector3(35.4, 0, 47.0)],
	[Vector3(25.6, 0, 38.2), Vector3(30.8, 0, 37.0), Vector3(20.8, 0, 36.8), Vector3(28.2, 0, 40.0)], [Vector3(26.0, 0, 13.2), Vector3(19.6, 0, 16.0), Vector3(32.4, 0, 17.0), Vector3(26.4, 0, 21.0)]]
const ONLY_LEAVES := [Vector3(21.8, 0, 51.8), Vector3(24.2, 0, 41.8), Vector3(16.4, 0, 40.6), Vector3(31.2, 0, 10.4), Vector3(20.6, 0, 20.8)]
const ONLY_THORNS := [Vector3(18.4, 0, 49.8), Vector3(33.8, 0, 39.6), Vector3(20.6, 0, 9.6)]
const BACK := [Vector3(26.0, 0, 53.0), Vector3(26.0, 0, 27.6)]      # after a loss: the south rim, or the causeway when only the Hermit's court is left
const FAR := Vector3(26.6, -2.5, 1.8)        # where the Hart stands and watches, out in the mist
var cast: Array = []                         # who lies where this time
var total := 0                               # lights to bring home
var gone: Array[int] = []                    # groups that are dealt with, and stay so after a loss
var it: Hart
var wins := 0
var best := INF
var inside_t := 0.0

func _enter_tree() -> void:
	if not asked:
		asked = true; for a in OS.get_cmdline_user_args(): if a.begins_with("--fight="): small = a.substr(8) != "hart"
	Game.place = "wide" if small else "first"; Game.rest = null; Game.entry = ""; Game.leap = false; Game.ember = false
	super()

func dress() -> void:
	super(); far_dash = false                     # these two fights stay as they were
	it = Hart.new(); add_child(it); it.setup(self, flat(data.mark.hart)); it.woke.connect(begin_fight); it.fell_dead.connect(on_won); set_out()

func begin() -> void:
	Sfx.loop("drums", -60); Sfx.loops.ambience.volume_db = -15
	if straight: straight = false; place_me()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--play="): add_child(load("res://scripts/first/dev_%s.gd" % ("swap" if a.ends_with("=swap") else "small" if small else "fight")).new())

# ------------------------------------------------------------------ the course of a fight
func rouse() -> void:
	if it.state != Hart.S.SLEEP: return
	it.asleep = false; it.go(Hart.S.WAKE); get_tree().call_group("birds", "scare", it.global_position, 99.0); Sfx.play("flap", -3); Sfx.play("caw", -5); Sfx.play("creak", -4)

## Who is in the room.
func set_out() -> void:
	for w in pack: w.sweep_up()
	pack.clear(); foes.clear(); it.reset(true); it.watching = small; home = 0; total = 0
	if not small: foes.append(it); return
	it.home = FAR; it.global_position = FAR; it.collision_layer = 0; it.model.visible = true; it.facing = Vector3(-0.35, 0, 1).normalized(); it.model.rotation.y = atan2(it.facing.x, it.facing.z)
	if cast.is_empty(): cast = deal() if wins > 0 else COURSE.duplicate(true)
	for g in cast.size():
		for i in cast[g].size():
			total += 1
			if not g in gone: lay(cast[g][i], SPOTS[g][i], g, false)
			else: home += 1
	for p: Vector3 in ONLY_LEAVES: lay("wick", p, 0, true)
	for p: Vector3 in ONLY_THORNS: lay("burr", p, 0, true)
## Never a group of one kind, and the Hermit always comes last.
func deal() -> Array:
	var r := []
	for g in DEAL.size():
		var a: Array[String] = []; if g == DEAL.size() - 1: a.append("hermit")
		while a.size() < DEAL[g]:
			var n: String = ["wick", "burr", "mock"].pick_random()
			if a.count(n) < 2 and not (a.size() == DEAL[g] - 1 and a.count(n) == a.size()): a.append(n)
		r.append(a)
	return r
func one_less(w: Small) -> void:
	super(w); var left := alive()
	if left.is_empty(): on_won(); return
	if not left.any(func(o: Small): return o.up() or o.delay > 0.0): fighting = false       # nobody up, and nobody about to rise
	if not w.group in gone and not left.any(func(o: Small): return o.group == w.group): gone.append(w.group)
## From here to there without stepping over a drop: from the wide court to the round one there is only the causeway.
func road_to(a: Vector3, b: Vector3) -> Vector3:
	if (a.z > 29.6) == (b.z > 29.6): return b
	if absf(a.x - 26.0) < 1.8 and a.z > 23.4 and a.z < 36.4: return Vector3(26.0, 0, 37.0 if b.z > 29.6 else 22.8)
	return Vector3(26.0, 0, 35.8 if a.z > 29.6 else 24.0)

func blame() -> String: return super() if small else it.doing()

func begin_fight() -> void: fighting = true; over = false; won = false; clock = 0.0; tries += 1

func on_won() -> void:
	fighting = false; over = true; won = true; wins += 1; best = minf(best, clock); bolts.scatter(); me.guard = 9.0; loud = 0.0
	if small: gone.clear(); cast = []; Sfx.play("lastbreath", -5, 0.0); Fx.hitstop(220); Fx.slow(0.25, 0.8); Fx.shake(0.5); hud.panel_a = 2.0; watcher_leaves()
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
	if swap: small = not small; straight = true; get_tree().reload_current_scene(); return
	set_out(); place_me(); hud.fade_to(0.0, 0.22)
func place_me() -> void:
	bolts.clear(); won = false; clock = 0.0; act_t = 0.0; bowls = 0
	if small: me.stand_up(BACK[int(gone.size() > 3 and not 4 in gone)]); me.facing = Vector3(0, 0, -1); fighting = false
	else: me.stand_up(ENTRY); me.facing = Vector3(1, 0, 0); it.reset(false); begin_fight()
	me.aim = me.facing; focus = me.global_position; lead = Vector3.ZERO

func report() -> void:
	if small: print("FIGHT %s time=%.1f hearts=%d hits=%d by=%s cuts=%d blows=%d greats=%d dashes=%d falls=%d flew=%d bowls=%d back=%d mends=%d hours=%d out=%d/%d gone=%s cast=%s" % ["WON" if won else "LOST", clock, me.hp, me.stats.hits, me.stats.by, me.stats.cuts, me.stats.blows, me.stats.greats, me.stats.dashes, me.stats.falls, me.stats.flew, bowls, me.stats.back, me.stats.mends, me.stats.hours, home, total, gone, cast]); return
	print("FIGHT %s time=%.1f hearts=%d hits=%d by=%s cuts=%d blows=%d greats=%d dashes=%d falls=%d back=%d mends=%d its=%s left=%.0f" % ["WON" if won else "LOST", clock, me.hp, me.stats.hits, me.stats.by, me.stats.cuts, me.stats.blows, me.stats.greats, me.stats.dashes, me.stats.falls, me.stats.back, me.stats.mends, it.times, it.hp])
const COUNT := ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen"]
func small_left() -> String: var n := total - home; return "One is still out there" if n == 1 else "%s are still out there" % COUNT[clampi(n, 0, 16)]
func small_all() -> String: return "All %s lights are out" % COUNT[clampi(total, 0, 16)].to_lower()

func _physics_process(d: float) -> void:
	if not me or still or not it: return
	beat(d)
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
	if it.state != Hart.S.WAKE and me.mode == Hunter.M.CUT or me.ready_cut > 0.0 and Engine.time_scale < 0.5: zoom -= 1.3
	if won and it.model.visible: lead = lead.lerp((v.limit_length(12.0) * 0.92 + Vector3(0, 0, 0.9)), 1.0 - exp(-7.0 * d / maxf(Engine.time_scale, 0.2))); zoom = NEAR - 1.6                # look what you did
	if it.state == Hart.S.WAKE: lead = lead.lerp(v * 0.56 + Vector3(0, 0, -1.3), 1.0 - exp(-4.0 * d)); zoom = NEAR - 0.6 + maxf(0.0, v.length() - 5.0) * 0.95
	dist = lerpf(dist, zoom, 1.0 - exp(-2.4 * d)); aim_camera(p + lead + Vector3(0, 0, -0.5), dist, d, 7.0)
	RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 0.8, dist * 0.92, dist * 0.70)); falling.position = focus + Vector3(-2, 5.0, -1)

func danger() -> float: return super() if small else 1.0 if fighting or it.state == Hart.S.WAKE and it.t > 1.0 else 0.0
func _process(d: float) -> void:
	super(d); if not still and me: Sfx.loops.drums.pitch_scale = 1.0 + 0.05 * float(it.low() and fighting)
