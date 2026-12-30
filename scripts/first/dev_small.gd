extends "res://scripts/first/dev_fight.gd"
## The same test players against the small ones. They go from group to group, nearest first.
var states := {}
var tally := {}

func _physics_process(d: float) -> void:
	T += d; var p := me.global_position; me.bot_fire = false
	if T > limit * fights: print("FIGHTBOT timeout ", kind, " me ", p.snapped(Vector3.ONE * 0.1), " left ", w.alive().map(func(q): return [q.named(), q.group, q.global_position.snapped(Vector3.ONE * 0.1)])); get_tree().quit(); return
	watch_small()
	if kind == "look": look_out(); return
	if kind == "edge": edge(); return
	if kind == "line": line_up(); return
	if kind == "throw": throw_(); return
	if w.over:
		me.bot_move = Vector3.ZERO
		if w.hud.ending > 0 and w.hud.end_a > 0.9:
			done += 1
			if done >= fights: print("FIGHTBOT done %s wins %d of %d, %.1f ms per second of play, %s" % [kind, w.wins, fights, (Time.get_ticks_msec() - from_t) / T, tally]); get_tree().quit()
			else: w.again()
		return
	if p.z > 57.0:                                # over the gap
		if me.mode == Kindler.M.RUN: me.bot_move = (Vector3(26.0, 0, 57.6) - p).normalized() if p.z > 59.0 else Vector3(0, 0, -1)
		if p.z < 59.2 and me.mode == Kindler.M.RUN: me.press_dash()
		return
	var foe: Creature = w.nearest(p, 14.0)
	if not foe:                                   # walk to the next heap, round the crack
		var next: Small = null; for q in w.alive(): if not next or road(p, q.global_position) < road(p, next.global_position): next = q
		if next: me.bot_move = steer(p, next.global_position)
		return
	engage(foe, d)

func engage(foe: Creature, d: float) -> void:
	var p := me.global_position
	var down: Small = null                        # one that is down is worth a few steps: that is what the sword is for
	if kind != "walk": for q in w.pack: if q.up() and q.open() and q.stands() and q.global_position.distance_to(p) < (7.0 if kind == "sharp" else 5.0) and w.clear(p, q.global_position) and (not down or q.global_position.distance_to(p) < down.global_position.distance_to(p)): down = q
	if down: foe = down
	var v := foe.global_position - p; v.y = 0; var l := v.length(); wob_t -= d; wobble = lerpf(wobble, wob_to, 1.0 - exp(-6.0 * d))
	if wob_t < 0.0: wob_t = randf_range(0.2, 0.6); wob_to = randfn(0.0, {"sharp": 2.5, "fair": 6.5, "walk": 6.5}.get(kind, 0.0))
	me.bot_aim = v.rotated(Vector3.UP, deg_to_rad(wobble))
	if kind == "still": me.bot_move = Vector3.ZERO; return
	if down: me.bot_fire = true; me.bot_move = steer(p, down.global_position); if me.mode == Kindler.M.RUN and me.cool <= 0.0: dodge(v, l)
	if down: return
	me.bot_fire = l < 12.0
	if l > 8.5 or not (foe as Small).sees(): me.bot_move = steer(p, foe.global_position)
	else: circle(v, l, d)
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
	if me.ready_cut > 0.0: me.bot_fire = true; return
	if kind == "sharp" and me.mode == Kindler.M.RUN and me.cool <= 0.0:       # knock one over when it is close and about to spit
		for q in w.pack: if q is Wick and q.state == Wick.S.SWELL and q.t > 0.25 and q.global_position.distance_to(me.global_position) < 4.4 and w.ground(q.global_position) > 0.8: me.bot_move = me.flat_to(q); me.press_dash(); return
	var p := me.global_position; var sharp := kind == "sharp"
	if me.mode == Kindler.M.RUN and me.cool <= 0.0:
		for q in w.pack:
			if q is Burr and q.state == Burr.S.ROLL:
				var to: Vector3 = p - q.global_position; var key := "%d_%d" % [q.get_instance_id(), q.bounces + 10 * roundi(q.t * 0.0)]
				if to.length() < (2.9 if sharp else 3.6) and to.normalized().dot(q.road) > 0.86 and seen.get(key, -9.0) < T - 1.0:
					seen[key] = T; if sharp or randf() < 0.72: me.bot_move = -q.road if sharp else (Vector3(-q.road.z, 0, q.road.x) * side).normalized(); me.press_dash(); return
			if q is Mock and q.state == Mock.S.DROP and p.distance_to(q.spot) < 1.6 and q.t > (0.50 if sharp else 0.34):
				if seen.get(q, -9.0) < T - 0.6: seen[q] = T; if sharp or randf() < 0.8: me.bot_move = (p - q.spot).normalized() if p.distance_to(q.spot) > 0.2 and w.ground(p + (p - q.spot).normalized() * 3.0) > 0.4 else inward(p); me.press_dash(); return
	bolts_dodge()

