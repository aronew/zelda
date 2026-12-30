class_name Beast extends CharacterBody3D
## Thornback: circles, crouches with a readable tell, then lunges. One attacks at a time.
signal slain
enum S { PROWL, STALK, TELL, LUNGE, REST, STAGGER, DEAD, FALL }
static var token: Beast = null
var hp := 5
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
var joints := {}
var want := {}
var mats: Array[ShaderMaterial] = []
@onready var model: Node3D = $Model
var hero: Hero

func _ready() -> void:
	add_to_group("beasts"); home = global_position; goal = home; side = 1.0 if randf() < 0.5 else -1.0; patience = randf_range(0.7, 1.8)
	for n in ["Body", "Head", "Jaw", "Tail", "LegFR", "LegFL", "LegBR", "LegBL", "ShinFR", "ShinFL", "ShinBR", "ShinBL"]: joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO
	mats = Fx.own_materials(model, 0.6); model.scale = Vector3.ONE * 0.78; model.rotation.y = atan2(facing.x, facing.z)

func go(s: S) -> void:
	if token == self and s in [S.STALK, S.STAGGER, S.DEAD, S.PROWL, S.FALL]: token = null
	state = s; t = 0.0

func _physics_process(d: float) -> void:
	if not hero: hero = get_tree().get_first_node_in_group("hero")
	if asleep: return
	t += d; knock = knock.move_toward(Vector3.ZERO, 26.0 * d); var move := Vector3.ZERO; var look := facing; var turn := 7.0; var accel := 22.0
	var v := hero.global_position - global_position; v.y = 0; var dist := v.length(); var to := v / maxf(dist, 0.01); far = dist > 20.0 and state == S.PROWL
	if far: return
	match state:
		S.PROWL:
			if global_position.distance_to(goal) < 0.3 or t > 3.5: goal = home + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.1, 1.1)); t = randf_range(0.0, 1.5)
			var g := goal - global_position; g.y = 0; move = g.normalized() * 1.0; look = move
			if dist < 5.0 and hero.hp > 0 and not hero.frozen and Fx.world.clear(global_position, hero.global_position): Sfx.play("growl", -5); go(S.STALK)
		S.STALK:
			if dist > 9.5 or (hero.global_position.y > 0.1 and dist > 3.0): goal = home; go(S.PROWL); return
			look = to; var ring := Vector3(-to.z, 0, to.x) * side; move = (ring + to * clampf((dist - 2.9) * 1.4, -1.0, 1.0)).normalized() * 2.1; patience -= d
			if (is_on_wall() or edge) and t > 0.4: side = -side; t = 0.0
			if hero.hp <= 0: go(S.PROWL)
			elif patience < 0.0 and dist < 3.9 and Fx.world.clear(global_position, hero.global_position) and (token == null or not is_instance_valid(token)): token = self; go(S.TELL); Sfx.play("growl", -1, 0.12)
		S.TELL:
			look = to if t < 0.42 else facing; turn = 9.0; move = -to * 0.7
			if t > 0.6: go(S.LUNGE); landed = false; velocity = facing * 10.5; Sfx.play("lunge", -2); Fx.dust(global_position, 7, 2.2); Fx.slash(model, 1.5, 1.6, -1.6, Color("#ff5a45"), 0.30, 0.45, 0.5)
		S.LUNGE:
			move = facing * lerpf(10.0, 2.0, smoothstep(0.12, 0.36, t)); accel = 200.0; turn = 0.0
			if not landed and dist < 1.05 and facing.dot(to) > 0.1:
				match hero.take_hit(global_position, 2):
					"hit", "blocked": landed = true; velocity *= -0.3; go(S.REST)
					"parried": landed = true; knock = -facing * 8.0; go(S.STAGGER); t = -0.8
			if state == S.LUNGE and t > 0.38: go(S.REST)
		S.REST:
			turn = 2.0; look = to
			if t > 0.75: patience = randf_range(1.0, 2.1); side = -side; go(S.STALK)
		S.STAGGER:
			turn = 0.0
			if t > 0.34: patience = randf_range(0.35, 0.9); go(S.STALK)
		S.DEAD: turn = 0.0
		S.FALL:
			sink += 26.0 * d; global_position += (velocity + Vector3.DOWN * sink) * d; model.rotation.x += d * 5.0; model.scale = Vector3.ONE * 0.78 * clampf(1.5 - t * 1.5, 0.02, 1.0)
			if t > 1.0: queue_free()
			return
	if look.length() > 0.1 and turn > 0.0: facing = Fx.turn(facing, look, 1.0 - exp(-turn * d))
	facing.y = 0; velocity = velocity.move_toward(move, accel * d)
	var keep := velocity; velocity += knock; velocity.y = 0; move_and_slide(); global_position.y = 0; velocity = keep
	var g: float = Fx.world.ground(global_position); edge = g < 0.4
	if g < 0.3:
		if knock.length() > 3.0:
			if g < -0.15: plunge()
		else: global_position = Fx.world.keep(global_position, 0.3)

