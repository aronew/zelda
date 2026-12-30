extends Node
## godot -- --area=harvest --fx=out : a gourd burst and an archer from close by, frame by frame.
func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--fx="): out = a.substr(5)
	var v = get_parent(); v.set_meta("bot", true); v.hud.fade.color.a = 0.0; RenderingServer.render_loop_enabled = false       # needs --fixed-fps 60, remove if GPU particles are added
	v.dist = 11.0; v.zoom = 11.0; v.hero.global_position = Vector3(43, 0, 35.6); v.hero.hp = 99; var s: Straw = v.straw(Vector3(39.8, 0, 34.2)); s.wake(); s.go(Straw.S.REST); s.wait = 0.0; var g: Gourd = v.gourd(Vector3(46.2, 0, 36.4)); g.wake(); var n := 0
	for i in 40: await get_tree().physics_frame
	for wait in [1, 26, 20, 3, 3, 4, 6, 8, 10, 40]:
		if n == 2: g.burst()
		v.hero.hp = 99; v.dist = 11.0; v.zoom = 11.0
		for i in wait: await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for k in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [out, n]); RenderingServer.render_loop_enabled = false; n += 1
	get_tree().quit()
