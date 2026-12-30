class_name Raven extends Node3D
## A gallows raven, big as a dog. It wheels over you out of reach, screams, and drops along the line it has drawn. Cut it down as it comes, or while it flaps on the ground.
signal slain
enum S { PERCH, CIRCLE, AIM, DIVE, DOWN, STAGGER, DEAD }
const HIGH := 2.7; const FAR := 7.6
static var frames: Array[ArrayMesh] = []
var hp := 2; var dead := false; var asleep := false; var aloft := true; var girth := 0.12; var state := S.CIRCLE; var t := 0.0; var facing := Vector3(1, 0, 0); var h := HIGH; var a := randf() * TAU; var side := 1.0 if randf() < 0.5 else -1.0; var patience := 1.0; var way := Vector3.RIGHT; var landed := false; var knock := Vector3.ZERO; var hold := 0.0; var flash := 0.0; var face := 1.0; var beat := randf(); var thrown := {}; var vel := Vector3.ZERO
var hero: Hero; var body := MeshInstance3D.new(); var shade := MeshInstance3D.new(); var line := MeshInstance3D.new(); var line_mat := StandardMaterial3D.new(); var pale := StandardMaterial3D.new()

func _ready() -> void:
	add_to_group("beasts"); hero = get_tree().get_first_node_in_group("hero"); patience = randf_range(0.7, 1.9)
	if frames.is_empty(): frames = Crow.draw_frames(Color(1.2, 0.26, 0.16))
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ink_bit.gdshader"); body.material_override = m; add_child(body); pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pale.albedo_color = Color(1.1, 1.05, 0.95); pale.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := PlaneMesh.new(); q.size = Vector2(1.2, 0.62); shade.mesh = q; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/shade.gdshader"); shade.material_override = sm; shade.position.y = 0.03; add_child(shade)
	var b := BoxMesh.new(); b.size = Vector3.ONE; line.mesh = b; line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; line.material_override = line_mat; line.top_level = true; line.visible = false; add_child(line)
	for x in [body, shade, line]: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func perch(y: float) -> void: state = S.PERCH; asleep = true; h = y
func go(s: S) -> void:
	if state in [S.AIM, S.DIVE] and s not in [S.AIM, S.DIVE]: Fray.done(self)
	state = s; t = 0.0; line.visible = false
func wake() -> void: asleep = false; go(S.CIRCLE); Sfx.play("flap", -5, 0.15); Sfx.play("caw", -6, 0.1); Fx.burst(global_position + Vector3.UP * h, Color("#121212"), 6, 2.2, 0.06, Vector3.UP, 80.0, 0.9, 1.4)
func danger(p: Vector3) -> bool: var v := p - global_position; v.y = 0; return state == S.DIVE and v.dot(way) > 0.0 and v.length() < 2.8 and absf(v.dot(Vector3(-way.z, 0, way.x))) < 0.9

func _physics_process(d: float) -> void:
	if hold > 0.0: hold -= d; return
	t += d; var v := hero.global_position - global_position; v.y = 0; var dist := v.length(); var was := global_position; var rise := HIGH
	match state:
		S.PERCH:
			if dist < 5.5 and hero.hp > 0 and not hero.frozen: wake()
			return
		S.CIRCLE:
			a += side * d * 1.25; patience -= d; var goal := hero.global_position + Vector3(cos(a) * 4.6, 0, sin(a) * 3.5) + Fray.room(self, 2.4) * 2.0; goal.y = 0; var g := goal - global_position; global_position += g.limit_length(minf(7.5, 1.5 + g.length() * 2.5) * d)
			if patience < 0.0 and hero.hp > 0 and dist < 6.5 and h > 2.2 and Fray.may(self, 1.3): way = v / maxf(dist, 0.01); go(S.AIM); Sfx.play("caw", 0, 0.06); Fx.warn(global_position + Vector3.UP * (h + 0.5))
		S.AIM:
			if t < 0.36: way = Fx.turn(way, v, 1.0 - exp(-16.0 * d))
			global_position -= way * d * 1.2; rise = HIGH + 0.3; draw_line()
			if t > 0.52: go(S.DIVE); landed = false; Sfx.play("lunge", -4, 0.1); Sfx.play("flap", -8)
		S.DIVE:
			rise = 0.62; global_position += way * d * 15.5
			if not landed and h < 1.35 and dist < 0.85:
				match hero.take_hit(global_position - way * 0.5, 1, 7.0):
					"hit", "blocked": landed = true
					"parried": landed = true; knock = -way * 8.0; go(S.STAGGER); t = -0.7
					"missed": landed = hero.slipped
			if state == S.DIVE and t > FAR / 15.5: go(S.DOWN); Sfx.play("land", -14, 0.2); Fx.dust(global_position, 6, 2.2)
		S.DOWN:
			rise = 0.30; global_position += way * d * 3.0 * maxf(0.0, 1.0 - t * 3.0)
			if t > 0.85: patience = randf_range(1.0, 2.4); a = atan2(-v.z, -v.x); side = -side; go(S.CIRCLE); Sfx.play("flap", -10, 0.2)
		S.STAGGER:
			rise = 0.35
			if t > 0.45: patience = randf_range(0.5, 1.3); a = atan2(-v.z, -v.x); go(S.CIRCLE)
		S.DEAD:
			rise = 0.12; if knock.length() > 4.0 and Fray.plough(self, knock.normalized(), thrown): knock *= 0.5
			if t > 0.7: Fx.blood.stain(global_position, 0.6); queue_free()
	h = lerpf(h, rise, 1.0 - exp(-(17.0 if state == S.DIVE else 5.0 if state == S.CIRCLE else 12.0) * d)); aloft = h > 1.4 and state != S.DEAD
	knock = knock.move_toward(Vector3.ZERO, 18.0 * d); global_position += knock * d; global_position.y = 0; vel = (global_position - was) / maxf(d, 0.001)

