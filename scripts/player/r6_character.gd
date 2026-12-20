extends Node3D

const FABRIC := preload("res://resources/materials/tactical_fabric.tres")
const ARMOR := preload("res://resources/materials/armor_carrier.tres")
const POUCH_CANVAS := preload("res://resources/materials/olive_gear.tres")
const POLYMER := preload("res://resources/materials/black_polymer.tres")
const SKIN := preload("res://resources/materials/skin.tres")
const LENS := preload("res://resources/materials/lens_glass.tres")
const MATERIAL_BY_PART := {
	"Head": SKIN,
	"Torso": FABRIC,
	"LeftArm": FABRIC,
	"RightArm": FABRIC,
	"LeftLeg": FABRIC,
	"RightLeg": FABRIC,
	"PlateFront": POLYMER,
	"PlateRear": POLYMER,
	"CarrierFront": ARMOR,
	"CarrierBack": ARMOR,
	"CummerbundLeft": ARMOR,
	"CummerbundRight": ARMOR,
	"ShoulderPadLeft": ARMOR,
	"ShoulderPadRight": ARMOR,
	"Backpack": POUCH_CANVAS,
	"Goggles": LENS,
}


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.material_override == null:
			part.material_override = _material_for(part.name)


func _material_for(part_name: String) -> Material:
	if MATERIAL_BY_PART.has(part_name):
		return MATERIAL_BY_PART[part_name]
	if (
		part_name.begins_with("FrontPouch")
		or part_name.begins_with("BeltPouch")
		or part_name.begins_with("SidePouch")
	):
		return POUCH_CANVAS
	if part_name.begins_with("NVG") and part_name != "NVGMount":
		return LENS
	return POLYMER
