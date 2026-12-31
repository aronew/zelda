class_name Lessons
## What it is good to know: one thing at a time, said where it is first needed, and it stays until you have done it. Then it is never said again.
const ORDER := ["teeth", "walk", "strike", "jaw", "cage", "snag", "dodge", "dash", "great", "back", "drink", "rest", "coat", "hour"]
## What stands there: the keys (a mouse, a mouse held down, or a cap with a letter), and the sentence. On a phone the sentence names the button.
const SAYS := {
	"walk": [["W", "A", "S", "D"], "Walk", "Walk with your left thumb"],
	"strike": [["mouse"], "Strike", "STRIKE is the sword"],
	"jaw": [["mouse"], "A jaw, shut tight. Strike it", "A jaw, shut tight. STRIKE it"],
	"cage": [["mouse"], "Strike the cage", "STRIKE the cage"],
	"snag": [["mouse"], "It leans right out over the drop. Strike it", "It leans right out over the drop. STRIKE it"],
	"dodge": [["Space"], "Dash. While you do, nothing can hurt you", "DASH. While you do, nothing can hurt you"],
	"dash": [["Space"], "Dash. It carries you over a gap", "DASH. It carries you over a gap"],
	"great": [["hold"], "Hold, then let go: the sword goes all the way round", "Hold STRIKE, then let go: the sword goes all the way round"],
	"back": [["mouse"], "What it spits at you can be struck back", "What it spits at you can be struck back"],
	"drink": [["E"], "Hold to drink. A third of the blood mends a heart", "Hold MEND to drink. A third of the blood mends a heart"],
	"rest": [["mouse"], "Strike the grindstone to rest. Here you wake if you fall", "STRIKE the grindstone to rest. Here you wake if you fall"],
	"coat": [["E"], "A frame to sew at. Open your coat", "A frame to sew at. Tap COAT"],
	"hour": [["F"], "The flask is full. Spill it, and the world stands still", "The flask is full. Tap HOUR, and the world stands still"],
	"teeth": [[], "Teeth. Out here they are money", "Teeth. Out here they are money"]}
const FIGHTS := ["strike", "dodge", "great", "back", "hour"]           # these may stand there while something is up; the others only in peace
var w: Lowlight
var now := ""                      # which one is up
var t := 0.0                       # for how long
var not_ := 0.0                    # how long it has not been needed any more
var rest := 2.6                    # nothing new before this has passed
var walked := 0.0
var awake := 0.0                   # how long you have been here, with your eyes open
var crossed := false
var over := false
var look_t := 0.0
var gap := false                   # there is one close by that a dash would carry you over
var fight_dash := 0
var dashes := 0
var just := ""                     # what you have just learned, for a moment

func setup(w_: Lowlight) -> void: w = w_
func knows(id: String) -> bool: return w.is_done("knows_" + id)
func tick(d: float) -> void:
	var me := w.me; awake += d; rest -= d; look_t -= d; if me.velocity.length() > 1.0: walked += d
	if me.mode == Hunter.M.DASH and w.ground(me.global_position) < -0.1: over = true
	elif over and me.mode == Hunter.M.RUN: over = false; crossed = true
	elif me.mode == Hunter.M.FALL: over = false
	if int(me.stats.dashes) != dashes: if int(me.stats.dashes) > dashes and w.fighting: fight_dash += 1
	dashes = int(me.stats.dashes); if look_t < 0.0: look_t = 0.3; gap = not knows("dash") and gap_near(me.global_position)
	for id: String in ORDER:
		if knows(id) or not learned(id): continue
		w.mark_done("knows_" + id); if now == id: just = id; now = ""; rest = 1.6; Sfx.play("fit", -14, 0.05)
	if now != "":
		t += d; not_ = 0.0 if wanted(now) else not_ + d; if not_ > 0.9 and t > 2.6: now = ""; rest = 0.7
		return
	if rest > 0.0 or not w.quiet_enough(): return
	for id: String in ORDER: if not knows(id) and (not w.fighting or id in FIGHTS) and wanted(id): now = id; t = 0.0; not_ = 0.0; return
func beside(kind: Variant, far: float) -> bool: return w.stuff.any(func(o: Thing) -> bool: return is_instance_of(o, kind) and not o.over and o.away(w.me.global_position) < far)
func up_near(far: float) -> int: return w.pack.filter(func(o: Small) -> bool: return o.up() and o.global_position.distance_to(w.me.global_position) < far).size()
func wanted(id: String) -> bool:
	var me := w.me
	match id:
		"teeth": return w.earned_once
		"walk": return awake > 6.0
		"strike": return up_near(8.0) > 0 or beside(Whetstone, 1.9) or w.hell.asks() == "strike"
		"jaw": return beside(Chest, 3.2)
		"cage": return beside(Cage, 3.2)
		"snag": return w.stuff.any(func(o: Thing) -> bool: return o is Snag and not o.over and o.away(me.global_position) < 3.0 and (not o.d.has("after") or w.is_done(o.d.after)))
		"dodge": return w.fighting and int(me.stats.hits) > 0 and up_near(10.0) > 0 or w.hell.asks() == "dodge"
		"dash": return gap
		"great": return w.fighting and up_near(7.0) > 1 and int(me.stats.blows) > 5 or w.hell.asks() == "great"
		"back": return knows("dodge") and w.pack.any(func(o: Small) -> bool: return o is Wick and o.up() and o.global_position.distance_to(me.global_position) < 9.0)
		"drink": return me.blood >= Hunter.GULP and me.hp < me.hearts and not w.at_hand()
		"rest": return beside(Whetstone, 3.0) and w.home > 0 and not w.hell.on
		"coat": return w.hand == "coat" and (not Game.patches.is_empty() or Game.spare > 0)
		"hour": return me.hour_known and me.blood >= Hunter.FLASK and w.fighting
	return false
func learned(id: String) -> bool:
	var me := w.me
	match id:
		"teeth": return now == "teeth" and t > 7.0
		"walk": return walked > 1.0
		"strike": return int(me.stats.blows) > 1
		"jaw": return w.M.chests.any(func(c: Dictionary) -> bool: return w.is_done("chest_" + c.id))
		"cage": return w.is_done("found_raven")
		"snag": return w.is_done("felled_tree") or w.is_done("felled_hart")
		"dodge": return fight_dash > 1 or w.is_done("imp_taught")
		"dash": return crossed
		"great": return int(me.stats.greats) > 0
		"back": return int(me.stats.back) > 0
		"drink": return int(me.stats.mends) > 0
		"rest": return w.is_done("rested")
		"hour": return int(me.stats.hours) > 0
	return false                                             # the coat is learned when it opens
## Is there a drop close by with ground behind it, no further than a dash carries?
func gap_near(p: Vector3) -> bool:
	for k in 12:
		var v := Vector3(0, 0, 1).rotated(Vector3.UP, k * TAU / 12.0); if w.ground(p + v * 1.5) > 0.0 and w.ground(p + v * 2.3) > 0.0: continue
		if w.ground(p + v * 4.6) > 0.5 and w.ground(p + v * 5.2) > 0.3 and w.empty(p + v * 4.6) and w.empty(p + v * 1.2): return true
	return false
