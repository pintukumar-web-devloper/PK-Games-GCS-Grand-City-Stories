extends Control
## Touch HUD: floating left joystick, right-side camera drag, and hold-to-run button.
signal move_changed(value: Vector2)
signal run_changed(value: bool)
signal jump_pressed
signal camera_dragged(delta: Vector2)
## Abstract game HUD actions; connect these to the game's fictional inventory system.
signal weapon_fire_pressed
signal weapon_reload_pressed
signal weapon_cycle_pressed
signal weapon_selected(slot: int)
signal grenade_pressed

const WEAPON_SLOT_NAMES := ["FIST", "GLOCK17", "AK47", "GRENADE"]

## UI inventory catalogue. Model paths are enabled only after import validation.
const WEAPON_HUD_SLOTS := ["FIST", "GLOCK17", "AK47", "GRENADE"]
const NAVY_SHIP_EQUIPMENT := ["RPG-7"]
const WEAPON_SCENE_PATHS := {
	1: ["res://converted_assets/Glock17_visual.glb", "res://Glock17.glb", "res://glock17.glb"],
	2: ["res://converted_assets/AK47_visual.glb", "res://AK47.glb", "res://AK47.blend", "res://AK47.glb"],
	3: ["res://Grenade.glb", "res://grenade.glb", "res://weapons/Grenade.glb"]
}

var _joy_id := -1
var _camera_id := -1
var _run_id := -1
var _jump_id := -1
var _weapon_fire_id := -1
var _weapon_wheel_open := false
var _selected_weapon_slot := 0
var _weapon_slot_available := [true, false, false, false]
var _joy_origin := Vector2.ZERO
var _joy_value := Vector2.ZERO
var _run_down := false
var _phone_panel: PanelContainer
var _phone_button: Button
var _phone_status: Label
var _bodyguard_level := 1
var _vehicle_index := 0
var _bike_index := 0
var _phone_content: VBoxContainer
var _last_spawned_vehicle: Node3D
var _dial_input: LineEdit
const IMPORTED_CARS := [
	{"name":"Range Rover Sport 2018", "path":"res://converted_assets/Range_Rover_Sport_2018.glb"},
	{"name":"Mercedes-Benz GLS 580", "path":"res://Mercedes_Benz_GLS_580.glb"},
	{"name":"Black Car", "path":"res://assets/vehicles/cars/black-car.glb"},
	{"name":"Luxury Limousine", "path":"res://assets/vehicles/cars/luxury-limousine.glb"},
	{"name":"GT Race Car", "path":"res://gt-race-car.glb"},
	{"name":"Supercar", "path":"res://supercar.glb"}
]
const IMPORTED_AIRCRAFT := [
	{"name":"ORCA Fighter Jet", "path":"res://converted_assets/ORCA_fighter_jet.glb"}
]
const SPECIAL_VEHICLES := [
	{"name":"V-07 Armored Utility Vehicle", "path":"res://converted_assets/V07_Armored_Vehicle.glb"}
]
const JOY_RADIUS := 76.0

func _ready() -> void:
	_refresh_weapon_availability()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	_build_phone_ui()

func _refresh_weapon_availability() -> void:
	_weapon_slot_available = [true, false, false, false]
	for slot in WEAPON_SCENE_PATHS.keys():
		for path in WEAPON_SCENE_PATHS[slot]:
			if not ResourceLoader.exists(path):
				continue
			if load(path) is PackedScene:
				_weapon_slot_available[int(slot)] = true
				break

func _run_rect() -> Rect2:
	return Rect2(size.x - 190.0, size.y - 185.0, 150.0, 150.0)

func _jump_rect() -> Rect2:
	return Rect2(size.x - 350.0, size.y - 150.0, 112.0, 112.0)

func _fire_rect() -> Rect2:
	return Rect2(size.x - 150.0, size.y - 330.0, 112.0, 112.0)

func _reload_rect() -> Rect2:
	return Rect2(size.x - 280.0, size.y - 285.0, 82.0, 82.0)

func _weapon_cycle_rect() -> Rect2:
	return Rect2(size.x - 150.0, size.y - 310.0, 104.0, 104.0)

func _weapon_wheel_center() -> Vector2:
	return Vector2(size.x - 245.0, size.y - 180.0)

