class_name Lowlight extends Field
## Hell (hell.gd), and above it the first area: nine rooms laid out by the kit's generator (art/levels/area_one.json, rooms 0 to 7 and 9), redrawn as ground in art/levels/lowlight.py, and the Hart's court at the end of them.
## You come out of your own grave in the east and walk through the graveyard into the red leaves. Nobody hurries you. The Hart can be seen across the drop long before you get to him, and the way to him is open from the first minute: nothing is locked, no ability is a key.
## What lies beside that way makes you stronger: teeth, patches for your coat, hearts, somebody who sells and talks. What you put down gets up again when you rest.
## How bright and what colour it is goes by where you stand, never by a line you cross: the next place is always already a little here.
const COLD := {"sun": 0.21, "sky": 0.095, "reach": Vector2(0.80, 0.60), "tint": Color(0.80, 0.86, 1.0)}
const WARM := {"sun": 0.37, "sky": 0.165, "reach": Vector2(1.02, 0.80), "tint": Color(0.98, 0.90, 0.78)}
## How much light a place has, and what colour the dark is in it.
const MOOD := {"landing": [0.46, Color(1.0, 0.95, 0.95)], "leaf": [0.66, Color(1.04, 0.84, 0.72)], "upper": [0.56, Color(1.0, 0.88, 0.80)], "south": [0.40, Color(0.96, 0.92, 0.94)], "middle": [0.40, Color(0.86, 0.90, 1.02)], "home": [0.86, Color(1.02, 0.92, 0.80)],
	"roost": [0.50, Color(0.90, 0.80, 1.06)], "top": [0.56, Color(1.10, 0.84, 0.70)], "yard": [0.58, Color(0.78, 1.0, 0.82)], "ring": [0.50, Color(1.06, 0.80, 0.80)], "hart": [0.46, Color(0.86, 0.90, 1.02)], "wait": [0.46, Color(0.78, 0.90, 1.10)], "graves": [0.52, Color(0.66, 0.88, 1.22)], "low": [0.46, Color(0.72, 0.80, 1.24)],
	"seats": [0.42, Color(0.70, 0.80, 1.28)], "better": [0.52, Color(0.64, 0.94, 1.18)], "poor": [0.38, Color(0.84, 0.72, 1.20)]}
const GRAVES := ["graves", "low", "seats", "better", "poor"]          # all that is graveyard
const MIST := [Vector3(0.082, 0.100, 0.118), Vector3(0.052, 0.112, 0.168)]
const NIGHT := [Vector3(0.070, 0.074, 0.084), Vector3(0.046, 0.070, 0.112)]
const LINING := 2                            # squares in one piece
const HIS := 30                              # teeth in him
var M: Dictionary
var things: Node3D
var lamps: Array[Postlamp] = []
var rings: Array[Ring] = []
var stuff: Array[Thing] = []                 # what is not alive and can be struck
var stones: Array[Whetstone] = []
var finds: Array[Find] = []
var friends: Array[Friend] = []
var jars: Jars
var teeth: Teeth
var trader: Trader
var it: Hart                                 # nobody any more, once he is dead and you have come back
var gone_t := 0.0                            # how long you have been away from him
var won_t := 0.0
var heap: Node3D                             # what you left where you fell
var where := ""
var hand := ""                               # what the mend key is for here: "coat", "buy", "talk", or nothing
var lessons := Lessons.new()
var earned_once := false                     # the first tooth of your life
var change := 0.0                            # Greed counts thirds of teeth
var glance := Vector3.INF                    # the eyes go there for a while, a third of the way. Your feet stay yours
var glance_t := 0.0
var naming := ""                             # a place you have come to for the first time
var far_t := 0.0                             # how long you have been away from whoever is up
var look_dist := 20.0
var save_t := -1.0
var colds: Array[Vector3] = []
var cold_lamps: Array[OmniLight3D] = []
var hell := Hell.new()                       # where you come from
var yard := Yard.new()                     # the graveyard, the first place up here
var grave: Grave                             # yours
var whom: Node3D                             # who would talk to you: the Tailor, or somebody down there, or somebody dead
var dead: Array[Folk] = []                   # who waits up here
var loaf: Loaf                               # a head
var page: Node3D                             # where the words of a stone hang
var stone_far := 9.0                         # and how far off it is
var read_ := -1                              # which stone you stand before

func _enter_tree() -> void:
	Game.place = "lowlight"; Game.entry = ""; Game.leap = false; Game.ember = false; litter_most = 700; super(); hell.read(self); add_child(hell); yard.read(self); add_child(yard)
	if Game.rest != null and not data.mark.rests.any(func(r: Dictionary) -> bool: return flat(r.at).distance_to(Game.rest) < 4.0): Game.rest = nearest_rest(Game.rest)
	if Game.rest == null: $Hero.position = flat(data.mark.spawn) if Game.done.has("climbed") else hell.spot(hell.data.mark.spawn)
## An old save can know a grindstone that has been moved since.
func nearest_rest(p: Vector3) -> Vector3:
	var l: Array = data.mark.rests.duplicate(); l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return flat(a.at).distance_to(p) < flat(b.at).distance_to(p)); return flat(l[0].at) + Vector3(0, 0, 1.35)
## You are in Hell.
func below() -> bool: return ($Hero as Node3D).global_position.z > Hell.FROM
func ground(p: Vector3) -> float: return hell.ground(p) if p.z > Hell.FROM else super(p)
func under(p: Vector3) -> float: var g := ground(p); return g if g > 0.0 or p.x < 160.0 or p.z > Hell.FROM else maxf(g, yard.seen(p))

