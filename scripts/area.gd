class_name Area extends Stage
## A big place built by art/blender/build_area.py: courts and bridges over a drop.
const DIST := 20.0
var edge: PackedByteArray; var ew := 0; var eh := 0; var eq := 4.0
var fall: Rect2; var bridge_up := true
var litter: Litter; var fore: Fore; var canopy := "canopy_red"
var abyss: StandardMaterial3D; var litter_most := 420
var veils: Array[MeshInstance3D] = []             # what fills the drop: the ground of it, and three sheets of mist
var zoom := DIST; var look := Vector3.INF         # an event may borrow the camera
@onready var room: Node3D = $Room

func _enter_tree() -> void:
	Stage.pitch = CAM_PITCH; mood(); bind_keys(); Fx.world = self; Fx.blood = Blood.new(); add_child(Fx.blood); Air.reset(self); Engine.time_scale = 1.0
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/%s.json" % Game.place))
	edge = Marshalls.base64_to_raw(data.edge); eq = data.q; ew = int(data.size[0] * eq); eh = int(data.size[1] * eq); var f: Array = data.fall; if f: fall = Rect2(f[0], f[1], f[2] - f[0], f[3] - f[1])
	bridge_up = not f.is_empty() and not Game.done.has("bridge")
	var way: Variant = data.exits.get(Game.entry); $Hero.position = Game.rest if Game.rest != null else flat(way.spawn if way else data.mark.spawn); $Hero.facing = Vector3(0, 0, way.face if way else -1)

func flat(a: Array) -> Vector3: return Vector3(a[0], 0, a[1])

func cell(x: int, y: int) -> float: return (edge[clampi(y, 0, eh - 1) * ew + clampi(x, 0, ew - 1)] - 128) / 32.0
func ground(p: Vector3) -> float:
	var x := p.x * eq - 0.5; var y := p.z * eq - 0.5; var i := floori(x); var j := floori(y); var u := x - i; var v := y - j
	var g := lerpf(lerpf(cell(i, j), cell(i + 1, j), u), lerpf(cell(i, j + 1), cell(i + 1, j + 1), u), v)
	if bridge_up: var a := 1.0 if fall.size.x > fall.size.y else 0.0; var b := 1.0 - a; g = maxf(g, minf(minf(p.x - fall.position.x + a, fall.end.x + a - p.x), minf(p.z - fall.position.y + b, fall.end.y + b - p.z)))      # it lies a little way onto both banks
	for k in decks: var q := Vector2(p.x, p.z); g = maxf(g, k[2] - Geometry2D.get_closest_point_to_segment(q, k[0], k[1]).distance_to(q))
	return g

## The nearest standing place at least r from an edge.
func keep(p: Vector3, r: float) -> Vector3:
	for i in 4:
		var g := ground(p)
		if g >= r: break
		var n := Vector3(ground(p + Vector3(0.12, 0, 0)) - ground(p - Vector3(0.12, 0, 0)), 0, ground(p + Vector3(0, 0, 0.12)) - ground(p - Vector3(0, 0, 0.12)))
		if n.length() < 0.001: break
		p += n.normalized() * (r - g + 0.002)
	return p

## Where a leap from here comes down, or null when it would not cross a drop. The aim is forgiving.
func landing(from: Vector3, dir: Vector3) -> Variant:
	for a in [0.0, 0.12, -0.12, 0.25, -0.25, 0.4, -0.4]:
		var over := false; var way := dir.rotated(Vector3.UP, a); if walled(from, from + way * 5.2): continue
		for i in range(4, 52):
			var g := ground(from + way * i * 0.1)
			if g < 0.0:
				if i > 26 and not over: break          # the edge is still a roll away
				over = true
			elif over and g > 0.42 and inside(from + way * i * 0.1) and empty(from + way * i * 0.1): return from + way * i * 0.1
	return null

## Ivy is as good as a wall to the wind: nobody leaps round it.
var decks: Array = []         # trunks that lie over a drop: [from, to, half as wide]
var barriers: Array = []      # [x, z] of the ivy still standing
func walled(a: Vector3, b: Vector3) -> bool:
	for w in barriers: if (a.z - w[1]) * (b.z - w[1]) < 0.0 and absf(lerpf(a.x, b.x, (w[1] - a.z) / (b.z - a.z)) - w[0]) < 8.0: return true
	return false

func inside(p: Vector3) -> bool: return pen == Vector4.ZERO or Vector2((p.x - pen.x) / pen.z, (p.z - pen.y) / pen.w).length() < 1.0

