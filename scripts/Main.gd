extends Node3D

var bus: CharacterBody3D
var camera: Camera3D
var third_person_camera: Camera3D
var cockpit_camera: Camera3D
var passenger_camera: Camera3D
var reverse_camera: Camera3D
var camera_button: Button

# Work 15: Reclining passenger seats
var seat_backrest_pivots: Array[Node3D] = []
var seat_legrest_pivots: Array[Node3D] = []
var selected_seat_index: int = 0
var seat_controls_panel: Control
var seat_status_label: Label

const CAMERA_THIRD_PERSON = 0
const CAMERA_COCKPIT = 1
const CAMERA_PASSENGER = 2
const CAMERA_REVERSE = 3

var camera_mode: int = CAMERA_THIRD_PERSON
var last_camera_mode: int = CAMERA_THIRD_PERSON
var reverse_active: bool = false

var drive_speed: float = 0.0
var max_speed: float = 55.56
var acceleration: float = 3.333
var brake_deceleration: float = 12.0

# Work 17: 10-speed gearbox and engine RPM
var current_gear: int = 1
var automatic_gearbox: bool = true
var engine_rpm: float = 800.0
var gear_controls_panel: PanelContainer
var gear_status_label: Label
var rpm_status_label: Label
var gear_mode_button: Button

# Work 18: World Country Selection
var countries: Array = []
var selected_country: Dictionary = {}
var country_search: LineEdit
var country_list_container: VBoxContainer

var gear_speed_limits: Array[float] = [
    0.0,
    8.33, 13.89, 19.44, 25.0, 30.56,
    36.11, 41.67, 47.22, 52.78, 55.56
]
var steering_speed: float = 1.5

var driving_enabled: bool = false
var menu_root: Control
var menu_stack: VBoxContainer
var menu_status: Label

