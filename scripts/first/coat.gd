class_name Coat extends Control
## The quiet part: your coat lies open before you and you decide what goes on it. The world waits.
## Mouse: take, turn (right button, wheel or R), put down. Keys and pad: a mark that moves. Finger: tap or drag, and a button that turns.
signal shut
const C := 92.0                    # a square on the coat
const T := 34.0                    # and in the pile beside it
const BOX := Vector2(152, 124)
const MIDDLE := Vector2(560, 382)  # of the board, on the painted coat (art/paint/paint_coat.py)
const SEAM := Color("#e4d6b4")
var fresh := ""                    # something new: it is in your hand when the coat opens
var held := ""
var turn := 0
var grab := 0                      # which of its squares is in your hand
var was := []                      # where it was sewn, if it was
var hand := Vector2(-999, -999)
var lift := Vector2.ZERO           # a finger covers what it holds
var press_at := Vector2.ZERO
var press_t := 0
var by_key := false
var on_coat := false               # where the mark of the keys is
var at := Vector2i(2, 1)
var row := 0
var note := ""
var note_t := 0.0
var t := 0.0
var touch := false
var font: Font = load("res://assets/fonts/body.woff2")
var head: Font = load("res://assets/fonts/title.woff2")
var hide_: Texture2D = load("res://assets/ui/coat.png")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); process_mode = PROCESS_MODE_ALWAYS; mouse_filter = MOUSE_FILTER_STOP; hand = get_viewport().get_mouse_position(); by_key = Input.get_connected_joypads().size() > 0 and Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	if fresh != "" and not Board.has(fresh):
		turn = 0; on_coat = true; at = Vector2i(2, 2); row = maxi(0, pile().find(fresh)); if not touch: held = fresh
	elif Game.spare > 0: say("New lining. Choose a square for it" if Game.spare == 1 else "New lining. Choose %d squares for it" % Game.spare)
func say(s: String) -> void: note = s; note_t = 3.4
func _process(d: float) -> void: t += d; note_t -= d; queue_redraw()

func org() -> Vector2: return Vector2(size.x * 0.655 - Board.W * C * 0.5, size.y * 0.5 - 64.0 - Board.H * C * 0.5)
func cell_at(p: Vector2) -> Vector2i: var q := (p - org()) / C; return Vector2i(floori(q.x), floori(q.y))
## What is not sewn on. What you hold keeps its place there, so that nothing moves about.
func pile() -> Array: return Game.patches.filter(func(id: String) -> bool: return not Game.sewn.has(id))
func across() -> int: return 3
func slot(i: int) -> Rect2: return Rect2(Vector2(size.x * 0.045 + (i % across()) * BOX.x, 226 + (i / across()) * BOX.y), BOX - Vector2(8, 8))
func over_pile(p: Vector2) -> int:
	var l := pile(); for i in l.size(): if slot(i).has_point(p): return i
	return -1
func done_at() -> Rect2: return Rect2(size.x - 190, size.y - 92, 150, 62)
func turn_at() -> Rect2: return Rect2(size.x - 360, size.y - 92, 150, 62)
## Which patch are you looking at?
func meant() -> String:
	if held != "": return held
	if by_key: return Board.holder(at) if on_coat else pile()[row] if row < pile().size() else ""
	var i := over_pile(hand); return pile()[i] if i >= 0 else Board.holder(cell_at(hand))

func take(id: String, square := Vector2i(-1, -1)) -> void:
	was = Game.sewn.get(id, []); turn = int(was[2]) if was else 0; grab = 0
	if was: var l := Board.on(id); grab = maxi(0, l.find(square)); Board.unpick(id)
	held = id; Sfx.play("rustle", -10)
func spot() -> Vector2i:           # where its first corner is, as you hold it now
	var c := at if by_key else cell_at(hand + lift); return c - Board.turned(held, turn)[grab]
## The nearest place that takes it, if you are not off by more than a square.
func aimed() -> Vector2i:
	var p := spot(); if Board.on_lining(held, p, turn): return p
	var f := Vector2(at) + Vector2(0.5, 0.5) if by_key else (hand + lift - org()) / C; var g := Board.turned(held, turn)[grab]; var best := p; var l := 1.55
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			var q := p + Vector2i(x, y); var far := f.distance_to(Vector2(q + g) + Vector2(0.5, 0.5)); if far < l and Board.on_lining(held, q, turn): l = far; best = q
	return best
func put(aim: Vector2i) -> bool:
	if not Board.on_lining(held, aim, turn): Sfx.play("unfit", -6, 0.05); say("Not there"); return false
	for id in Board.under(held, aim, turn): Board.unpick(id)
	fresh = ""; note = ""; Board.sew(held, aim, turn); held = ""; was = []; Sfx.play("fit", -2, 0.05); return true
