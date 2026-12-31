class_name Small extends Creature
## What the small ones share. Nobody lies about and waits to be found: while it has not seen you, each of them walks about its own ground and does what its kind does (deeds()). It sees you from about the edge of the picture, stops, looks at you, and then it comes for you, and the rest of its group one after the other. Lose it, and it goes home and back to its own business.
## It has one attack, with a long breath before it and after it. A blow hurts it and pushes it a step. A row of three is as much as it takes at once: it springs back out of your reach, and then it answers, whatever you do. So nobody is beaten down without having had a turn.
## The time for more is after its attack, when it is worn out, or when a great swing has put it on its back.
## Alive it never goes over an edge. The blow that ends it throws it, and whoever it meets on the way goes down too.
## Its tempo: between two moves it stands quite still, and the move itself is over in a moment. Stretch the moves and it wades through water; leave out the pauses and it runs on fast forward. Both have been tried. The measure is the Hart.
## A new one: extend this, build it with settle() and strong(), and give it rise(), tick(), busy(), down() and a picture. first.gd and lowlight.gd decide where it lies.
signal fell(w: Small)
const SEES := 9.6                  # from how far it notices you, if it is in the picture at all
const HEEDS := 0.85                # and how long it looks at you before it comes for you
const CLOSE := 5.4                 # so near nobody goes on watching, whoever else is at you already
const ROAM := 3.4                  # how far it strays from where it belongs
const SPRING := 5.8                # how far it springs back after a whole row
const GREAT := 16.0                # what the great swing takes from it. A blow takes 5, the third of a row 7
const LONG := 1.5                  # the long cut, for whoever went through an attack to get it, is worth more than a whole row
## Struck, it is white as paper, only its ink stays; then its colours come back. So much for a blow, for the third of a row, for whatever is worse. A blow comes every quarter of a second: each must have its own white.
const WHITE := [1.15, 1.6, 2.0]
const FADES := 8.0                 # a second. White down to a half, and from there its colours come back
var group := 0
var full := 10.0                   # its life when nothing has happened to it yet
var lights := 1                    # how many it has taken
var purse := 1                     # teeth in it
var delay := 0.0                   # the others of its group rise a while later
var heed := 0.0                    # how much it has noticed you: at 1 it comes for you
var home := Vector3.ZERO           # where it belongs
var rounds: Array[Vector3] = []    # places it goes to in turn. Without any it wanders about its home
var deed := "look"                 # what it is doing just now, as long as you do not matter: "go", or one of its own
var deed_t := 0.0                  # for how long already
var deed_n := 0.6                  # and how long it takes
var last_deed := ""
var leg := 0                       # which of its places comes next
var t := 0.0
var facing := Vector3(0, 0, 1)
var shove := Vector3.ZERO
var drag := 15.0                   # how fast it stops again
var jerk := Vector3.ZERO           # a blow throws its body back, the feet stay, and it swings up again
var jerk_v := Vector3.ZERO
var struck_from := Vector3.ZERO
var stun := 0.0                    # a blow has stopped it for a moment
var angry := false                 # it has had enough: it will not be stopped again before it has struck
var rubbed := 0.0                  # you have just gone through it
var wait := 0.0
var rest_t := 1.0                  # until it may attack again
var goal := Vector3.ZERO
var side := 1.0
var model: Node3D
var j := {}
var mats: Array[ShaderMaterial] = []
var wisp: MeshInstance3D
var pool: MeshInstance3D
var flare := 0.0
var flash := 0.0
var squash := 0.0
var limp := 1.0                    # how long it stays down
var husk := {}                     # what is left of it, in the air
var parts: Array = []              # what it falls into
var scraps: Array[Dictionary] = []
var crumbs := [Color("#5c2e2d"), Color("#74383a"), Color("#191517")]