func _select_weapon_from_wheel(pos: Vector2) -> void:
	var offset := pos - _weapon_wheel_center()
	if offset.length() > 150.0:
		_weapon_wheel_open = false
		queue_redraw()
		return
	var angle := fposmod(offset.angle() + TAU, TAU)
	var sector := int(floor(angle / (TAU / float(WEAPON_SLOT_NAMES.size())))) % WEAPON_SLOT_NAMES.size()
	if not bool(_weapon_slot_available[sector]):
		_weapon_wheel_open = false
		queue_redraw()
		return
	_selected_weapon_slot = sector
	weapon_selected.emit(_selected_weapon_slot)
	_weapon_wheel_open = false
	queue_redraw()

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
	if _weapon_wheel_open:
		_select_weapon_from_wheel(pos)
	elif _run_rect().has_point(pos):
		_run_id = index
		_run_down = true
		run_changed.emit(true)
	elif _jump_rect().has_point(pos):
		_jump_id = index
		jump_pressed.emit()
	elif _fire_rect().has_point(pos):
		_weapon_fire_id = index
		if _selected_weapon_slot == 3:
			grenade_pressed.emit()
		else:
			weapon_fire_pressed.emit()
	elif _reload_rect().has_point(pos):
		weapon_reload_pressed.emit()
	elif _weapon_cycle_rect().has_point(pos):
		_weapon_wheel_open = true
		weapon_cycle_pressed.emit()
		queue_redraw()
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
	elif index == _jump_id:
		_jump_id = -1
	elif index == _weapon_fire_id:
		_weapon_fire_id = -1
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
	var jump_center := _jump_rect().get_center()
	draw_circle(jump_center, 48.0, Color(0.04, 0.07, 0.10, 0.62))
	draw_arc(jump_center, 48.0, 0.0, TAU, 40, Color(0.48, 0.78, 0.98, 0.9), 3.0)
	draw_string(ThemeDB.fallback_font, jump_center + Vector2(-31, 7), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.9, 0.96, 1.0))
	_draw_action_button(_fire_rect(), "FIRE", Color(0.62, 0.16, 0.12, 0.82))
	_draw_action_button(_reload_rect(), "RELOAD", Color(0.12, 0.30, 0.42, 0.82))
	_draw_action_button(_weapon_cycle_rect(), "WEAPON", Color(0.20, 0.28, 0.36, 0.88))
	if _weapon_wheel_open:
		_draw_weapon_wheel()

func _draw_weapon_wheel() -> void:
	var center := _weapon_wheel_center()
	var radius := 145.0
	var count := WEAPON_SLOT_NAMES.size()
	draw_circle(center, radius + 8.0, Color(0.015, 0.025, 0.04, 0.84))
	for i in range(count):
		var start_angle := float(i) * TAU / float(count)
		var end_angle := float(i + 1) * TAU / float(count)
		var points := PackedVector2Array([center])
		for step in range(13):
			var a := lerpf(start_angle, end_angle, float(step) / 12.0)
			points.append(center + Vector2(cos(a), sin(a)) * radius)
		var available := bool(_weapon_slot_available[i])
		var tint := Color(0.27, 0.34, 0.40, 0.96) if available else Color(0.12, 0.14, 0.17, 0.96)
		if i == _selected_weapon_slot:
			tint = Color(0.46, 0.29, 0.13, 0.98) if available else Color(0.25, 0.18, 0.12, 0.98)
		draw_colored_polygon(points, tint)
		draw_arc(center, radius, start_angle, end_angle, 24, Color(0.94, 0.78, 0.48, 0.95), 2.0)
		var mid := (start_angle + end_angle) * 0.5
		var label := WEAPON_SLOT_NAMES[i] if available else WEAPON_SLOT_NAMES[i] + " •"
		var font_size := 13 if label.length() > 6 else 15
		var label_pos := center + Vector2(cos(mid), sin(mid)) * 91.0
		var width := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(ThemeDB.fallback_font, label_pos - Vector2(width * 0.5, -5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.96, 0.86))
	draw_circle(center, 30.0, Color(0.05, 0.08, 0.11, 0.98))
	draw_arc(center, 30.0, 0.0, TAU, 32, Color(0.96, 0.80, 0.48), 2.0)
	var current := WEAPON_SLOT_NAMES[_selected_weapon_slot]
	var width := ThemeDB.fallback_font.get_string_size(current, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(ThemeDB.fallback_font, center - Vector2(width * 0.5, -4.0), current, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

func set_weapon_slot_available(slot: int, available: bool) -> void:
	if slot < 0 or slot >= _weapon_slot_available.size():
		return
	_weapon_slot_available[slot] = available
	queue_redraw()

func get_selected_weapon_name() -> String:
	return WEAPON_SLOT_NAMES[_selected_weapon_slot]

func _draw_action_button(rect: Rect2, caption: String, tint: Color) -> void:
	var center := rect.get_center()
	var radius := minf(rect.size.x, rect.size.y) * 0.5
	draw_circle(center, radius, tint)
	draw_arc(center, radius, 0.0, TAU, 40, Color(0.95, 0.82, 0.60, 0.9), 2.5)
	var font_size := 16 if caption.length() <= 5 else 12
	var text_width := ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(ThemeDB.fallback_font, center + Vector2(-text_width * 0.5, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.96, 0.88))


func _build_phone_ui() -> void:
	_phone_button = Button.new()
	_phone_button.text = "PHONE"
	_phone_button.position = Vector2(size.x - 156.0, size.y - 82.0)
	_phone_button.size = Vector2(132.0, 56.0)
	_phone_button.add_theme_font_size_override("font_size", 20)
	_phone_button.add_theme_color_override("font_color", Color(1.0,0.91,0.72))
	_phone_button.add_theme_stylebox_override("normal", _phone_style(Color(0.08,0.12,0.18,0.92)))
	_phone_button.pressed.connect(_toggle_phone)
	add_child(_phone_button)

	_phone_panel = PanelContainer.new()
	_phone_panel.name = "GCSPhonePanel"
	_phone_panel.position = Vector2(maxf(8.0, size.x - 390.0), 12.0)
	_phone_panel.size = Vector2(374.0, minf(330.0, size.y - 24.0))
	_phone_panel.visible = false
	_phone_panel.add_theme_stylebox_override("panel", _phone_style(Color(0.025,0.045,0.07,0.97)))
	add_child(_phone_panel)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 7)
	_phone_panel.add_child(shell)
	var heading := Label.new()
	heading.text = "ANGEL VALLEY  •  PHONE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", Color(0.96,0.77,0.43))
	shell.add_child(heading)
	_phone_status = Label.new()
	_phone_status.text = "Connected  •  Choose an app"
	_phone_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_status.add_theme_font_size_override("font_size", 12)
	_phone_status.add_theme_color_override("font_color", Color(0.75,0.82,0.88))
	shell.add_child(_phone_status)
	_phone_content = VBoxContainer.new()
	_phone_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(_phone_content)
	_show_phone_home()
	var close := Button.new()
	close.text = "CLOSE PHONE"
	close.custom_minimum_size = Vector2(0, 34)
	close.pressed.connect(_toggle_phone)
	shell.add_child(close)

