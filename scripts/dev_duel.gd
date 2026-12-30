extends Node
## godot --fixed-fps 60 -- --area=viaduct --duel=toll,mash : one sealed fight, played by a simple rule, and what it was like.
## mash walks up and hammers the button. fair dodges what it sees coming, most of the time. still does nothing. flair rolls through blows, holds swings and drinks. --frames=prefix keeps a picture of each new moment.
var area; var hero: Hero; var court := "toll"; var rule := "mash"; var clock := 0.0; var cd := 0.0; var was := 0; var n := {}; var kills := 0; var states := {}; var tells := {}; var frozen := 0.0; var lost := 0; var hp := 0; var idle := 0.0; var press_t := -1.0; var lag: Array[float] = []; var sees := {}; var deaths := 0; var started := false; var perfect := 0; var shots := ""; var snapped := {}
const BLOWS := {"Beast": ["TELL", "SNAP"], "Raven": ["AIM"], "Bloom": ["OPEN"], "Guard": ["THRUST", "BASH", "RUSH"], "Straw": ["AIM"], "Gourd": ["FUSE"], "Warden": ["SLAM", "SWEEP", "TOLL", "STOMP"]}
func _ready() -> void:
	area = get_parent(); area.set_meta("bot", true); hero = area.hero; RenderingServer.render_loop_enabled = false       # undrawn frames; needs --fixed-fps 60, remove if GPU particles are added
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--duel="): var p := a.substr(7).split(","); court = p[0]; rule = p[1]
		if a.begins_with("--frames="): shots = a.substr(9)
	seed(5 + court.length()); var c: Array = area.M[court]; hero.global_position = Vector3(c[0], 0, c[1] + 1.0); hp = hero.hp
func add(k: String, v := 1.0) -> void: n[k] = n.get(k, 0.0) + v
func steer(v: Vector3) -> void:
	for a in ["left", "right", "up", "down"]: Input.action_release(a)
	v.y = 0; if v.length() < 0.05: return
	v = v.normalized(); if absf(v.x) > 0.02: Input.action_press("right" if v.x > 0 else "left", absf(v.x))
	if absf(v.z) > 0.02: Input.action_press("down" if v.z > 0 else "up", absf(v.z))
func _physics_process(d: float) -> void:
	if not started: started = area.fight == court; return
	clock += d; cd -= d; var real := 1.0 / 60.0; add("real", real); if Engine.time_scale < 0.1: frozen += real
	elif Engine.time_scale < 0.95: add("slow", real)
	var s: String = Hero.S.keys()[hero.state]; states[s] = states.get(s, 0.0) + real
	if hero.hp < hp: lost += hp - hero.hp; add("hits taken")
	hp = hero.hp; if hero.hp <= 2: hero.hp = Game.max_hp; hp = hero.hp; deaths += 1
	var foes := get_tree().get_nodes_in_group("beasts").filter(func(b): return not b.dead and area.inside(b.global_position)); var busy := false
	for b in foes:
		var k: String = b.get_script().get_global_name(); var name_: String = ("OPEN" if b.want > 0.0 else "SHUT") if b is Bloom else b.S.keys()[b.state]
		if sees.get(b, "") != name_: sees[b] = name_; if name_ in BLOWS.get(k, []): add("blows"); tells[k + "." + name_] = tells.get(k + "." + name_, 0) + 1
		if name_ in BLOWS.get(k, []) or name_ in ["LUNGE", "RUSH", "BITE", "DIVE"]: busy = true
	if foes.size() and not busy: idle += real
	if press_t >= 0.0 and hero.state == Hero.S.ATTACK and was != Hero.S.ATTACK: lag.append(clock - press_t); press_t = -1.0
	was = hero.state
	if area.fight != court or clock > 100.0: finish(); return
	if foes.is_empty(): steer(Vector3.ZERO); return
	var p := hero.global_position; foes.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p)); var foe: Node3D = foes[0]; var v := foe.global_position - p; v.y = 0; var l := v.length()
	if shots != "": look(foes)
	if rule == "still": steer(Vector3.ZERO); return
	if rule == "flair":
		if hero.state == Hero.S.CHARGE: steer(v if l > 1.6 else Vector3.ZERO); if hero.full and l < 2.4: Input.action_release("attack")
		if hero.state == Hero.S.DRINK: return
		Input.action_release("lantern")
		if dodge(foes, p): Input.action_release("attack"); return
		if hero.state == Hero.S.CHARGE: return
		if hero.hp <= 6 and Game.fuel >= 1.0 and l > 2.6: Input.action_press("lantern"); steer(Vector3.ZERO); return
		if (Fray.near(p, 4.0).size() > 2 or foe is Guard and foe.state != Guard.S.OPEN) and hero.edge <= 0.0 and l < 3.5 and cd < 0.0 and hero.state == Hero.S.MOVE: hero.press("attack"); Input.action_press("attack"); cd = 1.4; return
	if rule == "fair" and dodge(foes, p): return
	steer(v if l > 1.5 else Vector3.ZERO)
	if l < 2.3 and cd < 0.0: hero.press("attack"); cd = 0.16; if press_t < 0.0 and hero.state == Hero.S.MOVE: press_t = clock
