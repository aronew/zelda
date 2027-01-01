class_name Grave extends Thing
## Yours. One name on the stone and five dates, four of them struck out. The first time you come up here you have to break your way through.
const DATES := ["III . XI", "IX . II", "VI . XXX", "XI . V", "I . XIX"]
var mound: Node3D
var pit: Node3D
var hand: Node3D
var fingers: Array[Node3D] = []
var bird: Crow
var bird_home := Vector3.ZERO
var told := false

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); girth = 0.9; var parts: Node3D = load("res://assets/models/grave.glb").instantiate(); var folk: Node3D = load("res://assets/models/hell_folk.glb").instantiate()
	var stone: Node3D = parts.get_node("Headstone"); mound = parts.get_node("Mound"); pit = parts.get_node("Pit"); hand = folk.get_node("Hand")
	for n: Node3D in [stone, mound, pit, hand]: Folk.loose(n); add_child(n); n.transform = Transform3D()
	stone.position = Vector3(0, 0, -2.25); for k in 5: fingers.append(hand.find_child("HandFinger%d" % k, true, false))
	parts.free(); folk.free(); hand.visible = false; hand.position = Vector3(0.12, 0, 0.35); w.solid(position + stone.position, Vector3(2.0, 2.4, 0.9)); w.solid(position + Vector3(0, 0, 0.05), Vector3(2.0, 0.8, 3.1)); open(w.is_done("climbed")); letters(stone)
func open(yes: bool) -> void: mound.visible = not yes; pit.visible = yes
## Scratched into the face of the stone: it leans back a little, and so do they.
func letters(on: Node3D) -> void:
	for i in 5:
		var l := Label3D.new(); l.text = DATES[i]; l.font = load("res://assets/fonts/title.woff2"); l.font_size = 64; l.pixel_size = 0.0034; l.modulate = Color("#1a161c") if i < 4 else Color("#0d0b0e"); l.outline_size = 0; l.double_sided = false; l.shaded = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; on.add_child(l); at_face(l, 0.0, 1.10 - 0.205 * i)
		if i == 4: continue
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.86, 0.030, 0.004); m.mesh = b; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color("#7c1f1b"); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; on.add_child(m); at_face(m, 0.0, 1.10 - 0.205 * i); m.rotate_object_local(Vector3.BACK, [0.07, -0.05, 0.03, -0.08][i])
func at_face(n: Node3D, x: float, h: float) -> void: var b := Basis(Vector3.UP, 0.03) * Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, -0.025); n.transform = Transform3D(b, Vector3(0, 0.50, -0.04) + b * Vector3(x, h, 0.186))
func struck(dir: Vector3, _great: bool) -> void: Fx.hitstop(40); Fx.shake(0.10); Fx.strike(w.me.global_position + dir * 1.2 + Vector3.UP * 0.8, dir, 0.8); Sfx.play("clank", -8, 0.1)
## A moment before you: earth that will not lie still.
func stir(k: float) -> void: Sfx.play("dig", -13 + 9 * k, 0.08); Fx.shake(0.10 + 0.22 * k); throw(int(4 + 9 * k), 2.2 + 2.0 * k); mound.create_tween().tween_property(mound, "scale", Vector3(1.0 + 0.05 * k, 1.0 + 0.40 * k, 1.0 + 0.03 * k), 0.22).set_trans(Tween.TRANS_BACK)
func throw(n: int, v: float) -> void: Fx.burst(position + Vector3(0, 0.35, 0.3), Color("#54434a"), n, v, 0.09, Vector3.UP, 55.0, 9.0, 0.9); Fx.dust(position + Vector3(0, 0.2, 0.4), n, v * 0.7)
func curl(k: float) -> void: for i in fingers.size(): if fingers[i]: fingers[i].rotation.x = k * (1.15 if i < 4 else 0.6)

## Out. Black at first, and somebody is digging. Then your grave, a raven on the stone, and nothing happens for a breath or two. Then the earth moves.
func rise() -> void:
	var me := w.me; var from := position + Vector3(0, 0, 2.35); w.put_me(from, Vector3(0, 0, 1)); me.frozen = true; me.model.visible = false; me.guard = 9.0; open(false); mound.scale = Vector3.ONE; hand.visible = false; w.where = "seats"
	w.look = position + Vector3(0, 0, -0.1); w.look_dist = 14.6; w.dist = 14.6; w.focus = w.look; w.showing = true; w.hud.fade.color.a = 1.0; bird = perch()
	for k in 4: Sfx.play("dig", -17 + 3 * k, 0.10); await w.soon(0.78 - 0.07 * k)
	w.hud.fade_to(0.0, 2.2); await w.soon(3.0); stir(0.2); await w.soon(1.0); stir(0.5); await w.soon(0.75); stir(0.9); await w.soon(0.55)
	# a hand
	hand.visible = true; hand.position.y = -0.75; curl(0.9); Sfx.play("soil", -4, 0.05); Fx.shake(0.45); throw(16, 4.4); var tw := hand.create_tween(); tw.tween_property(hand, "position:y", 0.58, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); if bird: bird.home = bird_home; bird.scare(bird.position, 1.0)
	tw.parallel().tween_method(curl, 0.9, -0.15, 0.30).set_delay(0.10); tw.tween_interval(0.55); tw.tween_method(curl, -0.15, 0.75, 0.22); tw.parallel().tween_property(hand, "rotation", Vector3(0.75, 0, 0), 0.24); await w.soon(1.55)
	# and the rest of you
	Sfx.play("soil", 1, 0.03); Sfx.play("rubble", -5, 0.03); Fx.shake(0.95); Fx.hitstop(70); throw(38, 7.0); throw(24, 4.0); Air.shock(position, 0.9); get_tree().call_group("litter", "gust", position, 4.0, 5.0); get_tree().call_group("birds", "scare", position, 16.0); hand.visible = false; open(true)
	me.model.visible = true; me.go_(Hunter.M.DOWN); me.velocity = Vector3(0, 0, 1.4); await w.soon(1.7); Fx.dust(me.global_position, 6, 1.4); me.stand_up(me.global_position); me.frozen = true; me.facing = Vector3(0, 0, 1); await w.soon(0.9)
	w.showing = false; w.look = Vector3.INF; me.frozen = false; me.guard = 1.0; w.hud.place_name("The Graveyard", 3.4); await w.soon(9.0); if w.where == "seats": w.where = ""          # and which part of it
## Somebody was sitting on your stone: the nearest raven there is.
func perch() -> Crow:
	var all := get_tree().get_nodes_in_group("birds").filter(func(b: Node) -> bool: return b is Crow); if all.is_empty(): return null
	all.sort_custom(func(a: Crow, b: Crow) -> bool: return a.home.distance_to(position) < b.home.distance_to(position)); var o: Crow = all[0]; bird_home = o.home; o.act = "sit"; o.visible = true; o.home = position + Vector3(0.02, 2.86, -2.66); o.position = o.home; o.face = 1.0; o.show_frame(0); return o
func _process(_dt: float) -> void:
	if told or not w or not w.me or not w.at_ease() or not w.is_done("climbed") or w.me.global_position.distance_to(position + Vector3(0, 0, -0.6)) > 3.1 or w.hud.talk.on(): return
	told = true; if not w.is_done("read_grave"): w.mark_done("read_grave"); w.hud.tell("Your name, and five dates. Four are struck out.", 4.6)
