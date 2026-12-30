extends Node
## godot -- --life : what must survive a change of scene, and what happens at an edge.
var bad: Array[String] = []
func expect(ok: bool, what: String) -> void: print("  ", "ok  " if ok else "BAD ", what); if not ok: bad.append(what)
func wait(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func scene() -> Node: return get_tree().current_scene
func _ready() -> void:
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps 60, remove if GPU particles are added
	if OS.get_cmdline_user_args().has("--edges"): await edges()
	elif OS.get_cmdline_user_args().has("--blows"): await blows()
	elif OS.get_cmdline_user_args().has("--hands"): await hands()
	else: await doors()
	print("LIFE ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); get_tree().quit(0 if bad.is_empty() else 1)
func until(ok: Callable, s := 9.0) -> void: for i in int(s * 60): if not ok.call(): await get_tree().physics_frame
func arrived(n: String) -> void: await until(func(): return scene() != null and scene().name == n); await wait(0.4)
func reborn(old: Node) -> void: var id := old.get_instance_id(); await until(func(): return scene() != null and scene().get_instance_id() != id, 30.0); await wait(0.6)
func calm() -> void:
	for b in get_tree().get_nodes_in_group("beasts"):
		if b is Beast: b.asleep = true
		elif b is Foe: b.never = true
func at(p: Vector3) -> void: scene().hero.global_position = p
func lamp(id: String) -> Waylamp: return scene().lamps.filter(func(w): return w.data.id == id)[0]
func has_thing(k: String) -> bool: return scene().things.any(func(x): return x.kind == k)

## There and back again: every door in order, what each place remembers, the lamps, the chart, and leaves that open and close.
func doors() -> void:
	await wait(1.0); expect(scene().name == "Courtyard", "starts in the courtyard"); scene().hero.hp = 7; scene().leave(); await arrived("Viaduct"); expect(scene().name == "Viaduct" and scene().hero.global_position.distance_to(Vector3(34, 0, 83.4)) < 0.6, "the rune door leads to the viaduct"); expect(scene().hero.hp == 7, "health is carried along")
	var v = scene(); calm(); expect(not Game.leap and has_thing("leap"), "with the leap waiting at the shrine"); expect(v.lamps.size() == 12 and v.lamps_burning() == 0, "and twelve dead lamps")
	at(v.flat(lamp("step").data.by) + Vector3(0.5, 0, 0.6)); await wait(0.8); expect(not lamp("step").lit, "a dead lamp stays dead by itself"); v.hero.press("lantern"); await wait(1.4); expect(lamp("step").lit and v.hero.hp == 9 and v.lamps_burning() == 1, "hold the lantern up and it catches, and heals"); await wait(1.5); expect(lamp("step").life > 0.9 and v.hud.lore.text == lamp("step").data.say, "and shows who stood there"); at(Vector3(34, 0, 71)); await wait(4.0); expect(lamp("step").life == 0.0, "who fades when you walk on")
	var img: Image = Game.seen.viaduct; expect(img.get_pixel(34, 76).r > 0.9 and img.get_pixel(105, 45).r == 0.0, "the chart shows only where you have been"); v.hud.open_sheet(); await wait(0.3); expect(get_tree().paused and v.hud.sheet != null, "the big sheet holds the game"); v.hud.open_sheet(); await wait(0.3); expect(not get_tree().paused and v.hud.sheet == null, "and lets it go again")
	var gap := Vector3(125, 0, 14.5); expect(v.ground(gap) > 0.5, "a bridge leads to the shrine"); for k in ["toll", "bells", "wind"]: Game.done[k] = true
	at(Vector3(125, 0, 8.6)); await until(func(): return Game.done.has("bridge"), 12.0); await until(func(): return not v.hero.frozen, 12.0); expect(Game.leap and v.ground(gap) < 0.0, "the leap is taken there, and the bridge is gone")
	at(Vector3(18, 0, 1.0)); await arrived("Harvest"); expect(scene().name == "Harvest", "the north road leads to the harvest"); v = scene(); calm(); expect(v.hero.global_position.distance_to(Vector3(16, 0, 56.6)) < 0.6, "you come in at the south"); expect(v.lamps.size() == 3, "where three more lamps stand")
	var c: Dictionary = v.fore.covers[0]; await wait(0.3); expect(c.open == 0.0, "leaves are shut from outside"); at(Vector3(6.4, 0, 52.4)); await wait(1.2); expect(c.open == 1.0 and Game.done.has("cover_nook"), "and open once you stand under them"); at(Vector3(16, 0, 50)); await wait(3.0); expect(c.open == 0.0, "and close behind you")
	at(Vector3(43, 0, 34)); await wait(0.2); var b: Beast = v.spawn(Vector3(43, 0, 38.0)); b.asleep = true; var g: Gourd = v.gourd(Vector3(43, 0, 36.0)); var got := [0]; b.slain.connect(func(): got[0] += 1); await wait(0.1); b.hp = 4; g.take_hit(Vector3(0, 0, 1), 1, false); await wait(1.6); expect(not is_instance_valid(g) and got[0] == 1, "a struck gourd rolls into a beast and takes it along")
	v.hero.hp = 6; at(Vector3(16, 0, 61.4)); await arrived("Viaduct"); v = scene(); expect(v.name == "Viaduct" and v.hero.global_position.distance_to(Vector3(18, 0, 5.4)) < 0.6, "south lies the viaduct again"); expect(Game.leap and v.ground(gap) < 0.0 and not has_thing("leap"), "the leap stays with you, the bridge stays down, the shrine is empty"); expect(lamp("step").lit and v.lamps_burning() == 1, "a lit lamp stays lit"); expect(Game.seen.viaduct.get_pixel(34, 76).r > 0.9, "and the chart is kept"); calm()
	for w in v.lamps: if w.data.id != "you": Game.done["lamp_" + w.data.id] = true; if not w.lit: w.burn()
	lamp("you").kindle(); await wait(10.0); expect(has_thing("heart_lamps"), "when all twelve burn, so does the great hearth")
	at(Vector3(34, 0, 88.8)); await arrived("Courtyard"); v = scene(); expect(v.name == "Courtyard" and v.opened and v.solved, "the courtyard is as you left it"); await wait(0.5); expect(get_tree().get_nodes_in_group("beasts").is_empty(), "with nobody in it"); expect(not v.leaving, "and it does not throw you out again")
	Input.action_press("up"); await until(func(): return v.leaving, 4.0); Input.action_release("up"); expect(v.leaving, "its open door still works"); await arrived("Viaduct"); expect(scene().name == "Viaduct", "back in the viaduct")
	Game.done.yard = true; Game.travel("harvest"); await arrived("Harvest"); calm(); at(Vector3(61, 0, 3.0)); await wait(1.0); expect(scene().leaving, "the hill road north ends the game for now")

## Edges, braziers, shields, dying.
func edges() -> void:
	await wait(0.6); Game.travel("viaduct"); await arrived("Viaduct")
	var v = scene(); var h: Hero = v.hero; calm()
	at(Vector3(36.2, 0, 80.4)); await wait(0.5); expect(Game.rest != null and h.hp == 10, "a brazier heals and remembers")
	at(Vector3(29, 0, 66)); await wait(0.6); at(Vector3(27.4, 0, 66)); h.take_hit(Vector3(29, 0, 66), 1, 9.0)
	for i in 900: if h.state != Hero.S.FALL: await get_tree().physics_frame
	expect(h.state == Hero.S.FALL, "a hard hit at the edge throws you off"); await wait(1.0); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.5 and h.hp == 8, "you come back to firm ground for half a heart")
	await wait(1.3); Input.action_press("left"); await wait(1.5); Input.action_release("left"); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.1, "walking never takes you over"); h.press("dodge"); await wait(0.6); expect(v.ground(h.global_position) > 0.1 and h.leaps == 0, "nor does rolling, without the leap")
	var b: Beast = v.spawn(Vector3(33.0, 0, 75)); var got := [0]; b.slain.connect(func(): got[0] += 1); b.asleep = false; await wait(0.1); b.global_position = Vector3(32.7, 0, 75); b.take_hit(Vector3(-1, 0, 0), 1, true); await wait(1.6); expect(got[0] == 1 and not is_instance_valid(b), "a beast can be knocked into the drop, and counts once")
	expect(v.walled(Vector3(18, 0, 12.6), Vector3(18, 0, 8.6)) and v.walled(Vector3(58.5, 0, 46), Vector3(58.5, 0, 41.6)), "no wind goes round the ivy"); v.burn_ivy("north"); expect(not v.walled(Vector3(18, 0, 12.6), Vector3(18, 0, 8.6)) and Game.done.has("burnt_north"), "until it is burnt")
	h.invuln = 0.0; h.take_hit(Vector3(34, 0, 60), 99); await reborn(v); v = scene(); h = v.hero; expect(scene().name == "Viaduct" and h.hp == 10 and h.global_position.distance_to(Vector3(36.2, 0, 80.4)) < 1.4, "death puts you back at the brazier, whole")
	calm(); at(Vector3(58.5, 0, 66)); await wait(1.0); expect(scene().fight == "toll" and scene().pen != Vector4.ZERO, "the toll court seals"); h.invuln = 0.0; var told := h.take_hit(Vector3(58, 0, 70), 99); expect(told == "hit" and h.hp == 0, "the last blow lands (%s)" % told); await reborn(v); expect(scene().fight == "" and scene().pen == Vector4.ZERO and not Game.done.has("toll"), "dying inside a sealed court opens it again")
	expect(Sfx.loop("fight", -60).volume_db < -40.0, "and the drums stop")