func dodge(foes: Array, p: Vector3) -> bool:
	for b in foes + get_tree().get_nodes_in_group("shots").filter(func(s): return s.hostile):
		if b.has_method("danger") and b.danger(p) and randf() < 0.30:
			var v: Vector3 = b.global_position - p; v.y = 0; steer(v.normalized().rotated(Vector3.UP, 1.1 if randf() < 0.5 else -1.1)); hero.press("dodge"); return true
	return false
func look(foes: Array) -> void:
	var a := hero.state == Hero.S.ATTACK and hero.t > 0.09 and hero.t < 0.16
	if a: snap(["", "one", "two", "three", "rush", "spin", "answer"][hero.combo])
	if hero.state == Hero.S.CHARGE and hero.full: snap("charge")
	if hero.state == Hero.S.DRINK and hero.t > 0.25: snap("drink")
	if hero.edge > 1.22: snap("slip")
	for b in foes:
		if b is Warden and b.t > 0.5 and b.state not in [Warden.S.WALK, Warden.S.REST]: snap("warden_%s" % Warden.S.keys()[b.state].to_lower())
		if b is Beast and b.t > 0.2 and b.state in [Beast.S.TELL, Beast.S.HOWL]: snap("beast_%s" % Beast.S.keys()[b.state].to_lower())
		if b is Raven and b.t > 0.22 and b.state in [Raven.S.AIM, Raven.S.DIVE, Raven.S.CIRCLE]: snap("raven_%s" % Raven.S.keys()[b.state].to_lower())
		if b is Guard and b.t > 0.55 and b.state in [Guard.S.RUSH, Guard.S.OPEN]: snap("guard_%s" % Guard.S.keys()[b.state].to_lower())
	if foes.size() > 4 and clock > 6.0: snap("crowd")
func snap(tag: String) -> void:
	if snapped.has(tag): return
	snapped[tag] = 1; RenderingServer.render_loop_enabled = true; get_tree().paused = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [shots, tag]); RenderingServer.render_loop_enabled = false; get_tree().paused = false
func finish() -> void:
	for a in ["attack", "lantern", "dodge"]: Input.action_release(a)
	set_physics_process(false); var r: float = n.real; var hands := 0.0; for k in ["ATTACK", "HURT", "DODGE"]: hands += states.get(k, 0.0)
	print("DUEL %s %s | %s %.0f s | hearts lost %.1f in %d hits | would have died %d | blows %d (%.0f a minute) | nobody attacking %.0f%% | rooted %.0f%% | world frozen %.0f%%, slowed %.0f%% | perfect %d | %s" % [court, rule, "won" if area.fight != court else "NOT WON", r, lost / 2.0, n.get("hits taken", 0), deaths, n.get("blows", 0), n.get("blows", 0) * 60.0 / r, 100 * idle / r, 100 * hands / r, 100 * frozen / r, 100 * n.get("slow", 0.0) / r, 0 if hero.get("perfects") == null else hero.perfects, tells]); get_tree().quit()
