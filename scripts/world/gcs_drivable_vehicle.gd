extends CharacterBody3D
class_name GCSDrivableVehicle
## Lightweight arcade vehicle physics and synthesized engine audio for mobile builds.
signal gear_changed(gear: int)

@export var vehicle_name := "Vehicle"
@export_range(15.0, 260.0, 1.0) var game_speed_limit_kph := 150.0
@export_range(2, 12, 1) var engine_cylinders := 4
@export_range(500.0, 3000.0, 50.0) var engine_idle_rpm := 850.0
@export_range(3000.0, 14000.0, 100.0) var engine_redline_rpm := 6200.0
@export var sport_bike := false
@export var electric_drive := false
@export var engine_audio_enabled := true

## Tunable game-side estimates; these are not a certified vehicle simulation.
@export_range(1.0, 10.0, 0.1) var game_acceleration_mps2 := 4.0
@export_range(4.0, 12.0, 0.1) var game_brake_deceleration_mps2 := 8.5
@export_range(0.1, 1.5, 0.05) var game_rolling_drag_mps2 := 0.4
@export_range(0.2, 2.0, 0.05) var game_grip := 1.0
@export_range(0.5, 1.8, 0.05) var game_steering_response := 1.0
@export_range(0.2, 1.0, 0.05) var handbrake_grip := 0.42
const STEERING_RATE := 0.92
const REVERSE_SPEED_KPH := 28.0

var _driver: Node3D
var _brake_pressed := false
var _engine_idle_player: AudioStreamPlayer3D
var _engine_rev_player: AudioStreamPlayer3D
var _audio_ready := false
var _engine_rpm := 850.0
var _shift_from_gear := 1
var _shift_blend := 0.0
var _bike_visual: Node3D
var _visual_rest_rotation := Vector3.ZERO
const ENGINE_CAR_AUDIO := "res://assets/audio/vehicles/freesound_community-car-engine-71198.mp3"
const ENGINE_BIKE_AUDIO := "res://assets/audio/vehicles/freesound_community-car-engine-revving-94831.mp3"
const ENGINE_IDLE_AUDIO := "res://assets/audio/vehicles/freesound_community-car-engine-start-idle-and-revving-33510.mp3"
var _throttle := 0.0
var _gear := 1
var _shift_cooldown := 0.0
var _driver_door_nodes: Array[Node3D] = []
var _door_rest_rotations: Dictionary = {}
var _dust_emitters: Array[GPUParticles3D] = []
var _dust_material: ParticleProcessMaterial
var _surface_check_elapsed := 0.0
var _drift_active := false
var _lateral_speed := 0.0
var _drift_intensity := 0.0
var _visual_bounds := AABB(Vector3.ZERO, Vector3.ONE)
var _has_visual_bounds := false
var _cinematic_visual_motion: Node

func _ready() -> void:
	add_to_group("drivable_vehicle")
	_find_driver_doors(self)
	_cache_visual_bounds(self, Transform3D.IDENTITY)
	_setup_engine_audio()
	_setup_cinematic_visual_motion()
	_setup_wheel_dust()
	if sport_bike:
		_bike_visual = get_node_or_null("VehicleVisual") as Node3D
		if _bike_visual == null and get_child_count() > 0:
			_bike_visual = get_child(0) as Node3D
		if _bike_visual != null:
			_visual_rest_rotation = _bike_visual.rotation

func _setup_cinematic_visual_motion() -> void:
	var motion_script := load("res://scripts/animation/gcs_cinematic_vehicle_motion.gd") as Script
	if motion_script == null:
		push_warning("GCS cinematic vehicle motion could not be loaded.")
		return
	_cinematic_visual_motion = Node.new()
	_cinematic_visual_motion.name = "GCSCinematicVehicleMotion"
	_cinematic_visual_motion.set_script(motion_script)
	_cinematic_visual_motion.set("visual_path", NodePath("../VehicleVisual"))
	add_child(_cinematic_visual_motion)

func set_driver(driver: Node3D) -> void:
	_driver = driver

func set_brake_pressed(pressed: bool) -> void:
	_brake_pressed = pressed

func get_driver() -> Node3D:
	return _driver

func get_speed_kph() -> float:
	# Ground speed only; ignore vertical bounce.
	return Vector2(velocity.x, velocity.z).length() * 3.6

func get_gear() -> int:
	return _gear

func set_driver_door_open(open: bool) -> void:
	for door in _driver_door_nodes:
		if not is_instance_valid(door):
			continue
		var rest_rotation: Vector3 = _door_rest_rotations[door.get_instance_id()]
		var normalized_name := door.name.to_lower().replace("_", "").replace("-", "").replace(" ", "")
		var is_driver_side := normalized_name.contains("left") or normalized_name.contains("driver") or normalized_name.contains("lf") or normalized_name.contains("fl")
		var side := -1.0 if is_driver_side else 1.0
		var target := rest_rotation + Vector3(0.0, side * 0.82, 0.0) if open else rest_rotation
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(door, "rotation", target, 0.28)

