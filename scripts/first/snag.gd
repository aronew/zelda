class_name Snag extends Thing
## A dead tree that leans out over a drop. Two blows and it lies across, for good.
const LEAN := 1.18
var tree: Node3D
var body: StaticBody3D
var cuts := 0
var lean := LEAN

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); girth = 0.6; tree = w.things.get_node("Snag").duplicate(); add_child(tree); var v := w.flat(d.to) - position; rotation.y = atan2(v.x, v.z)
	if w.is_done("felled_" + d.id): over = true; lean = 0.0; bridge()
	else: body = w.solid(position, Vector3(0.95, 2.2, 0.95))
	pose()
func pose() -> void: tree.rotation.x = -lean
func bridge() -> void: var a := position; var b := w.flat(d.to); w.decks.append([Vector2(a.x, a.z), Vector2(b.x, b.z), 0.95])
func struck(dir: Vector3, great: bool) -> void:
	Fx.strike(position + Vector3.UP * 0.9, dir, 1.0, Color("#ffe2ad"), 0.14); Fx.hitstop(55); Fx.shake(0.25); Fx.burst(position + Vector3.UP * 0.9, Color("#6b5a44"), 10, 4.6, 0.09, (Vector3.UP - dir * 0.6).normalized(), 50.0, 11.0, 0.7); Sfx.play("wknock", -2, 0.1)
	if d.has("after") and not w.is_done(d.after): w.hud.tell("Not while he is up.", 1.6); return
	cuts += 2 if great else 1; Sfx.play("groan", -5, 0.06); get_tree().call_group("birds", "scare", position, 9.0)
	if cuts >= 2: fell_it(); return
	var tw := create_tween(); tw.tween_method(func(a: float) -> void: lean = a; pose(), LEAN, LEAN - 0.16, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
func fell_it() -> void:
	over = true; w.mark_done("felled_" + d.id); Sfx.play("felling", 2, 0.02); body.collision_layer = 0; body.queue_free(); var far := w.flat(d.to); w.me.shove = (w.me.global_position - position).normalized() * 4.0
	var tw := create_tween(); tw.tween_method(func(a: float) -> void: lean = a; pose(), lean, 0.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: bridge(); Fx.shake(0.95); Fx.hitstop(60); Sfx.play("crash", 1, 0.03); Fx.dust(far, 24, 5.0); Fx.dust(position, 12, 3.4); Fx.burst(far + Vector3.UP * 0.4, Color("#6b5a44"), 22, 6.5, 0.10, Vector3.UP, 75.0, 11.0, 0.9); Air.shock(far, 1.2); get_tree().call_group("litter", "gust", far, 4.0, 5.0))
	tw.tween_method(func(a: float) -> void: lean = a; pose(), 0.045, 0.0, 0.22)
