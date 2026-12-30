class_name Beast extends CharacterBody3D
## Thornback. It runs you down, circles for an opening, bites when you are close and pounces when you are not. The old ones lead: they howl, shrug off light blows and pounce three times.
signal slain
enum S { PROWL, STALK, TELL, LUNGE, REST, STAGGER, DEAD, FALL, SNAP, BITE, HOP, HOWL }
var hp := 6
var state := S.PROWL
var t := 0.0
var dead := false
var facing := Vector3(-0.8, 0, 0.35).normalized()
var home := Vector3.ZERO
var goal := Vector3.ZERO
var side := 1.0
var patience := 1.0
var landed := false
var knock := Vector3.ZERO
var flash := 0.0
var stride := 0.0
var girth := 0.0
var asleep := false        # used by the still-frame mode
var alpha := false; var size := 0.78
var stun := 0.2            # how long this stagger lasts
var rest_for := 0.5
var rough := 0.0           # how much it has been knocked about lately: past a point it breaks away
var left := 0              # bites or pounces still to come in this attack
var hold := 0.0
var hop := Vector3.ZERO
var thrown := {}           # whom its body has struck
var joints := {}
var want := {}
var mats: Array[ShaderMaterial] = []
@onready var model: Node3D = $Model
var hero: Hero

func _ready() -> void:
	add_to_group("beasts"); home = global_position; goal = home; side = 1.0 if randf() < 0.5 else -1.0; patience = randf_range(0.2, 0.9)
	for n in ["Body", "Head", "Jaw", "Tail", "LegFR", "LegFL", "LegBR", "LegBL", "ShinFR", "ShinFL", "ShinBR", "ShinBL"]: joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO
	if alpha: hp = 20; size = 1.12; girth = 0.28
	mats = Fx.own_materials(model, 0.6); model.scale = Vector3.ONE * size; model.rotation.y = atan2(facing.x, facing.z)

func go(s: S) -> void:
	if s in [S.STALK, S.STAGGER, S.DEAD, S.PROWL, S.FALL, S.REST, S.HOP]: Fray.done(self)
	state = s; t = 0.0

## Is a blow of mine about to land there? (for the bots)
func danger(p: Vector3) -> bool:
	var l := p.distance_to(global_position); return state == S.LUNGE and l < 2.6 or state == S.TELL and t > 0.30 and l < 3.6 or state == S.SNAP and t > 0.15 and l < 1.9 or state == S.BITE and l < 1.6

func rouse() -> void:       # one hears you, all of them do
	if state != S.PROWL: return
	Sfx.play("growl", -5); go(S.HOWL if alpha else S.STALK)
	for b in Fray.near(global_position, 5.5): if b is Beast and b.state == S.PROWL: b.go(S.STALK); b.patience = randf_range(0.4, 1.3)

func strike() -> void:      # it has made up its mind
	landed = false; Fx.warn(global_position + Vector3.UP * (1.0 + 0.4 * float(alpha)) + facing * 0.3)

