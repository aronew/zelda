extends Node
## godot -- --area=viaduct --bot=first|second [--frames=prefix] : plays the viaduct through the real input actions.
## The viaduct in legs, each a route of its own. "downs" counts the times it would have died.
## first: gate to the bell yard. second (--at=99,45 --done=toll,bells): hearth, names, watch, the wind's shrine and the leap.
## third (--gifts=leap --at=79,26): the islets, the keeper, the Bell Warden, the ivy and out. fourth (--gifts=leap --at=34,64): gallery and garden.
## old (--gifts=leap,ember --at=58.5,50), cairn (--at=78.2,75 --done=toll), loft (--at=108,46.5 --done=bells), secret (--gifts=leap), west (--gifts=leap --at=30.5,66.4): what lies off the road.
const FIRST := [["go", 32.0, 80.8], ["lamp", "step"], ["go", 34, 78], ["go", 34, 69], ["go", 37.6, 64.4], ["lamp", "toll"], ["go", 39.5, 66], ["go", 50, 66], ["go", 55, 66], ["until", "toll"], ["go", 64, 66], ["go", 70, 66], ["go", 75, 64.9], ["lamp", "gate"], ["go", 77, 66.4], ["go", 81.5, 66.2], ["go", 96, 66.2], ["go", 101, 66.4], ["go", 106.4, 68.8], ["lamp", "market"], ["go", 105, 65], ["go", 105, 57], ["go", 105, 48.4], ["until", "bells"]]
const SECOND := [["go", 90, 45], ["go", 85.2, 46.8], ["lamp", "hearth"], ["go", 85.4, 42.6], ["go", 81, 40], ["go", 81, 28], ["go", 78.6, 25.2], ["lamp", "names"], ["go", 86, 25.4], ["go", 96, 25.3], ["go", 102.6, 23.4], ["lamp", "watch"], ["go", 108, 25], ["go", 118, 24.9], ["go", 123, 25], ["until", "wind"], ["go", 125, 21], ["go", 125, 14], ["go", 125, 8.5], ["until", "bridge"], ["free"], ["go", 125, 10.4], ["leap", 125, 12.4, 0, 1], ["go", 125, 19]]
const THIRD := [["go", 75.4, 23.6], ["leap", 74.3, 23.2, -1, -0.1], ["leap", 67.2, 22.1, -1, -0.5], ["leap", 60.4, 19.6, -1, 0.42], ["leap", 53.3, 21.8, -1, -0.1], ["go", 46, 20.6], ["go", 42.2, 19.8], ["lamp", "keeper"], ["go", 38, 18.6], ["leap", 31.1, 18.6, -1, 0], ["go", 22, 18.8], ["until", "warden"], ["ember"], ["go", 18.1, 13.0], ["burn", "north"], ["go", 18.1, 11.4], ["go", 18, 6], ["out", 18, 0.5]]
const FOURTH := [["go", 34, 60], ["leap", 34, 57.4, 0, -1], ["go", 34, 50.6], ["until", "heart2"], ["leap", 34, 48.4, 0, -1], ["go", 34.4, 40], ["go", 36.4, 37], ["until", "garden"], ["go", 39.8, 32], ["go", 39.8, 26], ["go", 43, 21.4]]
const OLD := [["go", 58.5, 46.2], ["burn", "watch"], ["go", 58.5, 42], ["go", 58.5, 35.6], ["go", 57.2, 34.5], ["until", "heart_old"], ["go", 59.4, 33.4], ["lamp", "you"]]
const CAIRN := [["go", 78.2, 79], ["lamp", "graves"], ["go", 81.4, 80.8], ["go", 84.6, 81.6], ["go", 90, 81.5], ["until", "heart_cairn"], ["go", 84.6, 81.6]]
const LOFT := [["go", 112.6, 45.4], ["go", 118, 45.2], ["until", "loft"], ["go", 112.6, 45.4]]
const SECRET := [["go", 28.4, 81.4], ["leap", 28.0, 81.4, -1, 0], ["go", 22.2, 81.4], ["until", "heart"], ["go", 23.6, 81.4], ["leap", 24.0, 81.4, 1, 0], ["go", 33, 81]]
const WEST := [["leap", 27.2, 66.4, -1, 0], ["go", 21.6, 66], ["go", 14, 66], ["go", 10.4, 64.6], ["lamp", "door"], ["go", 22, 65.8], ["leap", 23.0, 65.8, 1, 0]]
## the harvest. east: the leaves and both fields to the orchard. north (start with --at=43,37): the mill yard, the hill and its lamp, the road on. isle (--gifts=leap): the heart you saw early
const EAST := [["go", 16, 52], ["go", 9.6, 52.6], ["go", 6.0, 52.4], ["until", "cover_nook"], ["go", 11.6, 52.6], ["go", 16, 49.4], ["go", 16, 41], ["go", 14.6, 36.2], ["go", 24, 36], ["go", 32.4, 36], ["go", 38, 36.4], ["go", 47, 36.8], ["go", 52.6, 38.6], ["go", 58, 38.6], ["go", 64.6, 38.4], ["until", "heart_orchard"]]
const NORTH := [["go", 43, 36.2], ["go", 42.8, 29.6], ["go", 42.8, 22], ["go", 43.2, 16.6], ["until", "yard"], ["go", 50, 13.4], ["go", 57.4, 13.4], ["go", 60.8, 11], ["go", 61.9, 9.4], ["lamp", "hill"], ["go", 61, 7.8], ["out", 61, 2.8]]
const ISLE := [["go", 16, 42], ["go", 16.2, 36], ["go", 15.6, 30], ["leap", 15.5, 29.3, 0, -1], ["go", 15.5, 23.6], ["until", "heart_isle"], ["go", 15.5, 24.4], ["leap", 15.5, 24.9, 0, 1], ["go", 16.2, 31], ["go", 16, 41], ["go", 16, 58], ["out", 16, 61.5]]
var area; var hero: Hero; var clock := 0.0; var cd := 0.0; var n := 0; var plan: Array = []; var shots := ""; var seen := {}; var downs := 0; var falls := 0; var was := 0; var step_t := 0.0; var worst := 9.0; var walk := false; var blasts := 0; var blast_t := 0.0; var began := Time.get_ticks_msec()
func _ready() -> void:
	area = get_parent(); area.set_meta("bot", true); hero = area.hero; plan = FIRST; RenderingServer.render_loop_enabled = false   # undrawn frames; needs --fixed-fps 60, remove if GPU particles are added
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="): shots = a.substr(9)
		if a == "--walk": walk = true
		if a == "--bot=second": plan = SECOND
		if a == "--bot=third": plan = THIRD
		var more := {"fourth": FOURTH, "old": OLD, "cairn": CAIRN, "loft": LOFT, "secret": SECRET, "west": WEST}
		for k in more: if a == "--bot=" + k: plan = more[k]
		if a == "--bot=east": plan = EAST
		if a == "--bot=north": plan = NORTH
		if a == "--bot=isle": plan = ISLE
