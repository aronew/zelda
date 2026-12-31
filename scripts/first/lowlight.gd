class_name Lowlight extends Field
## The first area: four rooms in a loop, laid out by the kit's generator (art/levels/area_one.json, rooms 0 to 3) and redrawn as ground in art/levels/lowlight.py.
## They took the great fire. The loop leads past walls of thorns that only fire can open; at its far end a ring closes round you, and behind it the fire is waiting.
## Every place starts cold and half dead. Deal with what lives there and its lamps catch, the ravens come back, and it stays lit and quiet for good.
## How bright and what colour it is goes by where you stand, never by a line you cross: the next place is always already a little here.
const COLD := {"sun": 0.21, "sky": 0.095, "reach": Vector2(0.80, 0.60), "tint": Color(0.80, 0.86, 1.0)}
const WARM := {"sun": 0.37, "sky": 0.165, "reach": Vector2(1.02, 0.80), "tint": Color(0.98, 0.90, 0.78)}
const FIRE := Color("#ff9a3c")
## what the cold looks like in each place
const OWN := {"leaf": Color(1.0, 0.84, 0.74), "upper": Color(1.0, 0.88, 0.80), "home": Color(0.96, 0.92, 0.94), "yard": Color(0.76, 0.98, 0.82), "roost": Color(0.88, 0.80, 1.04), "ring": Color(1.04, 0.80, 0.80), "fire": Color(1.10, 0.88, 0.70), "nook": Color(0.80, 0.92, 1.10), "graves": Color(0.66, 0.88, 1.22)}
const MIST := [Vector3(0.082, 0.100, 0.118), Vector3(0.052, 0.112, 0.168)]
const NIGHT := [Vector3(0.070, 0.074, 0.084), Vector3(0.046, 0.070, 0.112)]
const CARDS := {
	"fire": ["The Burning Dash", "Dash through thorns and they burn."],
	"raven": ["A Raven", "It stays with you, and in a fight it knocks one of them down."],
	"glove": ["Smith's Glove", "What you strike flies further, and off one more wall."],
	"candle": ["The Fat Candle", "Every fourth spark is a great one, and goes right through."],
	"mirror": ["Hand Mirror", "Dash through a shot and it flies back."],
	"cup": ["Tin Cup", "Three lights brought home mend a flame, not four."],
	"flame": ["A Third of a Flame", "Three of these make you one flame stronger."]}
var M: Dictionary
var things: Node3D
var lamps: Array[Postlamp] = []
var rings: Array[Ring] = []
var walls: Array[Thorns] = []
var finds: Array[Find] = []
var friends: Array[Friend] = []
var jars: Jars
var blaze: Blaze
var hedge: Thicket                           # the branches before the great fire
var cage: Node3D                             # and the ones round it
var great: Node3D
var where := ""
var bright := {}                             # place -> how alight it is now
var far_t := 0.0                             # how long you have been away from whoever is up
var look_dist := 20.0
var birds := {}                              # raven -> the place it belongs to
var save_t := -1.0
var time_ := 0.0

func _enter_tree() -> void:
	Game.place = "lowlight"; Game.entry = ""; Game.leap = false; Game.ember = false; litter_most = 600; super()

func is_done(k: String) -> bool: return Game.done.has(k)
func mark_done(k: String) -> void: Game.done[k] = true; save_t = 0.4
func solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); b.position = at + Vector3.UP * size.y * 0.5; add_child(b); return b
func place_at(p: Vector3) -> String:
	for q in M.places: if p.x > q.zone[0] and p.z > q.zone[1] and p.x < q.zone[2] and p.z < q.zone[3]: return q.id
	return ""
## The fights of a place, by the key that says they are won.
func works_of(place: String) -> Array: return M.groups.filter(func(g: Dictionary) -> bool: return g.place == place).map(func(g: Dictionary) -> String: return "group_" + g.id) + M.arenas.filter(func(a: Dictionary) -> bool: return a.place == place).map(func(a: Dictionary) -> String: return "arena_" + a.id)
func dealt_with(place: String) -> bool: return works_of(place).all(is_done)
func ring_on() -> Ring:
	for r in rings: if r.closed(): return r
	return null
