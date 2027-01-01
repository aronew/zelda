extends "res://scripts/first/dev_small.gd"
## Test players for Lowlight.
## --play=whole      walks and dashes all of it for real, every fight, jaw, find and errand, and says what happened (add --as=sharp|fair|walk, --from=step --to=step)
## --play=straight   goes for the Hart at once, with nothing but the sword
## --play=reach      can every spot be reached, on foot and by dash, before anything is broken or felled? And after?
## --play=tour --spots=x,z[,dist[,lookx,lookz]];... --pics=prefix   pictures of places as they stand
const Q := 1.0                    # how fine the net of walkable points is
var net := AStar2D.new()
var needs := {}                   # point -> what has to have happened first
var road_: PackedInt64Array = []
var road_to_ := Vector3.INF
var road_t := 0.0
var leap_ := {}
var step_ := 0
var last_step_ := 999
var last_hp := 3
var stuck_t := 0.0
var stuck_at := Vector3.ZERO
var log_: Array[String] = []
var plan: Array = []
var got_teeth := 0
var spent := 0
var skipped := 0
const WHOLE := [["wait", 0.5], ["read", "row40"], ["chest", "corner"], ["clear", "field"], ["rest", "first"], ["clear", "wait"], ["chest", "far"], ["clear", "rows"], ["chest", "rows"], ["ask", "head"], ["clear", "first"], ["fell", "chapel"], ["ask", "priest"], ["find", "chapel"],
	["read", "sow"], ["clear", "dig"], ["find", "pocket"], ["clear", "poor"], ["clear", "deep"], ["chest", "deep"], ["ask", "body"], ["clear", "mid"], ["read", "gate"], ["ask", "q1"], ["ask", "q5"], ["ask", "q7"], ["ask", "widow"], ["chest", "under"], ["clear", "low"], ["chest", "low"], ["clear", "old"], ["break", "shut"], ["chest", "shut"],
	["rest", "graves"], ["down", "graves"], ["talk"], ["buy", "map"], ["buy", "thirst"], ["coat"], ["up"],
	["ring", "ring"], ["clear", "yard"], ["chest", "yard"], ["find", "hour"], ["clear", "round"], ["break", "wall"], ["find", "wall"], ["clear", "nest"], ["chest", "nest"], ["clear", "ravens"], ["cage"], ["clear", "south"], ["chest", "south"], ["rest", "stall"], ["talk"], ["buy", "greed"], ["buy", "lining"], ["buy", "heart"], ["fell", "tree"], ["chest", "tree"], ["rest", "stall"], ["coat"],
	["chest", "middle"], ["clear", "upper"], ["chest", "upper"], ["clear", "leaf"], ["find", "behind"], ["rest", "hart"], ["down", "hart"], ["talk"], ["buy", "heart"], ["buy", "burst"], ["buy", "lining"], ["buy", "last"], ["buy", "lining2"], ["coat"], ["up"], ["fell", "hart"], ["hart"], ["find", "antler"], ["fell", "back"], ["ask", "widow2"]]
const STRAIGHT := [["rest", "graves"], ["ring", "ring"], ["rest", "hart"], ["fell", "hart"], ["hart"], ["find", "antler"]]

func _ready() -> void:
	if DisplayServer.get_name() == "headless": get_tree().root.size = Vector2i(1280, 720)          # without a window the picture would be a small square, and nobody would see anybody
	super(); var as_ := "fair"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="): as_ = a.substr(5)
		elif a.begins_with("--film="): film_n = int(a.substr(7))
		elif a.begins_with("--from="): step_ = int(a.substr(7))         # start further along the plan (with --done=, --have= and --at=)
		elif a.begins_with("--to="): last_step_ = int(a.substr(5))
	if "--clean" in OS.get_cmdline_user_args(): w.hud.visible = false
	if "--keep" in OS.get_cmdline_user_args(): Game.saving = true
	print("LOW starts at %s with %d hearts, %d teeth, patches %s, done %d" % [me.global_position.snapped(Vector3.ONE * 0.1), me.hearts, Game.teeth, Game.patches, Game.done.size()]); last_hp = me.hp
	if kind == "tour": tour(); return
	if kind == "teeth": teeth_look(); return
	if kind == "probe": probe(); return
	if kind == "coat": sewing(); return
	if kind == "opening": opening(); return
	if kind == "cover": cover(); return
	if kind == "wild": wild(); return
	if kind == "fall": falling(); return
	if kind == "shop": shopping(); return
	if kind == "show": showing(); return
	if kind == "meet": meeting(); return
	if has_method("scene"): call("scene"); return
	await get_tree().physics_frame; await get_tree().physics_frame; await weave()
	if kind == "reach": reach(); return
	plan = (STRAIGHT if kind == "straight" else WHOLE).slice(0, last_step_); kind = as_
	me.hp_changed.connect(func(h: int) -> void:
		if h < last_hp: note("hurt by %s, %d left, in %s" % [w.blame(), h, w.where])
		if h == 0: note("DIED in %s, %d teeth" % [w.where, Game.teeth])
		last_hp = h)
	ready_ = true
var ready_ := false
var traced := {}
var film_n := 0
var film_t := 0.0
func note(s: String) -> void: log_.append("%6.1f %s" % [T, s])

# ------------------------------------------------------------------ the net
## Every point one can stand on, every step between them and every dash over a drop, by the rules of Hunter.land(). Kept on disk until the ground changes.
func weave() -> void:
	var file := "user://net5_%s.bin" % (FileAccess.get_md5("res://assets/models/lowlight.json") + FileAccess.get_md5("res://assets/models/hell.json")).md5_text(); var t0 := Time.get_ticks_msec(); var p: Array = []; var links: Array = []; var need := {}
	if FileAccess.file_exists(file): var f := FileAccess.open(file, FileAccess.READ); var v: Dictionary = f.get_var(); p = v.p; links = v.l; need = v.n
	else:
		for b: Variant in w.jars.body: if b: b.collision_layer = 0
		for o in w.stuff: if o is Weak and not o.over: o.body.collision_layer = 0
		for o in w.stuff: if o is Snag and not o.over: o.body.collision_layer = 0
		for r in w.rings: if r.hedge: r.hedge.body.collision_layer = 0
		var decks: Array = w.decks; await get_tree().physics_frame; await get_tree().physics_frame; var id := {}
		for z in int(ceilf((w.hell.position.z + w.hell.data.size[1]) / Q)): for x in int(w.data.size[0] / Q):
			if z * Q > w.data.size[1] and (z * Q < w.hell.position.z or x * Q < w.hell.position.x or x * Q > w.hell.position.x + w.hell.data.size[0]): continue          # nothing lies between the two
			var q := Vector3((x + 0.5) * Q, 0, (z + 0.5) * Q); w.decks = []; var g: float = w.ground(q); var key := ""
			for o in w.stuff:
				if o is Snag: var a := Vector2(o.position.x, o.position.z); var b := Vector2(o.d.to[0], o.d.to[1]); if g < 0.42 and Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), a, b).distance_to(Vector2(q.x, q.z)) < 0.5: g = 0.5; key = "felled_" + o.d.id
				if o is Weak and o.away(q) < 0.8: key = "broke_" + o.d.id
			if g < 0.42 or not w.empty(q) or in_stall(q): continue
			id[Vector2i(x, z)] = p.size(); if key != "": need[p.size()] = key
			p.append(Vector2(q.x, q.z))
		w.decks = decks
		for k: Vector2i in id:
			for e: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				if not id.has(k + e): continue
				var a := Vector3(p[id[k]].x, 0, p[id[k]].y); var b := Vector3(p[id[k + e]].x, 0, p[id[k + e]].y); var m := (a + b) * 0.5
				if (need.has(id[k]) or need.has(id[k + e]) or w.ground(m) > 0.2) and wide(a, b): links.append([id[k], id[k + e], true])
			if w.ground(Vector3(p[id[k]].x, 0, p[id[k]].y)) > 1.7 or need.has(id[k]): continue
			for x in range(-5, 6): for z in range(-5, 6):
				var e := Vector2i(x, z); var l := Vector2(e).length() * Q; if l < 2.6 or l > 5.4 or not id.has(k + e) or need.has(id[k + e]): continue
				var a := Vector3(p[id[k]].x, 0, p[id[k]].y); var b := Vector3(p[id[k + e]].x, 0, p[id[k + e]].y); var v := (b - a).normalized(); if w.ground(a.lerp(b, 0.5)) > 0.1: continue
				var end: float = w.ground(a + v * 4.5); var early: float = w.ground(a + v * 3.75); if end < -0.8 and early < 0.34: continue
				var ok := true; var s := 0.4
				while s < minf(4.5, l): ok = ok and w.empty(a + v * s); s += 0.4
				if ok: links.append([id[k], id[k + e], false])
		var f := FileAccess.open(file, FileAccess.WRITE); f.store_var({"p": p, "l": links, "n": need})
		for b: Variant in w.jars.body: if b: b.collision_layer = 1
		for o in w.stuff: if (o is Weak or o is Snag) and not o.over: o.body.collision_layer = 1
	for i in p.size(): net.add_point(i, p[i])
	for l in links: net.connect_points(l[0], l[1], l[2])
	needs = need; open_ways(); print("LOW net: %d points, %d links, %d ms" % [p.size(), links.size(), Time.get_ticks_msec() - t0])
