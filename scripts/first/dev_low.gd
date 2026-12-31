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
const WHOLE := [["wait", 0.5], ["rest", "start"], ["clear", "landing"], ["ring", "leaf"], ["find", "leaves"], ["chest", "upper"], ["clear", "upper"], ["chest", "middle"], ["clear", "ravens"], ["find", "raven"], ["rest", "stall"], ["coat"], ["buy", "lining"], ["buy", "thirst"], ["buy", "map"], ["buy", "greed"], ["chest", "stall"],
	["clear", "south"], ["chest", "south"], ["fell", "tree"], ["chest", "tree"], ["rest", "stall"], ["coat"], ["buy", "heart"], ["buy", "lining"], ["buy", "lining2"], ["find", "hollow"], ["clear", "nest"], ["chest", "nest"], ["clear", "round"], ["break", "wall"], ["find", "wall"], ["clear", "east"], ["clear", "gate"], ["chest", "yard"], ["clear", "yard"], ["rest", "yard"], ["coat"], ["find", "behind"], ["ring", "ring"], ["find", "hour"],
	["chest", "stone"], ["rest", "graves"], ["clear", "first"], ["clear", "stones"], ["clear", "low"], ["clear", "far"], ["chest", "far"], ["clear", "road"], ["break", "shut"], ["chest", "shut"], ["rest", "graves"], ["clear", "road"], ["find", "pocket"], ["clear", "field"], ["chest", "field"], ["find", "under"], ["clear", "corner"], ["chest", "corner"], ["rest", "hart"], ["buy", "burst"], ["buy", "lining"], ["buy", "thirst"], ["buy", "lining2"], ["buy", "greed"], ["buy", "last"], ["coat"], ["hart"], ["find", "antler"], ["fell", "hart"], ["go", Vector3(140, 0, 96)]]
const STRAIGHT := [["rest", "start"], ["ring", "ring"], ["rest", "graves"], ["go", Vector3(219, 0, 72)], ["rest", "hart"], ["hart"], ["find", "antler"]]

func _ready() -> void:
	super(); var as_ := "fair"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="): as_ = a.substr(5)
		elif a.begins_with("--from="): step_ = int(a.substr(7))         # start further along the plan (with --done=, --have= and --at=)
		elif a.begins_with("--to="): last_step_ = int(a.substr(5))
	if "--clean" in OS.get_cmdline_user_args(): w.hud.visible = false
	if "--keep" in OS.get_cmdline_user_args(): Game.saving = true
	print("LOW starts at %s with %d hearts, %d teeth, patches %s, done %d" % [me.global_position.snapped(Vector3.ONE * 0.1), me.hearts, Game.teeth, Game.patches, Game.done.size()]); last_hp = me.hp
	if kind == "tour": tour(); return
	if kind == "probe": probe(); return
	await get_tree().physics_frame; await get_tree().physics_frame; await weave()
	if kind == "reach": reach(); return
	plan = (STRAIGHT if kind == "straight" else WHOLE).slice(0, last_step_); kind = as_
	me.hp_changed.connect(func(h: int) -> void:
		if h < last_hp: note("hurt by %s, %d left, in %s" % [w.blame(), h, w.where])
		if h == 0: note("DIED in %s, %d teeth" % [w.where, Game.teeth])
		last_hp = h)
	ready_ = true
var ready_ := false
func note(s: String) -> void: log_.append("%6.1f %s" % [T, s])

# ------------------------------------------------------------------ the net
## Every point one can stand on, every step between them and every dash over a drop, by the rules of Hunter.land(). Kept on disk until the ground changes.
func weave() -> void:
	var file := "user://net3_%s.bin" % FileAccess.get_md5("res://assets/models/lowlight.json"); var t0 := Time.get_ticks_msec(); var p: Array = []; var links: Array = []; var need := {}
	if FileAccess.file_exists(file): var f := FileAccess.open(file, FileAccess.READ); var v: Dictionary = f.get_var(); p = v.p; links = v.l; need = v.n
	else:
		for b: Variant in w.jars.body: if b: b.collision_layer = 0
		for o in w.stuff: if o is Weak and not o.over: o.body.collision_layer = 0
		for o in w.stuff: if o is Snag and not o.over: o.body.collision_layer = 0
		for r in w.rings: if r.hedge: r.hedge.body.collision_layer = 0
		var decks: Array = w.decks; await get_tree().physics_frame; await get_tree().physics_frame; var id := {}
		for z in int(w.data.size[1] / Q): for x in int(w.data.size[0] / Q):
			var q := Vector3((x + 0.5) * Q, 0, (z + 0.5) * Q); w.decks = []; var g: float = w.ground(q); var key := ""
			for o in w.stuff:
				if o is Snag: var a := Vector2(o.position.x, o.position.z); var b := Vector2(o.d.to[0], o.d.to[1]); if g < 0.42 and Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), a, b).distance_to(Vector2(q.x, q.z)) < 0.5: g = 0.5; key = "felled_" + o.d.id
				if o is Weak and o.away(q) < 0.8: key = "broke_" + o.d.id
			if g < 0.42 or not w.empty(q): continue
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
	if it and w.hunting(): watch(d)
	if w.fighting != seen.get("fight", false): seen.fight = w.fighting; note("%s in %s at %s, %d of %d hearts, %d teeth" % ["fight" if w.fighting else "quiet", w.where, p.snapped(Vector3.ONE), me.hp, me.hearts, Game.teeth]); if w.fighting and pics != "": for k: float in [1.2, 2.2, 3.2]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fight_%s%d" % [w.where, int(k)]))
	if Game.teeth != got_teeth: if Game.teeth < got_teeth: spent += got_teeth - Game.teeth
	got_teeth = Game.teeth
	if w.over and not seen.has("over") and pics != "": seen.over = true; for k: float in [0.5, 1.1, 2.6]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fell%d" % int(k * 10)))
	if w.hud.has_gift() and w.hud.gift_t > 1.0 and not seen.has("gift" + w.hud.gift[0]): seen["gift" + w.hud.gift[0]] = true; note("holds %s: %s" % [w.hud.gift[0], w.hud.gift[2]]); pic("gift_" + (w.hud.gift[0] as String).replace(" ", "_").replace("'", ""))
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
			if not walk_to(g.at, d, 0.7) or w.hand != "buy": return false
			if pics != "" and not seen.has("sale"): seen.sale = T; get_tree().create_timer(0.35, true, true).timeout.connect(pic.bind("sale"))
			if seen.get("sale", -9.0) < T - 0.6: w.use(); note("bought %s for %d, %d left" % [s[1], g.d.price, Game.teeth])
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
	for g in w.M.trader.goods: spots["goods " + g.id] = g.at
	spots["hart"] = w.M.hart.at; spots["snag tree"] = w.M.snags[0].at; spots["snag hart"] = w.M.snags[1].at; var from := net.get_closest_point(Vector2(w.M.spawn[0], w.M.spawn[1]))
	for pass_ in 2:
		if pass_ == 1: for i: int in needs: net.set_point_disabled(i, false)
		var no := []; var stuck := []; var far := {}
		for k: String in spots:
			var to := net.get_closest_point(Vector2(spots[k][0], spots[k][1])); var r := net.get_point_path(from, to); if r.is_empty(): no.append(k); continue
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
	get_tree().quit()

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