func steer(v: Vector3) -> void:
	for a in ["left", "right", "up", "down"]: Input.action_release(a)
	v.y = 0
	if v.length() < 0.05: return
	v = v.normalized()
	if absf(v.x) > 0.02: Input.action_press("right" if v.x > 0 else "left", absf(v.x))
	if absf(v.z) > 0.02: Input.action_press("down" if v.z > 0 else "up", absf(v.z))
func snap(tag: String) -> void:
	if shots == "" or seen.has("s" + tag): return
	seen["s" + tag] = 1; RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [shots, tag]); RenderingServer.render_loop_enabled = false
func done(ok: bool) -> void:
	set_physics_process(false); print("AREABOT ", "PASS" if ok else "FAIL", " step=", n, "/", plan.size(), " ", plan[mini(n, plan.size() - 1)], " time=%.1f" % clock, " hp=", hero.hp, " downs=", downs, " falls=", falls, " leaps=", hero.leaps, " cinders=", Game.cinders, " slips=", hero.perfects, " parries=", hero.parries, " turned=", Shot.turned, " at=", hero.global_position, " fight=", area.fight, " left=", area.left, " done=", Game.done.keys(), " near=", get_tree().get_nodes_in_group("beasts").filter(func(x): return x.global_position.distance_to(hero.global_position) < 7.0).map(func(x): return [x.get_script().get_global_name(), x.global_position, x.get("state")]), " state=", hero.state, " warden=", area.warden.seen.keys() if "warden" in area and is_instance_valid(area.warden) else [], " wheat=", Wheat.cut_ever, " pumpkins=", Pumpkins.smashed, " bursts=", Gourd.burst_count, " worst_ground=%.2f" % worst); get_tree().quit(0 if ok else 1)
