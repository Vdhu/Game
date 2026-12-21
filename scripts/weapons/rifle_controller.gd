extends Node3D

signal ammo_changed(magazine: int, chambered: bool, spare_magazines: int)
signal mag_check_completed(status: String)
signal fire_mode_changed(mode: String)
signal ads_changed(is_aiming: bool)
signal shot_fired
signal weapon_name_changed(name: String)
signal reload_started
signal reload_finished
signal hit_registered(target: Object, hit_position: Vector3, direction: Vector3)

const MAGAZINE_CAPACITY := 30
const RELOAD_SECONDS := 2.3
const FIRE_INTERVAL := 0.1
const HIP_SPREAD := 0.006
const ADS_SPREAD := 0.0015
const ADS_FOV := 54.0

@export var weapon_data: Resource

var magazine_ammo := MAGAZINE_CAPACITY - 1
var chambered_round := true
var spare_magazines := 3
var fire_mode := "AUTO"
var is_aiming := false
var is_reloading := false

var _weapon_active := true
var _connected_controls: Node
var _magazine_capacity := MAGAZINE_CAPACITY
var _reload_seconds := RELOAD_SECONDS
var _fire_interval := FIRE_INTERVAL
var _hip_spread := HIP_SPREAD
var _ads_spread := ADS_SPREAD
var _ads_fov := ADS_FOV
var _fire_cooldown := 0.0
var _flash_time := 0.0
var _sway_time := 0.0
var _recoil_pitch := 0.0
var _kickback := 0.0
var _hip_position := Vector3.ZERO
var _hip_rotation := Vector3.ZERO
var _magazine_home := Vector3.ZERO
var _camera: Camera3D
var _default_fov := 78.0
var _tps_default_fov := 72.0
var _ads_position := Vector3(0.0, -0.13, -0.86)
var _reload_tween: Tween
var _inspect_tween: Tween
var _spare_magazine: Node3D
var _inspect_blend := 0.0
var _mag_check_tween: Tween
var _shot_players: Array[AudioStreamPlayer] = []
var _shot_player_index := 0

@onready var magazine_mesh: Node3D = $Magazine
@onready var muzzle_flash: MeshInstance3D = $MuzzleFlash
@onready var muzzle_light: OmniLight3D = $MuzzleLight
@onready var shot_audio: AudioStreamPlayer = $ShotAudio
@onready var reload_audio: AudioStreamPlayer = $ReloadAudio
@onready var empty_audio: AudioStreamPlayer = $EmptyAudio
@onready var mag_check_audio: AudioStreamPlayer = $MagCheckAudio


func _ready() -> void:
	_apply_weapon_data()
	magazine_ammo = _magazine_capacity - 1
	chambered_round = true
	_shot_players.append(shot_audio)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.name = "ShotAudioPool%d" % i
		player.stream = shot_audio.stream
		player.volume_db = shot_audio.volume_db
		add_child(player)
		_shot_players.append(player)
	_camera = _find_parent_camera()
	if _camera:
		_default_fov = _camera.fov
	_hip_position = position
	_hip_rotation = rotation
	_magazine_home = magazine_mesh.position
	_spare_magazine = magazine_mesh.duplicate() as Node3D
	_spare_magazine.name = "SpareMagazine"
	add_child(_spare_magazine)
	_spare_magazine.position = _magazine_home + Vector3(0.0, -0.22, 0.02)
	_spare_magazine.visible = false
	muzzle_flash.visible = false
	muzzle_light.visible = false
	set_weapon_active(true)
	_register_existing_attachments()
	_connect_mobile_controls.call_deferred()
	broadcast_state()


func _register_existing_attachments() -> void:
	for mount_name in [
		"OpticMount",
		"MuzzleMount",
		"LeftRailMount",
		"RightRailMount",
		"FlashlightMount",
		"LaserMount",
		"UnderbarrelMount"
	]:
		var mount := get_node_or_null(mount_name) as Node3D
		if not mount:
			continue
		for child in mount.get_children():
			if child is Node3D and not child.is_in_group("weapon_attachment"):
				child.add_to_group("weapon_attachment")


func install_attachment(scene: PackedScene, mount_name: String) -> Node3D:
	if not scene:
		return null
	var mount := get_node_or_null(mount_name) as Node3D
	if not mount:
		return null
	for child in mount.get_children():
		child.queue_free()
	var attachment := scene.instantiate() as Node3D
	if not attachment:
		return null
	mount.add_child(attachment)
	attachment.add_to_group("weapon_attachment")
	return attachment