func _physics_process(delta: float) -> void:
	var throttle_input := 0.0
	var steering_input := 0.0
	if _driver != null and is_instance_valid(_driver):
		var input_value: Variant = _driver.get("mobile_input")
		if input_value is Vector2:
			var mobile_input := Vector2(input_value)
			steering_input = mobile_input.x
			throttle_input = -mobile_input.y
		var keyboard_throttle := float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))
		var keyboard_steering := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
		if absf(keyboard_throttle) > 0.0 or absf(keyboard_steering) > 0.0:
			throttle_input = keyboard_throttle
			steering_input = keyboard_steering
		if absf(throttle_input) < 0.12 and bool(_driver.get("mobile_run")):
			throttle_input = 1.0
	else:
		_driver = null
		throttle_input = float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))
		steering_input = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	var brake_requested := _brake_pressed or Input.is_key_pressed(KEY_SPACE)
	var handbrake_requested := Input.is_key_pressed(KEY_SHIFT) or (brake_requested and absf(steering_input) > 0.18)
	_throttle = clampf(throttle_input, -1.0, 1.0)

	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var forward_speed := velocity.dot(forward)
	var current_speed := velocity.length()
	var top_speed := game_speed_limit_kph / 3.6
	var high_speed_drift := not sport_bike and current_speed >= 18.0 and absf(steering_input) >= 0.22 and handbrake_requested
	_drift_active = high_speed_drift
	if brake_requested and not high_speed_drift:
		forward_speed = move_toward(forward_speed, 0.0, game_brake_deceleration_mps2 * delta)
	elif _throttle > 0.08:
		var speed_ratio := clampf(absf(forward_speed) / maxf(top_speed, 0.01), 0.0, 1.0)
		var power_factor := clampf(1.0 - pow(speed_ratio, 1.6) * 0.72, 0.28, 1.0)
		forward_speed += game_acceleration_mps2 * _throttle * power_factor * delta
	elif _throttle < -0.08:
		if forward_speed > 0.5:
			forward_speed = move_toward(forward_speed, 0.0, game_brake_deceleration_mps2 * -_throttle * delta)
		else:
			forward_speed -= game_acceleration_mps2 * -_throttle * delta
	else:
		forward_speed = move_toward(forward_speed, 0.0, game_rolling_drag_mps2 * delta)

	forward_speed = clampf(forward_speed, -REVERSE_SPEED_KPH / 3.6, top_speed)
	var speed_kph := absf(forward_speed) * 3.6
	var steer_factor := clampf(absf(forward_speed) / 2.4, 0.0, 1.0)
	var speed_ratio_for_steer := clampf(speed_kph / maxf(game_speed_limit_kph, 1.0), 0.0, 1.0)
	var high_speed_damping := lerpf(1.0, 0.34, speed_ratio_for_steer)
	var bike_factor := 1.08 if sport_bike else 1.0
	var drift_yaw_boost := 1.16 if _drift_active else 1.0
	if absf(forward_speed) > 0.12:
		rotation.y += steering_input * STEERING_RATE * game_steering_response * steer_factor * high_speed_damping * bike_factor * drift_yaw_boost * signf(forward_speed) * delta
	if _bike_visual != null:
		var target_lean := -steering_input * clampf(speed_kph / 85.0, 0.0, 1.0) * 0.28
		_bike_visual.rotation.z = lerpf(_bike_visual.rotation.z, _visual_rest_rotation.z + target_lean, minf(delta * 5.5, 1.0))
	forward = -global_transform.basis.z
	right = global_transform.basis.x
	var lateral_grip := game_grip * (handbrake_grip if handbrake_requested else 1.0)
	if sport_bike:
		lateral_grip *= 1.22
	if _drift_active:
		var drift_target := steering_input * minf(absf(forward_speed) * 0.30, 8.0)
		_lateral_speed = move_toward(_lateral_speed, drift_target, 8.0 * lateral_grip * delta)
	else:
		var grip_rate := (7.0 if sport_bike else 5.2) * lateral_grip
		_lateral_speed = move_toward(_lateral_speed, 0.0, grip_rate * maxf(absf(forward_speed), 1.0) * 0.12 * delta)
	_lateral_speed = clampf(_lateral_speed, -absf(forward_speed) * 0.42 - 1.0, absf(forward_speed) * 0.42 + 1.0)
	velocity.x = forward.x * forward_speed + right.x * _lateral_speed
	velocity.z = forward.z * forward_speed + right.z * _lateral_speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * delta
	move_and_slide()
	if not sport_bike and _cinematic_visual_motion != null:
		_cinematic_visual_motion.call("update_ground_motion", velocity, steering_input, _throttle, _drift_active, false, delta)
	_update_gear(absf(forward_speed), top_speed, delta)
	_update_engine_audio(delta, absf(forward_speed), top_speed)
	_drift_intensity = clampf(absf(_lateral_speed) / 8.0, 0.0, 1.0) if _drift_active else move_toward(_drift_intensity, 0.0, delta * 2.5)
	_update_wheel_dust(delta, velocity.length())

