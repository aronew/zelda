class_name Post extends Node3D
## A lamp by the road. Any flame wakes it, and being awake is what gets it broken.
var id := ""; var lit := false; var broken := false; var way := Vector3.RIGHT; var root: Node3D; var box: Node3D; var glow: Node3D; var dead: Node3D; var light: OmniLight3D; var t := randf() * 9.0; var side := 1.0; var fall := 0.0

func setup(n: String, p: Vector3, s: float) -> void:
	id = n; side = s; position = p; root = Node3D.new(); add_child(root); var m: Node3D = load("res://assets/models/props.glb").instantiate().get_node("Waylamp").duplicate(); root.add_child(m); m.scale.x = s; box = m.get_node("LampBox"); glow = box.get_node("LampGlow"); dead = box.get_node("LampDark")
	light = OmniLight3D.new(); light.light_color = Color("#ffb04a"); light.omni_range = 7.5; light.omni_attenuation = 1.0; light.light_specular = 0; light.light_energy = 0.0; add_child(light)
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(0.44, 2, 0.44); c.shape = x; b.add_child(c); b.position.y = 1; add_child(b); add_to_group("posts"); shine()
func shine() -> void: glow.visible = lit; dead.visible = not lit
func kindle() -> void:
	if lit or broken: return
	lit = true; shine(); Sfx.play("burn", -8); Sfx.play("lantern", 0); light.light_energy = 2.6; Fx.burst(light.global_position, Color("#ffb04a"), 20, 3.4, 0.03, Vector3.UP, 85.0, -1.0, 1.0); Air.ring = Vector4(position.x, position.z, 0.0, 0.6)
func strike(from: Vector3) -> void:
	if broken: return
	broken = true; lit = false; shine(); way = (position - from).normalized(); Sfx.play("smash", 0); Sfx.play("clank", -2); Sfx.play("snuff", 0); Fx.burst(light.global_position, Color("#ffb04a"), 26, 6.5, 0.035, way + Vector3.UP * 0.5, 60.0, 7.0, 0.7)
	var w := create_tween(); w.tween_method(tip, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.tween_callback(func(): Fx.dust(position + way * 1.2, 8, 2.0); Sfx.play("slam", -14, 0.2)); w.tween_method(tip, 1.0, 0.94, 0.08); w.tween_method(tip, 0.94, 1.0, 0.10)
func tip(u: float) -> void: fall = u; root.basis = Basis(Vector3.UP.cross(way).normalized(), u * 1.46)
func _process(d: float) -> void:
	t += d; light.position = root.basis * Vector3(0.42 * side, 1.55, 0.3); light.light_energy = lerpf(light.light_energy, (1.15 + 0.05 * sin(t * 11.0) + 0.04 * sin(t * 27.0)) if lit else 0.0, 1.0 - exp(-(3.0 if lit else 20.0) * d))
	box.rotation.z = 0.05 * sin(t * 1.9) + 0.30 * Air.at(position); box.rotation.x = 0.04 * sin(t * 1.3)
func save() -> Array: return [lit, broken, way]
func restore(s: Array) -> void: lit = s[0]; broken = s[1]; way = s[2]; shine(); tip(1.0 if broken else 0.0)
