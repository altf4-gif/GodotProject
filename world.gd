extends Node3D

const PBR_DIR := "res://textures/pbr/"

# PBR detail maps applied at runtime to materials that only have flat colors.
# tri = true: color-only material, project maps in world space (no UVs needed).
# tri = false: material already has albedo/ORM UVs, only add a subtle detail normal.
const MODEL_PBR := {
	"Futuristic_Jet": {
		"05 - Default": {"tex": "metal_light", "scale": 1.2, "nrm": 0.55, "rgh": 0.9, "metal": 0.9},
		"vray_01 - Default": {"tex": "metal_light", "scale": 0.9, "nrm": 0.45, "rgh": 1.3, "metal": 0.45},
		"20 - Default": {"tex": "metal_light", "scale": 0.9, "nrm": 0.45, "rgh": 1.2, "metal": 0.8},
		"ewt": {"tex": "metal_dark", "scale": 0.9, "nrm": 0.5, "rgh": 1.0, "metal": 0.55},
		"03 - Default": {"tex": "paint", "scale": 0.8, "nrm": 0.55, "rgh": 0.65, "metal": 0.65},
		"FL": {"tex": "paint", "scale": 0.8, "nrm": 0.5, "rgh": 0.8, "metal": 0.05},
		"09 - Default": {"tex": "paint", "scale": 0.8, "nrm": 0.5, "rgh": 0.8, "metal": 0.05},
	},
	"Retro-futuristic_Hovercar": {
		"BlueCarPaint": {"tex": "paint", "scale": 1.6, "nrm": 0.45, "rgh": 0.6, "metal": 0.4},
		"Chrome": {"tex": "metal_light", "scale": 2.5, "nrm": 0.25, "rgh": 1.0, "metal": 1.0},
		"Material.004": {"tex": "metal_dark", "scale": 2.0, "nrm": 0.5, "rgh": 1.0, "metal": 1.0},
		"Material": {"tex": "metal_light", "scale": 2.0, "nrm": 0.45, "rgh": 1.2, "metal": 1.0},
		"Material.003": {"tex": "metal_light", "scale": 2.0, "nrm": 0.45, "rgh": 1.1, "metal": 1.0},
		"Material.005": {"tex": "rubber", "scale": 2.5, "nrm": 0.6, "rgh": 1.0, "metal": 0.0},
	},
	"Future_Bench": {
		"Material.125": {"tex": "metal_dark", "scale": 5.0, "nrm": 0.5, "rgh": 1.0, "metal": 0.55},
		"Material.124": {"tex": "metal_light", "scale": 5.0, "nrm": 0.45, "rgh": 1.4, "metal": 0.35},
		"Material.123": {"tex": "paint", "scale": 5.0, "nrm": 0.45, "rgh": 0.8, "metal": 0.1},
	},
	"Tranquility_Pod_Bed": {
		"Inner": {"tex": "paint", "scale": 1.2, "nrm": 0.45, "rgh": 1.0, "metal": 0.05},
		"Outer": {"tex": "paint", "scale": 1.2, "nrm": 0.5, "rgh": 0.85, "metal": 0.15},
	},
	"HP_Pavilion_dv9000": {
		"Matted Plastic": {"tex": "rubber", "scale": 25.0, "nrm": 0.45, "rgh": 0.85, "metal": 0.0},
		"Black_111": {"tex": "rubber", "scale": 25.0, "nrm": 0.45, "rgh": 0.8, "metal": 0.0},
		"Glossy_plastic": {"tex": "rubber", "scale": 25.0, "nrm": 0.25, "rgh": 0.25, "metal": 0.0},
		"AnotherOneGray": {"tex": "rubber", "scale": 25.0, "nrm": 0.45, "rgh": 0.85, "metal": 0.0},
		"Matted_Remote": {"tex": "rubber", "scale": 25.0, "nrm": 0.45, "rgh": 0.9, "metal": 0.0},
		"Glossy_remote": {"tex": "rubber", "scale": 25.0, "nrm": 0.25, "rgh": 0.25, "metal": 0.0},
		"Metal_Panel": {"tex": "metal_light", "scale": 18.0, "nrm": 0.45, "rgh": 1.2, "metal": 0.85},
		"METAL-Ports_Goldy": {"tex": "metal_light", "scale": 25.0, "nrm": 0.35, "rgh": 1.0, "metal": 0.95},
		"Ports_Light": {"tex": "metal_light", "scale": 25.0, "nrm": 0.35, "rgh": 1.2, "metal": 0.6},
		"Ports_Dark": {"tex": "metal_dark", "scale": 25.0, "nrm": 0.4, "rgh": 1.0, "metal": 0.8},
	},
	"Dell_Studio_XPS_9000": {
		"12sss": {"tex": "metal_light", "scale": 16.0, "nrm": 0.4, "rgh": 1.5, "metal": 0.45},
		"12sss3": {"tex": "rubber", "scale": 20.0, "nrm": 0.35, "rgh": 1.0, "metal": 0.0},
		"12sss2": {"tex": "metal_light", "scale": 16.0, "nrm": 0.35, "rgh": 1.6, "metal": 0.35},
		"14123": {"tex": "metal_dark", "scale": 16.0, "nrm": 0.45, "rgh": 1.0, "metal": 0.6},
		"2123s": {"tex": "metal_dark", "scale": 16.0, "nrm": 0.45, "rgh": 0.9, "metal": 0.65},
		"14123ew": {"tex": "rubber", "scale": 20.0, "nrm": 0.4, "rgh": 1.0, "metal": 0.0},
		"20 - Default": {"tex": "rubber", "scale": 20.0, "nrm": 0.4, "rgh": 1.0, "metal": 0.0},
		"20 - Defaultsd": {"tex": "rubber", "scale": 20.0, "nrm": 0.4, "rgh": 1.0, "metal": 0.0},
		"20 - Defaultsdwe": {"tex": "rubber", "scale": 20.0, "nrm": 0.4, "rgh": 1.0, "metal": 0.0},
		"141233": {"tex": "paint", "scale": 16.0, "nrm": 0.45, "rgh": 0.5, "metal": 0.35},
		"141233e": {"tex": "paint", "scale": 16.0, "nrm": 0.4, "rgh": 0.6, "metal": 0.2},
		"White": {"tex": "paint", "scale": 16.0, "nrm": 0.4, "rgh": 0.7, "metal": 0.15},
	},
	"ATM": {
		"Mirror": {"tex": "metal_light", "scale": 8.0, "nrm": 0.2, "rgh": 1.0, "metal": 0.9},
		"Chrome": {"tex": "metal_light", "scale": 8.0, "nrm": 0.3, "rgh": 1.0, "metal": 0.97},
		"22___Default": {"tex": "paint", "tri": false, "nrm": 0.35},
		"Ekran_Rama": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"Vickers_Dale": {
		"Car_01": {"tex": "paint", "tri": false, "nrm": 0.3},
		"Car_02": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"futuristic_Flying_Car_2": {
		"Material__35": {"tex": "paint", "tri": false, "nrm": 0.3},
		"Material__37": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"Round_Futuristic_Armchair": {
		"MAT_RoundArmchair_Base": {"tex": "paint", "tri": false, "nrm": 0.35},
	},
	"surveillance_camera": {
		"Material": {"tex": "paint", "tri": false, "nrm": 0.3},
		"Material.003": {"tex": "paint", "tri": false, "nrm": 0.3},
		"Material.005": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"Mecha_Bee": {
		"MA_Alas/Conec_Abejita": {"tex": "metal_light", "tri": false, "nrm": 0.35},
	},
	"closet": {
		"MAT_Shelves&CabinetsSet_closet": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"dresser": {
		"MAT_Shelves&CabinetsSet_dresser": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"shelf-cabinet-1": {
		"MAT_Shelves&CabinetsSet_cabinet": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"shelf-cabinet-2": {
		"MAT_Shelves&CabinetsSet_cabinet": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"wall-cabinet": {
		"MAT_Shelves&CabinetsSet_shelve": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"wall-shelf": {
		"MAT_Shelves&CabinetsSet_shelve": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"desk-1": {
		"MAT_Workdesk_Base": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"desk-2": {
		"MAT_Workdesk_Base": {"tex": "paint", "tri": false, "nrm": 0.3},
	},
	"Kokon": {
		"M_Grate": {"tex": "metal_dark", "scale": 0.5, "nrm": 0.5, "rgh": 1.0, "metal": 0.85},
	},
}

# Building models the player is allowed to walk into: no box colliders for these.
const NO_COLLISION_MODELS := ["Kokon"]

# Enclosure meshes (shell, glass, doors, handrails) skipped for buildings so the
# player can enter through the openings. Floors and stair treads keep colliders.
const NO_COLLISION_MESHES := {
	"NautilusShellHouse_exterior": {
		"exact": [
			"Shell_Outer", "BigWindow_Glass", "BigWindow_VoronoiFrame",
			"SmallWindow_Glass", "SmallWindow_VoronoiFrame",
			"Portholes_Glass", "Portholes_Rims",
			"Entrance_Door", "Entrance_Gasket", "Entrance_HandleBar",
			"Entrance_HandleStand_0", "Entrance_HandleStand_1",
			"EscapeDoor_Door", "EscapeDoor_Gasket", "EscapeDoor_HandleBar",
			"EscapeDoor_HandleStand_0", "EscapeDoor_HandleStand_1",
			"Mezzanine_Balustrade", "Stair_Handrail",
			"Tower_RoofSlot_DarkInsert", "Pipe_DarkSlit",
		],
		"prefix": ["Stair_Post_"],
	},
}

const WIND_TURBINE_SPIN_SPEED := 0.9
const WIND_TURBINE_HUB_PATH := "Models/wind_turbine/Turbine_ROOT/Hub"

var _tex_cache := {}
var _wind_turbine_hub: Node3D


func _ready() -> void:
	_apply_pbr()
	_tune_materials(self)
	_build_model_collisions()
	_wind_turbine_hub = get_node_or_null(WIND_TURBINE_HUB_PATH) as Node3D


func _process(delta: float) -> void:
	if _wind_turbine_hub != null:
		_wind_turbine_hub.rotate_x(WIND_TURBINE_SPIN_SPEED * delta)


## Gives every GLB mesh in Models a lightweight box collider so the player can
## walk into the props instead of passing through them. Full trimesh colliders
## were far too heavy (the models have ~7.2M triangles total), so each mesh is
## approximated by its local AABB box — cheap for physics and still solid.
func _build_model_collisions() -> void:
	var models := get_node_or_null("Models")
	if models == null:
		return
	for child in models.get_children():
		if str(child.name) in NO_COLLISION_MODELS:
			continue
		_add_mesh_collision(child, str(child.name))


func _is_collision_skipped(model_name: String, mesh_name: String) -> bool:
	var rules = NO_COLLISION_MESHES.get(model_name)
	if rules == null:
		return false
	if mesh_name in rules.get("exact", []):
		return true
	for prefix in rules.get("prefix", []):
		if mesh_name.begins_with(str(prefix)):
			return true
	return false


func _add_mesh_collision(node: Node, model_name: String = "") -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if _is_collision_skipped(model_name, str(mi.name)):
			return
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var aabb := mi.mesh.get_aabb()
			var sz := aabb.size
			if sz.x > 0.01 and sz.y > 0.01 and sz.z > 0.01:
				var shape := BoxShape3D.new()
				shape.size = sz
				var body := StaticBody3D.new()
				body.name = "CollisionBody"
				var col := CollisionShape3D.new()
				col.name = "CollisionShape3D"
				col.shape = shape
				col.position = aabb.get_center()
				body.add_child(col)
				mi.add_child(body)
	for child in node.get_children():
		if child is StaticBody3D and child.name == "CollisionBody":
			continue
		_add_mesh_collision(child, model_name)


func _tex(file_name: String) -> Texture2D:
	if not _tex_cache.has(file_name):
		_tex_cache[file_name] = load(PBR_DIR + file_name)
	return _tex_cache[file_name]


func _apply_pbr() -> void:
	var models := get_node_or_null("Models")
	if models == null:
		return
	for model in models.get_children():
		var specs: Dictionary = MODEL_PBR.get(str(model.name), {})
		if not specs.is_empty():
			_apply_pbr_to_node(model, specs)


func _apply_pbr_to_node(node: Node, specs: Dictionary) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is BaseMaterial3D:
				var spec = specs.get(str(mat.resource_name))
				if spec != null:
					_apply_spec(mat as BaseMaterial3D, spec)
	for child in node.get_children():
		_apply_pbr_to_node(child, specs)


func _apply_spec(mat: BaseMaterial3D, spec: Dictionary) -> void:
	if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	var key: String = spec["tex"]
	var nrm := _tex(key + "_normal.png")
	if nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = nrm
		mat.normal_scale = float(spec.get("nrm", 0.5))
	if bool(spec.get("tri", true)):
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE * float(spec.get("scale", 1.0))
		var rgh := _tex(key + "_roughness.jpg")
		if rgh != null:
			mat.roughness_texture = rgh
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
			mat.roughness = float(spec.get("rgh", 1.0))
		if spec.has("metal"):
			mat.metallic = float(spec["metal"])
			mat.metallic_texture = null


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
