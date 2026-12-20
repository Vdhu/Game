extends Node3D

@export var armor_color := Color(0.12, 0.16, 0.18)
@export var cloth_color := Color(0.24, 0.29, 0.28)
@export var skin_color := Color(0.48, 0.37, 0.29)
@export var helmet_color := Color(0.08, 0.11, 0.12)


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.82
		if mesh_node.name == "Head":
			mat.albedo_color = skin_color
		elif mesh_node.name == "Helmet":
			mat.albedo_color = helmet_color
		elif mesh_node.name == "Vest":
			mat.albedo_color = armor_color
		else:
			mat.albedo_color = cloth_color
		mesh_node.set_surface_override_material(0, mat)
