extends Node
class_name GCSDepartmentDispatch
## Central department dispatch for Angel Valley. Gameplay events call these public methods.

signal wanted_level_changed(level: int)
signal dispatch_message(message: String)

@export_range(1.0, 180.0, 1.0) var wanted_decay_seconds := 35.0
@export_range(1, 5, 1) var maximum_wanted_level := 5

var wanted_level := 0
var _decay_clock := 0.0
var _last_police_tier := -1

@onready var _police: Node = get_node_or_null("../GCSPoliceResponse")
@onready var _military: Node = get_node_or_null("../AngelValleyMilitaryBase/MilitaryPresenceDirector")
@onready var _navy: Node = get_node_or_null("../GCSNavyInterceptionDirector")
@onready var _arrest: Node = get_node_or_null("../GCSArrestFlow")

func _ready() -> void:
	if _police == null:
		push_warning("GCS Dispatch: GCSPoliceResponse node not found.")
	if _military == null:
		push_warning("GCS Dispatch: MilitaryPresenceDirector node not found.")
	if _navy == null:
		push_warning("GCS Dispatch: Navy interception director not found.")
	if _arrest == null:
		push_warning("GCS Dispatch: GCSArrestFlow node not found.")

func _process(delta: float) -> void:
	if wanted_level <= 0:
		return
	_decay_clock += delta
	if _decay_clock >= wanted_decay_seconds:
		_decay_clock = 0.0
		set_wanted_level(wanted_level - 1)

func report_city_incident(severity: int = 1) -> void:
	_decay_clock = 0.0
	set_wanted_level(wanted_level + clampi(severity, 1, 2))

func set_wanted_level(value: int) -> void:
	var next_level := clampi(value, 0, maximum_wanted_level)
	if next_level == wanted_level:
		return
	wanted_level = next_level
	wanted_level_changed.emit(wanted_level)
	_update_department_response()

func clear_city_alert() -> void:
	_decay_clock = 0.0
	set_wanted_level(0)

func request_arrest(profile_name: String = "Player") -> bool:
	if _arrest == null or not _arrest.has_method("request_arrest"):
		return false
	var accepted := bool(_arrest.call("request_arrest", profile_name))
	if accepted:
		dispatch_message.emit("City Police: arrest process started.")
	return accepted

func confirm_arrest() -> bool:
	if _arrest == null or not _arrest.has_method("confirm_arrest"):
		return false
	return bool(_arrest.call("confirm_arrest"))

func begin_station_transfer() -> bool:
	if _arrest == null or not _arrest.has_method("begin_station_transfer"):
		return false
	return bool(_arrest.call("begin_station_transfer"))

func confirm_station_arrival() -> bool:
	if _arrest == null or not _arrest.has_method("confirm_station_arrival"):
		return false
	return bool(_arrest.call("confirm_station_arrival"))

func release_from_station() -> bool:
	if _arrest == null or not _arrest.has_method("release_player"):
		return false
	return bool(_arrest.call("release_player"))

func request_water_interception(profile_name: String = "Player") -> void:
	if _navy != null and _navy.has_method("begin_water_interception"):
		_navy.call("begin_water_interception", profile_name)
		dispatch_message.emit("Navy control has issued a waterway warning.")

func confirm_water_interception() -> void:
	if _navy != null and _navy.has_method("confirm_navy_interception"):
		_navy.call("confirm_navy_interception")

func _update_department_response() -> void:
	var police_tier := 0
	if wanted_level >= 1:
		police_tier = 1
	if wanted_level >= 3:
		police_tier = 2
	if police_tier != _last_police_tier and _police != null:
		_last_police_tier = police_tier
		if police_tier == 0:
			if _police.has_method("clear_response"):
				_police.call("clear_response")
		elif police_tier == 1:
			if _police.has_method("request_constable_response"):
				_police.call("request_constable_response")
		elif _police.has_method("request_inspector_response"):
			_police.call("request_inspector_response")

	var military_alert := wanted_level >= 4
	if _military != null:
		if military_alert and _military.has_method("set_military_alerted"):
			_military.call("set_military_alerted", true)
		elif not military_alert and _military.has_method("reset_military_alert"):
			_military.call("reset_military_alert")

	if wanted_level == 0:
		dispatch_message.emit("City alert cleared. Departments returning to routine.")
	elif wanted_level >= 4:
		dispatch_message.emit("High alert: city police and military base are on standby.")
	elif wanted_level >= 3:
		dispatch_message.emit("Inspector response dispatched.")
	else:
		dispatch_message.emit("Constable response dispatched.")
