class_name Devil extends Folk
## He has not got up from that chair for nine hundred years. He is bored, he is not your enemy, and none of it was his idea.
const KILLED := {"sow": "A pig with a spade. She was only doing her job. You were it.", "burr": "A bush. You were beaten by a bush. I am telling everybody.", "wick": "It has no arms. No arms! What is your excuse?", "mock": "A bird sat on you, and you died of it. Poultry in motion.", "hermit": "A statue. It cannot even walk. You had to go to it.", "hart": "The Hart? Ooh. That must have hart.", "": "You tripped. Nobody pushed you. I looked, I wanted to thank them."}
var drum := 0.0                    # his fingers
var beat := -1
var blink := 2.0
var sigh := 7.0
var gaze := 0.0
var woke := 0.0                    # 0 dozing, 1 he looks at you
var nods := 0.0

func setup(w_: Lowlight, model: Node3D) -> void:
	who = "devil"; high = 5.0; voice = 0.50; hears = 5.4; place(w_, model, w_.hell.data.mark.devil); spot = w.hell.spot([44, 41.2]); girth = 3.0; woke = 1.0
	var l := w.lamp(position + Vector3(-1.5, 7.4, 6.2), Color("#ffb070"), 11.0, 0.85); l.light_cull_mask = 1; l.reparent(w.hell.lights)
	l = w.lamp(position + Vector3(0, 4.6, -1.6), Color("#ff5a1e"), 6.5, 1.5); l.light_cull_mask = 1; l.reparent(w.hell.lights)          # the fire behind his chair
func tells() -> Dictionary: return {
	"fell": [KILLED.get(Game.killer, KILLED[""]), "Relax, I am not counting that one. It has to be somebody who means it.", "The way up lets you out where you last rested. Do mind the gaps this time."],
	"why": ["Did I do it? Please. That would mean getting up.", "Nine hundred years in this chair, and I still get the blame for everything.", "They are perfectly wicked without me up there. It takes all the fun out of it."],
	"hart": ["You put the Hart down? He brought the dead to my door for three hundred years. Never spilled one.", "You were the only delivery he could not finish. It ate him up.", "He is sitting over there now. Be nice. He is going through something."],
	"who": ["There were five of them. One for each time. Somebody up there is very well organised.", "One of the five began it. The others only wanted to go home."],
	"gate": ["That gate stays shut. Behind it is the old part. It still burns. Nobody pays for it, it just burns.", "We used to need all of it. Now look at the place. Dead in here."],
	"queue": ["There is a queue? At the back door? Still?", "Tell them five minutes. That has always worked."],
	"teeth": ["You walk about with a bag of teeth. I live in Hell, and I find that odd.", "Have you looked at them? They are yours. Every time they did it, some of you stayed up there.", "And you pay the Tailor with them. Other people pay through the nose."]}
func true_now(id: String) -> bool:
	match id:
		"fell": return Game.deaths > 0
		"hart": return w.is_done("hart")
		"who": return w.is_done("climbed")
		"queue": return w.is_done("said_q1_next") or w.is_done("read_gate")
		"teeth": return w.is_done("climbed") and Game.teeth > 0
	return true
func idles() -> Array: return [["Still here? Careful. I might start to like you."], ["In the evenings I drum my fingers. It is that or knitting."], ["Never sit down in a chair like this. Good view, bad pay, and you would not believe the hours."], ["There used to be screaming. Now there is a queue. And they call me cruel."], ["Go up, stay down, suit yourself. The Tailor certainly will."], ["The way down here is paved with good intentions, they say. Look at it. It is cracks."]]
func ouches() -> Array: return ["Was that you? I thought somebody had left a window open.", "Adorable. Do it again and you go on the guest list.", "I would smite you, but then I would have to get up."]
func act(dt: float) -> void:
	if far > 34.0: return
	var talks_ := talks(); var near_ := smoothstep(20.0, 12.0, far); woke = move_toward(woke, 1.0 if near_ > 0.4 or talks_ else 0.0, dt * 0.8); nods = maxf(0.0, nods - dt)
	var br := sin(t * 1.15); man.scale = Vector3(1.0 + 0.004 * br, 1.0 + 0.009 * br, 1.0 + 0.010 * br)
	# his head goes with you, slowly; his lids are never quite open
	gaze = lerpf(gaze, clampf(side(position + Vector3(0, 0, 2.0)), -0.85, 0.85) * woke, 1.0 - exp(-2.2 * dt)); sigh -= dt
	var up := 0.0
	if sigh < 0.0 and not talks_: up = sin(clampf(-sigh / 1.6, 0.0, 1.0) * PI); if sigh < -1.6: sigh = randf_range(9.0, 15.0)
	if sigh < -0.75 and sigh + dt >= -0.75: for e: float in [-0.5, 0.5]: Fx.burst(parts.DevilHead.global_position + Vector3(e * 0.4, 0.38, 1.4), Color("#5a4640"), 7, 1.6, 0.07, Vector3(e, -0.35, 1.0).normalized(), 16.0, -0.6, 1.1)
	if up > 0.0 and sigh > -0.05: Sfx.play("sigh", -10 - 0.5 * far, 0.04)
	var jaw := 0.10 + 0.20 * absf(sin(t * 11.0)) + 0.08 * sin(t * 5.0) if talks_ else 0.10 * up
	turn("DevilHead", Vector3(-0.06 + 0.03 * br + 0.10 * (1.0 - woke) - 0.22 * up + (0.05 * sin(t * 4.3) if talks_ else 0.0), gaze * 0.8, 0.05 * sin(t * 0.4) + 0.06 * (1.0 - woke)), dt, 5.0); turn("DevilJaw", Vector3(jaw, 0, 0), dt, 16.0)
	blink -= dt; if blink < -0.16: blink = randf_range(2.4, 6.0)
	var lid := 0.55 if blink < 0.0 else 0.05 + 0.30 * (1.0 - woke) + 0.12 * up; for e: String in ["DevilLidR", "DevilLidL"]: turn(e, Vector3(lid, 0, 0), dt, 22.0)
	# four fingers, one after the other, and then nothing for a while
	drum += dt * (0.0 if talks_ else 1.0); var k := fmod(drum, 3.4)
	for i in 4: var u := clampf((k - 0.11 * i) / 0.17, 0.0, 1.0) if k < 1.2 else clampf((k - 1.2 - 0.11 * i) / 0.17, 0.0, 1.0); turn("DevilFinger%d" % i, Vector3(-0.42 * sin(u * PI), 0, 0), dt, 34.0)
	var b := int(k / 0.11) if k < 0.45 else 10 + int((k - 1.2) / 0.11) if k > 1.2 and k < 1.65 else -1
	if b != beat: beat = b; if b >= 0 and b % 10 < 4 and not talks_: Sfx.play("knuckle", -19.0 - 0.55 * maxf(0.0, far - 4.0) - 2.0 * (b % 2), 0.12)
	turn("DevilForeR", Vector3(-0.26 * absf(sin(t * 2.1)) if talks_ else -0.03 * br, 0, 0), dt, 5.0); turn("DevilTail", Vector3(0, 0.10 * sin(t * 0.8) + 0.30 * maxf(0.0, sin(t * 0.31)) * sin(t * 5.0), 0.05 * sin(t * 1.3)), dt)
