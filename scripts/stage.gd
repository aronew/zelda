class_name Stage extends Node3D
## What every place shares: keys, camera, wind-blown dressing, and the question "is there floor here?".
const CAM_PITCH := deg_to_rad(47.0)
const CAM_DIST := 16.9
static var pitch := CAM_PITCH       # how steeply the camera looks down just now: in Hell it is less
var data: Dictionary
var focus := Vector3.ZERO
var still := false
@onready var hero: Hero = $Hero
@onready var hud: Hud = $Hud
@onready var cam: Camera3D = $Camera

## The colours of a place: what fills the drop, what the dark is made of, and its leaves (deep, dull, bright, fallen, fallen bright).
var air_mist := Vector3(0.118, 0.136, 0.142); var air_night := Vector3(0.098, 0.096, 0.096); var leafage := [Color("#472423"), Color("#5c2e2d"), Color("#80433d"), Color("#652d30"), Color("#7d3b3a"), Color("#74383a")]; var evening := -60.0
func mood() -> void:
	RenderingServer.global_shader_parameter_set("mist_col", air_mist); RenderingServer.global_shader_parameter_set("night_col", air_night)
	if Sfx.is_node_ready(): Sfx.loop("dusk", -60).volume_db = evening

func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

## How far p is inside the floor; negative over a drop. Places without drops are all floor.
func ground(_p: Vector3) -> float: return 99.0
## The same for whatever is falling: there may be earth where nobody can walk.
func under(p: Vector3) -> float: return ground(p)
func keep(p: Vector3, _r: float) -> Vector3: return p
func clear(_a: Vector3, _b: Vector3) -> bool: return true
func landing(_from: Vector3, _dir: Vector3) -> Variant: return null
## Is the hero at a burning fire? Then the lantern key feeds it instead.
func kindled() -> bool: return false
func feed() -> void: pass
func inside(_p: Vector3) -> bool: return true
var pen := Vector4.ZERO        # a sealed court: middle and half widths

func bind_keys() -> void:
	var keys := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "attack": [KEY_J, KEY_X], "block": [KEY_K, KEY_C, KEY_SHIFT], "dodge": [KEY_SPACE], "lantern": [KEY_L, KEY_3], "map": [KEY_M, KEY_TAB]}
	var btn := {"attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_A, "block": JOY_BUTTON_RIGHT_SHOULDER, "lantern": JOY_BUTTON_Y, "map": JOY_BUTTON_BACK}; var axes := {"left": [0, -1.0], "right": [0, 1.0], "up": [1, -1.0], "down": [1, 1.0]}
	for a in keys:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, 0.25)
		for k in keys[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if btn.has(a): var e := InputEventJoypadButton.new(); e.button_index = btn[a]; InputMap.action_add_event(a, e)
		if axes.has(a): var e := InputEventJoypadMotion.new(); e.axis = axes[a][0]; e.axis_value = axes[a][1]; InputMap.action_add_event(a, e)
	if InputMap.action_get_events("attack").size() == 3:
		for p in [["attack", MOUSE_BUTTON_LEFT], ["block", MOUSE_BUTTON_RIGHT]]: var e := InputEventMouseButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)

func lamp(p: Vector3, c: Color, r: float, e: float) -> OmniLight3D: var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.omni_range = r; l.light_energy = e; l.omni_attenuation = 1.1; l.light_specular = 0; add_child(l); return l

func leaf_mesh() -> ArrayMesh:
	var half := [Vector2(0.03, -0.50), Vector2(0.05, -0.30), Vector2(0.20, -0.42), Vector2(0.43, -0.36), Vector2(0.36, -0.14), Vector2(0.55, 0.10), Vector2(0.28, 0.16), Vector2(0.20, 0.34), Vector2(0.0, 0.62)]
	var ring: Array[Vector2] = []
	for p in half: ring.append(p)
	for i in range(half.size() - 2, -1, -1): ring.append(Vector2(-half[i].x, half[i].y))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := ring.size(); var c := Vector2(0, -0.05)
	for pass_ in 2:
		var fill := pass_ == 1
		for i in n:
			for q: Vector2 in [c, ring[i], ring[(i + 1) % n]]:
				var g := q
				if not fill and q != c: g = q + (q - c).normalized() * 0.085
				st.set_uv(Vector2(clampf(q.x + 0.5, 0, 1), clampf(q.y + 0.4, 0, 1))); st.set_uv2(Vector2(1.0 if fill else 0.0, 0)); st.set_normal(Vector3.UP); st.set_color(Color.WHITE)
				st.add_vertex(Vector3(g.x, (0.06 if fill else 0.0) - absf(q.x) * 0.22, -g.y))
	return st.commit()

func leaf_material() -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf.gdshader"); return m

