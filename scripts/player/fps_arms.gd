extends Node3D

const ELBOW_LEFT := Vector3(-0.50, -0.48, -0.30)
const ELBOW_RIGHT := Vector3(0.54, -0.47, -0.12)
const SLEEVE_REFERENCE_LENGTH := 0.58

var _manager: Node
var _reload_tween: Tween
var _reloading := false

@onready var left_sleeve: Node3D = $LeftSleeve
@onready var right_sleeve: Node3D = $RightSleeve
@onready var left_glove: Node3D = $LeftGlove
@onready var right_glove: Node3D = $RightGlove


func _ready() -> void:
	process_priority = 1
	_manager = get_parent().get_node_or_null("WeaponManager")
	if _manager:
		_manager.connect("active_weapon_changed", Callable(self, "_on_weapon_changed"))
		_on_weapon_changed(_manager.call("get_active_weapon"))


func _on_weapon_changed(weapon: Node) -> void:
	_reloading = false
	if _reload_tween and _reload_tween.is_running():
		_reload_tween.kill()
	if not weapon:
		return
	for signal_name in ["reload_started", "reload_finished"]:
		var callback := Callable(
			self, "_on_reload_started" if signal_name == "reload_started" else "_on_reload_finished"
		)
		if weapon.has_signal(signal_name) and not weapon.is_connected(signal_name, callback):
			weapon.connect(signal_name, callback)
	_fit_hand(weapon, "LeftHandGrip", left_glove, left_sleeve, ELBOW_LEFT)
	_fit_hand(weapon, "RightHandGrip", right_glove, right_sleeve, ELBOW_RIGHT)


func _fit_hand(
	weapon: Node, marker_name: String, glove: Node3D, sleeve: Node3D, elbow: Vector3
) -> void:
	var marker := weapon.get_node_or_null(marker_name) as Node3D
	if not marker:
		return
	var hand_position := to_local(marker.global_position)
	glove.position = hand_position
	_fit_sleeve(sleeve, elbow, hand_position)


func _fit_sleeve(sleeve: Node3D, elbow: Vector3, hand: Vector3) -> void:
	var span := hand - elbow
	var length := span.length()
	if length < 0.01:
		return
	sleeve.position = elbow.lerp(hand, 0.5)
	sleeve.look_at(to_global(sleeve.position + span), Vector3.UP)
	sleeve.scale = Vector3(1.0, 1.0, length / SLEEVE_REFERENCE_LENGTH)


func _process(_delta: float) -> void:
	if not _manager:
		return
	var weapon := _manager.call("get_active_weapon") as Node
	if not weapon:
		return
	_fit_hand(weapon, "LeftHandGrip", left_glove, left_sleeve, ELBOW_LEFT)
	if not _reloading:
		_fit_hand(weapon, "RightHandGrip", right_glove, right_sleeve, ELBOW_RIGHT)
	else:
		_fit_sleeve(right_sleeve, ELBOW_RIGHT, right_glove.position)


func _on_reload_started() -> void:
	_reloading = true
	if _reload_tween and _reload_tween.is_running():
		_reload_tween.kill()
	var weapon := _manager.call("get_active_weapon") as Node3D
	if not weapon:
		return
	var socket := weapon.get_node_or_null("MagazineSocket") as Node3D
	if not socket:
		return
	var target := to_local(socket.global_position) + Vector3(0.02, 0.11, -0.04)
	_reload_tween = create_tween()
	_reload_tween.set_trans(Tween.TRANS_SINE)
	_reload_tween.set_ease(Tween.EASE_IN_OUT)
	_reload_tween.tween_property(right_glove, "position", target, 0.30)
	_reload_tween.tween_interval(0.48)
	_reload_tween.tween_property(right_glove, "position", _right_hand_rest(), 0.32)
	_reload_tween.tween_callback(_refit_right_sleeve)


func _on_reload_finished() -> void:
	_reloading = false
	if _reload_tween and _reload_tween.is_running():
		_reload_tween.kill()
	var weapon := _manager.call("get_active_weapon") as Node if _manager else null
	if weapon:
		_fit_hand(weapon, "RightHandGrip", right_glove, right_sleeve, ELBOW_RIGHT)
	else:
		_refit_right_sleeve()


func _right_hand_rest() -> Vector3:
	var weapon := _manager.call("get_active_weapon") as Node3D if _manager else null
	if weapon:
		var marker := weapon.get_node_or_null("RightHandGrip") as Node3D
		if marker:
			return to_local(marker.global_position)
	return right_glove.position


func _refit_right_sleeve() -> void:
	_fit_sleeve(right_sleeve, ELBOW_RIGHT, right_glove.position)