func let_go() -> void: if held != "": held = ""; was = []; Sfx.play("rustle", -12)
func turn_it() -> void: if held != "": turn = (turn + 1) % 4; Sfx.play("rustle", -14, 0.15)
func line_it(c: Vector2i) -> bool:
	if Game.spare < 1 or not Board.can_open(c): return false
	Board.open(c); Game.spare -= 1; Sfx.play("fit", 0, 0.1); say("" if Game.spare == 0 else "One more"); return true
func close() -> void:
	if held != "": if was: Board.sew(held, Vector2i(int(was[0]), int(was[1])), int(was[2]))
	held = ""; Sfx.play("rustle", -8); shut.emit()

# ------------------------------------------------------------------ hands
func press(p: Vector2) -> void:
	press_at = p; press_t = Time.get_ticks_msec(); hand = p; by_key = false; var c := cell_at(p)
	if done_at().has_point(p): close(); return
	if turn_at().has_point(p): turn_it(); return
	var i := over_pile(p)
	if held != "":
		press_t = 0
		if Rect2(org(), Vector2(Board.W, Board.H) * C).grow(40).has_point(p): lift = Vector2.ZERO; put(aimed()); return
		var other: String = pile()[i] if i >= 0 else held; if other == held: let_go(); return
		let_go(); press_t = Time.get_ticks_msec()                  # straight on to that one
	if i >= 0: take(pile()[i]); lift = Vector2(0, -78) if touch else Vector2.ZERO; return
	if Board.holder(c) != "": take(Board.holder(c), c); lift = Vector2(0, -78) if touch else Vector2.ZERO; return
	line_it(c)
func release(p: Vector2) -> void:
	hand = p; if held == "" or press_t == 0 or p.distance_to(press_at) < 26.0: return
	if p.x < size.x * 0.34: let_go()
	elif Board.on_lining(held, aimed(), turn): put(aimed())
func key_move(v: Vector2i) -> void:
	if not by_key: by_key = true; on_coat = held != "" or pile().is_empty(); lift = Vector2.ZERO; return
	if on_coat:
		var q := at + v
		if q.x < 0:
			if held != "": let_go()
			if not pile().is_empty(): on_coat = false; row = clampi(row, 0, pile().size() - 1)
			return
		at = Vector2i(clampi(q.x, 0, Board.W - 1), clampi(q.y, 0, Board.H - 1))
	else:
		var n := across(); if v.x > 0 and (row % n == n - 1 or row + 1 >= pile().size()): on_coat = true; return
		row = clampi(row + v.x + v.y * n, 0, maxi(0, pile().size() - 1))
	Sfx.play("rustle", -22, 0.2)
func key_go() -> void:
	if not by_key: by_key = true; on_coat = pile().is_empty(); return
	if held != "": put(aimed())
	elif not on_coat and row >= pile().size(): return
	elif not on_coat: take(pile()[row]); on_coat = true
	elif Board.holder(at) != "": take(Board.holder(at), at)
	else: line_it(at)

func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventMouseMotion:
		if e.relative.length() > 1.0: hand = e.position; by_key = false
	elif e is InputEventScreenTouch:
		touch = true; if e.index == 0: (press if e.pressed else release).call(e.position)
	elif e is InputEventScreenDrag:
		if e.index == 0: hand = e.position
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: (press if e.pressed else release).call(e.position)
		elif e.pressed: turn_it()
	elif e is InputEventKey and e.pressed or e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion:
		if e is InputEventKey and e.physical_keycode in [KEY_R, KEY_F, KEY_T] or e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			if not e.is_echo(): turn_it()
		elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("mend") or e.is_action_pressed("map"):
			if not e.is_echo(): close()
		elif e.is_action_pressed("left", true): key_move(Vector2i(-1, 0))
		elif e.is_action_pressed("right", true): key_move(Vector2i(1, 0))
		elif e.is_action_pressed("up", true): key_move(Vector2i(0, -1))
		elif e.is_action_pressed("down", true): key_move(Vector2i(0, 1))
		elif (e.is_action_pressed("dash") or e.is_action_pressed("fire") or e.is_action_pressed("ui_accept")) and not e.is_echo(): key_go()
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ the picture
static func rough(p: PackedVector2Array, by: float, n: int) -> PackedVector2Array:
	var r := PackedVector2Array(); var h := RandomNumberGenerator.new(); h.seed = n
	for i in p.size():
		var a := p[i]; var b := p[(i + 1) % p.size()]; var m := maxi(1, int(a.distance_to(b) / 46.0))
		for k in m: r.append(a.lerp(b, float(k) / m) + Vector2(h.randf_range(-by, by), h.randf_range(-by, by)))
	return r
