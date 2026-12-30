extends "res://scripts/first/dev_small.gd"
## Test players for Lowlight.
## --play=whole   plays the first stretch for real, every fight, secret and errand, and says what happened (add --as=sharp|fair|walk)
## --play=locks   tries every dash from every edge: what can be reached, and does either lock leak?
## --play=tour --spots=x,z[,dist];... --pics=prefix   pictures of places as they stand (add --done=group_leaf1,... for lit ones)
var star := AStarGrid2D.new()
var road_: Array[Vector2i] = []
var road_t := 0.0
var road_to_ := Vector3.INF
var step_ := 0
var deaths := 0
var begun := 0.0
var last_hp := 3
var stuck_t := 0.0
var stuck_at := Vector3.ZERO
var log_: Array[String] = []
var met := {}
## What a good round trip looks like. "over" is a dash from one bank to the next.
const PLAN := [["over", Vector3(38.7, 0, 82.7), Vector3(39.0, 0, 79.0)], ["over", Vector3(39.0, 0, 76.3), Vector3(38.8, 0, 72.8)], ["clear", "leaf1"], ["clear", "leaf2"], ["go", Vector3(45, 0, 55)], ["go", Vector3(52.2, 0, 48.4)], ["pic", "hearth0"],
	["go", Vector3(34.6, 0, 44.6)], ["clear", "roost1"], ["clear", "roost2"], ["clear", "roost3"], ["take", "roost"], ["go", Vector3(37.0, 0, 17.4)], ["wait", 9.5], ["over", Vector3(39.2, 0, 19.9), Vector3(41.6, 0, 23.6)], ["over", Vector3(43.8, 0, 25.6), Vector3(48.6, 0, 26.4)], ["go", Vector3(50, 0, 20.6)], ["wait", 1.0], ["pic", "gate"], ["go", Vector3(50, 0, 47.6)], ["home", "roost"],
	["go", Vector3(68.0, 0, 44.4)], ["clear", "thorn1"], ["clear", "thorn2"], ["clear", "thorn3"], ["take", "thorn"], ["go", Vector3(77.4, 0, 29.4)], ["pic", "behind"], ["over", Vector3(74.6, 0, 30.0), Vector3(70.2, 0, 31.8)], ["go", Vector3(68.4, 0, 32.4)], ["over", Vector3(70.4, 0, 31.8), Vector3(74.8, 0, 30.0)], ["go", Vector3(56, 0, 44)], ["home", "thorn"], ["wait", 7.0], ["pic", "hearth2"],
	["go", Vector3(38, 0, 66)], ["go", Vector3(19, 0, 65.4)], ["wait", 6.0], ["pic", "under"], ["go", Vector3(19, 0, 46)], ["go", Vector3(60, 0, 57.0)], ["wait", 1.0], ["pic", "wall"]]

func _ready() -> void:
	super(); var as_ := "fair"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="): as_ = a.substr(5)
		elif a.begins_with("--from="): step_ = int(a.substr(7))         # start further along the plan (with --done= and --at=)
	last_hp = me.hp
	if kind == "tour": tour(); return
	if kind == "locks": locks(); return
	kind = as_; star.region = Rect2i(0, 0, int(w.data.size[0]) * 2, int(w.data.size[1]) * 2); star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; star.update(); await get_tree().physics_frame
	for x in star.region.size.x: for z in star.region.size.y: var p := Vector3(x * 0.5 + 0.25, 0, z * 0.5 + 0.25); if w.ground(p) < 0.45 or not w.empty(p): star.set_point_solid(Vector2i(x, z))
	me.hp_changed.connect(func(h: int) -> void:
		if h < last_hp: note("hurt by %s, %d left, in %s" % [w.blame(), h, w.where])
		if h == 0: deaths += 1
		last_hp = h)

func note(s: String) -> void: log_.append("%5.1f %s" % [T, s])
func inward(p: Vector3) -> Vector3:
	var best := Vector3.ZERO; var l := INF
	for c: Vector3 in [Vector3(38, 0, 66), Vector3(50, 0, 49), Vector3(88, 0, 44), Vector3(19, 0, 40), Vector3(34.5, 0, 17)]: if c.distance_to(p) < l: l = c.distance_to(p); best = c
	return (best - p).normalized()
func cell_(p: Vector3) -> Vector2i:
	var c := Vector2i(int(p.x * 2.0), int(p.z * 2.0)); if not star.is_point_solid(c): return c
	var best := c; var l := INF
	for x in range(-6, 7): for z in range(-6, 7): var q := c + Vector2i(x, z); if star.is_in_boundsv(q) and not star.is_point_solid(q): var m := spot_(q).distance_to(p); if m < l: l = m; best = q
	return best
