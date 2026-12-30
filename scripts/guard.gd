class_name Guard extends Foe
## The Hollow Guard. Its shield turns blows from the front: a full combo or one held swing breaks it, so does catching the spear on your own shield. Its back is always open. From afar it lowers its head and runs, and can be led into a wall or off an edge.
enum S { STAND, WAKE, WALK, THRUST, BASH, REST, OPEN, DEAD, RUSH }
const FULL := 3
var state := S.STAND; var joints := {}; var want := {}; var wall := FULL; var struck := false; var wait := 1.0; var stride := 0.0; var pace := Vector3.ZERO; var side := 1.0; var jolt := 0.0; var again := false; var touched := false

func ready_up() -> void:
	hp = 10; purse = 7; girth = 0.2; margin = 0.42; side = 1.0 if randf() < 0.5 else -1.0
	for n in ["GBody", "GHead", "GArmR", "GArmL", "GForeR", "GForeL", "GLegR", "GLegL", "Spear", "Tower"]: joints[n] = model.find_child(n, true, false); want[n] = joints[n].rotation
	model.scale = Vector3.ONE * 0.98; model.rotation.y = atan2(facing.x, facing.z); _process(1.0)
func turn_to(yaw: float) -> void: facing = Vector3(sin(yaw), 0, cos(yaw)); model.rotation.y = yaw
func go(s: S) -> void: state = s; t = 0.0; struck = false; touched = false
func wake() -> void: super(); go(S.WAKE); Sfx.play("clank", -3, 0.1); Sfx.play("growl", -8, 0.0); Fx.dust(global_position, 8, 2.0)

func danger(p: Vector3) -> bool:
	var v := p - global_position; v.y = 0; var l := v.length(); return state == S.THRUST and t > 0.36 and t < 0.68 and l < 3.0 or state == S.BASH and t > 0.18 and t < 0.44 and l < 2.1 or state == S.RUSH and t > 0.45 and l < 3.4 and facing.dot(v.normalized()) > 0.6
func ready_to() -> bool: return hero.hp > 0 and wait < 0.0 and Fray.may(self, 1.3)
func warn() -> void: Fx.warn(global_position + Vector3.UP * 1.75); Sfx.play("growl", -3, 0.1)
func think(d: float, to: Vector3, dist: float) -> Vector3:
	var move := Vector3.ZERO; jolt = maxf(0.0, jolt - d * 5.0)
	match state:
		S.STAND: if not never and dist < 6.2 and hero.hp > 0 and not hero.frozen and Fx.world.clear(global_position, hero.global_position): wake()
		S.WAKE: facing = Fx.turn(facing, to, 1.0 - exp(-4.0 * d)); if t > 0.6: go(S.WALK)
		S.WALK:
			facing = Fx.turn(facing, to, 1.0 - exp(-3.2 * d)); wait -= d                  # slow to turn: that is its weakness
			if hero.hp > 0 and dist < 12.0: move = (facing * clampf((dist - 1.9) * 1.6, -0.8, 1.0) + Vector3(-to.z, 0, to.x) * side * 0.45) * 2.3 + Fray.room(self) * 1.6
			if t > 2.0: t = 0.0; side = -side
			if wait < 0.0 and facing.dot(to) > 0.84 and Fx.world.clear(global_position, hero.global_position):
				var next := S.BASH if dist < 1.6 else S.THRUST if dist < 2.9 else S.RUSH if dist > 3.6 and dist < 8.0 and t > 0.5 else S.WALK
				if next != S.WALK and ready_to(): go(next); again = next == S.THRUST and hp <= 5; warn()
		S.THRUST:
			if t < 0.36: facing = Fx.turn(facing, to, 1.0 - exp(-9.0 * d))
			move = -facing * 0.9 if t < 0.46 else (facing * 7.0 if t < 0.62 else Vector3.ZERO)
			if t > 0.50 and not struck: struck = true; Sfx.play("lunge", 0, 0.06); Fx.slash(model, 3.0, -0.20, 0.20, Color("#ff5a45"), 0.24, 0.78, 2.3)
			if t > 0.50 and t < 0.66 and not touched:
				var v := hero.global_position - global_position; v.y = 0; var ahead := v.dot(facing)
				if ahead > 0.0 and ahead < 2.75 and absf(v.dot(Vector3(-facing.z, 0, facing.x))) < 0.55: hurt(2, 9.0)
			if state == S.THRUST and t > 0.80 and again: again = false; go(S.THRUST); t = 0.12
			elif state == S.THRUST and t > 0.80: rest_now(0.8)
		S.BASH:
			if t < 0.20: facing = Fx.turn(facing, to, 1.0 - exp(-10.0 * d))
			move = facing * (6.0 if t > 0.28 and t < 0.42 else -0.4)
			if t > 0.30 and not struck: struck = true; Sfx.play("swing3", -2, 0.1); Fx.slash(model, 1.9, -0.9, 0.9, Color("#ff5a45"), 0.2, 0.6, 0.6); if dist < 1.9 and facing.dot(to) > 0.45: hurt(1, 14.0)
			if state == S.BASH and t > 0.55: rest_now(0.6)
		S.RUSH:                        # behind the shield and blind: it runs until something stops it, and an edge does not
			if t < 0.48: facing = Fx.turn(facing, to, 1.0 - exp(-9.0 * d)); return Vector3.ZERO
			move = facing * 9.0; if fmod(t, 0.12) < d: Fx.dust(global_position, 4, 1.8)
			if not touched and dist < 1.15 and facing.dot(to) > 0.2: hurt(2, 13.0)
			if state == S.RUSH and is_on_wall() and t > 0.56 and get_wall_normal().dot(facing) < -0.5: Sfx.play("slam", -8); Fx.shake(0.4); Fx.dust(global_position, 14, 3.0); break_open()
			elif state == S.RUSH and t > 1.25: rest_now(0.9)
		S.REST: facing = Fx.turn(facing, to, 1.0 - exp(-1.4 * d)); if t > wait: go(S.WALK); wait = randf_range(0.3, 0.9)
		S.OPEN: if t > 1.9: go(S.WALK); wall = FULL; wait = 0.3
	pace = move; return move
