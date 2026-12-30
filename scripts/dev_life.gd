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
func calm() -> void: for b in get_tree().get_nodes_in_group("beasts"): if b is Beast: b.asleep = true

## There and back again: every door, what each place remembers, and leaves that open and close.
func doors() -> void:
	await wait(1.0); expect(scene().name == "Courtyard", "starts in the courtyard"); scene().hero.hp = 7; scene().leave(); await arrived("Harvest"); expect(scene().name == "Harvest", "the rune door leads to the harvest"); expect(scene().hero.hp == 7, "health is carried along")
	var v = scene(); calm(); expect(v.hero.global_position.distance_to(Vector3(16, 0, 56.6)) < 0.6, "you come in at the south")
	var c: Dictionary = v.fore.covers[0]; await wait(0.3); expect(c.open == 0.0, "leaves are shut from outside"); v.hero.global_position = Vector3(6.4, 0, 52.4); await wait(1.2); expect(c.open == 1.0 and Game.done.has("cover_nook"), "and open once you stand under them"); v.hero.global_position = Vector3(16, 0, 50); await wait(3.0); expect(c.open == 0.0, "and close behind you")
	v.hero.global_position = Vector3(43, 0, 34); await wait(0.2); var b: Beast = v.spawn(Vector3(43, 0, 38.0)); b.asleep = true; var g: Gourd = v.gourd(Vector3(43, 0, 36.0)); var got := [0]; b.slain.connect(func(): got[0] += 1); await wait(0.1); b.hp = 4; g.take_hit(Vector3(0, 0, 1), 1, false); await wait(1.6); expect(not is_instance_valid(g) and got[0] == 1, "a struck gourd rolls into a beast and takes it along")
	v.hero.global_position = Vector3(61, 0, 2.6); await arrived("Viaduct"); expect(scene().name == "Viaduct" and scene().hero.global_position.distance_to(Vector3(34, 0, 41.6)) < 0.6, "north lies the viaduct"); calm()
	scene().hero.global_position = Vector3(34, 0, 46.6); await arrived("Harvest"); expect(scene().name == "Harvest" and scene().hero.global_position.distance_to(Vector3(61, 0, 7.6)) < 0.6, "and its south door leads back"); calm()
	scene().hero.global_position = Vector3(16, 0, 61.4); await arrived("Courtyard"); v = scene(); expect(v.name == "Courtyard" and v.opened and v.solved, "the courtyard is as you left it"); await wait(0.5); expect(get_tree().get_nodes_in_group("beasts").is_empty(), "with nobody in it"); expect(not v.leaving, "and it does not throw you out again")
	Input.action_press("up"); await until(func(): return v.leaving, 4.0); Input.action_release("up"); expect(v.leaving, "its open door still works"); await arrived("Harvest"); expect(scene().name == "Harvest", "back in the harvest")

## Edges, braziers, dying.
func edges() -> void:
	await wait(0.6); Game.travel("viaduct"); await arrived("Viaduct")
	var v = scene(); var h: Hero = v.hero
	for b in get_tree().get_nodes_in_group("beasts"): if b is Beast: b.asleep = true
	h.global_position = Vector3(36.9, 0, 38.6); await wait(0.5); expect(Game.rest != null and h.hp == 10, "a brazier heals and remembers")
	h.global_position = Vector3(34, 0, 32); await wait(0.6); h.global_position = Vector3(35.3, 0, 30.4); h.take_hit(Vector3(34, 0, 30.4), 1, 9.0)
	for i in 900: if h.state != Hero.S.FALL: await get_tree().physics_frame       # hit-stop runs on the real clock, so count states, not frames
	expect(h.state == Hero.S.FALL, "a hard hit at the edge throws you off"); await wait(1.0); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.5 and h.hp == 8, "you come back to firm ground for half a heart")
	await wait(1.3); Input.action_press("right"); await wait(1.5); Input.action_release("right"); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.1, "walking never takes you over"); h.press("dodge"); await wait(0.6); expect(v.ground(h.global_position) > 0.1 and h.leaps == 0, "nor does rolling, without the leap")
	var b: Beast = v.spawn(Vector3(33.0, 0, 32)); var got := [0]; b.slain.connect(func(): got[0] += 1); b.asleep = false; await wait(0.1); b.global_position = Vector3(32.7, 0, 32); b.take_hit(Vector3(-1, 0, 0), 1, true); await wait(1.6); expect(got[0] == 1 and not is_instance_valid(b), "a beast can be knocked into the drop, and counts once")
	h.invuln = 0.0; h.take_hit(Vector3(34, 0, 30), 99); await reborn(v); v = scene(); h = v.hero; expect(scene().name == "Viaduct" and h.hp == 10 and h.global_position.distance_to(Vector3(36.9, 0, 38.4)) < 0.7, "death puts you back at the brazier, whole")
	for x in get_tree().get_nodes_in_group("beasts"): if x is Beast: x.asleep = true
	h.global_position = Vector3(58.5, 0, 24); await wait(1.0); expect(scene().fight == "sealed" and scene().pen != Vector4.ZERO, "the court seals"); h.invuln = 0.0; var told := h.take_hit(Vector3(58, 0, 30), 99); expect(told == "hit" and h.hp == 0, "the last blow lands (%s)" % told); await reborn(v); expect(scene().fight == "" and scene().pen == Vector4.ZERO and not Game.done.has("sealed"), "dying inside a sealed court opens it again")
	expect(Sfx.loop("fight", -60).volume_db < -40.0, "and the drums stop")
