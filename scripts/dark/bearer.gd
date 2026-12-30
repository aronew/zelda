class_name Bearer extends Hero
## You, without a sword. You can walk, and you can raise the light or put it out. Everything else is up to the world.
const PACE := 4.5
var hid := 0.0; var under := false; var noise := 0.0; var latched := false; var press_t := -9.0; var was_down := false; var up := 0.0; var dread := 0.0; var pinned := Vector3.INF; var lan: Node3D; var paper: Array[ShaderMaterial] = []; var walked := 0.0; var raised := 0; var warmth := 0.0
func _ready() -> void:
	super(); model.find_child("Sword", true, false).visible = false; joints.Shield.visible = false; lan = joints.Lantern; lan.reparent(joints.HandL, false); lan.position = Vector3(0, -0.05, 0); lan.scale = Vector3.ONE * 1.25; paper.assign(mats.filter(func(m): return m.resource_name == "glow"))
	glow.light_energy = 0.0; glow.shadow_enabled = true; glow.shadow_bias = 0.08; glow.omni_attenuation = 0.9
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the light is in your own hand
func _unhandled_input(_e: InputEvent) -> void: pass

## Press and hold: up while you hold. A short tap: up until you press again.
func hand(d: float) -> void:
	var on := Input.is_action_pressed("lantern"); press_t += d
	if on and not was_down: press_t = 0.0; latched = not latched if lantern_up else true; set_light(latched)
	elif not on and was_down and press_t > 0.24 and lantern_up: latched = false; set_light(false)
	was_down = on
func set_light(on: bool) -> void:
	if on == lantern_up or state == S.DEAD: return
	lantern_up = on; latched = on
	if on: raised += 1; Sfx.play("lantern", -2); Fx.burst(glow.global_position, Color("#ffb45e"), 6, 1.8, 0.022, Vector3.UP, 60.0, -1.0, 0.7)
	else: Sfx.play("snuff", -9, 0.1)

func _physics_process(d: float) -> void:
	t += d; if state == S.DEAD: velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * d)); move_and_slide(); global_position = Fx.world.keep(global_position, 0.35); global_position.y = 0.0; return
	if not frozen: hand(d)
	var dir := Vector3.ZERO if frozen else input_dir(); var world: Area = Fx.world; var dry: Dry = world.dry
	under = dry.covers(global_position) and not lantern_up; hid = move_toward(hid, 1.0 if under else 0.0, d * 5.0)
	velocity = velocity.lerp(dir * PACE * (0.52 if dry.covers(global_position) else 1.0), 1.0 - exp(-13.0 * d)); velocity.y = 0.0
	if dir.length() > 0.1: facing = Fx.turn(facing, dir, 1.0 - exp(-14.0 * d)); walked += d
	var f := dry.near(global_position)          # nobody walks into a fire
	if f < 0.95: var v := global_position - dry.nearest(global_position); v.y = 0; velocity += v.normalized() * (0.95 - f) * 34.0
	move_and_slide(); global_position = world.keep(global_position, 0.30); global_position.y = 0.0; RenderingServer.global_shader_parameter_set("hero_pos", global_position)
	noise = move_toward(noise, 1.0, d * 1.7) if under and velocity.length() > 0.8 else move_toward(noise, 0.0, d * 1.2)
	warmth = warmth + d if lantern_up else 0.0
	if warmth > 0.22: dry.light(global_position + facing * 0.45, 0.95)

## Its beak has found you.
func snuff(from_: Vector3) -> void:
	if state == S.DEAD: return
	set_light(false); go(S.DEAD); var w := global_position - from_; w.y = 0; w = w.normalized(); velocity = w * 7.0; Sfx.play("kill", 1); Sfx.play("wet", 0); Fx.hitstop(90); Fx.shake(0.8); Fx.blood.hit(global_position + Vector3.UP * 0.7, w, 1.5); Fx.blood.stain(global_position + w * 0.8, 1.1, w); died.emit()
