class_name Waiting extends Folk
## The dead who still want something. Nobody is let into Hell any more, so they stand about up here, wound in a sheet, with a number on a string, and make the best of it (art/blender/build_dead.py).
## They are in nobody's way, nothing points at them, and they have one or two things to say. One of them in every few says something true about whoever did this to you.
## look: which of the four figures, how large, which way it stands, how it sounds. has: what it carries. tells, idles: as with everybody else (folk.gd).
const WHO := {
	"q1": {"look": [1, 1.0, -0.55, 0.92], "has": [], "card": "1", "greets": "back", "tells": {
		"back": ["The back of the queue is down there, please."],
		"next": ["I am next. I have been next for nine hundred years.", "The one before me said: after you, I only have to fetch something. Very polite.", "He never came back. So it is still his turn. And I am still next."]},
		"idles": [["Do not lean on the door. I have a good feeling about today."], ["I have kept my place. I have not kept much else."], ["After nine hundred years you get a feeling for doors. This one is shut."]]},
	"q2": {"look": [2, 1.0, -0.8, 1.20], "has": [], "card": "2", "tells": {
		"good": ["It must be nice in there. People are dying to get in."]},
		"idles": [["He in front takes his time. I am not saying anything. I only say it."], ["Are you pushing? It is all right. You may push."]]},
	"q3": {"look": [0, 1.0, -0.35, 0.95], "has": ["Book"], "card": "3", "tells": {
		"book": ["I have brought a book. Everybody dies at the end.", "It gets funnier every time."]},
		"idles": [["Shh. I am at the good part. He dies."], ["I lent it to number two. He tore out the last page. He says that he was being kind."]]},
	"q4": {"look": [3, 1.0, -0.7, 0.84], "has": [], "card": "4", "tells": {
		"bored": ["I died of boredom.", "You would think that it would help."]},
		"idles": [["Ask me how long I have been standing here. No? Nobody ever does."], ["I have counted the stones. There is one too many. I do not wish to talk about it."]]},
	"q5": {"look": [0, 1.04, -0.9, 0.78], "has": ["Crown"], "card": "5", "tells": {
		"king": ["I was a king. I told them so at the door.", "They said: number five."]},
		"idles": [["I used to cut off heads. Now I may not even cut a queue."], ["Somebody will kneel in a minute. You will see. Somebody always does."]]},
	"q6": {"look": [3, 0.92, -0.6, 1.26], "has": ["Veil", "Flowers"], "card": "6", "tells": {
		"heaven": ["Excuse me. This is the queue for Heaven, is it not?", "It is only that nobody will look at me when I ask."],
		"sent": ["A gentleman told me that I might have his place. So kind. And such beautiful teeth."]},
		"idles": [["I have brought flowers. They were fresh."], ["Do I look all right? I want to make a good impression."]]},
	"q7": {"look": [2, 0.95, -0.9, 1.06], "has": [], "card": "7", "tells": {
		"what": ["What are we queuing for?", "No, do not tell me. I have come this far."]},
		"idles": [["I saw a queue, so I joined it. It must be something good."], ["Would you keep my place? I only want to lie down for a century."]]},
	"widow": {"look": [3, 1.02, -1.0, 1.10], "has": ["Veil"], "card": "", "tells": {
		"him": ["That is him, over there, with the antlers. He carried me here himself. So careful.", "My husband never carried me anywhere. Not even out."],
		"stares": ["He keeps looking across at one grave. The one with the five dates.", "I thought to myself: that must have been somebody."]},
		"idles": [["I am in mourning. It is mostly for me."], ["Black suits me. It had better."], ["I do not look at the drop. I only look at him. Well. And at the drop."]],
		"after": [["He is gone. You would not happen to know anything about that?"], ["Now nobody carries anybody. They will have to start walking."]]},
	"priest": {"look": [1, 1.04, 0.1, 0.80], "has": ["Stole", "Book"], "card": "", "greets": "came", "tells": {
		"came": ["Somebody came! Sit down, sit down. There is nowhere to sit."],
		"sermon": ["Four hundred years I have been working on this sermon. You are the first.", "It was going to be about patience."],
		"window": ["He paid for the window himself, you know. He liked to be seen giving.", "Ask him what he took for it, and he shows you his teeth. All of them."]},
		"idles": [["We have lost the roof, the floor and the congregation. But the spirit is willing."], ["There is a collection. The plate is by the door. The door is by the abyss."], ["Go in peace. Or go to pieces. I have seen both."]]}}