func at_ease() -> bool: return not fighting and not over and not me.frozen and me.hp > 0 and look == Vector3.INF and not get_tree().paused
func hidden(p: Vector3) -> bool: return data.covers.any(func(c: Dictionary) -> bool: return not is_done("cover_" + c.name) and absf(p.x - c.zone[0]) < c.zone[2] and absf(p.z - c.zone[1]) < c.zone[3])
func found_of() -> Array: return [M.finds.filter(func(f: Dictionary) -> bool: return is_done("found_" + f.id)).size() + int(is_done("burning")), M.finds.size() + 1]

# ------------------------------------------------------------------ what stands ready
func dress() -> void:
	M = data.mark; super(); calm = 19.0; dist = 19.0; things = load("res://assets/models/lowlight_things.glb").instantiate()
	for p in M.leaves: lay("wick", flat(p), -1, true)
	for p in M.bushes: lay("burr", flat(p), -1, true)
	for g in M.groups.size(): if not is_done("group_" + M.groups[g].id): set_group(g)
	for i in M.arenas.size(): var r := Ring.new(); add_child(r); r.setup(self, M.arenas[i], M.groups.size() + i); rings.append(r)
	for t in M.thorns: var n := Thorns.new(); add_child(n); n.setup(self, t); walls.append(n)
	for l in M.lamps: var n := Postlamp.new(); add_child(n); n.setup(self, l); lamps.append(n)
	for f in M.finds: var n := Find.new(); add_child(n); n.setup(self, f); finds.append(n)
	jars = Jars.new(); add_child(jars); jars.setup(self, M.jars); blaze = Blaze.new(); blaze.world = self; add_child(blaze)
	hedge = Thicket.new(); add_child(hedge); var list := []; for k in 7: list.append([flat(M.branches.at) + Vector3(-2.94 + 0.98 * k, 0, 0.18 * (k % 2)), 0.0, randf_range(0.98, 1.2), k % 4, randf(), 1.0])
	hedge.setup(list, things); hedge.stand(not is_done("arena_fire"), 0.0)
	cage = things.get_node("Cage").duplicate(); add_child(cage); cage.position = flat(M.fire); solid(cage.position, Vector3(1.7, 1.2, 1.5))
	if is_done("burning"): open_ribs(cage, 0.0)
	else: great = great_light(cage.position + Vector3.UP * 1.25)
	solid(flat(M.hearth), Vector3(2.0, 0.9, 1.5)); hearth_fire(hearth_size())
	for f in M.finds: if f.kind == "raven" and is_done("found_" + f.id): befriend(me.global_position + Vector3(-3, 4, -2))
	equip()
	for q in M.places: bright[q.id] = brightness(q.id)
	for c in get_tree().get_nodes_in_group("birds"):
		if not c is Crow: continue
		birds[c] = place_at(c.home); if birds[c] != "roost" and not lively(birds[c]): c.act = "gone"; c.visible = false; c.t = 1e9

func set_group(g: int) -> void: for q in M.groups[g].who: lay(q[0], Vector3(q[1], 0, q[2]), g, false)
func begin() -> void:
	Sfx.loop("drums", -60)
	if not is_done("arrived"): mark_done("arrived"); mark_done("seen_landing"); hud.banner("Lowlight", "They took the great fire. Take it back.", 3.2)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--play="): add_child(load("res://scripts/first/dev_low.gd").new())

## What you have found is what you can do.
func equip() -> void:
	var has := func(k: String) -> bool: return is_done("found_" + k)
	throw_more = int(has.call("glove")); me.candle = has.call("candle"); me.mirror = has.call("mirror"); me.share = 3 if has.call("cup") else 4; me.aflame = is_done("burning")
	var n: int = Kindler.FULL + thirds() / 3; if n != me.flames: me.flames = n; me.hp = n; me.hp_changed.emit(n)
func thirds() -> int: return M.finds.filter(func(f: Dictionary) -> bool: return f.kind == "flame" and is_done("found_" + f.id)).size()
func befriend(p: Vector3) -> void: var f := Friend.new(); add_child(f); f.setup(self, friends.size(), p); friends.append(f)

