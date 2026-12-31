class_name FirstHud extends Hud
## Your hearts, the blood in the flask, and a mark where you aim. Nothing else.
var o := Control.new()
var panel_rect: ColorRect
var ending := 0                 # 1 it fell, 2 you did
var end_a := 0.0
var held := 0.0
var panel_a := 0.0
var hour := 0.0                 # the red hour: the picture is ink on paper
var hour_a := 0.0
var beat := 0.0                 # the aim mark flinches when a blow lands
var beat_hard := false
var gulp := 0.0                 # another third of the flask is full
var blood_lag := 0.0
var hp_now := 3
var most := 3                   # hearts you have in all
var lost := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var got := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var used := {"walk": 0.0, "blow": 0.0, "dash": 0.0, "mend": 0.0, "great": 0.0, "hour": 0.0}
var intro := 0.0
var last_end := 1
var press := {}                 # the buttons of a phone: name -> finger
var font: Font = load("res://assets/fonts/body.woff2")
var head: Font = load("res://assets/fonts/title.woff2")
const INK := Color("#0d0b0a")
const BONE := Color("#e9dcc0")
const RED := Color("#b5352f")
const TOP := Vector2(50, 54)
const TEACH := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; layer = 5
	panel_rect = ColorRect.new(); panel_rect.set_anchors_preset(Control.PRESET_FULL_RECT); panel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; post = ShaderMaterial.new(); post.shader = load("res://shaders/panel.gdshader"); panel_rect.material = post; add_child(panel_rect)
	o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.draw.connect(paint); add_child(o)
	fade = ColorRect.new(); fade.color = Color(0.03, 0.03, 0.03, 1); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fade)
	touch = DisplayServer.is_touchscreen_available() and OS.has_feature("web") or "--touch" in OS.get_cmdline_user_args()
	if not touch and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
func use_map(_p: String, _d: Dictionary) -> void: pass
func add_gift(_n: String) -> void: pass
func let_go() -> void:
	stick_id = -1; press.clear(); if hero is Hunter: hero.stick = Vector2.ZERO; (hero as Hunter).thumb = false; (hero as Hunter).thumb_mend = false
func set_hp(h: int) -> void:
	if hero is Hunter: most = (hero as Hunter).hearts
	for i in most:
		if i >= h and i < hp_now: lost[i] = 1.0
		if i < h and i >= hp_now: got[i] = 1.0
	hp_now = h
func mark(hard: bool) -> void: beat = 1.0; beat_hard = hard
func flash_panel() -> void: panel_a = 1.0

func _process(d: float) -> void:
	var real := d / maxf(Engine.time_scale, 0.03)
	hurt = maxf(0.0, hurt - d * 1.6); held = maxf(0.0, held - d * (1.0 if Engine.time_scale < 0.5 else 5.0)); beat = maxf(0.0, beat - d * 7.0); panel_a = maxf(0.0, panel_a - d / maxf(Engine.time_scale, 0.2) * 8.5); end_a = move_toward(end_a, 1.0 if ending > 0 else 0.0, d * 2.2); intro += d; gulp = maxf(0.0, gulp - d * 2.4); hour_a = move_toward(hour_a, hour, real * 7.0)
	for i in most: lost[i] = maxf(0.0, lost[i] - d * 1.6); got[i] = maxf(0.0, got[i] - d * 1.8)
	if ending > 0: last_end = ending
	var low := 1.0 if hp_now == 1 and ending == 0 else 0.0
	post.set_shader_parameter("hurt", hurt); post.set_shader_parameter("panel", maxf(smoothstep(0.0, 0.35, panel_a), hour_a)); post.set_shader_parameter("hush", smoothstep(0.0, 0.4, held)); post.set_shader_parameter("low", low * (0.75 + 0.25 * sin(Air.t * 5.0))); o.queue_redraw()
	if hero is Hunter:
		var k := hero as Hunter; blood_lag = lerpf(blood_lag, k.blood, 1.0 - exp(-7.0 * real))
		if k.velocity.length() > 1.0: used.walk += d
		if k.stats.blows > 1: used.blow += d
		if k.stats.dashes > 0: used.dash += d
		if k.stats.greats > 0: used.great += d
		if k.stats.mends > 0: used.mend += d
		if k.stats.hours > 0: used.hour += d