func _ready():
    setup_controls()
    create_world()
    create_bus()
    create_bus_interior()
    create_camera()
    create_main_menu()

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

    # Main body
    make_box(bus, "BusBody",
        Vector3(0, 1.8, 0),
        Vector3(2.8, 3.5, 8),
        Color(0.82, 0.06, 0.045))

    # Front and rear glass
    make_box(bus, "FrontWindshield",
        Vector3(0, 2.85, -3.96),
        Vector3(2.35, 1.15, 0.06),
        Color(0.025, 0.12, 0.19))

    make_box(bus, "RearWindow",
        Vector3(0, 2.8, 3.96),
        Vector3(2.35, 1.1, 0.06),
        Color(0.025, 0.12, 0.19))

    # Side windows and window pillars
    for side in [-1.0, 1.0]:
        for z in [-2.35, -0.85, 0.65, 2.15]:
            make_box(bus, "SideWindow",
                Vector3(side * 1.415, 2.8, z),
                Vector3(0.055, 1.05, 1.35),
                Color(0.025, 0.13, 0.20))

        for z in [-3.05, -1.6, -0.1, 1.4, 3.0]:
            make_box(bus, "WindowPillar",
                Vector3(side * 1.44, 2.8, z),
                Vector3(0.08, 1.25, 0.10),
                Color(0.72, 0.035, 0.025))

    # Premium side stripes
    for side in [-1.0, 1.0]:
        make_box(bus, "GoldenSideStripe",
            Vector3(side * 1.415, 1.72, 0),
            Vector3(0.035, 0.12, 7.65),
            Color(1.0, 0.72, 0.12))

        make_box(bus, "LowerSideStripe",
            Vector3(side * 1.415, 1.45, 0),
            Vector3(0.035, 0.055, 7.65),
            Color(0.95, 0.95, 0.95))

    # Front grille
    make_box(bus, "FrontGrille",
        Vector3(0, 1.05, -4.035),
        Vector3(1.25, 0.48, 0.07),
        Color(0.035, 0.045, 0.055))

    for i in range(7):
        make_box(bus, "GrilleSlat",
            Vector3(-0.52 + i * 0.173, 1.05, -4.08),
            Vector3(0.035, 0.38, 0.025),
            Color(0.55, 0.58, 0.62))

    # Bumpers
    make_box(bus, "FrontBumper",
        Vector3(0, 0.45, -4.08),
        Vector3(2.8, 0.5, 0.3),
        Color(0.055, 0.06, 0.07))

    make_box(bus, "RearBumper",
        Vector3(0, 0.45, 4.08),
        Vector3(2.8, 0.5, 0.3),
        Color(0.055, 0.06, 0.07))

    # Headlights and indicators
    for side in [-1.0, 1.0]:
        make_box(bus, "Headlight",
            Vector3(side * 0.98, 0.92, -4.12),
            Vector3(0.58, 0.34, 0.09),
            Color(1.0, 0.94, 0.68))

        make_box(bus, "FrontIndicator",
            Vector3(side * 1.22, 0.65, -4.12),
            Vector3(0.22, 0.13, 0.08),
            Color(1.0, 0.48, 0.04))

        make_box(bus, "RearTailLight",
            Vector3(side * 1.12, 1.0, 4.08),
            Vector3(0.42, 0.65, 0.09),
            Color(0.8, 0.025, 0.02))

        make_box(bus, "RearReverseLight",
            Vector3(side * 1.12, 0.55, 4.08),
            Vector3(0.35, 0.18, 0.09),
            Color(0.9, 0.9, 0.82))

    # Wheels, rims and hubs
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

            var tire_material = StandardMaterial3D.new()
            tire_material.albedo_color = Color(0.025, 0.025, 0.03)
            wheel.material_override = tire_material
            bus.add_child(wheel)

            make_cylinder(bus, "WheelRim",
                0.32, 0.08,
                Color(0.62, 0.66, 0.7),
                Vector3(side * 1.68, 0.65, z),
                Vector3(0, 0, 90))

            make_cylinder(bus, "WheelHub",
                0.12, 0.10,
                Color(0.18, 0.2, 0.23),
                Vector3(side * 1.74, 0.65, z),
                Vector3(0, 0, 90))

    # Side mirrors and supports
    for side in [-1.0, 1.0]:
        make_box(bus, "MirrorSupport",
            Vector3(side * 1.58, 2.55, -3.35),
            Vector3(0.10, 0.10, 0.55),
            Color(0.06, 0.06, 0.07))

        make_box(bus, "SideMirror",
            Vector3(side * 1.72, 2.65, -3.55),
            Vector3(0.16, 0.42, 0.32),
            Color(0.08, 0.11, 0.14))

    # Roof AC units
    for z in [-1.5, 1.5]:
        make_box(bus, "RoofAC",
            Vector3(0, 3.62, z),
            Vector3(1.5, 0.22, 1.05),
            Color(0.72, 0.76, 0.8))

        make_box(bus, "ACVent",
            Vector3(0, 3.75, z),
            Vector3(0.9, 0.035, 0.55),
            Color(0.18, 0.2, 0.23))

    # Front roof destination panel
    make_box(bus, "DestinationPanel",
        Vector3(0, 3.38, -3.91),
        Vector3(1.5, 0.30, 0.08),
        Color(0.025, 0.035, 0.045))

    # Rear engine ventilation
    for i in range(5):
        make_box(bus, "RearVent",
            Vector3(-0.5 + i * 0.25, 2.2, 4.045),
            Vector3(0.12, 0.65, 0.045),
            Color(0.12, 0.13, 0.15))



