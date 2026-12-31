class_name Creature extends CharacterBody3D
## What every dark creature has in common: it can be struck, cut, bumped into and looked at.
var hp := 1.0
var dead := false
var asleep := true
var girth := 0.5
var world: Node3D
func tick(_d: float) -> void: pass
func stands() -> bool: return not dead                    # something that flies along the ground can meet it
func shows() -> bool: return stands()                     # a hand would aim at it
func can_be_struck() -> bool: return stands()             # a sword finds more than an eye does: it also goes into a heap of leaves
func here() -> bool: return not dead and not asleep       # and in the red hour nothing is out of reach
func doing() -> String: return "touch"
func take(_n: int, _dir: Vector3, _at: Vector3) -> void: pass                       # a shot
func blow(_dir: Vector3, _on: Vector3, _n: float, _great: bool) -> bool: return false        # the sword, from dir; if it flies it flies on. True when it does
func cut(_dir: Vector3, _n: int) -> void: pass            # the long cut
func hour(dir: Vector3, n: int) -> void: cut(dir, 15 * n)          # what the red hour left on it, all at once
func bumped(_dir: Vector3, _sharp := false) -> void: pass          # you dashed right through it
func near(p: Vector3, was: Vector3, r: float) -> bool:
	if not stands(): return false
	var c := Geometry3D.get_closest_point_to_segment(global_position, was, p); return Vector2(global_position.x - c.x, global_position.z - c.z).length() < girth + r
