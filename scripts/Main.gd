extends Node3D

var bus: CharacterBody3D
var camera: Camera3D

var drive_speed: float = 0.0
var max_speed: float = 35.0
var acceleration: float = 12.0
var steering_speed: float = 1.5

func _ready():
    setup_controls()
    create_world()
    create_bus()
    create_camera()

func setup_controls():
    add_key("accelerate", KEY_W)
    add_key("accelerate", KEY_UP)
    add_key("reverse", KEY_S)
    add_key("reverse", KEY_DOWN)
    add_key("left", KEY_A)
    add_key("left", KEY_LEFT)
    add_key("right", KEY_D)
    add_key("right", KEY_RIGHT)
    add_key("brake", KEY_SPACE)

func add_key(action_name: String, keycode: Key):
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)

    var event = InputEventKey.new()
    event.physical_keycode = keycode

    if not InputMap.action_has_event(action_name, event):
        InputMap.action_add_event(action_name, event)

func create_world():
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, -30, 0)
    sun.light_energy = 1.5
    sun.shadow_enabled = true
    add_child(sun)

    var environment = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.7
    environment.environment = env
    add_child(environment)

    make_box(self, "Ground",
        Vector3(0, -0.4, 0),
        Vector3(100, 0.5, 150),
        Color(0.12, 0.38, 0.16))

    make_box(self, "Highway",
        Vector3(0, 0, 0),
        Vector3(12, 0.1, 150),
        Color(0.12, 0.12, 0.13))

    for i in range(15):
        make_box(self, "RoadLine" + str(i),
            Vector3(0, 0.07, -70 + i * 10),
            Vector3(0.18, 0.03, 4),
            Color(1, 1, 0.85))

    make_box(self, "LeftRoadEdge",
        Vector3(-5.8, 0.08, 0),
        Vector3(0.12, 0.04, 150),
        Color.WHITE)

    make_box(self, "RightRoadEdge",
        Vector3(5.8, 0.08, 0),
        Vector3(0.12, 0.04, 150),
        Color.WHITE)

func create_bus():
    bus = CharacterBody3D.new()
    bus.name = "MH_Bus"
    add_child(bus)

    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()
    shape.size = Vector3(2.6, 3.0, 7.5)
    collision.shape = shape
    collision.position.y = 1.8
    bus.add_child(collision)

    make_box(bus, "BusBody",
        Vector3(0, 1.8, 0),
        Vector3(2.8, 3.5, 8),
        Color(0.85, 0.08, 0.06))

    make_box(bus, "FrontWindshield",
        Vector3(0, 2.85, -3.96),
        Vector3(2.35, 1.15, 0.06),
        Color(0.08, 0.25, 0.38))

    make_box(bus, "RearWindow",
        Vector3(0, 2.8, 3.96),
        Vector3(2.35, 1.1, 0.06),
        Color(0.08, 0.25, 0.38))

    for side in [-1.0, 1.0]:
        make_box(bus, "SideWindow",
            Vector3(side * 1.42, 2.8, 0),
            Vector3(0.06, 1.1, 5.8),
            Color(0.08, 0.25, 0.38))

    make_box(bus, "FrontBumper",
        Vector3(0, 0.45, -4.08),
        Vector3(2.8, 0.5, 0.3),
        Color(0.08, 0.08, 0.08))

    make_box(bus, "RearBumper",
        Vector3(0, 0.45, 4.08),
        Vector3(2.8, 0.5, 0.3),
        Color(0.08, 0.08, 0.08))

    for side in [-1.0, 1.0]:
        for z in [-2.5, 2.5]:
            var wheel = MeshInstance3D.new()
            wheel.name = "BusWheel"
            var mesh = CylinderMesh.new()
            mesh.top_radius = 0.55
            mesh.bottom_radius = 0.55
            mesh.height = 0.35
            wheel.mesh = mesh
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(side * 1.48, 0.65, z)

            var material = StandardMaterial3D.new()
            material.albedo_color = Color(0.035, 0.035, 0.035)
            wheel.material_override = material
            bus.add_child(wheel)

    for side in [-1.0, 1.0]:
        make_box(bus, "Headlight",
            Vector3(side * 0.95, 0.85, -4.12),
            Vector3(0.55, 0.3, 0.08),
            Color(1.0, 0.95, 0.65))

func create_camera():
    camera = Camera3D.new()
    camera.name = "ThirdPersonCamera"
    camera.position = Vector3(0, 8, 14)
    camera.current = true
    add_child(camera)
    camera.look_at(bus.global_position + Vector3(0, 1.5, 0))

func _physics_process(delta):
    if bus == null:
        return

    var throttle = Input.get_action_strength("accelerate")
    var reverse = Input.get_action_strength("reverse")
    var steering = (
        Input.get_action_strength("right")
        - Input.get_action_strength("left")
    )

    if Input.is_action_pressed("brake"):
        drive_speed = move_toward(drive_speed, 0.0, acceleration * 2.0 * delta)
    elif throttle > 0:
        drive_speed = move_toward(drive_speed, max_speed, acceleration * delta)
    elif reverse > 0:
        drive_speed = move_toward(drive_speed, -12.0, acceleration * delta)
    else:
        drive_speed = move_toward(drive_speed, 0.0, acceleration * 0.4 * delta)

    if abs(drive_speed) > 0.2:
        var direction_factor = 1.0 if drive_speed > 0 else -1.0
        bus.rotate_y(
            steering * steering_speed * direction_factor * delta
        )

    var forward_direction = -bus.global_basis.z
    bus.velocity.x = forward_direction.x * drive_speed
    bus.velocity.z = forward_direction.z * drive_speed
    bus.velocity.y = 0.0
    bus.move_and_slide()

func _process(delta):
    if camera != null and bus != null:
        var target = bus.global_position + Vector3(0, 8, 14)
        camera.global_position = camera.global_position.lerp(target, 3.0 * delta)
        camera.look_at(bus.global_position + Vector3(0, 1.5, 0))

func make_box(parent: Node3D, object_name: String,
        position: Vector3, dimensions: Vector3, color: Color):

    var mesh_instance = MeshInstance3D.new()
    mesh_instance.name = object_name

    var mesh = BoxMesh.new()
    mesh.size = dimensions
    mesh_instance.mesh = mesh

    var material = StandardMaterial3D.new()
    material.albedo_color = color
    mesh_instance.material_override = material

    mesh_instance.position = position
    parent.add_child(mesh_instance)
