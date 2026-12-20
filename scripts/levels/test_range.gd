extends Node3D

const WALL_MATERIAL := preload("res://resources/materials/wall_concrete.tres")
const FLOOR_MATERIAL := preload("res://resources/materials/floor_tile.tres")
const METAL_MATERIAL := preload("res://resources/materials/dark_metal.tres")
const CABINET_SCENE := preload("res://scenes/props/metal_cabinet.tscn")
const DESK_SCENE := preload("res://scenes/props/operations_desk.tscn")
const CRATE_SCENE := preload("res://scenes/props/supply_crate.tscn")
const DOOR_SCENE := preload("res://scenes/props/steel_door.tscn")
const SANDBAG_SCENE := preload("res://scenes/props/sandbag_barricade.tscn")
const MISSION_NPC_SCENE := preload("res://scenes/actors/mission_npc.tscn")
const MISSION_EVIDENCE_SCENE := preload("res://scenes/props/mission_evidence.tscn")
const MISSION_HUD_SCENE := preload("res://scenes/ui/mission_hud.tscn")
const MISSION_DIRECTOR_SCRIPT := preload("res://scripts/missions/mission_director.gd")

var _piece_index := 0


func _ready() -> void:
	_build_environment()
	_build_shell()
	_build_rooms()
	_place_props()
	_add_wear_and_wayfinding()
	_build_lighting()
	_build_residential_furniture()
	_build_mission_actors()
	_build_mission_systems()


func _build_shell() -> void:
	var ceiling_material := _solid_material(Color(0.075, 0.085, 0.082), 0.94)
	var trim_material := _solid_material(Color(0.16, 0.18, 0.17), 0.86)
	_add_box("Floor slab", Vector3(0, -0.16, 0), Vector3(24, 0.32, 30), FLOOR_MATERIAL)
	_add_box("Ceiling slab", Vector3(0, 4.12, 0), Vector3(24, 0.24, 30), ceiling_material)
	_add_box("Perimeter west", Vector3(-12, 2, 0), Vector3(0.3, 4, 30), WALL_MATERIAL)
	_add_box("Perimeter east", Vector3(12, 2, 0), Vector3(0.3, 4, 30), WALL_MATERIAL)
	_add_box("Perimeter north", Vector3(0, 2, -15), Vector3(24, 4, 0.3), WALL_MATERIAL)
	_add_box("Entry wall west", Vector3(-7, 2, 15), Vector3(10, 4, 0.3), WALL_MATERIAL)
	_add_box("Entry wall east", Vector3(7, 2, 15), Vector3(10, 4, 0.3), WALL_MATERIAL)
	_add_box("Entry lintel", Vector3(0, 3.45, 15), Vector3(4, 1.1, 0.3), WALL_MATERIAL)
	# Dark lower wall banding protects the wall surface and visually breaks up the long corridor.
	for x in [-11.78, 11.78]:
		_add_box("Wall kick plate", Vector3(x, 0.28, 0), Vector3(0.045, 0.56, 29.5), trim_material)
	_add_box(
		"North kick plate", Vector3(0, 0.28, -14.78), Vector3(23.5, 0.56, 0.045), trim_material
	)


func _build_rooms() -> void:
	# Main corridor partition; the 2.2 m opening is framed and fitted with a partially open steel leaf.
	_add_box(
		"Central partition west", Vector3(-4.3, 1.8, -1.5), Vector3(6.4, 3.6, 0.3), WALL_MATERIAL
	)
	_add_box(
		"Central partition east", Vector3(4.3, 1.8, -1.5), Vector3(6.4, 3.6, 0.3), WALL_MATERIAL
	)
	_add_box(
		"Central partition lintel", Vector3(0, 3.1, -1.5), Vector3(2.2, 1.0, 0.3), WALL_MATERIAL
	)
	var central_door := DOOR_SCENE.instantiate() as Node3D
	central_door.name = "Partially open security door"
	central_door.position = Vector3(0, 0, -1.5)
	add_child(central_door)

	# Short cross-walls define two side rooms; each leaves a full 2.2 m passage.
	_add_side_room_divider(-8.0, -7.0, "West")
	_add_side_room_divider(8.0, -7.0, "East")
	# The short interior walls make a narrow, readable approach corridor around the entry.
	_add_box("Approach wall west", Vector3(-4, 1.8, 6), Vector3(0.3, 3.6, 7), WALL_MATERIAL)
	_add_box("Approach wall east", Vector3(4, 1.8, 6), Vector3(0.3, 3.6, 7), WALL_MATERIAL)


