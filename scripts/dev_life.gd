extends Node
## godot -- --life : what must survive a change of scene, and what happens at an edge.
var bad: Array[String] = []
func expect(ok: bool, what: String) -> void: print("  ", "ok  " if ok else "BAD ", what); if not ok: bad.append(what)
func wait(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func scene() -> Node: return get_tree().current_scene
func _ready() -> void:
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps 60, remove if GPU particles are added
	if OS.get_cmdline_user_args().has("--edges"): await edges()
	else: await doors()
	print("LIFE ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); get_tree().quit(0 if bad.is_empty() else 1)
func until(ok: Callable, s := 9.0) -> void: for i in int(s * 60): if not ok.call(): await get_tree().physics_frame
func arrived(n: String) -> void: await until(func(): return scene() != null and scene().name == n); await wait(0.4)
## Hit-stop runs on the real clock, so wait for the new scene itself, not for a number of frames.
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
	for i in 900: if h.state != Hero.S.FALL: await get_tree().physics_frame       # hit-stop runs on the real clock, so count states, not frames
	expect(h.state == Hero.S.FALL, "a hard hit at the edge throws you off"); await wait(1.0); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.5 and h.hp == 8, "you come back to firm ground for half a heart")
	await wait(1.3); Input.action_press("left"); await wait(1.5); Input.action_release("left"); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.1, "walking never takes you over"); h.press("dodge"); await wait(0.6); expect(v.ground(h.global_position) > 0.1 and h.leaps == 0, "nor does rolling, without the leap")
	var b: Beast = v.spawn(Vector3(33.0, 0, 75)); var got := [0]; b.slain.connect(func(): got[0] += 1); b.asleep = false; await wait(0.1); b.global_position = Vector3(32.7, 0, 75); b.take_hit(Vector3(-1, 0, 0), 1, true); await wait(1.6); expect(got[0] == 1 and not is_instance_valid(b), "a beast can be knocked into the drop, and counts once")
	at(Vector3(34, 0, 70)); var g: Guard = v.guard(Vector3(34, 0, 65)); g.never = true; await wait(0.2); g.wake(); g.go(Guard.S.WALK); g.wait = 99.0; g.facing = Vector3(0, 0, 1); g.take_hit(Vector3(0, 0, -1), 1, false); expect(g.hp == 7, "a guard's shield turns a blow from the front"); g.facing = Vector3(0, 0, 1); g.take_hit(Vector3(0, 0, 1), 1, false); expect(g.hp == 6, "but not from behind")
	for i in 3: g.facing = Vector3(0, 0, 1); g.take_hit(Vector3(0, 0, -1), 1, false)
	expect(g.state == Guard.S.OPEN, "four blows break it open"); g.take_hit(Vector3(0, 0, -1), 1, false); expect(g.hp == 4, "and then it takes double"); g.queue_free()
	expect(v.walled(Vector3(18, 0, 12.6), Vector3(18, 0, 8.6)) and v.walled(Vector3(58.5, 0, 46), Vector3(58.5, 0, 41.6)), "no wind goes round the ivy"); v.burn_ivy("north"); expect(not v.walled(Vector3(18, 0, 12.6), Vector3(18, 0, 8.6)) and Game.done.has("burnt_north"), "until it is burnt")
	h.invuln = 0.0; h.take_hit(Vector3(34, 0, 60), 99); await reborn(v); v = scene(); h = v.hero; expect(scene().name == "Viaduct" and h.hp == 10 and h.global_position.distance_to(Vector3(36.2, 0, 80.4)) < 1.4, "death puts you back at the brazier, whole")
	calm(); at(Vector3(58.5, 0, 66)); await wait(1.0); expect(scene().fight == "toll" and scene().pen != Vector4.ZERO, "the toll court seals"); h.invuln = 0.0; var told := h.take_hit(Vector3(58, 0, 70), 99); expect(told == "hit" and h.hp == 0, "the last blow lands (%s)" % told); await reborn(v); expect(scene().fight == "" and scene().pen == Vector4.ZERO and not Game.done.has("toll"), "dying inside a sealed court opens it again")
	expect(Sfx.loop("fight", -60).volume_db < -40.0, "and the drums stop")