# ------------------------------------------------------------------ fights
func turn_of(g: int) -> bool: return not get_tree().paused and look == Vector3.INF and not ring_on() and super(g)
func one_less(o: Small) -> void:
	super(o); if o.group >= M.groups.size(): return                       # the ring counts its own
	var left := alive(); if not left.any(func(q: Small) -> bool: return q.up() or q.delay > 0.0): fighting = false
	if left.any(func(q: Small) -> bool: return q.group == o.group): return
	var g: Dictionary = M.groups[o.group]; mark_done("group_" + g.id); await get_tree().create_timer(0.9, false).timeout; catch_lamps("group", g.id, g.place)
func catch_lamps(key: String, id: String, place: String) -> void:
	for l in lamps: if l.d.get(key) == id: l.kindle(); await get_tree().create_timer(0.35, false).timeout
	if dealt_with(place): wake_place(place)
func ring_won(r: Ring) -> void:
	fighting = false; me.guard = maxf(me.guard, 1.0); await get_tree().create_timer(0.8, false).timeout; catch_lamps("arena", r.d.id, r.d.place)
	if not r.d.has("opens"): return
	await get_tree().create_timer(0.9, false).timeout; show_place(flat(M.branches.at) + Vector3(0, 0, -1.5), 18.0, 2.9); await get_tree().create_timer(1.15, false).timeout
	hedge.stand(false, 1.5); Sfx.play("loosen", 1, 0.03); Sfx.play("groan", -6, 0.05); Fx.shake(0.3)
func forget(o: Small) -> void: pack.erase(o); foes.erase(o); o.sweep_up()
## A mark on the stone where something is about to come down.
func omen(p: Vector3, r: float, time: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * r * 2.0; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/omen.gdshader"); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p + Vector3.UP * 0.055
	var tw := m.create_tween(); tw.tween_method(func(v: float) -> void: s.set_shader_parameter("life", v), 0.0, 1.0, time); tw.tween_interval(0.06); tw.tween_callback(m.queue_free); return m

func lively(place: String) -> bool:
	return dealt_with(place) if not works_of(place).is_empty() else lamps.any(func(l: Postlamp) -> bool: return l.lit and place_at(l.position) == place)
func wake_place(place: String) -> void:
	for c in birds: if birds[c] == place and c.act == "gone": c.t = randf_range(0.2, 3.2)
	Air.gust(1.0)

# ------------------------------------------------------------------ what your dash and your sparks do to things
func brush_by(p: Vector3, r: float, dir: Vector3) -> void: if jars: jars.sweep(p, r, dir)
func dash_begins() -> void: if me.aflame: blaze.begin()
func dash_over(p: Vector3, way: Vector3) -> void:
	jars.sweep(p + way * 0.45, 0.62, way); if not me.aflame: return
	blaze.lay(p); for t in walls: if not t.gone and t.away(p + way * 0.75) < 0.35: t.catch_fire(p)
func stone_hit(what: Object, b: Bolts.Bolt) -> void:
	if what.has_meta("jar"): jars.smash(what.get_meta("jar"), b.v.normalized())
	elif what.has_meta("thorns"): (what.get_meta("thorns") as Thorns).struck(b.p)
func burnt(t: Thorns) -> void: if t.d.id == "home": hud.tell("The short way home is open.", 2.4)
## A light that was kept in something comes to your lantern, like the ones they took.
func light_home(p: Vector3) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 1.0); q.center_offset = Vector3(0, 0.36, 0); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/wisp.gdshader"); s.set_shader_parameter("tear", 1.0); s.set_shader_parameter("warm", 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p; m.scale = Vector3.ONE * 0.55
	var bow := Vector3(randf_range(-1.2, 1.2), randf_range(1.4, 2.2), randf_range(-0.6, 0.6)); var tw := m.create_tween(); tw.tween_interval(0.10)
	tw.tween_method(func(k: float) -> void: m.global_position = p.lerp(me.lan.global_position, k * k) + bow * sin(PI * k) * (1.0 - 0.3 * k), 0.0, 1.0, 0.65); tw.tween_callback(func() -> void: me.gather(); m.queue_free())