func _find_parent_camera() -> Camera3D:
	var node: Node = get_parent()
	while node:
		if node is Camera3D:
			return node as Camera3D
		node = node.get_parent()
	return null


func _apply_weapon_data() -> void:
	if not weapon_data:
		return
	_magazine_capacity = int(weapon_data.get("magazine_capacity"))
	magazine_ammo = _magazine_capacity
	spare_magazines = int(weapon_data.get("reserve_magazines"))
	_reload_seconds = float(weapon_data.get("reload_seconds"))
	_fire_interval = 60.0 / maxf(1.0, float(weapon_data.get("rounds_per_minute")))
	_hip_spread = float(weapon_data.get("hip_spread"))
	_ads_spread = float(weapon_data.get("ads_spread"))
	_ads_fov = float(weapon_data.get("ads_fov"))
	var shot_stream := weapon_data.get("shot_sound") as AudioStream
	var reload_stream := weapon_data.get("reload_sound") as AudioStream
	var empty_stream := weapon_data.get("empty_sound") as AudioStream
	if shot_stream:
		shot_audio.stream = shot_stream
	if reload_stream:
		reload_audio.stream = reload_stream
	if empty_stream:
		empty_audio.stream = empty_stream


func set_weapon_active(active: bool) -> void:
	_weapon_active = active
	if active:
		add_to_group("player_weapon")
		_connect_mobile_controls.call_deferred()
		broadcast_state()
	else:
		remove_from_group("player_weapon")
		_disconnect_mobile_controls()


func _connect_mobile_controls() -> void:
	if not _weapon_active:
		return
	for controls in get_tree().get_nodes_in_group("mobile_controls"):
		if not controls.has_signal("ads_toggle_requested"):
			continue
		if _connected_controls == controls:
			return
		_disconnect_mobile_controls()
		_connect_control_signal(controls, "ads_toggle_requested", "toggle_ads")
		_connect_control_signal(controls, "reload_requested", "reload_weapon")
		_connect_control_signal(controls, "mag_check_requested", "mag_check")
		_connect_control_signal(controls, "fire_mode_toggle_requested", "toggle_fire_mode")
		_connected_controls = controls
		return


func _connect_control_signal(controls: Node, signal_name: String, method_name: String) -> void:
	var callback := Callable(self, method_name)
	if controls.has_signal(signal_name) and not controls.is_connected(signal_name, callback):
		controls.connect(signal_name, callback)


func _disconnect_mobile_controls() -> void:
	if not is_instance_valid(_connected_controls):
		_connected_controls = null
		return
	for pair in [
		["ads_toggle_requested", "toggle_ads"],
		["reload_requested", "reload_weapon"],
		["mag_check_requested", "mag_check"],
		["fire_mode_toggle_requested", "toggle_fire_mode"]
	]:
		var callback := Callable(self, pair[1])
		if (
			_connected_controls.has_signal(pair[0])
			and _connected_controls.is_connected(pair[0], callback)
		):
			_connected_controls.disconnect(pair[0], callback)
	_connected_controls = null


func _unhandled_input(event: InputEvent) -> void:
	if not _weapon_active:
		return
	if event.is_action_pressed("aim"):
		toggle_ads()
	elif event.is_action_pressed("reload"):
		reload_weapon()
	elif event.is_action_pressed("mag_check"):
		mag_check()
	elif event.is_action_pressed("toggle_fire_mode"):
		toggle_fire_mode()
	elif event.is_action_pressed("inspect_weapon"):
		inspect_weapon()


func inspect_weapon() -> void:
	if is_aiming or is_reloading or _inspect_blend > 0.0:
		return
	_inspect_tween = create_tween()
	_inspect_tween.set_trans(Tween.TRANS_SINE)
	_inspect_tween.set_ease(Tween.EASE_IN_OUT)
	_inspect_tween.tween_property(self, "_inspect_blend", 1.0, 0.38)
	_inspect_tween.tween_interval(0.45)
	_inspect_tween.tween_property(self, "_inspect_blend", 0.0, 0.42)


