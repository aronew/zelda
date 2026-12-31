class_name Bolts extends Node3D
## Every shot in the air. Its are cold, yours are warm, and nothing else in the world is lit like either.
## A shot is a point moving over the floor; the light on the stone under it is where it really is.
const MAX := 320
const ITS := 0.0
const YOURS := 1.0
class Bolt:
	var p := Vector3.ZERO      # on the floor
	var v := Vector3.ZERO
	var h := 0.72              # how high it is drawn
	var r := 0.17
	var life := 3.0
	var age := 0.0
	var kind := ITS
	var seed_ := 0.0
	var seen := false          # already dashed through
	var harm := 1
	var great := false         # goes through whatever it hits
	var hit: Array = []
var all: Array[Bolt] = []
var world: Node3D
var dabs: MultiMesh
var pools: MultiMesh
var fired := 0

func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	dabs = many(q, "res://shaders/bolt.gdshader", 8)
	var f := PlaneMesh.new(); f.size = Vector2(2, 2)
	pools = many(f, "res://shaders/bolt_floor.gdshader", 1)

func many(m: Mesh, shader: String, order: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = MAX; mm.visible_instance_count = 0
	var mat := ShaderMaterial.new(); mat.shader = load(shader); mat.render_priority = order
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(320, 22, 170)); add_child(i)
	return mm

func add(p: Vector3, v: Vector3, kind: float, r := 0.17, life := 3.2, h := 0.72) -> Bolt:
	if all.size() >= MAX: return null
	var b := Bolt.new(); b.p = Vector3(p.x, 0, p.z); b.v = v; b.kind = kind; b.r = r; b.life = life; b.h = h; b.seed_ = randf(); all.append(b); fired += 1
	return b

func tick(d: float) -> void:
	var me: Hunter = world.me; var space := get_world_3d().direct_space_state; var i := 0
	while i < all.size():
		var b := all[i]; b.age += d; b.life -= d; b.h = lerpf(b.h, 0.72, 1.0 - exp(-9.0 * d))
		var was := b.p; b.p += b.v * d; var gone := b.life <= 0.0
		if not gone:
			var q := PhysicsRayQueryParameters3D.create(was + Vector3.UP * 0.7, b.p + Vector3.UP * 0.7 + b.v.normalized() * 0.1, 1)
			var stone := space.intersect_ray(q)
			if not stone.is_empty(): gone = true; pop(b); world.stone_hit(stone.collider, b)
			elif b.kind == ITS: gone = me.meet(b, was)
			else:
				for f: Creature in world.foes:
					if f in b.hit or not f.near(b.p, was, b.r): continue
					f.take(b.harm, b.v.normalized(), b.p + Vector3.UP * b.h); Fx.jolt(b.v, 0.20 if f is Small else 0.12, 4.0, 0.20); if b.great: b.hit.append(f); continue
					gone = true; break
		if gone: all[i] = all[-1]; all.pop_back()
		else: i += 1

func pop(b: Bolt) -> void:
	var c := Color("#ffb45e") if b.kind == YOURS else Color("#8fdcf2")
	Fx.burst(b.p + Vector3.UP * b.h, c, 4, 3.2, 0.028, -b.v.normalized(), 60.0, 5.0, 0.22)

## Every cold light goes out at once, and what is left of it is a leaf.
func scatter() -> void:
	var left := 36
	for b in all:
		if b.kind == ITS: b.life = -1.0; b.v = Vector3.ZERO; if left > 0: left -= 1; Fx.burst(b.p + Vector3.UP * b.h, Color("#7d3b3a"), 2, 2.0, 0.055, Vector3.UP, 80.0, 2.0, 0.9)
func clear() -> void: all.clear()

func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var z := cam.global_basis.z; var n := all.size(); dabs.visible_instance_count = n; pools.visible_instance_count = n
	for i in n:
		var b := all[i]; var x := b.v - z * b.v.dot(z); x = x.normalized(); var grow := minf(1.0, 0.35 + b.age * 8.0); var s := b.r * 1.95 * grow; var long := 1.45 if b.kind == ITS else 2.3
		dabs.set_instance_transform(i, Transform3D(Basis(x * s * long, z.cross(x) * s, z), b.p + Vector3.UP * b.h - x * s * (long - 1.0) * 0.44)); var c := Color(b.seed_, b.kind, b.age, 0); dabs.set_instance_custom_data(i, c)
		var over: float = world.ground(b.p); var g := b.r * (5.4 if b.kind == ITS else 6.5) if over > 0.0 else 0.001
		pools.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(g, 1, g)), Vector3(b.p.x, 0.05, b.p.z))); pools.set_instance_custom_data(i, c)
