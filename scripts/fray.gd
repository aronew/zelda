class_name Fray
## How a crowd fights. Every foe keeps its own clock and its own tricks; this only decides who may strike now, so that a crowd presses you without landing on you in one breath.
static var busy := {}       # who is striking, and until when
static var last := -9.0

static func now() -> float: return Engine.get_physics_frames() / 60.0
static func reset() -> void: busy.clear(); last = now() - 9.0
static func up(b: Variant) -> bool: return is_instance_valid(b) and not b.dead and not b.get("asleep")
static func near(at: Vector3, r: float) -> Array: return Fx.get_tree().get_nodes_in_group("beasts").filter(func(b): return up(b) and b.global_position.distance_to(at) < r)

## One strikes alone, two when there are a few of them, three out of a real crowd, never in the same moment and never from off the screen.
static func may(b: Node3D, time := 1.1) -> bool:
	for k in busy.keys(): if not up(k) or busy[k] < now(): busy.erase(k)
	var n := near(b.global_position, 12.0).size(); var v := b.global_position - Air.middle
	if absf(v.x) > 9.4 or v.z < -7.4 or v.z > 5.2 or busy.has(b) or busy.size() >= (1 if n < 2 else 2 if n < 4 else 3) or now() - last < (0.34 if n < 4 else 0.24): return false
	busy[b] = now() + time; last = now(); return true
static func done(b: Node3D) -> void: busy.erase(b)
## You were just hit: a moment to find your feet.
static func breather(s: float) -> void: last = maxf(last, now() + s)

## Keeps them from standing in each other, which also spreads them round you.
static func room(b: Node3D, r := 1.7) -> Vector3:
	var out := Vector3.ZERO
	for o in Fx.get_tree().get_nodes_in_group("beasts"):
		if o == b or o.dead: continue
		var v: Vector3 = b.global_position - o.global_position; v.y = 0; var l := v.length()
		if l < r and l > 0.01: out += v / l * (1.0 - l / r)
	return out

## A body thrown hard enough takes others with it. Returns true when it struck one.
static func plough(b: Node3D, way: Vector3, hit: Dictionary) -> bool:
	var got := false
	for o in Fx.get_tree().get_nodes_in_group("beasts"):
		if o == b or hit.has(o) or o.dead or o.get("aloft"): continue
		var v: Vector3 = o.global_position - b.global_position; v.y = 0
		if v.length() < 0.95 + o.girth and way.dot(v) > 0.0:
			hit[o] = true; got = true; Fx.strike(o.global_position + Vector3.UP * 0.6, way, 1.0); Fx.shake(0.25); Sfx.play("block", -8, 0.2); o.take_hit(way, 2, true)
			if Game.has("weight"): burst(b.global_position, 1.9, 3)
	return got

## Fire all around a spot: it hurts them, not you.
static func burst(at: Vector3, r: float, n: int) -> void:
	Fx.blast(at, r); Sfx.play("burst", -7, 0.12); Fx.shake(0.4); Air.shock(at, 1.0); Fx.burst(at + Vector3.UP * 0.4, Color("#ff9a3c"), 22, 8.0, 0.06, Vector3.UP, 85.0, 8.0, 0.5); Fx.get_tree().call_group("cuttable", "cut", at, Vector3.FORWARD, r, true)
	for s in Fx.get_tree().get_nodes_in_group("shots"): if s.hostile and s.global_position.distance_to(at) < r + 0.6: s.pop()
	for o in Fx.get_tree().get_nodes_in_group("beasts"):
		var v: Vector3 = o.global_position - at; v.y = 0
		if not o.dead and not o.get("aloft") and v.length() < r + o.girth: o.take_hit(v.normalized() if v.length() > 0.05 else Vector3.BACK, n, true)

## What a fallen foe leaves: cinders, that fly to whoever carries the lantern.
static func spill(at: Vector3, n: int) -> void:
	for i in n: var c := Cinder.new(); Fx.world.add_child(c); c.start(at + Vector3.UP * 0.5)