func settle(w: Node3D, at: Vector3, group_: int, file: String, names: Array, r: float, tall: float) -> void:
	world = w; group = group_; home = at; deed_n = randf_range(0.2, 1.3); collision_layer = 4; collision_mask = 1; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; add_to_group("beasts"); global_position = at; facing = Vector3(0, 0, 1).rotated(Vector3.UP, randf_range(-0.8, 0.8)); side = -1.0 if randf() < 0.5 else 1.0
	var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = r; cap.height = tall; c.shape = cap; c.position.y = tall * 0.5 + 0.05; add_child(c)
	model = load("res://assets/models/%s.glb" % file).instantiate(); add_child(model); for n: String in names: j[n] = model.find_child(n, true, false)
	mats = Fx.own_materials(model, 0.95); for m in mats: m.set_shader_parameter("flash_color", Color(2.0, 1.95, 1.85)); m.set_shader_parameter("rim", 0.42)
	model.rotation.y = atan2(facing.x, facing.z); wisp = flame()
	pool = MeshInstance3D.new(); var f := PlaneMesh.new(); f.size = Vector2(2, 2); pool.mesh = f; var g := ShaderMaterial.new(); g.shader = load("res://shaders/pool.gdshader"); g.set_shader_parameter("might", 1.7); pool.material_override = g; pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pool.top_level = true; add_child(pool); pool.visible = false
func flame() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.62, 1.0); q.center_offset = Vector3(0, 0.36, 0); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/wisp.gdshader"); s.set_shader_parameter("tear", 1.0); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; add_child(m); m.set_instance_shader_parameter("seed_", randf() * 9.0); return m
## The warning on the stone: a round shadow, or a road.
func sign_() -> Array:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(2, 2); m.mesh = p; var s := ShaderMaterial.new(); s.shader = load("res://shaders/omen.gdshader"); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; add_child(m); m.visible = false; return [m, s]

func strong(n: float) -> void: hp = n; full = n

func rise() -> void: pass
func busy() -> bool: return false                         # it is attacking: the others wait their turn, and a blow no longer stops it
func open() -> bool: return false                         # it is down, or worn out
func down(_dir: Vector3) -> void: pass                    # onto its back
func named() -> String: return ""                         # its state, for tests
func up() -> bool: return not asleep and not dead
func stands() -> bool: return not dead and hop.is_empty()  # in the middle of a leap the sword goes by under it
func bowled(dir: Vector3, n: float) -> void:              # one of its own has flown into it, or rolled
	if not stands(): return
	wake(); jolted(dir, 1); Fx.blood.hit(global_position + Vector3.UP * 0.6, dir, 0.8); hurt(n, dir * 7.5); topple(dir, 1.8, 1.5)
func wake() -> void: if asleep: world.stir(self); rise()
func hurt(n: float, push: Vector3) -> void:
	hp -= n; if hp > 0.0: return
	shove = push; if push.length() < 0.1: finish()
	else: fling(push.normalized())

## The sword. What does not survive a blow flies, and nothing else does.
func blow(dir: Vector3, on: Vector3, n: float, great: bool) -> bool:
	var hard := great or n > 6.0; if great: n = GREAT
	if asleep: n *= 1.6; wake()                              # it did not see that coming
	hp -= n; Fx.blood.hit(global_position + Vector3.UP * 0.8, dir, 1.3 if great else 0.9 if hard else 0.6)
	if hp <= 0.0:
		jolted(dir, 1); Fx.blood.stain(global_position + dir * 0.6, 0.8, dir); Sfx.play("wet", -5); world.hud.mark(true); fling(on if hard else dir, 1.9 if great else 1.3 if hard else 1.0); return true
	chip(dir, global_position + Vector3.UP * 0.7, hard)
	if great or hard and world.throw_more > 0 and not angry and not busy():
		if topple(dir, 2.7 if great else 2.0, 1.7 if great else 1.2): Sfx.play("wknock", -1, 0.08); Fx.dust(global_position, 9, 2.8)
	elif open(): pushed(dir, 0.18)
	elif not busy() and not angry:
		stun = 0.24; pushed(dir, 0.55); if hard: spring_back(dir)
	rest_t = minf(rest_t, 0.40); return false                # and it answers