## The rules of the fight, one by one.
func blows() -> void:
	await wait(0.6); Game.travel("viaduct"); await arrived("Viaduct")
	var v = scene(); var h: Hero = v.hero; calm(); at(Vector3(34, 0, 66)); await wait(0.5); for r in get_tree().get_nodes_in_group("beasts"): r.queue_free()
	await wait(0.1); h.press("attack"); await wait(0.05); expect(h.state == Hero.S.ATTACK, "a press is a swing at once"); h.press("dodge"); await wait(0.04); expect(h.state == Hero.S.DODGE, "and a roll gets you out of it before it lands"); h.press("attack"); await wait(0.12); expect(h.state == Hero.S.ATTACK and h.combo == Hero.RUSH, "a press in the roll becomes a cut out of it")
	await wait(1.6); h.press("attack"); await wait(0.6); expect(h.state == Hero.S.MOVE and h.combo == 1, "one swing ends"); h.press("attack"); await wait(0.1); expect(h.combo == 2, "but the combo remembers where it was"); await wait(1.7); h.press("attack"); await wait(0.1); expect(h.combo == 1, "for a second or so")
	await wait(0.6); h.press("attack"); Input.action_press("attack"); await wait(0.9); expect(h.state == Hero.S.CHARGE and h.full, "a held swing gathers"); var g: Guard = v.guard(h.global_position + Vector3(0, 0, -1.5)); g.never = true; await wait(0.1); g.wake(); g.go(Guard.S.WALK); g.wait = 99.0; g.facing = Vector3(0, 0, 1); Input.action_release("attack"); await wait(0.3); expect(h.combo == Hero.SPIN and g.state == Guard.S.OPEN and g.hp == 10, "let go, it breaks a shield in one"); g.queue_free(); await wait(0.6)
	g = v.guard(Vector3(34, 0, 62)); g.never = true; await wait(0.2); g.wake(); g.go(Guard.S.WALK); g.wait = 99.0; g.facing = Vector3(0, 0, 1); g.take_hit(Vector3(0, 0, -1), 1, false); expect(g.hp == 10, "a guard's shield turns a light blow from the front"); g.facing = Vector3(0, 0, 1); g.take_hit(Vector3(0, 0, 1), 1, false); expect(g.hp == 8, "a blow from behind counts double"); for i in 2: g.facing = Vector3(0, 0, 1); g.take_hit(Vector3(0, 0, -1), 1, false)
	expect(g.state == Guard.S.OPEN, "three light blows break it open too"); g.dead = true; g.queue_free()
	g = v.guard(Vector3(34, 0, 66)); g.never = true; await wait(0.1); g.wake(); at(Vector3(27.4, 0, 66)); g.global_position = Vector3(30.5, 0, 66); g.facing = Vector3(-1, 0, 0); g.go(Guard.S.RUSH); g.t = 0.5; h.invuln = 9.0; var fell := [0]; g.slain.connect(func(): fell[0] += 1); await wait(1.2); expect(fell[0] == 1, "a charging guard runs off an edge"); h.invuln = 0.0
	at(Vector3(34, 0, 66)); await wait(0.5); var b: Beast = v.spawn(Vector3(34, 0, 64.4)); b.go(Beast.S.TELL); b.t = 0.05; b.take_hit(Vector3(0, 0, -1), 1, false); expect(b.state == Beast.S.STAGGER and b.stun > 0.7, "struck as it crouches, a beast reels"); b.go(Beast.S.TELL); b.t = 0.34; b.take_hit(Vector3(0, 0, -1), 1, false); expect(b.state == Beast.S.TELL, "a moment later it has made up its mind")
	b.go(Beast.S.TELL); b.t = 0.34; b.take_hit(Vector3(0, 0, -1), 1, true); expect(b.state == Beast.S.STAGGER, "and only a heavy blow stops it"); b.asleep = true
	h.go(Hero.S.DODGE); h.slipped = false; var fuel := Game.fuel; expect(h.take_hit(b.global_position, 2) == "missed" and h.edge > 1.0 and Game.fuel > fuel and h.hp == 10, "rolling through a blow costs nothing and arms the next"); await wait(0.5); h.press("attack"); await wait(0.1); expect(h.combo == Hero.ANSWER, "which is an answer"); b.asleep = false; b.dead = true; b.queue_free(); await wait(1.0)
	h.facing = Vector3(0, 0, -1); h.go(Hero.S.BLOCK); expect(h.take_hit(h.global_position + Vector3(0, 0, -1), 2) == "parried" and h.edge > 1.0, "so does a shield raised just in time"); h.edge = 0.0; h.go(Hero.S.BLOCK); h.t = 0.5; expect(h.take_hit(h.global_position + Vector3(0, 0, -1), 2) == "blocked" and h.edge <= 0.0, "one held up only holds"); h.go(Hero.S.MOVE); await wait(0.5)
	var one: Beast = v.spawn(Vector3(34, 0, 64.6)); var two: Beast = v.spawn(Vector3(34, 0, 62.8)); one.asleep = false; two.asleep = true; one.hp = 1; one.take_hit(Vector3(0, 0, -1), 1, true); await wait(0.5); expect(two.hp == 4, "a thrown body strikes the next one"); two.asleep = false; two.dead = true; two.queue_free(); await wait(1.4); expect(Game.cinders == 7 + 3 + 3, "the fallen leave cinders, and they find you (%d)" % Game.cinders)
	Game.fuel = 2.0; h.hp = 5; Input.action_press("lantern"); await wait(0.95); Input.action_release("lantern"); await wait(0.1); expect(h.hp == 7 and is_equal_approx(Game.fuel, 1.0) and not h.lantern_up, "a held lantern heals a heart for one draught (%d, %.2f)" % [h.hp, Game.fuel]); Input.action_press("lantern"); await wait(0.1); Input.action_release("lantern"); await wait(0.1); expect(h.lantern_up, "a tap still only raises it")
	at(Vector3(36.9, 0, 78.2)); await wait(0.6); Game.cinders = 50; Input.action_press("lantern"); await wait(0.1); Input.action_release("lantern"); await wait(0.1); var f: Array = v.hud.get_children().filter(func(c): return c is Feed); expect(f.size() == 1 and get_tree().paused, "at a fire the lantern key opens the fire"); f[0].buy(); f[0].buy(); expect(Game.has("edge") and Game.cinders == 20, "it takes cinders and gives a gift, once"); f[0].shut(); await wait(0.2); expect(not get_tree().paused, "and lets you go")
	var r: Raven = v.raven(Vector3(34, 0, 78)); await wait(0.2); expect(r.aloft and h.target_of(Vector3.ZERO, 9.0) == null, "a raven in the air is out of reach"); r.way = (h.global_position - r.global_position).normalized(); r.go(Raven.S.DIVE); r.h = 0.7; r.aloft = false; r.take_hit(Vector3(0, 0, 1), 1, false); expect(r.dead, "but one cut stops its dive")

