extends Node
## godot -- --area=viaduct --bot=first|second [--frames=prefix] : plays the viaduct through the real input actions.
## first: gate to gallery. second: back over the gaps, the guardian, the ivy, the way out. "downs" counts the times it would have died.
const FIRST := [["go", 34, 36], ["go", 34, 27], ["go", 39.5, 24], ["go", 50, 24], ["go", 55, 24], ["until", "sealed"], ["go", 58.5, 20], ["go", 58.5, 14], ["go", 58.5, 7.6], ["until", "bridge"], ["free"], ["leap", 58.5, 9.95, 0, 1], ["leap", 58.5, 16.0, 0, -1], ["go", 55.2, 7], ["leap", 54.0, 7, -1, 0], ["go", 45, 7.4], ["leap", 44.4, 7.4, -1, 0], ["go", 34, 8.2], ["until", "heart2"]]
## the secret court, from the terrace and back
const THIRD := [["go", 28.4, 39.4], ["leap", 28.0, 39.4, -1, 0], ["go", 22.2, 39.4], ["until", "heart"], ["go", 23.6, 39.4], ["leap", 24.0, 39.4, 1, 0], ["go", 33, 39]]
const SECOND := [["go", 34, 10.8], ["leap", 34, 11.4, 0, 1], ["go", 34, 20], ["go", 28.4, 23.6], ["leap", 27.2, 24, -1, 0], ["go", 21.4, 24.6], ["go", 14, 24], ["until", "warden"], ["ember"], ["go", 10.3, 18.2], ["burn"], ["go", 10.3, 16.5], ["go", 10.3, 13], ["end"]]
## the harvest: the leaves and both fields to the orchard; the mill yard (start with --at=41.4,46.4) and out at the top
const EAST := [["go", 16, 52], ["go", 9.6, 52.6], ["go", 6.0, 52.4], ["until", "cover_nook"], ["go", 11.6, 52.6], ["go", 16, 49.4], ["go", 16, 41], ["go", 14.6, 36.2], ["go", 24, 36], ["go", 32.4, 36], ["go", 38, 36.4], ["go", 47, 36.8], ["go", 52.6, 38.6], ["go", 58, 38.6], ["go", 64.6, 38.4], ["until", "heart_orchard"]]
const NORTH := [["go", 43, 36.2], ["go", 42.8, 29.6], ["go", 42.8, 22], ["go", 43.2, 16.6], ["until", "yard"], ["go", 50, 13.8], ["go", 57.4, 13.4], ["go", 60.8, 11], ["go", 61, 5], ["out", 61, 2]]
var area; var hero: Hero; var clock := 0.0; var cd := 0.0; var n := 0; var plan: Array = []; var shots := ""; var seen := {}; var downs := 0; var falls := 0; var was := 0; var step_t := 0.0; var worst := 9.0; var walk := false; var blasts := 0; var blast_t := 0.0; var began := Time.get_ticks_msec()
func _ready() -> void:
	area = get_parent(); area.set_meta("bot", true); hero = area.hero; plan = FIRST; RenderingServer.render_loop_enabled = false   # undrawn frames; needs --fixed-fps 60, remove if GPU particles are added
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="): shots = a.substr(9)
		if a == "--walk": walk = true
		if a == "--bot=second": plan = SECOND
		if a == "--bot=third": plan = THIRD
		if a == "--bot=east": plan = EAST
		if a == "--bot=north": plan = NORTH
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
	set_physics_process(false); print("AREABOT ", "PASS" if ok else "FAIL", " step=", n, "/", plan.size(), " ", plan[mini(n, plan.size() - 1)], " time=%.1f" % clock, " hp=", hero.hp, " downs=", downs, " falls=", falls, " leaps=", hero.leaps, " turned=", Shot.turned, " at=", hero.global_position, " fight=", area.fight, " left=", area.left, " done=", Game.done.keys(), " warden=", area.warden.seen.keys() if "warden" in area and is_instance_valid(area.warden) else [], " wheat=", Wheat.cut_ever, " pumpkins=", Pumpkins.smashed, " bursts=", Gourd.burst_count, " worst_ground=%.2f" % worst); get_tree().quit(0 if ok else 1)
func next() -> void: n += 1; step_t = 0.0

func fighting(p: Vector3) -> bool:
	for s in get_tree().get_nodes_in_group("shots"):        # embers: face them and raise the shield
		if s.hostile and s.global_position.distance_to(p) < 1.7 and s.vel.dot(p - s.global_position) > 0: Input.action_press("block"); steer((s.global_position - p) * 0.3); seen.shield = 1; snap("shots"); return true
	var foe: Node3D = null
	for x in get_tree().get_nodes_in_group("beasts"): if not x.dead and area.clear(p, x.global_position) and (foe == null or p.distance_to(x.global_position) < p.distance_to(foe.global_position)): foe = x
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
	if foe is Straw and foe.state == Straw.S.AIM and foe.t > 0.7: Input.action_press("block"); steer(v * 0.2); snap("aim"); return true
	if foe is Beast and (foe.state == Beast.S.LUNGE or foe.state == Beast.S.TELL and foe.t > 0.42) and l < 4.0: Input.action_press("block"); steer(Vector3.ZERO)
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
			var g := Vector3(s[1], 0, s[2]) - p; steer(g)
			if g.length() < 0.3: if walk: snap("go%d" % n)
			if g.length() < 0.3: next()
		"leap":
			var g := Vector3(s[1], 0, s[2]) - p; g.y = 0; var before: int = seen.get("leapt%d" % n, -1)
			if before >= 0 and hero.leaps > before: next(); return
			if g.length() > 0.25 and step_t < 6.0: steer(g)
			else: seen["leapt%d" % n] = hero.leaps; steer(Vector3(s[3], 0, s[4])); hero.press("dodge")
		"until":
			steer(Vector3.ZERO)
			if Game.done.has(s[1]): print("BEAT ", s[1], " at %.1f s, hits " % clock, seen.get("hurt", 0)); next()
			elif s[1] == "warden" and area.fight == "": steer(Vector3(10, 0, 23.6) - p)
			elif s[1] == "heart_orchard": steer(Vector3(66.6, 0, 36.8) - p)
			elif s[1] == "heart2": steer(Vector3(34, 0, 8.2) - p)
		"free":
			steer(Vector3.ZERO); snap("gift")
			if not hero.frozen: next()
		"ember":
			steer(Vector3.ZERO)
			for t in area.things: if t.kind == "ember": snap("ember"); steer(t.at - p)
			if Game.ember: next()
		"burn":
			if Game.done.has("burnt"):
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
