class_name Creature extends CharacterBody3D
## What every dark creature has in common: it can be shot, cut, bumped into and looked at.
var hp := 1.0
var dead := false
var asleep := true
var girth := 0.5
var world: Node3D
func tick(_d: float) -> void: pass
func stands() -> bool: return not dead                    # a shot can hit it
func shows() -> bool: return stands()                     # a hand would aim at it
func doing() -> String: return "touch"
func take(_n: int, _dir: Vector3, _at: Vector3) -> void: pass
func cut(_dir: Vector3, _n: int) -> void: pass
func bumped(_dir: Vector3) -> void: pass                  # you dashed right through it
func near(p: Vector3, was: Vector3, r: float) -> bool:
	if not stands(): return false
	var c := Geometry3D.get_closest_point_to_segment(global_position, was, p); return Vector2(global_position.x - c.x, global_position.z - c.z).length() < girth + r