func rise(p: Vector3) -> void:
	global_position = p; velocity = Vector3.ZERO; go(S.MOVE); lantern_up = false; latched = false; noise = 0.0; model.scale = Vector3.ONE * 0.78; frozen = false

func _process(d: float) -> void:
	pose(d); up = lerpf(up, float(lantern_up), 1.0 - exp(-(14.0 if lantern_up else 20.0) * d)); var now := Air.t
	lan.global_basis = Basis(Vector3.UP, model.rotation.y) * Basis(Vector3.BACK, 0.10 * sin(now * 2.1) + 0.22 * sin(stride) * clampf(velocity.length() / PACE, 0, 1)) * Basis(Vector3.RIGHT, 0.08 * sin(now * 1.6)) * Basis.from_scale(Vector3.ONE * 0.98)
	for m in paper: m.set_shader_parameter("power", 0.10 + 1.5 * up)
	for m in mats: if m not in paper: m.set_shader_parameter("lift", lerpf(0.62, 0.30, hid))
	glow.global_position = lan.global_position + Vector3(0, 0.10, 0) + facing * 0.12
	var f := 1.0 + 0.05 * sin(now * 11.0) + 0.04 * sin(now * 27.0); glow.light_energy = (0.10 * (1.0 - hid) + 1.25 * up) * f; glow.omni_range = 1.8 + 6.6 * up

func pose(d: float) -> void:
	var now := Air.t; var spd := Vector2(velocity.x, velocity.z).length(); var run := clampf(spd / PACE, 0.0, 1.0); var br := sin(now * 2.2); var q := 1.0 - exp(-18.0 * d); var low := maxf(hid, dread * 0.45 * (1.0 - up))
	stride += spd * d * 2.35; var s := sin(stride); var c := cos(stride)
	J("Hips", 4 * run + 10 * low, 8 * s * run); J("Torso", lerpf(4 + br, 16, run) + 34 * low, -13 * s * run); J("Head", lerpf(-2 - br, -10, run) - 30 * low, 6 * s * run + 16 * sin(now * 0.7) * (1.0 - run))
	J("LegR", lerpf(-7, -46 * s - 8, run) - 62 * low, 0, -5); J("LegL", lerpf(4, 46 * s - 8, run) - 62 * low, 0, 5); J("ShinR", lerpf(8, 36 + 38 * c, run) + 74 * low); J("ShinL", lerpf(6, 36 - 38 * c, run) + 74 * low)
	J("ArmR", lerpf(8, 36 * s, run) - 30 * low, 0, -12); J("ForeR", lerpf(-20, -58, run) - 30 * low); J("HandR", 0)
	J("ArmL", lerpf(lerpf(10, -30 * s, run) - 20 * low, -118 + br * 2, up), 12 * up, lerpf(14, 8, up)); J("ForeL", lerpf(-26, -16, up)); J("HandL", 0)
	var drop := 0.02 + 0.04 * run + 0.34 * low; var bob := absf(s) * 0.055 * run + br * 0.006
	if run > 0.3 and int(stride / PI) != last_step: last_step = int(stride / PI); Sfx.play("step%d" % randi_range(1, 3), -15 - 8 * low, 0.15); if under: Sfx.play("rustle", -14, 0.2)
	if state == S.DEAD: J("Torso", 58, 20); J("Head", 30); J("LegR", -80); J("ShinR", 120); J("LegL", -30); J("ShinL", 70); J("ArmR", -40, 0, -50); J("ArmL", -20, 0, 60); drop = 0.52
	for n in want:
		if n in ["Lantern", "Shield", "SwordTip"]: continue
		var r: Vector3 = joints[n].rotation; joints[n].rotation = Vector3(lerp_angle(r.x, want[n].x, q), lerp_angle(r.y, want[n].y, q), lerp_angle(r.z, want[n].z, q))
	joints.Hips.position.y = lerpf(joints.Hips.position.y, rest.Hips.y - drop + bob, q); model.rotation.y = lerp_angle(model.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-20.0 * d))
