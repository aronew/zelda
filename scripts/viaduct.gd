extends Area
## The Broken Viaduct: across the bridges to the Gale Leap, back over the gaps, and down to the Bell Warden.
var props: Node3D; var beast := preload("res://scenes/beast.tscn"); var gates := {}; var fires: Array = []; var things: Array = []
var fight := ""; var wave := 0; var left := 0; var warden: Warden; var ivy_wall: StaticBody3D; var ivy_leaves: MultiMeshInstance3D; var leaving := false; var drums: AudioStreamPlayer; var told := {}; var quiet := 0.0
var M: Dictionary

func begin() -> void:
	Sfx.loop("fight", -60).volume_db = -60.0; M = data.mark; props = load("res://assets/models/props.glb").instantiate(); seed(Time.get_ticks_usec() if not OS.get_cmdline_user_args().has("--bot") else 7)
	hud.banner("The Broken Viaduct", "" if Game.done.has("arrived") else "Something tolls, far down in the mist.", 2.6); Game.done.arrived = true
	for p in M.beasts: spawn(flat(p))
	for i in M.blooms.size(): if not Game.done.has("bloom%d" % i): bloom(flat(M.blooms[i])).slain.connect(func(): Game.done["bloom%d" % i] = true)
	for p in M.rest:
		var b := prop("Brazier", flat(p)); solid(flat(p), Vector3(0.8, 2, 0.8)); fires.append({"at": flat(p), "node": b, "lit": false})
		if Game.rest != null and Game.rest.distance_to(flat(p)) < 2.0: light(fires[-1])
	prop("Shrine", flat(M.shrine)); solid(flat(M.shrine), Vector3(1.6, 2, 1.5))
	if not Game.leap: thing("leap", flat(M.shrine) + Vector3(0, 1.75, 0))
	for k in ["heart", "heart2"]: if not Game.done.has(k): thing(k, flat(M[k]) + Vector3(0, 0.75, 0))
	for g in ["sealed", "ring"]:
		gates[g] = []
		for a in M["gates_" + g]: var n := prop("Gate", flat(a)); n.rotation.y = deg_to_rad(a[2]); n.position.y = -2.4; var s := solid(flat(a), Vector3(4.6, 3, 0.5), deg_to_rad(a[2])); s.collision_layer = 0; gates[g].append([n, s])
	if not Game.done.has("warden"): warden = load("res://scenes/warden.tscn").instantiate(); warden.position = flat(M.boss); add_child(warden); warden.slain.connect(warden_fell)
	elif not Game.ember: thing("ember", flat(M.boss) + Vector3(0, 0.9, 0))
	if not Game.done.has("burnt"): grow_ivy_wall()

func prop(n: String, at: Vector3) -> Node3D: var p: Node3D = props.get_node(n).duplicate(); add_child(p); p.position = at; return p
func solid(at: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); b.position = at + Vector3.UP * size.y / 2; b.rotation.y = yaw; add_child(b); return b

func spawn(at: Vector3) -> Beast:
	var b: Beast = beast.instantiate(); b.position = at; b.facing = Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(); add_child(b); b.slain.connect(dropped.bind(b)); return b
func bloom(at: Vector3) -> Bloom: var b := Bloom.new(); b.setup(props.get_node("Bloom").duplicate()); b.position = at; add_child(b); b.slain.connect(dropped.bind(b)); return b
func dropped(b: Node3D) -> void:          # the hurt are helped more often
	var p := b.global_position; if randf() < (0.55 if hero.hp <= 4 else 0.2) and hero.hp < Game.max_hp and ground(p) > 0.3: get_tree().create_timer(0.6).timeout.connect(func(): thing("sip", p + Vector3(0, 0.5, 0)))

# ------------------------------------------------------------------ things to pick up
func thing(kind: String, at: Vector3) -> void:
	var n: Node3D
	if kind in ["heart", "heart2", "sip"]: n = props.get_node("Heart").duplicate(); add_child(n); n.scale = Vector3.ONE * (0.55 if kind == "sip" else 1.0)
	else:
		n = Node3D.new(); add_child(n); var warm := kind == "ember"
		if warm: flame(Vector3.ZERO, 1.3).reparent(n, false)
		else:
			for i in 3:            # a knot of wind
				var m := MeshInstance3D.new(); var r := TorusMesh.new(); r.inner_radius = 0.16 + 0.08 * i; r.outer_radius = r.inner_radius + 0.035; r.rings = 28; r.ring_segments = 6; m.mesh = r; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(0.62, 1.12, 1.08); m.material_override = mt; m.rotation = Vector3(i * 1.1, 0, i * 0.8); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
		var l := lamp(Vector3(0, 0.2, 0.4), Color("#ff9a3c") if warm else Color("#7fe8e2"), 3.4, 0.55); l.reparent(n, false)
	n.position = at; things.append({"kind": kind, "node": n, "at": at})

