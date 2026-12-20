extends Node3D

signal state_changed(is_open: bool, is_checked: bool)

@export var starts_open := false
@export var open_angle_degrees := 96.0
@export var swing_sign := 1.0

var is_open := false
var is_checked := false
var is_locked := false
var _swing: Tween

@onready var hinge: Node3D = $HingePivot


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("mission_door")
	is_open = starts_open
	hinge.rotation.y = deg_to_rad(open_angle_degrees) * swing_sign if is_open else 0.0


func get_interaction_prompt() -> String:
	if is_locked:
		return "Door locked"
	if not is_checked and not is_open:
		return "F / USE — Check door"
	return "F / USE — Close door" if is_open else "F / USE — Open door"


func interact(_actor: Node) -> void:
	if is_locked:
		return
	if not is_checked and not is_open:
		is_checked = true
		state_changed.emit(is_open, is_checked)
		return
	set_open(not is_open)


func set_open(open: bool) -> void:
	if is_locked or is_open == open:
		return
	is_open = open
	if _swing and _swing.is_running():
		_swing.kill()
	_swing = create_tween()
	_swing.set_trans(Tween.TRANS_CUBIC)
	_swing.set_ease(Tween.EASE_IN_OUT)
	var target := deg_to_rad(open_angle_degrees) * swing_sign if open else 0.0
	_swing.tween_property(hinge, "rotation:y", target, 0.62)
	state_changed.emit(is_open, is_checked)
