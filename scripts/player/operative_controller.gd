extends CharacterBody3D

const MobileControls = preload("res://scripts/ui/mobile_controls.gd")

@export var walk_speed := 3.2
@export var sprint_speed := 5.8
@export var crouch_speed := 1.7
@export var slow_walk_speed := 1.35
@export var acceleration := 18.0
@export var mouse_sensitivity := 0.0025
@export_range(0.0, 1.0) var camera_motion_scale := 0.45
@export var is_mobile := false
@export var lean_distance := 0.24
@export var lean_check_margin := 0.07

var camera_mode := 0
var shoulder_side := 1.0
var is_crouched := false
var lean_amount := 0.0
var pitch := 0.0
var yaw := 0.0
var standing_height := 2.2
var crouched_height := 1.45
var _left_shoulder_home := Vector3.ZERO
var _right_shoulder_home := Vector3.ZERO
var _left_glove_home := Vector3.ZERO
var _right_glove_home := Vector3.ZERO
var _recoil_restore_pitch := 0.0
var _recoil_restore_yaw := 0.0
var _interaction_cooldown := 0.0
var _interaction_update_time := 0.0
var _landing_bob := 0.0

@onready var yaw_pivot: Node3D = $YawPivot
@onready var pitch_pivot: Node3D = $YawPivot/PitchPivot
@onready var camera_fps: Camera3D = $YawPivot/PitchPivot/FPSCamera
@onready var camera_tps: Camera3D = $YawPivot/PitchPivot/TPSArm/TPSCamera
@onready var fps_arms: Node3D = $YawPivot/PitchPivot/FPSCamera/FPSArms
@onready var fps_weapon: Node3D = $YawPivot/PitchPivot/FPSCamera/WeaponManager
@onready var tps_arm: SpringArm3D = $YawPivot/PitchPivot/TPSArm
@onready var body_visual: Node3D = $BodyVisual
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var left_arm: Node3D = $BodyVisual/LeftArmRig
@onready var right_arm: Node3D = $BodyVisual/RightArmRig
@onready var left_body_glove: Node3D = $BodyVisual/LeftArmRig/LeftGlove
@onready var right_body_glove: Node3D = $BodyVisual/RightArmRig/RightGlove
@onready var left_leg: Node3D = $BodyVisual/LeftLegRig
@onready var right_leg: Node3D = $BodyVisual/RightLegRig


func _ready() -> void:
	_left_shoulder_home = left_arm.position
	_right_shoulder_home = right_arm.position
	_left_glove_home = left_body_glove.position
	_right_glove_home = right_body_glove.position
	add_to_group("player")
	is_mobile = is_mobile or OS.has_feature("android") or OS.has_feature("ios")
	if not is_mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	tps_arm.add_excluded_object(get_rid())
	for visual in fps_arms.find_children("*", "VisualInstance3D", true, false):
		(visual as VisualInstance3D).layers = 2
	var viewmodel_fill := OmniLight3D.new()
	viewmodel_fill.name = "ViewmodelFillLight"
	viewmodel_fill.light_color = Color(0.88, 0.91, 0.84)
	viewmodel_fill.light_energy = 1.35
	viewmodel_fill.omni_range = 3.2
	viewmodel_fill.shadow_enabled = false
	viewmodel_fill.cull_mask = 2
	camera_fps.add_child(viewmodel_fill)
	viewmodel_fill.position = Vector3(0.0, 0.08, -0.25)
	_connect_mobile_controls.call_deferred()
	_update_cameras()


func _connect_mobile_controls() -> void:
	for node in get_tree().get_nodes_in_group("mobile_controls"):
		if (
			node.has_signal("look_dragged")
			and node.has_signal("camera_toggle_requested")
			and node.has_signal("shoulder_swap_requested")
		):
			var look_handler := Callable(self, "_on_mobile_look")
			var camera_handler := Callable(self, "_toggle_camera")
			var shoulder_handler := Callable(self, "_switch_shoulder")
			var interact_handler := Callable(self, "_interact")
			if not node.is_connected("look_dragged", look_handler):
				node.connect("look_dragged", look_handler)
			if not node.is_connected("camera_toggle_requested", camera_handler):
				node.connect("camera_toggle_requested", camera_handler)
			if not node.is_connected("shoulder_swap_requested", shoulder_handler):
				node.connect("shoulder_swap_requested", shoulder_handler)
			if (
				node.has_signal("interaction_requested")
				and not node.is_connected("interaction_requested", interact_handler)
			):
				node.connect("interaction_requested", interact_handler)
			return


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not is_mobile:
		_apply_look(event.relative)
	elif event.is_action_pressed("toggle_camera"):
		_toggle_camera()
	elif event.is_action_pressed("switch_shoulder"):
		_switch_shoulder()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_interact()


func _interact() -> void:
	if _interaction_cooldown > 0.0:
		return
	_interaction_cooldown = 0.24
	var target := _get_focused_interactable()
	if target:
		target.call("interact", self)
	_update_interaction_prompt()


