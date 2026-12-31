class_name Hell extends Node3D
## Below. Here the game begins, and here you come home to: the one friendly place there is, and nobody in it is an enemy.
## It lies in the same world as Lowlight, only far down the map, so that going down and coming up takes no loading (art/levels/hell.py, art/blender/build_hell.py).
## What is different down here: fire in the drop instead of mist, smoke at the back, the light painted onto the stone, and a camera that looks less steeply, so that a throne is a throne.
const FROM := 130.0                # whoever stands further down the map than this is in Hell
const PITCH := deg_to_rad(33.0)
const FOV := 38.0
const GLOOM := 0.55                # how much darker it is than painted
const FAR := 18.5                  # how far off the camera stands
## The way up goes from the red of down here to the blue of up there, by how far you have walked: [red, blue]
const MIST := [Vector3(0.78, 0.25, 0.05), Vector3(0.050, 0.085, 0.130)]
const NIGHT := [Vector3(0.058, 0.032, 0.033), Vector3(0.040, 0.052, 0.082)]
const NEAR_ := [Vector3(0.375, 0.150, 0.115), Vector3(0.105, 0.150, 0.215)]
const BEHIND := [Vector3(0.112, 0.070, 0.074), Vector3(0.052, 0.074, 0.108)]
const SKY := [Color(1.0, 0.72, 0.62), Color(0.62, 0.80, 1.08)]
const SUN := [Color(1.0, 0.86, 0.78), Color(0.66, 0.84, 1.10)]
## What is said when you land, and who says it.
const OPENING := [["devil", "Oh, for Hell's sake. You again."], ["devil", "That makes five. Five times they kill you up there, and five times you drop in on me. Through the ceiling."], ["devil", "Clerk! Is our regular in the book yet?"], ["clerk", "No, sir. Still not."],
	["devil", "Not in the book, not my problem. Death cannot get a grip on you. It is embarrassing. For Death."], ["devil", "So up you go. Find out who keeps sending you, or do not. I am damned either way."], ["devil", "And no rush. I have got eternity. So have you, by the look of it."]]
var w: Lowlight
var data: Dictionary
var edge: PackedByteArray; var ew := 0; var eh := 0; var eq := 4.0
var on := false                    # you are down here
var things: Node3D
var lights := Node3D.new()
var sparks: CPUParticles3D
var lava: ShaderMaterial
var folk: Array[Folk] = []
var devil: Devil; var clerk: Clerk; var imp: Imp; var guest: Guest
var stone: Whetstone
var playing := false               # two of them are talking, and you stand there
var chilled := 0.0                 # how far you are on the way up, 0 to 1
var held := {}                     # what the light was before you came down
var gate_t := 0.0                  # the eyes of the gate
var eyes: Array[MeshInstance3D] = []

## Before anything else: whoever asks for the ground gets an answer.
func read(w_: Lowlight) -> void:
	w = w_; data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/hell.json")); position = Vector3(data.at[0], 0, data.at[1]); edge = Marshalls.base64_to_raw(data.edge); eq = data.q; ew = int(data.size[0] * eq); eh = int(data.size[1] * eq)
	data.covers = []; data.mark.rest = [data.mark.stone.at]; data.mark.trader = {"at": data.mark.stall}; for q: Dictionary in data.mark.places: q.zone = [q.zone[0] + position.x, q.zone[1] + position.z, q.zone[2] + position.x, q.zone[3] + position.z]
func spot(a: Array) -> Vector3: return position + Vector3(a[0], 0, a[1])
func cell(x: int, y: int) -> float: return (edge[clampi(y, 0, eh - 1) * ew + clampi(x, 0, ew - 1)] - 128) / 32.0
func ground(p: Vector3) -> float:
	var x := (p.x - position.x) * eq - 0.5; var y := (p.z - position.z) * eq - 0.5; var i := floori(x); var j := floori(y); var u := x - i; var v := y - j
	return lerpf(lerpf(cell(i, j), cell(i + 1, j), u), lerpf(cell(i, j + 1), cell(i + 1, j + 1), u), v)