func _update_gear(speed: float, top_speed: float, delta: float) -> void:
	if electric_drive:
		_engine_rpm = lerpf(engine_idle_rpm, engine_redline_rpm, clampf(speed / maxf(top_speed, 0.01), 0.0, 1.0))
		return
	_shift_cooldown = maxf(0.0, _shift_cooldown - delta)
	var speed_ratio := clampf(speed / maxf(top_speed, 0.01), 0.0, 1.0)
	var target_gear := clampi(int(speed_ratio * 6.0) + 1, 1, 6)
	if target_gear > _gear and _engine_rpm > engine_redline_rpm * 0.88:
		target_gear = mini(_gear + 1, 6)
	elif target_gear < _gear and _engine_rpm < engine_idle_rpm * 1.7:
		target_gear = maxi(_gear - 1, 1)
	if target_gear != _gear and _shift_cooldown <= 0.0:
		_gear = target_gear
		_shift_cooldown = 0.42
		_shift_blend = 0.0
		gear_changed.emit(_gear)
	var gear_span := maxf(top_speed / 6.0, 1.0)
	var within_gear := clampf((speed - float(_gear - 1) * gear_span) / gear_span, 0.0, 1.0)
	var load_factor := clampf(absf(_throttle), 0.0, 1.0)
	var target_rpm := lerpf(engine_idle_rpm, engine_redline_rpm, 0.18 + within_gear * 0.72 + load_factor * 0.10)
	if speed < 1.0:
		target_rpm = lerpf(engine_idle_rpm, engine_redline_rpm * 0.42, load_factor)
	_engine_rpm = move_toward(_engine_rpm, target_rpm, (engine_redline_rpm - engine_idle_rpm) * delta * 2.8)
	_shift_blend = minf(1.0, _shift_blend + delta * 3.0)

func _find_driver_doors(node: Node) -> void:
	if node is Node3D:
		var normalized := node.name.to_lower().replace("_", "").replace("-", "").replace(" ", "")
		var is_door := normalized.contains("door") and (normalized.contains("driver") or normalized.contains("left") or normalized.contains("lf") or normalized.contains("fl"))
		if is_door:
			var door := node as Node3D
			_driver_door_nodes.append(door)
			_door_rest_rotations[door.get_instance_id()] = door.rotation
	for child in node.get_children():
		_find_driver_doors(child)

func _update_wheel_dust(delta: float, speed: float) -> void:
	_surface_check_elapsed += delta
	if _surface_check_elapsed >= 0.35:
		_surface_check_elapsed = 0.0
		var dust_color := Color(0.34, 0.36, 0.38, 0.38) if _is_on_paved_road() else Color(0.52, 0.42, 0.29, 0.48)
		_dust_material.color = dust_color
		_dust_material.initial_velocity_min = 1.0 if _drift_active else 0.45
		_dust_material.initial_velocity_max = 4.8 if _drift_active else 2.0
	var on_pavement := _is_on_paved_road()
	var should_emit := speed > 4.0 and (not on_pavement or (_drift_active and speed > 18.0))
	for emitter in _dust_emitters:
		emitter.emitting = should_emit
		emitter.amount = 56 if _drift_active else 28

func _is_on_paved_road() -> bool:
	var road_lines := [-1650.0, -1100.0, -1050.0, -560.0, -550.0, -218.0, -140.0, 0.0, 44.0, 280.0, 550.0, 560.0, 820.0, 1100.0, 1650.0]
	for line in road_lines:
		if absf(global_position.x - line) <= 16.0 or absf(global_position.z - line) <= 16.0:
			return true
	return false

