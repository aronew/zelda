class_name Straw extends Foe
## The Hollow Archer. It hangs on its post like any scarecrow until you are in range. The line it draws shows where the arrow will go.
enum S { SLEEP, WAKE, REST, AIM, HOP, STAGGER, DEAD }
var state := S.SLEEP; var joints := {}; var want := {}; var aim := Vector3(0, 0, 1); var line: MeshInstance3D; var loosed := false; var wait := 0.8; var from := Vector3.ZERO; var to_ := Vector3.ZERO; var hop := 0.0; var bent := 0.0; var reach := 11.5

func ready_up() -> void:
	hp = 3; purse = 4; girth = 0.1; margin = 0.4
	for n in ["StrawBody", "StrawHead", "SArmR", "SArmL", "SForeR", "SForeL"]: joints[n] = model.find_child(n, true, false); want[n] = Vector3.ZERO
	model.find_child("Bow", true, false).visible = false; model.scale = Vector3.ONE * 1.12; model.rotation.y = atan2(facing.x, facing.z)
	line = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3.ONE; line.mesh = b; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.95, 0.30, 0.20); line.material_override = m; line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; line.visible = false; line.top_level = true; add_child(line)
func go(s: S) -> void: state = s; t = 0.0; loosed = false; line.visible = false
func wake() -> void: super(); go(S.WAKE); Sfx.play("creak", 0, 0.08); Fx.shake(0.12); model.find_child("Bow", true, false).visible = true; Fx.burst(global_position + Vector3.UP * 1.3, Color("#a98a45"), 12, 3.4, 0.03, Vector3.UP, 80.0, 5.0, 0.8); get_tree().call_group("birds", "scare", global_position, 6.0)

func open_to(p: Vector3) -> bool: var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, Vector3(p.x, 0.7, p.z), 1); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func think(d: float, to: Vector3, dist: float) -> Vector3:
	match state:
		S.SLEEP: if not never and dist < 7.0 and hero.hp > 0 and not hero.frozen: wake()
		S.WAKE:
			facing = Fx.turn(facing, to, 1.0 - exp(-3.0 * d)); if t > 0.75: go(S.AIM)
		S.REST:
			facing = Fx.turn(facing, to, 1.0 - exp(-5.0 * d))
			if hero.hp <= 0 or dist > reach + 3.0: return Vector3.ZERO
			if dist < 3.3 and t > 0.25: leap_from(to)
			elif t > wait: if dist > reach or not open_to(hero.global_position) or randf() < 0.35: leap_from(-to if dist > reach * 0.8 else to.rotated(Vector3.UP, 1.4 if randf() < 0.5 else -1.4))
			else: pass
			if state == S.REST and t > wait: go(S.AIM)
		S.AIM:
			if t < 0.82: aim = Fx.turn(aim if t > 0.05 else to, to, 1.0 - exp(-9.0 * d))
			facing = Fx.turn(facing, aim, 1.0 - exp(-14.0 * d)); draw_line()
			if t > 1.08 and not loosed: loosed = true; line.visible = false; Sfx.play("twang", -3, 0.06); Shot.fire(global_position + aim * 0.55, aim, 12.5, 2, true); knock = -aim * 2.0
			if t > 1.4: go(S.REST); wait = randf_range(0.7, 1.5)
		S.HOP:
			hop = clampf(t / 0.36, 0.0, 1.0); var p := from.lerp(to_, hop); global_position = Vector3(p.x, 0, p.z)
			if hop >= 1.0: hop = 0.0; go(S.REST); wait = randf_range(0.2, 0.7); Sfx.play("land", -14, 0.2); Fx.dust(global_position, 5, 1.6)
		S.STAGGER: if t > 0.36: go(S.REST); wait = 0.3
	return Vector3.ZERO

func leap_from(away: Vector3) -> void:
	for a in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2]:
		var p := global_position - away.rotated(Vector3.UP, a) * 2.1
		if Fx.world.ground(p) > 0.55 and Fx.world.clear(global_position, p) and open_to(p) and Fx.world.inside(p): from = global_position; to_ = p; go(S.HOP); Sfx.play("creak", -9, 0.25); return

