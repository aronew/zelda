class_name FirstHud extends Hud
## Three flames, a mark where you aim, and nothing else. What it has left burns in its own crown.
var o := Control.new()
var panel_rect: ColorRect
var ending := 0                 # 1 it fell, 2 you did
var end_a := 0.0
var held := 0.0
var panel_a := 0.0
var beat := 0.0                 # the aim mark flinches when a shot lands
var beat_hard := false
var hp_now := 3
var most := 3                   # flames you have in all
var lost := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var dash_id := -1
var used := {"walk": 0.0, "light": 0.0, "dash": 0.0}
var intro := 0.0
var shown := 0.0                # the one line about the sword, until you have done it three times
var last_end := 1
var font: Font = load("res://assets/fonts/body.woff2")
var head: Font = load("res://assets/fonts/title.woff2")

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; layer = 5
	panel_rect = ColorRect.new(); panel_rect.set_anchors_preset(Control.PRESET_FULL_RECT); panel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; post = ShaderMaterial.new(); post.shader = load("res://shaders/panel.gdshader"); panel_rect.material = post; add_child(panel_rect)
	o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.draw.connect(paint); add_child(o)
	fade = ColorRect.new(); fade.color = Color(0.03, 0.03, 0.03, 1); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fade)
	touch = DisplayServer.is_touchscreen_available() and OS.has_feature("web") or "--touch" in OS.get_cmdline_user_args()
	if not touch and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
func use_map(_p: String, _d: Dictionary) -> void: pass
func add_gift(_n: String) -> void: pass
func let_go() -> void: stick_id = -1; dash_id = -1; if hero: hero.stick = Vector2.ZERO
func set_hp(h: int) -> void:
	if hero is Kindler: most = (hero as Kindler).flames
	for i in most: if i >= h and i < hp_now: lost[i] = 1.0
	hp_now = h
func mark(hard: bool) -> void: beat = 1.0; beat_hard = hard
func flash_panel() -> void: panel_a = 1.0

func _process(d: float) -> void:
	hurt = maxf(0.0, hurt - d * 1.6); held = maxf(0.0, held - d * (1.0 if Engine.time_scale < 0.5 else 5.0)); beat = maxf(0.0, beat - d * 7.0); panel_a = maxf(0.0, panel_a - d / maxf(Engine.time_scale, 0.2) * 8.5); end_a = move_toward(end_a, 1.0 if ending > 0 else 0.0, d * 2.2); intro += d
	for i in most: lost[i] = maxf(0.0, lost[i] - d * 1.6)
	if ending > 0: last_end = ending
	var low := 1.0 if hp_now == 1 and ending == 0 else 0.0
	post.set_shader_parameter("hurt", hurt); post.set_shader_parameter("panel", smoothstep(0.0, 0.35, panel_a)); post.set_shader_parameter("hush", smoothstep(0.0, 0.4, held)); post.set_shader_parameter("low", low * (0.75 + 0.25 * sin(Air.t * 5.0))); o.queue_redraw()
	if hero is Kindler:
		var k := hero as Kindler
		if k.velocity.length() > 1.0: used.walk += d
		if k.stats.sparks > 0: used.light += d
		if k.stats.dashes > 0: used.dash += d
		if k.stats.swings > 2: shown = 9.0

func cap(at: Vector2, w: float, s: String, a: float, down := false) -> void:
	var r := Rect2(at - Vector2(w * 0.5, 21 - 3 * int(down)), Vector2(w, 42)); o.draw_rect(Rect2(r.position + Vector2(0, 6 - 4 * int(down)), r.size), Color(0.05, 0.04, 0.04, 0.9 * a)); o.draw_rect(r, Color(0.91, 0.86, 0.75, a)); o.draw_rect(r, Color(0.05, 0.04, 0.04, a), false, 4.0); o.draw_string(font, r.position + Vector2(0, 29), s, HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(0.07, 0.06, 0.06, a))
func line(s: String, y: float, size: int, f: Font, a: float, x := 0.0, w := 0.0) -> void:
	if w == 0.0: w = screen().x
	o.draw_string_outline(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, 10, Color(0.05, 0.04, 0.04, a)); o.draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(0.93, 0.87, 0.76, a))