func write(s: String, p: Vector2, big: int, f: Font, a := 1.0, wide := -1.0, how := HORIZONTAL_ALIGNMENT_LEFT, c := Color("#e9dcc0")) -> void: draw_string_outline(f, p, s, how, wide, big, 9, Color(0.05, 0.04, 0.04, a)); draw_string(f, p, s, how, wide, big, Color(c, a))
## One patch of leather: its squares hang together, bone stitches run round it, and what it does is drawn on it.
func leather(id: String, turn_: int, p: Vector2, c: float, a := 1.0, bad := false) -> void: patch_on(self, id, turn_, p, c, a, bad)
static func patch_on(on: CanvasItem, id: String, turn_: int, p: Vector2, c: float, a := 1.0, bad := false) -> void:
	var cells := Board.turned(id, turn_); var col := Color(Board.PATCHES[id].col as String); if bad: col = col.lerp(Color("#5a1a18"), 0.65)
	for q in cells: on.draw_rect(Rect2(p + Vector2(q) * c, Vector2.ONE * c).grow(c * 0.055), Color(0.05, 0.04, 0.04, a))
	for q in cells: on.draw_rect(Rect2(p + Vector2(q) * c, Vector2.ONE * c).grow(c * 0.012), Color(col, a))
	for q in cells:
		var o := p + Vector2(q) * c; on.draw_line(o + Vector2(c * 0.16, c * 0.30), o + Vector2(c * 0.34, c * 0.12), Color(col.lightened(0.22), a * 0.8), c * 0.035); on.draw_line(o + Vector2(c * 0.60, c * 0.90), o + Vector2(c * 0.90, c * 0.62), Color(col.darkened(0.35), a), c * 0.04)
		for s: Array in [[Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)], [Vector2i(0, 1), Vector2(1, 1), Vector2(0, 1)], [Vector2i(-1, 0), Vector2(0, 1), Vector2(0, 0)]]:
			if q + (s[0] as Vector2i) in cells: continue
			var u: Vector2 = o + s[1] * c; var v: Vector2 = o + s[2] * c; var n := Vector2(s[0]) * c; for k in 4: var m := u.lerp(v, (k + 0.5) / 4.0); on.draw_line(m - n * 0.115, m + n * 0.035, Color(SEAM, a), maxf(1.6, c * 0.045))
	var mid := Vector2.ZERO; for q in cells: mid += Vector2(q) + Vector2(0.5, 0.5)
	mid /= cells.size(); var best := cells[0]; for q in cells: if (Vector2(q) + Vector2(0.5, 0.5)).distance_to(mid) < (Vector2(best) + Vector2(0.5, 0.5)).distance_to(mid): best = q
	ink_drawing(on, id, p + (Vector2(best) + Vector2(0.5, 0.5)) * c, c * 0.31, a)
func drawing(id: String, p: Vector2, s: float, a := 1.0) -> void: ink_drawing(self, id, p, s, a)
static func ink_drawing(on: CanvasItem, id: String, p: Vector2, s: float, a := 1.0) -> void:
	for k in 2:
		for l: Array in Board.DRAWN[id]:
			var q := PackedVector2Array(); for i in range(0, l.size(), 2): q.append(p + Vector2(l[i], l[i + 1]) * s)
			on.draw_polyline(q, Color(0.05, 0.04, 0.04, a) if k == 0 else Color(0.94, 0.89, 0.77, a), s * (0.50 if k == 0 else 0.24), true)

