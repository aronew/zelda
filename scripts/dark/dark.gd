class_name Dark extends Area
## Put Out the Light: a small game on the side, in the same ink. One button. Your light shows you the way, and shows you to it.
## Nothing here is a fight. You are found, or you are not; a moment later you may try again.
const NEAR := 13.2; const START := [Vector3(7.0, 0, 46.6), Vector3(18.4, 0, 46.2), Vector3(46.4, 0, 45.7), Vector3(61.0, 0, 33.6), Vector3(61.0, 0, 12.6)]
var dry: Dry; var it: Stalker; var me: Bearer; var door: Door; var posts: Array[Post] = []; var hearth := Vector3.ZERO; var hearth_light: OmniLight3D
var beat := 0; var kept := {}; var came := false; var chased := false; var lit := false; var deaths := 0; var clock := 0.0; var day := 0.0; var deep: StandardMaterial3D; var near := 0.0; var still_t := 0.0; var wake := 0.0; var quiet := false
@onready var sun: DirectionalLight3D = $Sun
@onready var env: Environment = $Environment.environment

func _enter_tree() -> void:
	Game.place = "dark"; Game.rest = null; Game.entry = ""; Game.leap = false; Game.ember = false; air_mist = NIGHT_MIST; air_night = NIGHT_DARK; leafage = [Color("#222c2c"), Color("#2c3936"), Color("#465349"), Color("#3a3630"), Color("#4d4638"), Color("#8a5a34")]
	for n in ["beak", "coo", "dawn", "drone", "heart", "hiss", "moan", "shriek", "snuff", "stab", "thud"]: Sfx.bank[n] = load("res://assets/audio/dark/%s.wav" % n)
	super(); dist = NEAR; zoom = NEAR
const NIGHT_MIST := Vector3(0.062, 0.080, 0.104); const NIGHT_DARK := Vector3(0.058, 0.066, 0.080); const DAY_MIST := Vector3(0.52, 0.455, 0.405); const DAY_DARK := Vector3(0.150, 0.128, 0.110)

func bind_keys() -> void:
	super(); if InputMap.has_action("lantern_all"): return
	InputMap.add_action("lantern_all")          # one button, whichever you reach for
	for k in [KEY_SPACE, KEY_J, KEY_E, KEY_ENTER, KEY_SHIFT]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event("lantern", e)
	for b in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]: var e := InputEventJoypadButton.new(); e.button_index = b; InputMap.action_add_event("lantern", e)
	var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("lantern", m)

func dress() -> void:
	super(); me = hero as Bearer
	for m in find_children("*", "MeshInstance3D", false, false): if m.mesh is PlaneMesh and m.mesh.size.x > 390.0: deep = m.material_override
	dry = Dry.new(); add_child(dry); dry.setup(data.mark.dry, leaf_mesh(), leaf_material())
	for l in data.mark.lamps: var p := Post.new(); add_child(p); p.setup(l[0], flat([l[1], l[2]]), l[3]); posts.append(p)
	door = Door.new(); add_child(door); door.setup(flat(data.mark.gate), 4.3); hearth = flat(data.mark.hearth); hearth_light = lamp(hearth + Vector3(0, 2.6, 0.6), Color("#ffa044"), 21.0, 0.0); hearth_light.omni_attenuation = 0.8
	it = Stalker.new(); add_child(it); it.setup(self); it.struck.connect(func(p: Vector3): if at_door(p): door.strike(p); it.stuck = door.hits == 1)
	fore.bird_t = 1e9; set_day(0.0)          # the big raven of the other places would hide too much this close

func begin() -> void:
	Sfx.loop("fire", -60); Sfx.loop("drone", -30); Sfx.loop("heart", -60); Sfx.loops.ambience.volume_db = -16
	for a in OS.get_cmdline_user_args(): if a.begins_with("--beat="): beat = int(a.substr(7)); for i in beat: skip(i)
	keep_all(); for i in posts.size(): posts[i].restore(kept.posts[i])
	me.global_position = START[beat]; focus = me.global_position; enter(true)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--play="): add_child(load("res://scripts/dark/dev_play.gd").new())
func skip(i: int) -> void:         # for tests: as if this part had been played
	var gone: Array = [["w1", "t1"], [], ["t2", "w2"], []][i]
	for g in gone: for c in dry.groups[g]: var x: Dictionary = dry.cells[c]; x.shown = x.many; dry.thin(x, 0); x.s = Dry.BURNT
	if i == 1: posts[0].restore([false, true, Vector3.RIGHT])
	if i == 2: posts[1].restore([false, true, Vector3.RIGHT])
	if i == 3: door.restore(2)