func create_bus_interior():
    # Interior floor
    make_box(bus, "InteriorFloor",
        Vector3(0, 0.12, 0),
        Vector3(2.45, 0.12, 7.55),
        Color(0.12, 0.14, 0.16))

    # Ceiling lining
    make_box(bus, "InteriorCeiling",
        Vector3(0, 3.30, 0),
        Vector3(2.45, 0.10, 7.55),
        Color(0.78, 0.80, 0.82))

    # Driver cockpit dashboard
    make_box(bus, "DriverDashboard",
        Vector3(0.45, 1.85, -3.30),
        Vector3(1.75, 0.48, 0.48),
        Color(0.055, 0.075, 0.09))

    make_box(bus, "DashboardTop",
        Vector3(0.45, 2.12, -3.28),
        Vector3(1.78, 0.07, 0.50),
        Color(0.12, 0.14, 0.16))

    # Instrument display
    make_box(bus, "DigitalSpeedometer",
        Vector3(0.72, 2.02, -3.045),
        Vector3(0.55, 0.27, 0.035),
        Color(0.015, 0.12, 0.16))

    make_box(bus, "RPMDisplay",
        Vector3(0.15, 2.02, -3.045),
        Vector3(0.38, 0.25, 0.035),
        Color(0.02, 0.09, 0.13))

    # Steering column
    make_cylinder(bus, "SteeringColumn",
        0.07, 0.48,
        Color(0.12, 0.13, 0.15),
        Vector3(0.78, 1.98, -2.90),
        Vector3(0.35, 0, 0))

    # Steering wheel: four connected rim sections
    make_box(bus, "SteeringWheelTop",
        Vector3(0.78, 2.28, -2.88),
        Vector3(0.62, 0.065, 0.065),
        Color(0.025, 0.03, 0.035))

    make_box(bus, "SteeringWheelBottom",
        Vector3(0.78, 1.91, -2.88),
        Vector3(0.62, 0.065, 0.065),
        Color(0.025, 0.03, 0.035))

    make_box(bus, "SteeringWheelLeft",
        Vector3(0.48, 2.095, -2.88),
        Vector3(0.065, 0.38, 0.065),
        Color(0.025, 0.03, 0.035))

    make_box(bus, "SteeringWheelRight",
        Vector3(1.08, 2.095, -2.88),
        Vector3(0.065, 0.38, 0.065),
        Color(0.025, 0.03, 0.035))

    make_box(bus, "SteeringWheelCenter",
        Vector3(0.78, 2.095, -2.82),
        Vector3(0.20, 0.20, 0.09),
        Color(0.65, 0.08, 0.045))

    # Gear selector
    make_cylinder(bus, "GearLever",
        0.035, 0.42,
        Color(0.18, 0.19, 0.20),
        Vector3(1.18, 1.65, -2.65),
        Vector3(0, 0, 0))

    make_box(bus, "GearLeverKnob",
        Vector3(1.18, 1.88, -2.65),
        Vector3(0.13, 0.13, 0.13),
        Color(0.06, 0.07, 0.08))

    # Driver seat
    make_box(bus, "DriverSeatBase",
        Vector3(0.78, 0.82, -2.20),
        Vector3(0.78, 0.20, 0.78),
        Color(0.12, 0.13, 0.15))

    make_box(bus, "DriverSeatBack",
        Vector3(0.78, 1.35, -2.48),
        Vector3(0.78, 1.0, 0.20),
        Color(0.10, 0.12, 0.15))

    # Work 15: Six individual reclining passenger seats
    seat_backrest_pivots.clear()
    seat_legrest_pivots.clear()

    for side in [-1.0, 1.0]:
        for row in range(3):
            var seat_z = -0.25 + row * 1.45
            var seat_x = side * 0.72
            _create_reclining_passenger_seat(
                seat_x, seat_z, seat_backrest_pivots.size() + 1
            )

    # Interior handrails
    for x in [-0.48, 0.48]:
        make_cylinder(bus, "CeilingSupportRail",
            0.035, 2.45,
            Color(0.72, 0.74, 0.77),
            Vector3(x, 2.90, 0.25),
            Vector3(PI / 2.0, 0, 0))

    # Ceiling LED panels
    for z in [-2.0, -0.3, 1.4, 2.8]:
        make_box(bus, "CabinLED",
            Vector3(0, 3.23, z),
            Vector3(0.65, 0.035, 0.24),
            Color(0.85, 0.93, 1.0))

    # Interior side panels
    for side in [-1.0, 1.0]:
        make_box(bus, "InteriorSidePanel",
            Vector3(side * 1.30, 1.75, 0),
            Vector3(0.08, 1.45, 7.45),
            Color(0.18, 0.20, 0.23))

    # Front cabin partition
    make_box(bus, "CabinPartition",
        Vector3(0, 2.0, -2.0),
        Vector3(2.35, 1.9, 0.08),
        Color(0.20, 0.22, 0.25))


