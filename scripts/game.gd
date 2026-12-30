extends Node
## What the hero carries from place to place. Kept in memory for one sitting; there is no save file yet.
var leap := false            # the Gale Leap: the roll crosses drops
var ember := false           # the Ember: a slash burns ivy
var max_hp := 10
var hp := 10
var done := {}               # things that happen once: fights won, hearts taken, bridges fallen
var rest: Variant = null     # where to stand up again
var place := "courtyard"
var entry := ""              # the way you came in by

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gifts="): leap = "leap" in a; ember = "ember" in a
		if a.begins_with("--done="): for k in a.substr(7).split(","): done[k] = true
		if a.begins_with("--at="): var p := a.substr(5).split(","); rest = Vector3(float(p[0]), 0, float(p[1]))
		if a == "--life": add_child(load("res://scripts/dev_life.gd").new())
		if a.begins_with("--area="): travel.call_deferred(a.substr(7), "", false)

func travel(to: String, by := "", fresh := true) -> void:
	place = to; entry = by
	if fresh: rest = null
	Engine.time_scale = 1.0; get_tree().change_scene_to_file("res://scenes/%s.tscn" % to)

func fresh_start() -> void: leap = false; ember = false; max_hp = 10; hp = 10; done = {}; rest = null; entry = ""
