class_name LowHud extends FirstHud
signal gift_shut
## What the open world adds: your teeth, a small chart that fills in as you walk, a card for what lies before you or has just become yours, somebody's balloon, the coat, and one lesson at a time.
## Cards and balloons are paper with ink on it. What the game itself tells you is bone on dark.
const PAPER := Color("#efe3c4")
const RUST := Color("#7c1f1b")
const GOLD := Color("#ffc46a")
const BOX := 164.0
var talk := Talk.new()
var fought := false
var gift := {}                  # something new: name, does, more, kind, what
var gift_t := 0.0
var gift_a := 0.0
var earned := 0.0               # teeth have just come in
var plus := 0.0                 # how many since a while: they are added up before they go into the purse
var plus_t := 0.0
var purse := 0.0
var purse_a := 0.0
var offer := {}                 # what lies in front of you, and what he wants for it
var offer_a := 0.0
var said := ""                  # the lesson that is up
var said_a := 0.0
var coat: Coat

func _ready() -> void:
	super(); purse = Game.teeth
	map = TextureRect.new(); map.size = Vector2.ONE * BOX; map.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(map); player = pic("map_player", Vector2(26, 26), map); talk.touch = touch; add_child(talk); move_child(fade, -1); get_viewport().size_changed.connect(layout); layout()
func layout() -> void: map.position = Vector2(screen().x - BOX - 26.0, 24.0)
var charts := {}
func use_map(place: String, data: Dictionary, off := Vector3.ZERO) -> void:
	if not charts.has(place): var c := Chart.new(); c.off = off; map.add_child(c); map.move_child(c, 0); c.setup(place, data, 46.0, Vector2.ONE * BOX); charts[place] = c
	chart = charts[place]; player.z_index = 1; for k: String in charts: charts[k].visible = k == place; charts[k].set_process(k == place)
## A card you close yourself, but not by accident: not in the first moment.
func show_gift(name_: String, does: String, more := "", kind := "", what := "") -> void: gift = {"name": name_, "does": does, "more": more, "kind": kind, "what": what}; gift_t = 0.0; talk.hush(); if lore: lore.modulate.a = 0.0; lore_back.modulate.a = 0.0
const HOLD := 1.9                  # so long a found card stays, whatever you press
func shut_gift() -> void: if gift_t > HOLD and gift_a > 0.5: gift_t = -1.0; Sfx.play("rustle", -12); gift_shut.emit()
func has_gift() -> bool: return not gift.is_empty() and gift_t >= 0.0
## The coat, over everything, until you are done with it.
func show_coat(fresh := "") -> void:
	if coat or get_tree().paused: return
	let_go(); coat = Coat.new(); coat.touch = touch; coat.fresh = fresh; add_child(coat); map.visible = false; get_tree().paused = true; Sfx.play("rustle", -6)
	if hero is Hunter and (hero as Hunter).bot and (hero as Hunter).bot.has_method("sew_all"): (hero as Hunter).bot.sew_all()
	await coat.shut; coat.queue_free(); coat = null; map.visible = true; get_tree().paused = false