func _create_reclining_passenger_seat(
        seat_x: float, seat_z: float, seat_number: int):
    var seat_name = "PassengerSeat" + str(seat_number)

    make_box(bus, seat_name + "Cushion",
        Vector3(seat_x, 0.78, seat_z),
        Vector3(0.82, 0.18, 0.88),
        Color(0.12, 0.19, 0.27))

    make_box(bus, seat_name + "CushionPad",
        Vector3(seat_x, 0.88, seat_z),
        Vector3(0.68, 0.035, 0.72),
        Color(0.19, 0.27, 0.36))

    var back_pivot = Node3D.new()
    back_pivot.name = seat_name + "BackrestPivot"
    back_pivot.position = Vector3(seat_x, 0.98, seat_z + 0.30)
    bus.add_child(back_pivot)

    make_box(back_pivot, "Backrest",
        Vector3(0, 0.32, 0.04),
        Vector3(0.82, 0.88, 0.18),
        Color(0.12, 0.19, 0.27))

    make_box(back_pivot, "BackrestPadding",
        Vector3(0, 0.32, -0.065),
        Vector3(0.68, 0.72, 0.045),
        Color(0.18, 0.25, 0.33))

    make_box(back_pivot, "Headrest",
        Vector3(0, 0.82, 0.04),
        Vector3(0.48, 0.22, 0.16),
        Color(0.16, 0.22, 0.29))

    seat_backrest_pivots.append(back_pivot)

    for arm_side in [-1.0, 1.0]:
        make_box(bus, seat_name + "Armrest",
            Vector3(seat_x + arm_side * 0.47, 0.96, seat_z + 0.02),
            Vector3(0.12, 0.12, 0.72),
            Color(0.08, 0.10, 0.13))

    var leg_pivot = Node3D.new()
    leg_pivot.name = seat_name + "LegRestPivot"
    leg_pivot.position = Vector3(seat_x, 0.72, seat_z - 0.40)
    bus.add_child(leg_pivot)

    make_box(leg_pivot, "LegRest",
        Vector3(0, -0.02, -0.25),
        Vector3(0.64, 0.13, 0.50),
        Color(0.13, 0.20, 0.28))

    seat_legrest_pivots.append(leg_pivot)


func _create_seat_controls(parent: CanvasLayer):
    seat_controls_panel = VBoxContainer.new()
    seat_controls_panel.name = "RecliningSeatControls"
    seat_controls_panel.anchor_left = 0.0
    seat_controls_panel.anchor_right = 0.0
    seat_controls_panel.anchor_top = 1.0
    seat_controls_panel.anchor_bottom = 1.0
    seat_controls_panel.offset_left = 18
    seat_controls_panel.offset_right = 238
    seat_controls_panel.offset_top = -245
    seat_controls_panel.offset_bottom = -15
    seat_controls_panel.add_theme_constant_override("separation", 4)
    parent.add_child(seat_controls_panel)

    var title = Label.new()
    title.text = "PASSENGER SEAT CONTROL"
    title.add_theme_font_size_override("font_size", 13)
    seat_controls_panel.add_child(title)

    seat_status_label = Label.new()
    seat_controls_panel.add_child(seat_status_label)

    _add_seat_control_button(seat_controls_panel, "PREVIOUS SEAT",
        Callable(self, "_change_selected_seat").bind(-1))
    _add_seat_control_button(seat_controls_panel, "NEXT SEAT",
        Callable(self, "_change_selected_seat").bind(1))
    _add_seat_control_button(seat_controls_panel, "RECLINE BACKREST +",
        Callable(self, "_adjust_seat_backrest").bind(5.0))
    _add_seat_control_button(seat_controls_panel, "RAISE BACKREST -",
        Callable(self, "_adjust_seat_backrest").bind(-5.0))
    _add_seat_control_button(seat_controls_panel, "TOGGLE LEG REST",
        Callable(self, "_adjust_seat_legrest"))

    seat_controls_panel.visible = false
    _update_seat_controls()


func _add_seat_control_button(
        parent: Control, button_text: String, callback: Callable):
    var button = Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(210, 30)
    button.add_theme_font_size_override("font_size", 12)
    button.pressed.connect(callback)
    parent.add_child(button)


func _change_selected_seat(direction: int):
    if seat_backrest_pivots.is_empty():
        return

    selected_seat_index = (
        selected_seat_index + direction + seat_backrest_pivots.size()
    ) % seat_backrest_pivots.size()

    _update_seat_controls()


func _adjust_seat_backrest(amount: float):
    if selected_seat_index >= seat_backrest_pivots.size():
        return

    var pivot = seat_backrest_pivots[selected_seat_index]
    pivot.rotation.x = clampf(
        pivot.rotation.x + deg_to_rad(amount),
        0.0, deg_to_rad(30.0)
    )

    _update_seat_controls()


func _adjust_seat_legrest():
    if selected_seat_index >= seat_legrest_pivots.size():
        return

    var pivot = seat_legrest_pivots[selected_seat_index]
    if pivot.rotation.x < deg_to_rad(45.0):
        pivot.rotation.x = deg_to_rad(60.0)
    else:
        pivot.rotation.x = 0.0


func _update_seat_controls():
    if seat_status_label == null:
        return

    seat_status_label.text = (
        "SELECTED SEAT: " + str(selected_seat_index + 1)
        + " / " + str(seat_backrest_pivots.size())
    )


