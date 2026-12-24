extends Node3D
class_name GCSVehiclesOccupant
## Reusable seat attachment and driving-pose controller.
## Add SeatMarker and ExitMarker Node3D children to the vehicle, then call enter_vehicle/exit_vehicle.

@export var seat_marker_path: NodePath = NodePath("SeatMarker")
@export var exit_marker_path: NodePath = NodePath("ExitMarker")
@export var character_animation_director_path: NodePath
@export var character_visual_path: NodePath
@export var driving_clip_name := "Driving"
@export var transition_time := 0.45

var _occupant: Node3D
var _original_parent: Node
var _original_transform: Transform3D
var _busy := false

func enter_vehicle(character: Node3D) -> bool:
	if _busy or _occupant != null or character == null:
		return false
	var seat := get_node_or_null(seat_marker_path) as Node3D
	if seat == null:
		push_warning("GCS vehicle: SeatMarker is missing.")
		return false
	_busy = true
	_occupant = character
	_original_parent = character.get_parent()
	_original_transform = character.global_transform
	var director := _get_director(character)
	if director != null:
		director.call("stop_animation")
	character.reparent(get_tree().current_scene, true)
	var tween := create_tween()
	tween.tween_property(character, "global_transform", seat.global_transform, transition_time)
	await tween.finished
	character.reparent(seat, true)
	character.transform = Transform3D.IDENTITY
	if director != null and director.has_method("play_animation"):
		director.call("play_animation", driving_clip_name)
	_busy = false
	return true

func exit_vehicle() -> bool:
	if _busy or _occupant == null:
		return false
	_busy = true
	var character := _occupant
	var exit_marker := get_node_or_null(exit_marker_path) as Node3D
	if exit_marker == null:
		push_warning("GCS vehicle: ExitMarker is missing.")
		_busy = false
		return false
	var director := _get_director(character)
	if director != null:
		director.call("stop_animation")
	character.reparent(get_tree().current_scene, true)
	var tween := create_tween()
	tween.tween_property(character, "global_transform", exit_marker.global_transform, transition_time)
	await tween.finished
	if _original_parent != null and is_instance_valid(_original_parent):
		character.reparent(_original_parent, true)
	_occupant = null
	_original_parent = null
	_busy = false
	return true

func get_occupant() -> Node3D:
	return _occupant

func _get_director(character: Node) -> Node:
	if not character_animation_director_path.is_empty():
		var configured := character.get_node_or_null(character_animation_director_path)
		if configured != null:
			return configured
	return character.find_child("GCSExtraAnimationDirector", true, false)
