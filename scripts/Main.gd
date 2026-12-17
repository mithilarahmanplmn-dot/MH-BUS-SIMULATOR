extends Node3D

func _ready():
	create_world()
	create_bus()

func create_world():
	# Sun light
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.2
	add_child(light)

	# Camera
	var camera = Camera3D.new()
	camera.position = Vector3(0, 9, 15)
	camera.look_at(Vector3(0, 0, 0))
	camera.current = true
	add_child(camera)

	# Green ground
	make_box(
		"Ground",
		Vector3(0, -0.3, 0),
		Vector3(100, 0.5, 100),
		Color(0.2, 0.45, 0.2)
	)

	# Highway
	make_box(
		"Highway",
		Vector3(0, 0, 0),
		Vector3(12, 0.1, 100),
		Color(0.15, 0.15, 0.15)
	)

	# Road markings
	for i in range(10):
		make_box(
			"RoadLine" + str(i),
			Vector3(0, 0.07, -45 + i * 10),
			Vector3(0.18, 0.03, 4),
			Color.WHITE
		)

func create_bus():
	# Bus body
	make_box(
		"BusBody",
		Vector3(0, 1.8, 0),
		Vector3(2.8, 3.5, 8),
		Color(0.85, 0.12, 0.08)
	)

	# Bus windows
	make_box(
		"BusWindow",
		Vector3(0, 2.8, -0.1),
		Vector3(2.85, 1.1, 5),
		Color(0.1, 0.3, 0.45)
	)

	# Front bumper
	make_box(
		"FrontBumper",
		Vector3(0, 0.45, -4),
		Vector3(2.8, 0.5, 0.3),
		Color.BLACK
	)

func make_box(object_name, position, dimensions, color):
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.name = object_name

	var mesh = BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material

	mesh_instance.position = position
	add_child(mesh_instance)
