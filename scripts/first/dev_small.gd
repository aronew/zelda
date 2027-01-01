extends "res://scripts/first/dev_fight.gd"
## The same test players against the small ones. They go from group to group, nearest first.
var states := {}
func _ready() -> void:
	if DisplayServer.get_name() == "headless": get_tree().root.size = Vector2i(1280, 720)          # without a window the picture would be a small square, and nobody would see anybody
	super(); if kind == "poses": poses()
	elif kind == "deeds": deeds_()
	elif kind == "hit": hit_()
	elif kind == "track": track()
var tally := {}

func _physics_process(d: float) -> void:
	T += d; var p := me.global_position; me.bot_hold = holds_; me.bot_mend = false; tap_t -= d; if kind in ["hit", "track", "deeds"]: return
	if T > limit * fights:
		for q: Small in w.alive(): if q.up(): print("FIGHTBOT stuck %s at %s: goal %s, ground %.2f, empty %s, on wall %s, sees %s, clear %s, wait %.2f, rest %.2f, t %.2f, stun %.2f, hop %s" % [q.named(), q.global_position, q.goal, w.ground(q.global_position), w.empty(q.global_position), q.is_on_wall(), q.sees(), w.clear(q.global_position, p), q.wait, q.rest_t, q.t, q.stun, q.hop])
	if T > limit * fights: print("FIGHTBOT timeout ", kind, " me ", p.snapped(Vector3.ONE * 0.1), " left ", w.alive().map(func(q): return [q.named(), q.group, q.global_position.snapped(Vector3.ONE * 0.1)])); get_tree().quit(); return
	watch_small()
	if kind == "look": look_out(); return
	if kind == "edge": edge(); return
	if kind == "line": line_up(); return
	if kind == "poses": return
	if kind == "throw": throw_(); return
	if kind == "ring": ring_(); return
	if kind == "hour": red(); return
	if w.over:
		me.bot_move = Vector3.ZERO
		if w.hud.ending > 0 and w.hud.end_a > 0.9:
			done += 1
			if done >= fights: print("FIGHTBOT done %s wins %d of %d, %.1f ms per second of play, %s" % [kind, w.wins, fights, (Time.get_ticks_msec() - from_t) / T, tally]); get_tree().quit()
			else: w.again()
		return
	if p.z > 57.0:                                # over the gap
		if me.mode == Hunter.M.RUN: me.bot_move = (Vector3(26.0, 0, 57.6) - p).normalized() if p.z > 59.0 else Vector3(0, 0, -1)
		if p.z < 59.2 and me.mode == Hunter.M.RUN: me.press_dash()
		return
	var foe: Creature = w.nearest(p, 14.0)
	if not foe:                                   # walk to the next heap, round the crack
		var next: Small = null; for q in w.alive(): if not next or road(p, q.global_position) < road(p, next.global_position): next = q
		if next: me.bot_move = steer(p, next.global_position)
		return
	engage(foe, d)

## What each kind does as long as you do not matter to it, five pictures of every deed: --play=deeds --pics=prefix [--who=wick,burr]
func deeds_() -> void:
	RenderingServer.render_loop_enabled = false; await get_tree().physics_frame; w.still = true; w.hud.visible = false; me.frozen = true; me.guard = 999.0; w.hud.fade.color.a = 0.0; var list := "wick,burr,mock,hermit"; for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): list = a.substr(6)
	for q in w.pack: q.sweep_up()
	w.pack.clear(); w.foes.clear(); w.quiet = true
	for n in list.split(","):
		var at := Vector3(26.0, 0, 43.0); me.global_position = at + Vector3(0, 0, 40.0); var q: Small = w.lay(n, at, 3); var names := {"go": 1.6, "heed": 3.0}; for v: Array in q.deeds(): names[v[0]] = v[1]
		for what: String in names:
			q.global_position = at; q.home = at; q.facing = Vector3(-0.8, 0, 0.6); q.model.rotation.y = atan2(q.facing.x, q.facing.z); q.begin(what, names[what]); q.goal = at + Vector3(-3.4, 0, 1.6); q.side = 1.0; var k := 0
			for f in int(names[what] * 60.0) + 1:
				await get_tree().physics_frame; w.focus = q.global_position + Vector3(0, 0, 0.6); w.dist = 9.0; w.aim_camera(w.focus, 9.0, 1.0, 60.0); w.lit_round()
				if what == "heed": q.deed = "heed"; q.deed_t += 1.0 / 60.0; q.heed = 0.8
				else: q.heed = 0.0; w.beat(1.0 / 60.0)
				if q.deed != what: q.begin(what, names[what]); q.deed_t = names[what]
				if f >= int(names[what] * 60.0 * (k + 0.5) / 5.0) and k < 5: k += 1; RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
				if RenderingServer.render_loop_enabled: get_viewport().get_texture().get_image().save_png("%s_%s_%s%d.png" % [pics, n, what, k]); RenderingServer.render_loop_enabled = false
		q.sweep_up(); w.pack.clear(); w.foes.clear()
	get_tree().quit()