func is_done(k: String) -> bool: return Game.done.has(k)
func mark_done(k: String) -> void: Game.done[k] = true; save_t = 0.4
func soon(s: float) -> Signal: return get_tree().create_timer(s, false).timeout
func solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); b.position = at + Vector3.UP * size.y * 0.5; add_child(b); return b
func place_at(p: Vector3) -> String:
	for q in hell.data.mark.places if p.z > Hell.FROM else M.places: if p.x > q.zone[0] and p.z > q.zone[1] and p.x < q.zone[2] and p.z < q.zone[3]: return q.id
	return ""
func ring_on() -> Ring:
	for r in rings: if r.closed(): return r
	return null
func hunting() -> bool: return it != null and not it.dead and not it.watching and it.state != Hart.S.SLEEP
func at_ease() -> bool: return not fighting and not over and not me.frozen and me.hp > 0 and look == Vector3.INF and not hunting() and not get_tree().paused
func hidden(p: Vector3) -> bool: return data.covers.any(func(c: Dictionary) -> bool: return not is_done("cover_" + c.name) and absf(p.x - c.zone[0]) < c.zone[2] and absf(p.z - c.zone[1]) < c.zone[3])
func found_of() -> Array: return [M.chests.filter(func(c: Dictionary) -> bool: return is_done("chest_" + c.id)).size() + M.finds.filter(func(f: Dictionary) -> bool: return is_done("found_" + f.id)).size(), M.chests.size() + M.finds.size()]

# ------------------------------------------------------------------ what stands ready
func dress() -> void:
	M = data.mark; super(); calm = 19.0; dist = 19.0; things = load("res://assets/models/lowlight_things.glb").instantiate(); teeth = Teeth.new(); add_child(teeth); teeth.setup(self)
	for g in M.groups.size(): set_group(g)
	for i in M.arenas.size(): var r := Ring.new(); add_child(r); r.setup(self, M.arenas[i], M.groups.size() + i); rings.append(r)
	for l in M.lamps: var n := Postlamp.new(); add_child(n); n.setup(self, l); lamps.append(n)
	for c in M.chests: var n := Chest.new(); add_child(n); n.setup(self, c); stuff.append(n)
	for c in M.rests: var n := Whetstone.new(); add_child(n); n.setup(self, c); stuff.append(n); stones.append(n)
	for c in M.snags: var n := Snag.new(); add_child(n); n.setup(self, c); stuff.append(n)
	for c in M.weak: var n := Weak.new(); add_child(n); n.setup(self, c); stuff.append(n)
	for f in M.finds: if not is_done("found_" + f.id): var n := Find.new(); add_child(n); n.setup(self, f); finds.append(n)
	var cage := Cage.new(); add_child(cage); cage.setup(self, M.raven); stuff.append(cage); lessons.setup(self); earned_once = Game.teeth > 0
	jars = Jars.new(); add_child(jars); jars.setup(self, M.jars); trader = Trader.new(); add_child(trader); var home_ := hell.spot(hell.data.mark.stall); M.trader.below = [home_.x, home_.z]; trader.setup(self, M.trader); hell.setup(); people(); grave = Grave.new(); add_child(grave); grave.setup(self, M.grave); stuff.append(grave); yard.setup(); burn_cold(); lay_heap()
	if not is_done("hart"): it = Hart.new(); add_child(it); it.setup(self, flat(M.hart.at)); it.woke.connect(hart_up); it.fell_dead.connect(hart_down); foes.append(it); stand_him()
	elif not is_done("found_antler"): lay_antler(flat(M.hart.mid))
	for p: String in Game.patches: if not Game.sewn.has(p) and "--have" in " ".join(OS.get_cmdline_user_args()): var r := Board.room_for(p); if not r.is_empty(): Board.sew(p, r[0], r[1])
	equip()

## The dead who wait, and a stone to hang words on.
func people() -> void:
	page = Node3D.new(); add_child(page)
	for q: Dictionary in M.dead:
		var o: Folk = Loaf.new() if q.id == "head" else Lost.new() if q.id == "body" else Waiting.new(); add_child(o); o.call("setup", self, q); dead.append(o); stuff.append(o); if o is Loaf: loaf = o
func near_dead() -> Folk:
	var best: Folk = null; if hell.on: return null
	for o in dead: if o.within and (not best or o.far / o.hears < best.far / best.hears): best = o
	return best
## The stone you stand before, if it has anything to say (art/levels/yard.py, READS).
func stone_at(p: Vector3) -> int:
	var best := -1; var l := 2.1; if hell.on: return -1
	for i in yard.data.reads.size(): var q: Array = yard.data.reads[i]; var k := Vector2(p.x - q[0], p.z - q[1] - 0.5).length(); if k < l: l = k; best = i
	stone_far = l; return best
func read_it() -> void:
	if hud.talk.on() and hud.talk.who == page: hud.talk.press(); return
	var q: Array = yard.data.reads[read_]; page.position = Vector3(q[0], 0, q[1]); hud.talk.say(page, q[3], false, 2.3 if q[2] == "gate" else 1.5, 0.0); mark_done("read_" + q[2]); Sfx.play("hgrind", -22, 0.3)
func set_group(g: int) -> void: for q in M.groups[g].who: lay(q[0], Vector3(q[1], 0, q[2]), g)
func begin() -> void:
	Sfx.loop("drums", -60)
	var play := Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--play="))
	if play: add_child(load("res://scripts/first/dev_%s.gd" % ("hell" if "--play=hell" in OS.get_cmdline_user_args() else "low")).new())
	if not is_done("arrived") and (not play or "--intro" in OS.get_cmdline_user_args()): hell.opening()