# ------------------------------------------------------------------ the great fire
func open_ribs(n: Node3D, time: float) -> void:
	for i in 8:
		var r: Node3D = n.get_node("Rib%d" % i); var out := Vector3(r.position.x, 0, r.position.z).normalized(); var ax := Vector3.UP.cross(out); var how := func(a: float) -> void: r.basis = Basis(ax, a)
		if time <= 0.0: how.call(1.75 + 0.1 * (i % 3)); continue
		var tw := create_tween(); tw.tween_interval(0.10 + 0.07 * ((i * 3) % 8)); tw.tween_method(how, 0.0, 1.75 + 0.1 * (i % 3), time).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
func great_light(p: Vector3) -> Node3D:
	var n := Node3D.new(); add_child(n); n.position = p; for q in [[0.0, 0.0, 1.35], [0.06, 0.10, 0.85], [-0.10, 0.02, 0.70]]: var f := flame(Vector3.ZERO, q[2]); (f.material_override as ShaderMaterial).shader = load("res://shaders/wildfire.gdshader"); f.reparent(n, false); f.position = Vector3(q[0], -0.40 + q[1], 0.02 * q[2])
	var l := lamp(Vector3.ZERO, Color("#ffb45e"), 10.0, 1.25); l.reparent(n, false); l.position = Vector3(0, 0.4, 0.5); embers(p, 12, Color("#ffb45e"), 0.04, Vector3(0.3, 0.2, 0.3), 1.4); n.set_meta("sparks", blown[-1]); return n
func take_fire() -> void:
	var n := great; great = null; me.frozen = true; me.guard = 9.0; me.facing = me.flat_to(n); look = me.global_position.lerp(n.position, 0.5); look.y = 0; look_dist = 12.5; Sfx.play("loosen", 1, 0.03); Fx.shake(0.35); await get_tree().create_timer(0.45, false).timeout
	open_ribs(cage, 0.7); Fx.dust(cage.position, 14, 3.4); await get_tree().create_timer(0.75, false).timeout
	mark_done("burning"); (n.get_meta("sparks") as CPUParticles3D).emitting = false; Sfx.play("roar", 1, 0.03); Fx.shake(0.5); Air.shock(n.position, 1.4); Air.gust(1.0); take({"kind": "fire", "id": "fire"}, n, n.position)

## You hold it up, the world waits, and one sentence says what it does.
func take(d: Dictionary, n: Node3D, from: Vector3) -> void:
	me.frozen = true; me.holding = true; me.velocity = Vector3.ZERO; me.facing = Vector3(0, 0, 1); me.guard = 9.0; look = me.global_position + Vector3(0, 0, -0.7); look_dist = 11.5; Sfx.play("keepsake", 2, 0.02); Fx.burst(from + Vector3.UP, Color("#ffb45e"), 26, 4.5, 0.045, Vector3.UP, 90.0, -1.0, 1.0)
	if d.kind == "raven": befriend(from + Vector3.UP * 0.8)
	if n: var tw := n.create_tween(); tw.tween_property(n, "global_position", me.global_position + Vector3(0, 2.25, 0.15), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); n.rotation = Vector3.ZERO
	await get_tree().create_timer(0.5, false).timeout; var c: Array = CARDS[d.kind].duplicate(); var th := thirds()
	if d.kind == "raven" and friends.size() > 1: c = ["Another Raven", "They take turns."]
	if d.kind == "flame" and th % 3 == 0: c = ["One Flame More", "Three thirds, and you burn a little longer."]
	elif d.kind == "flame": c[1] += "  %d of 3" % (th % 3)
	hud.show_gift(c[0], c[1]); await hud.gift_shut
	if n: Sfx.play("whome", -2, 0.05); var tw := n.create_tween().set_parallel(); tw.tween_property(n, "global_position", me.lan.global_position, 0.28).set_ease(Tween.EASE_IN); tw.tween_property(n, "scale", n.scale * 0.1, 0.28).set_ease(Tween.EASE_IN); tw.chain().tween_callback(n.queue_free)
	equip(); me.holding = false; me.frozen = false; me.guard = 1.0; me.warm_up(); look = Vector3.INF; mark_done("took_" + d.id)

