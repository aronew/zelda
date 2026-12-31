class_name Small extends Creature
## What the small ones share. Each lies about as something ordinary, wakes with its group, has one attack, and comes apart when it is beaten.
## Two beats: a blow (or a dash through it, or its own mistake) puts it on its back, the next one sends it flying, and whoever it meets goes down too. What a flying one kills flies as well.
## A new one: extend this, build it with settle(), and give it rise(), tick(), busy() and a picture. first.gd decides where it lies.
signal fell(w: Small)
var group := 0
var bait := false                  # only what it looks like
var lights := 1                    # how many it has taken. One cut, one light
var purse := 3                     # teeth in it
var delay := 0.0                   # the others of its group rise a moment later
var t := 0.0
var facing := Vector3(0, 0, 1)
var shove := Vector3.ZERO
var nudged := 0.0                  # shoved a moment ago, and in which direction
var pushed := Vector3.ZERO
var wait := 0.0
var rest_t := 1.0                  # until it may attack again
var goal := Vector3.ZERO
var side := 1.0
var over_edge := false
var sink := 0.0
var model: Node3D
var j := {}
var mats: Array[ShaderMaterial] = []
var wisp: MeshInstance3D
var pool: MeshInstance3D
var flare := 0.0
var flash := 0.0
var squash := 0.0
var limp := 1.0                    # how long it stays down
var husk := {}                     # struck by the sword: from here on it is a thing that flies
var parts: Array = []              # what it falls into
var scraps: Array[Dictionary] = []
var crumbs := [Color("#5c2e2d"), Color("#74383a"), Color("#191517")]

func settle(w: Node3D, at: Vector3, group_: int, bait_: bool, file: String, names: Array, r: float, tall: float) -> void:
	world = w; group = group_; bait = bait_; collision_layer = 0; collision_mask = 1; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; add_to_group("beasts"); global_position = at; facing = Vector3(0, 0, 1).rotated(Vector3.UP, randf_range(-0.8, 0.8)); side = -1.0 if randf() < 0.5 else 1.0
	var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = r; cap.height = tall; c.shape = cap; c.position.y = tall * 0.5 + 0.05; add_child(c)
	model = load("res://assets/models/%s.glb" % file).instantiate(); add_child(model); for n: String in names: j[n] = model.find_child(n, true, false)
	mats = Fx.own_materials(model, 0.50); model.rotation.y = atan2(facing.x, facing.z); wisp = flame(); wisp.visible = false
	pool = MeshInstance3D.new(); var f := PlaneMesh.new(); f.size = Vector2(2, 2); pool.mesh = f; var g := ShaderMaterial.new(); g.shader = load("res://shaders/pool.gdshader"); pool.material_override = g; pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pool.top_level = true; add_child(pool); pool.visible = false
func flame() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 1.0); q.center_offset = Vector3(0, 0.36, 0); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/wisp.gdshader"); s.set_shader_parameter("tear", 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; add_child(m); m.set_instance_shader_parameter("seed_", randf() * 9.0); return m
## The warning on the stone: a round shadow, or a road.
func sign_() -> Array:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(2, 2); m.mesh = p; var s := ShaderMaterial.new(); s.shader = load("res://shaders/omen.gdshader"); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; add_child(m); m.visible = false; return [m, s]

func rise() -> void: pass
func busy() -> bool: return false                         # it is attacking: the others wait their turn
func open() -> bool: return false                         # it is down: the sword can have it
func named() -> String: return ""                         # its state, for tests
func up() -> bool: return not asleep and not dead
func shows() -> bool: return stands() and not asleep
func can_be_struck() -> bool: return stands() or bait and not dead
func bowled(dir: Vector3, n: float) -> void:              # one of its own has flown into it, or rolled
	if not stands(): return
	if asleep: world.stir(self); rise()
	flash = 1.0; Fx.blood.hit(global_position + Vector3.UP * 0.6, dir, 0.8); hurt(n, dir * 7.5)
	if not dead: topple(dir)
## What this does not survive, it does not lie down from either: it flies.
func hurt(n: float, push: Vector3) -> void:
	hp -= n; if hp > 0.0: return
	shove = push; if over_edge or push.length() < 0.1: finish()
	else: fling(push.normalized())

## The sword. On its feet it goes over; asleep, or on its back, or worn out, it flies.
func blow(dir: Vector3, on: Vector3, n: float, great: bool) -> bool:
	if bait: dead = true; emptied(); world.burst_open(self, dir); return false
	if great or asleep or open() or n >= hp:
		if asleep: world.stir(self); rise()
		flash = 1.3; Fx.blood.hit(global_position + Vector3.UP * 0.8, dir, 1.3 if great else 1.0); Fx.blood.stain(global_position + dir * 0.6, 0.8, dir); Sfx.play("wet", -5); world.hud.mark(true)
		fling(on, 1.7 if great else 1.0); return true
	chip(dir, global_position + Vector3.UP * 0.7, false, 0.0); hp -= n; Fx.blood.hit(global_position + Vector3.UP * 0.7, dir, 0.55)
	if topple(dir): Sfx.play("wknock", -1, 0.08); Fx.dust(global_position, 9, 2.8)
	else: shove = dir * 4.5
	return false