## How much of the cold of up there is in the air here.
func cold(p: Vector3) -> float: var q := p - position; return smoothstep(33.0, 17.0, q.z) * (1.0 - smoothstep(33.0, 38.0, q.x))
func top() -> Vector3: return spot(data.mark.hollow)

# ------------------------------------------------------------------ what stands there
func setup() -> void:
	things = load("res://assets/models/hell_folk.glb").instantiate(); add_child(lights); var room: Node3D = load("res://assets/models/hell.glb").instantiate(); add_child(room)
	for x: GeometryInstance3D in room.find_children("*", "GeometryInstance3D", true, false): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.layers = 2          # the light is on it already: the lamps are for whoever walks about
	var l := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(190, 180); l.mesh = q; l.position = Vector3(44, data.lava, 30); lava = ShaderMaterial.new(); lava.shader = load("res://shaders/lava.gdshader"); l.material_override = lava; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(l)
	lava.set_shader_parameter("shore", load("res://assets/hell/shore.png")); lava.set_shader_parameter("river", load("res://assets/hell/lava.png")); lava.set_shader_parameter("map", Vector4(position.x, position.z, data.size[0], data.size[1])); lava.set_shader_parameter("dead", Vector4(position.x + 35.0, position.z + 33.0, position.z + 19.0, 1.0))
	var i := 0
	for f: Array in data.flames: fire(Vector3(f[0], f[1], f[2]), f[3], i * 3.7); i += 1
	for f: Array in data.eyes: eyes.append(halo(Vector3(f[0], f[1], f[2]), 0.50, Color(1.0, 0.42, 0.10)))
	air(); shaft(); Yard.sheets(self, load("res://assets/hell/fog.png"), Vector4(position.x, position.z, data.size[0], data.size[1]), [0.08, 0.26, 0.48], 0.85); for m: String in ["rock", "paved"]: (load("res://shaders/%s.tres" % m) as ShaderMaterial).set_shader_parameter("gloom", GLOOM)
	devil = Devil.new(); clerk = Clerk.new(); imp = Imp.new(); guest = Guest.new(); for o: Folk in [devil, clerk, imp, guest]: w.add_child(o); folk.append(o); w.stuff.append(o)
	devil.setup(w, things.get_node("Devil")); clerk.setup(w, things.get_node("Clerk")); imp.setup(w, things.get_node("Imp"), things.get_node("ImpPole")); guest.setup(w); things.free()
	stone = Whetstone.new(); w.add_child(stone); var s: Dictionary = data.mark.stone.duplicate(); s.at = [s.at[0] + position.x, s.at[1] + position.z]; stone.setup(w, s); w.stuff.append(stone); w.stones.append(stone)
	show_(false)
func quad(size: Vector2, shader: String) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = size; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % shader); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m
func fire(p: Vector3, size: float, n: float) -> void:
	var m := quad(Vector2(1.30, 1.55) * size, "pyre"); (m.mesh as QuadMesh).center_offset = Vector3(0, 0.66 * size, 0); (m.material_override as ShaderMaterial).set_shader_parameter("seed", n); m.position = p
	halo(p + Vector3(0, 0.5 * size, 0.3), 5.0 * size, Color(0.62, 0.22, 0.06)); var l := OmniLight3D.new(); l.light_color = Color("#ff9a48"); l.omni_range = 7.5; l.light_energy = 1.0; l.light_cull_mask = 1; l.light_specular = 0.0; lights.add_child(l); l.position = p + Vector3(0, 0.9, 0.3)
func halo(p: Vector3, size: float, c: Color) -> MeshInstance3D: var m := quad(Vector2.ONE * size, "halo"); (m.material_override as ShaderMaterial).set_shader_parameter("tint", c); m.position = p; return m
## Sparks, wherever you look.
func air() -> void:
	var e := CPUParticles3D.new(); sparks = e; e.amount = 260; e.lifetime = 5.0; e.preprocess = 5.0; e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = Vector3(14, 1.5, 11); e.direction = Vector3(0.5, 1, 0); e.spread = 40; e.initial_velocity_min = 0.3; e.initial_velocity_max = 1.4; e.gravity = Vector3(0.25, 0.12, 0); e.scale_amount_min = 0.35; e.scale_amount_max = 1.5; e.particle_flag_align_y = true
	var k := Curve.new(); for q: Array in [[0.0, 0.0], [0.15, 1.0], [0.7, 0.8], [1.0, 0.0]]: k.add_point(Vector2(q[0], q[1]))
	e.scale_amount_curve = k; var b := BoxMesh.new(); b.size = Vector3(0.045, 0.13, 0.045); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.66, 0.30); b.material = m; e.mesh = b; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(e)
