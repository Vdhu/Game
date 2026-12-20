extends Node

signal objectives_changed(text: String)
signal mission_completed(report: String)

const PROFILE_PATH := "user://breach_zero_hour.cfg"

var opened_doors := 0
var doors_required := 3
var suspect_status := "armed"
var civilian_status := "panicked"
var evidence_found := false
var mission_finished := false
var unlawful_actions := 0
var civilian_injured := false
var civilian_dead := false
var _opened_door_ids: Dictionary = {}


func _ready() -> void:
	add_to_group("mission_director")
	for door in get_tree().get_nodes_in_group("mission_door"):
		if door.has_signal("state_changed"):
			door.connect(
				"state_changed",
				Callable(self, "_on_door_state_changed").bind(door.get_instance_id())
			)
	for actor in get_tree().get_nodes_in_group("mission_actor"):
		if actor.has_signal("status_changed"):
			actor.connect("status_changed", Callable(self, "_on_actor_status_changed"))
	for evidence in get_tree().get_nodes_in_group("mission_evidence"):
		if evidence.has_signal("collected"):
			evidence.connect("collected", Callable(self, "_on_evidence_collected"))
	_emit_objectives()


func _on_door_state_changed(is_open: bool, _is_checked: bool, door_id: int) -> void:
	if is_open and not _opened_door_ids.has(door_id):
		_opened_door_ids[door_id] = true
		opened_doors += 1
	_emit_objectives()
	_check_completion()


func _on_actor_status_changed(actor: Node, next_status: String) -> void:
	if actor.get("role") == "suspect":
		suspect_status = next_status
	else:
		civilian_status = next_status
		if next_status == "injured":
			civilian_injured = true
			unlawful_actions += 1
		elif next_status == "dead":
			civilian_dead = true
			unlawful_actions += 1
	_emit_objectives()
	_check_completion()


func _on_evidence_collected() -> void:
	evidence_found = true
	_emit_objectives()
	_check_completion()


func _emit_objectives() -> void:
	objectives_changed.emit(get_objectives_text())


func get_objectives_text() -> String:
	var door_text := (
		"Check/open doors: %d/%d" % [mini(opened_doors, doors_required), doors_required]
	)
	var suspect_text := (
		"Restrain suspect: %s"
		% ("DONE" if suspect_status == "restrained" else suspect_status.to_upper())
	)
	var civilian_text := (
		"Secure civilian: %s"
		% ("DONE" if civilian_status == "safe" else civilian_status.to_upper())
	)
	var evidence_text := "Recover phone evidence: %s" % ("DONE" if evidence_found else "PENDING")
	return (
		"LAST CALL — RESIDENTIAL BLOCK\n%s\n%s\n%s\n%s"
		% [door_text, suspect_text, civilian_text, evidence_text]
	)


func _check_completion() -> void:
	if mission_finished or opened_doors < doors_required or not evidence_found:
		return
	var suspect_resolved := suspect_status in ["restrained", "dead"]
	var civilian_resolved := civilian_status in ["safe", "dead"]
	if not suspect_resolved or not civilian_resolved:
		return
	_finish_mission()


func _finish_mission() -> void:
	mission_finished = true
	var score := 1000
	if suspect_status == "dead":
		score -= 250
	if civilian_injured:
		score -= 180
	if civilian_dead:
		score -= 500
	score -= unlawful_actions * 100
	score = maxi(score, 0)
	var rating := "A" if score >= 850 else ("B" if score >= 650 else "C")
	var report_template := """OPERATION COMPLETE
Score: %d  |  Rating: %s
Suspect: %s
Civilian: %s
Evidence: %s
Unlawful events: %d"""
	var report := (
		report_template
		% [
			score,
			rating,
			suspect_status.to_upper(),
			civilian_status.to_upper(),
			"RECOVERED" if evidence_found else "MISSING",
			unlawful_actions
		]
	)
	_save_result(score, rating)
	mission_completed.emit(report)


func _save_result(score: int, rating: String) -> void:
	var config := ConfigFile.new()
	config.load(PROFILE_PATH)
	var previous := int(config.get_value("campaign", "last_call_best_score", 0))
	config.set_value("campaign", "last_call_complete", true)
	config.set_value("campaign", "last_call_best_score", maxi(score, previous))
	config.set_value("campaign", "last_call_last_rating", rating)
	config.set_value(
		"campaign", "completed_count", int(config.get_value("campaign", "completed_count", 0)) + 1
	)
	config.save(PROFILE_PATH)