func spot_(c: Vector2i) -> Vector3: return Vector3(c.x * 0.5 + 0.25, 0, c.y * 0.5 + 0.25)
## Walks there, round whatever stands in the way. True when it has arrived.
func walk_to(to: Vector3, d: float, near_ := 0.7) -> bool:
	var p := me.global_position; if p.distance_to(to) < near_: me.bot_move = Vector3.ZERO; return true
	road_t -= d
	if road_t <= 0.0 or road_to_ != to: road_t = 0.4; road_to_ = to; road_ = star.get_id_path(cell_(p), cell_(to), true)
	var i := 0; while i < road_.size() - 1 and spot_(road_[i]).distance_to(p) < 0.75: i += 1
	var aim_ := to if road_.size() < 2 or i >= road_.size() - 1 else spot_(road_[i])
	if me.mode == Kindler.M.RUN: me.bot_move = (aim_ - p).normalized()
	if p.distance_to(stuck_at) > 0.6: stuck_at = p; stuck_t = 0.0
	stuck_t += d; if stuck_t > 5.0: stuck_t = 0.0; note("STUCK at %s going to %s" % [p.snapped(Vector3.ONE * 0.1), to]); print("LOW STUCK ", p, " to ", to)
	return false

func _physics_process(d: float) -> void:
	if kind == "tour" or kind == "locks" or star.region.size.x == 0: return
	T += d; me.bot_fire = false; var p := me.global_position; watch_small(); var away: bool = w.look != Vector3.INF
	if away and not seen.get("away", false) and pics != "": seen.shown = seen.get("shown", 0) + 1; for k: float in [0.9, 1.7, 2.7, 3.7, 4.7, 5.7]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("show%d_%02d" % [seen.shown, roundi(k * 10)]))
	seen.away = away
	if w.fighting and not seen.has("f" + w.where) and pics != "": seen["f" + w.where] = true; for k: float in [1.2, 2.2, 3.2]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fight_%s%d" % [w.where, int(k)]))
	if w.over and not seen.has("over") and pics != "": seen.over = true; for k: float in [0.5, 1.1, 2.6]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fell%d" % int(k * 10)))
	if not w.carried.is_empty() and not seen.has("carry") and p.distance_to(w.flat(w.M.cages.roost)) > 8.0: seen.carry = true; pic("carry")
	if T > limit or step_ >= PLAN.size(): finish_(); return
	if w.over or me.frozen or w.look != Vector3.INF: me.bot_move = Vector3.ZERO; return
	var foe: Creature = w.nearest(p, 16.0)
	if foe: engage(foe, d); return
	me.bot_aim = me.facing; var s: Array = PLAN[step_]; var ok := false
	match s[0]:
		"go": ok = walk_to(s[1], d)
		"pic": pic(s[1]); ok = true
		"wait": me.bot_move = Vector3.ZERO; seen.wait = seen.get("wait", 0.0) + d; if seen.wait > s[1]: ok = true; seen.wait = 0.0
		"over":
			var way_: Vector3 = (s[2] - s[1]).normalized()
			if (p - s[1]).dot(way_) > s[1].distance_to(s[2]) * 0.55: ok = me.mode == Kindler.M.RUN
			elif me.mode == Kindler.M.RUN and walk_to(s[1], d, 0.45): me.bot_move = way_; me.press_dash()
			elif me.mode == Kindler.M.DASH: me.bot_move = way_
		"clear":
			var left: Array = w.alive().filter(func(o: Small) -> bool: return w.M.groups[o.group].id == s[1])
			if not left.is_empty(): walk_to(left[0].global_position, d, 1.6)
			elif Game.done.has("group_" + s[1]): ok = true; note("cleared %s with %d flames" % [s[1], me.hp])
		"take": if Game.done.has("took_" + s[1]): ok = true; note("carries the light of " + s[1])
		else: walk_to(w.flat(w.M.cages[s[1]]) if Game.done.has("free_" + s[1]) else p, d, 0.2)
		"home": if Game.done.has("home_" + s[1]): ok = true; note("light of %s is home" % s[1])
		else: walk_to(Vector3(50, 0, 47.4), d)
	if ok: step_ += 1; seen.wait = 0.0; stuck_t = 0.0; seen.since = T
	if T - seen.get("since", 0.0) > 45.0: note("GIVES UP on %s at %s: fighting %s, awake %s, near %s" % [s, p.snapped(Vector3.ONE * 0.1), w.fighting, w.alive().filter(func(o: Small) -> bool: return not o.asleep or o.delay > 0.0).map(func(o: Small) -> Array: return [o.named(), o.group, o.global_position.snapped(Vector3.ONE * 0.1)]), w.alive().filter(func(o: Small) -> bool: return o.global_position.distance_to(p) < 6.0).map(func(o: Small) -> Array: return [o.named(), o.group, o.global_position.snapped(Vector3.ONE * 0.1)])]); finish_()

func finish_() -> void:
	var lit: Array = w.lamps.filter(func(l: Postlamp) -> bool: return l.lit); var dead_: Array = w.lamps.filter(func(l: Postlamp) -> bool: return not l.lit).map(func(l: Postlamp) -> String: return l.d.id); var good: bool = step_ >= PLAN.size() and dead_.is_empty() and w.lights_home() == 2 and Game.done.has("flame1")
	for l in log_: print("LOW ", l)
	print("LOW %s as=%s time=%.0f step=%d/%d deaths=%d lamps=%d/%d dark=%s lights=%d flames=%d hits=%d by=%s swings=%d cuts=%d falls=%d, %.1f ms per second of play" % ["WHOLE" if good else "NOT WHOLE", kind, T, step_, PLAN.size(), deaths, lit.size(), w.lamps.size(), dead_, w.lights_home(), me.flames, me.stats.hits, me.stats.by, me.stats.swings, me.stats.cuts, me.stats.falls, (Time.get_ticks_msec() - from_t) / T]); get_tree().quit()

