class_name Postlamp extends Node3D
## A lamp on a crooked post. Most are dead. Some catch when you come near with your lantern, and the light remembers who stood there;
## some only dare to when whatever sat round them is gone.
var w: Lowlight
var d: Dictionary
var lit := false
var way := 1.0                     # to which side the lantern hangs
var box: Node3D
var glow: Node3D
var dark: Node3D
var light: OmniLight3D
var figure: Node3D
var mats: Array[ShaderMaterial] = []
var life := 0.0                    # how much of the one who stood here can be seen
var stay := 0.0
var said := false
var t := randf() * 9.0
static var people: Node3D
static var props: Node3D

static func thing(n: String) -> Node3D:
	if not props: props = load("res://assets/models/props.glb").instantiate()
	return props.get_node(n).duplicate()

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); var n := thing("Waylamp"); add_child(n); w.solid(position, Vector3(0.44, 2, 0.44)); way = -1.0 if d.has("by") and d.by[0] < d.at[0] else 1.0; n.scale.x = way
	box = n.get_node("LampBox"); glow = box.get_node("LampGlow"); dark = box.get_node("LampDark"); glow.visible = false; if Game.done.has("lamp_" + d.id): burn()
func burn() -> void:
	lit = true; glow.visible = true; dark.visible = false; light = w.lamp(position + Vector3(0.42 * way, 1.5, 0.35), Color("#ffb04a"), 6.2, 0.85); light.shadow_enabled = false
func kindle() -> void:
	if lit: return
	w.mark_done("lamp_" + d.id); burn(); Sfx.play("catch", -4, 0.08); Fx.burst(light.position, Color("#ffb04a"), 20, 3.4, 0.03, Vector3.UP, 85.0, -1.0, 1.0); Air.shock(position, 0.5); create_tween().tween_property(light, "light_energy", 0.85, 1.6).from(3.0); stay = 7.0 if d.has("say") else 0.0

func remember() -> void:
	if not people: people = load("res://assets/models/people.glb").instantiate()
	figure = people.get_node(NodePath(d.who)).duplicate(); add_child(figure); figure.position = w.flat(d.by) - position; figure.rotation.y = deg_to_rad(d.face); figure.scale = Vector3.ONE * 0.92
	for m: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var s := ShaderMaterial.new(); s.shader = load("res://shaders/echo.gdshader"); s.set_shader_parameter("line", 1.0 if m.mesh.surface_get_material(i).resource_name == "hull" else 0.0); s.set_shader_parameter("seed", position.x); m.set_surface_override_material(i, s); mats.append(s)

func _process(dt: float) -> void:
	var far := w.hero.global_position.distance_to(position); if far > 24.0 and life <= 0.0: return
	t += dt; stay -= dt; box.rotation.z = 0.05 * sin(t * 1.9) + 0.30 * Air.at(position); box.rotation.x = 0.04 * sin(t * 1.3)
	if lit: light.omni_range = 6.2 + 0.16 * sin(t * 11.0) + 0.10 * sin(t * 27.0)
	var free := not w.fighting and w.me.hp > 0 and not w.still and w.look == Vector3.INF
	if free and far < 3.0 and (lit or (not d.has("group") or Game.done.has("group_" + d.group)) and (not d.has("arena") or Game.done.has("arena_" + d.arena))): if not lit: kindle()
	if free and lit and far < 3.0: w.rest_at(self)
	if not d.has("say"): return
	var show_ := lit and free and (stay > 0.0 or far < 1.9 and w.me.velocity.length() < 1.0)
	if show_ and not figure: remember()
	if show_ and life < 0.02: said = false; Sfx.play("whisper", -3, 0.05)
	if show_ and not said and life > 0.35: said = true; var line: String = d.after[1] if d.has("after") and Game.done.has(d.after[0]) else d.say; w.hud.tell(line); stay = maxf(stay, 3.6 + line.length() * 0.055); w.told(d.id)
	life = move_toward(life, 1.0 if show_ or w.still and d.get("show", false) else 0.0, dt / (1.1 if show_ else 1.7))
	if w.still and life > 0.0 and not figure: remember()
	if figure: figure.visible = life > 0.0
	for m in mats: m.set_shader_parameter("life", life)