func cap(at: Vector2, w: float, s: String, a: float, down := false) -> void:
	var r := Rect2(at - Vector2(w * 0.5, 21 - 3 * int(down)), Vector2(w, 42)); o.draw_rect(Rect2(r.position + Vector2(0, 6 - 4 * int(down)), r.size), Color(0.05, 0.04, 0.04, 0.9 * a)); o.draw_rect(r, Color(0.91, 0.86, 0.75, a)); o.draw_rect(r, Color(0.05, 0.04, 0.04, a), false, 4.0); o.draw_string(font, r.position + Vector2(0, 29), s, HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(0.07, 0.06, 0.06, a))
func line(s: String, y: float, size: int, f: Font, a: float, x := 0.0, w := 0.0, on: Control = null) -> void:
	if w == 0.0: w = screen().x
	if not on: on = o
	on.draw_string_outline(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, 10, Color(0.05, 0.04, 0.04, a)); on.draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(0.93, 0.87, 0.76, a))

## A heart drawn with a brush: never quite even.
static func heart(at: Vector2, s: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in [[0, -4.5], [3.5, -9.5], [8.5, -10.5], [12.5, -7], [12.8, -1.5], [9.5, 4.5], [4.5, 9.2], [0.6, 13.5], [-4.6, 8.6], [-9.8, 3.6], [-12.4, -2.4], [-11.4, -7.8], [-7.2, -10.2], [-2.8, -8.6]]: r.append(at + Vector2(q[0], q[1]) * s)
	return r
static func tooth(at: Vector2, s: float, a := 0.0) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in [[-4.5, -8], [0, -9.5], [5, -7.6], [5.6, -2], [3.4, 4], [1.6, 10], [-0.6, 12.5], [-1.8, 6], [-4.6, 1], [-5.6, -4]]: r.append(at + Vector2(q[0], q[1]).rotated(a) * s)
	return r

func paint() -> void:
	var s := screen(); var gold := Color(0.93, 0.80, 0.56)
	if end_a < 0.6: vitals()
	if hero is Hunter and end_a < 0.5: sights(hero as Hunter)
	if touch and ending == 0: thumbs(s, gold)
	elif ending == 0: keys(s)
	if ending == 0 and TEACH: teach(s)
	if end_a > 0.0: card(s)

func vitals() -> void:
	for i in most:
		var at := TOP + Vector2(i * 42, 0); var on := i < hp_now; var big: float = 1.55 + 0.5 * got[i] + (0.10 * absf(sin(Air.t * 5.0)) if hp_now == 1 and i == 0 else 0.0)
		o.draw_colored_polygon(heart(at, big), INK); o.draw_colored_polygon(heart(at, big - 0.36), RED if on else Color("#2b2624"))
		if on: o.draw_colored_polygon(oval(at + Vector2(-7, -8), 4.6, 3.0), Color("#e0705a"))
		if got[i] > 0.0: o.draw_colored_polygon(heart(at, big - 0.36), Color(1, 0.93, 0.82, got[i]))
		if lost[i] > 0.0: o.draw_arc(at, 18 + 46 * (1.0 - lost[i]), 0, TAU, 30, Color(0.95, 0.30, 0.22, lost[i]), 6 * lost[i], true)
	if not hero is Hunter: return
	var k := hero as Hunter; var p := TOP + Vector2(-20, 32); var w := 186.0; var full_ := k.blood >= Hunter.FLASK and k.hour_known; var glow_ := 0.5 + 0.5 * sin(Air.t * 7.0)
	o.draw_rect(Rect2(p - Vector2(5, 5), Vector2(w + 10, 24)), Color(0.95, 0.30, 0.20, 0.35 + 0.4 * glow_) if full_ else INK); o.draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, 18)), INK); o.draw_rect(Rect2(p, Vector2(w, 14)), Color("#241c1a"))
	o.draw_rect(Rect2(p, Vector2(w * maxf(blood_lag, k.blood) / Hunter.FLASK, 14)), Color("#e8b8a0") if gulp > 0.0 else Color("#7a2420")); var u := k.blood / Hunter.FLASK; o.draw_rect(Rect2(p, Vector2(w * u, 14)), Color("#a32a26").lerp(Color("#f06a50"), 0.6 * gulp + (0.35 * glow_ if full_ else 0.0))); o.draw_rect(Rect2(p, Vector2(w * u, 4)), Color("#cf5444"))
	if k.drinking > 0.0: o.draw_rect(Rect2(p + Vector2(w * u - w / 3.0 * k.drinking / (Hunter.MENDS * k.gulp_fast), 0), Vector2(w / 3.0 * k.drinking / (Hunter.MENDS * k.gulp_fast), 14)), Color("#f7dcc0"))
	for i in [1, 2]: o.draw_line(p + Vector2(w * i / 3.0, -3), p + Vector2(w * i / 3.0, 17), INK, 4.0)

