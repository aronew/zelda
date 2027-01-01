class_name Loaf extends Folk
## A head without anybody under it. His body has gone for a walk and has not taken him along, so he asks you. He hops behind you like a badly made ball, has something to say about most places, and never helps.
const FALLS := 15.0
var home := Vector3.ZERO
var hop := 0.0                     # where he is in a jump, 0 to 1
var from := Vector3.ZERO
var to := Vector3.ZERO
var long := 0.3
var yaw := 0.0
var roll := 0.0
var squash := 0.0
var rest := 0.0
var spoke := 0.0                   # how long he has kept quiet
var chat := 0
const SAYS := {
	"better": ["I was always ahead of everybody. Look where it got me."],
	"seats": ["I would give an arm and a leg for an arm and a leg."],
	"low": ["Is that the queue? Not one of them has the neck to push in."],
	"poor": ["He is close. I can feel it. My foot itches."],
	"graves": ["Wrong way, I think. I have a nose for these things. And very little besides."],
	"hart": ["He only carried the rest of me. I have been meaning to raise it with him. I cannot raise much else."],
	"fight": ["Do not look at me! I always lose my head in a fight."]}

func setup(w_: Lowlight, d__: Dictionary) -> void:
	d = d__; who = "head"; upstairs = true; voice = 1.24; high = 0.95; hears = 2.3; greets = "hello"; girth = 0.3; var lib: Node3D = load("res://assets/models/dead.glb").instantiate(); place(w_, lib.get_node("Loaf"), d.at, -0.3); lib.free(); home = position; yaw = -0.3
func along() -> bool: return w.is_done("head_along") and not w.is_done("head_home")
func tells() -> Dictionary: return {
	"hello": ["Down here. No. Lower. There you go."],
	"lost": ["I have lost my body. It went for a walk and did not take me along.", "You have legs. I can see them from here. I see very little else."],
	"offer": ["Take me with you? It is a large fellow in a sheet, it was going west. You cannot miss it.", "It has no head."]}
func true_now(_id: String) -> bool: return not w.is_done("head_along")
func idles() -> Array: return [["Left. Or right. I am a head, not a map."], ["Do not worry about me. I have nothing to trip over."], ["You have nice ankles. I mean it. I have seen a great many."], ["A large fellow. In a sheet. Look for where nobody is looking."]]
func ouches() -> Array: return ["Mind the face! It is all I have.", "That went straight to my head. Everything does."]
func say_of(id: String) -> void: w.mark_done("head_says_" + id); spoke = 0.0; say(SAYS[id])
func act(dt: float) -> void:
	if w.is_done("head_home"): visible = false; within = false; spot = Vector3(0, -99, 0); return
	over = w.fighting; squash = maxf(0.0, squash - dt * 5.0); rest -= dt; spoke += dt; var me := w.me; var p := me.global_position; var v := p - position; v.y = 0
	if said("offer") and not w.is_done("head_along") and not w.hud.talk.on(): w.mark_done("head_along"); Sfx.play("keepsake", -8, 0.05); rest = 0.2
	if along():
		within = false          # he talks by himself: the key stays free for what you need it for
		if v.length() > 17.0 or position.y < -4.0: position = w.keep(p - me.facing * 2.0, 0.5); hop = 0.0; position.y = 0.0; v = p - position
		var back := 2.6 if w.fighting else 1.7
		if hop <= 0.0 and rest < 0.0 and v.length() > back + 0.5 and w.ground(p) > 0.3:
			var l := minf(v.length() - back + 0.3, 3.0); var q := position + v.normalized() * l
			if w.ground(q) < 0.3: q = p - v.normalized() * 0.9          # over the gap, and onto your heels
			from = position; to = q; hop = 0.001; long = 0.26 + 0.05 * from.distance_to(to)
		talking_(p)
	if hop > 0.0:
		hop += dt / long; var u := minf(1.0, hop); position = from.lerp(to, u) + Vector3.UP * (0.5 + 0.20 * from.distance_to(to)) * 4.0 * u * (1.0 - u) * 0.62; roll = -TAU * u * float(from.distance_to(to) > 2.0)
		if u >= 1.0: hop = 0.0; roll = 0.0; position.y = 0.0; squash = 1.0; rest = 0.10 if v.length() > 4.0 else 0.28; Fx.dust(position, 2, 1.0); Sfx.play("paw", -15, 0.2)
	spot = position; yaw = lerp_angle(yaw, atan2(v.x, v.z) if far < 9.0 else -0.3, 1.0 - exp(-7.0 * dt)); rotation.y = yaw; var sq := 0.24 * squash * sin(squash * 5.0 + 0.6); var said_ := talks()
	man.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq); man.position = Vector3(0, 0.30, 0) - Basis(Vector3.RIGHT, roll) * Vector3(0, 0.30, 0); man.rotation = Vector3(roll + (0.05 * sin(t * 11.0) if said_ else 0.0) - 0.22 * smoothstep(5.0, 2.0, far) * float(hop <= 0.0), 0, 0.08 * sin(t * 1.1)); turn("Chin", Vector3(0.45 * absf(sin(t * 10.0)) if said_ else 0.03, 0, 0), dt, 26.0)
func talking_(_p: Vector3) -> void:
	if w.hud.talk.on() or spoke < 7.0: return
	if w.fighting and not w.is_done("head_says_fight"): say_of("fight"); return
	var at := w.where; if not w.at_ease() or not SAYS.has(at) or w.is_done("head_says_" + at):
		if w.at_ease() and spoke > 38.0 and chat < idles().size() and hop <= 0.0: spoke = 0.0; say(idles()[chat]); chat += 1
		return
	say_of(at)
