class_name Fore extends Node3D
## The layer nearest the camera: boughs, wheat and claws that slide past faster than the ground, leaves that hide secrets, and now and then a raven.
const H := 20.0 * sin(Stage.CAM_PITCH)          # camera height over the floor
const FOOT := {"bough": 0.0, "ivy": 0.0, "claw": 0.0, "wheat": 1.0, "bramble": 1.0, "canopy": 2.0, "canopy_red": 2.0, "cage": 3.0}
var ends: Array[Vector3] = []              # where each of the loose ones grows from
var covers := []; var loose: Array[ShaderMaterial] = []; var dim := 1.0; var bird: MeshInstance3D; var bird_v := Vector3.ZERO; var bird_t := 9.0; var call_t := 3.0
var hero: Hero; var near := 0.0; var tense := false

## A painting that covers floor point g when the camera looks straight at it. h: height over the floor, w: how wide it looks there.
func sheet(kind: String, g: Vector3, h: float, w: float, turn := 0.0, mirror := false, order := 20) -> ShaderMaterial:
	var tex: Texture2D = load("res://assets/fore/%s.png" % kind); var k := (H - h) / H; var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(w, w * tex.get_height() / tex.get_width()) * k; m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = Transform3D(Basis(Vector3.RIGHT, -Stage.CAM_PITCH) * Basis(Vector3.BACK, deg_to_rad(turn)) * Basis.from_scale(Vector3(-1 if mirror else 1, 1, 1)), g + Vector3(0, h, h / tan(Stage.CAM_PITCH)))
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/fore.gdshader"); s.set_shader_parameter("art", tex); s.set_shader_parameter("foot", FOOT[kind]); s.set_shader_parameter("root", Vector3(-q.size.x * 0.5, 0, 0) if FOOT[kind] < 0.5 else Vector3(0, q.size.y * (0.5 if FOOT[kind] > 2.5 else -0.5), 0)); s.render_priority = order; m.material_override = s; add_child(m); return s

func setup(data: Dictionary, leaves: String) -> void:
	for f in data.fore:
		loose.append(sheet(f[0], Vector3(f[1], 0, f[2]), f[3], f[4], f[5], f[6] > 0, 30)); var m: Node3D = get_child(-1); ends.append(m.transform * (loose[-1].get_shader_parameter("root") as Vector3))
	for c in data.covers:
		var mats := []; var i := 0
		for b in c.blobs: i += 1; var m := sheet(leaves, Vector3(b[0], 0, b[1]), 2.5 + 0.12 * i, b[2], i * 77.0, i % 2 == 0, 20 + i); m.set_shader_parameter("clearing", 0.075); m.set_shader_parameter("faint", 0.0); mats.append(m)
		covers.append({"name": c.name, "zone": c.zone, "mats": mats, "open": 0.0, "found": Game.done.has("cover_" + c.name)})
	bird = MeshInstance3D.new(); var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/ink_bit.gdshader"); bird.material_override = bm; bird.visible = false; add_child(bird)

## Nothing may be seen to end in mid-air: 1 while the end it grows from is off the screen, 0 once that has come well into view.
func uncut(i: int) -> float:
	var cam := get_viewport().get_camera_3d(); var s := get_viewport().get_visible_rect().size; if not cam or cam.is_position_behind(ends[i]): return 1.0
	var q := cam.unproject_position(ends[i]) / s; return clampf(1.0 - 14.0 * minf(minf(q.x, 1.0 - q.x), minf(q.y, 1.0 - q.y)), 0.0, 1.0)

func under(c: Dictionary, p: Vector3) -> bool: return absf(p.x - c.zone[0]) < c.zone[2] and absf(p.z - c.zone[1]) < c.zone[3]

func _process(d: float) -> void:
	if not hero: hero = get_tree().get_first_node_in_group("hero"); return
	var p := hero.global_position; var busy: bool = Fx.world.pen != Vector4.ZERO; near -= d
	if near < 0.0: near = 0.25; tense = get_tree().get_nodes_in_group("beasts").any(func(b): return not b.dead and not b.get("asleep") and b.global_position.distance_to(p) < 8.0)
	dim = move_toward(dim, 0.30 if busy else (0.55 if tense else 1.0), d * 1.5); call_t -= d
	for m in loose: m.set_shader_parameter("dim", dim * (uncut(loose.find(m)) if Fx.world is Field else 1.0))
	for c in covers:
		var on := under(c, p); c.open = move_toward(c.open, 1.0 if on else 0.0, d / (0.75 if on else 2.2))        # opens fast from where you stand, closes slowly behind you
		for m in c.mats: m.set_shader_parameter("open", c.open)
		if on and not c.found: c.found = true; Game.done["cover_" + c.name] = true; Sfx.play("rustle", 0); Air.shock(p, 0.8); Fx.world.found(c.name)
		elif not c.found and call_t < 0.0 and Vector2(p.x - c.zone[0], p.z - c.zone[1]).length() < 13.0: call_t = randf_range(3.5, 6.0); Sfx.play("caw", -15, 0.05)      # something is in there
	bird_t -= d
	if bird.visible:
		bird.position += bird_v * d; bird.mesh = Crow.frames[Crow.FLAP[int(Air.t * 7.0) % Crow.FLAP.size()]]
		if bird.position.x > Air.middle.x + 14.0: bird.visible = false; bird_t = randf_range(16.0, 30.0)
	elif bird_t < 0.0 and Crow.frames.size() > 2 and not busy:
		bird.visible = true; bird_v = Vector3(7.5, 0.25, randf_range(-1.6, 0.8)); bird.position = Air.middle + Vector3(-11, 7.4, 6.9 + randf_range(-3.0, 2.0)); bird.basis = Basis(Vector3.RIGHT, -Stage.CAM_PITCH) * Basis.from_scale(Vector3.ONE * 3.4); bird.mesh = Crow.frames[3]; Sfx.play("flap", -11, 0.1)
