class_name DarkHud extends Hud
## Nearly nothing: a frame of dark, a fade, and a key drawn over your head the first time you need it.
var light_id := -1; var ask := ""; var ask_a := 0.0; var o := Control.new(); var ended := false; var end_a := 0.0; var font: Font = load("res://assets/fonts/body.woff2"); var head: Font = load("res://assets/fonts/title.woff2")
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; var v := ColorRect.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; post = ShaderMaterial.new(); post.shader = load("res://shaders/post.gdshader"); v.material = post; add_child(v)
	fade = ColorRect.new(); fade.color = Color(0.03, 0.03, 0.03, 1); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(fade)
	touch = DisplayServer.is_touchscreen_available() and OS.has_feature("web") or "--touch" in OS.get_cmdline_user_args(); o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; o.draw.connect(paint); add_child(o)
func use_map(_p: String, _d: Dictionary) -> void: pass
func set_hp(_h: int) -> void: pass
func add_gift(_n: String) -> void: pass
func let_go() -> void: stick_id = -1; light_id = -1; Input.action_release("lantern"); if hero: hero.stick = Vector2.ZERO
func _process(d: float) -> void: hurt = maxf(0.0, hurt - d * 1.6); post.set_shader_parameter("hurt", hurt); ask_a = move_toward(ask_a, 1.0 if ask != "" else 0.0, d * 2.0); end_a = move_toward(end_a, 1.0 if ended else 0.0, d * 0.8); o.queue_redraw()

func cap(at: Vector2, w: float, s: String, a: float, down := false) -> void:
	var r := Rect2(at - Vector2(w * 0.5, 21 - 3 * int(down)), Vector2(w, 42)); o.draw_rect(Rect2(r.position + Vector2(0, 6 - 4 * int(down)), r.size), Color(0.05, 0.04, 0.04, 0.9 * a)); o.draw_rect(r, Color(0.91, 0.86, 0.75, a)); o.draw_rect(r, Color(0.05, 0.04, 0.04, a), false, 4.0); o.draw_string(font, r.position + Vector2(0, 29), s, HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(0.07, 0.06, 0.06, a))
func paint() -> void:
	var s := screen(); var c := Color(0.93, 0.80, 0.56, 0.55)
	if touch and not ended:
		var b := stick_at if stick_id >= 0 else Vector2(180, s.y - 190); o.draw_arc(b, 84, 0, TAU, 48, Color(c, 0.35), 4, true); o.draw_circle(b + (hero.stick if hero else Vector2.ZERO) * 58, 32, Color(c, 0.4)); var l := Vector2(s.x - 180, s.y - 190); var on := light_id >= 0
		if ask == "light": o.draw_arc(l, 84 + 26 * fmod(Air.t, 1.0), 0, TAU, 48, Color(c, (1.0 - fmod(Air.t, 1.0)) * ask_a), 5, true)
		o.draw_arc(l, 74, 0, TAU, 48, Color(c, 0.9 if on else 0.45), 4, true); o.draw_colored_polygon(flame_shape(l, 2.4), Color(1.0, 0.72, 0.32, 0.95 if on else 0.5))
	elif ask_a > 0.0 and hero:
		var p := get_viewport().get_camera_3d().unproject_position(hero.global_position + Vector3.UP * 2.0) + Vector2(0, -22)
		if ask == "light" or ask_a < 1.0 and last_ask == "light": cap(p, 116, "Space", ask_a, fmod(Air.t, 1.4) > 0.8)
		else:
			for k in [["W", 0, -1], ["A", -1, 0], ["S", 0, 0], ["D", 1, 0]]: cap(p + Vector2(k[1] * 50, k[2] * 52 - 10), 44, k[0], ask_a)
	if ask != "": last_ask = ask
	if end_a > 0.0:
		for q in 2:
			for l in [["Put Out the Light", s.y * 0.5 - 14, 78, head], ["Tap to walk again" if touch else "Space to walk again", s.y * 0.5 + 52, 27, font]]:
				if q: o.draw_string(l[3], Vector2(0, l[1]), l[0], HORIZONTAL_ALIGNMENT_CENTER, s.x, l[2], Color(0.93, 0.87, 0.76, end_a))
				else: o.draw_string_outline(l[3], Vector2(0, l[1]), l[0], HORIZONTAL_ALIGNMENT_CENTER, s.x, l[2], 10, Color(0.05, 0.04, 0.04, end_a))
var last_ask := ""

## A phone: the left half is where you walk, the right half is the light.
func _input(e: InputEvent) -> void:
	if not touch or not hero: return
	if e is InputEventScreenTouch and e.pressed:
		if e.position.x < screen().x * 0.5 and stick_id < 0: stick_id = e.index; stick_at = e.position
		elif e.position.x >= screen().x * 0.5 and light_id < 0: light_id = e.index; Input.action_press("lantern")
	elif e is InputEventScreenTouch:
		if e.index == stick_id: stick_id = -1; hero.stick = Vector2.ZERO
		if e.index == light_id: light_id = -1; Input.action_release("lantern")
	elif e is InputEventScreenDrag and e.index == stick_id: hero.stick = ((e.position - stick_at) / 70.0).limit_length(1.0)