func _add_side_room_divider(center_x: float, z: float, label: String) -> void:
	var left_center := center_x - 2.75
	var right_center := center_x + 2.75
	_add_box(
		"%s room divider left" % label,
		Vector3(left_center, 1.8, z),
		Vector3(3.3, 3.6, 0.28),
		WALL_MATERIAL
	)
	_add_box(
		"%s room divider right" % label,
		Vector3(right_center, 1.8, z),
		Vector3(3.3, 3.6, 0.28),
		WALL_MATERIAL
	)
	_add_box(
		"%s room divider header" % label,
		Vector3(center_x, 3.08, z),
		Vector3(2.2, 1.04, 0.28),
		WALL_MATERIAL
	)
	var door := DOOR_SCENE.instantiate() as Node3D
	door.name = "%s room door" % label
	door.position = Vector3(center_x, 0, z)
	add_child(door)


func _place_props() -> void:
	_add_prop(CABINET_SCENE, "West storage cabinet", Vector3(-9.6, 0, -11.6), -PI * 0.5)
	_add_prop(CABINET_SCENE, "East storage cabinet", Vector3(9.6, 0, -11.6), PI * 0.5)
	_add_prop(DESK_SCENE, "Abandoned operations desk", Vector3(-8.0, 0, 2.2), 0.0)
	_add_prop(DESK_SCENE, "East room workbench", Vector3(8.2, 0, 2.0), PI)
	_add_prop(CRATE_SCENE, "West supply crate", Vector3(-6.2, 0, -4.2), 0.0)
	_add_prop(CRATE_SCENE, "West stacked supply crate", Vector3(-6.2, 0.72, -4.2), 0.0)
	_add_prop(CRATE_SCENE, "East supply crate", Vector3(6.4, 0, -9.2), PI * 0.5)
	_add_prop(CABINET_SCENE, "South equipment locker", Vector3(9.4, 0, 8.0), PI * 0.5)
	# Cloth-filled, collision-backed cover sits beyond the approach lane.
	_add_prop(SANDBAG_SCENE, "West sandbag position", Vector3(-1.55, 0, -9.7), 0.0)
	_add_prop(SANDBAG_SCENE, "East sandbag position", Vector3(2.45, 0, -12.5), 0.0)
	_add_cover_block(Vector3(8.4, 0.48, -3.7), Vector3(2.5, 0.96, 0.72))


func _add_prop(scene: PackedScene, node_name: String, position: Vector3, yaw: float) -> void:
	var prop := scene.instantiate() as Node3D
	prop.name = node_name
	prop.position = position
	prop.rotation.y = yaw
	add_child(prop)


func _add_cover_block(position: Vector3, dimensions: Vector3) -> void:
	_add_box("Concrete cover", position, dimensions, WALL_MATERIAL)
	var stripe := _solid_material(Color(0.52, 0.32, 0.12), 0.78)
	_add_box(
		"Cover marking",
		position + Vector3(0, dimensions.y * 0.5 + 0.01, 0),
		Vector3(dimensions.x, 0.035, dimensions.z),
		stripe,
		false
	)