func next() -> void: n += 1; step_t = 0.0

func fighting(p: Vector3) -> bool:
	for s in get_tree().get_nodes_in_group("shots"):        # embers: face them and raise the shield
		if s.hostile and s.global_position.distance_to(p) < 1.7 and s.vel.dot(p - s.global_position) > 0: Input.action_press("block"); steer((s.global_position - p) * 0.3); seen.shield = 1; snap("shots"); return true
	for r in get_tree().get_nodes_in_group("beasts"):
		if r is Raven and r.state in [Raven.S.AIM, Raven.S.DIVE] and r.danger(p) and randf() < 0.3: hero.press("dodge"); steer(Vector3(-r.way.z, 0, r.way.x)); return true
	var foe: Node3D = null
	for x in get_tree().get_nodes_in_group("beasts"): if not x.dead and not x.get("aloft") and not (x is Bloom and area.ground(x.global_position) < 0.2) and area.clear(p, x.global_position) and (foe == null or p.distance_to(x.global_position) < p.distance_to(foe.global_position)): foe = x
	if foe == null or (foe.global_position.distance_to(p) > 6.0 and area.fight == ""): return false
	var v := foe.global_position - p; v.y = 0; var l := v.length()
	if foe is Warden:
		if foe.state in [Warden.S.WAKE, Warden.S.SLEEP]: steer(Vector3.ZERO); return true
		if foe.t > 0.45: snap("warden_%s" % Warden.S.keys()[foe.state].to_lower())
		if foe.state in [Warden.S.SLAM, Warden.S.STOMP] and p.distance_to(foe.aim) < 2.9: Input.action_release("block"); steer((p - foe.aim).rotated(Vector3.UP, 0.5)); if foe.t > 0.6: hero.press("dodge"); return true
		if foe.state in [Warden.S.SWEEP, Warden.S.TOLL]: Input.action_press("block"); steer(v * 0.2); return true
		Input.action_release("block"); steer(v if l > 2.2 else Vector3.ZERO)
		if l < 2.7 and cd < 0: hero.press("attack"); cd = 0.2
		return true
	if foe is Gourd and shots != "": snap("gourd_%s" % Gourd.S.keys()[foe.state].to_lower()); if foe.state == Gourd.S.ROLL: steer(-v); return true
	if foe is Guard: snap("guard_%s" % Guard.S.keys()[foe.state].to_lower())
	if foe is Guard and (foe.state == Guard.S.THRUST and foe.t < 0.8 or foe.state == Guard.S.BASH and foe.t < 0.55 or foe.state == Guard.S.RUSH): Input.action_press("block"); steer(v * 0.2); return true
	if foe is Straw and foe.state == Straw.S.AIM and foe.t > 0.7: Input.action_press("block"); steer(v * 0.2); snap("aim"); return true
	if foe is Beast and foe.danger(p): Input.action_press("block"); steer(Vector3.ZERO)
	else:
		Input.action_release("block"); steer(v if l > 1.4 else Vector3.ZERO)
		if l < 2.1 and cd < 0: hero.press("attack"); cd = 0.2
	return true

