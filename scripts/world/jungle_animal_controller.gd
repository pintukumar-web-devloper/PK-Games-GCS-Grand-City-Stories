extends Node3D
## Lightweight procedural animation and optional 3D animal calls.
## Audio streams are exported so real recorded calls can be assigned in the Inspector.

@export var animal_kind: int = 0
@export var movement_speed: float = 0.7
@export var wander_radius: float = 42.0
@export var vertical_bob: float = 0.025
@export var idle_call_stream: AudioStream
@export var alert_call_stream: AudioStream
@export_range(8.0, 90.0, 1.0) var call_interval_seconds: float = 28.0

var _home := Vector3.ZERO
var _target := Vector3.ZERO
var _base_y := 0.0
var _rng := RandomNumberGenerator.new()
var _phase := 0.0
var _call_clock := 0.0
var _audio_player: AudioStreamPlayer3D
var _animated_parts: Array[Node3D] = []
var _leg_parts: Array[Node3D] = []
var _wing_parts: Array[Node3D] = []
var _tail_parts: Array[Node3D] = []
var _head_parts: Array[Node3D] = []
var _trunk_parts: Array[Node3D] = []
var _body_parts: Array[Node3D] = []

func _ready() -> void:
	_rng.randomize()
	_phase = _rng.randf_range(0.0, TAU)
	_home = global_position
	_base_y = position.y
	_choose_target()
	_collect_animated_parts()
	_audio_player = AudioStreamPlayer3D.new()
	_audio_player.name = "Wildlife_Voice_3D"
	_audio_player.unit_size = 18.0
	_audio_player.max_distance = 95.0
	_audio_player.volume_db = -5.0
	add_child(_audio_player)
	_call_clock = _rng.randf_range(5.0, call_interval_seconds)

func _process(delta: float) -> void:
	_phase += delta
	_call_clock -= delta
	_update_movement(delta)
	_update_animation()
	if _call_clock <= 0.0:
		_try_animal_call()
		_call_clock = _rng.randf_range(call_interval_seconds * 0.65, call_interval_seconds * 1.4)

func _update_movement(delta: float) -> void:
	var flat_target := Vector3(_target.x, global_position.y, _target.z)
	var direction := flat_target - global_position
	if direction.length() < 1.8:
		_choose_target()
		return
	var step := direction.normalized() * movement_speed * delta
	global_position += Vector3(step.x, 0.0, step.z)
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 2.2))

func _collect_animated_parts() -> void:
	_leg_parts.clear()
	_wing_parts.clear()
	_tail_parts.clear()
	_head_parts.clear()
	_trunk_parts.clear()
	_body_parts.clear()
	_collect_recursive(self)

func _collect_recursive(parent: Node) -> void:
	for child in parent.get_children():
		if child is Node3D:
			var part := child as Node3D
			if part.name.contains("Leg") or part.name.contains("Claw"):
				_leg_parts.append(part)
			elif part.name.contains("Wing"):
				_wing_parts.append(part)
			elif part.name.contains("Tail"):
				_tail_parts.append(part)
			elif part.name.contains("Trunk"):
				_trunk_parts.append(part)
			elif part.name.contains("Head") or part.name.contains("Face"):
				_head_parts.append(part)
			elif part.name.contains("Body") or part.name.contains("Chest"):
				_body_parts.append(part)
		_collect_recursive(child)

func _update_animation() -> void:
	var walking := movement_speed > 0.02 and Vector2(_target.x - global_position.x, _target.z - global_position.z).length() > 1.8
	var gait := sin(_phase * (5.8 if walking else 1.5))
	for i in range(_leg_parts.size()):
		var leg := _leg_parts[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		leg.rotation.z = gait * 0.24 * side if walking else sin(_phase * 1.2 + float(i)) * 0.025
	for i in range(_wing_parts.size()):
		var wing := _wing_parts[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		wing.rotation.z = sin(_phase * 7.5) * 0.55 * side
	for tail in _tail_parts:
		tail.rotation.x = sin(_phase * 2.2) * 0.13
		tail.rotation.z = sin(_phase * 1.7) * 0.10
	for head in _head_parts:
		head.rotation.x = sin(_phase * 1.3) * 0.035
	for trunk in _trunk_parts:
		trunk.rotation.x = sin(_phase * 1.1) * 0.16
		trunk.rotation.z = sin(_phase * 0.8) * 0.08
	position.y = _base_y + sin(_phase * 2.0) * vertical_bob

func _try_animal_call() -> void:
	if _audio_player == null or _audio_player.playing:
		return
	var selected: AudioStream = idle_call_stream
	if _rng.randf() < 0.18 and alert_call_stream != null:
		selected = alert_call_stream
	if selected != null:
		_audio_player.stream = selected
		_audio_player.play()

func play_alert_call() -> void:
	if _audio_player == null or alert_call_stream == null:
		return
	_audio_player.stream = alert_call_stream
	_audio_player.play()

func _choose_target() -> void:
	_target = _home + Vector3(
		_rng.randf_range(-wander_radius, wander_radius),
		0.0,
		_rng.randf_range(-wander_radius, wander_radius)
	)
