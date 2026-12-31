extends "res://scripts/first/dev_small.gd"
## Test players for Lowlight.
## --play=whole   plays all of it for real, every fight, secret and errand, and says what happened (add --as=sharp|fair|walk, --from=step)
## --play=locks   tries every dash from every edge: what can be reached before, with and after the fire, and does a closed ring leak?
## --play=tour --spots=x,z[,dist[,lookx,lookz]];... --pics=prefix   pictures of places as they stand (add --done=group_yard,... for lit ones)
var star := AStarGrid2D.new()
var road_: Array[Vector2i] = []
var road_t := 0.0
var road_to_ := Vector3.INF
var step_ := 0
var deaths := 0
var last_hp := 3
var stuck_t := 0.0
var stuck_at := Vector3.ZERO
var log_: Array[String] = []
var open_ := -1                   # how many ways were open when the floor was last looked at
## What a good round trip looks like. "burn" is a dash from one side of the thorns to the other.
const PLAN := [["clear", "landing"], ["ring", "leaf"], ["find", "raven0"], ["go", Vector3(124.4, 0, 73.4)], ["pic", "thorns"], ["go", Vector3(88, 0, 93)], ["clear", "ravens"], ["find", "raven1"], ["clear", "glove"], ["find", "glove"], ["go", Vector3(24.5, 0, 94)], ["wait", 1.5], ["pic", "hearth"], ["find", "flame1"],
	["find", "candle"], ["go", Vector3(28, 0, 52)], ["clear", "nest"], ["find", "raven2"], ["clear", "east"], ["go", Vector3(90.6, 0, 37.6)], ["wait", 6.0], ["clear", "yard"], ["go", Vector3(125, 0, 52)], ["ring", "fire"], ["wait", 3.0], ["go", Vector3(117.2, 0, 21.4)], ["fire"], ["wait", 0.5],
	["burn", "first", Vector3(129.7, 0, 13.6), Vector3(0, 0, 1)], ["burn", "yard", Vector3(151.6, 0, 35.1), Vector3(1, 0, 0)], ["clear", "nook"], ["burn", "out", Vector3(171.2, 0, 40.7), Vector3(1, 0, 0)], ["go", Vector3(190.0, 0, 41.4)], ["wait", 1.0],
	["burn", "home", Vector3(124.7, 0, 62.6), Vector3(0, 0, 1)], ["burn", "pocket0", Vector3(147.0, 0, 91.3), Vector3(1, 0, 0)], ["find", "mirror"], ["find", "flame0"], ["go", Vector3(26.4, 0, 92)], ["wait", 1.0], ["pic", "home"], ["burn", "pocket1", Vector3(19.5, 0, 82.8), Vector3(0, 0, -1)], ["find", "cup"], ["burn", "pocket2", Vector3(46.2, 0, 37.2), Vector3(0, 0, -1)], ["find", "flame2"]]

func _ready() -> void:
	super(); var as_ := "fair"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="): as_ = a.substr(5)
		elif a.begins_with("--from="): step_ = int(a.substr(7))         # start further along the plan (with --done= and --at=)
	if "--clean" in OS.get_cmdline_user_args(): w.hud.visible = false
	if "--keep" in OS.get_cmdline_user_args(): Game.saving = true
	print("LOW starts at %s with %d flames, done %d, floor seen %s" % [me.global_position.snapped(Vector3.ONE * 0.1), me.hp, Game.done.size(), Game.seen.has("lowlight")])
	last_hp = me.hp
	if kind == "tour": tour(); return
	if kind == "locks": locks(); return
	kind = as_; star.region = Rect2i(0, 0, int(w.data.size[0]) * 2, int(w.data.size[1]) * 2); star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; star.update(); await get_tree().physics_frame
	look_over(Rect2(0, 0, 999, 999))
	me.hp_changed.connect(func(h: int) -> void:
		if h < last_hp: note("hurt by %s, %d left, in %s" % [w.blame(), h, w.where])
		if h == 0: deaths += 1
		last_hp = h)