## Pushed so far, all of it in the first tenth of a second.
func pushed(dir: Vector3, far: float) -> void: drag = 45.0; shove = dir * sqrt(2.0 * drag * far)
## Straight back, or to one side of that, wherever there is floor enough. With a wall or a drop behind it, it has nowhere to go: it only reels, and that is your good luck.
var hop := {}
func spring_back(dir: Vector3) -> void:
	var to := global_position; var most := 1.8; angry = true; flare = 1.6; Fx.dust(global_position, 9, 2.8); Sfx.play("wknock", -5, 0.1)
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		for l: float in [SPRING, 4.6, 3.4]:
			var q := global_position + dir.rotated(Vector3.UP, a * side) * l; if world.ground(q) < 0.7 or not world.empty(q) or not world.clear(global_position, q) or not free_to(q): continue
			var s := l * (1.0 - 0.16 * absf(a)); if s > most: most = s; to = q
			break
	if to == global_position: stun = 0.62; pushed(dir, 1.3); return
	stun = 0.0; shove = Vector3.ZERO; roused(); hop = {"a": global_position, "b": to, "t": 0.0, "time": 0.24 + 0.045 * global_position.distance_to(to)}
func springs(d: float) -> void:
	hop.t += d; var u := minf(1.0, hop.t / hop.time); global_position = (hop.a as Vector3).lerp(hop.b, u) + Vector3.UP * 5.2 * u * (1.0 - u); in_air()
	if u < 1.0: return
	global_position = hop.b; hop = {}; squash = 1.0; stun = 0.12; rest_t = 0.0; flare = 1.6; Fx.dust(global_position, 10, 3.0); Sfx.play("wknock", -9, 0.12); get_tree().call_group("litter", "gust", global_position, 1.8, 2.8)
func roused() -> void: pass                               # it was still getting up: now it is up
func in_air() -> void: pass
func grounded() -> void: if not hop.is_empty(): hop = {}; global_position.y = 0.0
## On its back, a few steps away.
func topple(dir: Vector3, far := 2.0, time := 1.15) -> bool:
	if not stands() or asleep: return false
	grounded(); dir.y = 0.0; drag = 15.0; shove = dir.normalized() * sqrt(30.0 * far); limp = time; squash = 1.0; stun = 0.0; angry = true; down(dir); return true
## Up again, and now it is your turn to be careful.
func up_again() -> void: rest_t = minf(rest_t, 0.30); flare = 1.4
## You went right through it. With a sharpened dash that is a cut.
func bumped(dir: Vector3, sharp := false) -> void:
	if not stands() or asleep or rubbed > 0.0: return
	rubbed = 0.5; if not busy(): shove = dir * 3.4
	if not sharp: return
	hp -= 6.0; chip(dir, global_position + Vector3.UP * 0.7, true); Fx.hitstop(45); Fx.blood.hit(global_position + Vector3.UP * 0.7, dir, 0.8); if hp <= 0.0: fling(dir)
	elif not busy() and not angry: stun = 0.35
## A shot of yours: one of its own, sent back.
func take(n: int, dir: Vector3, at: Vector3) -> void:
	wake(); chip(dir, at, n >= 4); hurt(n * 1.6, dir * 6.5)
	if not dead and n >= 4: topple(dir, 1.2, 1.4)
func to_me() -> Vector3: var v: Vector3 = world.me.global_position - global_position; v.y = 0; return v
func turn_to(v: Vector3, rate: float, d: float) -> void: if v.length() > 0.05: facing = Fx.turn(facing, v, 1.0 - exp(-rate * d))
func sees() -> bool: return free_to(world.me.global_position)
## Nothing solid between here and there.
func free_to(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, p + Vector3.UP * 0.7, 1, [get_rid()]); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ------------------------------------------------------------------ its own life
## What its kind does between two walks: [what, for how long]. The picture knows how each of them looks, by deed and deed_t.
func deeds() -> Array: return [["look", 1.8]]
func gait() -> float: return 1.5
func begin(what: String, time: float) -> void: deed = what; deed_t = 0.0; deed_n = time
func own_deed() -> void:
	var l := deeds().filter(func(q: Array) -> bool: return q[0] != last_deed); var q: Array = l.pick_random() if not l.is_empty() else deeds()[0]; last_deed = q[0]; begin(q[0], q[1] * randf_range(0.85, 1.2))
