extends Node3D

var bus: CharacterBody3D
var camera: Camera3D
var third_person_camera: Camera3D
var cockpit_camera: Camera3D
var passenger_camera: Camera3D
var reverse_camera: Camera3D
var camera_button: Button

const CAMERA_THIRD_PERSON = 0
const CAMERA_COCKPIT = 1
const CAMERA_PASSENGER = 2
const CAMERA_REVERSE = 3

var camera_mode: int = CAMERA_THIRD_PERSON
var last_camera_mode: int = CAMERA_THIRD_PERSON
var reverse_active: bool = false

var drive_speed: float = 0.0
var max_speed: float = 35.0
var acceleration: float = 12.0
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

    # Passenger seats on both sides
    for side in [-1.0, 1.0]:
        for row in range(3):
            var seat_z = -0.25 + row * 1.45
            var seat_x = side * 0.72

            make_box(bus, "PassengerSeatCushion",
                Vector3(seat_x, 0.78, seat_z),
                Vector3(0.82, 0.18, 0.88),
                Color(0.12, 0.19, 0.27))

            make_box(bus, "PassengerSeatBack",
                Vector3(seat_x, 1.28, seat_z + 0.34),
                Vector3(0.82, 0.95, 0.18),
                Color(0.10, 0.16, 0.23))

            make_box(bus, "SeatHeadrest",
                Vector3(seat_x, 1.83, seat_z + 0.34),
                Vector3(0.48, 0.22, 0.15),
                Color(0.16, 0.22, 0.29))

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

func _on_garage_pressed():
    show_info_page("GARAGE", "BUS COLLECTION AND CUSTOMIZATION")

func _on_map_select_pressed():
    show_info_page("MAP SELECT", "BANGLADESH • INDIA • WORLD")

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
