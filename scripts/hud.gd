class_name Hud extends CanvasLayer
## Hearts, item slots, minimap, touch controls and fades.
const T := "res://assets/ui/"
var hearts: Array[TextureRect] = []
var slots := {}
var hero: Hero
var marks := {}
var map: TextureRect
var player: TextureRect
var post: ShaderMaterial
var hurt := 0.0
var fade: ColorRect
var title: Label
var hint: Label
var touch := false
var stick_id := -1
var stick_at := Vector2.ZERO
var pads := {}

func pic(n: String, size: Vector2, parent: Node) -> TextureRect:
	var r := TextureRect.new(); r.texture = load(T + n + ".png"); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; r.size = size; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; parent.add_child(r); return r

func text(size: int, y: float) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", load("res://assets/fonts/%s.woff2" % ("title" if size > 30 else "body"))); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", Color("#e9dcc0")); l.add_theme_color_override("font_outline_color", Color("#0d0b0a")); l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.set_anchors_preset(Control.PRESET_FULL_RECT); l.offset_top = y; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(l); return l

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var v := ColorRect.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; post = ShaderMaterial.new(); post.shader = load("res://shaders/post.gdshader"); v.material = post; add_child(v)
	add_hearts(); flask = Control.new(); flask.mouse_filter = Control.MOUSE_FILTER_IGNORE; flask.draw.connect(draw_flask); add_child(flask)
	var i := 0
	for n in ["sword", "shield", "lantern"]:
		var s := pic("slot", Vector2(78, 78), self); var ic := pic("icon_" + n, Vector2(66, 66), s); ic.position = Vector2(6, 6); slots[n] = [s, i, 0.0]; i += 1
	map = pic("minimap", Vector2(200, 200), self); player = pic("map_player", Vector2(30, 30), map)
	fade = ColorRect.new(); fade.color = Color(0.03, 0.03, 0.03, 1); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fade)
	title = text(44, 380); hint = text(24, 96); title.modulate.a = 0; hint.modulate.a = 0
	touch = DisplayServer.is_touchscreen_available() and OS.has_feature("web") or "--touch" in OS.get_cmdline_user_args()
	if touch:
		for p in [["attack", Vector2(-170, -330), 66.0], ["dodge", Vector2(-320, -250), 52.0], ["block", Vector2(-310, -390), 52.0], ["lantern", Vector2(-150, -478), 46.0]]: pads[p[0]] = {"at": p[1], "r": p[2], "id": -1}
		var o := Control.new(); o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.draw.connect(draw_touch.bind(o)); add_child(o); set_meta("pad", o)
	get_viewport().size_changed.connect(layout); layout()

func screen() -> Vector2: return get_viewport().get_visible_rect().size
func add_hearts() -> void:
	while hearts.size() < Game.max_hp / 2: var h := pic("heart_full", Vector2(38, 38), self); h.position = Vector2(33 + hearts.size() * 31, 29); hearts.append(h); move_child(h, 1)

## A gift takes its place beside the sword, shield and lantern.
func add_gift(n: String) -> void:
	if slots.has(n): return
	var s := pic("slot", Vector2(78, 78), self); var ic := pic("icon_" + n, Vector2(66, 66), s); ic.position = Vector2(6, 6); slots[n] = [s, slots.size(), 0.0]; move_child(s, 1); layout()

var big: Label; var small: Label
func banner(a: String, b: String, time := 3.0) -> void:
	if not big: big = text(72, 0); small = text(25, 0); big.offset_top = 112; small.offset_top = 204
	big.text = a; small.text = b; var t := create_tween()
	for l in [big, small]: l.modulate.a = 0.0
	t.tween_property(big, "modulate:a", 1.0, 0.7); t.parallel().tween_property(small, "modulate:a", 1.0, 1.2); t.tween_interval(time); t.tween_property(big, "modulate:a", 0.0, 0.9); t.parallel().tween_property(small, "modulate:a", 0.0, 0.7)

