extends Node3D
## Optional mount point for a villa GLB. Missing files are handled safely so
## the current prototype scene continues to run while assets are being added.

@export_file("*.glb", "*.gltf") var asset_path: String = ""

func _ready() -> void:
	if asset_path.is_empty():
		return
	if not ResourceLoader.exists(asset_path):
		push_warning("Villa asset is not in the project yet: %s" % asset_path)
		return

	var packed_asset: PackedScene = load(asset_path) as PackedScene
	if packed_asset == null:
		push_error("Villa asset could not be loaded as a PackedScene: %s" % asset_path)
		return

	var asset_instance := packed_asset.instantiate()
	add_child(asset_instance)
	print("GCS villa module mounted: ", asset_path)
