extends Node3D
## Player-triggered hinged gate leaf. Press E while standing near the entrance.

@export var open_angle_degrees: float = 92.0
@export var interaction_distance: float = 4.0
@export var swing_duration: float = 0.65

var _is_open := false
var _busy := false

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode != KEY_E or _busy:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or global_position.distance_to(player.global_position) > interaction_distance:
		return
	_toggle_gate()

func _toggle_gate() -> void:
	_busy = true
	_is_open = not _is_open
	var direction := -1.0 if name.ends_with("Left") else 1.0
	var target := rotation
	target.y = deg_to_rad(open_angle_degrees * direction) if _is_open else 0.0
	var tween := create_tween()
	tween.tween_property(self, "rotation", target, swing_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func(): _busy = false)