func _draw() -> void:
	var o := org(); var full := Vector2(Board.W, Board.H) * C; var m := o + full * 0.5; draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.040, 0.038, 0.95))
	draw_texture(hide_, m - MIDDLE)
	for y in Board.H:
		for x in Board.W:
			var c := Vector2i(x, y); var q := Rect2(o + Vector2(c) * C, Vector2.ONE * C)
			if Board.is_open(c): draw_rect(q.grow(5), Color("#0d0b0a"))
	for y in Board.H:
		for x in Board.W:
			var c := Vector2i(x, y); var q := Rect2(o + Vector2(c) * C, Vector2.ONE * C)
			if Board.is_open(c):
				draw_rect(q.grow(-1.5), Color("#a8946e") if (x + y) % 2 else Color("#9d8963")); for k in 4: draw_line(q.position + Vector2(13 + 18 * k, 70 - (k * 7 + x * 5) % 14), q.position + Vector2(27 + 17 * k, 53 - (k * 5 + y * 7) % 11), Color("#7d6c4e"), 2.0)
			elif Game.spare > 0 and Board.can_open(c):
				var hot := (cell_at(hand) == c and not by_key or by_key and on_coat and at == c) and held == ""; var g := Color("#ffc46a") if hot else Color(0.89, 0.80, 0.60, 0.45 + 0.25 * sin(t * 4.0)); var i := q.grow(-9)
				for s: Array in [[i.position, Vector2(i.size.x, 0)], [i.position + Vector2(0, i.size.y), Vector2(i.size.x, 0)], [i.position, Vector2(0, i.size.y)], [i.position + Vector2(i.size.x, 0), Vector2(0, i.size.y)]]: for k in 5: draw_line(s[0] + s[1] * (k + 0.15) / 5.0, s[0] + s[1] * (k + 0.75) / 5.0, g, 3.0)
				draw_line(q.get_center() - Vector2(9, 0), q.get_center() + Vector2(9, 0), g, 4.0); draw_line(q.get_center() - Vector2(0, 9), q.get_center() + Vector2(0, 9), g, 4.0)
	var off: Array = Board.under(held, aimed(), turn) if held != "" and Board.on_lining(held, aimed(), turn) else []          # they would come off for it
	for id: String in Game.sewn: var s: Array = Game.sewn[id]; leather(id, int(s[2]), o + Vector2(s[0], s[1]) * C, C, 0.30 if id in off else 1.0)
	var l := pile(); write("Your coat", Vector2(size.x * 0.045, 92), 54, head); var tale := ["This is the inside of your coat.", "A patch works for as long as it is sewn on.", "Each takes up its squares, and there is not room for all."] if not Game.patches.is_empty() else ["This is the inside of your coat.", "Patches go here. You have none yet.", "Some jaws have one, and the Tailor sells them."]; for i in 3: write(tale[i], Vector2(size.x * 0.045 + 2, 128 + 27 * i), 23, font, 0.85)
	for i in l.size():
		var q := slot(i); var on_: bool = held == "" and (over_pile(hand) == i and not by_key or by_key and not on_coat and row == i); var id: String = l[i]; var big := Vector2.ZERO; for c in Board.turned(id, 0): big = Vector2(maxf(big.x, c.x + 1), maxf(big.y, c.y + 1))
		if id == fresh: draw_rect(q, Color(1.0, 0.77, 0.42, 0.20 + 0.14 * sin(t * 5.0)))
		if on_: draw_rect(q, Color(0.93, 0.80, 0.56, 0.12)); draw_rect(q, Color(0.93, 0.80, 0.56, 0.8), false, 3.0)
		leather(id, 0, q.get_center() - big * T * 0.5, T, 0.22 if id == held else 1.0)
	if by_key and on_coat: draw_rect(Rect2(o + Vector2(at) * C, Vector2.ONE * C).grow(2), Color("#ffc46a"), false, 4.0)
	if held != "":
		var p := aimed(); var ok := Board.on_lining(held, p, turn); var near_ := Rect2(o, full).grow(40).has_point(hand + lift) or by_key
		if ok and near_: leather(held, turn, o + Vector2(p) * C, C, 0.62)
		var g := Board.turned(held, turn)[grab]; var h := (o + (Vector2(at) + Vector2(0.62, 0.40)) * C if by_key else hand + lift) - (Vector2(g) + Vector2(0.5, 0.5)) * C; if not (ok and near_ and by_key): leather(held, turn, h, C * 1.02, 0.92, near_ and not ok)
	var id := meant(); var y0 := size.y - 84.0
	if note_t > 0.0 and note != "": write(note, Vector2(size.x * 0.34, y0 + 4), 30, font, minf(1.0, note_t * 2.0), size.x * 0.63, HORIZONTAL_ALIGNMENT_CENTER, Color("#ffc46a"))
	elif id != "": write(Board.PATCHES[id].name, Vector2(size.x * 0.34, y0 - 10), 42, head, 1.0, size.x * 0.63, HORIZONTAL_ALIGNMENT_CENTER); write(Board.PATCHES[id].does, Vector2(size.x * 0.34, y0 + 24), 26, font, 1.0, size.x * 0.63, HORIZONTAL_ALIGNMENT_CENTER)
	if touch:
		for b: Array in [[done_at(), "DONE"], [turn_at(), "TURN"]]:
			if b[1] == "TURN" and held == "": continue
			draw_rect(b[0], Color(0.91, 0.86, 0.75)); draw_rect(b[0], Color(0.05, 0.04, 0.04), false, 5.0); draw_string(font, b[0].position + Vector2(0, 42), b[1], HORIZONTAL_ALIGNMENT_CENTER, b[0].size.x, 27, Color(0.07, 0.06, 0.06))
	else: write("take and put down: click     turn: right button or R     done: E" if not by_key else "move: arrows     take and put down: Space     turn: R     done: E", Vector2(size.x * 0.34, size.y - 26), 20, font, 0.62, size.x * 0.63, HORIZONTAL_ALIGNMENT_CENTER)
	if not touch and not by_key: for k in 2: draw_circle(hand, 8.0 - 3.5 * k, Color("#0d0b0a") if k == 0 else Color("#ffc46a"))