## Where the ground ends you see him for the first time, across the drop. He sees you too. That is all.
func first_sight(p: Vector3) -> void:
	if not it or not it.watching or not at_ease() or p.distance_to(it.global_position) > 22.0 or p.z > 101.0: return
	mark_done("seen_hart"); glance = it.global_position; glance_t = 5.2; await soon(1.5); get_tree().call_group("birds", "scare", it.global_position, 12.0); Sfx.play("caw", -9)
	for i in Hart.LIGHTS: if it and it.watching: it.lit = i + 1; it.flare[i] = 1.3; Sfx.play("kindle", -15, 0.15); await soon(0.16)
	await soon(1.4); if it and it.watching: it.lit = 0; Sfx.play("snuff", -10, 0.1)

## A few lights that go along with you from one blue flame to the next: they are for whoever walks about, the stones have theirs painted on.
func burn_cold() -> void:
	colds = yard.fires; for i in 3: cold_lamps.append(lamp(Vector3(-50, 1, 0), Color("#58c8f4"), 5.4, 0.0))
func cold_near(p: Vector3, d: float) -> void:
	var near_ := colds.filter(func(c: Vector3) -> bool: return c.distance_to(p) < 16.0); near_.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(p) < b.distance_to(p)); near_.resize(mini(near_.size(), 3)); var free_ := near_.duplicate()
	for l in cold_lamps: free_ = free_.filter(func(c: Vector3) -> bool: return Vector2(c.x - l.position.x, c.z - l.position.z).length() > 0.5)
	for l in cold_lamps:
		var stays: bool = near_.any(func(c: Vector3) -> bool: return Vector2(c.x - l.position.x, c.z - l.position.z).length() < 0.5); l.light_energy = move_toward(l.light_energy, 0.85 + 0.10 * sin(Air.t * 9.0 + l.position.x) if stays else 0.0, d * 1.6); l.visible = l.light_energy > 0.0
		if not stays and l.light_energy <= 0.0 and not free_.is_empty(): l.position = free_.pop_front() + Vector3(0, 0.9, 0.3)

# ------------------------------------------------------------------ what you have
## What is sewn on is what you can do.
func equip() -> void:
	var on := func(k: String) -> bool: return Board.has(k)
	me.reach_more = 1.18 if on.call("long") else 1.0; me.wind_less = 0.62 if on.call("wrist") else 1.0; me.edge_dash = on.call("edge"); me.thirst = 1.45 if on.call("thirst") else 1.0; me.gulp_fast = 0.5 if on.call("draught") else 1.0
	me.last_stand = on.call("last"); me.follow = on.call("after"); me.quick = 1.13 if on.call("spurs") else 1.0; me.dash_more = 1.22 if on.call("antler") else 1.0; me.hour_known = is_done("found_hour")
	throw_more = int(on.call("throw")); burst_more = on.call("burst"); split_more = on.call("split"); spite = on.call("spite")
	if is_done("found_raven") and friends.is_empty(): befriend(me.global_position + Vector3(-3, 4, -2))
	var n: int = Hunter.FULL + M.finds.filter(func(f: Dictionary) -> bool: return f.kind == "heart" and is_done("found_" + f.id)).size() + int(is_done("bought_heart")) + int(is_done("found_antler"))
	if n != me.hearts: me.hearts = n; me.hp = n; me.hp_changed.emit(n); hud.hurt = 0.0
func befriend(p: Vector3) -> void: var f := Friend.new(); add_child(f); f.setup(self, friends.size(), p); friends.append(f)
func share_of(n: int) -> int:
	if n < 1 or not Board.has("greed"): return n
	change += n / 3.0; var more := int(change + 0.001); change -= more; return n + more
func earn(n: int) -> void: Game.teeth += n; hud.add_teeth(n); earned_once = true; save_t = maxf(save_t, 1.5)
func paid(p: Vector3, n: int) -> void: teeth.burst(p, share_of(n))

## A thing you can have, as it lies there.
func show_of(kind: String, what := "") -> Node3D:
	var n: Node3D = things.get_node({"lining": "Lining", "heart": "Heart", "hour": "Blade", "map": "Map"}.get(kind, "Patch")).duplicate(); n.transform = Transform3D(); var h := Node3D.new(); h.add_child(n)
	if kind == "patch": var s := Board.sign_of(what, 0.21); h.add_child(s); s.position = Vector3(0, 0, 0.09)
	return h
## What a thing is, what it is called, and what it does. A card says the same whether it lies on a counter or is yours already.
func about(kind: String, what := "") -> Array:
	match kind:
		"patch": return ["A patch for your coat, %s" % ["", "one square", "two squares", "three squares", "four squares", "five squares"][Board.PATCHES[what].cells.size()], Board.PATCHES[what].name, Board.PATCHES[what].does]
		"lining": return ["More room in your coat", "Lining", "Two squares more to sew patches on."]
		"heart": return ["For good", "A Heart", "One more wound before you fall."]
		"hour": return ["For good", "The Broken Blade", "Fill the flask with blood and spill all of it: the world stands still, and you do not."]
		"map": return ["For good", "The Tailor's Map", "All the ground there is, and where the jaws lie."]
	return ["", "", ""]