func _get_focused_interactable() -> Node:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return null
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(
		origin, origin + -camera.global_transform.basis.z * 3.6
	)
	query.collision_mask = collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var node := hit.get("collider") as Node
	while node and node != self:
		if node.has_method("interact") and node.has_method("get_interaction_prompt"):
			return node
		node = node.get_parent()
	return null


func _update_interaction_prompt() -> void:
	var text := ""
	var target := _get_focused_interactable()
	if target:
		text = str(target.call("get_interaction_prompt"))
	for hud in get_tree().get_nodes_in_group("mission_hud"):
		hud.call("set_interaction_prompt", text)


func _on_mobile_look(relative: Vector2) -> void:
	_apply_look(relative * 0.75)


func _apply_look(relative: Vector2) -> void:
	var sensitivity := mouse_sensitivity
	var active_weapon := fps_weapon.call("get_active_weapon") as Node
	if active_weapon and bool(active_weapon.get("is_aiming")):
		sensitivity *= 0.68
	yaw -= relative.x * sensitivity
	pitch = clampf(pitch - relative.y * sensitivity, deg_to_rad(-75.0), deg_to_rad(75.0))
	yaw_pivot.rotation.y = yaw
	pitch_pivot.rotation.x = pitch


func _toggle_camera() -> void:
	camera_mode = 1 - camera_mode
	_update_cameras()


func _switch_shoulder() -> void:
	shoulder_side *= -1.0
	_update_cameras()


func apply_weapon_recoil(pitch_kick: float, yaw_kick: float) -> void:
	pitch = clampf(pitch + pitch_kick, deg_to_rad(-75.0), deg_to_rad(75.0))
	yaw += yaw_kick
	_recoil_restore_pitch += pitch_kick
	_recoil_restore_yaw += yaw_kick
	yaw_pivot.rotation.y = yaw
	pitch_pivot.rotation.x = pitch


