extends Control

signal look_dragged(relative: Vector2)
signal camera_toggle_requested
signal shoulder_swap_requested

static var _instance

@export var enabled := true
var _stick_touch_id := -1
var _stick_origin := Vector2.ZERO
var _stick_vector := Vector2.ZERO
var _touch_roles: Dictionary = {}
var _held_action_counts: Dictionary = {}


static func get_move_vector() -> Vector2:
	return _instance._stick_vector if is_instance_valid(_instance) else Vector2.ZERO


func _ready() -> void:
	_instance = self
	add_to_group("mobile_controls")
	visible = enabled and (OS.has_feature("android") or OS.has_feature("ios"))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(visible)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not enabled:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if event.position.x < size.x * 0.42:
			if _stick_touch_id == -1:
				_stick_touch_id = event.index
				_stick_origin = event.position
				_stick_vector = Vector2.ZERO
				_touch_roles[event.index] = "stick"
				queue_redraw()
			else:
				_touch_roles[event.index] = "ignored"
			return

		var action := _action_at(event.position)
		if action == "toggle_camera":
			camera_toggle_requested.emit()
			_touch_roles[event.index] = "button"
		elif action == "switch_shoulder":
			shoulder_swap_requested.emit()
			_touch_roles[event.index] = "button"
		elif action != "":
			_touch_roles[event.index] = "action:%s" % action
			_press_touch_action(action)
		else:
			_touch_roles[event.index] = "look"
		return

	var role: String = _touch_roles.get(event.index, "")
	if role.begins_with("action:"):
		_release_touch_action(role.trim_prefix("action:"))
	if event.index == _stick_touch_id:
		_stick_touch_id = -1
		_stick_vector = Vector2.ZERO
		queue_redraw()
	_touch_roles.erase(event.index)


func _handle_drag(event: InputEventScreenDrag) -> void:
	var role: String = _touch_roles.get(event.index, "")
	if role == "stick":
		_stick_vector = ((event.position - _stick_origin) / 75.0).limit_length(1.0)
		queue_redraw()
	elif role == "look":
		look_dragged.emit(event.relative)


func _press_touch_action(action: String) -> void:
	var count: int = _held_action_counts.get(action, 0)
	_held_action_counts[action] = count + 1
	if count == 0:
		Input.action_press(action)


func _release_touch_action(action: String) -> void:
	var count: int = _held_action_counts.get(action, 0)
	if count <= 1:
		_held_action_counts.erase(action)
		Input.action_release(action)
	else:
		_held_action_counts[action] = count - 1


func _action_at(pos: Vector2) -> String:
	var action_names := ["toggle_camera", "switch_shoulder", "crouch", "sprint"]
	for i in range(action_names.size()):
		var center := _button_center(i)
		if pos.distance_to(center) <= _button_radius():
			return action_names[i]
	return ""


func _button_center(index: int) -> Vector2:
	var y_positions := [0.32, 0.48, 0.64, 0.80]
	return Vector2(size.x * 0.88, size.y * y_positions[index])


func _button_radius() -> float:
	return 38.0


func _draw() -> void:
	if not visible:
		return
	if _stick_touch_id != -1:
		draw_circle(_stick_origin, 58.0, Color(0.08, 0.10, 0.12, 0.38))
		draw_arc(_stick_origin, 58.0, 0.0, TAU, 48, Color(0.8, 0.86, 0.9, 0.62), 2.0)
		draw_circle(_stick_origin + _stick_vector * 36.0, 23.0, Color(0.72, 0.78, 0.82, 0.62))
	var labels := ["CAM", "SHOULDER", "CROUCH", "RUN"]
	for i in range(labels.size()):
		var center := _button_center(i)
		draw_circle(center, _button_radius(), Color(0.07, 0.09, 0.11, 0.52))
		draw_arc(center, _button_radius(), 0.0, TAU, 32, Color(0.82, 0.86, 0.89, 0.72), 2.0)
		draw_string(
			ThemeDB.fallback_font,
			center + Vector2(-38, 4),
			labels[i],
			HORIZONTAL_ALIGNMENT_CENTER,
			76,
			9,
			Color.WHITE
		)
