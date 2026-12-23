extends Control
## Touch HUD: floating left joystick, right-side camera drag, and hold-to-run button.
signal move_changed(value: Vector2)
signal run_changed(value: bool)
signal camera_dragged(delta: Vector2)

var _joy_id := -1
var _camera_id := -1
var _run_id := -1
var _joy_origin := Vector2.ZERO
var _joy_value := Vector2.ZERO
var _run_down := false
var _phone_panel: PanelContainer
var _phone_button: Button
var _phone_status: Label
var _bodyguard_level := 1
var _vehicle_index := 0
var _bike_index := 0
const JOY_RADIUS := 76.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	_build_phone_ui()

func _run_rect() -> Rect2:
	return Rect2(size.x - 190.0, size.y - 185.0, 150.0, 150.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_touch(event.index, event.position)
		else:
			_end_touch(event.index)
	elif event is InputEventScreenDrag:
		_move_touch(event.index, event.position, event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_touch(999, event.position)
		else:
			_end_touch(999)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_move_touch(999, event.position, event.relative)

func _begin_touch(index: int, pos: Vector2) -> void:
	if _run_rect().has_point(pos):
		_run_id = index
		_run_down = true
		run_changed.emit(true)
	elif pos.x < size.x * 0.48 and pos.y > size.y * 0.38 and _joy_id == -1:
		_joy_id = index
		_joy_origin = pos
		_update_joystick(pos)
	else:
		_camera_id = index
	queue_redraw()

func _move_touch(index: int, pos: Vector2, relative: Vector2) -> void:
	if index == _joy_id:
		_update_joystick(pos)
	elif index == _camera_id:
		camera_dragged.emit(relative)
	elif index == _run_id:
		var inside := _run_rect().has_point(pos)
		if inside != _run_down:
			_run_down = inside
			run_changed.emit(inside)
	queue_redraw()

func _end_touch(index: int) -> void:
	if index == _joy_id:
		_joy_id = -1
		_joy_value = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
	elif index == _camera_id:
		_camera_id = -1
	elif index == _run_id:
		_run_id = -1
		_run_down = false
		run_changed.emit(false)
	queue_redraw()

func _update_joystick(pos: Vector2) -> void:
	var offset := pos - _joy_origin
	if offset.length() > JOY_RADIUS:
		offset = offset.normalized() * JOY_RADIUS
	_joy_value = Vector2(offset.x / JOY_RADIUS, offset.y / JOY_RADIUS)
	move_changed.emit(_joy_value)
	queue_redraw()

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var base := _joy_origin if _joy_id != -1 else Vector2(138.0, size.y - 138.0)
	draw_circle(base, JOY_RADIUS, Color(0.04, 0.07, 0.10, 0.28))
	draw_arc(base, JOY_RADIUS, 0.0, TAU, 48, Color(0.95, 0.78, 0.46, 0.65), 3.0)
	var thumb := base + _joy_value * JOY_RADIUS
	draw_circle(thumb, 34.0, Color(0.82, 0.63, 0.35, 0.72))
	draw_arc(thumb, 34.0, 0.0, TAU, 32, Color(1.0, 0.91, 0.72, 0.9), 2.0)
	var run_center := _run_rect().get_center()
	draw_circle(run_center, 61.0, Color(0.36, 0.19, 0.07, 0.78) if _run_down else Color(0.04, 0.07, 0.10, 0.62))
	draw_arc(run_center, 61.0, 0.0, TAU, 48, Color(1.0, 0.78, 0.40, 0.9), 3.0)
	draw_string(ThemeDB.fallback_font, run_center + Vector2(-29, 7), "RUN", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.95, 0.83))


func _build_phone_ui() -> void:
	_phone_button = Button.new()
	_phone_button.text = "PHONE"
	_phone_button.position = Vector2(size.x - 156.0, size.y - 82.0)
	_phone_button.size = Vector2(132.0, 56.0)
	_phone_button.add_theme_font_size_override("font_size", 20)
	_phone_button.add_theme_color_override("font_color", Color(1.0,0.91,0.72))
	_phone_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_phone_button.add_theme_stylebox_override("normal", _phone_style(Color(0.08,0.12,0.18,0.92)))
	_phone_button.add_theme_stylebox_override("hover", _phone_style(Color(0.18,0.24,0.30,0.98)))
	_phone_button.pressed.connect(_toggle_phone)
	add_child(_phone_button)

	_phone_panel = PanelContainer.new()
	_phone_panel.name = "GCSPhonePanel"
	_phone_panel.position = Vector2(size.x - 430.0, 26.0)
	_phone_panel.size = Vector2(400.0, 500.0)
	_phone_panel.visible = false
	_phone_panel.add_theme_stylebox_override("panel", _phone_style(Color(0.025,0.045,0.07,0.97)))
	add_child(_phone_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	_phone_panel.add_child(layout)
	var heading := Label.new()
	heading.text = "GCS  •  HERO PHONE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", Color(0.96,0.77,0.43))
	layout.add_child(heading)
	_phone_status = Label.new()
	_phone_status.text = "Angel Valley connected"
	_phone_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_status.add_theme_color_override("font_color", Color(0.75,0.82,0.88))
	layout.add_child(_phone_status)
	_add_phone_button(layout, "VEHICLE  •  Spawn next car", _spawn_phone_car)
	_add_phone_button(layout, "BIKE  •  Spawn motorcycle", _spawn_phone_bike)
	_add_phone_button(layout, "AIRCRAFT  •  Spawn airplane", _spawn_phone_plane)
	_add_phone_button(layout, "HELICOPTER  •  Spawn helicopter", _spawn_phone_helicopter)
	_add_phone_button(layout, "BODYGUARD  •  Increase team level", _upgrade_bodyguards)
	_add_phone_button(layout, "BODYGUARD  •  Call team to hero", _call_bodyguards)
	_add_phone_button(layout, "CLOSE PHONE", _toggle_phone)

func _phone_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.72,0.55,0.30,0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

func _add_phone_button(parent: VBoxContainer, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(350.0, 48.0)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.94,0.95,0.97))
	button.add_theme_stylebox_override("normal", _phone_style(Color(0.10,0.15,0.21,0.98)))
	button.add_theme_stylebox_override("hover", _phone_style(Color(0.20,0.28,0.35,0.98)))
	button.pressed.connect(action)
	parent.add_child(button)

