class_name Trader extends Node3D
## The Tailor and his stall. He lives in Hell, and up in the west he has a second one: a striped awning, a board that says what he does, five things on the counter with a tag before each, and he himself, who has something to say.
## He takes teeth. Step up to a thing and a card says what it is. Anywhere else near him you can talk.
const FOR := 4.1                   # from how far before the counter you look at what lies on it
const HEARS := 8.4                 # and from how far you can talk to him
const CALL := ["Hey! You there!"]
const SOLD := ["It holds.", "That was somebody's.", "Good teeth, these.", "Do not wash it."]
const POOR := ["Not enough. Go and get some.", "I count too, you know.", "Teeth first."]
const IDLE := [["Look around. It costs nothing."], ["Everything here was somebody's."], ["Take your time. I have nowhere to be."], ["If it lies on the counter, it is for sale. If it moves, it is not."]]
## On the tag, and what he says of it the first time you look.
const TAGS := {"map": "Map", "heart": "Heart", "lining": "Lining", "thirst": "Thirst", "burst": "Splinters", "greed": "Greed", "last": "Last Stand"}
const PITCH := {"map": "I drew that myself. Every jaw I know of is on it.", "heart": "A heart. Do not ask whose.", "lining": "Lining. More room in your coat, and you will want room.", "thirst": "Red thread. It drinks when you strike. You drink after.",
	"burst": "Nobody wants to stand next to it. That is the idea.", "greed": "I should not sell this one.", "last": "For people who wait too long. I sell many."}
## What he has to tell, in this order: each once, as soon as it is true.
const TELLS := {
	"hello": ["There you are. Hold still.", "No, it holds. I sewed you up again while you were out.", "That was the fifth time. I know your seams by heart.", "I am the Tailor. What I sew into a coat stays in.", "Money burns down here. Teeth do not. So I take teeth.", "Walk along the counter. I will tell you what things are."],
	"back": ["He is down? Then the road is open.", "I thought I would die before I saw that. I may still."],
	"last": ["I took the long way round. It is safer than the short one.", "Yes, I am down there as well. I have a good many needles in the fire."],
	"fell": ["You fell. It happens.", "Half of your teeth lie where you dropped them. No, I did not touch them."],
	"teeth": ["Up there the small ones carry teeth. Not many.", "The jaws by the wayside have more. One good blow, and they open."],
	"crack": ["Beside every grindstone the ground has a crack, and it is red in there.", "That is the way home. Come down whenever you like. The way up lets you out where you last rested."],
	"cut": ["You want to ask me who it was. I only see the stitches.", "But I know a hand when I see one. Whoever made the first cut was afraid."],
	"coat": ["You have a patch. Good. In your pocket it does nothing.", "By every grindstone hangs a frame. That is where you sew it in.", "Every patch takes up room. When the room runs out, you choose."],
	"raven": ["Hear that? They put a raven in a cage, over there, where the red leaves begin.", "It has been shouting for days. I sew. I do not open cages.", "One blow would do it."],
	"free": ["Ah. You let it out.", "It will show you where things are hidden. Ravens cannot keep a secret."],
	"tree": ["There is a jaw across the drop, behind my stall.", "That dead tree leans right over. Somebody only has to help it."],
	"hart": ["You will have seen the Hart. Eight lights between his horns.", "He lay down on the only road out when the leaves came down. Nobody has left since.", "Go and look at him whenever you like. Nothing is locked.", "But I would go there in a better coat."],
	"stone": ["When you rest at a grindstone, everything you put down gets up again.", "I do not like it either."]}
var w: Lowlight
var d: Dictionary
var goods: Array[Dictionary] = []          # {d, node, at, i, t}
var near_: Dictionary = {}                 # what you are standing at
var within := false                        # near enough to talk
var parts := {}
var man: Node3D
var bowl := Node3D.new()
var tags: Array[Node3D] = []               # what is written before each place
var words: Array[Label3D] = []
var lights: Array[OmniLight3D] = []
var t := 0.0
var nod := 0.0                             # below nought he shakes his head
var wave := 0.0
var talk := 0
var pitched := ""                          # what he has just said a word about
var looked := {}                           # what you are looking at, and for how long now
var dwell := 0.0
var telling := ""                          # which of his stories he is in: it counts as told once he comes to the end of it
var down := false                          # he is at home, in Hell
var high := 2.1; var voice := 0.86          # his mouth
var body: StaticBody3D