var far := false; var edge := false; var sink := 0.0
## Knocked over the edge: gone, and it counts.
func plunge() -> void:
	var was := dead; dead = true; velocity = knock * 0.7; go(S.FALL); collision_layer = 0; Sfx.play("fall", -8, 0.2); if not was: slain.emit()

func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	hp -= dmg; flash = 1.0; knock = dir * (9.5 if heavy else 5.5); model.scale = Vector3(1.2, 0.72, 1.2) * 0.78
	var p := global_position + Vector3.UP * 0.5
	Fx.blood.hit(p, dir, 1.0 if heavy or hp <= 0 else 0.4); Sfx.play("wet", -7, 0.12); Fx.burst(p, Color("#f3fffb"), 7, 8.0, 0.03, dir, 70.0, 2.0, 0.2)
	if hp <= 0: die(dir)
	else: Sfx.play("hit"); go(S.STAGGER)

func die(dir: Vector3) -> void:
	dead = true; go(S.DEAD); collision_layer = 0; collision_mask = 1; knock = dir * 11.0; Sfx.play("kill"); Fx.hitstop(150); Fx.shake(0.55); slain.emit()
	var tw := create_tween(); tw.tween_interval(0.42)
	tw.tween_callback(func():
		if state == S.FALL: tw.kill(); return
		Fx.blood.stain(global_position, 1.0); Fx.blood.throw(global_position + Vector3.UP * 0.3, Vector3(randf() - 0.5, 0, randf() - 0.5).normalized(), 22, 4.0); Air.shock(global_position); Fx.burst(global_position + Vector3.UP * 0.3, Color("#ff5a3c"), 9, 4.0, 0.03, Vector3.UP, 60.0, -1.5, 0.9))
	tw.tween_property(model, "scale", Vector3.ONE * 0.01, 0.12); tw.tween_callback(queue_free)

func _exit_tree() -> void:
	if token == self: token = null

func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))

func _process(d: float) -> void:
	if far: return
	var now := Time.get_ticks_msec() * 0.001 + home.x; var spd := velocity.length(); stride += spd * d * 4.2; var s := sin(stride); var c := cos(stride); var g := clampf(spd / 2.0, 0.0, 1.0); var rate := 18.0; var y := 0.5
	J("Body", 2 + 3 * c * g, 0, 2 * s * g); J("Head", 12 + 3 * sin(now * 1.7), 6 * sin(now * 0.8)); J("Jaw", 5 + 4 * sin(now * 3.0)); J("Tail", 12, 22 * sin(now * 3.1))
	J("LegFR", -26 * s * g - 6); J("LegBL", -26 * s * g + 8); J("LegFL", 26 * s * g - 6); J("LegBR", 26 * s * g + 8)
	J("ShinFR", 14 + 22 * maxf(0.0, c) * g); J("ShinFL", 14 + 22 * maxf(0.0, -c) * g); J("ShinBR", -20 - 14 * maxf(0.0, c) * g); J("ShinBL", -20 - 14 * maxf(0.0, -c) * g)
	var eyes := 1.0
	match state:
		S.TELL: y = 0.34; rate = 14.0; eyes = 2.4; J("Body", 10, 0, 3 * sin(now * 50.0)); J("Head", -14); J("Jaw", 32); J("LegFR", -42); J("LegFL", -42); J("ShinFR", 62); J("ShinFL", 62); J("LegBR", 34); J("LegBL", 34); J("ShinBR", -66); J("ShinBL", -66); J("Tail", 44)
		S.LUNGE: y = 0.62 if t < 0.2 else 0.5; rate = 34.0; eyes = 2.0; J("Body", -12); J("Head", -6); J("Jaw", 46); J("LegFR", -72); J("LegFL", -66); J("ShinFR", 12); J("ShinFL", 12); J("LegBR", 62); J("LegBL", 56); J("ShinBR", -10); J("ShinBL", -10); J("Tail", -10)
		S.STAGGER: J("Body", -8, 0, 16); J("Head", -22, 28); J("Jaw", 30); rate = 30.0; eyes = 0.5
		S.DEAD: J("Body", 0, 0, 82); y = 0.24; J("Head", -26); eyes = 0.0; rate = 12.0
	var q := 1.0 - exp(-rate * d)
	for n in want: var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Body.position.y = lerpf(joints.Body.position.y, y, q)
	if not dead: model.scale = model.scale.lerp(Vector3.ONE * 0.78, 1.0 - exp(-14.0 * d))
	model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-20.0 * d)); flash = maxf(0.0, flash - d * 8.0)
	for m in mats: m.set_shader_parameter("flash", flash); m.set_shader_parameter("power", eyes)
