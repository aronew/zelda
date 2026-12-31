class_name Guest extends Folk
## Whoever you have beaten turns up down here, sits, and is glad of it. The first of them is the Hart: three hundred years on his legs, and now a stone to sit on.
var body: StaticBody3D
var here := false
var rest_y := 1.12
var nod := 6.0

func setup(w_: Lowlight) -> void:
	who = "guest"; high = 2.7; voice = 0.62; hears = 3.6; greets = "hello"; var m: Node3D = load("res://assets/models/hart.glb").instantiate(); add_child(m); place(w_, m, w_.hell.data.mark.guest, -0.42); spot = position + Vector3(-0.8, 0, 1.4); girth = 1.0; rest_y = parts.Hips.position.y
	var seat := MeshInstance3D.new(); var from_: Node3D = load("res://assets/models/stones.glb").instantiate(); seat.mesh = (from_.find_child("tomb*", true, false) as MeshInstance3D).mesh; from_.free(); add_child(seat); var hot: ShaderMaterial = load("res://shaders/stone.tres").duplicate(); hot.set_shader_parameter("tint", Vector3(1.05, 0.66, 0.42)); hot.set_shader_parameter("cold", Color.BLACK); hot.set_shader_parameter("hot", Color("#c0541c")); seat.material_override = hot; seat.scale = Vector3(0.62, 0.56, 0.95); seat.position = Vector3(0, -0.02, -0.18); seat.rotation.y = 0.16
	for e: String in ["Hips", "Chest", "Neck", "Head", "ArmR", "ArmL", "ForeR", "ForeL", "ThighR", "ThighL", "ShinR", "ShinL"]: (parts[e] as Node3D).rotation = pose(e)
	parts.Hips.position.y = 0.70; var l := w.lamp(position + Vector3(-0.8, 3.2, 1.8), Color("#ffb070"), 5.0, 0.55); l.reparent(w.hell.lights)
	body = w.solid(position + Vector3(0, 0, 0.1), Vector3(1.7, 1.8, 1.5)); body.rotation.y = -0.42; come()
## He is there as soon as he is down, and never before.
func come() -> void: here = w.is_done("hart"); body.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED; visible = here and w.hell.on
func away(p: Vector3) -> float: return super(p) if here else 99.0
## Sitting: his hands on his knees, his head a little down.
func pose(e: String) -> Vector3:
	var br := sin(t * 1.3); var talks_ := talks(); var deg := Vector3.ZERO; var sleep := smoothstep(0.0, 2.6, -nod) * smoothstep(-6.2, -5.6, nod); var to := clampf(side(position), -0.9, 0.9) * smoothstep(8.0, 4.0, far)
	match e:
		"Hips": deg = Vector3(4, 0, 0)
		"Chest": deg = Vector3(20 + 1.6 * br + 10 * sleep, 0, 0)
		"Neck": deg = Vector3(10 - 1.6 * br + 20 * sleep, rad_to_deg(to) * 0.4, 0)
		"Head": deg = Vector3(-20 + 20 * sleep + (4 * sin(t * 4.0) if talks_ else 0.0), rad_to_deg(to) * 0.6, 3 * sin(t * 0.5))
		"Jaw": deg = Vector3(4 + 12 * absf(sin(t * 9.0)) if talks_ else 3.0 + 6 * sleep, 0, 0)
		"ArmR": deg = Vector3(-34 + br, 0, -14)
		"ArmL": deg = Vector3(-34 + br - (22 * maxf(0.0, sin(t * 2.0)) if talks_ else 0.0), 0, 14)
		"ForeR", "ForeL": deg = Vector3(-30, 0, 0)
		"ThighR": deg = Vector3(-88, 0, -13)
		"ThighL": deg = Vector3(-88, 0, 13)
		"ShinR", "ShinL": deg = Vector3(80, 0, 0)
	return deg / 57.29578
func tells() -> Dictionary: return {
	"hello": ["You again. I am told that is what one says down here."],
	"carried": ["I carried the dead to this door for three hundred years. Everybody came along quietly.", "You I could never get hold of. So one day I thought I would see to it myself."],
	"asked": ["It was not my idea. Somebody came to me and asked for it, very politely.", "What I remember is his mouth. He had every one of his teeth."],
	"sits": ["Do you know that this is the first time I have sat down?", "I bear you no grudge. My back is better already."]}
func idles() -> Array: return [["It is warm here. Nobody ever told me."], ["The clerk has given me a line. A short one."], ["Leave the stones up there where they lie. I was fond of that court."], ["Three hundred years. And not one of them said thank you."]]
func ouches() -> Array: return ["We have done that already.", "You won. You may stop now."]
func act(dt: float) -> void:
	if here != w.is_done("hart"): come()
	visible = here and w.hell.on; if not here: within = false; return
	if far > 26.0: return
	nod -= dt; if nod < -6.2 or nod < 0.0 and (far < 6.0 or talks()): nod = randf_range(5.0, 9.0)
	for e: String in ["Hips", "Chest", "Neck", "Head", "Jaw", "ArmR", "ArmL", "ForeR", "ForeL", "ThighR", "ThighL", "ShinR", "ShinL"]: turn(e, pose(e), dt, 14.0 if e == "Jaw" else 3.0)
