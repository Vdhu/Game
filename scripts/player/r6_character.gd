extends Node3D

const FABRIC := preload("res://resources/materials/tactical_fabric.tres")
const ARMOR := preload("res://resources/materials/olive_gear.tres")
const POLYMER := preload("res://resources/materials/black_polymer.tres")
const SKIN := preload("res://resources/materials/skin.tres")
const LENS := preload("res://resources/materials/lens_glass.tres")


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.material_override = _material_for(part.name)


func _material_for(part_name: String) -> Material:
	if part_name == "Head":
		return SKIN
	if part_name in ["Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]:
		return FABRIC
	if part_name.begins_with("FrontPouch") or part_name.begins_with("BeltPouch"):
		return ARMOR
	if part_name in ["Vest", "Backpack", "Helmet", "HelmetRearBand"]:
		return ARMOR
	if part_name.begins_with("NVG") or part_name == "Goggles":
		return LENS if part_name != "NVGMount" else POLYMER
	return POLYMER