## His stall stands in one of two places. The net keeps off both.
func in_stall(q: Vector3) -> bool: return [w.M.trader.at, w.M.trader.below].any(func(a: Array) -> bool: return absf(q.x - a[0]) < 6.0 and absf(q.z - a[1] + 0.42) < 2.5)
## Is there room for shoulders all the way from one point to the next? Furniture has corners.
func wide(a: Vector3, b: Vector3) -> bool:
	var out := (b - a).normalized().rotated(Vector3.UP, PI * 0.5) * 0.12
	for k in 5: if not w.empty(a.lerp(b, k / 4.0) + out) or not w.empty(a.lerp(b, k / 4.0) - out): return false
	return true
func open_ways() -> void: for i: int in needs: net.set_point_disabled(i, not Game.done.has(needs[i]))
func flat2(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
func far3(p: Vector3, i: int) -> float: return flat2(p).distance_to(net.get_point_position(i))
## Walks and dashes there. True when it has arrived.
func walk_to(to: Vector3, d: float, near_ := 0.7) -> bool:
	var p := me.global_position; if me.mode == Hunter.M.RUN and flat2(p).distance_to(flat2(to)) < near_: me.bot_move = Vector3.ZERO; leap_ = {}; return true
	if not leap_.is_empty():                       # over a drop: there is nothing to decide until it lands
		me.bot_move = leap_.way; leap_.t += d
		if leap_.t > 0.2 and me.mode == Hunter.M.RUN: leap_ = {}; road_t = 0.0
		return false
	road_t -= d
	if road_t <= 0.0 or road_to_ != to or road_.is_empty(): road_t = 0.6; road_to_ = to; road_ = net.get_id_path(net.get_closest_point(flat2(p)), net.get_closest_point(flat2(to)), true)
	if p.distance_to(stuck_at) > 0.6: stuck_at = p; stuck_t = 0.0
	stuck_t += d; if stuck_t > 0.7 and stuck_t < 0.7 + d * 1.5: me.press_blow()         # jars in the way
	if stuck_t > 6.0: stuck_t = 0.0; note("STUCK at %s going to %s" % [p.snapped(Vector3.ONE * 0.1), to]); print("LOW STUCK ", p, " to ", to, " in step ", plan[step_] if step_ < plan.size() else "")
	if road_.size() < 2: me.bot_move = (to - p) * Vector3(1, 0, 1); me.bot_move = me.bot_move.normalized(); return false
	var i := 0; for k in mini(road_.size(), 8): if far3(p, road_[k]) < far3(p, road_[i]): i = k
	if i + 1 < road_.size() and net.get_point_position(road_[i]).distance_to(net.get_point_position(road_[i + 1])) > 2.0 * Q:       # the next one is a dash
		var a := net.get_point_position(road_[i]); var b := net.get_point_position(road_[i + 1])
		if flat2(p).distance_to(a) > 0.28: me.bot_move = Vector3(a.x - p.x, 0, a.y - p.z).normalized() * minf(1.0, flat2(p).distance_to(a) * 4.0)
		elif me.mode == Hunter.M.RUN and me.cool <= 0.0: leap_ = {"way": Vector3(b.x - p.x, 0, b.y - p.z).normalized(), "t": 0.0}; me.bot_move = leap_.way; me.press_dash()
		return false
	if i < road_.size() - 1: i += 1
	var aim_ := net.get_point_position(road_[i]) if i < road_.size() - 1 else flat2(to); if me.mode == Hunter.M.RUN: me.bot_move = Vector3(aim_.x - p.x, 0, aim_.y - p.z).normalized()
	return false
func inward(p: Vector3) -> Vector3:
	var best := Vector3.FORWARD; var g := -INF
	for k in 12: var v := Vector3(0, 0, 1).rotated(Vector3.UP, k * TAU / 12.0); var q: float = w.ground(p + v * 2.6) if w.empty(p + v * 1.2) else -9.0; if q > g: g = q; best = v
	return best

# ------------------------------------------------------------------ the course
func by_id(list: Array, id: String) -> Dictionary:
	for q in list: if q.id == id: return q
	return {}
func thing_of(id: String, kind_: Variant) -> Thing:
	for o in w.stuff: if o.d.id == id and is_instance_of(o, kind_): return o
	return null
func _physics_process(d: float) -> void:
	if not ready_: return
	T += d; me.bot_hold = false; me.bot_mend = false; tap_t -= d; watch_small(); var p := me.global_position; it = w.it
	if film_n > 0 and (film_t > 0.0 or w.fighting):          # --film=n: a strip of n pictures from the first fight on, eight a second
		film_t += d; if film_t >= 0.125: film_t = 0.001; film_n -= 1; shots.clear(); pic("film%03d" % (999 - film_n)); if film_n == 0: get_tree().create_timer(0.4).timeout.connect(get_tree().quit)
	if "--trace" in OS.get_cmdline_user_args():              # what each of them does, and what it has left, change by change
		for o: Small in w.pack:
			var now_ := "%s %s %d%s%s" % [o.get_instance_id() % 1000, o.named(), ceili(o.hp), " angry" if o.angry else "", " stopped" if o.stun > 0.0 else ""]; if now_ != traced.get(o, "") and (o.up() or o.dead): traced[o] = now_; print("TRACE %6.2f %s  %.1f off" % [T, now_, o.global_position.distance_to(p)])
	if it and w.hunting(): watch(d)
	if w.fighting != seen.get("fight", false): seen.fight = w.fighting; note("%s in %s at %s, %d of %d hearts, %d teeth" % ["fight" if w.fighting else "quiet", w.where, p.snapped(Vector3.ONE), me.hp, me.hearts, Game.teeth]); if w.fighting and pics != "": for k: float in [1.2, 2.2, 3.2]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fight_%s%d" % [w.where, int(k)]))
	if Game.teeth != got_teeth: if Game.teeth < got_teeth: spent += got_teeth - Game.teeth
	got_teeth = Game.teeth
	if w.over and not seen.has("over") and pics != "": seen.over = true; for k: float in [0.5, 1.1, 2.6]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fell%d" % int(k * 10)))
	if w.hud.has_gift() and w.hud.gift_t > 1.0 and not seen.has("gift" + w.hud.gift.name): seen["gift" + w.hud.gift.name] = true; note("holds %s: %s %s" % [w.hud.gift.name, w.hud.gift.does, w.hud.gift.more]); pic("gift_" + (w.hud.gift.name as String).replace(" ", "_").replace("'", ""))
	for f in w.friends: if f.state == Friend.S.DIVE and not seen.has("dive"): seen.dive = true; get_tree().create_timer(0.22, true, true).timeout.connect(pic.bind("dive"))
	if T > limit or step_ >= plan.size(): finish_(); return
	if w.over or me.frozen or w.look != Vector3.INF or get_tree().paused: me.bot_move = Vector3.ZERO; leap_ = {}; return
	if "--talk" in OS.get_cmdline_user_args() and fmod(T, 5.0) < d: note("%s at %s mode %d road %d leap %s" % [plan[step_], p.snapped(Vector3.ONE * 0.1), me.mode, road_.size(), leap_])
	if "--talk" in OS.get_cmdline_user_args() and w.fighting and fmod(T, 6.0) < d: note("   up: %s, me %s mode %d" % [w.alive().filter(func(o: Small) -> bool: return o.up() or o.delay > 0.0).map(func(o: Small) -> String: return "%s %s %.1f/%.1f %s" % [(o.get_script() as GDScript).get_global_name(), o.named(), o.global_position.x, o.global_position.z, "hp%d" % o.hp]), p.snapped(Vector3.ONE * 0.1), me.mode])
	if w.hunting(): seen.since = T; duel(d); return
	var foe: Creature = w.nearest(p, 15.0)
	if foe and foe is Small:
		seen.since = maxf(seen.get("since", 0.0), T - 30.0); me.bot_aim = foe.global_position - p
		if "--talk" in OS.get_cmdline_user_args() and fmod(T, 2.0) < d: note("   at %s %s, %.1f off, clear %s, move %s mend %s hold %s blood %.0f guard %.1f over %s" % [(foe.get_script() as GDScript).get_global_name(), foe.named(), p.distance_to(foe.global_position), w.clear(p, foe.global_position), me.bot_move.snapped(Vector3.ONE * 0.1), me.bot_mend, me.bot_hold, me.blood, me.guard, w.over])
		if leap_.is_empty() and w.clear(p, foe.global_position):
			engage(foe, d); if "--talk" in OS.get_cmdline_user_args() and fmod(T, 2.0) < d: note("   engaged: move %s, kind %s, down %s" % [me.bot_move, kind, w.pack.filter(func(q: Small) -> bool: return q.up() and q.open() and q.stands()).map(func(q: Small) -> Array: return [q.named(), q.global_position, q.group, q.asleep])])
		elif kind != "walk" and leap_.is_empty() and foe is Mock and p.distance_to(foe.global_position) < 7.0: me.bot_move = Vector3.ZERO; dodge(foe.global_position - p, 5.0)
		else: walk_to(foe.global_position, d, 1.0); if kind != "walk" and leap_.is_empty(): bolts_dodge()
		return
	me.bot_aim = me.facing; if me.mode == Hunter.M.HOUR: me.press_blow()
	if me.hp < me.hearts and me.blood >= Hunter.GULP and leap_.is_empty() and kind != "walk": me.bot_mend = true; me.bot_move = Vector3.ZERO; return
	var s: Array = plan[step_]
	if errand(s, d): step_ += 1; seen.wait = 0.0; stuck_t = 0.0; seen.since = T; seen.erase("asked"); open_ways()
	if T - seen.get("since", 0.0) > 75.0: note("GIVES UP on %s at %s: fighting %s, awake %s" % [s, p.snapped(Vector3.ONE * 0.1), w.fighting, w.alive().filter(func(o: Small) -> bool: return not o.asleep or o.delay > 0.0).map(func(o: Small) -> Array: return [o.named(), o.group, o.global_position.snapped(Vector3.ONE * 0.1)])]); finish_()

## One step of the plan. True when it is done.
func errand(s: Array, d: float) -> bool:
	var p := me.global_position
	match s[0]:
		"go": return walk_to(s[1], d)
		"pic": pic(s[1]); return true
		"wait": me.bot_move = Vector3.ZERO; seen.wait = seen.get("wait", 0.0) + d; return seen.wait > s[1]
		"clear":
			var g := -1; for i in w.M.groups.size(): if w.M.groups[i].id == s[1]: g = i
			var left: Array = w.alive().filter(func(o: Small) -> bool: return o.group == g); if left.is_empty(): note("cleared %s, %d of %d hearts, %d teeth" % [s[1], me.hp, me.hearts, Game.teeth]); return true
			walk_to(left[0].global_position, d, 1.6)
		"ring":
			if w.is_done("arena_" + s[1]): seen.wait = seen.get("wait", 0.0) + d; me.bot_move = Vector3.ZERO; if seen.wait > 1.6: note("ring %s won, %d of %d hearts, %d teeth" % [s[1], me.hp, me.hearts, Game.teeth]); return seen.wait > 1.6
			for q in w.rings: if q.d.id == s[1]: walk_to(q.mid, d, 1.2)
		"chest", "find":
			if w.is_done("found_" + s[1]) and (s[0] == "find" or w.is_done("chest_" + s[1])): return true
			var c := by_id(w.M.chests if s[0] == "chest" else w.M.finds, s[1]); if s[1] == "antler": for f in w.finds: if f.d.id == "antler": c = f.d
			if c.is_empty(): return false
			if s[0] == "chest" and w.is_done("chest_" + s[1]): if not c["in"].has("patch") and not c["in"].has("lining"): return true
			if s[0] == "chest" and not w.is_done("chest_" + s[1]): strike_at(w.flat(c.at), 1.75, d)
			else: walk_to(w.flat(c.at), d, 1.2 if s[0] == "chest" else 0.9)
		"rest":
			if seen.get("asked", -9.0) > 0.0 and T - seen.asked > 1.4: note("rested at %s, %d hearts" % [s[1], me.hp]); return true
			var o := thing_of(s[1], Whetstone); if not seen.has("asked") and strike_at(o.position + Vector3(0, 0, 0.2), 1.5, d) and o.cool > 0.0: seen.asked = T; if pics != "": for k: float in [0.1, 0.9]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("rest_%s%d" % [s[1], int(k * 10)]))
		"coat":
			if w.hand != "coat": return true
			if not seen.has("asked"): seen.asked = T; w.use()
			return not get_tree().paused
		"buy":
			var g := {}; for q in w.trader.goods: if q.d.id == s[1]: g = q
			if w.is_done("bought_" + s[1]): return true
			if g.is_empty() or w.trader.dear(g.d): note("cannot buy %s with %d" % [s[1], Game.teeth]); skipped += 1; return true
			if not walk_to(w.trader.position + Vector3(-4.0 + 2.0 * int(g.i), 0, 3.2), d, 0.35) or w.hand != "buy": return false
			seen.wait = seen.get("wait", 0.0) + d; if seen.wait > 1.4: seen.wait = 0.0; if pics != "": pic("sale_" + s[1])
			if seen.wait == 0.0: w.use(); note("bought %s for %d, %d left" % [s[1], g.d.price, Game.teeth])
		"talk":
			if not walk_to(w.trader.position + Vector3(0.8, 0, 6.2), d, 0.5) or w.hand != "talk": return false
			if not w.trader.more() and not w.hud.talk.on(): note("the Tailor has told %s" % [Game.done.keys().filter(func(q: String) -> bool: return q.begins_with("said_"))]); return true
			seen.wait = seen.get("wait", 0.0) + d; if seen.wait > 1.0: seen.wait = 0.0; w.use()
		"down":
			if w.hell.on and not me.frozen: note("down in Hell with %d teeth" % Game.teeth); return true
			var o := thing_of(s[1], Whetstone); if not w.hell.on and walk_to(o.crack_spot(), d, 0.5) and w.hand == "down" and not me.frozen: w.use()
		"up":
			if not w.hell.on and not me.frozen: note("up again at %s" % me.global_position.snapped(Vector3.ONE * 0.1)); return true
			if w.hell.on and walk_to(w.hell.spot(w.hell.data.mark.gate) + Vector3(0, 0, 0.6), d, 0.8) and w.hand == "up" and not me.frozen: w.use()
		"read":
			if seen.has("asked") and not w.hud.talk.on(): note("read %s" % s[1]); return true
			var q: Array = w.yard.data.reads.filter(func(r: Array) -> bool: return r[2] == s[1])[0]; if not walk_to(Vector3(q[0], 0, q[1] + 0.9), d, 1.2) or w.hand != "read": return false
			seen.wait = seen.get("wait", 0.0) + d; if seen.wait > 1.2: seen.wait = 0.0; seen.asked = T; w.use()
		"ask":
			var id: String = s[1].trim_suffix("2"); var o: Folk = w.dead.filter(func(f: Folk) -> bool: return f.d.id == id)[0]
			if id == "body" and w.is_done("found_body") or id != "body" and not o.more() and not w.hud.talk.on() and (not s[1].ends_with("2") or seen.has("asked")): note("%s has told %s" % [id, Game.done.keys().filter(func(q: String) -> bool: return q.begins_with("said_%s_" % o.who))]); return true
			if not walk_to(o.position, d, 1.4) or id == "body": return false
			seen.wait = seen.get("wait", 0.0) + d; if w.hand == "talk" and w.whom == o and seen.wait > 1.0: seen.wait = 0.0; seen.asked = T; w.use()
		"cage":
			if w.is_done("found_raven"): seen.wait = seen.get("wait", 0.0) + d; me.bot_move = Vector3.ZERO; return seen.wait > 2.4
			strike_at(w.flat(w.M.raven.at), 1.95, d)
		"fell":
			if w.is_done("felled_" + s[1]):
				seen.wait = seen.get("wait", 0.0) + d; me.bot_move = Vector3.ZERO
				if pics != "" and not seen.has("fell" + s[1]): seen["fell" + s[1]] = true; for k: float in [0.4, 0.8, 1.2]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fell_%s%d" % [s[1], int(k * 10)]))
				return seen.wait > 1.4
			strike_at(thing_of(s[1], Snag).position, 1.6, d)
		"break":
			if w.is_done("broke_" + s[1]): return true
			var o := thing_of(s[1], Weak); var side_ := Vector3(0, 0, 1.6) if s[1] == "wall" else Vector3(-1.7, 0, 0)
			if walk_to(o.position + side_, d, 0.6): me.bot_aim = -side_; me.bot_hold = not me.full; if me.full and pics != "" and not seen.has("b" + s[1]): seen["b" + s[1]] = true; for k: float in [0.12, 0.3, 0.6]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("break_%s%d" % [s[1], int(k * 100)]))
		"hart":
			if w.is_done("hart"): return seen.get("won", -1.0) > 0.0 and T - seen.won > 3.4 or not seen.has("won") and note_won()
			walk_to(w.flat(w.M.hart.at), d, 1.4)
	return false