func tour() -> void:
	w.still = true; w.hud.fade.color.a = 0.0; w.hud.visible = "--clean" not in OS.get_cmdline_user_args(); me.frozen = true; var spots := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--spots="): spots = a.substr(8)
	await get_tree().create_timer(0.1).timeout; if w.hud.big: w.hud.big.visible = false; w.hud.small.visible = false
	var i := 0
	for v in spots.split(";"):
		var n := v.split(","); var p := Vector3(float(n[0]), 0, float(n[1])); me.global_position = p; me.firm = p; w.focus = p; w.where = w.place_at(p); w.alight = -1.0; w.calm = float(n[2]) if n.size() > 2 else 19.0; w.dist = w.calm
		for l in w.lamps: l.d["show"] = l.lit and l.position.distance_to(p) < 5.0 and l.d.has("say")
		if n.size() > 4: w.look = Vector3(float(n[3]), 0, float(n[4])); w.look_dist = w.calm; w.focus = w.look; w.it.lit = Hart.LIGHTS
		for k in 45: w.track(0.03); await get_tree().process_frame
		only = ""; shots.clear(); await pic("tour%d" % i); i += 1; w.look = Vector3.INF
	if "--sheet" in OS.get_cmdline_user_args(): w.hud.open_sheet(); await pic("tour_sheet")
	get_tree().quit()

## Floods the floor from where you wake up: on foot, and by every dash there is, by the same rules as Kindler.land().
func locks() -> void:
	await get_tree().physics_frame; var q := 3.0; var nx := int(w.data.size[0] * q); var nz := int(w.data.size[1] * q); var free := PackedByteArray(); free.resize(nx * nz); var far := PackedFloat32Array(); far.resize(nx * nz)
	for z in nz: for x in nx: var p := Vector3((x + 0.5) / q, 0, (z + 0.5) / q); var g: float = w.ground(p); far[z * nx + x] = g; free[z * nx + x] = 0 if g > -4.0 and not w.empty(p) else 1
	var been := PackedByteArray(); been.resize(nx * nz); var s0 := Vector3(38, 0, 86); var todo: Array[int] = [int(s0.z * q) * nx + int(s0.x * q)]; been[todo[0]] = 1; var leaps := 0; var links := {}
	while not todo.is_empty():
		var c: int = todo.pop_back(); var x := c % nx; var z := c / nx
		for e: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := (z + e.y) * nx + x + e.x; if n < 0 or n >= been.size() or been[n] or not free[n] or far[n] < 0.16: continue
			been[n] = 1; todo.append(n)
		if far[c] > 1.0: continue
		var from := Vector3((x + 0.5) / q, 0, (z + 0.5) / q)
		for k in 40:
			var v := Vector3(cos(k * TAU / 40.0), 0, sin(k * TAU / 40.0)); var go := 0.0
			while go < 4.5:
				go += 0.25; var a := from + v * go; var i := int(a.z * q) * nx + int(a.x * q); if a.x < 0 or a.z < 0 or a.x >= w.data.size[0] or a.z >= w.data.size[1] or not free[i]: break
				if go < 2.9: continue
				var at := a; var g := far[i]; if g < -1.15: continue
				if g < 0.30: at = w.keep(a, 0.38)
				var j := int(at.z * q) * nx + int(at.x * q); if been[j] or not free[j] or far[j] < 0.16: continue
				been[j] = 1; todo.append(j); leaps += 1; var key := "%s > %s" % [w.place_at(from), w.place_at(at)]; if from.distance_to(at) > 3.2 and not links.has(key): links[key] = "%s to %s" % [from.snapped(Vector3.ONE * 0.1), at.snapped(Vector3.ONE * 0.1)]
	var spots := {"landing": Vector3(38, 0, 86), "leaf": Vector3(38, 0, 66), "hearth": Vector3(50, 0, 48.6), "thorn": Vector3(88, 0, 44), "roost": Vector3(19, 0, 40), "lookout": Vector3(34.5, 0, 17), "under": Vector3(19, 0, 65), "flame": Vector3(68.4, 0, 32.4), "stone": Vector3(42.2, 0, 25.4), "gate": Vector3(50, 0, 20.6), "PAST THE THORNS": Vector3(60.2, 0, 68), "PAST THE GATE": Vector3(50, 0, 12)}
	var yes := []; var no := []; for k in spots: (yes if been[int(spots[k].z * q) * nx + int(spots[k].x * q)] else no).append(k)
	print("LOCKS ", "HOLD" if no == ["PAST THE THORNS", "PAST THE GATE"] else "WRONG", " reached ", yes, " not ", no); for k in links: print("LOCKS  ", k, "  ", links[k])
	get_tree().quit()