func hearth_size() -> int: return 2 if is_done("hearth_home") else 1 if is_done("hearth_small") else 0
func hearth_fire(n: int) -> void:
	for f in get_tree().get_nodes_in_group("hearthfire"): blown = blown.filter(func(e: Node) -> bool: return e != f); f.queue_free()
	if n == 0: return
	var c := flat(M.hearth); var big := [0.0, 0.62, 2.3][n] as float
	for q in [[0.0, 0.0, 1.5], [-0.55, 0.15, 0.95], [0.6, 0.1, 1.05], [0.1, 0.4, 0.8]]: flame(c + Vector3(q[0] * minf(1.0, 0.4 + 0.3 * n), 0.55, q[1]), q[2] * big).add_to_group("hearthfire")
	var l := lamp(c + Vector3(0, 2.3, 0.7), FIRE, 5.0 + 5.0 * n, 0.75 + 0.4 * n); l.add_to_group("hearthfire"); embers(c + Vector3.UP * 0.8, 5 + 6 * n, Color("#ffb45e"), 0.04, Vector3(0.6, 0.2, 0.6), 1.7); blown[-1].add_to_group("hearthfire")
## The fire comes home.
func bring_home() -> void:
	mark_done("hearth_home"); var p := flat(M.hearth); me.frozen = true; me.guard = 9.0; me.facing = (p - me.global_position).normalized(); look = p + Vector3(0, 0, 0.8); look_dist = 18.0
	var n := great_light(me.lan.global_position); n.scale = Vector3.ONE * 0.4; var a := n.position; var b := p + Vector3.UP * 1.3; var tw := create_tween(); tw.tween_method(func(u: float) -> void: n.position = a.lerp(b, u) + Vector3(0, 2.4, 0) * sin(PI * u); n.scale = Vector3.ONE * (0.4 + 0.8 * u), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN); await tw.finished
	var e: Node = n.get_meta("sparks"); blown = blown.filter(func(q: Node) -> bool: return q != e); e.queue_free(); n.queue_free(); hearth_fire(2); Sfx.play("roar", 3, 0.03); Fx.shake(0.7); Air.gust(1.0); Air.shock(p, 1.8); Fx.burst(p + Vector3.UP, Color("#ffb45e"), 46, 7.0, 0.05, Vector3.UP, 90.0, -1.0, 1.2); get_tree().call_group("litter", "gust", p, 7.0, 6.0)
	for l in lamps: if place_at(l.position) == "home": l.kindle(); l.said = false
	for c in birds: if birds[c] == "home" and c.act == "gone": c.t = randf_range(0.2, 2.4)
	hud.banner("The Hearth Burns", "It was gone for a long time.", 2.6); await get_tree().create_timer(2.6, false).timeout; look = Vector3.INF; me.frozen = false; me.guard = 1.0

# ------------------------------------------------------------------ you
func rest_at(l: Postlamp) -> void: set_rest(keep(l.position + Vector3(0, 0, 1.2), 0.7))
func set_rest(p: Vector3) -> void: if Game.rest == null or p.distance_to(Game.rest) > 0.5: Game.rest = p; save_t = 0.4
func show_place(p: Vector3, far: float, time: float) -> void: look = p; look_dist = far; me.guard = maxf(me.guard, time + 0.6); await get_tree().create_timer(time, false).timeout; if look == p: look = Vector3.INF
func told(id: String) -> void:
	if id != "saw" or is_done("saw_fire") or is_done("burning"): return
	await get_tree().create_timer(2.6, false).timeout; if not at_ease(): return
	mark_done("saw_fire"); Sfx.play("roar", -12, 0.05); show_place(flat(M.fire) + Vector3(0, 0, 0.8), 17.0, 3.4)
func found(_n: String) -> void: if not is_done("knows_leaves"): mark_done("knows_leaves"); hud.tell("Some leaves hide more than the ground.", 2.6)
func on_died() -> void:
	fighting = false; over = true; me.frozen = true; await get_tree().create_timer(1.25, true, false, true).timeout; await hud.fade_to(1.0, 0.35).finished
	if quiet: print("LOW died in %s, by %s" % [place_at(me.global_position), me.stats.by])
	come_back(); await get_tree().create_timer(0.15, true, false, true).timeout; hud.fade_to(0.0, 0.5)