func note_won() -> bool: seen.won = T; note("the Hart is down, %d of %d hearts" % [me.hp, me.hearts]); return false
func strike_at(to: Vector3, far: float, d: float) -> bool:
	var v := to - me.global_position; v.y = 0; if v.length() > far and not walk_to(to, d, far): return false
	me.bot_move = Vector3.ZERO; me.bot_aim = v; if tap_t <= 0.0: tap_t = 0.35; me.press_blow()
	return true
func duel(d: float) -> void:
	var v := it.global_position - me.global_position; v.y = 0; var l := v.length(); wob_t -= d; wobble = lerpf(wobble, wob_to, 1.0 - exp(-6.0 * d)); if wob_t < 0.0: wob_t = randf_range(0.2, 0.6); wob_to = randfn(0.0, {"sharp": 2.5, "fair": 6.5, "walk": 6.5}.get(kind, 0.0))
	me.bot_aim = v.rotated(Vector3.UP, deg_to_rad(wobble)) if it.stands() else me.aim
	if it.state == Hart.S.WAKE: me.bot_move = -v.normalized() if l < 5.0 and w.ground(me.global_position - v.normalized() * 1.5) > 0.5 else Vector3.ZERO; return
	press_on(v, l - it.girth, d); if kind != "walk": (load("res://scripts/first/dev_fight.gd") as GDScript); dodge_him(v, l)