## Which half units can be stood on. Jars do not count: you walk through them, in a manner of speaking.
func look_over(r: Rect2) -> void:
	for b: Variant in w.jars.body: if b: b.collision_layer = 0
	for x in range(maxi(0, int(r.position.x * 2)), mini(star.region.size.x, int(r.end.x * 2))): for z in range(maxi(0, int(r.position.y * 2)), mini(star.region.size.y, int(r.end.y * 2))): var p := Vector3(x * 0.5 + 0.25, 0, z * 0.5 + 0.25); star.set_point_solid(Vector2i(x, z), w.ground(p) < 0.45 or not w.empty(p))
	for b: Variant in w.jars.body: if b: b.collision_layer = 1
func look_again(burnt: bool) -> void:
	if not burnt: look_over(Rect2(0, 0, 999, 999)); return
	for t: Thorns in w.walls: if t.gone: look_over(Rect2(t.position.x - 7.0, t.position.z - 7.0, 14, 14))
	look_over(Rect2(w.hedge.spots[3][0].x - 9.0, w.hedge.spots[3][0].z - 6.0, 18, 12))
func ways_open() -> int: return w.walls.filter(func(t: Thorns) -> bool: return t.gone).size() + 10 * int(w.hedge.to < 0.5) + 100 * int(w.ring_on() != null)
func note(s: String) -> void: log_.append("%5.1f %s" % [T, s])
func inward(p: Vector3) -> Vector3:
	var best := Vector3.ZERO; var l := INF
	for c: Vector2 in [Vector2(139, 94), Vector2(111, 93), Vector2(110, 78), Vector2(57, 97), Vector2(56, 108), Vector2(26, 95), Vector2(38, 76), Vector2(28, 52), Vector2(24, 35), Vector2(66, 50), Vector2(97, 36), Vector2(115, 36), Vector2(125, 50), Vector2(142, 34), Vector2(165, 36), Vector2(190, 41)]: var q := Vector3(c.x, 0, c.y); if q.distance_to(p) < l: l = q.distance_to(p); best = q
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
	var i := 0; for k in road_.size(): if spot_(road_[k]).distance_to(p) < spot_(road_[i]).distance_to(p): i = k
	while i < road_.size() - 1 and spot_(road_[i]).distance_to(p) < 0.75: i += 1
	var aim_ := to if road_.size() < 2 or i >= road_.size() - 1 else spot_(road_[i])
	if me.mode == Kindler.M.RUN: me.bot_move = (aim_ - p).normalized()
	if p.distance_to(stuck_at) > 0.6: stuck_at = p; stuck_t = 0.0
	if stuck_t > 0.5 and stuck_t < 0.5 + d * 1.5: me.press_dash()           # jars in the way: right through them
	stuck_t += d; if stuck_t > 5.0: stuck_t = 0.0; note("STUCK at %s going to %s" % [p.snapped(Vector3.ONE * 0.1), to]); print("LOW STUCK ", p, " to ", to)
	return false

