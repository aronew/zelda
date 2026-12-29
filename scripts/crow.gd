class_name Crow extends Node3D
## A crow that pecks until something comes too close, then leaves and comes back later.
## The outlines are the pigeons of Dead Sols, as reused in Twins (look_test/dead_sols_shapes.gd).
const STAND := [0.232, -0.276, 0.200, -0.306, 0.156, -0.322, 0.108, -0.300, 0.080, -0.248, 0.010, -0.212, -0.100, -0.158, -0.232, -0.094, -0.262, -0.058, -0.150, -0.066, -0.050, -0.046, 0.040, -0.046, 0.118, -0.090, 0.152, -0.160, 0.160, -0.222, 0.196, -0.262]
const PECK := [0.262, -0.014, 0.258, -0.070, 0.226, -0.106, 0.180, -0.142, 0.110, -0.196, 0.010, -0.222, -0.100, -0.186, -0.226, -0.146, -0.262, -0.120, -0.150, -0.096, -0.050, -0.052, 0.040, -0.044, 0.112, -0.062, 0.160, -0.068, 0.206, -0.060, 0.236, -0.040]
const FOLDED := [0.070, -0.196, -0.030, -0.176, -0.130, -0.122, -0.222, -0.074, -0.110, -0.084, 0.010, -0.090, 0.072, -0.124]
const FOLDED_LOW := [0.062, -0.186, -0.030, -0.192, -0.130, -0.158, -0.216, -0.126, -0.110, -0.104, 0.010, -0.086, 0.072, -0.110]
const FLY := [0.226, -0.004, 0.190, -0.044, 0.140, -0.060, 0.070, -0.058, -0.060, -0.052, -0.180, -0.030, -0.286, -0.046, -0.300, 0.006, -0.274, 0.036, -0.180, 0.022, -0.040, 0.056, 0.080, 0.050, 0.150, 0.022, 0.190, 0.010]
const WINGS := [
	[0.076, -0.034, 0.112, -0.160, 0.084, -0.330, 0.010, -0.452, -0.040, -0.372, -0.086, -0.250, -0.110, -0.120, -0.090, -0.028],
	[0.082, -0.022, 0.176, -0.004, 0.226, 0.066, 0.196, 0.168, 0.096, 0.146, -0.016, 0.122, -0.092, 0.060, -0.084, 0.000],
	[0.076, -0.010, 0.132, 0.110, 0.146, 0.246, 0.082, 0.378, 0.024, 0.300, -0.046, 0.196, -0.092, 0.090, -0.084, 0.000],
	[0.076, -0.034, 0.066, -0.128, -0.036, -0.216, -0.196, -0.266, -0.186, -0.196, -0.146, -0.116, -0.106, -0.056, -0.084, -0.018]]
const FLAP := [5, 3, 4, 3]      # the straight-up wing reads as a hat from above, so it is left out
static var frames: Array[ArrayMesh] = []
static var flown := 0
var home := Vector3.ZERO
var vel := Vector3.ZERO
var act := "sit"            # sit, wait, fly, gone, back
var t := 0.0
var face := 1.0
var pecks := 0.0
var body := MeshInstance3D.new()
var shade := MeshInstance3D.new()

static func shape(st: SurfaceTool, a: Array, c: Color, z: float) -> void:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2): p.append(Vector2(a[i], -a[i + 1]))
	for fill in 2:
		var q := p if fill else (Geometry2D.offset_polygon(p, 0.026, Geometry2D.JOIN_ROUND)[0] as PackedVector2Array)
		for i in Geometry2D.triangulate_polygon(q): st.set_uv2(Vector2(fill, 0)); st.set_color(c); st.add_vertex(Vector3(q[i].x, q[i].y, z + 0.01 * fill))

static func draw_frames() -> void:
	var coat := Color("#3a3538"); var wing := Color("#524a4d"); var beak := Color("#8d7a55")
	for f in 6:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if f < 2:
			var y := -0.29 if f == 0 else -0.03; var bx := 0.222 if f == 0 else 0.250
			shape(st, [bx, y - 0.022, bx + 0.095, y + 0.012 if f == 0 else y + 0.03, bx, y + 0.026], beak, -0.02); shape(st, [0.02, -0.06, 0.035, -0.06, 0.035, 0.0, 0.02, 0.0], beak, -0.03)
			shape(st, STAND if f == 0 else PECK, coat, 0.0); shape(st, FOLDED if f == 0 else FOLDED_LOW, wing, 0.02)
		else: shape(st, [0.215, -0.022, 0.300, 0.004, 0.205, 0.016], beak, -0.02); shape(st, FLY, coat, 0.0); shape(st, WINGS[f - 2], wing, 0.02)
		frames.append(st.commit())

func setup(p: Vector3) -> void:
	add_to_group("birds")
	if frames.is_empty(): draw_frames()
	home = p; position = p; face = 1.0 if randf() < 0.5 else -1.0; t = randf_range(0, 3); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ink_bit.gdshader")
	body.material_override = m; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(body); show_frame(0)

func show_frame(f: int) -> void: body.mesh = frames[f]
func scare(p: Vector3, r: float) -> void:
	if act == "sit" and p.distance_to(position) < r: act = "wait"; t = randf_range(0.0, 0.22)

func _process(d: float) -> void:
	t -= d; var cam := get_viewport().get_camera_3d(); var tilt := {"fly": 0.62, "back": -0.25}.get(act, 0.0) as float; body.global_basis = cam.global_basis * Basis(Vector3.BACK, tilt * face) * Basis().scaled(Vector3(face, 1, 1) * 1.15); var hero: Node3D = get_tree().get_first_node_in_group("hero")
	match act:
		"sit":
			if hero and hero.global_position.distance_to(Vector3(position.x, 0, position.z)) < 2.3: scare(position, 1.0)
			if t < 0.0:
				if pecks > 0.0: pecks -= 1.0; show_frame(1 if int(pecks) % 2 else 0); t = 0.13
				elif randf() < 0.3: face = -face; t = randf_range(0.4, 1.6)
				else: pecks = randi_range(1, 3) * 2.0; t = randf_range(0.5, 2.2)
		"wait":
			if t < 0.0: act = "fly"; flown += 1; face = 1.0 if randf() < 0.65 else -1.0; vel = Vector3(face * randf_range(2.2, 3.6), randf_range(3.2, 4.4), randf_range(-3.0, -1.0)); t = 3.0; Sfx.play("flap", -9, 0.15); if randf() < 0.5: Sfx.play("caw", -13, 0.12)
		"fly":
			vel += (Vector3(face * 2.6, 0.5, -1.2) + Air.DIR * Air.at(position) * 5.0) * d; position += vel * d; show_frame(FLAP[int(Air.t * 15.0) % 4])
			if t < 0.0: act = "gone"; visible = false; t = randf_range(12, 24)
		"gone":
			if t < 0.0 and (not hero or hero.global_position.distance_to(Vector3(home.x, 0, home.z)) > 4.0): act = "back"; visible = true; face = 1.0 if randf() < 0.5 else -1.0; position = home + Vector3(-face * 7.0, 5.0, -3.0); vel = Vector3.ZERO; t = 1.8
			elif t < 0.0: t = 3.0
		"back":
			var k := 1.0 - clampf(t / 1.8, 0.0, 1.0); position = home + Vector3(-face * 7.0, 5.0, -3.0) * pow(1.0 - k, 1.6); show_frame(FLAP[int(Air.t * 12.0) % 4])
			if k >= 1.0: act = "sit"; position = home; show_frame(0); t = 1.0