## Off to somewhere else on its own ground, never on top of the others. When nothing will do it stays and does something.
func set_off() -> void:
	if not rounds.is_empty():
		leg = (leg + 1) % rounds.size(); goal = rounds[leg]; begin("go", global_position.distance_to(goal) / gait() * 1.5 + 1.5); return
	for i in 10:
		var q: Vector3 = home + Vector3(0, 0, randf_range(0.6, ROAM)).rotated(Vector3.UP, randf() * TAU); var l := q.distance_to(global_position); if l < 1.5 or world.ground(q) < 1.2 or not world.empty(q) or not world.clear(global_position, q) or not free_to(q): continue
		if world.pack.any(func(o: Small) -> bool: return o != self and not o.dead and minf(o.global_position.distance_to(q), o.goal.distance_to(q)) < 1.9): continue
		goal = q; begin("go", l / gait() + 1.0); return
	own_deed()
func live(d: float) -> void:
	if global_position.distance_to(home) > ROAM + 2.0 and rounds.is_empty() and not world.in_picture(global_position) and not world.in_picture(home): global_position = home; begin("look", 0.5)          # it has found its way back, nobody saw how
	deed_t += d; var walk := Vector3.ZERO
	if deed == "go":
		var w := goal - global_position; w.y = 0; var l := w.length()
		if l < 0.22 or deed_t > deed_n or deed_t > 0.6 and is_on_wall(): own_deed()
		else: turn_to(w, 5.0, d); walk = facing * gait() * clampf(l * 2.0, 0.35, 1.0) * smoothstep(0.0, 0.2, deed_t) * maxf(0.0, facing.dot(w / l))
	elif deed_t > deed_n: set_off()
	walk_on(walk, d)
## Something is to be heard of what it does, the less the farther off.
func heard(n: String, db: float) -> void:
	var l := to_me().length(); if l < 17.0: Sfx.play(n, db - 0.8 * l, 0.14)
## Once in every round of so many seconds: the moment the beak meets the stone.
func beats(every: float, at: float, d: float) -> bool: return fposmod(deed_t - at, every) < d and deed_t >= at

## It does not know about you yet. When it does, it stops whatever it was doing and looks at you, and its light grows for as long as you stay. Step back, and it loses interest.
## While another group is at you it only watches, unless you come right up to it.
func nap(d: float) -> void:
	if not leap.is_empty(): soar(d); return
	var v := to_me(); var l := v.length(); var was := heed
	if delay > 0.0:
		delay -= d; heed = minf(1.0, heed + d * 1.5)
		if delay <= 0.0: heed = 1.0; rise(); return
	elif l < SEES and world.awake_here() and (heed > 0.0 or l < 4.0 or world.in_picture(global_position) and sees()): heed = minf(1.0 if l < CLOSE or world.turn_of(group) else 0.8, heed + d / HEEDS * (1.0 + 0.7 * clampf((5.0 - l) / 3.0, 0.0, 1.0)))
	else: heed = maxf(0.0, heed - 0.35 * d)
	if was < 0.06 and heed >= 0.06: notices(l)
	if heed >= 0.06: deed_t += d; turn_to(v, 7.0, d); walk_on(Vector3.ZERO, d)
	elif was >= 0.06: begin("look", 0.9)
	elif global_position.distance_squared_to(world.focus) < 1300.0: live(d)
	if heed >= 1.0 and delay <= 0.0: world.stir(self)
## Three strokes over its head, the way comics draw it: it has seen you.
static var strokes: ArrayMesh
var sign_t := 0.0
var struck_sign: MeshInstance3D
func notices(l: float) -> void:
	Sfx.play("heed", -7.0 - 0.45 * l, 0.10); begin("heed", 9.0); squash = maxf(squash, 0.55); flare = maxf(flare, 1.0); sign_t = 0.55
	if struck_sign: return
	if not strokes:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for a: float in [-0.62, 0.0, 0.62]: var u := Vector2(sin(a), cos(a)); var q := u.orthogonal(); Crow.shape(st, PackedVector2Array([u * 0.16 - q * 0.028, u * 0.50 - q * 0.055, u * 0.54, u * 0.50 + q * 0.055, u * 0.16 + q * 0.028]), Color(1.5, 1.45, 1.3), 0.0, 0.034)
		strokes = st.commit()
	struck_sign = MeshInstance3D.new(); struck_sign.mesh = strokes; var m := ShaderMaterial.new(); m.shader = load("res://shaders/ink_bit.gdshader"); struck_sign.material_override = m; struck_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; struck_sign.top_level = true; add_child(struck_sign); struck_sign.visible = false