## It is yours: its name, what it does, and what became of it.
func gain(kind: String, what: String) -> Array:
	var a := about(kind, what); var c := [a[1], a[2], ""]
	match kind:
		"patch":
			if what not in Game.patches: Game.patches.append(what)
			var r := Board.room_for(what); c[2] = "Your coat is full. What comes off for it?"
			if not r.is_empty(): Board.sew(what, r[0], r[1]); c[2] = "It is sewn into your coat already, and it works from now on."
		"lining": Game.spare += LINING; c[2] = "Choose where they go."
		"heart": c[2] = "And you are whole again."
		"hour": c[2] = "Tap HOUR when the flask is full." if hud.touch else "Press F when the flask is full."
		"map": show_all(); c[2] = "Tap the small map to open it." if hud.touch else "M opens it."
	equip(); return c
## What does not find room by itself, and every new square, is yours to place, there and then.
func sew_new(d: Dictionary) -> void:
	var id: String = d.get("what", ""); if d.kind == "lining": await open_coat()
	elif d.kind == "patch" and not Board.has(id): await open_coat(id)
func show_all() -> void:
	var img: Image = Game.seen.lowlight
	for y in img.get_height(): for x in img.get_width(): var p := Vector3(x + 0.5, 0, y + 0.5); if img.get_pixel(x, y).r < 0.62 and ground(p) > -1.6 and not hidden(p): img.set_pixel(x, y, Color(0.62, 0.62, 0.62))
	Chart.inks.lowlight.update(img)

## You hold it up, the world waits, and one sentence says what it does.
func take(d: Dictionary, n: Node3D, from: Vector3) -> void:
	var c := gain(d.kind, d.get("what", "")); me.frozen = true; me.holding = true; me.velocity = Vector3.ZERO; me.facing = Vector3(0, 0, 1); me.guard = 9.0; look = me.global_position + Vector3(0, 0, 0.9); look_dist = 11.5; Sfx.play("keepsake", 2, 0.02); Fx.burst(from + Vector3.UP, Color("#ffb45e"), 26, 4.5, 0.045, Vector3.UP, 90.0, -1.0, 1.0)
	if n: var tw := n.create_tween(); tw.tween_property(n, "global_position", me.global_position + Vector3(0, 2.25, 0.15), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); n.rotation = Vector3.ZERO
	await soon(0.5)
	if d.id == "antler": c[2] = "And one heart more. " + c[2]
	hud.show_gift(c[0], c[1], c[2], d.kind, d.get("what", "")); await hud.gift_shut
	if n: Sfx.play("whome", -2, 0.05); var tw := n.create_tween().set_parallel(); tw.tween_property(n, "global_position", me.global_position + Vector3.UP, 0.28).set_ease(Tween.EASE_IN); tw.tween_property(n, "scale", n.scale * 0.1, 0.28).set_ease(Tween.EASE_IN); tw.chain().tween_callback(n.queue_free)
	me.holding = false; look = Vector3.INF; mark_done("took_" + d.id); await sew_new(d); me.frozen = false; me.guard = 1.0
	if d.id == "antler": await soon(1.2); the_end()

## The cage is open. It circles you once, and then it says what it is good for.
func freed(p: Vector3) -> void:
	befriend(p); me.guard = maxf(me.guard, 2.0); await soon(1.7); if not me.hp > 0 or over: return
	me.frozen = true; me.velocity = Vector3.ZERO; look = me.global_position + Vector3(0, 0, 0.9); look_dist = 13.0
	hud.show_gift("The Raven", "It stays with you. In a fight it drops on one of them now and then and knocks it flat.", "And it cannot keep a secret: when something is hidden close by, it flies there and shouts.", "raven"); await hud.gift_shut; look = Vector3.INF; me.frozen = false; me.guard = 1.0
## What is hidden near p, or lies there and has never been seen: the raven knows.
func secret_near(p: Vector3, far: float) -> Vector3:
	var best := Vector3.INF; var l := far
	for q: Dictionary in M.finds.filter(func(f: Dictionary) -> bool: return not is_done("found_" + f.id) and not is_done("saw_" + f.id)) + M.chests.filter(func(c: Dictionary) -> bool: return not is_done("chest_" + c.id) and not is_done("saw_" + c.id)): var at := flat(q.at); if at.distance_to(p) < l: l = at.distance_to(p); best = at
	return best

# ------------------------------------------------------------------ resting, sewing, buying
func at_hand() -> bool: return hand != ""
func hand_word() -> String: return {"coat": "COAT", "buy": "BUY", "talk": "TALK", "read": "READ", "next": "NEXT", "down": "DOWN", "up": "UP"}.get(hand, "MEND")
func use() -> void:
	if hand == "coat": open_coat()
	elif hand == "buy": trader.buy()
	elif hand == "talk": whom.answer()
	elif hand == "read": read_it()
	elif hand == "next": hud.talk.press()
	elif hand == "down": go_down()
	elif hand == "up": go_up()
func _unhandled_input(e: InputEvent) -> void: if e.is_action_pressed("mend") and not e.is_echo() and hand != "": use()
func open_coat(fresh := "") -> void:
	mark_done("knows_coat"); await hud.show_coat(fresh); equip(); save_t = 0.1
func whats_near(p: Vector3) -> void:
	hand = ""; whom = null; if hell.playing and hud.talk.on(): hand = "next"; return
	if not at_ease(): return
	var thirsty: bool = not hell.on and me.blood >= Hunter.GULP and me.hp < me.hearts and not hud.talk.on() and not stones.any(func(s: Whetstone) -> bool: return s.here(p) or s.at_crack(p))
	if not trader.near_.is_empty(): hand = "buy"
	elif trader.within: hand = "talk"; whom = trader
	elif hell.near_one(): hand = "talk"; whom = hell.near_one()
	elif thirsty: pass          # whoever could do with a drink gets one first. The dead can wait
	elif near_dead() and not (stone_at(p) >= 0 and stone_far < near_dead().far): hand = "talk"; whom = near_dead()
	elif stones.any(func(s: Whetstone) -> bool: return s.at_crack(p)): hand = "down"
	elif stones.any(func(s: Whetstone) -> bool: return s.here(p)): hand = "coat"
	elif hell.on and is_done("climbed") and p.distance_to(hell.spot(hell.data.mark.gate)) < 2.0: hand = "up"
	elif stone_at(p) >= 0: hand = "read"; read_ = stone_at(p)
