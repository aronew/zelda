class_name LowHud extends FirstHud
signal gift_shut
## What the open world adds: your teeth, a small chart that fills in as you walk, what somebody asks for what lies in front of you, the coat, and one line for as long as it is true.
var note := ""                  # the line
var noted := ""                 # what it was, while it fades
var note_a := 0.0
var fought := false
var gift := []                  # something new: its name, what it does, a small line under that, and which patch it is
var gift_t := 0.0
var gift_a := 0.0
var earned := 0.0               # teeth have just come in
var purse := 0.0                # and are counted one by one
var purse_a := 0.0
var offer := {}                 # what lies in front of you, and what he wants for it
var offer_a := 0.0
var coat: Coat
const BOX := 164.0

func _ready() -> void:
	super(); purse = Game.teeth
	map = TextureRect.new(); map.size = Vector2.ONE * BOX; map.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(map); player = pic("map_player", Vector2(26, 26), map); move_child(fade, -1); get_viewport().size_changed.connect(layout); layout()
func layout() -> void: map.position = Vector2(screen().x - BOX - 26.0, 24.0)
func use_map(place: String, data: Dictionary) -> void:
	chart = Chart.new(); map.add_child(chart); map.move_child(chart, 0); chart.setup(place, data, 46.0, Vector2.ONE * BOX); player.z_index = 1
## A card you close yourself, but not by accident: not in the first moment.
func show_gift(name_: String, does: String, more := "", patch := "") -> void: gift = [name_, does, more, patch if Board.PATCHES.has(patch) else ""]; gift_t = 0.0; if lore: lore.modulate.a = 0.0; lore_back.modulate.a = 0.0
func shut_gift() -> void: if gift_t > 1.1 and gift_a > 0.5: gift_t = -1.0; Sfx.play("rustle", -12); gift_shut.emit()
func has_gift() -> bool: return not gift.is_empty() and gift_t >= 0.0
## The coat, over everything, until you are done with it.
func show_coat(fresh := "") -> void:
	if coat or get_tree().paused: return
	let_go(); coat = Coat.new(); coat.touch = touch; coat.fresh = fresh; add_child(coat); map.visible = false; get_tree().paused = true; Sfx.play("rustle", -6)
	if hero is Hunter and (hero as Hunter).bot and (hero as Hunter).bot.has_method("sew_all"): (hero as Hunter).bot.sew_all()
	await coat.shut; coat.queue_free(); coat = null; map.visible = true; get_tree().paused = false

func _process(d: float) -> void:
	if has_gift(): gift_t += d; if hero is Hunter and (hero as Hunter).bot and gift_t > 1.7: shut_gift()
	gift_a = move_toward(gift_a, 1.0 if has_gift() else 0.0, d * 4.0); earned = maxf(0.0, earned - d * 3.0); purse = move_toward(purse, Game.teeth, d * maxf(14.0, absf(Game.teeth - purse) * 5.0)); purse_a = move_toward(purse_a, 1.0 if Game.teeth > 0 or purse > 0.0 or Game.done.has("met_tailor") else 0.0, d * 3.0)
	super(d); if hero and chart: chart.hero = hero; player.position = chart.at(hero.global_position) - Vector2(13, 13)
	var w := Fx.world as Lowlight; if not w: return
	var g: Dictionary = w.trader.near_.get("d", {}) if w.trader else {}; if not g.is_empty(): offer = g
	offer_a = move_toward(offer_a, 1.0 if not g.is_empty() and w.hand == "buy" else 0.0, d * 7.0)
	var fight: bool = w.fighting; if fight and not fought and lore and lore.modulate.a > 0.0: if lore_tween: lore_tween.kill()
	if fight and lore: lore.modulate.a = move_toward(lore.modulate.a, 0.0, d * 3.0); lore_back.modulate.a = minf(lore_back.modulate.a, lore.modulate.a)
	fought = fight; map.modulate.a = move_toward(map.modulate.a, 0.0 if has_gift() or w.showing else 0.35 if fight else 1.0, d * 2.0); if note != "": noted = note
	note_a = move_toward(note_a, 1.0 if note != "" else 0.0, d * (2.4 if note != "" else 1.2))