func dodge_him(v: Vector3, l: float) -> void:
	var sharp := kind == "sharp"; var p := me.global_position; if me.ready_cut > 0.0: me.press_blow(); return
	if not me.mode in [Hunter.M.RUN, Hunter.M.BLOW] or me.cool > 0.0: return
	if it.state == Hart.S.CHARGE:
		var key := "c%d_%d" % [it.times.charge, Game.deaths]; if l < (3.6 if sharp else 4.4) and not seen.has(key): seen[key] = true; if sharp or randf() < 0.72: me.bot_move = (Vector3(-it.road.z, 0, it.road.x) * side - it.road * (0.8 if sharp else 0.0)).normalized(); me.press_dash()
		return
	if it.state == Hart.S.ALOFT and it.t > (0.32 if sharp else 0.45) and p.distance_to(it.spot) < 2.4: me.bot_move = (p - it.spot).normalized() if p.distance_to(it.spot) > 0.2 else inward(p); if w.ground(p + me.bot_move * 1.5) < 0.5: me.bot_move = inward(p); if it.t > 0.6: me.press_dash(); return
	bolts_dodge()
## Lining first, then whatever fits, largest first. It looks at the coat for a moment before it closes it.
func sew_all() -> void:
	if not w.hud.coat: return
	var n := 0
	while Game.spare > 0:
		var best := Vector2i(-1, -1); for y in Board.H: for x in Board.W: if best.x < 0 and Board.can_open(Vector2i(x, y)): best = Vector2i(x, y)
		if best.x < 0: break
		Board.open(best); Game.spare -= 1; n += 1
	var rest_: Array = Game.patches.filter(func(q: String) -> bool: return not Game.sewn.has(q)); rest_.sort_custom(func(a: String, b: String) -> bool: return Board.PATCHES[a].cells.size() > Board.PATCHES[b].cells.size())
	for q: String in rest_: var r := Board.room_for(q); if not r.is_empty(): Board.sew(q, r[0], r[1])
	note("coat: %d lining sewn in, on it %s, not on it %s" % [n, Game.sewn.keys(), Game.patches.filter(func(q: String) -> bool: return not Game.sewn.has(q))])
	await get_tree().create_timer(0.5, true, false, true).timeout; await pic("coat%d" % seen.get("coats", 0)); seen.coats = seen.get("coats", 0) + 1; if w.hud.coat: w.hud.coat.close()

func finish_() -> void:
	ready_ = false; var n: Array = w.found_of(); var good: bool = step_ >= plan.size()
	for l in log_: print("LOW ", l)
	print("LOW %s as=%s time=%.0f step=%d/%d deaths=%d found=%d/%d teeth=%d spent=%d not bought=%d hearts=%d/%d patches=%s open=%d jars=%d hits=%d by=%s blows=%d greats=%d cuts=%d back=%d flew=%d mends=%d hours=%d falls=%d, %.1f ms per second of play" % ["WHOLE" if good else "NOT WHOLE", kind, T, step_, plan.size(), Game.deaths, n[0], n[1], Game.teeth, spent, skipped, me.hp, me.hearts, Game.sewn.keys(), Board.open_().size(), w.jars.broken, me.stats.hits, me.stats.by, me.stats.blows, me.stats.greats, me.stats.cuts, me.stats.back, me.stats.flew, me.stats.mends, me.stats.hours, me.stats.falls, (Time.get_ticks_msec() - from_t) / T]); get_tree().quit()

## What can be reached from where you wake up, and is there always a way back?
func reach() -> void:
	var spots := {}
	for c in w.M.chests: spots["chest " + c.id] = c.at
	for c in w.M.finds: spots["find " + c.id] = c.at
	for c in w.M.rests: spots["rest " + c.id] = c.at
	for g in w.M.groups: spots["group " + g.id] = [g.who[0][1], g.who[0][2]]
	for g in w.M.arenas: spots["ring " + g.id] = g.at
	for i in 5: spots["counter %d" % i] = [w.M.trader.at[0] - 4.0 + 2.0 * i, w.M.trader.at[1] + 3.2]
	for q in w.M.dead: spots["dead " + q.id] = q.at
	for q in w.yard.data.reads: spots["stone " + q[2]] = [q[0], q[1] + 1.0]
	spots["snag chapel"] = w.M.snags[3].at; spots["raven"] = w.M.raven.at
	spots["hart"] = w.M.hart.at; spots["snag tree"] = w.M.snags[0].at; spots["snag hart"] = w.M.snags[1].at; spots["snag back"] = w.M.snags[2].at; var from := net.get_closest_point(Vector2(w.M.spawn[0], w.M.spawn[1]))
	for pass_ in 2:
		if pass_ == 1: for i: int in needs: net.set_point_disabled(i, false)
		var no := []; var stuck := []; var far := {}
		for k: String in spots:
			var to := net.get_closest_point(Vector2(spots[k][0], spots[k][1])); var r := net.get_point_path(from, to)
			if r.is_empty():          # the nearest spot may be one behind the thing, where nobody stands
				for i in net.get_point_ids(): if r.is_empty() and not net.is_point_disabled(i) and net.get_point_position(i).distance_to(Vector2(spots[k][0], spots[k][1])) < 1.9: to = i; r = net.get_point_path(from, to)
			if r.is_empty(): no.append(k); continue
			var l := 0.0; for i in r.size() - 1: l += r[i].distance_to(r[i + 1])
			far[k] = roundi(l); if net.get_point_path(to, from).is_empty(): stuck.append(k)
		print("REACH %s: out of reach %s, no way back from %s" % ["as you find it" if pass_ == 0 else "with walls broken and trees down", no, stuck]); if pass_ == 0: print("REACH units on foot from the start: ", far)
		if "--talk" in OS.get_cmdline_user_args():           # which ground hangs together, and what is nearest to what is cut off
			var can := {}; var todo := [from]; can[from] = true
			while not todo.is_empty():
				var a: int = todo.pop_back()
				for b in net.get_point_connections(a): if not can.has(b) and not net.is_point_disabled(b): can[b] = true; todo.append(b)
			for k: String in no:
				var a := net.get_closest_point(Vector2(spots[k][0], spots[k][1])); var isle := {a: true}; todo = [a]
				while not todo.is_empty():
					var c: int = todo.pop_back()
					for b in net.get_point_connections(c): if not isle.has(b) and not net.is_point_disabled(b): isle[b] = true; todo.append(b)
				var best := INF; var from_ := Vector2.ZERO; var to_ := Vector2.ZERO
				for c: int in isle: for b: int in can: var l := net.get_point_position(b).distance_to(net.get_point_position(c)); if l < best: best = l; from_ = net.get_point_position(b); to_ = net.get_point_position(c)
				print("REACH %s stands on %d points of its own, nearest ground %s to %s, %.1f apart, ground %.2f and %.2f" % [k, isle.size(), from_, to_, best, w.ground(Vector3(from_.x, 0, from_.y)), w.ground(Vector3(to_.x, 0, to_.y))])
	# how often a road asks for a dash over a drop, and how long the ways are in between
	for road: Array in [["the straight road to him", "start", "rest first", "rest graves", "ring ring", "rest hart", "snag hart"], ["the graveyard, all of it", "start", "chest corner", "rest first", "chest far", "chest rows", "dead head", "snag chapel", "group dig", "find pocket", "chest deep", "dead body", "dead q1", "dead widow", "chest under", "chest low", "chest shut", "rest graves"], ["the roost", "chest yard", "find wall", "chest nest", "rest stall"], ["the west", "rest stall", "chest south", "chest middle", "chest upper", "rest hart"], ["behind the last stone", "rest hart", "find behind", "rest hart"]]:
		var n := 0; var l := 0.0; var all_ := []
		for i in range(1, road.size() - 1):
			var a: Array = w.M.spawn if road[i] == "start" else spots[road[i]]; var b: Array = w.M.spawn if road[i + 1] == "start" else spots[road[i + 1]]; var r := net.get_point_path(net.get_closest_point(Vector2(a[0], a[1])), net.get_closest_point(Vector2(b[0], b[1])), true); var m := 0
			for k in r.size() - 1: l += r[k].distance_to(r[k + 1]); m += int(r[k].distance_to(r[k + 1]) > 2.0)
			n += m; all_.append(m)
		print("REACH %s: %d units, %d dashes over drops %s, one every %d units" % [road[0], l, n, all_, l / maxi(1, n)])
	get_tree().quit()