func _process(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	_flash_time = maxf(0.0, _flash_time - delta)
	muzzle_flash.visible = _flash_time > 0.0
	muzzle_light.visible = _flash_time > 0.0
	_recoil_pitch = move_toward(_recoil_pitch, 0.0, delta * 0.62)
	_kickback = move_toward(_kickback, 0.0, delta * 0.2)
	if _camera:
		var aim_blend := 1.0 if is_aiming else 0.0
		var desired_position := _hip_position.lerp(_ads_position, aim_blend)
		desired_position += Vector3(-0.11, 0.06, 0.03) * _inspect_blend
		var player_body := _find_player_body()
		if player_body:
			var movement_speed := Vector2(player_body.velocity.x, player_body.velocity.z).length()
			if movement_speed > 0.15 and not is_aiming:
				var is_sprinting := Input.is_action_pressed("sprint")
				_sway_time += delta * (11.0 if is_sprinting else 7.0)
				var bob_scale := minf(movement_speed / 5.0, 1.0) * (1.5 if is_sprinting else 1.0)
				desired_position += (
					Vector3(sin(_sway_time * 0.5) * 0.012, absf(sin(_sway_time)) * 0.014, 0.0)
					* bob_scale
				)
		if is_reloading:
			desired_position.y -= 0.12
		position = position.lerp(
			desired_position + Vector3(0.0, 0.0, _kickback), minf(1.0, delta * 13.0)
		)
		rotation = _hip_rotation + Vector3(_recoil_pitch, 0.38, 0.14) * _inspect_blend
		rotation.x += _recoil_pitch
		var active_camera := get_viewport().get_camera_3d()
		if active_camera:
			var normal_fov := _default_fov if active_camera == _camera else _tps_default_fov
			var target_fov := _ads_fov if is_aiming else normal_fov
			active_camera.fov = lerpf(active_camera.fov, target_fov, minf(1.0, delta * 9.0))
			if not is_reloading and _inspect_blend < 0.01:
				_process_fire_input()


func _process_fire_input() -> void:
	var wants_to_fire := Input.is_action_just_pressed("fire")
	if fire_mode == "AUTO":
		wants_to_fire = Input.is_action_pressed("fire")
	if wants_to_fire:
		_fire_once()


func _fire_once() -> void:
	if is_reloading or _fire_cooldown > 0.0:
		return
	if not chambered_round:
		if not empty_audio.playing:
			empty_audio.play()
		_fire_cooldown = maxf(_fire_interval, 0.12)
		return
	chambered_round = false
	if magazine_ammo > 0:
		magazine_ammo -= 1
		chambered_round = true
	_fire_cooldown = _fire_interval
	_recoil_pitch = minf(
		_recoil_pitch + (float(weapon_data.get("recoil_per_shot")) if weapon_data else 0.06), 0.18
	)
	_kickback = minf(_kickback + 0.035, 0.11)
	var player_body := _find_player_body()
	if player_body and player_body.has_method("apply_weapon_recoil"):
		player_body.call(
			"apply_weapon_recoil", 0.012 if is_aiming else 0.018, randf_range(-0.004, 0.004)
		)
	_flash_time = 0.045
	_play_shot_sound()
	shot_fired.emit()
	_perform_hitscan()
	_emit_ammo_state()


func _perform_hitscan() -> void:
	var active_camera := get_viewport().get_camera_3d()
	if not active_camera:
		return
	var forward := -active_camera.global_transform.basis.z
	var right := active_camera.global_transform.basis.x
	var up := active_camera.global_transform.basis.y
	var spread := _ads_spread if is_aiming else _hip_spread
	var spread_offset := right * randf_range(-spread, spread) + up * randf_range(-spread, spread)
	var direction := (forward + spread_offset).normalized()
	var query := PhysicsRayQueryParameters3D.create(
		active_camera.global_position, active_camera.global_position + direction * 120.0
	)
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_areas = true
	var player_body := _find_player_body()
	if player_body:
		query.exclude = [player_body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var target: Object = hit.get("collider")
	hit_registered.emit(target, hit.get("position"), direction)
	if target and target.has_method("apply_damage"):
		target.call("apply_damage", 25.0)


func _find_player_body() -> CharacterBody3D:
	var node := get_parent() as Node
	while node:
		if node is CharacterBody3D:
			return node as CharacterBody3D
		node = node.get_parent()
	return null


func toggle_ads() -> void:
	if is_reloading:
		return
	is_aiming = not is_aiming
	ads_changed.emit(is_aiming)


func mag_check() -> void:
	if is_reloading or is_aiming or _mag_check_tween and _mag_check_tween.is_running():
		return
	mag_check_audio.play()
	_mag_check_tween = create_tween()
	_mag_check_tween.set_trans(Tween.TRANS_SINE)
	_mag_check_tween.set_ease(Tween.EASE_IN_OUT)
	_mag_check_tween.tween_property(
		magazine_mesh, "position", _magazine_home + Vector3(0.035, -0.12, 0.08), 0.18
	)
	_mag_check_tween.parallel().tween_property(magazine_mesh, "rotation:z", 0.22, 0.18)
	_mag_check_tween.tween_interval(0.35)
	_mag_check_tween.tween_property(magazine_mesh, "position", _magazine_home, 0.2)
	_mag_check_tween.parallel().tween_property(magazine_mesh, "rotation:z", 0.0, 0.2)
	_mag_check_tween.tween_callback(_report_mag_check)


func _report_mag_check() -> void:
	var rounds := magazine_ammo + (1 if chambered_round else 0)
	var fullness := float(rounds) / float(_magazine_capacity)
	var assessment := (
		"FULL"
		if fullness >= 0.75
		else ("~HALF" if fullness >= 0.4 else ("LOW" if rounds > 0 else "EMPTY"))
	)
	var chamber_text := "CH 1" if chambered_round else "CH 0"
	mag_check_completed.emit(
		(
			"MAG %s  |  %d/%d + %s  |  %d spare"
			% [assessment, rounds, _magazine_capacity, chamber_text, spare_magazines]
		)
	)


func _play_shot_sound() -> void:
	if _shot_players.is_empty():
		shot_audio.play()
		return
	var player := _shot_players[_shot_player_index]
	_shot_player_index = (_shot_player_index + 1) % _shot_players.size()
	player.pitch_scale = randf_range(0.96, 1.04)
	player.volume_db = randf_range(-5.8, -4.3)
	player.play()


func _emit_ammo_state() -> void:
	ammo_changed.emit(magazine_ammo, chambered_round, spare_magazines)


func reload_weapon() -> void:
	if is_reloading or spare_magazines <= 0:
		return
	if magazine_ammo >= _magazine_capacity - 1 and chambered_round:
		return
	is_reloading = true
	reload_started.emit()
	reload_audio.play()
	_reload_tween = create_tween()
	_reload_tween.set_trans(Tween.TRANS_SINE)
	_reload_tween.set_ease(Tween.EASE_IN_OUT)
	_reload_tween.tween_property(
		magazine_mesh, "position", _magazine_home + Vector3(0.0, -0.19, 0.02), 0.28
	)
	_reload_tween.tween_interval(0.2)
	_reload_tween.tween_callback(_swap_magazine_mesh)
	_reload_tween.tween_callback(_seat_magazine_mesh)
	_reload_tween.tween_interval(0.32 + maxf(0.0, _reload_seconds - 0.8))
	_reload_tween.tween_callback(_finish_reload)


func play_visual_reload() -> void:
	if is_reloading:
		return
	is_reloading = true
	_reload_tween = create_tween()
	_reload_tween.set_trans(Tween.TRANS_SINE)
	_reload_tween.set_ease(Tween.EASE_IN_OUT)
	_reload_tween.tween_property(
		magazine_mesh, "position", _magazine_home + Vector3(0.0, -0.19, 0.02), 0.28
	)
	_reload_tween.tween_interval(0.2)
	_reload_tween.tween_callback(_swap_magazine_mesh)
	_reload_tween.tween_callback(_seat_magazine_mesh)
	_reload_tween.tween_interval(0.32 + maxf(0.0, _reload_seconds - 0.8))
	_reload_tween.tween_callback(func(): is_reloading = false)


func _swap_magazine_mesh() -> void:
	var outgoing := magazine_mesh
	var incoming := _spare_magazine
	outgoing.visible = false
	incoming.position = _magazine_home + Vector3(0.0, -0.19, 0.02)
	incoming.visible = true
	magazine_mesh = incoming
	_spare_magazine = outgoing


func _seat_magazine_mesh() -> void:
	var seat_tween := create_tween()
	seat_tween.set_trans(Tween.TRANS_SINE)
	seat_tween.set_ease(Tween.EASE_OUT)
	seat_tween.tween_property(magazine_mesh, "position", _magazine_home, 0.32)


func _finish_reload() -> void:
	spare_magazines -= 1
	if chambered_round:
		magazine_ammo = _magazine_capacity
	else:
		magazine_ammo = _magazine_capacity - 1
		chambered_round = true
	is_reloading = false
	_emit_ammo_state()
	reload_finished.emit()


func toggle_fire_mode() -> void:
	fire_mode = "SEMI" if fire_mode == "AUTO" else "AUTO"
	fire_mode_changed.emit(fire_mode)


func broadcast_state() -> void:
	_emit_ammo_state()
	fire_mode_changed.emit(fire_mode)
	ads_changed.emit(is_aiming)
	weapon_name_changed.emit(str(weapon_data.get("weapon_name")) if weapon_data else "Rifle")
