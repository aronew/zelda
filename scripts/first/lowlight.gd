class_name Lowlight extends Field
## The first area. The dark creatures stole the light; you bring it home.
## Every place starts cold and half dead. Deal with what lives there and its lamps catch, the ravens come back, and it stays lit and quiet for good.
## Two courts keep a great light in a cage of black branches. Carried to the hearth, each fills a bowl and puts out one of the three lights that hold the gate.
## The map of the whole area is art/levels/area_one.py, this ground art/levels/lowlight.py; who lives where stands there too.
const COLD := {"sun": 0.21, "sky": 0.095, "reach": Vector2(0.80, 0.60), "tint": Color(0.80, 0.86, 1.0)}
const WARM := {"sun": 0.37, "sky": 0.165, "reach": Vector2(1.02, 0.80), "tint": Color(0.98, 0.90, 0.78)}
const FIRE := Color("#ff9a3c")
const OWN := {"leaf": Color(1.0, 0.84, 0.74), "thorn": Color(0.74, 0.98, 0.80), "roost": Color(0.88, 0.80, 1.04), "lookout": Color(0.82, 0.92, 1.12)}     # what the cold looks like in each place
var M: Dictionary
var it: Hart                                 # out there in the mist, for now
var lamps: Array[Postlamp] = []
var cages := {}                              # id -> the cage and the light in it
var carried: Array[Dictionary] = []          # great lights on their way home
var bowls_lit := {}
var gate: Node3D
var where := ""
var alight := -1.0                           # how lit the place you are in is, 0 to 1
var far_t := 0.0                             # how long you have been away from whoever is up
var look_dist := 20.0
var own := Color.WHITE
var flame_at: Node3D                         # the fourth flame, while it is still out there
var stared := false
var things: Node3D
var birds := {}                              # raven -> the place it belongs to

func _enter_tree() -> void:
	Game.place = "lowlight"; Game.entry = ""; Game.leap = false; Game.ember = false; super()

func is_done(k: String) -> bool: return Game.done.has(k)
func mark_done(k: String) -> void: Game.done[k] = true
func solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); b.position = at + Vector3.UP * size.y * 0.5; add_child(b); return b
func place_at(p: Vector3) -> String:
	for q in M.places: if p.x > q.zone[0] and p.z > q.zone[1] and p.x < q.zone[2] and p.z < q.zone[3]: return q.id
	return ""
func groups_of(place: String) -> Array: return M.groups.filter(func(g: Dictionary) -> bool: return g.place == place)
func dealt_with(place: String) -> bool: return groups_of(place).all(func(g: Dictionary) -> bool: return is_done("group_" + g.id))
func lights_home() -> int: return int(is_done("home_thorn")) + int(is_done("home_roost"))

# ------------------------------------------------------------------ what stands ready
func dress() -> void:
	M = data.mark; super(); calm = 19.0; dist = 19.0; things = load("res://assets/models/lowlight_things.glb").instantiate()
	for p in M.leaves: lay("wick", flat(p), -1, true)
	for p in M.thorns: lay("burr", flat(p), -1, true)
	for g in M.groups.size(): if not is_done("group_" + M.groups[g].id): set_group(g)
	for l in M.lamps: var n := Postlamp.new(); add_child(n); n.setup(self, l); lamps.append(n)
	for k in M.cages: build_cage(k)
	for k in M.bowls: var b := Postlamp.thing("Brazier"); add_child(b); b.position = flat(M.bowls[k]); solid(b.position, Vector3(0.84, 1.0, 0.84)); if is_done("home_" + k): light_bowl(k)
	gate = things.get_node("Gate").duplicate(); add_child(gate); gate.position = flat(M.gate); solid(gate.position, Vector3(6.8, 3.0, 0.8))
	for k in 3: var e: Node3D = gate.get_node("Eye%d" % k); var o := cold_light(e, 1.05, 4.2); e.set_meta("light", o); if k < lights_home(): shut_eye(k, false)
	var wall: Node3D = things.get_node("Wall").duplicate(); add_child(wall); wall.position = flat(M.wall); solid(wall.position, Vector3(6.6, 3.0, 0.9)); barriers = [M.gate, M.wall]
	it = Hart.new(); add_child(it); it.setup(self, flat(M.hart)); it.reset(true); it.watching = true; it.home = flat(M.hart) + Vector3.DOWN * 2.5; it.global_position = it.home; it.collision_layer = 0; it.facing = Vector3(-0.8, 0, 0.6); it.model.rotation.y = atan2(it.facing.x, it.facing.z)
	if is_done("flame1"): me.flames += 1; me.hp = me.flames; hud.set_hp(me.hp)
	else: flame_at = Node3D.new(); add_child(flame_at); flame_at.position = flat(M.flame) + Vector3.UP * 0.55; var f := flame(Vector3.ZERO, 0.85); f.reparent(flame_at, false); var l := lamp(Vector3(0, 0.5, 0.2), FIRE, 5.0, 0.9); l.reparent(flame_at, false)
	if lights_home() > 0: hearth_fire(lights_home())
	for k in cages: if is_done("took_" + k) and not is_done("home_" + k): carry(k, me.global_position)
	for c in get_tree().get_nodes_in_group("birds"):
		if not c is Crow: continue
		birds[c] = place_at(c.home); if birds[c] != "roost" and not lively(birds[c]): c.act = "gone"; c.visible = false; c.t = 1e9
	it.lit = 0

