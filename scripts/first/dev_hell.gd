extends "res://scripts/first/dev_low.gd"
## The beginning, played by a test player: landing before the throne, everybody's stories, the doorman's lessons, the stall, the stone, and the way up. --play=hell [--part=opening,talks,imp,stall,stone,up,out] [--pics=prefix]
var t0 := 0.0
var heard: Array[String] = []

func scene() -> void:
	RenderingServer.render_loop_enabled = DisplayServer.get_name() != "headless" and "--draw" in OS.get_cmdline_user_args()          # only what is photographed is drawn; needs --fixed-fps
	me.bot = self; var parts := "opening,talks,imp,stall,stone,up,out"; for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): parts = a.substr(7)
	for p: String in parts.split(","): print("HELL ---- %s" % p); await call("do_" + p)
	print("HELL ends at %s, %d teeth, done %s" % [me.global_position.snapped(Vector3.ONE * 0.1), Game.teeth, Game.done.keys()]); get_tree().quit()
func pic(n: String, _who: Node3D = null) -> void:
	if pics == "" or DisplayServer.get_name() == "headless": return
	RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [pics, n]); RenderingServer.render_loop_enabled = false
func at(a: Array) -> Vector3: return w.hell.spot(a)
func _process(_d: float) -> void:
	var s: Talk = w.hud.talk; var l: String = s.lines[s.at] if s.on() else ""
	if l != "" and (heard.is_empty() or heard[-1] != l): heard.append(l); print("HELL %5.1f s  %s: %s" % [w.clock_t if "clock_t" in w else Time.get_ticks_msec() * 0.001, w.hud.talk.who.name, l])
func do_opening() -> void:
	var was := 0.0
	for k: float in [2.0, 3.2, 4.6, 5.6, 7.4, 12.0, 19.0, 26.0, 33.0]: await since(k - was); was = k; print("HELL at %4.1f: dark %.2f, frozen %s, mode %d, says %s, near %s" % [k, w.hud.fade.color.a, me.frozen, me.mode, w.hud.talk.lines, w.hell.devil.far]); await pic("open%02d" % int(k))
	await going(at([41.0, 55.0])); await since(2.0); await pic("open_mid"); var n := 0.0
	while n < 14.0 and not w.hud.big: await since(0.25); n += 0.25
	print("HELL name after %.1f s more: %s" % [n, w.hud.big.text if w.hud.big else "none"]); await since(0.8); await pic("open_name")
## Up to somebody, and through all he has to say.
func listen(o: Folk, from_: Array) -> void:
	await going(at(from_)); await since(0.8); await pic("%s_hello" % o.who); var n := 0
	while n < 60 and (o.more() or o.mine() or w.hud.talk.on()): w.use(); n += 1; await since(0.5); if n == 9: await pic("%s_more" % o.who)
	print("HELL %s has told everything after %d presses: %s" % [o.who, n, o.tells().keys().filter(func(k: String) -> bool: return o.said(k))])
func do_talks() -> void:
	await from(at([44, 47.0])); await listen(w.hell.clerk, [40.4, 40.6]); me.bot_aim = w.hell.clerk.global_position - me.global_position; me.press_blow(); await since(0.5); await pic("clerk_struck")
	await listen(w.hell.devil, [44, 40.4]); me.bot_aim = Vector3(0, 0, -1); await going(at([44, 39.0])); me.press_blow(); await since(0.5); await pic("devil_struck")
## Only once he is down. --part=guest --done=hart,...
func do_guest() -> void:
	await from(at([53.0, 60.6])); await since(0.8); await pic("guest_far"); await listen(w.hell.guest, [56.6, 62.6]); me.bot_aim = w.hell.guest.global_position - me.global_position; me.press_blow(); await since(0.5); await pic("guest_struck"); await since(5.0); await pic("guest_after")