func rest_now(s: float) -> void: Fray.done(self); go(S.REST); wait = s
func hurt(n: int, push: float) -> void:
	touched = true
	match hero.take_hit(global_position, n, push):
		"parried": break_open()
		"blocked": rest_now(0.9)
func break_open() -> void: Fray.done(self); go(S.OPEN); wall = 0; jolt = 1.0; Sfx.play("clank", 2, 0.05); Sfx.play("crunch", -2); Fx.hitstop(70); Fx.slow(0.4, 0.14); Fx.shake(0.45); Fx.strike(global_position + Vector3.UP * 1.0 + facing * 0.4, facing, 1.7); Fx.burst(global_position + Vector3.UP * 0.9 + facing * 0.4, Color("#ffd98a"), 26, 7.0, 0.04, facing + Vector3.UP * 0.5, 70.0, 6.0, 0.6)

## dir is the way the blow travels.
func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	if dead: return
	var was := asleep; if asleep: wake()
	if not was and facing.dot(-dir) > 0.15 and state in [S.WAKE, S.WALK, S.THRUST, S.BASH, S.RUSH]:
		wall -= 9 if dmg >= 3 else dmg; jolt = 1.0; knock = dir * (4.0 if heavy else 1.6); Sfx.play("clank", -3, 0.12); Fx.burst(global_position + Vector3.UP * 0.8 + facing * 0.5, Color("#ffd98a"), 9, 6.0, 0.03, -dir + Vector3.UP * 0.4, 60.0, 5.0, 0.35)
		if wall <= 0: break_open()
		elif Fx.world is Realm: Fx.world.hint("guard", "Hold the swing, then let go: that breaks a shield.")
		return
	if state == S.OPEN or facing.dot(dir) > 0.3: dmg += 1                 # wide open, or from behind
	hp -= dmg; flash = 1.0; jolt = 1.0; hold = 0.055; knock = dir * (9.0 if heavy and state == S.OPEN else 3.6); var p := global_position + Vector3.UP * 0.9; Sfx.play("hit"); Sfx.play("wet", -10, 0.12); Fx.blood.hit(p, dir, 0.9 if heavy or hp <= 0 else 0.4); Fx.burst(p, Color("#8d8268"), 8, 6.0, 0.05, dir + Vector3.UP * 0.4, 60.0, 9.0, 0.5)
	if hp > 0: return
	dead = true; Fray.done(self); go(S.DEAD); collision_layer = 0; slain.emit(); Fray.spill(global_position, 7); Sfx.play("kill"); Sfx.play("clank", 0, 0.0); Fx.hitstop(90); Fx.shake(0.55); Air.shock(global_position); Fx.blood.stain(global_position, 0.9)
	var w := create_tween(); w.tween_interval(0.5); w.tween_callback(func(): Sfx.play("land", -4); Fx.dust(global_position, 14, 2.8)); w.tween_interval(0.45); w.tween_callback(func(): Fx.burst(global_position + Vector3.UP * 0.2, Color("#4a4440"), 22, 5.0, 0.08, Vector3.UP, 80.0, 9.0, 0.8)); w.tween_property(model, "scale", Vector3(1.1, 0.03, 1.1), 0.14); w.tween_callback(queue_free)

