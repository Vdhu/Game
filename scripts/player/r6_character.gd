extends Node3D

const FABRIC := preload("res://resources/materials/tactical_fabric.tres")
const ARMOR := preload("res://resources/materials/armor_carrier.tres")
const POUCH_CANVAS := preload("res://resources/materials/olive_gear.tres")
const POLYMER := preload("res://resources/materials/black_polymer.tres")
const SKIN := preload("res://resources/materials/skin.tres")
const LENS := preload("res://resources/materials/lens_glass.tres")


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.material_override == null:
			part.material_override = _material_for(part.name)


func _material_for(part_name: String) -> Material:
	if part_name == "Head":
		return SKIN
	if part_name in ["Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]:
		return FABRIC
	if (
		part_name.begins_with("FrontPouch")
		or part_name.begins_with("BeltPouch")
		or part_name.begins_with("SidePouch")
	):
		return POUCH_CANVAS
	if part_name in ["Vest", "ChestPlate", "Backpack", "ShoulderPadLeft", "ShoulderPadRight"]:
		return ARMOR if part_name != "ChestPlate" else POLYMER
	if part_name == "Goggles" or part_name.begins_with("NVG") and part_name != "NVGMount":
		return LENS
	return POLYMER