func setup(w_: Lowlight, d_: Dictionary) -> void:
	w = w_; d = d_; position = w.flat(d.at); var shop: Node3D = w.things.get_node("Shop").duplicate(); add_child(shop); shop.transform = Transform3D()
	man = w.things.get_node("Tailor").duplicate(); add_child(man); man.transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.36), Vector3(0, 0, 0.06)); for k in ["TailorCoat", "TailorHead", "TailorArmR", "TailorArmL", "TailorHandR", "TailorHandL"]: parts[k] = man.find_child(k, true, false)
	body = w.solid(position + Vector3(0, 0, -0.42), Vector3(11.2, 2.2, 4.15)); add_child(bowl); bowl.position = Vector3(5.05, 1.17, 1.16)
	letter(self, "Tailor", Vector3(0, 3.70, -0.19), 0.0092, Color("#efe3c4"), true)
	for i in 5: tags.append(shop.find_child("Tag%d" % i, true, false)); tags[i].position += Vector3(0, -0.03, 0.20)          # out from under the edge of the counter
	for x: float in [-3.15, 3.15]: light(Vector3(x, 2.35, 0.75), 6.4, 1.05)
	light(Vector3(0, 2.6, 3.3), 7.0, 0.70); shine(0.55); for g in d.goods: lay(g, false)
	fill_bowl()