## Each kind from close by, asleep, noticing you, getting up, at work, struck and worn out. --play=poses --pics=prefix [--who=wick,burr]
func poses() -> void:
	await get_tree().physics_frame; w.still = true; w.hud.visible = false; me.frozen = true; me.guard = 999.0; w.hud.fade.color.a = 0.0; var list := "wick,burr,mock,hermit"; for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): list = a.substr(6)
	for q in w.pack: q.sweep_up()
	w.pack.clear(); w.foes.clear(); w.quiet = true; w.act_t = -9.0
	for n in list.split(","):
		var at := Vector3(26.0, 0, 43.0); me.global_position = at + Vector3(0.6, 0, 6.2); var q: Small = w.lay(n, at, 3); q.facing = Vector3(-0.5, 0, 0.9).normalized(); q.model.rotation.y = atan2(q.facing.x, q.facing.z)
		var was_ := ""; var clock_ := 0.0; var steps := {"free": [0.4], "rise": [0.2, 0.6], "hold": [0.3], "stroll": [0.3, 0.6], "trot": [0.4, 0.8], "swell": [0.2, 0.7], "spit": [0.1, 0.4], "spent": [0.5, 1.2], "coil": [0.3, 0.9], "roll": [0.35], "dizzy": [0.5, 1.6], "hang": [0.5], "drop": [0.4, 0.85], "stuck": [0.3, 1.0], "hop": [0.4], "wake": [0.6, 1.1, 1.6], "walk": [0.6], "raise": [0.7], "turn": [0.9, 2.0], "sit": [0.9], "knocked": [0.4, 1.2], "heave": [0.15, 0.3, 0.6, 1.0], "slam": [0.1, 0.16, 0.22, 0.3]}; var back := 9.0 if n == "sow" else 7.5
		w.fighting = true; var looked := 0.0; shots.clear()
		for f in 60 * 13:
			await get_tree().physics_frame; w.beat(1.0 / 60.0); w.focus = q.global_position + Vector3(0, 0, 0.6 if n != "sow" else -0.6); w.dist = back; w.aim_camera(w.focus, back, 1.0, 60.0); w.lit_round(); clock_ += 1.0 / 60.0
			if q.asleep and q.delay <= 0.0 and q.heed > 0.55 and looked == 0.0: looked = 1.0; await pic(n + "_looks")
			if q.named() != was_: was_ = q.named(); clock_ = 0.0
			for k: float in steps.get(was_, []): if absf(clock_ - k) < 0.009: await pic("%s_%s%02d" % [n, was_, roundi(k * 10)])
			if f == 60 * 9: q.blow(Vector3(0.3, 0, -1).normalized(), Vector3(0.3, 0, -1).normalized(), 7.0, false); await get_tree().physics_frame; w.beat(0.1); await pic(n + "_struck")
			if f == 60 * 10: q.blow(Vector3(0.3, 0, -1).normalized(), Vector3(0.3, 0, -1).normalized(), 15.0, true)
		q.sweep_up(); w.pack.clear(); w.foes.clear(); w.bolts.clear()
	get_tree().quit()

