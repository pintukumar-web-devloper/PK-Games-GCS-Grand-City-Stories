extends Control
## Touch HUD: floating left joystick, right-side camera drag, and hold-to-run button.
signal move_changed(value: Vector2)
signal run_changed(value: bool)
signal jump_pressed
signal camera_dragged(delta: Vector2)
signal vehicle_interact_pressed
signal vehicle_brake_changed(pressed: bool)
## Abstract game HUD actions; connect these to the game's fictional inventory system.
signal weapon_fire_pressed
signal weapon_reload_pressed
signal weapon_cycle_pressed
signal weapon_selected(slot: int)
signal grenade_pressed

const WEAPON_SLOT_NAMES := ["FIST", "GLOCK 17", "AK-47", "M4", "RPG-7", "GRENADE"]

## UI inventory catalogue. Weapon actions remain visual-only.
const WEAPON_HUD_SLOTS := ["FIST", "GLOCK 17", "AK-47", "M4", "RPG-7", "GRENADE"]
const NAVY_SHIP_EQUIPMENT := ["RPG-7"]
const WEAPON_SCENE_PATHS := {
	1: ["res://assets/weapons/glock17.glb"],
	2: ["res://assets/weapons/ak47.glb"],
	3: ["res://assets/weapons/m4.glb"],
	4: ["res://assets/weapons/rpg7.glb"],
	5: ["res://assets/weapons/grenade.glb"]
}

var _joy_id := -1
var _camera_id := -1
var _run_id := -1
var _jump_id := -1
var _vehicle_brake_id := -1
var _weapon_fire_id := -1
var _weapon_wheel_open := false
var _selected_weapon_slot := 0
var _weapon_slot_available := [true, true, true, true, true, true]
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
var _vehicle_nearby := false
var _vehicle_driving := false
var _vehicle_speed_kph := 0.0
var _vehicle_gear := 1
var _mirror_vehicle: Node3D
var _mirror_cameras: Array[Camera3D] = []
var _mirror_viewports: Array[SubViewport] = []
var _mirror_frames: Array[PanelContainer] = []
var _mirror_elapsed := 0.0
const IMPORTED_CARS := [
	{
		"name": "Range Rover Sport 2018",
		"code": "1000",
		"path": "res://converted_assets/Range_Rover_Sports_2018_.FBX_.zip__Range_Rover_Sports_2018_.FBX.glb"
	},
	{"name": "Mercedes-Benz GLS 580", "code": "1001", "path": "res://Mercedes_Benz_GLS_580.glb"},
	{"name": "Black Car", "code": "1002", "path": "res://assets/vehicles/cars/black-car.glb"},
	{"name": "Luxury Limousine", "code": "1003", "path": "res://assets/vehicles/cars/luxury-limousine.glb"},
	{"name": "GT Race Car", "code": "1004", "path": "res://gt-race-car.glb"},
	{"name": "Supercar", "code": "1005", "path": "res://supercar.glb"},
	{"name": "Police Interceptor", "code": "0100", "path": "res://converted_assets/Police_Car_8.zip__Police_Car_8__Police_Car_8__Police_Car_8.glb"}
]
const IMPORTED_AIRCRAFT := [
	{"name": "ORCA Fighter Jet", "path": "res://converted_assets/ORCA_4.5GEN_JET.glb"}
]
const JOY_RADIUS := 76.0


func _ready() -> void:
	_refresh_weapon_availability()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()
	_build_phone_ui()
	_setup_live_mirrors()


