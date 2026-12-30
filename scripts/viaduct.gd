extends Realm
## The Broken Viaduct. On foot the long way round to the wind's shrine, then back over the gaps to the Bell Warden and the road north.
## What happened here is told by the lamps (waylamp.gd): light them all and the great hearth burns again.
var warden: Warden; var walls := {}

func open_up() -> void:
	hud.banner("The Broken Viaduct", "" if Game.done.has("arrived") else "Something tolls, far off in the mist.", 2.6); Game.done.arrived = true
	for p in M.beasts: spawn(flat(p))
	for p in M.guards: guard(flat(p), p[2])
	for p in M.ravens: raven(flat(p)).perch(p[2])
	for i in M.blooms.size(): if not Game.done.has("bloom%d" % i): bloom(flat(M.blooms[i])).slain.connect(func(): Game.done["bloom%d" % i] = true)
	prop("Shrine", flat(M.shrine)); solid(flat(M.shrine), Vector3(1.6, 2, 1.5))
	if not Game.leap: thing("leap", flat(M.shrine) + Vector3(0, 1.75, 0))
	for k in ["heart", "heart2", "heart_cairn", "heart_old"]: if not Game.done.has(k): thing(k, flat(M[k]) + Vector3(0, 0.75, 0))
	if not Game.done.has("loft"): thing("sip", flat(M.loft_gift) + Vector3(0, 0.5, 0))
	if not Game.done.has("warden"): warden = load("res://scenes/warden.tscn").instantiate(); warden.position = flat(M.boss); add_child(warden); warden.slain.connect(warden_fell)
	elif not Game.ember: thing("ember", flat(M.boss) + Vector3(0, 0.9, 0))
	for k in M.ivy_gates: if not Game.done.has("burnt_" + k): grow_ivy_wall(k)
	if lamps_burning() == lamps.size(): hearth(false)

func found(n: String) -> void:
	if n == "cairn": hud.say("Some leaves hide more than the ground.", 3.2)
	if n == "loft": Game.done.loft = true

func lamp_lit(_w: Waylamp) -> void:
	var n := lamps_burning(); hud.say("%d of %d lamps burn" % [n, lamps.size()], 3.0)
	if n == lamps.size(): get_tree().create_timer(9.0, false).timeout.connect(func(): hearth(true))

## Every lamp on the crossing burns: so does the great hearth.
func hearth(fresh: bool) -> void:
	var c := flat(M.bowl)
	for q in [[0, 0, 2.6], [-0.55, 0.15, 1.7], [0.6, 0.1, 1.8], [0.1, 0.4, 1.4]]: flame(c + Vector3(q[0], 0.55, q[1]), q[2])
	lamp(c + Vector3(0, 2.4, 0.6), Color("#ff9a3c"), 13.0, 1.5)
	if not Game.done.has("heart_lamps"): thing("heart_lamps", c + Vector3(0, 0.75, 3.5))
	if fresh: Sfx.play("burn", 3); Sfx.play("bell", -10, 0.0); Fx.shake(0.4); Air.gust(1.0); hud.banner("The Crossing Is Lit", "On the great hearth, a fire catches.", 3.4)

func gift(kind: String, at: Vector3) -> void:
	match kind:
		"leap":
			Game.leap = true; hud.add_gift("leap"); hero.frozen = true; hero.invuln = 6.0; Sfx.play("rune"); Sfx.play("gust", 0); Air.gust(1.0); Air.shock(hero.global_position, 1.0); Fx.shake(0.4); Fx.burst(at, Color("#a4ece4"), 34, 7.0, 0.04, Vector3.UP, 90.0, 1.0, 0.8); hud.banner("Gale Leap", "Roll towards a drop, and the wind carries you over.", 3.4)
			var w := create_tween(); w.tween_interval(2.2); w.tween_callback(collapse); w.tween_interval(1.9); w.tween_callback(func(): hero.frozen = false; look = Vector3.INF)
		"ember":
			Game.ember = true; told["Is it morning"] = true; hud.add_gift("ember"); Sfx.play("burn"); Sfx.play("rune", -4); heal(99); Fx.shake(0.4); Fx.burst(at, Color("#ff9a3c"), 40, 7.0, 0.05, Vector3.UP, 90.0, -1.0, 1.0); hud.banner("The Ember", "Your blade carries fire. Dry ivy will not stop you now.", 3.4)