func make_cylinder(parent: Node3D, object_name: String,
        radius: float, height: float, color: Color,
        position: Vector3, rotation: Vector3):

    var item = MeshInstance3D.new()
    item.name = object_name

    var mesh = CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    item.mesh = mesh

    var material = StandardMaterial3D.new()
    material.albedo_color = color
    item.material_override = material

    item.position = position
    item.rotation = rotation
    parent.add_child(item)


func create_camera():
    third_person_camera = _make_bus_camera(
        "ThirdPersonCamera",
        Vector3(0, 8, 14),
        Vector3(0, 1.5, 0)
    )

    cockpit_camera = _make_bus_camera(
        "CockpitCamera",
        Vector3(0.78, 2.48, -2.35),
        Vector3(0.78, 2.35, -20)
    )

    passenger_camera = _make_bus_camera(
        "PassengerCamera",
        Vector3(0, 2.65, -1.7),
        Vector3(0, 2.1, 3.5)
    )

    reverse_camera = _make_bus_camera(
        "ReverseCamera",
        Vector3(0, 3.2, 4.8),
        Vector3(0, 2.5, 18)
    )

    camera = third_person_camera
    camera.make_current()

    var camera_layer = CanvasLayer.new()
    camera_layer.name = "CameraControlsLayer"
    add_child(camera_layer)

    camera_button = Button.new()
    camera_button.name = "CameraSwitchButton"
    camera_button.text = "CAMERA: THIRD PERSON"
    camera_button.custom_minimum_size = Vector2(170, 48)
    camera_button.set_anchors_and_offsets_preset(
        Control.PRESET_BOTTOM_RIGHT
    )
    camera_button.offset_left = -190
    camera_button.offset_top = -85
    camera_button.offset_right = -20
    camera_button.offset_bottom = -25
    camera_button.add_theme_font_size_override("font_size", 14)
    camera_button.pressed.connect(_cycle_camera_mode)
    camera_layer.add_child(camera_button)
    camera_button.visible = false
    _create_seat_controls(camera_layer)
    _create_gear_controls(camera_layer)


func _make_bus_camera(camera_name: String, camera_position: Vector3,
        target: Vector3) -> Camera3D:
    var new_camera = Camera3D.new()
    new_camera.name = camera_name
    new_camera.position = camera_position
    bus.add_child(new_camera)
    new_camera.look_at(target)
    return new_camera


func _cycle_camera_mode():
    if reverse_active:
        return

    var next_mode = (camera_mode + 1) % 3
    _set_camera_mode(next_mode)


func _set_camera_mode(new_mode: int, remember: bool = true):
    camera_mode = new_mode

    if remember and new_mode != CAMERA_REVERSE:
        last_camera_mode = new_mode

    var body = bus.get_node_or_null("BusBody")
    var windshield = bus.get_node_or_null("FrontWindshield")

    if body != null:
        body.visible = new_mode != CAMERA_COCKPIT and new_mode != CAMERA_PASSENGER

    if windshield != null:
        windshield.visible = new_mode != CAMERA_COCKPIT and new_mode != CAMERA_PASSENGER

    match new_mode:
        CAMERA_THIRD_PERSON:
            camera = third_person_camera
            camera_button.text = "CAMERA: THIRD PERSON"
        CAMERA_COCKPIT:
            camera = cockpit_camera
            camera_button.text = "CAMERA: COCKPIT"
        CAMERA_PASSENGER:
            camera = passenger_camera
            camera_button.text = "CAMERA: PASSENGER"
        CAMERA_REVERSE:
            camera = reverse_camera
            camera_button.text = "CAMERA: REVERSE"

    camera.make_current()

    if seat_controls_panel != null:
        seat_controls_panel.visible = (
            new_mode == CAMERA_PASSENGER and driving_enabled
        )

func create_main_menu():
    var canvas = CanvasLayer.new()
    canvas.name = "MainMenuLayer"
    add_child(canvas)

    menu_root = Control.new()
    menu_root.name = "MainMenu"
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.add_child(menu_root)

    var background = ColorRect.new()
    background.color = Color(0.015, 0.035, 0.07, 0.94)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_STOP
    menu_root.add_child(background)

    var accent = ColorRect.new()
    accent.color = Color(0.9, 0.12, 0.08, 1.0)
    accent.anchor_left = 0.0
    accent.anchor_right = 1.0
    accent.anchor_top = 0.0
    accent.anchor_bottom = 0.0
    accent.offset_bottom = 7
    menu_root.add_child(accent)

    menu_stack = VBoxContainer.new()
    menu_stack.anchor_left = 0.12
    menu_stack.anchor_right = 0.88
    menu_stack.anchor_top = 0.10
    menu_stack.anchor_bottom = 0.91
    menu_stack.add_theme_constant_override("separation", 12)
    menu_root.add_child(menu_stack)

    show_main_menu()

