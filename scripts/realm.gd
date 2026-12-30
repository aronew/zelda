class_name Realm extends Area
## What big places share: braziers, things to pick up, foes and waves, sealed courts, secrets, and ways out. What happens where is up to each place.
var props: Node3D; var beast := preload("res://scenes/beast.tscn"); var gates := {}; var fires: Array = []; var things: Array = []; var M: Dictionary
var fight := ""; var wave := 0; var left := 0; var waves: Array = []; var leaving := false; var drums: AudioStreamPlayer; var told := {}; var quiet := 0.0; var lamps: Array = []

func begin() -> void:
	Sfx.loop("fight", -60).volume_db = -60.0; M = data.mark; props = load("res://assets/models/props.glb").instantiate(); seed(Time.get_ticks_usec() if not OS.get_cmdline_user_args().has("--bot") else 7)
	for p in M.rest:
		var b := prop("Brazier", flat(p)); solid(flat(p), Vector3(0.8, 2, 0.8)); fires.append({"at": flat(p), "node": b, "lit": false})
		if Game.rest != null and Game.rest.distance_to(flat(p)) < 2.0: light(fires[-1])
	for k in M:
		if not k.begins_with("gates_"): continue
		var g: String = k.substr(6); gates[g] = []
		for a in M[k]: var n := prop("Gate", flat(a)); n.rotation.y = deg_to_rad(a[2]); n.position.y = -2.4; var s := solid(flat(a), Vector3(4.6, 3, 0.5), deg_to_rad(a[2])); s.collision_layer = 0; gates[g].append([n, s])
	for l in M.get("lamps", []): var w := Waylamp.new(); add_child(w); w.setup(self, l); lamps.append(w)
	open_up()
func open_up() -> void: pass

func prop(n: String, at: Vector3) -> Node3D: var p: Node3D = props.get_node(n).duplicate(); add_child(p); p.position = at; return p
func solid(at: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); b.position = at + Vector3.UP * size.y / 2; b.rotation.y = yaw; add_child(b); return b


func raven(at: Vector3) -> Raven: var r := Raven.new(); r.position = at; add_child(r); r.slain.connect(dropped.bind(r)); return r
func spawn(at: Vector3, alpha := false) -> Beast:
	var b: Beast = beast.instantiate(); b.alpha = alpha; b.position = at; b.facing = Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(); add_child(b); b.slain.connect(dropped.bind(b)); return b
func bloom(at: Vector3) -> Bloom: var b := Bloom.new(); b.setup(props.get_node("Bloom").duplicate()); b.position = at; add_child(b); b.slain.connect(dropped.bind(b)); return b
func foe(b: Foe, model: Node3D, at: Vector3, radius: float) -> Foe: b.setup(model, radius); b.position = at; b.facing = Vector3(randf() - 0.5, 0, 1).normalized(); add_child(b); b.slain.connect(dropped.bind(b)); return b
func guard(at: Vector3, look_at := 0.0) -> Guard: var g: Guard = foe(Guard.new(), load("res://assets/models/guard.glb").instantiate(), at, 0.34); g.turn_to(deg_to_rad(look_at)); return g
## One of a wave: it lands, and it is awake.
func arrive(kind: String, at: Vector3) -> Node3D:
	if kind == "bloom": Sfx.play("thorns", -6); var o := bloom(at); o.reach = 14.0; return o
	if kind == "guard": var g := guard(at); g.wake(); return g
	if kind == "raven": Sfx.play("caw", -4, 0.1); var r := raven(at); r.h = 5.0; return r
	if kind == "alpha": var a := spawn(at, true); a.go(Beast.S.HOWL); return a
	var b := spawn(at); b.model.scale = Vector3(1.3, 0.3, 1.3); b.go(Beast.S.STALK); return b
func bounty(p: Vector3) -> void: if ground(p) > 0.3 and hero.hp < Game.max_hp: thing("sip", Vector3(p.x, 0.5, p.z))
func dropped(b: Node3D) -> void:          # the hurt are helped more often
	var p := b.global_position; if randf() < (0.30 if hero.hp <= 3 else 0.07) and hero.hp < Game.max_hp and ground(p) > 0.3: get_tree().create_timer(0.6).timeout.connect(func(): thing("sip", p + Vector3(0, 0.5, 0)))
func found(_n: String) -> void: pass

# ------------------------------------------------------------------ things to pick up
func thing(kind: String, at: Vector3) -> void:
	var n: Node3D
	if kind.begins_with("heart") or kind == "sip": n = props.get_node("Heart").duplicate(); add_child(n); n.scale = Vector3.ONE * (0.55 if kind == "sip" else 1.0)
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
	if x.kind == "sip": heal(2); Sfx.play("heal", -9); Fx.burst(at, Color("#d64235"), 8, 3.0, 0.04)
	elif x.kind.begins_with("heart"): Game.done[x.kind] = true; Game.max_hp += 2; hud.add_hearts(); heal(99); Sfx.play("heal"); Fx.shake(0.2); Fx.burst(at, Color("#d64235"), 26, 5.0, 0.05); hud.banner("A Whole Heart", "You can take one more blow than before.", 2.4)
	else: gift(x.kind, at)
func gift(_kind: String, _at: Vector3) -> void: pass

func heal(n: int) -> void: hero.hp = mini(Game.max_hp, hero.hp + n); Game.hp = hero.hp; hud.set_hp(hero.hp)

# ------------------------------------------------------------------ rest
func light(f: Dictionary) -> void:
	for o in fires: if o.lit: o.lit = false; o.flame.queue_free(); o.lamp.queue_free()
	f.lit = true; f.flame = flame(f.at + Vector3(0, 0.98, 0), 0.8); f.lamp = lamp(f.at + Vector3(0, 1.7, 0.3), Color("#ff9a3c"), 3.8, 0.6)

