extends Node
## godot -- --bot : plays the room through the real input actions and reports pass/fail.
var room; var hero: Hero; var clock := 0.0; var phase := "fight"; var cd := 0.0; var log_ := {}; var shots := ""; var n := 0
func _ready() -> void:
	room = get_parent(); room.set_meta("bot", true); hero = room.hero; seed(2)
	RenderingServer.render_loop_enabled = false   # undrawn frames; needs --fixed-fps 60, remove if GPU particles are added
	for a in OS.get_cmdline_user_args(): 
		if a.begins_with("--frames="): shots = a.substr(9)
		if a == "--bot=idle": phase = "idle"
func steer(v: Vector3) -> void:
	for a in ["left", "right", "up", "down"]: Input.action_release(a)
	v.y = 0
	if v.length() < 0.05: return
	v = v.normalized()
	if absf(v.x) > 0.2: Input.action_press("right" if v.x > 0 else "left", absf(v.x))
	if absf(v.z) > 0.2: Input.action_press("down" if v.z > 0 else "up", absf(v.z))
func snap(tag: String) -> void:
	if shots == "" or log_.has("s" + tag): return
	log_["s" + tag] = 1; RenderingServer.render_loop_enabled = true
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [shots, tag]); RenderingServer.render_loop_enabled = false
func done(ok: bool) -> void: print("BOT ", "PASS" if ok else "FAIL", " phase=", phase, " time=%.1f hp=%d " % [clock, hero.hp], "block=", room.block.global_position, " hero=", hero.global_position, " seen=", log_.keys(), " stains=", Fx.blood.made, " gusts=", Air.count, " crows=", Crow.flown); get_tree().quit(0 if ok else 1)
func _physics_process(d: float) -> void:
	clock += d; cd -= d; var p := hero.global_position; var b: Vector3 = room.block.global_position
	if phase == "idle":      # stand still: the beasts must hurt, then finish, the hero
		if hero.hp < 6: snap("hurt")
		if hero.hp <= 0 or clock > 80.0: set_physics_process(false); await get_tree().create_timer(3.0).timeout; done(hero.hp <= 0 and hero.state == Hero.S.DEAD)
		return
	if clock > 90.0 or hero.hp <= 0: set_physics_process(false); done(false); return
	match phase:
		"fight":
			var foe: Beast = null
			for x in get_tree().get_nodes_in_group("beasts"): if not x.dead and (foe == null or p.distance_to(x.global_position) < p.distance_to(foe.global_position)): foe = x
			if foe == null: Input.action_release("block"); phase = "line"; log_.killed = clock; return
			var v := foe.global_position - p; var danger := foe.state in [Beast.S.TELL, Beast.S.LUNGE] and foe.t > 0.42 or foe.state == Beast.S.LUNGE
			if danger and v.length() < 4.0: Input.action_press("block"); steer(Vector3.ZERO); snap("block")
			else:
				Input.action_release("block"); steer(v if v.length() > 1.4 else Vector3.ZERO)
				if v.length() < 2.1 and cd < 0.0: hero.press("attack"); cd = 0.2; log_.swings = 1; if hero.combo == 2 and hero.t > 0.07: snap("combat")
		"line":      # stand below the block, push it up level with the plate
			var g := Vector3(b.x, 0, b.z + 1.15); steer(g - p if p.z > b.z + 0.9 or absf(p.x - b.x) > 1.2 else Vector3(-1.5 if p.x < b.x else 1.5, 0, 1))
			if p.distance_to(g) < 0.12: phase = "up"
		"up":
			steer(Vector3(0, 0, -1)); if b.z <= room.plate.z + 0.08: phase = "round"
			if hero.push_dir != Vector3.ZERO: log_.pushed = 1; snap("push")
		"round":
			var g := Vector3(b.x - 1.15, 0, b.z); steer(g - p if p.x < b.x - 0.95 else Vector3(-1, 0, 0.6 if p.z < b.z + 1.0 else 0.0)); if p.distance_to(g) < 0.14: phase = "right"
		"right":
			steer(Vector3(1, 0, 0)); if room.solved: phase = "door"; log_.solved = clock
		"door":
			var g: Vector3 = room.door; steer(Vector3(g.x, 0, g.z + 1.6) - p if absf(p.x - g.x) > 0.3 else (Vector3(0, 0, -1) if room.opened else Vector3.ZERO))
			if room.opened: snap("door")
			if room.leaving: set_physics_process(false); await get_tree().create_timer(0.3).timeout; done(Fx.blood.made > 5 and Air.count > 0 and Crow.flown > 0)