## The name of a place comes up out of the dark, stays long enough to be read twice, and goes.
var name_tween: Tween
func place_name(a: String, time := 3.0) -> void:
	if not big: big = text(72, 0); small = text(25, 0); big.offset_top = 112; small.offset_top = 204
	if name_tween: name_tween.kill()
	big.text = a; small.text = ""; big.modulate.a = 0.0; name_tween = create_tween(); name_tween.tween_property(big, "modulate:a", 0.94, 1.3).set_trans(Tween.TRANS_SINE); name_tween.tween_interval(time); name_tween.tween_property(big, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
func add_teeth(n: int) -> void: plus += n; plus_t = 1.7; earned = 1.0

func _process(d: float) -> void:
	if has_gift(): gift_t += d; if hero is Hunter and (hero as Hunter).bot and gift_t > 2.3: shut_gift()
	gift_a = move_toward(gift_a, 1.0 if has_gift() else 0.0, d * 4.0); earned = maxf(0.0, earned - d * 3.0); plus_t -= d; if plus_t <= 0.0: plus = move_toward(plus, 0.0, d * maxf(9.0, plus * 3.0))
	purse = move_toward(purse, Game.teeth - plus, d * maxf(14.0, absf(Game.teeth - plus - purse) * 5.0))
	super(d); if hero and chart: chart.hero = hero; player.position = chart.at(hero.global_position - chart.off) - Vector2(13, 13)
	var w := Fx.world as Lowlight; if not w or not w.trader: return
	var g: Dictionary = w.trader.near_.get("d", {}); if not g.is_empty(): offer = g
	purse_a = move_toward(purse_a, 0.0 if Game.teeth < 1 and not w.is_done("met_tailor") else 1.0 if plus > 0.0 or w.trader.within or not g.is_empty() else 0.72, d * 3.0)
	offer_a = move_toward(offer_a, 1.0 if not g.is_empty() and w.hand == "buy" and not has_gift() else 0.0, d * 6.0)
	var say_: String = w.lessons.now if offer_a <= 0.0 and not has_gift() and not coat and not sheet and not w.showing and not (talk.on() and not (w.whom is Folk and (w.whom as Folk).teaches)) else ""
	if say_ != "" and say_ != said and said_a <= 0.0: said = say_
	said_a = move_toward(said_a, 1.0 if say_ != "" and say_ == said else 0.0, d * 2.6)
	var fight: bool = w.fighting; if fight and not fought and lore and lore.modulate.a > 0.0: if lore_tween: lore_tween.kill()
	if fight and lore: lore.modulate.a = move_toward(lore.modulate.a, 0.0, d * 3.0); lore_back.modulate.a = minf(lore_back.modulate.a, lore.modulate.a)
	if fight and big and big.modulate.a > 0.0: if name_tween: name_tween.kill(); name_tween = null
	if fight and big and not name_tween: big.modulate.a = move_toward(big.modulate.a, 0.0, d * 2.0)
	fought = fight; map.modulate.a = move_toward(map.modulate.a, 0.0 if has_gift() or w.showing else 0.35 if fight else 1.0, d * 2.0)

func keys(_s: Vector2) -> void: pass                        # here one thing is said at a time (lessons.gd)
func teach(s: Vector2) -> void:
	if not hero is Hunter or gift_a > 0.0 or sheet: return
	var k := hero as Hunter
	if k.mode == Hunter.M.HOUR and used.hour < 4.0: line("Tap to cut through them" if touch else "Aim and strike, again and again", s.y * 0.2, 30, font, 1.0)
	elif k.ready_cut > 0.0 and not Game.done.has("knows_cut"): line("Now strike", s.y * 0.24, 34, head, 1.0); if k.stats.cuts > 0: Game.done["knows_cut"] = true

# ------------------------------------------------------------------ paper and ink
## A piece of paper with an inked edge, cut by hand.
func paper(r: Rect2, a: float, n: int, c := PAPER) -> void:
	var p := Coat.rough(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), 1.7, n); var under := PackedVector2Array(); for q in p: under.append(q + Vector2(7, 8))
	o.draw_colored_polygon(under, Color(INK, 0.55 * a)); o.draw_colored_polygon(p, Color(c, a)); o.draw_polyline(Talk.round_(p), Color(INK, a), 5.0, true)
func write(s: String, p: Vector2, size_: int, f: Font, c: Color, a: float, w := -1.0, how := HORIZONTAL_ALIGNMENT_LEFT) -> void: o.draw_string(f, p, s, how, w, size_, Color(c, a))
func rows(s: String, f: Font, size_: int, wide: float) -> Array[String]:
	var r: Array[String] = []; var row := ""
	for word in s.split(" "):
		var more := word if row == "" else row + " " + word
		if row != "" and f.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > wide: r.append(row); row = word
		else: row = more
	r.append(row); return r