func set_group(g: int) -> void: for q in M.groups[g].who: lay(q[0], Vector3(q[1], 0, q[2]), g, false)
func begin() -> void:
	Sfx.loop("drums", -60); if not is_done("arrived"): mark_done("arrived"); mark_done("seen_landing"); hud.banner("Lowlight", "They took the light. Bring it home.", 3.2)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--play="): add_child(load("res://scripts/first/dev_low.gd").new())

## A cold light that somebody has taken: the drawn flame, a glow, nothing warm.
func cold_light(on: Node3D, big: float, far: float) -> Dictionary:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 1.0); q.center_offset = Vector3(0, 0.36, 0); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/wisp.gdshader"); s.set_shader_parameter("tear", 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m); m.scale = Vector3.ONE * big; m.position = Vector3(0, -0.12 * big, 0.12); m.set_instance_shader_parameter("seed_", randf() * 9.0); var l := lamp(Vector3.ZERO, Color("#8fdcf2"), far, 0.8); l.reparent(on, false); l.position = Vector3(0, 0.1, 0.5); return {"m": m, "l": l}
func put_out(o: Dictionary, time: float) -> void:
	var tw := create_tween().set_parallel(); tw.tween_property(o.m, "scale", Vector3.ONE * 0.01, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); tw.tween_property(o.l, "light_energy", 0.0, time); tw.chain().tween_callback(func(): o.m.visible = false; o.l.visible = false)

# ------------------------------------------------------------------ a place comes back to life
func turn_of(g: int) -> bool: return not get_tree().paused and look == Vector3.INF and super(g)
func one_less(o: Small) -> void:
	super(o); var left := alive(); if not left.any(func(q: Small) -> bool: return q.up() or q.delay > 0.0): fighting = false
	if left.any(func(q: Small) -> bool: return q.group == o.group): return
	var g: Dictionary = M.groups[o.group]; mark_done("group_" + g.id); await get_tree().create_timer(0.9, false).timeout
	for l in lamps: if l.d.get("group") == g.id: l.kindle(); await get_tree().create_timer(0.35, false).timeout
	if dealt_with(g.place): wake_place(g.place)
func lively(place: String) -> bool:
	if place == "hearth": return lights_home() > 0
	return dealt_with(place) if not groups_of(place).is_empty() else lamps.any(func(l: Postlamp) -> bool: return l.lit and place_at(l.position) == place)
## The ravens come back. If a great light was kept here, whatever held it lets go.
func wake_place(place: String) -> void:
	for c in birds: if birds[c] == place and c.act == "gone": c.t = randf_range(0.2, 3.2)
	Air.gust(1.0); if cages.has(place) and not is_done("free_" + place): free_light(place)

func brightness(place: String) -> float:
	if place == "hearth": return [0.30, 0.72, 1.0][lights_home()]
	var g := groups_of(place); if g.is_empty(): return 0.85 if lively(place) else 0.30
	return 1.0 if dealt_with(place) else 0.12 + 0.55 * g.filter(func(q: Dictionary) -> bool: return is_done("group_" + q.id)).size() / g.size()
func shine(k: float) -> void:
	sun.light_energy = lerpf(COLD.sun, WARM.sun, k); sun.light_color = (COLD.tint * own).lerp(WARM.tint * Color.WHITE.lerp(own, 0.35), k); sun.light_color.a = 1.0; env.ambient_light_energy = lerpf(COLD.sky, WARM.sky, k); light_r = COLD.reach.lerp(WARM.reach, k)