## What a blow does to the picture, frame by frame: how white the one struck is, how far it is pushed, how far the screen jumps. A row of three, then a great swing. --play=hit [--who=burr] [--pics=prefix]
var holds_ := false
func hit_() -> void:
	await get_tree().physics_frame; w.quiet = true; w.hud.fade.color.a = 0.0; me.guard = 999.0; var n := "wick"; for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): n = a.substr(6)
	for q in w.pack: q.sweep_up()
	w.pack.clear(); w.foes.clear(); var c := Vector3(26.0, 0, 44.0); var cam := get_viewport().get_camera_3d(); var film := pics != ""
	var last_one := "--last" in OS.get_cmdline_user_args()                # the third blow ends it
	for great: bool in [false] if last_one else [false, true]:
		me.global_position = c + Vector3(-0.8, 0, 1.6); me.firm = me.global_position; w.focus = me.global_position; var q: Small = w.lay(n, c, 9 + int(great)); w.fighting = true; q.rise()
		for i in 110: await get_tree().physics_frame; q.rest_t = 99.0; q.wait = 99.0
		if q is Mock: q.global_position = c; q.down(Vector3.FORWARD); q.limp = 9.0
		if last_one: q.hp = 12.0
		RenderingServer.render_loop_enabled = film; var pressed := 0; var since := 0.0; var blow := 0; var last := q.hp; var at := q.global_position; var out := PackedStringArray()
		for i in 80:
			me.bot_aim = q.global_position - me.global_position; me.bot_move = Vector3.ZERO; q.rest_t = 99.0; q.wait = 99.0; holds_ = great and i < 33
			if not great and pressed < 3 and i >= [3, 14, 28][pressed]: me.press_blow(); pressed += 1
			if film: await RenderingServer.frame_post_draw
			else: await get_tree().process_frame
			since += 1.0 / 60.0; if q.hp < last: last = q.hp; blow += 1; since = 0.0; out.append("  blow %d: life left %.0f" % [blow, q.hp])
			if blow == 0 or since > 0.6: at = q.global_position; continue
			var off: Vector3 = cam.global_position - (w.focus as Vector3) - Vector3(0, sin(Stage.CAM_PITCH), cos(Stage.CAM_PITCH)) * float(w.dist); var per := cam.unproject_position(c).distance_to(cam.unproject_position(c + Vector3.RIGHT)); var x := off.dot(cam.global_basis.x) * per; var y := off.dot(cam.global_basis.y) * per
			out.append("    %.3f s  white %.2f  screen %5.1f px (%5.1f %5.1f)  moved %.2f  time %.2f" % [since, minf(1.0, q.flash), Vector2(x, y).length(), x, y, q.global_position.distance_to(at), Engine.time_scale])
			if film: var shot := get_viewport().get_texture().get_image(); var m := cam.unproject_position(c + Vector3.UP * 0.6) * (shot.get_width() / get_viewport().get_visible_rect().size.x); shot.get_region(Rect2i(Vector2i(m) - Vector2i(260, 200), Vector2i(520, 340))).save_png("%s_%s%d_%02d.png" % [pics, "great" if great else "blow", blow, roundi(since * 60.0)])
		RenderingServer.render_loop_enabled = not film; print("HIT %s %s\n%s" % [n, "great swing" if great else "row of three", "\n".join(out)]); q.sweep_up(); w.pack.erase(q); w.foes.erase(q)
	get_tree().quit()

func shots_near(r: float) -> int:
	var n := 0
	for b in w.bolts.all: n += int(b.kind == Bolts.ITS and b.p.distance_to(me.global_position) < r)
	return n