func _physics_process(d: float) -> void:
	if int(clock / 10.0) != int((clock + d) / 10.0): print("T ", int(clock + d), " wall ", (Time.get_ticks_msec() - began) / 1000, " step ", n, " proc ", Performance.get_monitor(Performance.TIME_PROCESS), " phys ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS), " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " beasts ", get_tree().get_nodes_in_group("beasts").size())
	clock += d; cd -= d; step_t += d; var p := hero.global_position
	if hero.state == Hero.S.MOVE: worst = minf(worst, area.ground(p))
	if hero.state == Hero.S.HURT and was != Hero.S.HURT: seen.hurt = seen.get("hurt", 0) + 1
	if hero.state == Hero.S.FALL and was != Hero.S.FALL: falls += 1; snap("fall")
	was = hero.state
	if Gourd.burst_count > blasts: blast_t += d; if blast_t > 0.07: blasts = Gourd.burst_count; blast_t = 0.0; snap("burst")
	if hero.hp <= 3: hero.hp = Game.max_hp; downs += 1
	if clock > 170.0 or Time.get_ticks_msec() - began > 60000 or step_t > 75.0: done(false); return
	if hero.state in [Hero.S.LEAP, Hero.S.FALL]:
		if hero.state == Hero.S.LEAP and hero.air > 0.35: snap("leap%d" % hero.leaps)
		return
	if fighting(p): return
	Input.action_release("block"); var s: Array = plan[n]
	match s[0]:
		"go":
			var g := Vector3(s[1], 0, s[2]) - p
			if int(clock * 2.0) != int((clock - d) * 2.0):      # twice a second: am I getting anywhere?
				if p.distance_to(seen.get("spot", Vector3.INF)) < 0.25: seen.round = clock + 0.9; seen.side = -seen.get("side", 1.0)
				seen.spot = p
			steer(g.rotated(Vector3.UP, 1.75 * seen.side) if seen.get("round", 0.0) > clock else g)
			if g.length() < 0.3: if walk: snap("go%d" % n)
			if g.length() < 0.3: next()
		"leap":
			var g := Vector3(s[1], 0, s[2]) - p; g.y = 0; var before: int = seen.get("leapt%d" % n, -1)
			if before >= 0 and hero.leaps > before:
				next()
				if n >= plan.size(): done(true)
				return
			if g.length() > 0.25 and step_t < 6.0: steer(g)
			else: seen["leapt%d" % n] = hero.leaps; steer(Vector3(s[3], 0, s[4])); hero.press("dodge")
		"until":
			steer(Vector3.ZERO)
			if Game.done.has(s[1]): print("BEAT ", s[1], " at %.1f s, hits " % clock, seen.get("hurt", 0)); next()
			elif s[1] == "warden" and area.fight == "": steer(Vector3(18, 0, 18.5) - p)
			elif s[1] == "heart_orchard": steer(Vector3(66.6, 0, 36.8) - p)
			elif s[1] == "heart_isle": steer(Vector3(15.5, 0, 22.6) - p)
			elif area.M.has(s[1]) and s[1].begins_with("heart"): steer(area.flat(area.M[s[1]]) - p)
			elif s[1] == "loft": steer(area.flat(area.M.loft_gift) - p)
		"free":
			steer(Vector3.ZERO); snap("gift")
			if not hero.frozen: next()
		"ember":
			steer(Vector3.ZERO)
			for t in area.things: if t.kind == "ember": snap("ember"); steer(t.at - p)
			if Game.ember: next()
		"lamp":
			steer(Vector3.ZERO)
			if Game.done.has("lamp_" + s[1]):
				if hero.lantern_up: hero.lantern_up = false
				if step_t > 2.8: snap("lamp_" + s[1]); next()
			elif step_t > 0.3 and not hero.lantern_up: hero.press("lantern"); step_t = 0.0
		"burn":
			if Game.done.has("burnt_" + s[1]):
				steer(Vector3.ZERO)
				if step_t > 0.9: snap("burn")
				if step_t > 2.6: next()
			elif step_t > 0.1 and hero.facing.z < -0.5: hero.press("attack"); step_t = 0.11
			else: steer(Vector3(0, 0, -1))
		"out":
			steer(Vector3(s[1], 0, s[2]) - p)
			if area.leaving: done(true)
		"end":
			if area.leaving: done(true)
	if n >= plan.size(): done(true)
