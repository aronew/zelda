class_name Bloom extends StaticBody3D
## A rooted thing that opens and spits a fan of embers. It keeps watch over the bridges.
signal slain
var hp := 3; var dead := false; var girth := 0.1; var home := Vector3.ZERO; var t := 1.0; var open := 0.0; var want := 0.0; var flash := 0.0; var fired := false; var reach := 9.0
var model: Node3D; var petals: Array[Node3D] = []; var head: Node3D; var mats: Array[ShaderMaterial]; var hero: Hero; var facing := Vector3(0, 0, 1)

func setup(m: Node3D) -> void: model = m; add_child(m); m.visible = true; m.position = Vector3.ZERO
func _ready() -> void:
	add_to_group("beasts"); home = global_position; collision_layer = 4; collision_mask = 0; t = randf_range(0.6, 1.6); head = model.find_child("BloomHead", true, false)
	for k in 7: petals.append(model.find_child("Petal%d" % k, true, false))
	mats = Fx.own_materials(model, 0.6); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.3; s.height = 1.4; c.shape = s; c.position.y = 0.7; add_child(c)

func _physics_process(d: float) -> void:
	if not hero: hero = get_tree().get_first_node_in_group("hero")
	if dead: return
	var v := hero.global_position - global_position; v.y = 0; t -= d
	facing = Fx.turn(facing, v, 1.0 - exp(-5.0 * d))
	if v.length() > reach or hero.hp <= 0 or hero.frozen: want = 0.0; t = maxf(t, 0.7); fired = false; return
	if t < 0.55 and not fired: want = 1.0
	if t < 0.0 and not fired:
		fired = true; Sfx.play("spit", -5, 0.12); model.scale = Vector3(1.25, 0.75, 1.25)
		for a in [-0.30, 0.0, 0.30]: Shot.fire(global_position + facing * 0.5, facing.rotated(Vector3.UP, a), 5.0)
	if t < -0.35: want = 0.0; fired = false; t = 1.9

func take_hit(dir: Vector3, dmg: int, heavy: bool) -> void:
	hp -= dmg; flash = 1.0; model.scale = Vector3(1.3, 0.7, 1.3); Sfx.play("wet", -5, 0.1); Fx.blood.hit(global_position + Vector3.UP * 0.7, dir, 1.0 if heavy or hp <= 0 else 0.4); get_tree().call_group("litter", "gust", global_position, 1.6, 3.0)
	if hp > 0: Sfx.play("hit"); t = maxf(t, 0.7); return
	dead = true; collision_layer = 0; Sfx.play("kill", -3); Fx.hitstop(110); Fx.shake(0.4); Air.shock(global_position); Fx.burst(global_position + Vector3.UP * 0.7, Color("#a53c3f"), 22, 6.0, 0.07, Vector3.UP, 80.0, 7.0, 0.7); slain.emit()
	var w := create_tween(); w.tween_property(model, "scale", Vector3(1.4, 0.02, 1.4), 0.18); w.tween_callback(queue_free)

func _process(d: float) -> void:
	open = lerpf(open, want, 1.0 - exp(-11.0 * d)); flash = maxf(0.0, flash - d * 7.0); var now := Air.t + home.x
	for i in petals.size(): var p := petals[i]; p.rotation = Vector3(0, p.rotation.y, 0); p.basis = Basis(Vector3.UP, TAU * i / 7.0) * Basis(Vector3.RIGHT, lerpf(-0.10, 0.95, open) + 0.05 * sin(now * 2.0 + i))
	head.rotation = Vector3(0.45 * facing.z * open + 0.08 * sin(now * 1.7), 0, -0.45 * facing.x * open + 0.08 * sin(now * 1.3) - Air.at(global_position) * 0.25)
	if not dead: model.scale = model.scale.lerp(Vector3.ONE * (1.0 + 0.12 * want * absf(sin(now * 18.0)) * 0.6), 1.0 - exp(-12.0 * d))
	for m in mats: m.set_shader_parameter("flash", flash); m.set_shader_parameter("power", 0.35 + 2.0 * open)
