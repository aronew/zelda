class_name Imp extends Folk
## The doorman of a gate that never opens. He tied a mattress to his belly two hundred years ago, painted a ring on it, and has been waiting for somebody to hit it ever since.
## With him you learn to strike, to hold the swing back, and to go through a blow instead of away from it: in peace, one thing after the other, for as long as you like. He cannot be hurt, and he cannot hurt you.
enum S { WAIT, WIND, HIT, REST, DOWN, UP }
const WIND := 1.05                 # the breath he draws: longer than anybody's up there
const HIT := 0.17
const REST := 1.9
const REACH := 2.5
var state := S.WAIT
var st := 0.0
var wob := 0.0                     # he rocks to and fro after a blow
var wob_way := Vector3.ZERO
var blows := 0
var spar := 0.0                    # you have just been at him: he strikes back
var cool := 0.0
var spent := false                 # this swing has met you or missed you
var yaw := -0.12
var body: StaticBody3D
var lean := Vector3.ZERO
var bored := 4.0
var yawn := 0.0

func setup(w_: Lowlight, model: Node3D, pole: Node3D) -> void:
	who = "imp"; high = 1.95; voice = 1.14; hears = 3.4; greets = "hello"; teaches = true; place(w_, model, w_.hell.data.mark.imp, yaw); girth = 0.62
	body = w.solid(position, Vector3(1.0, 1.8, 0.8)); body.collision_layer = 4          # you do not walk through him, but you dash through him
	Folk.loose(pole); w.hell.add_child(pole); pole.position = w.hell.spot(w.hell.data.mark.pole) - w.hell.position; pole.rotation = Vector3(-0.06, 0.2, -0.05); pole.visible = true
func step() -> int: return 4 if w.is_done("imp_taught") else 3 if w.is_done("imp_great") else 2 if w.is_done("imp_hit") else 1 if said("hello") or w.is_done("met_imp") else 0
## What he wants of you just now, for the line at the bottom of the screen.
func wants() -> String: return "" if far > 5.5 or state in [S.DOWN, S.UP] else {1: "strike", 2: "great", 3: "dodge"}.get(step(), "")
func tells() -> Dictionary: return {
	"hello": ["Halt! Nobody goes through here.", "Nobody has tried in two hundred years. I put this on in case somebody comes.", "You have a sword. Would you? Just once. I want to know whether I still feel it."],
	"gate": ["Do not ask me what is behind it. I only stand in front.", "It opens from the other side. I have never seen the other side."],
	"horns": ["The big head belonged to the one who had the chair before him.", "He got up once. That was that."]}
func true_now(id: String) -> bool: return id == "hello" or step() == 4
func idles() -> Array: return [["Hit me. You know you want to."], ["Two hundred years. My feet are fine, thank you for asking."], ["If you are bored, I am here. I am always here."]] if step() == 4 else [[{0: "Halt!", 1: "Go on. In the middle. There is a ring on it.", 2: "Hold it back as long as you can stand it. Then let go.", 3: "I swing, you dash. Right through me."}[step()]]]
func go(s: S) -> void: state = s; st = 0.0; spent = false

func struck(dir: Vector3, great: bool) -> void:
	if state == S.DOWN: Fx.dust(position, 4, 1.4); return
	flash = 1.0; wob = 1.0; wob_way = dir; blows += 1; spar = 7.0; Fx.hitstop(95 if great else 50); Fx.jolt(dir, 0.40 if great else 0.17, 6.0 if great else 4.0, 0.36 if great else 0.20); Fx.strike(position + Vector3.UP * 1.1 - dir * 0.3, dir, 1.4 if great else 0.9)
	Fx.burst(position + Vector3.UP * 1.1, Color("#d9bd7a"), 16 if great else 6, 3.6, 0.03, (dir + Vector3.UP).normalized(), 50.0, 5.0, 0.7); Sfx.play("mattress", 0 if great else -4, 0.10)
	var n := step()
	if n == 0: w.mark_done("met_imp"); w.mark_done("said_imp_hello"); blows = 1; say(["Oh! You do not even ask! Good. Good. Again!"]); return
	if n == 1 and blows >= 3: w.mark_done("imp_hit"); say(["Oh, that is good. That is very good.", "Now wind it up. Hold it back, and then let it go."])
	elif great:
		topple(dir); if n == 1: w.mark_done("imp_hit")
	elif n == 1 or blows % 4 == 0: say([["Ha!", "Harder!", "There it is!", "More!", "In the middle!"][blows % 5]])
	if state == S.WIND: go(S.REST)