## Where the way up ends: light from above, and the earth that has come down with you every time.
func shaft() -> void:
	var m := quad(Vector2(5.2, 11.0), "shaft"); (m.mesh as QuadMesh).center_offset = Vector3(0, 5.3, 0); m.position = Vector3(data.mark.hollow[0], 0, data.mark.hollow[1]); var l := OmniLight3D.new(); l.light_color = Color("#9fc4ff"); l.omni_range = 7.0; l.light_energy = 1.3; l.light_cull_mask = 1; l.light_specular = 0.0; lights.add_child(l); l.position = m.position + Vector3(0, 3.2, 0.8)

# ------------------------------------------------------------------ down here, and not down here
func show_(yes: bool) -> void:
	visible = yes; lights.visible = yes; sparks.emitting = yes; if stone: stone.visible = yes
	for o in folk: o.visible = yes
	if guest and guest.body: guest.come()
## You have come down, or gone up. All that differs between the two is changed here, in the dark.
func turn(yes: bool) -> void:
	on = yes; show_(yes); Stage.pitch = PITCH if yes else Stage.CAM_PITCH; w.cam.fov = FOV if yes else 32.0; (w.hud as LowHud).use_map("hell" if yes else "lowlight", data if yes else w.data, position if yes else Vector3.ZERO)
	for m in w.veils: m.visible = not yes
	w.fore.visible = not yes; w.falling.visible = not yes; w.room.visible = not yes; w.air_mist = Vector3.ONE * 9.0; w.calm = FAR if yes else 19.0; w.trader.be_there(yes)
	RenderingServer.global_shader_parameter_set("deep_zone", Vector2(-9, -8) if yes else Vector2(-7.2, -0.7)); if not yes: RenderingServer.global_shader_parameter_set("smoke_zone", Vector4(0, 1, 0, 0))
	Sfx.loop("hell", -60)
func pick(a: Array, k: float) -> Variant: return a[0].lerp(a[1], k)
func colour(p: Vector3) -> void:
	var k := cold(p); chilled = k; var g := func(n: String, v: Variant) -> void: RenderingServer.global_shader_parameter_set(n, v)
	var m: Vector3 = pick(MIST, k); g.call("mist_col", m); g.call("night_col", pick(NIGHT, k)); g.call("smoke_near", pick(NEAR_, k)); g.call("smoke_far", pick(BEHIND, k)); g.call("smoke_zone", Vector4(w.focus.z - w.dist * 0.42, w.dist * 0.95, 1.0, 0)); w.light_r = Vector2(1.0, 0.78)
	var b: Vector3 = pick(BEHIND, k); w.env.background_color = Color(b.x, b.y, b.z); w.env.ambient_light_color = pick(SKY, k); w.env.ambient_light_energy = lerpf(0.155, 0.14, k); w.sun.light_color = pick(SUN, k); w.sun.light_energy = lerpf(0.36, 0.28, k)
	sparks.position = w.focus - position + Vector3(0, -1.0, 0); sparks.color = Color(1, 1, 1, 1).lerp(Color(0.35, 0.45, 0.60, 1), smoothstep(0.35, 0.9, k))
	Sfx.loops.hell.volume_db = linear_to_db(maxf(0.001, 0.42 * (1.0 - 0.85 * k)))