func do_imp() -> void:
	var o: Imp = w.hell.imp; await from(at([48.6, 48.6])); await going(at([53.6, 48.6])); await since(1.6); await pic("imp_hello"); print("HELL imp wants %s, lesson '%s'" % [o.wants(), w.lessons.now])
	for k in 14: await since(0.5); if not o.mine(): break; w.use()
	for k in 3: me.bot_aim = o.global_position - me.global_position; me.press_blow(); await since(0.10); await pic("imp_blow%d" % k); await since(0.8)
	await since(1.2); print("HELL step %d, wants %s, lesson '%s'" % [o.step(), o.wants(), w.lessons.now]); await pic("imp_great_"); me.bot_hold = true; await since(0.9); me.bot_hold = false; await since(0.25); await pic("imp_down"); await since(1.0); await pic("imp_down2"); await since(2.2); await pic("imp_up"); print("HELL step %d, %d teeth, lesson '%s'" % [o.step(), Game.teeth, w.lessons.now])
	var hits := 0; var n := 0.0; var shot := false
	while n < 30.0 and o.step() < 4:
		n += 1.0 / 60.0; await get_tree().physics_frame; var v: Vector3 = o.global_position - me.global_position; v.y = 0
		if o.state == Imp.S.WIND and o.st > 0.6 and not shot: shot = true; await pic("imp_wind")
		if o.state == Imp.S.HIT and v.length() < 3.0 and hits > 0 and me.mode == Hunter.M.RUN: me.bot_move = v.normalized(); me.press_dash()
		elif o.state == Imp.S.HIT and o.spent and hits == 0: hits += 1; await pic("imp_got_you")
		elif me.mode == Hunter.M.RUN: me.bot_move = Vector3.ZERO if v.length() < 2.6 and v.length() > 1.4 else v.normalized() * signf(v.length() - 2.0)
	me.bot_move = Vector3.ZERO; print("HELL through him after %.1f s: step %d, cut ready %.2f, hearts %d" % [n, o.step(), me.ready_cut, me.hp]); await since(0.05); me.bot_aim = o.global_position - me.global_position; me.press_blow(); await since(0.2); await pic("imp_cut"); await since(4.0); await pic("imp_end")
	while w.hud.talk.on(): w.use(); await since(0.4)
	print("HELL imp idle: more %s" % o.more()); w.use(); await since(1.0); await pic("imp_idle")
func do_stall() -> void:
	var a: Vector3 = w.trader.position; await from(at([41.0, 55.6])); await since(0.8); await pic("stall_far"); await going(at([38.6, 60.4])); await going(a + Vector3(2.0, 0, 6.0)); await since(1.6); await pic("stall_hello"); var n := 0
	while n < 40 and w.hud.talk.on(): w.use(); n += 1; await since(0.45)
	for i in 5: await going(a + Vector3(-4 + 2 * i, 0, 3.0)); await since(1.3); print("HELL good %d: %s, says %s" % [i, w.trader.near_.get("d", {}).get("id", ""), w.hud.talk.lines]); await pic("stall_good%d" % i)
func do_stone() -> void:
	await from(at([51.0, 58.2])); await since(0.5); await going(at([55.0, 59.0])); await since(0.8); await pic("stone"); print("HELL hand '%s'" % w.hand); me.hp = 1; me.bot_aim = Vector3(0.1, 0, -1); me.press_blow(); await since(4.0); print("HELL rested: %d of %d hearts, wakes at %s" % [me.hp, me.hearts, Game.rest]); await pic("stone_after")
func do_up() -> void:
	await from(at([37.0, 47.6])); await going(at([33.8, 44.6])); await pic("up0"); var n := 0
	for q: Array in [[33.4, 41.4], [31.4, 38.0], [28.4, 35.0]]: await going(at(q))
	await since(0.6); await pic("up1"); print("HELL lesson at the first gap: '%s'" % w.lessons.now)
	for leg: Array in [[[23.6, 30.4], [20.6, 26.8], [19.8, 23.2]], [[22.4, 17.6], [25.0, 15.0]]]:
		var to := at(leg[0]); var v := (to - me.global_position) * Vector3(1, 0, 1); await going(me.global_position + v.normalized() * 0.4, 0.4); me.bot_move = v.normalized(); me.press_dash(); await since(0.5); me.bot_move = Vector3.ZERO; print("HELL landed at %s, falls %d, ground %.2f" % [(me.global_position - w.hell.position).snapped(Vector3.ONE * 0.1), me.stats.falls, w.ground(me.global_position)])
		for q: Array in leg.slice(1): await going(at(q))
		n += 1; await since(0.6); await pic("up%d" % (n + 1))
	await going(at([27.0, 13.8])); await since(0.8); await pic("up_top")
## Into the light, through the earth, out.
func do_out() -> void:
	if not w.hell.on or me.global_position.distance_to(w.hell.top()) > 4.0: await from(at([26.4, 14.4]))
	me.bot_move = (w.hell.top() - me.global_position).normalized(); var t := 0.0; var k := 0
	while t < 20.0 and not (w.is_done("climbed") and not me.frozen):
		await since(0.5); t += 0.5
		if me.frozen: me.bot_move = Vector3.ZERO
		if w.is_done("climbed"): await pic("out%02d" % k); k += 1
	print("HELL out after %.1f s at %s, mode %d, hell on %s, hands %s" % [t, me.global_position.snapped(Vector3.ONE * 0.1), me.mode, w.hell.on, w.hud.visible]); await since(1.0); await pic("out_end"); print("HELL name: %s" % [w.hud.big.text if w.hud.big else "none"]); await going(me.global_position + Vector3(0, 0, 3)); await since(1.0); await pic("out_walk")