func _physics_process(d: float) -> void:
	if not hero: hero = get_tree().get_first_node_in_group("hero")
	if asleep: return
	if hold > 0.0: hold -= d; return
	t += d; knock = knock.move_toward(Vector3.ZERO, (15.0 if dead else 26.0) * d); rough = maxf(0.0, rough - d * 0.8); var move := Vector3.ZERO; var look := facing; var turn := 9.0; var accel := 30.0
	var v := hero.global_position - global_position; v.y = 0; var dist := v.length(); var to := v / maxf(dist, 0.01); far = dist > 20.0 and state == S.PROWL
	if far: return
	match state:
		S.PROWL:
			if global_position.distance_to(goal) < 0.3 or t > 3.5: goal = home + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.1, 1.1)); t = randf_range(0.0, 1.5)
			var g := goal - global_position; g.y = 0; move = g.normalized() * 1.0; look = move
			if dist < 6.0 and hero.hp > 0 and not hero.frozen and Fx.world.clear(global_position, hero.global_position): rouse()
		S.HOWL:
			look = to; turn = 5.0
			if t > 0.35 and not landed: landed = true; Sfx.play("growl", 3, 0.0); Fx.shake(0.35); Air.shock(global_position, 0.8); for b in Fray.near(global_position, 12.0): if b is Beast: b.patience = 0.0
			if t > 0.9: patience = 0.1; go(S.STALK)
		S.STALK:
			if (dist > 12.0 or hero.global_position.y > 0.1 and dist > 3.0) and Fx.world.pen == Vector4.ZERO: goal = home; go(S.PROWL); return
			look = to; patience -= d * (2.2 if hero.state == Hero.S.ATTACK else 1.0); var ring := Vector3(-to.z, 0, to.x) * side; var reach := 3.3 if alpha else 2.6
			if dist > reach + 1.5: move = (to + ring * 0.35).normalized() * (4.2 if alpha else 4.9)            # it runs you down
			else: move = (ring + to * clampf((dist - reach) * 1.4, -1.0, 1.0)).normalized() * 3.0
			move += Fray.room(self) * 3.0
			if (is_on_wall() or edge_near) and t > 0.4: side = -side; t = 0.0
			if hero.hp <= 0: go(S.PROWL)
			elif patience < 0.0 and dist < 5.0 and Fx.world.clear(global_position, hero.global_position) and Fray.may(self):
				strike(); left = (2 if alpha else 1 if randf() < 0.4 else 0); go(S.SNAP if dist < 2.1 and not alpha else S.TELL); Sfx.play("growl", -3, 0.12)
		S.TELL:                       # crouched: it watches you, then it has chosen
			var time := 0.40 if left == 2 or not alpha else 0.24; look = to if t < time - 0.10 else facing; turn = 14.0; move = -to * 0.9
			if t > time: go(S.LUNGE); landed = false; velocity = facing * 13.0; Sfx.play("lunge", -2); Fx.dust(global_position, 7, 2.2); Fx.slash(model, 1.5, 1.6, -1.6, Color("#ff5a45"), 0.28, 0.45, 0.5)
		S.LUNGE:
			move = facing * lerpf(13.0, 3.0, smoothstep(0.14, 0.34, t)); accel = 200.0; turn = 0.0
			if not landed and dist < 1.05 + girth and facing.dot(to) > 0.1: touch(2, 9.0)
			if state == S.LUNGE and t > 0.34:
				if alpha and left > 0: left -= 1; strike(); go(S.TELL)
				else: relax(0.55 if not alpha else 1.0)
		S.SNAP:
			look = to if t < 0.16 else facing; turn = 16.0; move = Vector3.ZERO
			if t > 0.24: go(S.BITE); landed = false; velocity = facing * 6.5; Sfx.play("lunge", -7, 0.2); Fx.slash(model, 1.35, -1.1, 1.1, Color("#ff5a45"), 0.18, 0.5, 0.5)
		S.BITE:
			move = facing * (6.5 if t < 0.12 else 0.0); accel = 120.0; turn = 0.0
			if not landed and t < 0.16 and dist < 1.4 and facing.dot(to) > 0.25: touch(1, 6.0)
			if state == S.BITE and t > 0.22:
				if left > 0 and dist < 2.4: left -= 1; go(S.SNAP); t = 0.08
				else: relax(0.38)
		S.REST:
			turn = 2.0; look = to
			if t > rest_for:
				patience = randf_range(0.3, 1.1); side = -side
				if randf() < 0.45 and dist < 2.4 and spring(-to): pass
				else: go(S.STALK)
		S.HOP:
			look = to; move = hop * lerpf(8.5, 3.0, t / 0.26); accel = 300.0
			if t > 0.26: go(S.STALK)
		S.STAGGER:
			turn = 0.0
			if t > stun:
				patience = randf_range(0.15, 0.6)
				if rough > 2.4 and not alpha and spring(-to): rough = 0.0; patience = 0.0       # enough: it breaks away and comes straight back
				else: go(S.STALK)
		S.DEAD:
			turn = 0.0; if knock.length() > 4.0 and Fray.plough(self, knock.normalized(), thrown): knock *= 0.6
		S.FALL:
			sink += 26.0 * d; global_position += (velocity + Vector3.DOWN * sink) * d; model.rotation.x += d * 5.0; model.scale = Vector3.ONE * size * clampf(1.5 - t * 1.5, 0.02, 1.0)
			if t > 1.0: queue_free()
			return
	if look.length() > 0.1 and turn > 0.0: facing = Fx.turn(facing, look, 1.0 - exp(-turn * d))
	facing.y = 0; velocity = velocity.move_toward(move, accel * d)
	var keep := velocity; velocity += knock; velocity.y = 0; move_and_slide(); global_position.y = 0; velocity = keep
	var g: float = Fx.world.ground(global_position); edge_near = g < 0.5
	if g < 0.3:
		if knock.length() > 3.0:
			if g < -0.15: plunge()
		else: global_position = Fx.world.keep(global_position, 0.3)