## It has been watching you for a while and may not come yet: 0 while it has only just seen you, 1 when it can hardly bear it.
func restless() -> float: return smoothstep(0.9, 1.5, deed_t) if deed == "heed" else 0.0
func crown() -> Vector3: return (j.Skull as Node3D).global_position + Vector3.UP * 0.42
## You are gone. It forgets about you, goes home, and is whole again.
func forgets() -> void:
	if dead: return
	grounded(); asleep = true; heed = 0.0; delay = 0.0; angry = false; stun = 0.0; shove = Vector3.ZERO; hp = full; at_large(); last_deed = ""; goal = home; begin("go", global_position.distance_to(home) / gait() + 2.0)
func at_large() -> void: pass                             # back to its first state
## In a ring it comes in from outside, over the branches, in one leap.
var leap := {}
func come(from_: Vector3, time: float, rest_: float) -> void:
	leap = {"a": from_, "b": global_position, "t": 0.0, "time": time, "wake": rest_}; heed = 1.0; facing = (global_position - from_).normalized(); model.rotation.y = atan2(facing.x, facing.z); global_position = from_; collision_mask = 0; delay = time + rest_
func soar(d: float) -> void:
	leap.t += d; var u := minf(1.0, leap.t / leap.time); global_position = (leap.a as Vector3).lerp(leap.b, u) + Vector3.UP * 4.4 * sin(PI * minf(1.0, 0.12 + 0.88 * u))
	if u < 1.0: return
	delay = leap.wake; global_position = leap.b; leap = {}; collision_mask = 1; squash = 1.0; Fx.dust(global_position, 14, 3.4); Fx.shake(0.22); Sfx.play("wknock", -4, 0.12); get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
## A blow has stopped it for a moment.
func reels(d: float) -> bool:
	if not hop.is_empty(): springs(d); return true
	if stun <= 0.0: return false
	stun -= d; rest_t -= d; walk_on(Vector3.ZERO, d); return true

## A better place to stand, a few steps off: about so far from you, not on top of the others, never across a drop and never through a wall.
func better(far: float, r0: float, r1: float) -> Vector3:
	var best := -1e9; var at := global_position; var v := to_me(); var l := v.length(); if randf() < 0.3: side = -side
	for i in 12:
		var q: Vector3 = global_position + Vector3(0, 0, randf_range(r0, r1)).rotated(Vector3.UP, randf() * TAU); if world.ground(q) < 0.75 or not world.empty(q) or not world.clear(global_position, q) or not free_to(q): continue
		var w: Vector3 = world.me.global_position - q; w.y = 0; var score := -absf(w.length() - far) - 0.5 * absf(l - far) * float(w.length() > l and l > far)
		if w.length() < 3.0: score -= 4.0
		for f: Creature in world.foes: if f != self and f.shows(): score -= maxf(0.0, 2.8 - f.global_position.distance_to(q)) * 1.5
		score += 0.7 * signf(v.cross(q - global_position).y) * side + randf() * 0.8
		if score > best: best = score; at = q
	return at

## However hard you push it, alive it stops at the rim.
func walk_on(walk: Vector3, d: float) -> void:
	shove = shove.move_toward(Vector3.ZERO, drag * d); if shove == Vector3.ZERO: drag = 15.0
	velocity = walk + shove; velocity.y = 0; move_and_slide(); global_position.y = 0
	if world.ground(global_position) < 0.36: global_position = world.keep(global_position, 0.36); shove *= 0.6

## White, and thrown back. how: 0 a blow, 1 the third of a row, 2 what is worse than that.
func jolted(dir: Vector3, how: int) -> void:
	flash = maxf(flash, WHITE[how]); struck_from = dir.normalized(); if how < 2: jerk_v = struck_from * [13.0, 20.0][how]
