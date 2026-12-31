extends Node
## The door of the fresh start: into the first area, or with --fight=small|hart to the practice ground.
func _ready() -> void:
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--area=")): return      # a test knows where it wants to go
	if "--fresh" not in OS.get_cmdline_user_args(): Game.load_notes()
	Game.saving = true
	var fight := Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--fight=")); get_tree().change_scene_to_file.call_deferred("res://scenes/%s.tscn" % ("first" if fight else "lowlight"))