func take(x: Dictionary) -> void:
	things.erase(x); var at: Vector3 = x.at; x.node.queue_free()
	match x.kind:
		"sip": heal(2); Sfx.play("heal", -9); Fx.burst(at, Color("#d64235"), 8, 3.0, 0.04)
		"heart", "heart2":
			Game.done[x.kind] = true; Game.max_hp += 2; hud.add_hearts(); heal(99); Sfx.play("heal"); Fx.shake(0.2); Fx.burst(at, Color("#d64235"), 26, 5.0, 0.05); hud.banner("A Whole Heart", "You can take one more blow than before.", 2.4)
		"leap":
			Game.leap = true; hud.add_gift("leap"); hero.frozen = true; hero.invuln = 6.0; Sfx.play("rune"); Sfx.play("gust", 0); Air.gust(1.0); Air.shock(hero.global_position, 1.0); Fx.shake(0.4); Fx.burst(at, Color("#a4ece4"), 34, 7.0, 0.04, Vector3.UP, 90.0, 1.0, 0.8); hud.banner("Gale Leap", "Roll towards a drop, and the wind carries you over.", 3.4)
			var w := create_tween(); w.tween_interval(2.2); w.tween_callback(collapse); w.tween_interval(1.9); w.tween_callback(func(): hero.frozen = false; look = Vector3.INF)
		"ember":
			Game.ember = true; hud.add_gift("ember"); Sfx.play("burn"); Sfx.play("rune", -4); heal(99); Fx.shake(0.4); Fx.burst(at, Color("#ff9a3c"), 40, 7.0, 0.05, Vector3.UP, 90.0, -1.0, 1.0); hud.banner("The Ember", "Your blade carries fire. Dry ivy will not stop you now.", 3.4)

func heal(n: int) -> void: hero.hp = mini(Game.max_hp, hero.hp + n); Game.hp = hero.hp; hud.set_hp(hero.hp)