## The sword has found it: what you see and hear of that.
func chip(dir: Vector3, at: Vector3, hard: bool) -> void:
	jolted(dir, int(hard)); squash = maxf(squash, 0.9 if hard else 0.6)
	Sfx.play("chip", -6 if not hard else -2, 0.12); Fx.strike(at, dir, 0.50 if not hard else 0.8, Color("#ffe2ad"), 0.12); Fx.blood.throw(at, dir, 2, 4.0); Fx.burst(at, crumbs[1], 3 if not hard else 6, 3.0, 0.07, dir, 50.0, 4.0, 0.7); world.hud.mark(hard)

func cut(dir: Vector3, n: int) -> void:
	if dead: return
	wake(); hp -= n * LONG; jolted(dir, 2); Fx.blood.hit(global_position + Vector3.UP * 0.8, dir, 1.2); Fx.blood.stain(global_position + dir * 0.6, 0.8, dir); Sfx.play("wet", -4); world.hud.mark(true)
	if hp <= 0.0: fling(world.way_on(self, dir, true), 1.6)
	else: topple(dir, 2.6, 1.7)

# ------------------------------------------------------------------ a body in the air
func flight() -> Array: return [4.4, 1]                   # how far, and how often stone turns it
## The light is out at once; what is left of it flies on: a few steps after a common blow, across the court after a great one.
func fling(dir: Vector3, hard := 1.0) -> void:
	if dead: return
	grounded(); dir.y = 0.0; dir = dir.normalized() if dir.length() > 0.01 else facing; dead = true; hp = 0.0; collision_layer = 0; velocity = Vector3.ZERO; ended()
	husk = {"dir": dir, "left": flight()[0] * hard * (1.0 + 0.6 * world.throw_more), "turns": flight()[1] + world.throw_more, "fast": 17.0 * lerpf(1.0, 1.35, clampf(hard - 1.0, 0.0, 1.0)), "hit": [self], "puff": 0.0, "sink": 0.0, "t": 0.0, "yaw": model.rotation.y, "big": model.scale}; thrown()
	Sfx.play("wknock", 1, 0.06); for i in 3: Fx.trail(global_position, global_position + dir * minf(3.6, husk.left), i)
	get_tree().call_group("litter", "gust", global_position, 2.4, 4.0); goes_out(global_position + Vector3.UP * 0.8); fell.emit(self)
func thrown() -> void: pass
func comes_down() -> void: pass
func tumble(_d: float) -> void:
	var b: Basis = Basis(Vector3.UP.cross(husk.dir).normalized(), husk.t * 14.0) * Basis(Vector3.UP, husk.yaw) * Basis.from_scale(husk.big); model.transform = Transform3D(b, Vector3(0, 0.75 + 0.45 * sin(minf(husk.t * 9.0, PI)), 0) - b * Vector3(0, 0.62, 0))

func fly(d: float) -> void:
	husk.t += d; tumble(d)
	if husk.sink > 0.0:                                      # out over the drop, turning, and gone
		husk.sink += 17.0 * d; global_position += (husk.dir * 5.5 + Vector3.DOWN * husk.sink) * d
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
	Sfx.play("bbounce", 2, 0.08); Sfx.play("wet", -6, 0.1); Fx.hitstop(70); Fx.jolt(husk.dir, 0.28, 5.0, 0.27); Fx.strike(f.global_position + Vector3.UP * 0.7, husk.dir, 1.3, Color("#ffe2ad"), 0.16); world.bowls += 1; f.bowled(husk.dir, 12.0); rebound(f)
func rebound(_f: Small) -> void: crash()
func crash() -> void:
	var v: Vector3 = husk.dir; shove = v * 5.0; husk = {}; comes_down(); Sfx.play("wbreak", 1, 0.08); Fx.shake(0.36); Fx.blood.stain(global_position, 0.8, v); get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
	for i in 3: Fx.burst(global_position + Vector3.UP * 0.7, crumbs[i], 14, 5.5, 0.095, (Vector3.UP + v * 0.5).normalized(), 60.0, 6.0, 1.2)
	fall_apart(); world.burst_here(self, v)

