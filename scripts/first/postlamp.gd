class_name Postlamp extends Node3D
## A lamp on a crooked post. Somebody still sees to these, so that you know where people are.
var w: Lowlight
var way := 1.0                     # to which side the lantern hangs
var box: Node3D
var light: OmniLight3D
var t := randf() * 9.0
static var props: Node3D

static func thing(n: String) -> Node3D:
	if not props: props = load("res://assets/models/props.glb").instantiate()
	return props.get_node(n).duplicate()

func setup(w_: Lowlight, d: Dictionary) -> void:
	w = w_; position = w.flat(d.at); var n := thing("Waylamp"); add_child(n); w.solid(position, Vector3(0.44, 2, 0.44)); way = d.get("way", 1.0); n.scale.x = way
	box = n.get_node("LampBox"); box.get_node("LampGlow").visible = true; box.get_node("LampDark").visible = false; light = w.lamp(position + Vector3(0.42 * way, 1.5, 0.35), Color("#ffb04a"), 6.2, 0.85)
func _process(dt: float) -> void:
	var far := w.hero.global_position.distance_to(position); light.visible = far < 26.0; if far > 24.0: return
	t += dt; box.rotation.z = 0.05 * sin(t * 1.9) + 0.30 * Air.at(position); box.rotation.x = 0.04 * sin(t * 1.3); light.omni_range = 6.2 + 0.16 * sin(t * 11.0) + 0.10 * sin(t * 27.0)
