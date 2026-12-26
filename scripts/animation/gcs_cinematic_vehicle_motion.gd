extends Node
class_name GCSCinematicVehicleMotion
## Visual-only cinematic motion layer. Never changes vehicle physics or collision.
## Ground mode is wired to GCSDrivableVehicle; aircraft/ship modes expose input APIs.

enum VehicleMode { CAR, BIKE, AIRCRAFT, SHIP }

@export var visual_path: NodePath = NodePath("../VehicleVisual")
@export var response := 5.0
@export var car_pitch_degrees := 2.2
@export var car_roll_degrees := 3.0
@export var bike_lean_degrees := 10.0
@export var aircraft_bank_degrees := 16.0
@export var ship_roll_degrees := 4.0

var _visual: Node3D
var _rest_position := Vector3.ZERO
var _rest_rotation := Vector3.ZERO
var _mode := VehicleMode.CAR
var _target_pitch := 0.0
var _target_roll := 0.0
var _target_bob := 0.0
var _phase := 0.0

func _ready() -> void:
	_visual = get_node_or_null(visual_path) as Node3D
	if _visual == null:
		for child in get_parent().get_children():
			if child is Node3D and child != self:
				_visual = child as Node3D
				break
	if _visual == null:
		push_warning("GCSCinematicVehicleMotion: visual root not found.")
		return
	_rest_position = _visual.position
	_rest_rotation = _visual.rotation

func update_ground_motion(velocity: Vector3, steering: float, throttle: float, drifting: bool, is_bike: bool, delta: float) -> void:
	if _visual == null or not is_instance_valid(_visual):
		return
	_mode = VehicleMode.BIKE if is_bike else VehicleMode.CAR
	var speed := Vector2(velocity.x, velocity.z).length()
	var speed_factor := clampf(speed / (22.0 if is_bike else 32.0), 0.0, 1.0)
	var accel_pitch := -clampf(throttle, -1.0, 1.0) * deg_to_rad(car_pitch_degrees) * speed_factor
	_target_pitch = accel_pitch
	if is_bike:
		_target_roll = -clampf(steering, -1.0, 1.0) * deg_to_rad(bike_lean_degrees) * speed_factor
	else:
		_target_roll = -clampf(steering, -1.0, 1.0) * deg_to_rad(car_roll_degrees) * speed_factor
		if drifting:
			_target_roll *= 1.35
	_phase += delta * (8.0 + speed_factor * 5.0)
	_target_bob = sin(_phase) * (0.006 + speed_factor * 0.009)
	_apply_visual(delta)

func set_aircraft_motion(speed_ratio: float, pitch_input: float, bank_input: float, vertical_input: float, delta: float) -> void:
	if _visual == null:
		return
	_mode = VehicleMode.AIRCRAFT
	var speed := clampf(speed_ratio, 0.0, 1.0)
	_target_pitch = -clampf(pitch_input, -1.0, 1.0) * deg_to_rad(aircraft_bank_degrees * 0.42) * speed
	_target_roll = -clampf(bank_input, -1.0, 1.0) * deg_to_rad(aircraft_bank_degrees) * speed
	_target_bob = clampf(vertical_input, -1.0, 1.0) * 0.035
	_apply_visual(delta)

func set_ship_motion(speed_ratio: float, rudder_input: float, sea_state: float, delta: float) -> void:
	if _visual == null:
		return
	_mode = VehicleMode.SHIP
	var speed := clampf(speed_ratio, 0.0, 1.0)
	var waves := clampf(sea_state, 0.0, 1.0)
	_phase += delta * (0.7 + waves * 1.8)
	_target_pitch = sin(_phase * 0.72) * deg_to_rad(ship_roll_degrees * 0.55) * waves
	_target_roll = sin(_phase) * deg_to_rad(ship_roll_degrees) * waves - clampf(rudder_input, -1.0, 1.0) * deg_to_rad(1.4) * speed
	_target_bob = sin(_phase * 1.35) * 0.045 * waves
	_apply_visual(delta)

func _apply_visual(delta: float) -> void:
	var weight := 1.0 - exp(-response * maxf(delta, 0.0))
	var target_rotation := _rest_rotation + Vector3(_target_pitch, 0.0, _target_roll)
	_visual.rotation = _visual.rotation.lerp(target_rotation, weight)
	_visual.position = _visual.position.lerp(_rest_position + Vector3(0.0, _target_bob, 0.0), weight)