## Up again at the last lamp you passed. What was dealt with stays dealt with.
func come_back() -> void:
	bolts.clear(); blaze.clear(); for r in rings: r.reset()
	for g in M.groups.size(): if not is_done("group_" + M.groups[g].id): put_back(g)
	over = false; fighting = false; loud = 0.0; clock = 0.0; me.stand_up(Game.rest if Game.rest != null else flat(M.spawn)); me.facing = Vector3(0, 0, -1); me.aim = me.facing; focus = me.global_position; lead = Vector3.ZERO; dist = calm
	for f in friends: f.position = me.global_position + Vector3(-2, 3, -1); f.go(Friend.S.FLY)
func put_back(g: int) -> void:
	for o in pack.duplicate(): if o.group == g: forget(o)
	set_group(g)

func _physics_process(d: float) -> void:
	if not me or still or not jars: return
	time_ += d; beat(d); for r in rings: r.tick(d)
	blaze.tick(d); var p := me.global_position; var at := place_at(p)
	if at != "" and at != where:
		where = at; if not is_done("seen_" + at): mark_done("seen_" + at); for q in M.places: if q.id == at and q.name != "": hud.banner(q.name, "", 1.8)
	# whoever is up and has lost you goes back to where it lay
	if not ring_on():
		var up := pack.filter(func(o: Small) -> bool: return o.up() and o.group < M.groups.size()); far_t = far_t + d if not up.is_empty() and up.all(func(o: Small) -> bool: return o.global_position.distance_to(p) > 19.0) else 0.0
		if far_t > 3.5: far_t = 0.0; fighting = false; var gs := {}; for o in up: gs[o.group] = true; for g in gs: put_back(g)
	var h := Vector2(p.x - M.hearth[0], p.z - M.hearth[1]).length()
	if h < 5.6 and at_ease():
		if hearth_size() == 0: mark_done("hearth_small"); hearth_fire(1); Sfx.play("catch", 0); hud.tell("A small one, for now. Rest here.", 2.6)
		elif me.aflame and hearth_size() == 1 and h < 4.6: bring_home()
		set_rest(flat(M.home)); if me.hp < me.flames: me.embers += 1; if me.embers > 40: me.embers = 0; me.hp += 1; me.hp_changed.emit(me.hp); Sfx.play("kindle", -3, 0.05)
	if great and at_ease() and is_done("arena_fire") and Vector2(p.x - M.fire[0], p.z - M.fire[1]).length() < 2.3 and me.mode == Kindler.M.RUN: take_fire()
	if at_ease() and not is_done("ended") and Vector2(p.x - M.end[0], p.z - M.end[1]).length() < 4.0: the_end()
	hud.note = line_now(p); save_t -= d; if save_t < 0.0 and save_t > -1.0: save_t = -1.0; Game.save()
## As far as it goes for now, and said plainly.
func the_end() -> void:
	mark_done("ended"); me.frozen = true; look = me.global_position + Vector3(2.0, 0, -0.8); look_dist = 21.0; await get_tree().create_timer(1.4, false).timeout; var n := found_of()
	hud.show_gift("The Edge of the Graves", "The graveyard comes next. It is not built yet, so this is the end for now.", "You found %d of %d things in Lowlight.%s" % [n[0], n[1], "  All of it." if n[0] == n[1] else "  The map shows the ones you have seen."]); await hud.gift_shut; me.frozen = false; look = Vector3.INF

## The one line, for as long as it is true.
func line_now(p: Vector3) -> String:
	if fighting or look != Vector3.INF or over: return ""
	for t in walls: if not t.gone and t.away(p) < 3.6: return "Thorns. The sword does not get through" if not me.aflame else "" if walls.any(func(o: Thorns) -> bool: return o.gone) else "Dash straight through the thorns"
	if hedge.to > 0.5 and p.distance_to(hedge.spots[3][0]) < 4.6: return "Black branches. What holds them up is on the other side of the yard"
	return "The graveyard is not built yet" if is_done("ended") and p.x > M.end[0] - 4.0 else ""

# ------------------------------------------------------------------ what you see
func track(d: float) -> void:
	if not me or not jars: super(d); return
	var r := ring_on(); var s := d / maxf(Engine.time_scale, 0.2)
	if look != Vector3.INF: dist = lerpf(dist, look_dist, 1.0 - exp(-2.6 * s)); aim_camera(look, dist, d, 3.4); lead = focus - me.global_position; lit_round()
	elif r:                                   # all of the ring you can have
		var p := me.global_position; p.y = 0; var pull := (r.mid - p) * Vector3(0.34, 0, 0.42) + me.aim * 0.5; lead = lead.lerp(pull, 1.0 - exp(-3.0 * s)); dist = lerpf(dist, 20.6 - (1.6 if me.mode == Kindler.M.CUT else 0.0), 1.0 - exp(-2.4 * s)); aim_camera(p + lead + Vector3(0, 0, -0.3), dist, d, 7.0); lit_round()
	else: track_small(d)
	colour(focus, d)