func engage(foe: Creature, d: float) -> void:
	var p := me.global_position; var down: Small = null       # one that is on its back is worth a few steps
	if kind != "walk": for q in w.pack: if q.up() and q.open() and q.stands() and q.global_position.distance_to(p) < (7.0 if kind == "sharp" else 5.0) and w.clear(p, q.global_position) and (not down or q.global_position.distance_to(p) < down.global_position.distance_to(p)): down = q
	if down: foe = down
	var v := foe.global_position - p; v.y = 0; var l := v.length() - foe.girth; wob_t -= d; wobble = lerpf(wobble, wob_to, 1.0 - exp(-6.0 * d))
	if wob_t < 0.0: wob_t = randf_range(0.2, 0.6); wob_to = randfn(0.0, {"sharp": 2.5, "fair": 6.5, "walk": 6.5}.get(kind, 0.0))
	me.bot_aim = v.rotated(Vector3.UP, deg_to_rad(wobble))
	if kind == "still": me.bot_move = Vector3.ZERO; return
	if me.mode == Hunter.M.HOUR: me.press_blow(); return
	var round_ := 0; var up := 0
	for q in w.pack: if q.up() and q.stands(): up += 1; round_ += int(q.global_position.distance_to(p) < 3.4)
	if me.hour_known and me.blood >= Hunter.FLASK and up >= 3 and kind != "walk": me.start_hour(); return
	if kind != "walk" and me.blood >= Hunter.GULP and me.hp < me.hearts and l > 4.2 and shots_near(5.0) == 0: me.bot_mend = true
	# a heavy one is only hit while it sits; the rest whenever they are in reach
	var stone := foe is Hermit and not (foe as Hermit).open()
	if stone:
		circle(v, l, d); if l < 2.0 and kind == "walk": tap(l)
	elif l > 1.2: me.bot_move = steer(p, foe.global_position)
	else: me.bot_move = Vector3.ZERO
	if not stone and foe.stands():
		if kind == "sharp" and round_ >= 2 and me.wind > 0.0 or me.full: me.bot_hold = not me.full
		else: tap(l)
	if kind != "walk": dodge(v, l)

## Stands at the north wall and looks out into the mist.
func look_out() -> void:
	if not seen.has("there"): seen.there = true; me.global_position = Vector3(26.4, 0, 7.6); me.firm = me.global_position; w.focus = me.global_position
	me.bot_aim = Vector3(0, 0, -1); me.bot_move = Vector3.ZERO; me.guard = 9.0
	if T > 1.5 and not seen.has("far"): seen.far = true; pic("far")
	if T > 2.5 and not seen.has("eyes"): seen.eyes = true; w.on_won(); get_tree().create_timer(0.10, true, false, true).timeout.connect(pic.bind("eyes")); get_tree().create_timer(1.4, true, false, true).timeout.connect(pic.bind("gone"))
	if T > 5.0: get_tree().quit()

func road(a: Vector3, b: Vector3) -> float: var c: Vector3 = w.road_to(a, b); return a.distance_to(c) + c.distance_to(b)
func inward(p: Vector3) -> Vector3: var v := Vector3(26.0, 0, 44.0 if p.z > 30.0 else 15.6) - p; return v.normalized()

## The straight way, or round the head of the crack.
func steer(p: Vector3, to: Vector3) -> Vector3:
	var v: Vector3 = w.road_to(p, to) - p; v.y = 0; v = v.normalized()
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]: var q := v.rotated(Vector3.UP, a); if w.ground(p + q * 0.9) > 0.4 and w.empty(p + q * 0.8): return q
	return v

func dodge(v: Vector3, l: float) -> void:
	if me.ready_cut > 0.0: me.press_blow(); return
	var p := me.global_position; var sharp := kind == "sharp"
	if me.mode in [Hunter.M.RUN, Hunter.M.BLOW] and me.cool <= 0.0:
		for q in w.pack:
			if q is Burr and q.state == Burr.S.ROLL:
				var to: Vector3 = p - q.global_position; var key := "%d_%d" % [q.get_instance_id(), q.bounces + 10 * roundi(q.t * 0.0)]
				if to.length() < (2.9 if sharp else 3.6) and to.normalized().dot(q.road) > 0.86 and seen.get(key, -9.0) < T - 1.0:
					seen[key] = T; if sharp or randf() < 0.72: me.bot_move = -q.road if sharp else (Vector3(-q.road.z, 0, q.road.x) * side).normalized(); me.press_dash(); return
			# out from under the spade: right through her, or round to her side
			if q is Sow and (q.state == Sow.S.HEAVE and q.t > Sow.TUNE.heave - (0.04 if sharp else 0.13) or q.state == Sow.S.SLAM and q.t < 0.1) and p.distance_to(q.global_position) < Sow.TUNE.reach + 1.0:
				var key := "s%d_%d" % [q.get_instance_id(), int(T * 0.7)]; if not seen.has(key): seen[key] = true; if sharp or randf() < 0.75: me.bot_move = (q.global_position - p).normalized(); me.press_dash()
				return
			if q is Mock and q.state == Mock.S.DROP and p.distance_to(q.spot) < 1.6 and q.t > Mock.TUNE.drop - (0.25 if sharp else 0.48):
				if seen.get(q, -9.0) < T - 0.6: seen[q] = T; if sharp or randf() < 0.8: me.bot_move = (p - q.spot).normalized() if p.distance_to(q.spot) > 0.2 and w.ground(p + (p - q.spot).normalized() * 3.0) > 0.4 else inward(p); me.press_dash(); return
	bolts_dodge()

