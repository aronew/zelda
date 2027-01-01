class_name Folk extends Thing
## Somebody who lives in Hell, or is dead and waits up here. Each of them has things to tell, in an order, each once and only while it is true, and after that whatever comes to mind.
## The first thing is said in passing, by itself. For the rest you press a key. Whoever is struck has something to say about that too.
var who := ""
var man: Node3D                    # the balloon hangs on him
var high := 2.0                    # how high up his mouth is
var voice := 1.0
var hears := 4.0                   # from how far you can talk to him, measured from where one stands to do it
var spot := Vector3.ZERO
var greets := ""                   # what he says by himself when you come up to him for the first time
var teaches := false               # what he wants of you may stand on the screen while he talks
var parts := {}
var mats: Array[ShaderMaterial] = []
var t := randf() * 9.0
var flash := 0.0
var far := 99.0                    # how far off you are
var within := false
var telling := ""
var talk := 0
var hurt_ := 0
var upstairs := false              # up here among the graves, not down there

func tells() -> Dictionary: return {}
func idles() -> Array: return [["..."]]
func ouches() -> Array: return []
func true_now(_id: String) -> bool: return true
func act(_dt: float) -> void: pass        # what he does all day

func place(w_: Lowlight, model: Node3D, at: Array, yaw := 0.0) -> void:
	w = w_; position = w.flat(at) if upstairs else w.hell.spot(at); spot = position; man = model; Folk.loose(man)
	add_child(man); man.transform = Transform3D(); rotation.y = yaw; man.visible = true; mats = Fx.own_materials(man, 0.0); for n: Node in man.find_children("*", "Node3D", true, false): parts[String(n.name)] = n
	for m: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
## Out of the model file, and nobody's any more.
static func loose(n: Node) -> void:
	for q: Node in [n] + n.find_children("*", "", true, false): q.owner = null
	if n.get_parent(): n.get_parent().remove_child(n)
func said(id: String) -> bool: return w.is_done("said_%s_%s" % [who, id])
func more() -> bool: return tells().keys().any(func(id: String) -> bool: return not said(id) and true_now(id))
func mine() -> bool: return w.hud.talk.on() and w.hud.talk.who == man
func talks() -> bool: return mine() and not w.hud.talk.whole()
func say(lines: Array, passing := true) -> void: w.hud.talk.say(man, lines, passing, high, voice)
func tell(id: String, passing := false) -> void: telling = id; say(tells()[id], passing)
## You have pressed the key: he goes on, or he starts on the next thing.
func answer() -> void:
	var b: Talk = w.hud.talk
	if b.on(): b.by_itself = b.by_itself and not mine(); b.press(); return
	for id: String in tells(): if not said(id) and true_now(id): tell(id); return
	talk += 1; say(idles()[talk % idles().size()], false)
func struck(dir: Vector3, great: bool) -> void:
	flash = 1.0; Fx.hitstop(40); Fx.jolt(dir, 0.10, 3.0, 0.14); Fx.strike(w.me.global_position + dir * 1.3 + Vector3.UP * 0.9, dir, 0.9); Sfx.play("hit", -8, 0.1); ouch(dir, great)
func ouch(_dir: Vector3, _great: bool) -> void:
	if ouches().is_empty() or w.hell.playing or talks(): return
	say([ouches()[hurt_ % ouches().size()]]); hurt_ += 1
func _process(dt: float) -> void:
	if not w or not w.me or w.hell.on == upstairs: return
	if upstairs: visible = w.me.global_position.distance_squared_to(position) < 1100.0; if not visible: within = false; far = 99.0; if who != "head": return
	t += dt; flash = maxf(0.0, flash - dt * 5.0); for m in mats: m.set_shader_parameter("flash", flash)
	var p := w.me.global_position; far = Vector2(p.x - spot.x, p.z - spot.z).length(); within = far < hears and w.at_ease() and not w.hell.playing; var b: Talk = w.hud.talk
	if telling != "" and mine() and b.at >= b.lines.size() - 1: w.mark_done("said_%s_%s" % [who, telling]); telling = ""
	elif not mine() and telling != "": telling = ""
	if mine() and far > hears + 6.0 and not w.hell.playing: b.hush()
	if greets != "" and within and not said(greets) and not b.on() and not w.is_done("met_" + who): w.mark_done("met_" + who); tell(greets, true)
	act(dt)
## One joint goes softly to where it should be.
func turn(n: String, r: Vector3, dt: float, rate := 9.0) -> void: if parts.has(n): parts[n].rotation = (parts[n].rotation as Vector3).lerp(r, 1.0 - exp(-rate * dt))
## Which way you are from here, to the side, seen from his own front.
func side(from: Vector3) -> float: var v := w.me.global_position - from; return wrapf(atan2(v.x, v.z) - rotation.y, -PI, PI)