## The two of you, as he wakes: pictures for the page. --play=cover --spots=x,z,dist,lookx,lookz,degrees
func cover() -> void:
	me.bot = null; w.hud.visible = false; w.hud.fade.color.a = 0.0; var n := PackedStringArray(); for a in OS.get_cmdline_user_args(): if a.begins_with("--spots="): n = a.substr(8).split(",")
	me.global_position = Vector3(float(n[0]), 0, float(n[1])); me.firm = me.global_position; me.frozen = true; me.guard = 99.0; await get_tree().create_timer(0.3).timeout; w.stand_him(false); w.look = Vector3(float(n[3]), 0, float(n[4])); w.look_dist = float(n[2]); w.focus = w.look; w.dist = w.look_dist
	await get_tree().create_timer(1.4).timeout; w.rouse(); var f := Vector3(cos(deg_to_rad(float(n[5]))), 0, -sin(deg_to_rad(float(n[5])))); me.facing = f; me.aim = f; me.wind = 0.4; me.full = true
	for k in 12: await get_tree().create_timer(0.27).timeout; shots.clear(); if k in [4, 5]: await pic("cover%02d" % k)
	get_tree().quit()
## The first minutes, as they are: waking up, standing about, walking, the stone, the edge from which he is seen. --play=opening
func opening() -> void:
	me.bot = self; for k: String in ["arrived", "seen_landing", "seen_hart"]: Game.done.erase(k)
	w.intro(); var at := 0.0
	for k: float in [1.0, 2.6, 5.4, 8.0, 10.5]: await since(k - at); at = k; print("OPEN %4.1f s: dark %.2f, says '%s' (%.2f), name %.2f" % [k, w.hud.fade.color.a, w.hud.said, w.hud.said_a, w.hud.big.modulate.a if w.hud.big else 0.0]); await pic("open%02d" % int(k))
	await going(Vector3(134.9, 0, 104.3)); await since(1.5); print("OPEN at the stone: '%s' (%.2f)" % [w.hud.said, w.hud.said_a]); await pic("open_stone")
	me.bot_aim = Vector3(-0.5, 0, -1); for k in 3: me.press_blow(); await since(0.4)
	await since(2.4); await pic("open_rested"); await since(3.0); me.guard = 99.0
	await going(Vector3(137.2, 0, 103.4)); await going(Vector3(137.0, 0, 98.6)); await going(Vector3(140.5, 0, 95.0)); await since(2.2); print("OPEN at the edge %s: seen him %s, lean %s, lights %d, watching %s, ease %s (fighting %s, look %s, hunting %s), he is at %s" % [me.global_position, w.is_done("seen_hart"), w.lead, w.it.lit, w.it.watching, w.at_ease(), w.fighting, w.look, w.hunting(), w.it.global_position]); await pic("open_hart"); await since(3.5); print("OPEN after: lean %s, '%s'" % [w.lead, w.hud.said]); await pic("open_gap"); get_tree().quit()
## What happens when you fall, and that it can be fetched again. --play=fall --teeth=61
func falling() -> void:
	me.bot = self; await get_tree().create_timer(0.6).timeout; me.global_position = Vector3(130, 0, 96); me.firm = me.global_position; await get_tree().create_timer(0.5).timeout; print("FALL before: teeth %d" % Game.teeth)
	me.guard = 0.0; me.take_hit(me.global_position + Vector3.RIGHT, 9, 3.0); for k in 5: await get_tree().create_timer(0.4, true, false, true).timeout; shots.clear(); await pic("fall%d" % k)
	await get_tree().create_timer(1.6, true, false, true).timeout; print("FALL after: teeth %d, left %s, hearts %d, at %s" % [Game.teeth, Game.left, me.hp, me.global_position.snapped(Vector3.ONE * 0.1)]); shots.clear(); await pic("fall_up")
	var h: Vector3 = w.heap.position; me.global_position = h + Vector3(3.2, 0, 0); await get_tree().create_timer(0.9).timeout; shots.clear(); await pic("fall_heap"); me.global_position = h + Vector3(0, 0, 0.6); await get_tree().create_timer(0.35).timeout; shots.clear(); await pic("fall_fetch"); await get_tree().create_timer(2.0).timeout; print("FALL fetched: teeth %d, left %s" % [Game.teeth, Game.left]); get_tree().quit()
## At the counter: he calls, he greets, he talks, one looks at things, one is too dear, one is bought. --play=shop --teeth=22 [--spots=1 for the one in Hell]
func going(to: Vector3, most := 6.0) -> void:
	var n := 0.0
	while n < most and flat2(me.global_position).distance_to(flat2(to)) > 0.25: me.bot_move = ((to - me.global_position) * Vector3(1, 0, 1)).limit_length(1.0); me.bot_aim = me.facing; await get_tree().physics_frame; n += 1.0 / 60.0
	me.bot_move = Vector3.ZERO
func since(s: float) -> Signal: return get_tree().create_timer(s, false).timeout
func shopping() -> void:
	me.bot = self; var there := "--spots=1" in OS.get_cmdline_user_args(); var a: Vector3 = w.flat(w.M.trader.below if there else w.M.trader.at); var t: Trader = w.trader; var says: Talk = w.hud.talk
	me.global_position = a + Vector3(-5 if there else 17, 0, 9.5); me.firm = me.global_position; await since(1.0); await going(a + Vector3(-3 if there else 9.5, 0, 8.5)); await since(1.6); print("SHOP far off: says %s, called %s" % [says.lines, w.is_done("called")]); await pic("1call")
	await going(a + Vector3(1, 0, 6.6)); await since(1.2); print("SHOP near: says %s, hand %s, met %s" % [says.lines, w.hand, w.is_done("met_tailor")]); await pic("2hello")
	var n := 0
	for k in 30:
		if not says.on(): break
		w.use(); n += 1; await since(0.45)
	print("SHOP greeting through after %d presses" % n); await since(0.5); await pic("3ask"); w.use(); await since(1.4); print("SHOP asked: says %s, whole %s" % [says.lines, says.whole()]); await pic("4more")
	for i in 5:
		await going(a + Vector3(-4 + 2 * i, 0, 3.0)); await since(1.5); print("SHOP at %d: %s, says %s, hand %s" % [i, t.near_.get("d", {}), says.lines, w.hand]); await pic("5good%d" % i)
	await going(a + Vector3(0, 0, 3.0)); w.use(); await since(0.9); print("SHOP too dear: %d teeth, says %s" % [Game.teeth, says.lines]); await pic("6dear")
	await going(a + Vector3(-2, 0, 3.0)); await since(0.3); w.use(); await since(0.3); await pic("7bought"); await since(3.0); print("SHOP bought: %d teeth, patches %s sewn %s, coat %s" % [Game.teeth, Game.patches, Game.sewn, w.hud.coat]); await since(2.0); await pic("8after")
	await going(a + Vector3(2, 0, 6.4)); w.use(); await since(0.4); n = 0
	while n < 60 and (t.more() or says.on()): w.use(); n += 1; await since(0.35)
	print("SHOP he has told all of it: %s, after %d presses" % [Game.done.keys().filter(func(q: String) -> bool: return q.begins_with("said_")), n]); await going(a + Vector3(3, 0, 13.0)); await since(0.6); print("SHOP walked away: says %s, hand '%s'" % [says.lines, w.hand]); get_tree().quit()
## Single moments as you see them. --play=show --show=cage,jaw,patch,lining,gap,rest --pics=...
func from(p: Vector3) -> void: me.global_position = p; me.firm = p; w.focus = p; await since(0.6)
func blows(at: Vector3, n := 1) -> void: for k in n: me.bot_aim = (at - me.global_position) * Vector3(1, 0, 1); me.press_blow(); await since(0.42)
func showing() -> void:
	me.bot = self; var what := "cage"; for a in OS.get_cmdline_user_args(): if a.begins_with("--show="): what = a.get_slice("=", 1)
	if "--peace" in OS.get_cmdline_user_args(): for o in w.pack.duplicate(): w.forget(o)          # nobody about
	for one: String in what.split(","):
		match one:
			"cage":
				var c: Vector3 = w.flat(w.M.raven.at); await from(c + Vector3(2.5, 0, 8.0)); await pic("cage1"); await going(c + Vector3(0.6, 0, 4.6)); await since(1.8); await pic("cage2"); await going(c + Vector3(0.2, 0, 1.95)); await since(1.2); await pic("cage3")
				await blows(c); await since(0.5); await pic("cage4"); await since(1.6); await pic("cage5"); await going(c + Vector3(6, 0, 5)); await since(3.0); await pic("cage6")
			"jaw":
				var c: Vector3 = w.flat(w.M.chests[0].at); await from(c + Vector3(3.0, 0, 6.0)); await since(1.0); await pic("jaw1"); await going(c + Vector3(0.3, 0, 1.7)); await since(1.4); await pic("jaw2"); await blows(c); await since(0.35); await pic("jaw3")
				await going(c + Vector3(0.4, 0, 4.9)); await since(0.3); await pic("jaw4"); await going(c + Vector3(0.0, 0, 1.9)); await since(0.45); await pic("jaw5"); await since(1.4); await pic("jaw6"); await since(2.0); await pic("jaw7")
			"teeth":
				var c: Vector3 = w.flat(w.M.chests[1].at); await from(c + Vector3(0.8, 0, 4.0)); await going(c + Vector3(0.3, 0, 1.75)); await blows(c)
				for k in 9: await pic("teeth%d" % k); await since(0.28)
			"jars":
				for i in 4: if w.jars.at.size() > i: print("SHOW jar %d at %s" % [i, w.jars.at[i]])
			"patch", "lining":
				if one == "lining": for o in w.stuff: if o is Snag and not o.over: o.fell_it()          # it lies behind a drop
				var d: Dictionary = w.M.chests.filter(func(q: Dictionary) -> bool: return q["in"].has(one))[0]; var c: Vector3 = w.flat(d.at); await from(c + Vector3(1.0, 0, 5.0)); await since(0.6); await pic(one + "1"); await going(c + Vector3(0.2, 0, 1.75)); await blows(c); await since(0.9); await pic(one + "2")
				await going(c + Vector3(0.1, 0, 1.0)); await since(1.0); await pic(one + "3"); await since(1.5); await pic(one + "4"); await since(4.5); await pic(one + "5")
			"gap":
				await from(Vector3(118.5, 0, 91.0)); print("SHOW gap %s" % w.lessons.gap_near(me.global_position)); await since(2.0); await pic("gap1")
			"rest":
				var r: Vector3 = w.flat(w.M.rests[1].at); await from(r + Vector3(1.0, 0, 5.0)); await going(r + Vector3(-0.6, 0, 1.9)); await since(1.6); await pic("rest1"); print("SHOW rest hand %s, says %s" % [w.hand, w.hud.said]); await blows(r + Vector3(-1.4, 0, 0)); await since(0.9); await pic("rest2"); await since(1.4); await pic("rest3"); await since(2.2); await pic("rest4")
		print("SHOW %s done: %d teeth, patches %s, spare %d, now '%s'" % [one, Game.teeth, Game.patches, Game.spare, w.lessons.now])
	get_tree().quit()
