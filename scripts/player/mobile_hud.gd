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
const JOY_RADIUS := 76.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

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
