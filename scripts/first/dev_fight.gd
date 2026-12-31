extends Node
## A test player. --play=still|walk|fair|sharp, --fights=n, --pics=prefix (needs a window), --seed=n, --limit=seconds.
## still stands there, walk goes at it and never dashes, fair sees late and is clumsy, sharp dashes into things and uses the room.
var w: Node3D                    # First or Lowlight
var me: Hunter
var it: Hart
var kind := "fair"
var fights := 1
var limit := 90.0
var pics := ""
var only := ""
var T := 0.0
var side := 1.0
var think := 0.0
var move := Vector3.ZERO
var seen := {}
var shots := {}
var done := 0
var drawing := 0
var wobble := 0.0                # a hand is never quite on the mark
var wob_to := 0.0
var wob_t := 0.0
var from_t := 0

func _ready() -> void:
	w = Fx.world; me = w.me; it = w.get("it"); me.bot = self; w.quiet = true; Air.on = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--play="): kind = a.substr(7)
		if a.begins_with("--fights="): fights = int(a.substr(9))
		if a.begins_with("--limit="): limit = float(a.substr(8))
		if a.begins_with("--pics="): pics = a.substr(7)
		if a.begins_with("--only="): only = a.substr(7)
		if a.begins_with("--seed="): seed(int(a.substr(7)))
	if pics != "": RenderingServer.render_loop_enabled = false      # only the frames that are kept are drawn; needs --fixed-fps, and no GPU particles in the game
	process_physics_priority = -10; from_t = Time.get_ticks_msec()

func inward(p: Vector3) -> Vector3: var v := Vector3(18.5, 0, 18.0) - p; return v.normalized()
func pic(n: String, who: Node3D = null) -> void:
	if pics == "" or only != "" and not Array(only.split(",")).any(func(k: String) -> bool: return n.begins_with(k)): return
	shots[n] = shots.get(n, 0) + 1
	if shots[n] > 2: return
	var name_ := "%s_%s_%d.png" % [pics, n, shots[n]]; drawing += 1; RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(name_); drawing -= 1; if is_instance_valid(who): print("AT %s %s" % [name_, get_viewport().get_camera_3d().unproject_position(who.global_position + Vector3.UP).round()])
	print("DRAW %s calls %d triangles %dk" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	if drawing == 0: RenderingServer.render_loop_enabled = false
var was := -1; var was_me := -1

func _physics_process(d: float) -> void:
	T += d; var p := me.global_position; var v := it.global_position - p; v.y = 0; var l := v.length(); me.bot_hold = false; me.bot_mend = false; wob_t -= d; tap_t -= d; wobble = lerpf(wobble, wob_to, 1.0 - exp(-6.0 * d))
	if wob_t < 0.0: wob_t = randf_range(0.2, 0.6); wob_to = randfn(0.0, {"sharp": 2.5, "fair": 6.5, "walk": 6.5}.get(kind, 0.0))
	me.bot_aim = v.rotated(Vector3.UP, deg_to_rad(wobble)) if it.stands() else me.aim
	if T > limit * fights: print("FIGHTBOT timeout ", kind, " state ", Hart.S.keys()[it.state], " me ", p.snapped(Vector3.ONE * 0.1), " it ", it.global_position.snapped(Vector3.ONE * 0.1), " hp ", it.hp); get_tree().quit(); return
	watch(d)
	if w.over:
		me.bot_move = Vector3.ZERO
		if w.hud.ending > 0 and w.hud.end_a > 0.9:
			done += 1
			if done >= fights: print("FIGHTBOT done %s wins %d of %d, %.1f ms per second of play" % [kind, w.wins, fights, (Time.get_ticks_msec() - from_t) / T]); get_tree().quit()
			else: w.again()
		return
	if p.z > 26.2:                       # over the first gap
		if me.mode == Hunter.M.RUN: me.bot_move = (Vector3(20.6, 0, 27.6) - p).normalized() if p.z > 28.9 else Vector3(-0.1, 0, -1)
		if p.z < 29.0 and me.mode == Hunter.M.RUN: me.press_dash()
		if T > 1.0 and not seen.has("start"): seen.start = true; pic("start")
		return
	if it.state == Hart.S.SLEEP:
		me.bot_move = Vector3.ZERO; if l < 8.0: pic("asleep")
		if l > 2.0: for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]: var q := v.normalized().rotated(Vector3.UP, a); if w.ground(p + q * 0.9) > 0.4 and w.empty(p + q * 0.8): me.bot_move = q; return
		return
	if it.state == Hart.S.WAKE: me.bot_move = -v.normalized() if l < 5.0 and w.ground(p - v.normalized() * 1.5) > 0.5 else Vector3.ZERO; return
	if kind == "still": me.bot_move = Vector3.ZERO; return
	press_on(v, l - it.girth, d)
	if kind == "walk": return
	dodge(v, l)

## In when it is open or resting, back out when it winds up; a tired hand does not tap on the beat.
var tap_t := 0.0
func tap(l: float) -> void:
	if tap_t > 0.0 or l > 2.2: return
	tap_t = {"sharp": randf_range(0.17, 0.22), "fair": randf_range(0.22, 0.40)}.get(kind, randf_range(0.26, 0.50)); me.press_blow()