## The coat with real clicks, keys and taps. --play=coat --have=wrist,long,throw,burst,thirst --spare=1 [--touch]
func real(e: InputEvent) -> void: Input.parse_input_event(e); for k in 3: await get_tree().process_frame
func mouse_(p: Vector2, click := 0) -> void:
	var xf := get_viewport().get_screen_transform(); var m := InputEventMouseMotion.new(); m.position = xf * p; m.global_position = m.position; m.relative = Vector2(9, 9); await real(m)
	if click > 0: for down in [true, false]: var b := InputEventMouseButton.new(); b.button_index = click; b.pressed = down; b.position = xf * p; b.global_position = b.position; await real(b)
func finger(p: Vector2, to := Vector2.INF) -> void:
	var xf := get_viewport().get_screen_transform(); var a := InputEventScreenTouch.new(); a.index = 0; a.pressed = true; a.position = xf * p; await real(a)
	if to != Vector2.INF: for k in 4: var g := InputEventScreenDrag.new(); g.index = 0; g.position = xf * p.lerp(to, (k + 1) / 4.0); g.relative = xf.basis_xform(to - p) / 4.0; await real(g)
	var z := InputEventScreenTouch.new(); z.index = 0; z.pressed = false; z.position = xf * (p if to == Vector2.INF else to); await real(z)
func key_(k: Key) -> void: for down in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; await real(e)
func says(what: String, ok: bool) -> void: print("COAT %s %s: sewn %s, in hand '%s', spare %d, squares %d" % ["ok  " if ok else "FAIL", what, Game.sewn, w.hud.coat.held if w.hud.coat else "-", Game.spare, Board.open_().size()])
func sewing() -> void:
	me.bot = null; await get_tree().create_timer(0.5).timeout; var c: Coat; var fingers := "--touch" in OS.get_cmdline_user_args()
	Game.sewn = {}; Board.sew("long", Vector2i(2, 1), 0); Board.sew("wrist", Vector2i(3, 1), 1); w.hud.show_coat("throw"); await get_tree().process_frame; c = w.hud.coat; print("COAT size %s" % c.size)
	var mid := func(x: int, y: int) -> Vector2: return c.org() + (Vector2(x, y) + Vector2(0.5, 0.5)) * Coat.C
	if fingers:
		await pic("t_open"); await finger(c.slot(c.pile().find("throw")).get_center(), mid.call(2, 2) + Vector2(0, 78)); says("drag onto the coat", false or Board.has("throw") or c.held == "throw"); await pic("t_drag")
		if c.held == "throw": await finger(c.turn_at().get_center()); await pic("t_turned"); await finger(mid.call(2, 1)); says("turned and set down", Board.has("throw"))
		await finger(c.slot(c.pile().find("thirst")).get_center()); says("tap takes it", c.held == "thirst"); await pic("t_held"); await finger(mid.call(2, 3)); says("tap puts it down", Board.has("thirst")); await pic("t_put")
		await finger(mid.call(4, 2)); says("a new square", Game.spare == 0); await finger(c.done_at().get_center()); await get_tree().process_frame; says("done", w.hud.coat == null and not get_tree().paused); get_tree().quit(); return
	says("opens with it in hand", c.held == "throw"); await mouse_(mid.call(3, 1)); await pic("m_hand"); await mouse_(mid.call(3, 1), 2); await mouse_(mid.call(3, 1), 2); await pic("m_turned"); await mouse_(mid.call(2, 1), 1); says("no room there", c.held == "throw"); await pic("m_no")
	for k in 4:                                    # wherever it goes in
		if Board.has("throw"): break
		await mouse_(mid.call(2, 1), 2)
		for y in 3: for x in 2: if not Board.has("throw") and Board.on_lining("throw", Vector2i(2 + x, 1 + y) - Board.turned("throw", c.turn)[c.grab], c.turn): await mouse_(mid.call(2 + x, 1 + y)); await pic("m_fits"); await mouse_(mid.call(2 + x, 1 + y), 1)
	says("sewn in, the others make way", Board.has("throw") and Game.sewn.size() < 3); await mouse_(mid.call(4, 2)); await pic("m_put"); await mouse_(mid.call(4, 2), 1); says("a new square", Game.spare == 0); await pic("m_lined")
	await key_(KEY_E); says("closed", w.hud.coat == null and not get_tree().paused); w.hud.show_coat(); await get_tree().process_frame; c = w.hud.coat
	await key_(KEY_D); await key_(KEY_A); await key_(KEY_A); await pic("k_pile"); await key_(KEY_SPACE); says("the keys take one", c.held != ""); await key_(KEY_R); await key_(KEY_D); await pic("k_hand"); await key_(KEY_S); await key_(KEY_SPACE); says("and put it down", c.held == ""); await pic("k_put")
	await key_(KEY_ESCAPE); says("closed", w.hud.coat == null and not get_tree().paused); get_tree().quit()
## What is solid around a spot? --play=probe --spots=x,z[,radius];...
func probe() -> void:
	var spots := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--spots="): spots = a.substr(8)
	for v in spots.split(";"):
		var n := v.split(","); var p := Vector3(float(n[0]), 0.4, float(n[1])); me.global_position = p; await get_tree().create_timer(0.3).timeout
		var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = float(n[2]) if n.size() > 2 else 0.6; q.shape = s; q.transform.origin = p; print("PROBE %s ground %.2f empty %s" % [p, w.ground(p), w.empty(p)])
		for h in w.get_world_3d().direct_space_state.intersect_shape(q, 24):
			var c: CollisionObject3D = h.collider; var o := c.shape_find_owner(h.shape); var f := c.shape_owner_get_shape(o, 0)
			print("   %s %s at %s shape %s %s" % [c.name, c.get_script().get_global_name() if c.get_script() else c.get_class(), (c.global_transform * c.shape_owner_get_transform(o)).origin.snapped(Vector3.ONE * 0.01), f.get_class(), f.get("size") if f is BoxShape3D else Array(f.points).map(func(k: Vector3) -> Vector2: return Vector2(k.x, k.z).snapped(Vector2.ONE * 0.01)) if f is ConvexPolygonShape3D else ""])
	get_tree().quit()
