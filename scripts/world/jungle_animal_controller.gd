extends Node3D

@export var movement_speed: float = 0.7
@export var wander_radius: float = 42.0
@export var vertical_bob: float = 0.025

var _home := Vector3.ZERO
var _target := Vector3.ZERO
var _base_y := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_home = global_position
	_base_y = position.y
	_choose_target()

func _process(delta: float) -> void:
	var flat_target := Vector3(_target.x, global_position.y, _target.z)
	var direction := flat_target - global_position
	if direction.length() < 1.8:
		_choose_target()
		return
	var step := direction.normalized() * movement_speed * delta
	global_position += Vector3(step.x, 0.0, step.z)
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 2.2))
	position.y = _base_y + sin(Time.get_ticks_msec() * 0.002 + _home.x) * vertical_bob

func _choose_target() -> void:
	_target = _home + Vector3(
		_rng.randf_range(-wander_radius, wander_radius),
		0.0,
		_rng.randf_range(-wander_radius, wander_radius)
	)
