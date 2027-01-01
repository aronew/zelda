class_name Yard extends Node3D
## The graveyard: its ground, and all that stands on it (art/levels/yard.py, art/blender/build_yard.py, art/blender/build_stones.py), after the maker's first picture.
## Every stone is one of some thirty models set down many times over, and all of a kind that stand close together are drawn in one go.
## You walk on the broad stones and the bare earth between the graves. Among the graves there is ground too, and whatever is thrown there falls on it, but no way through.
const CHUNK := 20.0
const FROM := 168.0                # here it is all there; it begins to show at UNTIL, a walk away
const UNTIL := 146.0
const MIST := Vector3(0.190, 0.140, 0.255)
const NIGHT := Vector3(0.075, 0.055, 0.095)
const NEAR_ := Vector3(0.300, 0.205, 0.365)
const BEHIND := Vector3(0.225, 0.195, 0.350)
const GLOOM := 1.0                 # how much darker it is than painted
const SHEETS := [0.06, 0.20, 0.38, 0.58]          # how high up the fog lies, sheet over sheet
const PITCH := deg_to_rad(36.5)
const FOV := 36.0
var w: Lowlight
var data: Dictionary
var seen_: PackedByteArray; var ew := 0; var eh := 0; var eq := 4.0
var fires: Array[Vector3] = []
var chapel := Vector3.ZERO

func read(w_: Lowlight) -> void:
	w = w_; data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/yard.json")); position = Vector3(data.at[0], 0, data.at[1]); seen_ = Marshalls.base64_to_raw(data.field); data.erase("field"); eq = data.q; ew = int(data.size[0] * eq); eh = int(data.size[1] * eq)
## How far it is to where the earth ends, the crowded part counted in. Below nought: a drop.
func seen(p: Vector3) -> float:
	var x := int((p.x - position.x) * eq); var y := int((p.z - position.z) * eq)
	return -4.0 if x < 0 or y < 0 or x >= ew or y >= eh else (seen_[y * ew + x] - 128) / 32.0
## How much of the graveyard is in the air here: it goes by how far you have walked.
static func dusk(p: Vector3) -> float: return smoothstep(UNTIL, FROM, p.x) if p.z < 79.0 else smoothstep(170.0, 186.0, p.x)

## The leaves over a hiding place are painted for a camera that looks down steeply. Here it looks flatter, so they stand up straighter, and stay over the same ground.
func lean(m: Node, mats: Array) -> void:
	if m is MeshInstance3D and m.material_override in mats:
		var h: float = m.position.y; var g := Vector3(m.position.x, 0, m.position.z - h / tan(Stage.CAM_PITCH)); m.transform = Transform3D(Basis(Vector3.RIGHT, Stage.CAM_PITCH - PITCH) * m.basis, g + Vector3(0, h, h / tan(PITCH)))
func setup() -> void:
	var room: Node3D = load("res://assets/models/yard.glb").instantiate(); add_child(room); var pave := ShaderMaterial.new(); pave.shader = load("res://shaders/rock.gdshader"); pave.set_shader_parameter("paved", 1.0); pave.set_shader_parameter("ground", load("res://assets/yard/floor.png")); pave.set_shader_parameter("size", Vector2(data.size[0], data.size[1]))
	var deep := ShaderMaterial.new(); deep.shader = load("res://shaders/rift.gdshader")
	for x: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.layers = 2; if x.name.begins_with("Floor"): x.material_override = pave
		elif x.name.begins_with("Rift"): x.material_override = deep
	pave.set_shader_parameter("gloom", GLOOM); stones(); fence(); fog(); burn(); haunt(); for c: Dictionary in w.fore.covers: if c.zone[0] > 184.0: for i in w.fore.get_child_count(): lean(w.fore.get_child(i), c.mats)
func many(mesh: Mesh, n: int, mat: Material = null) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = mesh; m.instance_count = n; var i := MultiMeshInstance3D.new(); i.multimesh = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.layers = 2; if mat: i.material_override = mat
	add_child(i); i.top_level = true; i.global_transform = Transform3D.IDENTITY; return m