func bolts_dodge() -> void:
	var sharp := kind == "sharp"; var p := me.global_position; if me.mode != Kindler.M.RUN or me.cool > 0.0: return
	for b in w.bolts.all:
		if b.kind != Bolts.ITS or b.seen: continue
		var q: Vector3 = p - b.p; var along: float = q.dot(b.v.normalized())
		if along < 0.0 or along > b.v.length() * (0.24 if sharp else 0.30) or (q - b.v.normalized() * along).length() > 0.50: continue
		if not sharp and seen.has(b): continue
		seen[b] = true
		if sharp or randf() < 0.62: me.bot_move = -b.v.normalized() if w.ground(p - b.v.normalized() * 3.8) > 0.3 or randf() < 0.3 else Vector3(-b.v.z, 0, b.v.x).normalized() * side; me.press_dash(); return

func watch_small() -> void:
	for q in w.pack:
		if not q.husk.is_empty() and not seen.has([q, "fly"]): seen[[q, "fly"]] = true; tally.fly = tally.get("fly", 0) + 1; if pics != "": get_tree().create_timer(0.13, true, true).timeout.connect(pic.bind("fly", q)); get_tree().create_timer(0.30, true, true).timeout.connect(pic.bind("flown", q))
		if q.bait or states.get(q, "") == q.named(): continue
		var n: String = q.named(); states[q] = n; tally[n] = tally.get(n, 0) + 1
		if pics != "": get_tree().create_timer({"heap": 0.8, "rise": 0.32, "swell": 0.55, "spit": 0.42, "spent": 0.5, "knocked": 0.5, "scuttle": 0.25, "dead": 0.35, "over": 0.3, "hold": 0.1, "coil": 0.66, "roll": 0.22, "dizzy": 0.4, "hang": 0.4, "drop": 0.50, "stuck": 0.12, "hop": 0.3, "wake": 1.35, "turn": 1.3, "sit": 0.6, "reel": 0.15, "walk": 0.4}.get(n, 0.2), true, true).timeout.connect(pic.bind(n, q))
	if me.embers == 2 and not seen.has("mend"): seen.mend = true; pic("mend")
	if me.mode != was_me:
		was_me = me.mode
		if pics != "" and was_me == Kindler.M.CUT: get_tree().create_timer(0.03, true, true).timeout.connect(pic.bind("cut")); get_tree().create_timer(0.12, true, true).timeout.connect(pic.bind("cut_after"))
	if w.hud.ending > 0 and w.hud.end_a > 0.8 and not seen.has("card"): seen.card = true; pic("card")

## Can one be shot off the stone? It stands by the edge, spitting, and is shot from inland.
var tries := 0
func edge() -> void:
	me.guard = 9.0; var q: Wick = seen.get("edge"); if not q: q = w.lay("wick", Vector3(26.0, 0, 54.6), 0, false); seen.edge = q
	if not seen.has("set"):
		seen.set = true; me.global_position = Vector3(26.0, 0, 50.6); me.firm = me.global_position; q.rise(); w.fighting = true; from_t = 0
	me.bot_aim = q.global_position - me.global_position; me.bot_move = Vector3.ZERO
	if q.state == Wick.S.HOLD and T > 0.9: q.go(Wick.S.SWELL); q.spat = 0; q.aim = q.facing
	me.bot_fire = T > 1.0
	if Engine.get_physics_frames() % 12 == 0 and T < 6.0: print("FIGHT edge t=%.1f %s ground=%.2f shove=%.1f hp=%.0f" % [T, Wick.S.keys()[q.state], w.ground(q.global_position), q.shove.length(), q.hp])
	if q.dead or T > 6.0: print("FIGHT edge ends: ", Wick.S.keys()[q.state], " over ", tally.get("over", 0)); get_tree().quit()