func bolts_dodge() -> void:
	var sharp := kind == "sharp"; var p := me.global_position; if not me.mode in [Hunter.M.RUN, Hunter.M.BLOW] or me.cool > 0.0: return
	for b in w.bolts.all:
		if b.kind != Bolts.ITS or b.seen: continue
		if sharp and seen.get(b, 0) is int and b.p.distance_to(p) < 2.6 and me.mode == Hunter.M.RUN and (p - b.p).normalized().dot(b.v.normalized()) > 0.9 and not seen.has(b) and randf() < 0.5: seen[b] = 1; me.bot_aim = -b.v.normalized(); me.press_blow(); return
		var q: Vector3 = p - b.p; var along: float = q.dot(b.v.normalized())
		if along < 0.0 or along > b.v.length() * (0.24 if sharp else 0.30) or (q - b.v.normalized() * along).length() > 0.50: continue
		if not sharp and seen.has(b): continue
		seen[b] = true
		if sharp or randf() < 0.62: me.bot_move = -b.v.normalized() if w.ground(p - b.v.normalized() * 3.8) > 0.3 or randf() < 0.3 else Vector3(-b.v.z, 0, b.v.x).normalized() * side; me.press_dash(); return

func watch_small() -> void:
	for q in w.pack:
		if not q.husk.is_empty() and not seen.has([q, "fly"]): seen[[q, "fly"]] = true; tally.fly = tally.get("fly", 0) + 1; if pics != "": get_tree().create_timer(0.13, true, true).timeout.connect(pic.bind("fly", q)); get_tree().create_timer(0.30, true, true).timeout.connect(pic.bind("flown", q))
		if states.get(q, "") == q.named(): continue
		var n: String = q.named(); states[q] = n; tally[n] = tally.get(n, 0) + 1
		if pics != "": get_tree().create_timer({"nap": 0.8, "rise": 0.45, "swell": 0.75, "spit": 0.30, "spent": 0.6, "knocked": 0.5, "stroll": 0.4, "dead": 0.35, "hold": 0.1, "trot": 0.5, "coil": 0.85, "roll": 0.3, "dizzy": 0.6, "hang": 0.6, "drop": 0.82, "stuck": 0.2, "hop": 0.4, "wake": 1.5, "turn": 1.6, "sit": 0.9, "reel": 0.25, "walk": 0.6}.get(n, 0.2), true, true).timeout.connect(pic.bind(n, q))
	if me.drinking > 0.5 and not seen.has("mend"): seen.mend = true; pic("mend")
	if me.mode != was_me:
		was_me = me.mode
		if pics != "" and was_me == Hunter.M.BLOW: var c := me.combo; get_tree().create_timer(0.085, true, true).timeout.connect(pic.bind("blow%d" % c)); get_tree().create_timer(0.16, true, true).timeout.connect(pic.bind("after%d" % c))
		if pics != "" and was_me == Hunter.M.CUT: get_tree().create_timer(0.03, true, true).timeout.connect(pic.bind("cut")); get_tree().create_timer(0.12, true, true).timeout.connect(pic.bind("cut_after"))
	if w.hud.ending > 0 and w.hud.end_a > 0.8 and not seen.has("card"): seen.card = true; pic("card")

## Can one be pushed off the stone while it lives? It stands at the rim, and is struck from inland until it is dead.
var tries := 0
func edge() -> void:
	me.guard = 9.0; var q: Wick = seen.get("edge"); if not q: q = w.lay("wick", Vector3(26.0, 0, 54.6), 0); seen.edge = q
	if not seen.has("set"):
		seen.set = true; me.global_position = Vector3(26.0, 0, 50.6); me.firm = me.global_position; q.rise(); w.fighting = true; from_t = 0
	me.bot_aim = q.global_position - me.global_position; me.bot_move = Vector3.ZERO; seen.low = minf(seen.get("low", 9.0), w.ground(q.global_position) if not q.dead else 9.0)
	if T > 1.0: me.bot_move = (q.global_position - me.global_position).normalized() if me.global_position.distance_to(q.global_position) > 1.8 else Vector3.ZERO; if me.global_position.distance_to(q.global_position) < 2.2: tap(1.0)
	if q.dead or T > 14.0: print("FIGHT edge ends: ", q.named(), " after %.1f s and %d blows, nearest to the edge while alive %.2f, left the stone %s" % [T, me.stats.blows, seen.low, not q.husk.is_empty()]); get_tree().quit()