func light(p: Vector3, r: float, e: float) -> void: var l := w.lamp(p, Color("#ffc37a"), r, e); l.reparent(self, false); l.position = p; l.set_meta("e", e); lights.append(l)
func shine(k: float) -> void: for l in lights: l.light_energy = float(l.get_meta("e")) * k          # it is darker among the graves
## Writing on a board that leans back towards you.
func letter(on: Node3D, s: String, p: Vector3, px: float, c: Color, big: bool, how := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var l := Label3D.new(); l.text = s; l.font = load("res://assets/fonts/%s.woff2" % ("title" if big else "body")); l.font_size = 72; l.pixel_size = px; l.modulate = c; l.outline_modulate = Color("#0d0b0a"); l.outline_size = 16 if big else 0; l.horizontal_alignment = how; l.position = p; l.rotation.x = -PI * 0.25; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.add_child(l); words.append(l); return l
## Nobody sees him move: one place is far out of sight of the other.
func be_there(home: bool) -> void: down = home; position = w.flat(d.below if down else d.at); body.position = position + Vector3(0, 1.1, -0.42); near_ = {}; within = false; shine(0.55)
func lies(i: int) -> Vector3: return Vector3(-4.0 + 2.0 * i, 1.36, 1.20)
func lay(g: Dictionary, fresh: bool) -> void:
	var i: int = g.i if g.has("i") else d.goods.find(g)
	while w.is_done("bought_" + g.id):
		if not d.then.has(g.id): tag(i, {}); return
		g = d.then[g.id].duplicate(); g.i = i
	var n: Node3D = w.show_of(g.kind, g.get("what", "")); add_child(n); n.position = lies(i); n.rotation.x = -0.62; n.scale = Vector3.ONE * (1.12 if not fresh else 0.02); goods.append({"d": g, "node": n, "i": i, "t": randf() * 6.0}); tag(i, g)
	if fresh: Fx.dust(global_position + lies(i), 6, 1.2); n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.12, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func kind_of(g: Dictionary) -> String: return g.what if g.has("what") else g.kind
## Its name and what he wants for it. Nothing there any more: the tag is taken away.
func tag(i: int, g: Dictionary) -> void:
	var n := tags[i]; n.visible = not g.is_empty()
	for c in n.get_children():
		if not c.has_meta("mine"): continue
		if c is Label3D: words.erase(c)
		c.queue_free()
	if g.is_empty(): return
	var up := func(x: float, u: float) -> Vector3: return Vector3(x, 0.72 * u + 0.012, -0.69 * u + 0.012)          # along the board: across, and up its slope
	var a := letter(n, TAGS[kind_of(g)], up.call(0.0, 0.47), 0.0039, Color("#2a1d18"), false); var b := letter(n, str(int(g.price)), up.call(0.13, 0.16), 0.0048, Color("#7c1f1b"), false); var tooth := Teeth.flat(0.0105); n.add_child(tooth); tooth.position = up.call(-0.22, 0.17); tooth.rotation.x = -PI * 0.25; for q: Node in [a, b, tooth]: q.set_meta("mine", true)
func spent() -> int:
	var n := 0; for g: Dictionary in d.goods + d.then.values(): n += int(g.price) * int(w.is_done("bought_" + g.id))
	return n
## What you have paid lies in his bowl.
func fill_bowl() -> void:
	for c in bowl.get_children(): c.queue_free()
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in mini(26, ceili(spent() / 5.0)): var m := MeshInstance3D.new(); m.mesh = (w.things.get_node("Tooth%d" % (i % 3)) as MeshInstance3D).mesh; bowl.add_child(m); var a := i * 2.4; var l := 0.27 * sqrt(fmod(i, 9) / 9.0); m.position = Vector3(cos(a) * l, 0.05 + 0.085 * (i / 9), sin(a) * l * 0.9); m.rotation = Vector3(PI * 0.5 + r.randf_range(-0.5, 0.5), r.randf() * TAU, 0); m.scale = Vector3.ONE * 1.1; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(dt: float) -> void:
	if not w.me: return
	var p := w.me.global_position
	var q := p - position; var l := Vector2(q.x, q.z).length(); near_ = {}; within = false; visible = l < 46.0; if l > 32.0: return
	t += dt; nod = move_toward(nod, 0.0, dt * 1.3); wave = maxf(0.0, wave - dt); var ease_: bool = w.at_ease(); var says: Talk = w.hud.talk; var mine := says.on() and says.who == man
	for k in words: k.modulate.a = 1.0 - smoothstep(10.0, 17.0, k.global_position.distance_to(w.focus)); k.outline_modulate.a = k.modulate.a
	var best := 1.02
	for g in goods: g.t += dt; var x := absf(q.x - lies(g.i).x); if ease_ and q.z > 1.0 and q.z < FOR and x < best: best = x; near_ = g
	dwell = dwell + dt if near_ == looked and not near_.is_empty() else 0.0; looked = near_
	for g in goods: var on: bool = near_ == g; var n: Node3D = g.node; var to := lies(g.i) + (Vector3(0, 0.36 + 0.05 * sin(g.t * 2.6), 0.12) if on else Vector3.ZERO); n.position = n.position.lerp(to, 1.0 - exp(-8.0 * dt)); n.rotation.y = lerp_angle(n.rotation.y, 0.28 * sin(g.t * 1.4) if on else 0.0, 1.0 - exp(-7.0 * dt))
	within = ease_ and l < HEARS and q.z > 1.0 and near_.is_empty()
	if mine and (l > HEARS + 3.0 and not says.lines == CALL or l > 22.0 or w.fighting): says.hush()
	if ease_: speak(l, says, mine)
	# he sews, and his eyes go with you
	var s := sin(t * 2.3); var talks := mine and not says.whole(); var look := clampf(atan2(q.x, q.z), -1.0, 1.0) if l < 16.0 and q.z > 0.0 else 0.25 * sin(t * 0.7); var up := maxf(0.0, s); var hi := smoothstep(0.0, 0.3, wave)
	turn("TailorHead", Vector3(0.10 + 0.03 * s - 0.30 * maxf(0.0, nod) * absf(sin(t * 9.0)) + (0.07 * sin(t * 13.0) if talks else 0.0), look * 0.85 + 0.55 * maxf(0.0, -nod) * sin(t * 17.0), 0.05 * sin(t * 1.1)), dt); turn("TailorCoat", Vector3(0.02 * s, 0.05 * sin(t * 0.6), 0), dt)
	turn("TailorArmR", Vector3(-0.10 - 0.55 * up, 0, 0.10 * up).lerp(Vector3(-2.7, 0, 0.5 + 0.34 * sin(t * 11.0)), hi), dt); turn("TailorArmL", Vector3(-0.06 * s - (0.30 + 0.2 * sin(t * 5.0) if talks else 0.0), 0, 0), dt); turn("TailorHandR", Vector3(-0.25 * up * (1.0 - hi), 0, 0.5 * hi * sin(t * 11.0)), dt)
func turn(n: String, r: Vector3, dt: float) -> void: if parts.get(n): parts[n].rotation = (parts[n].rotation as Vector3).lerp(r, 1.0 - exp(-10.0 * dt))

## He calls you over, he greets you, and he says a word about whatever you look at. All of it in passing: you are free to go.
func speak(l: float, says: Talk, mine: bool) -> void:
	if telling != "" and mine and says.at >= says.lines.size() - 1: w.mark_done("said_" + telling); telling = ""
	elif not mine: telling = ""
	if mine and not near_.is_empty():                         # you are looking at something: he finishes the sentence, and the rest can wait
		says.by_itself = true; if pitched != kind_of(near_.d) and dwell > 0.3 and (pitched != "" or says.whole() and says.stood > 0.5): says.hush()
	if says.on(): return
	if l < 13.5 and l > HEARS and not w.is_done("called"): w.mark_done("called"); wave = 2.8; say(CALL)
	elif l < HEARS and not w.is_done("met_tailor"): w.mark_done("met_tailor"); tell_("hello", true)
	elif dwell > 0.3:                                        # not while you only walk by
		var k := kind_of(near_.d); if PITCH.has(k) and not w.is_done("pitched_" + k): w.mark_done("pitched_" + k); pitched = k; say([PITCH[k]])
func say(lines: Array, passing := true) -> void: pitched = "" if near_.is_empty() else kind_of(near_.d); w.hud.talk.say(man, lines, passing, high, voice)
func tell_(id: String, passing := false) -> void: telling = id; say(TELLS[id], passing)
func true_now(id: String) -> bool:
	match id:
		"hello": return true
		"back": return w.is_done("hart")
		"fell": return Game.deaths > 0 and Game.left.size() == 3
		"teeth": return true
		"last": return not down
		"crack": return w.is_done("climbed")
		"cut": return w.is_done("climbed") and w.is_done("said_crack")
		"coat": return not Game.patches.is_empty()
		"raven": return not down and not w.is_done("found_raven")
		"free": return w.is_done("found_raven")
		"tree": return not down and not w.is_done("chest_tree")
		"hart": return not w.is_done("hart") and w.is_done("seen_hart")
		"stone": return w.is_done("rested")
	return false
func more() -> bool: return TELLS.keys().any(func(id: String) -> bool: return not w.is_done("said_" + id) and true_now(id))
## You have pressed the key: he goes on, or he starts on the next thing.
func answer() -> void:
	var says: Talk = w.hud.talk; if says.on() and says.who == man and says.lines != CALL: says.by_itself = false; says.press(); return
	for id: String in TELLS: if not w.is_done("said_" + id) and true_now(id): tell_(id); return
	talk += 1; say(IDLE[talk % IDLE.size()], false)

func dear(g: Dictionary) -> bool: return Game.teeth < int(g.price)
func buy() -> void:
	if near_.is_empty(): return
	var g: Dictionary = near_.d; talk += 1
	if dear(g): nod = -1.0; Sfx.play("unfit", -4, 0.05); say([POOR[talk % POOR.size()]]); return
	var it := near_; goods.erase(it); near_ = {}; Game.teeth -= int(g.price); w.teeth.pay(bowl, int(g.price)); w.mark_done("bought_" + g.id); nod = 1.0; Sfx.play("teeth", -4, 0.05); w.gain(g.kind, g.get("what", "")); say([SOLD[talk % SOLD.size()]]); tag(it.i, {})
	var n: Node3D = it.node; var a := n.global_position; n.reparent(w); var tw := n.create_tween().set_parallel(); tw.tween_method(func(k: float) -> void: n.global_position = a.lerp(w.me.global_position + Vector3.UP, k) + Vector3.UP * sin(PI * k) * 1.1, 0.0, 1.0, 0.55); tw.tween_property(n, "scale", Vector3.ONE * 0.1, 0.55).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void: n.queue_free(); Sfx.play("keepsake", -5, 0.03); Fx.burst(w.me.global_position + Vector3.UP, Color("#ffb45e"), 16, 3.6, 0.035, Vector3.UP, 85.0, -1.0, 0.7); fill_bowl())
	var next_ := func() -> void: var h: Dictionary = g.duplicate(); h.i = it.i; lay(h, true)
	get_tree().create_timer(2.4, false).timeout.connect(next_); await get_tree().create_timer(1.3, false).timeout; w.sew_new(g)
