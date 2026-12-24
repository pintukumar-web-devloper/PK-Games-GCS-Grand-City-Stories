@tool
extends EditorScript
## GCS Villa Asset Audit
## Run from Godot's Script > Run menu to inspect available villa GLBs.
## Current uploaded villa assets are stored at repository root.

const ASSET_PATHS := [
	"res://villa_exterior.glb",
	"res://villa_interior_blockout.glb",
	"res://pool_and_swing_area.glb",
	"res://assets/environment/villa/foyer_staircase.glb",
	"res://assets/environment/villa/four_car_garage.glb",
	"res://assets/environment/villa/living_room.glb",
]

func _run() -> void:
	print("\n========== GCS VILLA ASSET AUDIT ==========")
	for path in ASSET_PATHS:
		if not ResourceLoader.exists(path):
			print("[MISSING] ", path)
			continue

		var packed := load(path) as PackedScene
		if packed == null:
			print("[ERROR] Could not load as PackedScene: ", path)
			continue

		var instance := packed.instantiate()
		var bounds := _collect_bounds(instance)
		if bounds.size == Vector3.ZERO:
			print("[NO MESH BOUNDS] ", path)
		else:
			print("[OK] %s | size=%s | center=%s" % [
				path,
				str(bounds.size),
				str(bounds.position + bounds.size * 0.5)
			])
		instance.free()
	print("========== END VILLA AUDIT =========\n")

func _collect_bounds(root: Node) -> AABB:
	var result := AABB()
	var found := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and node.mesh != null:
			var mesh_node := node as MeshInstance3D
			var local_box := mesh_node.mesh.get_aabb()
			var transformed := _transform_aabb(local_box, mesh_node.transform)
			if not found:
				result = transformed
				found = true
			else:
				result = result.merge(transformed)
		for child in node.get_children():
			stack.append(child)
	return result if found else AABB()

func _transform_aabb(box: AABB, xform: Transform3D) -> AABB:
	var points: Array[Vector3] = []
	for x in [box.position.x, box.end.x]:
		for y in [box.position.y, box.end.y]:
			for z in [box.position.z, box.end.z]:
				points.append(xform * Vector3(x, y, z))
	var min_point := points[0]
	var max_point := points[0]
	for point in points:
		min_point = min_point.min(point)
		max_point = max_point.max(point)
	return AABB(min_point, max_point - min_point)
