class_name Cage extends Thing
## Somebody has put a raven into a cage of branches, and it shouts. One blow, and it is out, and it does not forget who did that.
const HIGH := 0.98                 # where it stands
var ribs: Node3D
var bird: MeshInstance3D
var light: OmniLight3D
var t := 0.0
var call_t := 1.0
var hop := 0.0
var face := 1.0

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); girth = 0.80; ribs = w.things.get_node("Cage").duplicate(); add_child(ribs); ribs.scale = Vector3(1.22, 1.06, 1.22)
	for i in 8: var r: Node3D = ribs.get_node("Rib%d" % i); r.position = r.position.rotated(Vector3.UP, PI / 8); r.basis = Basis(Vector3.UP, PI / 8) * r.basis          # so that you look in between two of them
	w.solid(position, Vector3(1.6, 1.3, 1.4))
	if w.is_done("found_raven"): over = true; open_ribs(0.0); return
	bird = MeshInstance3D.new(); add_child(bird); bird.position = Vector3(0, HIGH, 0.34); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ink_bit.gdshader"); bird.material_override = m; if Crow.frames.is_empty(): Crow.frames = Crow.draw_frames()
	bird.mesh = Crow.frames[0]; light = w.lamp(position + Vector3(0, 1.5, 0.9), Color("#ffe0ae"), 6.4, 1.25)
func _process(dt: float) -> void:
	if over or not w.me: return
	var p := w.me.global_position; var l := away(p); light.visible = l < 24.0; if l > 26.0: return
	t += dt; call_t -= dt; hop -= dt
	if hop < 0.0:                                            # it cannot keep still, and it never takes its eyes off you
		hop = randf_range(0.15, 0.9); bird.mesh = Crow.frames[[0, 0, 1, 2, 4][randi() % 5]]; if l < 14.0 or randf() < 0.5: face = signf(p.x - position.x + 0.01) if l < 14.0 else -face
	var near_ := l < 6.0; bird.position = Vector3(0, HIGH + (0.09 * absf(sin(t * 9.0)) if near_ else 0.0), 0.34); bird.global_basis = get_viewport().get_camera_3d().global_basis * Basis.from_scale(Vector3(face, 1, 1) * 1.62)
	if call_t < 0.0 and l < 17.0 and not w.fighting:
		call_t = randf_range(2.4, 4.0) if near_ else randf_range(4.0, 7.0); Sfx.play("caw", -9.0 - 0.55 * l, 0.06); hop = 0.0; if near_ and w.at_ease() and not w.hud.talk.on(): w.hud.talk.say(bird, [["Kraa!"], ["Kraa! Kraa!"], ["KRAAA!"]][randi() % 3], true, 0.45, 1.5)
	if l < 8.0 and not w.is_done("saw_raven") and not w.hidden(position): w.mark_done("saw_raven")
func struck(dir: Vector3, _great: bool) -> void:
	over = true; w.mark_done("found_raven"); Sfx.play("loosen", 0, 0.05); Sfx.play("lid", -4, 0.05); Fx.hitstop(70); Fx.shake(0.30); Fx.kick(dir, 0.14); Fx.strike(position + Vector3.UP * 0.8, dir, 1.1, Color("#ffe2ad"), 0.15); Fx.dust(position, 9, 2.6); open_ribs(0.55)
	light.queue_free(); light = null; bird.queue_free(); bird = null; w.freed(position + Vector3.UP * 0.8)
func open_ribs(time: float) -> void:
	for i in 8:
		var r: Node3D = ribs.get_node("Rib%d" % i); var out := Vector3(r.position.x, 0, r.position.z).normalized(); var ax := Vector3.UP.cross(out); var was := r.basis; var how := func(a: float) -> void: r.basis = Basis(ax, a) * was
		if time <= 0.0: how.call(1.75 + 0.1 * (i % 3)); continue
		var tw := create_tween(); tw.tween_interval(0.05 + 0.05 * ((i * 3) % 8)); tw.tween_method(how, 0.0, 1.75 + 0.1 * (i % 3), time).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