## What it is good to know, said once, when it matters.
func teach(s: Vector2) -> void:
	if not hero is Hunter: return
	var k := hero as Hunter; var y := s.y - 128.0; var f := Fx.world as Field; if not f or k.frozen: return
	if k.mode == Hunter.M.HOUR and used.hour < 4.0: line("Tap to cut through them" if touch else "Aim and strike, again and again", s.y * 0.2, 30, font, 1.0)
	elif k.ready_cut > 0.0 and k.stats.cuts < 1: line("Now strike", s.y * 0.24, 34, head, 1.0)
	elif k.stats.flew < 2 and f.someone_down(): line("It is down. Hit it again and it flies", y, 27, font, 1.0)
	elif used.mend < 0.5 and k.blood >= Hunter.GULP and k.hp < k.hearts and not f.fighting: line("Hold MEND to drink: a third of the blood for a heart" if touch else "Hold E to drink: a third of the blood for a heart", y, 27, font, 1.0)
	elif k.hour_known and used.hour <= 0.0 and k.blood >= Hunter.FLASK and f.fighting: line("The flask is full. Tap HOUR" if touch else "The flask is full. Press F", y, 27, font, 1.0)

## Where you aim: a broken ring of ink and bone that snaps shut on a hit, closes while you hold the sword back, and burns while the long cut is waiting.
func sights(k: Hunter) -> void:
	if touch: return
	var cam := get_viewport().get_camera_3d(); var m := get_viewport().get_mouse_position() if not k.by_hand() and k.padded <= 0.0 else cam.unproject_position(k.global_position + k.aim * 4.0 + Vector3.UP * 0.7); var hot := k.ready_cut > 0.0 or k.full; var u := clampf(k.wind / (Hunter.WIND * k.wind_less), 0.0, 1.0) if k.wind > 0.16 else 0.0
	var r := 17.0 - 7.0 * beat + (4.0 * sin(Air.t * 40.0) if hot else 0.0); var c := Color("#ffb04a") if hot else Color(1.0, 0.95, 0.84) if beat > 0.2 else Color(0.93, 0.80, 0.56)
	for q in 2:
		for i in 4: var a := i * TAU / 4.0 + PI / 4.0 + 0.5 * beat; var half := lerpf(0.52, 0.80, u); o.draw_arc(m, r, a - half, a + half, 12, INK if q == 0 else c, 9.0 if q == 0 else 4.0, true)
	o.draw_circle(m, 5.0, INK); o.draw_circle(m, 2.6, c)
	if beat > 0.0: for i in 4: var w := Vector2.from_angle(i * TAU / 4.0); var f := r + 8.0 + 14.0 * (1.0 - beat); o.draw_line(m + w * f, m + w * (f + 13.0 * beat), INK, 8.0); o.draw_line(m + w * f, m + w * (f + 13.0 * beat), Color(1.0, 0.5, 0.25) if beat_hard else Color(1.0, 0.95, 0.84), 4.0)