func touch(n: int, push: float) -> void:
	match hero.take_hit(global_position, n, push):
		"hit", "blocked": landed = true; velocity *= -0.3; left = 0; relax(0.5)
		"parried": landed = true; knock = -facing * 9.0; dizzy(1.25)
		"missed": landed = hero.slipped
func relax(s: float) -> void: rest_for = s; go(S.REST)
func dizzy(s: float) -> void: stun = s; left = 0; go(S.STAGGER)
## Jumps clear, if there is ground to land on.
func spring(way: Vector3) -> bool:
	for a in [0.7 * side, -0.7 * side, 1.5 * side, 0.0]:
		var w := way.rotated(Vector3.UP, a)
		if Fx.world.ground(global_position + w * 1.6) > 0.6 and Fx.world.inside(global_position + w * 1.6): hop = w; go(S.HOP); Sfx.play("dodge", -14, 0.2); Fx.dust(global_position, 4, 1.8); return true
	return false

var far := false; var edge_near := false; var sink := 0.0
## Knocked over the edge: gone, and it counts.
func plunge() -> void:
	var was := dead; dead = true; velocity = knock * 0.7; go(S.FALL); collision_layer = 0; Sfx.play("fall", -8, 0.2); if not was: slain.emit(); Fray.spill(Fx.world.keep(global_position, 0.4), 14 if alpha else 3)

func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	if dead: return
	var set_ := state == S.TELL and t > 0.26 or state in [S.LUNGE, S.BITE]; var breach := state in [S.TELL, S.SNAP] and (heavy or not alpha and not set_); hp -= dmg; flash = 1.0; hold = 0.055; rough += 1.0
	var p := global_position + Vector3.UP * 0.5
	Fx.blood.hit(p, dir, 1.0 if heavy or hp <= 0 else 0.4); Sfx.play("wet", -7, 0.12); Fx.burst(p, Color("#f3fffb"), 7, 8.0, 0.03, dir, 70.0, 2.0, 0.2)
	if hp <= 0: die(dir, heavy); return
	Sfx.play("hit")
	if not heavy and (set_ or alpha and state not in [S.REST, S.STAGGER]): knock = dir * 1.2; return        # it has already chosen: a light blow no longer stops it
	model.scale = Vector3(1.24, 0.70, 1.24) * size; knock = dir * (11.0 if heavy else 5.0) * (0.55 if alpha else 1.0)
	if breach: Sfx.play("crunch", -6, 0.1); Fx.strike(p + Vector3.UP * 0.4, dir, 1.5); Fx.slow(0.45, 0.10); dizzy(0.80)         # caught in the act
	else: dizzy(maxf(0.36 if heavy else 0.21, stun - t if state == S.STAGGER else 0.0))
	if state != S.STAGGER: go(S.STAGGER)

func die(dir: Vector3, heavy := true) -> void:
	dead = true; go(S.DEAD); collision_layer = 0; collision_mask = 1; knock = dir * (14.0 if heavy else 10.0); hold = 0.05; Sfx.play("kill"); Fx.hitstop(140 if alpha else 55); Fx.shake(0.7 if alpha else 0.4); slain.emit(); Fray.spill(global_position, 14 if alpha else 3)
	if alpha: Fx.slow(0.3, 0.45)
	var tw := create_tween(); tw.tween_interval(0.46)
	tw.tween_callback(func():
		if state == S.FALL: tw.kill(); return
		Fx.blood.stain(global_position, 1.0); Fx.blood.throw(global_position + Vector3.UP * 0.3, Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(), 22, 4.0); Air.shock(global_position); Fx.burst(global_position + Vector3.UP * 0.3, Color("#ff5a3c"), 9, 4.0, 0.03, Vector3.UP, 60.0, -1.5, 0.9))
	tw.tween_property(model, "scale", Vector3.ONE * 0.01, 0.12); tw.tween_callback(queue_free)