## How quickly its body really moves: root and head, sixty times a second, in numbers. The hunter only stands there. --play=track [--who=wick,burr]
func track() -> void:
	await get_tree().physics_frame; w.still = true; me.frozen = true; me.guard = 999.0; var list := "wick,burr,mock,hermit"; for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): list = a.substr(6)
	for q in w.pack: q.sweep_up()
	w.pack.clear(); w.foes.clear(); w.quiet = true; w.act_t = -9.0
	for n in list.split(","):
		var at := Vector3(26.0, 0, 43.0); me.global_position = at + Vector3(0.6, 0, 6.2); var q: Small = w.lay(n, at, 3); q.facing = Vector3(-0.5, 0, 0.9).normalized(); q.model.rotation.y = atan2(q.facing.x, q.facing.z)
		w.fighting = true; var h: Node3D = q.model.find_child("Skull", true, false)
		for f in 60 * 20:
			await get_tree().physics_frame; w.beat(1.0 / 60.0); if f == 20 and q.asleep: q.rise()
			var p := q.global_position; var o := h.global_position; print("TRACK %s %d %s %.3f %.3f %.3f %.3f %.3f %.3f" % [n, f, q.named(), q.t, p.x, p.z, o.x, o.y, o.z])
		q.sweep_up(); w.pack.clear(); w.foes.clear(); w.bolts.clear()
	get_tree().quit()

## Does a struck body do what it should? One into another, one over the edge, and a Burr from one to the next.
func throw_() -> void:
	me.guard = 9.0; me.bot_move = Vector3.ZERO; var at := int(T / 2.0); var u := fmod(T, 2.0)
	if seen.get("at", -1) != at:
		if at > 0:
			var o: Array = seen.them; print("FIGHT throw %d: thrown %s at %s, others %s, flew %d bowled %d" % [at, o[0].named(), o[0].global_position.snapped(Vector3.ONE * 0.1), o.slice(1).map(func(q): return [q.named(), q.hp]), me.stats.flew, w.bowls])
		if at == 3: get_tree().quit(); return
		seen.at = at
		for q in w.pack: q.sweep_up()
		w.pack.clear(); w.foes.clear(); var c := Vector3(26.0, 0, 53.6) if at == 1 else Vector3(26.0, 0, 44.0); seen.aim = Vector3(0, 0, 1) if at == 1 else Vector3(1, 0, 0); me.global_position = c - seen.aim * 1.4
		var them := [w.lay("burr" if at == 2 else "wick", c, 0)]
		if at != 1: them.append(w.lay("wick", c + Vector3(4.0, 0, 0.4), 0))
		if at == 2: them.append(w.lay("wick", c + Vector3(3.2, 0, -3.6), 0))
		seen.them = them; w.fighting = true
		for q in them: q.rise()
		them[0].hp = 4.0                              # the last blow is the one that throws
	for q in seen.them:
		q.rest_t = 99.0
		if not q.open() and u < 1.2: q.wait = 9.0
	me.bot_aim = seen.aim; if u > 1.25 and u < 1.27: me.press_blow()

## The great swing with a ring of them round you, and the red hour.
func round_me(kinds_: Array, r: float) -> void:
	for q in w.pack: q.sweep_up()
	w.pack.clear(); w.foes.clear(); var c := Vector3(26.0, 0, 45.0); me.global_position = c; me.firm = c; w.focus = c; seen.them = []
	for i in kinds_.size(): var q: Small = w.lay(kinds_[i], c + Vector3(0, 0, r).rotated(Vector3.UP, i * TAU / kinds_.size() + 0.4), 0); seen.them.append(q); q.rise()
	w.fighting = true
