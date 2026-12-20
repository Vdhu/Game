extends CharacterBody3D

signal status_changed(actor: Node, status: String)

@export_enum("suspect", "civilian") var role := "suspect"
@export var display_name := "Unknown"

var status := ""
var health := 100.0


func _ready() -> void:
	add_to_group("mission_actor")
	add_to_group("interactable")
	status = "armed" if role == "suspect" else "panicked"
	_update_visual_state()


func _physics_process(_delta: float) -> void:
	if status != "armed":
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and global_position.distance_to(player.global_position) < 9.0:
		var flat_target := Vector3(
			player.global_position.x, global_position.y, player.global_position.z
		)
		if flat_target.distance_squared_to(global_position) > 0.01:
			look_at(flat_target, Vector3.UP)


func get_interaction_prompt() -> String:
	var suspect_prompts := {
		"armed": "F / USE — Order %s to surrender" % display_name,
		"injured": "F / USE — Order %s to surrender" % display_name,
		"surrendered": "F / USE — Restrain %s" % display_name,
		"incapacitated": "F / USE — Restrain %s" % display_name,
		"restrained": "%s restrained" % display_name,
		"dead": "%s unavailable" % display_name,
	}
	var civilian_prompts := {
		"panicked": "F / USE — Reassure and secure civilian",
		"injured": "F / USE — Help injured civilian",
		"safe": "Civilian secured",
		"dead": "Civilian lost",
	}
	return str(
		(
			civilian_prompts.get(status, "Civilian secured")
			if role == "civilian"
			else suspect_prompts.get(status, "%s unavailable" % display_name)
		)
	)


func interact(_actor: Node) -> void:
	if role == "civilian":
		if status in ["panicked", "injured"]:
			_set_status("safe")
		return
	match status:
		"armed", "injured":
			_set_status("surrendered")
		"surrendered", "incapacitated":
			_set_status("restrained")


func apply_damage(amount: float) -> void:
	if status in ["restrained", "safe", "dead"]:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_set_status("dead")
	else:
		_set_status("injured")


func _set_status(next_status: String) -> void:
	if status == next_status:
		return
	status = next_status
	_update_visual_state()
	status_changed.emit(self, status)


func _update_visual_state() -> void:
	var label := get_node_or_null("ActorLabel") as Label3D
	if label:
		var role_label := "SUSPECT" if role == "suspect" else "CIVILIAN"
		label.text = "%s\n%s" % [role_label, status.to_upper()]
	var weapon_prop := get_node_or_null("WeaponProp") as MeshInstance3D
	if weapon_prop:
		weapon_prop.visible = role == "suspect" and status in ["armed", "injured"]
	visible = status != "dead"
	var body := get_node_or_null("Torso") as MeshInstance3D
	if body and body.material_override is StandardMaterial3D:
		var tinted := (
			(body.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		)
		tinted.albedo_color = (
			Color(0.34, 0.38, 0.31)
			if role == "suspect"
			else (Color(0.72, 0.86, 0.67) if status == "safe" else Color(0.56, 0.49, 0.38))
		)
		body.material_override = tinted
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision:
		collision.set_deferred("disabled", status == "dead")
