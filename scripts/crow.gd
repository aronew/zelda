class_name Crow extends Node3D
## A ragged raven that pecks until something comes too close, then leaves and comes back later.
## Outlines are x forwards, y up, drawn for this game. Wings are built feather by feather, some of them torn or missing.
const STAND := [0.262, 0.330, 0.236, 0.372, 0.186, 0.402, 0.128, 0.396, 0.088, 0.360, 0.066, 0.316, 0.000, 0.286, -0.070, 0.246, -0.150, 0.186, -0.236, 0.116, -0.330, 0.070, -0.284, 0.064, -0.352, 0.022, -0.276, 0.034, -0.300, -0.006, -0.206, 0.040, -0.130, 0.060, -0.104, 0.030, -0.066, 0.056, -0.020, 0.036, 0.020, 0.066, 0.074, 0.080, 0.120, 0.124, 0.112, 0.162, 0.150, 0.176, 0.132, 0.208, 0.176, 0.222, 0.164, 0.252, 0.204, 0.262, 0.210, 0.296]
const PECK := [0.292, 0.076, 0.300, 0.126, 0.268, 0.170, 0.214, 0.188, 0.150, 0.224, 0.076, 0.262, -0.010, 0.276, -0.090, 0.256, -0.170, 0.222, -0.260, 0.190, -0.348, 0.186, -0.300, 0.162, -0.372, 0.140, -0.292, 0.128, -0.330, 0.096, -0.220, 0.110, -0.130, 0.084, -0.100, 0.046, -0.060, 0.066, -0.014, 0.036, 0.026, 0.060, 0.080, 0.056, 0.108, 0.080, 0.146, 0.050, 0.164, 0.082, 0.204, 0.044, 0.218, 0.078, 0.256, 0.058]
const FOLDED := [0.078, 0.270, 0.000, 0.262, -0.090, 0.212, -0.176, 0.140, -0.268, 0.076, -0.190, 0.098, -0.222, 0.050, -0.140, 0.090, -0.150, 0.044, -0.080, 0.096, -0.070, 0.060, -0.020, 0.112, 0.040, 0.134, 0.082, 0.200]
const FOLDED_LOW := [0.070, 0.236, -0.010, 0.250, -0.100, 0.228, -0.200, 0.186, -0.296, 0.160, -0.206, 0.156, -0.244, 0.118, -0.150, 0.134, -0.160, 0.090, -0.086, 0.116, -0.070, 0.076, -0.016, 0.112, 0.050, 0.120, 0.082, 0.176]
const FLY := [0.276, 0.020, 0.250, 0.062, 0.200, 0.078, 0.130, 0.066, 0.020, 0.074, -0.110, 0.056, -0.220, 0.048, -0.372, 0.080, -0.318, 0.044, -0.420, 0.030, -0.330, 0.012, -0.400, -0.030, -0.306, -0.020, -0.330, -0.066, -0.200, -0.034, -0.100, -0.062, -0.060, -0.040, 0.010, -0.074, 0.050, -0.044, 0.110, -0.062, 0.140, -0.030, 0.186, -0.040, 0.200, -0.008]
## Each wing beat: near wing angle and length, far wing angle and length (degrees, 0 is straight ahead)
const BEAT := [[122.0, 0.62, 74.0, 0.50], [154.0, 0.66, 38.0, 0.46], [204.0, 0.64, -20.0, 0.36], [244.0, 0.54, -58.0, 0.38]]
const FLAP := [2, 3, 4, 5, 4, 3]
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

static func shape(st: SurfaceTool, p: PackedVector2Array, c: Color, z: float, edge := 0.021) -> void:
	for fill in 2:
		var q := p if fill else (Geometry2D.offset_polygon(p, edge, Geometry2D.JOIN_MITER)[0] as PackedVector2Array)
		for i in Geometry2D.triangulate_polygon(q): st.set_uv2(Vector2(fill, 0)); st.set_color(c); st.add_vertex(Vector3(q[i].x, q[i].y, z + 0.006 * fill))

static func pts(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2): p.append(Vector2(a[i], a[i + 1]))
	return p

## A spread wing: a bony leading edge, five long fingers with gaps between them, then a torn trailing edge.
static func wing(root: Vector2, angle: float, length: float, back: float) -> PackedVector2Array:
	var along := Vector2.from_angle(deg_to_rad(angle)); var chord := along.orthogonal() * back; var p := PackedVector2Array()
	for a in [[0.0, -0.06], [0.24, -0.15], [0.46, -0.13], [0.72, -0.08], [1.00, 0.07], [0.76, 0.07], [1.04, 0.27], [0.70, 0.17], [0.93, 0.44], [0.62, 0.25], [0.70, 0.40], [0.56, 0.31], [0.66, 0.62], [0.49, 0.38], [0.48, 0.60], [0.40, 0.44], [0.36, 0.50], [0.31, 0.27], [0.27, 0.55], [0.19, 0.42], [0.12, 0.52], [0.06, 0.36], [0.0, 0.38]]:
		p.append(root + (along * a[0] + chord * a[1] * 0.62) * length)
	return p

