class_name Blaze extends Node3D
## What a burning dash leaves behind: a line of fire on the stone, for a second. Whatever lives here and stands in it burns; a heap that is only a heap burns up.
const LIFE := 1.25
const MOST := 48
var spots: Array[Dictionary] = []
var mm := MultiMesh.new()
var light: OmniLight3D
var world: Lowlight
var last := Vector3.INF
var burnt := {}                    # who has already been burnt by this dash

func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(0.74, 1.0); q.center_offset = Vector3(0, 0.43, 0); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q; mm.instance_count = MOST; mm.visible_instance_count = 0
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/wildfire.gdshader"); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(260, 8, 170)); add_child(i)
	light = world.lamp(Vector3.ZERO, Color("#ff9a3c"), 5.5, 0.0); light.shadow_enabled = false
func begin() -> void: last = Vector3.INF; burnt.clear()
func lay(p: Vector3) -> void:
	if last != Vector3.INF and p.distance_to(last) < 0.42: return
	last = p; if world.ground(p) < 0.1 or spots.size() >= MOST: return
	spots.append({"p": p + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.10, 0.10)), "t": 0.0, "big": randf_range(0.75, 1.15)})
func clear() -> void: spots.clear()
func tick(d: float) -> void:
	for s in spots: s.t += d
	spots = spots.filter(func(s: Dictionary) -> bool: return s.t < LIFE)
	if spots.is_empty(): return
	for f: Creature in world.foes.duplicate():
		if burnt.get(f, -9.0) > world.time_ - 0.6: continue
		for s in spots:
			var v: Vector3 = f.global_position - s.p; v.y = 0; if v.length() > f.girth + 0.42: continue
			burnt[f] = world.time_; (f as Small).scorch(v.normalized() if v.length() > 0.05 else Vector3.RIGHT); break
func _process(_d: float) -> void:
	mm.visible_instance_count = spots.size(); var mid := Vector3.ZERO; var sum := 0.0
	for i in spots.size():
		var s := spots[i]; var k := minf(1.0, s.t * 9.0) * (1.0 - smoothstep(0.55, 1.0, s.t / LIFE)); mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.02, s.big * k)), s.p)); mid += s.p * k; sum += k
	light.light_energy = minf(1.5, 0.35 * sum); if sum > 0.0: light.position = mid / sum + Vector3(0, 0.9, 0.3)