func paint() -> void:
	var s := screen(); var gold := Color(0.93, 0.80, 0.56)
	for i in most:                 # your flames
		var at := Vector2(58 + i * 46, 66); var on := i < hp_now; var wob := 1.0 + 0.05 * sin(Air.t * 9.0 + i * 2.0); o.draw_colored_polygon(flame_shape(at, 1.75), Color("#0d0b0a"))
		if on: o.draw_colored_polygon(flame_shape(at, 1.38 * wob), Color("#f08a2c")); o.draw_colored_polygon(flame_shape(at + Vector2(0, 5), 0.80 * wob), Color("#ffe2a0"))
		else:
			o.draw_colored_polygon(flame_shape(at, 1.38), Color("#2b2624"))
			if i == hp_now and hero is Kindler and (hero as Kindler).embers > 0: var k := 0.45 + 0.24 * (hero as Kindler).embers; o.draw_colored_polygon(flame_shape(at + Vector2(0, 14.0 * (1.38 - k)), k * wob), Color("#b8561f"))          # it is coming back
		if lost[i] > 0.0: o.draw_arc(at, 18 + 46 * (1.0 - lost[i]), 0, TAU, 30, Color(0.95, 0.36, 0.22, lost[i]), 6 * lost[i], true)
	if hero is Kindler and end_a < 0.5: sights(hero as Kindler)
	if touch and ending == 0: thumbs(s, gold)
	elif not touch and ending == 0: keys(s)
	if ending == 0 and shown < 6.0 and hero is Kindler and (Fx.world as Field).someone_down(): line("It is down. Walk up to it and it flies at the others" if touch else "It is down. Get close and strike: it flies where you aim", s.y - 118.0, 25, font, 1.0)
	if end_a > 0.0: card(s)

## Where you aim: a broken ring of ink and gold that snaps shut on a hit and burns while the cut is waiting.
func sights(k: Kindler) -> void:
	if touch: return
	var cam := get_viewport().get_camera_3d(); var m := get_viewport().get_mouse_position() if not k.auto else cam.unproject_position(k.global_position + k.aim * 5.0 + Vector3.UP * 0.7); var ready_ := k.ready_cut > 0.0 or k.mode == Kindler.M.RUN and (Fx.world as Field).within_reach(k.global_position, k.aim, k.auto) != null; var r := 17.0 - 7.0 * beat + (5.0 * sin(Air.t * 40.0) if ready_ else 0.0); var c := Color("#ffb04a") if ready_ else Color(1.0, 0.95, 0.84) if beat > 0.2 else Color(0.93, 0.80, 0.56)
	for q in 2:
		for i in 4: var a := i * TAU / 4.0 + PI / 4.0 + 0.5 * beat; o.draw_arc(m, r, a - 0.52, a + 0.52, 12, Color("#0d0b0a") if q == 0 else c, 9.0 if q == 0 else 4.0, true)
	o.draw_circle(m, 5.0, Color("#0d0b0a")); o.draw_circle(m, 2.6, c)
	if beat > 0.0: for i in 4: var w := Vector2.from_angle(i * TAU / 4.0); var f := r + 8.0 + 14.0 * (1.0 - beat); o.draw_line(m + w * f, m + w * (f + 13.0 * beat), Color("#0d0b0a"), 8.0); o.draw_line(m + w * f, m + w * (f + 13.0 * beat), Color(1.0, 0.5, 0.25) if beat_hard else Color(1.0, 0.95, 0.84), 4.0)

func keys(s: Vector2) -> void:     # each goes out once you have used it
	var y := s.y - 74.0; var a0 := smoothstep(1.4, 2.2, intro); var cx := s.x * 0.5
	var a := a0 * (1.0 - smoothstep(0.8, 1.6, used.walk))
	if a > 0.0: for k in [["W", 0, -1], ["A", -1, 0], ["S", 0, 0], ["D", 1, 0]]: cap(Vector2(cx - 300 + k[1] * 48, y + k[2] * 50), 42, k[0], a)
	if a > 0.0: line("walk", y + 50, 21, font, a, cx - 400, 200)
	a = a0 * (1.0 - smoothstep(0.8, 1.6, used.dash)); if a > 0.0: cap(Vector2(cx, y), 124, "Space", a, fmod(Air.t, 1.5) > 0.9); line("dash, over gaps and through shots", y + 50, 21, font, a, cx - 200, 400)
	a = a0 * (1.0 - smoothstep(0.8, 1.6, used.light))
	if a > 0.0: var m := Vector2(cx + 310, y - 6); o.draw_colored_polygon(oval(m, 19, 27), Color(0.05, 0.04, 0.04, a)); o.draw_colored_polygon(oval(m, 15, 23), Color(0.91, 0.86, 0.75, a)); o.draw_colored_polygon(oval(m + Vector2(-6, -10), 7, 10), Color(0.94, 0.54, 0.17, a)); line("hold to throw light", y + 50, 21, font, a, cx + 160, 300)