## It comes apart: that is all it was.
func finish() -> void:
	if dead: return
	dead = true; hp = 0.0; collision_layer = 0; wisp.visible = false; pool.visible = false; velocity = Vector3.ZERO; ended()
	var p := global_position + Vector3.UP; Sfx.play("wbreak", 0, 0.08); Fx.shake(0.32); Fx.hitstop(70); Fx.blood.stain(global_position + shove * 0.08, 0.7, shove.normalized()); get_tree().call_group("litter", "gust", global_position, 2.4, 3.6)
	for i in 3: Fx.burst(p, crumbs[i], 14, 5.5, 0.095, (Vector3.UP + shove.normalized() * 0.7).normalized(), 55.0, 6.0, 1.2)
	fall_apart(); goes_out(p); fell.emit(self)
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
	flash = maxf(0.0, flash - d * FADES); if not dead: sway(minf(d, 0.033))
	squash = maxf(0.0, squash - d * 6.5); flare = maxf(0.0, flare - d * 1.6); rubbed -= d
	if sign_t > 0.0 and struck_sign: sign_t -= d; var u := 1.0 - sign_t / 0.55; struck_sign.visible = sign_t > 0.0 and not dead; struck_sign.global_transform = Transform3D(get_viewport().get_camera_3d().global_basis * Basis.from_scale(Vector3.ONE * (1.15 * smoothstep(0.0, 0.16, u) * (1.0 + 0.25 * sin(PI * minf(1.0, u * 4.0))) * (1.0 - smoothstep(0.74, 1.0, u)) + 0.001)), crown())
	for m in mats: m.set_shader_parameter("flash", minf(flash, 1.0))
	return not dead
## While the world stands still it trembles under the blow; then its body goes back with it, as far as its feet allow, and swings up again.
func sway(d: float) -> void:
	jerk_v += (jerk * -380.0 - jerk_v * 21.0) * d; jerk += jerk_v * d; var l := jerk.rotated(Vector3.UP, -model.rotation.y); model.rotation.x = l.z; model.rotation.z = -l.x
	var q := struck_from * (0.07 * sin(Fx.stop * 150.0) if Fx.stop > 0.0 and flash >= 1.0 else 0.0); model.position.x = q.x; model.position.z = q.z
## Far off and asleep it does not have to be drawn anew every time.
var posed := 0
func seen() -> bool:
	if not asleep or posed < 40: posed += 1; return true
	return global_position.distance_squared_to(world.focus) < 900.0
## The light it lives on: the less life, the smaller, and near the end it gutters. That is how you see what a blow has done.
func glow_at(p: Vector3, big: float, floor_: float) -> void:
	var left := clampf(hp / full, 0.0, 1.0); var k := (0.52 + 0.48 * left) * (0.62 if left < 0.36 and sin(Air.t * 31.0) + sin(Air.t * 19.0) > 0.7 else 1.0); big *= k; floor_ *= k; wisp.global_position = p - Vector3.UP * 0.16; wisp.scale = Vector3.ONE * big; var g: float = world.ground(global_position); pool.visible = g > 0.0; pool.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * floor_ * 1.45), Vector3(p.x, 0.05, p.z))
func springy() -> Vector3: var sq := 0.22 * squash * sin(squash * 5.0 + 0.6); return Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
## A leg of two bones reaches from its hip to v (in the hip's own space).
func reach(leg: Node3D, shin: Node3D, v: Vector3, thigh: float, shank: float) -> void:
	var h := maxf(0.05, Vector2(v.x, v.z).length()); var far := clampf(sqrt(h * h + v.y * v.y), shank - thigh + 0.03, shank + thigh - 0.02); var a := atan2(v.y, h)
	var lift := a + acos(clampf((thigh * thigh + far * far - shank * shank) / (2.0 * thigh * far), -1.0, 1.0)); var at := Vector2(cos(a), sin(a)) * far - Vector2(cos(lift), sin(lift)) * thigh
	leg.rotation = Vector3(-lift, atan2(v.x, v.z), 0); shin.rotation = Vector3(lift - PI * 0.5 - atan2(at.y, at.x), 0, 0)