func _add_wear_and_wayfinding() -> void:
	var panel_material := _solid_material(Color(0.075, 0.09, 0.085), 0.72)
	var ochre_material := _solid_material(Color(0.58, 0.34, 0.10), 0.79)
	# Electrical boxes, cable trays and service panels provide scale cues in the long halls.
	_add_box(
		"West electrical cabinet",
		Vector3(-11.76, 1.7, -3.5),
		Vector3(0.08, 0.82, 0.72),
		METAL_MATERIAL,
		false
	)
	_add_box(
		"East electrical cabinet",
		Vector3(11.76, 1.7, 2.0),
		Vector3(0.08, 0.82, 0.72),
		METAL_MATERIAL,
		false
	)
	_add_box(
		"Fuse panel west",
		Vector3(-11.69, 1.7, -3.5),
		Vector3(0.04, 0.42, 0.36),
		panel_material,
		false
	)
	_add_box(
		"Fuse panel east",
		Vector3(11.69, 1.7, 2.0),
		Vector3(0.04, 0.42, 0.36),
		panel_material,
		false
	)
	_add_box(
		"Caution stripe west",
		Vector3(-11.70, 0.78, 4.0),
		Vector3(0.045, 0.08, 1.0),
		ochre_material,
		false
	)
	_add_box(
		"Caution stripe east",
		Vector3(11.70, 0.78, -5.0),
		Vector3(0.045, 0.08, 1.0),
		ochre_material,
		false
	)
	_add_wall_label("SECTOR B / 03", Vector3(0, 3.25, -1.31), 0.004, Vector3(0, PI, 0))
	_add_wall_label(
		"AUTHORIZED ACCESS", Vector3(-11.70, 2.42, -3.5), 0.003, Vector3(0, -PI * 0.5, 0)
	)
	_add_wall_label("EXIT 02", Vector3(0, 3.18, 14.78), 0.004)
	_add_pipe(Vector3(-10.8, 3.75, 0), 25.0, true)
	_add_pipe(Vector3(10.8, 3.75, 0), 25.0, true)
	_add_pipe(Vector3(0, 3.78, -10), 20.0, false)
	# A few broken plaster chunks, all static and collision-backed, sit off the route.
	_add_box("Rubble 01", Vector3(-10.7, 0.12, 11.0), Vector3(0.55, 0.24, 0.42), WALL_MATERIAL)
	_add_box("Rubble 02", Vector3(-10.2, 0.2, 10.7), Vector3(0.42, 0.4, 0.35), WALL_MATERIAL)
	_add_box("Rubble 03", Vector3(-9.85, 0.08, 11.2), Vector3(0.68, 0.16, 0.52), WALL_MATERIAL)
	_add_box("Rubble 04", Vector3(10.4, 0.13, -3.4), Vector3(0.7, 0.26, 0.5), WALL_MATERIAL)


func _add_wall_label(
	text: String, position: Vector3, pixel_size: float, rotation: Vector3 = Vector3.ZERO
) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = position
	label.rotation = rotation
	label.pixel_size = pixel_size
	label.font_size = 44
	label.modulate = Color(0.83, 0.73, 0.53)
	label.outline_size = 5
	label.outline_modulate = Color(0.035, 0.045, 0.04)
	label.shaded = false
	add_child(label)


func _add_pipe(position: Vector3, length: float, along_z: bool) -> void:
	var pipe := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.045
	cylinder.bottom_radius = 0.045
	cylinder.height = length
	cylinder.radial_segments = 8
	pipe.mesh = cylinder
	pipe.material_override = METAL_MATERIAL
	pipe.position = position
	if along_z:
		pipe.rotation.x = PI * 0.5
	else:
		pipe.rotation.z = PI * 0.5
	add_child(pipe)


func _build_residential_furniture() -> void:
	var wood := _solid_material(Color(0.22, 0.17, 0.11), 0.84)
	var upholstery := _solid_material(Color(0.16, 0.19, 0.17), 0.94)
	var ceramic := _solid_material(Color(0.62, 0.58, 0.49), 0.68)
	# Kitchen/dining room furniture in the west apartment.
	_add_box("Kitchen worktop", Vector3(-9.0, 0.91, -12.4), Vector3(3.0, 0.12, 0.7), ceramic)
	_add_box("Kitchen cabinets", Vector3(-9.0, 0.43, -12.4), Vector3(2.9, 0.82, 0.66), wood)
	_add_box("Dining table", Vector3(-7.8, 0.78, -9.25), Vector3(1.45, 0.12, 0.88), wood)
	for x in [-8.35, -7.25]:
		_add_box(
			"Dining chair seat", Vector3(x, 0.47, -9.25), Vector3(0.38, 0.08, 0.38), upholstery
		)
		_add_box(
			"Dining chair back", Vector3(x, 0.82, -9.48), Vector3(0.38, 0.68, 0.08), upholstery
		)
	# Living room dressing. All cover props are static collision bodies and stay off the doorway lane.
	_add_box("Living room sofa", Vector3(9.4, 0.48, -12.9), Vector3(2.4, 0.82, 0.82), upholstery)
	_add_box("Sofa back", Vector3(9.4, 0.96, -13.24), Vector3(2.4, 0.65, 0.2), upholstery)
	_add_box("Coffee table", Vector3(8.0, 0.42, -11.5), Vector3(1.2, 0.12, 0.72), wood)
	_add_box("Bedroom bed base", Vector3(-8.8, 0.33, 11.4), Vector3(2.0, 0.62, 1.35), wood)
	_add_box("Bedroom mattress", Vector3(-8.8, 0.69, 11.4), Vector3(1.94, 0.16, 1.3), upholstery)
	_add_box("Bathroom vanity", Vector3(8.4, 0.48, 11.5), Vector3(1.55, 0.92, 0.62), ceramic)
	_add_box("Bathroom sink", Vector3(8.4, 0.99, 11.5), Vector3(0.65, 0.12, 0.48), ceramic)


