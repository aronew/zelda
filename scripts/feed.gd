class_name Feed extends Control
## What a fire gives for cinders. Each gift changes how you fight, none of them is just a bigger number.
const GIFTS := [
	["edge", 30, "Whetted Edge", "The third blow of a combo cuts deeper."],
	["step", 45, "Burning Step", "Roll through a blow, and fire answers it."],
	["wax", 45, "Deep Lantern", "The lantern holds four draughts, and drinks faster."],
	["weight", 60, "Grave Weight", "Whoever you throw into others bursts into flame."],
	["thorn", 70, "Thorned Shield", "Catch a blow, and everyone close to you is thrown."],
	["last", 80, "Last Light", "With one heart left, you strike twice as hard."]]
var pick := 0; var big: Font = load("res://assets/fonts/title.woff2"); var small: Font = load("res://assets/fonts/body.woff2"); var rows: Array[Rect2] = []; var no := 0.0; var glow := 0.0; var age := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); get_parent().let_go(); get_tree().paused = true; Sfx.play("burn", -8); modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	while pick < GIFTS.size() - 1 and Game.has(GIFTS[pick][0]): pick += 1
func shut() -> void: get_tree().paused = false; Sfx.play("rustle", -10); queue_free()
func buy() -> void:
	var g: Array = GIFTS[pick]
	if Game.has(g[0]) or Game.cinders < g[1]: no = 1.0; Sfx.play("block", -12); return
	Game.cinders -= g[1]; Game.gifts[g[0]] = true; glow = 1.0; Sfx.play("ready", -2); Sfx.play("burn", -2)
func _process(d: float) -> void: no = maxf(0.0, no - d * 3.0); glow = maxf(0.0, glow - d * 1.4); age += d; queue_redraw()

func _input(e: InputEvent) -> void:
	if age < 0.15 or e.is_echo(): return
	var done := true
	if e.is_action_pressed("down") or e.is_action_pressed("right"): pick = (pick + 1) % GIFTS.size(); Sfx.play("cinder", -16)
	elif e.is_action_pressed("up") or e.is_action_pressed("left"): pick = (pick + GIFTS.size() - 1) % GIFTS.size(); Sfx.play("cinder", -16)
	elif e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
		var at := -1
		for i in rows.size(): if rows[i].has_point(e.position): at = i
		if at < 0: shut()
		elif at == pick: buy()
		else: pick = at; Sfx.play("cinder", -16)
	elif e.is_action_pressed("attack") or e.is_action_pressed("ui_accept") and not e.is_action_pressed("dodge"): buy()
	elif e.is_action_pressed("dodge") or e.is_action_pressed("block") or e.is_action_pressed("lantern") or e.is_action_pressed("ui_cancel"): shut()
	else: done = e is InputEventMouse or e is InputEventScreenDrag or e is InputEventScreenTouch
	if done: get_viewport().set_input_as_handled()

func words(f: Font, at: Vector2, s: String, n: int, c: Color, w := -1.0, how := HORIZONTAL_ALIGNMENT_LEFT) -> void: draw_string_outline(f, at, s, how, w, n, 7, Color("#0d0b0a")); draw_string(f, at, s, how, w, n, c)
var w := 0.0; var x := 0.0; var y := 0.0; var high := 0.0
func lay() -> void:
	w = minf(760.0, size.x - 60.0); x = (size.x - w) / 2; high = minf(82.0, (size.y - 250.0) / GIFTS.size()); y = (size.y - high * GIFTS.size()) / 2 + 34; rows.clear()
	for i in GIFTS.size(): rows.append(Rect2(x, y + i * high, w, high - 10))
func _draw() -> void:
	lay(); draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.040, 0.038, 0.86))
	words(big, Vector2(x, y - 62), "Feed the fire", 50, Color("#e9dcc0")); spark(Vector2(x + w - 104, y - 78), 11.0); words(big, Vector2(x + w - 84, y - 64), str(Game.cinders), 38, Color("#ffb45e").lerp(Color("#d64235"), no))
	for i in GIFTS.size():
		var g: Array = GIFTS[i]; var r := rows[i]; var on := i == pick; var have := Game.has(g[0]); var can: bool = Game.cinders >= g[1]
		draw_rect(r.grow(3), Color("#0d0b0a")); draw_rect(r, Color("#3a2b20").lerp(Color("#ff9a3c"), glow * 0.6) if on else Color("#211b18")); if on: draw_rect(r, Color("#d9a35c"), false, 2.0)
		var c := Color("#ffc477") if have else Color("#efe3c8") if can else Color("#a08e76"); words(big, r.position + Vector2(20, high * 0.42), g[2], 27, c); words(small, r.position + Vector2(20, high * 0.42 + 25), g[3], 19, c.darkened(0.12))
		if have: words(small, r.position + Vector2(w - 150, high * 0.52), "burning", 21, Color("#ffb45e"), 130.0, HORIZONTAL_ALIGNMENT_RIGHT)
		else: spark(r.position + Vector2(w - 84, high * 0.45), 8.0); words(big, r.position + Vector2(w - 68, high * 0.45 + 11), str(g[1]), 27, c)
	var pad: bool = get_parent().touch; words(small, Vector2(x, y + high * GIFTS.size() + 30), "Tap twice to give, outside to leave" if pad else "Slash to give        Roll to leave", 21, Color("#b8a888"), w, HORIZONTAL_ALIGNMENT_CENTER)
func spark(p: Vector2, r: float) -> void: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.5), p + Vector2(r * 1.05, 0), p + Vector2(0, r * 1.5), p + Vector2(-r * 1.05, 0)]), Color("#0d0b0a")); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.65, 0), p + Vector2(0, r), p + Vector2(-r * 0.65, 0)]), Color("#ff9a3c"))
