class_name Find extends Node3D
## Something worth a detour: a patch or a piece of lining on a stone, a heart, a broken sword, a raven in a cage of branches. Walk up to it and it is yours.
var w: Lowlight
var d: Dictionary
var thing: Node3D
var cage: Node3D
var bird: MeshInstance3D
var light: OmniLight3D
var t := randf() * 6.0
var call_t := 1.0
var hop := 0.0
var born := 0.0

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at)
	if d.kind == "raven":
		cage = w.things.get_node("Cage").duplicate(); add_child(cage); cage.scale = Vector3.ONE * 0.66; if w.is_done("found_" + d.id): w.open_ribs(cage, 0.0); return
		w.solid(position, Vector3(1.05, 1.2, 0.95)); bird = MeshInstance3D.new(); add_child(bird); bird.position = Vector3(0, 0.62, 0.02); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ink_bit.gdshader"); bird.material_override = m; if Crow.frames.is_empty(): Crow.frames = Crow.draw_frames()
		bird.mesh = Crow.frames[0]; light = w.lamp(position + Vector3(0, 0.9, 0.5), Color("#ffcf8a"), 3.6, 0.55); return
	if w.is_done("found_" + d.id): queue_free(); return
	if not d.get("chest", false): var foot: Node3D = w.things.get_node("Cage/CageFoot").duplicate(); add_child(foot); foot.scale = Vector3.ONE * 0.52; w.solid(position, Vector3(0.75, 0.5, 0.7))
	thing = w.show_of(d.kind, d.get("what", "")); thing.scale = Vector3.ONE * 1.1; add_child(thing); light = w.lamp(position + Vector3(0, 1.3, 0.4), Color("#ffb45e"), 5.0, 0.95)
func high() -> float: return 1.25 if d.get("chest", false) else 1.02
func _process(dt: float) -> void:
	if not light or not w.me: return
	var p := w.me.global_position; var l := Vector2(p.x - position.x, p.z - position.z).length(); light.visible = l < 24.0; if l > 22.0: return
	t += dt; call_t -= dt; born += dt
	if thing: thing.position.y = lerpf(0.55, high(), smoothstep(0.0, 0.5, born)) + 0.07 * sin(t * 2.3); thing.rotation.y = 0.55 * sin(t * 0.9)
	if bird:
		hop -= dt; if hop < 0.0: hop = randf_range(0.15, 0.9); bird.mesh = Crow.frames[[0, 0, 1, 2, 4][randi() % 5]]; bird.set_meta("face", 1.0 if randf() < 0.5 else -1.0)
		bird.global_basis = get_viewport().get_camera_3d().global_basis * Basis.from_scale(Vector3(bird.get_meta("face", 1.0), 1, 1) * 1.3)
		if call_t < 0.0 and l < 15.0 and not w.fighting: call_t = randf_range(3.2, 6.0); Sfx.play("caw", -11.0 - 0.5 * l, 0.06); hop = 0.0
	if l < 8.0 and not w.is_done("saw_" + d.id) and not w.hidden(position): w.mark_done("saw_" + d.id)            # what you have seen stays on the map
	if born > 0.75 and l < (1.75 if bird else 2.5 if d.get("chest", false) else 1.15) and w.at_ease() and w.me.mode == Hunter.M.RUN: take()
func take() -> void:
	w.mark_done("found_" + d.id); light.queue_free(); light = null; var n := thing; thing = null
	if bird: n = null; bird.queue_free(); bird = null; w.open_ribs(cage, 0.55); Sfx.play("loosen", -2, 0.05)
	elif n: n.reparent(w)
	w.finds.erase(self); w.take(d, n, position)