func clear_menu():
    for child in menu_stack.get_children():
        menu_stack.remove_child(child)
        child.queue_free()

func add_menu_title(main_text: String, subtitle: String):
    var title = Label.new()
    title.text = main_text
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 34)
    title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.65))
    menu_stack.add_child(title)

    var sub = Label.new()
    sub.text = subtitle
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size", 15)
    sub.add_theme_color_override("font_color", Color(0.7, 0.82, 0.95))
    menu_stack.add_child(sub)

    var spacer = Control.new()
    spacer.custom_minimum_size.y = 8
    menu_stack.add_child(spacer)

func add_menu_button(button_text: String, callback: Callable):
    var button = Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(0, 48)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 19)

    var normal = StyleBoxFlat.new()
    normal.bg_color = Color(0.08, 0.18, 0.29, 1.0)
    normal.corner_radius_top_left = 9
    normal.corner_radius_top_right = 9
    normal.corner_radius_bottom_left = 9
    normal.corner_radius_bottom_right = 9
    normal.border_width_left = 2
    normal.border_width_right = 2
    normal.border_width_top = 2
    normal.border_width_bottom = 2
    normal.border_color = Color(0.25, 0.55, 0.78)

    var hover = normal.duplicate()
    hover.bg_color = Color(0.14, 0.32, 0.48, 1.0)

    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.pressed.connect(callback)
    menu_stack.add_child(button)

func show_main_menu():
    clear_menu()
    add_menu_title("MH BUS SIMULATOR", "REALISTIC BUS DRIVING EXPERIENCE")

    add_menu_button("▶   PLAY", _on_play_pressed)
    add_menu_button("GARAGE", _on_garage_pressed)
    add_menu_button("MAP SELECT", _on_map_select_pressed)
    add_menu_button("SETTINGS", _on_settings_pressed)
    add_menu_button("EXIT", _on_exit_pressed)

    var footer = Label.new()
    footer.text = "BANGLADESH • OPEN WORLD PROJECT"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_theme_font_size_override("font_size", 12)
    footer.add_theme_color_override("font_color", Color(0.55, 0.7, 0.82))
    menu_stack.add_child(footer)

func show_info_page(page_title: String, description: String):
    clear_menu()
    add_menu_title(page_title, description)

    var info = Label.new()
    info.text = "This section is planned for a future update."
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_theme_font_size_override("font_size", 17)
    info.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
    menu_stack.add_child(info)

    var spacer = Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    menu_stack.add_child(spacer)

    add_menu_button("BACK TO MAIN MENU", show_main_menu)

func _on_play_pressed():
    driving_enabled = true
    menu_root.visible = false
    if seat_controls_panel != null:
        seat_controls_panel.visible = (camera_mode == CAMERA_PASSENGER)

func _on_garage_pressed():
    show_info_page("GARAGE", "BUS COLLECTION AND CUSTOMIZATION")

func _on_map_select_pressed():
    show_country_selection()


func show_country_selection():
    clear_menu()
    countries.clear()
    selected_country.clear()

    var file = FileAccess.open(
        "res://scripts/data/countries.json",
        FileAccess.READ
    )

    if file == null:
        add_menu_title("WORLD MAP", "COUNTRY DATA FILE NOT FOUND")
        add_menu_button("BACK TO MAIN MENU", show_main_menu)
        return

    var parsed = JSON.parse_string(file.get_as_text())

    if not parsed is Array:
        add_menu_title("WORLD MAP", "INVALID COUNTRY DATA")
        add_menu_button("BACK TO MAIN MENU", show_main_menu)
        return

    countries = parsed

    add_menu_title(
        "WORLD COUNTRY SELECT",
        str(countries.size()) + " COUNTRIES • HIGH QUALITY MAPS"
    )

    country_search = LineEdit.new()
    country_search.placeholder_text = "Search country..."
    country_search.custom_minimum_size.y = 46
    country_search.add_theme_font_size_override("font_size", 18)
    menu_stack.add_child(country_search)

    var scroll = ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(0, 330)
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_stack.add_child(scroll)

    country_list_container = VBoxContainer.new()
    country_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    country_list_container.add_theme_constant_override("separation", 6)
    scroll.add_child(country_list_container)

    country_search.text_changed.connect(_refresh_country_list)
    _refresh_country_list("")

    add_menu_button("BACK TO MAIN MENU", show_main_menu)