func keys(s: Vector2) -> void: if gift_a <= 0.0 and offer_a <= 0.0 and not by_frame() and not sheet: super(s)
## Next to the frame, once you know what it is for.
func by_frame() -> bool: var w := Fx.world as Lowlight; return w != null and w.hand == "coat" and w.is_done("knows_coat") and not touch
func teach(s: Vector2) -> void: if gift_a <= 0.0 and offer_a <= 0.0 and not sheet: super(s)
func paint() -> void:
	if coat or Fx.world is Lowlight and (Fx.world as Lowlight).showing: return
	super(); var s := screen()
	if purse_a > 0.0:
		var at := TOP + Vector2(-7, 74); var k := 1.0 + 0.35 * earned; var c := Color("#efe3c4").lerp(Color("#fff8e4"), earned)
		o.draw_colored_polygon(tooth(at, 1.35 * k, 0.25), Color(INK, purse_a)); o.draw_colored_polygon(tooth(at, 0.95 * k, 0.25), Color(c, purse_a)); o.draw_string_outline(head, at + Vector2(21, 11), str(roundi(purse)), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 9, Color(INK, purse_a)); o.draw_string(head, at + Vector2(21, 11), str(roundi(purse)), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(c, purse_a))
	var w := Fx.world as Lowlight
	if note_a > 0.0 and gift_a <= 0.0: line(noted, 58.0, 26, font, note_a * 0.94)
	if by_frame() and gift_a <= 0.0:
		var new := Game.spare > 0 or Game.patches.any(func(p: String) -> bool: return not Game.sewn.has(p)); cap(Vector2(s.x * 0.5 - 92, s.y - 66), 42, "E", 1.0); line("your coat" if not new else "your coat: something to sew in", s.y - 57, 25, font, 1.0, s.x * 0.5 - 60, 340.0 if new else 160.0)
	if offer_a > 0.0 and gift_a <= 0.0: sale(s, w)
	if gift_a <= 0.0: return
	var h := 214.0 if gift[2] != "" else 176.0; var y := s.y - h - (24.0 if s.y > 520.0 else 0.0); o.draw_rect(Rect2(0, y, s.x, s.y - y), Color(0.045, 0.040, 0.038, 0.86 * gift_a)); o.draw_rect(Rect2(0, y, s.x, 3.0), Color(0.94, 0.72, 0.28, 0.6 * gift_a))
	line(gift[0], y + 66.0, 56, head, gift_a); line(gift[1], y + 108.0, 29, font, gift_a); if gift[2] != "": line(gift[2], y + 144.0, 24, font, gift_a * 0.85)
	if gift[3] != "": lie(gift[3], Vector2(s.x * 0.86, y + h * 0.5), 34.0, gift_a)
	if gift_t > 1.1: line("Tap" if touch else "Space", y + h - 18.0, 22, font, gift_a * (0.55 + 0.35 * sin(Air.t * 4.0)))
## A patch as it would lie on the coat, with its middle at p.
func lie(id: String, p: Vector2, c: float, a: float) -> void:
	var big := Vector2.ZERO; for q in Board.turned(id, 0): big = Vector2(maxf(big.x, q.x + 1), maxf(big.y, q.y + 1))
	Coat.patch_on(o, id, 0, p - big * c * 0.5, c, a)
## What it is, what it does, and what he wants for it.
func sale(s: Vector2, w: Lowlight) -> void:
	var g := offer; var a := offer_a; var c: Array = [Board.PATCHES[g.what].name, Board.PATCHES[g.what].does] if g.kind == "patch" else {"heart": ["A Heart", "One wound more before you fall."], "lining": ["A Piece of Lining", "Room for one square more in your coat."], "map": ["The Tailor's Map", "All the ground there is, and where the jaws lie."]}[g.kind]
	var y := s.y - 176.0; o.draw_rect(Rect2(0, y, s.x, 176.0), Color(0.045, 0.040, 0.038, 0.84 * a)); line(c[0], y + 52.0, 44, head, a); line(c[1], y + 88.0, 27, font, a)
	var dear: bool = Game.teeth < int(g.price); var at := Vector2(s.x * 0.5 - 62, y + 130.0); var ink_ := Color("#d2563f") if dear else Color("#efe3c4"); o.draw_colored_polygon(tooth(at, 1.3, 0.25), Color(INK, a)); o.draw_colored_polygon(tooth(at, 0.92, 0.25), Color(ink_, a)); o.draw_string_outline(head, at + Vector2(18, 11), str(int(g.price)), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 9, Color(INK, a)); o.draw_string(head, at + Vector2(18, 11), str(int(g.price)), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(ink_, a))
	if not touch: cap(at + Vector2(110, 0), 42, "E", a * (0.45 if dear else 1.0)); line("buy", at.y + 9, 25, font, a * (0.45 if dear else 1.0), at.x + 128, 60)
	if g.kind == "patch": lie(g.what, Vector2(s.x * 0.80, y + 88.0), 30.0, a)

func _input(e: InputEvent) -> void:
	if coat: return
	if has_gift():
		if e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed: get_viewport().set_input_as_handled(); shut_gift()
		return
	if chart and (e.is_action_pressed("map") and not e.is_echo() or sheet and e.is_action_pressed("ui_cancel") or e is InputEventScreenTouch and e.pressed and (sheet or map.get_global_rect().has_point(e.position))): get_viewport().set_input_as_handled(); open_sheet(); return
	super(e)
