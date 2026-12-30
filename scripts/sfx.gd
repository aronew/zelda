extends Node
## Small voice pool for one-shots plus the looping beds.
var bank := {}
var pool: Array[AudioStreamPlayer] = []
var loops := {}
var next := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in ["swing1", "swing2", "swing3", "hit", "kill", "hurt", "block", "dodge", "step1", "step2", "step3", "grind", "click", "rune", "door", "growl", "lunge", "lantern", "gust", "wet", "flap", "caw", "fire", "ambience", "leap", "land", "fall", "spit", "bell", "slam", "thorns", "heal", "burn", "fight", "reap", "smash", "fuse", "burst", "creak", "twang", "rustle", "dusk", "echo", "clank", "ready", "cinder", "crunch"]:
		if n == "bell" and OS.has_feature("first"): continue       # the fresh start has none; only the first version still does
		bank[n] = load("res://assets/audio/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)

func play(n: String, db := 0.0, vary := 0.07) -> void:
	var p := pool[next]; next = (next + 1) % pool.size()
	p.stream = bank[n]; p.volume_db = db; p.pitch_scale = 1.0 + randf_range(-vary, vary); p.play()

func loop(n: String, db: float) -> AudioStreamPlayer:
	if loops.has(n): return loops[n]
	var s: AudioStreamWAV = bank[n].duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new(); add_child(p); p.stream = s; p.volume_db = db; p.play(); loops[n] = p
	return p
