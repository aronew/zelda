extends Node
## godot -- --area=viaduct --view=out,x,z[,dist];x,z,dist... [--sheet] [--feed]: stills of an area from the game camera, and its whole chart.
func _ready() -> void:
	var arg := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--view="): arg = a.substr(7)
	var area: Area = get_parent(); area.hud.fade.color.a = 0.0; Air.on = false; area.hero.set_physics_process(false); area.hero.frozen = true; RenderingServer.render_loop_enabled = false
	area.begin(); if area.hud.big: area.hud.big.visible = false; area.hud.small.visible = false
	for b in get_tree().get_nodes_in_group("beasts"): b.set("asleep", true)
	var out := arg.get_slice(",", 0); var i := 0
	for v in arg.substr(out.length() + 1).split(";"):
		var n := v.split(","); var p := Vector3(float(n[0]), 0, float(n[1])); area.dist = float(n[2]) if n.size() > 2 else Area.DIST; area.zoom = area.dist
		for l in area.data.mark.get("lamps", []): l.show = Vector2(l.at[0] - p.x, l.at[1] - p.z).length() < 9.0; if l.show and not Game.done.has("lamp_" + l.id): Game.done["lamp_" + l.id] = true; for w in area.lamps: if w.data == l: w.burn()
		area.hero.global_position = p; area.focus = p; RenderingServer.global_shader_parameter_set("hero_pos", p); area.hero.facing = Vector3(0.6, 0, 0.8); area.track(0.001)
		for k in 20: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [out, i]); RenderingServer.render_loop_enabled = false; i += 1
		print("VIEW ", p, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if "--feed" in OS.get_cmdline_user_args():       # what a fire offers
		Game.cinders = 74; Game.gifts.edge = true; area.hud.add_child(Feed.new()); RenderingServer.render_loop_enabled = true
		for k in 20: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "8.png")
	if "--sheet" in OS.get_cmdline_user_args():      # the chart as if all of it had been walked
		Game.seen[Game.place].fill(Color.WHITE); area.hud.chart.ink.update(Game.seen[Game.place]); area.hud.open_sheet(); RenderingServer.render_loop_enabled = true
		for k in 6: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "9.png")
	get_tree().quit()