func stones() -> void:
	var lib: Node3D = load("res://assets/models/stones.glb").instantiate()
	var at_ := func(k: String) -> Vector3: var q: Array = data.stones[k][0]; return Vector3(q[0], 0, q[1])
	chapel = at_.call("chapel"); var g: Vector3 = at_.call("gate"); letters(g + Vector3(-0.03, 2.20, 0.34), "HELL", 74, 0.05); letters(g + Vector3(0.0, 1.95, 0.32), "BACK IN", 34, 0.05); letters(g + Vector3(-0.02, 1.80, 0.32), "FIVE MINUTES", 32, 0.05)
	for kind: String in data.stones:
		var mesh: Mesh = (lib.get_node(kind) as MeshInstance3D).mesh; var by := {}
		for q: Array in data.stones[kind]: var k := Vector2i(int(q[0] / CHUNK), int(q[1] / CHUNK)); if not by.has(k): by[k] = []
		for q: Array in data.stones[kind]: by[Vector2i(int(q[0] / CHUNK), int(q[1] / CHUNK))].append(q)
		for k: Vector2i in by:
			var l: Array = by[k]; var m := many(mesh, l.size())
			for i in l.size(): var q: Array = l[i]; m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[2]) * Basis(Vector3.BACK, q[3]) * Basis(Vector3.RIGHT, q[4]) * Basis.from_scale(Vector3.ONE * q[5]), Vector3(q[0], 0, q[1]))); m.set_instance_color(i, Color(q[6], q[7], q[8])); m.set_instance_custom_data(i, Color(q[9], q[10], q[11], q[12]))
	lib.free(); data.erase("stones")
func letters(p: Vector3, s: String, big: int, tilt: float) -> void:
	var l := Label3D.new(); l.text = s; l.font = load("res://assets/fonts/title.woff2"); l.font_size = big; l.pixel_size = 0.0042; l.modulate = Color("#e8d3a2"); l.outline_modulate = Color("#0d0b0a"); l.outline_size = 10; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; add_child(l); l.global_position = p; l.rotation = Vector3(-0.12, 0, tilt)
## Fog is a few sheets over each other (shaders/fog.gdshader). Hell has some of it too.
static func sheets(on: Node3D, map: Texture2D, at: Vector4, up: Array, strong: float) -> void:
	for i in up.size():
		var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(at.z, at.w); m.mesh = q; m.position = Vector3(at.z * 0.5, up[i], at.w * 0.5); m.layers = 2; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var f := ShaderMaterial.new(); f.shader = load("res://shaders/fog.gdshader"); f.set_shader_parameter("map", map); f.set_shader_parameter("waves", load("res://assets/yard/noise.png")); f.set_shader_parameter("where", at); f.set_shader_parameter("strong", strong); f.set_shader_parameter("high", i / float(up.size() - 1)); f.render_priority = 2 + i; m.material_override = f; on.add_child(m)
## It creeps over the ground, thick among the graves and thin where you walk, blue where a flame is near and red over the rifts, and it parts round you.
func fog() -> void:
	var map: Texture2D = load("res://assets/yard/fog.png"); var at := Vector4(position.x, position.z, data.size[0], data.size[1]); var s: ShaderMaterial = load("res://shaders/stone.tres"); s.set_shader_parameter("fog_map", map); s.set_shader_parameter("fog_where", at); s.set_shader_parameter("gloom", GLOOM)
	sheets(self, map, at, SHEETS, 1.0)
## Who stands out there, and who has not quite got out. None of them ever comes to you, and when you come near they are gone.
func haunt() -> void:
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/watcher.gdshader"); var q := QuadMesh.new(); q.size = Vector2(2.6, 3.6); q.center_offset = Vector3(0, 1.75, 0); var m := many(q, data.watch.size(), s)
	for i in data.watch.size(): var u: Array = data.watch[i]; m.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(u[0], 0, u[1]))); m.set_instance_custom_data(i, Color(u[2] * 1.16, u[3], 0, 0))
	var live: ShaderMaterial = (load("res://shaders/stone.tres") as ShaderMaterial).duplicate(); live.set_shader_parameter("alive", 1.0); var lib: Node3D = load("res://assets/models/stones.glb").instantiate()
	for h in 2:
		var l: Array = data.hands.filter(func(u: Array) -> bool: return (int(u[3] * 1000) % 2) == h); var c := many((lib.get_node(["handa", "handb"][h]) as MeshInstance3D).mesh, l.size(), live)
		for i in l.size(): var u: Array = l[i]; c.set_instance_transform(i, Transform3D(Basis(Vector3.UP, (u[3] - 0.5) * 2.2) * Basis.from_scale(Vector3.ONE * float(u[2])), Vector3(u[0], 0, u[1]))); c.set_instance_color(i, Color.WHITE); c.set_instance_custom_data(i, Color(0.10, 0.2, 0, 0))
	lib.free()
