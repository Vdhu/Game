extends Node3D

signal active_weapon_changed(weapon: Node)

const SWITCH_SOUND := preload("res://assets/audio/weapon_switch.wav")

@export var weapon_scenes: Array[PackedScene] = []
@export var view_position := Vector3(0.28, -0.24, -0.72)

var current_index := 0
var _weapons: Array[Node3D] = []
var _tps_weapons: Array[Node3D] = []
var _tps_visible := false
var _switch_audio: AudioStreamPlayer


func _ready() -> void:
	add_to_group("weapon_manager")
	_switch_audio = AudioStreamPlayer.new()
	_switch_audio.stream = SWITCH_SOUND
	_switch_audio.volume_db = -5.0
	add_child(_switch_audio)
	for packed in weapon_scenes:
		if not packed:
			continue
		var weapon := packed.instantiate() as Node3D
		if not weapon:
			continue
		weapon.position = view_position
		add_child(weapon)
		_weapons.append(weapon)
		var weapon_index := _weapons.size() - 1
		if weapon.has_signal("shot_fired"):
			weapon.connect(
				"shot_fired", Callable(self, "_show_tps_muzzle_flash").bind(weapon_index)
			)
		if weapon.has_signal("reload_started"):
			weapon.connect("reload_started", Callable(self, "_play_tps_reload").bind(weapon_index))
		_set_visual_layer(weapon, 2)
	if _weapons.size() > 0:
		_select_weapon(0)
	_spawn_tps_views.call_deferred()
	_connect_mobile_controls.call_deferred()


func _set_visual_layer(root: Node, layer: int) -> void:
	for item in root.find_children("*", "VisualInstance3D", true, false):
		(item as VisualInstance3D).layers = layer


func _spawn_tps_views() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return
	var body := player.get_node_or_null("BodyVisual")
	if not body:
		return
	for packed in weapon_scenes:
		if not packed:
			continue
		var model := packed.instantiate() as Node3D
		if not model:
			continue
		model.position = Vector3(0, -0.39, -0.28)
		model.scale = Vector3.ONE * 0.62
		model.visible = _tps_visible and (_tps_weapons.size() == current_index)
		body.add_child(model)
		_set_visual_layer(model, 1)
		model.set_process(false)
		model.set_process_unhandled_input(false)
		if model.has_method("set_weapon_active"):
			model.call("set_weapon_active", false)
		_tps_weapons.append(model)


func _play_tps_reload(index: int) -> void:
	if _tps_visible and index == current_index and index < _tps_weapons.size():
		_tps_weapons[index].call("play_visual_reload")


func _show_tps_muzzle_flash(index: int) -> void:
	if not _tps_visible or index >= _tps_weapons.size():
		return
	var model := _tps_weapons[index]
	var flash := model.get_node_or_null("MuzzleFlash") as MeshInstance3D
	var light := model.get_node_or_null("MuzzleLight") as OmniLight3D
	if not flash or not light:
		return
	flash.visible = true
	light.visible = true
	var tween := create_tween()
	tween.tween_interval(0.055)
	tween.tween_callback(
		func():
			flash.visible = false
			light.visible = false
	)


func _connect_mobile_controls() -> void:
	for controls in get_tree().get_nodes_in_group("mobile_controls"):
		if controls.has_signal("weapon_switch_requested"):
			var handler := Callable(self, "switch_weapon")
			if not controls.is_connected("weapon_switch_requested", handler):
				controls.connect("weapon_switch_requested", handler)
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_weapon"):
		switch_weapon()


func get_active_weapon() -> Node:
	return _weapons[current_index] if not _weapons.is_empty() else null


func get_active_tps_weapon() -> Node:
	return _tps_weapons[current_index] if current_index < _tps_weapons.size() else null


func switch_weapon() -> void:
	if _weapons.size() < 2:
		return
	_switch_audio.play()
	var previous := _weapons[current_index]
	var next_index := (current_index + 1) % _weapons.size()
	var next_weapon := _weapons[next_index]
	previous.set_process(false)
	previous.set_process_unhandled_input(false)
	if previous.has_method("set_weapon_active"):
		previous.call("set_weapon_active", false)
	var exit_tween := create_tween()
	exit_tween.tween_property(previous, "position", view_position + Vector3(0, -0.22, 0), 0.12)
	exit_tween.tween_callback(
		func():
			if previous != get_active_weapon():
				previous.visible = false
	)
	next_weapon.visible = true
	next_weapon.position = view_position + Vector3(0, -0.22, 0)
	next_weapon.set_process(true)
	next_weapon.set_process_unhandled_input(true)
	if next_weapon.has_method("set_weapon_active"):
		next_weapon.call("set_weapon_active", true)
	current_index = next_index
	_update_tps_weapon_visibility()
	var enter_tween := create_tween()
	enter_tween.set_trans(Tween.TRANS_CUBIC)
	enter_tween.set_ease(Tween.EASE_OUT)
	enter_tween.tween_property(next_weapon, "position", view_position, 0.18)
	active_weapon_changed.emit(next_weapon)


func set_tps_visible(visible_in_tps: bool) -> void:
	_tps_visible = visible_in_tps
	_update_tps_weapon_visibility()


func _update_tps_weapon_visibility() -> void:
	for i in _tps_weapons.size():
		_tps_weapons[i].visible = _tps_visible and i == current_index


func _select_weapon(index: int) -> void:
	for i in _weapons.size():
		var weapon := _weapons[i]
		var active := i == index
		weapon.visible = active
		weapon.position = view_position
		weapon.set_process(active)
		weapon.set_process_unhandled_input(active)
		if weapon.has_method("set_weapon_active"):
			weapon.call("set_weapon_active", active)
	current_index = index
	active_weapon_changed.emit(_weapons[current_index])