func _phone_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.72,0.55,0.30,0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

func _clear_phone_content() -> void:
	for child in _phone_content.get_children():
		child.queue_free()

func _phone_app_button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 62)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.94,0.95,0.97))
	button.add_theme_stylebox_override("normal", _phone_style(Color(0.10,0.15,0.21,0.98)))
	button.add_theme_stylebox_override("hover", _phone_style(Color(0.20,0.28,0.35,0.98)))
	button.pressed.connect(action)
	parent.add_child(button)

func _phone_action_button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 35)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	parent.add_child(button)

func _show_phone_home() -> void:
	_clear_phone_content()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	_phone_content.add_child(grid)
	_phone_app_button(grid, "☎  Dialer", _show_dialer)
	_phone_app_button(grid, "🚘  Cars", _show_cars)
	_phone_app_button(grid, "✈  Aircraft", _show_aircraft)
	_phone_app_button(grid, "⚙  Settings", _show_settings)
	_phone_app_button(grid, "▣  Gallery", _show_gallery)
	_phone_app_button(grid, "♟  Bodyguards", _show_bodyguards)
	_phone_app_button(grid, "⌖  Map", _show_map)

func _add_back_button() -> void:
	_phone_action_button(_phone_content, "← HOME", _show_phone_home)

func _show_dialer() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "DIALER  •  ENTER VEHICLE CODE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_content.add_child(title)
	_dial_input = LineEdit.new()
	_dial_input.placeholder_text = "Type number, e.g. 1000"
	_dial_input.max_length = 8
	_dial_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_phone_content.add_child(_dial_input)
	_phone_action_button(_phone_content, "CALL / SPAWN", _call_dial_code)
	_add_back_button()

func _call_dial_code() -> void:
	if _dial_input == null:
		return
	var code := _dial_input.text.strip_edges()
	var imported_code_map := {
		"1000": 0,
		"1001": 1,
		"1002": 2,
		"1003": 3,
		"1004": 4
	}
	if imported_code_map.has(code):
		var item: Dictionary = IMPORTED_CARS[int(imported_code_map[code])]
		_spawn_imported_car(str(item.path), str(item.name))
		return
	if code == "100" or code == "101":
		_phone_status.text = "Police vehicle model is not added yet"
		return
	if code.begins_with("100") or code.begins_with("111"):
		_phone_status.text = "This car code will activate after its model is added"
		return
	var fleet := _get_world_node("CityVehicleFleet")
	var hero := _get_hero()
	if fleet == null or hero == null:
		_phone_status.text = "Vehicle service unavailable"
		return
	match code:
		"2000":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_bike", 8), fleet.call("get_bike_name", 8))
		"2001":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_bike", 14), fleet.call("get_bike_name", 14))
		"3000":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_helicopter", 0), "Helicopter")
		"3001":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_aircraft", 0), "Private Jet")
		"3002":
			_spawn_imported_car("res://converted_assets/ORCA_fighter_jet.glb", "ORCA Fighter Jet")
		"4000":
			_spawn_imported_car("res://converted_assets/V07_Armored_Vehicle.glb", "V-07 Armored Utility Vehicle")
		_:
			_phone_status.text = "Invalid Number"

