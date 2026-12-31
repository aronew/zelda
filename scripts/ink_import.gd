@tool
extends EditorScenePostImport
## Swaps Blender's placeholder materials for the ink shaders on import.
func _post_import(scene: Node) -> Object:
	_walk(scene)
	return scene

func _walk(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m and m.resource_name in ["toon", "hull", "ink", "glow", "floor", "earth", "rock", "paved", "stone"]:
				n.mesh.surface_set_material(i, load("res://shaders/%s.tres" % m.resource_name))
	for c in n.get_children():
		_walk(c)
