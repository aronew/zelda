extends Node
## From one fight to the other and back: each time the whole place is opened again.
static var at := 0
var t := 0.0
var w: First

func _ready() -> void: w = get_parent(); w.quiet = true; at += 1
func _physics_process(d: float) -> void:
	var was := t; t += d; w.me.guard = 9.0
	if was < 1.6 and t >= 1.6:
		print("FIGHT swap %d: %s small=%s foes=%d hart=%s at %s me=%s fighting=%s" % [at, Game.place, First.small, w.foes.size(), Hart.S.keys()[w.it.state], w.it.global_position.snapped(Vector3.ONE * 0.1), w.me.global_position.snapped(Vector3.ONE * 0.1), w.fighting])
		if at == 4: get_tree().quit(); return
		if First.small:
			for q in w.alive(): q.rise(); q.asleep = false; for i in 3: q.cut(Vector3.RIGHT, 15)
		else: w.it.hp = 1.0; w.it.cut(Vector3.RIGHT, 15)
	if was < 5.4 and t >= 5.4: w.again(true)