func keys(s: Vector2) -> void:     # each goes out once you have used it
	var y := s.y - 74.0; var a0 := smoothstep(1.4, 2.2, intro); var cx := s.x * 0.5
	var a := a0 * (1.0 - smoothstep(0.8, 1.6, used.walk))
	if a > 0.0: for k in [["W", 0, -1], ["A", -1, 0], ["S", 0, 0], ["D", 1, 0]]: cap(Vector2(cx - 300 + k[1] * 48, y + k[2] * 50), 42, k[0], a)
	if a > 0.0: line("walk", y + 50, 21, font, a, cx - 400, 200)
	a = a0 * (1.0 - smoothstep(0.8, 1.6, used.dash)); if a > 0.0: cap(Vector2(cx, y), 124, "Space", a, fmod(Air.t, 1.5) > 0.9); line("dash, over gaps and through shots", y + 50, 21, font, a, cx - 200, 400)
	a = a0 * (1.0 - smoothstep(0.8, 1.6, used.blow if used.blow < 1.6 else used.great))
	if a > 0.0: var m := Vector2(cx + 310, y - 6); var down: bool = fmod(Air.t, 1.5) > 0.9 or used.blow >= 1.6; o.draw_colored_polygon(oval(m, 19, 27), Color(0.05, 0.04, 0.04, a)); o.draw_colored_polygon(oval(m, 15, 23), Color(0.91, 0.86, 0.75, a)); o.draw_colored_polygon(oval(m + Vector2(-6, -10), 7, 10), Color(0.71, 0.21, 0.18, a) if down else Color(0.42, 0.36, 0.32, a)); line("strike" if used.blow < 1.6 else "hold, then let go: all the way round", y + 50, 21, font, a, cx + 110, 400)