func danger(p: Vector3) -> bool: return state == S.AIM and t > 0.86 and absf((p - global_position).dot(Vector3(-aim.z, 0, aim.x))) < 0.9
func draw_line() -> void:
	var a := global_position + aim * 0.6 + Vector3.UP * 0.75; var q := PhysicsRayQueryParameters3D.create(a, a + aim * 13.0, 1); var hit := get_world_3d().direct_space_state.intersect_ray(q); var l := 13.0 if hit.is_empty() else a.distance_to(hit.position); var hot := t > 0.82
	line.visible = t > 0.12; l *= minf(1.0, (t - 0.12) * 4.0); line.global_transform = Transform3D(Basis(Vector3.UP, atan2(aim.x, aim.z)).scaled_local(Vector3(0.055 if hot else 0.022, 0.012, maxf(l, 0.01))), a + aim * l * 0.5)
	(line.material_override as StandardMaterial3D).albedo_color = Color(1.2, 0.86, 0.62) if hot else Color(0.80, 0.24, 0.17)

func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	if dead: return
	if asleep: wake()
	hp -= dmg; flash = 1.0; hold = 0.05; knock = dir * (11.0 if heavy else 5.0); hop = 0.0; var p := global_position + Vector3.UP * 1.1; Fx.burst(p, Color("#c4a255"), 16, 6.0, 0.035, dir + Vector3.UP * 0.3, 60.0, 6.0, 0.7); Fx.burst(p, Color("#443a28"), 6, 4.0, 0.06, dir, 60.0, 8.0, 0.6)
	if hp > 0: Sfx.play("hit"); Sfx.play("rustle", -8, 0.2); go(S.STAGGER); return
	dead = true; collision_layer = 0; go(S.DEAD); slain.emit(); Sfx.play("kill", -4); Sfx.play("creak", -3); Fx.hitstop(55); Fray.spill(global_position, purse); Fx.shake(0.4); Air.shock(global_position); Fx.burst(p, Color("#a98a45"), 40, 7.0, 0.035, Vector3.UP, 85.0, 5.0, 1.2); Fx.burst(p, Color("#5f5136"), 14, 5.0, 0.09, Vector3.UP, 85.0, 7.0, 0.9)
	var w := create_tween(); w.tween_property(model, "rotation:x", 1.45, 0.30).set_ease(Tween.EASE_IN); w.tween_callback(func(): Fx.dust(global_position, 10, 2.4); Sfx.play("land", -8)); w.tween_interval(0.35); w.tween_property(model, "scale", Vector3.ONE * 0.02, 0.16); w.tween_callback(queue_free)

func J(n: String, x: float, y := 0.0, z := 0.0) -> void: want[n] = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))
func _process(d: float) -> void:
	if falling: return
	flash = maxf(0.0, flash - d * 7.0); var now := Air.t + home.x; var g := Air.at(global_position); var rate := 14.0
	J("StrawBody", 3 + 2 * sin(now * 1.3), 0, -10 * g + 2 * sin(now * 0.9)); J("StrawHead", 34, 18, 8 + 4 * sin(now * 1.1)); J("SArmR", 0, 0, 9 + 3 * sin(now * 1.7) - 8 * g); J("SArmL", 0, 0, -9 + 3 * sin(now * 1.5) - 8 * g); J("SForeR", 0, 0, 55); J("SForeL", 0, 0, -40)
	match state:
		S.WAKE: rate = 26.0; J("StrawBody", -6, 8 * sin(now * 40.0) * float(t < 0.5)); J("StrawHead", -10, 14 * sin(now * 34.0) * float(t < 0.5)); J("SForeR", 0, 0, 10); J("SForeL", 0, -20, 0)
		S.REST, S.HOP: J("StrawHead", 0, 5 * sin(now * 2.0)); J("SArmL", 0, -40, -16); J("SForeL", 0, -20, 0); J("SArmR", 0, 50, 20); J("SForeR", 0, 60, 0); J("StrawBody", 6 - 16 * sin(PI * hop), 0, 6 * sin(now * 3.0))
		S.AIM: rate = 18.0; bent = clampf(t / 0.8, 0.0, 1.0); J("StrawBody", 0, -34); J("StrawHead", 0, 32); J("SArmL", 0, -56); J("SForeL", 0, 0); J("SArmR", 0, lerpf(120, 34, bent), 4); J("SForeR", 0, lerpf(20, 118, bent), 0); if loosed: J("SArmR", 0, 10, 20); J("SForeR", 0, 10, 0)
		S.STAGGER: rate = 30.0; J("StrawBody", -26, 20, 14); J("StrawHead", -30); J("SArmR", 0, 20, -30); J("SArmL", 0, -20, 30)
	if never: J("StrawHead", 40, -14, 10 + 4 * sin(now * 1.1))
	var q := 1.0 - exp(-rate * d)
	for n in want: var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	model.position.y = 0.75 * sin(PI * hop); if not dead: model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-18.0 * d))
	for m in mats: m.set_shader_parameter("flash", flash); m.set_shader_parameter("power", 0.0 if asleep else (2.2 if state == S.AIM else 1.0))