# ------------------------------------------------------------------ the great lights
func build_cage(k: String) -> void:
	var n: Node3D = things.get_node("Cage").duplicate(); add_child(n); n.position = flat(M.cages[k]); solid(n.position, Vector3(1.7, 1.2, 1.5)); var c := {"node": n}; cages[k] = c
	if not is_done("free_" + k): var at := Node3D.new(); n.add_child(at); at.position = Vector3(0, 1.36, 0); c.cold = cold_light(at, 1.4, 7.0); return
	open_ribs(n, 0.0); if not is_done("took_" + k): c.warm = great_light(n.position + Vector3.UP * 1.25)
func open_ribs(n: Node3D, time: float) -> void:
	for i in 8:
		var r: Node3D = n.get_node("Rib%d" % i); var out := Vector3(r.position.x, 0, r.position.z).normalized(); var ax := Vector3.UP.cross(out); var how := func(a: float) -> void: r.basis = Basis(ax, a)
		if time <= 0.0: how.call(1.75 + 0.1 * (i % 3)); continue
		var tw := create_tween(); tw.tween_interval(0.10 + 0.07 * ((i * 3) % 8)); tw.tween_method(how, 0.0, 1.75 + 0.1 * (i % 3), time).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
## A great light, warm again: a drawn flame, a wide glow, and sparks.
func great_light(p: Vector3) -> Node3D:
	var n := Node3D.new(); add_child(n); n.position = p; for q in [[0.0, 0.0, 1.15], [0.05, 0.10, 0.72]]: var f := flame(Vector3.ZERO, q[2]); f.reparent(n, false); f.position = Vector3(q[0], -0.30 + q[1], 0.02 * q[2])
	var l := lamp(Vector3.ZERO, Color("#ffb45e"), 9.0, 1.15); l.reparent(n, false); l.position = Vector3(0, 0.4, 0.3); n.set_meta("light", l); return n
func free_light(k: String) -> void:
	mark_done("free_" + k); var c: Dictionary = cages[k]; var p: Vector3 = c.node.position; await get_tree().create_timer(0.7, false).timeout
	look = me.global_position.lerp(p, 0.72); look_dist = 15.0; me.guard = maxf(me.guard, 4.0); Sfx.play("loosen", 1, 0.03); Fx.shake(0.35); await get_tree().create_timer(0.55, false).timeout
	open_ribs(c.node, 0.75); put_out(c.cold, 0.35); Fx.dust(p, 14, 3.4); await get_tree().create_timer(0.40, false).timeout
	c.warm = great_light(p + Vector3.UP * 1.25); Sfx.play("roar", -4, 0.04); Fx.shake(0.4); Air.shock(p, 1.2); Fx.burst(p + Vector3.UP * 1.4, Color("#ffb45e"), 40, 6.5, 0.05, Vector3.UP, 90.0, -1.0, 1.1)
	create_tween().tween_property(c.warm.get_meta("light"), "light_energy", 1.15, 1.8).from(4.0); await get_tree().create_timer(1.3, false).timeout; look = Vector3.INF
func carry(k: String, from: Vector3) -> void:
	var c: Dictionary = cages[k]; var n: Node3D = c.warm if c.has("warm") else great_light(from + Vector3.UP * 1.6); c.erase("warm"); carried.append({"id": k, "node": n, "t": randf() * 6.0})
func bring(o: Dictionary) -> void:
	carried.erase(o); var n: Node3D = o.node; var a := n.position; var b := flat(M.bowls[o.id]) + Vector3.UP * 1.3; var bow := Vector3(0, 2.4, 0); mark_done("home_" + o.id); me.frozen = true; me.guard = 9.0; look = flat(M.hearth) + Vector3(0, 0, 0.6); look_dist = 19.0
	var tw := create_tween(); tw.tween_method(func(u: float) -> void: n.position = a.lerp(b, u) + bow * sin(PI * u), 0.0, 1.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN); await tw.finished
	n.queue_free(); light_bowl(o.id); Sfx.play("roar", -2, 0.05); Fx.shake(0.45); Air.shock(b, 1.2); Fx.burst(b, Color("#ffb45e"), 36, 6.0, 0.05, Vector3.UP, 90.0, -1.0, 1.1); await get_tree().create_timer(0.75, false).timeout
	var k := lights_home(); hearth_fire(k); Sfx.play("roar", 2, 0.03); Fx.shake(0.6); Air.gust(1.0); Air.shock(flat(M.hearth), 1.6); get_tree().call_group("litter", "gust", flat(M.hearth), 7.0, 6.0); me.hp = me.flames; me.embers = 0; me.hp_changed.emit(me.hp); hud.hurt = 0.0
	wake_place("hearth"); for l in lamps: if l.d.get("home", 9) <= k: l.kindle()
	await get_tree().create_timer(1.5, false).timeout
	look = flat(M.gate) + Vector3(1.6, 0, 0.6); look_dist = 21.0; await get_tree().create_timer(1.15, false).timeout
	shut_eye(k - 1, true); it.lit = Hart.LIGHTS; await get_tree().create_timer(1.9, false).timeout
	it.lit = 0; look = Vector3.INF; me.frozen = false; me.guard = 1.0; hud.tell("One light holds the gate now. It lies behind the thorns, and that way is not built yet." if k == 2 else "One of three is home. Something out there noticed.")