func ivy(list: Array, leaf: Mesh, mat: Material) -> void:
	var blocks := {}                    # in blocks, so that what is off screen is not drawn
	for a in list: var k := Vector2i(floori(a[0] / 14.0), floori(a[2] / 14.0)) if list.size() > 1000 else Vector2i.ZERO; blocks.get_or_add(k, []).append(a)
	for k in blocks:
		var l: Array = blocks[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = leaf; mm.instance_count = l.size()
		for i in l.size():
			var a: Array = l[i]; var n := Vector3(a[3], a[4], a[5]); var tip := Vector3(sin(a[7]), -0.55, cos(a[7])); tip = (tip - n * tip.dot(n)).normalized()      # tips hang downhill
			var b := Basis(n.cross(-tip).normalized(), n, -tip); mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * float(a[6]) * 1.12), Vector3(a[0], a[1], a[2]))); var c: float = a[8]
			mm.set_instance_color(i, leafage[1].lerp(leafage[2], c) if c > 0.25 else leafage[0])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func grass(list: Array) -> void:       # bare brush strokes
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in list:
		var o := v3(g)
		for k in randi_range(7, 11):
			var p := o + Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.10, 0.10)); var h := randf_range(0.22, 0.55); var lean := randf_range(-0.10, 0.24); var w := randf_range(0.014, 0.024); var prev := p; var pw := w * 0.5
			for s in range(1, 5):
				var u := s / 4.0; var q := p + Vector3(lean * u * u, h * u, 0); var nw := w * (1.0 - u) * (1.0 + u * 1.5)
				for z in [[prev, -pw, u - 0.25], [prev, pw, u - 0.25], [q, nw, u], [prev, -pw, u - 0.25], [q, nw, u], [q, -nw, u]]: st.set_uv(Vector2(0, z[2])); st.set_color(Color("#1b1712")); st.add_vertex(z[0] + Vector3(z[1], 0, 0))
				prev = q; pw = nw
	var gm := MeshInstance3D.new(); gm.mesh = st.commit(); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/grass.gdshader"); gm.material_override = mat; gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(gm)

func flame(p: Vector3, size := 1.0) -> MeshInstance3D:
	var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.74, 1.0) * size; q.center_offset = Vector3(0, 0.43 * size, 0); f.mesh = q; var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flame.gdshader"); f.material_override = fm; f.position = p; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f); return f

var blown: Array[CPUParticles3D] = []
func embers(p: Vector3, n: int, c: Color, s: float, box: Vector3, v: float) -> void:
	var e := CPUParticles3D.new(); e.position = p; e.amount = n; e.lifetime = 1.6; e.preprocess = 3.0; e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = box; e.direction = Vector3(0.25, 1, 0); e.spread = 28; e.initial_velocity_min = v * 0.5; e.initial_velocity_max = v; e.gravity = Vector3(0.3, 0.3, 0); e.angular_velocity_max = 200; e.scale_amount_min = 0.4
	var k := Curve.new(); k.add_point(Vector2(0, 1)); k.add_point(Vector2(1, 0)); e.scale_amount_curve = k; var b := BoxMesh.new(); b.size = Vector3(s, s, s); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; b.material = m; e.mesh = b; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(e); blown.append(e)

var falling: CPUParticles3D
func drift(at: Vector3, box: Vector3, n: int) -> void:       # a few leaves always falling
	var e := CPUParticles3D.new(); falling = e; e.position = at; e.amount = n; e.lifetime = 7.0; e.preprocess = 7.0; e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = box; e.direction = Vector3(1, -0.4, 0.2); e.spread = 25; e.initial_velocity_min = 0.3; e.initial_velocity_max = 0.8; e.gravity = Vector3(0.05, -0.13, 0); e.particle_flag_rotate_y = true; e.angle_max = 360; e.angular_velocity_min = -90; e.angular_velocity_max = 90; e.scale_amount_min = 0.14; e.scale_amount_max = 0.24; e.color = leafage[5]; e.mesh = leaf_mesh(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf.gdshader"); e.material_override = m; add_child(e); blown.append(e)

## Everything loose in the air follows the gust.
func breathe() -> void:
	for e in blown: var g := Air.at(e.position); e.gravity = Vector3(0.3, 0.3, 0) + Air.DIR * g * 5.0 if e != falling else Vector3(0.05, -0.13, 0) + Air.DIR * g * 1.6
	Sfx.loop("ambience", -13).volume_db = -13.0 + 5.0 * Air.at(hero.global_position)

func aim_camera(want: Vector3, dist: float, d: float, speed := 4.0) -> void:
	focus = focus.lerp(want, 1.0 - exp(-speed * d)); Air.middle = focus; var k := Fx.trauma * Fx.trauma; var now := Time.get_ticks_msec() * 0.001; var j := Vector3(sin(now * 71.0) + sin(now * 43.0), sin(now * 83.0 + 1.0) + sin(now * 37.0), 0) * 0.11 * k
	cam.rotation = Vector3(-pitch, 0, 0.012 * k * sin(now * 61.0)); cam.position = focus + Vector3(0, sin(pitch), cos(pitch)) * dist + cam.basis * (j + Fx.jolted()) + Fx.kicked

func on_died() -> void:
	hud.title.text = "The lantern gutters out."; var t := hud.fade_to(1.0, 1.8); t.tween_property(hud.title, "modulate:a", 1.0, 0.5); t.tween_interval(1.4); t.tween_callback(func(): if not has_meta("bot"): Game.hp = Game.max_hp; Engine.time_scale = 1.0; get_tree().reload_current_scene())