const OUCH := ["Ow. From habit.", "I am dead already. Try somebody else.", "You missed. By about two hundred years."]
var d_ := {}
var n := 0
var base := 0.0                    # the way it stands
var nod := randf() * 6.0
var sway := randf() * 9.0
var body: StaticBody3D

func setup(w_: Lowlight, d__: Dictionary) -> void:
	d = d__; who = d.id; d_ = WHO[who]; n = d_.look[0]; base = d_.look[2]; voice = d_.look[3]; upstairs = true; hears = 2.5; greets = d_.get("greets", "")
	var lib: Node3D = load("res://assets/models/dead.glb").instantiate(); place(w_, lib.get_node("Dead%d" % n), d.at, base); lib.free(); man.scale = Vector3.ONE * float(d_.look[1]); high = [1.95, 2.35, 1.62, 1.85][n] * float(d_.look[1]); girth = 0.34
	for k: String in ["Crown", "Veil", "Book", "Flowers", "Stole"]: for q: String in parts: if q == k or q.begins_with(k) and not q.contains("Mesh"): parts[q].visible = k in d_.has
	parts[key("Arm")].visible = "Book" in d_.has or "Flowers" in d_.has; var card: String = d_.card
	if card == "": parts[key("Card")].visible = false
	else: var l := Label3D.new(); l.text = card; l.font = load("res://assets/fonts/title.woff2"); l.font_size = 64; l.pixel_size = 0.0026; l.modulate = Color("#2a1f1c"); l.outline_size = 0; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; parts[key("Card")].add_child(l); l.rotation.x = -0.09
	body = w.solid(position, Vector3(0.5, 1.8, 0.45)); body.collision_layer = 4          # you dash through them, they do not mind
## The names in the file carry a number: blender counts them, or I do.
func key(k: String) -> String:
	for q: String in parts: if q.begins_with(k) and not q.contains("Mesh"): return q
	return ""
func tells() -> Dictionary: return d_.tells
func true_now(id: String) -> bool: return not (who == "widow" and w.is_done("hart"))
func idles() -> Array: return d_.after if who == "widow" and w.is_done("hart") else d_.idles
func ouches() -> Array: return OUCH
func act(dt: float) -> void:
	# it stands, shifts its weight, and looks at you with what it has left
	nod -= dt; if nod < -2.4: nod = randf_range(3.0, 9.0)
	var bored := sin(PI * clampf(-nod / 2.4, 0.0, 1.0)) if nod < 0.0 else 0.0; var near_ := smoothstep(7.0, 3.5, far); var to := clampf(side(position), -1.25, 1.25) * near_; var said_ := float(talks())
	if who == "widow" and not w.is_done("hart"): to = lerpf(clampf(wrapf(-PI * 0.5 - rotation.y, -PI, PI), -1.1, 1.1), to, near_ * (1.0 if mine() else 0.25))
	man.rotation = Vector3(0.05 + 0.02 * sin(t * 1.1 + sway) + 0.06 * bored, 0.10 * sin(t * 0.37 + sway) + to * 0.25, 0.035 * sin(t * 0.8 + sway) + 0.05 * bored); rotation.y = base
	turn(key("Head"), Vector3(0.10 + 0.5 * bored + 0.10 * sin(t * 10.0) * said_ - 0.08 * near_, to * 0.8, 0.09 * sin(t * 0.6 + sway)), dt, 7.0); turn(key("Arm"), Vector3(-0.10 - 0.20 * said_ * absf(sin(t * 4.0)), 0, 0.03 * sin(t * 1.3)), dt, 8.0)