func emptied() -> void: visible = false                   # it was only what it looked like
## You went right through it. With a sharpened dash that is a cut.
func bumped(dir: Vector3, sharp := false) -> void:
	if bait and not dead: dead = true; emptied(); world.burst_open(self, dir); return
	if not stands() or asleep or open(): return
	if sharp: world.hud.mark(true); fling(dir); return
	if topple(dir): flash = 0.8; Sfx.play("wknock", 0, 0.08); Fx.dust(global_position, 10, 3.0); Fx.hitstop(50); Fx.shake(0.18); Fx.strike(global_position + Vector3.UP * 0.6, dir, 0.9, Color("#ffe2ad"), 0.14); world.hud.mark(true); hp = maxf(1.0, hp - 2.0)
## A shot of yours: one of its own, sent back.
func take(n: int, dir: Vector3, at: Vector3) -> void:
	if asleep: world.stir(self); rise()
	chip(dir, at, n >= 4, 0.0); var down := open(); hurt(n * (2 if down else 1), dir * 6.5)
	if not dead and n >= 4: topple(dir)
func to_me() -> Vector3: var v: Vector3 = world.me.global_position - global_position; v.y = 0; return v
func turn_to(v: Vector3, rate: float, d: float) -> void: if v.length() > 0.05: facing = Fx.turn(facing, v, 1.0 - exp(-rate * d))
func sees() -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, world.me.global_position + Vector3.UP * 0.7, 1, [get_rid()]); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Asleep. It notices you when you are close and its turn has come; its group is roused with it.
func nap(d: float, l: float, near_: float) -> void:
	if delay > 0.0:
		delay -= d
		if delay <= 0.0: rise()
	elif not bait and l < near_ and world.turn_of(group): world.stir(self)

## A better place to stand, a few steps off: about so far from you, not on top of the others, never across a drop.
func better(far: float, r0: float, r1: float) -> Vector3:
	var best := -1e9; var at := global_position; var v := to_me(); var l := v.length(); if randf() < 0.3: side = -side
	for i in 12:
		var q: Vector3 = global_position + Vector3(0, 0, randf_range(r0, r1)).rotated(Vector3.UP, randf() * TAU); if world.ground(q) < 0.75 or not world.empty(q) or not world.clear(global_position, q): continue
		var w: Vector3 = world.me.global_position - q; w.y = 0; var score := -absf(w.length() - far) - 0.5 * absf(l - far) * float(w.length() > l and l > far)
		if w.length() < 3.0: score -= 4.0
		for f: Creature in world.foes: if f != self and f.shows(): score -= maxf(0.0, 2.8 - f.global_position.distance_to(q)) * 1.5
		score += 0.7 * signf(v.cross(q - global_position).y) * side + randf() * 0.8
		if score > best: best = score; at = q
	return at

## Its own feet keep off the edge; what you do to it is another matter.
func walk_on(walk: Vector3, d: float) -> void:
	velocity = walk + shove; velocity.y = 0; move_and_slide(); global_position.y = 0; nudged -= d; var g: float = world.ground(global_position)
	if g < 0.30:
		if g < 0.02 and nudged > 0.0: tip_over()
		elif nudged <= 0.0: global_position = world.keep(global_position, 0.30)
func tip_over() -> void: over_edge = true; t = 0.0; sink = -2.5; shove = pushed * 3.4; collision_layer = 0; Sfx.play("wknock", -3, 0.1); Sfx.play("plunge", -9, 0.2)
func falling(d: float) -> void:
	sink += 22.0 * d; global_position += (shove + Vector3.DOWN * sink) * d
	if t > 0.7: finish()

## A spark has struck. Returns nothing; what it does to the feet is up to the creature.
func chip(dir: Vector3, at: Vector3, hard: bool, push: float) -> void:
	flash = maxf(flash, 0.8); squash = maxf(squash, 0.5); shove = (shove + dir * push).limit_length(4.8); nudged = 0.40; pushed = dir
	Sfx.play("chip", -6 if not hard else -2, 0.12); Fx.strike(at, dir, 0.50 if not hard else 0.8, Color("#ffe2ad"), 0.12); Fx.blood.throw(at, dir, 2, 4.0); Fx.burst(at, crumbs[1], 2, 3.0, 0.07, dir, 50.0, 4.0, 0.7); world.hud.mark(hard)

