extends Node
## godot --headless --fixed-fps 60 -- --area=dark --play=solve [--beat=n] [--pics=prefix] : walks the whole of it through the real buttons.
## --play=blunder: always with the light up, wherever chance takes it. Every death must give everything back. --play=blind: never touches the light, and must get nowhere.
var w: Dark; var me: Bearer; var how := ""; var shots := ""; var n := 0; var t := 0.0; var seen := {}; var aim := Vector3.ZERO; var side := 1.0; var worst := 99.0; var down := 0.0; var limit := 160.0; var was := 0; var marks := []
func _ready() -> void:
	w = get_parent(); me = w.me; w.quiet = true; RenderingServer.render_loop_enabled = false
	if "--loud" in OS.get_cmdline_user_args(): w.it.struck.connect(func(p): print("DARK strike %.1f" % w.clock, " at ", p.snapped(Vector3.ONE * 0.1), " me ", me.global_position.snapped(Vector3.ONE * 0.1), " it ", w.it.pos.snapped(Vector3.ONE * 0.1), " door ", w.door.hits))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--play="): how = a.substr(7)
		if a.begins_with("--pics="): shots = a.substr(7)
		if a.begins_with("--limit="): limit = float(a.substr(8))
		if a == "--touch": fingers = true
		if a.begins_with("--seed="): seed(int(a.substr(7)))
var fingers := false; var held := false; var walking := false          # with --touch the test player's hands are fingers on the glass
func finger(i: int, p: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = get_viewport().get_screen_transform() * p; e.pressed = down; Input.parse_input_event(e)
func light(on: bool) -> void:
	if fingers:
		if on != held: held = on; finger(1, Vector2(1400, 600), on)
	elif on: Input.action_press("lantern")
	else: Input.action_release("lantern")
func to(x: float, z: float, r := 0.35) -> bool:
	var v := Vector3(x, 0, z) - me.global_position; v.y = 0
	if fingers:
		if v.length() < r:
			if walking: walking = false; finger(0, Vector2(300, 600), false)
			return true
		if not walking: walking = true; finger(0, Vector2(300, 600), true)
		var e := InputEventScreenDrag.new(); e.index = 0; e.position = get_viewport().get_screen_transform() * (Vector2(300, 600) + Vector2(v.x, v.z).normalized() * 80.0); Input.parse_input_event(e); return false
	for a in ["left", "right", "up", "down"]: Input.action_release(a)
	if v.length() < r: return true
	v = v.normalized(); Input.action_press("right" if v.x > 0 else "left", absf(v.x)); Input.action_press("down" if v.z > 0 else "up", absf(v.z)); return false
func on() -> void: n += 1; t = 0.0
func snap(tag: String) -> void:
	if shots == "" or seen.has(tag): return
	seen[tag] = 1; RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [shots, tag]); RenderingServer.render_loop_enabled = false
func done(ok: bool, why := "") -> void: set_physics_process(false); print("DARKBOT ", how, " ", "PASS" if ok else "FAIL", " ", why, " beat=", w.beat, " step=", n, " at=", me.global_position.snapped(Vector3.ONE * 0.1), " deaths=", w.deaths, " strikes=", w.it.strikes, " it=", Stalker.S.keys()[w.it.state], " time=%.1f" % w.clock); get_tree().quit()