func _process(delta: float) -> void:
	if _vehicle_driving and is_instance_valid(_mirror_vehicle):
		if _mirror_vehicle.has_method("get_speed_kph"):
			_vehicle_speed_kph = float(_mirror_vehicle.call("get_speed_kph"))
		if _mirror_vehicle.has_method("get_gear"):
			_vehicle_gear = int(_mirror_vehicle.call("get_gear"))
		queue_redraw()
	if not _vehicle_driving or not is_instance_valid(_mirror_vehicle):
		for viewport in _mirror_viewports:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_mirror_elapsed += delta
	if _mirror_elapsed < 0.08:
		return
	_mirror_elapsed = 0.0
	var vehicle_basis := _mirror_vehicle.global_transform.basis
	for index in range(_mirror_cameras.size()):
		var camera := _mirror_cameras[index]
		var local_position := Vector3((-1.0 if index == 0 else 1.0) * 0.95, 1.55, 0.0)
		var local_direction := Vector3((-1.0 if index == 0 else 1.0) * 0.55, 0.0, 1.0).normalized()
		if _mirror_vehicle.has_method("get_side_mirror_camera_position"):
			local_position = _mirror_vehicle.call("get_side_mirror_camera_position", index)
			local_direction = _mirror_vehicle.call("get_side_mirror_camera_direction", index)
		camera.global_position = _mirror_vehicle.global_transform * local_position
		var rear_direction := (vehicle_basis * local_direction).normalized()
		camera.look_at(camera.global_position + rear_direction * 32.0, Vector3.UP)
		_mirror_viewports[index].render_target_update_mode = SubViewport.UPDATE_ONCE


func _setup_live_mirrors() -> void:
	for index in range(2):
		var viewport := SubViewport.new()
		viewport.name = "Live_Side_Mirror_View_%d" % index
		viewport.size = Vector2i(224, 126)
		viewport.world_3d = get_viewport().world_3d
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(viewport)
		var camera := Camera3D.new()
		camera.name = "MirrorCamera"
		camera.fov = 78.0
		camera.far = 320.0
		viewport.add_child(camera)
		camera.current = true
		_mirror_viewports.append(viewport)
		_mirror_cameras.append(camera)

		var frame := PanelContainer.new()
		frame.name = "Side_Mirror_Frame_%d" % index
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.custom_minimum_size = Vector2(240.0, 154.0)
		frame.size = frame.custom_minimum_size
		frame.visible = false
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.025, 0.04, 0.055, 0.96)
		style.border_color = Color(0.82, 0.68, 0.44, 0.98)
		style.set_border_width_all(2)
		style.set_corner_radius_all(12)
		style.content_margin_left = 5.0
		style.content_margin_right = 5.0
		style.content_margin_top = 3.0
		style.content_margin_bottom = 4.0
		frame.add_theme_stylebox_override("panel", style)
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_theme_constant_override("separation", 2)
		frame.add_child(stack)
		var title := Label.new()
		title.text = "LEFT MIRROR" if index == 0 else "RIGHT MIRROR"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.add_theme_font_size_override("font_size", 12)
		title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.63))
		stack.add_child(title)
		var image := TextureRect.new()
		image.texture = viewport.get_texture()
		image.custom_minimum_size = Vector2(224.0, 126.0)
		image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		image.size_flags_vertical = Control.SIZE_EXPAND_FILL
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_SCALE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(image)
		add_child(frame)
		_mirror_frames.append(frame)


func set_mirror_vehicle(vehicle: Node3D) -> void:
	_mirror_vehicle = vehicle
	for frame in _mirror_frames:
		frame.visible = is_instance_valid(vehicle)
	_position_mirror_frames()


func _position_mirror_frames() -> void:
	if size.x <= 0.0:
		return
	var frame_width := 240.0
	var side_margin := 12.0
	_mirror_frames[0].position = Vector2(side_margin, 12.0)
	_mirror_frames[1].position = Vector2(maxf(side_margin, size.x - frame_width - side_margin), 12.0)


func _refresh_weapon_availability() -> void:
	_weapon_slot_available = [true, true, true, true, true, true]
	for slot in WEAPON_SCENE_PATHS.keys():
		for path in WEAPON_SCENE_PATHS[slot]:
			if ResourceLoader.exists(path):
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
	# Keep the inventory selector in the upper-right HUD area so it cannot
	# overlap FIRE or RELOAD on short landscape phone screens.
	return Rect2(size.x - 132.0, 12.0, 112.0, 56.0)


