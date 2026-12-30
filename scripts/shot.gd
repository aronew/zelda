class_name Shot extends Node3D
## A slow ember. Roll through it, take it on the shield, or slash it back where it came from.
static var ball: SphereMesh; static var shell: SphereMesh; static var hot: StandardMaterial3D; static var cold: StandardMaterial3D; static var ink: StandardMaterial3D
static var turned := 0
var vel := Vector3.ZERO; var life := 5.0; var hostile := true; var dmg := 1; var core := MeshInstance3D.new(); var born := 0.0; var arrow := false

static func fire(at: Vector3, dir: Vector3, speed: float, dmg_ := 1, arrow_ := false) -> Shot:
	var s := Shot.new(); s.vel = dir.normalized() * speed; s.dmg = dmg_; s.arrow = arrow_; Fx.world.add_child(s); s.global_position = Vector3(at.x, 0.62, at.z); return s

func _ready() -> void:
	add_to_group("shots")
	if not ball:
		ball = SphereMesh.new(); ball.radius = 0.15; ball.height = 0.30; ball.radial_segments = 12; ball.rings = 6; shell = SphereMesh.new(); shell.radius = 0.205; shell.height = 0.41; shell.radial_segments = 12; shell.rings = 6
		hot = flat(Color(1.25, 0.50, 0.18)); cold = flat(Color(0.62, 1.15, 1.12)); ink = flat(Color(0.072, 0.066, 0.062)); ink.cull_mode = BaseMaterial3D.CULL_FRONT
	if arrow: life = 1.3; fletch(); return
	core.mesh = ball; core.material_override = hot; core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(core); var o := MeshInstance3D.new(); o.mesh = shell; o.material_override = ink; add_child(o)
func flat(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; return m

## A black shaft with a pale head, long enough to follow with the eye.
func fletch() -> void:
	core.position = Vector3.ZERO; add_child(core); core.visible = false; look_at(global_position + vel, Vector3.UP)
	for q in [[Vector3(0.075, 0.075, 0.98), Vector3(0, 0, 0), ink], [Vector3(0.035, 0.05, 0.86), Vector3(0, 0.02, 0.0), flat(Color("#8b7353"))], [Vector3(0.12, 0.10, 0.20), Vector3(0, 0.01, -0.46), hot], [Vector3(0.19, 0.03, 0.20), Vector3(0, 0.03, 0.42), flat(Color("#1a1a1a"))]]: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[0]; m.mesh = b; m.position = q[1]; m.material_override = q[2]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

func turn(dir: Vector3) -> void:
	hostile = false; turned += 1; life = 3.0; var way := dir
	for b in get_tree().get_nodes_in_group("beasts"):
		var v: Vector3 = b.global_position - global_position; v.y = 0
		if not b.dead and v.length() < 13.0 and dir.dot(v.normalized()) > 0.80: way = v.normalized(); break
	vel = way * (16.0 if arrow else 12.0); core.material_override = cold; if arrow: look_at(global_position + vel, Vector3.UP)
	Sfx.play("block", -9, 0.2); Fx.burst(global_position, Color("#a4ece4"), 8, 6.0, 0.03, way, 50.0, 2.0, 0.2)

func pop() -> void: Fx.burst(global_position, Color("#ff8a4a") if hostile else Color("#a4ece4"), 7, 3.5, 0.035, Vector3.UP, 80.0, 6.0, 0.3); queue_free()

func _physics_process(d: float) -> void:
	life -= d; born += d; if not arrow: scale = Vector3.ONE * minf(1.0, 0.3 + born * 6.0) * (1.0 + 0.07 * sin(born * 22.0))
	var was := global_position; global_position += vel * d
	if life < 0.0: pop(); return
	var q := PhysicsRayQueryParameters3D.create(was, global_position + vel.normalized() * 0.15, 1)
	if get_world_3d().direct_space_state.intersect_ray(q): pop(); return
	if hostile:
		var h: Hero = get_tree().get_first_node_in_group("hero"); var v := h.global_position - global_position; var tall := v.y; v.y = 0
		if v.length() < 0.44 and absf(tall + 0.62) < 0.9:
			match h.take_hit(global_position - vel.normalized(), dmg, 5.0):
				"parried": turn(-vel.normalized())
				"hit", "blocked": pop()
	else:
		for b in get_tree().get_nodes_in_group("beasts"):
			var v: Vector3 = b.global_position - global_position; v.y = 0
			if not b.dead and not b.get("aloft") and v.length() < 0.6 + b.girth: b.take_hit(vel.normalized(), 2, false); Fx.shake(0.2); pop(); return