var boss: Node; var boss_full := 1.0; var boss_lag := 1.0; var bar: Control
func show_boss(b: Node, n: String) -> void:
	boss = b; boss_full = b.hp; boss_lag = 1.0; bar = Control.new(); bar.set_anchors_preset(Control.PRESET_FULL_RECT); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bar); move_child(bar, 1); bar.modulate.a = 0.0; create_tween().tween_property(bar, "modulate:a", 1.0, 0.8)
	bar.draw.connect(func():
		var s := screen(); var w := minf(620.0, s.x * 0.6); var at := Vector2((s.x - w) / 2, 58); var k := clampf(b.hp / boss_full, 0, 1) if is_instance_valid(b) else 0.0
		bar.draw_rect(Rect2(at - Vector2(5, 5), Vector2(w + 10, 24)), Color("#0d0b0a")); bar.draw_rect(Rect2(at - Vector2(2, 2), Vector2(w + 4, 18)), Color("#6e6353")); bar.draw_rect(Rect2(at, Vector2(w, 14)), Color("#241c1a"))
		bar.draw_rect(Rect2(at, Vector2(w * boss_lag, 14)), Color("#d9c08c")); bar.draw_rect(Rect2(at, Vector2(w * k, 14)), Color("#b5352f")); bar.draw_rect(Rect2(at, Vector2(w * k, 5)), Color("#d65a45"))
		for i in 2: bar.draw_string(load("res://assets/fonts/title.woff2"), at + Vector2(0, -12), n, HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color("#e9dcc0")) if i else bar.draw_string_outline(load("res://assets/fonts/title.woff2"), at + Vector2(0, -12), n, HORIZONTAL_ALIGNMENT_CENTER, w, 28, 8, Color("#0d0b0a")))
func hide_boss() -> void:
	if bar: var b := bar; bar = null; var t := create_tween(); t.tween_interval(1.0); t.tween_property(b, "modulate:a", 0.0, 1.0); t.tween_callback(b.queue_free)

