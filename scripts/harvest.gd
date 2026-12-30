extends Realm
## The Hollow Harvest, north of the viaduct: farm terraces at dusk. Not everything on the beds is a pumpkin, and not every scarecrow is empty.
var crop: Node3D; var sails: Node3D; var turn := 0.0; var haste := 0.35; var groan := 2.0

func mood() -> void:
	air_mist = Vector3(0.226, 0.146, 0.124); air_night = Vector3(0.100, 0.082, 0.088); evening = -21.0; canopy = "canopy"
	leafage = [Color("#46301c"), Color("#6a4524"), Color("#9a6a30"), Color("#6e4626"), Color("#94642e"), Color("#8a5a2c")]; super()

func dress() -> void:
	super(); var ground_mat: ShaderMaterial = load("res://shaders/earth.tres"); ground_mat.set_shader_parameter("zones", load("res://assets/models/harvest_zones.png")); ground_mat.set_shader_parameter("size", Vector2(data.size[0], data.size[1]))
	crop = load("res://assets/models/harvest_props.glb").instantiate(); var w := Wheat.new(); add_child(w); w.setup(data.wheat); var p := Pumpkins.new(); add_child(p); p.setup(data.pumpkins, crop)
	sails = crop.get_node("Sails").duplicate(); add_child(sails); sails.position = Vector3(data.mill[0], 0, data.mill[1]) + Vector3(1.42, 3.9, 1.42); sails.rotation.y = PI / 4
	for q in data.mark.still: straw(flat(q)).never = true
	if still: for q in data.mark.straws: straw(flat(q))
	if still: for q in data.mark.gourds: gourd(flat(q))

func straw(at: Vector3) -> Straw: return foe(Straw.new(), crop.get_node("Straw").duplicate(), at, 0.30) as Straw
func gourd(at: Vector3) -> Gourd: return foe(Gourd.new(), crop.get_node("Gourd").duplicate(), at, 0.34) as Gourd
func arrive(kind: String, at: Vector3) -> Node3D:
	if kind in ["gourd", "straw"]: var b: Foe = gourd(at) if kind == "gourd" else straw(at); b.wake(); return b
	return super(kind, at)

func open_up() -> void:
	hud.banner("The Hollow Harvest", "" if Game.done.has("harvest") else "Nobody came back for the crop.", 2.6); Game.done.harvest = true
	for p in M.beasts: spawn(flat(p))
	for p in M.ravens: raven(flat(p)).perch(p[2])
	for p in M.straws: straw(flat(p))
	for p in M.gourds: gourd(flat(p))
	for k in ["heart_isle", "heart_orchard"]: if not Game.done.has(k): thing(k, flat(M[k]) + Vector3(0, 0.75, 0))
	if not Game.done.has("nook"): thing("sip", flat(M.nook_gift) + Vector3(0, 0.5, 0))

func found(n: String) -> void:
	if n == "nook": Game.done.nook = true; hud.say("Some leaves hide more than the ground.", 3.2)

func won(_g: String) -> void: haste = 6.0; Air.gust(1.0); create_tween().tween_property(self, "haste", 0.35, 7.0).set_ease(Tween.EASE_OUT)

func happen(p: Vector3) -> void:
	if fight == "" and not Game.done.has("yard") and within(M.yard, 0.74):
		battle("yard", M.waves); look = Vector3(39.6, 0, 11.4); haste = 3.2; Sfx.play("creak", 3, 0.0); var t := create_tween(); t.tween_interval(1.7); t.tween_callback(func(): look = Vector3.INF); t.tween_property(self, "haste", 0.8, 3.0)
	if Game.done.has("yard") and p.z < 3.6 and p.x > 58.0 and not leaving: finish()
	if not told.has("isle") and not Game.leap and p.z < 30.6 and absf(p.x - 15.5) < 3.5: hint("isle", "Too far to jump. For now.")

func _process(d: float) -> void:
	super(d); var g := Air.at(Vector3(data.mill[0], 0, data.mill[1])); turn = lerpf(turn, haste + 2.4 * g, 1.0 - exp(-1.2 * d)); sails.rotate_object_local(Vector3.BACK, -turn * d); groan -= turn * d
	if groan < 0.0: groan = PI / 2; var v := Vector3(data.mill[0], 0, data.mill[1]).distance_to(hero.global_position); if v < 13.0 and not still: Sfx.play("creak", -17.0 - v * 0.6, 0.2)

func finish() -> void:
	leaving = true; hero.frozen = true; hero.invuln = 99.0; hud.title.text = "The road goes on, and there is smoke at the end of it.\nThe rest of Emberfall is still being drawn."; var t := hud.fade_to(1.0, 1.4); t.tween_property(hud.title, "modulate:a", 1.0, 0.8); t.tween_interval(5.0); t.tween_property(hud.title, "modulate:a", 0.0, 0.8)
	t.tween_callback(func(): if not has_meta("bot"): Game.fresh_start(); Game.travel("courtyard"))
