class_name Chart extends Control
## The map of a big place. Only what you have walked past is drawn. As a round window it follows the hero; as a sheet it shows everything seen so far.
var place := ""; var data: Dictionary; var size_ := Vector2.ONE; var span := 0.0; var hero: Hero; var mid := Vector2.ZERO; var last := Vector2(-99, -99); var mat: ShaderMaterial; var paper: ColorRect; var over: Control
static var ink: ImageTexture; static var ink_of := ""

func setup(p: String, d: Dictionary, units: float, box: Vector2) -> void:
	place = p; data = d; size_ = Vector2(d.size[0], d.size[1]); span = units; size = box; mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS; mid = size_ / 2
	if not Game.seen.has(p): var i := Image.create(int(size_.x), int(size_.y), false, Image.FORMAT_L8); Game.seen[p] = i; ink_of = ""
	if ink_of != p or not ink: ink = ImageTexture.create_from_image(Game.seen[p]); ink_of = p
	paper = ColorRect.new(); paper.size = box; paper.mouse_filter = MOUSE_FILTER_IGNORE; mat = ShaderMaterial.new(); mat.shader = load("res://shaders/chart.gdshader"); mat.set_shader_parameter("sheet", load("res://assets/ui/map_%s.png" % p)); mat.set_shader_parameter("seen", ink); mat.set_shader_parameter("round_window", 1.0 if units > 0.0 else 0.0); paper.material = mat; add_child(paper)
	over = Control.new(); over.size = box; over.mouse_filter = MOUSE_FILTER_IGNORE; over.draw.connect(marks); add_child(over)

func known(p: Vector3) -> bool: return p.x > 0 and p.z > 0 and p.x < size_.x - 1 and p.z < size_.y - 1 and Game.seen[place].get_pixel(int(p.x), int(p.z)).r > 0.4
func scale_() -> float: return size.x / span if span > 0.0 else size.x / size_.x
func at(p: Vector3) -> Vector2: return size / 2 + (Vector2(p.x, p.z) - mid) * scale_()

## Everything near enough to have been on the screen, but not what the leaves still hide.
func reveal(p: Vector2) -> void:
	var img: Image = Game.seen[place]; var hidden: Array = data.covers.filter(func(c): return not Game.done.has("cover_" + c.name))
	for y in range(maxi(0, int(p.y) - 8), mini(int(size_.y), int(p.y) + 9)):
		for x in range(maxi(0, int(p.x) - 11), mini(int(size_.x), int(p.x) + 12)):
			var v := clampf(1.9 - 1.9 * Vector2((x - p.x) / 11.0, (y - p.y) / 8.0).length(), 0.0, 1.0); if v <= img.get_pixel(x, y).r: continue
			if hidden.any(func(c): return absf(x - c.zone[0]) < c.zone[2] and absf(y - c.zone[1]) < c.zone[3]): continue
			img.set_pixel(x, y, Color(v, v, v))
	ink.update(img)

func _process(_d: float) -> void:
	if not hero or not is_instance_valid(hero): return
	var p := Vector2(hero.global_position.x, hero.global_position.z)
	if span > 0.0:
		mid = p
		if p.distance_to(last) > 0.9: last = p; reveal(p)
	mat.set_shader_parameter("mid", mid / size_); mat.set_shader_parameter("wide", size / scale_() / size_); over.queue_redraw()

func lamps() -> Array: return data.mark.get("lamps", [])
func finds() -> Array: return data.mark.get("finds", [])
func count() -> String:
	if not finds().is_empty(): var n: Array = Fx.world.found_of(); return "%d of %d found" % n
	return "" if lamps().is_empty() else "%d of %d lamps burn" % [lamps().filter(func(l): return Game.done.has("lamp_" + l.id)).size(), lamps().size()]
func marks() -> void:
	var k := 1.0 if span > 0.0 else 1.5; var r := size.x / 2 - 13.0
	for l in lamps():
		var q := at(Vector3(l.at[0], 0, l.at[1])); if span > 0.0 and q.distance_to(size / 2) > r: continue
		if Game.done.has("lamp_" + l.id): over.draw_circle(q, 4.6 * k, Color("#0d0b0a")); over.draw_circle(q, 3.2 * k, Color("#f0b848"))
		elif Game.seen[place].get_pixel(int(l.at[0]), int(l.at[1])).r > 0.6: over.draw_circle(q, 3.6 * k, Color("#0d0b0a")); over.draw_circle(q, 2.0 * k, Color("#8d8268"))
	for f in finds():                             # what you have seen and not taken yet, and what grows across the ways
		if Game.done.has("found_" + f.id) or not Game.done.has("saw_" + f.id): continue
		var q := at(Vector3(f.at[0], 0, f.at[1])); if span > 0.0 and q.distance_to(size / 2) > r: continue
		over.draw_circle(q, 6.0 * k, Color("#0d0b0a")); over.draw_arc(q, 3.8 * k, 0, TAU, 16, Color("#f0b848"), 2.2 * k, true)
	if Game.done.has("saw_fire") and not Game.done.has("burning"): var q := at(Vector3(data.mark.fire[0], 0, data.mark.fire[1])); if span <= 0.0 or q.distance_to(size / 2) < r: over.draw_circle(q, 7.5 * k, Color("#0d0b0a")); over.draw_circle(q, 5.2 * k, Color("#ff8a2c")); over.draw_circle(q, 2.4 * k, Color("#ffe2a0"))
	for t in data.mark.get("thorns", []):
		if not t is Dictionary or Game.done.has("burnt_" + t.id) or Game.seen[place].get_pixel(int(t.at[0]), int(t.at[1])).r < 0.5: continue
		var q := at(Vector3(t.at[0], 0, t.at[1])); if span > 0.0 and q.distance_to(size / 2) > r: continue
		var a := Vector2(0, 3.3) if t.way == "x" else Vector2(3.3, 0); a *= scale_(); var n := a.orthogonal().normalized() * 3.2 * k; over.draw_line(q - a, q + a, Color("#0d0b0a"), 5.0 * k); over.draw_line(q - a, q + a, Color("#8a4a42"), 2.2 * k); for i in 4: var c := q + a * (-0.75 + 0.5 * i); over.draw_line(c - n, c + n, Color("#8a4a42"), 1.6 * k)
	for f in data.mark.rest:
		var q := at(Vector3(f[0], 0, f[1])); if span > 0.0 and q.distance_to(size / 2) > r or Game.seen[place].get_pixel(int(f[0]), int(f[1])).r < 0.6: continue
		var on: bool = Game.rest != null and Game.rest.distance_to(Vector3(f[0], 0, f[1])) < 2.0; var c := PackedVector2Array([q + Vector2(0, -6) * k, q + Vector2(5, 0) * k, q + Vector2(0, 6) * k, q + Vector2(-5, 0) * k]); over.draw_colored_polygon(c, Color("#0d0b0a")); var e := PackedVector2Array(); for v in c: e.append(q + (v - q) * 0.62)
		over.draw_colored_polygon(e, Color("#ff7a3a") if on else Color("#a08c6c"))
	if span <= 0.0 and hero: var q := at(hero.global_position); over.draw_circle(q, 9.0, Color("#0d0b0a")); over.draw_circle(q, 6.0, Color("#e9dcc0"))