## A mouse, with the button you need.
func mouse(m: Vector2, a: float, down: bool) -> void: o.draw_colored_polygon(oval(m, 18, 25), Color(0.05, 0.04, 0.04, a)); o.draw_colored_polygon(oval(m, 14, 21), Color(0.91, 0.86, 0.75, a)); o.draw_line(m + Vector2(0, -21), m + Vector2(0, -3), Color(0.05, 0.04, 0.04, a), 3.0); o.draw_colored_polygon(oval(m + Vector2(-6, -9), 6, 9), Color(0.78, 0.22, 0.18, a) if down else Color(0.55, 0.47, 0.40, a))
## What it looks like, in a small dark frame.
func picture(r: Rect2, kind: String, what: String, a: float) -> void:
	o.draw_rect(r, Color(INK, a)); o.draw_rect(r.grow(-4), Color(Color("#3a2c26"), a)); var m := r.get_center(); var k := r.size.x / 124.0
	match kind:
		"patch":
			var most_ := 1; for q in Board.turned(what, 0): most_ = maxi(most_, maxi(q.x, q.y) + 1)
			lie(what, m, (r.size.x - 30.0) / maxf(2.4, most_), a)
		"heart": o.draw_colored_polygon(heart(m, 3.5 * k), Color(INK, a)); o.draw_colored_polygon(heart(m, 3.0 * k), Color(RED, a)); o.draw_colored_polygon(oval(m + Vector2(-13, -15) * k, 8 * k, 5 * k), Color(Color("#e0705a"), a))
		"raven": Coat.ink_drawing(o, "raven", m, 44.0 * k, a)
		"hour": for q in 2: o.draw_line(m + Vector2(-30, 34) * k, m + Vector2(16, -18) * k, Color(INK if q == 0 else PAPER, a), (17.0 - 8.0 * q) * k); o.draw_line(m + Vector2(-34, 14) * k, m + Vector2(-10, 36) * k, Color(INK if q == 0 else GOLD, a), (13.0 - 7.0 * q) * k)
		"lining": for q in 4: var at := m + Vector2(-33 + 34 * (q % 2), -33 + 34 * (q / 2)) * k; o.draw_rect(Rect2(at, Vector2(32, 32) * k), Color(INK, a)); o.draw_rect(Rect2(at, Vector2(32, 32) * k).grow(-3), Color(Color("#a8946e") if q % 3 else Color("#c7b286"), a))
		"map":
			o.draw_rect(Rect2(m - Vector2(38, 32) * k, Vector2(76, 64) * k), Color(PAPER, a))
			for l: Array in [[-30, 14, -12, 2, 4, 12, 26, -6], [-24, -18, -6, -22, 10, -14], [14, 20, 28, 16]]: var p := PackedVector2Array(range(0, l.size(), 2).map(func(i: int) -> Vector2: return m + Vector2(l[i], l[i + 1]) * k)); o.draw_polyline(p, Color(INK, a), 4.0 * k, true)
		"tooth": o.draw_colored_polygon(tooth(m, 4.2 * k, 0.2), Color(INK, a)); o.draw_colored_polygon(tooth(m, 3.4 * k, 0.2), Color(PAPER, a))
## A patch as it would lie on the coat, with its middle at p.
func lie(id: String, p: Vector2, c: float, a: float) -> void:
	var big_ := Vector2.ZERO; for q in Board.turned(id, 0): big_ = Vector2(maxf(big_.x, q.x + 1), maxf(big_.y, q.y + 1))
	Coat.patch_on(o, id, 0, p - big_ * c * 0.5, c, a)
func coin(at: Vector2, k: float, a: float, c := PAPER) -> void: o.draw_colored_polygon(tooth(at, 1.36 * k, 0.2), Color(INK, a)); o.draw_colored_polygon(tooth(at, 0.98 * k, 0.2), Color(c, a))
static func many(n: int) -> String: return "one tooth" if n == 1 else "%d teeth" % n

func paint() -> void:
	if coat or Fx.world is Lowlight and (Fx.world as Lowlight).showing: return
	super(); var s := screen(); var w := Fx.world as Lowlight; if not w or not w.trader or not w.lessons: return
	if purse_a > 0.0: money()
	if gift_a <= 0.0 and said_a > 0.0: lesson(s, said_a)
	elif gift_a <= 0.0 and w.hand == "coat" and offer_a <= 0.0 and not sheet: lesson_line(s, ["E"], "Your coat" if Game.spare < 1 and pile_empty() else "Your coat: something to sew in", 1.0, touch)
	elif gift_a <= 0.0 and w.hand in ["down", "up"] and not sheet and not w.showing: lesson_line(s, ["E"], {"down": "Down to Hell", "up": "Up to where you last rested"}[w.hand], 1.0, touch)
	if w.hand == "talk" and w.whom and not talk.on() and gift_a <= 0.0: ask(w)
	if offer_a > 0.0 and gift_a <= 0.0: sale(s, w)
	if gift_a > 0.0: found_card(s)
