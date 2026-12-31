class_name LowHud extends FirstHud
signal gift_shut
## What the open world adds to the three flames: a small chart that fills in as you walk, the names of places, and one line for as long as it is true.
var note := ""                  # the line
var noted := ""                 # what it was, while it fades
var note_a := 0.0
var fought := false
var gift := []                  # something new: its name, what it does, and a small line under that
var gift_t := 0.0
var gift_a := 0.0
const BOX := 164.0

func _ready() -> void:
	super()
	map = TextureRect.new(); map.size = Vector2.ONE * BOX; map.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(map); player = pic("map_player", Vector2(26, 26), map); move_child(fade, -1); get_viewport().size_changed.connect(layout); layout()
func layout() -> void: map.position = Vector2(screen().x - BOX - 26.0, 24.0)
func use_map(place: String, data: Dictionary) -> void:
	chart = Chart.new(); map.add_child(chart); map.move_child(chart, 0); chart.setup(place, data, 46.0, Vector2.ONE * BOX); player.z_index = 1
## A card you close yourself, but not by accident: not in the first moment.
func show_gift(name_: String, does: String, more := "") -> void: gift = [name_, does, more]; gift_t = 0.0; if lore: lore.modulate.a = 0.0; lore_back.modulate.a = 0.0
func shut_gift() -> void: if gift_t > 1.5 and gift_a > 0.5: gift_t = -1.0; Sfx.play("rustle", -12); gift_shut.emit()
func has_gift() -> bool: return not gift.is_empty() and gift_t >= 0.0

func _process(d: float) -> void:
	if has_gift(): gift_t += d; if hero is Kindler and (hero as Kindler).bot and gift_t > 1.7: shut_gift()
	gift_a = move_toward(gift_a, 1.0 if has_gift() else 0.0, d * 4.0)
	super(d); if hero and chart: chart.hero = hero; player.position = chart.at(hero.global_position) - Vector2(13, 13)
	var fight: bool = (Fx.world as Field).fighting; if fight and not fought and lore and lore.modulate.a > 0.0: if lore_tween: lore_tween.kill()
	if fight and lore: lore.modulate.a = move_toward(lore.modulate.a, 0.0, d * 3.0); lore_back.modulate.a = minf(lore_back.modulate.a, lore.modulate.a)
	fought = fight; map.modulate.a = move_toward(map.modulate.a, 0.0 if has_gift() else 0.35 if fight else 1.0, d * 2.0); if note != "": noted = note
	note_a = move_toward(note_a, 1.0 if note != "" else 0.0, d * (2.4 if note != "" else 1.2))

func keys(s: Vector2) -> void: if gift_a <= 0.0: super(s)
func paint() -> void:
	super(); if note_a > 0.0 and gift_a <= 0.0: line(noted, 58.0, 26, font, note_a * 0.94)
	var th: int = (Fx.world as Lowlight).thirds() % 3
	if th > 0:                      # a flame that is not whole yet
		var at := Vector2(58 + most * 46, 68); for i in 3: var q := at + Vector2.from_angle(-PI / 2 + i * TAU / 3.0) * 9.0; o.draw_circle(q, 6.6, Color("#0d0b0a")); o.draw_circle(q, 4.4, Color("#f0a03c") if i < th else Color("#3a3330"))
	if gift_a <= 0.0: return
	var s := screen(); var h := 214.0 if gift[2] != "" else 176.0; var y := s.y - h - (24.0 if s.y > 520.0 else 0.0); o.draw_rect(Rect2(0, y, s.x, s.y - y), Color(0.045, 0.040, 0.038, 0.86 * gift_a)); o.draw_rect(Rect2(0, y, s.x, 3.0), Color(0.94, 0.72, 0.28, 0.6 * gift_a))
	line(gift[0], y + 66.0, 56, head, gift_a); line(gift[1], y + 108.0, 29, font, gift_a); if gift[2] != "": line(gift[2], y + 144.0, 24, font, gift_a * 0.85)
	if gift_t > 1.5: line("Tap" if touch else "Space", y + h - 18.0, 22, font, gift_a * (0.55 + 0.35 * sin(Air.t * 4.0)))

func _input(e: InputEvent) -> void:
	if has_gift():
		if e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed: get_viewport().set_input_as_handled(); shut_gift()
		return
	if chart and (e.is_action_pressed("map") and not e.is_echo() or sheet and e.is_action_pressed("ui_cancel") or e is InputEventScreenTouch and e.pressed and (sheet or map.get_global_rect().has_point(e.position))): get_viewport().set_input_as_handled(); open_sheet(); return
	super(e)
