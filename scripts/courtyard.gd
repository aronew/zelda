extends Node3D
## The first room: dressing, camera, the push-block circuit, and the rune door.
const CAM_PITCH := deg_to_rad(47.0)
const CAM_DIST := 16.9
var data: Dictionary
var plate: Vector3; var node: Vector3; var door: Vector3
var hum := 0.0                    # how much of the circuit is lit, 0..1
var solved := false; var opened := false; var leaving := false; var push_time := 0.0; var grind_t := 0.0
var focus := Vector3.ZERO; var glows := {}; var lamps := {}
var still := false
@onready var hero: Hero = $Hero
@onready var hud: Hud = $Hud
@onready var cam: Camera3D = $Camera
@onready var room: Node3D = $Room
@onready var block: AnimatableBody3D = $PushBlock
@onready var door_mesh: Node3D = $Room.find_child("Door", true, false)

func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func _enter_tree() -> void:
	bind_keys(); Fx.world = self; Fx.blood = Blood.new(); add_child(Fx.blood); Air.reset(self); Engine.time_scale = 1.0
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/courtyard.json"))
	$Hero.position = v3(data.hero); $Beast1.position = v3(data.beasts[0]); $Beast2.position = v3(data.beasts[1])

func _ready() -> void:
	plate = v3(data.plate); node = v3(data.node); door = v3(data.door)
	hud.hero = hero; hero.hp_changed.connect(func(h): hud.set_hp(h); hud.hurt = 1.0); hero.died.connect(on_died)
	for n in ["GlowPlate", "GlowLine", "GlowNode", "DoorRune", "DoorLight"]:
		var m: MeshInstance3D = room.find_child(n, true, false); var mat: ShaderMaterial = load("res://shaders/glow.tres").duplicate(); m.material_override = mat; glows[n] = mat
	var bm: Node3D = room.find_child("PushBlock", true, false); bm.get_parent().remove_child(bm); bm.owner = null; block.add_child(bm); bm.position = Vector3(0, 0.02, 0)
	block.position = plate + Vector3(-3.1, 0, 1.55)
	dress(); bounds()
	for p in data.perches: var c := Crow.new(); add_child(c); c.setup(v3(p))
	lamps.plate = lamp(plate + Vector3(0, 0.7, 1.25), Color("#ffb63c"), 1.5, 0.0); lamps.node = lamp(node + Vector3(0, 0.5, 0), Color("#ffb63c"), 1.1, 0.0)
	lamps.door = lamp(door + Vector3(0, 0.45, 1.3), Color("#5fe0dc"), 2.6, 0.5); lamps.fire = lamp(v3(data.flame) + Vector3(0, 0.75, 0.2), Color("#ff9a3c"), 3.6, 1.0)
	Sfx.loop("ambience", -13); Sfx.loop("fire", -24)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot"): still = true; add_child(load("res://scripts/dev_shot.gd").new())
		if a.begins_with("--bot"): add_child(load("res://scripts/dev_bot.gd").new())
	track(1.0)
	if not still: hud.fade_to(0.0, 1.1); hud.say("Move with WASD  ·  J slash  ·  K block  ·  Space roll  ·  L lantern" if not hud.touch else "Push the stone onto the plate", 6.0)