func _physics_process(d: float) -> void:
	if kind == "tour" or kind == "locks" or star.region.size.x == 0: return
	T += d; me.bot_fire = false; var p := me.global_position; watch_small()
	var away: bool = w.look != Vector3.INF
	if away and not seen.get("away", false) and pics != "": seen.shown = seen.get("shown", 0) + 1; for k: float in [0.9, 1.7, 2.7, 3.7, 4.7, 5.7]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("show%d_%02d" % [seen.shown, roundi(k * 10)]))
	seen.away = away
	if w.fighting != seen.get("fight", false): seen.fight = w.fighting; note("%s in %s at %s" % ["fight" if w.fighting else "quiet", w.where, p.snapped(Vector3.ONE)])
	var ways := ways_open(); if ways != open_: open_ = ways; get_tree().create_timer(1.8 if ways >= 10 else 0.2, false).timeout.connect(look_again.bind(ways >= 10)); note("ways open: %d" % ways)
	if w.fighting and not seen.has("f" + w.where) and pics != "": seen["f" + w.where] = true; for k: float in [1.2, 2.2, 3.2]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fight_%s%d" % [w.where, int(k)]))
	var r := w.ring_on() as Ring; if r and not seen.has("ring" + r.d.id + str(r.wave)) and pics != "": seen["ring" + r.d.id + str(r.wave)] = true; for k: float in [0.15, 0.5, 0.9, 1.4]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("ring_%s%d_%02d" % [r.d.id, r.wave, int(k * 10)]))
	if "--frail" in OS.get_cmdline_user_args() and w.fighting and not seen.has("frail" + w.where): seen["frail" + w.where] = true; me.hp = 1; me.guard = 0.0; note("frail in %s, ring %s" % [w.where, w.ring_on() != null])
	if w.over != seen.get("fell", false): seen.fell = w.over; note("%s at %s, ring %s, branches %s, awake %d" % ["down" if w.over else "up again", p.snapped(Vector3.ONE), w.ring_on() != null, w.rings.map(func(q: Ring) -> String: return "%s:%d" % [q.d.id, q.state]), w.pack.filter(func(q: Small) -> bool: return q.up()).size()])
	if w.over and not seen.has("over") and pics != "": seen.over = true; for k: float in [0.5, 1.1, 2.6]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("fell%d" % int(k * 10)))
	if w.hud.has_gift() and w.hud.gift_t > 1.2 and not seen.has("gift" + w.hud.gift[0]): seen["gift" + w.hud.gift[0]] = true; note("holds %s" % w.hud.gift[0]); pic("gift_" + (w.hud.gift[0] as String).replace(" ", "_").replace("'", ""))
	for f in w.friends: if f.state == Friend.S.DIVE and not seen.has("dive"): seen.dive = true; get_tree().create_timer(0.22, true, true).timeout.connect(pic.bind("dive")); get_tree().create_timer(0.36, true, true).timeout.connect(pic.bind("dived"))
	if T > limit or step_ >= PLAN.size(): finish_(); return
	if w.over or me.frozen or w.look != Vector3.INF: me.bot_move = Vector3.ZERO; return
	var foe: Creature = w.nearest(p, 16.0)
	if foe: engage(foe, d); seen.since = maxf(seen.get("since", 0.0), T - 30.0); return
	me.bot_aim = me.facing; var s: Array = PLAN[step_]; var ok := false
	match s[0]:
		"go": ok = walk_to(s[1], d)
		"pic": pic(s[1]); ok = true
		"wait": me.bot_move = Vector3.ZERO; seen.wait = seen.get("wait", 0.0) + d; if seen.wait > s[1]: ok = true; seen.wait = 0.0
		"clear":
			var left: Array = w.alive().filter(func(o: Small) -> bool: return o.group < w.M.groups.size() and w.M.groups[o.group].id == s[1])
			if not left.is_empty(): walk_to(left[0].global_position, d, 1.6)
			elif Game.done.has("group_" + s[1]): ok = true; note("cleared %s with %d flames" % [s[1], me.hp])
		"ring":
			if Game.done.has("arena_" + s[1]): ok = true; note("ring %s won with %d flames" % [s[1], me.hp])
			else: for q in w.rings: if q.d.id == s[1]: walk_to(q.mid, d, 1.2)
		"find":
			if Game.done.has("took_" + s[1]): ok = true
			else: for q in w.M.finds: if q.id == s[1]: walk_to(w.flat(q.at), d, 0.6)
		"fire": if Game.done.has("took_fire"): ok = true; note("can burn thorns now")
		else: walk_to(w.flat(w.M.fire) + Vector3(0, 0, 1.4), d, 0.3)
		"burn":
			if Game.done.has("burnt_" + s[1]):
				ok = me.mode == Kindler.M.RUN
				if ok: note("burnt " + s[1])
			elif me.mode == Kindler.M.RUN and walk_to(s[2], d, 0.6): me.bot_move = s[3]; me.press_dash(); if pics != "" and not seen.has("b" + s[1]): seen["b" + s[1]] = true; for k: float in [0.12, 0.25, 0.45, 0.8, 1.3]: get_tree().create_timer(k, true, true).timeout.connect(pic.bind("burn_%s%02d" % [s[1], int(k * 100)]))
			elif me.mode == Kindler.M.DASH: me.bot_move = s[3]
	if fmod(T, 5.0) < d and "--talk" in OS.get_cmdline_user_args(): note("%s at %s frozen %s look %s road %d" % [s, p.snapped(Vector3.ONE * 0.1), me.frozen, w.look, road_.size()])
	if ok: step_ += 1; seen.wait = 0.0; stuck_t = 0.0; seen.since = T
	if T - seen.get("since", 0.0) > 60.0: note("GIVES UP on %s at %s: fighting %s, awake %s" % [s, p.snapped(Vector3.ONE * 0.1), w.fighting, w.alive().filter(func(o: Small) -> bool: return not o.asleep or o.delay > 0.0).map(func(o: Small) -> Array: return [o.named(), o.group, o.global_position.snapped(Vector3.ONE * 0.1)])]); finish_()