func ring_() -> void:
	me.guard = 9.0; me.bot_move = Vector3.ZERO; me.bot_aim = Vector3(0.4, 0, -1)
	if not seen.has("set"): seen.set = true; round_me(["wick", "burr", "wick", "burr", "wick"], 2.4)
	for q in seen.them: if is_instance_valid(q) and not q.dead: q.wait = 9.0; q.rest_t = 9.0
	me.bot_hold = T > 1.0 and T < 1.65
	if T > 1.5 and not seen.has("w"): seen.w = true; pic("wound")
	if me.mode == Hunter.M.BLOW and me.combo == 4 and not seen.has("g"): seen.g = true; for k: float in [0.10, 0.17, 0.26, 0.40, 0.6]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("great%02d" % roundi(k * 100)))
	if T > 1.9 and not seen.has("down"): seen.down = true; print("FIGHT ring: down %d of %d, life %s" % [seen.them.filter(func(q: Small) -> bool: return q.dead or q.open()).size(), seen.them.size(), seen.them.map(func(q: Small) -> float: return q.hp)])
	if T > 3.2: print("FIGHT ring: flew %d of %d, left %d" % [me.stats.flew, seen.them.size(), w.alive().size()]); get_tree().quit()
func red() -> void:
	me.guard = 9.0; me.bot_move = Vector3.ZERO; me.hour_known = true
	if not seen.has("set"): seen.set = true; round_me(["wick", "mock", "burr", "wick", "mock", "burr", "hermit"], 5.0); me.blood = 90.0
	if T > 1.4 and not seen.has("go"): seen.go = true; me.start_hour(); seen.r0 = Time.get_ticks_msec(); pic("hour0")
	if me.mode == Hunter.M.HOUR:
		var best: Creature = null; var l := INF
		for f in w.foes: var m: float = 20.0 * me.hour.hit.get(f, 0) + f.global_position.distance_to(me.global_position); if m < l: l = m; best = f
		if best: me.bot_aim = best.global_position - me.global_position
		if int(me.hour.left * 60.0) % 16 == 0: me.press_blow(); pic("hour%d" % (1 + me.hour.n / 3))
	elif seen.has("go") and not seen.has("end"): seen.end = true; seen.n = me.hour.n; for k: float in [0.02, 0.2, 0.45]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("hourend%02d" % roundi(k * 100)))
	if seen.has("end"): seen.e = seen.get("e", 0.0) + 1.0 / 60.0; if seen.e > 1.8: print("FIGHT red hour: strokes %d, left %d of 7, scale %.2f" % [seen.n, w.alive().size(), Engine.time_scale]); get_tree().quit()

## The models side by side, asleep and awake, for a look at their shapes.
func line_up() -> void:
	me.guard = 9.0; me.bot_move = Vector3.ZERO; me.bot_aim = Vector3(0, 0, -1)
	if seen.has("line"): return
	seen.line = true; me.global_position = Vector3(26.0, 0, 46.0); me.firm = me.global_position; w.focus = me.global_position
	for f in w.pack: f.visible = false
	var show := [["burr", ["Body"], Vector3(25.0, 0, 43.8)], ["burr", ["Round"], Vector3(26.4, 0, 43.8)], ["mock", [], Vector3(28.0, 0, 42.6)], ["hermit", ["a"], Vector3(23.4, 0, 46.7)], ["hermit", ["b"], Vector3(28.8, 0, 47.0)]]
	for q: Array in show:
		var m: Node3D = load("res://assets/models/%s.glb" % q[0]).instantiate(); w.add_child(m); m.global_position = q[2]; Fx.own_materials(m, 0.5); m.rotation.y = 0.35
		if q[0] == "burr": for n in ["Body", "Round"]: m.find_child(n, true, false).visible = n in q[1]
		if q[0] == "hermit":
			for i in 7: m.find_child("Bit%d" % i, true, false).visible = false
			var up: bool = q[1][0] == "b"; for i in 6: m.find_child("Leg%d" % i, true, false).visible = up; m.find_child("Leg%d" % i, true, false).rotation = Vector3(-0.5, i * TAU / 6.0, 0)
			for n in ["ArmR", "ArmL", "Skull"]: m.find_child(n, true, false).visible = up
			if up: m.find_child("Shell", true, false).position.y = 0.5
	await w.get_tree().create_timer(0.6).timeout; pic("line"); await w.get_tree().create_timer(0.3).timeout; w.get_tree().quit()
