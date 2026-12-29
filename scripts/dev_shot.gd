extends Node
## godot -- --shot=/path.png[,variant] : renders one still. Variant "ref" stages the reference picture.
func _ready() -> void:
	var arg := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shot="): arg = a.substr(7)
	var p := arg.split(","); var kind := p[1] if p.size() > 1 else "ref"; var room := get_parent(); var hero: Hero = room.hero
	room.hud.fade.color.a = 0.0; room.solved = true; room.hum = 1.0; room.block.position = room.plate + Vector3(0, 0.07, 0)
	var bs := get_tree().get_nodes_in_group("beasts")
	for b in bs: b.asleep = true; b.facing = Vector3(-0.85, 0, 0.5).normalized()
	hero.facing = Vector3(0.88, 0, -0.42).normalized(); hero.set_physics_process(false); hero.combo = 1; hero.state = Hero.S.ATTACK; hero.t = 0.16
	Air.on = kind == "alive"
	if kind != "alive":
		for c in get_tree().get_nodes_in_group("birds"): c.visible = false
	if kind == "alive": await alive(p[0], hero, bs, room); return
	if kind == "close": room.still = false; hero.position = Vector3(0.0, 0, 1.0); room.set_physics_process(false)
	# Skips drawing while poses settle: needs --fixed-fps 60, and must go if GPU particles are ever added.
	RenderingServer.render_loop_enabled = false
	for i in 40: await get_tree().process_frame
	hero.t = 0.11
	var s := Fx.slash(hero.model, 2.2, -1.35, 1.35, Color("#a4ece4"), 0.0, 0.62, 0.66, 0.0); s.material_override.set_shader_parameter("life", 0.50)
	var r := Fx.slash(bs[0].model, 1.5, 1.7, -1.5, Color("#ff5a45"), 0.0, 0.4, 0.5); r.material_override.set_shader_parameter("life", 0.50)
	if kind == "close": room.cam.fov = 11; room.cam.position = hero.position + Vector3(0, 0.7, 0) + room.cam.basis.z * 16.9; room.set_process(false)
	RenderingServer.render_loop_enabled = true
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p[0]); print("SHOT ", p[0], " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); get_tree().quit()

## Four moments of one gust and one kill.
func alive(path: String, hero: Hero, bs: Array, room: Node3D) -> void:
	RenderingServer.render_loop_enabled = false      # see the note above
	room.still = false; room.solved = false; room.hum = 0.0; hero.state = Hero.S.MOVE; hero.global_position = bs[0].global_position + Vector3(-1.5, 0, 0.7); hero.facing = Vector3(0.9, 0, -0.4).normalized(); hero.set_physics_process(true); Air.wait = 99.0; Air.gust(1.0)
	for i in 4:
		for k in [70, 6, 14, 60][i]: await get_tree().physics_frame
		if i == 0: hero.press("attack"); for k in 7: await get_tree().physics_frame
		if i == 1 and is_instance_valid(bs[0]): bs[0].take_hit(Vector3(0.9, 0, -0.3).normalized(), 9, true); for k in 14: await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for k in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % i)); RenderingServer.render_loop_enabled = false
	print("ALIVE gust=", Air.count, " stains=", Fx.blood.made, " flown=", Crow.flown); get_tree().quit()