func light_bowl(k: String) -> void:
	if bowls_lit.has(k): return
	bowls_lit[k] = true; var p := flat(M.bowls[k]) + Vector3.UP * 0.92; flame(p, 1.45); flame(p + Vector3(0.12, 0.0, 0.05), 0.9); lamp(p + Vector3(0, 0.9, 0.4), Color("#ffb04a"), 8.0, 0.95); embers(p + Vector3.UP * 0.5, 6, Color("#ffb45e"), 0.035, Vector3(0.2, 0.1, 0.2), 1.3)
func hearth_fire(n: int) -> void:
	var c := flat(M.hearth); for f in get_tree().get_nodes_in_group("hearthfire"): f.queue_free()
	for q in [[0.0, 0.0, 1.5 + 0.7 * n], [-0.55, 0.15, 0.9 + 0.45 * n], [0.6, 0.1, 1.0 + 0.45 * n], [0.1, 0.4, 0.8 + 0.35 * n]]: flame(c + Vector3(q[0], 0.55, q[1]), q[2]).add_to_group("hearthfire")
	var l := lamp(c + Vector3(0, 2.3, 0.7), FIRE, 9.0 + 3.0 * n, 0.9 + 0.35 * n); l.add_to_group("hearthfire"); if n == 1: embers(c + Vector3.UP * 0.8, 14, Color("#ffb45e"), 0.04, Vector3(0.6, 0.2, 0.6), 1.7)
func shut_eye(k: int, fresh: bool) -> void:
	var e: Node3D = gate.get_node("Eye%d" % k); put_out(e.get_meta("light"), 0.5 if fresh else 0.01); if not fresh: return
	Sfx.play("groan", 2, 0.03); Fx.shake(0.5); Fx.burst(e.global_position, Color("#8fdcf2"), 18, 4.0, 0.04, Vector3.UP, 85.0, 2.0, 0.8)
	for h: String in ["HalfL", "HalfR"]: var n: Node3D = gate.get_node(h); var tw := create_tween(); for a: float in [0.05, -0.04, 0.03, 0.0]: tw.tween_property(n, "rotation:z", a * (1.0 if h == "HalfL" else -1.0), 0.13)

# ------------------------------------------------------------------ you
func rest_at(l: Postlamp) -> void: Game.rest = keep(l.position + Vector3(0, 0, 1.2), 0.7)
func told(id: String) -> void:
	if id != "lookout" or stared: return
	stared = true; await get_tree().create_timer(2.2, false).timeout             # and then the tree looks back
	look = me.global_position.lerp(flat(M.hart), 0.56); look_dist = 25.0; await get_tree().create_timer(1.1, false).timeout
	it.lit = Hart.LIGHTS; Sfx.play("kindle", 2); await get_tree().create_timer(2.6, false).timeout
	it.lit = 0; Sfx.play("snuff", 0); await get_tree().create_timer(0.7, false).timeout; look = Vector3.INF
func found(n: String) -> void: if n == "low": hud.tell("Some leaves hide more than the ground.", 2.6)
func on_died() -> void:
	fighting = false; over = true; me.frozen = true; await get_tree().create_timer(1.25, true, false, true).timeout; await hud.fade_to(1.0, 0.35).finished
	if quiet: print("LOW died in %s, by %s" % [place_at(me.global_position), me.stats.by])
	come_back(); await get_tree().create_timer(0.15, true, false, true).timeout; hud.fade_to(0.0, 0.5)
## Up again at the last fire you passed. What was dealt with stays dealt with.
func come_back() -> void:
	bolts.clear(); for g in M.groups.size(): if not is_done("group_" + M.groups[g].id): put_back(g)
	over = false; fighting = false; loud = 0.0; clock = 0.0; me.stand_up(Game.rest if Game.rest != null else flat(M.spawn)); me.facing = Vector3(0, 0, -1); me.aim = me.facing; focus = me.global_position; lead = Vector3.ZERO; dist = calm; alight = -1.0
	for o in carried: o.node.position = me.global_position + Vector3.UP * 1.6