## The bridge you came by gives way: the first gap to leap.
func collapse() -> void:
	Game.done.bridge = true; look = Vector3(fall.get_center().x, 0, fall.get_center().y); var parts := room.find_children("Fall*", "MeshInstance3D", true, false); Sfx.play("slam", -4); Sfx.play("door", -3)
	bridge_up = false; if ground(hero.global_position) < 0.4: hero.global_position = keep(hero.global_position, 0.6)
	for i in parts.size():
		var n: Node3D = parts[i]; var w := create_tween(); w.tween_interval(0.12 * i); w.tween_callback(func(): Fx.dust(n.global_position, 8, 2.6); Fx.shake(0.22)); w.tween_property(n, "position:y", -11.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.parallel().tween_property(n, "rotation", Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 1.3); w.tween_callback(func(): n.visible = false)

func warden_fell() -> void:
	fight = ""; Game.done.warden = true; hud.hide_boss(); var at := keep(warden.global_position, 1.0)
	for b in get_tree().get_nodes_in_group("beasts"): if b is Beast and b.global_position.distance_to(at) < 14.0 and not b.dead: b.die(Vector3(randf() - 0.5, 0, randf() - 0.5).normalized())
	var w := create_tween(); w.tween_interval(2.6); w.tween_callback(func(): seal("ring", false); thing("ember", at + Vector3(0, 0.9, 0)); Sfx.play("burn", -6)); w.tween_interval(0.4); w.tween_callback(func(): Sfx.play("echo", -3, 0.0); hud.tell("Is it morning? Then I can stop ringing.", 5.0))

# ------------------------------------------------------------------ the ivy wall
func grow_ivy_wall(k: String) -> void:
	var c := flat(M.ivy_gates[k]); var ivy_leaves: MultiMeshInstance3D; var ivy_wall := solid(c, Vector3(4.2, 3, 0.7)); barriers.append(M.ivy_gates[k]); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = leaf_mesh(); var at: Array = []; var tries := 0
	while tries < 4000 and at.size() < 330:
		tries += 1; var y := randf_range(0.05, 2.35); var p := Vector3(randf_range(-1.75, 1.75), y, 0.30 - 0.12 * y + randf_range(-0.1, 0.12)); var ok := true
		for q in at: if Vector2(p.x - q[0].x, p.y - q[0].y).length() < 0.115: ok = false; break
		if ok: at.append([p, randf_range(0.24, 0.36)])
	mm.instance_count = at.size()
	for i in at.size():
		var n := Vector3(randf_range(-0.25, 0.25), 0.55, 0.85).normalized(); var tip := Vector3(randf_range(-0.6, 0.6), -1, 0.2); tip = (tip - n * tip.dot(n)).normalized(); mm.set_instance_transform(i, Transform3D(Basis(n.cross(-tip).normalized(), n, -tip).scaled(Vector3.ONE * at[i][1]), c + at[i][0])); mm.set_instance_color(i, Color("#5c2e2d").lerp(Color("#80433d"), randf()) if randf() > 0.25 else Color("#472423"))
	ivy_leaves = MultiMeshInstance3D.new(); ivy_leaves.multimesh = mm; ivy_leaves.material_override = leaf_material(); add_child(ivy_leaves)
	var bm := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(3.3, 2.1, 0.2); bm.mesh = b; bm.position = Vector3(0, 1.05, -0.05) + c; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(0.10, 0.075, 0.07); bm.material_override = mt; ivy_leaves.add_child(bm); walls[k] = [ivy_wall, ivy_leaves, c]

func burn_ivy(k: String) -> void:
	var ivy_wall: Node3D = walls[k][0]; var ivy_leaves: MultiMeshInstance3D = walls[k][1]; walls.erase(k); barriers.erase(M.ivy_gates[k]); Game.done["burnt_" + k] = true; Sfx.play("burn", 2); Fx.shake(0.4); var c := flat(M.ivy_gates[k]); var fl: Array = []
	for i in 9: fl.append(flame(c + Vector3(-1.6 + 0.4 * i, randf_range(0.0, 1.3), 0.35), randf_range(1.0, 1.7)))
	var l := lamp(c + Vector3(0, 1.2, 1.2), Color("#ff9a3c"), 6.0, 1.4); var mm := ivy_leaves.multimesh; var n := mm.instance_count
	var w := create_tween(); w.tween_method(func(u: float): mm.visible_instance_count = int(n * u); if randf() < 0.5: Fx.burst(c + Vector3(randf_range(-1.6, 1.6), randf_range(0.3, 2.0), 0.4), Color("#ff8a3a"), 4, 2.5, 0.05, Vector3.UP, 40.0, -3.0, 0.8), 1.0, 0.0, 1.7)
	w.tween_callback(func(): ivy_leaves.queue_free(); ivy_wall.queue_free(); l.queue_free(); for f in fl: f.queue_free())

func happen(p: Vector3) -> void:
	if fight == "":
		for g in M.waves: if not Game.done.has(g) and within(M[g], 0.80) and (g != "garden" or Game.leap): battle(g, M.waves[g]); return
	if warden and is_instance_valid(warden) and not warden.dead:
		if fight == "" and within(M.ring, 0.80): fight = "ring"; seal("ring", true); warden.wake(); look = warden.global_position; hud.banner("The Bell Warden", "Keeper of the crossing", 1.8); hud.show_boss(warden, "The Bell Warden")
		if fight == "ring":
			look = warden.global_position
			if warden.second and not told.has("pack"): told.pack = true; for q in [Vector3(-3.5, 0, 4), Vector3(4, 0, -3.5)]: var at := keep(flat(M.ring) + q, 1.0); Fx.mark(at, 0.9, 1.0); get_tree().create_timer(1.0, false).timeout.connect(func(): if fight == "ring": Fx.dust(at, 14, 3.0); spawn(at).go(Beast.S.STALK))
	elif fight == "" and Game.done.has("warden") and look != Vector3.INF and not hero.frozen: look = Vector3.INF
	if Game.leap and hero.leaps == 0 and p.z < 13.4 and p.z > 10.0 and absf(p.x - fall.get_center().x) < 1.7: hint("leap", "Roll into the gap")
	if not Game.leap and p.x < 28.6 and absf(p.z - 66.0) < 3.0: hint("far", "Too far to jump. For now.")
	if Game.leap and hero.leaps > 0 and p.x < 119.0 and fight == "": hint("back", "All the gaps you left behind are open to you now.")
	for k in walls:
		var near := p.distance_to(walls[k][2])
		if near < 2.6 and not Game.ember and fight == "": hint("ivy", "Too thick to cut. It wants fire.")
		if near < 3.0 and Game.ember and hero.state == Hero.S.ATTACK and hero.facing.z * signf(walls[k][2].z - p.z) > 0.2: burn_ivy(k); return