func bind_keys() -> void:
	var keys := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "attack": [KEY_J, KEY_X], "block": [KEY_K, KEY_C, KEY_SHIFT], "dodge": [KEY_SPACE], "lantern": [KEY_L, KEY_3]}
	var btn := {"attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_A, "block": JOY_BUTTON_RIGHT_SHOULDER, "lantern": JOY_BUTTON_Y}; var axes := {"left": [0, -1.0], "right": [0, 1.0], "up": [1, -1.0], "down": [1, 1.0]}
	for a in keys:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, 0.25)
		for k in keys[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if btn.has(a): var e := InputEventJoypadButton.new(); e.button_index = btn[a]; InputMap.action_add_event(a, e)
		if axes.has(a): var e := InputEventJoypadMotion.new(); e.axis = axes[a][0]; e.axis_value = axes[a][1]; InputMap.action_add_event(a, e)
	if InputMap.action_get_events("attack").size() == 3:
		for p in [["attack", MOUSE_BUTTON_LEFT], ["block", MOUSE_BUTTON_RIGHT]]: var e := InputEventMouseButton.new(); e.button_index = p[1]; InputMap.action_add_event(p[0], e)

func lamp(p: Vector3, c: Color, r: float, e: float) -> OmniLight3D: var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.omni_range = r; l.light_energy = e; l.omni_attenuation = 1.1; l.light_specular = 0; add_child(l); return l

# ------------------------------------------------------------------ dressing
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

func dress() -> void:
	seed(4); var leaf := leaf_mesh(); var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/leaf.gdshader"); var ivy: Array = data.ivy
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = leaf; mm.instance_count = ivy.size()
	for i in ivy.size():
		var a: Array = ivy[i]; var n := Vector3(a[3], a[4], a[5]); var tip := Vector3(sin(a[7]), -0.55, cos(a[7])); tip = (tip - n * tip.dot(n)).normalized()      # tips hang downhill
		var b := Basis(n.cross(-tip).normalized(), n, -tip); mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * float(a[6]) * 1.12), Vector3(a[0], a[1], a[2]))); var k: float = a[8]
		mm.set_instance_color(i, Color("#5c2e2d").lerp(Color("#80433d"), k) if k > 0.25 else Color("#472423"))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = lm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var pts := []
	for l in data.leaves: pts.append(v3(l))
	for i in 8: pts.append(Vector3(randf_range(-5.5, 6.0), 0, randf_range(-5.0, 4.2)))
	var lit := Litter.new(); add_child(lit); var flat := lm.duplicate(); flat.set_shader_parameter("sway", 0.0); lit.setup(pts, leaf, flat)
	tree_shadow()
	# grass: bare brush strokes
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in data.grass:
		var o := v3(g)
		for k in randi_range(7, 11):
			var p := o + Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.10, 0.10)); var h := randf_range(0.22, 0.55); var lean := randf_range(-0.10, 0.24); var w := randf_range(0.014, 0.024); var prev := p; var pw := w * 0.5
			for s in range(1, 5):
				var u := s / 4.0; var q := p + Vector3(lean * u * u, h * u, 0); var nw := w * (1.0 - u) * (1.0 + u * 1.5)
				for z in [[prev, -pw, u - 0.25], [prev, pw, u - 0.25], [q, nw, u], [prev, -pw, u - 0.25], [q, nw, u], [q, -nw, u]]: st.set_uv(Vector2(0, z[2])); st.set_color(Color("#1b1712")); st.add_vertex(z[0] + Vector3(z[1], 0, 0))
				prev = q; pw = nw
	var gm := MeshInstance3D.new(); gm.mesh = st.commit(); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/grass.gdshader"); gm.material_override = mat; gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(gm)
	# fire
	var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.74, 1.0); q.center_offset = Vector3(0, 0.43, 0); f.mesh = q; var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/flame.gdshader"); f.material_override = fm; f.position = v3(data.flame); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)
	embers(v3(data.flame) + Vector3(0, 0.5, 0), 14, Color(1.1, 0.62, 0.16), 0.045, Vector3(0.18, 0.1, 0.18), 1.3)
	drift()

