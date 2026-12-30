class_name LowHud extends FirstHud
## What the open world adds to the three flames: a small chart that fills in as you walk, the names of places, and one line for as long as it is true.
var note := ""                  # the line
var noted := ""                 # what it was, while it fades
var note_a := 0.0
var fought := false
const BOX := 164.0

func _ready() -> void:
	super()
	map = TextureRect.new(); map.size = Vector2.ONE * BOX; map.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(map); player = pic("map_player", Vector2(26, 26), map); move_child(fade, -1); get_viewport().size_changed.connect(layout); layout()
func layout() -> void: map.position = Vector2(screen().x - BOX - 26.0, 24.0)
func use_map(place: String, data: Dictionary) -> void:
	chart = Chart.new(); map.add_child(chart); map.move_child(chart, 0); chart.setup(place, data, 46.0, Vector2.ONE * BOX); player.z_index = 1
func let_go() -> void: super()

func _process(d: float) -> void:
	super(d); if hero and chart: chart.hero = hero; player.position = chart.at(hero.global_position) - Vector2(13, 13)
	var fight: bool = (Fx.world as Field).fighting; if fight and not fought and lore and lore.modulate.a > 0.0: if lore_tween: lore_tween.kill()
	if fight and lore: lore.modulate.a = move_toward(lore.modulate.a, 0.0, d * 3.0); lore_back.modulate.a = minf(lore_back.modulate.a, lore.modulate.a)
	fought = fight; map.modulate.a = move_toward(map.modulate.a, 0.35 if fight else 1.0, d * 2.0); if note != "": noted = note
	note_a = move_toward(note_a, 1.0 if note != "" else 0.0, d * (2.4 if note != "" else 1.2))

func paint() -> void:
	super(); if note_a > 0.0: line(noted, 58.0, 26, font, note_a * 0.94)

func _input(e: InputEvent) -> void:
	if chart and (e.is_action_pressed("map") and not e.is_echo() or sheet and e.is_action_pressed("ui_cancel") or e is InputEventScreenTouch and e.pressed and (sheet or map.get_global_rect().has_point(e.position))): get_viewport().set_input_as_handled(); open_sheet(); return
	super(e)
