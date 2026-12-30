class_name Foe extends CharacterBody3D
## What pumpkins and scarecrows share: they pass for scenery until they wake, can be knocked about, and can be knocked over an edge.
signal slain
var hp := 3; var dead := false; var girth := 0.1; var home := Vector3.ZERO; var facing := Vector3(0, 0, 1); var t := 0.0; var knock := Vector3.ZERO; var flash := 0.0; var sink := 0.0; var falling := false; var asleep := true; var never := false
var model: Node3D; var mats: Array[ShaderMaterial]; var hero: Hero; var margin := 0.3; var hold := 0.0; var purse := 2

func setup(m: Node3D, radius: float) -> void:
	model = m; add_child(m); m.visible = true; m.position = Vector3.ZERO; collision_layer = 4; collision_mask = 5; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = radius; s.height = 1.2; c.shape = s; c.position.y = 0.6; add_child(c)
func _ready() -> void: home = global_position; mats = Fx.own_materials(model, 0.5); add_to_group("cuttable"); ready_up()
func ready_up() -> void: pass
func danger(_p: Vector3) -> bool: return false
func wake() -> void: asleep = false; remove_from_group("cuttable"); add_to_group("beasts"); t = 0.0
func cut(at: Vector3, dir: Vector3, r: float, all_round: bool) -> void:       # struck while it was still pretending
	var v := global_position - at; v.y = 0
	if asleep and not dead and v.length() < r + 0.2 and (all_round or dir.dot(v.normalized()) > 0.05): wake(); take_hit(v.normalized(), 1, false)
func take_hit(_dir: Vector3, _dmg: int, _heavy: bool) -> void: pass
func think(_d: float, _to: Vector3, _dist: float) -> Vector3: return Vector3.ZERO      # returns where it wants to go, as a velocity

func _physics_process(d: float) -> void:
	if not hero: hero = get_tree().get_first_node_in_group("hero")
	if hold > 0.0 and not falling: hold -= d; model.position.x = randf_range(-0.05, 0.05) if hold > 0.0 else 0.0; return
	t += d
	if falling:
		sink += 26.0 * d; global_position += (velocity + Vector3.DOWN * sink) * d; model.scale = Vector3.ONE * clampf(1.5 - t * 1.5, 0.02, 1.0)
		if t > 1.0: queue_free()
		return
	if dead: return
	knock = knock.move_toward(Vector3.ZERO, 26.0 * d); var v := hero.global_position - global_position; v.y = 0; var want := think(d, v / maxf(v.length(), 0.01), v.length())
	if dead or asleep: return
	velocity = want + knock; velocity.y = 0; move_and_slide(); global_position.y = 0; var g: float = Fx.world.ground(global_position)
	if g < margin:
		if velocity.length() > 5.0 and knock.length() > 3.0 or want.length() > 6.0:
			if g < -0.15: plunge()
		else: global_position = Fx.world.keep(global_position, margin)

func plunge() -> void: dead = true; falling = true; t = 0.0; collision_layer = 0; Sfx.play("fall", -8, 0.2); Fray.done(self); slain.emit(); Fray.spill(Fx.world.keep(global_position, 0.5), purse)