func _weapon_wheel_center() -> Vector2:
	return Vector2(size.x - 245.0, size.y - 180.0)


func _select_weapon_from_wheel(pos: Vector2) -> void:
	var offset := pos - _weapon_wheel_center()
	if offset.length() > 150.0:
		_weapon_wheel_open = false
		queue_redraw()
		return
	var angle := fposmod(offset.angle() + TAU, TAU)
	var sector := (
		int(floor(angle / (TAU / float(WEAPON_SLOT_NAMES.size())))) % WEAPON_SLOT_NAMES.size()
	)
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
		if _vehicle_driving or _vehicle_nearby:
			vehicle_interact_pressed.emit()
		else:
			jump_pressed.emit()
	elif _fire_rect().has_point(pos):
		if _vehicle_driving:
			_vehicle_brake_id = index
			vehicle_brake_changed.emit(true)
		else:
			_weapon_fire_id = index
			if _selected_weapon_slot == 5:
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
	elif index == _vehicle_brake_id:
		_vehicle_brake_id = -1
		vehicle_brake_changed.emit(false)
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
	draw_circle(
		run_center,
		61.0,
		Color(0.36, 0.19, 0.07, 0.78) if _run_down else Color(0.04, 0.07, 0.10, 0.62)
	)
	draw_arc(run_center, 61.0, 0.0, TAU, 48, Color(1.0, 0.78, 0.40, 0.9), 3.0)
	draw_string(
		ThemeDB.fallback_font,
		run_center + Vector2(-29, 7),
		"RUN",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		22,
		Color(1.0, 0.95, 0.83)
	)
	var jump_center := _jump_rect().get_center()
	draw_circle(jump_center, 48.0, Color(0.04, 0.07, 0.10, 0.62))
	draw_arc(jump_center, 48.0, 0.0, TAU, 40, Color(0.48, 0.78, 0.98, 0.9), 3.0)
	var interaction_label := "EXIT" if _vehicle_driving else ("ENTER" if _vehicle_nearby else "JUMP")
	draw_string(ThemeDB.fallback_font, jump_center + Vector2(-31, 7), interaction_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.96, 1.0))
	_draw_action_button(_fire_rect(), "BRAKE / DRIFT" if _vehicle_driving else "FIRE", Color(0.62, 0.16, 0.12, 0.82))
	if _vehicle_driving:
		_draw_vehicle_speedometer()
	else:
		_draw_action_button(_reload_rect(), "RELOAD", Color(0.12, 0.30, 0.42, 0.82))
		_draw_action_button(_weapon_cycle_rect(), "WEAPON", Color(0.20, 0.28, 0.36, 0.88))
	if _weapon_wheel_open:
		_draw_weapon_wheel()


