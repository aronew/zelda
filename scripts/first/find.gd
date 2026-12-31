class_name Find extends Node3D
## Something worth a detour. Walk up to it and it is yours: a raven in a cage of branches, a small flame, or a thing somebody left on a stone.
var w: Lowlight
var d: Dictionary
var thing: Node3D
var cage: Node3D
var bird: MeshInstance3D
var light: OmniLight3D
var t := randf() * 6.0
var call_t := 1.0
var hop := 0.0

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at)
	if d.kind == "raven":
		cage = w.things.get_node("Cage").duplicate(); add_child(cage); cage.scale = Vector3.ONE * 0.66; if w.is_done("found_" + d.id): w.open_ribs(cage, 0.0); return
		w.solid(position, Vector3(1.05, 1.2, 0.95)); bird = MeshInstance3D.new(); add_child(bird); bird.position = Vector3(0, 0.62, 0.02); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ink_bit.gdshader"); bird.material_override = m; if Crow.frames.is_empty(): Crow.frames = Crow.draw_frames()
		bird.mesh = Crow.frames[0]; light = w.lamp(position + Vector3(0, 0.9, 0.5), Color("#ffcf8a"), 3.6, 0.55); return
	if w.is_done("found_" + d.id): queue_free(); return
	if d.kind == "flame": thing = Node3D.new(); w.flame(Vector3(0, -0.4, 0), 0.72).reparent(thing, false)
	else:
		var foot: Node3D = w.things.get_node("Cage/CageFoot").duplicate(); add_child(foot); foot.scale = Vector3.ONE * 0.52; w.solid(position, Vector3(0.75, 0.5, 0.7)); thing = w.things.get_node(d.kind.capitalize()).duplicate(); thing.scale = Vector3.ONE * 1.35
	add_child(thing); light = w.lamp(position + Vector3(0, 1.3, 0.4), Color("#ffb45e"), 5.0, 0.95)
func _process(dt: float) -> void:
	if not light or not w.me: return
	var p := w.me.global_position; var l := Vector2(p.x - position.x, p.z - position.z).length(); if l > 22.0: return
	t += dt; call_t -= dt
	if thing: thing.position.y = (1.02 if d.kind != "flame" else 0.75) + 0.07 * sin(t * 2.3); thing.rotation.y = 0.55 * sin(t * 0.9)
	if bird:
		hop -= dt; if hop < 0.0: hop = randf_range(0.15, 0.9); bird.mesh = Crow.frames[[0, 0, 1, 2, 4][randi() % 5]]; bird.set_meta("face", 1.0 if randf() < 0.5 else -1.0)
		bird.global_basis = get_viewport().get_camera_3d().global_basis * Basis.from_scale(Vector3(bird.get_meta("face", 1.0), 1, 1) * 1.3)
		if call_t < 0.0 and l < 15.0 and not w.fighting: call_t = randf_range(3.2, 6.0); Sfx.play("caw", -11.0 - 0.5 * l, 0.06); hop = 0.0
	if l < 8.0 and not w.is_done("saw_" + d.id) and not w.hidden(position): w.mark_done("saw_" + d.id)            # what you have seen stays on the map
	if l < (1.75 if bird else 1.15) and w.at_ease() and w.me.mode == Kindler.M.RUN: take()
func take() -> void:
	w.mark_done("found_" + d.id); light.queue_free(); light = null; var n := thing; thing = null
	if bird: n = null; bird.queue_free(); bird = null; w.open_ribs(cage, 0.55); Sfx.play("loosen", -2, 0.05)
	elif n: n.reparent(w)
	w.take(d, n, position)
