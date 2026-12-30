class_name Waylamp extends Node3D
## A dead lamp by the road. Hold your lantern up to it and it catches, and the light remembers who stood here.
var realm: Realm; var data: Dictionary; var lit := false; var box: Node3D; var glow: Node3D; var dark: Node3D; var lamp_: OmniLight3D; var mote: MeshInstance3D; var figure: Node3D; var mats: Array[ShaderMaterial] = []; var life := 0.0; var stay := 0.0; var said := false; var t := randf() * 9.0
static var people: Node3D

func setup(r: Realm, d: Dictionary) -> void:
	realm = r; data = d; position = realm.flat(d.at); var n: Node3D = realm.props.get_node("Waylamp").duplicate(); add_child(n); realm.solid(position, Vector3(0.44, 2, 0.44)); box = n.get_node("LampBox"); glow = box.get_node("LampGlow"); dark = box.get_node("LampDark"); glow.visible = false
	n.scale.x = -1.0 if d.by[0] < d.at[0] else 1.0; add_to_group("lamps"); if Game.done.has("lamp_" + d.id): burn()
	else: mote = Fx.world.flame(Vector3(0.42 * n.scale.x, 1.44, -0.03), 0.16); mote.reparent(self, false); mote.position = Vector3(0.42 * n.scale.x, 1.44, 0.05)

func burn() -> void:
	lit = true; glow.visible = true; dark.visible = false; if mote: mote.queue_free(); mote = null
	lamp_ = OmniLight3D.new(); lamp_.light_color = Color("#ffb04a"); lamp_.omni_range = 5.6; lamp_.light_energy = 0.75; lamp_.omni_attenuation = 1.1; lamp_.light_specular = 0; add_child(lamp_); lamp_.position = Vector3(0.42 * get_child(0).scale.x, 1.5, 0.35)

func kindle() -> void:
	Game.done["lamp_" + data.id] = true; burn(); Sfx.play("burn", -6); Sfx.play("lantern", 0); var p := lamp_.global_position; Fx.burst(p, Color("#ffb04a"), 22, 3.6, 0.03, Vector3.UP, 85.0, -1.0, 1.0); Air.shock(position, 0.6); create_tween().tween_property(lamp_, "light_energy", 0.75, 1.4).from(2.4); stay = 6.0; realm.heal(2); realm.lamp_lit(self)

func remember() -> void:         # who stood here
	if not people: people = load("res://assets/models/people.glb").instantiate()
	figure = people.get_node(NodePath(data.who)).duplicate(); add_child(figure); figure.position = realm.flat(data.by) - position; figure.rotation.y = deg_to_rad(data.face); figure.scale = Vector3.ONE * 0.92
	for m: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count(): var s := ShaderMaterial.new(); s.shader = load("res://shaders/echo.gdshader"); var hull: bool = m.mesh.surface_get_material(i).resource_name == "hull"; s.set_shader_parameter("line", 1.0 if hull else 0.0); s.set_shader_parameter("seed", position.x); s.set_shader_parameter("warm", Vector3(1.38, 1.02, 0.56) if Game.place == "harvest" else Vector3.ONE); m.set_surface_override_material(i, s); mats.append(s)

func _process(d: float) -> void:
	if realm.still and data.get("show"):
		life = 1.0
		if not figure: remember()
	t += d; var hero: Hero = realm.hero; var far := hero.global_position.distance_to(position); if far > 22.0 and life <= 0.0: return
	box.rotation.z = 0.05 * sin(t * 1.9) + 0.30 * Air.at(position); box.rotation.x = 0.04 * sin(t * 1.3)
	if mote: mote.visible = fmod(t, 3.4) < 1.5
	if lit: lamp_.omni_range = 5.6 + 0.16 * sin(t * 11.0) + 0.10 * sin(t * 27.0)
	if realm.still or not realm.M: 
		for m in mats: m.set_shader_parameter("life", life)
		return
	var calm: bool = realm.fight == "" and hero.hp > 0; stay -= d
	if not lit and far < 3.7 and calm:
		if hero.lantern_up and far < 3.3: kindle()
		elif not hero.lantern_up: realm.hint("lamp", "A dead lamp. Hold up your lantern%s." % (": tap it" if realm.hud.touch else ", L"))
	var show_ := calm and far < 6.5 and lit and (stay > 0.0 or hero.lantern_up and far < 4.2)
	if show_ and not figure: remember()
	if show_ and life < 0.02: said = false; Sfx.play("echo", -5, 0.03)
	if show_ and not said and life > 0.35: said = true; realm.hud.tell(data.say); stay = maxf(stay, 4.0 + data.say.length() * 0.055)
	life = move_toward(life, 1.0 if show_ else 0.0, d / (1.1 if show_ else 1.7))
	if figure: figure.visible = life > 0.0
	for m in mats: m.set_shader_parameter("life", life)