func _draw_vehicle_speedometer() -> void:
	var center := Vector2(size.x - 112.0, 112.0)
	var radius := 76.0
	draw_circle(center, radius + 8.0, Color(0.015, 0.025, 0.035, 0.82))
	draw_arc(center, radius, deg_to_rad(135.0), deg_to_rad(405.0), 64, Color(0.86, 0.72, 0.48, 0.96), 5.0)
	var speed_value := clampf(_vehicle_speed_kph, 0.0, 320.0)
	for tick in range(9):
		var angle := deg_to_rad(135.0 + float(tick) / 8.0 * 270.0)
		var outer := center + Vector2(cos(angle), sin(angle)) * 66.0
		var inner := center + Vector2(cos(angle), sin(angle)) * 57.0
		draw_line(inner, outer, Color(0.96, 0.90, 0.76, 0.95), 2.0)
	var needle_angle := deg_to_rad(135.0 + speed_value / 320.0 * 270.0)
	var needle_end := center + Vector2(cos(needle_angle), sin(needle_angle)) * 49.0
	draw_line(center, needle_end, Color(0.96, 0.30, 0.20, 1.0), 3.5)
	draw_circle(center, 6.0, Color(0.98, 0.88, 0.68, 1.0))
	var speed_text := str(int(round(_vehicle_speed_kph)))
	var text_width := ThemeDB.fallback_font.get_string_size(speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	draw_string(ThemeDB.fallback_font, center + Vector2(-text_width * 0.5, 25.0), speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(1.0, 0.97, 0.88))
	var unit_width := ThemeDB.fallback_font.get_string_size("km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(ThemeDB.fallback_font, center + Vector2(-unit_width * 0.5, 43.0), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 0.84, 0.88))
	var gear_text := "GEAR " + str(_vehicle_gear)
	draw_string(ThemeDB.fallback_font, center + Vector2(-25.0, 61.0), gear_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.96, 0.78, 0.48))

func set_vehicle_context(can_enter: bool, driving: bool, speed_kph: float = 0.0, gear: int = 1) -> void:
	_vehicle_nearby = can_enter
	_vehicle_driving = driving
	_vehicle_speed_kph = speed_kph
	_vehicle_gear = gear
	if driving:
		_weapon_wheel_open = false
	queue_redraw()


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
		var label: String = WEAPON_SLOT_NAMES[i] if available else WEAPON_SLOT_NAMES[i] + " •"
		var font_size := 13 if label.length() > 6 else 15
		var label_pos := center + Vector2(cos(mid), sin(mid)) * 91.0
		var width := (
			ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		)
		draw_string(
			ThemeDB.fallback_font,
			label_pos - Vector2(width * 0.5, -5.0),
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			Color(1.0, 0.96, 0.86)
		)
	draw_circle(center, 30.0, Color(0.05, 0.08, 0.11, 0.98))
	draw_arc(center, 30.0, 0.0, TAU, 32, Color(0.96, 0.80, 0.48), 2.0)
	var current: String = WEAPON_SLOT_NAMES[_selected_weapon_slot]
	var width := ThemeDB.fallback_font.get_string_size(current, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(
		ThemeDB.fallback_font,
		center - Vector2(width * 0.5, -4.0),
		current,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		Color.WHITE
	)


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
	var text_width := (
		ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	)
	draw_string(
		ThemeDB.fallback_font,
		center + Vector2(-text_width * 0.5, 5),
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color(1.0, 0.96, 0.88)
	)


func _build_phone_ui() -> void:
	_phone_button = Button.new()
	_phone_button.text = "▣  PHONE"
	_phone_button.position = Vector2(size.x - 174.0, size.y - 84.0)
	_phone_button.size = Vector2(150.0, 58.0)
	_phone_button.add_theme_font_size_override("font_size", 19)
	_phone_button.add_theme_color_override("font_color", Color(1.0, 0.91, 0.72))
	_phone_button.add_theme_stylebox_override("normal", _phone_style(Color(0.055, 0.10, 0.16, 0.96)))
	_phone_button.add_theme_stylebox_override("hover", _phone_style(Color(0.13, 0.20, 0.28, 0.98)))
	_phone_button.pressed.connect(_toggle_phone)
	add_child(_phone_button)

	_phone_panel = PanelContainer.new()
	_phone_panel.name = "GCSPhonePanel"
	_phone_panel.position = Vector2(maxf(8.0, size.x - 500.0), 12.0)
	_phone_panel.size = Vector2(480.0, minf(590.0, size.y - 24.0))
	_phone_panel.visible = false
	_phone_panel.add_theme_stylebox_override("panel", _phone_style(Color(0.018, 0.032, 0.052, 0.985)))
	add_child(_phone_panel)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 9)
	_phone_panel.add_child(shell)
	var heading := Label.new()
	heading.text = "PK  •  ANGEL VALLEY MOBILE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 21)
	heading.add_theme_color_override("font_color", Color(0.98, 0.78, 0.43))
	shell.add_child(heading)
	var subheading := Label.new()
	subheading.text = "CITY SERVICES  /  PERSONAL DEVICE"
	subheading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subheading.add_theme_font_size_override("font_size", 10)
	subheading.add_theme_color_override("font_color", Color(0.55, 0.70, 0.80))
	shell.add_child(subheading)
	_phone_status = Label.new()
	_phone_status.text = "● CONNECTED     Choose an application"
	_phone_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_status.add_theme_font_size_override("font_size", 12)
	_phone_status.add_theme_color_override("font_color", Color(0.70, 0.88, 0.78))
	shell.add_child(_phone_status)
	var content_scroll := ScrollContainer.new()
	content_scroll.name = "PhoneAppScroll"
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(content_scroll)
	_phone_content = VBoxContainer.new()
	_phone_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phone_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_phone_content.add_theme_constant_override("separation", 8)
	content_scroll.add_child(_phone_content)
	_show_phone_home()
	var close := Button.new()
	close.text = "CLOSE PHONE"
	close.custom_minimum_size = Vector2(0, 40)
	close.add_theme_font_size_override("font_size", 14)
	close.pressed.connect(_toggle_phone)
	shell.add_child(close)


func _phone_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.72, 0.55, 0.30, 0.95)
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
	button.add_theme_color_override("font_color", Color(0.94, 0.95, 0.97))
	button.add_theme_stylebox_override("normal", _phone_style(Color(0.10, 0.15, 0.21, 0.98)))
	button.add_theme_stylebox_override("hover", _phone_style(Color(0.20, 0.28, 0.35, 0.98)))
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
	var welcome := Label.new()
	welcome.text = "GOOD DAY, DRIVER"
	welcome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	welcome.add_theme_font_size_override("font_size", 18)
	welcome.add_theme_color_override("font_color", Color(0.96, 0.91, 0.80))
	_phone_content.add_child(welcome)
	var hint := Label.new()
	hint.text = "Quick access to your vehicles and city services"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.62, 0.72, 0.80))
	_phone_content.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_phone_content.add_child(grid)
	_phone_app_button(grid, "🚘  CARS", _show_cars)
	_phone_app_button(grid, "☎  DIALER", _show_dialer)
	_phone_app_button(grid, "✈  AIRCRAFT", _show_aircraft)
	_phone_app_button(grid, "⌖  CITY MAP", _show_map)
	_phone_app_button(grid, "⚙  GARAGE", _show_settings)
	_phone_app_button(grid, "▣  GALLERY", _show_gallery)
	_phone_app_button(grid, "♟  BODYGUARDS", _show_bodyguards)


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
	var imported_code_map := {"1000": 0, "1001": 1, "1002": 2, "1003": 3, "1004": 4, "1005": 5, "0100": 6}
	if imported_code_map.has(code):
		var item: Dictionary = IMPORTED_CARS[int(imported_code_map[code])]
		_spawn_imported_car(str(item.path), str(item.name))
		return
	if code == "100" or code == "101":
		_spawn_imported_car(str(IMPORTED_CARS[6].path), str(IMPORTED_CARS[6].name))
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
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_bike", 8), fleet.call("get_bike_name", 8), true)
		"2001":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_bike", 14), fleet.call("get_bike_name", 14), true)
		"3000":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_helicopter", 0), "Helicopter")
		"3001":
			_spawn_procedural_vehicle(fleet, hero, fleet.call("create_aircraft", 0), "Private Jet")
		"3002":
			_spawn_imported_car("res://converted_assets/ORCA_4.5GEN_JET.glb", "ORCA Fighter Jet")
		_:
			_phone_status.text = "Invalid Number"

