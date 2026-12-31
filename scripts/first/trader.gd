class_name Trader extends Node3D
## The Tailor. He takes teeth, and what he sews holds. His goods lie in front of him: walk up to one and it says what it does.
const HELLO := ["Teeth. I take nothing else.", "Look, then. It costs nothing to look."]
const AGAIN := "You took your time."
const SOLD := ["It holds.", "That was somebody's.", "Good teeth, these.", "Do not wash it."]
const POOR := ["Not enough. Go and get some.", "I count too, you know.", "Teeth first."]
var w: Lowlight
var d: Dictionary
var goods: Array[Dictionary] = []          # {d, node, at, t}
var near_: Dictionary = {}                 # what you are standing at
var parts := {}
var t := 0.0
var nod := 0.0                             # below nought he shakes his head
var met := 0.0
var talk := 0
var east := false                          # he has gone on ahead of you, to the last ground before the Hart
var body: StaticBody3D

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at) + Vector3(0, 0, d.get("step", 1.15)); var n: Node3D = w.things.get_node("Tailor").duplicate(); add_child(n); n.position = Vector3.ZERO
	for k in ["TailorCoat", "TailorHead", "TailorArmR", "TailorArmL", "TailorHandR", "TailorHandL"]: parts[k] = n.find_child(k, true, false)
	body = w.solid(position, Vector3(0.9, 1.8, 0.8)); for g in d.goods: lay(g, false)
## Nobody sees him walk: one place is far out of sight of the other.
func be_there(there: bool) -> void:
	east = there; position = w.flat(d.later.at if east else d.at) + Vector3(0, 0, 0.0 if east else d.get("step", 1.15)); body.position = position + Vector3.UP * 0.9
	for g in goods: g.at = spot(int(g.i)); g.node.position = g.at + Vector3.UP * 0.62
func spot(i: int) -> Vector3: return w.flat(d.later.goods[i] if east else d.goods[i].at)
func lay(g: Dictionary, fresh: bool) -> void:
	var i: int = g.i if g.has("i") else d.goods.find(g)
	while w.is_done("bought_" + g.id):
		if not d.then.has(g.id): return
		g = d.then[g.id].duplicate(); g.i = i
	var n: Node3D = w.show_of(g.kind, g.get("what", "")); w.add_child(n); n.position = spot(i) + Vector3.UP * 0.62; n.scale = Vector3.ONE * (0.82 if not fresh else 0.02); goods.append({"d": g, "node": n, "at": spot(i), "i": i, "t": randf() * 6.0})
	if fresh: Fx.dust(spot(i), 6, 1.6); n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.82, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(dt: float) -> void:
	if not w.me: return
	var p := w.me.global_position; if d.has("later") and east != (p.x > 166.0): be_there(not east)
	var l := p.distance_to(position); near_ = {}; if l > 24.0: return
	t += dt; nod = move_toward(nod, 0.0, dt * 1.3); met = maxf(0.0, met - dt)
	var best := 1.35
	for g in goods:
		g.t += dt; var n: Node3D = g.node; var m := Vector2(p.x - g.at.x, p.z - g.at.z).length(); if m < best and w.at_ease(): best = m; near_ = g
	for g in goods: var on: bool = near_ == g; var n: Node3D = g.node; n.position.y = lerpf(n.position.y, (0.98 if on else 0.62) + 0.05 * sin(g.t * 2.0), 1.0 - exp(-9.0 * dt)); n.rotation.y = lerp_angle(n.rotation.y, 0.0 if on else 0.35 * sin(g.t * 0.8), 1.0 - exp(-7.0 * dt))
	if l < 6.5 and met <= 0.0 and w.at_ease():
		w.hud.tell(AGAIN if east and w.is_done("met_tailor") and not w.is_done("met_east") else HELLO[mini(1, int(w.is_done("met_tailor")))]); w.mark_done("met_tailor"); if east: w.mark_done("met_east")
		met = 90.0
	# he sews, and his eyes go with you
	var s := sin(t * 2.7); var look := clampf(wrapf(atan2(p.x - position.x, p.z - position.z), -PI, PI), -1.0, 1.0) if l < 11.0 else 0.25 * sin(t * 0.7)
	turn("TailorHead", Vector3(0.18 + 0.03 * s - 0.30 * maxf(0.0, nod) * absf(sin(t * 9.0)), look * 0.85 + 0.55 * maxf(0.0, -nod) * sin(t * 17.0), 0.05 * sin(t * 1.1)), dt); turn("TailorCoat", Vector3(0.02 * s, 0.05 * sin(t * 0.6), 0), dt)
	var up := maxf(0.0, s); turn("TailorArmR", Vector3(-0.10 - 0.55 * up, 0, 0.10 * up), dt); turn("TailorArmL", Vector3(-0.06 * s, 0, 0), dt); turn("TailorHandR", Vector3(-0.25 * up, 0, 0), dt)
func turn(n: String, r: Vector3, dt: float) -> void: if parts.get(n): parts[n].rotation = (parts[n].rotation as Vector3).lerp(r, 1.0 - exp(-10.0 * dt))
func dear(g: Dictionary) -> bool: return Game.teeth < int(g.price)

func buy() -> void:
	if near_.is_empty(): return
	var g: Dictionary = near_.d; talk += 1
	if dear(g): nod = -1.0; Sfx.play("unfit", -4, 0.05); w.hud.tell(POOR[talk % POOR.size()], 1.8); return
	var it := near_; goods.erase(it); near_ = {}; Game.teeth -= int(g.price); w.teeth.pay(self, int(g.price)); w.mark_done("bought_" + g.id); nod = 1.0; Sfx.play("teeth", -4, 0.05); var c := w.gain(g.kind, g.get("what", "")); w.hud.tell(c[2] if c[2] != "" else SOLD[talk % SOLD.size()], 2.6)
	var n: Node3D = it.node; var a := n.global_position; var tw := n.create_tween().set_parallel(); tw.tween_method(func(k: float) -> void: n.global_position = a.lerp(w.me.global_position + Vector3.UP, k) + Vector3.UP * sin(PI * k) * 0.9, 0.0, 1.0, 0.38); tw.tween_property(n, "scale", Vector3.ONE * 0.1, 0.38).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void: n.queue_free(); Sfx.play("keepsake", -5, 0.03); Fx.burst(w.me.global_position + Vector3.UP, Color("#ffb45e"), 16, 3.6, 0.035, Vector3.UP, 85.0, -1.0, 0.7))
	var next_ := func() -> void: var h: Dictionary = g.duplicate(); h.i = it.i; lay(h, true)
	get_tree().create_timer(1.5, false).timeout.connect(next_); await get_tree().create_timer(0.75, false).timeout; w.sew_new(g)
