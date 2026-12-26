extends Node
class_name GCSArrestFlow
## Non-graphic fictional custody flow. This is a mission/state system only;
## it does not perform physical restraint or combat actions.

signal state_changed(state: State)
signal custody_time_changed(seconds_left: float)
signal radio_message_requested(message: String)
signal custody_completed

enum State {
	IDLE,
	OFFICERS_DISPATCHED,
	ARREST_CONFIRMED,
	TRANSFER_IN_PROGRESS,
	IN_CUSTODY,
	RELEASED
}

@export var police_response_path: NodePath = NodePath("../GCSPoliceResponse")
@export_range(5.0, 180.0, 5.0) var custody_duration_seconds := 30.0

var state: State = State.IDLE
var profile_name := "Player"
var custody_seconds_left := 0.0
var _police: Node

func _ready() -> void:
	_police = get_node_or_null(police_response_path)
	if _police == null:
		push_warning("GCS ArrestFlow: police response node was not found.")

func _process(delta: float) -> void:
	if state != State.IN_CUSTODY:
		return
	custody_seconds_left = maxf(0.0, custody_seconds_left - delta)
	custody_time_changed.emit(custody_seconds_left)
	if custody_seconds_left <= 0.0:
		release_player()

func request_arrest(display_name: String = "Player") -> bool:
	if state != State.IDLE and state != State.RELEASED:
		return false
	profile_name = display_name.strip_edges()
	if profile_name.is_empty():
		profile_name = "Player"
	_set_state(State.OFFICERS_DISPATCHED)
	if _police != null and _police.has_method("request_inspector_response"):
		_police.call("request_inspector_response")
	radio_message_requested.emit("City Police: %s, kripya officers ke saath station chaliye." % profile_name)
	return true

func confirm_arrest() -> bool:
	if state != State.OFFICERS_DISPATCHED:
		return false
	_set_state(State.ARREST_CONFIRMED)
	if _police != null and _police.has_method("play_officer_animation"):
		_police.call("play_officer_animation", "ArrestPose")
	radio_message_requested.emit("City Police: %s ko custody transfer ke liye register kiya gaya." % profile_name)
	return true

func begin_station_transfer() -> bool:
	if state != State.ARREST_CONFIRMED:
		return false
	_set_state(State.TRANSFER_IN_PROGRESS)
	radio_message_requested.emit("Dispatch: police vehicle station ki taraf ja raha hai.")
	return true

func confirm_station_arrival() -> bool:
	if state != State.TRANSFER_IN_PROGRESS:
		return false
	_set_state(State.IN_CUSTODY)
	custody_seconds_left = custody_duration_seconds
	custody_time_changed.emit(custody_seconds_left)
	radio_message_requested.emit("Station: %s ki custody entry complete hai." % profile_name)
	return true

func release_player() -> bool:
	if state != State.IN_CUSTODY:
		return false
	custody_seconds_left = 0.0
	_set_state(State.RELEASED)
	radio_message_requested.emit("Station: %s ko release kar diya gaya." % profile_name)
	custody_completed.emit()
	return true

func reset_flow() -> void:
	custody_seconds_left = 0.0
	_set_state(State.IDLE)

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	state_changed.emit(state)