func press_on(v: Vector3, l: float, d: float) -> void:
	var calm_: bool = it.open() or it.state in [Hart.S.PACE, Hart.S.LANDED, Hart.S.REEL, Hart.S.CAST]; var shots := 0; for b in w.bolts.all: shots += int(b.kind == Bolts.ITS and b.p.distance_to(me.global_position) < 4.0)
	if me.blood >= Hunter.GULP and me.hp < me.hearts and kind != "walk" and l > 4.5 and shots == 0 and it.state != Hart.S.CHARGE: me.bot_mend = true
	if kind == "sharp" and me.hour_known and me.blood >= Hunter.FLASK and it.open(): me.start_hour()
	if me.mode == Hunter.M.HOUR: me.press_blow(); return
	if calm_ and (shots < 3 or kind == "walk" or it.open()):
		me.bot_move = v.normalized() if l > 1.1 else Vector3.ZERO; if w.ground(me.global_position + me.bot_move * 0.9) < 0.4: circle(v, l, d)
	else: circle(v, l, d)
	if it.stands(): tap(l)

## Round it at a middling distance, never along an edge.
func circle(v: Vector3, l: float, d: float) -> void:
	think -= d; var p := me.global_position
	if think < 0.0: think = randf_range(0.5, 1.4); side = -side if randf() < 0.35 else side
	var across := Vector3(-v.z, 0, v.x).normalized() * side; move = (across + v.normalized() * clampf((l - 5.8) * 0.5, -1.0, 1.0)).normalized()
	if w.ground(p + move * 1.3) < 0.6 or not w.empty(p + move * 0.8): side = -side; move = inward(p)
	me.bot_move = move

## What will reach me soon? A fair player notices late and does the wrong thing now and then.
func dodge(v: Vector3, l: float) -> void:
	var sharp := kind == "sharp"; var p := me.global_position
	if me.ready_cut > 0.0: me.press_blow(); return
	if not me.mode in [Hunter.M.RUN, Hunter.M.BLOW] or me.cool > 0.0: return
	if it.state == Hart.S.CHARGE:
		if l < (3.6 if sharp else 4.4) and not seen.has("c%d" % it.times.charge):
			seen["c%d" % it.times.charge] = true
			if sharp or randf() < 0.72: me.bot_move = (Vector3(-it.road.z, 0, it.road.x) * side - it.road * (0.8 if sharp else 0.0)).normalized(); me.press_dash()
		return
	if it.state == Hart.S.PAW and sharp and it.t < 0.5:       # stand so that the edge or a pillar is behind you
		me.bot_move = -inward(p) if w.ground(p) > 1.6 else Vector3.ZERO; return
	if it.state == Hart.S.ALOFT and it.t > (0.32 if sharp else 0.45) and p.distance_to(it.spot) < 2.4: me.bot_move = (p - it.spot).normalized() if p.distance_to(it.spot) > 0.2 else inward(p); if w.ground(p + me.bot_move * 1.5) < 0.5: me.bot_move = inward(p); if it.t > 0.6: me.press_dash(); return
	for b in w.bolts.all:
		if b.kind != Bolts.ITS or b.seen: continue
		var q: Vector3 = p - b.p; var along: float = q.dot(b.v.normalized())
		if along < 0.0 or along > b.v.length() * (0.24 if sharp else 0.30): continue
		if (q - b.v.normalized() * along).length() > 0.50: continue
		if not sharp and seen.has(b): continue
		seen[b] = true
		if sharp or randf() < 0.62: me.bot_move = -b.v.normalized() if w.ground(p - b.v.normalized() * 3.8) > 0.3 or randf() < 0.3 else Vector3(-b.v.z, 0, b.v.x).normalized() * side; me.press_dash(); return

func watch(_d: float) -> void:
	if it.state != was:
		was = it.state; var n: String = Hart.S.keys()[was].to_lower()
		if was == Hart.S.DEAD and pics != "": for k: float in [0.12, 1.0, 2.0]: get_tree().create_timer(k, true, true, true).timeout.connect(pic.bind("dead%d" % roundi(k * 10)))
		if pics != "": var wait: float = {"wake": 1.3, "cast": 1.0, "crouch": 0.35, "aloft": 0.5, "landed": 0.22, "paw": 0.82, "charge": 0.14, "stuck": 0.7, "teeter": 0.6, "over": 0.25, "reel": 0.1, "pace": 0.3, "dead": 0.05}.get(n, 0.2); get_tree().create_timer(wait, true, true).timeout.connect(pic.bind(n))
	if me.mode != was_me:
		was_me = me.mode
		if pics != "" and was_me == Hunter.M.DASH: get_tree().create_timer(0.08, true, true).timeout.connect(pic.bind("dash"))
		if pics != "" and was_me == Hunter.M.CUT: get_tree().create_timer(0.03, true, true).timeout.connect(pic.bind("cut")); get_tree().create_timer(0.12, true, true).timeout.connect(pic.bind("cut_after"))
	if me.ready_cut > 0.0 and me.mode == Hunter.M.DASH and pics != "": pic("held")
	if w.hud.ending > 0 and w.hud.end_a > 0.8 and not seen.has("card"): seen.card = true; pic("card")
