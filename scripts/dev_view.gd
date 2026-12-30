extends Node
## godot -- --area=viaduct --view=out,x,z[,dist];x,z,dist... : stills of an area from the game camera.
func _ready() -> void:
	var arg := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--view="): arg = a.substr(7)
	var area: Area = get_parent(); area.hud.fade.color.a = 0.0; Air.on = false; area.hero.set_physics_process(false); RenderingServer.render_loop_enabled = false
	var out := arg.get_slice(",", 0); var i := 0
	for v in arg.substr(out.length() + 1).split(";"):
		var n := v.split(","); var p := Vector3(float(n[0]), 0, float(n[1])); area.dist = float(n[2]) if n.size() > 2 else Area.DIST; area.zoom = area.dist
		area.hero.global_position = p; area.focus = p; RenderingServer.global_shader_parameter_set("hero_pos", p); area.hero.facing = Vector3(0.6, 0, 0.8); area.track(0.001)
		for k in 20: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [out, i]); RenderingServer.render_loop_enabled = false; i += 1
		print("VIEW ", p, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
