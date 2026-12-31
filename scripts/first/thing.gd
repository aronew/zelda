class_name Thing extends Node3D
## Something in the world that is not alive and answers the sword all the same: a jaw, a grindstone, a dead tree, a loose wall.
var w: Lowlight
var d: Dictionary
var girth := 0.6
var over := false                  # it has nothing more to give
func away(p: Vector3) -> float: return Vector2(p.x - position.x, p.z - position.z).length() - girth
func struck(_dir: Vector3, _great: bool) -> void: pass
func hit_by(_dir: Vector3) -> void: pass                  # a body that was thrown