func _spawn_procedural_vehicle(fleet: Node, hero: Node3D, vehicle: Node3D, label: String, is_bike: bool = false) -> void:
	if label.contains("Helicopter") or label.contains("Jet"):
		fleet.add_child(vehicle)
		vehicle.global_position = (
			hero.global_position
			- hero.global_transform.basis.z * 5.0
			+ hero.global_transform.basis.x * 3.0
		)
		vehicle.global_rotation = hero.global_rotation
		_last_spawned_vehicle = vehicle
		_phone_status.text = label + " delivered"
		return
	var drivable := _make_drivable_vehicle(vehicle, label, is_bike)
	fleet.add_child(drivable)
	drivable.global_position = (
		hero.global_position
		- hero.global_transform.basis.z * 5.0
		+ hero.global_transform.basis.x * 3.0
	)
	drivable.global_rotation = hero.global_rotation
	_last_spawned_vehicle = drivable
	_phone_status.text = label + " delivered"


func _show_cars() -> void:
	_clear_phone_content()
	var title := Label.new()
	title.text = "VEHICLE SHOWROOM  •  DELIVERY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	_phone_content.add_child(title)
	var note := Label.new()
	note.text = "Select a vehicle to deliver it near your character. Enter the vehicle to drive."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	_phone_content.add_child(note)
	for item in IMPORTED_CARS:
		var button := Button.new()
		button.text = "%s     CODE %s" % [str(item.name), str(item.code)]
		button.custom_minimum_size = Vector2(0, 43)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_stylebox_override("normal", _phone_style(Color(0.075, 0.13, 0.19, 0.98)))
		button.add_theme_stylebox_override("hover", _phone_style(Color(0.15, 0.23, 0.30, 0.98)))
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
	if label.contains("Jet"):
		get_tree().current_scene.add_child(car)
		car.global_position = (
			hero.global_position
			- hero.global_transform.basis.z * 5.0
			+ hero.global_transform.basis.x * 3.0
		)
		car.global_rotation = hero.global_rotation
		_last_spawned_vehicle = car
	else:
		var drivable := _make_drivable_vehicle(car, label)
		get_tree().current_scene.add_child(drivable)
		drivable.global_position = (
			hero.global_position
			- hero.global_transform.basis.z * 5.0
			+ hero.global_transform.basis.x * 3.0
		)
		drivable.global_rotation = hero.global_rotation
		_last_spawned_vehicle = drivable
	_phone_status.text = label + " delivered"