func pile_empty() -> bool: return not Game.patches.any(func(p: String) -> bool: return not Game.sewn.has(p))
func money() -> void:
	var at := TOP + Vector2(-6, 78); var a := purse_a; o.draw_set_transform(at, 0, Vector2.ONE * (1.0 + 0.22 * earned)); coin(Vector2.ZERO, 1.62, a, PAPER.lerp(Color.WHITE, earned)); o.draw_set_transform(Vector2.ZERO)
	var n := str(roundi(purse)); o.draw_string_outline(head, at + Vector2(26, 13), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 10, Color(INK, a)); write(n, at + Vector2(26, 13), 38, head, PAPER, a)
	if plus < 0.5: return
	var x := head.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 42.0; var b := minf(1.0, plus); o.draw_string_outline(head, at + Vector2(x, 12), "+%d" % ceili(plus), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 9, Color(INK, b)); write("+%d" % ceili(plus), at + Vector2(x, 12), 32, head, GOLD, b)
	var cam := get_viewport().get_camera_3d(); if not cam or not hero or gift_a > 0.0: return          # and over your head, where you are looking
	var q := cam.unproject_position(hero.global_position + Vector3.UP * 2.25) + Vector2(0, -10.0 * (1.0 - earned)); var c := clampf(plus_t * 1.6, 0.0, 1.0); if c <= 0.0 or not Rect2(Vector2.ZERO, screen()).grow(200.0).has_point(q): return
	coin(q + Vector2(-20, -4), 1.15, c); o.draw_string_outline(head, q + Vector2(-4, 6), "+%d" % ceili(plus), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 9, Color(INK, c)); write("+%d" % ceili(plus), q + Vector2(-4, 6), 30, head, PAPER, c)

## One thing it is good to know, and the key for it.
func lesson(s: Vector2, a: float) -> void:
	var l: Array = Lessons.SAYS[said]; lesson_line(s, l[0], l[2] if touch else l[1], a, touch, said == "teeth")
func lesson_line(s: Vector2, caps: Array, says: String, a: float, bare: bool, tooth_ := false) -> void:
	var wide := font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x; var k := 54.0 if tooth_ else 0.0
	if not tooth_ and not bare: for c: String in caps: k += {"Space": 128.0, "mouse": 52.0, "hold": 52.0}.get(c, 48.0)
	if k > 0.0: k += 16.0
	var x := (s.x - wide - k) * 0.5; var y := s.y - 92.0 + 10.0 * (1.0 - a); var r := Rect2(x - 30, y - 38, wide + k + 60, 76); var p := Coat.rough(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), 2.2, 7)
	o.draw_colored_polygon(p, Color(0.045, 0.040, 0.038, 0.80 * a)); o.draw_polyline(Talk.round_(p), Color(PAPER, 0.34 * a), 2.5, true); var down := fmod(Air.t, 1.5) > 0.9
	if tooth_: coin(Vector2(x + 24, y - 3), 2.0, a)
	elif not bare:
		var u := x
		for c: String in caps:
			if c == "Space": cap(Vector2(u + 60, y - 3), 120, "Space", a, down); u += 128.0
			elif c == "mouse" or c == "hold": mouse(Vector2(u + 22, y), a, down if c == "mouse" else fmod(Air.t, 1.9) > 0.5); u += 52.0
			else: cap(Vector2(u + 21, y - 3), 42, c, a); u += 48.0
	write(says, Vector2(x + k, y + 9), 28, font, PAPER, a)
## Over his head: he would talk to you.
func ask(w: Lowlight) -> void:
	var cam := get_viewport().get_camera_3d(); var m := (cam.unproject_position(w.whom.man.global_position + Vector3.UP * (w.whom.high + 0.25)) + Vector2(54, -44 + 3.0 * sin(Air.t * 3.4))).clamp(Vector2(60, 50), screen() - Vector2(60, 60)); var b := Talk.blob(m, Vector2(34, 27), 3); var tail := PackedVector2Array([m + Vector2(-20, 16), m + Vector2(-4, 22), m + Vector2(-32, 44)])
	for p: PackedVector2Array in [b, tail]: o.draw_polyline(Talk.round_(p), INK, 9.0, true)
	var c := GOLD if w.whom.more() else PAPER; o.draw_colored_polygon(tail, c); o.draw_colored_polygon(b, c); write("E" if not touch else "...", m + Vector2(-34, 10), 29, font, INK, 1.0, 68, HORIZONTAL_ALIGNMENT_CENTER)