var ball := SphereShape3D.new()
func empty(p: Vector3) -> bool:          # nothing solid stands there
	var q := PhysicsShapeQueryParameters3D.new(); ball.radius = 0.30; q.shape = ball; q.collision_mask = 1; q.transform = Transform3D(Basis(), p + Vector3(0, 0.7, 0)); return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func clear(a: Vector3, b: Vector3) -> bool:
	for i in range(1, 8): if ground(a.lerp(b, i / 8.0)) < 0.1: return false
	return true

func _ready() -> void:
	hud.hero = hero; hud.use_map(Game.place, data); hero.hp_changed.connect(func(h): hud.set_hp(h); hud.hurt = 0.62); hero.died.connect(on_died); hud.set_hp(hero.hp)
	hero.collision_mask = 5; dress(); focus = hero.global_position; track(1.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fx="): add_child(load("res://scripts/dev_fx.gd").new())
		if a.begins_with("--view"): still = true; add_child(load("res://scripts/dev_view.gd").new())
	for g in ["leap", "ember"]: if Game.get(g): hud.add_gift(g)
	if not still: begin(); hud.fade_to(0.0, 1.2)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot"): add_child(load("res://scripts/dev_bot_area.gd").new())
		if a.begins_with("--duel"): add_child(load("res://scripts/dev_duel.gd").new())

func begin() -> void: pass         # what happens here

func dress() -> void:
	seed(4); var leaf := leaf_mesh(); var lm := leaf_material(); ivy(data.ivy, leaf, lm)
	var pts := []
	while pts.size() < clampi(int(data.size[0] * data.size[1] / 26.0), 120, litter_most): var p := Vector3(randf() * data.size[0], 0, randf() * data.size[1]); if ground(p) > 0.4: pts.append(p)
	litter = Litter.new(); add_child(litter); var fm := lm.duplicate(); fm.set_shader_parameter("sway", 0.0); litter.setup(pts, leaf, fm)
	var gr := []
	for g in data.grass: gr.append([g[0], 0, g[1]])
	grass(gr); drift(Vector3.ZERO, Vector3(11, 0.5, 7), 14)
	for p in data.perches: var c := Crow.new(); add_child(c); c.setup(flat(p))
	fore = Fore.new(); add_child(fore); fore.setup(data, canopy)
	var deep := MeshInstance3D.new(); var dq := PlaneMesh.new(); dq.size = Vector2(data.size[0] + 130.0, 300); deep.mesh = dq; deep.position = Vector3(data.size[0] / 2, -7.6, data.size[1] / 2); var dm := StandardMaterial3D.new(); abyss = dm; dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dm.albedo_color = Color(air_mist.x, air_mist.y, air_mist.z); deep.material_override = dm; deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(deep); veils.append(deep)
	for s in [[-2.7, 0.55, 0.5, 0.0], [-4.3, 0.7, 0.32, 4.0], [-6.4, 0.95, 0.18, 9.0]]:
		var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(maxf(150.0, data.size[0] + 50.0), maxf(110.0, data.size[1] + 50.0)); m.mesh = q; m.position = Vector3(data.size[0] / 2, s[0], data.size[1] / 2); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/mist.gdshader")
		mat.set_shader_parameter("thick", s[1]); mat.set_shader_parameter("speed", s[2]); mat.set_shader_parameter("seed", s[3]); mat.render_priority = int(s[0]); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); veils.append(m)
	for m: MeshInstance3D in room.find_children("Tree*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): var b: ShaderMaterial = m.mesh.surface_get_material(i).duplicate(); b.set_shader_parameter("tree_bend", 1.0); m.set_surface_override_material(i, b)
	if not bridge_up:
		for n in room.find_children("Fall*", "Node3D", true, false): n.visible = false

func track(d: float) -> void:
	var p := hero.global_position; p.y = 0
	var want := p + hero.facing * 0.9 + Vector3(0, 0, -0.4) if look == Vector3.INF else p.lerp(look, 0.55)
	dist = lerpf(dist, zoom, 1.0 - exp(-1.6 * d)); aim_camera(want, dist, d, 3.4)
	RenderingServer.global_shader_parameter_set("day_zone", Vector4(focus.x, focus.z - 0.8, dist * 0.80, dist * 0.60)); falling.position = focus + Vector3(-2, 5.0, -1)
var dist := DIST

func _process(d: float) -> void:
	if not still: track(d / maxf(Engine.time_scale, 0.04))
	breathe()
