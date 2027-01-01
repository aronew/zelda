class_name Talk extends Control
## Somebody says something: a balloon beside whoever speaks, letter by letter, with a mumble. It never stops you, and when you walk away it closes.
## A press shows the whole line, the next press the next one, never both at once. What is said in passing goes on by itself.
signal shut
const WIDE := 390.0                # of the writing
const BIG := 27
const ROW := 34.0
const PACE := 30.0                 # letters a second
const REST := {".": 0.26, "!": 0.26, "?": 0.26, ",": 0.15, ":": 0.15}
const PAPER := Color("#efe3c4")
const INK := Color("#0d0b0a")
const SLAB := Color("#8f8f9b")      # what is carved in stone: no voice (pitch 0), all of it at once
var who: Node3D
var high := 1.0                    # his mouth, over his feet
var pitch := 1.0
var lines: Array = []
var at := 0
var by_itself := false
var shown := 0.0                   # letters
var rest := 0.0
var stood := 0.0                   # how long the whole line has been there
var open_ := 0.0
var rows: Array[String] = []
var wide := 0.0
var side := 1.0
var mumbled := 0
var touch := false
var hushed := false                # it did not come to its end: somebody walked away
var font: Font = load("res://assets/fonts/body.woff2")

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func on() -> bool: return not lines.is_empty()
func say(by: Node3D, what: Array, passing := true, high_ := 1.0, pitch_ := 1.0) -> void:
	hushed = false; who = by; lines = what; at = -1; by_itself = passing; high = high_; pitch = pitch_; if open_ > 0.5: open_ = 0.5
	next()
func next() -> void:
	at += 1; if at >= lines.size(): lines = []; shut.emit(); return
	shown = 0.0; rest = 0.0; stood = 0.0; mumbled = 0; rows = folded(lines[at]); wide = 90.0
	for r in rows: wide = maxf(wide, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG).x)
	var cam := get_viewport().get_camera_3d(); if cam and is_instance_valid(who) and at == 0: side = 1.0 if cam.unproject_position(who.global_position).x < size.x * 0.56 else -1.0
func letters() -> int: return (lines[at] as String).length() if on() else 0
func whole() -> bool: return shown >= letters()
func press() -> void:
	if not on(): return
	if whole(): Sfx.play("rustle", -20, 0.1); next()
	else: shown = letters()
func hush() -> void: if on(): hushed = true; lines = []; shut.emit()
## The line in rows, broken where a word ends.
func folded(s: String) -> Array[String]:
	var r: Array[String] = []; var row := ""
	for word in s.split(" "):
		var more := word if row == "" else row + " " + word
		if row != "" and font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG).x > WIDE: r.append(row); row = word
		else: row = more
	r.append(row); return r

func _process(d: float) -> void:
	if get_tree().paused: visible = false; return
	visible = true; open_ = move_toward(open_, 1.0 if on() else 0.0, d * (5.0 if on() else 6.5)); queue_redraw(); if not on(): return
	if not is_instance_valid(who): hush(); return
	if pitch <= 0.0: shown = letters()
	if whole():
		stood += d; if by_itself and stood > 1.3 + 0.032 * letters(): next()
		return
	rest -= d; if rest > 0.0 or open_ < 0.9: return
	var was := int(shown); shown = minf(shown + d * PACE, letters()); var s: String = lines[at]
	for i in range(was, int(shown)):
		if REST.has(s[i]) and i + 1 < s.length(): rest = REST[s[i]]; shown = i + 1; break
		if s[i] != " " and i >= mumbled + 3: mumbled = i; Sfx.play("mumble%d" % randi_range(1, 3), -13); (Sfx.pool[(Sfx.next + Sfx.pool.size() - 1) % Sfx.pool.size()] as AudioStreamPlayer).pitch_scale = pitch * randf_range(0.92, 1.10)

## A round thing drawn by hand: never quite even.
static func blob(c: Vector2, half: Vector2, n: int) -> PackedVector2Array:
	var r := PackedVector2Array(); var h := RandomNumberGenerator.new(); h.seed = n
	for i in 46: var a := i * TAU / 46.0; var e := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.46), signf(sin(a)) * pow(absf(sin(a)), 0.46)); r.append(c + e * half + Vector2(h.randf_range(-1.6, 1.6), h.randf_range(-1.6, 1.6)))
	return r
static func round_(p: PackedVector2Array) -> PackedVector2Array: var q := p.duplicate(); q.append(p[0]); q.append(p[1]); return q
func _draw() -> void:
	if open_ <= 0.0 or not is_instance_valid(who) or rows.is_empty(): return
	var cam := get_viewport().get_camera_3d(); var mouth := who.global_position + Vector3.UP * high; if not cam or cam.is_position_behind(mouth): return
	var m := cam.unproject_position(mouth); var half := Vector2(wide * 0.5 + 34.0, rows.size() * ROW * 0.5 + 20.0); var c := m + Vector2(side * (half.x + 34.0), -half.y - 58.0)
	c = Vector2(clampf(c.x, half.x + 18.0, size.x - half.x - 18.0), clampf(c.y, half.y + 18.0, size.y - half.y - 18.0))
	var foot := Vector2(clampf(m.x, c.x - half.x * 0.62, c.x + half.x * 0.62), c.y + half.y - 9.0); var tip := m + (foot - m).normalized() * minf(26.0, m.distance_to(foot) * 0.4)
	var k := open_ if not on() else 1.0 - pow(1.0 - open_, 3.0) * cos(open_ * 5.0); draw_set_transform(tip * (1.0 - k), 0.0, Vector2.ONE * k)
	var body := blob(c, half, at + rows[0].length()); var tail := PackedVector2Array([foot + Vector2(-17, 0), foot + Vector2(17, 0), foot.lerp(tip, 0.55) + Vector2(5.0 - 5.0 * side, 0), tip, foot.lerp(tip, 0.5) + Vector2(-8.0 - 5.0 * side, 0)])
	for p: PackedVector2Array in [body, tail]: draw_polyline(round_(p), INK, 11.0, true)
	var sheet := SLAB if pitch <= 0.0 else PAPER; draw_colored_polygon(tail, sheet); draw_colored_polygon(body, sheet)
	var n := int(shown) if on() else 9999; var y := c.y - rows.size() * ROW * 0.5 + 25.0
	for r in rows: draw_string(font, Vector2(c.x - wide * 0.5, y), r.substr(0, maxi(0, n)), HORIZONTAL_ALIGNMENT_LEFT, -1, BIG, Color("#1c1512")); n -= r.length() + 1; y += ROW
	if on() and whole() and not by_itself:
		var q := c + half * Vector2(0.94, 0.90) + Vector2(0, 2.5 * sin(Air.t * 5.0))
		if touch: draw_colored_polygon(PackedVector2Array([q + Vector2(-13, -9), q + Vector2(13, -9), q + Vector2(0, 11)]), INK)
		else: draw_rect(Rect2(q - Vector2(17, 15), Vector2(34, 34)), INK); draw_rect(Rect2(q - Vector2(14, 15), Vector2(28, 27)), Color("#ffc46a")); draw_string(font, q + Vector2(-14, 6), "E", HORIZONTAL_ALIGNMENT_CENTER, 28, 21, INK)
	draw_set_transform(Vector2.ZERO)