func danger() -> float: return maxf(super(), 0.62 if ring_on() else 0.0)

func brightness(place: String) -> float:
	if place == "graves": return 0.52
	if place == "home": return maxf(1.0 if hearth_size() == 2 else 0.42 if hearth_size() == 1 else 0.0, 0.12 + 0.55 * share_done(place))
	if works_of(place).is_empty(): return 0.85 if lively(place) else 0.28
	return 1.0 if dealt_with(place) else 0.12 + 0.55 * share_done(place)
func share_done(place: String) -> float: var k := works_of(place); return float(k.filter(is_done).size()) / k.size()
## Every place reaches a little beyond itself, so that the next one is already there when you walk towards it. Going back, the same.
func colour(p: Vector3, d: float) -> void:
	var sum := 0.0; var b := 0.0; var c := Vector3.ZERO; var graves := 0.0
	for q in M.places:
		bright[q.id] = move_toward(lerpf(bright[q.id], brightness(q.id), 1.0 - exp(-1.3 * d)), brightness(q.id), 0.01 * d)
		var z: Array = q.zone; var l := Vector2(maxf(0.0, maxf(z[0] - p.x, p.x - z[2])), maxf(0.0, maxf(z[1] - p.z, p.z - z[3]))).length(); if q.id == "graves": graves = 1.0 - smoothstep(0.0, 42.0, l)
		var k := pow(maxf(0.0, 1.0 - l / 13.0), 2.0) + 1e-5; var o: Color = OWN.get(q.id, Color.WHITE); sum += k; b += k * bright[q.id]; c += Vector3(o.r, o.g, o.b) * k
	b /= sum; c /= sum; var own := Color(c.x, c.y, c.z).lerp(OWN.graves, graves * 0.85); var warm := (WARM.tint as Color) * Color.WHITE.lerp(own, 0.35); var k := b * (1.0 - 0.6 * graves)
	sun.light_energy = lerpf(COLD.sun, WARM.sun, b); sun.light_color = ((COLD.tint as Color) * own).lerp(warm, k); sun.light_color.a = 1.0; env.ambient_light_energy = lerpf(COLD.sky, WARM.sky, b); light_r = COLD.reach.lerp(WARM.reach, b)
	env.ambient_light_color = Color(0.70, 0.76, 0.94).lerp(Color(0.50, 0.74, 1.08), graves); var m: Vector3 = MIST[0].lerp(MIST[1], graves); if m.distance_to(air_mist) < 0.0004: return
	air_mist = m; air_night = NIGHT[0].lerp(NIGHT[1], graves); RenderingServer.global_shader_parameter_set("mist_col", air_mist); RenderingServer.global_shader_parameter_set("night_col", air_night); var col := Color(m.x, m.y, m.z); env.background_color = col; abyss.albedo_color = col

## A heap that is only a heap. It burns up, and now and then something was kept under it.
func burn_up(o: Small) -> void:
	var p := o.global_position; Sfx.play("burn", -7, 0.12); if randf() < 0.34: light_home(p + Vector3.UP * 0.5)
	for i in 4: var f := flame(p + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.25, 0.3)), randf_range(0.8, 1.4)); (f.material_override as ShaderMaterial).shader = load("res://shaders/wildfire.gdshader"); var tw := f.create_tween(); tw.tween_property(f, "scale", Vector3.ONE, 0.16).from(Vector3.ONE * 0.05); tw.tween_interval(randf_range(0.4, 0.8)); tw.tween_property(f, "scale", Vector3.ONE * 0.02, 0.45); tw.tween_callback(f.queue_free)
	var td := o.create_tween(); td.tween_property(o.model, "scale", Vector3(0.9, 0.05, 0.9) * o.model.scale, 0.7).set_ease(Tween.EASE_IN); td.tween_callback(o.hide)
