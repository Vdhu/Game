extends Control

var _weapon: Node

@onready var ammo_label: Label = $AmmoLabel
@onready var mode_label: Label = $ModeLabel
@onready var nvg_label: Label = $NvgLabel
@onready var weapon_label: Label = $WeaponLabel
@onready var ads_label: Label = $ADSLabel
@onready var mag_check_label: Label = $MagCheckLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_connect_weapon.call_deferred()
	_connect_nvg.call_deferred()
	queue_redraw()


func _connect_nvg() -> void:
	var overlay := get_tree().get_first_node_in_group("nvg_screen_overlay")
	if overlay:
		overlay.connect("mode_changed", Callable(self, "_on_nvg_changed"))
		_on_nvg_changed(bool(overlay.call("is_nvg_active")))


func _on_nvg_changed(active: bool) -> void:
	nvg_label.text = "NVG ON" if active else "NVG OFF"
	nvg_label.visible = active


func _connect_weapon() -> void:
	var manager := get_tree().get_first_node_in_group("weapon_manager")
	if manager:
		manager.connect("active_weapon_changed", Callable(self, "_on_weapon_changed"))
		_on_weapon_changed(manager.call("get_active_weapon"))
		return
	_bind_weapon(get_tree().get_first_node_in_group("player_weapon"))


func _on_weapon_changed(weapon: Node) -> void:
	_bind_weapon(weapon)


func _bind_weapon(weapon: Node) -> void:
	if _weapon and is_instance_valid(_weapon):
		for signal_name in [
			"ammo_changed",
			"mag_check_completed",
			"fire_mode_changed",
			"ads_changed",
			"weapon_name_changed"
		]:
			var callback := _callback_for(signal_name)
			if _weapon.has_signal(signal_name) and _weapon.is_connected(signal_name, callback):
				_weapon.disconnect(signal_name, callback)
	_weapon = weapon
	if not _weapon:
		return
	for signal_name in [
		"ammo_changed",
		"mag_check_completed",
		"fire_mode_changed",
		"ads_changed",
		"weapon_name_changed"
	]:
		var callback := _callback_for(signal_name)
		if _weapon.has_signal(signal_name) and not _weapon.is_connected(signal_name, callback):
			_weapon.connect(signal_name, callback)
	_weapon.call("broadcast_state")


func _callback_for(signal_name: String) -> Callable:
	match signal_name:
		"ammo_changed":
			return Callable(self, "_on_ammo_changed")
		"mag_check_completed":
			return Callable(self, "_on_mag_check_completed")
		"fire_mode_changed":
			return Callable(self, "_on_fire_mode_changed")
		"ads_changed":
			return Callable(self, "_on_ads_changed")
		"weapon_name_changed":
			return Callable(self, "_on_weapon_name_changed")
	return Callable()


func _on_ammo_changed(magazine: int, chambered: bool, spare_mags: int) -> void:
	ammo_label.text = (
		"%02d  |  CH %d  |  %d SPARE MAGS" % [magazine, 1 if chambered else 0, spare_mags]
	)


func _on_mag_check_completed(status: String) -> void:
	mag_check_label.text = status
	mag_check_label.visible = true
	var hide_tween := create_tween()
	hide_tween.tween_interval(2.5)
	hide_tween.tween_callback(func(): mag_check_label.visible = false)


func _on_fire_mode_changed(mode: String) -> void:
	mode_label.text = mode


func _on_ads_changed(is_aiming: bool) -> void:
	ads_label.visible = is_aiming
	queue_redraw()


func _on_weapon_name_changed(name: String) -> void:
	weapon_label.text = name


func _draw() -> void:
	var center := size * 0.5
	var color := Color(0.91, 0.94, 0.9, 0.78)
	var gap := 5.0
	var length := 7.0
	draw_line(center + Vector2(-gap - length, 0), center + Vector2(-gap, 0), color, 2.0)
	draw_line(center + Vector2(gap, 0), center + Vector2(gap + length, 0), color, 2.0)
	draw_line(center + Vector2(0, -gap - length), center + Vector2(0, -gap), color, 2.0)
	draw_line(center + Vector2(0, gap), center + Vector2(0, gap + length), color, 2.0)
	draw_circle(center, 1.5, color)