func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))
func _process(d: float) -> void:
	if falling: return
	flash = maxf(0.0, flash - d * 7.0); var now := Air.t + home.x; var rate := 13.0; var g := clampf(pace.length() / 1.7, 0.0, 1.0) if not asleep and not dead else 0.0; stride += d * 5.4 * g; var s := sin(stride); var br := sin(now * 1.7); var y := 0.0
	J("GBody", 6 + br, 0, 2.0 * s * g); J("GHead", -2 - br); J("GArmL", -52, -16, 6); J("GForeL", -34 + 3 * br); J("Tower", 84, 16); J("GArmR", 22 + 6 * s * g, 0, -16); J("GForeR", -58); J("Spear", 30); J("GLegR", -24 * s * g - 5); J("GLegL", 24 * s * g + 7); y = absf(s) * 0.04 * g
	match state:
		S.STAND: J("GBody", 14); J("GHead", 26, 10); J("GArmL", -18, -10, 10); J("GForeL", -30); J("Tower", 46, 10); J("GArmR", -14, 0, -20); J("GForeR", -46); J("Spear", -30)
		S.WAKE: rate = 22.0; J("GHead", -8, 16 * sin(now * 36.0) * float(t < 0.4)); J("GBody", -4)
		S.THRUST:
			if t < 0.48: J("GBody", 2, -34); J("GArmR", 58, 0, -22); J("GForeR", -104); J("Spear", 48); J("GHead", 0, 30); y = -0.05; rate = 12.0; J("GLegL", -20); J("GLegR", 22)
			else: J("GBody", 20, 26); J("GArmR", -84, 6, 0); J("GForeR", -6); J("Spear", 88); J("GHead", -14, -22); y = -0.12; rate = 44.0; J("GLegL", -42); J("GLegR", 34); J("GArmL", -20, -40, 20)
		S.BASH:
			if t < 0.28: J("GBody", -8, 30); J("GArmL", -24, 24, 4); J("GForeL", -70); J("Tower", 88, -20); rate = 16.0
			else: J("GBody", 22, -20); J("GArmL", -88, -8, 0); J("GForeL", -8); J("Tower", 88, 10); rate = 40.0; J("GLegR", -36); J("GLegL", 26)
		S.RUSH: rate = 24.0; J("GBody", 34, 0, 3.0 * s); J("GHead", 14); J("GArmL", -84, -18, 0); J("GForeL", -24); J("Tower", 88, 6); J("GArmR", 40, 0, -30); J("GForeR", -60); J("Spear", 84); y = -0.08; if t < 0.48: J("GBody", 26, 0, 3 * sin(now * 44.0))
		S.REST: J("GBody", 22 + 3 * sin(now * 5.0)); J("GHead", 12); J("GArmL", -6, -10, 22); J("GForeL", -24); J("Tower", 30, 30); J("GArmR", -40, 0, -10); J("GForeR", -20); J("Spear", 66); y = -0.05; rate = 9.0
		S.OPEN: J("GBody", -22 + 4 * sin(now * 7.0), 12 * sin(now * 3.0)); J("GHead", -20, 22 * sin(now * 5.0)); J("GArmL", 10, 10, 74); J("GForeL", -20); J("Tower", 40, 20, 40); J("GArmR", 10, 0, -64); J("GForeR", -20); J("Spear", 10); J("GLegR", -18); J("GLegL", 20); rate = 16.0
		S.DEAD: J("GBody", 84 if t > 0.15 else -10, 8); J("GHead", 20); J("GArmL", -60, 0, 60); J("Tower", 30); J("GArmR", -30, 0, -60); J("GForeR", -10); J("GLegR", -60); J("GLegL", 20); y = -0.40; rate = 9.0
	var q := 1.0 - exp(-rate * d)
	for n in want: var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.GArmL.rotation.x += jolt * 0.25; model.position = -facing * jolt * 0.10 + Vector3.UP * minf(y, 0.05); joints.GBody.position.y = lerpf(joints.GBody.position.y, 0.74 + y, q)
	if not dead: model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-18.0 * d))
	for m in mats: m.set_shader_parameter("flash", flash); m.set_shader_parameter("power", 0.0 if asleep else (2.4 if state in [S.THRUST, S.BASH, S.RUSH] else 1.0))