func oval(p: Vector2, a: float, b: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in 20: r.append(p + Vector2(cos(i * TAU / 20) * a, sin(i * TAU / 20) * b))
	return r

# ------------------------------------------------------------------ a phone
func buttons() -> Dictionary:
	var s := screen(); var r := {"blow": [Vector2(s.x - 150, s.y - 165), 84.0, "STRIKE"], "dash": [Vector2(s.x - 338, s.y - 118), 66.0, "DASH"]}
	if hero is Hunter:
		var k := hero as Hunter
		var f := Fx.world as Field; if f.at_hand() or k.blood >= Hunter.GULP and k.hp < k.hearts or press.has("mend"): r["mend"] = [Vector2(s.x - 330, s.y - 290), 54.0, f.hand_word()]
		if k.hour_known and k.blood >= Hunter.FLASK: r["hour"] = [Vector2(s.x - 130, s.y - 340), 54.0, "HOUR"]
	return r
func thumbs(_s: Vector2, c: Color) -> void:
	var b := stick_at if stick_id >= 0 else Vector2(180, screen().y - 190); o.draw_arc(b, 84, 0, TAU, 48, Color(c, 0.40), 4, true); o.draw_circle(b + (hero.stick if hero else Vector2.ZERO) * 58, 32, Color(c, 0.42))
	var hot: bool = hero is Hunter and (hero as Hunter).ready_cut > 0.0; var all := buttons()
	for n: String in all:
		var q: Array = all[n]; var on := press.has(n); var g := Color("#ffb04a") if hot and n == "blow" or n == "hour" else Color("#e0705a") if n == "mend" else c
		o.draw_circle(q[0], q[1], Color(0.04, 0.035, 0.033, 0.30)); o.draw_arc(q[0], q[1], 0, TAU, 48, Color(g, 0.95 if on or hot and n == "blow" else 0.55), 7 if on or hot and n == "blow" else 4, true); line("CUT" if hot and n == "blow" else q[2], q[0].y + 9, 25 if q[1] > 60 else 20, font, 0.95 if on else 0.75, q[0].x - 80, 160)
	if hero is Hunter and (hero as Hunter).wind > 0.16: var k := hero as Hunter; o.draw_arc(all.blow[0], 96, -PI / 2, -PI / 2 + TAU * clampf(k.wind / (Hunter.WIND * k.wind_less), 0.0, 1.0), 40, Color("#ffb04a"), 9, true)

## The left thumb walks, the right thumb has the buttons. Aiming goes by itself. True when the finger was meant for the game.
func finger(e: InputEvent) -> void:
	var k := hero as Hunter
	if e is InputEventScreenTouch and e.pressed:
		if e.position.x < screen().x * 0.45 and stick_id < 0: stick_id = e.index; stick_at = e.position; return
		var best := ""; var l := 1.45; var all := buttons()
		for n: String in all: var m: float = e.position.distance_to(all[n][0]) / all[n][1]; if m < l: l = m; best = n
		if best == "": return
		press[best] = e.index
		match best:
			"blow": k.press_blow(); k.thumb = true
			"dash": k.press_dash()
			"mend": if (Fx.world as Field).at_hand(): press.erase("mend"); (Fx.world as Field).use()
			else: k.thumb_mend = true
			"hour": k.start_hour()
	elif e is InputEventScreenTouch:
		if e.index == stick_id: stick_id = -1; hero.stick = Vector2.ZERO
		for n in press.keys(): if press[n] == e.index: press.erase(n); if n == "blow": k.thumb = false
		if not press.has("mend"): k.thumb_mend = false
	elif e is InputEventScreenDrag and e.index == stick_id: hero.stick = ((e.position - stick_at) / 60.0).limit_length(1.0)

func card(s: Vector2) -> void:
	var w := Fx.world as First; var a := end_a; var y := s.y * (0.25 if last_end == 1 else 0.0)            # what you killed stays in view
	o.draw_rect(Rect2(0, s.y * 0.30 + y, s.x, s.y * 0.40), Color(0.04, 0.035, 0.033, 0.55 * a))
	if last_end == 1:
		line("Its lights are out" if not w.small else w.small_all(), s.y * 0.46 + y, 74, head, a); var t := "%d seconds, %s" % [roundi(w.clock), {3: "not a scratch", 2: "one wound", 1: "one heart left"}.get(hp_now, "")]
		if w.wins > 1: t += ".  Best: %d seconds" % roundi(w.best)
		line(t, s.y * 0.53 + y, 28, font, a)
	else: line("You fell", s.y * 0.46 + y, 74, head, a); line(w.small_left() if w.small else {1: "It had one light left", 8: "It still has all eight of its own"}.get(w.it.lit, "It had %d of its eight lights left" % w.it.lit), s.y * 0.53 + y, 28, font, a)
	line(("Tap" if touch else "Space") + ((" for a different mix" if last_end == 1 else " to go again") if w.small else " to fight it again"), s.y * 0.605 + y, 26, font, a * (0.65 + 0.35 * sin(Air.t * 4.0)))
	line(("Tap here for " if touch else "H for ") + ("the Hart" if w.small else "the small ones"), s.y * 0.665 + y, 22, font, a * 0.75)

func _input(e: InputEvent) -> void:
	if not touch or not hero: return
	if e is InputEventScreenTouch and e.pressed and ending > 0: var y := screen().y * (0.25 if last_end == 1 else 0.0); (Fx.world as First).again(e.position.y > screen().y * 0.635 + y and e.position.y < screen().y * 0.74 + y); return
	finger(e)