## What a death gives back: the leaves, the lamps and the door as they stood when you got here.
func keep_all() -> void: kept = {"dry": dry.save(), "posts": posts.map(func(p): return p.save()), "door": door.hits}; if beat == 1: kept.posts[0] = [true, false, Vector3.RIGHT]
func reach(n: int) -> void: beat = n; keep_all(); enter(false); if quiet: print("DARK reached ", n, " at %.1f" % clock, " deaths ", deaths)
func enter(again: bool) -> void:
	came = false; chased = false; it.sight = 15.0
	match beat:
		0, 1, 4: if again: it.vanish()
		2:
			var w: Array = data.mark.post.map(flat); if again or it.state == Stalker.S.GONE: it.arrive(w[0] if again else w[2], w, false)
			else: it.posts.assign([Vector3(54.0, 0, 35.5)] + w); it.at = 0; it.after = func(): it.posts.remove_at(0)
		3:
			var w: Array = data.mark.round.map(flat); if again or it.state == Stalker.S.GONE: it.arrive(w[3], w)
			else: it.posts.assign([Vector3(56.5, 0, 34)] + w); it.at = 0; it.after = func(): it.posts.remove_at(0)

## It comes up behind the court, goes for the lamp, noses about, and wades off east.
func visit() -> void:
	came = true; get_tree().call_group("birds", "scare", me.global_position, 99.0); Sfx.play("flap", -2); Sfx.play("caw", -4); Air.gust(1.0); await get_tree().create_timer(1.1, false).timeout
	if beat == 1 and it.state == Stalker.S.GONE: Sfx.play("moan", 0); it.arrive(Vector3(33.5, 0, 37.4), [Vector3(31.4, 0, 45.4), Vector3(36.0, 0, 44.6), Vector3(43.0, 0, 41.0), Vector3(53.0, 0, 35.0)]); it.after = it.vanish

func _physics_process(d: float) -> void:
	if not me or still: return
	clock += d; var p := me.global_position
	for q in posts: if not q.lit and not q.broken and (me.warmth > 0.22 and p.distance_to(q.position) < 1.7 or dry.near(q.position) < 1.45): q.kindle()
	if me.state != Hero.S.DEAD:
		match beat:
			0: if p.x > 17.2: reach(1)
			1:
				if not came and (posts[0].lit and p.x > 23.5 or p.x > 31.0): visit()
				if p.x > 46.0: reach(2)
			2: if p.z < 34.6 and p.x > 58.0: reach(3)
			3: if door.hits > 1 and p.z < 13.6: reach(4)
			4:
				if not chased and p.x < 53.5:
					chased = true
					if it.state == Stalker.S.GONE or it.dist(it.pos, p) > 13.0: it.arrive(Vector3(minf(p.x + 8.0, 60.0), 0, 2.4), [p])
					it.go(Stalker.S.CHASE); it.beat_t = 0.0; Sfx.play("shriek", -2); Fx.shake(0.3)
				if not lit and me.warmth > 0.15 and p.distance_to(hearth) < 3.9: dawn()
	hints(d, p)
func hints(d: float, p: Vector3) -> void:
	var h := hud as DarkHud; wake += d; still_t = 0.0 if me.velocity.length() > 0.5 else still_t + d; h.ask = ""
	if beat == 0 and me.walked < 0.4 and wake > 2.2: h.ask = "move"
	elif beat == 0 and me.raised == 0 and p.x > 12.6 and still_t > 0.6: h.ask = "light"
	elif beat == 0 and p.x > 12.6 and still_t > 5.0 and not me.lantern_up: h.ask = "light"

func on_died() -> void:
	deaths += 1; hud.hurt = 0.9
	if quiet: print("DARK caught %.1f" % clock, " beat ", beat, " at ", me.global_position.snapped(Vector3.ONE * 0.1), " it ", it.pos.snapped(Vector3.ONE * 0.1), " ", it.kind, " under ", me.under, " noise %.1f" % me.noise, " lit ", it.lit(me.global_position), " ", Stalker.S.keys()[it.state])
	await get_tree().create_timer(0.95).timeout; await hud.fade_to(1.0, 0.28).finished
	dry.restore(kept.dry)
	for i in posts.size(): posts[i].restore(kept.posts[i])
	door.restore(kept.door); me.rise(START[beat]); me.facing = Vector3(1, 0, 0) if beat < 3 else Vector3(0, 0, -1) if beat == 3 else Vector3(-1, 0, 0); enter(true); focus = me.global_position; dist = NEAR; await get_tree().create_timer(0.12).timeout; hud.fade_to(0.0, 0.5)