func draw_line() -> void:
	var l := minf(1.0, t * 4.5) * FAR; var hot := t > 0.36; line.visible = true; line_mat.albedo_color = Color(1.2, 0.80, 0.55) if hot else Color(0.80, 0.22, 0.16)
	line.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)).scaled_local(Vector3(0.10 if hot else 0.05, 0.01, maxf(l, 0.01))), global_position + way * l * 0.5 + Vector3.UP * 0.05)

func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	if dead: return
	if asleep: wake()
	hp -= dmg + int(state == S.DIVE); flash = 1.0; hold = 0.05; knock = dir * (10.0 if heavy or hp <= 0 else 6.0); var p := global_position + Vector3.UP * maxf(h, 0.5); Fx.blood.hit(p, dir, 0.7); Sfx.play("hit", -2, 0.12); Sfx.play("flap", -8, 0.2); Fx.burst(p, Color("#141414"), 12, 5.0, 0.08, dir + Vector3.UP * 0.6, 75.0, 3.5, 0.9)
	if hp > 0: go(S.STAGGER); return
	dead = true; go(S.DEAD); slain.emit(); Sfx.play("kill", -6, 0.1); Sfx.play("caw", -4, 0.25); Fx.hitstop(40); Fx.shake(0.3); Fx.burst(p, Color("#121212"), 22, 4.5, 0.10, Vector3.UP, 85.0, 1.6, 1.5); Fray.spill(global_position, 2)
func _exit_tree() -> void: Fray.done(self)

func _process(d: float) -> void:
	var cam := get_viewport().get_camera_3d(); flash = maxf(0.0, flash - d * 7.0); body.material_overlay = pale if flash > 0.45 else null; beat += d * (19.0 if state in [S.AIM, S.DOWN, S.STAGGER] else 10.0); var want := v_face(); if want != 0.0: face = want
	var tilt := 0.0; var f: int = Crow.FLAP[int(beat) % 6]
	match state:
		S.PERCH: f = 1 if fmod(beat, 9.0) < 1.2 else 0
		S.AIM: tilt = 0.55
		S.DIVE: f = 3; tilt = clampf(atan2(-way.z * 0.73 - 0.35 * float(t < 0.12), absf(way.x)), -1.35, 1.35)
		S.DOWN: tilt = 0.35 * sin(beat * 0.9)
		S.STAGGER: tilt = 1.2 * sin(t * 22.0)
		S.DEAD: f = 3; tilt = t * 16.0
	body.mesh = frames[f]; body.position = Vector3(0, h, 0) + (Vector3(randf_range(-0.07, 0.07), 0, 0) if hold > 0.0 else Vector3.ZERO); body.global_basis = cam.global_basis * Basis(Vector3.BACK, tilt * face) * Basis().scaled(Vector3(face, 1, 1) * 2.35 * (1.0 if not dead else maxf(0.05, 1.0 - maxf(0.0, t - 0.45) * 4.0)))
	shade.scale = Vector3.ONE * lerpf(1.1, 0.6, clampf(h / 3.0, 0, 1)); shade.visible = not asleep and Fx.world.ground(global_position) > 0.0
func v_face() -> float:
	if state in [S.AIM, S.DIVE]: return signf(way.x) if absf(way.x) > 0.05 else 0.0
	if state == S.CIRCLE and absf(vel.x) > 0.6: return signf(vel.x)
	return 0.0