func cut(dir: Vector3, n: int) -> void:
	if dead or bait or over_edge: return
	if asleep: rise()
	flash = 1.3; Fx.blood.hit(global_position + Vector3.UP * 0.8, dir, 1.2); Fx.blood.stain(global_position + dir * 0.6, 0.8, dir); Sfx.play("wet", -4); world.hud.mark(true)
	if n >= hp: fling(world.way_on(self, dir, true), 1.7)
	else: hurt(n, dir * 11.0)
func topple(_dir: Vector3) -> bool: return false

# ------------------------------------------------------------------ a body in the air
func flight() -> Array: return [11.0, 1]                  # how far, and how often stone turns it
## The light is out at once; what is left of it flies on.
func fling(dir: Vector3, hard := 1.0) -> void:
	if dead: return
	dir.y = 0.0; dir = dir.normalized() if dir.length() > 0.01 else facing; dead = true; hp = 0.0; collision_layer = 0; velocity = Vector3.ZERO; ended()
	husk = {"dir": dir, "left": flight()[0] * hard * (1.0 + 0.5 * world.throw_more), "turns": flight()[1] + world.throw_more, "fast": 27.0 * (1.0 if hard <= 1.0 else 1.25), "hit": [self], "puff": 0.0, "sink": 0.0, "t": 0.0, "yaw": model.rotation.y, "big": model.scale}; thrown()
	Sfx.play("wknock", 1, 0.06); for i in 3: Fx.trail(global_position, global_position + dir * 4.6, i)
	get_tree().call_group("litter", "gust", global_position, 2.4, 4.0); goes_out(global_position + Vector3.UP * 0.8); fell.emit(self)
func thrown() -> void: pass
func comes_down() -> void: pass
func tumble(_d: float) -> void:
	var b: Basis = Basis(Vector3.UP.cross(husk.dir).normalized(), husk.t * 17.0) * Basis(Vector3.UP, husk.yaw) * Basis.from_scale(husk.big); model.transform = Transform3D(b, Vector3(0, 0.75 + 0.45 * sin(minf(husk.t * 5.0, PI)), 0) - b * Vector3(0, 0.62, 0))

func fly(d: float) -> void:
	husk.t += d; tumble(d)
	if husk.sink > 0.0:                                      # out over the drop, turning, and gone
		husk.sink += 21.0 * d; global_position += (husk.dir * 9.0 + Vector3.DOWN * husk.sink) * d
		if global_position.y < -7.0: husk = {}; visible = false
		return
	var go := minf(husk.left, husk.fast * d); husk.left -= go; husk.puff -= go
	if husk.puff < 0.0: husk.puff = 2.2; Fx.dust(global_position, 5, 1.8)
	while go > 0.0:
		var s := minf(0.2, go); go -= s; var was := global_position; var q: Vector3 = was + husk.dir * s
		for f: Creature in world.foes:
			if f in husk.hit or not f is Small or not f.near(q, was, 0.45): continue
			husk.hit.append(f); strike(f as Small); if husk.is_empty(): return
			break
		q = was + husk.dir * s; world.brush_by(q, 0.75, husk.dir)
		if not world.empty(q):
			if husk.turns < 1: crash(); return
			husk.turns -= 1; husk.left *= 0.8; var bx: bool = not world.empty(Vector3(q.x, 0, was.z)); var bz: bool = not world.empty(Vector3(was.x, 0, q.z)); var v: Vector3 = husk.dir
			if bx or not bz: v.x = -v.x
			if bz or not bx: v.z = -v.z
			husk.dir = v; Sfx.play("bbounce", 0, 0.1); Fx.shake(0.3); Fx.strike(was + Vector3.UP * 0.6, v, 0.9, Color("#ffe2ad"), 0.12); Fx.burst(was + Vector3.UP * 0.5, Color("#8f8468"), 8, 4.4, 0.06, v, 65.0, 10.0, 0.5); break
		global_position = q
		if world.ground(q) < -0.10: husk.sink = 0.5; Sfx.play("plunge", -9, 0.2); return
	if husk.left <= 0.0: crash()
func strike(f: Small) -> void:
	Sfx.play("bbounce", 2, 0.08); Sfx.play("wet", -6, 0.1); Fx.hitstop(70); Fx.shake(0.5); Fx.kick(husk.dir, 0.16); Fx.strike(f.global_position + Vector3.UP * 0.7, husk.dir, 1.3, Color("#ffe2ad"), 0.16); world.bowls += 1; f.bowled(husk.dir, 5.0); rebound(f)
func rebound(_f: Small) -> void: crash()
func crash() -> void:
	var v: Vector3 = husk.dir; shove = v * 5.0; husk = {}; comes_down(); Sfx.play("wbreak", 1, 0.08); Fx.shake(0.36); Fx.blood.stain(global_position, 0.8, v); get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
	for i in 3: Fx.burst(global_position + Vector3.UP * 0.7, crumbs[i], 14, 5.5, 0.095, (Vector3.UP + v * 0.5).normalized(), 60.0, 6.0, 1.2)
	fall_apart(); world.burst_here(self, v)