func rest_at(o: Whetstone) -> void:
	var down := alive().size() < pack.size(); me.frozen = true; if not hell.on: set_rest(keep(o.position + Vector3(0, 0, 1.35), 0.7))
	hud.fade_to(1.0, 0.8); await soon(1.7)
	all_back(); me.hp = me.hearts; me.hp_changed.emit(me.hp); hud.hurt = 0.0; me.guard = 0.0; Sfx.play("heal", -8, 0.03); hud.fade_to(0.0, 1.1); await soon(0.5); me.frozen = false; Game.save(); if hell.on: return
	if not is_done("rested"): mark_done("rested"); await soon(0.8); hud.tell("If you fall, you wake here.", 4.2)
	elif down and not is_done("told_up"): mark_done("told_up"); await soon(0.8); hud.tell("Your wounds have closed. What you put down has got up again.", 4.6)
func set_rest(p: Vector3) -> void: Game.rest = p; save_t = 0.4
## Where the way up lets you out: at the stone you rested at last, or out of your grave.
func wake() -> Vector3: return Game.rest if Game.rest != null else flat(M.spawn)
## All at once you stand somewhere else. Only ever in the dark.
func put_me(p: Vector3, way := Vector3(0, 0, -1)) -> void:
	me.stand_up(p); me.facing = way; me.aim = way; me.model.rotation.y = atan2(way.x, way.z); lead = Vector3.ZERO; look = Vector3.INF; showing = false; focus = p; where = ""; if hell.on != below(): hell.turn(below())
	dist = calm; for f in friends: f.position = p + Vector3(-2, 3, -1); f.go(Friend.S.FLY)
## Down through the crack beside a grindstone: home is one press away from everywhere you can rest.
func go_down() -> void:
	var o: Whetstone = stones.filter(func(s: Whetstone) -> bool: return s.at_crack(me.global_position))[0]; set_rest(keep(o.position + Vector3(0, 0, 1.35), 0.7)); me.frozen = true; me.guard = 9.0; hud.talk.hush(); Sfx.play("soil", -5, 0.05); Fx.shake(0.3); Fx.dust(o.crack_spot(), 14, 2.6); await hud.fade_to(1.0, 0.7).finished
	all_back(); put_me(hell.spot(hell.data.mark.land)); me.frozen = true; await soon(0.5); hud.fade_to(0.0, 1.2); await soon(0.4); me.frozen = false; Game.save(); hell.welcome(false)
## And up again. The first time it is your own grave you come out of.
func go_up() -> void:
	if me.frozen: return
	me.frozen = true; me.guard = 9.0; hud.talk.hush(); Sfx.play("dig", -4, 0.05); await hud.fade_to(1.0, 0.8).finished
	if not is_done("climbed"): mark_done("climbed"); mark_done("arrived"); await grave.rise(); Game.save(); return
	put_me(wake()); me.frozen = true; await soon(0.6); hud.fade_to(0.0, 1.2); Sfx.play("soil", -9, 0.05); Fx.dust(me.global_position, 12, 2.4); await soon(0.4); me.frozen = false; Game.save()
## Everything you put down gets up again.
func all_back() -> void:
	teeth.gather(); bolts.clear(); fighting = false; far_dash = true; for r in rings: r.reset()
	for g in M.groups.size(): put_back(g)
	jars.mend(me.global_position); if it and not it.dead: it.reset(true); stand_him()
	elif it: foes.erase(it); it.queue_free(); it = null

var showing := false                         # the camera is somewhere else for a moment, and nothing else is on the screen
func show_place(p: Vector3, far: float, time: float) -> void: look = p; look_dist = far; showing = true; me.guard = maxf(me.guard, time + 0.6); await soon(time); showing = false; if look == p: look = Vector3.INF
func found(_n: String) -> void: if not is_done("knows_leaves"): mark_done("knows_leaves"); hud.tell("Some leaves hide more than the ground.", 3.6)

# ------------------------------------------------------------------ fights
func awake_here() -> bool: return not get_tree().paused and look == Vector3.INF and not ring_on() and not hunting()
func one_less(o: Small) -> void:
	super(o); if o.group >= M.groups.size() or hunting(): return                       # the ring counts its own
	if not alive().any(func(q: Small) -> bool: return q.up() or q.delay > 0.0): fighting = false
func ring_won(r: Ring) -> void: fighting = false; me.guard = maxf(me.guard, 1.0); await soon(0.35); teeth.burst(r.last + Vector3.UP * 0.6, share_of(int(r.d.pays)), Vector3.ZERO, 1.2)
func forget(o: Small) -> void: pack.erase(o); foes.erase(o); o.sweep_up()
func put_back(g: int) -> void:
	for o in pack.duplicate(): if o.group == g: forget(o)
	set_group(g)
