extends Node
class_name GCSVehicleVisualEquipment
## Fictional, static, non-functional visual equipment for GCS ships and aircraft.
## These sealed cosmetic pods have no firing, aiming, launch, or damage behaviour.

@export var scan_interval := 1.0

const SHIP_HINTS := [
	"missouri", "navyship", "battleship", "patrolvessel",
	"coastalpatrolvessel", "offshoresupportship", "harbourrescuecraft",
	"researchsurveyvessel"
]
const JET_HINTS := ["f104", "fighterjet", "fighter", "airforcejet"]

var _scan_left := 0.0
var _equipped: Dictionary = {}

func _ready() -> void:
	_scan_scene()

func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = scan_interval
		_scan_scene()

func _scan_scene() -> void:
	if get_tree().current_scene != null:
		_scan_node(get_tree().current_scene)

func _scan_node(node: Node) -> void:
	if node is Node3D:
		var normalized_name := _normalise(node.name)
		if _contains_any(normalized_name, SHIP_HINTS):
			_add_static_visual_equipment(node as Node3D, "ship")
		elif _contains_any(normalized_name, JET_HINTS):
			_add_static_visual_equipment(node as Node3D, "jet")
	for child in node.get_children():
		_scan_node(child)

func _normalise(value: String) -> String:
	return value.to_lower().replace("_", "").replace("-", "").replace(" ", "")

func _contains_any(value: String, hints: Array) -> bool:
	for hint in hints:
		if value.contains(hint):
			return true
	return false

func _add_static_visual_equipment(vehicle: Node3D, vehicle_type: String) -> void:
	var key := vehicle.get_instance_id()
	if _equipped.has(key):
		return
	var assembly := Node3D.new()
	assembly.name = "GCS_Fictional_NonFunctional_Visual_Loadout"
	vehicle.add_child(assembly)
	if vehicle_type == "jet":
		_add_jet_cosmetic_pods(assembly)
	else:
		_add_ship_cosmetic_pods(assembly)
	_equipped[key] = true

func _make_pod(name: String, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = name
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.32
	mesh.bottom_radius = 0.32
	mesh.height = 3.6
	mesh.radial_segments = 12
	mesh_instance.mesh = mesh
	mesh_instance.scale = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.48
	material.roughness = 0.42
	mesh_instance.material_override = material
	return mesh_instance

func _add_jet_cosmetic_pods(parent: Node3D) -> void:
	# Sealed, decorative under-wing pods only; no operational or projectile logic.
	var left := _make_pod("Left_Sealed_Cosmetic_Pod", Vector3(0.72, 0.72, 0.72), Color(0.28, 0.34, 0.36))
	left.position = Vector3(-4.7, -0.85, 0.2)
	left.rotation.z = PI * 0.5
	parent.add_child(left)
	var right := _make_pod("Right_Sealed_Cosmetic_Pod", Vector3(0.72, 0.72, 0.72), Color(0.28, 0.34, 0.36))
	right.position = Vector3(4.7, -0.85, 0.2)
	right.rotation.z = PI * 0.5
	parent.add_child(right)

func _add_ship_cosmetic_pods(parent: Node3D) -> void:
	# Static deck-side equipment housings, not functional weapons.
	var port := _make_pod("Port_Sealed_Deck_Housing", Vector3(0.58, 0.58, 0.58), Color(0.32, 0.37, 0.38))
	port.position = Vector3(-6.2, 4.2, -5.0)
	port.rotation.z = PI * 0.5
	parent.add_child(port)
	var starboard := _make_pod("Starboard_Sealed_Deck_Housing", Vector3(0.58, 0.58, 0.58), Color(0.32, 0.37, 0.38))
	starboard.position = Vector3(6.2, 4.2, -5.0)
	starboard.rotation.z = PI * 0.5
	parent.add_child(starboard)
