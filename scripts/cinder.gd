class_name Cinder extends MeshInstance3D
## A bit of fire that got out. It hops, thinks for a moment, and comes to your lantern.
static var bit: BoxMesh
var vel := Vector3.ZERO; var t := 0.0; var wait := 0.0; var hero: Hero
func start(at: Vector3) -> void:
	if not bit: bit = BoxMesh.new(); bit.size = Vector3(0.075, 0.075, 0.075); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.25, 0.62, 0.22); bit.material = m
	mesh = bit; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; global_position = at; rotation = Vector3(randf(), randf(), randf()) * TAU; var a := randf() * TAU; vel = Vector3(cos(a) * randf_range(1.0, 3.4), randf_range(3.0, 5.0), sin(a) * randf_range(1.0, 3.4)); wait = randf_range(0.42, 0.75); hero = get_tree().get_first_node_in_group("hero")
func _physics_process(d: float) -> void:
	t += d; rotation += Vector3(3, 5, 2) * d; scale = Vector3.ONE * (1.0 + 0.25 * sin(t * 17.0))
	if t < wait:
		vel.y -= 14.0 * d; vel.x *= 0.96; vel.z *= 0.96
		if global_position.y < 0.08 and vel.y < 0.0: vel.y *= -0.45
	else:
		var v := hero.global_position + Vector3.UP * 0.7 - global_position; vel = vel.lerp(v.normalized() * (7.0 + (t - wait) * 18.0), 1.0 - exp(-(9.0 + (t - wait) * 40.0) * d))        # turns ever harder, so it cannot circle you
		if v.length() < maxf(0.4, vel.length() * d * 1.5) or t > 4.0: Game.cinders += 1; Sfx.play("cinder", -15, 0.18); queue_free(); return
	global_position += vel * d
