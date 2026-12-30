extends "res://scripts/first/dev_fight.gd"
## The same test players against the small ones. They go from group to group, nearest first.
var states := {}
var tally := {}

func _physics_process(d: float) -> void:
	T += d; var p := me.global_position; me.bot_fire = false
	if T > limit * fights: print("FIGHTBOT timeout ", kind, " me ", p.snapped(Vector3.ONE * 0.1), " left ", w.wicks.filter(func(q): return not q.dead and not q.bait).map(func(q): return [Wick.S.keys()[q.state], q.global_position.snapped(Vector3.ONE * 0.1)])); get_tree().quit(); return
	watch_small()
	if kind == "look": look_out(); return
	if kind == "edge": edge(); return
	if kind == "swap": swap(); return
	if w.over:
		me.bot_move = Vector3.ZERO
		if w.hud.ending > 0 and w.hud.end_a > 0.9:
			done += 1
			if done >= fights: print("FIGHTBOT done %s wins %d of %d, %.1f ms per second of play, knocked %d, over %d" % [kind, w.wins, fights, (Time.get_ticks_msec() - from_t) / T, tally.get("knocked", 0), tally.get("over", 0)]); get_tree().quit()
			else: w.again()
		return
	if p.z > 26.2:
		if me.mode == Kindler.M.RUN: me.bot_move = (Vector3(20.6, 0, 27.6) - p).normalized() if p.z > 28.9 else Vector3(-0.1, 0, -1)
		if p.z < 29.0 and me.mode == Kindler.M.RUN: me.press_dash()
		return
	var foe: Creature = w.nearest(p, 14.0)
	if not foe:                                   # walk to the next heap, round the crack
		var next: Wick = null; for q in w.wicks: if not q.dead and not q.bait and (not next or q.group < next.group or q.group == next.group and q.global_position.distance_to(p) < next.global_position.distance_to(p)): next = q
		if next: me.bot_move = steer(p, next.global_position)
		return
	var v := foe.global_position - p; v.y = 0; var l := v.length(); wob_t -= d; wobble = lerpf(wobble, wob_to, 1.0 - exp(-6.0 * d))
	if wob_t < 0.0: wob_t = randf_range(0.2, 0.6); wob_to = randfn(0.0, {"sharp": 2.5, "fair": 6.5, "walk": 6.5}.get(kind, 0.0))
	me.bot_aim = v.rotated(Vector3.UP, deg_to_rad(wobble))
	if kind == "still": me.bot_move = Vector3.ZERO; return
	me.bot_fire = l < 12.0
	if l > 8.5 or not (foe as Wick).sees(): me.bot_move = steer(p, foe.global_position)
	else: circle(v, l, d)
	if kind != "walk": dodge(v, l)

## Stands at the north wall and looks out into the mist.
func look_out() -> void:
	if not seen.has("there"): seen.there = true; me.global_position = Vector3(22.8, 0, 12.3); me.firm = me.global_position; w.focus = me.global_position
	me.bot_aim = Vector3(0, 0, -1); me.bot_move = Vector3.ZERO; me.guard = 9.0
	if T > 1.5 and not seen.has("far"): seen.far = true; pic("far")
	if T > 2.5 and not seen.has("eyes"): seen.eyes = true; w.on_won(); get_tree().create_timer(0.10, true, false, true).timeout.connect(pic.bind("eyes")); get_tree().create_timer(1.4, true, false, true).timeout.connect(pic.bind("gone"))
	if T > 5.0: get_tree().quit()

## The straight way, or round the head of the crack.
func steer(p: Vector3, to: Vector3) -> Vector3:
	var south := p.z > 18.6; var over := to.z > 18.6; if south != over and (p.x > 21.5 or to.x > 21.5) and p.x > 20.6: to = Vector3(20.2, 0, 18.4)
	var v := (to - p); v.y = 0; v = v.normalized()
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]: var q := v.rotated(Vector3.UP, a); if w.ground(p + q * 0.9) > 0.4 and w.empty(p + q * 0.8): return q
	return v

func dodge(v: Vector3, l: float) -> void:
	if me.ready_cut > 0.0: me.bot_fire = true; return
	if kind == "sharp" and me.mode == Kindler.M.RUN and me.cool <= 0.0:       # knock one over when it is close and about to spit
		for q in w.wicks: if q.state == Wick.S.SWELL and q.t > 0.25 and q.global_position.distance_to(me.global_position) < 4.4 and w.ground(q.global_position) > 0.8: me.bot_move = me.flat_to(q); me.press_dash(); return
	bolts_dodge()