## The great swing puts him on his back. He has not had so much fun in two hundred years.
func topple(dir: Vector3) -> void:
	go(S.DOWN); w.hud.talk.hush(); Fx.shake(0.4); Sfx.play("laugh", -3, 0.05); Fx.dust(position, 14, 3.0); yaw = atan2(-dir.x, -dir.z) if absf(dir.x) + absf(dir.z) > 0.1 else yaw
	if not w.is_done("imp_tooth"): w.mark_done("imp_tooth"); w.teeth.burst(position + Vector3.UP * 1.6, 2, dir * 0.6)
## You went right through it.
func passed() -> void:
	spent = true; w.me.slip(); if step() == 3: w.mark_done("imp_taught"); await w.soon(1.5); if far < 9.0: say(["Right through me! And I look the wrong way!", "That is when you hit. That is all I know. Up there they mean it."])
func meets() -> void:
	spent = true; var me := w.me; var v := me.global_position - position; v.y = 0; v = v.normalized() if v.length() > 0.1 else Vector3(0, 0, 1)
	me.shove = v * 9.0; me.guard = maxf(me.guard, 0.5); me.wind = 0.0; me.full = false; Fx.hitstop(70); Fx.jolt(v, 0.22, 4.0, 0.22); Fx.strike(me.global_position + Vector3.UP * 0.9, v, 0.9); Sfx.play("mattress", -2, 0.1); say([["Got you! Again. Go through it.", "Sorry! No, not sorry. Again.", "Dash when I come down. Not before."][blows % 3]]); blows += 1

