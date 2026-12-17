extends CharacterBody3D
## First integrated GCS hero controller. Uses keyboard/gamepad now; touch joystick is next input milestone.

@export var move_speed: float = 5.0
@export var acceleration: float = 18.0
@export var gravity: float = 18.0
@export var camera_sensitivity: float = 0.006
@onready var camera_pivot: Node3D = $CameraPivot
@onready var visual: Node3D = $HeroVisual

var camera_yaw: float = 0.0
var camera_pitch: float = -0.18
var look_touch_index: int = -1

func _ready() -> void:
	camera_yaw = rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventScreenDrag:
		camera_yaw -= event.relative.x * camera_sensitivity
		camera_pitch = clampf(camera_pitch - event.relative.y * camera_sensitivity, -0.75, 0.25)
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _rotate_camera(delta: Vector2) -> void:
	camera_yaw -= delta.x * camera_sensitivity
	camera_pitch = clampf(camera_pitch - delta.y * camera_sensitivity, -0.75, 0.25)
	_update_camera()

func _update_camera() -> void:
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)

func _physics_process(delta: float) -> void:
	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_2d == Vector2.ZERO:
		input_2d = Vector2(
			float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
			float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
		)
	var basis := camera_pivot.global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_2d.x + forward * -input_2d.y).normalized()
	var target := direction * move_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if direction.length_squared() > 0.01:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), delta * 10.0)