## The drawn tree does not cast; this unseen cut-out throws the shadow the reference has.
func tree_shadow() -> void:
	(room.find_child("TreeHero", true, false) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up: Vector3 = $Sun.global_basis.z; up *= 2.4 / up.y; var flat := PackedVector2Array(); var foot := v3(data.shadow[0])
	for p in data.shadow: if p[0] < foot.x: foot = v3(p)
	for p in data.shadow: flat.append(Vector2(p[0], p[2]))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(flat): var at := Vector3(flat[i].x, 0, flat[i].y); st.set_uv(Vector2(smoothstep(0.2, 2.2, at.distance_to(foot)), at.x * 1.7 + at.z)); st.add_vertex(at + up)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/canopy.gdshader"); m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(m)
	for n in ["TreeHero", "TreeBackL", "TreeBackR", "TreeBackR2"]:
		var tree: MeshInstance3D = room.find_child(n, true, false)
		for i in tree.mesh.get_surface_count(): var b: ShaderMaterial = tree.mesh.surface_get_material(i).duplicate(); b.set_shader_parameter("tree_bend", 1.0); tree.set_surface_override_material(i, b)

var blown: Array[CPUParticles3D] = []
func embers(p: Vector3, n: int, c: Color, s: float, box: Vector3, v: float) -> void:
	var e := CPUParticles3D.new(); e.position = p; e.amount = n; e.lifetime = 1.6; e.preprocess = 3.0; e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = box; e.direction = Vector3(0.25, 1, 0); e.spread = 28; e.initial_velocity_min = v * 0.5; e.initial_velocity_max = v; e.gravity = Vector3(0.3, 0.3, 0); e.angular_velocity_max = 200; e.scale_amount_min = 0.4
	var k := Curve.new(); k.add_point(Vector2(0, 1)); k.add_point(Vector2(1, 0)); e.scale_amount_curve = k; var b := BoxMesh.new(); b.size = Vector3(s, s, s); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; b.material = m; e.mesh = b; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(e); blown.append(e)

func drift() -> void:       # a few leaves always falling
	var e := CPUParticles3D.new(); e.position = Vector3(0, 4.5, -1); e.amount = 9; e.lifetime = 7.0; e.preprocess = 7.0; e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = Vector3(8, 0.5, 5); e.direction = Vector3(1, -0.4, 0.2); e.spread = 25; e.initial_velocity_min = 0.3; e.initial_velocity_max = 0.8; e.gravity = Vector3(0.05, -0.13, 0); e.particle_flag_rotate_y = true; e.angle_max = 360; e.angular_velocity_min = -90; e.angular_velocity_max = 90; e.scale_amount_min = 0.14; e.scale_amount_max = 0.24; e.color = Color("#74383a"); e.mesh = leaf_mesh(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf.gdshader"); e.material_override = m; add_child(e); blown.append(e)

func bounds() -> void:      # unseen rails where the scenery alone would leave gaps
	var pts := [Vector2(-5.9, -3.0), Vector2(-4.6, -5.0), Vector2(-3.2, -6.4), Vector2(-1.3, -6.6), Vector2(-1.3, -9.0), Vector2(0.45, -9.0), Vector2(0.45, -6.5), Vector2(2.0, -6.3), Vector2(5.2, -6.1), Vector2(6.0, -3.5), Vector2(8.0, 0.4), Vector2(8.6, 3.0), Vector2(8.0, 4.0), Vector2(-5.2, 4.0), Vector2(-6.2, 2.0), Vector2(-6.0, 0.0)]
	var body := StaticBody3D.new(); body.collision_layer = 1; add_child(body); var c := Vector2(1, -1)
	for i in pts.size():
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]; var s := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(a.distance_to(b) + 0.3, 3, 0.4); s.shape = x; var m := (a + b) / 2; s.position = Vector3(m.x, 1, m.y); s.rotation.y = -(b - a).angle(); body.add_child(s)
	c = Vector2(door.x, door.z); var ds := CollisionShape3D.new(); var dx := BoxShape3D.new(); dx.size = Vector3(data.door_w, 3, 0.5); ds.shape = dx; ds.position = Vector3(c.x, 1, c.y); var db := StaticBody3D.new(); db.name = "DoorSolid"; db.add_child(ds); add_child(db)

# ------------------------------------------------------------------ play
func _physics_process(d: float) -> void:
	if still: return
	pushing(d)
	if opened and not leaving and hero.global_position.z < door.z + 0.75 and absf(hero.global_position.x - door.x) < 1.1: leave()

func pushing(d: float) -> void:
	hero.push_dir = Vector3.ZERO
	if solved: return
	var v := block.global_position - hero.global_position; v.y = 0; var ax := Vector3(signf(v.x), 0, 0) if absf(v.x) > absf(v.z) else Vector3(0, 0, signf(v.z)); var off := absf(v.z) if ax.x else absf(v.x)
	var dir := hero.input_dir(); var touching := absf(v.dot(ax)) < 1.08 and off < 0.55 and dir.dot(ax) > 0.7 and hero.state == Hero.S.MOVE and not hero.frozen
	push_time = push_time + d if touching else 0.0
	if push_time < 0.16: return
	var step := ax * 1.55 * d; var np := block.global_position + step
	if np.x < -4.4 or np.x > 5.0 or np.z < -4.6 or np.z > 2.7 or absf(np.x - node.x) < 0.0: return
	for b in get_tree().get_nodes_in_group("beasts"):
		if not b.dead and b.global_position.distance_to(np + ax * 0.5) < 0.8: return
	block.global_position = np; hero.push_dir = ax; grind_t -= d; Fx.trauma = maxf(Fx.trauma, 0.12)
	if grind_t <= 0.0: grind_t = 0.85; Sfx.play("grind", -9, 0.05); Fx.dust(np - ax * 0.5, 5, 1.0)
	var gap := plate - np; gap.y = 0
	if gap.length() < 0.42: seat()

func seat() -> void:
	solved = true; hero.push_dir = Vector3.ZERO; var t := create_tween(); t.tween_property(block, "global_position", plate + Vector3(0, 0.07, 0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): Sfx.play("click"); Fx.shake(0.45); Fx.dust(plate, 14, 2.6); get_tree().call_group("litter", "gust", plate, 2.4, 3.0))
	t.tween_property(self, "hum", 1.0, 0.9); t.tween_callback(func(): Sfx.play("rune", -3); hud.say("The rune answers.", 2.5)); t.tween_interval(0.7); t.tween_callback(open_door)

func open_door() -> void:
	Sfx.play("door"); var t := create_tween().set_parallel(); t.tween_property(door_mesh, "position:y", -2.5, 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); t.tween_method(func(_v): Fx.trauma = maxf(Fx.trauma, 0.30), 0.0, 1.0, 2.2)
	t.chain().tween_callback(func(): opened = true; $DoorSolid.queue_free(); Fx.shake(0.4); Fx.dust(door + Vector3(0, 0, 0.5), 16, 2.6))

func leave() -> void:
	leaving = true; hero.frozen = true; hero.invuln = 99.0; hud.title.text = "Deeper, then."; var t := hud.fade_to(1.0, 1.1); t.tween_property(hud.title, "modulate:a", 1.0, 0.6); t.tween_interval(2.6); t.tween_property(hud.title, "modulate:a", 0.0, 0.6); t.tween_callback(func(): if not has_meta("bot"): get_tree().reload_current_scene())

func on_died() -> void:
	hud.title.text = "The lantern gutters out."; var t := hud.fade_to(1.0, 1.8); t.tween_property(hud.title, "modulate:a", 1.0, 0.5); t.tween_interval(1.4); t.tween_callback(func(): if not has_meta("bot"): get_tree().reload_current_scene())

func track(d: float) -> void:
	var want := Vector3(clampf(hero.global_position.x * 0.32, -1.5, 1.7), 0, clampf((hero.global_position.z - 1.6) * 0.34, -2.0, 0.5)) if not still else Vector3.ZERO
	focus = focus.lerp(want, 1.0 - exp(-4.0 * d)); var k := Fx.trauma * Fx.trauma; var now := Time.get_ticks_msec() * 0.001; var j := Vector3(sin(now * 71.0) + sin(now * 43.0), sin(now * 83.0 + 1.0) + sin(now * 37.0), 0) * 0.11 * k
	cam.rotation = Vector3(-CAM_PITCH, 0, 0.012 * k * sin(now * 61.0)); cam.position = focus + Vector3(0, sin(CAM_PITCH), cos(CAM_PITCH)) * CAM_DIST + cam.basis * j

func _process(d: float) -> void:
	track(d / maxf(Engine.time_scale, 0.04)); var now := Time.get_ticks_msec() * 0.001; var fl := 1.0 + 0.10 * sin(now * 9.0) + 0.07 * sin(now * 23.0)
	glows.GlowPlate.set_shader_parameter("power", maxf(clampf(hum * 4.0, 0, 1), 0.12 + 0.10 * sin(now * 2.5))); glows.GlowLine.set_shader_parameter("power", clampf(hum * 2.0 - 0.3, 0, 1)); glows.GlowNode.set_shader_parameter("power", clampf(hum * 4.0 - 3.0, 0, 1))
	lamps.plate.light_energy = clampf(hum * 4.0, 0, 1) * 0.10 * fl; lamps.node.light_energy = clampf(hum * 4.0 - 3.0, 0, 1) * 0.2 * fl; lamps.fire.light_energy = 0.6 * fl
	for e in blown: var g := Air.at(e.position); e.gravity = Vector3(0.3, 0.3, 0) + Air.DIR * g * 5.0 if e != blown[-1] else Vector3(0.05, -0.13, 0) + Air.DIR * g * 1.6
	Sfx.loop("ambience", -13).volume_db = -13.0 + 5.0 * Air.at(hero.global_position)
	var sunk := clampf(-door_mesh.position.y / 2.5, 0, 1); lamps.door.light_energy = (0.13 + 0.02 * sin(now * 2.0)) * (1.0 + sunk * 1.2); glows.DoorRune.set_shader_parameter("power", 1.0 + 0.25 * sin(now * 2.0))