## It comes apart: that is all it was.
func finish() -> void:
	if dead: return
	dead = true; hp = 0.0; collision_layer = 0; wisp.visible = false; pool.visible = false; velocity = Vector3.ZERO; ended()
	var p := global_position + Vector3.UP * (0.0 if over_edge else 1.0)
	if not over_edge: Sfx.play("wbreak", 0, 0.08); Fx.shake(0.32); Fx.hitstop(70); Fx.blood.stain(global_position + shove * 0.08, 0.7, shove.normalized()); get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
	for i in 3: Fx.burst(p, crumbs[i], 14, 5.5, 0.095, (Vector3.UP + shove.normalized() * 0.7).normalized(), 55.0, 6.0, 1.2)
	if over_edge: visible = false
	else: fall_apart()
	goes_out(p); fell.emit(self)
func ended() -> void: pass

func fall_apart() -> void:
	for n: Node3D in parts:
		var at := n.global_transform; n.reparent(world, false); n.global_transform = at; n.visible = true
		scraps.append({"n": n, "v": shove * randf_range(0.45, 1.0) + Vector3(randf_range(-2.2, 2.2), randf_range(2.6, 5.6), randf_range(-2.2, 2.2)), "s": Vector3(randf_range(-9, 9), randf_range(-7, 7), randf_range(-9, 9)), "y": n.get_meta("lies", 0.08), "up": 0})
func sweep_up() -> void:
	for s in scraps: if is_instance_valid(s.n): s.n.queue_free()
	scraps.clear(); queue_free()
func drop(s: Dictionary, d: float) -> void:
	if s.up > 2 or not is_instance_valid(s.n): return
	var n: Node3D = s.n; s.v.y -= 19.0 * d; n.global_position += s.v * d; n.rotation += s.s * d; var g: float = world.ground(n.global_position)
	if n.global_position.y < s.y and g > 0.0:
		n.global_position.y = s.y; s.up += 1; s.v = Vector3(s.v.x * 0.45, absf(s.v.y) * 0.30, s.v.z * 0.45); s.s *= 0.4
		if s.up > 2: n.rotation.x = snappedf(n.rotation.x, PI) + randf_range(-0.2, 0.2); if n.has_meta("flat"): n.rotation.z = snappedf(n.rotation.z, PI) + randf_range(-0.15, 0.15)
	elif n.global_position.y < -7.0: s.up = 9; n.visible = false

## The cold light it lived on goes out, and what it had taken from others lies about.
func goes_out(p: Vector3) -> void:
	wisp.visible = false; pool.visible = false; Fx.burst(p, Color("#9fe6fa"), 9, 3.2, 0.030, Vector3.UP, 80.0, 1.0, 0.45); Sfx.play("snuff", -9, 0.1); world.paid(p, purse)

# ------------------------------------------------------------------ the picture
## Shared upkeep. False when there is nothing left to draw.
func fade(d: float) -> bool:
	if not world: return false
	for s in scraps: drop(s, d)
	if dead and flash <= 0.0: return false
	flash = maxf(0.0, flash - d * 6.0); squash = maxf(0.0, squash - d * 6.5); flare = maxf(0.0, flare - d * 2.4); for m in mats: m.set_shader_parameter("flash", minf(flash, 1.0))
	return not dead
func glow_at(p: Vector3, big: float, floor_: float) -> void:
	wisp.global_position = p - Vector3.UP * 0.16; wisp.scale = Vector3.ONE * big; var g: float = world.ground(global_position); pool.visible = g > 0.0; pool.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * floor_), Vector3(p.x, 0.05, p.z))
func springy() -> Vector3: var sq := 0.22 * squash * sin(squash * 5.0 + 0.6); return Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
## A leg of two bones reaches from its hip to v (in the hip's own space).
func reach(leg: Node3D, shin: Node3D, v: Vector3, thigh: float, shank: float) -> void:
	var h := maxf(0.05, Vector2(v.x, v.z).length()); var far := clampf(sqrt(h * h + v.y * v.y), shank - thigh + 0.03, shank + thigh - 0.02); var a := atan2(v.y, h)
	var lift := a + acos(clampf((thigh * thigh + far * far - shank * shank) / (2.0 * thigh * far), -1.0, 1.0)); var at := Vector2(cos(a), sin(a)) * far - Vector2(cos(lift), sin(lift)) * thigh
	leg.rotation = Vector3(-lift, atan2(v.x, v.z), 0); shin.rotation = Vector3(lift - PI * 0.5 - atan2(at.y, at.x), 0, 0)