func kindled() -> bool: return fight == "" and fires.any(func(f): return f.lit and hero.global_position.distance_to(f.at) < 2.3)
func feed() -> void: if hero.state == Hero.S.MOVE and not leaving: hud.add_child(Feed.new())
func resting() -> void:
	if kindled() and Game.cinders >= 30 and Game.gifts.size() < Feed.GIFTS.size(): hint("feed", "The fire is hungry. %s: feed it." % ("Tap LANTERN" if hud.touch else "L"))
	if Game.fuel >= 1.0 and hero.hp <= Game.max_hp - 3: hint("drink", "Your lantern drank from them. Hold %s to heal." % ("LANTERN" if hud.touch else "L"))
	if Game.fuel >= Game.deep() - 0.01: hint("full", "A full lantern sets a held swing on fire.")
	for f in fires:
		if hero.global_position.distance_to(f.at) > 1.5 or fight: continue
		if not f.lit: light(f); Sfx.play("burn", -8); Game.rest = keep(f.at + Vector3(0, 0, 1.0), 0.5); hud.say("The fire will remember you.", 2.4); hud.chart_mark(f.at); heal(99); Sfx.play("heal", -8)
		elif hero.hp < Game.max_hp and quiet > 2.5: heal(99); Sfx.play("heal", -8)

# ------------------------------------------------------------------ sealed courts
func within(a: Array, k: float) -> bool: var p := hero.global_position; return Vector2((p.x - a[0]) / (a[2] * k), (p.z - a[1]) / (a[3] * k)).length() < 1.0
func seal(g: String, shut: bool) -> void:
	Sfx.play("thorns"); Fx.shake(0.35)
	for x in gates[g]:
		x[1].collision_layer = 1 if shut else 0; Fx.dust(x[0].position * Vector3(1, 0, 1), 14, 2.6)
		create_tween().tween_property(x[0], "position:y", 0.0 if shut else -2.4, 0.45).set_trans(Tween.TRANS_BACK if shut else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if shut else Tween.EASE_IN)
	var a: Array = M[g]; pen = Vector4(a[0], a[1], a[2], a[3]) if shut else Vector4.ZERO; zoom = 22.5 if shut else DIST; drums = Sfx.loop("fight", -60); create_tween().tween_property(drums, "volume_db", -11.0 if shut else -60.0, 1.0 if shut else 2.5)


var coming := false
func battle(g: String, list: Array) -> void: fight = g; wave = 0; left = 0; waves = list; seal(g, true); next_wave()
func next_wave() -> void:
	var list: Array = waves[wave]; wave += 1; left += list.size(); coming = false
	for i in list.size():
		var kind: String = list[i][0]; var at := Vector3(list[i][1], 0, list[i][2]); get_tree().create_timer(0.3 + 0.28 * i, false).timeout.connect(func():
			Fx.mark(at, 0.9, 0.7); await get_tree().create_timer(0.7, false).timeout
			Fx.dust(at, 14, 3.0); Fx.shake(0.25); Sfx.play("land", -2); Air.shock(at, 0.7); arrive(kind, at).slain.connect(one_down))

func one_down() -> void:
	left -= 1
	if waves.is_empty(): return
	if wave < waves.size():             # the next ones do not wait for the last of these
		if not coming and left <= (1 if waves[wave - 1].size() > 2 else 0): coming = true; get_tree().create_timer(0.35, false).timeout.connect(next_wave)
	elif left <= 0:
		var g := fight; fight = ""; waves = []; Game.done[g] = true; var a: Array = M[g]
		get_tree().create_timer(1.0, false).timeout.connect(func(): seal(g, false); Sfx.play("rune", -2); hud.say("The thorns draw back.", 2.4); thing("sip", Vector3(a[0], 0.5, a[1])); Fray.spill(Vector3(a[0], 0, a[1]), 12); won(g))
func won(_g: String) -> void: pass

func hint(k: String, msg: String) -> void: if not told.has(k): told[k] = true; hud.say(msg, 3.6)

func note(msg: String) -> void: if not told.has(msg): told[msg] = true; hud.tell(msg, 4.5)
## A lamp caught. How many of this place burn now?
func lamp_lit(_w: Waylamp) -> void: pass
func lamps_burning() -> int: return lamps.filter(func(w): return w.lit).size()

func go_out(e: Dictionary) -> void:
	leaving = true; hero.frozen = true; hero.invuln = 99.0; Game.hp = hero.hp; var t := hud.fade_to(1.0, 0.7); t.tween_interval(0.25); t.tween_callback(func(): if not has_meta("bot"): Game.travel(e.to, e.entry))

func _physics_process(d: float) -> void:
	if still or not M: return
	var p := hero.global_position; quiet += d; Game.hp = hero.hp if hero.hp > 0 else Game.max_hp
	if hero.state in [Hero.S.HURT, Hero.S.ATTACK]: quiet = 0.0
	for x in things.duplicate():
		x.node.position.y = x.at.y + 0.09 * sin(Air.t * 2.4); if x.kind != "ember": x.node.rotation.y += d * 1.6
		if Vector2(p.x - x.at.x, p.z - x.at.z).length() < (2.4 if x.kind == "leap" else 0.8) and hero.state != Hero.S.DEAD: take(x)
	if hero.hp <= 0: return
	resting(); happen(p)
	for n in M.get("notes", []): if fight == "" and Vector2(p.x - n[0], p.z - n[1]).length() < n[2]: note(n[3])
	if fight == "" and not leaving:
		for k in data.exits: var b: Array = data.exits[k].box; if p.x > b[0] and p.x < b[2] and p.z > b[1] and p.z < b[3]: go_out(data.exits[k]); return
func happen(_p: Vector3) -> void: pass
