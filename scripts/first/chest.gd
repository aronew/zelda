class_name Chest extends Thing
## A jaw that has bitten down on something and will not let go. It chatters when you are near. One blow, and it gapes.
const GAPE := 1.85
var lid: Node3D
var gape := 0.0
var t := randf() * 6.0
var clack := 0.0

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); girth = 0.62; var n: Node3D = w.things.get_node("Chest").duplicate(); add_child(n); lid = n.find_child("ChestLid", true, false); w.solid(position, Vector3(1.15, 0.9, 0.8))
	if w.is_done("chest_" + d.id): over = true; gape = 1.0; lay_out()
	pose()
func pose() -> void: lid.rotation.x = -GAPE * gape - 0.17 * absf(sin(clack * 31.0)) * minf(1.0, clack * 4.0)
func _process(dt: float) -> void:
	if over or not w.me: return
	var l := w.me.global_position.distance_to(position); if l > 20.0: return
	t -= dt; if t < 0.0: t = randf_range(2.6, 6.0); clack = 0.42; if l < 10.0: Sfx.play("tooth%d" % randi_range(1, 3), -17.0 - l, 0.2)
	if l < 8.0 and not w.is_done("saw_" + d.id) and not w.hidden(position): w.mark_done("saw_" + d.id)
	if clack > 0.0: clack = maxf(0.0, clack - dt); pose()
func struck(dir: Vector3, _great: bool) -> void:
	over = true; clack = 0.0; w.mark_done("chest_" + d.id); Sfx.play("lid", 1, 0.05); Fx.hitstop(70); Fx.shake(0.32); Fx.kick(dir, 0.14); Fx.strike(position + Vector3.UP * 0.6, dir, 1.1, Color("#ffe2ad"), 0.15); Fx.dust(position, 9, 2.6)
	var tw := create_tween(); tw.tween_method(func(k: float) -> void: gape = k; pose(), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	w.teeth.burst(position + Vector3.UP * 0.55, w.share_of(int(d["in"].get("teeth", 0)))); lay_out()
## What was in it, apart from teeth, hangs over it until you take it.
func lay_out() -> void:
	var what: Dictionary = d["in"]; if not what.has("patch") and not what.has("lining") or w.is_done("found_" + d.id): return
	var f := Find.new(); w.add_child(f); f.setup(w, {"id": d.id, "kind": "patch" if what.has("patch") else "lining", "what": what.get("patch", ""), "at": [position.x, position.z], "chest": true}); w.finds.append(f)
