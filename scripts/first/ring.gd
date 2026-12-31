class_name Ring extends Node3D
## The ground closes round you. Black branches come up in a ring, those who live here drop in by waves, and when the last one is down the branches let go. It never closes twice.
## You see where they come down before they do: a mark on the stone, then the body, then a moment in which it is not yet awake.
enum S { OPEN, CLOSING, FIGHT, BREATH, DONE }
const TUNE := {"inner": 0.70, "rise": 0.55, "first": 1.25, "stagger": 0.30, "mark": 0.85, "wake": 0.45, "breath": 1.0, "sink": 0.9}
var w: Lowlight
var d: Dictionary
var group := 0
var state := S.OPEN
var t := 0.0
var wave := 0
var due: Array = []                # who is still to come: [when, kind, where, mark]
var mine: Array[Small] = []
var last := Vector3.ZERO           # where the last of them came down
var hedge: Thicket
var mid := Vector3.ZERO
var wide := Vector2.ONE

func setup(w_: Lowlight, d_: Dictionary, group_: int) -> void:
	w = w_; d = d_; group = group_; mid = w.flat(d.at); wide = Vector2(d.r[0], d.r[1]); if w.is_done("arena_" + d.id): state = S.DONE; return
	var list := []; var a := 0.0; var i := 0
	while a < TAU:
		var p := mid + Vector3(cos(a) * wide.x, 0, sin(a) * wide.y); var along := Vector2(-sin(a) * wide.x, cos(a) * wide.y).length(); var inward := mid - p
		var over := w.ground(p) < 0.0                # beside the stone they come up out of the mist
		list.append([p + Vector3.DOWN * (2.7 if over else 0.0), atan2(inward.x / (wide.x * wide.x), inward.z / (wide.y * wide.y)), randf_range(0.95, 1.18), i % 4, 0.0, 2.35 if over else 1.0])
		a += 0.98 / along; i += 1
	hedge = Thicket.new(); add_child(hedge); hedge.setup(list, w.things)
func share(p: Vector3) -> float: return Vector2((p.x - mid.x) / wide.x, (p.z - mid.z) / wide.y).length()
func closed() -> bool: return state in [S.CLOSING, S.FIGHT, S.BREATH]
func go(s: S) -> void: state = s; t = 0.0

func tick(dt: float) -> void:
	t += dt; var me := w.me
	match state:
		S.OPEN:
			if me.mode == Hunter.M.RUN and w.at_ease() and share(me.global_position) < TUNE.inner: shut()
		S.CLOSING:
			if t > TUNE.first - TUNE.mark: call_wave()
		S.FIGHT:
			for q in due.duplicate():
				if t > q[0] and q[3] == null: q[3] = w.omen(q[2], 1.0, TUNE.mark); Sfx.play("bcoil", -9, 0.1)
				if t > q[0] + TUNE.mark: due.erase(q); drop(q)
			for o in mine: if o.dead: last = o.global_position * Vector3(1, 0, 1)
			mine = mine.filter(func(o: Small) -> bool: return not o.dead)
			if due.is_empty() and mine.is_empty():
				if wave < d.waves.size(): go(S.BREATH)
				else: let_go()
		S.BREATH:
			if t > TUNE.breath: call_wave()
	# a dash may carry you over a drop and out: whoever is outside is no longer meant
	if closed() and share(me.global_position) > 1.25 and me.mode == Hunter.M.RUN and t > 0.5: reset()

func shut() -> void:
	go(S.CLOSING); wave = 0; w.fighting = true; w.over = false; var v := w.me.global_position - mid; var a := atan2(v.z / wide.y, v.x / wide.x)      # it begins behind you
	for s in hedge.spots: var q: Vector3 = s[0] - mid; s[4] = absf(wrapf(atan2(q.z / wide.y, q.x / wide.x) - a, -PI, PI)) / PI
	hedge.stand(true, TUNE.rise * 1.7); Sfx.play("groan", 0, 0.04); Sfx.play("loosen", -4, 0.05); Fx.shake(0.55); Air.gust(0.8); get_tree().call_group("birds", "scare", mid, 14.0); get_tree().call_group("litter", "gust", w.me.global_position, 5.0, 4.0)
func call_wave() -> void:
	go(S.FIGHT); due.clear(); var i := 0
	for q in d.waves[wave]: due.append([TUNE.stagger * i, q[0], Vector3(q[1], 0, q[2]), null]); i += 1
	wave += 1
## It falls out of the dark above you, lies there for a moment as what it pretends to be, and gets up.
func drop(q: Array) -> void:
	var o := w.lay(q[1], q[2], group, false); mine.append(o); o.delay = 0.30 + TUNE.wake; o.global_position.y = 9.0; var tw := o.create_tween(); tw.tween_property(o, "global_position:y", 0.0, 0.30).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: Fx.dust(q[2], 14, 3.6); Fx.shake(0.22); Sfx.play("wknock", -4, 0.12); Fx.burst(q[2] + Vector3.UP * 0.3, Color("#74383a"), 12, 4.4, 0.09, Vector3.UP, 70.0, 7.0, 0.9); get_tree().call_group("litter", "gust", q[2], 2.4, 3.6))
func let_go() -> void:
	go(S.DONE); w.mark_done("arena_" + d.id); for s in hedge.spots: s[4] = randf()
	hedge.stand(false, TUNE.sink * 1.7); Sfx.play("loosen", 0, 0.04); Fx.shake(0.4); Air.gust(1.0); w.ring_won(self)
## You fell, or got out: it opens again and waits.
func reset() -> void:
	if state == S.DONE or not closed(): return
	for q in due: if q[3] != null and is_instance_valid(q[3]): q[3].queue_free()
	due.clear(); for o in mine: if is_instance_valid(o): w.forget(o)
	mine.clear(); w.fighting = false; hedge.stand(false, 0.5); go(S.OPEN)