## The bridge you came by gives way: the first gap to leap.
func collapse() -> void:
	Game.done.bridge = true; look = Vector3(fall.get_center().x, 0, fall.get_center().y); var parts := room.find_children("Fall*", "MeshInstance3D", true, false); Sfx.play("slam", -4); Sfx.play("door", -3)
	bridge_up = false; if ground(hero.global_position) < 0.4: hero.global_position = keep(hero.global_position, 0.6)
	for i in parts.size():
		var n: Node3D = parts[i]; var w := create_tween(); w.tween_interval(0.12 * i); w.tween_callback(func(): Fx.dust(n.global_position, 8, 2.6); Fx.shake(0.22)); w.tween_property(n, "position:y", -11.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.parallel().tween_property(n, "rotation", Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 1.3); w.tween_callback(func(): n.visible = false)

# ------------------------------------------------------------------ rest
func light(f: Dictionary) -> void:
	for o in fires: if o.lit: o.lit = false; o.flame.queue_free(); o.lamp.queue_free()
	f.lit = true; f.flame = flame(f.at + Vector3(0, 0.98, 0), 0.8); f.lamp = lamp(f.at + Vector3(0, 1.7, 0.3), Color("#ff9a3c"), 3.8, 0.6)

func resting() -> void:
	for f in fires:
		if hero.global_position.distance_to(f.at) > 1.5 or fight: continue
		if not f.lit: light(f); Sfx.play("burn", -8); Game.rest = keep(f.at + Vector3(0, 0, 1.0), 0.5); hud.say("The fire will remember you.", 2.4); heal(99); Sfx.play("heal", -8)
		elif hero.hp < Game.max_hp and quiet > 2.5: heal(99); Sfx.play("heal", -8)

# ------------------------------------------------------------------ sealed courts
func within(a: Array, k: float) -> bool: var p := hero.global_position; return Vector2((p.x - a[0]) / (a[2] * k), (p.z - a[1]) / (a[3] * k)).length() < 1.0
func seal(g: String, shut: bool) -> void:
	Sfx.play("thorns"); Fx.shake(0.35)
	for x in gates[g]:
		x[1].collision_layer = 1 if shut else 0; Fx.dust(x[0].position * Vector3(1, 0, 1), 14, 2.6)
		create_tween().tween_property(x[0], "position:y", 0.0 if shut else -2.4, 0.45).set_trans(Tween.TRANS_BACK if shut else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if shut else Tween.EASE_IN)
	var a: Array = M[g]; pen = Vector4(a[0], a[1], a[2], a[3]) if shut else Vector4.ZERO; zoom = 22.5 if shut else DIST; drums = Sfx.loop("fight", -60); create_tween().tween_property(drums, "volume_db", -11.0 if shut else -60.0, 1.0 if shut else 2.5)

func next_wave() -> void:
	var list: Array = M.waves[wave]; wave += 1; left = list.size() + (1 if wave == 2 else 0)
	for i in list.size():
		var at := flat(list[i]); get_tree().create_timer(0.4 + 0.35 * i, false).timeout.connect(func():
			Fx.mark(at, 0.9, 0.9); await get_tree().create_timer(0.9, false).timeout
			Fx.dust(at, 14, 3.0); Fx.shake(0.25); Sfx.play("land", -2); Air.shock(at, 0.7); var b := spawn(at); b.model.scale = Vector3(1.3, 0.3, 1.3); b.go(Beast.S.STALK); b.slain.connect(one_down))
	if wave == 2: var at := flat(M.wave_bloom); Fx.mark(at, 0.9, 1.4); get_tree().create_timer(1.4, false).timeout.connect(func(): Fx.dust(at, 14, 3.0); Sfx.play("thorns", -6); var b := bloom(at); b.reach = 14.0; b.slain.connect(one_down))

func one_down() -> void:
	left -= 1
	if left > 0 or fight != "sealed": return
	if wave < M.waves.size(): get_tree().create_timer(0.9, false).timeout.connect(next_wave)
	else:
		fight = ""; Game.done.sealed = true
		get_tree().create_timer(1.0, false).timeout.connect(func(): seal("sealed", false); Sfx.play("rune", -2); hud.say("The thorns draw back.", 2.4); thing("sip", Vector3(M.sealed[0], 0.5, M.sealed[1])))

func warden_fell() -> void:
	fight = ""; Game.done.warden = true; hud.hide_boss(); var at := keep(warden.global_position, 1.0)
	for b in get_tree().get_nodes_in_group("beasts"): if b is Beast and b.global_position.distance_to(at) < 14.0 and not b.dead: b.die(Vector3(randf() - 0.5, 0, randf() - 0.5).normalized())
	var w := create_tween(); w.tween_interval(2.6); w.tween_callback(func(): seal("ring", false); thing("ember", at + Vector3(0, 0.9, 0)); Sfx.play("burn", -6))

# ------------------------------------------------------------------ the ivy wall
func grow_ivy_wall() -> void:
	var c := flat(M.ivy_gate); ivy_wall = solid(c, Vector3(3.6, 3, 0.7)); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = leaf_mesh(); var at: Array = []; var tries := 0
	while tries < 4000 and at.size() < 330:
		tries += 1; var y := randf_range(0.05, 2.35); var p := Vector3(randf_range(-1.75, 1.75), y, 0.30 - 0.12 * y + randf_range(-0.1, 0.12)); var ok := true
		for q in at: if Vector2(p.x - q[0].x, p.y - q[0].y).length() < 0.115: ok = false; break
		if ok: at.append([p, randf_range(0.24, 0.36)])
	mm.instance_count = at.size()
	for i in at.size():
		var n := Vector3(randf_range(-0.25, 0.25), 0.55, 0.85).normalized(); var tip := Vector3(randf_range(-0.6, 0.6), -1, 0.2); tip = (tip - n * tip.dot(n)).normalized(); mm.set_instance_transform(i, Transform3D(Basis(n.cross(-tip).normalized(), n, -tip).scaled(Vector3.ONE * at[i][1]), c + at[i][0])); mm.set_instance_color(i, Color("#5c2e2d").lerp(Color("#80433d"), randf()) if randf() > 0.25 else Color("#472423"))
	ivy_leaves = MultiMeshInstance3D.new(); ivy_leaves.multimesh = mm; ivy_leaves.material_override = leaf_material(); add_child(ivy_leaves)
	var bm := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(3.3, 2.1, 0.2); bm.mesh = b; bm.position = Vector3(0, 1.05, -0.05) + c; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(0.10, 0.075, 0.07); bm.material_override = mt; ivy_leaves.add_child(bm)

func burn_ivy() -> void:
	Game.done.burnt = true; Sfx.play("burn", 2); Fx.shake(0.4); var c := flat(M.ivy_gate); var fl: Array = []
	for i in 9: fl.append(flame(c + Vector3(-1.6 + 0.4 * i, randf_range(0.0, 1.3), 0.35), randf_range(1.0, 1.7)))
	var l := lamp(c + Vector3(0, 1.2, 1.2), Color("#ff9a3c"), 6.0, 1.4); var mm := ivy_leaves.multimesh; var n := mm.instance_count
	var w := create_tween(); w.tween_method(func(k: float): mm.visible_instance_count = int(n * k); if randf() < 0.5: Fx.burst(c + Vector3(randf_range(-1.6, 1.6), randf_range(0.3, 2.0), 0.4), Color("#ff8a3a"), 4, 2.5, 0.05, Vector3.UP, 40.0, -3.0, 0.8), 1.0, 0.0, 1.7)
	w.tween_callback(func(): ivy_leaves.queue_free(); ivy_wall.queue_free(); l.queue_free(); for f in fl: f.queue_free())

func finish() -> void:
	leaving = true; hero.frozen = true; hero.invuln = 99.0; hud.title.text = "The way goes down, into the dark.\nThe rest of Emberfall is still being drawn."; var t := hud.fade_to(1.0, 1.4); t.tween_property(hud.title, "modulate:a", 1.0, 0.8); t.tween_interval(5.0); t.tween_property(hud.title, "modulate:a", 0.0, 0.8)
	t.tween_callback(func(): if not has_meta("bot"): Game.fresh_start(); Game.travel("courtyard"))

func hint(k: String, msg: String) -> void: if not told.has(k): told[k] = true; hud.say(msg, 3.6)

func _physics_process(d: float) -> void:
	if still or not M: return
	var p := hero.global_position; quiet += d; Game.hp = hero.hp if hero.hp > 0 else Game.max_hp
	if hero.state in [Hero.S.HURT, Hero.S.ATTACK]: quiet = 0.0
	for x in things.duplicate():
		x.node.position.y = x.at.y + 0.09 * sin(Air.t * 2.4); if x.kind != "ember": x.node.rotation.y += d * 1.6
		if Vector2(p.x - x.at.x, p.z - x.at.z).length() < (2.0 if x.kind == "leap" else 0.8) and hero.state != Hero.S.DEAD: take(x)
	if hero.hp <= 0: return
	resting()
	if fight == "" and not Game.done.has("sealed") and within(M.sealed, 0.80): fight = "sealed"; wave = 0; seal("sealed", true); next_wave()
	if warden and is_instance_valid(warden) and not warden.dead:
		if fight == "" and within(M.ring, 0.80): fight = "ring"; seal("ring", true); warden.wake(); look = warden.global_position; hud.banner("The Bell Warden", "Keeper of the crossing", 1.8); hud.show_boss(warden, "The Bell Warden")
		if fight == "ring":
			look = warden.global_position
			if warden.second and not told.has("pack"): told.pack = true; for q in [Vector3(-3.5, 0, 4), Vector3(4, 0, -3.5)]: var at := keep(flat(M.ring) + q, 1.0); Fx.mark(at, 0.9, 1.0); get_tree().create_timer(1.0, false).timeout.connect(func(): if fight == "ring": Fx.dust(at, 14, 3.0); spawn(at).go(Beast.S.STALK))
	elif fight == "" and Game.done.has("warden") and look != Vector3.INF and not hero.frozen: look = Vector3.INF
	if Game.leap and hero.leaps == 0 and p.z < 11.5 and p.z > 9.0 and absf(p.x - 58.5) < 1.6: hint("leap", "Roll into the gap")
	if not Game.done.has("burnt") and is_instance_valid(ivy_wall):
		var c := flat(M.ivy_gate); var near := p.distance_to(c)
		if near < 2.6 and not Game.ember and fight == "": hint("ivy", "Too thick to cut. It wants fire.")
		if near < 3.0 and Game.ember and hero.state == Hero.S.ATTACK and hero.facing.z < 0.2: burn_ivy()
	if not leaving and p.z < 12.6 and p.x < 13.0: finish()