func oval(p: Vector2, a: float, b: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in 20: r.append(p + Vector2(cos(i * TAU / 20) * a, sin(i * TAU / 20) * b))
	return r

func thumbs(s: Vector2, c: Color) -> void:
	var b := stick_at if stick_id >= 0 else Vector2(180, s.y - 190); o.draw_arc(b, 84, 0, TAU, 48, Color(c, 0.40), 4, true); o.draw_circle(b + (hero.stick if hero else Vector2.ZERO) * 58, 32, Color(c, 0.42))
	var l := Vector2(s.x - 190, s.y - 190); var hot: bool = hero is Kindler and (hero as Kindler).ready_cut > 0.0; var g := Color("#ffb04a") if hot else c; o.draw_arc(l, 84, 0, TAU, 48, Color(g, 0.95 if hot or dash_id >= 0 else 0.5), 7 if hot else 4, true); line("CUT" if hot else "DASH", l.y + 10, 27, font, 0.95 if hot else 0.7, l.x - 80, 160)

func card(s: Vector2) -> void:
	var w := Fx.world as First; var a := end_a; var y := s.y * (0.25 if last_end == 1 else 0.0)            # what you killed stays in view
	o.draw_rect(Rect2(0, s.y * 0.30 + y, s.x, s.y * 0.40), Color(0.04, 0.035, 0.033, 0.55 * a))
	if last_end == 1:
		line("Its lights are out" if not w.small else w.small_all(), s.y * 0.46 + y, 74, head, a); var t := "%d seconds, %s" % [roundi(w.clock), {3: "not a scratch", 2: "one wound", 1: "one flame left"}.get(hp_now, "")]
		if w.wins > 1: t += ".  Best: %d seconds" % roundi(w.best)
		line(t, s.y * 0.53 + y, 28, font, a)
	else: line("Your light went out", s.y * 0.46 + y, 74, head, a); line(w.small_left() if w.small else {1: "It had one light left", 8: "It still has all eight of its own"}.get(w.it.lit, "It had %d of its eight lights left" % w.it.lit), s.y * 0.53 + y, 28, font, a)
	line(("Tap" if touch else "Space") + ((" for a different mix" if last_end == 1 else " to go again") if w.small else " to fight it again"), s.y * 0.605 + y, 26, font, a * (0.65 + 0.35 * sin(Air.t * 4.0)))
	line(("Tap here for " if touch else "H for ") + ("the Hart" if w.small else "the small ones"), s.y * 0.665 + y, 22, font, a * 0.75)

## A phone: the left thumb walks, the right thumb dashes and cuts. The lantern aims and fires by itself.
func _input(e: InputEvent) -> void:
	if not touch or not hero: return
	if e is InputEventScreenTouch and e.pressed:
		if ending > 0: var y := screen().y * (0.25 if last_end == 1 else 0.0); (Fx.world as First).again(e.position.y > screen().y * 0.635 + y and e.position.y < screen().y * 0.74 + y); return
		if e.position.x < screen().x * 0.5 and stick_id < 0: stick_id = e.index; stick_at = e.position
		elif e.position.x >= screen().x * 0.5:
			dash_id = e.index; var k := hero as Kindler
			if k.ready_cut > 0.0: k.start_cut()
			else: k.press_dash()
	elif e is InputEventScreenTouch:
		if e.index == stick_id: stick_id = -1; hero.stick = Vector2.ZERO
		if e.index == dash_id: dash_id = -1
	elif e is InputEventScreenDrag and e.index == stick_id: hero.stick = ((e.position - stick_at) / 60.0).limit_length(1.0)