func _make_drivable_vehicle(model: Node3D, label: String, is_bike_override: bool = false) -> CharacterBody3D:
	var vehicle := CharacterBody3D.new()
	vehicle.name = "PlayerVehicle_" + label.replace(" ", "_")
	var controller_script := load("res://scripts/world/gcs_drivable_vehicle.gd") as Script
	if controller_script == null:
		push_warning("GCS vehicle controller script could not be loaded.")
	else:
		vehicle.set_script(controller_script)
	vehicle.set("vehicle_name", label)
	var normalized := label.to_lower()
	var is_bike := is_bike_override or normalized.contains("bike") or normalized.contains("motorcycle")
	vehicle.set("sport_bike", is_bike)
	vehicle.set("game_grip", 1.18 if is_bike else 1.0)
	vehicle.set("game_steering_response", 1.12 if is_bike else 0.92)
	vehicle.set("handbrake_grip", 0.38 if not is_bike else 0.72)
	if normalized.contains("electric"):
		vehicle.set("electric_drive", true)
		vehicle.set("engine_cylinders", 2)
		vehicle.set("engine_idle_rpm", 500.0)
		vehicle.set("engine_redline_rpm", 9000.0)
		vehicle.set("game_speed_limit_kph", 190.0)
	elif normalized.contains("gls 580"):
		vehicle.set("engine_cylinders", 8)
		vehicle.set("engine_idle_rpm", 700.0)
		vehicle.set("engine_redline_rpm", 6200.0)
		vehicle.set("game_speed_limit_kph", 250.0)
		vehicle.set("game_acceleration_mps2", 5.7)
		vehicle.set("game_brake_deceleration_mps2", 9.0)
		vehicle.set("game_grip", 1.08)
		vehicle.set("game_steering_response", 0.88)
	elif normalized.contains("range rover"):
		vehicle.set("engine_cylinders", 6)
		vehicle.set("engine_idle_rpm", 800.0)
		vehicle.set("engine_redline_rpm", 6500.0)
		vehicle.set("game_speed_limit_kph", 210.0)
		vehicle.set("game_acceleration_mps2", 4.0)
		vehicle.set("game_brake_deceleration_mps2", 8.8)
		vehicle.set("game_grip", 1.12)
		vehicle.set("game_steering_response", 0.82)
	elif is_bike:
		var bike_cylinders := 4 if normalized.contains("superbike") or normalized.contains("track") else (2 if normalized.contains("650") or normalized.contains("cruiser") or normalized.contains("cafe") or normalized.contains("touring") else 1)
		var bike_top_speed := 265.0 if bike_cylinders == 4 else (185.0 if normalized.contains("sport") or normalized.contains("naked") else (155.0 if normalized.contains("touring") or normalized.contains("adventure") or normalized.contains("cruiser") else (105.0 if normalized.contains("scooter") or normalized.contains("commuter") or normalized.contains("delivery") else 145.0)))
		vehicle.set("engine_cylinders", bike_cylinders)
		vehicle.set("engine_idle_rpm", 1250.0 if bike_cylinders == 4 else 1000.0)
		vehicle.set("engine_redline_rpm", 12500.0 if bike_cylinders == 4 else 9000.0)
		vehicle.set("game_speed_limit_kph", bike_top_speed)
		vehicle.set("game_acceleration_mps2", 5.8 if bike_cylinders == 4 else 3.8)
		vehicle.set("game_brake_deceleration_mps2", 9.8)
		vehicle.set("game_grip", 1.24 if bike_cylinders == 4 else 1.16)
		vehicle.set("game_steering_response", 1.18)
	elif normalized.contains("race") or normalized.contains("supercar"):
		vehicle.set("engine_cylinders", 8)
		vehicle.set("engine_idle_rpm", 950.0)
		vehicle.set("engine_redline_rpm", 8500.0)
		vehicle.set("game_speed_limit_kph", 280.0)
		vehicle.set("game_acceleration_mps2", 7.0)
		vehicle.set("game_brake_deceleration_mps2", 10.2)
		vehicle.set("game_grip", 1.28)
		vehicle.set("game_steering_response", 1.02)
	elif normalized.contains("limousine"):
		vehicle.set("engine_cylinders", 8)
		vehicle.set("engine_redline_rpm", 6000.0)
		vehicle.set("game_speed_limit_kph", 170.0)
	else:
		vehicle.set("game_speed_limit_kph", 165.0)
	var collision := CollisionShape3D.new()
	collision.name = "VehicleCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.25, 4.4) if not is_bike else Vector3(0.9, 1.4, 2.5)
	collision.shape = shape
	collision.position.y = 0.72 if not is_bike else 0.82
	vehicle.add_child(collision)
	model.name = "VehicleVisual"
	vehicle.add_child(model)
	return vehicle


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
	_apply_vehicle_paint(Color(0.72, 0.035, 0.025))


