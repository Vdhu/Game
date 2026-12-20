extends Node3D


func _ready() -> void:
	_build_range()


func _build_range() -> void:
	var concrete := _material(Color(0.22, 0.25, 0.26), 0.92)
	var floor_mat := _material(Color(0.13, 0.15, 0.16), 0.88)
	var hazard := _material(Color(0.72, 0.43, 0.08), 0.75)
	_add_box("Floor", Vector3(0, -0.15, 0), Vector3(24, 0.3, 30), floor_mat)
	_add_box("Ceiling", Vector3(0, 4.2, 0), Vector3(24, 0.25, 30), concrete)
	_add_box("West perimeter", Vector3(-12, 2, 0), Vector3(0.3, 4, 30), concrete)
	_add_box("East perimeter", Vector3(12, 2, 0), Vector3(0.3, 4, 30), concrete)
	_add_box("North perimeter", Vector3(0, 2, -15), Vector3(24, 4, 0.3), concrete)
	_add_box("South west", Vector3(-7, 2, 15), Vector3(10, 4, 0.3), concrete)
	_add_box("South east", Vector3(7, 2, 15), Vector3(10, 4, 0.3), concrete)
	# Partition walls leave a 2.2 m wide opening; the header starts above 2.6 m.
	_add_box("Partition left", Vector3(-4.3, 1.8, -1.5), Vector3(6.4, 3.6, 0.3), concrete)
	_add_box("Partition right", Vector3(4.3, 1.8, -1.5), Vector3(6.4, 3.6, 0.3), concrete)
	_add_box("Door header", Vector3(0, 3.1, -1.5), Vector3(2.2, 1.0, 0.3), concrete)
	_add_box("Interior west", Vector3(-4.0, 1.8, 6.0), Vector3(0.3, 3.6, 7.0), concrete)
	_add_box("Interior east", Vector3(4.0, 1.8, 6.0), Vector3(0.3, 3.6, 7.0), concrete)
	_add_box("Training barrier", Vector3(0, 0.55, -8.0), Vector3(5.0, 1.1, 0.35), hazard)
	_add_box("Cover block A", Vector3(-7.0, 0.6, 5.0), Vector3(2.0, 1.2, 1.0), concrete)
	_add_box("Cover block B", Vector3(7.0, 0.6, -7.0), Vector3(2.0, 1.2, 1.0), concrete)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.34, 0.4, 0.47)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	for position in [Vector3(-6, 3.65, -8), Vector3(6, 3.65, 1), Vector3(-6, 3.65, 10)]:
		var lamp := OmniLight3D.new()
		lamp.position = position
		lamp.light_color = Color(0.78, 0.86, 1.0)
		lamp.light_energy = 1.7
		lamp.omni_range = 9.0
		lamp.shadow_enabled = false
		add_child(lamp)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	return result


func _add_box(label: String, pos: Vector3, dimensions: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
