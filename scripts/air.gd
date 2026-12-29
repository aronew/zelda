extends Node
## The wind. One gust crosses the whole room from left to right, and everything loose answers it.
## Shaders read the same values through air.gdshaderinc.
const DIR := Vector3(0.940, 0, 0.341)
const WIDTH := 3.4
var t := 0.0
var front := 99.0
var strength := 0.0
var wait := 3.0
var cloud := 0.0
var ring := Vector4(0, 0, 9, 0)
var on := true
var count := 0
var world: Node3D
var middle := Vector3.ZERO      # where the camera looks; gusts start to the left of it
var _streak := preload("res://shaders/streak.gdshader")

func reset(w: Node3D) -> void: world = w; wait = 2.5; front = 99.0; strength = 0.0; ring = Vector4(0, 0, 9, 0)

## 0 calm .. about 1 in the middle of a gust. Keep in step with gust_at() in air.gdshaderinc.
func at(p: Vector3) -> float:
	var d := (front - (p.x * DIR.x + p.z * DIR.z)) / WIDTH
	return strength * smoothstep(-0.25, 0.35, d) * (1.0 - smoothstep(0.6, 2.2, d))

func gust(power := 1.0) -> void:
	front = middle.dot(DIR) - 13.0; strength = power; count += 1; Sfx.play("gust", lerpf(-15.0, -7.0, power), 0.12)
	for i in roundi(5 * power): get_tree().create_timer(randf_range(0.1, 1.7), false).timeout.connect(streak)

func shock(p: Vector3, power := 1.0) -> void: ring = Vector4(p.x, p.z, 0.0, power); get_tree().call_group("litter", "gust", p, 3.2, 3.4); get_tree().call_group("birds", "scare", p, 99.0)

func _process(d: float) -> void:
	t += d
	if on:
		cloud = move_toward(cloud, 1.0, d * 0.2); wait -= d; front += d * 8.5
		if wait < 0.0: gust(randf_range(0.55, 1.0)); wait = randf_range(6.5, 11.0)
	else: strength = 0.0; cloud = 0.0
	ring.z += d
	RenderingServer.global_shader_parameter_set("air_t", t); RenderingServer.global_shader_parameter_set("air_gust", Vector4(front, WIDTH, strength, cloud)); RenderingServer.global_shader_parameter_set("air_ring", ring)

## A drawn line of wind that rides with the gust; some of them curl.
func streak() -> void:
	if not is_instance_valid(world): return
	var side := Vector3(-DIR.z, 0, DIR.x); var o := DIR * (front - randf_range(0.0, 3.0)) + side * middle.dot(side) + Vector3(-DIR.z, 0, DIR.x) * randf_range(-5.5, 4.5) + Vector3.UP * randf_range(0.5, 1.9)
	var l := randf_range(3.0, 5.5); var curl := randf() < 0.45; var pts: Array[Vector3] = []; var n := 40; var ph := randf() * TAU
	for i in n + 1:
		var u := float(i) / n; var p := o + DIR * l * u + Vector3.UP * sin(u * 4.0 + ph) * 0.16
		if curl and u > 0.55: var a := (u - 0.55) / 0.45 * TAU; p += Vector3.UP * (1.0 - cos(a)) * 0.24 - DIR * sin(a) * 0.34
		pts.append(p)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var z := world.get_viewport().get_camera_3d().global_basis.z
	for i in n + 1:
		var s := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).cross(z).normalized() * 0.016
		for k in 2: st.set_uv(Vector2(float(i) / n, k)); st.add_vertex(pts[i] + s * (k * 2 - 1))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mat := ShaderMaterial.new(); mat.shader = _streak; mat.set_shader_parameter("life", 0.0); m.material_override = mat; world.add_child(m)
	var w := m.create_tween(); w.tween_method(func(v): mat.set_shader_parameter("life", v), 0.0, 1.0, randf_range(0.7, 1.0)); w.tween_callback(m.queue_free)
