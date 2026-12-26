extends Node
class_name GCSNavyInterceptionDirector
## Fictional, non-graphic naval interception flow for GCS.
## This director coordinates story state and dialogue only. Visual ship/aircraft
## placement and movement are handled by the naval scene after model validation.

signal state_changed(new_state: State)
signal radio_message_requested(message: String)
signal dialogue_requested(line_id: String, fallback_text: String)
signal transfer_requested
signal lockup_requested

enum State {
	IDLE,
	NAVY_WARNING,
	NAVY_INTERCEPTION,
	DETAINED_ON_SHIP,
	POLICE_TRANSFER,
	POLICE_LOCKUP,
	RELEASED
}

@export var player_display_name := "Player"
var state: State = State.IDLE

func begin_water_interception(profile_name: String) -> void:
	if state != State.IDLE and state != State.RELEASED:
		return
	player_display_name = profile_name.strip_edges()
	if player_display_name.is_empty():
		player_display_name = "Player"
	_set_state(State.NAVY_WARNING)
	var message := "%s, apni boat ki raftaar kam karo aur hamare nirdesh ka intezar karo." % player_display_name
	radio_message_requested.emit(message)
	dialogue_requested.emit("navy.warning.stop_boat", message)

func confirm_navy_interception() -> void:
	if state != State.NAVY_WARNING:
		return
	_set_state(State.NAVY_INTERCEPTION)

func confirm_on_ship_detention() -> void:
	if state != State.NAVY_INTERCEPTION:
		return
	_set_state(State.DETAINED_ON_SHIP)
	var message := "Navy Control: %s ko mission ke tahat ship par roka gaya hai." % player_display_name
	radio_message_requested.emit(message)
	dialogue_requested.emit("navy.transfer.police", message)

func request_city_police_transfer() -> void:
	if state != State.DETAINED_ON_SHIP:
		return
	_set_state(State.POLICE_TRANSFER)
	var message := "Navy Control se City Police: %s ko handover ke liye taiyar rakha gaya hai." % player_display_name
	radio_message_requested.emit(message)
	dialogue_requested.emit("navy.transfer.police", message)
	transfer_requested.emit()

func confirm_police_lockup_transfer() -> void:
	if state != State.POLICE_TRANSFER:
		return
	_set_state(State.POLICE_LOCKUP)
	lockup_requested.emit()

func release_from_lockup() -> void:
	if state != State.POLICE_LOCKUP:
		return
	_set_state(State.RELEASED)

func reset_interception() -> void:
	_set_state(State.IDLE)

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	state_changed.emit(state)