## Does a struck body do what it should? One into another, one over the edge, and a Burr from one to the next.
func throw_() -> void:
	me.guard = 9.0; me.bot_fire = false; me.bot_move = Vector3.ZERO; var at := int(T / 2.0); var u := fmod(T, 2.0)
	if seen.get("at", -1) != at:
		if at > 0:
			var o: Array = seen.them; print("FIGHT throw %d: thrown %s at %s, others %s, swings %d bowled %d" % [at, o[0].named(), o[0].global_position.snapped(Vector3.ONE * 0.1), o.slice(1).map(func(q): return [q.named(), q.hp]), me.stats.swings, w.bowls])
		if at == 3: get_tree().quit(); return
		seen.at = at
		for q in w.pack: q.sweep_up()
		w.pack.clear(); w.foes.clear(); var c := Vector3(26.0, 0, 53.6) if at == 1 else Vector3(26.0, 0, 44.0); seen.aim = Vector3(0, 0, 1) if at == 1 else Vector3(1, 0, 0); me.global_position = c - seen.aim * 1.4
		var them := [w.lay("burr" if at == 2 else "wick", c, 0, false)]
		if at != 1: them.append(w.lay("wick", c + Vector3(5.0, 0, 0.6), 0, false))
		if at == 2: them.append(w.lay("wick", c + Vector3(3.6, 0, -4.4), 0, false))
		seen.them = them; w.fighting = true
		for q in them: q.rise()
	for q in seen.them:
		q.rest_t = 99.0
		if not q.open() and u < 1.2: q.wait = 9.0
		if q is Wick: q.shy_t = 9.0
	if u > 0.9 and u < 1.0 and not seen.them[0].open() and not seen.them[0].dead: seen.them[0].topple(Vector3.ZERO)
	me.bot_aim = seen.aim; me.bot_fire = u > 1.05 and u < 1.12

## The models side by side, asleep and awake, for a look at their shapes.
func line_up() -> void:
	me.guard = 9.0; me.bot_move = Vector3.ZERO; me.bot_aim = Vector3(0, 0, -1)
	if seen.has("line"): return
	seen.line = true; me.global_position = Vector3(26.0, 0, 46.0); me.firm = me.global_position; w.focus = me.global_position
	for f in w.pack: f.visible = false
	var show := [["burr", ["Bush", "Tell"], Vector3(23.3, 0, 44.0)], ["burr", ["Body"], Vector3(25.0, 0, 43.8)], ["burr", ["Round"], Vector3(26.4, 0, 43.8)], ["mock", [], Vector3(28.0, 0, 42.6)], ["hermit", ["a"], Vector3(23.4, 0, 46.7)], ["hermit", ["b"], Vector3(28.8, 0, 47.0)]]
	for q: Array in show:
		var m: Node3D = load("res://assets/models/%s.glb" % q[0]).instantiate(); w.add_child(m); m.global_position = q[2]; Fx.own_materials(m, 0.5); m.rotation.y = 0.35
		if q[0] == "burr": for n in ["Bush", "Tell", "Body", "Round"]: m.find_child(n, true, false).visible = n in q[1]
		if q[0] == "hermit":
			for i in 7: m.find_child("Bit%d" % i, true, false).visible = false
			var up: bool = q[1][0] == "b"; for i in 6: m.find_child("Leg%d" % i, true, false).visible = up; m.find_child("Leg%d" % i, true, false).rotation = Vector3(-0.5, i * TAU / 6.0, 0)
			for n in ["ArmR", "ArmL", "Skull"]: m.find_child(n, true, false).visible = up
			if up: m.find_child("Shell", true, false).position.y = 0.5
	await w.get_tree().create_timer(0.6).timeout; pic("line"); await w.get_tree().create_timer(0.3).timeout; w.get_tree().quit()