## Nobody walks in among the graves, and nobody dashes through them.
func fence() -> void:
	var f := PackedVector3Array(); for q: Array in data.fence: var a := Vector3(q[0], -0.5, q[1]); var b := Vector3(q[2], -0.5, q[3]); var u := Vector3.UP * 3.5; f.append_array([a, b, b + u, a, b + u, a + u])
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(f); var c := CollisionShape3D.new(); c.shape = s; var o := StaticBody3D.new(); o.collision_layer = 1; o.collision_mask = 0; o.add_child(c); add_child(o); o.global_position = Vector3.ZERO
func burn() -> void:
	var n: int = data.urns.size(); var q := QuadMesh.new(); q.size = Vector2(1.10, 1.70); q.center_offset = Vector3(0, 0.74, 0); var s := ShaderMaterial.new(); s.shader = load("res://shaders/coldfire.gdshader"); var m := many(q, n, s); var haze := ShaderMaterial.new(); haze.shader = load("res://shaders/haze.gdshader"); var g: int = data.glows.size(); var h := many(QuadMesh.new(), n + g + data.graves.size() + data.mists.size(), haze)
	for i in n: var u: Array = data.urns[i]; var p := Vector3(u[0], u[2], u[1]); fires.append(p); m.set_instance_transform(i, Transform3D(Basis(), p)); m.set_instance_custom_data(i, Color(u[3], i * 3.7, 0, 0)); h.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0, 0.45, 0.35))); h.set_instance_color(i, Color(0.030, 0.17, 0.26)); h.set_instance_custom_data(i, Color(5.2 * u[3], 5.2 * u[3], i * 1.9, 0))
	for i in g: var u: Array = data.glows[i]; h.set_instance_transform(n + i, Transform3D(Basis(), Vector3(u[0], -0.45, u[1]))); h.set_instance_color(n + i, Color(0.21, 0.030, 0.095)); h.set_instance_custom_data(n + i, Color(5.6, 3.8, i * 2.3, 1.0))
	for i in data.graves.size(): var u: Array = data.graves[i]; h.set_instance_transform(n + g + i, Transform3D(Basis(), Vector3(u[0], 0.0, u[1] + 0.2))); h.set_instance_color(n + g + i, Color(0.24, 0.025, 0.05)); h.set_instance_custom_data(n + g + i, Color(2.8, 1.9, i * 2.9, 1.0))
	for i in data.mists.size(): var u: Array = data.mists[i]; var o_: int = n + g + data.graves.size() + i; h.set_instance_transform(o_, Transform3D(Basis(), Vector3(u[0], 0.75, u[1]))); h.set_instance_color(o_, Color(0.100, 0.060, 0.130)); h.set_instance_custom_data(o_, Color(10.0, 3.6, i * 1.7, 1.0))
	var e := ShaderMaterial.new(); e.shader = load("res://shaders/peep.gdshader"); var o := QuadMesh.new(); o.size = Vector2(0.62, 0.40); var k := many(o, data.eyes.size(), e); for i in data.eyes.size(): var u: Array = data.eyes[i]; k.set_instance_transform(i, Transform3D(Basis(), Vector3(u[0], u[2], u[1]))); k.set_instance_custom_data(i, Color(randf_range(0.85, 1.25), randf(), 0, 0))

## What the air is here, laid over what it was. k: how much of the graveyard is in it.
func colour(k: float) -> void:
	var g := func(n: String, v: Variant) -> void: RenderingServer.global_shader_parameter_set(n, v)
	g.call("smoke_near", NEAR_); g.call("smoke_far", BEHIND); g.call("smoke_zone", Vector4(w.focus.z - w.dist * 0.20, w.dist * 0.92, 0.97 * k, 0)); Stage.pitch = lerpf(Stage.CAM_PITCH, PITCH, k); w.cam.fov = lerpf(32.0, FOV, k)