func _physics_process(d: float) -> void:
	t += d; worst = minf(worst, w.ground(me.global_position)); down = down + d if me.state == Hero.S.DEAD else 0.0
	if down > 4.0: done(false, "stayed dead"); return
	if worst < 0.2: done(false, "off the floor"); return
	if "--cost" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 300 == 0: print("DARK cost %.0f: physics %.2f ms, frame %.2f ms, burning %d" % [w.clock, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, w.dry.burning.size()])
	if w.clock > limit: done(how != "solve", "time"); return
	if w.it.state != Stalker.S.GONE and w.it.t > 0.6: snap("it_%s_%d" % [Stalker.S.keys()[w.it.state].to_lower(), w.beat])
	if w.it.state == Stalker.S.SEARCH and w.it.t > 2.4: snap("nose_%d" % w.beat)
	if w.it.state == Stalker.S.STRIKE and w.it.hit: snap("hit_%d" % w.beat)
	if w.door.hits > 0 and w.beat == 3: snap("door%d" % w.door.hits)
	if w.it.state == Stalker.S.CHASE and w.it.t > 4.0 and w.it.hit: snap("run")
	match how:
		"solve":
			if Game.done.has("walked") and w.clock < 5.0: light(false); done(w.beat == 0 and not w.lit and w.day == 0.0 and w.dry.cells.all(func(c): return c.s == Dry.FRESH) and w.door.hits == 0, "and it is night again"); return
			solve()
		"lag":            # stops on the long bridge, is caught, and gets another try
			if w.deaths == 0: to(47.0, 9.8)
			else: solve()
		"idle":           # what a newcomer who does nothing is shown
			if w.clock > 3.6: snap("ask_move")
			if w.clock > 4.2: to(14.0, 46.2)
			if w.clock > 7.6: snap("ask_light"); if w.clock > 8.0: done(true)
		"blind":
			light(false); if to([24.0, 13.0][int(w.clock / 3.0) % 2], 45.0 + 1.4 * sin(w.clock * 1.7)): pass
			if w.beat > 0: done(false, "got past the leaves in the dark")
			elif w.clock > 25.0: done(true, "stopped by the leaves")
		"blunder":
			light(fmod(w.clock, 7.0) < 5.5)
			if t > 1.6 or aim == Vector3.ZERO: t = 0.0; aim = me.global_position + Vector3(randf_range(-4, 6), 0, randf_range(-5, 5))
			to(aim.x, aim.z)
			if w.deaths > was and me.state != Hero.S.DEAD:          # everything must stand as it was kept
				was = w.deaths; var now := w.dry.cells.map(func(c): return c.s); var ok: bool = now == w.kept.dry and w.door.hits == w.kept.door and me.global_position.distance_to(Dark.START[w.beat]) < 0.6
				for i in w.posts.size(): ok = ok and w.posts[i].lit == w.kept.posts[i][0] and w.posts[i].broken == w.kept.posts[i][1]
				if not ok: done(false, "a death did not give everything back"); return
	if me.state != Hero.S.DEAD and w.deaths > marks.size(): marks.append(w.beat); if how == "solve": n = 0

func solve() -> void:
	if me.state == Hero.S.DEAD: return
	if seen.get("beat", w.beat) != w.beat: n = 0; t = 0.0
	seen.beat = w.beat; var it := w.it; var far := it.dist(it.pos, me.global_position); var gone := it.state == Stalker.S.GONE
	match w.beat:
		0: match n:
			0: if to(14.0, 46.2): on()
			1: light(true); if t > 0.8: snap("burn"); light(false); on()
			2: if w.dry.gone("w1"): on()
			3: to(19.0, 46.2)
		1: match n:
			0: if w.posts[0].lit: snap("lamp"); on()
			1: if to(24.6, 46.4): on()
			2: if to(27.6, 49.2, 0.25): on()
			3: if w.came and t > 2.0 and (gone or it.pos.x > 41.0): on()
			4: if to(33.0, 46.4): on()
			5: if to(37.5, 45.7): on()
			6: to(48.0, 45.7)
		2: match n:
			0: if to(50.6, 48.9): on()
			1: light(true); if t > 0.45: light(false); on()
			2: if to(50.7, 42.9, 0.25): on()
			3: if w.dry.gone("w2") and it.pos.distance_to(Vector3(60, 0, 41)) > 5.0: on()
			4: if to(57.4, 42.3): on()
			5: if to(61.0, 40.8): on()
			6: to(61.0, 33.0)
		3: match n:
			0: if to(61.0, 24.5): on()
			1: if to(61.0, 17.5): on()
			2:
				light(true)
				if it.state == Stalker.S.STRIKE and it.locked: light(false); side = -side; on()
			3: if to(61.0 + 2.4 * side, 18.0) and t > 0.9: on()
			4:
				if w.door.hits > 1: n = 7; t = 0.0
				elif to(55.9 if side < 0 else 66.2, 21.0, 0.3): on()
			5: if t > 3.5 and far > 4.0 or it.state == Stalker.S.ROAM: n = 1; t = 0.0
			7: if to(61.0, 17.6): on()
			8: to(61.0, 12.8)
		4: match n:
			0: if to(58.4, 9.8): on()
			1: if to(20.0, 9.8): on()
			2: if to(12.8, 9.7): on()
			3: light(true); if w.lit: snap("hearth"); on()
			4: light(false); if t > 3.0: snap("dawn1"); on()
			5: if t > 4.0: snap("dawn2"); on()
			6: if (w.hud as DarkHud).end_a >= 1.0: snap("end"); on()
			7:
				if t < 1.6: pass
				elif "--again" in OS.get_cmdline_user_args(): light(true); Game.done.walked = true
				else: done(true, "the fire is lit")