func _refresh_country_list(query: String):
    if country_list_container == null:
        return

    for child in country_list_container.get_children():
        country_list_container.remove_child(child)
        child.queue_free()

    var search_text = query.strip_edges().to_lower()
    var result_count = 0

    for country in countries:
        var country_name = str(country.get("name", ""))
        var country_code = str(country.get("code", ""))

        if (
            search_text != ""
            and not country_name.to_lower().contains(search_text)
            and not country_code.to_lower().contains(search_text)
        ):
            continue

        var button = Button.new()
        button.text = country_name + "   [" + country_code + "]"
        button.custom_minimum_size = Vector2(0, 44)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size", 16)
        button.pressed.connect(
            _on_country_selected.bind(country)
        )
        country_list_container.add_child(button)
        result_count += 1

    if result_count == 0:
        var empty_label = Label.new()
        empty_label.text = "No country found."
        empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        country_list_container.add_child(empty_label)


func _on_country_selected(country: Dictionary):
    selected_country = country.duplicate()
    show_country_details()


func _get_country_map_data(country_code: String) -> Dictionary:
    var file = FileAccess.open(
        "res://scripts/data/map_catalog.json",
        FileAccess.READ
    )

    if file == null:
        return {}

    var parsed = JSON.parse_string(file.get_as_text())

    if not parsed is Array:
        return {}

    for item in parsed:
        if str(item.get("country_code", "")) == country_code:
            return item

    return {}


func show_country_details():
    clear_menu()

    var country_name = str(selected_country.get("name", "Unknown"))
    var country_code = str(selected_country.get("code", "--"))
    var map_data = _get_country_map_data(country_code)

    add_menu_title(
        country_name.to_upper(),
        "COUNTRY CODE: " + country_code
    )

    var details = Label.new()

    if map_data.is_empty():
        details.text = "MAP CATALOG DATA NOT FOUND"
    else:
        details.text = (
            "WORLD MAP\n\n"
            + "MAP ID: " + str(map_data.get("map_id", "N/A")) + "\n"
            + "VERSION: " + str(map_data.get("version", "N/A")) + "\n"
            + "PACK SIZE TARGET: " + str(map_data.get("target_size_mb", 20)) + " MB\n"
            + "STATUS: " + str(map_data.get("status", "unknown")).to_upper() + "\n\n"
            + "MAP PACKAGE: NOT AVAILABLE YET"
        )

    details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    details.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    details.size_flags_vertical = Control.SIZE_EXPAND_FILL
    details.add_theme_font_size_override("font_size", 17)
    menu_stack.add_child(details)

    add_menu_button("BACK TO COUNTRIES", show_country_selection)
    add_menu_button("BACK TO MAIN MENU", show_main_menu)


func _on_settings_pressed():
    show_info_page("SETTINGS", "GRAPHICS • AUDIO • CONTROLS")

func _on_exit_pressed():
    get_tree().quit()

func _physics_process(delta):
    if bus == null or not driving_enabled:
        return

    var throttle = Input.get_action_strength("accelerate")
    var reverse = Input.get_action_strength("reverse")
    var steering = (
        Input.get_action_strength("right")
        - Input.get_action_strength("left")
    )

    if reverse > 0.0:
        if abs(drive_speed) < 0.5:
            drive_speed = move_toward(
                drive_speed, -3.333, acceleration * delta
            )
        else:
            drive_speed = move_toward(
                drive_speed, -3.333, brake_deceleration * delta
            )
    elif Input.is_action_pressed("brake"):
        drive_speed = move_toward(
            drive_speed, 0.0, brake_deceleration * delta
        )
    elif throttle > 0.0 and current_gear > 0:
        if automatic_gearbox:
            _update_automatic_gear()

        var gear_limit = gear_speed_limits[current_gear]
        var gear_acceleration = acceleration * (
            1.0 - float(current_gear - 1) * 0.045
        )
        drive_speed = move_toward(
            drive_speed, gear_limit, gear_acceleration * delta
        )
    else:
        drive_speed = move_toward(
            drive_speed, 0.0, acceleration * 0.4 * delta
        )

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

    _update_engine_rpm()
    _update_gear_display()


