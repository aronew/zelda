class_name Lost extends Folk
## The body that belongs to the head. It feels its way round the far corner of the poor end, pats whoever it meets, and hopes. Bring him his head, and he is himself again.
var goal := Vector3.ZERO
var leg := 0
var wait := 1.0
var steps := 0.0
var yaw := 0.0
var on_ := false                   # it has its head on
var meeting := false
var held := 0.0

func setup(w_: Lowlight, d__: Dictionary) -> void:
	d = d__; who = "body"; upstairs = true; high = 1.75; hears = 2.5; voice = 1.0; var lib: Node3D = load("res://assets/models/dead.glb").instantiate(); place(w_, lib.get_node("Lost"), d.at, 0.2); var h: Node3D = lib.get_node("Loaf"); Folk.loose(h); man.add_child(h); h.position = Vector3(0, 1.30, 0.02); h.rotation.y = PI; h.scale = Vector3.ONE * 0.94; h.visible = false; parts.Cap = h; lib.free(); mats += Fx.own_materials(h, 0.0); parts.Chin = h.find_child("Chin", true, false); goal = position; yaw = 0.2
	if w.is_done("head_home"): wear()
func wear() -> void: on_ = true; parts.Cap.visible = true; high = 2.35; voice = 1.24
func tells() -> Dictionary: return {"thanks": ["I have arms! Look! And I can scratch my... everything!"], "straight": ["They have put me on back to front. I do not mind. I like to see who is behind me."]} if on_ else {}
func idles() -> Array: return [["I am a new man. Well. I am the old one."], ["Head over heels. In that order, for once."], ["If you ever lose yours, stay where you are. Somebody will come. Somebody came."]] if on_ else [[""]]
func ouches() -> Array: return ["Now I can say it: ow."] if on_ else []
## It cannot hear you, and it cannot tell you so.
func answer() -> void:
	if on_ or w.hud.talk.on(): super(); return
	held = 1.6; w.hud.tell(["It pats your face. Then its own, where there is none.", "It taps you on the head and sighs. Somewhere.", "It counts your ears and puts up its thumb."][talk % 3], 3.0); talk += 1; Sfx.play("mattress", -16, 0.2)
func act(dt: float) -> void:
	var walk := 0.0; held -= dt; var me := w.me; var v := me.global_position - position; v.y = 0
	if not on_ and not meeting and w.is_done("head_along") and far < 6.0 and w.at_ease() and not w.hud.talk.on(): meet()
	if on_ or meeting or held > 0.0 or far < 2.2: yaw = lerp_angle(yaw, atan2(v.x, v.z) + (PI if on_ else 0.0), 1.0 - exp(-4.0 * dt)) if far < 9.0 else yaw
	else:
		var g := goal - position; g.y = 0
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0: leg = (leg + 1) % d.rounds.size(); goal = w.flat(d.rounds[leg])
		elif g.length() < 0.15: wait = randf_range(1.5, 3.5)
		else: yaw = lerp_angle(yaw, atan2(g.x, g.z), 1.0 - exp(-3.0 * dt)); position += Vector3(sin(yaw), 0, cos(yaw)) * 0.85 * dt; walk = 1.0; steps += dt * 5.0
	spot = position; rotation.y = yaw; var s := sin(steps); man.position.y = 0.04 * absf(s) * walk; man.rotation = Vector3(0.06 * walk + 0.03 * sin(t * 1.3), 0.10 * sin(t * 0.9), 0.07 * s * walk + 0.02 * sin(t * 0.7))
	var feel := 0.0 if on_ else 1.0; var pat := float(held > 0.0)
	for e: float in [-1.0, 1.0]: turn("FeelR" if e < 0.0 else "FeelL", Vector3(lerpf(0.75, -0.10 - 0.35 * sin(t * 1.9 + e * 1.3) - 0.4 * pat + 0.2 * pat * sin(t * 13.0 + e), feel) - (0.5 * absf(sin(t * 4.0 + e)) if on_ and talks() else 0.0), e * 0.35 * sin(t * 1.2 + e), 0), dt, 9.0)
	if on_: turn("Cap", Vector3(0.06 * sin(t * 10.0) * float(talks()), PI, 0.05 * sin(t * 0.9)), dt, 9.0); (parts.Chin as Node3D).rotation.x = 0.45 * absf(sin(t * 10.0)) * float(talks())
## They have found each other. It takes a moment until he sits right.
func meet() -> void:
	meeting = true; var h := w.loaf; w.me.frozen = true; w.me.guard = 9.0; w.look = position.lerp(w.me.global_position, 0.4); w.look_dist = 12.5; h.say(["There you are! I have been looking all over for you.", "Well. From about here."]); await w.hud.talk.shut; await w.soon(0.3)
	var a := h.position; h.set_process(false); var tw := h.create_tween(); tw.tween_method(func(u: float) -> void: h.position = a.lerp(position + Vector3(0, 1.34, 0), u) + Vector3.UP * 5.0 * u * (1.0 - u); h.man.rotation.x = -TAU * 2.0 * u, 0.0, 1.0, 0.62); await tw.finished
	Sfx.play("fit", 2, 0.03); Sfx.play("knuckle", -4, 0.05); Fx.shake(0.16); Fx.dust(position + Vector3.UP * 1.3, 10, 2.0); h.visible = false; w.mark_done("head_home"); wear(); flash = 1.0; await w.soon(1.1); tell("straight", true); await w.hud.talk.shut; await w.soon(0.2); say(["Here, this was up my sleeve. I have sleeves again!"]); await w.hud.talk.shut
	var n := w.show_of("patch", "throw"); w.add_child(n); n.position = position + Vector3(0, 1.2, 0.5); w.look = Vector3.INF; w.me.frozen = false; w.mark_done("found_body"); w.take({"id": "body", "kind": "patch", "what": "throw"}, n, n.position); h.set_process(true); meeting = false