## A mark on the stone where something is about to come down.
func omen(p: Vector3, r: float, time: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * r * 2.0; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/omen.gdshader"); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p + Vector3.UP * 0.055
	var tw := m.create_tween(); tw.tween_method(func(v: float) -> void: s.set_shader_parameter("life", v), 0.0, 1.0, time); tw.tween_interval(0.06); tw.tween_callback(m.queue_free); return m

# ------------------------------------------------------------------ the Hart
## From the graves in the east you see him standing in the mist, across the drop. Once you have come round, he is in his court, and asleep.
func stand_him(far: bool = me.global_position.x > 183.0) -> void:
	it.home = flat(M.hart.watch if far else M.hart.at); it.reset(true); it.watching = far; gone_t = 0.0
	if far: it.collision_layer = 0; it.facing = Vector3(0.94, 0, 0.34).normalized(); it.model.rotation.y = atan2(it.facing.x, it.facing.z)
func rouse() -> void:
	if not it or it.state != Hart.S.SLEEP or it.watching: return
	it.asleep = false; it.go(Hart.S.WAKE); get_tree().call_group("birds", "scare", it.global_position, 40.0); Sfx.play("flap", -3); Sfx.play("caw", -5); Sfx.play("creak", -4); hud.banner("The Hart", "", 1.0)
func hart_up() -> void: fighting = true; over = false; clock = 0.0; act_t = 0.0; far_dash = false
func hart_down() -> void:
	fighting = false; far_dash = true; mark_done("hart"); bolts.scatter(); me.guard = 5.0; loud = 0.0; won_t = 3.2; Sfx.play("lastbreath", 3, 0.0); Fx.hitstop(320); Fx.slow(0.22, 1.1); Fx.shake(0.9); hud.panel_a = 2.4; Air.shock(it.global_position, 1.4)
	if quiet: print("LOW hart dead time=%.1f hearts=%d/%d hits=%d by=%s" % [clock, me.hp, me.hearts, me.stats.hits, me.stats.by])
	var p := it.global_position; p.y = 0; await soon(2.4); if not me.hp > 0: return
	p = keep(it.global_position * Vector3(1, 0, 1), 1.5); teeth.burst(p + Vector3.UP, share_of(HIS), Vector3.ZERO, 1.25); await soon(0.5); lay_antler(p)
func lay_antler(p: Vector3) -> void: var f := Find.new(); add_child(f); f.setup(self, {"id": "antler", "kind": "patch", "what": "antler", "at": [p.x, p.z], "chest": true}); finds.append(f)
func blame() -> String: return culprit if culprit != "" else it.doing() if hunting() else "shot"
## As far as it goes for now, and said plainly.
func the_end() -> void:
	if is_done("ended"): return
	mark_done("ended"); me.frozen = true; hud.show_gift("He Is Down", "The way on is not built yet. All of Lowlight is still open, for as long as you like.", ""); await hud.gift_shut; me.frozen = false

# ------------------------------------------------------------------ what your sword and what you throw do to things
func sword(p: Vector3, dir: Vector3, far: float, arc: float, great: bool, struck_: Dictionary) -> void:
	jars.sweep(p, far - 0.3, dir, arc)
	for o in stuff:
		if o.over or struck_.has(o): continue
		var v := o.position - p; v.y = 0; if o.away(p) > far - 0.55 or o.away(p) > 0.35 and rad_to_deg(dir.angle_to(v)) > arc: continue
		struck_[o] = true; o.struck(dir, great)
## The long cut goes through everything in its way but a grindstone.
func cut_things(a: Vector3, b: Vector3, dir: Vector3) -> bool:
	var hit_ := false
	for o in stuff:
		if o.over or o is Whetstone or not o.visible: continue
		var c := Geometry3D.get_closest_point_to_segment(o.position, a, b + dir * 1.0); if Vector2(o.position.x - c.x, o.position.z - c.z).length() < o.girth + 0.7: o.struck(dir, true); hit_ = true
	return hit_
func swallow(p: Vector3) -> bool: return hell.on and hell.swallow(p)
func brush_by(p: Vector3, r: float, dir: Vector3) -> void:
	jars.sweep(p, r, dir); for o in stuff: if not o.over and o.away(p) < r - 0.2: o.hit_by(dir)
func dash_over(p: Vector3, way: Vector3) -> void: jars.sweep(p + way * 0.45, 0.62, way)
func stone_hit(what: Object, b: Bolts.Bolt) -> void: if what.has_meta("jar"): jars.smash(what.get_meta("jar"), b.v.normalized())
## A heap that was only a heap. Now and then somebody has hidden something in it.

# ------------------------------------------------------------------ falling, and getting up
func on_died() -> void:
	Game.killer = slayer(); fighting = false; over = true; me.frozen = true; teeth.gather(); Game.deaths += 1; var n := ceili(Game.teeth / 2.0)
	if n > 0: Game.left = [me.firm.x, me.firm.z, n]; Game.teeth -= n
	await get_tree().create_timer(1.25, true, false, true).timeout; await hud.fade_to(1.0, 0.35).finished
	if quiet: print("LOW died in %s, by %s" % [place_at(me.global_position), me.stats.by])
	come_back(); await get_tree().create_timer(0.15, true, false, true).timeout; hud.fade_to(0.0, 0.5); Game.save()
	if below(): hell.welcome(true); return
	if n > 0 and not is_done("knows_heap"): mark_done("knows_heap"); await soon(0.8); hud.tell("Half your teeth lie where you fell. Go and get them.", 4.0)
## Who it was, for somebody who will want to know.
func slayer() -> String:
	if hunting(): return "hart"
	var o: Creature = hitter if is_instance_valid(hitter) else null
	if culprit == "": for q: Small in pack: if q.up() and (q is Wick or q is Hermit) and (not o or not (o is Wick or o is Hermit) or q.global_position.distance_to(me.global_position) < o.global_position.distance_to(me.global_position)): o = q          # a shot
	return "sow" if o is Sow else "wick" if o is Wick else "burr" if o is Burr else "mock" if o is Mock else "hermit" if o is Hermit else ""
## Up again at the last stone you struck. Only the first fall of all lands you before the throne once more.
func come_back() -> void:
	over = false; loud = 0.0; clock = 0.0; var home_ := not is_done("fell"); mark_done("fell"); put_me(hell.spot(hell.data.mark.land) if home_ else wake()); all_back(); lay_heap()
func lay_heap() -> void:
	if heap: heap.queue_free(); heap = null
	if Game.left.size() != 3: return
	heap = Node3D.new(); add_child(heap); heap.position = keep(flat(Game.left), 0.5)
	for i in mini(14, 5 + int(Game.left[2]) / 4): var m := MeshInstance3D.new(); m.mesh = (things.get_node("Tooth%d" % (i % 3)) as MeshInstance3D).mesh; heap.add_child(m); m.position = Vector3(randf_range(-0.42, 0.42), 0.07 + 0.05 * (i % 3), randf_range(-0.3, 0.3)); m.rotation = Vector3(PI * 0.5, randf() * TAU, randf() * 0.6); m.scale = Vector3.ONE * 1.15
	var l := lamp(Vector3.ZERO, Color("#ffcf8a"), 3.8, 0.9); l.reparent(heap, false); l.position = Vector3(0, 0.9, 0.3)
func pick_heap(p: Vector3) -> void:
	if not heap or p.distance_to(heap.position) > 1.5 or me.hp < 1 or over: return
	var n := int(Game.left[2]); Game.left = []; teeth.burst(heap.position + Vector3.UP * 0.2, n); heap.queue_free(); heap = null; Sfx.play("keepsake", -6, 0.05); hud.tell("Yours again.", 1.4); save_t = 0.4

func _physics_process(d: float) -> void:
	if not me or still or not jars: return
	Game.played += d; glance_t = maxf(0.0, glance_t - d); beat(d); for r in rings: r.tick(d)
	var p := me.global_position; var at := place_at(p); whats_near(p); pick_heap(p)
	if at != "" and at != where:
		where = at; naming = "" if is_done("seen_" + at) else at
	if naming != "" and at_ease() and glance_t <= 0.0: name_it()
	if hell.on and at_ease() and p.distance_to(hell.top()) < 1.5: go_up()
	if it and not hell.on: him(p, d); if not is_done("seen_hart"): first_sight(p)
	# whoever is up and has lost you goes home, and about its own business
	if not ring_on():
		var up := pack.filter(func(o: Small) -> bool: return o.up() and o.group < M.groups.size()); far_t = far_t + d if not up.is_empty() and up.all(func(o: Small) -> bool: return o.global_position.distance_to(p) > (16.0 if o.sees() else 12.0)) else 0.0
		if far_t > 2.6: far_t = 0.0; for o in up: o.forgets(); fighting = hunting()
	lessons.tick(d); if save_t > -1.0: save_t -= d; if save_t <= 0.0: save_t = -1.0; Game.save()
## Where you are is said in peace, never over a fight.
func name_it() -> void:
	mark_done("seen_" + naming); var l: Array = (M.places + hell.data.mark.places).filter(func(q: Dictionary) -> bool: return q.id == naming); naming = ""
	if not l.is_empty() and l[0].name != "": hud.place_name(l[0].name)
func him(p: Vector3, d: float) -> void:
	won_t = maxf(0.0, won_t - d); if it.dead: return
	if it.state == Hart.S.SLEEP:
		if it.watching and p.x < 160.0: stand_him(false)
		elif not it.watching and p.x > 183.0: stand_him(true)
		elif not it.watching and p.distance_to(it.global_position) < 5.6: rouse()
		return
	var z: Array = M.hart.zone; var out := maxf(maxf(z[0] - p.x, p.x - z[2]), maxf(z[1] - p.z, p.z - z[3])); gone_t = gone_t + d if out > 2.0 and me.hp > 0 else 0.0            # you have walked out on him
	if gone_t > 2.6: gone_t = 0.0; fighting = false; far_dash = true; bolts.scatter(); it.reset(true); stand_him()

## Is this a moment for a new lesson? Not while you are down, asleep, or looking at something.
func quiet_enough() -> bool: return not over and not me.frozen and me.hp > 0 and look == Vector3.INF and not hunting() and not get_tree().paused
## Where the eyes go when nothing is up: to the counter while you stand before it, to him when you see him first, and to whoever is about its business over there, long before it sees you.
func view(p: Vector3) -> Array:
	if hell.on: return hell.view(p)
	var v := view_of(p); return v if v else super(p)
func view_of(p: Vector3) -> Array:
	if glance_t > 0.0: return [((glance - p) * 0.52).limit_length(9.8) * smoothstep(0.0, 1.0, glance_t), calm + 7.6 * smoothstep(0.0, 1.0, glance_t), 1.5]
	# half a chapel on a rock: from the stones in the rift you see all of it
	var c := p - yard.chapel; var far_ := smoothstep(13.0, 16.5, c.z) * (1.0 - smoothstep(25.0, 29.0, c.z)) * (1.0 - smoothstep(12.0, 18.0, absf(c.x))); var at_ := smoothstep(0.0, 1.5, c.z) * (1.0 - smoothstep(8.0, 11.0, c.z)) * (1.0 - smoothstep(7.0, 10.0, absf(c.x)))
	if far_ > 0.02: return [Vector3(-c.x * 0.45, 0, -10.0) * far_, lerpf(calm, 33.0, far_), 1.3]
	if at_ > 0.02: return [Vector3(-c.x * 0.5, 0, -2.4) * at_, lerpf(calm, 23.0, at_), 1.6]
	var q := p - trader.position; if q.z < 0.8 or q.z > 10.0 or absf(q.x) > 9.0: return []
	var k := (1.0 - smoothstep(5.0, 10.0, q.z)) * (1.0 - smoothstep(6.0, 9.0, absf(q.x))); return [Vector3(-q.x * 0.66, 0, 2.5 - q.z) * k, lerpf(calm, 18.2, k), 2.0]

# ------------------------------------------------------------------ what you see
func track(d: float) -> void:
	if not me or not jars: super(d); return
	if hell.on != below(): hell.turn(below())
	var r := ring_on(); var s := d / maxf(Engine.time_scale, 0.2)
	if look != Vector3.INF: dist = lerpf(dist, look_dist, 1.0 - exp(-2.6 * s)); aim_camera(look, dist, d, 3.4); lead = focus - me.global_position; lit_round()
	elif r:                                   # all of the ring you can have
		var p := me.global_position; p.y = 0; var pull := (r.mid - p) * Vector3(0.34, 0, 0.42) + me.aim * 0.5; lead = lead.lerp(pull, 1.0 - exp(-3.0 * s)); dist = lerpf(dist, 20.6 - (1.6 if me.mode == Hunter.M.CUT else 0.0), 1.0 - exp(-2.4 * s)); aim_camera(p + lead + Vector3(0, 0, -0.3), dist, d, 7.0); lit_round()
	elif hunting() or it and won_t > 0.0: track_him(d)
	else: track_small(d)
	if hell.on: hell.colour(focus)
	else: colour(focus, d); cold_near(me.global_position, d)
## The same picture he always had.
func track_him(d: float) -> void:
	var p := me.global_position; p.y = 0; var v := it.global_position - p; v.y = 0; var c := 1.0 - smoothstep(10.0, 17.0, v.length()); var pull := v.limit_length(9.0) * 0.36 * c; lead = lead.lerp(pull, 1.0 - exp(-3.2 * d)); zoom = NEAR + 3.4 * c * smoothstep(4.0, 10.0, v.length())
	if it.state != Hart.S.WAKE and me.mode == Hunter.M.CUT or me.ready_cut > 0.0 and Engine.time_scale < 0.5: zoom -= 1.3
	if won_t > 0.0 and it.model.visible: lead = lead.lerp((v.limit_length(12.0) * 0.92 + Vector3(0, 0, 0.9)), 1.0 - exp(-7.0 * d / maxf(Engine.time_scale, 0.2))); zoom = NEAR - 1.6                # look what you did
	if it.state == Hart.S.WAKE: lead = lead.lerp(v * 0.56 + Vector3(0, 0, -1.3), 1.0 - exp(-4.0 * d)); zoom = NEAR - 0.6 + maxf(0.0, v.length() - 5.0) * 0.95
	dist = lerpf(dist, zoom, 1.0 - exp(-2.4 * d)); aim_camera(p + lead + Vector3(0, 0, -0.5), dist, d, 7.0); lit_round()
func danger() -> float: return 1.0 if hunting() and (fighting or it.t > 1.0) else maxf(super(), 0.62 if ring_on() else 0.0)
func _process(d: float) -> void:
	super(d); if not still and me and Sfx.loops.has("drums"): Sfx.loops.drums.pitch_scale = 1.0 + 0.05 * float(hunting() and it.low() and fighting)

## Every place reaches a little beyond itself, so that the next one is already there when you walk towards it. Going back, the same.
func colour(p: Vector3, _d: float) -> void:
	var sum := 0.0; var b := 0.0; var c := Vector3.ZERO; var graves := 0.0
	for q in M.places:
		var z: Array = q.zone; var l := Vector2(maxf(0.0, maxf(z[0] - p.x, p.x - z[2])), maxf(0.0, maxf(z[1] - p.z, p.z - z[3]))).length(); if q.id in GRAVES: graves = maxf(graves, 1.0 - smoothstep(0.0, 42.0, l))
		var k := pow(maxf(0.0, 1.0 - l / 13.0), 2.0) + 1e-5; var m: Array = MOOD[q.id]; sum += k; b += k * float(m[0]); c += Vector3(m[1].r, m[1].g, m[1].b) * k
	b /= sum; c /= sum; var own := Color(c.x, c.y, c.z).lerp(MOOD.graves[1], graves * 0.85); var warm := (WARM.tint as Color) * Color.WHITE.lerp(own, 0.35); var k := b * (1.0 - 0.6 * graves)
	sun.light_energy = lerpf(COLD.sun, WARM.sun, b); sun.light_color = ((COLD.tint as Color) * own).lerp(warm, k); sun.light_color.a = 1.0; env.ambient_light_energy = lerpf(COLD.sky, WARM.sky, b); light_r = COLD.reach.lerp(WARM.reach, b)
	env.ambient_light_color = Color(0.70, 0.76, 0.94).lerp(Color(0.50, 0.74, 1.08), graves); var y := Yard.dusk(p); yard.colour(y); yard.visible = p.x > 128.0; var m: Vector3 = MIST[0].lerp(MIST[1], graves).lerp(Yard.MIST, y); if m.distance_to(air_mist) < 0.0004: return
	air_mist = m; air_night = NIGHT[0].lerp(NIGHT[1], graves).lerp(Yard.NIGHT, y); RenderingServer.global_shader_parameter_set("mist_col", air_mist); RenderingServer.global_shader_parameter_set("night_col", air_night); var col := Color(m.x, m.y, m.z); var b_ := m.lerp(Yard.BEHIND, y); env.background_color = Color(b_.x, b_.y, b_.z); abyss.albedo_color = col
