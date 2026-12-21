extends Control

signal look_dragged(relative: Vector2)
signal camera_toggle_requested
signal shoulder_swap_requested
signal ads_toggle_requested
signal reload_requested
signal mag_check_requested
signal nvg_toggle_requested
signal fire_mode_toggle_requested
signal weapon_switch_requested
signal interaction_requested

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
	set_process_input(true)
	add_to_group("mobile_controls")
	visible = enabled and (OS.has_feature("android") or OS.has_feature("ios"))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(visible)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not enabled:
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
		match action:
			"toggle_camera":
				camera_toggle_requested.emit()
				_touch_roles[event.index] = "button"
			"switch_shoulder":
				shoulder_swap_requested.emit()
				_touch_roles[event.index] = "button"
			"ads", "reload", "mag_check", "toggle_nvg", "toggle_fire_mode", "switch_weapon", "interact":
				var signal_name: String = {
					"ads": "ads_toggle_requested",
					"reload": "reload_requested",
					"mag_check": "mag_check_requested",
					"toggle_nvg": "nvg_toggle_requested",
					"toggle_fire_mode": "fire_mode_toggle_requested",
					"switch_weapon": "weapon_switch_requested",
					"interact": "interaction_requested",
				}[action]
				emit_signal(signal_name)
				_touch_roles[event.index] = "button"
			"fire", "crouch", "sprint", "slow_walk", "lean_left", "lean_right":
				_touch_roles[event.index] = "action:%s" % action
				_press_touch_action(action)
			_:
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


func _button_specs() -> Array[Dictionary]:
	return [
		{
			"action": "toggle_camera",
			"label": "CAM",
			"center": Vector2(size.x * 0.88, size.y * 0.12),
			"radius": 34.0
		},
		{
			"action": "switch_shoulder",
			"label": "SWAP",
			"center": Vector2(size.x * 0.88, size.y * 0.27),
			"radius": 34.0
		},
		{
			"action": "crouch",
			"label": "CROUCH",
			"center": Vector2(size.x * 0.88, size.y * 0.42),
			"radius": 34.0
		},
		{
			"action": "sprint",
			"label": "RUN",
			"center": Vector2(size.x * 0.88, size.y * 0.57),
			"radius": 34.0
		},
		{
			"action": "lean_left",
			"label": "LEAN L",
			"center": Vector2(size.x * 0.68, size.y * 0.12),
			"radius": 30.0
		},
		{
			"action": "lean_right",
			"label": "LEAN R",
			"center": Vector2(size.x * 0.68, size.y * 0.36),
			"radius": 30.0
		},
		{
			"action": "switch_weapon",
			"label": "WEAP",
			"center": Vector2(size.x * 0.68, size.y * 0.47),
			"radius": 32.0
		},
		{
			"action": "mag_check",
			"label": "MAG",
			"center": Vector2(size.x * 0.50, size.y * 0.55),
			"radius": 30.0
		},
		{
			"action": "ads",
			"label": "ADS",
			"center": Vector2(size.x * 0.68, size.y * 0.62),
			"radius": 34.0
		},
		{
			"action": "toggle_fire_mode",
			"label": "MODE",
			"center": Vector2(size.x * 0.68, size.y * 0.77),
			"radius": 34.0
		},
		{
			"action": "interact",
			"label": "USE",
			"center": Vector2(size.x * 0.50, size.y * 0.70),
			"radius": 32.0
		},
		{
			"action": "slow_walk",
			"label": "SLOW",
			"center": Vector2(size.x * 0.50, size.y * 0.82),
			"radius": 30.0
		},
		{
			"action": "toggle_nvg",
			"label": "NVG",
			"center": Vector2(size.x * 0.68, size.y * 0.92),
			"radius": 34.0
		},
		{
			"action": "reload",
			"label": "RLD",
			"center": Vector2(size.x * 0.88, size.y * 0.71),
			"radius": 34.0
		},
		{
			"action": "fire",
			"label": "FIRE",
			"center": Vector2(size.x * 0.88, size.y * 0.87),
			"radius": 48.0
		},
	]


func _action_at(pos: Vector2) -> String:
	for button in _button_specs():
		if pos.distance_to(button["center"]) <= button["radius"]:
			return button["action"]
	return ""


func _draw() -> void:
	if not visible:
		return
	if _stick_touch_id != -1:
		draw_circle(_stick_origin, 58.0, Color(0.08, 0.10, 0.12, 0.38))
		draw_arc(_stick_origin, 58.0, 0.0, TAU, 48, Color(0.8, 0.86, 0.9, 0.62), 2.0)
		draw_circle(_stick_origin + _stick_vector * 36.0, 23.0, Color(0.72, 0.78, 0.82, 0.62))
	for button in _button_specs():
		var center: Vector2 = button["center"]
		var radius: float = button["radius"]
		draw_circle(center, radius, Color(0.045, 0.065, 0.07, 0.47))
		draw_arc(center, radius, 0.0, TAU, 32, Color(0.77, 0.85, 0.84, 0.68), 2.0)
		draw_string(
			ThemeDB.fallback_font,
			center + Vector2(-radius, 4),
			button["label"],
			HORIZONTAL_ALIGNMENT_CENTER,
			radius * 2.0,
			10,
			Color(0.94, 0.97, 0.94, 0.92)
		)
