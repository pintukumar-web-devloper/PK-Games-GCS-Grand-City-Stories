extends Node3D
class_name GCSRealisticAssetDirector

## Conservative integration director for assets that are already present in the
## repository. It never substitutes procedural primitives for a missing model.

const VILLA_ASSETS := [
	"res://villa_exterior.glb",
	"res://villa_interior_blockout.glb",
	"res://pool_and_swing_area.glb",
]

const VEHICLE_ASSETS := [
	"res://Mercedes_Benz_GLS_580.glb",
	"res://assets/vehicles/cars/black-car.glb",
	"res://assets/vehicles/cars/luxury-limousine.glb",
	"res://gt-race-car.glb",
	"res://supercar.glb",
	"res://race-sport-bike.glb",
	"res://converted_assets/Range_Rover_Sports_2018_.FBX_.zip__Range_Rover_Sports_2018_.FBX.glb",
]

const CHARACTER_ASSETS := [
	"res://assets/characters/hero/HumanForge.glb",
	"res://Police_Male_01.glb",
	"res://Police_Male_03.glb",
	"res://blonde-man.glb",
	"res://businessman-with-briefcase.glb",
	"res://chinese-man-in-casual-clothes.glb",
	"res://indian-businessman-in-suit.glb",
	"res://a-pose-male-character.glb",
	"res://converted_assets/privage_military_contractor.glb",
]

const NAVAL_ASSETS := [
	"res://converted_assets/Missouri2.glb",
	"res://converted_assets/ORCA_4.5GEN_JET.glb",
	"res://converted_assets/f104starfighterexport.glb",
	"res://converted_assets/Boat.glb",
	"res://salpa+soleil+20.glb",
]

const RETAIL_ASSETS := [
	"res://clothing-boutique.glb",
]

const MISSING_ASSETS := [
	"res://assets/environment/villa/foyer_staircase.glb",
	"res://assets/environment/villa/four_car_garage.glb",
	"res://assets/environment/villa/living_room.glb",
]

var audit_report: Dictionary = {}

func _ready() -> void:
	audit_report = {
		"villa": _audit_paths(VILLA_ASSETS),
		"vehicles": _audit_paths(VEHICLE_ASSETS),
		"characters": _audit_paths(CHARACTER_ASSETS),
		"naval": _audit_paths(NAVAL_ASSETS),
		"retail": _audit_paths(RETAIL_ASSETS),
		"missing": MISSING_ASSETS,
	}
	print("GCS realistic asset director audit:")
	for category in audit_report:
		print("  ", category, ":", audit_report[category])

func get_audit_report() -> Dictionary:
	return audit_report

func _audit_paths(paths: Array[String]) -> Dictionary:
	var report := {"present": [], "missing": []}
	for path in paths:
		if ResourceLoader.exists(path):
			report["present"].append(path)
		else:
			report["missing"].append(path)
	return report
