extends Node
class_name GCSVehicleVisualEquipment
## Static, non-functional visual equipment mounts for GCS vehicles.
## Assign imported PackedScenes in the Inspector; this script never simulates weapon operation.

@export var navy_ship_equipment_scene: PackedScene
@export var fighter_jet_store_scene: PackedScene
@export var scan_interval := 1.0

const SHIP_HINTS := ["missouri", "navyship", "battleship"]
const JET_HINTS := ["f104", "fighterjet", "fighter"]
const SHIP_MOUNT_HINTS := ["rpgmount", "navyequipmentmount", "deckequipmentmount"]
const JET_MOUNT_HINTS := ["missilemount", "storemount", "winghardpoint"]

var _scan_left := 0.0
var _mounted: Dictionary = {}
var _warned := {}

func _ready() -> void:
	_scan_scene()

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = scan_interval
		_scan_scene()

func _scan_scene() -> void:
	if get_tree().current_scene != null:
		_scan_node(get_tree().current_scene, "")

func _scan_node(node: Node, inherited_vehicle: String) -> void:
	var vehicle := inherited_vehicle
	var n := _normalise(node.name)
	if _contains_any(n, SHIP_HINTS):
		vehicle = "ship"
	elif _contains_any(n, JET_HINTS):
		vehicle = "jet"
	if vehicle != "" and node is Node3D and _is_mount_name(n, vehicle):
		_attach_mount(node as Node3D, vehicle)
	for child in node.get_children():
		_scan_node(child, vehicle)

func _normalise(value: String) -> String:
	return value.to_lower().replace("_", "").replace("-", "").replace(" ", "")

func _contains_any(value: String, hints: Array) -> bool:
	for hint in hints:
		if value.contains(hint):
			return true
	return false

func _is_mount_name(value: String, vehicle: String) -> bool:
	return _contains_any(value, SHIP_MOUNT_HINTS if vehicle == "ship" else JET_MOUNT_HINTS)

func _attach_mount(mount: Node3D, vehicle: String) -> void:
	var key := mount.get_instance_id()
	if _mounted.has(key):
		return
	var packed := navy_ship_equipment_scene if vehicle == "ship" else fighter_jet_store_scene
	if packed == null:
		_warn_once(vehicle, "No imported visual equipment PackedScene assigned for " + vehicle + " mount.")
		return
	var visual := packed.instantiate()
	visual.name = "GCSStaticVisualEquipment"
	mount.add_child(visual)
	if visual is Node3D:
		(visual as Node3D).transform = Transform3D.IDENTITY
	_mounted[key] = true

func _warn_once(key: String, message: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning("GCSVehicleVisualEquipment: " + message)