func _limit_lean_target(target: float) -> float:
	if is_zero_approx(target):
		return 0.0
	var distance := lean_distance * absf(target)
	var side := -signf(target)
	var origin := yaw_pivot.global_position
	var destination := origin + yaw_pivot.global_transform.basis.x * side * distance
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return target
	var clear_distance := maxf(0.0, origin.distance_to(hit.position) - lean_check_margin)
	return target * clampf(clear_distance / distance, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_interaction_cooldown = maxf(0.0, _interaction_cooldown - delta)
	var pitch_restore := (
		signf(_recoil_restore_pitch) * minf(absf(_recoil_restore_pitch), delta * 0.24)
	)
	var yaw_restore := signf(_recoil_restore_yaw) * minf(absf(_recoil_restore_yaw), delta * 0.08)
	pitch -= pitch_restore
	yaw -= yaw_restore
	_recoil_restore_pitch -= pitch_restore
	_recoil_restore_yaw -= yaw_restore
	yaw_pivot.rotation.y = yaw
	pitch_pivot.rotation.x = pitch
	if Input.is_action_just_pressed("crouch"):
		if is_crouched:
			if _has_clearance_for(standing_height):
				is_crouched = false
		else:
			is_crouched = true

	var lean_target := 0.0
	if Input.is_action_pressed("lean_left"):
		lean_target = 1.0
	elif Input.is_action_pressed("lean_right"):
		lean_target = -1.0
	lean_target = _limit_lean_target(lean_target)
	lean_amount = move_toward(lean_amount, lean_target, delta * 4.0)
	pitch_pivot.position.x = lerpf(
		pitch_pivot.position.x, -lean_amount * lean_distance, delta * 8.0
	)
	pitch_pivot.rotation.z = lerpf(
		pitch_pivot.rotation.z, deg_to_rad(lean_amount * 12.0), delta * 8.0
	)

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var touch_vector := MobileControls.get_move_vector()
	if is_mobile or touch_vector != Vector2.ZERO:
		input_vector = touch_vector
	var camera_basis := yaw_pivot.global_transform.basis
	var direction := (camera_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var is_sprinting := Input.is_action_pressed("sprint") and input_vector.y < 0.0
	var speed := (
		crouch_speed
		if is_crouched
		else (
			sprint_speed
			if is_sprinting
			else slow_walk_speed if Input.is_action_pressed("slow_walk") else walk_speed
		)
	)
	var desired := direction * speed
	var rate := acceleration * (1.4 if desired.length() < 0.01 else 1.0)
	velocity.x = move_toward(velocity.x, desired.x, rate * delta)
	velocity.z = move_toward(velocity.z, desired.z, rate * delta)
	var was_on_floor := is_on_floor()
	if not was_on_floor:
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.05
	_update_stance(delta)
	move_and_slide()
	if not was_on_floor and is_on_floor():
		_landing_bob = 0.035
	_landing_bob = move_toward(_landing_bob, 0.0, delta * 0.18)
	_update_pose(input_vector, delta)
	_interaction_update_time -= delta
	if _interaction_update_time <= 0.0:
		_interaction_update_time = 0.16
		_update_interaction_prompt()


func _has_clearance_for(target_height: float) -> bool:
	var current_shape := collision_shape.shape as CapsuleShape3D
	var probe := CapsuleShape3D.new()
	probe.radius = current_shape.radius
	probe.height = target_height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = (
		global_transform
		* Transform3D(Basis.IDENTITY, Vector3(0.0, target_height * 0.5 + 0.02, 0.0))
	)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _update_stance(delta: float) -> void:
	var capsule := collision_shape.shape as CapsuleShape3D
	var target_height := crouched_height if is_crouched else standing_height
	if (
		not is_crouched
		and capsule.height < standing_height
		and not _has_clearance_for(standing_height)
	):
		is_crouched = true
		target_height = crouched_height
	capsule.height = move_toward(capsule.height, target_height, delta * 4.0)
	collision_shape.position.y = capsule.height * 0.5 + 0.02
	yaw_pivot.position.y = lerpf(yaw_pivot.position.y, capsule.height * 0.82, delta * 8.0)


func _update_cameras() -> void:
	var is_first_person := camera_mode == 0
	camera_fps.current = is_first_person
	camera_tps.current = not is_first_person
	# Keep the two viewmodels in their own render layer; the TPS camera cannot see them.
	camera_fps.cull_mask = 3
	camera_tps.cull_mask = 1
	fps_arms.visible = is_first_person
	fps_weapon.visible = is_first_person
	fps_weapon.call("set_tps_visible", not is_first_person)
	body_visual.visible = not is_first_person
	tps_arm.position.x = 0.85 * shoulder_side


func _pose_body_arm(
	rig: Node3D, glove: Node3D, shoulder: Vector3, weapon: Node3D, marker_name: String
) -> void:
	var marker := weapon.get_node_or_null(marker_name) as Node3D
	if not marker:
		return
	var hand_target := body_visual.to_local(marker.global_position)
	var span := hand_target - shoulder
	var arm_length := maxf(span.length(), 0.01)
	rig.position = shoulder.lerp(hand_target, 0.5)
	rig.rotation = Quaternion(Vector3.DOWN, span.normalized()).get_euler()
	rig.scale = Vector3(1.0, arm_length / 0.72, 1.0)
	glove.position = Vector3(0.0, -0.36, 0.0)


func _update_pose(_input_vector: Vector2, delta: float) -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 0.15
	var capsule := collision_shape.shape as CapsuleShape3D
	var stance_scale := clampf(capsule.height / standing_height, 0.66, 1.0)
	body_visual.scale = Vector3(1.0, stance_scale, 1.0)
	body_visual.position.y = 1.29 * stance_scale
	body_visual.visible = camera_mode == 1
	if moving:
		var move_dir := Vector3(velocity.x, 0.0, velocity.z)
		body_visual.rotation.y = lerp_angle(
			body_visual.rotation.y, atan2(-move_dir.x, -move_dir.z), delta * 9.0
		)
	body_visual.rotation.z = lerpf(
		body_visual.rotation.z, deg_to_rad(lean_amount * 8.0), delta * 7.0
	)
	var sprinting := Input.is_action_pressed("sprint")
	var gait := float(Time.get_ticks_msec()) * (0.007 if sprinting else 0.0045)
	var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / sprint_speed, 0.0, 1.0)
	var bob_strength := camera_motion_scale * speed_ratio * (1.6 if sprinting else 1.0)
	var target_bob := sin(gait * 2.0) * 0.018 * bob_strength + _landing_bob
	pitch_pivot.position.y = move_toward(pitch_pivot.position.y, target_bob, delta * 2.5)
	var swing := sin(gait) * (0.52 if moving else 0.0)
	var holding_weapon := camera_mode == 1
	if holding_weapon:
		var tps_weapon := fps_weapon.call("get_active_tps_weapon") as Node3D
		if tps_weapon:
			_pose_body_arm(
				left_arm, left_body_glove, _left_shoulder_home, tps_weapon, "LeftHandGrip"
			)
			_pose_body_arm(
				right_arm, right_body_glove, _right_shoulder_home, tps_weapon, "RightHandGrip"
			)
	else:
		left_arm.position = _left_shoulder_home
		right_arm.position = _right_shoulder_home
		left_arm.scale = Vector3.ONE
		right_arm.scale = Vector3.ONE
		left_body_glove.position = _left_glove_home
		right_body_glove.position = _right_glove_home
		left_arm.rotation = Vector3(swing, 0.0, 0.0)
		right_arm.rotation = Vector3(-swing, 0.0, 0.0)
	left_leg.rotation.x = -swing * (0.7 if not is_crouched else 0.3)
	right_leg.rotation.x = swing * (0.7 if not is_crouched else 0.3)