func act(dt: float) -> void:
	if far > 30.0: return
	st += dt; cool -= dt; spar -= dt; wob = maxf(0.0, wob - dt * 1.5); bored -= dt; var me := w.me; var v := me.global_position - position; v.y = 0; var l := v.length(); var arms := 0.0; var tilt := 0.0; var hop := 0.0; var talks_ := talks(); var sees := l < 9.0
	match state:
		S.WAIT:
			if sees: yaw = lerp_angle(yaw, clampf(atan2(v.x, v.z), -1.9, 1.9), 1.0 - exp(-4.0 * dt))
			var his: bool = step() == 3 or step() == 4 and spar > 0.0
			if his and l < 4.4 and cool <= 0.0 and w.at_ease() and not (w.hud.talk.on() and step() == 3 and not w.hud.talk.whole()): go(S.WIND); Sfx.play("wswell", -9, 0.08)
			if not sees and bored < 0.0: bored = randf_range(6.0, 11.0); yawn = 1.0
		S.WIND:
			yaw = lerp_angle(yaw, atan2(v.x, v.z), 1.0 - exp(-6.0 * dt)); arms = smoothstep(0.0, 0.75, st); tilt = -0.30 * arms; hop = 0.02 * sin(t * 40.0) * smoothstep(0.6, 1.0, st)
			if st >= WIND - 0.24 and st - dt < WIND - 0.24: Fx.warn(position + Vector3.UP * 2.5)
			if st >= WIND: go(S.HIT); lean = v.normalized() * minf(0.9, maxf(0.0, l - 1.2)); Sfx.play("whisk", -4, 0.1)
		S.HIT:
			var k := clampf(st / HIT, 0.0, 1.0); arms = 1.0 - 1.45 * k; tilt = lerpf(-0.30, 0.42, k)
			if not spent and l < REACH + 0.5:
				if me.mode == Hunter.M.DASH and me.t < 0.34: passed()
				elif k > 0.55 and l < REACH and Vector3(sin(yaw), 0, cos(yaw)).angle_to(v) < 1.25 and me.guard <= 0.0: meets()
			if st >= HIT: Fx.dust(position + Vector3(sin(yaw), 0, cos(yaw)) * 1.3, 8, 2.4); Fx.shake(0.12); Sfx.play("paw", -8, 0.1); if not spent and step() == 3 and l >= REACH: say(["Not away! Through!"])
			if st >= HIT: go(S.REST)
		S.REST:
			var k := smoothstep(0.35, 1.0, st); arms = lerpf(-0.45, 0.0, k); tilt = lerpf(0.42, 0.0, k); if st > REST: go(S.WAIT); cool = 0.9
		S.DOWN:
			hop = 0.05 * absf(sin(t * 9.0)); if st > 2.3: go(S.UP)
		S.UP:
			if st > 0.55:
				go(S.WAIT); cool = 2.6; Fx.dust(position, 6, 1.8)
				if step() == 2: w.mark_done("imp_great"); say(["Oh, that was a good one. My teeth! Keep them. Up there they are money.", "Now me. I swing, and you dash. Right through me, not away from me."])
	if state != S.HIT and state != S.REST: lean = lean.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * dt))
	yawn = maxf(0.0, yawn - dt / 2.2); var yw := sin(yawn * PI) if state == S.WAIT else 0.0; var lie := smoothstep(0.0, 0.16, st) if state == S.DOWN else 1.0 - smoothstep(0.0, 0.45, st) if state == S.UP else 0.0
	rotation.y = yaw; man.position = lean.rotated(Vector3.UP, -yaw) + Vector3(0, hop + 0.36 * lie, -0.5 * lie); man.rotation.x = -1.45 * lie
	var rock := wob * wob * sin((1.0 - wob) * 26.0) * 0.34; var way := wob_way.rotated(Vector3.UP, -yaw); var br := sin(t * 2.0); var fast := 40.0 if state == S.HIT else 16.0
	turn("ImpBody", Vector3(tilt + 0.03 * br + way.z * rock - 0.22 * yw, 0.06 * sin(t * 0.7), -way.x * rock + 0.04 * sin(t * 0.9)), dt, 30.0); (parts.ImpBody as Node3D).scale = Vector3(1.0 + 0.02 * br, 1.0 - 0.02 * br, 1.0 + 0.03 * br)
	for e: float in [-1.0, 1.0]: var n := "ImpArmR" if e < 0.0 else "ImpArmL"; turn(n, Vector3(-2.75 * arms - 0.10 * br - 2.4 * yw + (1.2 * sin(t * 14.0 + e) if lie > 0.5 else 0.0) - (0.35 * absf(sin(t * 5.0 + e)) if talks_ else 0.0), 0, e * (0.18 + 0.30 * absf(arms) + 0.7 * lie)), dt, fast)
	for e: float in [-1.0, 1.0]: turn("ImpLegR" if e < 0.0 else "ImpLegL", Vector3((-0.7 + 0.8 * sin(t * 12.0 + e * 1.6)) * lie, 0, e * 0.25 * lie), dt, 18.0)
	turn("ImpHead", Vector3(0.10 * sin(t * 9.0) * float(talks_) - 0.55 * yw + 0.10 * wob - 0.3 * lie, 0.5 * sin(t * 0.5) * float(not sees) * (1.0 - yw), 0.06 * sin(t * 1.3)), dt, 12.0); turn("ImpTail", Vector3(0, 0.5 * sin(t * (9.0 if spar > 0.0 else 1.7)), 0.1 * sin(t * 2.1)), dt)