## What the lantern has drunk: one flame for each heart it can give back. Beside it, the cinders you carry.
var flask: Control; var level := 0.0; var brim := 0.0; var coins := 0.0
func flame_shape(at: Vector2, s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in [[0, -15], [4, -8], [8, -2], [8.5, 5], [5, 10.5], [0, 12.5], [-5, 10.5], [-8.5, 5], [-7, -2], [-3, -6]]: p.append(at + Vector2(q[0], q[1]) * s)
	return p
func draw_flask() -> void:
	var n := Game.deep()
	for i in n:
		var at := Vector2(50 + i * 31, 93); var k := clampf(level - i, 0.0, 1.0); flask.draw_colored_polygon(flame_shape(at, 1.30), Color("#0d0b0a")); flask.draw_colored_polygon(flame_shape(at, 1.0), Color("#3a2f28"))
		if k > 0.02:
			var y := at.y + 13.0 - 28.0 * k; var cut := Geometry2D.intersect_polygons(flame_shape(at, 1.0), PackedVector2Array([Vector2(at.x - 12, y), Vector2(at.x + 12, y), Vector2(at.x + 12, at.y + 14), Vector2(at.x - 12, at.y + 14)])); var c := Color("#c9742f") if k < 1.0 else Color("#ffb04a").lerp(Color("#fff0c8"), 0.35 * brim)
			for p in cut: flask.draw_colored_polygon(p, c)
			if k >= 1.0: flask.draw_colored_polygon(flame_shape(at + Vector2(0, 4), 0.48), Color("#ffe9b8"))
	if coins > 0.0:
		var p := Vector2(66 + n * 31, 93); flask.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -15), p + Vector2(11, 0), p + Vector2(0, 15), p + Vector2(-11, 0)]), Color("#0d0b0a")); flask.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(6, 0), p + Vector2(0, 9), p + Vector2(-6, 0)]), Color("#ff9a3c")); var f: Font = load("res://assets/fonts/title.woff2"); flask.draw_string_outline(f, p + Vector2(18, 10), str(roundi(coins)), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 8, Color("#0d0b0a")); flask.draw_string(f, p + Vector2(18, 10), str(roundi(coins)), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#e9dcc0"))

func layout() -> void:
	var s := screen()
	for n in slots: slots[n][0].position = Vector2(s.x * 0.5 - 41 * slots.size() + 1 + slots[n][1] * 82, s.y - 104)
	map.position = Vector2(s.x - 242, s.y - 250)

func say(msg: String, time := 4.0) -> void: hint.text = msg; var t := create_tween(); t.tween_property(hint, "modulate:a", 1.0, 0.4); t.tween_interval(time); t.tween_property(hint, "modulate:a", 0.0, 0.8)
func fade_to(a: float, time: float) -> Tween: var t := create_tween(); t.tween_property(fade, "color:a", a, time); return t

func set_hp(hp: int) -> void:
	add_hearts()
	for i in hearts.size():
		var n := "heart_full" if hp >= i * 2 + 2 else ("heart_half" if hp == i * 2 + 1 else "heart_empty"); var tex: Texture2D = load(T + n + ".png")
		if hearts[i].texture != tex: hearts[i].texture = tex; hearts[i].pivot_offset = Vector2(19, 19); hearts[i].scale = Vector2.ONE * 1.6; create_tween().tween_property(hearts[i], "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Big places have a chart that fills in as you go: a round window beside you, and the whole sheet when you ask for it.
var chart: Chart; var sheet: Chart; var lore: Label; var lore_back: ColorRect; var lore_tween: Tween
func use_map(place: String, data: Dictionary) -> void:
	map.texture = null; chart = Chart.new(); map.add_child(chart); map.move_child(chart, 0); chart.setup(place, data, 58.0, Vector2(200, 200)); player.z_index = 1
func chart_mark(_p: Vector3) -> void: if chart: chart.queue_redraw()
## A paused game does not hear fingers lift, so nothing may stay held when a menu opens.
func let_go() -> void:
	stick_id = -1; if hero: hero.stick = Vector2.ZERO
	for n in pads: if pads[n].id >= 0: pads[n].id = -1; Input.action_release(n)
func open_sheet() -> void:
	if not chart or get_tree().paused and not sheet: return
	if sheet: sheet.get_parent().queue_free(); sheet = null; map.visible = true; get_tree().paused = false; Sfx.play("rustle", -10); return
	var s := screen(); var back := ColorRect.new(); back.color = Color(0.045, 0.040, 0.038, 0.94); back.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(back); sheet = Chart.new(); sheet.off = chart.off; back.add_child(sheet); map.visible = false; let_go(); get_tree().paused = true; Sfx.play("rustle", -8)
	var k := minf((s.x - 120.0) / chart.size_.x, (s.y - 250.0) / chart.size_.y); sheet.setup(chart.place, chart.data, 0.0, chart.size_ * k); sheet.position = Vector2((s.x - chart.size_.x * k) / 2, 130 + (s.y - 250.0 - chart.size_.y * k) / 2); sheet.hero = hero
	for l in [[text(52, 34), {"viaduct": "The Broken Viaduct", "harvest": "The Hollow Harvest", "lowlight": "Lowlight", "hell": "Hell"}.get(chart.place, "")], [text(24, s.y - 82), "%s        %s" % [chart.count(), "Tap to close" if touch else "M to close"]]]: l[0].text = l[1]; l[0].reparent(back, false)

## Something said, or read, or remembered. Stays low on the screen, out of the way of the eyes.
func tell(msg: String, time := 0.0) -> void:
	if not lore:
		lore_back = ColorRect.new(); lore_back.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/wash.gdshader"); lore_back.material = m; add_child(lore_back); move_child(lore_back, 1); lore = text(29, 0); lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lore.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; move_child(lore, 2)
	var s := screen(); var w := minf(1040.0, s.x - 80.0); lore.set_anchors_preset(Control.PRESET_TOP_LEFT); lore.position = Vector2((s.x - w) / 2, s.y - 226); lore.size = Vector2(w, 96); lore_back.position = Vector2((s.x - w) / 2 - 160, s.y - 246); lore_back.size = Vector2(w + 320, 136); lore.text = msg
	if lore_tween: lore_tween.kill()
	lore_tween = create_tween().set_parallel(); lore_tween.tween_property(lore, "modulate:a", 1.0, 0.5).from(0.0); lore_tween.tween_property(lore_back, "modulate:a", 1.0, 0.5); lore_tween.chain().tween_interval(time if time > 0.0 else 2.4 + msg.length() * 0.055); lore_tween.chain().tween_property(lore, "modulate:a", 0.0, 0.9); lore_tween.tween_property(lore_back, "modulate:a", 0.0, 0.9)

func on_map(p: Vector3) -> Vector2:
	if chart: return chart.at(p)
	return Vector2(103 + clampf(p.x * 6.6, -34, 54), 103 + clampf((p.z - 1.2) * 7.0, -38, 30))

func _process(d: float) -> void:
	hurt = maxf(0.0, hurt - d * 1.6); post.set_shader_parameter("hurt", hurt)
	if not hero: return
	level = lerpf(level, Game.fuel, 1.0 - exp(-12.0 * d)); brim = 0.5 + 0.5 * sin(Air.t * 7.0) if hero.burning() else 0.0; coins = move_toward(coins, Game.cinders, d * maxf(30.0, absf(Game.cinders - coins) * 4.0)); flask.queue_redraw()
	if chart: chart.hero = hero
	player.position = on_map(hero.global_position) - Vector2(15, 15)
	for b in get_tree().get_nodes_in_group("beasts"):
		if not marks.has(b) and not b.dead: marks[b] = pic("map_beast", Vector2(22, 22), map)
	for b in marks.keys():
		if not is_instance_valid(b) or b.dead: marks[b].queue_free(); marks.erase(b)
		else: var q := on_map(b.global_position); marks[b].position = q - Vector2(11, 11); marks[b].visible = not chart or q.distance_to(Vector2(100, 100)) < 88.0 and not b.get("asleep") and chart.known(b.global_position)
	if bar: boss_lag = move_toward(boss_lag, clampf(boss.hp / boss_full, 0, 1) if is_instance_valid(boss) else 0.0, d * 0.25); bar.queue_redraw()
	var on := {"leap": hero.state == Hero.S.LEAP, "ember": false, "sword": hero.state != Hero.S.BLOCK, "shield": hero.state == Hero.S.BLOCK, "lantern": hero.lantern_up}
	for n in slots:
		var s: TextureRect = slots[n][0]; s.texture = load(T + ("slot_active" if on[n] else "slot") + ".png")
	if touch: get_meta("pad").queue_redraw()

func draw_touch(o: Control) -> void:
	var s := screen(); var ink := Color(0.05, 0.04, 0.04, 0.45); var c := Color(0.85, 0.74, 0.54, 0.6)
	var b := stick_at if stick_id >= 0 else Vector2(190, s.y - 210)
	o.draw_circle(b, 84, ink); o.draw_arc(b, 84, 0, TAU, 48, c, 4, true); o.draw_circle(b + (hero.stick if hero else Vector2.ZERO) * 58, 34, c)
	for n in pads: var p: Dictionary = pads[n]; var at: Vector2 = s + p.at; o.draw_circle(at, p.r, Color(c, 0.35) if p.id >= 0 else ink); o.draw_arc(at, p.r, 0, TAU, 40, c, 4, true); o.draw_string(ThemeDB.fallback_font, at + Vector2(-50, 7), {"attack": "SLASH", "dodge": "ROLL", "block": "BLOCK", "lantern": "LANTERN"}[n], HORIZONTAL_ALIGNMENT_CENTER, 100, 20, Color("#efe3c8"))

func _input(e: InputEvent) -> void:
	if chart and (e.is_action_pressed("map") and not e.is_echo() or sheet and e.is_action_pressed("ui_cancel") or e is InputEventScreenTouch and e.pressed and (sheet or map.get_global_rect().has_point(e.position))): get_viewport().set_input_as_handled(); open_sheet(); return
	if not touch or not hero: return
	if e is InputEventScreenTouch:
		if e.pressed:
			var s := screen()
			for n in pads:
				if e.position.distance_to(s + pads[n].at) < pads[n].r * 1.15:
					pads[n].id = e.index
					Input.action_press(n); if n != "lantern": hero.press(n)
					return
			if e.position.x < s.x * 0.5 and stick_id < 0: stick_id = e.index; stick_at = e.position
		else:
			if e.index == stick_id: stick_id = -1; hero.stick = Vector2.ZERO
			for n in pads:
				if pads[n].id == e.index: pads[n].id = -1; Input.action_release(n)
	elif e is InputEventScreenDrag and e.index == stick_id: hero.stick = ((e.position - stick_at) / 70.0).limit_length(1.0)