## Real fingers, mouse and keys, sent the way the engine receives them. Needs --touch.
func finger(p: Vector2, down: bool, id := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = id; e.pressed = down; e.position = get_viewport().get_screen_transform() * p; Input.parse_input_event(e); await wait(0.05)
func tap(p: Vector2, id := 0) -> void: await finger(p, true, id); await finger(p, false, id)
func key(k: Key) -> void:
	for down in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e); await wait(0.05)
func click(p: Vector2) -> void:
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = get_viewport().get_screen_transform() * p; Input.parse_input_event(e); await wait(0.05)
func menu() -> Feed:
	for c in scene().hud.get_children(): if c is Feed and not c.is_queued_for_deletion(): return c
	return null
func hands() -> void:
	await wait(0.6); Game.travel("viaduct"); await arrived("Viaduct")
	var v = scene(); var h: Hero = v.hero; calm(); at(Vector3(36.9, 0, 78.2)); await wait(2.0); expect(v.hud.touch and v.hud.pads.size() == 4, "four pads on a phone")
	var pad := func(n: String) -> Vector2: return v.hud.screen() + v.hud.pads[n].at
	await finger(Vector2(190, 500), true, 9); await wait(0.15); expect(h.state == Hero.S.MOVE and v.hud.stick_id == 9, "a thumb on the stick does not slash"); await finger(Vector2(190, 500), false, 9); await wait(0.6)
	h.hp = 6; Game.fuel = 3.0; Game.cinders = 100; await tap(pad.call("lantern")); await wait(0.3); var f := menu(); expect(f != null and get_tree().paused, "a tap on the lantern pad opens the fire")
	if f == null: return
	f.lay(); var row := func(i: int) -> Vector2: return f.rows[i].get_center()
	await tap(row.call(2)); expect(f.pick == 2 and Game.cinders == 100, "one tap only picks (%d left)" % Game.cinders); await tap(row.call(2)); expect(Game.has("wax") and Game.cinders == 55, "a second tap gives (%d left)" % Game.cinders)
	await tap(Vector2(12, 300)); await wait(0.3); expect(menu() == null and not get_tree().paused, "a tap outside leaves"); await wait(0.8); expect(not Input.is_action_pressed("lantern") and v.hud.pads.lantern.id < 0 and h.state == Hero.S.MOVE and Game.fuel == 3.0, "and no pad is stuck down (pressed %s, pad %d, state %d, fuel %.1f, hp %d)" % [Input.is_action_pressed("lantern"), v.hud.pads.lantern.id, h.state, Game.fuel, h.hp])
	# held while the fire opens, let go inside the menu
	h.press("lantern"); v.feed(); await wait(0.3); await finger(pad.call("block"), true, 3); if menu(): menu().shut()
	await wait(0.3); await finger(pad.call("block"), false, 3); await wait(0.3); expect(not Input.is_action_pressed("block") and h.state != Hero.S.BLOCK, "nor one that was let go in between")
	await finger(pad.call("block"), true, 4); await wait(0.2); expect(h.state == Hero.S.BLOCK, "a held pad blocks"); v.hud.open_sheet(); await finger(pad.call("block"), false, 4); if get_tree().paused: v.hud.open_sheet()
	await wait(0.4); expect(h.state == Hero.S.MOVE, "and lets go although the map was open")
	await finger(pad.call("attack"), true, 5); await wait(0.9); expect(h.state == Hero.S.CHARGE, "a held slash pad gathers"); await finger(pad.call("attack"), false, 5); await wait(0.1); expect(h.combo == Hero.SPIN, "and lets the spin go"); await wait(1.0)
	h.hp = 6; at(Vector3(34, 0, 70)); await wait(0.3); await finger(pad.call("lantern"), true, 6); await wait(1.0); await finger(pad.call("lantern"), false, 6); await wait(0.2); expect(h.hp > 6, "a held lantern pad heals")
	at(Vector3(36.9, 0, 78.2)); await wait(0.5); Game.cinders = 100; await key(KEY_L); await wait(0.3); expect(menu() != null, "L opens the fire")
	if menu() == null: return
	f = menu(); f.lay(); await key(KEY_S); expect(f.pick == 1, "down moves on"); await key(KEY_J); expect(Game.has("step") and Game.cinders == 55, "slash gives"); await click(f.rows[0].get_center()); expect(f.pick == 0 and Game.cinders == 55, "a click picks"); await click(f.rows[0].get_center()); expect(Game.has("edge") and Game.cinders == 25, "a second click gives"); await key(KEY_J); expect(Game.cinders == 25, "nothing is sold twice")
	await key(KEY_SPACE); await wait(0.3); expect(menu() == null and h.state == Hero.S.MOVE, "roll leaves, and does not roll")
