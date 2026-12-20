extends Node3D

@export var flip_duration := 0.28

var _raised := true
var _movement: Tween

@onready var hinge: Node3D = $Hinge


func _ready() -> void:
	add_to_group("nvg_device")


func set_active(active: bool) -> void:
	var should_raise := not active
	if _raised == should_raise:
		return
	_raised = should_raise
	if _movement and _movement.is_running():
		_movement.kill()
	_movement = create_tween()
	_movement.set_trans(Tween.TRANS_CUBIC)
	_movement.set_ease(Tween.EASE_OUT)
	var target_angle := PI if _raised else 0.0
	_movement.tween_property(hinge, "rotation:x", target_angle, flip_duration)