func finish_() -> void:
	var dead_: Array = w.lamps.filter(func(l: Postlamp) -> bool: return not l.lit).map(func(l: Postlamp) -> String: return l.d.id); var n: Array = w.found_of(); var good: bool = step_ >= PLAN.size() and n[0] == n[1] and w.walls.all(func(t: Thorns) -> bool: return t.gone) and Game.done.has("ended") and Game.done.has("hearth_home")
	for l in log_: print("LOW ", l)
	print("LOW %s as=%s time=%.0f step=%d/%d deaths=%d found=%d/%d dark=%s flames=%d ravens=%d jars=%d hits=%d by=%s swings=%d cuts=%d falls=%d, %.1f ms per second of play" % ["WHOLE" if good else "NOT WHOLE", kind, T, step_, PLAN.size(), deaths, n[0], n[1], dead_, me.flames, w.friends.size(), w.jars.broken, me.stats.hits, me.stats.by, me.stats.swings, me.stats.cuts, me.stats.falls, (Time.get_ticks_msec() - from_t) / T]); get_tree().quit()

func tour() -> void:
	w.still = true; w.hud.fade.color.a = 0.0; w.hud.visible = "--clean" not in OS.get_cmdline_user_args(); me.frozen = true; var spots := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--spots="): spots = a.substr(8)
	await get_tree().create_timer(0.1).timeout; if w.hud.big: w.hud.big.visible = false; w.hud.small.visible = false
	var i := 0
	for v in spots.split(";"):
		var n := v.split(","); var p := Vector3(float(n[0]), 0, float(n[1])); me.global_position = p; me.firm = p; w.focus = p; w.where = w.place_at(p); w.calm = float(n[2]) if n.size() > 2 else 19.0; w.dist = w.calm
		for q in w.bright: w.bright[q] = w.brightness(q)
		for l in w.lamps: l.d["show"] = l.lit and l.position.distance_to(p) < 5.0 and l.d.has("say")
		if n.size() > 4: w.look = Vector3(float(n[3]), 0, float(n[4])); w.look_dist = w.calm; w.focus = w.look
		for k in 45: w.track(0.03); await get_tree().process_frame
		only = ""; shots.clear(); await pic("tour%d" % i); i += 1; w.look = Vector3.INF
	if "--cpu" in OS.get_cmdline_user_args():        # what costs time: stop one kind of thing after the other
		var every := {"nothing": [], "small": w.pack, "walls": w.walls, "jars": [w.jars], "litter": get_tree().get_nodes_in_group("litter"), "fore": [w.fore], "birds": get_tree().get_nodes_in_group("birds"), "lamps": w.lamps, "finds": w.finds, "friends": w.friends, "hero": [w.me], "hud": [w.hud], "air": [Air, Fx, Sfx], "bodies": [], "nothing again": []}
		for k: String in every:
			for q in every[k]: q.process_mode = Node.PROCESS_MODE_DISABLED
			for n in 20: await get_tree().process_frame
			var t0 := Time.get_ticks_usec(); var pr := 0.0; var ph := 0.0
			for n in 240: await get_tree().process_frame; pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			print("LOW cpu without %-14s %5.2f ms a frame (process %.2f physics %.2f) of %d" % [k, (Time.get_ticks_usec() - t0) / 240000.0, pr / 0.24, ph / 0.24, every[k].size()])
			for q in every[k]: q.process_mode = Node.PROCESS_MODE_INHERIT
		get_tree().quit(); return
	if "--count" in OS.get_cmdline_user_args():      # what costs what: hide one kind of thing after the other
		RenderingServer.render_loop_enabled = true; var kinds := {"nothing": [], "ground": [w.room], "jars": [w.jars], "small": w.pack, "walls": w.walls, "litter": [w.litter], "fore": [w.fore], "birds": get_tree().get_nodes_in_group("birds"), "lamps": w.lamps, "ivy": w.get_children().filter(func(q: Node) -> bool: return q is MultiMeshInstance3D and q.multimesh and q.multimesh.use_colors), "finds": w.finds, "hero": [w.me]}
		for k: String in kinds:
			for q in kinds[k]: q.visible = false
			for n in 4: await RenderingServer.frame_post_draw
			print("DRAW without %s: calls %d triangles %dk" % [k, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			for q in kinds[k]: q.visible = true
	if "--sheet" in OS.get_cmdline_user_args(): w.hud.open_sheet(); await pic("tour_sheet")
	get_tree().quit()

## Floods the floor from one spot: on foot, and by every dash there is, by the same rules as Kindler.land().
const Q := 3.0
var leaks := {}
func flood(s0: Vector3) -> PackedByteArray:
	var nx := int(w.data.size[0] * Q); var nz := int(w.data.size[1] * Q); var free_ := PackedByteArray(); free_.resize(nx * nz); var far := PackedFloat32Array(); far.resize(nx * nz)
	for z in nz: for x in nx: var p := Vector3((x + 0.5) / Q, 0, (z + 0.5) / Q); var g: float = w.ground(p); far[z * nx + x] = g; free_[z * nx + x] = 0 if g > -4.0 and not w.empty(p) else 1
	var been := PackedByteArray(); been.resize(nx * nz); var todo: Array[int] = [int(s0.z * Q) * nx + int(s0.x * Q)]; been[todo[0]] = 1
	while not todo.is_empty():
		var c: int = todo.pop_back(); var x := c % nx; var z := c / nx
		for e: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := (z + e.y) * nx + x + e.x; if n < 0 or n >= been.size() or been[n] or not free_[n] or far[n] < 0.16: continue
			been[n] = 1; todo.append(n)
		if far[c] > 1.0: continue
		var from := Vector3((x + 0.5) / Q, 0, (z + 0.5) / Q)
		for k in 40:
			var v := Vector3(cos(k * TAU / 40.0), 0, sin(k * TAU / 40.0)); var go := 0.0
			while go < 4.5:
				go += 0.25; var a := from + v * go; if a.x < 0 or a.z < 0 or a.x >= w.data.size[0] or a.z >= w.data.size[1]: break
				var i := int(a.z * Q) * nx + int(a.x * Q); if not free_[i]: break
				if go < 2.9: continue
				var at := a; var g := far[i]; if g < -1.15: continue
				if g < 0.30: at = w.keep(a, 0.38)
				var j := int(at.z * Q) * nx + int(at.x * Q); if been[j] or not free_[j] or far[j] < 0.16: continue
				been[j] = 1; todo.append(j); if from.distance_to(at) > 3.0: for t in w.walls: if not t.gone and t.body.collision_layer > 0 and minf(t.away(from), t.away(at)) < 9.0 and (t.d.way == "x" and (from.x - t.position.x) * (at.x - t.position.x) < 0.0 or t.d.way == "z" and (from.z - t.position.z) * (at.z - t.position.z) < 0.0) and not leaks.has(t.d.id): leaks[t.d.id] = "%s > %s" % [from.snapped(Vector3.ONE * 0.1), at.snapped(Vector3.ONE * 0.1)]
	return been
func locks() -> void:
	await get_tree().physics_frame; for i in w.jars.at.size(): w.jars.smash(i, Vector3.ZERO)
	var nx := int(w.data.size[0] * Q); var spots := {"landing": Vector3(137, 0, 104), "leaf": Vector3(111, 0, 93), "upper": Vector3(110, 0, 79.4), "hearth": Vector3(24, 0, 93), "glove": Vector3(56.5, 0, 110.6), "raven1": Vector3(63.6, 0, 86.0), "flame0": Vector3(90.5, 0, 98.4), "flame1": Vector3(30.5, 0, 103.6), "candle": Vector3(32.6, 0, 64), "nest": Vector3(24, 0, 35), "raven2": Vector3(33, 0, 35.8), "east": Vector3(66, 0, 51), "saw": Vector3(97, 0, 36), "yard": Vector3(115, 0, 36), "south": Vector3(125, 0, 52), "ring": Vector3(142, 0, 34), "FIRE": Vector3(122, 0, 9), "BEYOND FIRST": Vector3(129.7, 0, 20.6), "NOOK": Vector3(165, 0, 36), "GRAVES": Vector3(190, 0, 41), "MIRROR": Vector3(157, 0, 91), "CUP": Vector3(19.6, 0, 73.6), "FLAME2": Vector3(46.2, 0, 27.4)}
	var want_ := [["FIRE", "NOOK", "GRAVES", "MIRROR", "CUP", "FLAME2"], ["NOOK", "GRAVES", "MIRROR", "CUP", "FLAME2"], []]; var all := true
	for k in 3:
		if "--rings" in OS.get_cmdline_user_args(): break
		if k == 1: w.hedge.stand(false, 0.0)
		if k == 2: for t in w.walls: t.body.collision_layer = 0
		await get_tree().physics_frame; await get_tree().physics_frame; var been := flood(Vector3(137, 0, 104)); var no := spots.keys().filter(func(n: String) -> bool: return not been[int(spots[n].z * Q) * nx + int(spots[n].x * Q)]); var ok: bool = no == want_[k]; print("LOCKS leaps past thorns ", leaks); all = all and ok; print("LOCKS %s %s: not reached %s" % [["before the fire", "at the fire", "with it"][k], "ok" if ok else "WRONG", no])
	for r in w.rings:
		if "--walls" in OS.get_cmdline_user_args(): break
		r.hedge.stand(true, 0.0); await get_tree().physics_frame; await get_tree().physics_frame; var been := flood(r.mid); var out := 0; var ex := Vector3.ZERO
		for i in been.size(): if been[i]: var p := Vector3((i % nx + 0.5) / Q, 0, (i / nx + 0.5) / Q); if r.share(p) > 1.12: out += 1; if ex == Vector3.ZERO or p.distance_to(r.mid) < ex.distance_to(r.mid): ex = p
		r.hedge.stand(false, 0.0); all = all and out == 0; print("LOCKS ring %s %s%s" % [r.d.id, "closed" if out == 0 else "LEAKS", "" if out == 0 else " %d cells, e.g. %s" % [out, ex.snapped(Vector3.ONE * 0.1)]])
	print("LOCKS ", "HOLD" if all else "WRONG"); get_tree().quit()
