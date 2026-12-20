extends StaticBody3D

signal collected

@export var evidence_name := "Encrypted handset"
var is_collected := false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("mission_evidence")


func get_interaction_prompt() -> String:
	return "F / USE — Recover %s" % evidence_name if not is_collected else "Evidence recovered"


func interact(_actor: Node) -> void:
	if is_collected:
		return
	is_collected = true
	collected.emit()
	visible = false
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
