extends Node3D
## Seven repeated boutique shopping locations using the uploaded GLB asset.
## Each instance is a separate district landmark; access roads connect to the
## existing Angel Valley street network.

const BOUTIQUE_SCENE: PackedScene = preload("res://clothing-boutique.glb")

const SHOP_SITES := [
	{"name": "Central Fashion Boutique", "position": Vector3(-300.0, 0.0, 82.0), "road_start": Vector3(-280.0, 0.0, 82.0), "road_end": Vector3(-84.0, 0.0, 82.0)},
	{"name": "Westside Style Boutique", "position": Vector3(-300.0, 0.0, -82.0), "road_start": Vector3(-280.0, 0.0, -82.0), "road_end": Vector3(-84.0, 0.0, -82.0)},
	{"name": "Airport Fashion Boutique", "position": Vector3(300.0, 0.0, 250.0), "road_start": Vector3(300.0, 0.0, 230.0), "road_end": Vector3(300.0, 0.0, 188.0)},
	{"name": "South Fashion Boutique", "position": Vector3(300.0, 0.0, -270.0), "road_start": Vector3(300.0, 0.0, -260.0), "road_end": Vector3(300.0, 0.0, -188.0)},
	{"name": "North Plaza Boutique", "position": Vector3(0.0, 0.0, 360.0), "road_start": Vector3(0.0, 0.0, 330.0), "road_end": Vector3(0.0, 0.0, 188.0)},
	{"name": "South Plaza Boutique", "position": Vector3(0.0, 0.0, -360.0), "road_start": Vector3(0.0, 0.0, -350.0), "road_end": Vector3(0.0, 0.0, -188.0)},
	{"name": "Eastside Fashion Boutique", "position": Vector3(380.0, 0.0, 0.0), "road_start": Vector3(360.0, 0.0, 0.0), "road_end": Vector3(320.0, 0.0, 0.0)}
]

var _asphalt: StandardMaterial3D
var _marking: StandardMaterial3D
var _lamp: StandardMaterial3D

func _ready() -> void:
	_make_materials()
	for site in SHOP_SITES:
		_add_shop(site)
		_add_access_road(site)

func _make_materials() -> void:
	_asphalt = StandardMaterial3D.new()
	_asphalt.albedo_color = Color(0.065, 0.075, 0.085)
	_asphalt.roughness = 0.94
	_marking = StandardMaterial3D.new()
	_marking.albedo_color = Color(0.92, 0.84, 0.60)
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color(0.9, 0.78, 0.48)
	_lamp.emission_enabled = true
	_lamp.emission = Color(0.8, 0.55, 0.25)
	_lamp.emission_energy_multiplier = 1.4

func _add_shop(site: Dictionary) -> void:
	var shop := BOUTIQUE_SCENE.instantiate() as Node3D
	if shop == null:
		push_error("GCS boutique GLB did not instantiate as Node3D.")
		return
	shop.name = str(site["name"]).replace(" ", "_")
	shop.position = site["position"]
	add_child(shop)

func _add_access_road(site: Dictionary) -> void:
	var a: Vector3 = site["road_start"]
	var b: Vector3 = site["road_end"]
	var delta := b - a
	var length := Vector2(delta.x, delta.z).length()
	if length < 2.0:
		return
	var road := StaticBody3D.new()
	road.name = str(site["name"]).replace(" ", "_") + "_Access_Road"
	road.position = (a + b) * 0.5 + Vector3(0.0, -0.015, 0.0)
	road.rotation.y = -atan2(delta.z, delta.x)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(length, 0.16, 8.0)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _asphalt
	road.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	road.add_child(collision)
	add_child(road)
	for i in range(1, int(length / 18.0)):
		var t := float(i) * 18.0 / length
		var p := a.lerp(b, t)
		_add_lamp(p + Vector3(0.0, 0.0, 5.8))
		_add_lamp(p + Vector3(0.0, 0.0, -5.8))

func _add_lamp(p: Vector3) -> void:
	var pole := MeshInstance3D.new()
	pole.name = "Boutique_Access_Streetlight"
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 5.4
	pole.mesh = pole_mesh
	pole.position = p + Vector3(0.0, 2.7, 0.0)
	pole.material_override = _asphalt
	add_child(pole)
	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.75, 0.16, 0.38)
	head.mesh = head_mesh
	head.position = p + Vector3(0.0, 5.25, 0.0)
	head.material_override = _lamp
	add_child(head)
