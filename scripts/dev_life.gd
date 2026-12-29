extends Node
## godot -- --life : what must survive a change of scene, and what happens at an edge.
var bad: Array[String] = []
func expect(ok: bool, what: String) -> void: print("  ", "ok  " if ok else "BAD ", what); if not ok: bad.append(what)
func wait(s: float) -> void: for i in int(s * 60): await get_tree().physics_frame
func scene() -> Node: return get_tree().current_scene
func _ready() -> void:
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps 60, remove if GPU particles are added
	await wait(1.0); expect(scene().name == "Courtyard", "starts in the courtyard"); scene().hero.hp = 7; scene().leave(); await wait(5.5); expect(scene().name == "Viaduct", "the rune door leads to the viaduct"); expect(scene().hero.hp == 7, "health is carried along")
	var v = scene(); var h: Hero = v.hero
	for b in get_tree().get_nodes_in_group("beasts"): if b is Beast: b.asleep = true
	h.global_position = Vector3(36.9, 0, 38.6); await wait(0.5); expect(Game.rest != null and h.hp == 10, "a brazier heals and remembers")
	h.global_position = Vector3(34, 0, 32); await wait(0.6); h.global_position = Vector3(35.3, 0, 30.4); h.take_hit(Vector3(34, 0, 30.4), 1, 9.0)
	for i in 900: if h.state != Hero.S.FALL: await get_tree().physics_frame       # hit-stop runs on the real clock, so count states, not frames
	expect(h.state == Hero.S.FALL, "a hard hit at the edge throws you off"); await wait(1.0); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.5 and h.hp == 8, "you come back to firm ground for half a heart")
	await wait(1.3); Input.action_press("right"); await wait(1.5); Input.action_release("right"); expect(h.state == Hero.S.MOVE and v.ground(h.global_position) > 0.1, "walking never takes you over"); h.press("dodge"); await wait(0.6); expect(v.ground(h.global_position) > 0.1 and h.leaps == 0, "nor does rolling, without the leap")
	var b: Beast = v.spawn(Vector3(33.0, 0, 32)); var got := [0]; b.slain.connect(func(): got[0] += 1); b.asleep = false; await wait(0.1); b.global_position = Vector3(32.7, 0, 32); b.take_hit(Vector3(-1, 0, 0), 1, true); await wait(1.6); expect(got[0] == 1 and not is_instance_valid(b), "a beast can be knocked into the drop, and counts once")
	h.invuln = 0.0; h.take_hit(Vector3(34, 0, 30), 99); await wait(5.5); h = scene().hero; expect(scene().name == "Viaduct" and h.hp == 10 and h.global_position.distance_to(Vector3(36.9, 0, 38.4)) < 0.7, "death puts you back at the brazier, whole")
	for x in get_tree().get_nodes_in_group("beasts"): if x is Beast: x.asleep = true
	h.global_position = Vector3(58.5, 0, 24); await wait(1.0); expect(scene().fight == "sealed" and scene().pen != Vector4.ZERO, "the court seals"); h.invuln = 0.0; h.take_hit(Vector3(58, 0, 30), 99); await wait(5.5); expect(scene().fight == "" and scene().pen == Vector4.ZERO and not Game.done.has("sealed"), "dying inside a sealed court opens it again")
	expect(Sfx.loop("fight", -60).volume_db < -40.0, "and the drums stop"); print("LIFE ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); get_tree().quit(0 if bad.is_empty() else 1)