func _make_engine_player(node_name: String, audio_path: String, looping: bool, volume: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = node_name
	var stream := load(audio_path) as AudioStreamMP3
	if stream != null:
		stream.loop = looping
		player.stream = stream
	else:
		push_warning("GCS vehicle audio missing: " + audio_path)
	player.volume_db = volume
	player.max_distance = 72.0
	player.unit_size = 12.0
	add_child(player)
	return player

func _setup_engine_audio() -> void:
	if not engine_audio_enabled:
		return
	var moving_audio_path := ENGINE_BIKE_AUDIO if sport_bike else ENGINE_CAR_AUDIO
	_engine_idle_player = _make_engine_player("Engine_Idle_Loop", ENGINE_IDLE_AUDIO, true, -12.0)
	_engine_rev_player = _make_engine_player("Engine_Rev_Loop", moving_audio_path, true, -18.0)
	if _engine_idle_player.stream != null:
		_engine_idle_player.play()
	if _engine_rev_player.stream != null:
		_engine_rev_player.play()
	_audio_ready = _engine_idle_player.stream != null or _engine_rev_player.stream != null

func _setup_wheel_dust() -> void:
	_dust_material = ParticleProcessMaterial.new()
	_dust_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_dust_material.emission_box_extents = Vector3(0.32, 0.06, 0.24)
	_dust_material.direction = Vector3(0.0, 0.25, 1.0)
	_dust_material.spread = 32.0
	_dust_material.initial_velocity_min = 0.45
	_dust_material.initial_velocity_max = 2.0
	_dust_material.gravity = Vector3(0.0, -1.3, 0.0)
	_dust_material.scale_min = 0.55
	_dust_material.scale_max = 1.65
	_dust_material.color = Color(0.48, 0.39, 0.27, 0.42)
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.12
	dust_mesh.height = 0.24
	var dust_tint := StandardMaterial3D.new()
	dust_tint.albedo_color = Color(0.48, 0.39, 0.27, 0.42)
	dust_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mesh.material = dust_tint
	for side in [-1.0, 1.0]:
		var particles := GPUParticles3D.new()
		particles.name = "Rear_Wheel_Dust"
		particles.position = Vector3(side * 0.72, 0.22, 1.55)
		particles.amount = 28
		particles.lifetime = 1.35
		particles.local_coords = false
		particles.emitting = false
		particles.visibility_aabb = AABB(Vector3(-5.0, -1.0, -2.0), Vector3(10.0, 6.0, 12.0))
		particles.process_material = _dust_material
		particles.draw_pass_1 = dust_mesh
		add_child(particles)
		_dust_emitters.append(particles)

func _update_engine_audio(delta: float, speed: float, top_speed: float) -> void:
	if not _audio_ready:
		return
	var speed_ratio := clampf(speed / maxf(top_speed, 0.01), 0.0, 1.0)
	var throttle_mix := clampf(absf(_throttle) * 0.72 + speed_ratio * 0.42, 0.0, 1.0)
	var idle_target_db := lerpf(-8.0, -23.0, throttle_mix)
	var rev_target_db := lerpf(-27.0, -6.0, throttle_mix)
	if _brake_pressed and speed < 0.5:
		rev_target_db = -30.0
	var rpm_ratio := clampf((_engine_rpm - engine_idle_rpm) / maxf(engine_redline_rpm - engine_idle_rpm, 1.0), 0.0, 1.0)
	if is_instance_valid(_engine_idle_player):
		_engine_idle_player.volume_db = lerpf(_engine_idle_player.volume_db, idle_target_db, minf(delta * 4.5, 1.0))
		_engine_idle_player.pitch_scale = lerpf(0.92, 1.12, rpm_ratio)
	if is_instance_valid(_engine_rev_player):
		_engine_rev_player.volume_db = lerpf(_engine_rev_player.volume_db, rev_target_db, minf(delta * 5.0, 1.0))
		_engine_rev_player.pitch_scale = lerpf(0.82, 1.42, rpm_ratio)


func get_side_mirror_camera_position(index: int) -> Vector3:
	if not _has_visual_bounds:
		return Vector3((-1.0 if index == 0 else 1.0) * 0.95, 1.55, 0.0)
	var side := -1.0 if index == 0 else 1.0
	var edge_x := _visual_bounds.position.x if side < 0.0 else _visual_bounds.end.x
	var y := _visual_bounds.position.y + _visual_bounds.size.y * 0.72
	var z := _visual_bounds.position.z + _visual_bounds.size.z * 0.22
	return Vector3(edge_x + side * 0.18, y, z)

func get_side_mirror_camera_direction(index: int) -> Vector3:
	var side := -1.0 if index == 0 else 1.0
	return Vector3(side * 0.55, 0.0, 1.0).normalized()

func _cache_visual_bounds(node: Node, parent_transform: Transform3D) -> void:
	var accumulated := parent_transform
	if node is Node3D:
		accumulated = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			var mesh_bounds := mesh_node.get_aabb().transformed(accumulated)
			if not _has_visual_bounds:
				_visual_bounds = mesh_bounds
				_has_visual_bounds = true
			else:
				_visual_bounds = _visual_bounds.merge(mesh_bounds)
	for child in node.get_children():
		_cache_visual_bounds(child, accumulated)
