extends Node3D

signal ammo_changed(magazine: int, reserve: int)
signal fire_mode_changed(mode: String)
signal ads_changed(is_aiming: bool)
signal shot_fired

const MAGAZINE_CAPACITY := 30
const RELOAD_SECONDS := 1.45
const FIRE_INTERVAL := 0.1
const HIP_SPREAD := 0.006
const ADS_SPREAD := 0.0015
const ADS_FOV := 54.0

var magazine_ammo := MAGAZINE_CAPACITY
var reserve_ammo := 120
var fire_mode := "AUTO"
var is_aiming := false
var is_reloading := false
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
var _ads_position := Vector3(0.0, -0.105, -0.43)
var _reload_tween: Tween

@onready var magazine_mesh: MeshInstance3D = $Magazine
@onready var muzzle_flash: MeshInstance3D = $MuzzleFlash
@onready var muzzle_light: OmniLight3D = $MuzzleLight
@onready var shot_audio: AudioStreamPlayer = $ShotAudio
@onready var reload_audio: AudioStreamPlayer = $ReloadAudio
@onready var empty_audio: AudioStreamPlayer = $EmptyAudio


func _ready() -> void:
	add_to_group("player_weapon")
	_camera = get_parent() as Camera3D
	if _camera:
		_default_fov = _camera.fov
	_hip_position = position
	_hip_rotation = rotation
	_magazine_home = magazine_mesh.position
	muzzle_flash.visible = false
	muzzle_light.visible = false
	_connect_mobile_controls.call_deferred()
	broadcast_state()


func _connect_mobile_controls() -> void:
	for controls in get_tree().get_nodes_in_group("mobile_controls"):
		if controls.has_signal("ads_toggle_requested"):
			controls.connect("ads_toggle_requested", Callable(self, "toggle_ads"))
			controls.connect("reload_requested", Callable(self, "reload_weapon"))
			controls.connect("fire_mode_toggle_requested", Callable(self, "toggle_fire_mode"))
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("aim"):
		toggle_ads()
	elif event.is_action_pressed("reload"):
		reload_weapon()
	elif event.is_action_pressed("toggle_fire_mode"):
		toggle_fire_mode()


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
		rotation = _hip_rotation + Vector3(_recoil_pitch, 0.0, 0.0)
		var active_camera := get_viewport().get_camera_3d()
		if active_camera:
			var normal_fov := _default_fov if active_camera == _camera else _tps_default_fov
			var target_fov := ADS_FOV if is_aiming else normal_fov
			active_camera.fov = lerpf(active_camera.fov, target_fov, minf(1.0, delta * 9.0))
			if not is_reloading:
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
	if magazine_ammo <= 0:
		empty_audio.play()
		return
	magazine_ammo -= 1
	_fire_cooldown = FIRE_INTERVAL
	_recoil_pitch = minf(_recoil_pitch + (0.042 if is_aiming else 0.06), 0.18)
	_kickback = minf(_kickback + 0.035, 0.11)
	_flash_time = 0.045
	shot_audio.play()
	shot_fired.emit()
	_perform_hitscan()
	ammo_changed.emit(magazine_ammo, reserve_ammo)


func _perform_hitscan() -> void:
	var active_camera := get_viewport().get_camera_3d()
	if not active_camera:
		return
	var forward := -active_camera.global_transform.basis.z
	var right := active_camera.global_transform.basis.x
	var up := active_camera.global_transform.basis.y
	var spread := ADS_SPREAD if is_aiming else HIP_SPREAD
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
	if target and target.has_method("apply_damage"):
		target.call("apply_damage", 25.0, hit.get("position"), direction)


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


func reload_weapon() -> void:
	if is_reloading or magazine_ammo >= MAGAZINE_CAPACITY or reserve_ammo <= 0:
		return
	is_reloading = true
	reload_audio.play()
	_reload_tween = create_tween()
	_reload_tween.set_trans(Tween.TRANS_SINE)
	_reload_tween.set_ease(Tween.EASE_IN_OUT)
	_reload_tween.tween_property(
		magazine_mesh, "position", _magazine_home + Vector3(0.0, -0.19, 0.02), 0.28
	)
	_reload_tween.tween_interval(0.2)
	_reload_tween.tween_property(magazine_mesh, "position", _magazine_home, 0.32)
	_reload_tween.tween_interval(RELOAD_SECONDS - 0.8)
	_reload_tween.tween_callback(_finish_reload)


func _finish_reload() -> void:
	var needed := MAGAZINE_CAPACITY - magazine_ammo
	var loaded := mini(needed, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	is_reloading = false
	ammo_changed.emit(magazine_ammo, reserve_ammo)


func toggle_fire_mode() -> void:
	fire_mode = "SEMI" if fire_mode == "AUTO" else "AUTO"
	fire_mode_changed.emit(fire_mode)


func broadcast_state() -> void:
	ammo_changed.emit(magazine_ammo, reserve_ammo)
	fire_mode_changed.emit(fire_mode)
	ads_changed.emit(is_aiming)
