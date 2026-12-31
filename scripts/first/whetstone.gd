class_name Whetstone extends Thing
## Where you rest. Strike the stone: it sharpens the sword, your wounds close, and whatever you put down gets up again elsewhere.
## Beside it hangs a frame with a hide on it. That is where you sew.
var wheel: Node3D
var hide_: Node3D
var spin := 0.0
var cool := 0.0
var light: OmniLight3D
var crack: Crack                   # the way home

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); girth = 0.55; var n: Node3D = w.things.get_node("Stone").duplicate(); add_child(n); wheel = n.find_child("Wheel", true, false); w.solid(position, Vector3(0.95, 1.2, 0.8))
	var side: float = d.get("side", 1.0); hide_ = w.things.get_node("Frame").duplicate(); add_child(hide_); hide_.position = Vector3(1.75 * side, 0, -0.55); hide_.rotation.y = -0.22 * side; w.solid(position + hide_.position, Vector3(1.25, 1.8, 0.4))
	if d.get("id", "") != "hell": crack = Crack.new(); add_child(crack); crack.position = Vector3(-1.70 * side, 0.03, 0.55); crack.setup(w, 1.5, int(position.x)); w.lamp(position + crack.position + Vector3(0, 0.7, 0.1), Color("#ff4a1e"), 3.0, 0.7)
	light = w.lamp(position + Vector3(0.7 * side, 1.7, 0.9), Color("#ffbe72"), 5.2, 0.62)
func crack_spot() -> Vector3: return position + crack.position if crack else Vector3.INF
func at_crack(p: Vector3) -> bool: return crack != null and w.is_done("climbed") and Vector2(p.x - position.x - crack.position.x, p.z - position.z - crack.position.z).length() < 1.05
func here(p: Vector3) -> bool: return away(p) < 1.55 or Vector2(p.x - position.x - hide_.position.x, p.z - position.z - hide_.position.z).length() < 1.9
func _process(dt: float) -> void:
	cool -= dt; if not w.me: return
	light.visible = w.me.global_position.distance_to(position) < 24.0; if absf(spin) < 0.02: return
	wheel.rotation.x += spin * dt; spin = lerpf(spin, 0.0, 1.0 - exp(-1.1 * dt))
	if spin > 7.0 and randf() < dt * 26.0: sparks(2)
func sparks(n: int) -> void: Fx.burst(position + Vector3(randf_range(-0.1, 0.1), 1.45, 0.1), Color("#ffb45e"), n, 5.5, 0.028, Vector3(0.7, 0.7, 0.4).normalized(), 28.0, 9.0, 0.5)
func struck(dir: Vector3, _great: bool) -> void:
	Fx.hitstop(50); Fx.shake(0.16); Fx.strike(position + Vector3(0, 1.2, 0.2), dir, 0.9, Color("#ffd58a"), 0.14); sparks(18); spin = 17.0
	if cool > 0.0: Sfx.play("clank", -8, 0.1); return
	if w.fighting or w.ring_on(): Sfx.play("clank", -4, 0.05); w.hud.tell("Not while they are up.", 1.4); return
	cool = 3.6; Sfx.play("whet", 0, 0.03); w.rest_at(self)