func _create_gear_controls(parent: CanvasLayer):
    gear_controls_panel = PanelContainer.new()
    gear_controls_panel.name = "GearboxControls"
    gear_controls_panel.anchor_left = 1.0
    gear_controls_panel.anchor_right = 1.0
    gear_controls_panel.anchor_top = 0.0
    gear_controls_panel.anchor_bottom = 0.0
    gear_controls_panel.offset_left = -210
    gear_controls_panel.offset_right = -12
    gear_controls_panel.offset_top = 16
    gear_controls_panel.offset_bottom = 250
    parent.add_child(gear_controls_panel)

    var layout = VBoxContainer.new()
    layout.add_theme_constant_override("separation", 5)
    gear_controls_panel.add_child(layout)

    gear_status_label = Label.new()
    gear_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    gear_status_label.add_theme_font_size_override("font_size", 22)
    layout.add_child(gear_status_label)

    rpm_status_label = Label.new()
    rpm_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rpm_status_label.add_theme_font_size_override("font_size", 17)
    layout.add_child(rpm_status_label)

    var up_button = Button.new()
    up_button.text = "GEAR UP  +"
    up_button.custom_minimum_size = Vector2(175, 38)
    up_button.pressed.connect(_gear_up)
    layout.add_child(up_button)

    var down_button = Button.new()
    down_button.text = "GEAR DOWN  -"
    down_button.custom_minimum_size = Vector2(175, 38)
    down_button.pressed.connect(_gear_down)
    layout.add_child(down_button)

    var neutral_button = Button.new()
    neutral_button.text = "N / NEUTRAL"
    neutral_button.custom_minimum_size = Vector2(175, 38)
    neutral_button.pressed.connect(_toggle_neutral)
    layout.add_child(neutral_button)

    gear_mode_button = Button.new()
    gear_mode_button.custom_minimum_size = Vector2(175, 38)
    gear_mode_button.pressed.connect(_toggle_gear_mode)
    layout.add_child(gear_mode_button)

    gear_controls_panel.visible = false
    _update_gear_display()


func _gear_up():
    automatic_gearbox = false
    current_gear = clampi(current_gear + 1, 1, 10)
    _update_gear_display()


func _gear_down():
    automatic_gearbox = false
    current_gear = clampi(current_gear - 1, 1, 10)
    _update_gear_display()


func _toggle_neutral():
    if abs(drive_speed) > 0.5:
        return

    if current_gear == 0:
        current_gear = 1
    else:
        current_gear = 0

    _update_gear_display()


func _toggle_gear_mode():
    automatic_gearbox = not automatic_gearbox
    _update_gear_display()


func _update_automatic_gear():
    var speed = abs(drive_speed)

    if (
        current_gear < 10
        and speed >= gear_speed_limits[current_gear] * 0.92
    ):
        current_gear += 1
    elif (
        current_gear > 1
        and speed < gear_speed_limits[current_gear - 1] * 0.55
    ):
        current_gear -= 1


func _update_engine_rpm():
    var speed = abs(drive_speed)
    var reference_speed = 8.33

    if current_gear > 0:
        reference_speed = gear_speed_limits[current_gear]

    var load = clampf(speed / maxf(reference_speed, 1.0), 0.0, 1.0)
    engine_rpm = lerpf(800.0, 2400.0, load)

    if Input.is_action_pressed("accelerate") and speed < 0.5:
        engine_rpm = 1100.0


func _update_gear_display():
    if gear_status_label == null:
        return

    var gear_text = str(current_gear)
    if Input.is_action_pressed("reverse") and driving_enabled:
        gear_text = "R"
    elif current_gear == 0:
        gear_text = "N"

    gear_status_label.text = "GEAR: " + gear_text
    rpm_status_label.text = "ENGINE RPM: " + str(int(engine_rpm))

    if gear_mode_button != null:
        gear_mode_button.text = (
            "MODE: AUTO" if automatic_gearbox else "MODE: MANUAL"
        )


func _process(delta):
    if bus == null or camera == null:
        return

    var reversing = driving_enabled and (
        Input.is_action_pressed("reverse") or drive_speed < -0.1
    )

    if reversing and not reverse_active:
        reverse_active = true
        _set_camera_mode(CAMERA_REVERSE, false)
    elif not reversing and reverse_active:
        reverse_active = false
        _set_camera_mode(last_camera_mode, false)

    if camera_button != null:
        camera_button.visible = driving_enabled

    if gear_controls_panel != null:
        gear_controls_panel.visible = driving_enabled
        _update_gear_display()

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
