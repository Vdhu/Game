extends ColorRect

signal mode_changed(active: bool)

var _active := false
var _fade_tween: Tween

@onready var nvg_material := material as ShaderMaterial


func _ready() -> void:
	add_to_group("nvg_screen_overlay")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nvg_material:
		nvg_material.set_shader_parameter("nvg_strength", 0.0)
	_connect_mobile_controls.call_deferred()


func _connect_mobile_controls() -> void:
	for controls in get_tree().get_nodes_in_group("mobile_controls"):
		if controls.has_signal("nvg_toggle_requested"):
			controls.connect("nvg_toggle_requested", Callable(self, "toggle_nvg"))
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_nvg"):
		toggle_nvg()


func is_nvg_active() -> bool:
	return _active


func toggle_nvg() -> void:
	set_nvg_active(not _active)


func set_nvg_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	if _fade_tween and _fade_tween.is_running():
		_fade_tween.kill()
	if active:
		visible = true
	if nvg_material:
		_fade_tween = create_tween()
		_fade_tween.tween_method(
			func(value: float): nvg_material.set_shader_parameter("nvg_strength", value),
			float(nvg_material.get_shader_parameter("nvg_strength")),
			1.0 if active else 0.0,
			0.24
		)
		if not active:
			_fade_tween.tween_callback(func(): visible = false)
	for device in get_tree().get_nodes_in_group("nvg_device"):
		device.call("set_active", active)
	mode_changed.emit(active)
