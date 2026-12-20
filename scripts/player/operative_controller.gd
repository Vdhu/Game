extends CharacterBody3D

const MobileControls = preload("res://scripts/ui/mobile_controls.gd")

@export var walk_speed := 3.2
@export var sprint_speed := 5.8
@export var crouch_speed := 1.7
@export var acceleration := 18.0
@export var mouse_sensitivity := 0.0025
@export var is_mobile := false

var camera_mode := 0
var shoulder_side := 1.0
var is_crouched := false
var lean_amount := 0.0
var pitch := 0.0
var yaw := 0.0
var standing_height := 2.2
var crouched_height := 1.45

@onready var yaw_pivot: Node3D = $YawPivot
@onready var pitch_pivot: Node3D = $YawPivot/PitchPivot
@onready var camera_fps: Camera3D = $YawPivot/PitchPivot/FPSCamera
@onready var camera_tps: Camera3D = $YawPivot/PitchPivot/TPSArm/TPSCamera
@onready var fps_arms: Node3D = $YawPivot/PitchPivot/FPSCamera/FPSArms
@onready var fps_weapon: Node3D = $YawPivot/PitchPivot/FPSCamera/RifleViewModel
@onready var tps_arm: SpringArm3D = $YawPivot/PitchPivot/TPSArm
@onready var body_visual: Node3D = $BodyVisual
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var left_arm: Node3D = $BodyVisual/LeftArmRig
@onready var right_arm: Node3D = $BodyVisual/RightArmRig
@onready var left_leg: Node3D = $BodyVisual/LeftLegRig
@onready var right_leg: Node3D = $BodyVisual/RightLegRig


func _ready() -> void:
	add_to_group("player")
	is_mobile = is_mobile or OS.has_feature("android") or OS.has_feature("ios")
	if not is_mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	tps_arm.add_excluded_object(get_rid())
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
			if not node.look_dragged.is_connected(look_handler):
				node.look_dragged.connect(look_handler)
			if not node.camera_toggle_requested.is_connected(camera_handler):
				node.camera_toggle_requested.connect(camera_handler)
			if not node.shoulder_swap_requested.is_connected(shoulder_handler):
				node.shoulder_swap_requested.connect(shoulder_handler)
			if not node.look_dragged.is_connected(Callable(self, "_on_mobile_look")):
				node.look_dragged.connect(Callable(self, "_on_mobile_look"))
			return


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not is_mobile:
		_apply_look(event.relative)
	elif event.is_action_pressed("toggle_camera"):
		_toggle_camera()
	elif event.is_action_pressed("switch_shoulder"):
		_switch_shoulder()


func _on_mobile_look(relative: Vector2) -> void:
	_apply_look(relative * 0.75)


func _apply_look(relative: Vector2) -> void:
	yaw -= relative.x * mouse_sensitivity
	pitch = clampf(pitch - relative.y * mouse_sensitivity, deg_to_rad(-75.0), deg_to_rad(75.0))
	yaw_pivot.rotation.y = yaw
	pitch_pivot.rotation.x = pitch


func _toggle_camera() -> void:
	camera_mode = 1 - camera_mode
	_update_cameras()


func _switch_shoulder() -> void:
	shoulder_side *= -1.0
	_update_cameras()


func _physics_process(delta: float) -> void:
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
	lean_amount = move_toward(lean_amount, lean_target, delta * 4.0)
	pitch_pivot.rotation.z = lerpf(
		pitch_pivot.rotation.z, deg_to_rad(lean_amount * 12.0), delta * 8.0
	)

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var touch_vector := MobileControls.get_move_vector()
	if is_mobile or touch_vector != Vector2.ZERO:
		input_vector = touch_vector
	var camera_basis := yaw_pivot.global_transform.basis
	var direction := (camera_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var speed := (
		crouch_speed
		if is_crouched
		else (
			sprint_speed
			if Input.is_action_pressed("sprint") and input_vector.y < 0.0
			else walk_speed
		)
	)
	var desired := direction * speed
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.05
	_update_stance(delta)
	move_and_slide()
	_update_pose(input_vector, delta)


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
	camera_fps.current = camera_mode == 0
	camera_tps.current = camera_mode == 1
	fps_arms.visible = camera_mode == 0
	fps_weapon.visible = camera_mode == 0
	tps_arm.position.x = 0.85 * shoulder_side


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
	var gait := (
		float(Time.get_ticks_msec()) * (0.007 if Input.is_action_pressed("sprint") else 0.0045)
	)
	var swing := sin(gait) * (0.52 if moving else 0.0)
	left_arm.rotation.x = swing
	right_arm.rotation.x = -swing
	left_leg.rotation.x = -swing * (0.7 if not is_crouched else 0.3)
	right_leg.rotation.x = swing * (0.7 if not is_crouched else 0.3)
	left_arm.rotation.z = lerpf(left_arm.rotation.z, 0.0, delta * 6.0)
	right_arm.rotation.z = lerpf(right_arm.rotation.z, 0.0, delta * 6.0)