func tour() -> void:
	w.still = true; w.hud.fade.color.a = 0.0; w.hud.visible = "--clean" not in OS.get_cmdline_user_args(); me.frozen = true; var spots := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--spots="): spots = a.substr(8)
	await get_tree().create_timer(0.1).timeout; if w.hud.big: w.hud.big.visible = false; w.hud.small.visible = false
	var i := 0
	for v in spots.split(";"):
		var n := v.split(","); var p := Vector3(float(n[0]), 0, float(n[1])); me.global_position = p; me.firm = p; w.focus = p; w.where = w.place_at(p); w.calm = float(n[2]) if n.size() > 2 else 19.0; w.dist = w.calm; if w.it and w.it.state == Hart.S.SLEEP: w.stand_him()
		if n.size() > 4: w.look = Vector3(float(n[3]), 0, float(n[4])); w.look_dist = w.calm; w.focus = w.look
		if n.size() > 5: me.facing = Vector3(cos(deg_to_rad(float(n[5]))), 0, -sin(deg_to_rad(float(n[5])))); me.model.rotation.y = atan2(me.facing.x, me.facing.z)          # and which way you look
		if "--lit" in OS.get_cmdline_user_args() and w.it: w.it.lit = Hart.LIGHTS; for q in Hart.LIGHTS: w.it.flare[q] = 1.0
		for k in 60: w.track(0.03); await get_tree().process_frame
		only = ""; shots.clear(); await pic("tour%d" % i); i += 1; w.look = Vector3.INF
	if "--cpu" in OS.get_cmdline_user_args():        # what costs time: stop one kind of thing after the other
		var every := {"nothing": [], "small": w.pack, "things": w.stuff, "jars": [w.jars], "litter": get_tree().get_nodes_in_group("litter"), "fore": [w.fore], "birds": get_tree().get_nodes_in_group("birds"), "lamps": w.lamps, "finds": w.finds, "friends": w.friends, "teeth": [w.teeth, w.trader], "hero": [w.me], "hud": [w.hud], "air": [Air, Fx, Sfx], "nothing again": []}
		for k: String in every:
			for q in every[k]: q.process_mode = Node.PROCESS_MODE_DISABLED
			for n in 20: await get_tree().process_frame
			var t0 := Time.get_ticks_usec(); var pr := 0.0; var ph := 0.0
			for n in 240: await get_tree().process_frame; pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			print("LOW cpu without %-14s %5.2f ms a frame (process %.2f physics %.2f) of %d" % [k, (Time.get_ticks_usec() - t0) / 240000.0, pr / 0.24, ph / 0.24, every[k].size()])
			for q in every[k]: q.process_mode = Node.PROCESS_MODE_INHERIT
		get_tree().quit(); return
	if "--count" in OS.get_cmdline_user_args():      # what costs what: hide one kind of thing after the other
		RenderingServer.render_loop_enabled = true; var kinds := {"nothing": [], "ground": [w.room], "jars": [w.jars], "small": w.pack, "things": w.stuff, "litter": [w.litter], "fore": [w.fore], "birds": get_tree().get_nodes_in_group("birds"), "lamps": w.lamps, "ivy": w.get_children().filter(func(q: Node) -> bool: return q is MultiMeshInstance3D and q.multimesh and q.multimesh.use_colors), "finds": w.finds, "hero": [w.me]}
		for k: String in kinds:
			for q in kinds[k]: q.visible = false
			for n in 4: await RenderingServer.frame_post_draw
			print("DRAW without %s: calls %d triangles %dk" % [k, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			for q in kinds[k]: q.visible = true
	if "--sheet" in OS.get_cmdline_user_args(): w.hud.open_sheet(); await pic("tour_sheet")
	if "--coat" in OS.get_cmdline_user_args(): w.hud.show_coat(); await get_tree().create_timer(0.4, true, false, true).timeout; await pic("tour_coat")
	get_tree().quit()
## Somebody who presses whatever comes to hand, everywhere and at the wrong moment: real keys, clicks and taps. It says what must never be. --play=wild --seed=n --limit=seconds [--touch]
var wrong := {}                  # what is wrong, and for how many frames already
var told := {}
var n_ := {"died": 0, "coat": 0, "sheet": 0, "gift": 0, "moved": 0}
func never(what: String, is_so: bool, frames := 1) -> void:
	wrong[what] = int(wrong.get(what, 0)) + 1 if is_so else 0
	if wrong[what] == frames:
		told[what] = int(told.get(what, 0)) + 1
		if told[what] < 4: print("WILD NEVER %s: at %s, mode %s, in %s, over %s, frozen %s, look %s, showing %s, fighting %s, ring %s, coat %s, sheet %s, gift %s, hp %d" % [what, me.global_position.snapped(Vector3.ONE * 0.1), Hunter.M.keys()[me.mode], w.where, w.over, me.frozen, w.look, w.showing, w.fighting, w.ring_on() != null, w.hud.coat != null, w.hud.sheet != null, w.hud.has_gift(), me.hp])
func push(e: InputEvent) -> void: Input.parse_input_event(e)
func press(k: Key, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; push(e)
func coat_right() -> bool:
	var taken := {}
	for id: String in Game.sewn:
		if id not in Game.patches: return false
		for c in Board.on(id):
			if taken.has(c) or not Board.is_open(c): return false
			taken[c] = true
	return true
func wild() -> void:
	me.bot = null; var fingers := "--touch" in OS.get_cmdline_user_args(); var spots: Array[Vector3] = []; var held := {}; var later := []; var was := {"coat": false, "sheet": false, "gift": false}; var walk := [KEY_W, KEY_A, KEY_S, KEY_D]; var off := false
	for k: String in ["chests", "finds", "rests", "snags", "weak", "arenas"]: for q: Dictionary in w.M[k]: spots.append(w.flat(q.at))
	for i in 5: spots.append(w.trader.position + Vector3(-4.0 + 2.0 * i, 0, 3.2))
	spots.append(w.trader.position + Vector3(0, 0, 6.5)); spots.append(w.flat(w.M.raven.at) + Vector3(0, 0, 1.6))
	for g: Dictionary in w.M.groups: spots.append(Vector3(g.who[0][1], 0, g.who[0][2]))
	for k in 3: spots.append(w.flat(w.M.hart.mid))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--spots="): spots.clear(); for q in a.substr(8).split(";"): spots.append(Vector3(float(q.split(",")[0]), 0, float(q.split(",")[1])))
	me.died.connect(func() -> void: n_.died += 1); var xf := get_viewport().get_screen_transform(); var size := get_viewport().get_visible_rect().size; var from := Time.get_ticks_msec()
	for f in int(limit * 60.0):
		await get_tree().process_frame
		for l: Array in later.duplicate(): if f >= int(l[0]): later.erase(l); (l[1] as Callable).call()
		if f % 45 == 0:
			for k: Key in walk: var on := randf() < 0.36; if on != held.get(k, false): held[k] = on; press(k, on)
		if randf() < 0.22:
			var at := xf * (Vector2(randf(), randf()) * size); var r := randf()
			if fingers and r < 0.55:
				var i := randi() % 3; var a := InputEventScreenTouch.new(); a.index = i; a.pressed = true; a.position = at; push(a); var to := xf * (Vector2(randf(), randf()) * size); var drags := randf() < 0.5
				later.append([f + randi_range(1, 40), func() -> void:
					if drags: var g := InputEventScreenDrag.new(); g.index = i; g.position = to; g.relative = to - at; push(g)
					var z := InputEventScreenTouch.new(); z.index = i; z.pressed = false; z.position = to if drags else at; push(z)])
			elif r < 0.30: var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; m.relative = Vector2(20, 9); push(m)
			elif r < 0.55:
				var which := MOUSE_BUTTON_LEFT if randf() < 0.8 else MOUSE_BUTTON_RIGHT
				for down: bool in [true, false]:
					var click := func() -> void: var b := InputEventMouseButton.new(); b.button_index = which; b.pressed = down; b.position = at; b.global_position = at; push(b)
					if down: click.call()
					else: later.append([f + (randi_range(1, 6) if randf() < 0.7 else 40), click])
			else:
				var k: Key = [KEY_J, KEY_J, KEY_J, KEY_SPACE, KEY_SPACE, KEY_SPACE, KEY_E, KEY_E, KEY_E, KEY_E, KEY_F, KEY_F, KEY_SHIFT, KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_H, KEY_X, KEY_Q, KEY_L][randi() % 20]; if randf() < 0.012: k = KEY_M
				press(k, true); later.append([f + (randi_range(1, 6) if randf() < 0.75 else randi_range(30, 90)), press.bind(k, false)])
		if f % 200 == 120: off = true
		if off and w.ring_on() and w.ring_on().t > 7.0: for o: Small in w.pack.duplicate(): if o.up(): o.cut(Vector3.RIGHT, 99)          # it is no good at this; help it out of the ring
		if off and not w.over and not me.frozen and not get_tree().paused and not w.ring_on() and me.mode == Hunter.M.RUN:
			off = false; var to_: Vector3 = w.keep(spots[randi() % spots.size()] + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), 0.6); me.global_position = to_; me.firm = to_; n_.moved += 1; if randf() < 0.5: Game.teeth += 45; me.blood = Hunter.FLASK
			if randf() < 0.18: me.hp = 1; me.hp_changed.emit(1)
		var now := {"coat": w.hud.coat != null, "sheet": w.hud.sheet != null, "gift": w.hud.has_gift()}
		for k: String in now: if now[k] and not was[k]: n_[k] += 1
		was = now; var shut: bool = not now.coat and not now.sheet
		if f % 50 == 0 and now.sheet: press(KEY_M, true); later.append([f + 3, press.bind(KEY_M, false)])          # it does not read maps
		if f % 170 == 0 and now.coat: press(KEY_ESCAPE, true); later.append([f + 3, press.bind(KEY_ESCAPE, false)])
		never("nowhere at all", not me.global_position.is_finite()); never("paused with nothing open", get_tree().paused and shut, 40); never("frozen for good", me.frozen and not now.gift and shut and not w.over, 260); never("down for good", w.over, 420); never("slow for good", Engine.time_scale < 0.9 and shut, 420)
		never("falling for good", me.mode == Hunter.M.FALL and shut, 120); never("teeth below nought", Game.teeth < 0); never("looking away for good", w.look != Vector3.INF and not now.gift and not w.showing and not me.frozen and shut, 300); never("standing on nothing", me.mode in [Hunter.M.RUN, Hunter.M.BLOW] and w.ground(me.global_position) < -0.4 and shut, 6)
		never("more hearts than there are", me.hp > me.hearts); never("a coat that does not hold", not coat_right() and not now.coat); never("a fight with nobody", w.fighting and not w.ring_on() and not w.hunting() and not w.pack.any(func(o: Small) -> bool: return o.up() or o.delay > 0.0) and shut, 400); never("a ring with nobody", w.ring_on() != null and not w.pack.any(func(o: Small) -> bool: return o.up() or o.delay > 0.0) and shut, 900)
	print("WILD done, %d s of play, %d wrong; %s, teeth %d, patches %d, sewn %d, squares %d, hearts %d/%d, things done %d (%d bought, %d chests, %d found), %.1f ms per second" % [int(limit), told.size(), n_, Game.teeth, Game.patches.size(), Game.sewn.size(), Board.open_().size(), me.hp, me.hearts, Game.done.size(), many("bought_"), many("chest_"), many("found_"), (Time.get_ticks_msec() - from) / limit]); get_tree().quit()
func many(k: String) -> int: return Game.done.keys().filter(func(q: String) -> bool: return q.begins_with(k)).size()

## Teeth as you see them, thrown out beside you at three places, a third of a second and a second after they came down. --play=teeth --pics=prefix
func teeth_look() -> void:
	me.bot = self; w.quiet = true; w.hud.fade.color.a = 0.0; for o in w.pack.duplicate(): w.pack.erase(o); w.foes.erase(o); o.sweep_up()
	var places := [w.flat(w.M.spawn) + Vector3(0, 0, -2.5), w.flat(w.M.rests[1].at) + Vector3(2.0, 0, 3.0), w.flat(w.M.rests[w.M.rests.size() - 1].at) + Vector3(-1.5, 0, 3.0)]
	for i in places.size():
		var p: Vector3 = places[i]; me.global_position = p; me.firm = p; w.focus = p; me.bot_move = Vector3.ZERO; await get_tree().create_timer(1.2, true, true).timeout
		seed(5 + i); w.teeth.burst(p + Vector3(1.6, 0.6, -0.6), 6, Vector3(0.5, 0, -0.2))
		for k in 3: await get_tree().create_timer([0.25, 0.30, 0.50][k], true, true).timeout; await pic("t%d%d" % [i, k])
		w.teeth.gather()
	print("TEETH done"); get_tree().quit()

## Every group the way you come upon it: the road is walked from one to the next, and nobody fights. For each of them it says how far off it came into the picture, how long it was there before it did anything about you, and how much of it moved meanwhile (in pixels of a 1280 wide screen).
## With pictures, one when it comes into sight, one at 13, 10 and 7 steps, and one when you reach it; each a second time without the creatures, to measure how much they stand out. --play=meet [--who=leaf,upper] --pics=prefix
const WAYS := {          # every way in, and a little before it
	"field": [[314, 147.6], [316.8, 123]], "wait": [[316.8, 113], [304, 101.4]], "first": [[292.6, 99.6]], "rows": [[321.6, 92], [344, 81.4]], "dig": [[222, 131], [252.6, 140]], "poor": [[214, 138], [199, 158]], "deep": [[228.4, 155]], "mid": [[221, 79], [250.6, 89]], "old": [[213.6, 57], [189.6, 40]], "low": [[208, 35]],
	"yard": [[114, 45], [117, 22], [85, 44.5]], "round": [[68, 52], [39, 55]], "nest": [[30, 50]],
	"ravens": [[46, 96], [79.4, 94.2], [66, 86]], "south": [[57.6, 96]], "upper": [[124.5, 73.5], [88, 78.8], [107, 92]], "leaf": [[98, 83], [89, 98], [129, 92]]}
func meeting() -> void:
	RenderingServer.render_loop_enabled = false          # only what is photographed is drawn; needs --fixed-fps
	await get_tree().physics_frame; await get_tree().physics_frame; await weave(); w.quiet = true; w.hud.fade.color.a = 0.0; w.hud.visible = "--hud" in OS.get_cmdline_user_args(); w.jars.visible = true; me.bot = self; for k in ["arrived", "seen_hart"]: Game.done[k] = true
	for r in w.rings: r.state = Ring.S.DONE
	var ids: Array = w.M.groups.map(func(q: Dictionary) -> String: return q.id); for a in OS.get_cmdline_user_args(): if a.begins_with("--who="): ids = Array(a.substr(6).split(","))
	var cam := get_viewport().get_camera_3d(); var size := get_viewport().get_visible_rect().size
	var walks := []; for id: String in ids: for i in (WAYS[id] as Array).size(): if pics == "" or i == 0: walks.append([id, i])
	for walk: Array in walks:
		var id: String = walk[0]; var g := -1; for i in w.M.groups.size(): if w.M.groups[i].id == id: g = i
		for o in w.pack.duplicate(): w.forget(o)
		w.put_back(g); w.fighting = false; var them: Array = w.pack.filter(func(o: Small) -> bool: return o.group == g); var from_: Vector3 = w.keep(w.flat(WAYS[id][walk[1]]), 0.8); me.global_position = from_; me.firm = from_; me.cape.settle(); w.focus = from_; w.dist = w.calm; w.lead = Vector3.ZERO; w.act_t = -9.0; road_ = []; leap_ = {}; road_to_ = Vector3.INF; stuck_t = 0.0
		var in_sight := -1.0; var at_sight := 0.0; var noticed := -1.0; var at_notice := 0.0; var up := -1.0; var at_up := 0.0; var struck_ := -1.0; var at_struck := 0.0; var did := {}; var how := ""; var moved := 0.0; var was_ := {}; var clock_ := 0.0; var left := [9.0]; var near_ := INF
		for i in 60 * 60:
			await get_tree().physics_frame; clock_ += 1.0 / 60.0; me.guard = 9.0; var p := me.global_position; near_ = INF; var who: Small = null; var here := false
			for o: Small in them: var l := o.global_position.distance_to(p); if l < near_: near_ = l; who = o
			for o: Small in them: var c := cam.unproject_position(o.global_position + Vector3.UP * 0.6) / size; here = here or c.x > 0.03 and c.x < 0.97 and c.y > 0.04 and c.y < 0.97
			walk_to(who.global_position, 1.0 / 60.0, 1.4 if pics != "" else 4.2); me.bot_aim = me.facing
			if here and in_sight < 0.0: in_sight = clock_; at_sight = near_; how = "%s, the camera %s ahead and %.1f off" % [(who.global_position - p).snapped(Vector3.ONE * 0.1), w.lead.snapped(Vector3.ONE * 0.1), w.dist]; await pair(id + "_0sight", them)
			while not left.is_empty() and near_ < left[0] and in_sight >= 0.0: await pair("%s_%d_at%d" % [id, 4 - left.size(), int(left[0])], them); left.pop_front()
			if in_sight >= 0.0: for o: Small in them: if o.asleep: did[o.deed] = true
			if struck_ < 0.0 and them.any(func(o: Small) -> bool: return o.up() and o.busy()): struck_ = clock_; at_struck = near_
			if in_sight >= 0.0 and noticed < 0.0:
				var per := 1280.0 / size.x * cam.unproject_position(w.focus).distance_to(cam.unproject_position(w.focus + Vector3.RIGHT))
				for o: Small in them:
					for n: Node3D in o.model.find_children("*", "Node3D", true, false) + [o.model]:
						var v: Vector3 = n.global_position; var c := Vector2(v.dot(cam.global_basis.x), v.dot(cam.global_basis.y)) * per
						if was_.has(n): moved = maxf(moved, c.distance_to(was_[n]))
						else: was_[n] = c
			if noticed < 0.0 and them.any(func(o: Small) -> bool: return o.heed > 0.06): noticed = clock_; at_notice = near_
			if up < 0.0 and them.any(func(o: Small) -> bool: return o.up()): up = clock_; at_up = near_
			if near_ < 1.7 and pics != "" or up >= 0.0 and clock_ > up + 4.0 or struck_ >= 0.0 or clock_ > 40.0: break
		await pair(id + "_4there", them)
		var at := func(x: float) -> String: return "%4.1f s" % (x - in_sight) if x >= 0.0 else " never"
		print("MEET %-7s way %d: seen from %4.1f off | it sees you after %s, from %4.1f | is up after %s, at %4.1f | begins its first attack after %s, at %4.1f | moved %4.0f px before it saw you, and did %s | %s" % [id, walk[1] + 1, at_sight, at.call(noticed), at_notice, at.call(up), at_up, at.call(struck_), at_struck, moved, ", ".join(did.keys()), how])
		w.fighting = false; w.put_back(g); w.bolts.clear()
	get_tree().quit()
## The same picture twice, the second one without them.
func pair(n: String, them: Array) -> void:
	if pics == "": return
	get_tree().paused = true; await still_pic(n); for o: Small in them: o.visible = false; o.wisp.visible = false; o.pool.visible = false
	await still_pic(n + "_without"); for o: Small in them: o.visible = true; o.wisp.visible = true; o.pool.visible = true
	get_tree().paused = false
func still_pic(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pics, n]); RenderingServer.render_loop_enabled = false
