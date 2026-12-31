extends Node
## What the hero carries from place to place. The first version keeps it for one sitting; the first area of the fresh start writes it down.
var leap := false            # the Gale Leap: the roll crosses drops
var ember := false           # the Ember: a slash burns ivy
var max_hp := 10
var hp := 10
var fuel := 0.0              # what the lantern has drunk, in parts: one part heals a heart
var cinders := 0             # what the fallen leave; the fires take them
var gifts := {}              # what the fires gave for them (feed.gd)
func has(g: String) -> bool: return gifts.has(g)
func deep() -> int: return 4 if has("wax") else 3
func drink(n: float) -> void: fuel = clampf(fuel + n * (1.35 if has("wax") else 1.0), 0.0, deep())
var done := {}               # things that happen once: fights won, hearts taken, bridges fallen
var rest: Variant = null     # where to stand up again
var place := "courtyard"
var entry := ""              # the way you came in by
var seen := {}               # place -> picture of what has been walked past, for the chart

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gifts="): leap = "leap" in a; ember = "ember" in a
		if a.begins_with("--fire="): for k in a.substr(7).split(","): gifts[k] = true
		if a.begins_with("--done="): for k in a.substr(7).split(","): done[k] = true
		if a.begins_with("--at="): var p := a.substr(5).split(","); rest = Vector3(float(p[0]), 0, float(p[1]))
		if a.begins_with("--have="): patches = Array(a.substr(7).split(","))                      # patches for a test; they are sewn on where there is room
		if a.begins_with("--teeth="): teeth = int(a.substr(8))
		if a.begins_with("--spare="): spare = int(a.substr(8))
		if a == "--life": add_child(load("res://scripts/dev_life.gd").new())
		if a.begins_with("--area="): travel.call_deferred(a.substr(7), "", false)

func travel(to: String, by := "", fresh := true) -> void:
	place = to; entry = by
	if fresh: rest = null
	Engine.time_scale = 1.0
	if not here(to): await fetched(to)
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % to)

## In the browser each big place is a file of its own (web/build.sh). The page fetches them while the courtyard is played and lays them in /packs.
const PACKS := ["viaduct", "harvest"]
var packs := {}
func here(to: String) -> bool:
	if not OS.has_feature("web") or to not in PACKS or packs.has(to): return true
	var f := "/packs/%s.pck" % to
	if FileAccess.file_exists(f) and ProjectSettings.load_resource_pack(f, false): packs[to] = true
	return packs.has(to)
func fetched(to: String) -> void:
	var c := CanvasLayer.new(); c.layer = 60; add_child(c); var l := Label.new(); c.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); l.add_theme_font_override("font", load("res://assets/fonts/body.woff2")); l.add_theme_constant_override("outline_size", 8); l.add_theme_color_override("font_outline_color", Color("#0d0b0a")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 30); l.add_theme_color_override("font_color", Color("#e9dcc0"))
	while not here(to):
		var p = JavaScriptBridge.eval("window.emberRoad ? window.emberRoad('%s') : ''" % to); l.text = "The road ahead is being drawn\n%s" % (p if p is String else ""); await get_tree().create_timer(0.25, true, false, true).timeout
	c.queue_free()

## The fresh start: money, and a coat with things sewn on (first/board.gd). It keeps all of it between two visits.
var teeth := 0
var patches: Array = []      # every patch you have
var sewn := {}               # patch -> [across, down, quarter turns]
var squares: Array = []      # which squares of the lining are open. None noted: the ones you begin with
var spare := 0               # lining you have found and not sewn in yet
var left: Array = []         # where you fell last, and how many teeth lie there
var deaths := 0
var killer := ""             # what put you down last
var played := 0.0
## Version goes up when old notes no longer fit the ground.
const NOTES := "user://lowlight.json"
const VERSION := 5
var saving := false
func save() -> void:
	if not saving: return
	var f := FileAccess.open(NOTES, FileAccess.WRITE); if not f: return
	var maps := {}; for k: String in ["lowlight", "hell"]: if seen.has(k): maps[k] = Marshalls.raw_to_base64((seen[k] as Image).save_png_to_buffer())
	f.store_string(JSON.stringify({"v": VERSION, "done": done.keys(), "rest": [rest.x, rest.z] if rest != null else [], "teeth": teeth, "patches": patches, "sewn": sewn, "squares": squares, "spare": spare, "left": left, "deaths": deaths, "killer": killer, "played": roundi(played), "seen": maps})); f.close()
	if OS.has_feature("web"): JavaScriptBridge.eval("try{localStorage.setItem('emberfall_lowlight','%d')}catch(e){}" % VERSION)
func load_notes() -> void:
	if not FileAccess.file_exists(NOTES): return
	var n: Variant = JSON.parse_string(FileAccess.get_file_as_string(NOTES)); if not n is Dictionary or n.get("v") != float(VERSION): return
	for k in n.done: done[k] = true
	if n.rest.size() == 2: rest = Vector3(n.rest[0], 0, n.rest[1])
	teeth = int(n.teeth); patches = n.patches; sewn = n.sewn; squares = n.squares.map(func(q: Variant) -> int: return int(q)); spare = int(n.spare); left = n.left; deaths = int(n.deaths); played = float(n.played); killer = n.killer
	for k: String in n.seen: var i := Image.new(); if i.load_png_from_buffer(Marshalls.base64_to_raw(n.seen[k])) == OK: i.convert(Image.FORMAT_L8); seen[k] = i
	Chart.dry()

func fresh_start() -> void: leap = false; ember = false; max_hp = 10; hp = 10; done = {}; fuel = 0.0; cinders = 0; gifts = {}; rest = null; entry = ""; seen = {}; teeth = 0; patches = []; sewn = {}; squares = []; spare = 0; left = []; deaths = 0; killer = ""; played = 0.0