func bolts_dodge() -> void:
	var sharp := kind == "sharp"; var p := me.global_position; if me.mode != Kindler.M.RUN or me.cool > 0.0: return
	for b in w.bolts.all:
		if b.kind != Bolts.ITS or b.seen: continue
		var q := p - b.p; var along: float = q.dot(b.v.normalized())
		if along < 0.0 or along > b.v.length() * (0.24 if sharp else 0.30) or (q - b.v.normalized() * along).length() > 0.50: continue
		if not sharp and seen.has(b): continue
		seen[b] = true
		if sharp or randf() < 0.62: me.bot_move = -b.v.normalized() if w.ground(p - b.v.normalized() * 3.8) > 0.3 or randf() < 0.3 else Vector3(-b.v.z, 0, b.v.x).normalized() * side; me.press_dash(); return

func watch_small() -> void:
	for q in w.wicks:
		if q.bait or states.get(q, -1) == q.state: continue
		states[q] = q.state; var n: String = Wick.S.keys()[q.state].to_lower(); tally[n] = tally.get(n, 0) + 1
		if pics != "": get_tree().create_timer({"heap": 0.8, "rise": 0.32, "swell": 0.55, "spit": 0.42, "spent": 0.5, "knocked": 0.5, "scuttle": 0.25, "dead": 0.35, "over": 0.3, "hold": 0.1}.get(n, 0.2), true, true).timeout.connect(pic.bind(n))
	if me.mode != was_me:
		was_me = me.mode
		if pics != "" and was_me == Kindler.M.CUT: get_tree().create_timer(0.03, true, true).timeout.connect(pic.bind("cut")); get_tree().create_timer(0.12, true, true).timeout.connect(pic.bind("cut_after"))
	if w.hud.ending > 0 and w.hud.end_a > 0.8 and not seen.has("card"): seen.card = true; pic("card")

## Can one be shot off the stone? It stands by the edge, spitting, and is shot from inland.
var tries := 0
func edge() -> void:
	me.guard = 9.0; var q: Wick = w.wicks[0]
	if not seen.has("set"):
		seen.set = true; me.global_position = Vector3(26.0, 0, 11.6); me.firm = me.global_position; q.global_position = Vector3(26.0, 0, 15.3); q.rise(); w.fighting = true; from_t = 0
	me.bot_aim = q.global_position - me.global_position; me.bot_move = Vector3.ZERO
	if q.state == Wick.S.HOLD and T > 0.9: q.go(Wick.S.SWELL); q.spat = 0; q.aim = q.facing
	me.bot_fire = T > 1.0
	if Engine.get_physics_frames() % 12 == 0 and T < 6.0: print("FIGHT edge t=%.1f %s ground=%.2f shove=%.1f hp=%.0f" % [T, Wick.S.keys()[q.state], w.ground(q.global_position), q.shove.length(), q.hp])
	if q.dead or T > 6.0: print("FIGHT edge ends: ", Wick.S.keys()[q.state], " over ", tally.get("over", 0)); get_tree().quit()

## From one fight to the other and back, without loading anything again.
func swap() -> void:
	me.guard = 9.0; me.bot_move = Vector3.ZERO; var at := int(T / 6.0)
	if at == seen.get("at", 0): return
	seen.at = at; print("FIGHT swap %d: small=%s foes=%d leaves=%d hart=%s at %s lit=%d me=%s fighting=%s scraps=%d" % [at, First.small, w.foes.size(), w.wicks.size(), Hart.S.keys()[w.it.state], w.it.global_position.snapped(Vector3.ONE * 0.1), w.it.lit, me.global_position.snapped(Vector3.ONE * 0.1), w.fighting, w.get_children().filter(func(c): return String(c.name).begins_with("Leg")).size()])
	if at == 5: get_tree().quit(); return
	if First.small:
		for q in w.wicks: if not q.bait: q.rise(); q.cut(Vector3.RIGHT, 15)
	else: w.it.hp = 1.0; w.it.cut(Vector3.RIGHT, 15)
	await w.get_tree().create_timer(3.2).timeout
	w.again(true)
