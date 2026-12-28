extends Node3D

func _ready() -> void:
	_tune_materials(self)


func _tune_materials(node: Node) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is BaseMaterial3D:
				_tune_material(mat as BaseMaterial3D)
	for child in node.get_children():
		_tune_materials(child)


func _tune_material(mat: BaseMaterial3D) -> void:
	if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	# Materials without roughness maps get a matte finish instead of a plastic sheen.
	if mat.roughness_texture == null:
		var min_roughness := 0.35 if mat.metallic < 0.7 else 0.2
		mat.roughness = maxf(mat.roughness, min_roughness)
		mat.metallic_specular = 0.3