func _toggle_phone() -> void:
	_phone_panel.visible = not _phone_panel.visible
	_phone_button.text = "CLOSE" if _phone_panel.visible else "PHONE"

func _get_world_node(node_name: String) -> Node:
	var world := get_tree().current_scene
	if world == null:
		return null
	return world.get_node_or_null(node_name)

func _get_hero() -> Node3D:
	return get_parent() as Node3D

func _spawn_phone_car() -> void:
	var fleet := _get_world_node("CityVehicleFleet")
	var hero := _get_hero()
	if fleet == null or hero == null or not fleet.has_method("create_car"):
		_phone_status.text = "Vehicle service unavailable"
		return
	var car: Node3D = fleet.call("create_car", _vehicle_index)
	_vehicle_index = (_vehicle_index + 1) % 60
	fleet.add_child(car)
	car.global_position = hero.global_position + -hero.global_transform.basis.z * 5.0 + hero.global_transform.basis.x * 3.0
	car.global_rotation = hero.global_rotation
	_phone_status.text = "Car ready: " + str(fleet.call("get_car_name", (_vehicle_index + 59) % 60))

func _spawn_phone_bike() -> void:
	var fleet := _get_world_node("CityVehicleFleet")
	var hero := _get_hero()
	if fleet == null or hero == null or not fleet.has_method("create_bike"):
		_phone_status.text = "Bike service unavailable"
		return
	var bike: Node3D = fleet.call("create_bike", _bike_index)
	_bike_index = (_bike_index + 1) % 20
	fleet.add_child(bike)
	bike.global_position = hero.global_position + -hero.global_transform.basis.z * 4.0 + hero.global_transform.basis.x * 2.5
	bike.global_rotation = hero.global_rotation
	_phone_status.text = "Motorcycle delivered"

func _spawn_phone_plane() -> void:
	_spawn_phone_aircraft(false)

func _spawn_phone_helicopter() -> void:
	_spawn_phone_aircraft(true)

func _spawn_phone_aircraft(helicopter: bool) -> void:
	var fleet := _get_world_node("CityVehicleFleet")
	var hero := _get_hero()
	if fleet == null or hero == null:
		_phone_status.text = "Air service unavailable"
		return
	var method := "create_helicopter" if helicopter else "create_aircraft"
	if not fleet.has_method(method):
		_phone_status.text = "Air service unavailable"
		return
	var craft: Node3D = fleet.call(method, 0)
	fleet.add_child(craft)
	craft.global_position = hero.global_position + Vector3(0.0, 12.0, -18.0)
	craft.global_rotation = hero.global_rotation
	_phone_status.text = "Helicopter spawned" if helicopter else "Airplane spawned"

func _upgrade_bodyguards() -> void:
	var guards := _get_world_node("PlayerBodyguardEscort")
	if guards == null or not guards.has_method("set_guard_level"):
		_phone_status.text = "Bodyguard service unavailable"
		return
	_bodyguard_level = mini(_bodyguard_level + 1, 6)
	guards.call("set_guard_level", _bodyguard_level)
	_phone_status.text = "Bodyguards active: " + str(guards.call("get_active_guard_count")) + " / 20"

func _call_bodyguards() -> void:
	var guards := _get_world_node("PlayerBodyguardEscort")
	if guards == null or not guards.has_method("set_guard_level"):
		_phone_status.text = "Bodyguard service unavailable"
		return
	guards.call("set_guard_level", _bodyguard_level)
	_phone_status.text = "Bodyguard team called"