## What it is, what it does, and what he wants for it.
func sale(s: Vector2, w: Lowlight) -> void:
	var g := offer; var a := offer_a; var c := w.about(g.kind, g.get("what", "")); var r := Rect2((s.x - 860.0) * 0.5, s.y - 190.0 + 16.0 * (1.0 - a), 860, 160); paper(r, a, 11)
	picture(Rect2(r.position + Vector2(18, 18), Vector2(124, 124)), g.kind, g.get("what", ""), a); var x := r.position.x + 166.0; var y := r.position.y; write(c[0], Vector2(x, y + 36), 20, font, RUST, a); write(c[1], Vector2(x, y + 78), 42, head, INK, a); var i := 0
	for l in rows(c[2], font, 24, 440.0): write(l, Vector2(x, y + 110 + 27 * i), 24, font, Color("#2a1d18"), a); i += 1
	var dear: bool = Game.teeth < int(g.price); var q := Vector2(r.end.x - 218, y + 52); o.draw_line(Vector2(q.x - 14, y + 20), Vector2(q.x - 14, r.end.y - 20), Color(INK, 0.35 * a), 2.5); coin(q + Vector2(40, 0), 1.75, a, Color.WHITE); write(str(int(g.price)), q + Vector2(68, 15), 46, head, RUST if dear else INK, a)
	if dear: write("%d short" % (int(g.price) - Game.teeth), Vector2(q.x - 8, y + 122), 25, font, RUST, a, 214, HORIZONTAL_ALIGNMENT_CENTER)
	elif touch: write("Tap BUY", Vector2(q.x - 8, y + 122), 27, font, INK, a, 214, HORIZONTAL_ALIGNMENT_CENTER)
	else: cap(q + Vector2(50, 62), 42, "E", a, fmod(Air.t, 1.5) > 1.1); write("Buy", q + Vector2(84, 72), 29, font, INK, a)
## Something new is yours.
func found_card(s: Vector2) -> void:
	var a := gift_a; var pic_: bool = gift.kind != ""; var wide := 920.0; var room := wide - (214.0 if pic_ else 64.0) - 20.0; var does := rows(gift.does, font, 27, room); var more: Array = rows(gift.more, font, 23, room) if gift.more != "" else []; var h := maxf(172.0, 100.0 + does.size() * 32.0 + more.size() * 29.0 + 14.0)
	var r := Rect2((s.x - wide) * 0.5, s.y - h - 34.0 + 18.0 * (1.0 - a), wide, h); paper(r, a, 23); var x := r.position.x + 32.0; var y := r.position.y + 62.0
	if pic_: picture(Rect2(r.position + Vector2(20, 20), Vector2(132, 132)), gift.kind, gift.what, a); x += 150.0
	write(gift.name, Vector2(x, y), 50, head, INK, a); y += 42.0
	for l in does: write(l, Vector2(x, y), 27, font, Color("#2a1d18"), a); y += 32.0
	y += 4.0; for l in more: write(l, Vector2(x, y), 23, font, RUST, a); y += 29.0
	if gift_t < HOLD: return
	var q := r.end - Vector2(76, 8)
	if touch: write("Tap", q + Vector2(-60, -8), 24, font, INK, a, 120, HORIZONTAL_ALIGNMENT_CENTER)
	else: cap(q, 112, "Space", a, fmod(Air.t, 1.5) > 1.1)

func _input(e: InputEvent) -> void:
	if coat: return
	if has_gift():
		if e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed: get_viewport().set_input_as_handled(); shut_gift()
		return
	if chart and (e.is_action_pressed("map") and not e.is_echo() or sheet and e.is_action_pressed("ui_cancel") or e is InputEventScreenTouch and e.pressed and (sheet or map.get_global_rect().has_point(e.position))): get_viewport().set_input_as_handled(); open_sheet(); return
	super(e)