func _spawn_procedural_vehicle(fleet: Node, hero: Node3D, vehicle: Node3D, label: String) -> void:
	fleet.add_child(vehicle)
	vehicle.global_position = hero.global_position - hero.global_transform.basis.z * 5.0 + hero.global_transform.basis.x * 3.0
	vehicle.global_rotation = hero.global_rotation
	_last_spawned_vehicle = vehicle
	_phone_status.text = label + " delivered"

func _show_cars() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "AVAILABLE CARS  •  TAP TO DELIVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_content.add_child(title)
	for item in IMPORTED_CARS:
		var button := Button.new()
		button.text = str(item.name)
		button.custom_minimum_size = Vector2(0, 35)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_spawn_imported_car.bind(str(item.path), str(item.name)))
		_phone_content.add_child(button)
	_add_back_button()

func _show_aircraft() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "AIRCRAFT  •  TAP TO DELIVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_content.add_child(title)
	for item in IMPORTED_AIRCRAFT:
		var button := Button.new()
		button.text = str(item.name)
		button.custom_minimum_size = Vector2(0, 35)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_spawn_imported_car.bind(str(item.path), str(item.name)))
		_phone_content.add_child(button)
	for item in SPECIAL_VEHICLES:
		var button := Button.new()
		button.text = str(item.name)
		button.custom_minimum_size = Vector2(0, 35)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_spawn_imported_car.bind(str(item.path), str(item.name)))
		_phone_content.add_child(button)
	_add_back_button()

func _spawn_imported_car(path: String, label: String) -> void:
	var packed := load(path) as PackedScene
	var hero := _get_hero()
	if packed == null or hero == null:
		_phone_status.text = "Car model not ready: " + label
		return
	var car := packed.instantiate() as Node3D
	if car == null:
		_phone_status.text = "Invalid 3D car scene: " + label
		return
	get_tree().current_scene.add_child(car)
	car.global_position = hero.global_position - hero.global_transform.basis.z * 5.0 + hero.global_transform.basis.x * 3.0
	car.global_rotation = hero.global_rotation
	_last_spawned_vehicle = car
	_phone_status.text = label + " delivered"

func _show_settings() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "VEHICLE MODIFICATION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_content.add_child(title)
	_phone_action_button(_phone_content, "Paint: Red", _paint_red)
	_phone_action_button(_phone_content, "Paint: Blue", _paint_blue)
	_phone_action_button(_phone_content, "Paint: Black", _paint_black)
	_phone_action_button(_phone_content, "Paint: White", _paint_white)
	var note := Label.new()
	note.text = "Spawn a car first. More upgrades can be added later."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	_phone_content.add_child(note)
	_add_back_button()

func _apply_vehicle_paint(color: Color) -> void:
	if not is_instance_valid(_last_spawned_vehicle):
		_phone_status.text = "First spawn a car from Cars or Dialer"
		return
	_repaint_node(_last_spawned_vehicle, color)
	_phone_status.text = "Vehicle paint updated"

func _repaint_node(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = 0.55
		mat.roughness = 0.32
		mesh_node.material_override = mat
	for child in node.get_children():
		_repaint_node(child, color)

func _paint_red() -> void:
	_apply_vehicle_paint(Color(0.72,0.035,0.025))

func _paint_blue() -> void:
	_apply_vehicle_paint(Color(0.025,0.16,0.62))

func _paint_black() -> void:
	_apply_vehicle_paint(Color(0.025,0.03,0.04))

func _paint_white() -> void:
	_apply_vehicle_paint(Color(0.88,0.89,0.86))

func _show_gallery() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "GALLERY  •  HERO WARDROBE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_content.add_child(title)
	var note := Label.new()
	note.text = "Outfit changing will be enabled after compatible hero outfit models are added to the project. Current gallery assets are not clothing models."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phone_content.add_child(note)
	_add_back_button()

func _show_bodyguards() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "BODYGUARD SERVICE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_content.add_child(title)
	_phone_action_button(_phone_content, "Upgrade bodyguard level", _upgrade_bodyguards)
	_phone_action_button(_phone_content, "Call bodyguard team", _call_bodyguards)
	_add_back_button()

func _show_map() -> void:
	_clear_phone_content()
	var note := Label.new()
	note.text = "Angel Valley map screen will be connected here."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phone_content.add_child(note)
	_add_back_button()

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