func put_back(g: int) -> void:
	for o in pack.duplicate(): if o.group == g: pack.erase(o); foes.erase(o); o.sweep_up()
	set_group(g)

func _physics_process(d: float) -> void:
	if not me or still or not it: return
	beat(d); var p := me.global_position; var at := place_at(p)
	if at != "" and at != where:
		where = at; if not is_done("seen_" + at): mark_done("seen_" + at); for q in M.places: if q.id == at and q.name != "": hud.banner(q.name, "", 1.8)
	# whoever is up and has lost you goes back to where it lay
	var up := pack.filter(func(o: Small) -> bool: return o.up()); far_t = far_t + d if not up.is_empty() and up.all(func(o: Small) -> bool: return o.global_position.distance_to(p) > 19.0) else 0.0
	if far_t > 3.5: far_t = 0.0; fighting = false; var gs := {}; for o in up: gs[o.group] = true; for g in gs: put_back(g)
	for k in cages: if cages[k].has("warm") and look == Vector3.INF and Vector2(p.x - M.cages[k][0], p.z - M.cages[k][1]).length() < 2.0: mark_done("took_" + k); Sfx.play("keepsake", 0); Fx.burst(p + Vector3.UP, Color("#ffb45e"), 18, 4.0, 0.04, Vector3.UP, 85.0, -1.0, 0.8); carry(k, p)
	for o in carried:
		o.t += d; var i := carried.find(o); var to := p - me.facing * (0.75 + 0.5 * i) + Vector3(0.45 * sin(o.t * 1.3), 1.75 + 0.14 * sin(o.t * 2.6) + 0.35 * i, 0.2); o.node.position = o.node.position.lerp(to, 1.0 - exp(-5.5 * d))
	var h := Vector2(p.x - M.hearth[0], p.z - M.hearth[1]).length()
	if h < 5.6 and not fighting and lights_home() > 0 and me.hp > 0: Game.rest = flat(M.home); if me.hp < me.flames: me.embers += 1; if me.embers > 40: me.embers = 0; me.hp += 1; me.hp_changed.emit(me.hp); Sfx.play("kindle", -3, 0.05)
	if h < 5.2 and look == Vector3.INF and not carried.is_empty() and me.mode == Kindler.M.RUN: bring(carried[0])
	if flame_at:
		flame_at.position.y = 0.55 + 0.07 * sin(Air.t * 2.3)
		if Vector2(p.x - flame_at.position.x, p.z - flame_at.position.z).length() < 1.0: flame_at.queue_free(); flame_at = null; mark_done("flame1"); me.flames += 1; me.hp = me.flames; me.hp_changed.emit(me.hp); Sfx.play("keepsake", 2); Fx.burst(p + Vector3.UP, Color("#ffb45e"), 34, 5.5, 0.05, Vector3.UP, 90.0, -1.0, 1.0); hud.banner("One Flame More", "Someone left it burning for you.", 2.6)
	hud.note = line_now(p)

## The one line, for as long as it is true.
func line_now(p: Vector3) -> String:
	if fighting or look != Vector3.INF or over: return ""
	if p.distance_to(flat(M.gate)) < 6.0: return "%s cold light%s hold%s it shut" % [["Three", "Two", "One"][lights_home()], "" if lights_home() == 2 else "s", "s" if lights_home() == 2 else ""]
	if p.distance_to(flat(M.wall)) < 4.4: return "Thorns. The sword does not get through"
	for k in cages: if cages[k].has("cold") and not is_done("free_" + k) and p.distance_to(cages[k].node.position) < 4.0: return "It will not let go while something here lies in wait"
	return "It wants to go home. Carry it to the hearth" if not carried.is_empty() else ""

# ------------------------------------------------------------------ what you see
func track(d: float) -> void:
	if not me or not it: super(d); return
	if look == Vector3.INF: track_small(d)
	else: var s := d / maxf(Engine.time_scale, 0.2); dist = lerpf(dist, look_dist, 1.0 - exp(-2.6 * s)); aim_camera(look, dist, d, 3.4); lead = focus - me.global_position; lit_round()
	own = own.lerp(OWN.get(where, Color.WHITE), 1.0 - exp(-1.3 * d)); var b := brightness(where if where != "" else "hearth"); alight = b if alight < 0.0 else lerpf(alight, b, 1.0 - exp(-1.3 * d)); shine(alight)