static func draw_frames(eye := Color("#d9c08c")) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	var coat := Color("#121212"); var near := Color("#1a1a1a"); var far := Color("#101010"); var beak := Color("#2f2c2c")
	for f in 6:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var look := Vector2(0.196, 0.336)
		if f < 2:
			if f == 0: shape(st, pts([0.240, 0.352, 0.300, 0.350, 0.372, 0.306, 0.352, 0.290, 0.236, 0.300]), beak, -0.02)
			else: shape(st, pts([0.278, 0.120, 0.330, 0.092, 0.368, 0.020, 0.344, 0.012, 0.262, 0.066]), beak, -0.02); look = Vector2(0.248, 0.124)
			for x in [-0.02, 0.05]: shape(st, pts([x, 0.08, x + 0.016, 0.08, x + 0.020, 0.0, x + 0.050, -0.004, x - 0.012, -0.004]), beak, -0.03, 0.012)
			shape(st, pts(STAND if f == 0 else PECK), coat, 0.0); shape(st, pts(FOLDED if f == 0 else FOLDED_LOW), near, 0.02, 0.013)
		else:
			var b: Array = BEAT[f - 2]; look = Vector2(0.212, 0.036); shape(st, wing(Vector2(0.10, 0.03), b[2], b[3], 1.0), far, -0.03)
			shape(st, pts([0.250, 0.046, 0.310, 0.040, 0.384, -0.004, 0.360, -0.014, 0.246, -0.002]), beak, -0.02); shape(st, pts(FLY), coat, 0.0); shape(st, wing(Vector2(0.07, 0.02), b[0], b[1], 1.0), near, 0.02)
		shape(st, PackedVector2Array([look + Vector2(-0.012, 0), look + Vector2(0, 0.012), look + Vector2(0.012, 0), look + Vector2(0, -0.012)]), eye, 0.04, 0.006)
		out.append(st.commit())
	return out

func setup(p: Vector3) -> void:
	add_to_group("birds")
	if frames.is_empty(): frames = draw_frames()
	home = p; position = p; face = 1.0 if randf() < 0.5 else -1.0; t = randf_range(0, 3); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ink_bit.gdshader")
	body.material_override = m; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(body); show_frame(0)

func show_frame(f: int) -> void: body.mesh = frames[f]
func scare(p: Vector3, r: float) -> void:
	if act == "sit" and p.distance_to(position) < r: act = "wait"; t = randf_range(0.0, 0.22)

func _process(d: float) -> void:
	t -= d; var cam := get_viewport().get_camera_3d(); var tilt := {"fly": 0.62, "back": -0.25}.get(act, 0.0) as float; body.global_basis = cam.global_basis * Basis(Vector3.BACK, tilt * face) * Basis().scaled(Vector3(face, 1, 1) * 1.35); var hero: Node3D = get_tree().get_first_node_in_group("hero")
	match act:
		"sit":
			if hero and hero.global_position.distance_to(Vector3(position.x, 0, position.z)) < 2.3: scare(position, 1.0)
			if t < 0.0:
				if pecks > 0.0: pecks -= 1.0; show_frame(1 if int(pecks) % 2 else 0); t = 0.13
				elif randf() < 0.3: face = -face; t = randf_range(0.4, 1.6)
				else: pecks = randi_range(1, 3) * 2.0; t = randf_range(0.5, 2.2)
		"wait":
			if t < 0.0: act = "fly"; flown += 1; face = 1.0 if randf() < 0.65 else -1.0; vel = Vector3(face * randf_range(2.2, 3.6), randf_range(3.2, 4.4), randf_range(-3.0, -1.0)); t = 3.0; Sfx.play("flap", -9, 0.15); Fx.burst(position + Vector3.UP * 0.3, Color("#121212"), 4, 1.8, 0.05, Vector3.UP, 80.0, 0.9, 1.4); if randf() < 0.5: Sfx.play("caw", -13, 0.12)
		"fly":
			vel += (Vector3(face * 2.6, 0.5, -1.2) + Air.DIR * Air.at(position) * 5.0) * d; position += vel * d; show_frame(FLAP[int(Air.t * 13.0) % FLAP.size()])
			if t < 0.0: act = "gone"; visible = false; t = randf_range(12, 24)
		"gone":
			if t < 0.0 and (not hero or hero.global_position.distance_to(Vector3(home.x, 0, home.z)) > 4.0): act = "back"; visible = true; face = 1.0 if randf() < 0.5 else -1.0; position = home + Vector3(-face * 7.0, 5.0, -3.0); vel = Vector3.ZERO; t = 1.8
			elif t < 0.0: t = 3.0
		"back":
			var k := 1.0 - clampf(t / 1.8, 0.0, 1.0); position = home + Vector3(-face * 7.0, 5.0, -3.0) * pow(1.0 - k, 1.6); show_frame(FLAP[int(Air.t * 11.0) % FLAP.size()])
			if k >= 1.0: act = "sit"; position = home; show_frame(0); t = 1.0