func _paint_blue() -> void:
	_apply_vehicle_paint(Color(0.025, 0.16, 0.62))


func _paint_black() -> void:
	_apply_vehicle_paint(Color(0.025, 0.03, 0.04))


func _paint_white() -> void:
	_apply_vehicle_paint(Color(0.88, 0.89, 0.86))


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
	var map_system := _get_world_node("AngelValleyMapSystem")
	if map_system == null or not map_system.has_method("_toggle_map"):
		_phone_status.text = "Angel Valley map service unavailable"
		return
	map_system.call("_toggle_map")
	_phone_status.text = "Angel Valley map opened"
	_phone_panel.visible = false
	_phone_button.text = "▣  PHONE"


func _toggle_phone() -> void:
	_phone_panel.visible = not _phone_panel.visible
	_phone_button.text = "✕  CLOSE" if _phone_panel.visible else "▣  PHONE"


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
	_phone_status.text = (
		"Bodyguards active: " + str(guards.call("get_active_guard_count")) + " / 20"
	)


func _call_bodyguards() -> void:
	var guards := _get_world_node("PlayerBodyguardEscort")
	if guards == null or not guards.has_method("set_guard_level"):
		_phone_status.text = "Bodyguard service unavailable"
		return
	guards.call("set_guard_level", _bodyguard_level)
	_phone_status.text = "Bodyguard team called"
