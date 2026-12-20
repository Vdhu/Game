extends Control

static var _instance

@export var enabled := true
var _stick_origin := Vector2.ZERO
var _stick_vector := Vector2.ZERO
var _active_touch := -1
var _held_actions: Dictionary = {}


static func get_move_vector() -> Vector2:
	return _instance._stick_vector if is_instance_valid(_instance) else Vector2.ZERO


func _ready() -> void:
	_instance = self
	visible = OS.has_feature("android") or OS.has_feature("ios")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(visible and enabled)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < size.x * 0.42 and _active_touch == -1:
			_active_touch = event.index
			_stick_origin = Vector2(size.x * 0.14, size.y * 0.76)
			_stick_vector = Vector2.ZERO
		elif not event.pressed and event.index == _active_touch:
			_active_touch = -1
			_stick_vector = Vector2.ZERO
		elif event.pressed:
			var action := _action_at(event.position)
			if action != "":
				_held_actions[event.index] = action
				Input.action_press(action)
				if action == "toggle_camera":
					Input.action_release(action)
					_held_actions.erase(event.index)
		elif _held_actions.has(event.index):
			Input.action_release(_held_actions[event.index])
			_held_actions.erase(event.index)
	elif event is InputEventScreenDrag and event.index == _active_touch:
		_stick_vector = ((event.position - _stick_origin) / 75.0).limit_length(1.0)
		queue_redraw()
	elif event is InputEventScreenDrag and event.position.x > size.x * 0.42:
		Input.parse_input_event(event)


func _action_at(pos: Vector2) -> String:
	if pos.x < size.x * 0.74:
		return ""
	if pos.y > size.y * 0.73:
		return "sprint"
	if pos.y > size.y * 0.49:
		return "crouch"
	return "toggle_camera"


func _draw() -> void:
	if not visible:
		return
	var base := Vector2(size.x * 0.14, size.y * 0.76)
	draw_circle(base, 58.0, Color(0.08, 0.10, 0.12, 0.38))
	draw_arc(base, 58.0, 0.0, TAU, 48, Color(0.8, 0.86, 0.9, 0.62), 2.0)
	draw_circle(base + _stick_vector * 36.0, 23.0, Color(0.72, 0.78, 0.82, 0.62))
	var labels := ["CAM", "CROUCH", "RUN"]
	for i in range(3):
		var center := Vector2(size.x * 0.88, size.y * (0.43 + i * 0.18))
		draw_circle(center, 34.0, Color(0.07, 0.09, 0.11, 0.52))
		draw_arc(center, 34.0, 0.0, TAU, 32, Color(0.82, 0.86, 0.89, 0.72), 2.0)
		draw_string(
			ThemeDB.fallback_font,
			center + Vector2(-23, 5),
			labels[i],
			HORIZONTAL_ALIGNMENT_CENTER,
			46,
			11,
			Color.WHITE
		)
