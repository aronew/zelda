class_name Thorns extends Node3D
## A wall of thorns across a way, thicker than a sword can deal with. Sparks only make it hiss. A burning dash goes straight through, and then there is no wall any more.
static var HALF := 4.9                 # it reaches out over the drop on both sides, so that nobody leaps round it
var w: Lowlight
var d: Dictionary
var wall: Node3D
var body: StaticBody3D
var gone := false
var hiss := 0.0
var glint: CPUParticles3D

func setup(w_: Lowlight, d_: Dictionary) -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--half="): HALF = float(a.substr(7))
	w = w_; d = d_; position = w.flat(d.at); if w.is_done("burnt_" + d.id): gone = true; return
	wall = w.things.get_node("WallX" if d.way == "x" else "WallZ").duplicate(); add_child(wall); body = w.solid(position, Vector3(0.9, 3.0, HALF * 2.0) if d.way == "x" else Vector3(HALF * 2.0, 3.0, 0.9)); body.set_meta("thorns", self)
## How far it is from p to the thorns.
func away(p: Vector3) -> float:
	var q := Vector2(p.x - position.x, p.z - position.z).abs(); if d.way == "x": q = Vector2(q.y, q.x)
	return Vector2(maxf(0.0, q.x - HALF), maxf(0.0, q.y - 0.45)).length()
func struck(p: Vector3) -> void:
	if hiss > 0.0: return
	hiss = 0.12; Sfx.play("snuff", -8, 0.12); Fx.burst(p + Vector3.UP * 0.7, Color("#5c5a52"), 5, 1.6, 0.05, Vector3.UP, 50.0, -1.5, 0.6)
func catch_fire(from: Vector3) -> void:
	if gone: return
	gone = true; w.mark_done("burnt_" + d.id); body.collision_layer = 0; body.queue_free(); Sfx.play("roar", 0, 0.05); Sfx.play("burn", 0, 0.05); Fx.shake(0.55); Fx.hitstop(60); Air.gust(0.8); var along := Vector3(0, 0, 1) if d.way == "x" else Vector3(1, 0, 0)
	get_tree().call_group("birds", "scare", position, 9.0); var l := w.lamp(position + Vector3(0, 1.6, 0.5), Color("#ff9a3c"), 9.0, 0.0); var tl := l.create_tween(); tl.tween_property(l, "light_energy", 2.6, 0.25); tl.tween_interval(0.9); tl.tween_property(l, "light_energy", 0.0, 1.0); tl.tween_callback(l.queue_free)
	for i in 24:                       # the fire runs along it from where you went in: rooted in the thorns, tall ones over the top, small ones between
		var tall := i % 3 == 0; var over_ := position.y + (randf_range(0.7, 1.05) if tall else randf_range(0.25, 0.85)); var p := position + along * (lerpf(-HALF, HALF, (i + randf()) / 24.0)) + Vector3(-along.z, 0, along.x).abs() * (randf_range(-0.2, 0.1) if tall else randf_range(0.1, 0.34)); p.y = over_
		var late := 0.05 * p.distance_to(from); var big := randf_range(2.1, 3.1) if tall else randf_range(0.9, 1.6); var f := w.flame(p, 1.0); (f.material_override as ShaderMaterial).shader = load("res://shaders/wildfire.gdshader"); f.scale = Vector3.ONE * 0.01
		var tw := f.create_tween(); tw.tween_interval(late); tw.tween_property(f, "scale", Vector3(0.85, randf_range(0.95, 1.35), 0.85) * big, 0.16).set_ease(Tween.EASE_OUT); tw.tween_interval(randf_range(0.6, 1.0) if tall else randf_range(0.4, 0.9)); tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.55).set_ease(Tween.EASE_IN); tw.tween_callback(f.queue_free)
		var ty := f.create_tween(); ty.tween_interval(0.45); ty.tween_property(f, "position:y", minf(p.y, 0.05 + randf_range(0.0, 0.15)), 0.65).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)     # and goes down with what it burns
		if i % 8 == 3: get_tree().create_timer(late + 0.1, false).timeout.connect(func() -> void: Fx.burst(p + Vector3.UP, Color("#ffb45e"), 16, 5.0, 0.045, Vector3.UP, 60.0, -2.0, 1.1); Fx.blast(p, 0.9))
	for k in 3:
		var n: Node3D = wall.get_child(k); var tw := n.create_tween(); tw.tween_interval(0.18 + 0.16 * k); tw.tween_property(n, "scale", Vector3(1.0, 0.03, 1.0), 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(n.hide)
	w.burnt(self)
func _process(dt: float) -> void:
	hiss -= dt
	if gone or not w.me: return
	var near := w.me.aflame and away(w.me.global_position) < 7.0                # now that you could, it shows
	if near and not glint: w.embers(position + Vector3.UP, 12, Color("#ffb45e"), 0.04, Vector3(0.3, 0.6, 2.0) if d.way == "x" else Vector3(2.0, 0.6, 0.3), 0.9); glint = w.blown[-1]
	if glint: glint.emitting = near