func track(d: float) -> void:
	if not me or lit: super(d); return
	var p := me.global_position; var want := p + me.facing * 0.9 + Vector3(0, 0, -0.5); var c := 0.0
	if it.state != Stalker.S.GONE: var v := it.pos - p; c = 1.0 - smoothstep(6.0, 15.0, v.length()); want += v.limit_length(4.2) * 0.62 * c + Vector3(0, 0, -1.5) * c
	near = lerpf(near, c, 1.0 - exp(-1.8 * d)); zoom = NEAR + 4.3 * near + (0.6 if beat == 4 else 0.0) - 0.8 * me.hid; dist = lerpf(dist, zoom, 1.0 - exp(-1.8 * d)); aim_camera(want, dist, d, 3.0)
	RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 1.2, dist * 0.90, dist * 0.70)); falling.position = focus + Vector3(-2, 5.0, -1)
func _process(d: float) -> void:
	super(d); if still or not me: return
	var fear := 0.0 if it.state in [Stalker.S.GONE, Stalker.S.FLEE] else 1.0 - smoothstep(3.0, 11.0, it.dist(it.pos, me.global_position)); me.dread = lerpf(me.dread, fear, 1.0 - exp(-3.0 * d)); var f := dry.near(me.global_position)
	Sfx.loops.heart.volume_db = linear_to_db(maxf(0.001, me.dread * 0.9 * (1.0 - day))); Sfx.loops.heart.pitch_scale = 0.9 + 0.5 * me.dread; Sfx.loops.drone.volume_db = linear_to_db(maxf(0.001, (0.07 + 0.22 * near) * (1.0 - day))); Sfx.loops.fire.volume_db = linear_to_db(maxf(0.001, 0.55 * (1.0 - smoothstep(2.0, 14.0, f)) + (0.45 if lit else 0.0)))
	if lit: hearth_light.light_energy = lerpf(hearth_light.light_energy, 2.0 - 0.9 * day + 0.12 * sin(Air.t * 9.0) + 0.09 * sin(Air.t * 23.0), 1.0 - exp(-3.0 * d))

func at_door(p: Vector3) -> bool: return door.hits < 2 and absf(p.z - door.position.z) < 1.8 and absf(p.x - door.position.x) < 2.5
func set_day(u: float) -> void:
	day = u; sun.light_energy = lerpf(0.19, 0.52, u); sun.light_color = Color(0.52, 0.68, 1.0).lerp(Color(1.0, 0.88, 0.74), u); env.ambient_light_color = Color(0.46, 0.60, 0.92).lerp(Color(0.95, 0.84, 0.84), u); env.ambient_light_energy = lerpf(0.10, 0.20, u); var m := NIGHT_MIST.lerp(DAY_MIST, u)
	RenderingServer.global_shader_parameter_set("mist_col", m); RenderingServer.global_shader_parameter_set("night_col", NIGHT_DARK.lerp(DAY_DARK, u)); env.background_color = Color(m.x, m.y, m.z); if deep: deep.albedo_color = Color(m.x, m.y, m.z)

## The hearth takes. The wind does the rest.
func dawn() -> void:
	lit = true; Sfx.play("burst", 0); Sfx.play("burn", 2); Fx.shake(0.5); Air.shock(hearth, 1.2)
	for f in [[0.0, -0.2, 4.6], [-0.8, 0.1, 3.3], [0.85, 0.05, 3.5], [-0.35, 0.55, 2.8], [0.45, 0.6, 2.6]]: var m := dry.flame(hearth + Vector3(f[0], 0.5, f[1]), 1.0); m.create_tween().tween_property(m, "scale", Vector3.ONE * f[2], 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	embers(hearth + Vector3.UP * 1.4, 34, Color("#ffb04a"), 0.06, Vector3(0.9, 0.3, 0.6), 4.0); if it.state != Stalker.S.GONE: it.go(Stalker.S.FLEE); Sfx.play("shriek", 2)
	look = hearth + Vector3(9.0, 0, 0.5); zoom = 18.0; await get_tree().create_timer(0.7).timeout; dry.light(Vector3(15.6, 0, 9.8), 1.5); Air.gust(1.0); Sfx.play("dawn", 0); zoom = 25.0; look = hearth + Vector3(16.0, 0, 3.0)
	create_tween().tween_method(set_day, 0.0, 1.0, 9.0).set_trans(Tween.TRANS_SINE); await get_tree().create_timer(3.5).timeout; for i in 3: Sfx.play("caw", -10.0, 0.2); await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(6.5).timeout; var h := hud as DarkHud; h.ended = true; if quiet: print("DARK END at %.1f" % clock, " deaths ", deaths)
	await get_tree().create_timer(1.2).timeout; while is_inside_tree() and not Input.is_action_just_pressed("lantern"): await get_tree().process_frame
	if not is_inside_tree(): return
	h.ended = false; await hud.fade_to(1.0, 0.8).finished; get_tree().reload_current_scene()