func _exit_tree() -> void: Fray.done(self)

func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))

func _process(d: float) -> void:
	if far: return
	if hold > 0.0: model.position = Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.04, 0.04)); return
	model.position = Vector3.ZERO; var now := Time.get_ticks_msec() * 0.001 + home.x; var spd := velocity.length(); stride += spd * d * 4.2; var s := sin(stride); var c := cos(stride); var g := clampf(spd / 2.0, 0.0, 1.0); var rate := 18.0; var y := 0.5
	J("Body", 2 + 3 * c * g, 0, 2 * s * g); J("Head", 12 + 3 * sin(now * 1.7), 6 * sin(now * 0.8)); J("Jaw", 5 + 4 * sin(now * 3.0)); J("Tail", 12, 22 * sin(now * 3.1))
	J("LegFR", -26 * s * g - 6); J("LegBL", -26 * s * g + 8); J("LegFL", 26 * s * g - 6); J("LegBR", 26 * s * g + 8)
	J("ShinFR", 14 + 22 * maxf(0.0, c) * g); J("ShinFL", 14 + 22 * maxf(0.0, -c) * g); J("ShinBR", -20 - 14 * maxf(0.0, c) * g); J("ShinBL", -20 - 14 * maxf(0.0, -c) * g)
	var eyes := 1.0
	match state:
		S.TELL: y = 0.34; rate = 14.0; eyes = 2.4; J("Body", 10, 0, 3 * sin(now * 50.0)); J("Head", -14); J("Jaw", 32); J("LegFR", -42); J("LegFL", -42); J("ShinFR", 62); J("ShinFL", 62); J("LegBR", 34); J("LegBL", 34); J("ShinBR", -66); J("ShinBL", -66); J("Tail", 44)
		S.LUNGE: y = 0.62 if t < 0.2 else 0.5; rate = 34.0; eyes = 2.0; J("Body", -12); J("Head", -6); J("Jaw", 46); J("LegFR", -72); J("LegFL", -66); J("ShinFR", 12); J("ShinFL", 12); J("LegBR", 62); J("LegBL", 56); J("ShinBR", -10); J("ShinBL", -10); J("Tail", -10)
		S.SNAP: y = 0.44; rate = 26.0; eyes = 2.4; J("Body", 6, 0, 2 * sin(now * 50.0)); J("Head", -34); J("Jaw", 48); J("LegFR", -26); J("LegFL", -26); J("ShinFR", 44); J("ShinFL", 44); J("Tail", 30)
		S.BITE: y = 0.46; rate = 44.0; eyes = 2.0; J("Body", -4); J("Head", 24); J("Jaw", 2 if t > 0.07 else 50); J("LegFR", -50); J("LegFL", -40); J("LegBR", 44); J("LegBL", 40)
		S.HOP: y = 0.50 + 0.5 * sin(PI * clampf(t / 0.26, 0.0, 1.0)); rate = 34.0; J("Body", -16); J("LegFR", -40); J("LegFL", -40); J("ShinFR", 70); J("ShinFL", 70); J("LegBR", -10); J("LegBL", -10); J("ShinBR", -50); J("ShinBL", -50)
		S.HOWL: y = 0.54; rate = 13.0; eyes = 2.8; J("Body", -20); J("Head", -58 if t > 0.3 else 30, 3 * sin(now * 40.0)); J("Jaw", 56 if t > 0.3 else 10); J("LegBR", 24); J("LegBL", 24); J("ShinBR", -50); J("ShinBL", -50); J("Tail", -20)
		S.STAGGER: J("Body", -8, 0, 16); J("Head", -22, 28); J("Jaw", 30); rate = 30.0; eyes = 0.5
		S.DEAD: J("Body", 0, 0, 82); y = 0.24; J("Head", -26); eyes = 0.0; rate = 12.0
	var q := 1.0 - exp(-rate * d)
	for n in want: var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Body.position.y = lerpf(joints.Body.position.y, y, q)
	if not dead: model.scale = model.scale.lerp(Vector3.ONE * size, 1.0 - exp(-14.0 * d))
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-20.0 * d)); flash = maxf(0.0, flash - d * 8.0)
	for m in mats: m.set_shader_parameter("flash", flash); m.set_shader_parameter("power", eyes * (1.5 if alpha else 1.0))