func _build_mission_actors() -> void:
	var suspect := MISSION_NPC_SCENE.instantiate() as CharacterBody3D
	suspect.name = "Armed suspect"
	suspect.set("role", "suspect")
	suspect.set("display_name", "Suspect 01")
	suspect.position = Vector3(-8.6, 0, -10.4)
	suspect.rotation.y = PI * 0.5
	add_child(suspect)

	var civilian := MISSION_NPC_SCENE.instantiate() as CharacterBody3D
	civilian.name = "Trapped civilian"
	civilian.set("role", "civilian")
	civilian.set("display_name", "Resident")
	civilian.position = Vector3(8.5, 0, -9.8)
	civilian.rotation.y = -PI * 0.5
	add_child(civilian)

	var evidence := MISSION_EVIDENCE_SCENE.instantiate() as StaticBody3D
	evidence.name = "Encrypted phone evidence"
	evidence.position = Vector3(8.2, 0.98, 2.0)
	add_child(evidence)

	_add_wall_label("LAST CALL / UNIT 4C", Vector3(0, 3.25, -1.30), 0.004, Vector3(0, PI, 0))
	_add_wall_label("STAIR B", Vector3(-11.70, 2.42, -3.5), 0.003, Vector3(0, -PI * 0.5, 0))
	_add_wall_label("FIRE EXIT", Vector3(0, 3.18, 14.78), 0.004)


func _build_mission_systems() -> void:
	var director := Node.new()
	director.name = "MissionDirector"
	director.set_script(MISSION_DIRECTOR_SCRIPT)
	add_child(director)
	add_child(MISSION_HUD_SCENE.instantiate())


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.028, 0.036, 0.034)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.46, 0.39)
	environment.ambient_light_energy = 0.56
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 0.82
	world.environment = environment
	add_child(world)


func _build_lighting() -> void:
	var fixture_material := StandardMaterial3D.new()
	fixture_material.albedo_color = Color(0.62, 0.67, 0.58)
	fixture_material.emission_enabled = true
	fixture_material.emission = Color(0.68, 0.78, 0.63)
	fixture_material.emission_energy_multiplier = 1.2
	var fixture_positions := [
		Vector3(-6, 3.82, 7), Vector3(6, 3.82, 0), Vector3(-6, 3.82, -8), Vector3(6, 3.82, -13)
	]
	for index in range(fixture_positions.size()):
		var position: Vector3 = fixture_positions[index]
		var fixture := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.25, 0.045, 0.2)
		fixture.mesh = mesh
		fixture.material_override = fixture_material
		fixture.position = position
		add_child(fixture)
		var lamp := SpotLight3D.new()
		lamp.position = position + Vector3(0, -0.18, 0)
		lamp.rotation.x = -PI * 0.5
		lamp.light_color = Color(0.82, 0.91, 0.72)
		lamp.light_energy = 1.6
		lamp.spot_range = 8.5
		lamp.spot_angle = 68.0
		lamp.shadow_enabled = index == 1
		add_child(lamp)


func _solid_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _add_box(
	label: String,
	position: Vector3,
	dimensions: Vector3,
	material: Material,
	collidable: bool = true
) -> void:
	_piece_index += 1
	var body: Node3D = StaticBody3D.new() if collidable else Node3D.new()
	body.name = "%s_%d" % [label, _piece_index]
	body.position = position
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	if collidable:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collision.shape = shape
		body.add_child(collision)
	add_child(body)