## Where the eyes go: before the throne to all of him, at the counter to what lies there, and otherwise a little ahead, for the best of Hell is further up the picture.
func view(p: Vector3) -> Array:
	var q := p - position; var k := (1.0 - smoothstep(3.2, 8.0, absf(q.x - 44.0))) * smoothstep(48.5, 44.0, q.z); var s := p - w.trader.position; var c := (1.0 - smoothstep(5.0, 9.0, absf(s.x))) * (1.0 - smoothstep(6.0, 10.0, s.z)) * smoothstep(-0.5, 1.0, s.z)
	var lean := w.me.aim * 0.9 + w.me.velocity.limit_length(6.0) * 0.20 + Vector3(0, 0, -1.1); lean = lean.lerp(spot([44, 37.9]) - p, k * 0.96).lerp(Vector3(-s.x * 0.62, 0, 1.2 - s.z), c); return [lean, lerpf(lerpf(FAR, 25.4, k), 17.6, c), 2.0]

# ------------------------------------------------------------------ what happens
## Who is close enough to talk to. Of two the closer one, for how loud each of them is.
func near_one() -> Folk:
	var best: Folk = null
	for o in folk: if on and o.within and (not best or o.far / o.hears < best.far / best.hears): best = o
	return best
## What the doorman would like you to do just now, for the line at the bottom of the screen.
func asks() -> String: return imp.wants() if on and imp else ""
## The river takes you, and gives you back. It never costs a wound.
func swallow(p: Vector3) -> bool:
	if cold(p) > 0.55: return false
	var at := Vector3(p.x, data.lava + 0.12, p.z); Fx.burst(at, Color("#ffb45e"), 26, 5.2, 0.06, Vector3.UP, 42.0, 9.0, 0.8); Fx.burst(at, Color("#3a2b28"), 12, 1.7, 0.16, Vector3.UP, 30.0, -1.4, 1.2); Sfx.play("sizzle", -2, 0.06); Fx.shake(0.25); return true
## You are back: he has seen you come in. If there is something to tell, he waits until you ask.
const BACK := ["Look what the grave dragged in.", "Back so soon? Was it the company?", "Shut the ceiling behind you. There is a draught.", "My favourite guest. My only guest. Same thing.", "Welcome to Hell. You know where everything is.", "One day you will stay dead, and I will almost miss this."]
func welcome(fallen: bool) -> void:
	await w.soon(1.6); if not on or devil.far > 14.0 or w.hud.talk.on(): return
	if fallen: devil.tell("fell", true)
	else: devil.say([BACK[int(w.lessons.awake) % BACK.size()]])
func who(n: String) -> Folk: return {"devil": devil, "clerk": clerk, "imp": imp}[n]
## Two of them talk to each other, over your head. You may go: then they stop.
func play(list: Array) -> void:
	playing = true
	for l: Array in list:
		var o := who(l[0]); o.say([l[1]]); await w.hud.talk.shut
		if w.hud.talk.hushed or devil.far > 17.0: break
	playing = false
## Black. Something falls a long way. Then the throne, and before it, on the floor, you.
func opening() -> void:
	var me := w.me; w.mark_done("arrived"); w.where = "throne"; me.frozen = true; me.go_(Hunter.M.DOWN); w.look = spot([44, 37.7]); w.look_dist = 26.4; w.dist = 26.4; w.focus = w.look; w.showing = true; w.hud.fade.color.a = 1.0; await w.soon(0.9)
	Sfx.play("alight", 0, 0.0); await w.soon(1.1); w.hud.fade_to(0.0, 3.4); await w.soon(2.4); Fx.dust(me.global_position, 6, 1.2); me.go_(Hunter.M.RUN); await w.soon(1.5); w.showing = false; await play(OPENING.slice(0, 1)); me.frozen = false; w.look = Vector3.INF; await play(OPENING.slice(1)); if devil.far < 17.0: w.mark_done("heard")
	while w.hud.talk.on() or devil.far < 7.0 and w.is_done("heard") and w.me.velocity.length() < 0.5: await w.soon(0.3)
	if on: w.hud.place_name("Hell", 3.2)

func _process(dt: float) -> void:
	if not on or not w.me: return
	# somebody is behind the gate that never opens
	var l := w.me.global_position.distance_to(spot(data.mark.deep)); gate_t += dt; var k := (0.75 + 0.25 * sin(gate_t * 1.3)) * (1.0 + 0.9 * smoothstep(9.0, 3.5, l)); for e in eyes: e.scale = Vector3.ONE * k
